class_name RockKnocks
extends Node
## Knocks from rocks, while the ship flies a lane that has them (StarMap). Each comes
## some 20 s after a warning, which the bridge console shows. A knock throws every loose
## item and shakes the view a little. Nothing else moves: not the interior, not what's in
## a socket, a hand or on a back, and not the players.
##
## The warning only starts if the ship will still be in the lane when the rock gets
## there. One that has started comes even if the ship stops, but not once the ship is out
## of the lane, which takes speeding up. With no thrust no new ones come.
##
## Authority: the host picks the times and the direction, and gives loose items their
## impulse, which reaches clients like any other movement (Item). It sends a warning, a
## knock and the end of a warning as reliable RPCs, and a warning still running to a peer
## when it connects. While one runs it also sends the seconds left, RESYNC_INTERVAL_S
## apart. Clients count on from there by the clock and not in physics ticks, because a
## peer that stalls skips ticks. Each peer shakes its own view.

## Seconds, placeholders to tune in play. The least and the most from entering the rocks
## to the first warning, and from a knock to the next warning.
const FIRST_S: Array[float] = [10.0, 25.0]
const GAP_S: Array[float] = [60.0, 100.0]
const WARNING_S := 20.0
## Seconds between updates of the seconds left. What waited out a stall is up to this old.
const RESYNC_INTERVAL_S := 0.25
## An update that waited out a stall says more time is left than there is, and those from
## one stall don't all come in the same frame. So a client only believes one that adds more
## than LATE_S to its own count once they have said so for LATE_FOR_S, as they do when it's
## the host that stalled.
const LATE_S := 0.2
const LATE_FOR_S := 0.5
## What a knock adds to a loose item's velocity (m/s): sideways, and up, so it also
## lifts what's lying down. Then how much each item differs, and its spin (rad/s).
const PUSH_SIDE := 2.5
const PUSH_UP := 2.0
const PUSH_SPREAD := 0.2
const SPIN := 2.0
## How long the view shakes, and how far it moves at most (m). It only shifts, because
## turning it would move the player's aim.
const SHAKE_S := 0.7
const SHAKE_SIZE := 0.05

## Host only: [first, warning, gap] in seconds instead of the ones above. Set by
## --knocks, for tests.
static var fixed_times := PackedFloat64Array()

## Replicated from the host: whether a knock is on its way, and how many have hit since
## the session started.
var coming := false
var hits := 0

# Host: seconds until the next warning. INF outside the rocks.
var _wait := INF
# Seconds until the knock that's coming. Host: now. Clients: at the last update (see
# seconds_left()).
var _left := 0.0
var _sample_ms := 0
var _late_since_ms := -1  # Clients: when updates began to say more time, or -1.
var _resync_timer := 0.0  # Host only.
var _shake_left := 0.0
var _shaken: Camera3D


# --- What later tickets change -----------------------------------------------------

## Host only. Seconds from the next warning to its knock. 0 is a knock with no warning.
## Tuning the signal (#130) changes it here.
func _warning_s() -> float:
	return fixed_times[1] if fixed_times else WARNING_S


## Host only, asked at the moment a rock gets here: whether it misses. Dodging (#136)
## answers here.
func _is_dodged() -> bool:
	return false


# --- For everyone, on every peer ---------------------------------------------------

static func find(tree: SceneTree) -> RockKnocks:
	return tree.get_first_node_in_group("rock_knocks") as RockKnocks


## Seconds until the knock that's coming, or 0.
func seconds_left() -> float:
	if not coming:
		return 0.0
	if multiplayer.is_server():
		return maxf(_left, 0.0)
	var age: float = (Time.get_ticks_msec() - _sample_ms) / 1000.0 + Network.pings_ms.get(1, 0) / 2000.0
	return maxf(_left - age, 0.0)


func _ready() -> void:
	add_to_group("rock_knocks")
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(_on_session_ended)


# --- Host --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	if coming:
		_left -= delta
	var ship := ShipState.find(get_tree())
	var rocks_left := ship.rocks_left()
	if rocks_left <= 0.0:
		_wait = INF
		if coming:
			_apply_warning.rpc(false, hits, 0.0)
		return
	if coming:
		_resync_timer += delta
		if _left <= 0.0:
			_host_hit()
		elif _resync_timer >= RESYNC_INTERVAL_S:
			_resync_timer = 0.0
			_apply_left.rpc(_left)
		return
	if _wait == INF:
		_wait = fixed_times[0] if fixed_times else randf_range(FIRST_S[0], FIRST_S[1])
	if ship.speed <= 0.0:
		return
	_wait -= delta
	if _wait <= 0.0 and rocks_left > _warning_s():
		_apply_warning.rpc(true, hits, _warning_s())


func _host_hit() -> void:
	_wait = fixed_times[2] if fixed_times else randf_range(GAP_S[0], GAP_S[1])
	if _is_dodged():
		_apply_warning.rpc(false, hits, 0.0)
		return
	var push := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * PUSH_SIDE + Vector3.UP * PUSH_UP
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item.net_state != Item.State.LOOSE:
			continue
		item.sleeping = false
		item.apply_central_impulse(push * randf_range(1.0 - PUSH_SPREAD, 1.0 + PUSH_SPREAD) * item.mass)
		item.angular_velocity += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * SPIN
	_apply_hit.rpc(hits + 1, push)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_warning.rpc_id(peer_id, coming, hits, _left)


# --- Every peer ----------------------------------------------------------------------

## A knock is coming in `left` seconds, or none is any more.
@rpc("authority", "call_local", "reliable")
func _apply_warning(is_coming: bool, hits_so_far: int, left: float) -> void:
	hits = hits_so_far
	if coming and not is_coming:
		print("[knock] %d won't hit" % (hits + 1))
	coming = is_coming
	_left = left
	_sample_ms = Time.get_ticks_msec()
	_late_since_ms = -1
	_resync_timer = 0.0
	if coming:
		print("[knock] %d in %.1f s t=%.3f" % [hits + 1, seconds_left(), Time.get_unix_time_from_system()])


## The knock that's coming is `left` seconds away.
@rpc("authority", "reliable")
func _apply_left(left: float) -> void:
	var now := Time.get_ticks_msec()
	if left > _left - (now - _sample_ms) / 1000.0 + LATE_S:
		if _late_since_ms < 0:
			_late_since_ms = now
		if now - _late_since_ms < LATE_FOR_S * 1000.0:
			return
	_late_since_ms = -1
	_left = left
	_sample_ms = now


@rpc("authority", "call_local", "reliable")
func _apply_hit(number: int, push: Vector3) -> void:
	coming = false
	hits = number
	_shake_left = SHAKE_S
	print("[knock] %d hit %s t=%.3f" % [number, push.snappedf(0.01), Time.get_unix_time_from_system()])


func _on_session_ended(_reason: String) -> void:
	coming = false
	hits = 0
	_wait = INF
	_shake_left = 0.0


## Shifts what the camera draws, and not the camera, so aiming and reach stay as they are.
func _process(delta: float) -> void:
	if _shake_left <= 0.0 and _shaken == null:
		return
	_shake_left = maxf(_shake_left - delta, 0.0)
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(_shaken) and _shaken != camera:
		_shaken.h_offset = 0.0
		_shaken.v_offset = 0.0
	_shaken = camera if _shake_left > 0.0 else null
	if camera == null:
		return
	var size := SHAKE_SIZE * pow(_shake_left / SHAKE_S, 2.0)
	var t := SHAKE_S - _shake_left
	camera.h_offset = size * sin(t * 47.0)
	camera.v_offset = size * cos(t * 61.0)
