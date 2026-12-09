extends SceneTree
## Headless movement regression test. Run it with tools/movement_test.sh, or
## directly: godot --headless --path . -s res://tools/movement_test.gd
##
## Hosts a session, then drives the host's player ("1") with simulated input
## through scripted phases. A world with "doorways" also walks through each of
## them and back with gravity on. Each phase has a timeout and asserts what the
## player should do. Thresholds come from Player and GrapplingHook constants. Every frame, the player
## must stay inside the room and must not pass through a wall between frames
## (CSG collision is a hollow shell, so a shape query can't see a player that
## ended up inside one; a ray along the path can).
##
## The world comes from --world=NAME after `--` (main.gd loads it), default
## test_room. tools/movement_test.sh runs it for the M1 test room and for the
## Jerry-Rig. Each world's places and limits are in WORLDS. A world with an
## exterior hull also checks, before moving, that the hull stays out of every
## room and has collision on the ship layer.
##
## Exits 0 when every phase passes, 1 on the first failure.

const DEFAULT_PORT := 24612
const OVERALL_TIMEOUT_S := 90.0
const ROOM_MARGIN := 0.05
const STILL_SPEED := 0.1

## Per world: the regions the player's feet must stay in, where each phase
## starts ([feet position, yaw]), the stretch of the ladder climb that's timed
## (feet y), where the mantle must put the feet, the deck floor height, and the
## feet heights where the push up the shaft must be caught and settle.
## "rail_slide": [feet position, yaw, rail name under World/Rails] for a
## horizontal rail across the view, about a meter ahead, to slide along.
## "doorways" (optional): [name, feet position in the hall, yaw toward the
## doorway, how far to walk through it] for each doorway to walk through and back.
## "hook_reel": [feet position, yaw] facing a wall about 7-9 m away, level, to
## fire the grappling hook at and reel in to. "hook_miss": [feet position, yaw]
## facing open space with nothing within the hook's range.
## "exterior" (optional): the exterior hull's path under Main, and
## "exterior_probe": [from, to] for a ray from outside that must hit it.
const WORLDS := {
	# scenes/ship/test_room.tscn: a 12 m shaft, ladder on its east wall.
	"test_room": {
		"rooms": [
			AABB(Vector3(-6.0, -0.2, -5.0), Vector3(12.0, 4.2, 10.0)),  # bay
			AABB(Vector3(6.0, -0.2, -1.2), Vector3(10.0, 2.8, 2.4)),    # corridor
			AABB(Vector3(16.0, -0.2, -1.5), Vector3(3.0, 12.4, 3.0)),   # shaft
			AABB(Vector3(12.0, 11.8, -5.0), Vector3(12.0, 4.2, 10.0)),  # upper deck
		],
		"ladder": [Vector3(18.2, 0.05, 0.1), -PI / 2.0],  # facing +x, at the rungs
		"climb_timed": Vector2(3.0, 8.0),
		"deck_floor_y": 12.0,
		# Past the shaft's east wall (x 19.0..19.5), short of the deck's east
		# wall (x 24), on the deck floor.
		"mantle_area": AABB(Vector3(19.5, 11.8, -5.0), Vector3(4.5, 0.4, 10.0)),
		"shaft_floor": [Vector3(17.5, 0.05, 0.0), -PI / 2.0],
		"catch_y": Vector2(12.0, 14.5),
		"settle_y": Vector2(13.0, 14.5),
		"open_space": [Vector3(-3.0, 1.0, 0.0), 0.0],  # bay, facing -z
		"rail_slide": [Vector3(0.0, 0.05, -4.0), 0.0, "BayRailNorth"],  # facing -z
		"hook_reel": [Vector3(2.0, 0.5, 0.0), PI / 2.0],  # bay, facing the west wall
		# Bay's west side, facing +x through the corridor to the shaft's far wall.
		"hook_miss": [Vector3(-5.0, 0.05, 0.0), -PI / 2.0],
	},
	# scenes/ship/jerry_rig.tscn: a 3.5 m shaft from the shaft room up through
	# the hatch to the crew deck, ladder on the corridor wall (x 1.65).
	# Regions run to the wall center lines, so they cover the doorways.
	"jerry_rig": {
		"rooms": [
			AABB(Vector3(-5.0, -0.2, -14.0), Vector3(10.0, 3.2, 7.0)),  # bridge
			AABB(Vector3(-7.0, -0.2, -7.0), Vector3(14.0, 3.2, 11.0)),  # main deck mid
			AABB(Vector3(1.65, -0.2, 0.8), Vector3(2.4, 3.8, 2.4)),     # shaft
			AABB(Vector3(-7.0, 3.3, -7.0), Vector3(14.0, 3.2, 10.5)),   # crew deck
			AABB(Vector3(-7.0, -0.2, 4.0), Vector3(14.0, 6.7, 8.0)),    # engine room
		],
		"ladder": [Vector3(2.6, 0.05, 2.0), PI / 2.0],  # facing -x, at the rungs
		"climb_timed": Vector2(0.8, 1.7),
		"deck_floor_y": 3.5,
		# West of the hatch rim (x 1.45), over the corridor, on the crew deck.
		"mantle_area": AABB(Vector3(-1.5, 3.3, 0.8), Vector3(2.95, 0.4, 2.4)),
		"shaft_floor": [Vector3(2.85, 0.05, 2.0), -PI / 2.0],
		# Caught on the crew deck ceiling (y 6.5) once the head is through the
		# hatch, then held HOLD_DISTANCE below it.
		"catch_y": Vector2(2.5, 4.5),
		"settle_y": Vector2(3.6, 4.6),
		"open_space": [Vector3(-3.0, 3.0, 6.5), PI],  # engine room, facing +z
		"rail_slide": [Vector3(0.0, 0.05, 10.9), PI, "EngineRailStern"],  # facing +z
		# Engine room, upper half, facing the stern wall across the room.
		"hook_reel": [Vector3(-3.0, 3.0, 4.6), PI],
		# Engine room stern, facing the bow down the hall to the bridge.
		"hook_miss": [Vector3(0.0, 0.05, 11.0), 0.0],
		# From the middle of each octagonal hall, 2.6 m: through the side wall
		# and the lower corner panel into the room.
		"doorways": [
			["bridge", Vector3(0.0, 0.05, -5.5), 0.0, 2.6],
			["engine room", Vector3(0.0, 0.05, 2.5), PI, 2.6],
			["artillery (port)", Vector3(0.0, 0.05, -4.5), PI / 2.0, 2.6],
			["utility", Vector3(0.0, 0.05, 1.5), PI / 2.0, 2.6],
			["artillery (starboard)", Vector3(0.0, 0.05, -4.5), -PI / 2.0, 2.6],
			["cargo", Vector3(0.0, 0.05, -0.6), -PI / 2.0, 2.6],
			["crew 1", Vector3(0.0, 3.55, -4.5), PI / 2.0, 2.6],
			["crew 2", Vector3(0.0, 3.55, -0.3), PI / 2.0, 2.6],
			["crew 3", Vector3(0.0, 3.55, -4.5), -PI / 2.0, 2.6],
		],
		# scenes/ship/jerry_rig_exterior.tscn. The probe comes down onto the
		# spine over the crew deck.
		"exterior": "World/Exterior",
		"exterior_probe": [Vector3(0.0, 20.0, 0.0), Vector3(0.0, 7.1, 0.0)],
	},
}

var _phases: Array = []
var _world := "test_room"
var W: Dictionary  # WORLDS[_world]
var _phase := -1
var _phase_t := 0.0
var _t := 0.0
var _done := false
var _player: CharacterBody3D  # Player; untyped so this script compiles before the autoloads exist
var P: Object  # the Player script, for its constants
var H: Object  # the GrapplingHook script, for its constants
var _head: Node3D
var _camera: Camera3D
var _prev_eyes := Vector3.ZERO
var _track := false
# Per-phase scratch values, cleared when a phase starts.
var _d := {}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="):
			_world = arg.trim_prefix("--world=")
	if not WORLDS.has(_world):
		printerr("FAIL: no movement config for world '%s'" % _world)
		quit(1)
		return
	W = WORLDS[_world]
	print("WORLD %s" % _world)
	_phases = [
		["ladder climb and mantle (gravity on)", 8.0, _phase_ladder],
		["floor grip stores no speed (zero-g)", 4.0, _phase_floor_grip],
		["charged push up the shaft and catch", 8.0, _phase_push],
		["thruster pulse and cooldown", 5.0, _phase_thruster],
		["slide along a rail across the view with D and A (gravity on)", 6.0,
			_phase_rail_slide.bind(true)],
		["slide along a rail across the view with D and A (zero-g)", 6.0,
			_phase_rail_slide.bind(false)],
	]
	if W.has("exterior"):
		_phases.push_front(["exterior hull stays outside every room", 1.0, _phase_exterior])
	if W.has("doorways"):
		_phases.append(["walk through every doorway and back (gravity on)", 30.0, _phase_doorways])
	_phases.append(["grappling hook: fire at a wall, coast, fire again and reel in (zero-g)", 10.0,
		_phase_hook_reel])
	_phases.append(["grappling hook: a miss doesn't pull, and Use does nothing with gravity on", 3.0,
		_phase_hook_miss])
	change_scene_to_file("res://scenes/main.tscn")


func _physics_process(delta: float) -> bool:
	if _done:
		return false
	_t += delta
	if _t > OVERALL_TIMEOUT_S:
		_fail("test ran longer than %.0f s" % OVERALL_TIMEOUT_S)
		return false
	if _phase == -1:
		_start_session()
		return false
	if _player == null:
		return false
	_check_room()
	if _done:
		return false
	_phase_t += delta
	var phase: Array = _phases[_phase]
	if _phase_t > phase[1]:
		_fail("timed out after %.1f s (%s)" % [phase[1], _d.get("waiting", "?")])
		return false
	if phase[2].call(delta):
		print("PASS: %s" % phase[0])
		_next_phase()
	return false


func _start_session() -> void:
	if root.get_node_or_null("Main/Players") == null:
		return
	var port := OS.get_environment("PORT").to_int()
	var err: Error = root.get_node("Network").host(port if port > 0 else DEFAULT_PORT)
	if err != OK:
		_fail("couldn't host: %s" % error_string(err))
		return
	_player = root.get_node_or_null("Main/Players/1")
	if _player == null:
		_fail("host player didn't spawn")
		return
	P = _player.get_script()
	_head = _player.get_node("Head")
	_camera = _player.get_node("Head/Camera3D")
	_phase = -1
	_next_phase()


func _next_phase() -> void:
	_release_all()
	_phase += 1
	_phase_t = 0.0
	_d = {}
	if _phase >= _phases.size():
		print("PASS: all %d movement phases (%s)" % [_phases.size(), _world])
		_done = true
		quit(0)
		return
	print("PHASE %s" % _phases[_phase][0])


# --- Phases. Each is called once per physics frame and returns true when done.
# The first call has _d empty, which is where setup happens.

## Gravity on: grip the shaft ladder with W held, climb at CLIMB_SPEED, then
## step onto the upper deck at the top.
func _phase_ladder(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(true)
		_teleport(W.ladder[0], W.ladder[1], 0.0)
		Input.action_press("grip")
		Input.action_press("move_forward")
		_d.waiting = "a rail grip"
		_d.stage = "catch"
	var pos := _player.global_position
	match _d.stage:
		"catch":
			if _player.is_gripping():
				if _player._grip_rail == null:
					return _fail("gripped a surface instead of the ladder rail")
				_d.stage = "climb"
				_d.waiting = "the climb to reach y=%.1f" % W.climb_timed.y
		"climb":
			if not _player.is_gripping():
				if pos.y < W.deck_floor_y - 1.0:
					return _fail("let go of the ladder at y=%.2f" % pos.y)
				return _check_mantle(pos)
			if pos.y >= W.climb_timed.x and not _d.has("t3"):
				_d.t3 = _phase_t
			if pos.y >= W.climb_timed.y and not _d.has("t8"):
				var speed: float = (W.climb_timed.y - W.climb_timed.x) / (_phase_t - _d.t3)
				if absf(speed - P.CLIMB_SPEED) > P.CLIMB_SPEED * 0.1:
					return _fail("climbed at %.2f m/s, expected ~%.1f" % [speed, P.CLIMB_SPEED])
				print("  climb speed %.2f m/s (CLIMB_SPEED %.1f)" % [speed, P.CLIMB_SPEED])
				_d.t8 = _phase_t
				_d.waiting = "the mantle at the top"
		"standing":
			if pos.y < W.deck_floor_y - 0.15:
				return _fail("fell back off the deck to y=%.2f" % pos.y)
			if _phase_t - _d.mantle_t > 0.5:
				if not _player.is_on_floor():
					return _fail("not standing on the deck 0.5 s after the mantle (at %s)" % _fmt(pos))
				return true
	return false


func _check_mantle(pos: Vector3) -> bool:
	if not _d.has("t8"):
		return _fail("mantled at y=%.2f before the climb was measured" % pos.y)
	if absf(pos.y - W.deck_floor_y) > 0.2:
		return _fail("mantle put the feet at y=%.2f, expected ~%.1f" % [pos.y, W.deck_floor_y])
	if not W.mantle_area.has_point(pos):
		return _fail("mantle put the feet at %s, inside a wall or off the deck (expected in %s)" % [
			_fmt(pos), W.mantle_area])
	print("  mantled onto the deck at %s" % _fmt(pos))
	Input.action_release("move_forward")
	Input.action_release("grip")
	_d.stage = "standing"
	_d.mantle_t = _phase_t
	_d.waiting = "the player to settle on the deck"
	return false


## Gravity off: grip the floor you're pressed against. The spring pulls you
## into it, and none of that may build up as velocity.
func _phase_floor_grip(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.shaft_floor[0], W.shaft_floor[1], deg_to_rad(-80.0))  # look at the floor
		Input.action_press("grip")
		_d.stage = "catch"
		_d.waiting = "a floor grip"
	var speed := _player.velocity.length()
	match _d.stage:
		"catch":
			if _player.is_gripping():
				if _player._grip_rail != null:
					return _fail("gripped a rail instead of the floor")
				_d.stage = "hold"
				_d.grip_t = _phase_t
				_d.waiting = "the floor grip hold"
		"hold":
			if not _player.is_gripping():
				return _fail("lost the floor grip")
			var held: float = _phase_t - _d.grip_t
			if held > 0.4 and speed > STILL_SPEED:
				return _fail("velocity %.2f m/s while gripping the floor (stored-up speed)" % speed)
			if held > 1.0:
				Input.action_release("grip")
				_d.stage = "released"
				_d.release_t = _phase_t
				_d.release_pos = _player.global_position
				_d.waiting = "drift after release"
		"released":
			if _phase_t - _d.release_t > 0.1 and speed > STILL_SPEED:
				return _fail("velocity %.2f m/s after letting go of the floor (stored-up speed)" % speed)
			if _phase_t - _d.release_t > 0.6:
				var moved: float = _player.global_position.distance_to(_d.release_pos)
				if moved > STILL_SPEED:
					return _fail("drifted %.2f m after letting go of the floor" % moved)
				return true
	return false


## Gravity off: charge a full push off the shaft floor, looking up. Keep grip
## held so the player catches on arrival near the top and comes to rest.
func _phase_push(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.shaft_floor[0], W.shaft_floor[1], deg_to_rad(-80.0))
		Input.action_press("grip")
		_d.stage = "catch"
		_d.waiting = "a floor grip"
	var pos := _player.global_position
	var speed := _player.velocity.length()
	match _d.stage:
		"catch":
			if _player.is_gripping():
				_head.rotation.x = deg_to_rad(85.0)  # look up the shaft
				Input.action_press("push")
				_d.stage = "charge"
				_d.charge_t = _phase_t
				_d.waiting = "the push charge"
		"charge":
			if _phase_t - _d.charge_t >= P.CHARGE_TIME_S + 0.15:
				Input.action_release("push")  # grip stays held to catch on arrival
				_d.stage = "launch"
				_d.launch_t = _phase_t
				_d.waiting = "the launch"
		"launch":
			if not _player.is_gripping():
				_d.stage = "flight"
				_d.peak = 0.0
				_d.waiting = "the catch near the top"
			elif _phase_t - _d.launch_t > 0.2:
				return _fail("push didn't launch within 0.2 s of releasing Space")
		"flight":
			_d.peak = maxf(_d.peak, speed)
			if _player.is_gripping():
				if absf(_d.peak - P.PUSH_MAX_SPEED) > P.PUSH_MAX_SPEED * 0.05:
					return _fail("full push peaked at %.2f m/s, expected ~%.1f" % [
						_d.peak, P.PUSH_MAX_SPEED])
				# The grip engages on the way through the hatch, then soaks up
				# the rest of the speed and settles a little higher.
				if pos.y < W.catch_y.x or pos.y > W.catch_y.y:
					return _fail("caught at y=%.2f, expected at the hatch or above (%.1f-%.1f)" % [
						pos.y, W.catch_y.x, W.catch_y.y])
				print("  push peaked at %.2f m/s (PUSH_MAX_SPEED %.1f), caught at y=%.2f" % [
					_d.peak, P.PUSH_MAX_SPEED, pos.y])
				_d.stage = "settle"
				_d.still_t = -1.0
				_d.waiting = "the catch to settle to ~0 velocity"
		"settle":
			if not _player.is_gripping():
				return _fail("lost the grip after the catch")
			if speed > STILL_SPEED:
				_d.still_t = -1.0
			elif _d.still_t < 0.0:
				_d.still_t = _phase_t
			elif _phase_t - _d.still_t > 0.3:
				if pos.y < W.settle_y.x or pos.y > W.settle_y.y:
					return _fail("settled at y=%.2f, expected %.1f-%.1f" % [pos.y, W.settle_y.x, W.settle_y.y])
				print("  settled at %s" % _fmt(pos))
				return true
	return false


## Gravity off, drifting free in open space: a thruster pulse blends velocity
## toward the look direction, a second press inside the cooldown does nothing,
## and a press after the cooldown works again.
func _phase_thruster(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.open_space[0], W.open_space[1], 0.0)  # clear of everything
		_player.velocity = Vector3(1.0, 0.0, 0.0)
		_d.stage = "drift"
		_d.waiting = "free drift"
	var vel := _player.velocity
	var look := -_camera.global_basis.z
	match _d.stage:
		"drift":
			if _phase_t > 0.2:
				if vel.distance_to(Vector3(1.0, 0.0, 0.0)) > 0.01:
					return _fail("drift changed velocity to %s before any pulse" % _fmt(vel))
				_d.expected = vel.lerp(look * P.THRUSTER_SPEED, P.THRUSTER_BLEND)
				_d.before = vel
				Input.action_press("push")
				_d.stage = "pulse1"
				_d.pulse_t = _phase_t
				_d.waiting = "the first pulse"
		"pulse1":
			Input.action_release("push")
			if vel.distance_to(_d.before) > 0.01:
				if vel.distance_to(_d.expected) > 0.05:
					return _fail("pulse gave %s, expected %s" % [_fmt(vel), _fmt(_d.expected)])
				if vel.dot(look) < _d.before.dot(look) + 0.5:
					return _fail("pulse didn't push toward the look direction")
				print("  pulse: %s -> %s toward %s" % [_fmt(_d.before), _fmt(vel), _fmt(look)])
				_d.after1 = vel
				_d.stage = "cooldown"
				_d.waiting = "the cooldown check"
			elif _phase_t - _d.pulse_t > 0.2:
				return _fail("thruster pulse didn't change velocity")
		"cooldown":
			var since: float = _phase_t - _d.pulse_t
			if since > 0.4 and not _d.has("pressed2"):
				Input.action_press("push")  # inside THRUSTER_COOLDOWN_S
				_d.pressed2 = true
			elif _d.has("pressed2") and not _d.has("released2"):
				Input.action_release("push")
				_d.released2 = true
			if vel.distance_to(_d.after1) > 0.01:
				return _fail("a press %.2f s after the pulse fired again (cooldown %.1f s)" % [
					since, P.THRUSTER_COOLDOWN_S])
			if since > P.THRUSTER_COOLDOWN_S + 0.1:
				_d.expected = vel.lerp(look * P.THRUSTER_SPEED, P.THRUSTER_BLEND)
				Input.action_press("push")
				_d.stage = "pulse2"
				_d.pulse2_t = _phase_t
				_d.waiting = "the pulse after the cooldown"
		"pulse2":
			Input.action_release("push")
			if vel.distance_to(_d.after1) > 0.01:
				if vel.distance_to(_d.expected) > 0.05:
					return _fail("second pulse gave %s, expected %s" % [_fmt(vel), _fmt(_d.expected)])
				print("  cooldown held for %.1f s, then pulsed again to %s" % [
					P.THRUSTER_COOLDOWN_S, _fmt(vel)])
				return true
			if _phase_t - _d.pulse2_t > 0.2:
				return _fail("no pulse after the cooldown ended")
	return false


## Grip a horizontal rail across the view. W must not move the player along it.
## D must slide them right along it at about CLIMB_SPEED, and A left, without
## losing the rail.
func _phase_rail_slide(_delta: float, gravity: bool) -> bool:
	var slide: Array = W.rail_slide
	if _d.is_empty():
		_set_gravity(gravity)
		_teleport(slide[0], slide[1], 0.0)
		var rail: Node3D = root.get_node("Main/World/Rails/" + slide[2])
		var eyes := _camera.global_position
		var to_rail: Vector3 = rail.closest_point(eyes) - eyes
		_head.rotation.x = atan2(to_rail.y, Vector2(to_rail.x, to_rail.z).length())
		_d.right = _camera.global_basis.x
		Input.action_press("grip")
		_d.stage = "catch"
		_d.waiting = "a grip on %s" % slide[2]
	var pos := _player.global_position
	if _d.stage != "catch":
		if not _player.is_gripping():
			return _fail("let go of %s while %s" % [slide[2], _d.stage])
		if _player._grip_rail == null or _player._grip_rail.name != slide[2]:
			return _fail("moved off %s onto %s" % [slide[2], _player._grip_rail])
		var reach: float = _camera.global_position.distance_to(_player._grip_point)
		if reach > P.HOLD_DISTANCE + 0.3:
			return _fail("%.2f m from the gripped point while %s, hold distance %.2f" % [
				reach, _d.stage, P.HOLD_DISTANCE])
	var t: float = _phase_t - _d.get("stage_t", 0.0)
	match _d.stage:
		"catch":
			if _player.is_gripping():
				if _player._grip_rail == null or _player._grip_rail.name != slide[2]:
					return _fail("gripped %s instead of %s" % [
						_player._grip_rail.name if _player._grip_rail else "a surface", slide[2]])
				_d.stage = "settle"
				_d.stage_t = _phase_t
				_d.waiting = "the grip to settle"
		"settle":
			if t > 0.5:
				_d.from = pos
				Input.action_press("move_forward")
				_d.stage = "forward"
				_d.stage_t = _phase_t
				_d.waiting = "W held on a rail across the view"
		"forward":
			if t > 0.6:
				Input.action_release("move_forward")
				var moved: float = (pos - _d.from).dot(_d.right)
				if absf(moved) > 0.15:
					return _fail("W moved %.2f m along a rail across the view" % moved)
				_d.stage = "right"
				_d.stage_t = _phase_t
				Input.action_press("move_right")
				_d.waiting = "D held"
		"right", "left":
			# The speed is measured once the catch damping has caught up.
			var dir_sign := 1.0 if _d.stage == "right" else -1.0
			if t > 0.4 and not _d.has("from_t"):
				_d.from = pos
				_d.from_t = _phase_t
			elif _d.has("from_t") and _phase_t - _d.from_t >= 0.5:
				var speed: float = (pos - _d.from).dot(_d.right) / (_phase_t - _d.from_t) * dir_sign
				if absf(speed - P.CLIMB_SPEED) > P.CLIMB_SPEED * 0.1:
					return _fail("%s slid %.2f m/s to the %s, expected ~%.1f" % [
						"D" if dir_sign > 0.0 else "A", speed, _d.stage, P.CLIMB_SPEED])
				print("  %s slid %s along %s at %.2f m/s" % [
					"D" if dir_sign > 0.0 else "A", _d.stage, slide[2], speed])
				_d.erase("from_t")
				if _d.stage == "left":
					return true
				Input.action_release("move_right")
				Input.action_press("move_left")
				_d.stage = "left"
				_d.stage_t = _phase_t
				_d.waiting = "A held"
	return false


## Gravity off, the hook in hand, facing a wall: Use fires the line, which
## attaches. Holding Use reels in at about REEL_SPEED. Letting go detaches the
## line and the player coasts on at the same velocity. Firing again reattaches,
## and the reel eases the player to a stop about REEL_STOP from the anchor.
func _phase_hook_reel(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.hook_reel[0], W.hook_reel[1], 0.0)
		_d.hook = _take_hook()
		if _d.hook == null:
			return false
		var wall := _look_ray(H.RANGE)
		if wall.is_empty():
			return _fail("nothing to hook within %.0f m of %s" % [H.RANGE, _fmt(W.hook_reel[0])])
		var dist: float = wall.position.distance_to(_camera.global_position)
		if dist < 6.5 or dist > 9.0:
			return _fail("the wall is %.2f m away, expected about 8 m (check hook_reel)" % dist)
		print("  wall %.2f m ahead at %s" % [dist, _fmt(wall.position)])
		Input.action_press("use_item")
		_d.stage = "fire"
		_d.stage_t = 0.0
		_d.peak = 0.0
		_d.waiting = "the line to attach"
	var hook: Node = _d.hook
	var vel := _player.velocity
	var speed := vel.length()
	var t: float = _phase_t - _d.stage_t
	var dist: float = _camera.global_position.distance_to(hook.anchor())
	match _d.stage:
		"fire", "refire":
			if hook.is_attached():
				if not hook.line_attached:
					return _fail("the host's copy of the line isn't attached")
				_d.stage = "reel" if _d.stage == "fire" else "reel2"
				_d.stage_t = _phase_t
				_d.waiting = "the reel"
			elif t > 0.1:
				return _fail("the line didn't attach within 0.1 s of pressing Use")
		"reel":
			_d.peak = maxf(_d.peak, speed)
			if speed > H.REEL_SPEED * 1.1:
				return _fail("reeled at %.2f m/s, more than REEL_SPEED %.1f" % [speed, H.REEL_SPEED])
			if speed >= H.REEL_SPEED * 0.9 and vel.dot(hook.anchor() - _camera.global_position) > 0.0:
				if dist < 3.0:
					return _fail("only reached %.2f m/s with %.2f m left" % [speed, dist])
				print("  reeled in at %.2f m/s, %.2f m from the anchor" % [speed, dist])
				Input.action_release("use_item")
				_d.coast_vel = vel
				_d.stage = "coast"
				_d.stage_t = _phase_t
				_d.waiting = "the detach"
		"coast":
			if hook.is_attached() or hook.line_attached:
				return _fail("the line stayed attached after letting go of Use")
			if vel.distance_to(_d.coast_vel) > 0.05:
				return _fail("velocity changed from %s to %s after letting go of Use" % [
					_fmt(_d.coast_vel), _fmt(vel)])
			if t > 0.2:
				print("  detached and coasted at %s" % _fmt(vel))
				Input.action_press("use_item")
				_d.stage = "refire"
				_d.stage_t = _phase_t
				_d.waiting = "the line to attach again"
		"reel2":
			if speed > H.REEL_SPEED * 1.1:
				return _fail("reeled at %.2f m/s, more than REEL_SPEED %.1f" % [speed, H.REEL_SPEED])
			if speed > STILL_SPEED:
				_d.erase("still_t")
			elif not _d.has("still_t"):
				_d.still_t = _phase_t
			elif _phase_t - _d.still_t > 0.3:
				if absf(dist - H.REEL_STOP) > 0.25:
					return _fail("stopped %.2f m from the anchor, expected ~%.1f" % [dist, H.REEL_STOP])
				print("  stopped %.2f m from the anchor (REEL_STOP %.1f)" % [dist, H.REEL_STOP])
				Input.action_release("use_item")
				_d.stage = "release"
				_d.stage_t = _phase_t
				_d.waiting = "the detach"
		"release":
			if t > 0.1:
				if hook.is_attached() or hook.line_attached:
					return _fail("the line stayed attached after letting go of Use")
				return true
	return false


## Gravity off, the hook in hand, facing open space: Use misses, nothing
## attaches and the player doesn't move. Then with gravity on, facing the wall
## from the reel phase, Use does nothing.
func _phase_hook_miss(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(false)
		_teleport(W.hook_miss[0], W.hook_miss[1], 0.0)
		_d.hook = _take_hook()
		if _d.hook == null:
			return false
		var hit := _look_ray(H.RANGE)
		if not hit.is_empty():
			return _fail("%s is %.2f m ahead, inside the hook's range (check hook_miss)" % [
				hit.collider.name, hit.position.distance_to(_camera.global_position)])
		_d.from = _player.global_position
		Input.action_press("use_item")
		_d.stage = "miss"
		_d.waiting = "the miss"
	var hook: Node = _d.hook
	if hook.is_attached() or hook.line_attached:
		return _fail("the line attached (%s)" % _d.stage)
	match _d.stage:
		"miss":
			var moved: float = _player.global_position.distance_to(_d.from)
			if moved > 0.01 or _player.velocity.length() > 0.01:
				return _fail("moved %.2f m after a miss" % moved)
			if _phase_t > 0.5:
				Input.action_release("use_item")
				print("  missed with nothing within %.0f m, didn't move" % H.RANGE)
				_set_gravity(true)
				_teleport(W.hook_reel[0], W.hook_reel[1], 0.0)
				_d.stage = "gravity"
				_d.stage_t = _phase_t
				_d.waiting = "Use with gravity on"
		"gravity":
			var t: float = _phase_t - _d.stage_t
			if t > 0.1 and not Input.is_action_pressed("use_item"):
				Input.action_press("use_item")
			if t > 0.6:
				print("  Use with gravity on, facing a wall in range: nothing attached")
				return true
	return false


## Hands the world's GrapplingHook1 to the player, if it isn't in hand already.
func _take_hook() -> Node:
	var hook: Node = root.get_node_or_null("Main/Items/GrapplingHook1")
	if hook == null:
		_fail("no GrapplingHook1 under Main/Items")
		return null
	H = hook.get_script()
	if _player.held_item() != hook:
		hook.global_position = _camera.global_position - _camera.global_basis.z * 0.5
		hook.request_pickup()
		if _player.held_item() != hook:
			_fail("the host didn't hand the hook to the player")
			return null
	return hook


## The ship geometry the look ray hits within `length`, or {}.
func _look_ray(length: float) -> Dictionary:
	var from := _camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - _camera.global_basis.z * length,
		P.LAYER_WORLD)
	return _player.get_world_3d().direct_space_state.intersect_ray(query)


## The exterior hull never reaches into a room region: a box query over each
## region finds none of the hull's colliders. CSG collision is a hollow shell, so
## this catches any hull surface inside a room, which is what would show or block.
## The hull also has collision on the ship layer: a ray from outside hits it.
func _phase_exterior(_delta: float) -> bool:
	var shell: Node = root.get_node_or_null("Main/" + W.exterior)
	if shell == null:
		return _fail("no exterior hull at Main/%s" % W.exterior)
	var space := _player.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = P.LAYER_WORLD
	for region: AABB in W.rooms:
		box.size = region.size
		query.transform = Transform3D(Basis.IDENTITY, region.get_center())
		for hit: Dictionary in space.intersect_shape(query, 64):
			if shell.is_ancestor_of(hit.collider):
				return _fail("exterior %s reaches into the room region %s" % [hit.collider.name, region])
	var probe: Array = W.exterior_probe
	var ray := PhysicsRayQueryParameters3D.create(probe[0], probe[1], P.LAYER_WORLD)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or not shell.is_ancestor_of(hit.collider):
		return _fail("a ray from %s to %s didn't hit the exterior hull on layer %d" % [
			_fmt(probe[0]), _fmt(probe[1]), P.LAYER_WORLD])
	print("  exterior hull is outside all %d room regions, hit from outside at %s" % [
		W.rooms.size(), _fmt(hit.position)])
	return true


## Gravity on: for each doorway, stand in the hall, walk through it into the
## room and back again. The player must never get stuck or step up onto
## anything (a lip left by a corner panel), and the room check runs throughout.
func _phase_doorways(_delta: float) -> bool:
	if _d.is_empty():
		_set_gravity(true)
		_d.door = -1
		_d.stage = "next"
	var pos := _player.global_position
	if _d.stage != "next":
		var door: Array = W.doorways[_d.door]
		var start: Vector3 = door[1]
		if _phase_t - _d.stage_t > 0.4:
			if Vector2(_player.velocity.x, _player.velocity.z).length() < P.WALK_SPEED * 0.5:
				return _fail("stuck in the %s doorway at %s (%s)" % [door[0], _fmt(pos), _d.stage])
			if absf(pos.y - _d.floor_y) > 0.1:
				return _fail("feet at y=%.2f in the %s doorway, floor at %.2f (stepped onto a lip?)" % [
					pos.y, door[0], _d.floor_y])
		var along: float = (pos - start).dot(_d.forward)
		match _d.stage:
			"settle":
				if _phase_t - _d.settle_t > 0.3 and absf(_player.velocity.y) < 0.01:
					_d.floor_y = pos.y
					Input.action_press("move_forward")
					_d.stage = "through"
					_d.stage_t = _phase_t
					_d.waiting = "the walk through the %s doorway" % door[0]
				else:
					_d.stage_t = _phase_t  # the stuck check starts once walking
			"through":
				if along >= door[3]:
					Input.action_release("move_forward")
					Input.action_press("move_back")
					_d.stage = "back"
					_d.stage_t = _phase_t
					_d.waiting = "the walk back through the %s doorway" % door[0]
			"back":
				if along <= 0.0:
					Input.action_release("move_back")
					print("  walked through the %s doorway and back" % door[0])
					_d.stage = "next"
	if _d.stage == "next":
		_d.door += 1
		if _d.door >= W.doorways.size():
			return true
		var door: Array = W.doorways[_d.door]
		_teleport(door[1], door[2], 0.0)
		_d.forward = Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, door[2])
		_d.stage = "settle"
		_d.stage_t = _phase_t
		_d.settle_t = _phase_t
		_d.waiting = "the player to land in the hall by the %s doorway" % door[0]
	return false


# --- Helpers -----------------------------------------------------------------

## Every frame: feet inside the room, and no wall between last frame's eyes and
## this frame's (catches teleports through walls, like a bad mantle).
func _check_room() -> void:
	var feet := _player.global_position
	var inside := false
	for region: AABB in W.rooms:
		if region.grow(ROOM_MARGIN).has_point(feet):
			inside = true
			break
	if not inside:
		_fail("left the room: feet at %s" % _fmt(feet))
		return
	var eyes := _head.global_position
	if _track and _prev_eyes.distance_to(eyes) > 0.001:
		var query := PhysicsRayQueryParameters3D.create(_prev_eyes, eyes, P.LAYER_WORLD,
			[_player.get_rid()])
		var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and not _is_rail(hit.collider):
			_fail("moved through %s between %s and %s" % [hit.collider.name, _fmt(_prev_eyes), _fmt(eyes)])
			return
	_prev_eyes = eyes
	_track = true


func _is_rail(node: Object) -> bool:
	var script: Script = node.get_script()
	return script != null and script.get_global_name() == &"GripRail"


func _teleport(at: Vector3, yaw: float, pitch: float) -> void:
	_player.global_position = at
	_player.rotation = Vector3(0.0, yaw, 0.0)
	_head.rotation.x = pitch
	_player.velocity = Vector3.ZERO
	_prev_eyes = _head.global_position


func _set_gravity(on: bool) -> void:
	root.get_node("GameState").request_gravity(on)


func _release_all() -> void:
	for action in ["grip", "push", "use_item", "move_forward", "move_back", "move_left", "move_right"]:
		Input.action_release(action)


func _fail(message: String) -> bool:
	var name: String = _phases[_phase][0] if _phase >= 0 and _phase < _phases.size() else "setup"
	printerr("FAIL: %s: %s" % [name, message])
	if _player:
		printerr("      player at %s, velocity %s, gripping %s, t=%.2f s into the phase" % [
			_fmt(_player.global_position), _fmt(_player.velocity), _player.is_gripping(), _phase_t])
	_done = true
	quit(1)
	return false


func _fmt(v: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [v.x, v.y, v.z]
