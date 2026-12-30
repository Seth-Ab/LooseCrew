extends SceneTree
## Checks the new ship's kit of parts (scripts/ship/worn_kit.gd). Run by worn_test.sh.

const KIT := "res://scripts/ship/worn_kit.gd"
const PREVIEW := "res://scripts/ship/worn_preview.gd"
const SHADERS: Array[String] = ["worn_paint.gdshaderinc", "worn_paint.gdshader", "worn_decal.gdshader", "worn_lamp.gdshader"]
const NOT_PARTS: Array[String] = ["build", "solid", "tidy"]
## Two halls: the concept picture's, and a passage of the new ship.
const HALLS: Array[Vector3] = [Vector3(2.5, 2.7, 0.55), Vector3(1.7, 3.0, 0.4)]

## Each part on its own: how to add it to a kit, what it must fit in, and how many shapes
## it collides with. Everything stands on the XY plane and faces +Z unless it says otherwise.
var _parts := {
	"block": [func(k: WornKit) -> void: k.block("bone", Vector3(1, 2, 3), Transform3D.IDENTITY), AABB(Vector3(-0.5, -1, -1.5), Vector3(1, 2, 3)), 0],
	"plate": [func(k: WornKit) -> void: k.plate("bone", Vector2(1, 2), Transform3D.IDENTITY, 0.04), AABB(Vector3(-0.5, -1, 0), Vector3(1, 2, 0.04)), 0],
	"prism": [func(k: WornKit) -> void: k.prism("bone", WornKit.octagon(Vector2(1, 2), 0.2), 0.1, Transform3D.IDENTITY), AABB(Vector3(-0.5, -1, -0.05), Vector3(1, 2, 0.1)), 0],
	"turned": [func(k: WornKit) -> void: k.turned("bone", [Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1)], Transform3D.IDENTITY), AABB(Vector3(-0.5, -0.5, 0), Vector3(1, 1, 1)), 0],
	"tube": [func(k: WornKit) -> void: k.tube("bone", 0.1, [Vector3.ZERO, Vector3(1, 0, 0), Vector3(1, 1, 0)], Transform3D.IDENTITY, false), AABB(Vector3(0, -0.1, -0.1), Vector3(1.1, 1.1, 0.2)), 0],
	"bolt": [func(k: WornKit) -> void: k.bolt(Transform3D.IDENTITY), AABB(Vector3(-0.013, -0.013, 0), Vector3(0.026, 0.026, 0.01)), 0],
	"bolts": [func(k: WornKit) -> void: k.bolts(Transform3D.IDENTITY, Vector2(1, 1)), AABB(Vector3(-0.5, -0.5, 0), Vector3(1, 1, 0.011)), 0],
	"lamp": [func(k: WornKit) -> void: k.lamp("amber", Vector3(0.1, 0.2, 0.3), Transform3D.IDENTITY), AABB(Vector3(-0.05, -0.1, -0.15), Vector3(0.1, 0.2, 0.3)), 0],
	"plates": [func(k: WornKit) -> void: k.plates(_wall(3, 2.5)), AABB(Vector3(0, 0, -0.01), Vector3(3, 2.5, 0.01 + WornKit.PLATE_REACH)), 0],
	"vent": [func(k: WornKit) -> void: k.vent("bone", Vector2(0.8, 0.6), Transform3D.IDENTITY), AABB(Vector3(-0.4, -0.3, 0), Vector3(0.8, 0.6, 0.055)), 0],
	"hatch": [func(k: WornKit) -> void: k.hatch("bone", "ash", Vector2(0.8, 0.6), Transform3D.IDENTITY), AABB(Vector3(-0.4, -0.3, 0), Vector3(0.8, 0.6, 0.1)), 0],
	"open_bay": [func(k: WornKit) -> void: k.open_bay("bone", Vector2(0.8, 0.6), Transform3D.IDENTITY), AABB(Vector3(-0.4, -0.3, 0), Vector3(0.8, 0.6, 0.075)), 0],
	"dials": [func(k: WornKit) -> void: k.dials("bone", Vector2(0.8, 0.6), Transform3D.IDENTITY), AABB(Vector3(-0.4, -0.3, 0), Vector3(0.8, 0.6, 0.061)), 0],
	"dial": [func(k: WornKit) -> void: k.dial(0.1, Transform3D.IDENTITY, 0.5), AABB(Vector3(-0.12, -0.12, 0), Vector3(0.24, 0.24, 0.031)), 0],
	"dial_hand": [func(k: WornKit) -> void: k.dial_hand(0.1), AABB(Vector3(-0.011, -0.005, 0), Vector3(0.082, 0.01, 0.023)), 0],
	# Seven of its eight sides: the strip on the floor is only 4 cm high.
	"hall_rib": [func(k: WornKit) -> void: k.hall_rib(WornKit.Hall.new(2.5, 2.7, 0.55), 1.0), AABB(Vector3(-1.32, -0.07, 0.85), Vector3(2.64, 2.84, 0.3)), 7],
	"rib": [func(k: WornKit) -> void: k.rib(_wall(3, 2.5), 1.0, 2.5, Vector2(0.2, 0.14)), AABB(Vector3(0.9, 0, 0), Vector3(0.2, 2.5, 0.14)), 1],
	"doorway": [func(k: WornKit) -> void: k.doorway(Vector2(1, 2), Transform3D.IDENTITY), AABB(Vector3(-0.72, -0.19, -0.18), Vector3(1.44, 2.44, 0.36)), 0],
	"door_frame": [func(k: WornKit) -> void: k.door_frame(Vector2(1, 2), Transform3D.IDENTITY), AABB(Vector3(-0.73, 0, -0.15), Vector3(1.46, 2.23, 0.2)), 0],
	"beam": [func(k: WornKit) -> void: k.beam(Vector3(0, 2, 0), Vector3(3, 2, 0)), AABB(Vector3(0, 1.86, -0.1), Vector3(3, 0.28, 0.2)), 1],
	"deck": [func(k: WornKit) -> void: k.deck(Rect2(-1, -2, 2, 4)), AABB(Vector3(-1, -0.051, -2), Vector3(2, 0.066, 4)), 0],
	"grating": [func(k: WornKit) -> void: k.grating(Rect2(-1, -2, 2, 4)), AABB(Vector3(-1, -0.051, -2), Vector3(2, 0.062, 4)), 0],
	"grab_rail": [func(k: WornKit) -> void: k.grab_rail([Vector3(0, 1, 0), Vector3(2, 1, 0)]), AABB(Vector3(-0.041, 0.959, -0.041), Vector3(2.082, 0.082, 0.082)), 0],
	"railing": [func(k: WornKit) -> void: k.railing(Vector3.ZERO, Vector3(2, 0, 0)), AABB(Vector3(-0.05, 0, -0.05), Vector3(2.1, 1.05, 0.1)), 1],
	"duct": [func(k: WornKit) -> void: k.duct([Vector3.ZERO, Vector3(2, 0, 0)], 0.1), AABB(Vector3(0, -0.12, -0.12), Vector3(2, 0.24, 0.24)), 0],
	"cable": [func(k: WornKit) -> void: k.cable(Vector3.ZERO, Vector3(1, 0, 0), 0.3), AABB(Vector3(-0.02, -0.37, -0.05), Vector3(1.04, 0.4, 0.1)), 0],
	"loom": [func(k: WornKit) -> void: k.loom(Vector3.ZERO, Vector3(1, 0, 0), 7, 0.05, 0.2), AABB(Vector3(-0.1, -0.4, -0.1), Vector3(1.2, 0.5, 0.2)), 0],
	"tube_lamp": [func(k: WornKit) -> void: k.tube_lamp(Transform3D.IDENTITY, 1.2), AABB(Vector3(-0.68, -0.1, 0), Vector3(1.36, 0.2, 0.14)), 0],
	"bulkhead_lamp": [func(k: WornKit) -> void: k.bulkhead_lamp(Transform3D.IDENTITY), AABB(Vector3(-0.113, -0.113, 0), Vector3(0.226, 0.226, 0.15)), 0],
	"stencil": [func(k: WornKit) -> void: k.stencil("AIR 2", Transform3D.IDENTITY, 0.2), AABB(Vector3(-0.3, -0.101, 0), Vector3(0.6, 0.202, 0.005)), 0],
	"hazard": [func(k: WornKit) -> void: k.hazard(Vector2(1, 0.1), Transform3D.IDENTITY), AABB(Vector3(-0.5, -0.05, 0), Vector3(1, 0.1, 0.005)), 0],
	"sticker": [func(k: WornKit) -> void: k.sticker(Vector2(0.5, 0.2), Transform3D.IDENTITY, "paper", "CHECK ME"), AABB(Vector3(-0.255, -0.11, 0), Vector3(0.51, 0.22, 0.005)), 0],
	"door_sign": [func(k: WornKit) -> void: k.door_sign("HOLD", Transform3D.IDENTITY, 1.0), AABB(Vector3(-0.5, -0.14, 0), Vector3(1.0, 0.28, 0.1)), 0],
	"name_plate": [func(k: WornKit) -> void: k.name_plate("SPARES", Transform3D.IDENTITY, 0.9), AABB(Vector3(-0.45, -0.1, 0), Vector3(0.9, 0.2, 0.022)), 0],
	"floor_plate": [func(k: WornKit) -> void: k.floor_plate("PORT PASSAGE", Transform3D.IDENTITY, 1.4), AABB(Vector3(-0.7, -0.17, 0), Vector3(1.4, 0.34, 0.01)), 0],
}

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_parts()
	_check_meanings()
	_check_plates()
	_check_halls()
	_check_repeats()
	await _check_preview()
	_check_palette("res://scripts")
	if _failures == 0:
		print("PASS: %d parts have their size, face the right way and collide only where people bump into them; plates keep to their wall and its opening; the same kit twice is the same; the preview shows every part in three surfaces a piece; one palette" % _parts.size())
	quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> bool:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
	return ok


static func _wall(length: float, height: float) -> ShipKit.Wall:
	return ShipKit.wall(AABB(Vector3.ZERO, Vector3(length, height, 1)), "fore")


func _shapes_in(node: Node) -> int:
	return node.find_children("*", "CollisionShape3D", true, false).size()


func _check_parts() -> void:
	var made: Array[String] = []
	for method: Dictionary in (load(KIT) as GDScript).get_script_method_list():
		if not method.name.begins_with("_") and not method.flags & METHOD_FLAG_STATIC and method.name not in NOT_PARTS:
			made.append(method.name)
			_check(_parts.has(method.name), "%s() isn't checked: add it to _parts" % method.name)
	var shown := FileAccess.get_file_as_string(PREVIEW)
	for part: String in _parts:
		_check(part in made, "there's no part called %s" % part)
		# What a bolt or a dial is part of shows it too.
		_check(shown.contains("kit.%s(" % part) or part in ["turned", "tube", "bolt", "dials"] and shown.contains(part.trim_suffix("s")),
			"the preview doesn't show %s()" % part)
		var kit := WornKit.new(5)
		_parts[part][0].call(kit)
		var node := kit.build()
		var limits: AABB = _parts[part][1]
		var box := node.mesh.get_aabb()
		_check(limits.grow(0.002).encloses(box), "%s is %s, outside %s" % [part, box, limits])
		# And not much smaller: a part that forgot its size would pass otherwise.
		for axis in 3:
			_check(box.size[axis] > limits.size[axis] * 0.6 or limits.size[axis] < 0.15, "%s is only %.2f m along axis %d" % [part, box.size[axis], axis])
		_check(_shapes_in(node) == _parts[part][2], "%s collides with %d shapes, not %d" % [part, _shapes_in(node), _parts[part][2]])
		_check_mesh(node, part)
		node.free()


func _check_mesh(node: MeshInstance3D, what: String) -> void:
	_check(node.mesh.get_surface_count() <= 3, "%s has %d surfaces" % [what, node.mesh.get_surface_count()])
	for surface in node.mesh.get_surface_count():
		var arrays := node.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var bad := 0
		for i in range(0, indices.size(), 3):
			var a := vertices[indices[i]]
			var facing := (vertices[indices[i + 2]] - a).cross(vertices[indices[i + 1]] - a)
			var normal := normals[indices[i]] + normals[indices[i + 1]] + normals[indices[i + 2]]
			if not a.is_finite() or not normal.is_finite() or facing.dot(normal) < -1e-9:
				bad += 1
		_check(bad == 0, "%s has %d triangles facing the wrong way" % [what, bad])


## Orange is a way through and yellow something to hold, so no other part has them. Deep
## ribs collide and shallow ones don't.
func _check_meanings() -> void:
	for part: String in _parts:
		var kit := WornKit.new(5)
		_parts[part][0].call(kit)
		var node := kit.build()
		for tint: String in ["door", "grip"]:
			var wanted: bool = part in ["doorway", "door_frame", "door_sign"] if tint == "door" else part in ["grab_rail", "railing"]
			var found := false
			for surface in node.mesh.get_surface_count():
				for color: Color in node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]:
					found = found or Color(color, 1.0).to_html(false) == WornKit.color(tint).to_html(false)
			_check(found == wanted, "%s %s the color '%s'" % [part, "has" if found else "doesn't have", tint])
		node.free()
	var kit := WornKit.new()
	kit.rib(_wall(3, 2.5), 1.0, 2.5, Vector2(0.2, WornKit.SOLID_FROM))
	kit.hall_rib(WornKit.Hall.new(1.7, 3.0, 0.4), 0.0, Vector2(0.2, WornKit.SOLID_FROM))
	var node := kit.build()
	_check(_shapes_in(node) == 0, "shallow ribs collide")
	node.free()


## Plates cover their wall, whatever the seed, and leave its opening free.
func _check_plates() -> void:
	var opening := Rect2(0.8, 0, 1.4, 2.2)
	for seed in 12:
		var kit := WornKit.new(seed)
		kit.plates(_wall(4, 2.7), 0.6, WornKit.PLATE_MIX, opening)
		var node := kit.build()
		var limits := AABB(Vector3(0, 0, -0.011), Vector3(4, 2.7, 0.011 + WornKit.PLATE_REACH))
		_check(limits.grow(0.002).encloses(node.mesh.get_aabb()), "plates with seed %d leave their wall: %s" % [seed, node.mesh.get_aabb()])
		var inside := 0
		for surface in node.mesh.get_surface_count():
			for vertex: Vector3 in node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				if opening.grow(-0.005).has_point(Vector2(vertex.x, vertex.y)):
					inside += 1
		_check(inside == 0, "plates with seed %d have %d corners in the opening" % [seed, inside])
		node.free()


## Every side of a hall is a wall that faces its middle, and ribs reach no further into it
## than they should.
func _check_halls() -> void:
	for size in HALLS:
		var hall := WornKit.Hall.new(size.x, size.y, size.z, Vector3(3, 1, 0))
		var middle := hall.at + Vector3(0, size.y / 2.0, -1.0)
		for side in WornKit.Hall.SIDES:
			var wall := hall.wall(side, -3.0, 1.0)
			_check(is_equal_approx(wall.length, 4.0), "%s is %.2f m long" % [side, wall.length])
			var on := wall.at(wall.length / 2.0, wall.height / 2.0)
			_check(absf(on.origin.z + 1.0) < 0.001 and on.basis.z.dot(middle - on.origin) > 0.0 and is_equal_approx(on.basis.determinant(), 1.0),
				"%s of a hall %s doesn't face its middle" % [side, size])
			_check(on.basis.y.y > -0.001, "%s of a hall runs down" % side)
		var kit := WornKit.new()
		kit.hall_rib(hall, 0.0, Vector2(0.2, 0.15))
		var rib := kit.build()
		var clear := WornKit.Hall.new(size.x, size.y, size.z, hall.at).outline(0.185)
		for vertex: Vector3 in rib.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if vertex.y > hall.at.y + 0.05 and Geometry2D.is_point_in_polygon(Vector2(vertex.x - hall.at.x, vertex.y - hall.at.y), clear):
				_check(false, "a rib reaches %s, into the way through a hall %s" % [vertex, size])
				break
		rib.free()


## The same seed and calls make the same parts. The hash is compared between two starts too.
func _check_repeats() -> void:
	var hashes: Array[int] = []
	for seed: int in [14, 14, 15]:
		var kit := WornKit.new(seed)
		kit.plates(_wall(4, 2.7))
		kit.loom(Vector3.ZERO, Vector3.ONE)
		kit.deck(Rect2(0, 0, 3, 3))
		hashes.append(_hash(kit.build()))
	_check(hashes[0] == hashes[1], "two kits with the same seed differ")
	_check(hashes[0] != hashes[2], "two kits with different seeds are the same")


func _hash(node: MeshInstance3D) -> int:
	var all := []
	for surface in node.mesh.get_surface_count():
		all.append(node.mesh.surface_get_arrays(surface))
	node.free()
	return hash(all)


func _check_preview() -> void:
	var preview: Node3D = load("res://scenes/ship/worn_preview.tscn").instantiate()
	root.add_child(preview)
	await process_frame
	for piece: String in ["Passage", "Parts"]:
		var node: MeshInstance3D = preview.get_node(piece)
		_check(node.mesh.get_surface_count() == 3, "%s has %d surfaces, not one per material" % [piece, node.mesh.get_surface_count()])
		_check_mesh(node, piece)
		var triangles := 0
		var all := []
		for surface in node.mesh.get_surface_count():
			all.append(node.mesh.surface_get_arrays(surface))
			triangles += all[-1][Mesh.ARRAY_INDEX].size() / 3
		print("  %s: %d triangles, %d shapes, hash %d" % [piece, triangles, _shapes_in(node), hash(all)])
	for view: String in preview.VIEWS:
		preview.show_view(view)
		_check(preview.get_node("Camera3D").position.is_equal_approx(preview.VIEWS[view][0]), "the preview doesn't show %s" % view)
	preview.free()


func _check_palette(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_check_palette(dir.path_join(sub))
	for file in DirAccess.get_files_at(dir):
		var path := dir.path_join(file)
		if not (file.ends_with(".gd") or file.ends_with(".gdshader") or file.ends_with(".gdshaderinc")) or path == KIT:
			continue
		var text := FileAccess.get_file_as_string(path).to_lower()
		for tint: String in WornKit.COLORS:
			var hex: String = "#" + WornKit.color(tint).to_html(false)
			_check(not text.contains(hex), "%s repeats %s: use WornKit.color(\"%s\")" % [path, hex, tint])
	if dir != "res://scripts":
		return
	var kit := FileAccess.get_file_as_string(KIT)
	_check(kit.count("Color(\"#") == WornKit.COLORS.size(), "the kit has a color outside COLORS")
	_check(not FileAccess.get_file_as_string(PREVIEW).contains("Color("), "the preview has a color of its own")
	for shader in SHADERS:
		_check(FileAccess.file_exists("res://scripts/ship/" + shader), "%s is missing" % shader)
