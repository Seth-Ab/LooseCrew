extends SceneTree
## Checks every room item (CosmeticDef), its model and the preview scene. Run by
## cosmetics_test.sh.

## A model may stick out of its size by this much.
const SLACK := 0.005

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var defs := CosmeticDef.load_catalog()
	_check_catalog(defs)
	_check_catches()
	_check_pilot_mug()
	await _check_clamp_lamp()
	_check_ship_model()
	await _check_preview(defs)
	if _failures == 0:
		print("PASS: %d room items are complete, build and fit their size, every kind of bad one is caught, the preview shows them all" % defs.size())
	quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> bool:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
	return ok


func _check_catalog(defs: Array[CosmeticDef]) -> void:
	var files := ResourceLoader.list_directory(CosmeticDef.CATALOG_DIR)
	_check(not defs.is_empty() and defs.size() == files.size(), "%d of %d files are room items" % [defs.size(), files.size()])
	for problem in _problems(defs):
		_check(false, problem)
	for def in defs:
		print("  %s: %s, %s, %s" % [def.id, def.surface, def.pool, def.size])
	for contract in ContractDef.load_catalog():
		_check(contract.reward_pool in CosmeticDef.POOLS and contract.reward_pool != "Home",
			"the contract %s pays from an unknown pool '%s'" % [contract.id, contract.reward_pool])


## Everything wrong with these items, each as "<id>: <problem>".
func _problems(defs: Array[CosmeticDef]) -> PackedStringArray:
	var found := PackedStringArray()
	var ids := {}
	for def in defs:
		var wrong := def.problems()
		if ids.has(def.id):
			wrong.append("repeated id")
		ids[def.id] = true
		if def.model:
			wrong.append_array(_model_problems(def))
		for problem in wrong:
			found.append("%s: %s" % [def.id, problem])
	return found


func _model_problems(def: CosmeticDef) -> PackedStringArray:
	var node := def.model.instantiate() if def.model.can_instantiate() else null
	if not node is CosmeticModel:
		if node:
			node.free()
		return ["the model isn't a CosmeticModel"]
	var found := PackedStringArray()
	var model: CosmeticModel = node
	root.add_child(model)
	model.show_state({"gravity": true, "on": false, "alarm": false})
	var points := _points(model)
	if points.is_empty():
		found.append("the model is empty")
	var room := def.bounds().grow(SLACK)
	for point in points:
		if not room.has_point(point):
			found.append("the model is bigger than its size, at %s" % point)
			break
	var collides := not model.find_children("*", "CollisionObject3D", true, false).is_empty()
	if collides and def.surface != "furniture":
		found.append("only furniture collides")
	elif def.surface == "furniture" and not collides:
		found.append("furniture needs collision")
	# Any mix of states has to draw without an error, which cosmetics_test.sh looks for.
	for mix in 8:
		model.show_state({"gravity": mix & 1 == 0, "on": mix & 2 != 0, "alarm": mix & 4 != 0})
	model.free()
	return found


## Every corner of everything visible, from the model's origin.
func _points(model: CosmeticModel) -> PackedVector3Array:
	var out := PackedVector3Array()
	var nodes: Array[Node] = [model]
	nodes.append_array(model.find_children("*", "GeometryInstance3D", true, false))
	for node in nodes:
		if not node is GeometryInstance3D or not node.is_visible_in_tree():
			continue
		var from: Transform3D = model.global_transform.affine_inverse() * node.global_transform
		if node is MeshInstance3D:
			if node.mesh:
				out.append_array(from * (node.mesh as Mesh).get_faces())
		else:
			var box: AABB = node.get_aabb()
			for i in 8:
				out.append(from * box.get_endpoint(i))
	return out


## Proves the checks above work: a good item has no problems, and each way of
## spoiling it gives just the one expected.
func _check_catches() -> void:
	var good := _made()
	_check(_problems([good]).is_empty(), "a good item has problems: %s" % ", ".join(_problems([good])))
	var stool := _made("furniture", Vector3(0.2, 0.2, 0.2), true)
	_check(_problems([stool]).is_empty(), "good furniture has problems: %s" % ", ".join(_problems([stool])))

	var bad: Array[Array] = []  # [what it is, the items, the problem]
	for field: String in ["id", "name", "note", "surface", "pool"]:
		bad.append(["no " + field, [_made()], "no " + field])
		bad[-1][1][0].set(field, "")
	for change: Array in [["surface", "roof", "unknown surface 'roof'"], ["pool", "Lottery", "unknown pool 'Lottery'"],
			["size", Vector3(0.2, 0, 0.2), "size is"], ["model", null, "no model"],
			["resource_path", CosmeticDef.CATALOG_DIR + "another_name.tres", "its file is called 'another_name'"]]:
		var def := _made()
		def.set(change[0], change[1])
		bad.append(["a bad " + change[0], [def], change[2]])
	bad.append(["a repeated id", [_made(), _made()], "repeated id"])
	bad.append(["a big model", [_made("top", Vector3(0.2, 0.3, 0.2))], "bigger than its size"])
	bad.append(["a model behind the wall", [_made("wall")], "bigger than its size"])
	bad.append(["a top that collides", [_made("top", Vector3(0.2, 0.2, 0.2), true)], "only furniture collides"])
	bad.append(["furniture without collision", [_made("furniture")], "furniture needs collision"])
	var empty := _made()
	empty.model = _pack(CosmeticModel.new())
	bad.append(["an empty model", [empty], "the model is empty"])
	var plain := _made()
	plain.model = _pack(Node3D.new())
	bad.append(["a plain node", [plain], "isn't a CosmeticModel"])
	var hollow := _made()
	hollow.model = PackedScene.new()
	bad.append(["a scene that doesn't load", [hollow], "isn't a CosmeticModel"])
	for case in bad:
		var defs: Array[CosmeticDef] = []
		defs.assign(case[1])
		var found := _problems(defs)
		# An item of size zero is also smaller than its model.
		var others := Array(found).filter(func(p: String) -> bool: return not p.contains(case[2]))
		if case[0] == "a bad size":
			others = others.filter(func(p: String) -> bool: return not p.contains("bigger than its size"))
		_check(found.size() > others.size() and others.is_empty(), "%s gave: [%s], not just '%s'" % [case[0], ", ".join(found), case[2]])
	print("  %d kinds of bad item caught" % bad.size())


## A box that stands 0.2 m tall, as an item 0.2 m across.
func _made(surface := "top", box := Vector3(0.2, 0.2, 0.2), collides := false) -> CosmeticDef:
	var def := CosmeticDef.new()
	def.id = "test_box"
	def.name = "Box"
	def.note = "Only for this test."
	def.surface = surface
	def.pool = "General"
	def.size = Vector3(0.2, 0.2, 0.2)
	var model := CosmeticModel.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = box
	mesh.position.y = box.y / 2.0
	model.add_child(mesh)
	mesh.owner = model
	if collides:
		var body := StaticBody3D.new()
		model.add_child(body)
		body.owner = model
	def.model = _pack(model)
	return def


func _pack(node: Node) -> PackedScene:
	var scene := PackedScene.new()
	scene.pack(node)
	node.free()
	return scene


## The pilot mug floats without gravity, stays near its spot and settles back on it.
## Nothing here waits for a frame, so only _run_mug() moves it.
func _check_pilot_mug() -> void:
	const NEAR := 0.35 / 2.0
	var scene: PackedScene = load("res://scenes/ship/cosmetics/pilot_mug.tscn")
	var on := {"gravity": true, "on": false, "alarm": false}
	var off := {"gravity": false, "on": false, "alarm": false}
	var mug: CosmeticModel = scene.instantiate()
	var twin: CosmeticModel = scene.instantiate()
	for model: CosmeticModel in [mug, twin]:
		root.add_child(model)
		model.show_state(on)
	var rest := _points(mug)
	_check(not mug.is_processing(), "the mug moves while it rests")
	_check(is_zero_approx(_lowest(rest)), "the mug doesn't stand on its surface")

	mug.show_state(off)
	_check(_points(mug) == rest, "the mug jumps when gravity fails")
	_run_mug(mug, 2.0)
	var height := _lowest(_points(mug))
	_check(height > 0.08 and height < 0.16, "the mug is %.3f m up 2 s after gravity fails" % height)
	# Longer than it takes to turn right round.
	var furthest := 0.0
	for i in 160:
		_run_mug(mug, 0.25)
		var points := _points(mug)
		for point in points:
			furthest = maxf(furthest, Vector2(point.x, point.z).length())
		if not _check(_lowest(points) > 0.05, "the mug sinks back while gravity is off"):
			break
	_check(furthest < NEAR, "the mug gets %.3f m from its spot" % furthest)

	# Gravity comes and goes at awkward moments: on the way up, on the way down and
	# at any point of a turn. The mug never jumps, and always ends where it began.
	for wait: float in [0.0, 0.3, 0.9, 7.0, 13.0]:
		mug.show_state(off)
		_run_mug(mug, wait)
		for state: Dictionary in [on, off, on]:
			var before := _points(mug)
			mug.show_state(state)
			var after := _points(mug)
			var jump := 0.0
			for i in before.size():
				jump = maxf(jump, before[i].distance_to(after[i]))
			_check(jump < 0.001, "the mug jumps %.3f m as gravity changes after %.1f s" % [jump, wait])
			_run_mug(mug, 0.2)
		_run_mug(mug, 0.8)
		_check(_points(mug) == rest, "the mug isn't back upright on its spot 1 s after gravity returns (off for %.1f s)" % wait)
		_check(not mug.is_processing(), "the mug still moves 1 s after gravity returns")
	# Its twin only saw the gravity go once.
	twin.show_state(off)
	_run_mug(twin, 5.0)
	twin.show_state(on)
	_run_mug(twin, 1.0)
	_check(_points(twin) == _points(mug), "two mugs rest in different places")

	var late: CosmeticModel = scene.instantiate()
	root.add_child(late)
	late.show_state(off)
	_check(_lowest(_points(late)) > 0.08, "a mug that joins without gravity isn't afloat")
	_check(late.is_processing(), "a mug that joins without gravity doesn't move")
	late.show_state(on)
	_run_mug(late, 1.0)
	_check(_points(late) == rest, "a mug that joined without gravity settles somewhere else")
	print("  pilot_mug floats %.3f m up, within %.3f m of its spot, and settles back" % [height, furthest])
	for model: CosmeticModel in [mug, twin, late]:
		model.free()


func _run_mug(mug: CosmeticModel, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		if mug.is_processing():
			mug._process(1.0 / 60.0)


func _lowest(points: PackedVector3Array) -> float:
	var lowest := INF
	for point in points:
		lowest = minf(lowest, point.y)
	return lowest


## The preview shows every item on its surface, and its keys reach the models.
func _check_preview(defs: Array[CosmeticDef]) -> void:
	var preview: Node3D = load("res://scenes/ship/cosmetic_preview.tscn").instantiate()
	root.add_child(preview)
	await process_frame
	_check(preview.models.size() == defs.size(), "the preview shows %d of %d items" % [preview.models.size(), defs.size()])
	for i in preview.defs.size():
		var def: CosmeticDef = preview.defs[i]
		var model: CosmeticModel = preview.models[i]
		_check(model.is_visible_in_tree() and model.scene_file_path == def.model.resource_path, "the preview's %s is another item" % def.id)
		if def.surface == "wall":
			_check(is_zero_approx(model.position.z), "the preview's %s isn't on the wall" % def.id)
	for key: Array in [[KEY_G, "gravity"], [KEY_O, "on"], [KEY_L, "alarm"]]:
		var before: bool = preview.state[key[1]]
		var press := InputEventKey.new()
		press.keycode = key[0]
		press.pressed = true
		root.push_input(press)
		_check(preview.state[key[1]] != before, "the preview's key for %s does nothing" % key[1])
	await process_frame
	preview.free()


## Lit only when it's on with no alarm, with one small light, by its own state and
## by the preview's keys.
func _check_clamp_lamp() -> void:
	var scene: PackedScene = load("res://scenes/ship/cosmetics/clamp_lamp.tscn")
	var lamp: CosmeticModel = scene.instantiate()
	root.add_child(lamp)
	var lights := lamp.find_children("*", "Light3D", true, false)
	if not _check(lights.size() == 1, "the clamp lamp has %d lights, not one" % lights.size()):
		lamp.free()
		return
	var light: Light3D = lights[0]
	_check(light is OmniLight3D and light.omni_range <= 1.5, "the clamp lamp's light reaches too far")
	_check(not light.shadow_enabled, "the clamp lamp's light casts a shadow")
	_check(light.light_cull_mask == 4294967293, "the clamp lamp's light doesn't leave out just the exterior's layer")
	# Every mix, then on, an alarm, and the alarm over.
	var states: Array[Dictionary] = []
	for mix in 8:
		states.append({"gravity": mix & 1 == 0, "on": mix & 2 != 0, "alarm": mix & 4 != 0})
	for alarm: bool in [false, true, false]:
		states.append({"gravity": true, "on": true, "alarm": alarm})
	for state in states:
		lamp.show_state(state)
		var expected := "lit" if state.on and not state.alarm else "dark"
		_check(_lamp_shows(lamp) == expected, "the clamp lamp is %s, not %s, with %s" % [_lamp_shows(lamp), expected, state])
		var late: CosmeticModel = scene.instantiate()
		root.add_child(late)
		late.show_state(state)
		_check(_looks(late) == _looks(lamp), "a clamp lamp built later looks different with %s" % state)
		late.free()
	lamp.free()

	var preview: Node3D = load("res://scenes/ship/cosmetic_preview.tscn").instantiate()
	root.add_child(preview)
	await process_frame
	lamp = null
	for model: CosmeticModel in preview.models:
		if model.scene_file_path == scene.resource_path:
			lamp = model
	if not _check(lamp != null, "the preview has no clamp lamp"):
		preview.free()
		return
	var shown := PackedStringArray([_lamp_shows(lamp)])
	for key: Key in [KEY_O, KEY_L, KEY_L, KEY_O]:
		var press := InputEventKey.new()
		press.keycode = key
		press.pressed = true
		root.push_input(press)
		shown.append(_lamp_shows(lamp))
	_check(shown == PackedStringArray(["dark", "lit", "dark", "lit", "dark"]),
		"the preview's keys O, L, L, O show the clamp lamp %s" % ", ".join(shown))
	preview.free()
	print("  the clamp lamp is lit only when it's on with no alarm, and again after one")


## The model of the first Jerry-Rig is its own copy, not a view of the ship, so it
## stays the same when the ship changes. It's plain: one mesh, nothing that shines,
## none of the colors that carry a meaning, and the same in every state.
func _check_ship_model() -> void:
	const SCENE := "res://scenes/ship/cosmetics/ship_model.tscn"
	const SCRIPT := "res://scripts/ship/cosmetics/ship_model.gd"
	# What draws the real ship: by name in the code, and by path once it's loaded.
	const NAMES: Array[String] = ["jerry_rig", "jerry_rig_hull", "stern_nozzle", "SternNozzle", "EngineBay", "WindowView"]
	const FILES: Array[String] = ["res://scenes/ship/jerry_rig_exterior.tscn", "res://scripts/ship/jerry_rig_hull.gd"]
	const MEANINGS: Array[String] = ["door", "grip", "air", "cart", "fuel", "lilac"]
	var model: CosmeticModel = (load(SCENE) as PackedScene).instantiate()
	root.add_child(model)
	for path in FILES:
		_check(ResourceLoader.exists(path), "%s has moved, so this test needs its new path" % path)
		_check(not ResourceLoader.has_cached(path), "the ship model loads %s" % path)
	_check(ResourceLoader.get_dependencies(SCENE).size() == 1, "the ship model's scene uses more than its script")
	for line in FileAccess.get_file_as_string(SCRIPT).split("\n"):
		var code := line.get_slice("#", 0)
		for part in NAMES:
			_check(not code.contains(part), "the ship model uses %s: %s" % [part, line.strip_edges()])

	_check(model.find_children("*", "Light3D", true, false).is_empty(), "the ship model has a light")
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.size() == 1 and model.find_children("*", "GeometryInstance3D", true, false).size() == 1,
		"the ship model isn't one mesh")
	var tints := {}
	for node: MeshInstance3D in meshes:
		for i in node.mesh.get_surface_count():
			_check(node.get_active_material(i) == ShipKit.MATTE, "part of the ship model isn't plain matte")
			for tint: Color in node.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]:
				tints[tint.to_html(false)] = true
	_check(tints.has(ShipKit.color("brass").to_html(false)), "the ship model's colors can't be read")
	for meaning in MEANINGS:
		_check(not tints.has(ShipKit.color(meaning).to_html(false)), "the ship model uses the color '%s'" % meaning)

	var before := [_looks(model), _points(model)]
	for mix in 8:
		var state := {"gravity": mix & 1 == 0, "on": mix & 2 != 0, "alarm": mix & 4 != 0}
		model.show_state(state)
		_check([_looks(model), _points(model)] == before and not model.is_processing(), "the ship model changes with %s" % state)
	model.free()
	print("  the ship model is a plain copy: nothing of the real ship, no light, %d colors, none with a meaning" % tints.size())


## "lit" or "dark", or "half lit" if its bulb and its light don't agree.
func _lamp_shows(lamp: CosmeticModel) -> String:
	var light: Light3D = lamp.find_children("*", "Light3D", true, false)[0]
	var shines := light.is_visible_in_tree() and light.light_energy > 0.0
	var glows := false
	for mesh: MeshInstance3D in lamp.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			if mesh.is_visible_in_tree() and mesh.get_active_material(i) == ShipKit.GLOW:
				glows = true
	if shines != glows:
		return "half lit"
	return "lit" if shines else "dark"


## What shows of a model: each visible part, where it is and, for a light, how bright.
func _looks(model: CosmeticModel) -> Array:
	var out := []
	for node: Node3D in model.find_children("*", "VisualInstance3D", true, false):
		if node.is_visible_in_tree():
			out.append([node.name, node.global_transform, node.light_energy if node is Light3D else 0.0])
	return out
