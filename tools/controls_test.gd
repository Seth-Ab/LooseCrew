extends SceneTree
## The four players of tools/controls_test.sh, one per ROLE: "host", "one", "two" and
## "late". They work the test room's control panel with real key events, and with mouse
## movement through Player._mouse_moved() (a headless mouse can't be captured). They
## wait for each other with the bots' words (Player._bot_tell()), not for fixed times.
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 25.0  # For one step.
# For another player's word, which can come after dozens of their steps: 20 s of them with
# --latency=120. Longer than LIMIT_S, so whoever is stuck says so before the others give up.
const TOLD_LIMIT_S := 60.0
const STEP_PIXELS := 45.0  # TurnControl.PIXELS_PER_STEP, checked below.
const STAND_BACK := 1.0
# How far the view may be off after a physics tick has worked the same angle out again: it
# comes back rounded, and half a turn as PI or -PI. A turn by one pixel is 25 times this.
const SAME_ANGLE := 0.0001

var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _panel: Node3D


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/World/ControlPanel") == null:
		await process_frame
	await process_frame
	_panel = root.get_node("Main/World/ControlPanel")
	if _role == "host":
		root.get_node("Network").host(_port)
	else:
		root.get_node("Network").join("127.0.0.1", _port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	_check(_control("Dial").PIXELS_PER_STEP == STEP_PIXELS, "STEP_PIXELS is the dial's")
	match _role:
		"host":
			await _host()
		"one":
			await _one()
		"two":
			await _two()
		"late":
			await _late()
	_finish()


func _finish() -> void:
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- The players ------------------------------------------------------------------

func _host() -> void:
	await _told("worked")
	_check_values("after client one", [4, 0, 0, 6, 6])
	# A race for the dial: both clients take hold on the same word.
	await _until(func() -> bool: return _player._bot_all_told("in place", 2), "both clients at the dial")
	_tell("race")
	await _told("raced")
	# Client one holds the dial at 2 while the late joiner arrives.
	await _until(func() -> bool: return _control("Dial").holder != 0 and _control("Dial").value == 2, "client one to hold the dial at 2")
	print("CHECK start the late joiner")
	await _told("seen")
	_tell("seen all")
	# An alarm. Only this peer has it, so only the host can end the hold.
	await _told("alarm")
	_check(_control("Dial").holder != 0, "client one holds the dial before the alarm")
	var system := FakeSystem.new()
	system.add_to_group("ship_systems")
	root.add_child(system)
	await _told("ended")
	_check(_control("Dial").holder == 0, "the alarm ended the hold")
	system.free()
	_tell("all clear")
	# The holder leaves.
	await _told("leaving")
	var dial := _control("Dial")
	_check(dial.holder != 0 and dial.value == 7, "client one holds the dial at 7 before it leaves: %s" % dial.describe())
	print("CHECK stop client one")
	await _until(func() -> bool: return dial.holder == 0, "the dial to be free after its holder left")
	_check(dial.value == 7, "the dial kept its value when its holder left")
	_tell("left")
	await _told("turned")
	# The host's own hand.
	await _go_to("Wheel")
	await _hold("Wheel", func() -> void: await _mouse(3))
	_check(_control("Wheel").value == 1, "the host turned the wheel past 9: %d" % _control("Wheel").value)
	_tell("last")
	await _until(func() -> bool: return _player._bot_all_told("final", 2), "both clients to finish")
	_final()


func _one() -> void:
	await _until(_player._bot_go, "the start")
	# With gravity on, then in zero-g while gripping.
	await _work_all(false)
	root.get_node("GameState").request_gravity(false)
	await _until(func() -> bool: return not root.get_node("GameState").gravity_on, "gravity to go off")
	await _work_all(true)
	root.get_node("GameState").request_gravity(true)
	await _until(func() -> bool: return root.get_node("GameState").gravity_on, "gravity to come back")
	_check_values("in the end", [4, 0, 0, 6, 6])
	_tell("worked")
	await _race()

	# Holding it, for the other client and the late joiner to see.
	var dial := _control("Dial")
	await _go_to("Dial")
	_e(true)
	await _until(func() -> bool: return dial.holder == _player.peer_id(), "to hold the dial")
	await _mouse(2 - dial.value)
	await _told("seen all")
	_check(_player.turning() == dial, "still holds the dial while the other uses the wheel")

	# What ends a hold: the input locked, walking away, a blackout and an alarm.
	_player.input_locked = true
	await _ended("a locked input")
	_player.input_locked = false
	_e(false)
	await _hold_again()
	_player._bot_teleport(Vector3(0, 0.05, 1.0))
	await _ended("moving away")
	_e(false)
	await _hold_again()
	_player.black_out(Vector3(-2, 0.1, 2))
	await _ended("a blackout")
	_e(false)
	await _until(func() -> bool: return not _player.is_blacked_out(), "to wake up")
	await _hold_again()
	_tell("alarm")
	await _ended("an alarm")
	_e(false)
	# During it the host refuses, even though this peer hasn't heard of the alarm.
	await _seconds(0.3)
	_e(true)
	await _until(func() -> bool: return _player.turning() == null and not dial._is_waiting(), "the host to refuse the dial in an alarm")
	_e(false)
	_check(dial.value == 2, "none of that changed the dial: %d" % dial.value)
	_tell("ended")
	await _told("all clear")
	await _hold_again()
	await _mouse(5)
	await _until(func() -> bool: return dial._host_value == 7 and not dial._is_waiting(), "the host to have 7")
	_tell("leaving")
	# The shell script stops this process, with the dial in hand.
	await _seconds(LIMIT_S)


func _two() -> void:
	await _told("worked")
	_check_values("as the other client sees it", [4, 0, 0, 6, 6])
	await _race()
	_tell("raced")
	var dial := _control("Dial")
	await _until(func() -> bool: return dial.holder != 0 and dial.value == 2, "client one to hold the dial at 2")
	await _go_to("Dial")
	_check("is using the dial" in _player.hud_state().hint, "is told who holds the dial: %s" % _player.hud_state().hint)
	_e(true)
	await process_frame
	await process_frame
	_check(_player.turning() == null, "can't take a dial someone holds")
	_e(false)
	# A request sent anyway, as from a stale view, is refused.
	dial._ask(dial.TAKE)
	dial._set_value(9)
	_check(dial.value == 9, "a request shows at once")
	await _until(func() -> bool: return not dial._is_waiting(), "the host's answer")
	_check(dial.value == 2 and dial.holder != _player.peer_id(), "a refused request undoes itself: %s" % dial.describe())
	# A different control works meanwhile.
	await _go_to("Wheel")
	await _hold("Wheel", func() -> void: await _mouse(2))
	await _until(func() -> bool: return _control("Wheel")._host_value == 8, "the wheel to be at 8")
	_check(dial.holder != 0, "the dial is still held")
	await _told("left")
	_check(dial.holder == 0 and dial.value == 7, "the dial is free and kept its value: %s" % dial.describe())
	await _go_to("Dial")
	await _hold("Dial", func() -> void: await _mouse(-3))
	await _until(func() -> bool: return dial._host_value == 4 and dial.holder == 0, "the dial to be at 4")
	_tell("turned")
	await _last()


func _late() -> void:
	var dial := _control("Dial")
	await _until(func() -> bool: return dial.holder != 0 and dial.value == 2, "the held dial")
	await _until(func() -> bool: return _control("Wheel").value == 8, "the wheel at 8")
	_check_values("as the late joiner found it", [4, 0, 0, 2, 8])
	_tell("seen")
	await _last()


func _last() -> void:
	await _told("last")
	await _seconds(0.5)
	_final()
	_tell("final")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")
	for control in ["Button", "Switch", "Key", "Dial", "Wheel"]:
		_check(_control(control).value == 0 and _control(control).holder == 0, "%s is reset with the session" % control)


# --- What they do -------------------------------------------------------------------

## Two presses, one flip, one turn of the key, 3 steps up on the dial and 2 down on the
## wheel. Every one must show on this peer in the same frame.
func _work_all(gripping: bool) -> void:
	var where := "in zero-g" if gripping else "with gravity"
	for control: String in ["Button", "Button", "Switch"]:
		await _go_to(control, gripping)
		var was: int = _control(control).value
		_e(true)
		await process_frame
		await process_frame
		_check(_control(control).value == (was + 1 if control == "Button" else 1 - was), "%s works %s" % [control, where])
		_e(false)
		await _settled(control)
	var key := _control("Key")
	await _go_to("Key", gripping)
	await _half_turn(where)
	var was: int = key.value
	await _hold("Key", func() -> void: await _seconds(0.9))
	await _settled("Key")
	_check(key.value == 1 - was and key.holder == 0, "holding E turns the key once %s: %s" % [where, key.describe()])
	for pair: Array in [["Dial", 3], ["Wheel", -2]]:
		var control := _control(pair[0])
		await _go_to(pair[0], gripping)
		was = control.value
		var yaw := _player.rotation.y
		var pitch: float = _player._head.rotation.x
		_e(true)
		await _until(func() -> bool: return _player.turning() == control, "to take hold of the %s" % pair[0])
		# The whole way in one frame, before the host can have heard of it.
		for i in absi(pair[1]):
			_player._mouse_moved(Vector2(STEP_PIXELS * signi(pair[1]), 0))
		var goal: int = posmod(was + pair[1], control.steps)
		_check(control.value == goal and is_equal_approx(control._at, control._hand), "%s follows the mouse at once %s" % [pair[0], where])
		_check(control._host_value == was, "before the host has answered")
		_check(_turned_from(yaw, pitch) < SAME_ANGLE, "the view stays still %s: it turned by %f" % [where, _turned_from(yaw, pitch)])
		_check(not gripping or _player.is_gripping(), "still grips")
		# Late answers mustn't pull it back.
		var steady := true
		while control._is_waiting():
			await process_frame
			steady = steady and control.value == goal
		_check(steady and control.value == goal and control._host_value == goal, "%s ends where the hand put it %s" % [pair[0], where])
		_e(false)
		await _until(func() -> bool: return _player.turning() == null and control.holder == 0, "to let go of the %s" % pair[0])
		_player._mouse_moved(Vector2(20, 0))
		_check(control.value == goal and _turned_from(yaw, pitch) > SAME_ANGLE, "the mouse turns the view again")
	# The ends: the dial stops, and the wheel goes round (it went from 0 to 8 above).
	if gripping:
		await _go_to("Dial", true)
		await _hold("Dial", func() -> void:
			await _mouse(30)
			_check(_control("Dial").value == 9, "the dial stops at 9")
			await _mouse(-30)
			_check(_control("Dial").value == 0, "the dial stops at 0")
			await _mouse(6))
		await _settled("Dial")
		_grip(false)


## Lets go of the key halfway, which must not turn it. The key turns by this peer's clock
## from when E goes down, so this doesn't wait for the host's answer first: with simulated
## latency that alone can take half as long as the key does. On a busy computer this process
## can also stall while E is down, for so long that the key is right to turn. That hold says
## nothing about letting go early, so it's undone and tried again.
func _half_turn(where: String) -> void:
	var key := _control("Key")
	for i in 5:
		var was: int = key.value
		var from := Time.get_ticks_msec()
		_e(true)
		await _until(func() -> bool: return _player._hold_target == key, "to take hold of the Key")
		await _seconds(0.3)
		_e(false)
		await _until(func() -> bool: return _player._hold_target == null, "to let go of the Key")
		var held_ms := Time.get_ticks_msec() - from  # From before E went down to after it came up.
		await _settled("Key")
		if held_ms < key.HOLD_MS:
			_check(key.value == was, "half a turn doesn't turn the key %s (%d ms)" % [where, held_ms])
			return
		print("CHECK stalled: held the key for %d ms" % held_ms)
		if key.value != was:
			await _hold("Key", func() -> void: await _seconds(0.9))
			await _settled("Key")
	_check(false, "a hold shorter than %d ms in 5 tries" % key.HOLD_MS)


func _race() -> void:
	var dial := _control("Dial")
	await _go_to("Dial")
	_tell("in place")
	await _told("race")
	_e(true)
	await _until(func() -> bool: return not dial._is_waiting() and dial.holder != 0, "the host to pick one")
	var won: bool = dial.holder == _player.peer_id()
	await physics_frame
	await physics_frame
	_check((_player.turning() == dial) == won, "holds the dial only if the host says so")
	print("CHECK race %s" % ("won" if won else "lost"))
	_tell("won" if won else "lost")
	await _told("lost" if won else "won")
	if won:
		await _mouse(-1)
		await _settled("Dial")
	else:
		_player._mouse_moved(Vector2(STEP_PIXELS * 2, 0))
	await _until(func() -> bool: return dial._host_value == 5, "the winner to turn it to 5")
	_check(dial.value == 5, "only the winner's hand turns it: %d" % dial.value)
	if won:
		await _told("saw it")
	else:
		_tell("saw it")
	_e(false)
	await _until(func() -> bool: return dial.holder == 0, "the dial to be free")
	if _role == "one":
		await _told("raced")


func _hold_again() -> void:
	await _go_to("Dial")
	_e(true)
	await _until(func() -> bool: return _control("Dial").holder == _player.peer_id() and not _control("Dial")._is_waiting(), "to hold the dial again")


func _ended(by: String) -> void:
	await _until(func() -> bool: return _player.turning() == null, "%s to end the hold" % by)
	await _until(func() -> bool: return _control("Dial").holder == 0, "the host to hear that %s ended it" % by)
	print("CHECK ended by %s" % by)


func _hold(control: String, action: Callable) -> void:
	_e(true)
	await _until(func() -> bool: return _control(control).holder == _player.peer_id(), "to hold the %s" % control)
	await action.call()
	_e(false)
	await _until(func() -> bool: return _player._hold_target == null, "to let go of the %s" % control)


## Turns the mouse `steps` steps, a third of one per frame.
func _mouse(steps: int) -> void:
	for i in absi(steps) * 3:
		_player._mouse_moved(Vector2(STEP_PIXELS / 3.0 * signi(steps), 0))
		await process_frame


## Stands in front of a control, aims at it, and waits until the host sees that.
func _go_to(control: String, gripping := false) -> void:
	_grip(false)
	await physics_frame
	await physics_frame
	var target := _control(control)
	# Each player takes their own side of the control so they stand shoulder-to-shoulder
	# rather than overlapping (PlayerPush parts overlapping players).
	var side := 0.5 if _role == "two" else -0.55 if _role == "host" else -0.5
	var offset: Vector3 = target.global_basis.x * side
	var at := Vector3(target.global_position.x + offset.x, 0.05, target.global_position.z - STAND_BACK + offset.z)
	_player._bot_look_from(at, target)
	# The controls are so close together that the view glides from one to the next (a
	# TickSmoother takes only a longer way for a teleport). E goes by what the view shows, so
	# until it's there E would work the control before.
	for i in 3:
		await physics_frame
	for i in 2:
		await process_frame
	if gripping:
		_grip(true)
		await _until(_player.is_gripping, "to grip at the %s" % control)
		await _seconds(0.4)  # Until the arm has settled.
		_player._bot_look_from(_player.global_position, target)
	await _until(func() -> bool:
		if not root.get_node("Network").is_in_session():
			return false
		if not _player._bot_arrived():
			_player._bot_ask_host.rpc_id(1, _player.global_position)
		return _player._bot_arrived() and _player.interact_target() == target, "to aim at the %s" % control)


func _settled(control: String) -> void:
	await _until(func() -> bool: return not _control(control)._is_waiting() and _control(control).holder in [0, _player.peer_id()], "the host's answer on the %s" % control)
	_check(_control(control).value == _control(control)._host_value, "%s shows what the host has" % control)


# --- Helpers --------------------------------------------------------------------------

func _control(what: String) -> Node:
	return _panel.get_node(what)


## How far the view has turned since it was at this yaw and pitch, in radians.
func _turned_from(yaw: float, pitch: float) -> float:
	return maxf(absf(angle_difference(yaw, _player.rotation.y)), absf(_player._head.rotation.x - pitch))


func _values() -> Array:
	return ["Button", "Switch", "Key", "Dial", "Wheel"].map(func(what: String) -> int: return _control(what).value)


func _check_values(when: String, want: Array) -> void:
	_check(_values() == want, "the values %s are %s, not %s" % [when, _values(), want])


func _final() -> void:
	print("FINAL %s" % [_values()])


func _e(down: bool) -> void:
	_key("interact", down)


func _grip(down: bool) -> void:
	_key("grip", down)


func _key(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


func _tell(word: String) -> void:
	_player._bot_tell(word)


func _told(word: String) -> void:
	await _until(_player._bot_told.bind(word), "\"%s\"" % word, TOLD_LIMIT_S)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)


func _until(true_when: Callable, what: String, limit_s := LIMIT_S) -> void:
	var deadline := Time.get_ticks_msec() + limit_s * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [limit_s, what])
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout


class FakeSystem extends Node:
	var system_name := "Test system"
	var compartment := "Test room"
	var fault := "Test"

	func is_failed() -> bool:
		return true
