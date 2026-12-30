extends WornRoom
## The crew deck's mess and rec hall, where everybody starts (docs/PLAN.md, V2, 4F): the long
## table and the galley to port, couches round a small projection of a ship to starboard, two
## arcade machines that are out of order, windows with the bridge's sky on both sides, and
## strings of lamps. Compare it with mess.jpg in docs/design/jerry-rig-v2/img/
## (tools/ship_shots.sh --world=jerry_rig_v2 --views=mess).
##
## Its sides are three walls each that bend with the hull, and from V2Layout's `crew_deck_above`
## on they lean in as far as they go up. So what covers them, the ceiling and the edges of the
## floor is cut to shape (WornRoom.piece()).
##
## What's solid is the layout's shell and the GrayBlocks in the scene, which this draws over.
## Only the projection hangs free in the room: it's light.

const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"}
const CEILING_TINTS: Array[String] = ["ash", "putty", "ash", "gun"]
const SLOPE_TINTS: Array[String] = ["putty", "bone", "putty", "ash"]
## What's over the rail along both long walls, from port to starboard.
const FORE := ["steel", "patched"]
const AFT := ["moulded", "moulded", "steel", "patched"]
## The three outer walls of each side, from the bow: a design of V2Panels, "window" or "jars".
const OUTER := {"port": ["window", "window", "jars"], "starboard": ["window", "window", "pipes"]}
const SIDE_WINDOW := 0.13  # How wide a window's frame is.
const HEADER := 2.9
## Lamps in the ceiling (x, z), beside the beams, and the strings of small ones (z), each from
## slope to slope.
const LAMPS: Array[Vector2] = [Vector2(0, -12.7), Vector2(4.4, -12.7)]
const STRINGS: Array[float] = [-15.1, -13.1, -10.4]
const BULBS := 0.75
const BULB := 0.028
const DECK := 6.2  # Whole deck plates to both sides of the middle, up to here.
const JARS: Array[String] = ["olive", "sand", "oxide", "petrol", "sand", "oxide", "olive", "cream", "petrol", "oxide"]
const TURN := 0.12  # The projection's, in radians a second.

var _low := 0.0
var _top := 0.0
var _bend := 0.0  # Where the outer walls start to lean.
var _area: Rect2
var _projection: Node3D


func _dress() -> void:
	_area = inner()
	_low = V2Layout.floor_y(room)
	_top = V2Layout.top_y(room)
	_bend = V2Layout.data.lean.crew_deck_above
	var kit := WornKit.new(226)
	kit.handles = false
	kit.tidy()
	for wall in wall_count():
		if _leans(wall):
			_outer(kit, wall)
	_long_walls(kit)
	_ceiling(kit)
	_deck(kit)
	_dress_doorways(kit, HEADER)
	var walls := kit.build("Dressing")
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(walls)
	var things := WornKit.new(227)
	things.handles = false
	things.tidy()
	_table(things)
	_galley(things)
	_couches(things)
	_low_table(things)
	_arcade(things, get_node("Arcade1"), "oxide", "COMET")
	_arcade(things, get_node("Arcade2"), "navy", "ORE RUN")
	add_child(things.build("Furniture"))
	_strings()
	_project()
	_alarm_lenses()


func _process(delta: float) -> void:
	_projection.rotate_y(TURN * delta)


# --- Walls -----------------------------------------------------------------------------------

## Where a wall's face starts at a height.
func _at(wall: int, y: float) -> Vector3:
	var at := _corner(wall, y, false)
	return Vector3(at.x, y, at.y)


func _into(wall: int) -> Vector3:
	return Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)


## The room's outline at a height, just inside its walls.
func _outline_at(y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for wall in wall_count():
		out.append(_corner(wall, y, false))
	return out


## An outer wall's upright part.
func _upright(wall: int) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	var into := _into(wall)
	var x := Vector3.UP.cross(into)
	var a := _at(wall, _low)
	var b := _at(wall + 1, _low)
	out.frame = Transform3D(Basis(x, Vector3.UP, into), a if a.dot(x) < b.dot(x) else b)
	out.length = a.distance_to(b)
	out.height = _bend - _low
	return out


## Which of the three on its side a wall is, from the bow.
func _from_bow(wall: int) -> int:
	var number := 0
	for other in wall_count():
		if _leans(other) and signf(_into(other).x) == signf(_into(wall).x) and _at(other, _low).z + _at(other + 1, _low).z < _at(wall, _low).z + _at(wall + 1, _low).z:
			number += 1
	return number


func _outer(kit: WornKit, wall: int) -> void:
	var on := _upright(wall)
	var design: String = OUTER["port" if on.frame.origin.x < 0.0 else "starboard"][_from_bow(wall)]
	match design:
		"window":
			for window: Dictionary in windows:
				if _is_on(wall, Vector2(window.x, window.z)):
					_window(kit, on, window)
		"jars":
			V2Panels.bay(kit, on, "plain", PAINT)
			_jars(kit, on)
			kit.bulkhead_lamp(on.at(on.length / 2.0, 2.22, 0.015), "amber", true, 0.03)
		_:
			V2Panels.bay(kit, on, design, PAINT)
	# The part that leans in.
	var out := (_into(wall) + Vector3.DOWN).normalized()
	var a := _at(wall, _bend)
	var b := _at(wall + 1, _bend)
	var c := _at(wall + 1, _top)
	var d := _at(wall, _top)
	piece(kit, "soot", [a - out * 0.012, b - out * 0.012, c - out * 0.012, d - out * 0.012], out, 0.008, 0.0)
	for i in 2:
		var part: PackedVector3Array = [a.lerp(b, i / 2.0), a.lerp(b, (i + 1) / 2.0), d.lerp(c, (i + 1) / 2.0), d.lerp(c, i / 2.0)]
		var tint: String = SLOPE_TINTS[(wall + i) % SLOPE_TINTS.size()]
		piece(kit, tint, part, out, V2Panels.DEPTH)
		for k in part.size():
			part[k] += out * V2Panels.DEPTH
		piece(kit, tint, part, out, 0.012, 0.28)
	kit.tube("gun", 0.032, [a, b], Transform3D.IDENTITY, false)  # Over the bend.
	for end in 2:  # Where it meets a wall that stands straight.
		var beside := posmod(wall + (1 if end else -1), wall_count())
		if not _leans(beside):
			var foot := wall + end
			kit.tube("gun", 0.045, [_at(foot, _low), _at(foot, _bend), _at(foot, _top)], Transform3D.IDENTITY, false)
	if _leans(posmod(wall + 1, wall_count())):
		_frame(kit, wall)


## Over the seam between two outer walls, up into the ceiling's beam.
func _frame(kit: WornKit, wall: int) -> void:
	var into := (_into(wall) + _into(wall + 1)).normalized()
	var on := ShipKit.Wall.new()
	on.frame = Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), _at(wall + 1, _low))
	on.height = _top - _low
	frame(kit, on, 0.0, _top - _bend + 0.12, _top - _bend)


## Panels round a window, and its frame, which reaches back to the glass.
func _window(kit: WornKit, on: ShipKit.Wall, window: Dictionary) -> void:
	var middle: float = (on.frame.affine_inverse() * Vector3(window.x, _low, window.z)).x
	var size := Vector2(window.width, window.top - window.sill)
	var hole := Rect2(Vector2(middle, window.sill) - Vector2(size.x / 2.0, 0), size).grow(0.05)
	for part: Array in [
		[Rect2(0, 0, on.length, V2Panels.KICK), PAINT.kick], [Rect2(0, V2Panels.KICK, on.length, hole.position.y - V2Panels.KICK), PAINT.lower],
		[Rect2(0, hole.position.y, hole.position.x, hole.size.y), PAINT.main], [Rect2(hole.end.x, hole.position.y, on.length - hole.end.x, hole.size.y), PAINT.main],
		[Rect2(0, hole.end.y, on.length, on.height - hole.end.y), PAINT.main]]:
		backing(kit, V2Panels.flat_part(on, part[0]))
		V2Panels.sheets(kit, on, part[0], part[1])
	const BACK := 0.125
	const FRONT := 0.06
	const CUT := 0.2
	var ring := size + Vector2.ONE * 2.0 * SIDE_WINDOW
	var place := on.at(middle, (window.sill + window.top) / 2.0, (FRONT - BACK) / 2.0)
	kit.prism("gun", WornKit.octagon(ring, 0.12), FRONT + BACK, place, WornKit.octagon(size, CUT))
	for turn in 8:
		var way := Vector2(ring.x / 2.0 - 0.06, ring.y / 2.0 - 0.06) * Vector2([-1, 1][turn % 2], [-1, 1][turn / 2 % 2])
		var at := Vector2(way.x * 0.62, way.y) if turn < 4 else Vector2(way.x, way.y * 0.45)
		kit.bolt(place * ShipKit.at(at.x, at.y, (FRONT + BACK) / 2.0), 0.016, 0.011)


## Tins on two narrow boards over the galley, behind a bar.
func _jars(kit: WornKit, on: ShipKit.Wall) -> void:
	const RADIUS := 0.034
	for row in 2:
		var y := 1.34 + row * 0.38
		kit.block("alloy", Vector3(on.length - 0.3, 0.02, 0.08), on.at(on.length / 2.0, y, 0.077))
		var count := floori((on.length - 0.5) / 0.15)
		for i in count:
			if (i * 3 + row) % 7 == 4:
				continue  # One is in use.
			var high: float = [0.14, 0.18, 0.11][(i + row) % 3]
			var foot := on.at(0.25 + (i + 0.5) * (on.length - 0.5) / count, y + 0.01, 0.077, Vector3(-PI / 2.0, 0, 0))
			kit.turned(JARS[(i + row * 4) % JARS.size()], [Vector2(RADIUS, 0), Vector2(RADIUS, high), Vector2(RADIUS * 0.86, high)], foot, 0.55, 0.0, 14)
			kit.turned("alloy", [Vector2(RADIUS * 0.9, high - 0.005), Vector2(RADIUS * 0.9, high + 0.02), Vector2(0, high + 0.02)], foot, 0.42, 0.45, 14)
		kit.tube("steel", 0.005, [on.at(0.15, y + 0.07, 0.114).origin, on.at(on.length - 0.15, y + 0.07, 0.114).origin], Transform3D.IDENTITY, false, 0.42, 0.45, 6)


## Fore and aft: flat behind the rails.
func _long_walls(kit: WornKit) -> void:
	for side: String in ["fore", "aft"]:
		var from := 0.0
		for at in _outline_at(_low):
			if absf(at.y - wall_at(side)) < 0.01:
				from = minf(from, at.x)
		var designs: Array = FORE if side == "fore" else AFT
		var number := 0
		var high := HEADER
		for free in between(from, -from, door_spans(side)):
			var on := flat_wall(side, wall_at(side), free.x, free.y, _low, _low + high)
			V2Panels.railed(kit, on, designs[number % designs.size()], PAINT)
			number += 1
		var over := flat_wall(side, wall_at(side), from, -from, _low + high, _top)
		backing(kit, over)
		V2Panels.sheets(kit, over, Rect2(0, 0, over.length, over.height), "gun")
	# What there is to eat.
	var board := flat_wall("fore", wall_at("fore"), -4.4, -3.2, _low, _low + HEADER).at(0.6, 1.8, V2Panels.DEPTH)
	kit.plate("alloy", Vector2(1.16, 0.86), board, 0.02)
	kit.plate("rubber", Vector2(1.06, 0.76), board * ShipKit.at(0, 0, 0.02), 0.004)
	for i in 4:
		kit.stencil(["TODAY", "STEW", "TOMORROW", "MORE STEW"][i], board * ShipKit.at(0, 0.25 - i * 0.165, 0.024), [0.07, 0.1, 0.07, 0.1][i])


# --- Ceiling and floor -----------------------------------------------------------------------------

## Sheets, those at the sides cut along the walls, with a beam across where the frames are.
func _ceiling(kit: WornKit) -> void:
	var outline := _outline_at(_top)
	var beams: Array[Vector2] = []
	for at in outline:
		if at.x > 0.0 and at.y > _area.position.y + 0.1 and at.y < _area.end.y - 0.1:
			beams.append(at)
	beams.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	var ends: Array[float] = [_area.position.y, beams[0].y, beams[1].y, _area.end.y]
	var middle := 5.1  # Whole sheets to both sides of the middle, up to here.
	var number := 0
	for i in ends.size() - 1:
		var trays: Array[Vector2] = LAMPS.filter(func(at: Vector2) -> bool: return at.y > ends[i] and at.y < ends[i + 1])
		V2Panels.ceiling(kit, Rect2(-middle, ends[i], 2.0 * middle, ends[i + 1] - ends[i]), _top, trays, CEILING_TINTS, Vector2(1.75, 1.4))
		for way: float in [-1.0, 1.0]:
			var strip := Rect2(middle if way > 0.0 else -10.0, ends[i], 10.0 - middle, ends[i + 1] - ends[i])
			for shape in _cut(outline, strip):
				_flat_piece(kit, "soot", shape, _top + 0.012, Vector3.DOWN, 0.008, 0.0)
				_flat_piece(kit, CEILING_TINTS[number % CEILING_TINTS.size()], shape, _top, Vector3.DOWN, V2Panels.DEPTH)
				number += 1
	for beam in beams:
		var on := ceiling_wall(Rect2(-beam.x, beam.y - 0.14, 2.0 * beam.x, 0.28), _top)
		for band in BANDS:
			kit.plate("gun", Vector2(band.x, 2.0 * beam.x), on.at(0.14, beam.x), band.y)
	for at in LAMPS:
		lamp_tray(kit, Vector3(at.x, _top, at.y), true)


func _deck(kit: WornKit) -> void:
	kit.deck(Rect2(-DECK, _area.position.y, 2.0 * DECK, _area.size.y), _low, 1.5)
	var outline := _outline_at(_low)
	const ROWS := 4
	for i in ROWS:
		for way: float in [-1.0, 1.0]:
			var strip := Rect2(DECK if way > 0.0 else -10.0, _area.position.y + i * _area.size.y / ROWS, 10.0 - DECK, _area.size.y / ROWS)
			for shape in _cut(outline, strip):
				_flat_piece(kit, "soot", shape, _low - 0.05, Vector3.UP, 0.01, 0.0)
				_flat_piece(kit, "deck" if (i + int(way)) % 2 else "deck_dark", shape, _low - 0.03, Vector3.UP, 0.03)
	# Something softer under the couches.
	var low_table: GrayBlock = get_node("LowTable")
	kit.plate("pad", Vector2(2.4, 2.1), ShipKit.at(low_table.position.x, _low + 0.012, low_table.position.z, Vector3(-PI / 2.0, 0, 0)), 0.012)


static func _cut(outline: PackedVector2Array, area: Rect2) -> Array[PackedVector2Array]:
	return Geometry2D.intersect_polygons(outline, [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])


static func _flat_piece(kit: WornKit, tint: String, shape: PackedVector2Array, y: float, out: Vector3, deep: float, gap := WornKit.GAP) -> void:
	var corners := PackedVector3Array()
	for at in shape:
		corners.append(Vector3(at.x, y, at.y))
	piece(kit, tint, corners, out, deep, gap)


## Small lamps on wires, close under the ceiling: nobody floats into them.
func _strings() -> void:
	var kit := WornKit.new(31)
	var outline := _outline_at(_top)
	for z in STRINGS:
		var ends := Geometry2D.intersect_polyline_with_polygon([Vector2(-12, z), Vector2(12, z)], outline)[0]
		var half := absf(ends[0].x) - 0.1
		var count := roundi(2.0 * half / BULBS)
		var wire := PackedVector3Array()
		for i in count + 1:
			var at := Vector3(lerpf(-half, half, float(i) / count), _top - 0.045 - 0.012 * (i % 2), z + 0.1 * sin(i * 1.7))
			wire.append(at)
			if i % 9 == 7:
				continue  # A dead one was taken out.
			kit.turned("rubber", [Vector2(0.014, -0.012), Vector2(0.014, 0.016), Vector2(0, 0.016)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at), 0.6, 0.0, 8)
			var bulb := PackedVector2Array()
			for k in 6:
				bulb.append(Vector2.from_angle(lerpf(-0.45 * PI, 0.5 * PI, k / 5.0)) * BULB)
			kit._add(WornKit.LAMP, WornKit._lathe(bulb, 10, true), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3.DOWN * 0.034), "amber", 0.0, 0.0, 0.75)
		kit.tube("rubber", 0.006, wire, Transform3D.IDENTITY, true, 0.6, 0.0, 5)
	var mesh := kit.build("Strings")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


# --- To port: the table and the galley ---------------------------------------------------------------

func _table(kit: WornKit) -> void:
	const SLAB_HIGH := 0.06
	var block: GrayBlock = get_node("Table")
	block.drawn = false
	var size := block.size
	kit.block("cream", Vector3(size.x, SLAB_HIGH, size.z), block.transform * ShipKit.at(0, (size.y - SLAB_HIGH) / 2.0, 0))
	kit.block("alloy", Vector3(size.x - 0.06, 0.03, size.z - 0.06), block.transform * ShipKit.at(0, size.y / 2.0 - SLAB_HIGH - 0.015, 0))
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.5, size.y - SLAB_HIGH - 0.03, 0.42), block.transform * ShipKit.at(side * 1.25, -0.045, 0))
		kit.block("gun", Vector3(0.7, 0.05, 0.72), block.transform * ShipKit.at(side * 1.25, 0.025 - size.y / 2.0, 0))
	for name: String in ["BenchFore", "BenchAft"]:
		_seat(kit, get_node(name), 6)
	# Lamps low over it, each on a rod.
	for i in 3:
		var shade: GrayBlock = get_node("Shade%d" % (i + 1))
		var rod: GrayBlock = get_node("ShadeRod%d" % (i + 1))
		var wide := shade.size.x / 2.0
		var high := shade.size.y
		var place := shade.transform * ShipKit.at(0, -high / 2.0, 0, Vector3(-PI / 2.0, 0, 0))
		kit.turned("oxide", [Vector2(wide - 0.015, 0.012), Vector2(wide, 0.0), Vector2(wide, 0.02), Vector2(0.07, high - 0.03), Vector2(0.05, high), Vector2(0, high)], place, 0.55, 0.0, 28)
		kit.turned("cream", [Vector2(0.0, high - 0.05), Vector2(0.06, high - 0.05), Vector2(wide - 0.015, 0.012)], place, 0.55, 0.0, 28)
		var bulb := PackedVector2Array()
		for k in 6:
			bulb.append(Vector2.from_angle(lerpf(-0.5 * PI, 0.4 * PI, k / 5.0)) * 0.055)
		kit._add(WornKit.LAMP, WornKit._lathe(bulb, 14, true), place * ShipKit.at(0, 0, 0.07), "amber", 0.0, 0.0, 0.9)
		kit.block("gun", rod.size, rod.transform)  # Painted: bare metal this thin shimmers.


## A bench: cushions on a steel box.
func _seat(kit: WornKit, block: GrayBlock, count: int, along_x := true) -> void:
	const CUSHION := 0.13
	block.drawn = false
	var size := block.size
	kit.block("gun", Vector3(size.x - 0.04, size.y - CUSHION, size.z - 0.04), block.transform * ShipKit.at(0, -CUSHION / 2.0, 0))
	var long := size.x if along_x else size.z
	for i in count:
		var at := (i + 0.5) * long / count - long / 2.0
		var cushion := Vector3(long / count - 0.012, CUSHION, size.z) if along_x else Vector3(size.x, CUSHION, long / count - 0.012)
		kit.block("vinyl", cushion, block.transform * ShipKit.at(at if along_x else 0.0, (size.y - CUSHION) / 2.0, 0.0 if along_x else at))


func _galley(kit: WornKit) -> void:
	for name: String in ["GalleyFore", "GalleyAft"]:
		var block: GrayBlock = get_node(name)
		block.drawn = false
		var size := block.size
		kit.block("steel", Vector3(size.x, 0.045, size.z), block.transform * ShipKit.at(0, (size.y - 0.045) / 2.0, 0))
		kit.block("gun", Vector3(size.x - 0.09, size.y - 0.045, size.z - 0.02), block.transform * ShipKit.at(-0.045, -0.022, 0))
		var on := V2Fittings.side_of(block, PI / 2.0, 0.09)
		V2Panels.sheet(kit, on, Rect2(0, 0, on.length, 0.12), "gun", 0.02)
		V2Panels._lockers(kit, on, Rect2(0, 0.12, on.length, size.y - 0.18), {"main": "bone", "accent": "olive" if name == "GalleyFore" else "petrol"})
	# A basin with a lid on it, and a stove that's off: flat, and cold.
	var flat := Vector3(-PI / 2.0, 0, 0)
	var fore: GrayBlock = get_node("GalleyFore")
	kit.plate("alloy", Vector2(0.36, 0.5), fore.transform * ShipKit.at(0.02, fore.size.y / 2.0, 0.4, flat), 0.008)
	kit.plate("soot", Vector2(0.03, 0.12), fore.transform * ShipKit.at(0.02, fore.size.y / 2.0 + 0.008, 0.4, flat), 0.002, 0.8)
	var aft: GrayBlock = get_node("GalleyAft")
	kit.plate("rubber", Vector2(0.46, 0.7), aft.transform * ShipKit.at(0.02, aft.size.y / 2.0, 0.1, flat), 0.005)
	for side: float in [-1.0, 1.0]:
		var ring := aft.transform * ShipKit.at(0.02, aft.size.y / 2.0 + 0.004, 0.1 + side * 0.17, flat)
		kit.turned("iron", [Vector2(0.12, 0), Vector2(0.12, 0.007), Vector2(0.095, 0.007), Vector2(0.095, 0)], ring, 0.42, 0.45, 24)
		kit.turned("iron", [Vector2(0.06, 0), Vector2(0.06, 0.007), Vector2(0, 0.007)], ring, 0.42, 0.45, 18)


# --- To starboard: couches, the projection and the arcade --------------------------------------------------

func _couches(kit: WornKit) -> void:
	for name: String in ["CouchFore", "CouchSide", "CouchAft"]:
		var block: GrayBlock = get_node(name)
		var along_x := name != "CouchSide"
		var count := roundi((block.size.x if along_x else block.size.z) / 0.55)
		_seat(kit, block, count, along_x)
		var back: GrayBlock = get_node(name + "Back")
		back.drawn = false
		var size := back.size
		var out := {"CouchFore": Vector3.BACK, "CouchSide": Vector3.LEFT, "CouchAft": Vector3.FORWARD}[name] as Vector3
		var thin := Vector3(size.x - 0.02, size.y - 0.05, 0.06) if along_x else Vector3(0.06, size.y - 0.05, size.z - 0.02)
		var deep := size.z if along_x else size.x
		kit.block("gun", thin, back.transform * Transform3D(Basis.IDENTITY, -out * (deep / 2.0 - 0.03) + Vector3.DOWN * 0.025))
		var long := size.x if along_x else size.z
		for i in count:
			var at := (i + 0.5) * long / count - long / 2.0
			var cushion := Vector3(long / count - 0.012, size.y, deep - 0.06) if along_x else Vector3(deep - 0.06, size.y, long / count - 0.012)
			kit.block("vinyl", cushion, back.transform * Transform3D(Basis.IDENTITY, (Vector3.RIGHT if along_x else Vector3.BACK) * at + out * 0.03))


## Eight-sided, with dark glass and a lens in its top.
func _low_table(kit: WornKit) -> void:
	var block: GrayBlock = get_node("LowTable")
	block.drawn = false
	var size := block.size
	var up := block.transform * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0))
	kit.prism("gun", WornKit.octagon(Vector2(size.x, size.z) - Vector2.ONE * 0.1, 0.24), size.y - 0.07, up * ShipKit.at(0, 0, -0.035))
	kit.prism("alloy", WornKit.octagon(Vector2(size.x, size.z), 0.26), 0.07, up * ShipKit.at(0, 0, size.y / 2.0 - 0.035))
	kit.prism("rubber", WornKit.octagon(Vector2(size.x, size.z) - Vector2.ONE * 0.12, 0.23), 0.008, up * ShipKit.at(0, 0, size.y / 2.0))
	kit.turned("brass", [Vector2(0.13, 0), Vector2(0.13, 0.009), Vector2(0.08, 0.009)], up * ShipKit.at(0, 0, size.y / 2.0), 0.42, 0.45, 24)
	kit.lamp("cool", Vector3(0.1, 0.1, 0.004), up * ShipKit.at(0, 0, size.y / 2.0 + 0.004, Vector3(0, 0, PI / 4.0)), 0.5)


## A small ship of light over the low table, that turns slowly on each peer. Nothing goes by it.
func _project() -> void:
	const LINE := 0.0035
	# Along the ship, and how wide and high it is there.
	const RINGS: Array[Vector3] = [Vector3(-0.42, 0.1, 0.06), Vector3(-0.3, 0.22, 0.13), Vector3(-0.1, 0.3, 0.18), Vector3(0.12, 0.3, 0.18), Vector3(0.3, 0.25, 0.16), Vector3(0.42, 0.16, 0.11)]
	var kit := WornKit.new(3)
	var before := PackedVector2Array()
	for i in RINGS.size():
		var ring := WornKit.octagon(Vector2(RINGS[i].y, RINGS[i].z), RINGS[i].z * 0.3)
		for k in 8:
			var here := Vector3(ring[k].x, ring[k].y, RINGS[i].x)
			var next := Vector3(ring[(k + 1) % 8].x, ring[(k + 1) % 8].y, RINGS[i].x)
			_line(kit, here, next, LINE)
			if i > 0:
				_line(kit, Vector3(before[k].x, before[k].y, RINGS[i - 1].x), here, LINE)
		before = ring
	_projection = kit.build("Projection")
	_projection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var low_table: GrayBlock = get_node("LowTable")
	_projection.position = low_table.position + Vector3.UP * (low_table.size.y / 2.0 + 0.5)
	add_child(_projection)


static func _line(kit: WornKit, from: Vector3, to: Vector3, radius: float) -> void:
	kit._add(WornKit.LAMP, WornKit._tube([from, to], radius, false, 4), Transform3D.IDENTITY, "cool", 0.0, 0.0, 0.32)


## Dark, with a shutter over the controls.
func _arcade(kit: WornKit, block: GrayBlock, tint: String, title: String) -> void:
	block.drawn = false
	var size := block.size
	var deep := size.z / 2.0
	var high := size.y / 2.0
	# Its side, seen from its left: Z to the player.
	var place := block.transform * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var across := place * Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO)
	var side: Array[PackedVector2Array] = [  # Convex pieces, from the floor up.
		[Vector2(-deep, -high), Vector2(deep - 0.08, -high), Vector2(deep - 0.08, 0.0), Vector2(-deep, 0.0)],
		[Vector2(-deep, 0.0), Vector2(deep, 0.0), Vector2(deep, 0.1), Vector2(deep - 0.24, 0.2), Vector2(-deep, 0.2)],
		[Vector2(-deep, 0.2), Vector2(deep - 0.24, 0.2), Vector2(deep - 0.34, 0.68), Vector2(-deep, 0.68)],
		[Vector2(-deep, 0.68), Vector2(deep - 0.1, 0.68), Vector2(deep - 0.1, high), Vector2(-deep, high)]]
	for part in side:
		kit.prism("shell", part, size.x - 0.06, across)
		for way: float in [-1.0, 1.0]:
			kit.prism(tint, part, 0.03, across * ShipKit.at(0, 0, way * (size.x / 2.0 - 0.015)))
	var tilt := -atan2(0.1, 0.48)
	var screen := place * ShipKit.at(0, 0.44, deep - 0.29, Vector3(tilt, 0, 0))
	kit.plate("cream", Vector2(size.x - 0.08, 0.46), screen, 0.012)
	kit.plate("rubber", Vector2(size.x - 0.2, 0.36), screen * ShipKit.at(0, 0, 0.012), 0.006)
	kit.sticker(Vector2(0.34, 0.09), screen * ShipKit.at(0, -0.03, 0.018), "paper", "OUT OF ORDER")
	var shutter := place * ShipKit.at(0, 0.155, deep - 0.12, Vector3(-atan2(0.24, 0.1), 0, 0))
	for i in 5:
		kit.block("alloy", Vector3(size.x - 0.12, 0.042, 0.012), shutter * ShipKit.at(0, (i - 2) * 0.045, 0.004))
	kit.plate("bone", Vector2(size.x - 0.08, 0.18), place * ShipKit.at(0, 0.79, deep - 0.1), 0.012)
	kit.stencil(title, place * ShipKit.at(0, 0.79, deep - 0.088), 0.09, "warning")
	kit.plate("gun", Vector2(0.3, 0.34), place * ShipKit.at(0, -0.45, deep - 0.08), 0.02)  # The coin box.
	kit.plate("soot", Vector2(0.05, 0.008), place * ShipKit.at(0, -0.36, deep - 0.06), 0.002, 0.8)
