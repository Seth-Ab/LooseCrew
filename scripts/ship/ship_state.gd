class_name ShipState
extends Node
## Where the ship is: parked at a place on the star map (MAP), travelling a route to the
## taken contract's place, arrived there or docked there. The interior never moves. This is all there
## is of the ship's own motion, and what shows it (the console, the window) reads it
## from here.
##
## The lever on the pilot's desk (FlightLever) starts a trip along the course the crew
## plotted on the star chart (StarChart), which must end at the job's place. Its speed on each leg is the leg's length over
## EngineSystem.leg_minutes(), worked out every tick, so it follows the running
## thrusters, and it burns their gas as it goes. With none running, or no gas left, the
## ship stops where it is, and it's still on its way. Every place with fuel it passes or
## arrives at fills the tank. DOCK_S after arriving it docks by itself. Until then the
## docket is locked on the clip (DocketClip). Handing it in pays the crew (CrewFunds) and
## parks the ship, and the next trip starts from there.
##
## A ship that can't help itself any more can have a tow, from the same lever, to the
## nearest place with fuel (tow_place()), where it fills the tank. It costs money
## (tow_price()), but a crew that has less pays what it has, so nobody stays stranded. It
## takes no time, which is a placeholder. The job stays taken, and if the tow ends at the job's place the ship has arrived.
##
## Authority: the host owns all of it. It sends it as a reliable RPC on every change,
## once a second besides, and to a peer when it connects. Clients extrapolate the
## distance covered in between, like the cabin air (LifeSupport).

## The phase, the contract, the place or the speed changed, on every peer. Not sent for progress.
signal changed
## The host won't let this player leave or call a tow, and why. Only on that player's peer.
signal refused(why: String)

enum Phase { PARKED, TRAVELLING, ARRIVED, DOCKED }

const MAP: StarMap = preload("res://assets/star_map.tres")
const PHASE_NAMES := ["parked", "travelling", "arrived", "docked"]
## How long docking takes after arriving, in seconds.
const DOCK_S := 5.0
## Seconds between updates when nothing changes.
const RESYNC_INTERVAL_S := 1.0
const MAX_LEAD_S := 2.0
## A leg is over this many parsecs before its end, so rounding never leaves the ship dry
## a hair short of a place it had the gas for.
const CLOSE_ENOUGH := 0.0001

## Host only. Trips go this many times faster. Set by --travel-scale, for tests.
static var travel_scale := 1.0

## Replicated from the host.
var phase := Phase.PARKED
## The contract being flown, or "" while parked.
var contract_id := ""
## The place the ship is at, or "" while travelling.
var place := MAP.start
## The places along the trip, from where it left to where it goes. MAP.legs() has its
## lanes. It stays after arriving, and it's empty while parked.
var route := PackedStringArray()
## In parsecs per second, with --travel-scale in it. 0 unless the ship is moving.
var speed := 0.0

# Parsecs covered. Host: now. Clients: at the last update (see covered_now()).
var _covered := 0.0
var _sample_ms := 0
# The host's travel_scale, for the time left.
var _scale := 1.0
var _resync_timer := 0.0  # Host only.
var _docking_s := 0.0  # Host only: since arriving.


## Here and not in _ready(), so that nodes before this one find it in theirs.
func _enter_tree() -> void:
	add_to_group("ship_state")


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	ContractBoard.find(get_tree()).taken_changed.connect(_on_taken_changed)
	Network.session_ended.connect(func(_reason: String) -> void: _set_state(Phase.PARKED, "", 0.0, 0.0, MAP.start, [], 1.0))


static func find(tree: SceneTree) -> ShipState:
	return tree.get_first_node_in_group("ship_state") as ShipState


# --- For everyone, on every peer ---------------------------------------------------

## On the way, whether it's moving or stopped for lack of thrust.
func is_travelling() -> bool:
	return phase == Phase.TRAVELLING


## Whether it's at the end of its trip, docked or not yet.
func has_arrived() -> bool:
	return phase == Phase.ARRIVED or phase == Phase.DOCKED


## The contract being flown, or null while parked.
func contract() -> ContractDef:
	return ContractBoard.find(get_tree()).contract(contract_id)


## Where distances count from: the place the ship is at, or left on this trip.
func measured_from() -> String:
	return route[0] if is_travelling() and route else place


## The whole trip's length. 0 while parked.
func trip_parsecs() -> float:
	return MAP.parsecs(route)


## Parsecs covered of this trip. A client never counts past the end of the leg the host's
## last word was from, because the ship may refuel or change speed there.
func covered_now() -> float:
	if multiplayer.is_server():
		return _covered
	var lead: float = (Time.get_ticks_msec() - _sample_ms) / 1000.0 + Network.pings_ms.get(1, 0) / 2000.0
	return minf(_covered + speed * minf(lead, MAX_LEAD_S), _leg_end(_covered))


## How much of the trip is done, from 0 to 1. 0 while parked.
func progress() -> float:
	return covered_now() / trip_parsecs() if route else 0.0


## Seconds until it arrives with what's running now. INF while it's stopped, 0 unless
## travelling.
func seconds_left() -> float:
	if not is_travelling():
		return 0.0
	if speed <= 0.0:
		return INF
	return EngineSystem.find(get_tree()).trip_minutes(route, covered_now()) * 60.0 / _scale


## Which leg of the route the ship is on after this many parsecs of it, from 0.
func _leg_at(covered: float) -> int:
	var ahead := MAP.left(route, covered)
	for i in ahead.size():
		if ahead[i] > 0.0:
			return i
	return ahead.size() - 1


## How far along the route the leg it's on after this many parsecs ends.
func _leg_end(covered: float) -> float:
	return MAP.parsecs(route.slice(0, _leg_at(covered) + 2))


## Whether what's left of the trip can be done on the gas aboard, with what's running
## now and the fuel on the way. True unless travelling.
func will_reach() -> bool:
	if not is_travelling():
		return true
	var engines := EngineSystem.find(get_tree())
	return MAP.plan(route, engines.fuel_range(), engines.full_range(), covered_now()).reached


## Seconds until it's out of the rocky lane it's in, at this speed. INF while it's
## stopped there, and 0 if it isn't in one.
func rocks_left() -> float:
	if not is_travelling():
		return 0.0
	var end := 0.0
	for leg in MAP.legs(route):
		end += leg.parsecs
		if covered_now() < end:
			if not leg.rocks:
				return 0.0
			return (end - covered_now()) / speed if speed > 0.0 else INF
	return 0.0


## Why the ship can't leave, or "". Every peer works it out from replicated state.
func leave_problem() -> String:
	match phase:
		Phase.TRAVELLING:
			return "the ship is already on its way"
		Phase.ARRIVED:
			return "the ship has already arrived"
		Phase.DOCKED:
			return "hand in the docket at the contract terminal first"
	var lift := CargoLift.find(get_tree())
	if lift and lift.leave_problem() != "":
		return lift.leave_problem()
	var board := ContractBoard.find(get_tree())
	var def := board.taken()
	if def == null:
		return "no docket on the clip"
	var chart := StarChart.find(get_tree())
	var plotted := chart.leads_to(def.place)
	match board.check(def).reach:
		ContractBoard.Reach.NO_THRUST:
			return "no thrust, start a thruster first"
		ContractBoard.Reach.TOO_FAR:
			return "not enough gas for this course" if plotted else "too far for this ship"
		ContractBoard.Reach.HERE:
			return "the ship is already there"
	if chart.course.size() < 2:
		return "plot a course on the star chart first"
	return "" if plotted else "the course doesn't end at %s" % def.place_name()


## Whether the ship can't go on by itself, on any peer. On its way that's with no gas
## left. Parked at a place without fuel, it's when not even its thriftiest thruster gets
## it to fuel, or to any job on offer: it only flies to those.
func needs_tow() -> bool:
	var engines := EngineSystem.find(get_tree())
	if is_travelling():
		return engines.state.fuel <= 0.0
	if MAP.has_fuel(place):
		return false
	var far := engines.thriftiest_range(engines.state.fuel)
	if not StarMap._covers(far, MAP.nearest_fuel(place).parsecs):
		return true
	var full := engines.thriftiest_range(engines.capacity())
	for def in ContractBoard.find(get_tree()).offers():
		for way in MAP.routes(place, def.place):
			if way.size() > 1 and MAP.plan(way, far, full).reached:
				return false
	return true


## Where a tow would take the ship: the nearest place with fuel, back or ahead.
func tow_place() -> String:
	if not is_travelling():
		return MAP.nearest_fuel(place).place
	var leg := _leg_at(covered_now())
	var end := _leg_end(covered_now())
	var back := MAP.nearest_fuel(route[leg])
	var ahead := MAP.nearest_fuel(route[leg + 1])
	var to_back: float = back.parsecs + covered_now() - (end - MAP.legs(route)[leg].parsecs)
	return back.place if to_back <= ahead.parsecs + end - covered_now() else ahead.place


## What a tow would cost now, with the gas it fills the tank with: never more than the
## crew has.
func tow_price() -> int:
	return CrewFunds.find(get_tree()).can_pay(Shop.item("tow").price + EngineSystem.find(get_tree()).fill_price())


## Why there's no tow, or "". Every peer works it out from replicated state.
func tow_problem() -> String:
	if has_arrived():
		return "hand in the docket at the contract terminal first"
	var lift := CargoLift.find(get_tree())
	if lift and lift.leave_problem() != "" and needs_tow():
		return lift.leave_problem()
	return "" if needs_tow() else "the ship doesn't need a tow"


## For logs, for example "parked at yard" or "travelling inspector 5.20/20.0 parsecs,
## speed 0.6667, 22.2 s left on berth>lantern>yard".
func describe() -> String:
	if phase == Phase.PARKED:
		return "parked at %s" % place
	return "%s %s %.2f/%.1f parsecs, speed %.4f, %.1f s left on %s" % [PHASE_NAMES[phase], contract_id,
		covered_now(), trip_parsecs(), speed, seconds_left(), ">".join(route)]


## Whether the lever calls a tow now. Leaving comes first: a crew that can still fly the
## job on the clip may.
func offers_tow() -> bool:
	return tow_problem() == "" and leave_problem() != ""


## Asks the host to leave for the taken contract's place. Safe to call on any peer.
func request_leave() -> void:
	if multiplayer.is_server():
		_rpc_leave()
	else:
		_rpc_leave.rpc_id(1)


## Asks the host for a tow. Safe to call on any peer. It isn't the same request as
## leaving, so a second player pulling the lever after a tow doesn't send the ship off.
func request_tow() -> void:
	if multiplayer.is_server():
		_rpc_tow()
	else:
		_rpc_tow.rpc_id(1)


# --- Host --------------------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_leave() -> void:
	if not _host_lets_pull(leave_problem):
		return
	var way := StarChart.find(get_tree()).course
	_send(Phase.TRAVELLING, ContractBoard.find(get_tree()).state.taken, 0.0, _speed_on(way, 0), "", way)


@rpc("any_peer", "reliable")
func _rpc_tow() -> void:
	if not _host_lets_pull(tow_problem):
		return
	var to := tow_place()
	print("[ship] towed to %s" % to)
	CrewFunds.find(get_tree()).host_charge(Shop.item("tow").price)
	EngineSystem.find(get_tree()).host_refuel()
	if is_travelling() and to == route[-1]:
		_send(Phase.ARRIVED, contract_id, trip_parsecs(), 0.0, to, route)
	else:
		_send(Phase.PARKED, "", 0.0, 0.0, to, [])
		ContractBoard.find(get_tree()).host_swap_here()


## Host only. Docks the ship, once it has arrived. False if it hasn't, or did already.
func host_dock() -> bool:
	if not multiplayer.is_server() or not Network.is_in_session() or phase != Phase.ARRIVED:
		return false
	_send(Phase.DOCKED, contract_id, _covered, 0.0, place, route)
	return true


## What a save keeps of this. host_restore() takes it back. There's no trip in it, because
## nothing saves on the way (SaveGame).
func saved_state() -> Dictionary:
	return {"place": place, "phase": PHASE_NAMES[phase], "contract": contract_id, "route": Array(route)}


## Host only, before ContractBoard's own. Puts the ship where saved_state() says. A ship that
## had arrived for a job there still has. False, with nothing changed, for an unknown place.
func host_restore(saved: Dictionary) -> bool:
	var at: Variant = saved.get("place")
	if not multiplayer.is_server() or not Network.is_in_session() or not at is String or not at in MAP.places():
		return false
	var job: Variant = saved.get("contract")
	var def := ContractBoard.find(get_tree()).contract(job) if job is String else null
	if def == null or def.place != at or not saved.get("phase") in [PHASE_NAMES[Phase.ARRIVED], PHASE_NAMES[Phase.DOCKED]]:
		_send(Phase.PARKED, "", 0.0, 0.0, at, [])
		return true
	var way := _route_from(saved.get("route"), at)
	_send(PHASE_NAMES.find(saved.phase) as Phase, def.id, MAP.parsecs(way), 0.0, at, way)
	return true


## A saved route to this place, or the last leg of some other if the map has changed.
func _route_from(saved: Variant, to: String) -> PackedStringArray:
	var way := PackedStringArray()
	if saved is Array:
		for id: Variant in saved:
			if not id is String or id in way or way and MAP.lane(way[-1], id).is_empty():
				way.clear()
				break
			way.append(id)
	return way if way.size() > 1 and way[-1] == to else PackedStringArray([StarChart.next_places(to)[0], to])


## Whether the player who asked for this is at the lever and `why_not` gives no reason
## against it. Tells them if it does.
func _host_lets_pull(why_not: Callable) -> bool:
	if not multiplayer.is_server() or not Network.is_in_session():
		return false
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	var player := Player.find(get_tree(), peer)
	var lever: Node3D = get_tree().get_first_node_in_group("flight_lever")
	if player == null or player.global_position.distance_to(lever.global_position) > Item.HOST_REACH \
			or LifeSupport.find(get_tree()).breathing_of(peer)[0] == LifeSupport.Source.BLACKOUT:
		print("[ship] denied %d the lever" % peer)
		return false
	var problem: String = why_not.call()
	if problem != "":
		print("[ship] refused %d: %s" % [peer, problem])
		_refuse.rpc_id(peer, problem)
	return problem == ""


## What the engines make of this leg of a route now, in parsecs per second.
func _speed_on(way: PackedStringArray, leg: int) -> float:
	var length: float = MAP.legs(way)[leg].parsecs
	return length / (EngineSystem.find(get_tree()).leg_minutes(length) * 60.0) * travel_scale


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	_resync_timer += delta
	if is_travelling():
		var leg := _leg_at(_covered)
		var end := _leg_end(_covered)
		var now := _speed_on(route, leg)
		if now > 0.0:
			_covered += EngineSystem.find(get_tree()).host_burn(minf(now * delta, end - _covered))
		var passed := end - _covered <= CLOSE_ENOUGH
		if passed:
			_covered = end
			if MAP.has_fuel(route[leg + 1]):
				EngineSystem.find(get_tree()).host_refuel()
			now = _speed_on(route, _leg_at(_covered))
		if _covered >= trip_parsecs():
			_send(Phase.ARRIVED, contract_id, trip_parsecs(), 0.0, route[-1], route)
		elif passed or not is_equal_approx(now, speed):  # Clients wait at the end of a leg.
			_send(phase, contract_id, _covered, now, place, route)
	elif phase == Phase.ARRIVED:
		_docking_s += delta
		if _docking_s >= DOCK_S:
			host_dock()
	if _resync_timer >= RESYNC_INTERVAL_S:
		_send(phase, contract_id, _covered, speed, place, route)


## The job is over. It can't be given up between leaving and docking, so it has been paid.
func _on_taken_changed(id: String) -> void:
	if id == "" and phase != Phase.PARKED and multiplayer.is_server() and Network.is_in_session():
		_send(Phase.PARKED, "", 0.0, 0.0, place, [])


func _send(to: Phase, id: String, covered: float, at_speed: float, at: String, way: PackedStringArray) -> void:
	_resync_timer = 0.0
	EngineSystem.find(get_tree()).host_send_fuel()
	_apply_state.rpc(to, id, covered, at_speed, at, way, travel_scale)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, phase, contract_id, _covered, speed, place, route, travel_scale)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(to: Phase, id: String, covered: float, at_speed: float, at: String, way: PackedStringArray, scale: float) -> void:
	if _set_state(to, id, covered, at_speed, at, way, scale):
		print("[ship] %s t=%.3f" % [describe(), Time.get_unix_time_from_system()])


## True if more than the distance covered is new.
func _set_state(to: Phase, id: String, covered: float, at_speed: float, at: String, way: PackedStringArray, scale: float) -> bool:
	var is_new := to != phase or id != contract_id or at_speed != speed or at != place or way != route
	if to != phase:
		_docking_s = 0.0
	phase = to
	contract_id = id
	place = at
	route = way
	speed = at_speed
	_covered = covered
	_scale = scale
	_sample_ms = Time.get_ticks_msec()
	if is_new:
		changed.emit()
	return is_new


@rpc("authority", "call_local", "reliable")
func _refuse(why: String) -> void:
	print("[ship] can't leave: %s" % why)
	refused.emit(why)
