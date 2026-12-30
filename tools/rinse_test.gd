extends SceneTree
## The four players of tools/rinse_test.sh, one per ROLE: "host", "one", "two" and "late".
## They work the rinse pump and its hose with real key events, and wait for each other with
## the bots' words (Player._bot_tell()), not for fixed times. A process that stalls can push
## later than it wanted. So each push is checked against where the needle really was
## (_push()), and made again if that wasn't where it should be.
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 30.0  # For one step.
const TOLD_LIMIT_S := 60.0  # For another player's word, which can come after many steps.
## Where to push, well inside: the green, beside it, and only in the wide green.
const IN_GREEN := Vector2(0.58, 0.77)
const BESIDE := Vector2(0.1, 0.35)
const ONLY_WIDE := Vector2(0.82, 0.88)

var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _pump: Node
var _hose: Node
var _gravity: Node


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.find_child("RinsePump", true, false) == null:
		await process_frame
	await process_frame
	_pump = root.find_child("RinsePump", true, false)
	_hose = root.find_child("RinseHose", true, false)
	_gravity = root.get_node("GameState")
	if _role == "host":
		root.get_node("Network").host(_port)
	else:
		root.get_node("Network").join("127.0.0.1", _port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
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
	_check_pace()
	_spare().host_secure(root.find_child("RinseCradle", true, false))
	_spare().host_set_spent(true)
	await _until(func() -> bool: return _player._bot_all_told("here", 2), "both clients")
	_tell("ready")
	await _told("late now")
	print("CHECK start the late joiner")
	await _told("seen")
	_say_swing()
	_tell("seen all")
	await _told("your turn")
	await _aim(_at_pump(), _pump)
	await _take()
	while _spare().spent:
		await _push(IN_GREEN)
	await _until(func() -> bool: return _pump.holder == 0, "the clean cartridge to end it")
	_check(_player.hud_state().hint == "The cartridge is clean", "the pump says: %s" % _player.hud_state().hint)
	_tell("clean")
	await _until(func() -> bool: return _player._bot_all_told("final", 2), "both clients to finish")
	_final()


func _one() -> void:
	_tell("here")
	await _told("ready")
	await _until(func() -> bool: return _spare().spent and _spare().net_socket == "RinseCradle", "the spent cartridge in the cradle")
	# Nobody pumps without the handle in hand.
	_pump._rpc_push.rpc_id(1, 800, true, 0)
	await _aim(_at_pump(), _pump)
	_check(_player.hud_state().hint == "E: take the pump's handle (rinsed 0 of 10)", "the pump says: %s" % _player.hud_state().hint)
	await _take()
	_check(_spare().rinsed == 0, "a push without the handle rinsed")
	await _push(IN_GREEN)
	_check(_spare().rinsed == 1, "a push in the green: %s" % _spare().detail())
	await _push(BESIDE)
	await _until(func() -> bool: return _pump.needle() == 0.0, "the needle to drop back")
	var pushes: int = _pump._pushes
	await _tap()
	_check(_pump.is_recovering() and _pump._pushes == pushes, "a push while the handle comes back up counts")
	await _push(ONLY_WIDE)
	_check(_spare().rinsed == 1, "pushes outside the green: %s" % _spare().detail())
	await _lie()
	_tell("alone")

	# With the hose held, let go, and held by someone who leaves.
	await _told("holding")
	await _until(_pump.is_steady, "a steady hose")
	await _seconds(0.1)
	_check(_pump._bands[1].visible and not _pump._bands[0].visible, "the green doesn't look wide")
	await _push(ONLY_WIDE)
	_check(_spare().rinsed == 2, "a push in the wide green: %s" % _spare().detail())
	_tell("wide")
	await _told("let go")
	await _until(func() -> bool: return not _pump.is_steady(), "the hose to be let go")
	await _seconds(0.1)
	_check(_pump._bands[0].visible and not _pump._bands[1].visible, "the green still looks wide")
	await _push(ONLY_WIDE)
	_check(_spare().rinsed == 2, "a push beside the narrow green: %s" % _spare().detail())
	_tell("narrow")
	await _told("again")
	_check(_pump.is_steady() and _pump._mine, "both hands for the late joiner to see: %s" % _pump.describe())
	_tell("late now")
	await _told("seen all")
	_say_swing()
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 3, "the helper to leave")
	await _until(func() -> bool: return not _pump.is_steady(), "the green to narrow when the helper leaves")
	await _push(ONLY_WIDE)
	_check(_spare().rinsed == 2, "a push after the helper left: %s" % _spare().detail())

	# What ends it, and the rinses stay.
	_player.reset_look(0.0, 1.0)
	await _ended("looking away")
	await _aim(_at_pump(), _pump)
	await _take()
	_player._bot_teleport(_away(-0.4))
	await _ended("moving away")
	await _aim(_at_pump(), _pump)
	await _take()
	_player.input_locked = true
	await _ended("a locked input")
	_player.input_locked = false
	await _aim(_at_pump(), _pump)
	await _take()
	_player.black_out(_wake())
	await _ended("a blackout")
	await _until(func() -> bool: return not _player.is_blacked_out(), "to wake up")

	# In zero-g, gripping.
	_gravity.request_gravity(false)
	await _until(func() -> bool: return not _gravity.gravity_on, "gravity to go off")
	await _aim(_at_pump(), _pump)
	_key("grip", true)
	await _until(_player.is_gripping, "to grip at the pump")
	await _seconds(0.4)  # Until the arm has settled.
	# The grip pulls the player in, and a moving eye looks past the needle, which lets go.
	await _until(func() -> bool: return _player.velocity.length() < 0.01, "the grip to come to rest")
	await _aim(_player.global_position, _pump)
	await _take()
	await _push(IN_GREEN)
	_check(_player.is_gripping() and _spare().rinsed == 3, "in zero-g: %s" % _spare().detail())
	_key("grip", false)
	_gravity.request_gravity(true)
	await _until(func() -> bool: return _gravity.gravity_on, "gravity to come back")
	_player._bot_teleport(_away(-0.4))
	await _ended("letting go")
	_tell("late turn")
	await _last()


func _two() -> void:
	_tell("here")
	await _told("alone")
	_check(_pump.holder != 0 and _spare().rinsed == 1, "as the other client sees it: %s, %s" % [_pump.describe(), _spare().detail()])
	await _aim(_at_hose(), _pump)
	_check("is using the rinse pump" in _player.hud_state().hint, "the pump in use says: %s" % _player.hud_state().hint)
	await _aim(_at_hose(), _hose)
	_check(_player.hud_state().hint == "Hold E: hold the hose steady for whoever pumps", "the hose says: %s" % _player.hud_state().hint)
	await _steady()
	_check(_player.hud_state().charge < 0.0, "a charge bar for holding the hose")
	_check(_player.hud_state().hint == "Holding the hose steady: the green is wider (rinsed 1 of 10)", "the held hose says: %s" % _player.hud_state().hint)
	_check(not _spare()._label.visible, "the cartridge's label covers the gauge")
	_tell("holding")
	await _told("wide")
	_key("interact", false)
	await _until(func() -> bool: return _hose.holder == 0, "the host to hear that the hose is free")
	_tell("let go")
	await _told("narrow")
	await _steady()
	_tell("again")
	await _told("seen all")
	_check(_hose.holder == _player.peer_id(), "still holds the hose")
	_say_swing()
	# And leaves, hose in hand.


func _late() -> void:
	await _until(func() -> bool: return _spare() != null and _pump.holder != 0, "someone at the pump")
	_check(_spare().rinsed == 2, "the late joiner found the cartridge %s" % _spare().detail())
	await _until(_pump.is_steady, "the wide green")
	await _until(func() -> bool: return _pump._bands[1].visible, "the green to look wide")
	await _until(func() -> bool: return _pump.needle() > 0.9, "the needle to swing")
	await _until(func() -> bool: return root.get_node("Network").pings_ms.has(1), "a ping")
	_tell("seen")
	await _told("seen all")
	_say_swing()
	await _told("late turn")
	_check(_spare().rinsed == 3 and _pump.holder == 0, "left for the late joiner: %s, %s" % [_spare().detail(), _pump.describe()])
	await _aim(_at_pump(), _pump)
	await _take()
	await _push(IN_GREEN)
	_check(_spare().rinsed == 4, "the late joiner's push: %s" % _spare().detail())
	_player._bot_teleport(_away(-1.1))
	await _ended("the late joiner stepping away")
	_tell("your turn")
	await _last()


func _last() -> void:
	await _told("clean")
	await _until(func() -> bool: return _pump.holder == 0 and _pump.needle() == 0.0, "the pump to come to rest")
	_final()
	_tell("final")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")
	_check(_pump.hand() == 0 and _hose.hand() == 0, "the pump and the hose are reset with the session")


# --- What they do -------------------------------------------------------------------

## The numbers in the ticket: about 20 s when every push is good, about 45 s when every
## other one is wasted. Both push the first time the needle passes the middle of the green.
func _check_pace() -> void:
	var middle := 0
	while _pump.swing(middle) < (_pump.GREEN.x + _pump.GREEN.y) / 2.0:
		middle += 1
	var good: float = 10 * (middle + _pump.GOOD_MS) / 1000.0
	var bad: float = good + 10 * (middle + _pump.WASTED_MS) / 1000.0
	_check(absf(good - 20.0) < 2.0 and absf(bad - 45.0) < 3.0, "a cartridge takes %.1f s done well and %.1f s done badly" % [good, bad])
	print("CHECK pace %.1f s, %.1f s" % [good, bad])


## A tap takes the handle, and the needle swings before the host has answered.
func _take() -> void:
	await _until(func() -> bool: return _pump.holder == 0, "a free pump")
	_e(true)
	await process_frame
	await process_frame
	_e(false)
	_check(_pump.hand() == _player.peer_id(), "a tap doesn't take the handle")
	await _until(func() -> bool: return _pump.holder == _player.peer_id(), "the host to hear of it")


## Pushes while the needle is between `at.x` and `at.y`. The push must have the result that
## this peer's own gauge showed, here at once and on the host.
func _push(at: Vector2) -> void:
	for i in 6:
		await _until(func() -> bool: return not _pump.is_recovering() and _pump.needle() >= at.x and _pump.needle() <= at.y, "the needle at %s" % at)
		var was: int = _spare().rinsed
		var pushes: int = _pump._pushes
		var wide: bool = _pump.is_steady()
		await _tap()
		_check(_pump._pushes == pushes + 1, "a tap doesn't push: %s" % _pump.describe())
		var height: float = _pump._height
		var good: bool = _pump.is_green(height, wide)
		_check(_pump._good == good and _pump.is_recovering(), "a push at %.2f shows as %s" % [height, _pump._good])
		if _role != "host":
			await _until(func() -> bool: return _pump._heard == _pump._pushes, "the host's answer")
		_check(_pump._good == good and is_equal_approx(_pump._height, height), "the host had it at %.2f, not %.2f" % [_pump._height, height])
		var now: int = _spare().rinsed if _spare().spent else 10
		_check(now == was + int(good), "a push at %.2f, %s green, rinsed %d" % [height, "wide" if wide else "narrow", now - was])
		if height >= at.x and height <= at.y:
			return
		print("CHECK stalled: pushed at %.2f" % height)
		if good and at != IN_GREEN:
			_check(false, "a push meant for %s came in the green: this computer is too busy" % at)
			return
	_check(false, "a push at %s in 6 tries" % at)


## Says that the green is wide when it isn't, and that it's later than it is. The host
## believes neither.
func _lie() -> void:
	await _until(func() -> bool: return not _pump.is_recovering() and _pump.needle() > ONLY_WIDE.x and _pump.needle() < ONLY_WIDE.y, "the needle beside the green")
	_pump._pushes += 1
	_pump._rpc_push.rpc_id(1, _pump._seen, true, _pump._pushes)
	await _until(func() -> bool: return _pump._heard == _pump._pushes, "the host's answer")
	_check(not _pump._good and _spare().rinsed == 1, "the host believed in a wide green")
	await _until(func() -> bool: return not _pump.is_recovering(), "the handle to come back up")
	var ahead: int = _pump._from + 800
	if ahead - _pump._now() < _pump.LAG_LIMIT_MS + 200:
		print("CHECK stalled: too late to push early")
		return
	_pump._pushes += 1
	_pump._rpc_push.rpc_id(1, ahead, false, _pump._pushes)
	await _until(func() -> bool: return _pump._heard == _pump._pushes, "the host's answer")
	_check(not _pump._good and _spare().rinsed == 1, "the host believed a clock that's ahead")


func _steady() -> void:
	_key("interact", true)
	await _until(func() -> bool: return _hose.holder == _player.peer_id(), "to hold the hose")


func _ended(by: String) -> void:
	await _until(func() -> bool: return _pump.hand() != _player.peer_id() and _pump.holder == 0, "%s to end it" % by)
	_check(_spare().rinsed >= 2, "%s kept the rinses: %s" % [by, _spare().detail()])
	print("CHECK ended by %s" % by)


func _aim(from: Vector3, target: Node3D) -> void:
	_player._bot_look_from(from, _pump._needle if target == _pump else target)
	await _until(func() -> bool:
		if not root.get_node("Network").is_in_session():
			return false
		if not _player._bot_arrived():
			_player._bot_ask_host.rpc_id(1, _player.global_position)
		return _player._bot_arrived() and _player.interact_target() == target, "to aim at %s" % target.name)


# --- Helpers --------------------------------------------------------------------------

## Where to stand relative to `what`, in its own frame (+Z out into the room).
func _by(what: Node3D, right: float, forward: float) -> Vector3:
	var at := what.global_transform * Vector3(right, 0.0, forward)
	return Vector3(at.x, 0.05, at.z)


# Clear of the port door beside the new ship's pump: a teleport into anything is pushed out,
# and in zero-g drifts on.
func _at_pump() -> Vector3:
	return _by(_pump, -0.45, 0.90)


func _at_hose() -> Vector3:
	return _by(_hose, -0.95, 0.72)


func _away(right: float) -> Vector3:
	return _by(_pump, right, 2.2)


func _wake() -> Vector3:
	var spawns := root.get_node("Main/World/SpawnPoints")
	return spawns.get_child(spawns.get_child_count() - 1).global_position


func _spare() -> Node:
	return _player._bot_named("Cartridge2")


## When the pump's clock was at 0, by this computer's clock, which all of them share.
func _say_swing() -> void:
	print("SWING zero %d from %d rinsed %d" % [Time.get_unix_time_from_system() * 1000.0 - _pump._now(), _pump._from, _spare().rinsed])


func _final() -> void:
	print("FINAL %s, pump %d, hose %d" % [_spare().detail(), _pump.holder, _hose.holder])


func _tap() -> void:
	_e(true)
	await process_frame
	await process_frame
	_e(false)
	await process_frame


func _e(down: bool) -> void:
	_key("interact", down)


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
