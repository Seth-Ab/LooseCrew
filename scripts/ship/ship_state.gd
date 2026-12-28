class_name ShipState
extends Node
## Where the ship is: parked at a place on the star map (MAP), travelling a route to the
## taken contract's place, or arrived there. The interior never moves. This is all there
## is of the ship's own motion, and what shows it (the console, the window) reads it
## from here.
##
## The lever on the pilot's desk (FlightLever) starts a trip along the
## route ContractBoard.check() picks. Its speed is the route's length over
## EngineSystem.trip_minutes(), worked out every tick, so it follows the running
## thrusters. With none running the ship stops where it is, and it's still on its way.
## Every place with fuel it passes or arrives at fills the tank. While it's travelling
## the docket is locked on the clip (DocketClip). Taking it off after arriving parks the
## ship, and the next trip starts from there.
##
## Authority: the host owns all of it. It sends it as a reliable RPC on every change,
## once a second besides, and to a peer when it connects. Clients extrapolate the
## distance covered in between, like the cabin air (LifeSupport).

## The phase, the contract, the place or the speed changed, on every peer. Not sent for progress.
signal changed
## The host won't let this player leave, and why. Only on that player's peer.
signal refused(why: String)

enum Phase { PARKED, TRAVELLING, ARRIVED }

const MAP: StarMap = preload("res://assets/star_map.tres")
const PHASE_NAMES := ["parked", "travelling", "arrived"]
## Seconds between updates when nothing changes.
const RESYNC_INTERVAL_S := 1.0
const MAX_LEAD_S := 2.0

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
var _resync_timer := 0.0  # Host only.


## Here and not in _ready(), so that nodes before this one find it in theirs.
func _enter_tree() -> void:
	add_to_group("ship_state")


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	ContractBoard.find(get_tree()).taken_changed.connect(_on_taken_changed)
	Network.session_ended.connect(func(_reason: String) -> void: _set_state(Phase.PARKED, "", 0.0, 0.0, MAP.start, []))


static func find(tree: SceneTree) -> ShipState:
	return tree.get_first_node_in_group("ship_state") as ShipState


# --- For everyone, on every peer ---------------------------------------------------

## On the way, whether it's moving or stopped for lack of thrust.
func is_travelling() -> bool:
	return phase == Phase.TRAVELLING


## The contract being flown, or null while parked.
func contract() -> ContractDef:
	return ContractBoard.find(get_tree()).contract(contract_id)


## Where distances count from: the place the ship is at, or left on this trip.
func measured_from() -> String:
	return route[0] if is_travelling() and route else place


## The whole trip's length. 0 while parked.
func trip_parsecs() -> float:
	return MAP.parsecs(route)


## Parsecs covered of this trip.
func covered_now() -> float:
	if multiplayer.is_server():
		return _covered
	var lead: float = (Time.get_ticks_msec() - _sample_ms) / 1000.0 + Network.pings_ms.get(1, 0) / 2000.0
	return minf(_covered + speed * minf(lead, MAX_LEAD_S), trip_parsecs())


## How much of the trip is done, from 0 to 1. 0 while parked.
func progress() -> float:
	return covered_now() / trip_parsecs() if route else 0.0


## Seconds until it arrives at this speed. INF while it's stopped, 0 unless travelling.
func seconds_left() -> float:
	if not is_travelling():
		return 0.0
	return (trip_parsecs() - covered_now()) / speed if speed > 0.0 else INF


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
	var board := ContractBoard.find(get_tree())
	var def := board.taken()
	if def == null:
		return "no docket on the clip"
	match board.check(def).reach:
		ContractBoard.Reach.NO_THRUST:
			return "no thrust, start a thruster first"
		ContractBoard.Reach.TOO_FAR:
			return "too far for this ship"
		ContractBoard.Reach.HERE:
			return "the ship is already there"
	return ""


## For logs, for example "parked at yard" or "travelling inspector 5.20/20.0 parsecs,
## speed 0.6667, 22.2 s left on berth>lantern>yard".
func describe() -> String:
	if phase == Phase.PARKED:
		return "parked at %s" % place
	return "%s %s %.2f/%.1f parsecs, speed %.4f, %.1f s left on %s" % [PHASE_NAMES[phase], contract_id,
		covered_now(), trip_parsecs(), speed, seconds_left(), ">".join(route)]


## Asks the host to leave for the taken contract's place. Safe to call on any peer.
func request_leave() -> void:
	if multiplayer.is_server():
		_rpc_leave()
	else:
		_rpc_leave.rpc_id(1)


# --- Host --------------------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_leave() -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	var player := Player.find(get_tree(), peer)
	var lever: Node3D = get_tree().get_first_node_in_group("flight_lever")
	if player == null or player.global_position.distance_to(lever.global_position) > Item.HOST_REACH \
			or LifeSupport.find(get_tree()).breathing_of(peer)[0] == LifeSupport.Source.BLACKOUT:
		print("[ship] denied %d the lever" % peer)
		return
	var problem := leave_problem()
	if problem != "":
		print("[ship] refused %d: %s" % [peer, problem])
		_refuse.rpc_id(peer, problem)
		return
	var board := ContractBoard.find(get_tree())
	var way: PackedStringArray = board.check(board.taken()).route
	_send(Phase.TRAVELLING, board.state.taken, 0.0, _speed_on(way), "", way)


## What the engines make of this route now, in parsecs per second.
func _speed_on(way: PackedStringArray) -> float:
	var length := MAP.parsecs(way)
	return length / (EngineSystem.find(get_tree()).trip_minutes(length) * 60.0) * travel_scale


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	_resync_timer += delta
	if is_travelling():
		var now := _speed_on(route)
		var before := _covered
		_covered += now * delta
		_refuel_between(before, _covered)
		if _covered >= trip_parsecs():
			_send(Phase.ARRIVED, contract_id, trip_parsecs(), 0.0, route[-1], route)
		elif not is_equal_approx(now, speed):
			_send(phase, contract_id, _covered, now, place, route)
	if _resync_timer >= RESYNC_INTERVAL_S:
		_send(phase, contract_id, _covered, speed, place, route)


## Fills the tank if the ship came to a place with fuel between these two distances.
func _refuel_between(before: float, now: float) -> void:
	var at := 0.0
	var legs := MAP.legs(route)
	for i in legs.size():
		at += legs[i].parsecs
		if before < at and at <= now and MAP.has_fuel(route[i + 1]):
			EngineSystem.find(get_tree()).host_refuel()


## The docket came off the clip. It can't while travelling, so this is after arriving.
func _on_taken_changed(id: String) -> void:
	if id == "" and phase != Phase.PARKED and multiplayer.is_server() and Network.is_in_session():
		_send(Phase.PARKED, "", 0.0, 0.0, place, [])


func _send(to: Phase, id: String, covered: float, at_speed: float, at: String, way: PackedStringArray) -> void:
	_resync_timer = 0.0
	_apply_state.rpc(to, id, covered, at_speed, at, way)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, phase, contract_id, _covered, speed, place, route)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(to: Phase, id: String, covered: float, at_speed: float, at: String, way: PackedStringArray) -> void:
	if _set_state(to, id, covered, at_speed, at, way):
		print("[ship] %s t=%.3f" % [describe(), Time.get_unix_time_from_system()])


## True if more than the distance covered is new.
func _set_state(to: Phase, id: String, covered: float, at_speed: float, at: String, way: PackedStringArray) -> bool:
	var is_new := to != phase or id != contract_id or at_speed != speed or at != place or way != route
	phase = to
	contract_id = id
	place = at
	route = way
	speed = at_speed
	_covered = covered
	_sample_ms = Time.get_ticks_msec()
	if is_new:
		changed.emit()
	return is_new


@rpc("authority", "call_local", "reliable")
func _refuse(why: String) -> void:
	print("[ship] can't leave: %s" % why)
	refused.emit(why)
