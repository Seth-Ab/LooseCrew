class_name ShipState
extends Node
## Where the ship is on its way: parked, travelling to the taken contract's place, or
## arrived there. The interior never moves. This is all there is of the ship's own
## motion, and what shows it (the console, the window) reads it from here.
##
## The lever on the pilot's desk (FlightLever) starts a trip. Its speed is the
## contract's distance over EngineSystem.trip_minutes(), worked out every tick, so it
## follows the running thrusters. With none running the ship stops where it is, and
## it's still on its way. While it's travelling the docket is locked on the clip
## (DocketClip). Taking it off after arriving parks the ship.
##
## Authority: the host owns all of it. It sends it as a reliable RPC on every change,
## once a second besides, and to a peer when it connects. Clients extrapolate the
## distance covered in between, like the cabin air (LifeSupport).

## The phase, the contract or the speed changed, on every peer. Not sent for progress.
signal changed
## The host won't let this player leave, and why. Only on that player's peer.
signal refused(why: String)

enum Phase { PARKED, TRAVELLING, ARRIVED }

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
	Network.session_ended.connect(func(_reason: String) -> void: _set_state(Phase.PARKED, "", 0.0, 0.0))


static func find(tree: SceneTree) -> ShipState:
	return tree.get_first_node_in_group("ship_state") as ShipState


# --- For everyone, on every peer ---------------------------------------------------

## On the way, whether it's moving or stopped for lack of thrust.
func is_travelling() -> bool:
	return phase == Phase.TRAVELLING


## The contract being flown, or null while parked.
func contract() -> ContractDef:
	return ContractBoard.find(get_tree()).contract(contract_id)


## Parsecs covered of this trip.
func covered_now() -> float:
	var def := contract()
	if def == null:
		return 0.0
	if multiplayer.is_server():
		return _covered
	var lead: float = (Time.get_ticks_msec() - _sample_ms) / 1000.0 + Network.pings_ms.get(1, 0) / 2000.0
	return minf(_covered + speed * minf(lead, MAX_LEAD_S), def.parsecs)


## How much of the trip is done, from 0 to 1. 0 while parked.
func progress() -> float:
	var def := contract()
	return covered_now() / def.parsecs if def else 0.0


## Seconds until it arrives at this speed. INF while it's stopped, 0 unless travelling.
func seconds_left() -> float:
	if not is_travelling():
		return 0.0
	return (contract().parsecs - covered_now()) / speed if speed > 0.0 else INF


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
	return ""


## For logs, for example "travelling inspector 5.20/20.0 parsecs, speed 0.6667, 22.2 s left".
func describe() -> String:
	var def := contract()
	if def == null:
		return PHASE_NAMES[phase]
	return "%s %s %.2f/%.1f parsecs, speed %.4f, %.1f s left" % [PHASE_NAMES[phase], contract_id,
		covered_now(), def.parsecs, speed, seconds_left()]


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
	var id: String = ContractBoard.find(get_tree()).state.taken
	_send(Phase.TRAVELLING, id, 0.0, _speed_for(id))


## What the engines make of this contract's trip now, in parsecs per second.
func _speed_for(id: String) -> float:
	var def := ContractBoard.find(get_tree()).contract(id)
	return def.parsecs / (EngineSystem.find(get_tree()).trip_minutes(def.parsecs) * 60.0) * travel_scale


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	_resync_timer += delta
	if is_travelling():
		var now := _speed_for(contract_id)
		_covered += now * delta
		if _covered >= contract().parsecs:
			_send(Phase.ARRIVED, contract_id, contract().parsecs, 0.0)
		elif not is_equal_approx(now, speed):
			_send(phase, contract_id, _covered, now)
	if _resync_timer >= RESYNC_INTERVAL_S:
		_send(phase, contract_id, _covered, speed)


## The docket came off the clip. It can't while travelling, so this is after arriving.
func _on_taken_changed(id: String) -> void:
	if id == "" and phase != Phase.PARKED and multiplayer.is_server() and Network.is_in_session():
		_send(Phase.PARKED, "", 0.0, 0.0)


func _send(to: Phase, id: String, covered: float, at_speed: float) -> void:
	_resync_timer = 0.0
	_apply_state.rpc(to, id, covered, at_speed)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, phase, contract_id, _covered, speed)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(to: Phase, id: String, covered: float, at_speed: float) -> void:
	if _set_state(to, id, covered, at_speed):
		print("[ship] %s t=%.3f" % [describe(), Time.get_unix_time_from_system()])


## True if more than the distance covered is new.
func _set_state(to: Phase, id: String, covered: float, at_speed: float) -> bool:
	var is_new := to != phase or id != contract_id or at_speed != speed
	phase = to
	contract_id = id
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
