extends SceneTree
## The players of tools/v2_test.sh aboard the Jerry-Rig v2, one per ROLE: "host", "client"
## and "late". The client shuts off a thruster, takes a tank and turns gravity off and on
## with the switch in the hold, with real key input. The others must see all of that, and so
## must the late joiner, who comes while the client holds the tank with gravity off. In the
## end each prints what it has, for the script to compare: the whole ship, and every item.
##
## They wait for each other with the bots' words (Player._bot_tell()). It doesn't use class
## names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 25.0
const TOLD_LIMIT_S := 60.0  # For another player's word, which can come after many steps.
const START_NEAR := 0.6  # A player spawned in the mess has moved less than this.

var _role := OS.get_environment("ROLE")
var _failures := 0
var _player: Node3D


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/World/Rooms") == null:
		await process_frame
	await process_frame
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
	_say_ship()
	await _say_items()
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	if _role != "host":
		_player._bot_tell("done")
		await _seconds(1.0)  # For the word to get there.
	else:
		await _until(func() -> bool: return _player._bot_all_told("done", 2), "both others to finish", TOLD_LIMIT_S)
		await _seconds(0.5)
	quit(1 if _failures else 0)


# --- The players ------------------------------------------------------------------

func _host() -> void:
	_check(root.get_node("Network").places == 6, "the ship takes six: %d" % root.get_node("Network").places)
	_check(_item("AirTank1").net_socket == "WorkshopAirTank1" and _item("AirTank2").net_socket == "WorkshopAirTank2" \
		and _item("Cartridge2").net_socket == "WorkshopCartridge1", "workshop spares didn't start secured")
	await _told("has tank")
	_check(_item("Tank1").describe().contains("held by"), "the client holds the tank: %s" % _item("Tank1").describe())
	_check(not _thruster_on(), "the thruster is shut off")
	_check(not root.get_node("GameState").gravity_on, "gravity is off")
	print("CHECK start the late joiner")
	await _told("seen")
	_player._bot_tell("seen all")
	await _told("has spare")
	await _until(func() -> bool: return _item("Cartridge2").describe().contains("held by"), "the client to take the spare")
	_check(root.find_child("WorkshopCartridge1", true, false).shown_occupant() == null, "the socket wasn't emptied on the host")
	await _told("saw spare")
	_player._bot_tell("put spare")
	await _told("put down")
	await _until(func() -> bool: return _item("Cartridge2").net_socket == "WorkshopCartridge1", "the spare back in its socket on the host")
	_player._bot_tell("the end")


func _client() -> void:
	# The host's and its own player, on two of the start points.
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "two players")
	var points := root.get_node("Main/World/SpawnPoints").get_children()
	_check(_player.global_position.distance_to(points[1].global_position) < START_NEAR, "starts at the second start point: %s" % _player.global_position)

	await _aim(Vector3(-3.4, 0.05, 20.8), root.get_node("Main/World/EngineSystem/Lever1"))
	await _tap_e()
	await _until(func() -> bool: return not _thruster_on(), "the thruster to stop")
	# It starts in its rack on the port shelf, and lies on the bench once it has been put down.
	await _aim(Vector3(-1.66, 0.05, -12.3) if _item("Tank1").net_socket == "WorkshopTank" else Vector3(0.9, 0.05, -9.15), _item("Tank1"))
	await _tap_e()
	await _until(func() -> bool: return _item("Tank1").net_holder == _player.peer_id(), "the host to give it the tank")
	await _switch_gravity(false)
	_player._bot_tell("has tank")
	await _told("seen all")
	await _switch_gravity(true)
	_player._bot_teleport(Vector3(0.0, 0.05, 1.0))
	await _seconds(0.5)
	_key("drop", true)
	await _seconds(0.05)
	_key("drop", false)
	await _until(func() -> bool: return _item("Tank1").describe().contains("loose"), "the tank to be loose")
	# Take a spare cartridge out of its workshop socket, then put it back once everyone has seen it.
	var spare := _item("Cartridge2")
	var slot := root.find_child("WorkshopCartridge1", true, false) as Node3D
	_check(spare.net_socket == "WorkshopCartridge1", "spare didn't start in socket: %s" % spare.describe())
	await _aim(Vector3(slot.global_position.x, 0.05, slot.global_position.z + 1.0), spare)
	await _tap_e()
	await _until(func() -> bool: return spare.net_holder == _player.peer_id(), "the host to give it the spare")
	_player._bot_tell("has spare")
	await _told("put spare")
	await _aim(Vector3(slot.global_position.x, 0.05, slot.global_position.z + 1.0), slot)
	await _tap_e()
	await _until(func() -> bool: return spare.net_socket == "WorkshopCartridge1", "the spare back in its socket")
	_player._bot_tell("put down")
	await _told("the end")


func _late() -> void:
	await _until(func() -> bool: return not root.get_node("GameState").gravity_on, "gravity to be off")
	await _until(func() -> bool: return _item("Tank1").describe().contains("held by"), "the tank in the client's hand")
	_check(not _thruster_on(), "the thruster is shut off for the late joiner too")
	_check(get_nodes_in_group("players").size() == 3, "three players aboard")
	_check(_item("Cartridge2").net_socket == "WorkshopCartridge1", "late joiner sees spare secured: %s" % _item("Cartridge2").describe())
	_player._bot_tell("seen")
	await _told("has spare")
	await _until(func() -> bool: return _item("Cartridge2").describe().contains("held by"), "late joiner to see spare held")
	_check(root.find_child("WorkshopCartridge1", true, false).shown_occupant() == null, "the socket wasn't emptied on the late joiner")
	_player._bot_tell("saw spare")
	await _told("put down")
	await _until(func() -> bool: return _item("Cartridge2").net_socket == "WorkshopCartridge1", "late joiner to see spare back in socket")
	await _told("the end")


func _switch_gravity(on: bool) -> void:
	await _aim(Vector3(-2.4, 0.05, 3.9), root.get_node("Main/World/GravitySwitchHold"))
	await _tap_e()
	await _until(func() -> bool: return root.get_node("GameState").gravity_on == on, "gravity to be %s" % ("on" if on else "off"))


# --- What each has --------------------------------------------------------------------

## A hash of everything solid and everything drawn, room by room, and where it all is.
## Not what turns or drips by itself on each peer: that is only looks, and nobody else's clock.
func _say_ship() -> void:
	var parts: PackedStringArray = []
	var world := root.get_node("Main/World")
	for shape: CollisionShape3D in world.find_children("*", "CollisionShape3D", true, false):
		var what: Variant = shape.shape.points if shape.shape is ConvexPolygonShape3D else shape.shape.get_debug_mesh().get_aabb()
		parts.append("%s %s %s" % [shape.global_position.snappedf(0.001), shape.disabled, what])
	var shapes := parts.size()
	for mesh: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
		var place := str(world.get_path_to(mesh))
		if mesh.mesh and not "ShipHologram" in place and mesh.name != "WaterDrip":
			parts.append("%s %s" % [mesh.global_position.snappedf(0.001), mesh.mesh.get_aabb()])
	print("SHIP %d solid, %d drawn, %s" % [shapes, parts.size() - shapes, "\n".join(parts).sha256_text().left(16)])


## Once nothing has moved for a while.
func _say_items() -> void:
	var still := 0
	var before := {}
	while still < 40:
		await physics_frame
		still += 1
		for item: Node3D in get_nodes_in_group("items"):
			if before.get(item, Vector3.INF).distance_to(item.global_position) > 0.002:
				still = 0
				before[item] = item.global_position
		if not root.get_node("Network").is_in_session():
			_check(false, "the session ended before everything lay still")
			return
	var names := get_nodes_in_group("items").map(func(item: Node) -> String: return item.name)
	names.sort()
	for name: String in names:
		var at := _item(name).global_position
		print("ITEM %s %.3f %.3f %.3f %s" % [name, at.x, at.y, at.z, _item(name).describe()])


# --- Helpers --------------------------------------------------------------------------

func _item(name: String) -> Node3D:
	return root.get_node("Main/Items/%s" % name)


## Stands there and looks at it, until the host sees that too.
func _aim(at: Vector3, target: Node3D) -> void:
	var since := [0]
	_player._bot_look_from(at, target)
	await _until(func() -> bool:
		since[0] += 1
		if since[0] % 30 == 0:
			_player._bot_look_from(at, target)
		if not _player._bot_arrived():
			_player._bot_ask_host.rpc_id(1, _player.global_position)
		return since[0] > 5 and _player._bot_arrived() and _player.interact_target() == target, "to aim at %s" % target.name)


func _thruster_on() -> bool:
	return get_first_node_in_group("engine_system").state.bays[0].on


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


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: not so: %s" % what)


func _until(true_when: Callable, what: String, limit_s := LIMIT_S) -> void:
	var deadline := Time.get_ticks_msec() + limit_s * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [limit_s, what])
			print("FAIL: %s gave up" % _role)
			quit(1)
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout
