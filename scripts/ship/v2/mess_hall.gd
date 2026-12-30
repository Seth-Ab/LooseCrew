extends WornRoom
## The crew deck's mess and rec hall, where everybody starts (docs/PLAN.md, V2, 4F): the long
## table and the galley to port, couches round a small projection of a ship to starboard, two
## arcade machines that are out of order, windows with the bridge's sky on both sides, strings
## of lamps somebody hung by hand, and something of the crew's in every corner. Compare it with mess.jpg in docs/design/jerry-rig-v2/img/
## (tools/ship_shots.sh --world=jerry_rig_v2 --views=mess).
##
## Its sides are three walls each that bend with the hull, and from V2Layout's `crew_deck_above`
## on they lean in as far as they go up. Slopes over the walls fore and aft do the same. So what covers them, the ceiling and the edges of the
## floor is cut to shape (WornRoom.piece()).
##
## What's solid is the layout's shell and the GrayBlocks in the scene, which this draws over.
## Only the projection hangs free in the room: it's light.

const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"}
const CEILING_TINTS: Array[String] = ["ash", "putty", "ash", "gun"]
const SLOPE_TINTS: Array[String] = ["putty", "bone", "putty", "ash"]
## What's over the rail along both long walls, from port to starboard.
const FORE := ["steel", "bone"]
const AFT := ["moulded", "moulded", "steel", "patched"]
## The three outer walls of each side, from the bow: a design of V2Panels, "window" or "jars".
const OUTER := {"port": ["window", "window", "jars"], "starboard": ["window", "window", "pipes"]}
const SIDE_WINDOW := 0.13  # How wide a window's frame is.
const WALL := 2.6  # Up to the slopes.
const SLOPES := {"fore": ["plain", "vent", "ribbed", "plain", "vent"], "aft": ["ribbed", "plain", "vent", "plain", "plain", "ribbed", "vent"]}
## Lamps in the ceiling (x, z), beside the beams.
const LAMPS: Array[Vector2] = [Vector2(0, -12.7), Vector2(4.4, -12.7)]
## The strings of small lamps, from hook to hook (x, z), and how low each hangs between two.
const STRINGS := [
	[[Vector2(-6.0, -14.2), Vector2(-3.9, -14.9), Vector2(-1.3, -13.95), Vector2(1.9, -14.85), Vector2(4.1, -14.0), Vector2(6.0, -14.35)], [0.17, 0.27, 0.36, 0.15, 0.22]],
	[[Vector2(-7.5, -10.9), Vector2(-5.6, -11.9), Vector2(-2.3, -10.45), Vector2(0.8, -11.45), Vector2(2.7, -10.35), Vector2(6.1, -11.2), Vector2(7.6, -10.6)], [0.19, 0.38, 0.3, 0.14, 0.34, 0.12]],
	[[Vector2(-1.3, -13.95), Vector2(0.8, -11.45), Vector2(2.6, -13.3), Vector2(6.1, -11.2)], [0.24, 0.2, 0.37]]]
const HOOK := 0.1  # Under the ceiling, also of a beam.
const BULBS := Vector2(0.34, 0.6)
const BULB := 0.034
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
	_dress_doorways(kit, WALL)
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
	_fridge(things)
	_bookcase(things)
	_cupboard(things)
	_jukebox(things)
	_plant(things)
	_on_table(things)
	_on_walls(things)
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
			kit.tube("gun", 0.045, [_at(foot, _low), _at(foot, _bend), _crease(wall, foot)], Transform3D.IDENTITY, false)
	if _leans(posmod(wall + 1, wall_count())):
		_frame(kit, wall)


## Where a leaning wall meets the slope beside it, under the ceiling.
func _crease(wall: int, foot: int) -> Vector3:
	var a := _at(wall, _top)
	var b := _at(wall + 1, _top)
	var z := _at(foot, _low).z
	z += (_top - _bend) * (1.0 if z < _area.get_center().y else -1.0)
	return Vector3(remap(z, a.z, b.z, a.x, b.x), _top, z)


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
		for free in between(from, -from, door_spans(side)):
			var on := flat_wall(side, wall_at(side), free.x, free.y, _low, _low + WALL)
			V2Panels.railed(kit, on, designs[number % designs.size()], PAINT)
			number += 1
	slope_seams(kit)
	for slope: Dictionary in slopes():
		var designs: Array = SLOPES[slope.wall]
		for i in designs.size():
			var wide: float = (slope.to - slope.from) / designs.size()
			V2Panels.slope(kit, slope_face(slope, slope.from + i * wide, slope.from + (i + 1) * wide), designs[i], SLOPE_TINTS[(i + 1) % SLOPE_TINTS.size()])
	# What there is to eat.
	var board := flat_wall("fore", wall_at("fore"), -4.4, -3.2, _low, _low + WALL).at(0.6, 1.8, V2Panels.DEPTH)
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
	var rug := ShipKit.at(low_table.position.x + 0.1, _low, low_table.position.z, Vector3(-PI / 2.0, 0, 0.04))
	for ring: Array in [["rug_dark", 3.3, 2.75, 0.006], ["rug", 3.1, 2.55, 0.01], ["wool", 2.6, 2.05, 0.013], ["rug", 2.5, 1.95, 0.016], ["rug_dark", 1.7, 1.3, 0.019], ["rug", 1.58, 1.18, 0.022]]:
		kit.prism(ring[0], WornKit.octagon(Vector2(ring[1], ring[2]), ring[2] * 0.2), ring[3], rug * ShipKit.at(0, 0, ring[3] / 2.0), PackedVector2Array(), 0.9)


static func _cut(outline: PackedVector2Array, area: Rect2) -> Array[PackedVector2Array]:
	return Geometry2D.intersect_polygons(outline, [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])


static func _flat_piece(kit: WornKit, tint: String, shape: PackedVector2Array, y: float, out: Vector3, deep: float, gap := WornKit.GAP) -> void:
	var corners := PackedVector3Array()
	for at in shape:
		corners.append(Vector3(at.x, y, at.y))
	piece(kit, tint, corners, out, deep, gap)


## Small lamps on wires from hook to hook, each hanging as somebody left it. Nobody bumps into
## them: they're soft, and over everybody's head.
func _strings() -> void:
	var kit := WornKit.new(31)
	var random := RandomNumberGenerator.new()
	random.seed = 31
	for string: Array in STRINGS:
		var hooks: Array = string[0]
		for i in hooks.size() - 1:
			var from := Vector3(hooks[i].x, _top - HOOK, hooks[i].y)
			var to := Vector3(hooks[i + 1].x, _top - HOOK, hooks[i + 1].y)
			var sag: float = string[1][i]
			var long := from.distance_to(to)
			var low := random.randf_range(0.42, 0.58)  # Never quite in the middle.
			var hang := func(t: float) -> Vector3:
				var side := t / low if t < low else (1.0 - t) / (1.0 - low)
				return from.lerp(to, t) + Vector3.DOWN * sag * side * (2.0 - side)
			var wire := PackedVector3Array()
			for k in 13:
				wire.append(hang.call(k / 12.0))
			kit.tube("rubber", 0.006, wire, Transform3D.IDENTITY, true, 0.6, 0.0, 5)
			var along := random.randf_range(0.2, 0.45)
			while along < long - 0.15:
				_bulb(kit, hang.call(along / long), random)
				along += random.randf_range(BULBS.x, BULBS.y)
			for hook: Vector3 in [from, to]:
				kit.tube("iron", 0.007, [hook + Vector3(0, HOOK, 0), hook + Vector3(0.012, 0.01, 0), hook + Vector3(0, -0.012, 0), hook + Vector3(-0.014, 0.008, 0)], Transform3D.IDENTITY, true, 0.42, 0.45, 6)
	var mesh := kit.build("Strings")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## One on its bit of wire, a little askew. Some are weak, and a few are gone.
func _bulb(kit: WornKit, at: Vector3, random: RandomNumberGenerator) -> void:
	var tilt := Basis.from_euler(Vector3(random.randf_range(-0.28, 0.28), random.randf_range(0, TAU), random.randf_range(-0.28, 0.28)))
	var down := Transform3D(tilt * Basis(Vector3.RIGHT, PI / 2.0), at)
	var lead := random.randf_range(0.015, 0.07)
	kit.turned("rubber", [Vector2(0.005, 0), Vector2(0.005, lead), Vector2(0.016, lead), Vector2(0.016, lead + 0.034), Vector2(0, lead + 0.034)], down, 0.6, 0.0, 8)
	if random.randf() < 0.08:
		return
	var bulb := PackedVector2Array()
	for k in 7:
		bulb.append(Vector2.from_angle(lerpf(-0.42 * PI, 0.5 * PI, k / 6.0)) * BULB * Vector2(1.0, 1.15))
	kit._add(WornKit.LAMP, WornKit._lathe(bulb, 10, true), down * ShipKit.at(0, 0, lead + 0.064), "amber", 0.0, 0.0, random.randf_range(0.6, 0.8) if random.randf() < 0.85 else 0.22)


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


# --- What makes it theirs ------------------------------------------------------------------------------

## A block as seen from its front: X along it, Y up, Z out of it, from the middle of its foot.
static func _front(block: GrayBlock, turn := 0.0) -> Transform3D:
	var deep := block.size.z / 2.0
	return block.transform * Transform3D(Basis(Vector3.UP, turn), Vector3.DOWN * block.size.y / 2.0) * ShipKit.at(0, 0, deep)


static func _mug(kit: WornKit, tint: String, place: Transform3D, handle := false) -> void:
	kit.turned(tint, [Vector2(0.032, 0), Vector2(0.036, 0.085), Vector2(0.03, 0.085), Vector2(0.028, 0.02), Vector2(0, 0.02)], place, 0.5, 0.0, 14)
	if handle:
		kit.tube(tint, 0.006, [Vector3(0, 0.03, 0.068), Vector3(0, 0.056, 0.062), Vector3(0, 0.056, 0.03), Vector3(0, 0.03, 0.022)], place, true, 0.5, 0.0, 6)


## Old and round-shouldered, with the crew's notes on its door.
func _fridge(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Fridge")
	var size := block.size
	var on := _front(block)
	kit.block("gun", Vector3(size.x - 0.06, 0.1, size.z - 0.08), on * ShipKit.at(0, 0.05, -size.z / 2.0))
	kit.prism("olive", WornKit.octagon(Vector2(size.x, size.y - 0.1), 0.09), size.z - 0.06, on * ShipKit.at(0, size.y / 2.0 + 0.05, -size.z / 2.0 - 0.03))
	for part: Array in [[0.66, 1.02], [1.5, 0.56]]:
		kit.prism("olive", WornKit.octagon(Vector2(size.x - 0.05, part[1]), 0.05), 0.045, on * ShipKit.at(0, part[0], -0.035))
	kit.block("steel", Vector3(0.03, 0.3, 0.03), on * ShipKit.at(-size.x / 2.0 + 0.09, 0.98, -0.005), 0.4, 0.5)
	kit.block("steel", Vector3(0.03, 0.18, 0.03), on * ShipKit.at(-size.x / 2.0 + 0.09, 1.36, -0.005), 0.4, 0.5)
	kit.plate("steel", Vector2(0.24, 0.05), on * ShipKit.at(0.08, 1.68, -0.013), 0.008)
	kit.stencil("COLDER", on * ShipKit.at(0.08, 1.68, -0.005), 0.03, "ink")
	for note: Array in [[0.06, 1.5, 0.15, 0.11, "NOT YOURS"], [0.2, 0.95, 0.12, 0.15, ""], [-0.02, 0.88, 0.18, 0.12, "EAT ME FIRST"], [0.17, 1.42, 0.09, 0.09, ""]]:
		kit.sticker(Vector2(note[2], note[3]), on * ShipKit.at(note[0], note[1], -0.012, Vector3(0, 0, note[0] * 0.5 - 0.03)), "paper" if note[4] else "letters", note[4])
		kit.turned(["warning", "petrol", "sand", "oxide"][int(note[1] * 100) % 4], [Vector2(0.013, 0), Vector2(0.011, 0.01), Vector2(0, 0.01)], on * ShipKit.at(note[0], note[1] + note[3] * 0.4, -0.011), 0.5, 0.0, 10)


## Books, games and a radio on top, behind bars that keep them there without gravity.
func _bookcase(kit: WornKit) -> void:
	const CASE := 1.55
	const TINTS: Array[String] = ["oxide", "navy", "sand", "petrol", "olive", "paper", "warning", "navy", "olive", "oxide"]
	var block: GrayBlock = get_node("Bookcase")
	var size := block.size
	var on := _front(block)
	var random := RandomNumberGenerator.new()
	random.seed = 8
	kit.block("umber", Vector3(size.x, CASE, 0.03), on * ShipKit.at(0, CASE / 2.0, 0.015 - size.z))
	for way: float in [-1.0, 1.0]:
		kit.block("umber", Vector3(0.03, CASE, size.z), on * ShipKit.at(way * (size.x / 2.0 - 0.015), CASE / 2.0, -size.z / 2.0))
	for i in 5:
		var y: float = [0.08, 0.45, 0.8, 1.17, CASE - 0.015][i]
		kit.block("umber", Vector3(size.x - 0.06, 0.03, size.z), on * ShipKit.at(0, y, -size.z / 2.0))
		if i == 4:
			continue
		kit.tube("brass", 0.006, [on * Vector3(-size.x / 2.0 + 0.03, y + 0.11, -0.015), on * Vector3(size.x / 2.0 - 0.03, y + 0.11, -0.015)], Transform3D.IDENTITY, false, 0.42, 0.45, 6)
		if i == 1:  # Boxes of games, lying.
			for k in 3:
				kit.block(TINTS[k * 2 + 1], Vector3(0.42 - k * 0.04, 0.065, 0.32), on * ShipKit.at(-0.05 + k * 0.03, y + 0.05 + k * 0.067, -0.25, Vector3(0, 0.06 * (k - 1), 0)))
			continue
		var x := -size.x / 2.0 + 0.045
		while x < size.x / 2.0 - 0.09:
			var wide := random.randf_range(0.022, 0.05)
			var high := random.randf_range(0.19, 0.28)
			if random.randf() > 0.1:
				kit.block(TINTS[random.randi() % TINTS.size()], Vector3(wide, high, 0.2), on * ShipKit.at(x + wide / 2.0, y + 0.015 + high / 2.0, -0.16), 0.7)
			x += wide + 0.003
	var radio := on * ShipKit.at(-0.04, CASE + 0.135, -0.24, Vector3(0, 0.12, 0))
	kit.prism("oxide", WornKit.octagon(Vector2(0.44, 0.25), 0.05), 0.17, radio)
	kit.vent("cream", Vector2(0.2, 0.17), radio * ShipKit.at(-0.09, 0, 0.085))
	kit.lamp("amber", Vector3(0.13, 0.04, 0.006), radio * ShipKit.at(0.11, 0.05, 0.087), 0.35)
	for x: float in [0.075, 0.145]:
		kit.turned("cream", [Vector2(0.02, 0), Vector2(0.017, 0.018), Vector2(0, 0.018)], radio * ShipKit.at(x, -0.045, 0.085), 0.5, 0.0, 12)


## Open shelves of plates, pans and tins beside the pantry's door.
func _cupboard(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Cupboard")
	var size := block.size
	var on := _front(block, PI)
	kit.block("gun", Vector3(size.x, size.y, 0.02), on * ShipKit.at(0, size.y / 2.0, 0.01 - size.z))
	for way: float in [-1.0, 1.0]:
		kit.block("putty", Vector3(0.035, size.y, size.z), on * ShipKit.at(way * (size.x / 2.0 - 0.0175), size.y / 2.0, -size.z / 2.0))
	for y: float in [0.05, 0.78, 1.14, 1.5, size.y - 0.02]:
		kit.block("putty", Vector3(size.x - 0.07, 0.035, size.z), on * ShipKit.at(0, y, -size.z / 2.0))
	for y: float in [0.86, 1.22, 1.58]:
		kit.tube("steel", 0.006, [on * Vector3(-size.x / 2.0 + 0.03, y, -0.012), on * Vector3(size.x / 2.0 - 0.03, y, -0.012)], Transform3D.IDENTITY, false, 0.42, 0.45, 6)
	for i in 2:  # Doors under them.
		var door := on * ShipKit.at((i - 0.5) * (size.x - 0.07) / 2.0, 0.42, -0.02)
		kit.plate(["petrol", "bone"][i], Vector2((size.x - 0.1) / 2.0, 0.66), door, 0.018)
		kit.block("steel", Vector3(0.02, 0.12, 0.02), door * ShipKit.at((0.5 - i) * 0.44, 0.12, 0.012), 0.4, 0.5)
	var up := Vector3(-PI / 2.0, 0, 0)
	for i in 3:  # Plates in stacks, bowls and pots.
		for k in 5 - i:
			kit.turned(["cream", "sand", "cream"][i], [Vector2(0.07, 0), Vector2(0.115, 0.012), Vector2(0.11, 0.016), Vector2(0, 0.006)], on * ShipKit.at(-0.42 + i * 0.27, 0.80 + k * 0.014, -0.2, up), 0.5, 0.0, 18)
	kit.turned("oxide", [Vector2(0.13, 0), Vector2(0.14, 0.17), Vector2(0.12, 0.19), Vector2(0.02, 0.21), Vector2(0.02, 0.235), Vector2(0, 0.235)], on * ShipKit.at(0.4, 0.80, -0.2, up), 0.5, 0.0, 20)
	for i in 6:
		_mug(kit, JARS[i], on * ShipKit.at(-0.47 + i * 0.105, 1.158, -0.13 - 0.05 * (i % 2), up))
	kit.turned("steel", [Vector2(0.1, 0), Vector2(0.15, 0.1), Vector2(0.14, 0.1), Vector2(0.09, 0.012), Vector2(0, 0.012)], on * ShipKit.at(0.36, 1.158, -0.2, up), 0.4, 0.5, 20)
	for i in 5:
		var high: float = [0.2, 0.26, 0.16, 0.24, 0.2][i]
		kit.turned(JARS[(i * 3) % JARS.size()], [Vector2(0.075, 0), Vector2(0.075, high), Vector2(0.065, high + 0.02), Vector2(0, high + 0.02)], on * ShipKit.at(-0.43 + i * 0.21, 1.518, -0.18, up), 0.5, 0.0, 16)


## An old music machine with a round top. It only hums.
func _jukebox(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Jukebox")
	var size := block.size
	var on := _front(block, PI)
	var arch := func(wide: float, high: float) -> PackedVector2Array:
		var out := PackedVector2Array([Vector2(-wide / 2.0, 0), Vector2(wide / 2.0, 0)])
		for k in 9:
			var way := Vector2.from_angle(PI * k / 8.0)
			out.append(Vector2(way.x * wide / 2.0, high - wide / 2.0 + way.y * wide / 2.0))
		return out
	kit.prism("umber", arch.call(size.x, size.y), size.z - 0.06, on * ShipKit.at(0, 0, -size.z / 2.0 - 0.03))
	kit.prism("oxide", arch.call(size.x - 0.1, size.y - 0.06), 0.03, on * ShipKit.at(0, 0, -0.045))
	# Glass that glows, round the top and down both sides.
	for part: Array in [["screen", 0.36, 0.42], ["amber", 0.305, 0.34]]:
		var points := PackedVector3Array([Vector3(part[1], 0.5, -0.022)])
		for k in 9:
			var way: Vector2 = Vector2.from_angle(PI * k / 8.0) * part[1]
			points.append(Vector3(way.x, size.y - 0.44 + way.y, -0.022))
		points.append(Vector3(-part[1], 0.5, -0.022))
		for k in points.size() - 1:
			kit._add(WornKit.LAMP, WornKit._tube([points[k], points[k + 1]], 0.014, false, 8), on, part[0], 0.0, 0.0, part[2])
	kit.plate("soot", Vector2(0.5, 0.34), on * ShipKit.at(0, 1.13, -0.03), 0.006, 0.4)
	kit.turned("rubber", [Vector2(0.14, 0), Vector2(0.14, 0.006), Vector2(0, 0.006)], on * ShipKit.at(0, 1.13, -0.024), 0.3, 0.0, 28)
	kit.turned("sand", [Vector2(0.045, 0), Vector2(0.045, 0.004), Vector2(0, 0.004)], on * ShipKit.at(0, 1.13, -0.018), 0.5, 0.0, 16)
	for i in 10:
		kit.block("cream", Vector3(0.036, 0.028, 0.014), on * ShipKit.at(-0.2 + i * 0.0445, 0.87, -0.022), 0.4)
	kit.plate("steel", Vector2(0.56, 0.1), on * ShipKit.at(0, 0.76, -0.03), 0.012)
	kit.stencil("HUMDINGER", on * ShipKit.at(0, 0.76, -0.018), 0.05, "warning")
	kit.vent("sand", Vector2(0.52, 0.5), on * ShipKit.at(0, 0.38, -0.055))


## A big one in a drum, that has been aboard longer than anybody.
func _plant(kit: WornKit) -> void:
	const DRUM := 0.52
	var block: GrayBlock = get_node("Plant")
	var foot := block.transform * ShipKit.at(0, -block.size.y / 2.0, 0)
	var up := foot * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0))
	kit.turned("petrol", [Vector2(0.27, 0), Vector2(0.27, 0.16), Vector2(0.285, 0.17), Vector2(0.285, 0.19), Vector2(0.27, 0.2), Vector2(0.27, 0.36), Vector2(0.285, 0.37), Vector2(0.285, 0.39),
		Vector2(0.27, 0.4), Vector2(0.27, DRUM), Vector2(0.245, DRUM), Vector2(0.245, DRUM - 0.06), Vector2(0, DRUM - 0.06)], up, 0.55, 0.0, 24)
	kit.plate("soot", Vector2(0.34, 0.34), up * ShipKit.at(0, 0, DRUM - 0.055), 0.012, 0.9)
	kit.stencil("BASIL", foot * Transform3D(Basis(Vector3.UP, PI + 0.5), Vector3.ZERO) * ShipKit.at(0, 0.28, 0.276), 0.07)
	var random := RandomNumberGenerator.new()
	random.seed = 12
	for i in 17:
		var turn := i * 2.4
		var high := lerpf(1.32, 0.42, i / 16.0) * random.randf_range(0.92, 1.0)
		var out := lerpf(0.1, 0.3, i / 16.0)
		var way := Vector3(cos(turn), 0, sin(turn))
		var top := Vector3.UP * (DRUM + high * 0.72) + way * out * 0.55
		kit.tube("leaf_dark", 0.008, [foot * (Vector3.UP * (DRUM - 0.06) + way * 0.05), foot * (Vector3.UP * (DRUM + high * 0.4) + way * out * 0.25), foot * top], Transform3D.IDENTITY, true, 0.7, 0.0, 5)
		var long := random.randf_range(0.24, 0.32)
		var along := (way * 0.42 + Vector3.UP * lerpf(0.9, 0.25, i / 16.0)).normalized()
		var across := along.cross(Vector3.UP).normalized()
		var leaf := Transform3D(Basis(across, along, across.cross(along)), top)
		var wide := long * 0.21
		for half: float in [-1.0, 1.0]:  # Folded along its middle.
			var shape: PackedVector2Array = [Vector2(0, 0), Vector2(wide * 0.8, long * 0.28), Vector2(wide, long * 0.5), Vector2(wide * 0.6, long * 0.8), Vector2(0, long)]
			if half < 0.0:
				for k in shape.size():
					shape[k].x *= -1.0
				shape.reverse()
			kit.prism("leaf" if i % 3 else "leaf_dark", shape, 0.004, foot * leaf * Transform3D(Basis(Vector3.UP, half * -0.45), Vector3.ZERO), PackedVector2Array(), 0.8)


## Supper's things: a tray with a rim that holds what's in it, and three who left their mugs.
func _on_table(kit: WornKit) -> void:
	var up := Vector3(-PI / 2.0, 0, 0)
	var block: GrayBlock = get_node("Tray")
	var size := block.size
	var on := block.transform * ShipKit.at(0, -size.y / 2.0, 0)
	kit.block("umber", Vector3(size.x, 0.012, size.z), on * ShipKit.at(0, 0.006, 0))
	for way: float in [-1.0, 1.0]:
		kit.block("umber", Vector3(size.x, 0.045, 0.012), on * ShipKit.at(0, 0.022, way * (size.z / 2.0 - 0.006)))
		kit.block("umber", Vector3(0.012, 0.045, size.z), on * ShipKit.at(way * (size.x / 2.0 - 0.006), 0.022, 0))
	kit.turned("alloy", [Vector2(0.11, 0), Vector2(0.14, 0.12), Vector2(0.145, 0.12), Vector2(0.14, 0.135), Vector2(0.02, 0.16), Vector2(0.02, 0.185), Vector2(0, 0.185)], on * ShipKit.at(-0.4, 0.012, 0, up), 0.42, 0.45, 24)
	for k in 4:
		kit.turned("sand", [Vector2(0.05, 0), Vector2(0.095, 0.045), Vector2(0.088, 0.045), Vector2(0.045, 0.01), Vector2(0, 0.01)], on * ShipKit.at(-0.1, 0.012 + k * 0.02, 0.02, up), 0.5, 0.0, 18)
	for i in 4:
		var high: float = [0.15, 0.12, 0.17, 0.1][i]
		kit.turned(["warning", "olive", "sand", "steel"][i], [Vector2(0.026, 0), Vector2(0.026, high * 0.6), Vector2(0.012, high * 0.8), Vector2(0.012, high), Vector2(0, high)], on * ShipKit.at(0.13 + i * 0.075, 0.012, 0.05 * (i % 2) - 0.03, up), 0.5, 0.0, 12)
	kit.block("paper", Vector3(0.1, 0.09, 0.1), on * ShipKit.at(0.5, 0.057, 0), 0.9)
	for i in 3:
		var mug: GrayBlock = get_node("Mug%d" % (i + 1))
		var foot := mug.transform * ShipKit.at(0, -mug.size.y / 2.0, 0)
		_mug(kit, ["oxide", "petrol", "sand"][i], foot * ShipKit.at(0, 0, 0, up))
		var plate := foot * ShipKit.at(-0.24, 0, 0.02 if i < 2 else -0.02, up)
		kit.turned(["petrol", "oxide", "olive"][i], [Vector2(0.08, 0), Vector2(0.125, 0.009), Vector2(0.12, 0.011), Vector2(0.075, 0.004), Vector2(0, 0.004)], plate, 0.45, 0.0, 22)
	# A game of cards nobody finished, on the low table.
	var low_table: GrayBlock = get_node("LowTable")
	for i in 7:
		kit.block(["paper", "letters", "warning"][i % 3], Vector3(0.055, 0.002, 0.085), low_table.transform * ShipKit.at(-0.27 + 0.03 * i, low_table.size.y / 2.0 + 0.0055 + i * 0.0006, 0.27 - 0.012 * (i % 3), Vector3(0, i * 0.5, 0)), 0.8)
	# Cushions, and a blanket over the back of a couch.
	for i in 2:
		var cushion: GrayBlock = get_node("Cushion%d" % (i + 1))
		var along_x := i == 0
		var face := cushion.transform * ShipKit.at(0, 0, 0, Vector3(0, 0.0 if along_x else -PI / 2.0, 0))
		var tint: String = ["wool", "wool_blue"][i]
		var wide := maxf(cushion.size.x, cushion.size.z)
		for layer: Array in [[1.0, 0.05, 0.04], [0.94, 0.1, 0.05], [0.84, 0.14, 0.06], [0.66, 0.172, 0.06]]:
			kit.prism(tint, WornKit.octagon(Vector2(wide, cushion.size.y) * layer[0], layer[2]), layer[1], face, PackedVector2Array(), 0.9)
	var back: GrayBlock = get_node("CouchAftBack")
	for i in 5:
		var tint: String = ["wool_blue", "wool", "wool_blue", "rug", "wool_blue"][i]
		var wide := 0.13
		var at := -0.55 + i * wide
		kit.block(tint, Vector3(wide, 0.01, back.size.z + 0.02), back.transform * ShipKit.at(at, back.size.y / 2.0 + 0.006, 0), 0.9)
		kit.block(tint, Vector3(wide, 0.4, 0.01), back.transform * ShipKit.at(at, back.size.y / 2.0 - 0.19, -back.size.z / 2.0 - 0.006), 0.9)
		kit.block(tint, Vector3(wide, 0.3, 0.01), back.transform * ShipKit.at(at, back.size.y / 2.0 - 0.14, back.size.z / 2.0 + 0.006), 0.9)


## A target, a board of pictures and notes, six mugs on hooks, a clock and posters.
func _on_walls(kit: WornKit) -> void:
	var fore := flat_wall("fore", wall_at("fore"), -10.0, 10.0, _low, _low + WALL)  # So X is 10 more than the ship's.
	var aft := flat_wall("aft", wall_at("aft"), -10.0, 10.0, _low, _low + WALL)
	var off := V2Panels.DEPTH + 0.012
	var target := fore.at(12.0, 1.74, off)
	kit.prism("umber", WornKit.octagon(Vector2(0.78, 0.78), 0.2), 0.02, target * ShipKit.at(0, 0, 0.01))
	for i in 5:
		kit.turned(["ink", "letters", "warning", "letters", "warning"][i], [Vector2([0.31, 0.27, 0.2, 0.13, 0.05][i], 0), Vector2([0.31, 0.27, 0.2, 0.13, 0.05][i], 0.022 + i * 0.003), Vector2(0, 0.022 + i * 0.003)], target * ShipKit.at(0, 0, 0.012), 0.85, 0.0, 32)
	for dart: Array in [[0.03, 0.06, "petrol"], [-0.12, -0.05, "sand"], [0.36, 0.2, "petrol"]]:  # One missed.
		var at := Vector3(dart[0], dart[1], 0.025)
		kit.tube("steel", 0.004, [target * at, target * (at + Vector3(0, -0.004, 0.03))], Transform3D.IDENTITY, false, 0.42, 0.45, 5)
		kit.tube(dart[2], 0.008, [target * (at + Vector3(0, -0.004, 0.022)), target * (at + Vector3(0, -0.01, 0.045))], Transform3D.IDENTITY, false, 0.6, 0.0, 6)
	# Pictures and notes.
	var board := fore.at(13.75, 1.76, off)
	kit.plate("umber", Vector2(1.5, 0.86), board, 0.025)
	kit.plate("wool", Vector2(1.42, 0.78), board * ShipKit.at(0, 0, 0.025), 0.004, 0.95)
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for i in 11:
		var at := Vector2(-0.56 + (i % 4) * 0.36 + random.randf_range(-0.04, 0.04), 0.24 - (i / 4) * 0.25 + random.randf_range(-0.03, 0.03))
		var place := board * ShipKit.at(at.x, at.y, 0.03 + i * 0.0004, Vector3(0, 0, random.randf_range(-0.13, 0.13)))
		if i in [2, 7, 9]:
			kit.sticker(Vector2(0.27, 0.12), place, "paper", ["RENT IS DUE", "WHO TOOK MY SPOON", "SING QUIETER"][[2, 7, 9].find(i)])
		else:
			var size := Vector2(0.19, 0.15) if i % 2 else Vector2(0.15, 0.19)
			kit.plate("letters", size, place, 0.002, 0.8)
			kit.plate(["navy", "petrol", "oxide", "sand", "olive"][i % 5], size - Vector2(0.026, 0.04), place * ShipKit.at(0, 0.008, 0.002), 0.001, 0.5)
			kit.turned(["sand", "letters", "leaf", "oxide"][i % 4], [Vector2(0.028, 0), Vector2(0.028, 0.001), Vector2(0, 0.001)], place * ShipKit.at(0.015, 0.0, 0.003), 0.6, 0.0, 14)
		kit.turned("warning", [Vector2(0.008, 0), Vector2(0.008, 0.01), Vector2(0, 0.01)], place * ShipKit.at(0, 0.055, 0.002), 0.5, 0.0, 8)
	# A mug for each of six.
	var hooks := fore.at(7.95, 1.78, off)
	kit.plate("umber", Vector2(1.06, 0.12), hooks * ShipKit.at(0, 0.07, 0), 0.01)
	for i in 6:
		var hook := hooks * ShipKit.at(-0.42 + i * 0.168, 0.07, 0.01)
		kit.tube("brass", 0.005, [hook * Vector3.ZERO, hook * Vector3(0, -0.01, 0.024), hook * Vector3(0, 0.01, 0.028)], Transform3D.IDENTITY, true, 0.42, 0.45, 6)
		if i != 4:  # Somebody's drinking.
			_mug(kit, ["oxide", "petrol", "sand", "olive", "navy", "cream"][i], hook * ShipKit.at(-0.05, -0.075, 0.024, Vector3(-PI / 2.0, 0, 0)) * ShipKit.at(0, 0, 0, Vector3(0, 0, -PI / 2.0)), true)
	# To aft: posters on both sides of a clock.
	var clock := aft.at(10.0, 1.95, off)
	kit.turned("gun", [Vector2(0.2, 0), Vector2(0.2, 0.035), Vector2(0.175, 0.035), Vector2(0.175, 0.018), Vector2(0, 0.018)], clock, 0.5, 0.0, 28)
	kit.turned("letters", [Vector2(0.172, 0.018), Vector2(0.172, 0.02), Vector2(0, 0.02)], clock, 0.7, 0.0, 28)
	for i in 12:
		kit.block("ink", Vector3(0.008, 0.024 if i % 3 else 0.04, 0.002), clock * ShipKit.at(0, 0, 0.021, Vector3(0, 0, i * PI / 6.0)) * ShipKit.at(0, 0.142, 0))
	kit.block("ink", Vector3(0.012, 0.09, 0.003), clock * ShipKit.at(0, 0, 0.023, Vector3(0, 0, -1.05)) * ShipKit.at(0, 0.035, 0))
	kit.block("ink", Vector3(0.008, 0.13, 0.003), clock * ShipKit.at(0, 0, 0.025, Vector3(0, 0, 0.9)) * ShipKit.at(0, 0.055, 0))
	_poster(kit, aft.at(9.05, 1.76, off) * ShipKit.at(0, 0, 0, Vector3(0, 0, 0.012)), "navy", "sand", "SEE THE RINGS", true)
	_poster(kit, aft.at(10.95, 1.74, off) * ShipKit.at(0, 0, 0, Vector3(0, 0, -0.02)), "oxide", "letters", "TWO MOONS DINER", false)


## Flat shapes in a thin frame: a world, with a ring or with two moons.
func _poster(kit: WornKit, place: Transform3D, ground: String, world: String, text: String, ringed: bool) -> void:
	const SIZE := Vector2(0.62, 0.86)
	kit.plate("umber", SIZE + Vector2.ONE * 0.04, place, 0.012)
	kit.plate(ground, SIZE, place * ShipKit.at(0, 0, 0.012), 0.002, 0.8)
	var disc := func(radius: float, at: Vector2, tint: String, z: float) -> void:
		kit.turned(tint, [Vector2(radius, 0), Vector2(radius, 0.0015), Vector2(0, 0.0015)], place * ShipKit.at(at.x, at.y, 0.014 + z), 0.8, 0.0, 30)
	disc.call(0.17, Vector2(0, 0.1), world, 0.0)
	disc.call(0.13, Vector2(-0.03, 0.12), "rug" if ringed else "sand", 0.0016)
	if ringed:
		for i in 2:
			kit.block(["letters", "oxide"][i], Vector3(0.56 - i * 0.08, 0.016, 0.002), place * ShipKit.at(0, 0.1 - i * 0.03, 0.0185, Vector3(0, 0, 0.3)), 0.8)
	else:
		disc.call(0.045, Vector2(0.2, 0.31), "letters", 0.0)
		disc.call(0.03, Vector2(-0.22, -0.06), "navy", 0.0)
	kit.sticker(Vector2(0.56, 0.13), place * ShipKit.at(0, -0.32, 0.015), "paper", text)
