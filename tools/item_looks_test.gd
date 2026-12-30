extends SceneTree
## Every player of tools/item_looks_test.sh, one per ROLE: "host", "client" and "late1" to
## "late3". The host puts the cartridges and the crate through STAGES, and a late joiner comes
## in at each of the first three. Everyone waits until they draw what the stage says, which is
## read from the meshes, not from the item's state (_drawn()), and tells the host, whose next
## stage waits for all of them.
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 30.0
## What each stage looks like. "Half" is a third cartridge of the ship's, and "Customers" the
## one that comes in the crate.
const STAGES: Array[Dictionary] = [
	{"Cartridge1": "worn, fresh", "Cartridge2": "worn, 0 clean", "Half": "worn, 5 clean", "Customers": "hidden", "Crate": "sealed"},
	{"Cartridge1": "worn, 0 clean", "Cartridge2": "worn, 3 clean", "Half": "worn, 9 clean", "Customers": "pale, fresh", "Crate": "open, full"},
	{"Cartridge1": "worn, 1 clean", "Cartridge2": "worn, 0 clean", "Half": "worn, fresh", "Customers": "pale, 5 clean", "Crate": "open, empty"},
	{"Cartridge1": "worn, fresh", "Cartridge2": "worn, 0 clean", "Half": "worn, fresh", "Customers": "worn, fresh", "Crate": "open, empty"},
]

var _role := OS.get_environment("ROLE")
var _failures := 0
var _done := false
var _player: Node3D
var _kit: GDScript


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.find_child("RecyclerSocket", true, false) == null:
		await process_frame
	await process_frame
	_kit = load("res://scripts/ship/worn_kit.gd")
	var network := root.get_node("Network")
	var port := OS.get_environment("PORT").to_int()
	if _role == "host":
		network.host(port)
	else:
		network.join("127.0.0.1", port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	if _role == "host":
		await _host()
	else:
		var first := maxi(_role.trim_prefix("late").to_int() - 1, 0) if _role != "client" else 0
		for i in range(first, STAGES.size()):
			await _until(_player._bot_told.bind("stage %d" % (i + 1)), "stage %d" % (i + 1), LIMIT_S * 2.0)
			await _sees(i)
			_player._bot_tell("saw %d" % (i + 1))
		# The host leaves first, or it'd still be sending to players who are gone.
		await _until(func() -> bool: return not network.is_in_session(), "the host to leave")
	_finish()


func _host() -> void:
	_load("Cartridge", "Half", root.find_child("WorkshopCartridge2", true, false), func(item: Node) -> void:
		item.spent = true
		item.rinsed = 5)
	var spot: Node3D = get_first_node_in_group("cargo_spot")
	root.find_child("ContractEvents", true, false).loading.emit("Crate", "Crate", spot.global_transform, func(_item: Node) -> void: pass)
	_load("Cartridge", "Customers", _item("Crate").socket, func(item: Node) -> void: item.customers = true)
	_item("Crate").host_pack(_item("Customers"))
	for i in STAGES.size():
		match i:
			0:
				_item("Cartridge2").host_set_spent(true)
			1:
				_item("Cartridge1").host_set_spent(true)
				_rinse("Cartridge2", 3)
				_rinse("Half", 4)
				_item("Crate")._apply_open.rpc(1)
			2:
				_rinse("Cartridge1", 1)
				_item("Cartridge2").host_set_spent(true)
				_rinse("Half", 1)
				_item("Customers").host_secure(root.find_child("RinseCradle", true, false))
				_item("Customers").host_set_spent(true)
				_rinse("Customers", 5)
			3:
				_rinse("Cartridge1", 9)
				_rinse("Customers", 5)
				_item("Customers").host_make_ours()
		_player._bot_tell("stage %d" % (i + 1))
		await _sees(i)
		# Everyone who was here saw it change, and whoever comes now gets it as it is.
		await _until(_player._bot_all_told.bind("saw %d" % (i + 1), i + 1), "%d players to see stage %d" % [i + 1, i + 1])
		if i < 3:
			print("CHECK start late%d" % (i + 1))
			await _until(_player._bot_all_told.bind("saw %d" % (i + 1), i + 2), "late joiner %d to see stage %d" % [i + 1, i + 1])


func _load(kind: String, item_name: String, socket: Node, setup: Callable) -> void:
	root.find_child("ContractEvents", true, false).loading.emit(kind, item_name, socket.mount_transform(), func(item: Node) -> void:
		item.net_state = item.State.SECURED
		item.net_socket = socket.name
		setup.call(item))


func _rinse(item_name: String, strokes: int) -> void:
	for i in strokes:
		_item(item_name).host_rinse()


func _item(item_name: String) -> Node:
	for item in get_nodes_in_group("items"):
		if String(item.name).begins_with(item_name):
			return item
	return null


# --- What's drawn -------------------------------------------------------------------------

func _sees(stage: int) -> void:
	for item_name: String in STAGES[stage]:
		var wanted: String = STAGES[stage][item_name]
		var ends := Time.get_ticks_msec() + LIMIT_S * 1000.0
		while _drawn(item_name) != wanted and Time.get_ticks_msec() < ends:
			await process_frame
		_check(_drawn(item_name) == wanted, "stage %d: %s looks '%s', not '%s'" % [stage + 1, item_name, _drawn(item_name), wanted])
	print("CHECK saw stage %d" % (stage + 1))


## What a player sees of an item, from its meshes.
func _drawn(item_name: String) -> String:
	var item := _item(item_name)
	if item == null:
		return "missing"
	if not item.is_visible_in_tree():
		return "hidden"
	if item_name == "Crate":
		var closed: bool = item.get_node("LidClosed").visible
		if closed == item.get_node("LidOpen").visible:
			return "two lids, or none"
		var part := _item("Customers")
		var inside: bool = part != null and part.is_visible_in_tree() and part.global_position.distance_to(item.global_position) < 0.2
		return "sealed" if closed else "open, full" if inside else "open, empty"
	var looks: ArrayMesh = item.get_node("Looks").mesh
	var filter: ArrayMesh = item.get_node("Filter").mesh
	var pale := not _heights(looks, "letters").is_empty()
	if pale != _heights(looks, "bone").is_empty():
		return "half pale"
	var shines := not _heights(filter, "working").is_empty()
	return "%s, %s" % ["pale" if pale else "worn", "fresh" if shines else "%d clean" % _heights(filter, "filter").size()]


## The heights at which a mesh has something flat on top in this color.
func _heights(mesh: ArrayMesh, tint: String) -> Array[int]:
	var out: Array[int] = []
	var wanted: String = _kit.color(tint).to_html(false)
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			var height := roundi(arrays[Mesh.ARRAY_VERTEX][i].y * 10000.0)
			if arrays[Mesh.ARRAY_NORMAL][i].y > 0.99 and not height in out and Color(arrays[Mesh.ARRAY_COLOR][i], 1.0).to_html(false) == wanted:
				out.append(height)
	return out


# --- Helpers --------------------------------------------------------------------------------

func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)


func _until(true_when: Callable, what: String, limit_s := LIMIT_S) -> void:
	var ends := Time.get_ticks_msec() + limit_s * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > ends:
			_check(false, "waited %.0f s for %s" % [limit_s, what])
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _finish() -> void:
	if not _done:
		_done = true
		print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
		quit(1 if _failures else 0)
