extends SceneTree
## The players of tools/doors_test.sh aboard the Jerry-Rig v2, one per ROLE: "host", "client"
## and "late". Everything about the doors happens twice, with gravity on and then off, with
## real key input. The client works the doors, and the host sees to what's in them.
##
## They wait for each other with the bots' words (Player._bot_tell(), at most 10 letters). It
## doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 20.0
const TOLD_LIMIT_S := 60.0
const SHUT_S := 1.6  # Long enough for a door to close that nothing keeps open.
const CREW := 3.55  # The feet, just over the crew deck.
const AWAY := Vector3(0.0, CREW, -12.0)  # In the mess, near no door.
const HOST_AWAY := Vector3(1.6, CREW, -12.0)

var _role := OS.get_environment("ROLE")
var _failures := 0
var _player: Node3D
var _doors: Node3D
var _gravity := true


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
		await _until(func() -> bool: return _player._bot_all_told("done", 2), "both others to finish", TOLD_LIMIT_S)
		await _until(func() -> bool: return get_nodes_in_group("players").size() == 1, "both others to leave", TOLD_LIMIT_S)
	else:
		_player._bot_tell("done")
	# One after the other: if two leave in the same tick, ENet has an error for the host,
	# which tells each of them that the other has gone.
	if _role == "client":
		await _told("done")
	await _seconds(0.8)  # For the word to get there.
	if _role == "late":
		await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the client to leave", TOLD_LIMIT_S)
	quit(1 if _failures else 0)


# --- The players ------------------------------------------------------------------

func _host() -> void:
	_go(HOST_AWAY)
	await _check_hose()
	print("CHECK start the client")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the client", TOLD_LIMIT_S)
	for gravity: bool in [true, false]:
		_gravity = gravity
		root.get_node("GameState").request_gravity(gravity)
		await _told("in door")
		# Someone stands in cabin 1's doorway. The host can't close it, from right beside it.
		var cabin := _door("gallery_port", "cabin_1")
		await _aim(Vector3(-4.75, CREW, -1.2), cabin, _frame(cabin, -1.0))
		_check(cabin.body.interact_hint() == "Something is in the doorway", "the hint: %s" % cabin.body.interact_hint())
		await _tap_e()
		await _seconds(SHUT_S)
		_check(cabin.openness == 1.0, "a door with a player in it stays open")
		_check(not _doors.host_set(_number(cabin), false), "the host can't close it either")
		_player._bot_tell("tried")
		await _told("out")
		await _aim(Vector3(-4.75, CREW, -1.2), cabin, _frame(cabin, -1.0))
		await _tap_e()
		await _until(func() -> bool: return cabin.is_shut(), "cabin 1's door to close")
		_go(HOST_AWAY)
		_player._bot_tell("closed")

		await _told("ready item")
		await _items_in_doors()
		_player._bot_tell("items done")

		if not gravity:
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
	# For the late joiner: two doors open by hand (pantry and bow breakers), and one kept open.
	root.get_node("GameState").request_gravity(true)
	await _told("airlock ok")
	_check(_door("suit", "airlock").is_shut(), "the airlock's inner door closed behind the client")
	_check(_door("suit", "breakers_bow").open, "the host sees the bow breaker closet's door open")
	_check(_doors.host_set(_number(_door("mess", "pantry")), true), "the host opens the pantry")
	_item("Crate1").host_place(Transform3D(Basis.IDENTITY, Vector3(5.65, 0.25, -4.1)))
	var gun := _door("starboard", "gun_starboard")
	_go(Vector3(4.6, 0.05, -4.1))
	await _until(func() -> bool: return gun.openness == 1.0, "the gun room's door to open")
	_go(HOST_AWAY)
	await _seconds(SHUT_S)
	_check(gun.openness == 1.0, "a crate keeps the gun room's door open")
	_player._bot_tell("for late")
	print("CHECK start the late joiner")
	await _told_all("seen")
	# And all three close for everybody.
	_item("Crate1").host_place(Transform3D(Basis.IDENTITY, Vector3(7.4, 0.25, -4.1)))
	_check(_doors.host_set(_number(_door("mess", "pantry")), false), "the host closes the pantry")
	_check(_doors.host_set(_number(_door("suit", "breakers_bow")), false), "the host closes the bow breaker closet")
	await _until(func() -> bool: return _all_shut(), "every door to close")
	_player._bot_tell("end")


func _client() -> void:
	_go(AWAY)
	for gravity: bool in [true, false]:
		_gravity = gravity
		await _until(func() -> bool: return root.get_node("GameState").gravity_on == gravity, "gravity to be %s" % gravity, TOLD_LIMIT_S)
		await _until(func() -> bool: return _all_shut(), "every door to be closed")
		await _by_itself()
		await _by_hand()
		_go(AWAY)
		_player._bot_tell("ready item")
		await _told("items done")
		if not gravity:
			await _line()
	_gravity = true
	await _until(func() -> bool: return root.get_node("GameState").gravity_on, "gravity back on", TOLD_LIMIT_S)
	await _suit_and_airlock()
	_player._bot_tell("airlock ok")
	await _told("for late")
	_check(_door("mess", "pantry").open and _door("starboard", "gun_starboard").open and _door("suit", "breakers_bow").open, "the three doors are open: %s" % _doors.describe())
	_player._bot_tell("seen")
	await _told("end")
	await _until(func() -> bool: return _all_shut(), "every door to close")


func _late() -> void:
	# Right from the start, and without moving there.
	var pantry := _door("mess", "pantry")
	var gun := _door("starboard", "gun_starboard")
	var bow := _door("suit", "breakers_bow")
	await _until(func() -> bool: return pantry.openness > 0.0, "the pantry's door")
	_check(pantry.openness == 1.0 and gun.openness == 1.0 and bow.openness == 1.0, "all three doors are open at once: %.2f, %.2f, %.2f" % [pantry.openness, gun.openness, bow.openness])
	_check(_doors.doors.filter(func(door: Node3D) -> bool: return door.openness > 0.0).size() == 3, "only those three are: %s" % _doors.describe())
	_player._bot_tell("seen")
	await _told("end")
	await _until(func() -> bool: return _all_shut(), "every door to close")


# --- What the client does -----------------------------------------------------------------

## The door from the workshop to the hold: closed, open when it comes near, closed behind it.
func _by_itself() -> void:
	var door := _door("workshop", "hold")
	_go(Vector3(2.5, 0.05, -12.9))  # In the workshop, but not near.
	await _seconds(0.4)
	_check(door.is_shut(), "the workshop's door is closed from afar")
	_go(Vector3(0.0, 0.05, -8.9))
	await _until(func() -> bool: return door.openness == 1.0, "the door to open for it")
	await _until(func() -> bool: return _doors.is_open(_number(door)), "the host to say so")
	await _move(PI, 3.6)
	_check(_player.global_position.z > -6.2, "it got through the door: %s" % _player.global_position)
	await _until(func() -> bool: return door.openness == 1.0, "the door to be open while it's near")
	_go(Vector3(-1.6, 0.05, 3.0))
	await _until(func() -> bool: return door.is_shut(), "the door to close behind it")


## Cabin 1's door: closed to whoever walks into it, opened with a tank in hand, not closed on
## whoever stands in it, and it stays as it was left.
func _by_hand() -> void:
	var door := _door("gallery_port", "cabin_1")
	_go(Vector3(-4.4, CREW, -2.0))
	await _move(PI / 2.0, 1.5)
	_check(door.is_shut() and _player.global_position.x > -5.3, "a closed door stops a player: %s" % _player.global_position)
	if not _gravity:
		# A hand on the door, and then the door goes away. It catches the frame, or nothing.
		await _aim(Vector3(-4.75, CREW, -2.0), door, Vector3(0.2, 1.6, -0.1))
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
		await _aim(Vector3(-4.75, CREW, -2.0), door, _frame(door, -1.0))
		await _tap_e()
		await _until(func() -> bool: return door.is_shut(), "cabin 1's door to close again")
		await _settle()
	var tank := _item("Tank1")
	await _aim(Vector3(0.9, 0.05, -9.15), tank)
	await _tap_e()
	await _until(func() -> bool: return tank.net_holder == _player.peer_id(), "the tank")
	await _aim(Vector3(-4.75, CREW, -2.0), door, Vector3(0.2, 1.6, -0.1))
	_check(door.body.interact_hint() == "Open the door to Cabin 1", "the hint: %s" % door.body.interact_hint())
	await _tap_e()
	await process_frame
	_check(door.open, "the door doesn't wait for the host here")
	await _until(func() -> bool: return door.openness == 1.0, "cabin 1's door to open")
	_check(tank.net_holder == _player.peer_id(), "the tank is still in hand")
	_go(Vector3(-5.65, CREW, -2.0))
	await _seen()
	_player._bot_tell("in door")
	await _told("tried")
	_check(door.openness == 1.0, "the door is open for whoever stands in it")
	_go(Vector3(-7.6, CREW, -2.0))
	await _seen()
	_player._bot_tell("out")
	await _told("closed")
	await _until(func() -> bool: return door.is_shut(), "cabin 1's door to close")
	await _aim(Vector3(-6.55, CREW, -2.0), door, Vector3(0.2, 1.6, 0.1))
	_check(door.body.interact_hint() == "Open the door to Port gallery", "the hint inside: %s" % door.body.interact_hint())
	await _tap_e()
	await _until(func() -> bool: return door.openness == 1.0, "the door to open from inside")
	await _settle()
	_go(AWAY)
	await _seconds(SHUT_S)
	_check(door.openness == 1.0 and _doors.is_open(_number(door)), "it stays as it was left")
	await _aim(Vector3(-4.75, CREW, -2.0), door, _frame(door, -1.0))
	await _tap_e()
	await _until(func() -> bool: return door.is_shut(), "it to close")
	await _settle()
	# The tank back onto the bench, for the next time.
	_go(Vector3(0.9, 0.05, -9.15))
	await _seen()
	_key("drop", true)
	await _seconds(0.05)
	_key("drop", false)
	await _until(func() -> bool: return tank.describe().contains("loose"), "the tank to be loose")
	_player._bot_tell("tank down")


## The hook's line through the workshop's door, from too far away to hold it open.
func _line() -> void:
	var hook := _item("GrapplingHook1")
	await _aim(Vector3(-0.9, 0.05, -9.15), hook)
	await _tap_e()
	await _until(func() -> bool: return hook.net_holder == _player.peer_id(), "the hook")
	# It holds the door open itself until the line is through, then backs off along it.
	_go(Vector3(0.0, 0.05, -8.7))
	var door := _door("workshop", "hold")
	await _until(func() -> bool: return door.openness == 1.0, "the door to open")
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


## The suit room's airlock inner door opens by itself, the shut outer door stops the player
## inside the airlock, and the bow breaker closet's door opens by hand and stays open.
func _suit_and_airlock() -> void:
	var airlock := _door("suit", "airlock")
	_go(Vector3(0.5, 0.05, -17.95))
	await _seconds(0.4)
	_check(airlock.is_shut(), "the airlock's inner door is closed from across the suit room")
	_go(Vector3(-1.1, 0.05, -17.95))
	await _until(func() -> bool: return airlock.openness == 1.0, "the airlock's inner door to open")
	await _until(func() -> bool: return _doors.is_open(_number(airlock)), "the host to open the airlock's inner door")
	await _move(PI / 2.0, 3.8)
	_check(_player.global_position.x < -3.0 and _player.global_position.x > -4.55, "the shut outer door stops the client inside the airlock: %s" % _player.global_position)
	var bow := _door("suit", "breakers_bow")
	_go(Vector3(2.4, 0.05, -17.1))
	await _until(func() -> bool: return airlock.is_shut(), "the airlock's inner door to close behind it")
	await _move(-PI / 2.0, 1.5)
	_check(bow.is_shut() and _player.global_position.x < 3.25, "the closed bow breaker door stops the client: %s" % _player.global_position)
	await _aim(Vector3(2.4, 0.05, -17.1), bow, Vector3(0.1, 1.4, -0.1))
	_check(bow.body.interact_hint() == "Open the door to Breakers, bow", "the bow breakers hint: %s" % bow.body.interact_hint())
	await _tap_e()
	await _until(func() -> bool: return bow.openness == 1.0, "the bow breaker door to open")
	await _settle()
	_go(AWAY)
	await _seconds(SHUT_S)
	_check(bow.openness == 1.0 and _doors.is_open(_number(bow)), "the bow breaker door stays open")


# --- What the host does -------------------------------------------------------------------

## A crate in a doorway keeps the door open, a door for hands too. One thrown at a closed door
## doesn't get through. Then it's put back.
func _items_in_doors() -> void:
	var crate := _item("Crate1")
	var home := crate.global_transform
	for between: Array in [["workshop", "port"], ["starboard", "tools"]]:
		var door := _door(between[0], between[1])
		var at := door.global_position
		var behind := door.global_transform.basis.z
		if door.by_hand:
			_doors.host_set(_number(door), true)
		else:
			_go(at - behind * 1.4)
		await _until(func() -> bool: return door.openness == 1.0, "%s to open" % door.name)
		crate.host_place(Transform3D(Basis.IDENTITY, at + Vector3.UP * (0.25 if _gravity else 1.0)))
		_go(HOST_AWAY)
		await _seconds(SHUT_S)
		_check(door.openness == 1.0, "%s stays open for the crate" % door.name)
		if door.by_hand:
			_check(not _doors.host_set(_number(door), false), "%s can't be closed on the crate" % door.name)
		crate.host_place(Transform3D(Basis.IDENTITY, at - behind * 1.2 + Vector3.UP * 0.25))
		await _seconds(0.1)
		if door.by_hand:
			_check(_doors.host_set(_number(door), false), "%s can be closed once it's clear" % door.name)
		await _until(func() -> bool: return door.is_shut(), "%s to close" % door.name)
		for speed: float in [3.0, 7.0]:
			crate._host_change(0, 0, "", at - behind * 0.9 + Vector3.UP * 1.2, Quaternion.IDENTITY, behind * speed, 0)
			var furthest := -INF
			for i in 40:
				await physics_frame
				furthest = maxf(furthest, door.to_local(crate.global_position).z)
			_check(furthest < 0.0 and furthest > -0.6, "%s stops a crate thrown at %.0f m/s: it got to %.2f" % [door.name, speed, furthest])
		_check(door.is_shut(), "%s stayed closed" % door.name)
	crate.host_place(home)


## A hose that somebody has carried from one room into the next keeps the doors between them
## open. There are no hoses aboard yet, so this makes one with its reel, before anyone joins.
func _check_hose() -> void:
	var reel: Node3D = load("res://scenes/ship/tank_socket.tscn").instantiate()
	reel.name = "HoseReel1"
	reel.accepted_type = &"hose"
	root.get_node("Main/World").add_child(reel)
	reel.global_position = Vector3(5.0, 1.0, 14.6)
	var hose: Node3D = load("res://scenes/items/fuel_hose.tscn").instantiate()
	hose.name = "FuelHose1"
	root.get_node("Main/Items").add_child(hose)
	var door := _door("aft", "engine", 2)
	_go(Vector3(3.6, 0.05, 13.8))
	await _until(func() -> bool: return door.openness == 1.0, "the engine room's door to open")
	hose._host_change(1, _player.peer_id(), "", reel.global_position, Quaternion.IDENTITY, Vector3.ZERO, 0)
	_go(Vector3(5.0, 0.05, 11.6))
	await _seconds(0.3)
	_go(Vector3(-0.2, 0.05, 11.6))  # Not near that one, and the hose is as long as that.
	await _seconds(SHUT_S)
	_check(hose.describe().contains("held by"), "the hose is still in hand: %s" % hose.describe())
	_check(door.openness == 1.0, "a door with a hose through it stays open")
	hose.host_drop()
	await _until(func() -> bool: return door.is_shut(), "the door to close once the hose is back")
	hose.free()
	reel.free()
	_go(HOST_AWAY)
	await _until(func() -> bool: return _all_shut(), "every door to close")


# --- Helpers --------------------------------------------------------------------------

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


## Stands there and looks at it, or at a place on a door, until E would work it.
func _aim(at: Vector3, target: Node3D, spot := Vector3.INF) -> void:
	var since := [0]
	var wanted: Object = target if spot == Vector3.INF else target.body
	var look := func() -> void:
		_player._bot_look_from(at, target)
		if spot != Vector3.INF:
			var way: Vector3 = target.to_global(spot) - _player._camera.global_position
			_player.reset_look(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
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
	print("  %s: %s" % ["ok" if ok else "FAILED", what])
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
