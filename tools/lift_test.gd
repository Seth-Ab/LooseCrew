extends SceneTree
## The players of tools/lift_test.sh aboard the Jerry-Rig v2, one per ROLE: "host", "client"
## and "late". The host and the client ride the cargo lift down with a loose crate and a held
## tank, the late one joins while it moves, and then things get in its way, the ship sets
## off, somebody is left below, blacks out there and quits there.
##
## The host says what comes next with its name (Player._bot_tell()), and the others answer
## with theirs. It doesn't use class names, because a -s script compiles before the
## autoloads exist.

const LIMIT_S := 30.0
## How far a rider may be drawn from the platform they stand on, and a crate from where it
## lay on it, in meters.
const RIDE_OFF := 0.06
const ITEM_OFF := 0.09
const ON_PLATFORM := Vector3(-0.6, 0.02, 6.6)  # The client's place, and the host's.
const HOST_PLACE := Vector3(0.7, 0.02, 6.6)

var _role := OS.get_environment("ROLE")
var _failures := 0
var _player: Node3D
var _lift: Node3D
var _riders := {}  # Player or item -> [lowest, highest] height over the platform in a run.
var _watching := false


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/World/CargoLift") == null:
		await process_frame
	await process_frame
	var port := OS.get_environment("PORT").to_int()
	if _role == "host":
		root.get_node("Network").host(port)
	else:
		# The late one is loaded by the time it joins, so that it's there for the ride.
		while _role == "late" and not FileAccess.file_exists(OS.get_environment("GO")):
			await process_frame
		root.get_node("Network").join("127.0.0.1", port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	_lift = root.get_node("Main/World/CargoLift")
	await _until(func() -> bool: return get_nodes_in_group("items").size() >= root.get_node("Main/World/ItemSpawns").get_child_count(), "every item")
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
	await _told("aboard")
	root.get_node("Main")._load_item("Crate", "TestCrate", Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 8.25)), func(_crate: Node) -> void: pass)
	_place(HOST_PLACE)
	await _seconds(1.0)
	_say("board")
	await _told("ok-board")
	_check(_item("Tank1").net_holder != 0 and _item("Tank1").net_holder != _player.peer_id(), "the client holds the tank")

	# Down, together, and a late joiner on the way.
	_start_watch()
	_say("press")
	await _until(func() -> bool: return _lift.mode == 2, "it to go down")
	await _until(func() -> bool: return _lift.height() > 1.2, "it to be on its way")
	_check(_problem().contains("lift"), "the ship won't leave while it moves: %s" % _problem())
	print("CHECK start the late joiner")
	await _until(func() -> bool: return _lift.mode == 1, "it to be down", 20.0)
	_end_watch("down")
	await _seconds(0.5)
	_check(absf(_player.global_position.y + 6.35) < 0.05, "the host is on the bay's level: %.2f" % _player.global_position.y)
	_check(_item("TestCrate").global_position.y < -5.0, "the crate came down: %s" % _item("TestCrate").global_position.snappedf(0.01))
	_check(_problem().contains("lift"), "the ship won't leave while it's down: %s" % _problem())
	await _told("late-ok")

	# Up again, all of them.
	_start_watch()
	_press("LiftButtonPlatform")
	await _until(func() -> bool: return _lift.mode == 0, "it to be up", 20.0)
	_end_watch("up")
	await _seconds(0.5)
	_check(absf(_player.global_position.y) < 0.05, "the host is on the hold's floor: %.2f" % _player.global_position.y)
	_check(_item("TestCrate").global_position.y > 0.0 and _item("TestCrate").global_position.y < 0.8, "the crate is on the floor: %s" % _item("TestCrate").global_position.snappedf(0.01))
	_check(_lift.leave_problem() == "", "nothing of the lift keeps the ship: %s" % _lift.leave_problem())

	# Across the platform's edge: it doesn't start.
	_say("edge")
	await _told("ok-edge", 2)
	await _seconds(0.5)
	_press("LiftButtonPlatform")
	await _seconds(0.5)
	_check(_lift.mode == 0, "it doesn't start with someone across its edge: %s" % _lift.describe())
	_say("away")
	await _told("ok-away", 2)
	await _seconds(0.5)

	# Something under it on the way down: back up, once. Then again: it stops.
	_press("LiftButtonPlatform")
	await _until(func() -> bool: return _lift.mode == 2 and _lift.height() > 2.6, "it to go down again")
	_say("still")
	_player._bot_teleport(Vector3(0.0, -6.35, 7.4))
	await _until(func() -> bool: return _lift.mode == 3, "it to turn back")
	await _until(func() -> bool: return _lift.mode == 0, "it to be up again", 20.0)
	_check(true, "it went back")
	_player._bot_teleport(Vector3(2.6, 0.02, 7.4))
	await _seconds(0.3)
	_press("LiftButtonHold")
	await _until(func() -> bool: return _lift.mode == 2 and _lift.height() > 2.6, "it to go down a third time")
	_player._bot_teleport(Vector3(0.0, -6.35, 7.4))
	await _until(func() -> bool: return _lift.mode == 3, "it to turn back again")
	await _until(func() -> bool: return _lift.height() < 0.8, "it to come near the floor")
	# Something on the rim as it comes up: the second time, it stops where it is.
	var tank := _item("AirTank")
	var was: Transform3D = tank.global_transform
	tank.host_place(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 9.04)))
	await _until(func() -> bool: return _lift.mode == 4, "it to stop where it is")
	var at: float = _lift.height()
	await _seconds(0.6)
	_check(is_equal_approx(_lift.height(), at) and at > 0.0, "it stays stopped: %s" % _lift.describe())
	tank.host_place(was)
	_say("away2")
	await _told("ok-away2", 2)
	_player._bot_teleport(Vector3(2.6, 0.02, 7.4))
	await _seconds(0.5)
	_press("LiftButtonHold")  # It goes on the way it was going: up.
	await _until(func() -> bool: return _lift.mode == 0, "it to come up", 20.0)

	# On the way the buttons won't.
	var ship := root.get_node("Main/World/ShipState")
	var start: String = ship.place
	ship._apply_state.rpc(1, "recycler", 0.0, 0.0, "", PackedStringArray([start, load("res://scripts/ship/star_chart.gd").next_places(start)[0]]), 1.0)
	await _seconds(0.5)
	_check(_lift.problem().contains("on its way"), "the button says why: %s" % _lift.problem())
	_say("press2")
	await _told("ok-press2")
	await _seconds(0.5)
	_check(_lift.mode == 0, "it doesn't move on the way: %s" % _lift.describe())
	ship.host_restore({"place": start})

	# The client is left below: the ship says who it waits for.
	_say("ride")
	await _told("ok-ride")
	_press("LiftButtonHold")
	await _until(func() -> bool: return _lift.mode == 1, "it to take the client down", 20.0)
	_say("off")
	await _told("ok-off")
	await _seconds(0.3)
	_press("LiftButtonHold")  # Sends it up without them.
	await _until(func() -> bool: return _lift.mode == 0, "it to come up empty", 20.0)
	await _seconds(0.3)
	_check(_problem().contains("loading bay"), "the ship waits for whoever is below: %s" % _problem())
	_check(ship.tow_problem() == "" or not ship.needs_tow(), "no tow is due here")

	# A blackout below wakes up aboard, and then somebody quits down there with the tank.
	_say("faint")
	await _until(func() -> bool: return _client_player().global_position.y > 0.0, "the client to wake up aboard", 20.0)
	_check(_lift.leave_problem() == "", "and then the lift keeps the ship no more: %s" % _lift.leave_problem())
	_say("below")
	await _told("ok-below")
	await _seconds(0.5)
	_check(_problem().contains("loading bay"), "the ship waits again: %s" % _problem())
	_say("quit")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 1, "the others to leave")
	await _seconds(0.5)
	_check(_item("Tank1").global_position.y < -5.0, "the tank stays in the bay: %s" % _item("Tank1").global_position.snappedf(0.01))
	_check(_lift.leave_problem() == "", "a tank left below doesn't keep the ship: %s" % _lift.leave_problem())
	var crate := _item("TestCrate")
	crate.host_place(Transform3D(Basis.IDENTITY, Vector3(3.0, -5.8, 7.4)))
	await _seconds(0.5)
	_check(_lift.leave_problem().contains("cargo"), "a customer's crate left below does: %s" % _lift.leave_problem())


# --- The others --------------------------------------------------------------------------

func _client() -> void:
	_player._bot_tell("aboard")
	await _told("board")
	var tank := _item("Tank1")
	_player._bot_teleport(tank.global_position + Vector3(0, -tank.global_position.y + 0.02, 1.0))
	await _seconds(0.5)
	tank.request_pickup()
	await _until(func() -> bool: return tank.holder() == _player.peer_id(), "the tank in hand")
	_place(ON_PLATFORM)
	await _seconds(0.5)
	_player._bot_tell("ok-board")
	await _told("press")
	_start_watch()
	_press("LiftButtonPlatform")
	await _until(func() -> bool: return _lift.mode == 1, "it to be down", 25.0)
	_end_watch("down")
	_check(absf(_player.global_position.y + 6.35) < 0.05, "rode down: %.2f" % _player.global_position.y)
	_start_watch()
	await _until(func() -> bool: return _lift.mode == 0, "it to be up again", 30.0)
	_end_watch("up")
	_check(absf(_player.global_position.y) < 0.05, "rode up: %.2f" % _player.global_position.y)
	_check(tank.holder() == _player.peer_id(), "still holds the tank")

	await _told("edge")
	_place(Vector3(1.45, 0.02, 8.4))
	await _seconds(0.3)
	_player._bot_tell("ok-edge")
	await _told("away")
	_place(Vector3(-2.6, 0.02, 7.4))
	await _seconds(0.3)
	_player._bot_tell("ok-away")

	await _told("away2")
	_player._bot_teleport(Vector3(-2.6, 0.02, 7.4))
	await _seconds(0.3)
	_player._bot_tell("ok-away2")

	await _told("press2")
	await _until(func() -> bool: return _lift.problem().contains("on its way"), "the ship to be on its way")
	_place(Vector3(-0.8, 0.02, 7.4))
	await _seconds(0.5)
	_press("LiftButtonPlatform")
	_player._bot_tell("ok-press2")

	await _told("ride")
	_place(ON_PLATFORM)
	await _seconds(0.3)
	_player._bot_tell("ok-ride")
	await _told("off")
	_place(Vector3(3.2, -6.33, 7.4))
	await _seconds(0.5)
	_player._bot_tell("ok-off")
	await _told("faint")
	_player.black_out(Vector3(0, 3.55, -19))
	await _told("below")
	_place(Vector3(2.8, -6.33, 9.6))
	await _seconds(0.5)
	_player._bot_tell("ok-below")
	await _told("quit")


func _late() -> void:
	await _until(func() -> bool: return _lift.mode == 2, "the lift on its way down", 8.0)
	var at: float = _lift.height()
	_check(at > 1.0 and at < 6.35, "it's partway for the late joiner: %.2f" % at)
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 3, "three players")
	await _seconds(0.7)  # For the others to be drawn where they are.
	_start_watch()
	await _until(func() -> bool: return _lift.mode == 1, "it to be down", 20.0)
	_end_watch("down, seen late")
	_check(get_nodes_in_group("players").filter(func(one: Node3D) -> bool: return absf(one.global_position.y + 6.35) < 0.1).size() == 2,
		"both riders are on the bay's level for the late joiner")
	_player._bot_tell("late-ok")
	await _told("edge")
	_player._bot_tell("ok-edge")
	await _told("away")
	_player._bot_tell("ok-away")
	await _told("away2")
	_player._bot_tell("ok-away2")
	await _told("quit")
	await _seconds(1.0)  # Two that quit in the same instant make the transport complain.


# --- Helpers -------------------------------------------------------------------------------

func _client_player() -> Node3D:
	for player: Node3D in get_nodes_in_group("players"):
		if player != _player and player.name.to_int() == _client_id:
			return player
	return _player


var _client_id := 0


func _place(at: Vector3) -> void:
	_player._bot_teleport(at)


func _press(title: String) -> void:
	var button: Node3D = _lift.find_child(title, true, false)
	button.interact(_player)


func _problem() -> String:
	return root.get_node("Main/World/ShipState").leave_problem()


func _item(prefix: String) -> Node3D:
	for item: Node3D in get_nodes_in_group("items"):
		if str(item.name).begins_with(prefix):
			return item
	return null


func _say(word: String) -> void:
	if _client_id == 0:
		var ids := root.multiplayer.get_peers()
		_client_id = ids[0] if ids else 0
	print("CHECK says %s" % word)
	_player._bot_tell(word)


## Waits for `count` other players to have told the word (the host), or for the host to.
func _told(word: String, count := 1) -> void:
	await _until(func() -> bool: return get_nodes_in_group("players").filter(func(one: Node3D) -> bool: return one != _player and one.look.name == word).size() >= count, word)


func _start_watch() -> void:
	_riders.clear()
	_watching = true


func _end_watch(what: String) -> void:
	_watching = false
	for key: String in _riders:
		var range_: Vector2 = _riders[key]
		var off := range_.y - range_.x if key.begins_with("item") else maxf(absf(range_.x), absf(range_.y))
		print("  %s %s: %s between %.3f and %.3f over the platform" % [_role, what, key, range_.x, range_.y])
		_check(off <= (ITEM_OFF if key.begins_with("item") else RIDE_OFF), "%s: %s stays on the platform, off by %.3f" % [what, key, off])
	_check(_riders.size() >= (2 if _role == "late" else 3), "%s: %d watched" % [what, _riders.size()])


## Every frame of a run: how high each rider and the crate are over the platform, as drawn here.
func _process(_delta: float) -> bool:
	if not _watching or not _lift.is_moving():
		return false
	var y: float = _lift.platform_y()
	for player: Node3D in get_nodes_in_group("players"):
		var at: Vector3 = player.global_position
		if _lift.carries(at):
			_note("player %s" % player.name, at.y - y)
	var crate := _item("TestCrate")
	if crate and absf(crate.global_position.z - 8.25) < 0.8 and absf(crate.global_position.x) < 1.2 and crate.global_position.y - y < 1.0:
		_note("item crate", crate.global_position.y - y)
	return false


func _note(key: String, value: float) -> void:
	var was: Vector2 = _riders.get(key, Vector2(value, value))
	_riders[key] = Vector2(minf(was.x, value), maxf(was.y, value))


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
			print("  FAILED: %s: waited for %s. Lift %s" % [_role, what, _lift.describe() if _lift else "?"])
			quit(1)
			await create_timer(10.0).timeout
		await physics_frame


func _seconds(time: float) -> void:
	await create_timer(time).timeout
