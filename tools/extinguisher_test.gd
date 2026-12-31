extends SceneTree
## The players of tools/extinguisher_test.sh aboard the Jerry-Rig v2, one per ROLE. The
## client uses the fire extinguisher with the real keys, the host checks what it owns and
## holds the client once, and the late one joins while the client sprays.
##
## The host says what comes next with its name (Player._bot_tell()), and the others answer
## with theirs. It doesn't use class names, because a -s script compiles before the autoloads
## exist.

const LIMIT_S := 15.0
## The late one waits for several of the others' parts.
const TOLD_LIMIT_S := 35.0
const HELD := 1
const SECURED := 2
const LOOSE := 0
## In the hold, over the cargo and clear of everything on the way to the bow.
const ADRIFT := Vector3(0, 2.4, 6.0)

var _role := OS.get_environment("ROLE")
var _failures := 0
var _player: Node3D
var _bottle: Node3D
var _state: Node


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/World/ItemSpawns") == null:
		await process_frame
	await process_frame
	var port := OS.get_environment("PORT").to_int()
	if _role == "host":
		root.get_node("Network").host(port)
	else:
		while _role == "late" and not FileAccess.file_exists(OS.get_environment("GO")):
			await process_frame
		root.get_node("Network").join("127.0.0.1", port)
	_state = root.get_node("GameState")
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	await _until(func() -> bool: return _find_bottle() != null, "the extinguisher")
	_bottle = _find_bottle()
	match _role:
		"host":
			await _host()
		"client":
			await _client()
		"late":
			await _late()
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- The host ----------------------------------------------------------------------------

func _host() -> void:
	_check(_bottle.net_state == SECURED and _bottle.net_socket == "FireBracket" and _bottle.charge == 1.0, "it starts full on its bracket: %s" % _bottle.describe())
	_player._bot_teleport(Vector3(3.0, 3.55, -8.0))
	await _told("aboard")
	var mate: Node3D = _others()[0]

	# With gravity on.
	_say("take")
	await _told("walked")
	_check(_bottle.net_holder == mate.peer_id(), "the client has it")
	_check(not _bottle.spraying and _bottle.charge < 0.97 and _bottle.charge > 0.75, "some of it is gone: %.2f" % _bottle.charge)
	_note("gravity on: %d%% left" % roundi(_bottle.charge * 100))

	# Without: the client flies, and the host sees where to.
	_state.request_gravity(false)
	_bottle.charge = 1.0
	await _seconds(0.3)
	_say("fly")
	await _until(func() -> bool: return _bottle.spraying, "the client to spray adrift")
	_check(_bottle.get_node("Cloud").emitting, "the host sees the cloud")
	await _until(func() -> bool: return mate.sync_velocity.length() > 2.0, "it to push them")
	_check(mate.sync_velocity.normalized().dot(mate.eyes().basis.z) > 0.95, "they go the other way: %s" % mate.sync_velocity.snappedf(0.01))
	# What a fire would ask.
	var eyes: Transform3D = mate.eyes()
	var ahead := -eyes.basis.z
	for want: Array in [[3.0, 0.0, 0.0, true], [6.0, 0.0, 0.0, false], [3.0, 40.0, 0.0, false], [3.0, 20.0, 0.6, true], [4.3, 0.0, 0.5, true], [2.0, 180.0, 0.0, false]]:
		var at: Vector3 = eyes.origin + ahead.rotated(eyes.basis.y, deg_to_rad(want[1])) * want[0]
		_check(_bottle.reaches(at, want[2]) == want[3], "%.1f m off at %d degrees, %.1f big: %s" % want)
	await _told("flew")
	_check(not _bottle.spraying, "letting go of the button stops it")
	await _seconds(0.3)
	_check(not _bottle.reaches(mate.eyes().origin - mate.eyes().basis.z), "it reaches nothing while it's off")

	# Holding on, and somebody joins meanwhile.
	_bottle.charge = 1.0
	_say("hold")
	await _until(func() -> bool: return _bottle.spraying, "the client to spray holding on")
	var wall_ahead: Transform3D = mate.eyes()
	_check(not _bottle.reaches(wall_ahead.origin - wall_ahead.basis.z * 3.0), "nothing behind the wall is reached")
	print("CHECK start the late joiner")
	await _told("late-ok")
	_check(_bottle.spraying, "it still sprays with the late one aboard: %.2f" % _bottle.charge)
	_say("stop")
	await _told("ok-stop", 2)
	_check(not _bottle.spraying, "it stopped")

	# A menu, a hand-over, and one that's empty.
	_bottle.charge = 1.0
	_say("menu")
	await _told("ok-menu")
	_say("pass")
	await _until(func() -> bool: return _bottle.net_holder == _player.peer_id(), "the bottle from the client")
	_check(not _bottle.spraying and not _bottle.is_spraying(), "it doesn't spray in the next hand")
	await _told("ok-pass", 2)
	_bottle.request_pass(mate.peer_id())
	_bottle.charge = 0.08
	_say("empty")
	await _until(func() -> bool: return _bottle.spraying, "the last of it")
	await _until(func() -> bool: return not _bottle.spraying, "it to run out")
	_check(_bottle.charge == 0.0, "nothing is left: %.3f" % _bottle.charge)
	await _told("ok-empty")
	_check(not _bottle.spraying and _bottle.charge == 0.0, "an empty one stays off")

	# The host holds the client, who sprays: both go.
	_bottle.charge = 1.0
	_player._bot_teleport(ADRIFT + Vector3(0, 0, 1.2))
	_player.reset_look(0.0, 0.0)
	_say("tow")
	await _told("ready")
	await _until(func() -> bool: return mate.global_position.distance_to(ADRIFT) < 0.1, "the client to be there")
	Input.action_press("grip")
	await _until(func() -> bool: return _player.grab.target == mate.peer_id(), "to hold the client")
	_say("pull")
	var from := _player.global_position
	await _until(func() -> bool: return _player.velocity.length() > 1.2, "the host to be pulled along")
	_check(_player.velocity.dot(mate.sync_velocity) > 0.0 and _bottle.spraying, "both go the same way: %s and %s" % [_player.velocity.snappedf(0.01), mate.sync_velocity.snappedf(0.01)])
	await _told("ok-pull")
	_check(_player.global_position.distance_to(from) > 0.8, "the host moved %.2f m" % _player.global_position.distance_to(from))
	Input.action_release("grip")
	await _until(func() -> bool: return _player.grab.target == 0, "to let go of the client")
	_player.velocity = Vector3.ZERO

	# The bracket.
	_state.request_gravity(true)
	await _seconds(0.5)
	_player._bot_teleport(Vector3(3.0, 3.55, -8.0))
	_bottle.charge = 0.0
	_say("back")
	await _until(func() -> bool: return _bottle.net_state == SECURED, "it on its bracket")
	_check(_bottle.net_socket == "FireBracket", "it's in %s" % _bottle.net_socket)
	var was: float = _bottle.charge
	var since := Time.get_ticks_msec()
	await _seconds(3.0)
	var rate: float = (_bottle.charge - was) / ((Time.get_ticks_msec() - since) / 1000.0)
	_check(absf(rate - 1.0 / _bottle.REFILL_S) < 0.01, "it fills up in %.0f s" % (1.0 / rate))
	_say("fills")
	await _told("ok-fills", 2)
	_bottle.charge = 0.97
	await _until(func() -> bool: return _bottle.charge == 1.0, "it to be full")
	await _seconds(0.3)
	_check(_bottle.charge == 1.0, "and no more than full")

	# A blackout, and leaving.
	_say("faint")
	await _until(func() -> bool: return _bottle.spraying, "the client to spray before they faint")
	await _seconds(0.6)  # For everyone to see it.
	root.get_node("Main/World/LifeSupport")._host_black_out(mate)
	await _seconds(0.1)
	_check(not _bottle.spraying and _bottle.net_state == LOOSE, "a blackout stops it: %s" % _bottle.describe())
	await _told("ok-faint", 2)
	_say("leave")
	await _until(func() -> bool: return _bottle.spraying, "the client to spray before they leave")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the client to leave")
	await _seconds(0.2)
	_check(not _bottle.spraying and _bottle.net_state == LOOSE, "leaving stops it: %s" % _bottle.describe())
	await _told("ok-leave")
	_say("end")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 1, "the late one to leave")


# --- The client ----------------------------------------------------------------------------

func _client() -> void:
	_player._bot_tell("aboard")
	await _told("take")
	await _take()
	_player._bot_teleport(Vector3(-2.0, 3.55, -7.6))
	_player.reset_look(0.0, 0.0)
	await _seconds(0.4)
	var from := _player.global_position
	await _use(true)
	_check(_bottle.is_spraying() and _bottle.get_node("Cloud").emitting, "it shows at once")
	await _seconds(1.5)
	_check(_flat(_player.global_position - from) < 0.02, "with gravity on it doesn't move them: %.3f m" % _flat(_player.global_position - from))
	await _use(false)
	_check(not _bottle.is_spraying(), "it stops at once")
	await _until(func() -> bool: return _bottle._spray_pending == 0, "the host's answer")
	_player._bot_tell("walked")

	await _told("fly")
	await _until(func() -> bool: return not _state.gravity_on and _bottle.charge > 0.95, "gravity off and a full one")
	# Looking aft and a little up, so that they go to the bow and down.
	_player._bot_teleport(ADRIFT + Vector3(0, 0.6, 1.0))
	_player.reset_look(PI, deg_to_rad(5.0))
	await physics_frame
	var aim: Vector3 = -_player.eyes().basis.z
	from = _player.global_position
	await _use(true)
	var fastest := 0.0
	var jump := 0.0
	var before: Vector3 = _player.velocity
	for i in 150:
		await physics_frame
		fastest = maxf(fastest, _player.velocity.length())
		jump = maxf(jump, _player.velocity.distance_to(before))
		before = _player.velocity
	_check(fastest > 2.9 and fastest <= _bottle.PUSH_SPEED + 0.01, "it goes up to the top speed: %.2f m/s" % fastest)
	_check(jump < 0.15, "smoothly, by %.3f m/s at most in a tick" % jump)
	var went: Vector3 = _player.global_position - from
	_check(went.normalized().dot(-aim) > 0.99, "straight away from the aim: %s" % went.snappedf(0.01))
	_check(_player.hud_state().status.contains("pushes you back"), "the HUD says so: %s" % _player.hud_state().status)
	await _use(false)
	await physics_frame
	var speed: float = _player.velocity.length()
	await _seconds(0.2)
	_check(absf(_player.velocity.length() - speed) < 0.05, "and they drift on: %.2f" % _player.velocity.length())
	_note("adrift: %.2f m/s after 2.5 s, %.1f m" % [fastest, went.length()])
	_player.velocity = Vector3.ZERO
	await _seconds(0.3)
	_player._bot_tell("flew")

	# Holding on to the landing's fore wall, by the bench.
	await _told("hold")
	await _until(func() -> bool: return _bottle.charge > 0.95, "a full one")
	_player._bot_teleport(Vector3(2.0, 3.7, -8.2))
	_player.reset_look(0.0, 0.0)
	Input.action_press("grip")
	await _until(func() -> bool: return _player.is_gripping(), "a grip on the wall")
	await _seconds(1.0)
	from = _player.global_position
	await _use(true)
	await _told("stop")
	_check(_player.is_gripping() and _player.global_position.distance_to(from) < 0.03, "holding on, they stay: %.3f m" % _player.global_position.distance_to(from))
	await _use(false)
	await _until(func() -> bool: return not _bottle.spraying and _bottle._spray_pending == 0, "it to stop")
	_player._bot_tell("ok-stop")

	await _told("menu")
	await _use(true)
	await _until(func() -> bool: return _bottle.spraying, "the host to say it sprays")
	_player.input_locked = true
	await _until(func() -> bool: return not _bottle.is_spraying() and not _bottle.spraying, "a menu to stop it", 3.0)
	await _use(false)
	_player.input_locked = false
	_player._bot_tell("ok-menu")

	await _told("pass")
	await _use(true)
	await _until(func() -> bool: return _bottle.spraying, "the host to say it sprays")
	_place_by_host()
	await _seconds(0.3)
	_bottle.request_pass(1)
	_check(not _bottle.is_spraying(), "handed over, it stops at once")
	await _until(func() -> bool: return _bottle.net_holder == 1, "the host to have it")
	_check(not _bottle.is_spraying() and not _bottle.get_node("Cloud").emitting, "and stays off in the host's hand")
	_player._bot_tell("ok-pass")

	# The button is still down: it takes a new press. Then the last of it, and nothing.
	await _told("empty")
	await _until(func() -> bool: return _bottle.net_holder == _player.peer_id() and _bottle.charge < 0.1, "it back, nearly empty")
	await _seconds(0.2)
	_check(not _bottle.is_spraying(), "it doesn't spray for a button that was down before")
	await _use(false)
	await _seconds(0.1)
	await _use(true)
	await _until(func() -> bool: return _bottle.spraying, "the last of it")
	await _until(func() -> bool: return _bottle.is_empty() and not _bottle.is_spraying(), "it to run out")
	await _use(false)
	await _seconds(0.1)
	await _use(true)
	_check(not _bottle.is_spraying() and _bottle._spray_pending == 0, "an empty one does nothing")
	_check(_player.hud_state().status.contains("is empty"), "and says so: %s" % _player.hud_state().status)
	await _use(false)
	Input.action_release("grip")
	_player._bot_tell("ok-empty")

	await _told("tow")
	await _until(func() -> bool: return _bottle.charge > 0.95, "a full one")
	_player._bot_teleport(ADRIFT)
	_player.reset_look(PI, 0.0)
	_player._bot_tell("ready")
	await _told("pull")
	await _until(func() -> bool: return _player.grab.holder() != null, "to be held")
	await _use(true)
	await _seconds(1.6)
	_check(_player.velocity.length() > 1.2, "held, it still moves them: %.2f" % _player.velocity.length())
	await _use(false)
	_player._bot_tell("ok-pull")

	await _told("back")
	await _until(func() -> bool: return _state.gravity_on and _bottle.charge < 0.05, "gravity and an empty one")
	var bracket := _bracket()
	await _aim(_before_bracket(), bracket)
	_check(_player.hud_state().hint.contains("to fill it"), "the bracket says: %s" % _player.hud_state().hint)
	await _tap_e()
	await _until(func() -> bool: return _bottle.net_state == SECURED, "it on the bracket")
	await _fills()

	await _told("faint")
	await _until(func() -> bool: return _bottle.charge > 0.99, "a full one")
	await _take()
	await _use(true)
	await _until(func() -> bool: return _player.is_blacked_out(), "to faint")
	await _until(func() -> bool: return _bottle.net_state == LOOSE, "to drop it")
	_check(not _bottle.is_spraying() and not _bottle.spraying, "a blackout stops it")
	await _until(func() -> bool: return not _player.is_blacked_out(), "to wake up")
	await _use(false)
	_player._bot_tell("ok-faint")

	await _told("leave")
	await _aim(_player._bot_by_item(_bottle), _bottle)
	_bottle.request_pickup()
	await _until(func() -> bool: return _bottle.net_holder == _player.peer_id(), "it in hand again")
	await _use(true)
	await _until(func() -> bool: return _bottle.spraying, "the host to say it sprays")
	await _seconds(0.3)


# --- The late joiner ---------------------------------------------------------------------------

func _late() -> void:
	_check(_bottle.is_spraying() and _bottle.get_node("Cloud").emitting, "it sees the spray: %s" % _bottle.describe())
	_check(_bottle.charge < 1.0 and _bottle.charge > 0.2, "and the charge: %.2f" % _bottle.charge)
	_player._bot_teleport(Vector3(4.6, 3.55, -8.0))
	var was: float = _bottle.charge
	await _seconds(0.6)
	_check(_bottle.charge < was, "which goes down: %.2f to %.2f" % [was, _bottle.charge])
	var holder: Node3D = _others().filter(func(one: Node3D) -> bool: return one.peer_id() == _bottle.net_holder)[0]
	await _until(func() -> bool: return holder.is_gripping() and holder.global_position.distance_to(Vector3(2.0, 3.7, -8.2)) < 0.6, "whoever sprays to be at the wall", 5.0)
	_player._bot_tell("late-ok")
	await _told("stop")
	await _until(func() -> bool: return not _bottle.is_spraying(), "it to stop", 5.0)
	_check(not _bottle.get_node("Cloud").emitting, "the cloud stops too")
	_player._bot_tell("ok-stop")
	await _told("pass")
	await _until(func() -> bool: return _bottle.net_holder == 1, "the host to have it")
	_check(not _bottle.is_spraying(), "it's off in the host's hand")
	_player._bot_tell("ok-pass")
	await _fills()
	await _told("faint")
	await _until(func() -> bool: return _bottle.is_spraying(), "it to spray again")
	await _until(func() -> bool: return _bottle.net_state == LOOSE, "it to be dropped")
	_check(not _bottle.is_spraying(), "a blackout stops it")
	_player._bot_tell("ok-faint")
	await _told("leave")
	await _until(func() -> bool: return _bottle.is_spraying(), "it to spray once more")
	await _until(func() -> bool: return _bottle.net_state == LOOSE, "it to be left behind")
	_check(not _bottle.is_spraying() and not _bottle.get_node("Cloud").emitting, "leaving stops it")
	_player._bot_tell("ok-leave")
	await _told("end")


# --- What more than one does ---------------------------------------------------------------------

## The client and the late one: it fills up on its bracket as the host has it.
func _fills() -> void:
	await _told("fills")
	var was: float = _bottle.charge
	_check(_bottle.net_state == SECURED and was > 0.1, "it's filling up: %s" % _bottle.describe())
	await _seconds(0.5)
	_check(_bottle.charge > was, "and goes on: %.2f to %.2f" % [was, _bottle.charge])
	_check(_bracket().shown_occupant() == _bottle, "the bracket shows it")
	_player._bot_tell("ok-fills")


## Takes it off its bracket with E.
func _take() -> void:
	await _aim(_before_bracket(), _bottle)
	await _tap_e()
	await _until(func() -> bool: return _bottle.net_state == HELD and _bottle.net_holder == _player.peer_id(), "it in hand")


## Stands there and looks at it, and waits for the host to see that too.
func _aim(at: Vector3, target: Node3D) -> void:
	_player._bot_look_from(at, target)
	await _until(func() -> bool:
		if not _player._bot_arrived():
			_player._bot_ask_host.rpc_id(1, _player.global_position)
		return _player._bot_arrived() and _player.interact_target() == target, "to aim at %s" % target.name)


func _before_bracket() -> Vector3:
	return Vector3(_bracket().global_position.x, 3.55, -8.05)


func _place_by_host() -> void:
	Input.action_release("grip")
	_player._bot_teleport(Vector3(2.0, 3.7, -8.0))


func _bracket() -> Node3D:
	return root.find_child("FireBracket", true, false)


func _find_bottle() -> Node3D:
	for item in get_nodes_in_group("items"):
		if item.item_type == &"fire_extinguisher":
			return item
	return null


func _others() -> Array:
	return get_nodes_in_group("players").filter(func(one: Node3D) -> bool: return one != _player)


## The Use button, through the real input, and one tick for the player to read it.
func _use(down: bool) -> void:
	if down:
		Input.action_press("use_item")
	else:
		Input.action_release("use_item")
	for i in 2:  # The signal comes before the player's own tick.
		await physics_frame


func _tap_e() -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)
		await _seconds(0.08)


func _flat(way: Vector3) -> float:
	return Vector2(way.x, way.z).length()


func _note(what: String) -> void:
	print("  NOTE %s: %s" % [_role, what])


func _say(word: String) -> void:
	print("CHECK says %s" % word)
	_player._bot_tell(word)


## Waits for `count` others to have said the word.
func _told(word: String, count := 1) -> void:
	await _until(func() -> bool: return _others().filter(func(one: Node3D) -> bool: return one.look.name == word).size() >= count, "\"%s\"" % word, TOLD_LIMIT_S)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s: %s" % [_role, what])
	else:
		print("  ok: %s" % what)


func _until(done: Callable, what: String, limit := LIMIT_S) -> void:
	var deadline := Time.get_ticks_msec() + int(limit * 1000)
	while not done.call():
		if Time.get_ticks_msec() > deadline:
			print("  FAILED: %s: waited for %s. %s" % [_role, what, _bottle.describe() if _bottle else "?"])
			quit(1)
			await create_timer(10.0).timeout
		await physics_frame


func _seconds(time: float) -> void:
	await create_timer(time).timeout
