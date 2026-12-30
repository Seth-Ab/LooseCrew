extends SceneTree
## The players of tools/push_test.sh aboard the Jerry-Rig v2, one per ROLE: "host" (0),
## "client" (1) and "third" (2). Every check runs on all three peers from where each sees
## host and client. They sync through Player._bot_tell() (tracked in _said so fast steps
## aren't missed). Doesn't use class names, because a -s script compiles before autoloads.

const LIMIT_S := 25.0
const TOLD_LIMIT_S := 60.0
const CREW := 3.55
const THIRD_SPOT := Vector3(0.0, CREW, -13.0)  # In the mess, clear of every test area.

var _role := OS.get_environment("ROLE")
var _failures := 0
var _player: Node3D
var _doors: Node3D
var _said := {}


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/World/Doors") == null:
		await process_frame
	root.get_node("Main/Players").child_entered_tree.connect(
		func(player: Node3D) -> void:
			player.look_changed.connect(func() -> void: _said[[player.name, player.look.name]] = true))
	await process_frame
	_doors = root.get_node("Main/World/Doors")
	var port := OS.get_environment("PORT").to_int()
	if _role == "host":
		root.get_node("Network").host(port)
	else:
		root.get_node("Network").join("127.0.0.1", port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	await _until(func() -> bool: return _peer(0) != null and _peer(1) != null and _peer(2) != null, "all three players", TOLD_LIMIT_S)
	if _role == "third":
		_go(THIRD_SPOT)
	await _sync("ready")

	await _phase_same_spot()
	await _phase_passage()
	await _phase_doorway()
	await _phase_edges()
	await _phase_zero_g()

	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	await _sync("done")
	if _role == "host":
		await _until(func() -> bool: return get_nodes_in_group("players").size() == 1, "others to leave", TOLD_LIMIT_S)
	else:
		if _role == "third":
			await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "client to leave", TOLD_LIMIT_S)
		await _seconds(0.4)
	quit(1 if _failures else 0)


# --- Phases ------------------------------------------------------------------------

## 1. Two who stand in the exact same spot part evenly and come to rest without shaking.
func _phase_same_spot() -> void:
	var spot := Vector3(0.0, 0.05, 0.0)
	var bumps := _bumps()
	if _role in ["host", "client"]:
		_go(spot)
	await _sync("p1")
	await _seconds(2.2)
	var h := _peer(0)
	var c := _peer(1)
	var h0 := _flat(h.drawn_position())
	var c0 := _flat(c.drawn_position())
	var h_drift := 0.0
	var c_drift := 0.0
	var min_gap := INF
	var max_gap := 0.0
	for _i in 36:  # 0.6 s of calm watch.
		await physics_frame
		var hp := _flat(h.drawn_position())
		var cp := _flat(c.drawn_position())
		h_drift = maxf(h_drift, hp.distance_to(h0))
		c_drift = maxf(c_drift, cp.distance_to(c0))
		var gap := hp.distance_to(cp)
		min_gap = minf(min_gap, gap)
		max_gap = maxf(max_gap, gap)
	var h_moved := h0.distance_to(_flat(spot))
	var c_moved := c0.distance_to(_flat(spot))
	_check(min_gap >= 0.68 and max_gap <= 1.25, "same spot parted to %.2f..%.2f m" % [min_gap, max_gap])
	_check(h_moved >= 0.20 and c_moved >= 0.20, "both parted evenly (host %.2f m, client %.2f m)" % [h_moved, c_moved])
	_check(h_drift < 0.03 and c_drift < 0.03, "came to rest without shaking (drift %.3f, %.3f m)" % [h_drift, c_drift])
	if _role in ["host", "client"]:
		_check(_player.velocity.length() < 0.05, "own speed settled: %.3f m/s" % _player.velocity.length())
	_check_bumps(bumps, 0, "being pushed apart")
	await _sync("p1ok")


## 2. Two walking head-on in the 1.7 m port passage squeeze past each other.
func _phase_passage() -> void:
	if _role == "host":
		_player._bot_aim(Vector3(-4.65, 0.05, -2.5), PI)
	elif _role == "client":
		_player._bot_aim(Vector3(-4.65, 0.05, 0.5), 0.0)
	await _sync("p2")
	var bumps := _bumps()
	if _role in ["host", "client"]:
		_key("move_forward", true)
		await _seconds(1.2)
		_key("move_forward", false)
		_player.velocity = Vector3.ZERO
	await _sync("p2end")
	await _seconds(0.3)
	var hp: Vector3 = _peer(0).drawn_position()
	var cp: Vector3 = _peer(1).drawn_position()
	_check(hp.z > 0.5 and cp.z < -2.5, "passed in 1.7 m passage (host z=%.2f, client z=%.2f)" % [hp.z, cp.z])
	_check(_inside(hp) and _inside(cp), "stayed inside the ship in passage")
	_check_bumps(bumps, 1, "passing in the passage")
	await _sync("p2ok")


## 3. Two walking head-on through Cabin 1's 1.15 m doorway squeeze past each other.
func _phase_doorway() -> void:
	var door := _door("gallery_port", "cabin_1")
	if _role == "host":
		_doors.host_set(_doors.doors.find(door), true)
	await _until(func() -> bool: return door.openness == 1.0, "cabin 1 door open")
	if _role == "host":
		_player._bot_aim(Vector3(-4.5, CREW, -1.665), PI / 2.0)
	elif _role == "client":
		_player._bot_aim(Vector3(-6.8, CREW, -1.665), -PI / 2.0)
	await _sync("p3")
	var bumps := _bumps()
	if _role in ["host", "client"]:
		_key("move_forward", true)
		await _seconds(1.0)
		_key("move_forward", false)
		_player.velocity = Vector3.ZERO
	await _sync("p3end")
	await _seconds(0.3)
	var hp: Vector3 = _peer(0).drawn_position()
	var cp: Vector3 = _peer(1).drawn_position()
	_check(hp.x < -6.1 and cp.x > -5.2, "passed in 1.15 m doorway (host x=%.2f, client x=%.2f)" % [hp.x, cp.x])
	_check(_inside(hp) and _inside(cp), "stayed inside the ship in doorway")
	_check_bumps(bumps, 1, "passing in the doorway")
	await _sync("p3ok")
	if _role == "host":
		_go(Vector3(0.0, 0.05, 0.0))
	elif _role == "client":
		_go(Vector3(2.0, 0.05, 0.0))


## 4. Pushed player stays out of walls, off the fore ladder's hole and on the deck at a
## railing's gap, and is pushed level over the edge of the cargo lift's place.
func _phase_edges() -> void:
	# 4a. Against the hold's port wall (inner face x = -3.50).
	if _role == "host":
		_go(Vector3(-3.12, 0.05, 4.2))
	elif _role == "client":
		_go(Vector3(-2.90, 0.05, 4.2))
	await _sync("p4a")
	await _seconds(2.0)
	var hp: Vector3 = _peer(0).drawn_position()
	var cp: Vector3 = _peer(1).drawn_position()
	_check(hp.x > -3.50 and _inside(hp), "stayed out of wall (host x=%.2f)" % hp.x)
	_check(_flat(hp).distance_to(_flat(cp)) >= 0.68, "client parted from wall-pinned host (%.2f m)" % _flat(hp).distance_to(_flat(cp)))
	await _sync("p4aok")

	# 4b. Beside the fore ladder's opening in the landing (z = -9.1 to -7.9, floor y = 3.5).
	if _role == "host":
		_go(Vector3(-4.9, CREW, -7.52))
	elif _role == "client":
		_go(Vector3(-4.9, CREW, -7.30))
	await _sync("p4b")
	await _seconds(2.0)
	hp = _peer(0).drawn_position()
	cp = _peer(1).drawn_position()
	_check(hp.y > 3.3 and hp.z > -7.9, "stayed off fore ladder's hole (host %s)" % hp.snappedf(0.01))
	_check(_flat(hp).distance_to(_flat(cp)) >= 0.68, "client parted at ladder hole (%.2f m)" % _flat(hp).distance_to(_flat(cp)))
	await _sync("p4bok")

	# 4c. At the railing's gap for the hold's ladder (z = 10.55), to port of the ladder.
	if _role == "host":
		_go(Vector3(2.3, CREW, 10.68))
	elif _role == "client":
		_go(Vector3(2.3, CREW, 10.90))
	await _sync("p4c")
	await _seconds(2.0)
	hp = _peer(0).drawn_position()
	cp = _peer(1).drawn_position()
	_check(hp.y > 3.3 and hp.z > 10.55, "stayed on the deck at the railing's gap (host %s)" % hp.snappedf(0.01))
	_check(_flat(hp).distance_to(_flat(cp)) >= 0.68, "client parted at the railing's gap (%.2f m)" % _flat(hp).distance_to(_flat(cp)))
	await _sync("p4cok")

	# 4d. Over the fore edge of the cargo lift's place (z = 5.8), which is flush with the floor.
	if _role == "host":
		_go(Vector3(0.0, 0.05, 5.70))
	elif _role == "client":
		_go(Vector3(0.0, 0.05, 5.48))
	await _sync("p4d")
	await _seconds(2.0)
	hp = _peer(0).drawn_position()
	cp = _peer(1).drawn_position()
	_check(absf(hp.y) < 0.02 and hp.z > 5.8, "pushed level onto the lift's place (host %s)" % hp.snappedf(0.01))
	_check(_flat(hp).distance_to(_flat(cp)) >= 0.68, "client parted at the lift's edge (%.2f m)" % _flat(hp).distance_to(_flat(cp)))
	await _sync("p4dok")


## 5. Gravity off: gripping player stays put, drifting pair parts softly, CrewGrab pair isn't pushed.
func _phase_zero_g() -> void:
	if _role == "host":
		root.get_node("GameState").request_gravity(false)
	await _until(func() -> bool: return not root.get_node("GameState").gravity_on, "gravity off")

	# 5a. Host grips the floor; client overlaps host and drifts softly away while host stays put.
	if _role == "host":
		_go(Vector3(0.0, 0.05, 0.0))
		_player.reset_look(0.0, deg_to_rad(-80.0))
		_key("grip", true)
	elif _role == "client":
		_go(Vector3(2.0, 1.0, 0.0))
	await _until(func() -> bool:
		return _peer(0).is_gripping() and _peer(0).drawn_position().distance_to(Vector3(0.0, 0.05, 0.0)) < 0.05,
		"host gripping in place")
	var anchor: Vector3 = _peer(0).drawn_position()
	await _sync("p5a")
	if _role == "client":
		_go(Vector3(0.25, 0.05, 0.0))
	await _sync("p5ago")
	var max_host_move := 0.0
	var max_client_speed := 0.0
	for _i in 150:  # 2.5 s
		await physics_frame
		max_host_move = maxf(max_host_move, _peer(0).drawn_position().distance_to(anchor))
		if _role == "client":
			max_client_speed = maxf(max_client_speed, _player.velocity.length())
	var gap: float = _peer(0).drawn_position().distance_to(_peer(1).drawn_position())
	_check(_peer(0).is_gripping() and max_host_move < 0.08, "gripping host stayed put (moved %.3f m)" % max_host_move)
	_check(gap >= 0.68, "drifting client parted softly from gripping host (%.2f m)" % gap)
	if _role == "client":
		_check(max_client_speed > 0.1 and max_client_speed <= 0.65, "zero-g push was gentle (peak %.2f m/s)" % max_client_speed)
	# Every peer watches for as long by its own clock, so the host holds on until all have checked.
	await _sync("p5achecked")
	if _role == "host":
		_key("grip", false)
	await _until(func() -> bool: return not _peer(0).is_gripping(), "host released grip")
	await _sync("p5aok")

	# 5b. Two drifting players in the same spot part softly.
	if _role in ["host", "client"]:
		_go(Vector3(0.0, 1.5, 0.0))
	await _sync("p5b")
	var peak := 0.0
	for _i in 150:  # 2.5 s
		await physics_frame
		if _role in ["host", "client"]:
			peak = maxf(peak, _player.velocity.length())
	gap = _peer(0).drawn_position().distance_to(_peer(1).drawn_position())
	_check(gap >= 0.68, "two zero-g drifters parted (%.2f m)" % gap)
	if _role in ["host", "client"]:
		_check(peak > 0.1 and peak <= 0.65, "zero-g drift apart stayed soft (peak %.2f m/s)" % peak)
	await _sync("p5bok")

	# 5c. A pair holding each other (CrewGrab) isn't pushed apart even when overlapping.
	if _role == "host":
		_go(Vector3(0.0, 1.5, -1.0))
		_player.reset_look(PI, 0.0)
	elif _role == "client":
		_go(Vector3(0.0, 1.5, 0.0))
	await _sync("p5c")
	if _role == "host":
		_key("grip", true)
		_player.grab.ask(_peer(1).peer_id())
	await _until(func() -> bool: return _peer(0).grab.held() == _peer(1), "host holding client")
	await _sync("p5cheld")
	# Place client right inside PlayerPush.DISTANCE of host (0.35 m away) with zero velocity.
	if _role == "host":
		_go(Vector3(0.0, 1.5, -1.0))
	elif _role == "client":
		_go(Vector3(0.35, 1.5, -1.0))
	await _until(func() -> bool:
		return _peer(0).drawn_position().distance_to(Vector3(0.0, 1.5, -1.0)) < 0.05,
		"host settled at grab spot")
	await _sync("p5cclose")
	var h_start: Vector3 = _peer(0).drawn_position()
	var h_move := 0.0
	for _i in 60:  # 1.0 s
		await physics_frame
		h_move = maxf(h_move, _peer(0).drawn_position().distance_to(h_start))
	_check(_peer(0).grab.held() == _peer(1), "CrewGrab link stayed intact")
	_check(h_move < 0.06, "CrewGrab leader wasn't pushed by overlapping partner (moved %.3f m)" % h_move)
	if _role == "host":
		_check(_player.velocity.length() < 0.05, "CrewGrab leader velocity stayed zero (%.3f m/s)" % _player.velocity.length())
	await _sync("p5cchecked")
	if _role == "host":
		_key("grip", false)
	await _sync("p5cok")


# --- Helpers -----------------------------------------------------------------------

func _peer(number: int) -> Node3D:
	for player: Node3D in get_nodes_in_group("players"):
		if player.look.number == number:
			return player
	return null


## How often this peer has shown the host's and the client's body bump into someone (CrewBump).
## Nobody has a body on their own screen.
func _bumps() -> Array:
	return range(2).map(func(i: int) -> int: return _peer(i)._bump.count)


func _check_bumps(before: Array, wanted: int, what: String) -> void:
	var now := _bumps()
	for i in 2:
		if _peer(i) != _player:
			_check(now[i] - before[i] == wanted, "%s, the %s's body showed %d bumps" % [what, ["host", "client"][i], now[i] - before[i]])


func _door(a: String, b: String) -> Node3D:
	return _doors.doors[_doors.number_of(a, b, 0)]


func _go(at: Vector3) -> void:
	_player._bot_teleport(at)


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _inside(feet: Vector3) -> bool:
	return load("res://scripts/ship/v2/v2_layout.gd").holds(feet)


func _key(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


func _sync(word: String) -> void:
	_player._bot_tell(word)
	await _until(func() -> bool:
		return _said.keys().filter(func(entry: Array) -> bool:
			return entry[1] == word and entry[0] != _player.name).size() == 2,
		"both others to say \"%s\"" % word, TOLD_LIMIT_S)


func _check(ok: bool, what: String) -> void:
	print("  %s: %s" % ["ok" if ok else "FAILED", what])
	if not ok:
		_failures += 1


func _until(true_when: Callable, what: String, limit_s := LIMIT_S) -> void:
	var deadline := Time.get_ticks_msec() + limit_s * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [limit_s, what])
			print("FAIL: %s gave up" % _role)
			quit(1)
			await create_timer(60.0).timeout
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout
