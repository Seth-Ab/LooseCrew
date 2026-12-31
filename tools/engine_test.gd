extends SceneTree
## Second phase of tools/engine_test.sh: all four thruster bays fitted (--engine-preset=fitted
## --fuel=60), with a host and a client. Works aboard both jerry_rig and jerry_rig_v2 by finding
## every bay's port, lever and reel from the built ship.
##
## Checks all four bays (two lower, two upper) on foot, swaps a lower and an upper bay's hoses,
## then switches gravity off and checks a lower bay (bay 2) and an upper bay (bay 4) in zero-g.
## Every step stands/floats in a spot where a player capsule fits and aims cleanly at the lever,
## port or reel with real E taps.

const LIMIT_S := 30.0
const HOST_LIMIT_S := 60.0
const EYES := 1.6
const RADIUS := 0.35
const HEIGHT := 1.8
const REACH := 1.8
const HELD := 1
const SECURED := 2

var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _world: Node3D
var _engines: Node
var _view: Node3D


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while get_first_node_in_group("engine_system") == null:
		await process_frame
	await process_frame
	_world = root.get_node("Main/World")
	_engines = get_first_node_in_group("engine_system")
	_view = get_first_node_in_group("engine_view")
	if _role == "host":
		root.get_node("Network").host(_port)
	else:
		root.get_node("Network").join("127.0.0.1", _port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	if _role == "host":
		await _host()
	else:
		await _client()
	_finish()


func _finish() -> void:
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


func _host() -> void:
	await _until(func() -> bool: return _engines.describe_shown() == "running 1,2,3,4, hoses bay1 bay2 bay3 bay4", "all four bays running")
	_check(is_equal_approx(_engines.state.fuel, 60.0) and _engines.state.cells == 3, "start fuel: %s" % _engines.describe())
	await _until(func() -> bool: return _player._bot_all_told("done", 1), "the client to finish all four bays")
	await _until(func() -> bool: return _engines.describe_shown() == "running 1,2,3,4, hoses bay3 bay2 bay1 bay4", "all four bays drawn running on host")
	_check(is_equal_approx(_engines.state.fuel, 60.0), "parked gas changed: %s" % _engines.describe())
	_print_final()


func _client() -> void:
	await _until(func() -> bool: return _engines.describe_shown() == "running 1,2,3,4, hoses bay1 bay2 bay3 bay4", "all four bays running")
	# On foot: every bay (lower 1 & 2, upper 3 & 4) lever off/on and hose unhook/wind/reconnect.
	for bay: int in [0, 1, 2, 3]:
		await _exercise_bay(bay, bay + 1, true)
	# Cross-connect lower bay 1 and upper bay 3 on foot.
	await _unhook(0, 1, true)
	await _wind_back(1)
	await _unhook(2, 3, true)
	await _connect(0, 3, true)
	await _take_from_reel(1, true)
	await _connect(2, 1, true)
	await _until(func() -> bool: return _engines.describe_shown() == "running 1,2,3,4, hoses bay3 bay2 bay1 bay4", "crossed hoses on bays 1 and 3")

	# In zero-g: lower bay 2 and upper bay 4 lever off/on and hose unhook/wind/reconnect.
	root.get_node("GameState").request_gravity(false)
	await _until(func() -> bool: return not root.get_node("GameState").gravity_on, "gravity off")
	for bay: int in [1, 3]:
		await _exercise_bay(bay, bay + 1, false)

	await _until(func() -> bool: return _engines.describe_shown() == "running 1,2,3,4, hoses bay3 bay2 bay1 bay4", "all four bays drawn running on client")
	_check(is_equal_approx(_engines.state.fuel, 60.0), "parked gas changed: %s" % _engines.describe())
	_print_final()
	_player._bot_tell("done")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")


## Lever off & on, hose out & wound back & plugged back in, for `bay` (0..3) with `hose_num` (1..4).
func _exercise_bay(bay: int, hose_num: int, on_foot: bool) -> void:
	var lever: Node3D = _engines.get_node("Lever%d" % (bay + 1))
	await _aim(lever, on_foot)
	await _tap()
	await _until(func() -> bool: return not _engines.state.bays[bay].on and not _engines.is_running(bay), "bay %d lever off" % (bay + 1))
	await _tap()
	await _until(func() -> bool: return _engines.state.bays[bay].on and _engines.is_running(bay), "bay %d lever on" % (bay + 1))
	await _unhook(bay, hose_num, on_foot)
	await _wind_back(hose_num)
	await _take_from_reel(hose_num, on_foot)
	await _connect(bay, hose_num, on_foot)


func _unhook(bay: int, hose_num: int, on_foot: bool) -> void:
	var port: Node3D = _engines.get_node("ThrusterPort%d" % (bay + 1))
	var hose := _named("FuelHose%d" % hose_num)
	await _aim_in(port, hose, on_foot)
	await _tap()
	await _until(func() -> bool: return hose.net_state == HELD and hose.net_holder == _player.peer_id() and not _engines.is_running(bay),
		"FuelHose%d unhooked from bay %d" % [hose_num, bay + 1])


func _wind_back(hose_num: int) -> void:
	var hose := _named("FuelHose%d" % hose_num)
	var reel_name := "HoseReel%d" % hose_num
	hose.request_release(_player.hand_transform(), Vector3.ZERO)
	await _until(func() -> bool: return hose.net_state == SECURED and hose.net_socket == reel_name,
		"FuelHose%d back on %s" % [hose_num, reel_name])


func _take_from_reel(hose_num: int, on_foot: bool) -> void:
	var reel: Node3D = _engines.get_node("HoseReel%d" % hose_num)
	var hose := _named("FuelHose%d" % hose_num)
	await _aim_in(reel, hose, on_foot)
	await _tap()
	await _until(func() -> bool: return hose.net_state == HELD and hose.net_holder == _player.peer_id(),
		"FuelHose%d taken from reel" % hose_num)


func _connect(bay: int, hose_num: int, on_foot: bool) -> void:
	var port: Node3D = _engines.get_node("ThrusterPort%d" % (bay + 1))
	var hose := _named("FuelHose%d" % hose_num)
	var port_name := "ThrusterPort%d" % (bay + 1)
	await _aim(port, on_foot)
	await _tap()
	await _until(func() -> bool: return hose.net_state == SECURED and hose.net_socket == port_name and _engines.is_running(bay),
		"FuelHose%d connected to %s" % [hose_num, port_name])


func _print_final() -> void:
	print("FINAL %s | %s" % [_engines.describe(), _engines.describe_shown()])


# --- Finding a clear place to stand or float --------------------------------------------------

func _aim(target: Node3D, on_foot: bool) -> void:
	var from := _place_for(target, [target], on_foot)
	_check(from != Vector3.INF, "nobody reaches %s %s" % [target.name, "on foot" if on_foot else "in zero-g"])
	if from == Vector3.INF:
		return
	_player._bot_look_from(from, target)
	await _until(func() -> bool: return _stands() and _player.interact_target() == target, "to aim at %s" % target.name)


func _aim_in(socket: Node3D, item: Node3D, on_foot: bool) -> void:
	var from := _place_for(socket, [socket, item], on_foot)
	_check(from != Vector3.INF, "nobody reaches %s in %s %s" % [item.name, socket.name, "on foot" if on_foot else "in zero-g"])
	if from == Vector3.INF:
		return
	_player._bot_look_from(from, socket)
	await _until(func() -> bool: return _stands() and _player.interact_target() in [socket, item], "to aim at %s" % item.name)


## Finds a spot in front of `target` where a player capsule fits and aiming at `target` hits one
## of `wanted`. On foot requires a floor underneath; in zero-g floats clear of the floor.
func _place_for(target: Node3D, wanted: Array, on_foot: bool) -> Vector3:
	var space := _player.get_world_3d().direct_space_state
	var anchor := target.global_position
	var fwd := target.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3.FORWARD
	var right := Vector3.UP.cross(fwd).normalized()
	var heights := [0.05] if on_foot else [0.35, 0.55, 0.15]
	for dist: float in [1.0, 0.8, 1.25, 1.45]:
		for side: float in [0.0, 0.25, -0.25, 0.5, -0.5]:
			for up: float in heights:
				var feet := Vector3(anchor.x, 0.0, anchor.z) + fwd * dist + right * side
				var deck: float = _player._bot_floor(feet + Vector3.UP * 0.9)  # The v2's stern deck is raised.
				feet.y = deck + up
				var eyes := feet + Vector3.UP * EYES
				if eyes.distance_to(anchor) > REACH or not _fits(space, feet):
					continue
				if on_foot:
					var hit: Dictionary = _player._ray(feet + Vector3.UP * 0.2, feet + Vector3.DOWN * 0.3, 1)
					if hit.is_empty() or absf(hit.position.y - deck) > 0.15:
						continue
				_player.global_position = feet
				_player.reset_look(0.0, 0.0)
				var to: Vector3 = anchor - _player._bot_eyes()
				_player.reset_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
				if _player.interact_target() in wanted:
					return feet
	return Vector3.INF


func _fits(space: PhysicsDirectSpaceState3D, feet: Vector3) -> bool:
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = CapsuleShape3D.new()
	body.shape.radius = RADIUS
	body.shape.height = HEIGHT
	body.transform.origin = feet + Vector3.UP * (HEIGHT / 2.0 + 0.02)
	body.collision_mask = 1
	return space.intersect_shape(body, 1).is_empty()


# --- Helpers ----------------------------------------------------------------------------------

func _named(item_name: String) -> Node3D:
	return _player._bot_named(item_name)


func _stands() -> bool:
	if not root.get_node("Network").is_in_session():
		return false
	if not _player._bot_arrived():
		_player._bot_ask_host.rpc_id(1, _player.global_position)
	return _player._bot_arrived()


func _tap() -> void:
	_e(true)
	await process_frame
	await process_frame
	_e(false)
	await process_frame


func _e(down: bool) -> void:
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = down
	Input.parse_input_event(event)


func _check(ok: bool, what: String) -> bool:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)
	return ok


func _until(true_when: Callable, what: String) -> void:
	var limit := HOST_LIMIT_S if _role == "host" else LIMIT_S
	var deadline := Time.get_ticks_msec() + limit * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [limit, what])
			_finish()
			await create_timer(60.0).timeout
		await process_frame
