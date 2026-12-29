class_name ContractBoard
extends Node
## The contracts on offer aboard, which one the crew is looking at and which one
## it has taken. The contract terminal shows them, and its docket takes one. Once a job
## has been paid for (CrewFunds) it's over, and there are new offers. None is for the
## place the ship is at.
##
## Authority: the host picks the offers when the session starts and owns `state`.
## It sends the whole of it as a reliable RPC on every change, and to a peer when
## it connects. Contracts travel as ids, because every peer has the same catalog
## (ContractDef). check() works from what EngineSystem and ShipState replicate, so
## every peer gets the same answer without it being sent.

## The state changed, on every peer.
signal changed
## The crew took the contract with this id, or gave it up or was paid for it (""), on
## every peer.
signal taken_changed(id: String)

## Whether the ship, as it is now, can fly a contract.
enum Reach { IN_RANGE, FUEL_STOP, TOO_FAR, NO_THRUST, HERE }

const REACH_NAMES := {
	Reach.IN_RANGE: "in range",
	Reach.FUEL_STOP: "in range with a fuel stop",
	Reach.TOO_FAR: "too far",
	Reach.NO_THRUST: "no thrust",
	Reach.HERE: "already there",
}
const MIN_OFFERS := 4
const MAX_OFFERS := 5
const NOTHING := {"offers": [], "showing": "", "taken": ""}

## Replicated from the host. "offers" holds contract ids in order, "showing" is one
## of them, and "taken" is one of them or "".
var state := NOTHING.duplicate(true)

var _catalog: Array[ContractDef] = ContractDef.load_catalog()
# The offers to start with, from --contracts. Empty picks them at random.
var _start_offers: Array[String] = []


func _ready() -> void:
	add_to_group("contract_board")
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(func(_reason: String) -> void: _set_state(NOTHING))


static func find(tree: SceneTree) -> ContractBoard:
	return tree.get_first_node_in_group("contract_board") as ContractBoard


## The offers of sessions this peer hosts, instead of random ones. For tests, so
## any number goes. After a payout they're on offer again, but for those at the place the
## ship is at. With none left the offers are random. Call it before hosting.
func set_start(ids: PackedStringArray) -> void:
	_start_offers.clear()
	for id in ids:
		if contract(id) == null:
			push_warning("Unknown contract '%s'. Known: %s" % [id,
				", ".join(_catalog.map(func(def: ContractDef) -> String: return def.id))])
		elif not id in _start_offers:
			_start_offers.append(id)


# --- What's on offer -------------------------------------------------------------

func catalog() -> Array[ContractDef]:
	return _catalog


## The contract with this id, or null.
func contract(id: String) -> ContractDef:
	for def in _catalog:
		if def.id == id:
			return def
	return null


func offers() -> Array[ContractDef]:
	var defs: Array[ContractDef] = []
	for id: String in state.offers:
		defs.append(contract(id))
	return defs


## The offer being looked at. Null outside a session.
func showing() -> ContractDef:
	return contract(state.showing)


## The contract the crew is on, or null.
func taken() -> ContractDef:
	return contract(state.taken)


## What the ship can do with a contract from where it is now, or during a trip from
## where it left: "reach" (a Reach), "route" (see StarMap) and its "parsecs", "stops"
## (the places it must refuel at), "gas" the trip uses, "flying" (its minutes on the way)
## and "minutes", with handling too. With no thrust, gas is 0 and minutes INF. The route
## is the shortest in reach, or the shortest of all if none is. For the taken contract it's
## the crew's course, once that ends there (StarChart). For the contract being flown, all
## but the route is about what's left.
func check(def: ContractDef) -> Dictionary:
	var engines := EngineSystem.find(get_tree())
	var map := ShipState.MAP
	var ship := ShipState.find(get_tree())
	if ship.is_travelling() and def.id == ship.contract_id:
		return _check_rest(def, ship, engines)
	var routes := map.routes(ship.measured_from(), def.place)
	var chart := StarChart.find(get_tree())
	if def.id == state.taken and not ship.is_travelling() and chart.leads_to(def.place):
		routes = [chart.course]
	var trip := {"reach": Reach.NO_THRUST, "route": routes[0], "parsecs": map.parsecs(routes[0]),
		"stops": PackedStringArray(), "gas": 0.0, "flying": INF, "minutes": INF}
	if routes[0].size() == 1:
		# On the way it has left, but it could still go back.
		return trip.merged({"reach": Reach.IN_RANGE if ship.is_travelling() else Reach.HERE,
			"flying": 0.0, "minutes": def.handling_minutes}, true)
	if engines == null or engines.thrust() <= 0.0:
		return trip
	trip.reach = Reach.TOO_FAR
	for route in routes:
		var plan := map.plan(route, engines.fuel_range(), engines.full_range())
		if plan.reached:
			trip.reach = Reach.FUEL_STOP if plan.stops else Reach.IN_RANGE
			trip.route = route
			trip.parsecs = map.parsecs(route)
			trip.stops = plan.stops
			break
	trip.gas = engines.trip_gas(trip.parsecs)
	trip.flying = engines.trip_minutes(trip.route)
	trip.minutes = trip.flying + def.handling_minutes
	return trip


## The rest of the trip the ship is on.
func _check_rest(def: ContractDef, ship: ShipState, engines: EngineSystem) -> Dictionary:
	var parsecs := ship.trip_parsecs() - ship.covered_now()
	var plan := ShipState.MAP.plan(ship.route, engines.fuel_range(), engines.full_range(), ship.covered_now())
	var reach := Reach.TOO_FAR
	if engines.thrust() <= 0.0:
		reach = Reach.NO_THRUST
	elif plan.reached:
		reach = Reach.FUEL_STOP if plan.stops else Reach.IN_RANGE
	var flying := engines.trip_minutes(ship.route, ship.covered_now())
	return {"reach": reach, "route": ship.route, "parsecs": parsecs, "stops": plan.stops,
		"gas": engines.trip_gas(parsecs), "flying": flying, "minutes": flying + def.handling_minutes}


## For logs, for example "recycler,goats,window,beacon showing goats taken none:
## 27.0 gas 26.0 min in range".
func describe() -> String:
	var text := "%s showing %s taken %s" % [",".join(state.offers) if state.offers else "none",
		state.showing if state.showing else "none", state.taken if state.taken else "none"]
	var def := showing()
	if def == null:
		return text
	var trip := check(def)
	return "%s: %.1f gas %.1f min %s" % [text, trip.gas, trip.minutes, REACH_NAMES[trip.reach]]


# --- Host --------------------------------------------------------------------------

## Host only, once the engines have started: puts up the session's offers.
func host_start() -> void:
	_send_new_offers()


## Host only. The contract the crew has taken is done and paid for (CrewFunds): puts up
## new offers, from where the ship is.
func host_finish() -> void:
	if _is_host() and state.taken != "":
		_send_new_offers()


func _send_new_offers() -> void:
	var ids := _start_offers.filter(func(id: String) -> bool: return not _is_here(contract(id)))
	if ids.is_empty():
		ids = pick_offers()
	_send({"offers": ids, "showing": ids[0], "taken": ""})


## Whether a contract goes to the place the ship is at.
func _is_here(def: ContractDef) -> bool:
	return def.place == ShipState.find(get_tree()).place


## Four or five different contracts in a random order, one of them gentle and in
## range of the ship as it is. If none is, the nearest gentle one stands in. None is for
## the place the ship is at.
func pick_offers() -> Array[String]:
	var pool := _catalog.filter(func(def: ContractDef) -> bool: return not _is_here(def))
	var gentle := pool.filter(func(def: ContractDef) -> bool: return def.is_gentle())
	var near := gentle.filter(func(def: ContractDef) -> bool: return check(def).reach == Reach.IN_RANGE)
	if near.is_empty():
		gentle.sort_custom(func(a: ContractDef, b: ContractDef) -> bool: return check(a).parsecs < check(b).parsecs)
		near = [gentle[0]]
	var sure: ContractDef = near.pick_random()
	var others := pool.filter(func(def: ContractDef) -> bool: return def != sure)
	others.shuffle()
	var ids: Array[String] = [sure.id]
	for def: ContractDef in others.slice(0, randi_range(MIN_OFFERS, MAX_OFFERS) - 1):
		ids.append(def.id)
	ids.shuffle()
	return ids


## Host only. Puts the crew on a contract that's on offer. False if it isn't, or if
## the crew already has one. It doesn't check the range: whoever calls it decides.
func host_take(id: String) -> bool:
	if not _is_host() or state.taken != "" or not id in state.offers:
		return false
	_send(state.merged({"taken": id}, true))
	return true


## Host only. Gives up the contract the crew has taken. False if there's none.
func host_give_up() -> bool:
	if not _is_host() or state.taken == "":
		return false
	_send(_without_here(state.merged({"taken": ""}, true)))
	return true


## Host only. After a tow: swaps the offers for the place the ship is now at.
func host_swap_here() -> void:
	if _is_host():
		_send(_without_here(state))


## What a save keeps of this. host_restore() takes it back.
func saved_state() -> Dictionary:
	return state.duplicate(true)


## Host only, after ShipState's own. Puts back what saved_state() gave, with the job the ship
## has arrived for, if any. Contracts that no longer exist make way for others. False, with
## nothing changed, if there were none.
func host_restore(saved: Dictionary) -> bool:
	var offers: Variant = saved.get("offers")
	if not _is_host() or not offers is Array:
		return false
	var ids: Array[String] = []
	for id: Variant in offers:
		if id is String and not id in ids:
			ids.append(id)
	var ship := ShipState.find(get_tree())
	var job: Variant = ship.contract_id if ship.has_arrived() else saved.get("taken")
	if not job is String or contract(job) == null or not ship.has_arrived() and _is_here(contract(job)):
		job = ""
	if job != "" and not job in ids:
		ids.append(job)
	var to := {"offers": ids, "showing": "", "taken": job}
	# At the end of a trip, one for the same place stays until the crew is paid.
	if not ship.has_arrived() or ids.any(func(id: String) -> bool: return contract(id) == null):
		to = _without_here(to)
	to.offers = to.offers.filter(func(id: String) -> bool: return contract(id) != null)
	if to.offers.is_empty():
		return false
	var shown: Variant = saved.get("showing")
	to.showing = shown if shown is String and shown in to.offers else to.offers[0]
	_send(to)
	return true


## `from` with other contracts for those at the place the ship is at, or that don't exist (a
## save's), gentle ones first, so that there still is one. The one that's taken stays.
func _without_here(from: Dictionary) -> Dictionary:
	var spare := _catalog.filter(func(def: ContractDef) -> bool: return not _is_here(def) and not def.id in from.offers)
	spare.shuffle()
	spare = spare.filter(func(def: ContractDef) -> bool: return def.is_gentle()) \
		+ spare.filter(func(def: ContractDef) -> bool: return not def.is_gentle())
	var to := from.duplicate(true)
	for i: int in to.offers.size():
		var id: String = to.offers[i]
		if id == to.taken or contract(id) != null and not _is_here(contract(id)) or spare.is_empty():
			continue
		to.offers[i] = spare.pop_front().id
		if to.showing == id:
			to.showing = to.offers[i]
	return to


## Host only. Shows the next offer (1) or the one before (-1), round and round. It's
## a step and not an id, so two quick presses under latency count twice. Players ask
## for it at the terminal (ContractTerminal), which checks who is using it.
func host_step(by: int) -> void:
	if not _is_host() or state.offers.is_empty() or by == 0:
		return
	var at: int = state.offers.find(state.showing) + signi(by)
	_send(state.merged({"showing": state.offers[posmod(at, state.offers.size())]}, true))


func _is_host() -> bool:
	return multiplayer.is_server() and Network.is_in_session()


func _send(to: Dictionary) -> void:
	_apply_state.rpc(to)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, state)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(to: Dictionary) -> void:
	_set_state(to)
	print("[contracts] %s" % describe())


func _set_state(to: Dictionary) -> void:
	var was: String = state.taken
	state = to.duplicate(true)
	changed.emit()
	if state.taken != was:
		taken_changed.emit(state.taken)
