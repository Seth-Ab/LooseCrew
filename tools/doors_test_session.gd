extends SceneTree
## The players of tools/doors_test.sh aboard the Jerry-Rig v2, one per ROLE: "host", "client"
## and "late", with real key input. There are two sessions, with GRAVITY "on" and "off". In each,
## the host and the client go to half of the doors on the way through the ship, and the halves are
## the other way round without gravity. Then the client works a few doors, and the host sees to
## what's in them. The late joiner comes in the first one only.
##
## They wait for each other with the bots' words (Player._bot_tell(), at most 10 letters). It
## doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 20.0
const TOLD_LIMIT_S := 60.0
const SHUT_S := 1.6  # Long enough for a door to close that nothing keeps open.
const CREW := 3.55  # The feet, just over the crew deck.
const AWAY := Vector3(0.0, CREW, -12.0)  # In the mess, near no door.
const HOST_AWAY := Vector3(1.6, CREW, -12.0)
## The doors into cabins, stores and closets: there's not always room to go past one, so the
## round leaves them out. Every door closes by itself (_check_all_close).
const SMALL_ROOMS := ["comms", "parts", "tools", "shells_port", "shells_starboard", "breakers_port",
	"computer", "air", "filters", "gas", "stabilizer", "pantry", "wash", "cabin_1", "cabin_2",
	"cabin_3", "cabin_4", "cabin_5", "cabin_6", "cables", "coolant"]

var _role := OS.get_environment("ROLE")
var _failures := 0
var _player: Node3D
var _doors: Node3D
var _gravity := OS.get_environment("GRAVITY") == "on"


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/World/Doors") == null:
		await process_frame
	await process_frame
	_doors = root.get_node("Main/World/Doors")
	var port := OS.get_environment("PORT").to_int()
	if _role == "host":
		root.get_node("Network").host(port)
	else:
		root.get_node("Network").join("127.0.0.1", port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	await _until(func() -> bool: return get_nodes_in_group("items").size() == root.get_node("Main/World/ItemSpawns").get_child_count(), "every item")
	match _role:
		"host":
			await _host()
		"client":
			await _client()
		"late":
			await _late()
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	if _role == "host":
		await _until(func() -> bool: return _player._bot_all_told("done", _others()), "everybody else to finish", TOLD_LIMIT_S)
		await _until(func() -> bool: return get_nodes_in_group("players").size() == 1, "everybody else to leave", TOLD_LIMIT_S)
	else:
		_player._bot_tell("done")
	# One after the other: if two leave in the same tick, ENet has an error for the host,
	# which tells each of them that the other has gone.
	if _role == "client" and _gravity:
		await _told("done")
	await _seconds(0.8)  # For the word to get there.
	if _role == "late":
		await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the client to leave", TOLD_LIMIT_S)
	quit(1 if _failures else 0)


# --- The players ------------------------------------------------------------------

func _host() -> void:
	_go(HOST_AWAY)
	if _gravity:
		await _check_hose()
		await _check_all_close()
	print("CHECK start the client")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the client", TOLD_LIMIT_S)
	root.get_node("GameState").request_gravity(_gravity)
	await _told("start %s" % ("on" if _gravity else "off"))
	_player._bot_tell("go %s" % ("on" if _gravity else "off"))
	await _round(_share())
	_player._bot_tell("round")
	await _told("round")
	if not _gravity:
		await _told("tow me")
		_go(Vector3(-0.45, 0.4, -8.6))
		_player._bot_tell("here")
		await _told("towed")
		_go(HOST_AWAY)
	await _told("in door")
	# Someone stands in cabin 1's doorway. The host can't close it, from right beside it.
	var cabin := _door("gallery_port", "cabin_1")
	await _aim(Vector3(-4.75, CREW, -0.865), cabin, _frame(cabin, -1.0))
	_check(cabin.body.interact_hint() == "Something is in the doorway", "the hint: %s" % cabin.body.interact_hint())
	await _tap_e()
	await _seconds(SHUT_S)
	_check(cabin.openness == 1.0, "a door with a player in it stays open")
	_check(not _doors.host_set(_number(cabin), false), "the host can't close it either")
	_player._bot_tell("tried")
	await _told("out")
	await _aim(Vector3(-4.75, CREW, -0.865), cabin, _frame(cabin, -1.0))
	await _tap_e()
	await _until(func() -> bool: return cabin.is_shut(), "cabin 1's door to close")
	_go(HOST_AWAY)
	_player._bot_tell("closed")

	await _told("ready item")
	await _items_in_doors()
	_player._bot_tell("items done")

	if not _gravity:
		await _told("hook")
		# The client's line goes through the workshop's door, which the host held open.
		var way := _door("workshop", "hold")
		_check(_item("GrapplingHook1").line_attached, "the hook's line is attached")
		_go(HOST_AWAY)
		await _seconds(SHUT_S)
		_check(way.openness == 1.0, "a door with a line through it stays open")
		_player._bot_tell("line held")
		await _told("line off")
		await _until(func() -> bool: return way.is_shut(), "the door to close once the line is gone")
		_player._bot_tell("way shut")
	if not _gravity:
		return
	# The suit room and its bow breaker closet, then the late joiner sees two pale doors
	# left open (pantry and bow breakers) and one kept open by a tank.
	await _told("suit ok")
	_check(_door("suit", "fore").is_shut(), "the airlock's inner door closed by itself behind the client")
	_check(_door("suit", "comms").open, "the host sees the comms room's door open")
	_go(_beside(_door("mess", "pantry"), -1.0))  # Near the pantry, so it waits.
	await _seen()
	_check(_doors.host_set(_number(_door("mess", "pantry")), true), "the host opens the pantry")
	_item("Tank2").host_place(Transform3D(Basis.IDENTITY, Vector3(5.65, 0.25, -4.1)))
	var gun := _door("starboard", "gun_starboard")
	_check(_doors.host_set(_number(gun), true), "the host opens the gun room")
	await _seconds(SHUT_S)
	_check(gun.openness == 1.0, "a tank keeps the gun room's door open")
	_player._bot_tell("for late")
	print("CHECK start the late joiner")
	await _told_all("seen")
	# And all three close for everybody.
	_item("Tank2").host_place(Transform3D(Basis.IDENTITY, Vector3(7.4, 0.25, -4.1)))
	_go(HOST_AWAY)
	_check(_doors.host_set(_number(_door("mess", "pantry")), false), "the host closes the pantry")
	_check(_doors.host_set(_number(_door("suit", "comms")), false), "the host closes the comms room")
	await _until(func() -> bool: return _all_shut(), "every door to close")
	_player._bot_tell("end")


func _client() -> void:
	_go(AWAY)
	await _until(func() -> bool: return root.get_node("GameState").gravity_on == _gravity, "gravity to be %s" % _gravity, TOLD_LIMIT_S)
	await _until(func() -> bool: return _all_shut(), "every door to be closed")
	if _gravity:
		await _take_tank()
	_player._bot_tell("start %s" % ("on" if _gravity else "off"))
	await _told("go %s" % ("on" if _gravity else "off"))
	await _round(_share())
	_check(not _gravity or _item("Tank1").net_holder == _player.peer_id(), "it had a tank in hand all the way")
	_player._bot_tell("round")
	await _told("round")
	if _gravity:
		await _put_tank_back()
	await _closes_itself()
	await _from_the_edge()
	await _from_a_rail()
	if not _gravity:
		await _towing()
	await _cabin()
	_go(AWAY)
	_player._bot_tell("ready item")
	await _told("items done")
	if not _gravity:
		await _line()
		return
	await _suit_room()
	_player._bot_tell("suit ok")
	await _told("for late")
	_check(_door("mess", "pantry").open and _door("starboard", "gun_starboard").open and _door("suit", "comms").open, "the three doors are open: %s" % _doors.describe())
	_player._bot_tell("seen")
	await _told("end")
	_go(AWAY)
	await _until(func() -> bool: return _all_shut(), "every door to close")


func _late() -> void:
	# Right from the start, and without moving there.
	var pantry := _door("mess", "pantry")
	var gun := _door("starboard", "gun_starboard")
	var bow := _door("suit", "comms")
	await _until(func() -> bool: return pantry.openness > 0.0, "the pantry's door")
	_check(pantry.openness == 1.0 and gun.openness == 1.0 and bow.openness == 1.0, "all three doors are open at once: %.2f, %.2f, %.2f" % [pantry.openness, gun.openness, bow.openness])
	_check(_doors.doors.filter(func(door: Node3D) -> bool: return door.openness > 0.0).size() == 3, "only those three are: %s" % _doors.describe())
	_player._bot_tell("seen")
	await _told("end")
	await _until(func() -> bool: return _all_shut(), "every door to close")


# --- What the client does -----------------------------------------------------------------

## Goes to both sides of each of these doors. Walking or drifting past
## one leaves it closed, and a tap of E opens it. By the time its other side comes, it must have
## closed again.
func _round(share: Array) -> void:
	for side: float in [-1.0, 1.0]:
		for door: Node3D in share:
			var from: String = "%s, from %s" % [door.name, door.from if side < 0.0 else door.to]
			await _until(door.is_shut, "%s to be closed" % door.name)
			await _pass(door, side)
			await _aim(_beside(door, side), door, Vector3(0.2, 1.6, side * 0.1))
			_check(door.is_shut() and not door.open, "going past leaves it closed: %s" % from)
			await _tap_e()
			await _until(func() -> bool: return door.openness == 1.0 and _doors.is_open(_number(door)), "E to open %s" % from)
			await _settle()
	_go(AWAY if _role == "client" else HOST_AWAY)


## Past a door along its wall, from one side of the opening to the other.
func _pass(door: Node3D, side: float) -> void:
	for beyond: float in [0.5, 0.2, 0.0, -0.3]:
		var half: float = door.width / 2.0 + beyond
		for off: float in [0.75, 0.65, 0.9, 1.1]:
			var free := range(9).all(func(i: int) -> bool:
				return _player._fits(_at(door, lerpf(-half, half, i / 8.0), side * off), false))
			if free:
				_go(_at(door, -half, side * off))
				await _way_to(_at(door, half, side * off))
				return
	_check(false, "there's no way past %s on side %.0f" % [door.name, side])


## A place in front of a door to open it from.
func _beside(door: Node3D, side: float) -> Vector3:
	for off: float in [1.2, 1.0, 0.8]:
		if _player._fits(_at(door, 0.2, side * off), false):
			return _at(door, 0.2, side * off)
	_check(false, "there's nowhere to stand at %s on side %.0f" % [door.name, side])
	return _at(door, 0.2, side)


## A place for the feet, from a door: along its wall and out from it.
func _at(door: Node3D, x: float, z: float) -> Vector3:
	return door.to_global(Vector3(x, 0.05 if _gravity else 0.3, z))


## The door from the workshop to the hold: closed to whoever comes near or walks into it, open
## after E, closed behind who went through. And E on the frame closes it sooner, for good.
func _closes_itself() -> void:
	var door := _door("workshop", "hold")
	_go(Vector3(0.0, 0.05, -8.9))
	await _move(PI, 3.6)
	_check(door.is_shut() and _player.global_position.z < -7.0, "the closed door stops a player: %s" % _player.global_position)
	await _aim(_at(door, 0.2, -1.2), door, Vector3(0.2, 1.6, -0.1))
	_check(door.body.interact_hint() == "Open the door to Hold", "the hint: %s" % door.body.interact_hint())
	await _tap_e()
	await process_frame
	_check(door.open, "the door doesn't wait for the host here")
	await _until(func() -> bool: return door.openness == 1.0, "the door to open")
	await _way_to(_at(door, 0.0, 1.0))
	await _seconds(SHUT_S)
	_check(door.openness == 1.0, "the door stays open while it's near")
	_go(Vector3(-1.6, 0.05, 3.0))
	await _until(door.is_shut, "the door to close behind it")
	await _settle()
	await _aim(_at(door, 0.2, 1.2), door, Vector3(0.2, 1.6, 0.1))
	await _tap_e()
	await _until(func() -> bool: return door.openness == 1.0, "the door to open again")
	await _settle()
	await _aim(_at(door, 0.6, 1.2), door, _frame(door, 1.0))
	_check(door.body.interact_hint() == "Close the door to Workshop", "the hint: %s" % door.body.interact_hint())
	await _tap_e()
	await _until(door.is_shut, "E to close it sooner")
	await _seconds(SHUT_S)
	_check(door.is_shut() and not _doors.is_open(_number(door)), "and it stays closed with somebody near")


## Opens the workshop's door from as far away as E reaches it, straight ahead and from along
## the wall, waits there, and then takes its time to go through.
func _from_the_edge() -> void:
	var door := _door("workshop", "hold")
	for aside: bool in [false, true]:
		await _until(door.is_shut, "the workshop's door to be closed")
		await _settle()
		var spot := _frame(door, -1.0) if aside else Vector3(0.2, 1.6, -0.1)
		var from := Vector3.INF
		for i in 80:
			var out := 2.2 - i * 0.02
			from = _at(door, spot.x + out, -0.6) if aside else _at(door, 0.2, -out)
			_go(from)
			_look_at(door.to_global(spot))
			if _player._fits(from, false) and _player.interact_target() == door.body:
				break
		var reach: float = _player._camera.global_position.distance_to(door.to_global(spot))
		_check(reach > 1.55, "it's as far away as E reaches: %.2f m" % reach)
		await _aim(from, door, spot)
		await _tap_e()
		await _until(func() -> bool: return door.openness == 1.0, "the door to open from %s" % from)
		var least := [1.0]
		var watch := func() -> void: least[0] = minf(least[0], door.openness)
		physics_frame.connect(watch)
		await _seconds(SHUT_S)
		await _way_to(_at(door, 0.0, -1.0), 0.8)
		await _way_to(_at(door, 0.0, 1.0), 0.8)
		physics_frame.disconnect(watch)
		_check(door.to_local(_player.global_position).z > 0.8, "it got through: %s" % _player.global_position)
		_check(least[0] == 1.0, "the door waited for it: %.2f" % least[0])
		_go(AWAY)


## Holds the upright beside the workshop's door, and opens it with E from there.
func _from_a_rail() -> void:
	var door := _door("workshop", "hold")
	await _until(door.is_shut, "the workshop's door to be closed")
	await _settle()
	var rail := root.get_node("Main/World/Rails/HoldToWorkshopStarboard")
	_go(_at(door, 0.9, 1.0))
	await _seen()
	_look_at(rail.closest_point(_player._camera.global_position))
	_key("grip", true)
	await _until(func() -> bool: return _player.is_gripping() and _player._grip_rail == rail, "a grip on the upright")
	await _until(func() -> bool:
		_look_at(door.to_global(Vector3(0.3, 1.5, 0.1)))
		return _player.interact_target() == door.body, "to aim at the door from the upright")
	await _tap_e()
	await _until(func() -> bool: return door.openness == 1.0 and _doors.is_open(_number(door)), "the door to open")
	_check(_player.is_gripping() and _player._grip_rail == rail, "it still holds the upright")
	_key("grip", false)
	_go(AWAY)
	await _until(door.is_shut, "the door to close again")


## Opens the workshop's door with the host in hand, and tows them through.
func _towing() -> void:
	var door := _door("workshop", "hold")
	var others := get_nodes_in_group("players").filter(func(one: Node3D) -> bool: return one != _player)
	var mate: Node3D = others[0]
	_player._bot_tell("tow me")
	await _told("here")
	_go(Vector3(0.35, 0.4, -8.6))
	await _seen()
	await _until(func() -> bool:
		_player._bot_face(mate)
		return _player.global_position.distance_to(mate.global_position) < 1.4, "the host beside it")
	_key("grip", true)
	await _until(func() -> bool: return _player.grab.held() == mate, "a hold on the host")
	await _until(func() -> bool:
		_look_at(door.to_global(Vector3(0.35, 1.6, -0.1)))
		return _player.interact_target() == door.body, "to aim at the door past the host")
	await _tap_e()
	await _until(func() -> bool: return door.openness == 1.0, "the door to open")
	_player.grab.take_lead()
	var least := [1.0]
	var watch := func() -> void: least[0] = minf(least[0], door.openness)
	physics_frame.connect(watch)
	_player.velocity = Vector3(0.0, 0.0, 1.5)
	await _until(func() -> bool: return minf(_player.global_position.z, mate.global_position.z) > -6.0, "both to be through")
	physics_frame.disconnect(watch)
	_check(least[0] == 1.0, "the door waited for both: %.2f" % least[0])
	_check(_player.grab.held() == mate, "it still holds the host")
	_key("grip", false)
	_player._bot_tell("towed")
	_go(AWAY)
	await _until(door.is_shut, "the door to close behind both")


## Cabin 1's door: closed to whoever walks into it, opened with a tank in hand, not closed on
## whoever stands in it, waiting for whoever is inside near it, and closed behind them.
func _cabin() -> void:
	var door := _door("gallery_port", "cabin_1")
	_go(Vector3(-4.4, CREW, -1.665))
	await _move(PI / 2.0, 1.5)
	_check(door.is_shut() and _player.global_position.x > -5.3, "a closed door stops a player: %s" % _player.global_position)
	if not _gravity:
		# A hand on the door, and then the door goes away. It catches the frame, or nothing.
		await _aim(Vector3(-4.75, CREW, -1.665), door, Vector3(0.2, 1.6, -0.1))
		_key("grip", true)
		await _until(func() -> bool: return _player.is_gripping() and door.holds(_player.sync_grip_point), "a grip on the door")
		await _tap_e()
		await _until(func() -> bool: return door.openness == 1.0, "cabin 1's door to open")
		await _seconds(0.3)
		var hand: Vector3 = _player.sync_grip_point
		_check(not _player.is_gripping() or not door.holds(hand, -0.04), "the hand doesn't hold on to where the door was: %s" % door.to_local(hand))
		await _seconds(0.2)
		_check(not _player.is_gripping() or hand.is_equal_approx(_player.sync_grip_point), "it's still where it caught hold")
		_key("grip", false)
		await _settle()
		await _aim(Vector3(-4.75, CREW, -1.665), door, _frame(door, -1.0))
		await _tap_e()
		await _until(func() -> bool: return door.is_shut(), "cabin 1's door to close again")
		await _settle()
	var tank := _item("Tank1")
	await _take_tank()
	await _aim(Vector3(-4.75, CREW, -1.665), door, Vector3(0.2, 1.6, -0.1))
	_check(door.body.interact_hint() == "Open the door to Cabin 1", "the hint: %s" % door.body.interact_hint())
	await _tap_e()
	await process_frame
	_check(door.open, "the door doesn't wait for the host here")
	await _until(func() -> bool: return door.openness == 1.0, "cabin 1's door to open")
	_check(tank.net_holder == _player.peer_id(), "the tank is still in hand")
	_go(Vector3(-5.65, CREW, -1.665))
	await _seen()
	_player._bot_tell("in door")
	await _told("tried")
	_check(door.openness == 1.0, "the door is open for whoever stands in it")
	_go(Vector3(-7.6, CREW, -1.665))
	await _seen()
	_player._bot_tell("out")
	await _told("closed")
	await _until(func() -> bool: return door.is_shut(), "cabin 1's door to close")
	await _aim(Vector3(-6.55, CREW, -1.665), door, Vector3(0.2, 1.6, 0.1))
	_check(door.body.interact_hint() == "Open the door to Port gallery", "the hint inside: %s" % door.body.interact_hint())
	await _tap_e()
	await _until(func() -> bool: return door.openness == 1.0, "the door to open from inside")
	await _settle()
	await _seconds(SHUT_S)
	_check(door.openness == 1.0, "it waits while somebody inside is near")
	_go(AWAY)
	await _until(func() -> bool: return door.is_shut() and not _doors.is_open(_number(door)), "cabin 1's door to close by itself")
	await _aim(Vector3(-4.75, CREW, -1.665), door, Vector3(0.2, 1.6, -0.1))
	await _tap_e()
	await _until(func() -> bool: return door.openness == 1.0, "the door to open once more")
	await _settle()
	await _aim(Vector3(-4.75, CREW, -1.665), door, _frame(door, -1.0))
	await _tap_e()
	await _until(func() -> bool: return door.is_shut(), "it to close")
	await _settle()
	await _put_tank_back()
	_player._bot_tell("tank down")


func _take_tank() -> void:
	var tank := _item("Tank1")
	# It starts in its rack on the port shelf, and lies on the bench once it has been put down.
	await _aim(Vector3(-1.66, 0.05, -12.3) if tank.net_socket == "WorkshopTank" else Vector3(0.9, 0.05, -9.15), tank)
	await _tap_e()
	await _until(func() -> bool: return tank.net_holder == _player.peer_id(), "the tank")


## Onto the bench, for the next time.
func _put_tank_back() -> void:
	_go(Vector3(0.9, 0.05, -9.15))
	_player.reset_look(0.0, -0.3)
	await _seen()
	_key("drop", true)
	await _seconds(0.05)
	_key("drop", false)
	await _until(func() -> bool: return _item("Tank1").describe().contains("loose"), "the tank to be loose")


## The hook's line through the workshop's door, from too far away to hold it open.
func _line() -> void:
	var hook := _item("GrapplingHook1")
	await _aim(Vector3(-0.9, 0.05, -9.15), hook)
	await _tap_e()
	await _until(func() -> bool: return hook.net_holder == _player.peer_id(), "the hook")
	# It stays near the open door until the line is through, then backs off along it.
	var door := _door("workshop", "hold")
	await _aim(Vector3(0.2, 0.05, -8.3), door, Vector3(0.2, 1.6, -0.1))
	await _tap_e()
	await _until(func() -> bool: return door.openness == 1.0, "the door to open")
	_go(Vector3(0.0, 0.05, -8.7))
	_player.reset_look(PI, -0.2)  # At the hold's floor: its far wall is out of the line's reach.
	await _seconds(0.1)
	_key("use_item", true)
	await _until(func() -> bool: return hook.line_attached, "the line to be attached")
	_check(hook.anchor().z > -5.0, "the line goes through the door: to %s" % hook.anchor())
	for i in 90:
		_player.global_position = Vector3(1.0, 0.05, -11.4)
		_player.velocity = Vector3.ZERO
		await physics_frame
		if i == 20:
			_player._bot_tell("hook")
	while not _player._bot_told("line held"):
		_player.global_position = Vector3(1.0, 0.05, -11.4)
		_player.velocity = Vector3.ZERO
		await physics_frame
	_check(door.openness == 1.0, "the door is open for the line")
	_key("use_item", false)
	await _until(func() -> bool: return not hook.line_attached, "the line to be gone")
	_player._bot_tell("line off")
	await _told("way shut")
	await _until(func() -> bool: return door.is_shut(), "the door to close")
	_key("drop", true)
	await _seconds(0.05)
	_key("drop", false)
	_go(AWAY)


## The suit room is the airlock: its door to the fore passage opens with E and closes by itself,
## the shut round outer door stops the player, and the door of the tiny comms room waits for
## whoever is in there and closes once they've gone.
func _suit_room() -> void:
	var inner := _door("suit", "fore")
	_go(Vector3(0, 0.05, -17.6))
	await _seconds(0.4)
	_check(inner.is_shut(), "coming near leaves the suit room's door closed")
	await _aim(Vector3(0.2, 0.05, -17.3), inner, Vector3(0.2, 1.5, -0.1))
	_check(inner.body.interact_hint() == "Open the door to Fore passage", "the suit room's hint: %s" % inner.body.interact_hint())
	await _tap_e()
	await _until(func() -> bool: return inner.openness == 1.0 and _doors.is_open(_number(inner)), "E to open the suit room's door")
	await _settle()
	_go(Vector3(-1.2, 0.05, -18.5))
	await _move(PI / 2.0, 3.0)
	_check(_player.global_position.x < -2.6 and _player.global_position.x > -3.0, "the shut outer door stops the client: %s" % _player.global_position)
	await _until(func() -> bool: return inner.is_shut(), "the suit room's door to close by itself")
	var bow := _door("suit", "comms")
	_go(Vector3(2.4, 0.05, -17.1))
	await _move(-PI / 2.0, 1.5)
	_check(bow.is_shut() and _player.global_position.x < 3.25, "the closed comms door stops the client: %s" % _player.global_position)
	await _aim(Vector3(2.4, 0.05, -17.1), bow, Vector3(0.1, 1.4, -0.1))
	_check(bow.body.interact_hint() == "Open the door to Comms", "the comms hint: %s" % bow.body.interact_hint())
	await _tap_e()
	await _until(func() -> bool: return bow.openness == 1.0, "the comms door to open")
	await _settle()
	_go(Vector3(4.3, 0.05, -17.1))  # Inside, in the doorway's way out.
	await _seconds(SHUT_S)
	_check(bow.openness == 1.0, "the comms door waits for whoever is inside")
	_go(AWAY)
	await _until(func() -> bool: return bow.is_shut() and not _doors.is_open(_number(bow)), "the comms door to close by itself")
	# And open again with somebody by it, for the late joiner.
	await _aim(Vector3(2.4, 0.05, -17.1), bow, Vector3(0.1, 1.4, -0.1))
	await _tap_e()
	await _until(func() -> bool: return bow.openness == 1.0, "the comms door to open again")


# --- What the host does -------------------------------------------------------------------

## A tank in a doorway keeps the door open, whichever kind it is. One thrown at a closed door
## doesn't get through. Then it's put back.
func _items_in_doors() -> void:
	var tank := _item("Tank2")
	var home := tank.global_transform
	for between: Array in [["workshop", "port"], ["starboard", "tools"]]:
		var door := _door(between[0], between[1])
		var at := door.global_position
		var behind := door.global_transform.basis.z
		_doors.host_set(_number(door), true)
		await _until(func() -> bool: return door.openness == 1.0, "%s to open" % door.name)
		tank.host_place(Transform3D(Basis.IDENTITY, at + Vector3.UP * (0.25 if _gravity else 1.0)))
		await _seconds(SHUT_S)
		_check(door.openness == 1.0, "%s stays open for the tank" % door.name)
		_check(not _doors.host_set(_number(door), false), "%s can't be closed on the tank" % door.name)
		tank.host_place(Transform3D(Basis.IDENTITY, at - behind * 1.2 + Vector3.UP * 0.25))
		await _seconds(0.1)
		_check(_doors.host_set(_number(door), false), "%s can be closed once it's clear" % door.name)
		await _until(func() -> bool: return door.is_shut(), "%s to close" % door.name)
		for speed: float in [3.0, 7.0]:
			tank._host_change(0, 0, "", at - behind * 0.9 + Vector3.UP * 1.2, Quaternion.IDENTITY, behind * speed, 0)
			var furthest := -INF
			for i in 40:
				await physics_frame
				furthest = maxf(furthest, door.to_local(tank.global_position).z)
			_check(furthest < 0.0 and furthest > -0.6, "%s stops a tank thrown at %.0f m/s: it got to %.2f" % [door.name, speed, furthest])
		_check(door.is_shut(), "%s stayed closed" % door.name)
	tank.host_place(home)


## A hose that somebody has carried from the engine room into the next keeps the doors between
## them open. Before anyone joins.
func _check_hose() -> void:
	var hose := _item("FuelHose2")
	var door := _door("aft", "engine", 2)
	_go(Vector3(3.6, 0.05, 13.8))
	_doors.host_set(_number(door), true)
	await _until(func() -> bool: return door.openness == 1.0, "the engine room's door to open")
	hose._host_change(1, _player.peer_id(), "", hose.global_position, Quaternion.IDENTITY, Vector3.ZERO, 0)
	_go(Vector3(0.4, 0.05, 13.2))  # Not near that one, and the hose is as long as that.
	await _seconds(SHUT_S)
	_check(hose.describe().contains("held by"), "the hose is still in hand: %s" % hose.describe())
	_check(door.openness == 1.0, "a door with a hose through it stays open")
	hose.host_drop()
	await _until(func() -> bool: return door.is_shut(), "the door to close once the hose is back")
	_go(HOST_AWAY)
	await _until(func() -> bool: return _all_shut(), "every door to close")


## With nobody near, every door closes. And a door can still be told to open for whoever comes
## near, for an upgrade.
func _check_all_close() -> void:
	_doors.host_set_all(true)
	await _seconds(SHUT_S)
	_check(_doors.doors.size() == 39 and _doors.doors.all(func(one: Node3D) -> bool: return one.is_shut()), "all 39 doors close by themselves: %s" % _doors.describe())
	_doors.host_set_all(false)
	await _until(_all_shut, "every door to close")
	var door := _door("workshop", "hold")
	door.opens_itself = true
	_go(_at(door, 0.0, -1.0))
	await _until(func() -> bool: return door.openness == 1.0, "a door that opens by itself to open")
	_go(HOST_AWAY)
	await _until(door.is_shut, "it to close")
	door.opens_itself = false


# --- Helpers --------------------------------------------------------------------------

## How many others the host waits for.
func _others() -> int:
	return 2 if _gravity else 1


## The doors on the way through the ship and into its big rooms.
func _ways() -> Array:
	return _doors.doors.filter(func(door: Node3D) -> bool: return door.to not in SMALL_ROOMS)


## This player's half of them. The other half with gravity off.
func _share() -> Array:
	var doors := _ways()
	return range(doors.size()).filter(func(i: int) -> bool: return (i % 2 == 0) == ((_role == "host") == _gravity)) \
		.map(func(i: int) -> Node3D: return doors[i])


func _door(a: String, b: String, which := 0) -> Node3D:
	return _doors.doors[_doors.number_of(a, b, which)]


func _number(door: Node3D) -> int:
	return _doors.doors.find(door)


func _all_shut() -> bool:
	return _doors.is_settled() and _doors.doors.all(func(door: Node3D) -> bool: return door.is_shut())


## The middle of the frame's dark plate, on the side `face` of the door.
func _frame(door: Node3D, face: float) -> Vector3:
	return Vector3(door.width / 2.0 + 0.07, 1.15, face * 0.18)


func _item(name: String) -> Node3D:
	return root.get_node("Main/Items/%s" % name)


func _go(at: Vector3) -> void:
	_player._bot_teleport(at)


## Until the host sees this player where they are.
func _seen() -> void:
	await _until(func() -> bool:
		if not _player._bot_arrived():
			_player._bot_ask_host.rpc_id(1, _player.global_position)
		return _player._bot_arrived(), "the host to see it")


## Until the host has answered, and the last word is what everybody shows.
func _settle() -> void:
	await _until(func() -> bool: return _doors.is_settled(), "the doors to be still")


## Along `yaw` for `meters`, or until something stops it.
func _move(yaw: float, meters: float) -> void:
	_player.reset_look(yaw, 0.0)
	var from := _player.global_position
	if _gravity:
		_key("move_forward", true)
	var still := 0
	for i in 150:
		if not _gravity:
			_player.velocity = Vector3(-sin(yaw), 0, -cos(yaw)) * 4.0 if i == 0 else _player.velocity
		var before := _player.global_position
		await physics_frame
		still = still + 1 if before.distance_to(_player.global_position) < 0.005 else 0
		if still > 20 or from.distance_to(_player.global_position) > meters:
			break
	_key("move_forward", false)
	_player.velocity = Vector3.ZERO


## Walks or drifts straight there.
func _way_to(to: Vector3, speed := 4.0) -> void:
	var before := Vector3.INF
	var still := 0
	while still < 20:
		var way := to - _player.global_position
		way.y = 0.0
		if way.length() < 0.12:
			break
		if _gravity:
			_player.reset_look(atan2(-way.x, -way.z), 0.0)
			_key("move_forward", true)
		else:
			_player.velocity = way.normalized() * speed
		before = _player.global_position
		await physics_frame
		still = still + 1 if before.distance_to(_player.global_position) < 0.005 else 0
	_key("move_forward", false)
	_player.velocity = Vector3.ZERO
	_check(still < 20, "the way to %s is clear, at %s" % [to.snappedf(0.01), _player.global_position.snappedf(0.01)])


func _look_at(at: Vector3) -> void:
	var way: Vector3 = at - _player._camera.global_position
	_player.reset_look(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))


## Stands there and looks at it, or at a place on a door, until E would work it.
func _aim(at: Vector3, target: Node3D, spot := Vector3.INF) -> void:
	var since := [0]
	var wanted: Object = target if spot == Vector3.INF else target.body
	var look := func() -> void:
		_player._bot_look_from(at, target)
		if spot != Vector3.INF:
			_look_at(target.to_global(spot))
	look.call()
	await _until(func() -> bool:
		since[0] += 1
		if since[0] % 30 == 0:
			look.call()
		if not _player._bot_arrived():
			_player._bot_ask_host.rpc_id(1, _player.global_position)
		return since[0] > 5 and (_role == "host" or _player._bot_arrived()) and _player.interact_target() == wanted, "to aim at %s" % target.name)


func _tap_e() -> void:
	_key("interact", true)
	await _seconds(0.05)
	_key("interact", false)


func _key(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


func _told(word: String) -> void:
	await _until(_player._bot_told.bind(word), "\"%s\"" % word, TOLD_LIMIT_S)


func _told_all(word: String) -> void:
	await _until(_player._bot_all_told.bind(word, 2), "both others' \"%s\"" % word, TOLD_LIMIT_S)


func _check(ok: bool, what: String) -> void:
	print("  %s: %s (%.1f s)" % ["ok" if ok else "FAILED", what, Time.get_ticks_msec() / 1000.0])
	if not ok:
		_failures += 1


func _until(true_when: Callable, what: String, limit_s := LIMIT_S) -> void:
	var deadline := Time.get_ticks_msec() + limit_s * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s, at %s, %s" % [limit_s, what, _player.global_position.snappedf(0.01) if _player else "nowhere", _doors.describe()])
			print("FAIL: %s gave up" % _role)
			quit(1)
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout
