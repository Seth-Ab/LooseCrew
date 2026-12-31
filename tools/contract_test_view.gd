extends SceneTree
## The view at the contract terminal (TerminalView), the fourth session of
## tools/contract_test.sh. One player per ROLE:
##   client  steps up from in front, from both sides and from the edge of reach, and checks the view, the way there and back, the mouse, the HUD, the
##           item in hand, the hook, and everything that sends the view back.
##   host    sees the client stand and look as before, is refused, raises the alarm, and
##           quits with the client at the screen.
##   late    joins with the client at the screen, and sees the same.
## They wait for each other with the bots' words, not for fixed times. It doesn't use class
## names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 15.0  # For one step.
const TOLD_LIMIT_S := 60.0  # For another player's word, which can come after many of their steps.
const WINDOWS: Array[Vector2] = [Vector2(1600, 900), Vector2(1600, 1000), Vector2(1600, 1200), Vector2(2520, 1080)]
const FIELDS := [70, 80, 110]
const BLACKOUT := 3  # LifeSupport.Source.
const GLASS := Vector2(1.32, 0.86)  # ContractTerminal.GLASS, checked below.
const SAME_M := 0.002
const SAME_ANGLE := 0.001
## Where the client steps up from: right of the glass, and off the cabinet's front.
const PLACES := {"in front": Vector2(0, 1.15), "the left": Vector2(-1.15, 1.0), "the right": Vector2(0.8, 1.2),
	"the edge of reach": Vector2(-0.4, 1.65)}

var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _terminal: Node3D
var _view: Camera3D
var _terminal_view: GDScript


class FakeSystem extends Node:
	var system_name := "Test system"
	var compartment := "Bridge"
	var fault := "made up"
	func is_failed() -> bool:
		return true


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/World/ContractTerminal") == null:
		await process_frame
	await process_frame
	_terminal = root.get_node("Main/World/ContractTerminal")
	_terminal_view = load("res://scripts/player/terminal_view.gd")
	if _role == "host":
		root.get_node("Network").host(_port)
	else:
		root.get_node("Network").join("127.0.0.1", _port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	_view = _player._terminal_view
	match _role:
		"host":
			await _host()
		"client":
			await _client()
		"late":
			await _late()
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- The players ------------------------------------------------------------------

func _host() -> void:
	_player._bot_teleport(_player._bot_at_desk(0.0, 3.6))
	await _told("up")
	await _sees_client("the host")
	print("CHECK start the late joiner")
	await _until(func() -> bool: return _player._bot_told("seen"), "the late joiner to have seen it", TOLD_LIMIT_S)
	_terminal.request("use")
	_check(_terminal.user == _client_id(), "the host is refused while the client is there")
	_check(not _player.view_is_away(), "and its view stays")
	_tell("seen all")
	await _told("jetpack")
	_mate().host_set_jetpack(true)
	await _told("tilted")
	await _sees_client("the host, tilted")
	_tell("steady")
	await _told("alarm")
	var system := FakeSystem.new()
	system.add_to_group("ship_systems")
	root.add_child(system)
	await _told("ended")
	system.free()
	_tell("clear")
	await _told("blackout")
	get_first_node_in_group("life_support")._host_black_out(_mate())
	_tell("black")
	await _told("last")


## Prints how this peer sees the client stand and look, for tools/contract_test.sh to
## compare with what the client said.
func _sees_client(who: String) -> void:
	var mate := _mate()
	await _until(func() -> bool: return mate.sync_position.distance_to(_terminal.global_position) < 3.0, "the client by the terminal")
	await _seconds(0.7)
	print("SEES %s" % _stands(mate.sync_position, mate.sync_yaw, mate.sync_head))
	_check(mate.sync_velocity.length() < 0.05, "%s sees the client stand still" % who)


func _late() -> void:
	_player._bot_teleport(_player._bot_at_desk(0.6, 3.6))
	await _until(func() -> bool: return _terminal.user > 1, "the client at the terminal", TOLD_LIMIT_S)
	await _sees_client("the late joiner")
	_check(_terminal.page == "shop", "the late joiner reads the same page: %s" % _terminal.page)
	_check(not _player.view_is_away() and root.get_camera_3d() == _player._camera, "the late joiner's own view stays")
	_tell("seen")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit", TOLD_LIMIT_S)


func _client() -> void:
	_check(_terminal.GLASS == GLASS, "GLASS is the terminal's")
	_shares()
	_sweep()
	for where: String in PLACES:
		await _go(where)
		var before := _eyes()
		await _up(where)
		_check_view("from %s" % where)
		_check(root.get_camera_3d() == _view, "the view is the one drawn, from %s" % where)
		for i in 5:
			_player._mouse_moved(Vector2(60, -25))
			await process_frame
		_check(_same(_eyes(), before), "the mouse doesn't turn the eyes at the screen, from %s" % where)
		await _down(where)
		_check(_same(_eyes(), before), "the view is back where it was, from %s" % where)
		_player._mouse_moved(Vector2(60, 0))
		_check(not _same(_eyes(), before), "the mouse turns the view again, from %s" % where)

	# The fields of view for real, in this window.
	await _go("in front")
	await _up("in front")
	for degrees: int in FIELDS:
		root.get_node("Settings").change({"field_of_view": degrees})
		await process_frame
		await process_frame
		_check_view("at %d degrees" % degrees)
	root.get_node("Settings").change({"field_of_view": 80})

	# What the others see, with the shop open.
	await _key_tap("move_back")
	await _key_tap("move_back")
	await _until(func() -> bool: return _terminal.page == "shop", "the shop")
	_tell_look()
	_tell("up")
	await _told("seen all")
	var state: Dictionary = _player.hud_state()
	_check(state.at_screen and state.hint == "" and state.status.count("\n") == 1, "the HUD keeps to two lines: %s" % state)
	await _down("in front")
	_check(not _player.hud_state().at_screen, "and is itself again after")

	# Partway: leaving before the view has got there, and stepping up again on its way back.
	await _go("the left")
	var before := _eyes()
	_player._interact()
	await _until(func() -> bool: return _view.away > 0.0, "the view to set off")
	_terminal.request("leave")
	await _until(func() -> bool: return _player.using_terminal() == null and not _player.view_is_away(), "the view to come back from partway")
	_check(_same(_eyes(), before) and root.get_camera_3d() == _player._camera, "it's back where it was from partway")

	# The hook in hand, with gravity off: hidden at the screen, and never fired from there.
	root.get_node("GameState").request_gravity(false)
	await _until(func() -> bool: return not root.get_node("GameState").gravity_on, "gravity to go off")
	var hook: Node3D = _player._bot_named("GrapplingHook1")
	_player._bot_teleport(_player._bot_by_item(hook))
	await _seconds(0.5)
	hook.request_pickup()
	await _until(func() -> bool: return _player.held_item() == hook and hook._pending == 0, "the hook in hand")
	await _go("in front")
	_check(hook.visible, "the hook shows in the hand")
	await _up("in front, drifting")
	await process_frame
	_check(not hook.is_visible_in_tree(), "what's in hand doesn't cover the screen")
	_key("use_item", true)
	await _seconds(0.2)
	_check(not hook.is_attached(), "the hook doesn't fire at the screen")
	_key("use_item", false)
	await _seconds(0.1)
	_terminal.request("leave")
	await _until(func() -> bool: return _player.using_terminal() == null, "to have left")
	await physics_frame
	await physics_frame
	_check(_player.view_is_away(), "the view is still on its way back")
	_check(_player.interact_target() == _terminal, "E goes by the eyes on the way back")
	var eyes: Transform3D = _player._camera.global_transform
	_key("use_item", true)
	await _until(func() -> bool: return hook.is_attached(), "the hook to catch, fired on the way back")
	var off: Vector3 = hook.anchor() - eyes.origin
	_check(off.cross(-eyes.basis.z).length() < 0.05, "it was fired from the eyes: %.3f m beside their line" % off.cross(-eyes.basis.z).length())
	_key("use_item", false)
	await _until(func() -> bool: return not _player.view_is_away() and not hook.is_attached(), "the view to be back")
	await process_frame
	await process_frame
	_check(hook.is_visible_in_tree(), "the hook shows again")
	_player._bot_teleport(_player._bot_at_desk(-1.5, 3.6))  # Not to drift in front of the glass.
	await _seconds(0.5)
	hook.request_release(_player.hand_transform(), Vector3.ZERO)
	await _until(func() -> bool: return _player.held_item() == null, "an empty hand")

	# Tilted, after flying with the jetpack.
	_tell("jetpack")
	await _until(func() -> bool: return _player.has_jetpack, "the jetpack")
	await _go("in front")
	_player._head.basis = _player._head.basis * Basis(Vector3.BACK, 0.6)
	await physics_frame
	await physics_frame
	before = _eyes()
	var stood := _player.global_position
	_player._interact()
	await _until(func() -> bool: return _view.away >= 1.0, "the view to get there, tilted")
	_check_view("tilted")
	_tell_look()
	_tell("tilted")
	await _told("steady")
	_check(_same(_eyes(), before), "still tilted under it: %s" % _eyes())
	_check(_player.global_position.distance_to(stood) < 0.02, "doesn't drift at the screen: %.3f m" % _player.global_position.distance_to(stood))
	await _down("in front, tilted")
	_check(_same(_eyes(), before), "and tilted as before after")
	root.get_node("GameState").request_gravity(true)
	await _until(func() -> bool: return root.get_node("GameState").gravity_on, "gravity to come back")
	await _seconds(0.8)

	# An alarm, being moved away and a blackout. Then the session ends.
	await _go("in front")
	before = _eyes()
	await _up("in front, before the alarm")
	_tell("alarm")
	await _until(func() -> bool: return _player.using_terminal() == null and not _player.view_is_away(), "the alarm to send the view back")
	_check(_same(_eyes(), before), "the alarm sends it back where it was")
	_tell("ended")
	await _told("clear")
	await _go("in front")
	await _up("in front, before being moved")
	_player._bot_teleport(_player._bot_at_desk(0.0, 3.6))
	await _until(func() -> bool: return _player.using_terminal() == null, "being moved to end it")
	await process_frame
	await process_frame
	_check(not _player.view_is_away() and root.get_camera_3d() == _player._camera, "the view cuts to where the player is now")
	await _go("in front")
	await _up("in front, before the blackout")
	_tell("blackout")
	await _until(func() -> bool: return _player.is_blacked_out(), "the blackout")
	await _until(func() -> bool: return _player.using_terminal() == null and not _player.view_is_away(), "the blackout to send the view back")
	_check(_player.is_blacked_out(), "before the player wakes up")
	await _until(func() -> bool: return not _player.is_blacked_out(), "to wake up")
	await _until(func() -> bool:
		return get_first_node_in_group("life_support").breathing_of(_player.peer_id())[0] != BLACKOUT, "to breathe again")
	await _go("in front")
	await _up("in front, before the end")
	_tell("last")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit", TOLD_LIMIT_S)
	for i in 3:
		await process_frame
	_check(root.get_camera_3d() == root.get_node("Main/MenuCamera"), "the menu's camera has the view after the session")


# --- The view ---------------------------------------------------------------------

## The glass in each field of view and window, by hand from where the view would be.
func _shares() -> void:
	for degrees: int in FIELDS:
		for window in WINDOWS:
			_check_frame(_terminal_view.place(_terminal.glass.global_transform, degrees, window), degrees, window,
				"%d degrees in %s" % [degrees, window])


## The way there from everywhere around the terminal that E works from: it's never a cut.
func _sweep() -> void:
	var places := 0
	var cuts := 0
	for x in range(-24, 25, 3):
		for z in range(2, 26, 3):
			for up: float in [0.05, 0.5, 1.0]:
				var feet: Vector3 = _terminal.global_transform * Vector3(x * 0.1, up, z * 0.1)
				if not _player._fits(feet, false):
					continue
				var eyes := feet + Vector3.UP * 1.6
				var hit := _player.get_world_3d().direct_space_state.intersect_ray(
					PhysicsRayQueryParameters3D.create(eyes, eyes + eyes.direction_to(_terminal.glass.global_position) * 1.8, 1))
				if hit.is_empty() or hit.collider != _terminal:
					continue
				places += 1
				for degrees: int in FIELDS:
					var to: Vector3 = _terminal_view.place(_terminal.glass.global_transform, degrees, WINDOWS[0]).origin
					cuts += 0 if _view._is_clear(eyes, to) else 1
	print("CHECK %d places to step up from, %d cuts" % [places, cuts])
	_check(places > 20 and cuts == 0, "the way is clear from all of %d places: %d cuts" % [places, cuts])


func _check_view(what: String) -> void:
	_check(_view.away >= 1.0, "the view got there, %s" % what)
	_check_frame(_view.global_transform, _view.fov, root.get_visible_rect().size, what)


func _check_frame(at: Transform3D, degrees: float, window: Vector2, what: String) -> void:
	var glass: Transform3D = _terminal.glass.global_transform
	var high := tan(deg_to_rad(degrees) / 2.0)
	var most := Vector2.ZERO
	var space := _player.get_world_3d().direct_space_state
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		var place := glass * Vector3(corner.x * GLASS.x / 2.0, corner.y * GLASS.y / 2.0, 0.0)
		var local := at.affine_inverse() * place
		var seen := Vector2(local.x / (high * window.x / window.y), local.y / high) / -local.z
		_check(local.z < 0.0 and absf(seen.x) < 0.97 and absf(seen.y) < 0.97, "corner %s is in view, %s: %s" % [corner, what, seen])
		if corner == Vector2.ZERO:
			_check(seen.length() < 0.005, "the middle of the glass is in the middle, %s: %s" % [what, seen])
		else:
			most = most.max(seen.abs())
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at.origin, place + glass.basis.z * 0.06, 7))
		_check(hit.is_empty() or hit.collider == _player, "nothing is in front of %s, %s: %s" % [corner, what, hit.get("collider")])
	_check(is_equal_approx(most.y, 0.8) or (most.y < 0.8 and is_equal_approx(most.x, 0.92)), "it fills the view, %s: %s" % [what, most])
	_check(at.basis.y.angle_to(Vector3.UP) < SAME_ANGLE, "it's upright, %s" % what)
	_check(not _is_inside(at.origin), "the view isn't in anything solid, %s" % what)


## Whether a place is in something solid, or so near that it would show the inside.
func _is_inside(at: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = 0.06
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = ball
	params.collision_mask = 1
	params.transform = Transform3D(Basis.IDENTITY, at)
	return not _player.get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty()


func _eyes() -> Transform3D:
	return Transform3D(_player._camera.global_basis, _player.global_position)


func _same(one: Transform3D, other: Transform3D) -> bool:
	return one.origin.distance_to(other.origin) < SAME_M \
		and one.basis.get_rotation_quaternion().angle_to(other.basis.get_rotation_quaternion()) < SAME_ANGLE


## Where a player is and which way their eyes look and tilt, for the log.
func _stands(at: Vector3, yaw: float, head: Quaternion) -> String:
	var eyes := Basis(Vector3.UP, yaw) * Basis(head)
	return "%s %s %s" % [at.snappedf(0.1), (-eyes.z).snappedf(0.1), eyes.y.snappedf(0.1)]


# --- What they do -------------------------------------------------------------------

## For tools/contract_test.sh to compare with what the others see.
func _tell_look() -> void:
	print("STANDS %s" % _stands(_player.global_position, _player.rotation.y, _player._head.quaternion))


func _go(where: String) -> void:
	var spot: Vector2 = PLACES[where]
	_player._bot_look_from(_player._bot_in_front(_terminal, 0.5 + spot.y, spot.x), _terminal.glass)
	for i in 3:
		await physics_frame
	await _until(func() -> bool:
		if not _player._bot_arrived():
			_player._bot_ask_host.rpc_id(1, _player.global_position)
		return _player._bot_can_step_up(), "to aim at the free terminal from %s" % where)
	# Landed, or at rest in zero-g.
	await _until(func() -> bool: return _player.velocity.length() < 0.001, "to stand still at %s" % where)
	for i in 3:
		await physics_frame


## Steps up, and follows the view on its way.
func _up(where: String) -> void:
	_player._interact()
	await _until(func() -> bool: return _view.away > 0.0, "the view to set off from %s" % where)
	await _way(where, func() -> bool: return _view.away >= 1.0)


func _down(where: String) -> void:
	await _key_tap("interact")
	await _until(func() -> bool: return _player.using_terminal() == null, "to step away, %s" % where)
	await _way(where, func() -> bool: return not _player.view_is_away())
	_check(root.get_camera_3d() == _player._camera, "the eyes have the view again, %s" % where)


func _way(where: String, done: Callable) -> void:
	var from := Time.get_ticks_msec()
	while not done.call():
		if _view.away > 0.0:
			_check(not _is_inside(_view.global_position), "the way is clear, %s, at %.2f" % [where, _view.away])
		await process_frame
		if Time.get_ticks_msec() - from > 5000:
			_check(false, "the view got stuck, %s" % where)
			return


func _key_tap(action: String) -> void:
	for down: bool in [true, false]:
		_key(action, down)
		await process_frame
		await process_frame


## A press or a release of a key, as an event.
func _key(action: String, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


# --- Helpers --------------------------------------------------------------------------

func _client_id() -> int:
	return _mate().peer_id()


func _mate() -> Node3D:
	return root.get_node("Main/Players").get_children().filter(func(player: Node) -> bool:
		return player.peer_id() != 1 and player.look.name != "seen" and player != _player)[0]


func _tell(word: String) -> void:
	_player._bot_tell(word)


func _told(word: String) -> void:
	await _until(_player._bot_told.bind(word), "\"%s\"" % word, TOLD_LIMIT_S)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _until(done: Callable, what: String, limit_s := LIMIT_S) -> void:
	var from := Time.get_ticks_msec()
	while not done.call():
		if Time.get_ticks_msec() - from > limit_s * 1000.0:
			print("FAIL: %s waited too long for %s" % [_role, what])
			quit(1)
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame
