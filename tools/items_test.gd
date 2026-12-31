extends SceneTree
## Checks what every item looks like, and the preview scene. Run by items_test.sh. It doesn't
## use class names as types, because a -s script compiles before the autoloads exist.

const SLACK := 0.03
## Parts that may stick out further than that.
const MAY_STICK_OUT: Array[String] = ["Valve", "Handle", "Port", "Horn"]
## Items whose band runs round another way than up: from its end, a ring is never in sight.
const LYING := {"GrapplingHook": Vector3.BACK, "FuelHose": Vector3.BACK}
## The part of a tool that's there to hold may be yellow, and nothing else.
const TO_HOLD := "Grip"
## How near the middle of its holder's view each may come (degrees), as the first looks did, and
## where Player's Hand is from the eyes.
const VIEW_FROM_MIDDLE := {"GrapplingHook": 24.6, "FuelHose": 27.2, "Docket": 19.8, "CodeBook": 18.2}
const HAND := Vector3(0.28, -0.32, -0.55)
## What the ink on a page must stand out by, as it did in the first looks (WCAG's contrast).
const CONTRAST := 12.8
const SIDES := 16
## How many of the band's triangles must be in sight from each side, of those that face it.
const IN_SIGHT := 0.5
const PREVIEW := "res://scenes/items/item_preview.tscn"

var _failures := 0
var _kit: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_kit = load("res://scripts/ship/worn_kit.gd")
	var scenes: Dictionary = load("res://scripts/main.gd").ITEM_SCENES
	for kind: String in scenes:
		var item := _made(scenes[kind])
		var problems := _problems(item, LYING.get(kind, Vector3.UP))
		_check(problems.is_empty(), "%s: %s" % [kind, ", ".join(problems)])
		print("  %s: %d parts" % [kind, _meshes(item).size()])
		item.free()
	_check_tanks(scenes)
	_check_cartridge(scenes["Cartridge"])
	_check_crate(scenes["Crate"])
	_check_extinguisher(scenes["FireExtinguisher"])
	_check_hook(scenes["GrapplingHook"])
	_check_pages(scenes)
	for kind: String in VIEW_FROM_MIDDLE:
		_check_own_view(kind, scenes[kind])
	_check_catches(scenes["Tank"])
	await _check_preview(scenes)
	if _failures == 0:
		print("PASS: %d items build, fit their collision shape and show their band from every side, the tanks can be told apart, the gauge follows the air, the cartridge shows whether it's fresh and how clean, the crate whether it's sealed, the fire extinguisher its charge and its horn, the hook whether its line is out, a docket and the code book stay in their pages' size with ink that stands out, what's in a hand keeps clear of the middle of the view, bad ones are caught, the preview shows them all" % scenes.size())
	quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)


func _made(scene: PackedScene) -> Node3D:
	var item: Node3D = scene.instantiate()
	root.add_child(item)
	item.set_process(false)
	item.freeze = true
	item._process(0.0)  # The hose puts its band in place here.
	return item


## Everything drawn on the item, but not what floats free of it (labels, lines).
func _meshes(item: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh and mesh.is_visible_in_tree() and not mesh.top_level:
			out.append(mesh)
	return out


func _faces(item: Node3D, mesh: MeshInstance3D) -> PackedVector3Array:
	return (item.global_transform.affine_inverse() * mesh.global_transform) * mesh.mesh.get_faces()


func _problems(item: Node3D, round_: Vector3) -> PackedStringArray:
	var out := PackedStringArray()
	var shape: CollisionShape3D = item.get_node("CollisionShape3D")
	var solid: AABB = shape.transform * shape.shape.get_debug_mesh().get_aabb()
	var drawn := AABB()
	var hiding: Array[TriangleMesh] = []
	for mesh in _meshes(item):
		var faces := _faces(item, mesh)
		if mesh.name != "Band":
			var solid_mesh := TriangleMesh.new()
			solid_mesh.create_from_faces(faces)
			hiding.append(solid_mesh)
		var furthest := 0.0
		for point in faces:
			drawn = AABB(point, Vector3.ZERO) if drawn == AABB() else drawn.expand(point)
			furthest = maxf(furthest, _outside(shape.shape, shape.transform.affine_inverse() * point))
		if furthest > SLACK + 0.0001 and not String(mesh.name) in MAY_STICK_OUT:
			out.append("%s sticks out %.1f cm" % [mesh.name, furthest * 100.0])
		if _has_tint(mesh, "door") or _has_tint(mesh, "grip") and mesh.name != TO_HOLD:
			out.append("%s has a color that means something else" % mesh.name)
	if not drawn.grow(SLACK + 0.0001).encloses(solid):
		out.append("its looks %s don't fill its shape %s" % [drawn, solid])
	var band := _faces(item, item.get_node("Band"))
	for i in SIDES:
		var way := (Vector3.BACK if round_ == Vector3.UP else Vector3.UP).rotated(round_, TAU * i / SIDES)
		var share := _in_sight(band, hiding, way)
		if share < IN_SIGHT:
			out.append("only %d%% of its band shows from %d degrees" % [roundi(share * 100.0), roundi(360.0 * i / SIDES)])
			break
	return out


## How far a point is outside a shape.
func _outside(shape: Shape3D, point: Vector3) -> float:
	if shape is CylinderShape3D:
		return Vector2(maxf(Vector2(point.x, point.z).length() - shape.radius, 0.0), maxf(absf(point.y) - shape.height / 2.0, 0.0)).length()
	return (point.abs() - (shape as BoxShape3D).size / 2.0).max(Vector3.ZERO).length()


## How much of what the band turns towards `way` nothing else hides from there, by area.
func _in_sight(band: PackedVector3Array, hiding: Array[TriangleMesh], way: Vector3) -> float:
	var all := 0.0
	var seen := 0.0
	for i in range(0, band.size(), 3):
		var across := (band[i + 2] - band[i]).cross(band[i + 1] - band[i]) / 2.0
		var area := across.dot(way)
		if area < 1e-7:
			continue
		var middle := (band[i] + band[i + 1] + band[i + 2]) / 3.0
		all += area
		var hidden := false
		for mesh in hiding:
			var hit := mesh.intersect_ray(middle + way * 2.0, -way)
			hidden = hidden or not hit.is_empty() and (hit.position as Vector3).dot(way) > middle.dot(way) + 0.0001
		if not hidden:
			seen += area
	return seen / all if all > 0.0 else 0.0


## Whether some of a WornKit mesh has this color.
func _has_tint(mesh: MeshInstance3D, tint: String) -> bool:
	if not mesh.mesh is ArrayMesh:
		return false
	var wanted: String = _kit.color(tint).to_html(false)
	for surface in mesh.mesh.get_surface_count():
		var colors: Variant = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
		if colors:
			for color: Color in colors:
				if Color(color, 1.0).to_html(false) == wanted:
					return true
	return false


func _check_tanks(scenes: Dictionary) -> void:
	var air := _made(scenes["AirTank"])
	var plain := _made(scenes["Tank"])
	for tank in [air, plain]:
		for part: String in ["Looks", "Valve", "Band"]:
			_check(tank._parts.has(tank.get_node(part)), "%s's %s isn't drawn between ticks" % [tank.name, part])
	_check(_has_tint(air.get_node("Looks"), "air"), "the air tank isn't blue")
	_check(not _has_tint(plain.get_node("Looks"), "air"), "the plain tank is blue")
	_check(plain.find_children("Needle", "", true, false).is_empty(), "the plain tank has a gauge")
	var needle: Node3D = air.get_node("Looks/Needle")
	var turns: Array[float] = []
	for level: float in [1.0, 0.5, 0.0]:
		air.air = level
		air._update_visuals()
		turns.append(needle.rotation.z)
		_check(absf(angle_difference(needle.rotation.z, _kit.dial_turn(level))) < 0.001, "the needle isn't at %d%%" % roundi(level * 100))
	_check(turns[0] != turns[1] and turns[1] != turns[2], "the needle doesn't move")
	air.free()
	plain.free()


## Its filter shines when it's fresh and only then, a spent one has a clean row for each good
## stroke, and a customer's has pale caps. It fits its shape and shows its band in all of them.
func _check_cartridge(scene: PackedScene) -> void:
	var item := _made(scene)
	for part: String in ["Looks", "Handle", "Filter", "Band"]:
		_check(item._parts.has(item.get_node(part)), "the cartridge's %s isn't drawn between ticks" % part)
	var filter: MeshInstance3D = item.get_node("Filter")
	_check(_has_tint(filter, "working") and not _has_tint(filter, "soot"), "a fresh cartridge doesn't shine")
	var seen := [filter.mesh]
	for rinsed in item.RINSES:
		item.spent = true
		item.rinsed = rinsed
		item._update_visuals()
		_check(not _has_tint(filter, "working"), "a cartridge rinsed %d times shines" % rinsed)
		_check(_has_tint(filter, "filter") == (rinsed > 0) and _has_tint(filter, "soot"), "a cartridge rinsed %d times has the wrong rows" % rinsed)
		_check(not filter.mesh in seen, "a cartridge rinsed %d times looks like another" % rinsed)
		seen.append(filter.mesh)
		var problems := _problems(item, Vector3.UP)
		_check(problems.is_empty(), "a cartridge rinsed %d times: %s" % [rinsed, ", ".join(problems)])
	var looks: MeshInstance3D = item.get_node("Looks")
	for customers: bool in [true, false]:
		item.customers = customers
		item._update_visuals()
		_check(_has_tint(looks, "letters") == customers and _has_tint(looks, "bone") != customers, "whose cartridge it is doesn't show")
		var problems := _problems(item, Vector3.UP)
		_check(problems.is_empty(), "a cartridge, a customer's %s: %s" % [customers, ", ".join(problems)])
	item.free()


## Sealed and open it fits its shape and shows its band, and an open one has nothing where the
## cartridge lies: neither its lid nor its band may fill it.
func _check_crate(scene: PackedScene) -> void:
	var item := _made(scene)
	for sealed: bool in [true, false]:
		item.sealed = sealed
		item._show_lid()
		_check(item.get_node("LidClosed").visible == sealed and item.get_node("LidOpen").visible != sealed, "the lid is wrong with sealed %s" % sealed)
		var problems := _problems(item, Vector3.UP)
		_check(problems.is_empty(), "a crate with sealed %s: %s" % [sealed, ", ".join(problems)])
	var highest := -INF
	for mesh in _meshes(item):
		var solid := TriangleMesh.new()
		solid.create_from_faces(_faces(item, mesh))
		for x: float in [-0.2, 0.0, 0.2]:
			var hit := solid.intersect_ray(Vector3(x, 1.0, 0.03), Vector3.DOWN)
			if not hit.is_empty():
				highest = maxf(highest, hit.position.y)
	_check(absf(highest - (item.WALL - item.SIZE.y / 2.0)) < 0.002, "an open crate is filled up to %.3f" % highest)
	item.free()


## Red and not the blue of a tank to breathe from, with a gauge that follows its charge, and a
## horn at its side that points ahead in a hand and only there. It fits its shape both ways.
func _check_extinguisher(scene: PackedScene) -> void:
	var item := _made(scene)
	for part: String in ["Looks", "Valve", "Horn", "Band"]:
		_check(item._parts.has(item.get_node(part)), "the extinguisher's %s isn't drawn between ticks" % part)
	_check(_has_tint(item.get_node("Looks"), "warning") and not _has_tint(item.get_node("Looks"), "air"), "the extinguisher isn't red")
	var needle: Node3D = item.get_node("Looks/Needle")
	for level: float in [1.0, 0.5, 0.0]:
		item.charge = level
		item._update_visuals()
		_check(absf(angle_difference(needle.rotation.z, _kit.dial_turn(level))) < 0.001, "its needle isn't at %d%%" % roundi(level * 100))
	var horn: MeshInstance3D = item.get_node("Horn")
	for state: int in [1, 0, 2]:  # Held, loose and secured.
		item.net_state = state
		item._update_visuals()
		var ahead := -horn.mesh.get_aabb().position.z
		_check(ahead > 0.25 if state == 1 else ahead < 0.05, "in state %d the horn reaches %.2f ahead" % [state, ahead])
		var problems := _problems(item, Vector3.UP)
		_check(problems.is_empty(), "an extinguisher in state %d: %s" % [state, ", ".join(problems)])
		_check(not item.get_node("Cloud").emitting, "it sprays by itself")
	item.free()


## Its claw is on the muzzle until the line is attached, then only at the anchor, and back again.
func _check_hook(scene: PackedScene) -> void:
	var item := _made(scene)
	var claw: MeshInstance3D = item.get_node("Claw")
	for part: String in ["Looks", "Claw", "Band"]:
		_check(item._parts.has(item.get_node(part)), "the hook's %s isn't drawn between ticks" % part)
	item.line_anchor = Vector3(1, 2, -6)
	for attached: bool in [false, true, false]:
		item.net_state = 1
		item.line_attached = attached
		item._process(0.0)
		_check(claw.visible != attached, "the claw is on the muzzle with the line attached %s" % attached)
		_check(item.get_node("AnchorMark").visible == attached and item.get_node("Line").visible == attached, "the line or its claw is wrong with the line attached %s" % attached)
	item.line_attached = true
	item._process(0.0)
	var line: Node3D = item.get_node("Line")
	var ends: Array = [line.global_transform * Vector3(0, 0, 0.5), line.global_transform * Vector3(0, 0, -0.5)]
	_check(ends[0].distance_to(item.global_transform * Vector3(0, 0.02, -0.212)) < 0.001, "the line doesn't start at the muzzle")
	_check(absf(ends[1].distance_to(item.line_anchor) - 0.1) < 0.001, "the line doesn't end in the claw")
	item.net_state = 0  # Let go of: the line can't be out.
	item._process(0.0)
	_check(claw.visible and not item.get_node("AnchorMark").visible and not line.visible, "a loose hook has its line out")
	item.free()


## A clipped docket and the book on its hook hide no more than their pages, and the ink on
## those can be read as well as on the first ones.
func _check_pages(scenes: Dictionary) -> void:
	for kind: String in ["Docket", "CodeBook"]:
		var item := _made(scenes[kind])
		var page := Rect2(-item.SIZE.x / 2.0, item.ABOVE - item.SIZE.y, item.SIZE.x, item.SIZE.y).grow(0.0005)
		for point in _faces(item, item.get_node("Looks")):
			if not page.has_point(Vector2(point.x, point.y)):
				_check(false, "the %s sticks out of its page at %s" % [kind, point])
				break
		var sheet: Color = _kit.color("sheet")
		var ink: Color = _kit.color("ink")
		var contrast := (_light(sheet) + 0.05) / (_light(ink) + 0.05)
		_check(_has_tint(item.get_node("Looks"), "sheet") and contrast >= CONTRAST, "the %s's ink stands out by %.1f" % [kind, contrast])
		item.free()


func _light(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func _check_own_view(kind: String, scene: PackedScene) -> void:
	var item := _made(scene)
	var nearest := 180.0
	for mesh in _meshes(item):
		for point in _faces(item, mesh):
			nearest = minf(nearest, rad_to_deg((HAND + point).angle_to(Vector3.FORWARD)))
	print("  %s: %.1f degrees from the middle of its holder's view" % [kind, nearest])
	_check(nearest >= VIEW_FROM_MIDDLE[kind] - 0.05, "the %s comes within %.1f degrees of the middle of its holder's view" % [kind, nearest])
	item.free()


## A good tank has no problems (above), and spoiling it gives the one expected.
func _check_catches(scene: PackedScene) -> void:
	var spoil := {
		"sticks out": func(item: Node3D) -> void: item.add_child(_ball(0.02, Vector3(0.18, 0, 0))),
		"don't fill": func(item: Node3D) -> void: item.get_node("Looks").scale = Vector3.ONE * 0.5,
		"of its band shows": func(item: Node3D) -> void: item.get_node("Band").scale = Vector3(0.9, 1, 0.9),
		"means something": func(item: Node3D) -> void:
			var kit: RefCounted = _kit.new(1)
			kit.block("grip", Vector3.ONE * 0.05, Transform3D.IDENTITY)
			item.add_child(kit.build("Bad")),
	}
	for wanted: String in spoil:
		var item := _made(scene)
		spoil[wanted].call(item)
		var found := _problems(item, Vector3.UP)
		_check(found.size() == 1 and found[0].contains(wanted), "a tank whose looks should fail with '%s' gives: %s" % [wanted, ", ".join(found)])
		item.free()


func _ball(radius: float, at: Vector3) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = "Bad"
	out.mesh = SphereMesh.new()
	out.mesh.radius = radius
	out.mesh.height = radius * 2.0
	out.position = at
	return out


func _check_preview(scenes: Dictionary) -> void:
	var preview: Node3D = load(PREVIEW).instantiate()
	root.add_child(preview)
	var expected: Array[String] = []
	for kind: String in scenes:
		expected.append(kind)
		for variant: String in preview.VARIANTS.get(kind, {}):
			expected.append("%s-%s" % [kind, variant])
	_check(preview.VIEWS.keys() == expected, "the preview doesn't have every item")
	for kind: String in preview.VIEWS:
		preview.show_view(kind)
		await process_frame
		var states: Array = preview.shown.keys()
		var wearable: bool = preview.shown.values()[0].wearable
		_check(states.size() == (4 if wearable else 3), "the preview shows %s in %d states" % [kind, states.size()])
		for state: int in states:
			_check(preview.shown[state].net_state == state and preview.shown[state].is_visible_in_tree(), "the preview doesn't show %s in state %d" % [kind, state])
	preview.free()
