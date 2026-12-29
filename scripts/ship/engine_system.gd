class_name EngineSystem
extends Node
## The ship's engines: up to three fuel cells of gas and four thruster bays, each
## fed by a hose the crew plugs in by hand. A thruster runs when it's fitted, a hose
## is in its port, its lever is on and there's gas. Only travelling uses gas
## (ShipState), so running with the ship parked costs nothing. A stopped thruster isn't
## a ship failure: it only shows on the bay's lamp.
##
## Authority: the host owns `state` (the Dictionary EngineView describes) and sends
## the whole of it as a reliable RPC on every change, and to a peer when it
## connects. Which hose is in which port isn't sent here, because the hoses are
## Items (FuelHose) and carry that themselves. The host works "hose" and "on" out
## from what its ports hold. Every peer draws the hoses where it sees the items, so
## the local player's own predicted actions show at once, and a thruster starts
## when the host says so.
##
## On the way, the host burns gas with every parsec and sends how much is left whenever
## it sends the trip, at least once a second. Clients count down from there at the ship's
## speed, but never to nothing: only the host decides that the tank is empty.

## Everything a thruster does, from the worst kind to the best, which is also how they're
## priced. Gas is per parsec. Placeholder numbers.
const THRUSTERS := {
	"scrap": {"gas": 3.0, "thrust": 1.0},
	"standard": {"gas": 2.5, "thrust": 2.0},
	"efficient": {"gas": 1.2, "thrust": 1.5},
	"heavy": {"gas": 6.0, "thrust": 5.0},
}
## How long each leg of a trip takes: this times its parsecs over the thrust, and at
## least the minimum. Placeholder numbers.
const MINUTES_PER_PARSEC := 1.0
const MIN_LEG_MINUTES := 4.0
## Clients: the least gas they count down to, and the longest they count without news.
const TRACE := 0.01
const MAX_LEAD_S := 2.0
## The tanks are drawn in steps of this much gas, because redrawing them every frame
## would redraw every shadow near them.
const DRAWN_STEP := 0.5

## Replicated from the host. See EngineView.
var state := {}

var _ports: Array[HoseSocket] = []
var _shown := []
# How a session starts, from --engine-preset and --fuel. Fuel below 0 means full.
var _start_preset := "day-one"
var _start_fuel := -1.0
# Host: the session's hoses are in place.
var _started := false
# Clients: the gas in the host's last word on it, and when that came.
var _told_fuel := 0.0
var _told_ms := 0

@onready var _view: EngineView = get_tree().get_first_node_in_group("engine_view")


func _ready() -> void:
	add_to_group("engine_system")
	for i in EngineView.BAYS:
		var bay := _view.bays[i]
		var port := HoseSocket.new()
		port.setup_port(self, i, Transform3D(Basis(Vector3.UP, PI), bay.to_global(bay.port)))
		add_child(port)
		_ports.append(port)
		var lever := EngineLever.new()
		lever.setup(self, i, port.transform)
		add_child(lever)
		var reel := HoseSocket.new()
		reel.setup_reel(i, Transform3D(Basis.IDENTITY, _view.rack.to_global(HoseRack.reel(i))))
		add_child(reel)
	multiplayer.peer_connected.connect(_on_peer_connected)
	ShipUpgrades.find(get_tree()).changed.connect(_on_upgrades_changed)
	Network.session_ended.connect(func(_reason: String) -> void: reset())
	reset()


static func find(tree: SceneTree) -> EngineSystem:
	return tree.get_first_node_in_group("engine_system") as EngineSystem


## How sessions this peer hosts start. Call it before hosting.
func set_start(preset: String, fuel: float) -> void:
	if EngineView.PRESETS.has(preset):
		_start_preset = preset
	else:
		push_warning("Unknown engine preset '%s'. Known: %s" % [preset, ", ".join(EngineView.PRESETS.keys())])
	_start_fuel = fuel
	reset()


## Back to how a session starts, on this peer only.
func reset() -> void:
	_started = false
	state = EngineView.PRESETS[_start_preset].duplicate(true)
	if _start_fuel >= 0.0:
		state.fuel = minf(_start_fuel, state.cells * EngineView.CELL)
	_note_fuel()
	_show()


# --- What the engines can do ---------------------------------------------------

func is_running(bay: int) -> bool:
	return EngineView.is_running(state, bay)


func has_thruster(bay: int) -> bool:
	return state.bays[bay].type != ""


## Gas used per parsec by everything that's running.
func gas_per_parsec() -> float:
	return _gas_for(range(EngineView.BAYS).filter(is_running))


func thrust() -> float:
	var sum := 0.0
	for i in EngineView.BAYS:
		if is_running(i):
			sum += THRUSTERS[state.bays[i].type].thrust
	return sum


## The gas these bays use per parsec together. Every number about gas comes from here,
## so a bonus or a penalty on a trip's gas (#128) belongs here and nowhere else.
func _gas_for(bays: Array) -> float:
	return bays.reduce(func(sum: float, bay: int) -> float: return sum + THRUSTERS[state.bays[bay].type].gas, 0.0)


## How far the gas lasts, in parsecs. 0 when nothing runs.
func fuel_range() -> float:
	var use := gas_per_parsec()
	return state.fuel / use if use > 0.0 else 0.0


## How far a full tank would last, in parsecs. 0 when nothing runs.
func full_range() -> float:
	var use := gas_per_parsec()
	return capacity() / use if use > 0.0 else 0.0


## How far some gas would last on the one fitted thruster that uses the least, whether
## it's running or not. 0 if none is fitted.
func thriftiest_range(gas: float) -> float:
	var best := 0.0
	for i in EngineView.BAYS:
		if has_thruster(i):
			best = maxf(best, gas / _gas_for([i]))
	return best


## The bay a thruster of this kind would go in: an empty one, or else the one with the worst
## thruster that's worse than it. -1 if there's none. The ship always keeps a thruster as
## thrifty as its thriftiest one, so nothing it buys can strand it somewhere it got to.
func bay_for(type: String) -> int:
	var kinds := THRUSTERS.keys()
	var best := -1
	for i in EngineView.BAYS:
		if not has_thruster(i):
			return i
		var rank := kinds.find(state.bays[i].type)
		if rank < kinds.find(type) and _stays_thrifty(i, type) \
				and (best < 0 or rank < kinds.find(state.bays[best].type)):
			best = i
	return best


## Whether the ship's thriftiest thruster is still as good with this kind in this bay.
func _stays_thrifty(bay: int, type: String) -> bool:
	var now: float = THRUSTERS[state.bays[bay].type].gas
	for i in EngineView.BAYS:
		if i != bay and has_thruster(i) and THRUSTERS[state.bays[i].type].gas <= now:
			return true
	return THRUSTERS[type].gas <= now


## Why a thruster of this kind can't be fitted, or "".
func fit_problem(type: String) -> String:
	if bay_for(type) >= 0:
		return ""
	var kinds := THRUSTERS.keys()
	for bay: Dictionary in state.bays:
		if kinds.find(bay.type) < kinds.find(type):
			return "the ship has to keep its thriftiest thruster"
	return "every bay has one as good"


## What filling the tank costs, in crew funds. A crew with less pays what it has.
func fill_price() -> int:
	return roundi((capacity() - state.fuel) * Shop.item("gas").price)


## How much gas the fitted cells hold when full.
func capacity() -> float:
	return state.cells * EngineView.CELL


## Gas a trip uses with what's running now.
func trip_gas(parsecs: float) -> float:
	return parsecs * gas_per_parsec()


## How long one leg takes with what's running now. INF when nothing runs. Every number
## about time and speed comes from here, so a bonus or a penalty on a trip's time (#128)
## belongs here and nowhere else.
func leg_minutes(parsecs: float) -> float:
	var power := thrust()
	return maxf(MINUTES_PER_PARSEC * parsecs / power, MIN_LEG_MINUTES) if power > 0.0 else INF


## How long a route on the star map takes with what's running now, or what's left of it
## after `covered` parsecs. INF when nothing runs.
func trip_minutes(route: PackedStringArray, covered := 0.0) -> float:
	if thrust() <= 0.0:
		return INF
	var sum := 0.0
	var ahead := ShipState.MAP.left(route, covered)
	var legs := ShipState.MAP.legs(route)
	for i in legs.size():
		sum += leg_minutes(legs[i].parsecs) * ahead[i] / legs[i].parsecs
	return sum


## For logs, for example "40/40 gas; 1 scrap hose on running; 2 empty; ...".
func describe() -> String:
	var parts := PackedStringArray(["%.1f/%.0f gas" % [state.fuel, state.cells * EngineView.CELL]])
	for i in EngineView.BAYS:
		var bay: Dictionary = state.bays[i]
		parts.append("%d empty" % (i + 1) if bay.type == "" else "%d %s %s %s %s" % [i + 1, bay.type,
			"hose" if bay.hose else "no-hose", "on" if bay.on else "off", "running" if is_running(i) else "stopped"])
	parts.append("use %.1f thrust %.1f range %.1f" % [gas_per_parsec(), thrust(), fuel_range()])
	return "; ".join(parts)


## For logs: which thrusters this peer shows running, and where it draws each hose,
## for example "running 1, hoses bay1 reel hand reel".
func describe_shown() -> String:
	var running := PackedStringArray()
	for i in EngineView.BAYS:
		if EngineView.is_running(_view.state, i):
			running.append(str(i + 1))
	var hoses := PackedStringArray()
	for bay in _view.hoses:
		hoses.append("reel" if bay == EngineView.ON_REEL else "hand" if bay == EngineView.IN_HAND else "bay%d" % (bay + 1))
	return "running %s, hoses %s" % [",".join(running) if running else "none", " ".join(hoses)]


# --- Host --------------------------------------------------------------------------

## Host only, once the session's items are spawned and its upgrades are fitted:
## fills every cell (or as --fuel says) and plugs in the hoses that start that way.
## The others wait on their reels.
func host_start() -> void:
	state.cells = _cells()
	state.fuel = capacity() if _start_fuel < 0.0 else minf(_start_fuel, capacity())
	for hose: Item in get_tree().get_nodes_in_group("items"):
		if hose is FuelHose and state.bays[hose.number - 1].hose:
			hose.host_secure(_ports[hose.number - 1])
	_started = true
	_apply_state.rpc(state)


## What the session started with, or more if they've been bought since.
func _cells() -> int:
	return maxi(EngineView.PRESETS[_start_preset].cells, ShipUpgrades.find(get_tree()).fuel_cells())


## Host: a fuel cell fitted during a session comes empty, and one taken out takes
## the gas that no longer fits.
func _on_upgrades_changed() -> void:
	if not _started or not multiplayer.is_server() or not Network.is_in_session() or state.cells == _cells():
		return
	state.cells = _cells()
	state.fuel = minf(state.fuel, capacity())
	_apply_state.rpc(state)


## Host only. Fills every cell, at a place with fuel (ShipState, Shop) or after a tow. The
## crew pays for it, or gives what it has.
func host_refuel() -> void:
	if not _started or not multiplayer.is_server() or not Network.is_in_session() or state.fuel >= capacity():
		return
	var price := fill_price()
	state.fuel = capacity()
	_apply_state.rpc(state)
	CrewFunds.find(get_tree()).host_charge(price)


## Host only. Fits a thruster in bay_for() this kind. In place of another one, it takes over
## the hose and the lever as they are. False if there's no bay for it.
func host_fit_thruster(type: String) -> bool:
	var bay := bay_for(type)
	if not _started or not multiplayer.is_server() or not Network.is_in_session() or bay < 0:
		return false
	state.bays[bay].type = type
	_apply_state.rpc(state)
	return true


## What a save keeps of this. host_restore() takes it back. The cells are ShipUpgrades'.
func saved_state() -> Dictionary:
	return {"thrusters": state.bays.map(func(bay: Dictionary) -> String: return bay.type), "fuel": state.fuel}


## Host only, after ShipUpgrades' own. Puts back what saved_state() gave. A hose in a bay
## that's now empty goes back to its reel. False, with nothing changed, if it isn't that.
func host_restore(saved: Dictionary) -> bool:
	var types: Variant = saved.get("thrusters")
	var fuel: Variant = saved.get("fuel")
	if not _started or not multiplayer.is_server() or not Network.is_in_session() \
			or not types is Array or types.size() != EngineView.BAYS \
			or not types.all(func(type: Variant) -> bool: return type is String and (type == "" or THRUSTERS.has(type))) \
			or types.all(func(type: String) -> bool: return type == "") \
			or not (fuel is float or fuel is int) or not is_finite(fuel) or fuel < 0.0:
		return false
	for i in EngineView.BAYS:
		state.bays[i].type = types[i]
		var hose := _ports[i].host_occupant() as FuelHose
		if types[i] == "" and hose:
			hose.host_secure(hose.reel())
	state.fuel = minf(fuel, capacity())
	_apply_state.rpc(state)
	return true


## What a save keeps of the thrusters' levers. host_set_levers() takes it back.
func saved_levers() -> Array:
	return state.bays.map(func(bay: Dictionary) -> bool: return bay.on)


## Host only, once the hoses are where they were: a lever is on if it's on in this list and
## its hose is in.
func host_set_levers(on: Array) -> void:
	if not _started or not multiplayer.is_server() or not Network.is_in_session() or on.size() != EngineView.BAYS:
		return
	for i in EngineView.BAYS:
		state.bays[i].hose = _ports[i].host_occupant() != null
		state.bays[i].on = state.bays[i].hose and on[i] is bool and on[i]
	_apply_state.rpc(state)


## Host only. Burns the gas for this many parsecs, or for as many as there's gas for, and
## returns how many that was. It doesn't send it: ShipState calls host_send_fuel().
func host_burn(parsecs: float) -> float:
	var far := fuel_range()
	if far <= parsecs:
		state.fuel = 0.0
		return far
	state.fuel -= trip_gas(parsecs)
	return parsecs


## Host only. Tells everyone how much gas is left.
func host_send_fuel() -> void:
	_apply_fuel.rpc(state.fuel)


func _physics_process(_delta: float) -> void:
	if not _started or not multiplayer.is_server() or not Network.is_in_session():
		return
	var changed := false
	for i in EngineView.BAYS:
		var bay: Dictionary = state.bays[i]
		var plugged := _ports[i].host_occupant() != null
		if plugged != bay.hose:
			# Plugging a hose in starts the thruster, and taking it out stops it.
			bay.hose = plugged
			bay.on = plugged
			changed = true
	if changed:
		_apply_state.rpc(state)


## Ask the host to turn a thruster's lever. Safe to call on any peer.
func request_lever(bay: int, on: bool) -> void:
	if multiplayer.is_server():
		_rpc_lever(bay, on)
	else:
		_rpc_lever.rpc_id(1, bay, on)


@rpc("any_peer", "reliable")
func _rpc_lever(bay: int, on: bool) -> void:
	if not multiplayer.is_server() or not Network.is_in_session() or bay < 0 or bay >= EngineView.BAYS:
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	var player := Player.find(get_tree(), peer)
	if player == null or not state.bays[bay].hose \
			or player.global_position.distance_to(_ports[bay].global_position) > Item.HOST_REACH:
		print("[engine] denied lever %d for %d" % [bay + 1, peer])
		return
	if state.bays[bay].on != on:
		state.bays[bay].on = on
		_apply_state.rpc(state)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, state)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(to: Dictionary) -> void:
	state = to.duplicate(true)
	_note_fuel()
	print("[engine] %s" % describe())


@rpc("authority", "reliable")
func _apply_fuel(fuel: float) -> void:
	state.fuel = fuel
	_note_fuel()


func _note_fuel() -> void:
	_told_fuel = state.fuel
	_told_ms = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if Network.is_in_session() and not multiplayer.is_server():
		_count_down()
	_show()


## Clients: the gas now, from the host's last word and the ship's speed since.
func _count_down() -> void:
	var ship := ShipState.find(get_tree())
	if ship == null or ship.speed <= 0.0:
		state.fuel = _told_fuel
		return
	var age: float = (Time.get_ticks_msec() - _told_ms) / 1000.0 + Network.pings_ms.get(1, 0) / 2000.0
	state.fuel = maxf(_told_fuel - trip_gas(ship.speed * minf(age, MAX_LEAD_S)), minf(_told_fuel, TRACE))


## Draws the replicated state, with each hose where this peer sees its item.
func _show() -> void:
	var to := state.duplicate(true)
	# Any gas at all still shows, because it keeps a thruster running.
	to.fuel = maxf(floorf(state.fuel / DRAWN_STEP) * DRAWN_STEP, minf(state.fuel, TRACE))
	var hoses := EngineView.hoses_in(state)
	if Network.is_in_session():
		hoses.fill(EngineView.ON_REEL)
		for bay: Dictionary in to.bays:
			bay.hose = false
		for hose: Item in get_tree().get_nodes_in_group("items"):
			if not hose is FuelHose:
				continue
			var socket := ItemSocket.find(get_tree(), hose.socket_name()) as HoseSocket if hose.state() == Item.State.SECURED else null
			if socket == null or hose.is_winding():
				hoses[hose.number - 1] = EngineView.IN_HAND
			elif socket.bay >= 0:
				hoses[hose.number - 1] = socket.bay
				to.bays[socket.bay].hose = true
	if [to, hoses] != _shown:
		_shown = [to, hoses]
		_view.show_state(to, hoses)
		for port in _ports:
			port.update_solid()
		get_tree().call_group("engine_levers", "update_solid")
