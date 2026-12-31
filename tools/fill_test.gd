extends SceneTree
## The players of tools/fill_test.sh aboard the Jerry-Rig v2, one per ROLE. "host", "client"
## and "late" are one session: the client works the air store's filling station with the real
## keys, the host checks what it owns, and the late one joins while a tank fills. "save" hosts
## with a save, leaves a tank in the cradle with the valve open and quits, and "resume" hosts
## with that save again.
##
## The host says what comes next with its name (Player._bot_tell()), and the others answer
## with theirs. While the first tank fills, all three log its air with the time, which the
## script compares. It doesn't use class names, because a -s script compiles before the
## autoloads exist.

const LIMIT_S := 15.0
## A whole tank is filled between two words.
const TOLD_LIMIT_S := 45.0
const LOOSE := 0
const HELD := 1
const SECURED := 2
const WORN := 3
const FROM_TANK := 1  # LifeSupport.Source.TANK
## FillValve.State
const IDLE := 0
const FILLING := 1
const FULL := 2
const DOWN := 3

var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _tank: Node3D
var _cradle: Node3D
var _valve: Node3D
var _recycler: Node3D
var _air: Node


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/World/ItemSpawns") == null:
		await process_frame
	await process_frame
	if _role in ["save", "resume"]:
		_check(root.get_node("Main").host(_port) == OK, "hosting")
	elif _role == "host":
		root.get_node("Network").host(_port)
	else:
		while _role == "late" and not FileAccess.file_exists(OS.get_environment("GO")):
			await process_frame
		root.get_node("Network").join("127.0.0.1", _port)
	_cradle = root.find_child("FillCradle", true, false)
	_valve = root.find_child("FillValve", true, false)
	_recycler = get_first_node_in_group("ship_systems")
	_air = get_first_node_in_group("life_support")
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	await _until(func() -> bool: return _player._bot_named("AirTank3") != null, "the air tank")
	_tank = _player._bot_named("AirTank3")
	match _role:
		"host":
			await _host()
		"client":
			await _client()
		"late":
			await _late()
		"save":
			await _save()
		"resume":
			await _resume()
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- The host ----------------------------------------------------------------------------

func _host() -> void:
	_check(_valve.value == 0 and _cradle.host_occupant() == null, "it starts shut and empty")
	_check(not _cradle.accepts(_player._bot_named("Tank2")), "it takes no plain tank")
	_player._bot_teleport(Vector3(-4.7, 0.05, 1.0))
	_tank.air = 0.0
	await _told("aboard")
	_say("empty")
	await _told("ok-empty")
	_check(_valve.value == 0, "the valve can't be opened over an empty cradle")

	# A whole tank, with the late one joining partway.
	_say("fill")
	await _until(func() -> bool: return _tank.net_state == SECURED and _tank.net_socket == "FillCradle", "the tank in the cradle")
	await _seconds(0.4)
	_check(_tank.air == 0.0, "it doesn't fill with the valve shut")
	_say("open")
	await _until(func() -> bool: return _valve.value == 1, "the valve to open")
	var since := Time.get_ticks_msec()
	await _until(func() -> bool: return _tank.air > 0.12, "some air", 6.0)
	print("CHECK start the late joiner")
	while _tank.air < 1.0 and Time.get_ticks_msec() - since < 40000:
		_log_air()
		await _seconds(0.1)
	var took := (Time.get_ticks_msec() - since) / 1000.0
	_check(absf(took - _valve.FILL_S) < 0.6, "an empty tank is full after %.1f s" % took)
	await _told("ok-full", 2)
	_check(_tank.air == 1.0 and _valve.value == 0 and _valve.state() == FULL, "it's full and the valve shut itself: %.3f" % _tank.air)

	# Worn, and breathed from, with the recycler down and no air in the cabin.
	_say("wear")
	await _until(func() -> bool: return _tank.net_state == WORN, "the client to wear it")
	_recycler.host_fail()
	_air.cabin_air = 0.0
	await _until(func() -> bool: return _tank.air < 0.985, "them to breathe from it", 5.0)
	await _told("breathed")
	_player._bot_named("AirTank4").air = 0.5
	_say("down")
	await _told("ok-down", 2)
	_check(_valve.value == 0 and _player._bot_named("AirTank4").air == 0.5, "nothing fills while the recycler is down")

	# Stopped in each way, with what's in it kept.
	_repair()
	_air.cabin_air = 1.0
	_tank = _player._bot_named("AirTank4")
	_say("shut")
	await _stops("shut", 0.5)
	_say("fail")
	await _until(func() -> bool: return _valve.value == 1, "the valve to open again")
	await _seconds(1.0)
	_recycler.host_fail()
	await _stops("fail", 0.55)
	_repair()
	_say("take")
	await _stops("take", 0.55)
	_check(_tank.net_state == HELD, "the client has the tank: %s" % _tank.describe())
	_say("end")  # The host ends it, so nothing is still being sent to someone who left.
	await _told("bye", 2)


## Waits until both have seen it stop, and checks that the tank got something and keeps it.
func _stops(how: String, from: float) -> void:
	await _told("ok-%s" % how, 2)
	var had: float = _tank.air
	_check(_valve.value == 0 and had > from and had < 1.0, "%s stopped it at %.2f" % [how, had])
	await _seconds(0.5)
	_check(_tank.air == had, "and it keeps that: %.2f" % _tank.air)


func _repair() -> void:
	_recycler.get_node("RecyclerSocket").host_occupant().host_set_spent(false)


# --- The client ----------------------------------------------------------------------------

func _client() -> void:
	_player._bot_tell("aboard")
	await _told("empty")
	await _refused("no air tank")
	_player._bot_tell("ok-empty")

	await _told("fill")
	await _aim(_player._bot_by_item(_tank), _tank)
	await _tap()
	await _until(func() -> bool: return _tank.net_holder == _player.peer_id(), "the tank in hand")
	await _aim(_before(_cradle), _cradle)
	_check(_player.hud_state().hint == "E: put the air tank in, to fill it", "the cradle says: %s" % _player.hud_state().hint)
	await _tap()
	await _until(func() -> bool: return _tank.net_state == SECURED, "the tank in the cradle")
	_check(_valve.state() == IDLE, "the lamp is dark until the valve is open")
	await _told("open")
	await _open()
	while _valve.value == 1:
		_log_air()
		await _seconds(0.1)
	await _sees_full()
	await _refused("full")
	_player._bot_tell("ok-full")

	await _told("wear")
	await _take()
	_player._bot_look_from(Vector3(-7.4, 0.05, 4.7), _player._bot_named("Tank2"))
	_tank.request_wear()
	await _until(func() -> bool: return _air.breathing_of(_player.peer_id())[0] == FROM_TANK, "to breathe from it")
	await _until(func() -> bool: return _tank.air < 0.99, "it to go down")
	_player._bot_tell("breathed")
	await _told("down")
	_tank = _player._bot_named("AirTank4")
	await _until(func() -> bool: return absf(_tank.air - 0.5) < 0.01, "the half-full tank")
	await _put_in()
	await _refused("oxygen recycler")
	await _sees_down()

	await _told("shut")
	await _until(func() -> bool: return not _recycler.is_failed(), "the recycler to work")
	await _open()
	await _seconds(1.0)
	_check(_player.hud_state().hint.begins_with("E: shut the valve"), "an open one says: %s" % _player.hud_state().hint)
	await _tap()
	_check(_valve.value == 0, "it shuts at once")
	await _sees_stop("shut")
	await _told("fail")
	await _open()
	await _until(_recycler.is_failed, "the recycler to fail")
	await _sees_stop("fail")
	await _told("take")
	await _until(func() -> bool: return not _recycler.is_failed(), "the recycler to work")
	await _open()
	await _seconds(1.0)
	await _take()
	await _sees_stop("take")
	await _ends()


# --- The late joiner -------------------------------------------------------------------------

func _late() -> void:
	await _until(func() -> bool: return _valve.value == 1, "the valve, open", 3.0)
	_check(_cradle.shown_occupant() == _tank and _tank.air > 0.1 and _tank.air < 0.9, "a tank that's filling: %s" % _tank.describe())
	_check(_valve.state() == FILLING and _cradle.get_node("HoseOn").visible, "the lamp and the hose say so")
	_player._bot_teleport(Vector3(-6.6, 0.05, 4.0))
	while _valve.value == 1:
		_log_air()
		await _seconds(0.1)
	await _sees_full()
	_player._bot_tell("ok-full")
	await _told("down")
	await _sees_down()
	_tank = _player._bot_named("AirTank4")
	for how: String in ["shut", "fail", "take"]:
		await _told(how)
		await _until(func() -> bool: return _valve.value == 1, "the valve to open to %s" % how)
		await _sees_stop(how)
	await _ends()


# --- Quitting and hosting again ------------------------------------------------------------------

func _save() -> void:
	_tank.air = 0.3
	_tank.host_secure(_cradle)
	_player._bot_look_from(_before(_valve), _valve)
	await physics_frame
	_valve.interact(_player)
	await _until(func() -> bool: return _tank.air > 0.35, "some air")
	_check(_valve.value == 1, "it quits with the valve open")
	print("SAVED %.2f" % _tank.air)


func _resume() -> void:
	print("RESUMED %.2f" % _tank.air)
	_check(_tank.net_state == SECURED and _tank.net_socket == "FillCradle", "the tank is in the cradle: %s" % _tank.describe())
	_check(_valve.value == 0, "the valve is shut")
	var had: float = _tank.air
	await _seconds(0.5)
	_check(_tank.air == had and had > 0.34 and had < 0.5, "with the air it had: %.2f" % had)


# --- What more than one does ---------------------------------------------------------------------

## The valve says why it won't open, a tap does nothing, and the host refuses it too.
func _refused(why: String) -> void:
	await _aim(_before(_valve), _valve)
	await _until(func() -> bool: return why in _player.hud_state().hint, "the valve to say \"%s\"" % why, 3.0)
	_check(not _player.hud_state().hint.begins_with("E:"), "it offers nothing: %s" % _player.hud_state().hint)
	await _tap()
	_check(_valve.value == 0 and not _valve._is_waiting(), "a tap does nothing")
	_valve._set_value(1)  # As from a peer that doesn't know yet.
	await _until(func() -> bool: return not _valve._is_waiting(), "the host's answer")
	_check(_valve.value == 0, "the host refuses: %s" % why)


func _open() -> void:
	await _aim(_before(_valve), _valve)
	await _until(func() -> bool: return _player.hud_state().hint == "E: open the valve, to fill the tank", "a valve that opens, not: %s" % _player.hud_state().hint)
	await _tap()
	_check(_valve.value == 1, "the valve opens at once")
	await _until(func() -> bool: return _valve._host_value == 1, "the host to open it")


## The tank out of the cradle, by hand.
func _take() -> void:
	await _aim(_before(_cradle), _tank)
	await _tap()
	await _until(func() -> bool: return _tank.net_state == HELD and _tank.net_holder == _player.peer_id(), "the tank in hand")


func _put_in() -> void:
	await _aim(_player._bot_by_item(_tank), _tank)
	await _tap()
	await _until(func() -> bool: return _tank.net_holder == _player.peer_id(), "the next tank in hand")
	await _aim(_before(_cradle), _cradle)
	await _tap()
	await _until(func() -> bool: return _tank.net_state == SECURED, "the next tank in the cradle")


func _sees_full() -> void:
	await _until(func() -> bool: return _tank.air == 1.0, "a full tank", 3.0)
	await process_frame
	await process_frame
	var needle: Node3D = _cradle.get_node("Needle")
	_check(_valve.value == 0 and _valve.state() == FULL and _cradle._shown_state == FULL, "the valve is shut and the lamp says full")
	_check(absf(angle_difference(needle.rotation.z, deg_to_rad(-40.0))) < 0.001, "the station's gauge is at the end")


func _sees_down() -> void:
	await _until(func() -> bool: return _cradle._shown_state == DOWN, "the lamp to say it doesn't work")
	_player._bot_tell("ok-down")


func _ends() -> void:
	await _told("end")
	_player._bot_tell("bye")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")


func _sees_stop(how: String) -> void:
	await _until(func() -> bool: return _valve.value == 0, "the valve to shut after %s" % how)
	await _seconds(0.4)
	var had: float = _tank.air
	await _seconds(0.3)
	_check(_tank.air == had, "%s: the air stays at %.2f" % [how, had])
	_check(_valve.state() == (DOWN if how == "fail" else IDLE), "%s: the lamp shows %d" % [how, _valve.state()])
	_player._bot_tell("ok-%s" % how)


func _log_air() -> void:
	print("AIR %.3f %.4f" % [fmod(Time.get_unix_time_from_system(), 100000.0), _tank.air])


# --- Helpers --------------------------------------------------------------------------------------

## Stands there and looks at it, and waits for the host to see that too.
func _aim(at: Vector3, target: Node3D) -> void:
	_player._bot_look_from(at, target)
	await _until(func() -> bool:
		if not _player._bot_arrived():
			_player._bot_ask_host.rpc_id(1, _player.global_position)
		return _player._bot_arrived() and _player.interact_target() == target, "to aim at %s" % target.name)


func _before(what: Node3D) -> Vector3:
	return Vector3(what.global_position.x, 0.05, 5.5)


func _tap() -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)
		await _seconds(0.08)


func _others() -> Array:
	return get_nodes_in_group("players").filter(func(one: Node3D) -> bool: return one != _player)


func _say(word: String) -> void:
	print("CHECK says %s" % word)
	_player._bot_tell(word)


## Waits for `count` others to have said the word.
func _told(word: String, count := 1) -> void:
	await _until(func() -> bool: return _others().filter(func(one: Node3D) -> bool: return one.look.name == word).size() >= count, "\"%s\"" % word, TOLD_LIMIT_S)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print("  %s: %s" % ["ok" if ok else "FAILED: %s" % _role, what])


func _until(done: Callable, what: String, limit := LIMIT_S) -> void:
	var deadline := Time.get_ticks_msec() + int(limit * 1000)
	while not done.call():
		if Time.get_ticks_msec() > deadline:
			print("  FAILED: %s: waited for %s. %s, %s" % [_role, what, _tank.describe() if _tank else "?", _valve.describe()])
			quit(1)
			await create_timer(10.0).timeout
		await physics_frame


func _seconds(time: float) -> void:
	await create_timer(time).timeout
