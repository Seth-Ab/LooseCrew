class_name ShipKit
extends RefCounted
## The kit of parts every room of the Jerry-Rig is dressed with: ribs, panels,
## light strips, doorways, signs, empty mounts and so on. docs/SHIP.md is the
## design, and scenes/ship/kit_preview.tscn shows every piece.
##
## Make a kit, add pieces to it, then add what build() returns to the room:
##
##     var kit := ShipKit.new()
##     var fore := ShipKit.wall(ROOM, "fore")
##     kit.bays(fore, "dp.xb", "teal", [fore.span(-1.0, 1.0)])
##     kit.strips(fore)
##     add_child(kit.build())
##
## Everything goes into one mesh with a surface per material (matte, gloss,
## glow and the light strips' lamp), colored per vertex. Lettering and empty mounts are separate nodes.
##
## Only furniture collides (shelf(), crate(), solid() and round_solid()). Panels, ribs, strips,
## tiles, cornices, doorways, signs and mounts are only looks, so dressing a room
## never changes where players can walk, drift or grip.
##
## Lengths are meters and positions are the ship's: bow -Z, port -X. Flat pieces
## (panels, signs, mounts) lie in their transform's XY plane and face its +Z.

## The ship's colors, and the only place they're written down.
const COLORS := {
	"floor": Color("#5c616b"), "tile": Color("#686e79"), "wall": Color("#9ea3ad"),
	"panel": Color("#b3b8c1"), "frame": Color("#7d838f"), "dark": Color("#3a3e47"),
	"ink": Color("#25282f"), "pale": Color("#f2efe8"), "steel": Color("#8d929c"),
	"tape": Color("#cfd3d9"), "lamp": Color("#fff3df"),
	"coffee": Color("#4b3a33"),  # Room items: what's in the pilot mug.
	"window": Color("#ffe3b0"), "glass": Color("#6f8790"), "beacon": Color("#ff8a6b"),  # Seen from outside.
	"hull": Color("#a9adb5"), "hull2": Color("#979ca6"), "hull3": Color("#b9bcc1"),  # The first hull, for its model.
	# The hull's paint, by zone. Trim is bolted on: frames, cowls, bands and brackets.
	"hull_main": Color("#6c7d88"), "hull_top": Color("#55646e"), "hull_dark": Color("#2b3238"),
	"hull_trim": Color("#2b3238"), "hull_accent": Color("#cfd0c8"),
	"hull_name": Color("#e4e3da"), "hull_bare": Color("#5d5b59"),  # The lettering, and metal where paint has chipped off.
	# These carry meaning. Never use them as decoration.
	"door": Color("#d98c33"),  # A way through: doorways, the hatch.
	"grip": Color("#f2b81a"),  # Something to hold: rails, ladders, handles.
	"air": Color("#5999d9"),  # Air tanks and air pipes.
	"cart": Color("#4dbf8c"),  # Recycler parts and "working" lamps.
	"fuel": Color("#e0569b"),  # Gas, in the tank and in live hoses.
	"lilac": Color("#b9a2ff"),  # The gravity core and its coils.
	# Donor colors, one per room, for the ship its panels came from.
	"teal": Color("#3f8f8c"), "bone": Color("#ddd5c2"), "olive": Color("#7b8055"),
	"navy": Color("#40598c"), "plum": Color("#7d5f8c"), "tug": Color("#687a97"),
	"brass": Color("#b08a4a"),
	"brick": Color("#a5533f"),  # Room items (docs/ROOM_ITEMS.md).
	"slate": Color("#56657d"),  # Room items. The engine room's panels are "tug".
	# The engines: see scripts/ship/engine_bay.gd and gas_tank.gd.
	"alloy": Color("#dfe3e8"), "hose": Color("#8b4a69"), "fuel_top": Color("#ffb3d6"),
	"unlit": Color("#5b616c"), "cold": Color("#2b3340"),
	"burn_scrap": Color("#ffdcae"), "burn_standard": Color("#8fd0ff"),
	"alarm": Color("#c23c34"),  # A gauge at zero.
	"burn_efficient": Color("#bdf3ff"), "burn_heavy": Color("#9db4ff"),
}

const MATTE := preload("res://assets/materials/ship/matte.tres")
const GLOSS := preload("res://assets/materials/ship/gloss.tres")
const GLOW := preload("res://assets/materials/ship/glow.tres")
const GLASS := preload("res://assets/materials/ship/glass.tres")  # See-through, and it catches the light.
const LAMP := preload("res://assets/materials/ship/lamp.tres")  # Light strips. ship_lighting.gd dims it.

const PANEL_DEPTH := 0.035
const RIB_WIDTH := 0.13
const RIB_DEPTH := 0.075
## The 45 degree slope between wall and ceiling takes this much off each.
const CORNICE := 0.45
const STRIP_LENGTH := 1.25
const DOOR_HEIGHT := 2.4
## From a doorway's edge to the middle of the rib beside it.
const DOOR_RIB := 0.225
## Ribs are never further apart than this.
const BAY_MAX := 2.5
const TILE := 1.3
const CEILING_PANEL := 2.0

## Half the hall's width at the walls and the floor, and the arch of a hall rib
## (starboard half, outside then inside, from the floor up).
const HALL_WALL := 1.35
const _RIB_OUTSIDE: Array[Vector2] = [Vector2(0.93, 0), Vector2(1.377, 0.429),
	Vector2(1.377, 2.571), Vector2(0.918, 3.03)]
const _RIB_INSIDE: Array[Vector2] = [Vector2(0.846, 2.918), Vector2(1.269, 2.492),
	Vector2(1.269, 0.508), Vector2(0.76, 0)]


## One wall of a box room, seen from inside: X runs along it, Y is up and Z
## points into the room.
class Wall:
	var frame: Transform3D
	var length: float
	var height: float

	## A place on the wall, optionally turned.
	func at(x: float, y: float, z := 0.0, turn := Vector3.ZERO) -> Transform3D:
		return frame * ShipKit.at(x, y, z, turn)

	## Turns a doorway's two edges, in ship coordinates along the wall, into its
	## span on this wall.
	func span(from: float, to: float) -> Vector2:
		var a := _along(from)
		var b := _along(to)
		return Vector2(minf(a, b), maxf(a, b))

	func _along(ship: float) -> float:
		var axis := frame.basis.x
		return (ship - frame.origin.dot(axis.abs())) * (axis.x + axis.z)


## A marked place for a part the crew doesn't own yet. fit() swaps it for the
## part: its own `part` if upgrade() gave it one, or else somebody else's node.
class Mount extends Node3D:
	## Which of ShipUpgrades' ids goes here, if any, and its model.
	var upgrade := ""
	var part: Node3D

	func fit(fitted := true) -> void:
		visible = not fitted
		if part:
			part.visible = fitted
			for shape: CollisionShape3D in part.find_children("*", "CollisionShape3D", true, false):
				shape.disabled = not fitted


var _builder := CrewMesh.Builder.new()
var _nodes: Array[Node3D] = []
var _body: StaticBody3D


## Everything added so far, as one node.
func build(name := "Dressing") -> Node3D:
	var out := _builder.instance()
	out.name = name
	for node in _nodes:
		out.add_child(node)
	if _body:
		out.add_child(_body)
	return out


static func color(name: String) -> Color:
	return COLORS[name]


static func at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


## A wall of the box `room`: "fore", "aft", "port" or "starboard".
static func wall(room: AABB, side: String) -> Wall:
	var out := Wall.new()
	var a := room.position
	var b := Vector3(room.end.x, a.y, room.end.z)
	var along := Vector3.RIGHT
	match side:
		"fore":
			out.frame.origin = a
		"aft":
			out.frame.origin = b
			along = Vector3.LEFT
		"port":
			out.frame.origin = Vector3(a.x, a.y, b.z)
			along = Vector3.FORWARD
		"starboard":
			out.frame.origin = Vector3(b.x, a.y, a.z)
			along = Vector3.BACK
		_:
			push_error("no wall called '%s'" % side)
	out.frame.basis = Basis(along, Vector3.UP, along.cross(Vector3.UP))
	out.length = room.size.x if side in ["fore", "aft"] else room.size.z
	out.height = room.size.y
	return out


# --- Basic shapes --------------------------------------------------------------

## A box with rounded edges, centered.
func block(tint: String, size: Vector3, place: Transform3D, radius := 0.045, material: Material = MATTE) -> void:
	_add(tint, CrewMesh.cached("ship block %s %s" % [size, radius], _make_block.bind(size, radius)), place, material)


## A raised panel standing on its transform's XY plane, open at the back.
func panel(tint: String, size: Vector2, place: Transform3D, depth := PANEL_DEPTH, radius := 0.06) -> void:
	_add(tint, CrewMesh.cached("ship panel %s %s %s" % [size, depth, radius],
		_make_panel.bind(size, depth, radius)), place)


## An eight-sided plate standing on its transform's XY plane, open at the back,
## with a flat side on top. `radius` is to its corners. With a `hole`, also to the
## corners, it's a ring.
func octagon(tint: String, radius: float, depth: float, place: Transform3D, hole := 0.0, bevel := 0.014) -> void:
	_add(tint, CrewMesh.cached("ship octagon %s %s %s %s" % [radius, depth, hole, bevel],
		_make_octagon.bind(radius, depth, hole, bevel)), place)


## A plate of any `outline`, centered on its transform's XY plane.
func cutout(tint: String, outline: PackedVector2Array, depth: float, place: Transform3D, material: Material = MATTE) -> void:
	_add(tint, CrewMesh.cached("ship cutout %s %s" % [outline, depth], _make_prism.bind(outline, depth, depth * 0.3)), place, material)


## Eight flat sides along its transform's Z, centered and closed at both ends, with
## corners on X and Y. `radius` is to the corners, and `front` is the +Z end's if
## it tapers.
func drum(tint: String, radius: float, length: float, place: Transform3D, front := -1.0) -> void:
	var end := front if front >= 0.0 else radius
	_add(tint, CrewMesh.cached("ship drum %s %s %s" % [radius, length, end], func() -> Array:
		var rings: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
		for i in 8:
			rings[0].append(Vector2.from_angle(i * TAU / 8.0) * radius)
			rings[1].append(Vector2.from_angle(i * TAU / 8.0) * end)
		return _loft(rings, PackedFloat32Array([-length / 2.0, length / 2.0]), true)), place)


## Stands along Y, like capsule().
func cylinder(tint: String, radius: float, height: float, place: Transform3D, top := -1.0,
		material: Material = GLOSS, sides := 18) -> void:
	_add(tint, CrewMesh.cylinder(top if top >= 0.0 else radius, radius, height, sides), place, material)


func ball(tint: String, radius: float, place: Transform3D, material: Material = GLOSS) -> void:
	_add(tint, CrewMesh.ball(12, 8), place.scaled_local(Vector3.ONE * radius), material)


## A closed outline turned round Y. Its points are (distance from Y, height),
## counterclockwise.
func lathe(tint: String, outline: PackedVector2Array, place: Transform3D, material: Material = GLOSS) -> void:
	_add(tint, CrewMesh.cached("ship lathe %s" % outline, _make_lathe.bind(outline)), place, material)


## `length` is the straight part, between the round ends.
func capsule(tint: String, radius: float, length: float, place: Transform3D, material: Material = GLOSS) -> void:
	_add(tint, CrewMesh.capsule(radius, length, 18), place, material)


## A ring lying flat, around Y.
func torus(tint: String, radius: float, thickness: float, place: Transform3D, material: Material = GLOSS) -> void:
	_add(tint, CrewMesh.torus(radius, thickness), place, material)


## A pipe or cable along a smooth curve through `points`.
func tube(tint: String, radius: float, points: PackedVector3Array, place := Transform3D.IDENTITY,
		material: Material = GLOSS) -> void:
	_add(tint, CrewMesh.tube(points, radius, false, maxi(8, points.size() * 5), 7), place, material)


## Any other shape: its vertices, normals and indices, as the Geometry section makes them.
func shape(tint: String, arrays: Array, place := Transform3D.IDENTITY, material: Material = MATTE) -> void:
	_add(tint, arrays, place, material)


## Anything else that goes with the dressing, such as lettering().
func add_node(node: Node3D) -> void:
	_nodes.append(node)


## An invisible box that players and items bump into.
func solid(size: Vector3, place: Transform3D) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_collide(box, place)


## solid(), but a cylinder standing along Y.
func round_solid(radius: float, height: float, place: Transform3D) -> void:
	var cylinder_shape := CylinderShape3D.new()
	cylinder_shape.radius = radius
	cylinder_shape.height = height
	_collide(cylinder_shape, place)


## solid(), but any shape without dents, given by its corners.
func hull_solid(corners: PackedVector3Array) -> void:
	var convex := ConvexPolygonShape3D.new()
	convex.points = corners
	_collide(convex, Transform3D.IDENTITY)


func _collide(with: Shape3D, place: Transform3D) -> void:
	if _body == null:
		_body = StaticBody3D.new()
		_body.name = "Solids"
		_body.collision_layer = 1
		_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = with
	shape.transform = place
	_body.add_child(shape)


# --- Walls ---------------------------------------------------------------------

## An upright strip on a wall, from its foot up to `height`.
func rib(on: Wall, x: float, height: float, base := 0.0) -> void:
	panel("frame", Vector2(RIB_WIDTH, height), on.at(x, base + height / 2.0), RIB_DEPTH, 0.02)


## Dresses a wall in equal bays with a rib between each, one letter per bay:
## p plain, d donor color below, D donor color above and below, x open, b
## patched, . left clear. Bays make way for `doors` (see Wall.span). A tall wall
## takes two rows, each with its own `base` and `height`; a row that doesn't
## reach a cornice passes `cornice` false.
func bays(on: Wall, spec: String, donor: String, doors: Array[Vector2] = [], base := 0.0,
		height := -1.0, cornice := true) -> void:
	var count := spec.length()
	var width := on.length / count
	if width > BAY_MAX:
		push_error("%d bays leave ribs %.1f m apart" % [count, width])
	var top := (height if height > 0.0 else on.height) - (CORNICE if cornice else 0.08)
	for i in count + 1:
		var x := clampf(i * width, 0.07, on.length - 0.07)
		if not doors.any(func(d: Vector2) -> bool: return x > d.x - 0.14 and x < d.y + 0.14):
			rib(on, x, top - 0.02, base)
	for door in doors:
		for x: float in [door.x - DOOR_RIB, door.y + DOOR_RIB]:
			# One each side of a doorway, unless a bay's own rib is close enough.
			var nearest := clampf(roundf(x / width) * width, 0.07, on.length - 0.07)
			var hidden := nearest > door.x - 0.14 and nearest < door.y + 0.14
			if x > 0.1 and x < on.length - 0.1 and (hidden or absf(nearest - x) > 0.3):
				rib(on, x, top - 0.02, base)
	var low := minf(1.0, top * 0.42)
	var tall := top - low - 0.2
	for i in count:
		var from := i * width + 0.12
		var to := (i + 1) * width - 0.12
		for door in doors:
			if door.x < to and door.y > from:
				# Keep the wider side of the doorway, clear of its rib.
				if door.x - from > to - door.y:
					to = door.x - DOOR_RIB - 0.12
				else:
					from = door.y + DOOR_RIB + 0.12
		if spec[i] == "." or to - from < 0.25:
			continue
		var x := (from + to) / 2.0
		_bay(on, spec[i], donor, i, x, to - from,
			Vector2(base + 0.08 + (low - 0.08) / 2.0, low - 0.08), Vector2(base + low + 0.1 + tall / 2.0, tall))


## `low` and `tall` are each panel's middle and height.
func _bay(on: Wall, kind: String, donor: String, index: int, x: float, width: float, low: Vector2, tall: Vector2) -> void:
	panel(donor if kind in "dD" else "panel", Vector2(width, low.y), on.at(x, low.x))
	if kind == "x":
		open_bay(on.at(x, tall.x), Vector2(width, tall.y), index)
	else:
		panel(donor if kind == "D" else "panel", Vector2(width, tall.y), on.at(x, tall.x))
	if kind == "b":
		patch(donor, Vector2(width * 0.72, tall.y * 0.5), on.at(x + 0.04, tall.x - 0.1, 0.02), index % 2 == 0)


## A bay whose tall panel is missing, showing pipes, a box and a green lamp.
## `variant` changes which pipes.
func open_bay(place: Transform3D, size: Vector2, variant := 0) -> void:
	panel("dark", size, place, 0.012)
	var pipes: Array[String] = ["brass", "steel", "air", "tape", "plum"]
	for i in 4:
		if (i + variant) % 4 == 3:
			continue
		var x := (i - 1.5) * size.x * 0.2
		var bend := x + (0.09 if i % 2 else -0.05)
		tube(pipes[(i + variant) % 5], 0.022 + 0.011 * ((i + variant) % 3), [Vector3(x, -size.y / 2.0, 0.03),
			Vector3(x, -size.y * 0.2, 0.04), Vector3(bend, size.y * 0.1, 0.05), Vector3(bend, size.y / 2.0, 0.03)], place)
	block("ink", Vector3(size.x * 0.42, 0.22, 0.09), place * at(size.x * 0.08, -size.y * 0.22, 0.05), 0.02)
	_add("cart", CrewMesh.ball(10, 6), place * at(size.x * 0.2, -size.y * 0.22, 0.1).scaled_local(Vector3.ONE * 0.018), GLOW)
	panel("tape", Vector2(size.x * 0.7, 0.07), place * at(-0.03, size.y * 0.2, 0.055, Vector3(0, 0, 0.12)), 0.02, 0.005)


## A plate bolted over a hole, never quite straight.
func patch(tint: String, size: Vector2, place: Transform3D, lean_left := false) -> void:
	var leaning := place * at(0, 0, 0, Vector3(0, 0, deg_to_rad(-3.5 if lean_left else 3.5)))
	panel(tint, size, leaning, 0.05, 0.03)
	_bolts(leaning * at(0, 0, 0.055), size, 0.07)


func _bolts(place: Transform3D, size: Vector2, inset: float) -> void:
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			cylinder("steel", 0.022, 0.02, place * at(x * (size.x / 2.0 - inset), y * (size.y / 2.0 - inset), 0,
				Vector3(PI / 2.0, 0, 0)))


## The slope along the top of a wall. An end that meets another cornice is cut
## to a miter; leave it square, with a cap, where the room opens out.
func cornice(on: Wall, miter_start := true, miter_end := true) -> void:
	var bottom := on.height - CORNICE
	_quad("wall", [on.frame * Vector3(0, bottom, 0.002), on.frame * Vector3(on.length, bottom, 0.002),
		on.frame * Vector3(on.length - (CORNICE if miter_end else 0.0), on.height, CORNICE),
		on.frame * Vector3(CORNICE if miter_start else 0.0, on.height, CORNICE)])
	for end: float in [0.0, on.length]:
		if miter_start if end == 0.0 else miter_end:
			continue
		var out := on.frame.basis.x * (-1.0 if end == 0.0 else 1.0)
		_add("wall", [PackedVector3Array([on.frame * Vector3(end, bottom, 0), on.frame * Vector3(end, on.height, 0),
			on.frame * Vector3(end, on.height, CORNICE)]), PackedVector3Array([out, out, out]),
			PackedInt32Array([0, 1, 2] if end == 0.0 else [0, 2, 1])], Transform3D.IDENTITY)


## A row of light strips on a wall's cornice, about one every 2 m. `dead` lists
## the ones that are out: at most one per room.
func strips(on: Wall, dead: Array[int] = []) -> void:
	var count := maxi(1, roundi(on.length / 2.0))
	var width := on.length / count
	for i in count:
		strip(on.at((i + 0.5) * width, on.height - CORNICE / 2.0, CORNICE / 2.0 + 0.012, Vector3(PI / 4.0, 0, 0)),
			minf(STRIP_LENGTH, width - 0.35), i not in dead)


## One light strip, running along X and shining along +Z.
func strip(place: Transform3D, length := STRIP_LENGTH, lit := true) -> void:
	length = minf(length, STRIP_LENGTH)
	block("frame", Vector3(length, 0.19, 0.03), place, 0.01)
	if lit:
		block("lamp", Vector3(length - 0.08, 0.12, 0.045), place, 0.01, LAMP)
	else:
		block("dark", Vector3(length - 0.08, 0.12, 0.045), place, 0.01)


# --- Floors and ceilings ---------------------------------------------------------

## Tiles over the floor of `room`. `skip` is called with each tile's Rect2 (x and
## z) and returns true to leave it out, for a hatch or a machine.
func tiles(room: AABB, skip := Callable()) -> void:
	var count := Vector2i(maxi(1, roundi(room.size.x / TILE)), maxi(1, roundi(room.size.z / TILE)))
	_grid(Rect2(room.position.x, room.position.z, room.size.x, room.size.z), count, skip,
		func(cell: Rect2, i: int, j: int) -> void:
			panel("frame" if (i * 7 + j * 5) % 11 == 3 else "tile", cell.size - Vector2.ONE * 0.03,
				at(cell.get_center().x, room.position.y, cell.get_center().y, Vector3(-PI / 2.0, 0, 0)), 0.012, 0.05))


## Panels over the ceiling of `room`, inside its cornices. A few are the donor
## color. `skip` works as in tiles().
func ceiling(room: AABB, donor: String, skip := Callable()) -> void:
	var area := Rect2(room.position.x, room.position.z, room.size.x, room.size.z).grow(-0.55)
	var count := Vector2i(maxi(1, roundi(area.size.x / CEILING_PANEL)), maxi(1, roundi(area.size.y / CEILING_PANEL)))
	_grid(area, count, skip, func(cell: Rect2, i: int, j: int) -> void:
		panel(donor if (i * 3 + j) % 7 == 2 else "panel", cell.size - Vector2.ONE * 0.16,
			at(cell.get_center().x, room.end.y, cell.get_center().y, Vector3(PI / 2.0, 0, 0)), 0.04, 0.1))


func _grid(area: Rect2, count: Vector2i, skip: Callable, place: Callable) -> void:
	var size := area.size / Vector2(count)
	for i in count.x:
		for j in count.y:
			var cell := Rect2(area.position + Vector2(i, j) * size, size)
			if not skip.is_valid() or not skip.call(cell):
				place.call(cell, i, j)


# --- Halls -----------------------------------------------------------------------

## The arch that frames a hall, across X at `z`. It's open at the bottom, so
## there's nothing to trip on.
func hall_rib(z: float, floor_y := 0.0) -> void:
	_add("frame", CrewMesh.cached("ship hall rib", func() -> Array:
		var outline := PackedVector2Array(_RIB_OUTSIDE)
		var port: Array[Vector2] = []
		for p: Vector2 in _RIB_OUTSIDE:
			port.push_front(Vector2(-p.x, p.y))
		outline.append_array(port)
		for i in range(_RIB_INSIDE.size() - 1, -1, -1):
			outline.append(Vector2(-_RIB_INSIDE[i].x, _RIB_INSIDE[i].y))
		outline.append_array(_RIB_INSIDE)
		return _make_prism(outline, RIB_WIDTH, 0.014)), at(0, floor_y, z))


## One side of a hall, -1 for port and 1 for starboard, dressed between the ribs
## at `ribs` (their z, in order). `spec` has one letter per bay as in bays(). Use
## "." where there's a doorway: it leaves out the light strip too.
func hall_bays(side: int, ribs: Array[float], spec: String, donor: String, floor_y := 0.0) -> void:
	for i in ribs.size() - 1:
		if spec[i] == ".":
			continue
		var on := Wall.new()
		on.length = ribs[i + 1] - ribs[i] - 0.24
		on.height = 3.0
		var z := (ribs[i] + ribs[i + 1]) / 2.0
		on.frame = Transform3D(Basis(Vector3(0, 0, side), Vector3.UP, Vector3(-side, 0, 0)),
			Vector3(side * (HALL_WALL - 0.002), floor_y, z))
		_bay(on, spec[i], donor, i, 0.0, on.length - 0.08, Vector2(0.98, 0.78), Vector2(1.95, 0.9))
		strip(at(side * 1.115, floor_y + 2.765, z) * Transform3D(on.frame.basis * Basis.from_euler(
			Vector3(PI / 4.0, 0, 0)), Vector3.ZERO), on.length - 0.1)


# --- Doorways, signs and mounts ----------------------------------------------------

## The frame that lines a way through, and nothing else. It stands on its
## transform's origin, `width` wide and `depth` deep along Z (the whole wall).
func doorway(place: Transform3D, width: float, depth: float) -> void:
	_add("door", CrewMesh.cached("ship doorway %s %s" % [width, depth], func() -> Array:
		var w := width / 2.0
		var h := DOOR_HEIGHT
		return _make_prism([Vector2(-w - 0.15, 0), Vector2(-w - 0.15, h - 0.12), Vector2(-w + 0.15, h + 0.16),
			Vector2(w - 0.15, h + 0.16), Vector2(w + 0.15, h - 0.12), Vector2(w + 0.15, 0), Vector2(w, 0),
			Vector2(w, h - 0.24), Vector2(w - 0.24, h), Vector2(-w + 0.24, h), Vector2(-w, h - 0.24),
			Vector2(-w, 0)], depth, 0.015)), place)


## A pale plate with dark lettering, centered on its transform.
func sign_plate(text: String, place: Transform3D, size := Vector2(1.3, 0.24)) -> void:
	panel("pale", size, place, 0.015, 0.03)
	_nodes.append(lettering(text, place * at(0, 0, 0.018), Vector2(size.x * 0.9, size.y * 0.62)))


## Text that fits in `size`.
static func lettering(text: String, place: Transform3D, size: Vector2, tint := "ink", weight := 900) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Haul.SIGN if weight >= 700 else Haul.TEXT
	label.font_size = 64
	label.outline_size = 0
	label.modulate = color(tint)
	label.shaded = true
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	var wide := label.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size).x
	label.pixel_size = minf(size.y / label.font_size, size.x / wide)
	label.transform = place
	return label


## Lettering that's part of the mesh, stretched to fill `size` and centered. For
## big letters: small ones belong in lettering().
func big_letters(tint: String, text: String, font: Font, size: Vector2, place: Transform3D) -> void:
	var mesh := TextMesh.new()
	mesh.text = text
	mesh.font = font
	mesh.font_size = 64
	mesh.depth = 0.01
	var box := mesh.get_aabb()
	var arrays := mesh.get_mesh_arrays()
	var fit := Vector3(size.x / box.size.x, size.y / box.size.y, 1.0)
	_add(tint, [arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_INDEX]],
		place * Transform3D(Basis.from_scale(fit), -box.get_center() * fit))


## An empty mount for the part called `text`. Keep the returned node, and call
## its fit() when the part goes in.
func mount(text: String, size: Vector2, place: Transform3D) -> Mount:
	var kit := ShipKit.new()
	kit.panel("dark", size, Transform3D.IDENTITY, 0.03, 0.04)
	# Smaller corners and no bolts on a small one, so its name stays clear.
	var small := minf(1.0, minf(size.x, size.y) / 0.6)
	var mark := 0.16 * small
	var line := 0.035 * small
	var edge := 0.05 * small
	var far := edge + (mark - line) / 2.0
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.panel("pale", Vector2(mark, line), at(x * (size.x / 2.0 - far), y * (size.y / 2.0 - edge), 0.03), 0.012, 0.004)
			kit.panel("pale", Vector2(line, mark), at(x * (size.x / 2.0 - edge), y * (size.y / 2.0 - far), 0.03), 0.012, 0.004)
	if small == 1.0:
		kit._bolts(at(0, 0, 0.035), size, 0.17)
	var out := Mount.new()
	out.name = "Mount" + text.to_pascal_case()
	out.transform = place
	out.add_child(kit.build("Plate"))
	out.add_child(lettering(text, at(0, 0, 0.034), Vector2(minf(size.x * 0.7, 1.0), 0.11), "pale", 500))
	_nodes.append(out)
	return out


## Gives a mount the model of an upgrade, by its id in ShipUpgrades, which shows one
## or the other. `part` is another kit's build(), in the same coordinates as this
## one. It only collides while it's fitted.
func upgrade(id: String, on: Mount, part: Node3D) -> void:
	part.name = "Upgrade" + id.to_pascal_case()
	on.upgrade = id
	on.part = part
	on.add_to_group("upgrade_mounts")
	on.fit(false)
	_nodes.append(part)


# --- Furniture ----------------------------------------------------------------------

## A shelf 0.9 m tall standing on its transform's origin, with its yellow lip
## toward +Z. `size` is its width and depth.
func shelf(size: Vector2, place: Transform3D) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			block("frame", Vector3(0.07, 0.9, 0.07), place * at(x * (size.x / 2.0 - 0.05), 0.45, z * (size.y / 2.0 - 0.05)), 0.015)
	for y: float in [0.12, 0.5, 0.875]:
		block("panel" if y > 0.8 else "steel", Vector3(size.x, 0.05, size.y), place * at(0, y, 0), 0.015)
	block("grip", Vector3(size.x, 0.09, 0.03), place * at(0, 0.8, size.y / 2.0 + 0.01), 0.01)
	solid(Vector3(size.x, 0.9, size.y), place * at(0, 0.45, 0))


## A strapped crate, centered on its transform, with its label toward +Z.
func crate(tint: String, size: Vector3, place: Transform3D, taped := false) -> void:
	block(tint, size, place, 0.06)
	for x: float in [-1.0, 1.0]:
		block("dark", Vector3(0.1, size.y + 0.03, size.z + 0.03), place * at(x * size.x * 0.32, 0, 0), 0.02)
	panel("bone", Vector2(size.x * 0.34, size.y * 0.3), place * at(0, size.y * 0.08, size.z / 2.0), 0.02, 0.02)
	if taped:
		block("tape", Vector3(size.x + 0.02, 0.08, size.z + 0.02), place * at(0, size.y * 0.3, 0), 0.01)
	solid(size, place)


# --- Geometry -----------------------------------------------------------------------

func _add(tint: String, shape: Array, place: Transform3D, material: Material = MATTE) -> void:
	_builder.add(material, shape, place, COLORS[tint])


## A flat four-cornered face, given counterclockwise as seen from its front.
func _quad(tint: String, corners: PackedVector3Array) -> void:
	var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
	_add(tint, [corners, PackedVector3Array([normal, normal, normal, normal]),
		PackedInt32Array([0, 2, 1, 0, 3, 2])], Transform3D.IDENTITY)


## A flat face of any convex outline, given either way round, that faces `out`.
func face(tint: String, corners: PackedVector3Array, out: Vector3, material: Material = MATTE) -> void:
	var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
	if normal.dot(out) < 0.0:
		corners = corners.duplicate()
		corners.reverse()
		normal = -normal
	var normals := PackedVector3Array()
	normals.resize(corners.size())
	normals.fill(normal)
	var indices := PackedInt32Array()
	for i in range(1, corners.size() - 1):
		indices.append_array([0, i + 1, i])
	_add(tint, [corners, normals, indices], Transform3D.IDENTITY, material)


static func _make_block(size: Vector3, radius: float) -> Array:
	var r := minf(radius, minf(size.x, minf(size.y, size.z)) * 0.45)
	var rings: Array[PackedVector2Array] = []
	var heights := PackedFloat32Array()
	for step in 6:
		# A quarter turn round the back edge, then one round the front.
		var angle := (step if step < 3 else 5 - step) * PI / 4.0
		var inset := r * (1.0 - sin(angle))
		rings.append(_rounded(Vector2(size.x, size.y) - Vector2.ONE * 2.0 * inset, r * 1.8 - inset, 2))
		var z := size.z / 2.0 - r * (1.0 - cos(angle))
		heights.append(-z if step < 3 else z)
	return _loft(rings, heights, true)


static func _make_panel(size: Vector2, depth: float, radius: float) -> Array:
	var bevel := minf(0.014, depth * 0.6)
	var edge := _rounded(size, radius, 3)
	var top := _rounded(size - Vector2.ONE * 2.0 * bevel, maxf(radius - bevel, 0.002), 3)
	return _loft([edge, edge, top], [0.0, depth - bevel, depth], false)


static func _make_octagon(radius: float, depth: float, hole: float, bevel: float) -> Array:
	# From the back of the outer edge, over the front, to the back of the hole.
	var profile: Array[Vector2] = [Vector2(radius, 0), Vector2(radius, depth - bevel), Vector2(radius - bevel, depth)]
	if hole > 0.0:
		profile.append_array([Vector2(hole + bevel, depth), Vector2(hole, depth - bevel), Vector2(hole, 0)])
	var rings: Array[PackedVector2Array] = []
	var heights := PackedFloat32Array()
	for point in profile:
		var ring := PackedVector2Array()
		for i in 8:
			ring.append(Vector2.from_angle((i + 0.5) * TAU / 8.0) * point.x)
		rings.append(ring)
		heights.append(point.y)
	return _loft(rings, heights, false, hole <= 0.0)


## `outline` pushed out to `depth`, centered, with its edges cut at 45 degrees.
static func _make_prism(outline: PackedVector2Array, depth: float, bevel: float) -> Array:
	var area := 0.0
	for i in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()])
	if area < 0.0:
		outline.reverse()
	var small := PackedVector2Array()
	for i in outline.size():
		var before := -(outline[i] - outline[i - 1]).orthogonal().normalized()
		var after := -(outline[(i + 1) % outline.size()] - outline[i]).orthogonal().normalized()
		small.append(outline[i] + (before + after) / (1.0 + before.dot(after)) * bevel)
	var z := depth / 2.0
	return _loft([small, outline, outline, small], [-z, bevel - z, z - bevel, z], true)


static func _make_lathe(outline: PackedVector2Array) -> Array:
	const SIDES := 28
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var out := Vector2(b.y - a.y, a.x - b.x).normalized()
		var first := vertices.size()
		for side in SIDES + 1:
			var turn := Vector2.from_angle(TAU * side / SIDES)
			for p: Vector2 in [a, b]:
				vertices.append(Vector3(p.x * turn.x, p.y, p.x * turn.y))
				normals.append(Vector3(out.x * turn.x, out.y, out.x * turn.y))
			if side < SIDES:
				var at_a := first + side * 2
				indices.append_array([at_a, at_a + 2, at_a + 1, at_a + 1, at_a + 2, at_a + 3])
	return [vertices, normals, indices]


## A rectangle with round corners, counterclockwise.
static func _rounded(size: Vector2, radius: float, segments: int) -> PackedVector2Array:
	var half := size / 2.0
	var r := minf(radius, minf(half.x, half.y) * 0.98)
	var out := PackedVector2Array()
	for corner in 4:
		var toward: Vector2 = [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)][corner]
		var middle := (half - Vector2.ONE * r) * toward
		for i in segments + 1:
			out.append(middle + Vector2.from_angle((corner - 1 + float(i) / segments) * PI / 2.0) * r)
	return out


## Joins outlines of equal length (counterclockwise, in XY) at rising heights
## along Z, flat shaded, with a lid on the front and the back or not.
static func _loft(rings: Array[PackedVector2Array], heights: PackedFloat32Array, back: bool, front_lid := true) -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var count := rings[0].size()
	for k in rings.size() - 1:
		for i in count:
			var j := (i + 1) % count
			var a := Vector3(rings[k][i].x, rings[k][i].y, heights[k])
			var b := Vector3(rings[k][j].x, rings[k][j].y, heights[k])
			var c := Vector3(rings[k + 1][j].x, rings[k + 1][j].y, heights[k + 1])
			var d := Vector3(rings[k + 1][i].x, rings[k + 1][i].y, heights[k + 1])
			var normal := (c - a).cross(d - b).normalized()
			var first := vertices.size()
			vertices.append_array([a, b, c, d])
			normals.append_array([normal, normal, normal, normal])
			indices.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
	for front: bool in [true, false]:
		if not (front_lid if front else back):
			continue
		var ring := rings[-1] if front else rings[0]
		var first := vertices.size()
		for p in ring:
			vertices.append(Vector3(p.x, p.y, heights[-1] if front else heights[0]))
			normals.append(Vector3.BACK if front else Vector3.FORWARD)
		var cut := Geometry2D.triangulate_polygon(ring)
		for i in range(0, cut.size(), 3):
			var clockwise := (ring[cut[i + 1]] - ring[cut[i]]).cross(ring[cut[i + 2]] - ring[cut[i]]) < 0.0
			var flip := clockwise != front
			indices.append_array([first + cut[i], first + cut[i + 2 if flip else i + 1], first + cut[i + 1 if flip else i + 2]])
	return [vertices, normals, indices]
