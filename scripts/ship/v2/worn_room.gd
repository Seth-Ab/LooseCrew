class_name WornRoom
extends V2Room
## A finished room of the Jerry-Rig v2, dressed with the worn kit (WornKit). Each has a script
## of its own that extends this one and puts its parts on in _dress().
##
## What's solid is still V2Room's blocks and the room's GrayBlocks, and nothing here collides.
## So the dressing keeps to docs/SHIP_V2.md's limits: no more than 12 cm off a wall,
## clear of doorways and rails, and inside a GrayBlock that isn't `drawn`.
## tools/v2_test_rooms.gd measures all of that.
##
## Lights are nodes in the room's scene, or V2View wouldn't find them.

## Where a sign's middle is over the opening of its doorway.
const SIGN_OVER := 0.35
const LETTERS := 0.13
## What's round a doorway's opening: the frame, its collar and a finger of dark.
const DOOR_SIDE := 0.25
## The look of a rail is this thick, just over the rail's own.
const RAIL_LOOK := GripRail.RADIUS + 0.005
const BRACKETS := 1.6
## Rails that hang lower than this under the ceiling have no hangers.
const HANGERS := 1.0
## What a slope or pipes take off the corner under a ceiling.
const SLOPE := 0.26
## A lamp's tray in the ceiling, across and along it, and its tube.
const TRAY := Vector2(0.3, 1.4)
const TRAY_DEEP := 0.06
const CEILING_PLATES := Vector2(0.6, 1.5)
const TUBE := 1.1
## Three pipes in the corner under a ceiling: off the wall and under the ceiling.
const PIPES: Array[Vector2] = [Vector2(0.065, 0.19), Vector2(0.065, 0.075), Vector2(0.185, 0.07)]
const PIPE_TINTS: Array[String] = ["petrol", "oxide", "putty"]
const PIPE := 0.05
## A frame's wide band and the narrow one on it: along the wall, and off it.
const BANDS: Array[Vector2] = [Vector2(0.28, 0.05), Vector2(0.18, 0.08)]


func _ready() -> void:
	super()
	_dress()
	var under := WornKit.new(1)
	_dress_under(under)
	add_child(under.build("Under"))
	# The rails are built after the rooms, from where the rooms' walls and furniture are.
	_dress_rails.call_deferred()


func is_dressed() -> bool:
	return true


## The room's own parts.
func _dress() -> void:
	pass


# --- Walls ---------------------------------------------------------------------------------

## The flat wall at x or z between two places along it and two heights, to put parts on.
## `side` is where it is as seen from the room: "port", "starboard", "fore" or "aft".
static func flat_wall(side: String, at: float, from: float, to: float, low: float, high: float) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	match side:
		"port":
			out.frame = Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(at, low, to))
		"starboard":
			out.frame = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(at, low, from))
		"fore":
			out.frame = Transform3D(Basis.IDENTITY, Vector3(from, low, at))
		"aft":
			out.frame = Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(to, low, at))
	out.length = to - from
	out.height = high - low
	return out


## A ceiling as a wall that faces down: X to the bow and Y to starboard.
static func ceiling_wall(area: Rect2, y: float) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	out.frame = Transform3D(Basis(Vector3.FORWARD, Vector3.RIGHT, Vector3.DOWN), Vector3(area.position.x, y, area.end.y))
	out.length = area.size.y
	out.height = area.size.x
	return out


## Plates that lie flat, for behind a rail or a ladder, where fingers need the room.
static func flat_plates(kit: WornKit, on: ShipKit.Wall, tints: Array[String], size := 1.2, backed := true) -> void:
	const DEPTH := 0.015
	if backed:
		backing(kit, on)
	var count := maxi(1, roundi(on.length / size))
	var wide := on.length / count
	for i in count:
		var place := on.at((i + 0.5) * wide, on.height / 2.0)
		var plate := Vector2(wide, on.height) - Vector2.ONE * WornKit.GAP
		kit.plate(tints[i % tints.size()], plate, place, DEPTH)
		kit.bolts(place * ShipKit.at(0, 0, DEPTH), plate, 0.035, 0.009)


## A flat piece of any convex shape, for a floor, ceiling or sloped wall that isn't a rectangle.
## `corners` lie in one plane, and it faces `out`, `deep` thick, with half a gap round it.
static func piece(kit: WornKit, tint: String, corners: PackedVector3Array, out: Vector3, deep := 0.03, gap := WornKit.GAP) -> void:
	var x := corners[0].direction_to(corners[1])
	var place := Transform3D(Basis(x, out.cross(x), out).orthonormalized(), corners[0])
	var flat := PackedVector2Array()
	for corner in corners:
		var at := place.affine_inverse() * corner
		flat.append(Vector2(at.x, at.y))
	var area := 0.0
	for i in flat.size():
		area += flat[i].cross(flat[(i + 1) % flat.size()])
	if area < 0.0:
		flat.reverse()
	for shape in Geometry2D.offset_polygon(flat, -gap / 2.0, Geometry2D.JOIN_MITER) if gap > 0.0 else [flat]:
		area = 0.0
		for i in shape.size():
			area += shape[i].cross(shape[(i + 1) % shape.size()])
		if area < 0.0:
			shape.reverse()
		if absf(area) > 0.004:
			kit.prism(tint, shape, deep, place * ShipKit.at(0, 0, deep / 2.0))


## A bent or closed line moved sideways by `off`, its corners still sharp: `to` is a place on that side.
static func beside(line: PackedVector2Array, off: float, to: Vector2, closed := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := line.size()
	var side := func(i: int) -> Vector2:
		var way := line[posmod(i, count)].direction_to(line[posmod(i + 1, count)]).orthogonal()
		return way if way.dot(to - line[posmod(i, count)]) > 0.0 else -way
	for i in count:
		var before: Vector2 = side.call(i - 1 if closed or i > 0 else i)
		var after: Vector2 = side.call(i if closed or i < count - 1 else i - 1)
		out.append(line[i] + (before + after) * off / (1.0 + before.dot(after)))
	return out


## The dark behind and between plates.
static func backing(kit: WornKit, on: ShipKit.Wall) -> void:
	kit.plate("soot", Vector2(on.length, on.height), on.at(on.length / 2.0, on.height / 2.0, -0.01), 0.008, 0.8)


## What's left of a stretch of wall beside some others.
static func between(fore: float, aft: float, taken: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var from := fore
	taken.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for one in taken:
		if one.x >= aft or one.y <= from:
			continue
		if one.x > from + 0.02:
			out.append(Vector2(from, one.x))
		from = one.y
	if aft > from + 0.02:
		out.append(Vector2(from, aft))
	return out


## The room inside its walls, for one with four of them.
func inner() -> Rect2:
	var out := Rect2(V2Layout.outline(room)[0], Vector2.ZERO)
	for point in V2Layout.outline(room):
		out = out.expand(point)
	return out.grow(-V2Layout.HALF_WALL)


## Where its walls are, for flat_wall().
func wall_at(side: String) -> float:
	var area := inner()
	return {"port": area.position.x, "starboard": area.end.x, "fore": area.position.y, "aft": area.end.y}[side]


## The framed doorways in one wall, as where their columns start and end along it.
func door_spans(side: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var on_side := side in ["port", "starboard"]
	for door in V2Layout.doorways(room):
		var off: float = absf((door.at.x if on_side else door.at.y) - wall_at(side))
		if not door.open and off < V2Layout.HALF_WALL + 0.02:
			var middle: float = door.at.y if on_side else door.at.x
			out.append(Vector2(middle - door.width / 2.0 - DOOR_SIDE, middle + door.width / 2.0 + DOOR_SIDE))
	return out


## The slope in the corner between a wall and the ceiling, SLOPE off each, as a wall of its own.
static func slope_wall(on: ShipKit.Wall) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	var x := on.frame.basis.x
	var up := on.frame.basis.y
	var into := on.frame.basis.z
	out.frame = Transform3D(Basis(x, (up + into).normalized(), (into - up).normalized()), on.at(0, on.height - SLOPE).origin)
	out.length = on.length
	out.height = SLOPE * sqrt(2.0)
	return out


## Three pipes in front of the dark, in the corner between a wall and the ceiling.
static func pipes(kit: WornKit, on: ShipKit.Wall) -> void:
	backing(kit, _strip(on, on.height - SLOPE, on.height))
	for i in PIPES.size():
		var y := on.height - PIPES[i].y
		kit.duct([on.at(0, y, PIPES[i].x).origin, on.at(on.length, y, PIPES[i].x).origin], PIPE, PIPE_TINTS[i])


## The part of a wall between two heights on it.
static func _strip(on: ShipKit.Wall, low: float, high: float) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	out.frame = on.at(0, low)
	out.length = on.length
	out.height = high - low
	return out


## A shallow frame up a wall as high as the room, round the corner under the ceiling and
## `reach` out along that. Nobody bumps into it.
## `slope` is what's cut off the corner, and it starts `foot` over the wall's lower end.
static func frame(kit: WornKit, on: ShipKit.Wall, x: float, reach: float, slope := SLOPE, foot := 0.0) -> void:
	var into := on.frame.basis.z
	var place := Transform3D(Basis(into, Vector3.UP, into.cross(Vector3.UP)), on.at(x, 0).origin)
	var top := on.height
	var d0 := BANDS[0].y
	var d1 := BANDS[1].y
	var c0 := slope + d0 * (sqrt(2.0) - 1.0)
	var c1 := slope + d1 * (sqrt(2.0) - 1.0)
	# Wide base band from wall/ceiling out to d0, then narrow cap band strictly from d0 to d1.
	if foot < top - c0:
		kit.prism("gun", [Vector2(0, foot), Vector2(d0, foot), Vector2(d0, top - c0), Vector2(0, top - c0)], BANDS[0].x, place)
	kit.prism("gun", [Vector2(0, top - c0), Vector2(d0, top - c0), Vector2(c0, top - d0), Vector2(c0, top), Vector2(0, top)], BANDS[0].x, place)
	kit.prism("gun", [Vector2(c0, top - d0), Vector2(reach, top - d0), Vector2(reach, top), Vector2(c0, top)], BANDS[0].x, place)
	if foot < top - c1:
		kit.prism("gun", [Vector2(d0, foot), Vector2(d1, foot), Vector2(d1, top - c1), Vector2(d0, top - c0)], BANDS[1].x, place)
	kit.prism("gun", [Vector2(d0, top - c0), Vector2(d1, top - c1), Vector2(c1, top - d1), Vector2(c0, top - d0)], BANDS[1].x, place)
	kit.prism("gun", [Vector2(c0, top - d0), Vector2(c1, top - d1), Vector2(reach, top - d1), Vector2(reach, top - d0)], BANDS[1].x, place)
	if foot > 0.0:
		return
	for i in 5:
		for side: float in [-1.0, 1.0]:
			kit.bolt(on.at(x + side * 0.115, 0.3 + i * (top - slope - 0.54) / 4.0, d0), 0.012)
	if reach > d1 + 0.01:
		kit.plate("gun", Vector2(reach - d1, BANDS[0].x), place * ShipKit.at((d1 + reach) / 2.0, 0, 0, Vector3(-PI / 2.0, 0, 0)), 0.012)


## Plates over a ceiling, but for the trays of its lamps, which are centered on `trays` (x, z).
## They run along the ship, or `across` it. Few vents and wires: it's far off and costs the same.
static func ceiling(kit: WornKit, area: Rect2, y: float, trays: Array[Vector2], mix: Dictionary, across := false) -> void:
	var half := (Vector2(TRAY.y, TRAY.x) if across else TRAY) / 2.0
	var rows: Array[Vector2] = []
	for tray in trays:
		var row := Vector2(tray.y - half.y, tray.y + half.y)
		if row not in rows:
			rows.append(row)
	for free in between(area.position.y, area.end.y, rows.duplicate()):
		kit.plates(ceiling_wall(Rect2(area.position.x, free.x, area.size.x, free.y - free.x), y), 0.1, mix, Rect2(), CEILING_PLATES)
	for row in rows:
		var taken: Array[Vector2] = []
		for tray in trays:
			if is_equal_approx(tray.y - half.y, row.x):
				taken.append(Vector2(tray.x - half.x, tray.x + half.x))
		for free in between(area.position.x, area.end.x, taken):
			kit.plates(ceiling_wall(Rect2(free.x, row.x, free.y - free.x, row.y - row.x), y), 0.0, mix)


## A tube lamp in a tray over the ceiling, whose face is at `at`. A lit one needs a light in the
## room's scene.
static func lamp_tray(kit: WornKit, at: Vector3, lit: bool, across := false) -> void:
	var place := ShipKit.at(at.x, at.y, at.z, Vector3(0, PI / 2.0 if across else 0.0, 0))
	var size := Vector2(TRAY.y, TRAY.x) if across else TRAY
	backing(kit, ceiling_wall(Rect2(Vector2(at.x, at.z) - size / 2.0, size), at.y + TRAY_DEEP))
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.012, TRAY_DEEP + 0.03, TRAY.y), place * ShipKit.at(side * (TRAY.x / 2.0 - 0.006), TRAY_DEEP / 2.0 - 0.015, 0))
		kit.block("gun", Vector3(TRAY.x - 0.024, TRAY_DEEP + 0.03, 0.012), place * ShipKit.at(0, TRAY_DEEP / 2.0 - 0.015, side * (TRAY.y / 2.0 - 0.006)))
	kit.tube_lamp(place * ShipKit.at(0, TRAY_DEEP, 0, Vector3(PI / 2.0, PI / 2.0, 0)), TUBE, "amber", lit)


## A grating with the dark under it, or what's outside shows between its frames.
static func grated(kit: WornKit, area: Rect2, y: float) -> void:
	kit.grating(area, y)
	kit.plate("soot", area.size, ShipKit.at(area.get_center().x, y - 0.05, area.get_center().y, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.8)


## Flat deck plates, where hands and eyes don't want a grating.
static func flat_deck(kit: WornKit, area: Rect2, y: float, count := 1) -> void:
	var size := Vector2(area.size.x, area.size.y / count)
	for i in count:
		var place := ShipKit.at(area.get_center().x, y - 0.03, area.position.y + (i + 0.5) * size.y, Vector3(-PI / 2.0, 0, 0))
		kit.plate("deck", size - Vector2.ONE * WornKit.GAP, place, 0.03, 0.5)
		kit.bolts(place * ShipKit.at(0, 0, 0.03), size, 0.08, 0.014)
	kit.plate("soot", area.size, ShipKit.at(area.get_center().x, y - 0.05, area.get_center().y, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.8)


## Round the end of a wall beside an edge over the hold. `at` is its corner (x, z), and `way`
## where the rest of it is from there. A rail that `ends_in` it has room for a hand all the way.
func _end_post(kit: WornKit, at: Vector2, way: Vector2, ends_in: bool) -> void:
	const SKIN := 0.012
	const HAND := 0.09
	const CLEAR := 0.0003
	var skin := -SKIN if ends_in else CLEAR
	var low := V2Layout.floor_y(room)
	var high := V2Layout.top_y(room)
	var rail: float = low + V2Layout.data.railing.height + V2Rails.ON_RAILING
	var far := at + way * (V2Layout.HALF_WALL + SKIN)
	for part: Array in [[low, rail - HAND, skin], [rail - HAND, rail + HAND, HAND if ends_in else skin], [rail + HAND, high, skin]]:
		var from := at + Vector2(way.x * part[2], way.y * CLEAR)
		var size := (far - from).abs()
		var middle := (far + from) / 2.0
		kit.block("gun", Vector3(size.x, part[1] - part[0], size.y), ShipKit.at(middle.x, (part[0] + part[1]) / 2.0, middle.y))


## A lamp that's dark until the alarm light it belongs to comes on, which shows and hides it.
func _alarm_lenses() -> void:
	for light: Light3D in find_children("AlarmLight*", "Light3D", false):
		var kit := WornKit.new(5)
		kit.bulkhead_lamp(ShipKit.at(0, V2Layout.top_y(room) + 0.05 - light.position.y, 0, Vector3(PI / 2.0, 0, 0)), "failed", true, 0.06)
		var lens := kit.build("Lens")
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.add_child(lens)


## Under a deck's edges, where it meets the walls: dark, or the next room shows through.
## Sits 15 mm below the floor so it never overlaps doorway sills or deck plates, with a
## horizontal shelf that seals the 8 mm deck gap at every wall, doorway and open passage.
func _dress_under(kit: WornKit) -> void:
	const DEEP := 0.08
	const DROP := 0.015
	var low := V2Layout.floor_y(room) - DEEP
	var high := DEEP - DROP
	for wall in wall_count():
		if _is_nose(wall):
			continue
		var faces := wall_faces(wall)
		var out := Vector3(faces.x, 0, faces.y)
		var length := wall_length(wall)
		var at := V2Layout.outline(room)[wall].lerp(V2Layout.outline(room)[(wall + 1) % wall_count()], 0.5)
		var inset := V2Layout.HALF_WALL if not _is_open(wall) else 0.0
		var place := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), Vector3(at.x, low + high / 2.0, at.y) + out * inset)
		kit.plate("soot", Vector2(length, high), place * ShipKit.at(0, 0, -0.016), 0.01, 0.8)
		var shelf := Transform3D(Basis(Vector3.UP.cross(out), -out, Vector3.UP), Vector3(at.x, V2Layout.floor_y(room) - DROP - 0.01, at.y) + out * inset)
		kit.plate("soot", Vector2(length, 0.2), shelf, 0.01, 0.8)


## Whether a whole side of the room is one opening into the next passage.
func _is_open(wall: int) -> bool:
	return V2Layout.doorways(room).any(func(door: Dictionary) -> bool:
		var on := to_wall(wall, door.at, 0.0)
		return door.open and absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall))


# --- Doorways ---------------------------------------------------------------------------------

## The frame, the floor under the door and the sign of each doorway, and the plates over it up
## to `top`. Where passages meet there's nothing: a direction board nearby says what's that way.
func _dress_doorways(kit: WornKit, top: float) -> void:
	for door in V2Layout.doorways(room):
		var into := Vector3.ZERO
		for wall in wall_count():
			var on := to_wall(wall, door.at, 0.0)
			if absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall):
				into = Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
		var at := Vector3(door.at.x, V2Layout.floor_y(room), door.at.y)
		if door.open:
			continue
		var place := Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), at + into * V2Layout.HALF_WALL)
		var clear := Vector2(door.width, door.height)
		var column := clear.x + 2.0 * DOOR_SIDE
		# Dark behind the frame, inset from the opening so it never overlaps the orange lining.
		const INSET := 0.04
		var side_w := DOOR_SIDE - INSET
		for side: float in [-1.0, 1.0]:
			kit.plate("soot", Vector2(side_w, clear.y + INSET), place * ShipKit.at(side * (clear.x / 2.0 + INSET + side_w / 2.0), (clear.y + INSET) / 2.0, -0.01), 0.008, 0.8)
		if top > clear.y + INSET + 0.01:
			kit.plate("soot", Vector2(column, top - clear.y - INSET), place * ShipKit.at(0, (top + clear.y + INSET) / 2.0, -0.01), 0.008, 0.8)
		kit.door_frame(clear, place, V2Layout.HALF_WALL)
		kit.plate("deck_dark", Vector2(clear.x, V2Layout.HALF_WALL), place * ShipKit.at(0, -0.01, -V2Layout.HALF_WALL / 2.0, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.5)
		var over := top - clear.y - DOOR_SIDE
		if over > 0.2:
			var board := Vector2(column, over) - Vector2.ONE * WornKit.GAP
			var on_wall := place * ShipKit.at(0, top - over / 2.0, 0)
			kit.plate("ash", board, on_wall, 0.02, 0.85)  # Dull: a lamp's glare hides letters.
			kit.bolts(on_wall * ShipKit.at(0, 0, 0.02), board, 0.04, 0.011)
			_sign(kit, V2Layout.title(door.to), on_wall * ShipKit.at(0, 0, 0.02), column - 0.12, minf(WornKit.SIGN_HIGH, over - 0.02))
		else:
			_sign_on_slope(kit, V2Layout.title(door.to), at, into, column)


## A board with the sign over the doorways to `to`, where the wall's panels stop at the frame but
## the wall goes on.
func _sign_boards(kit: WornKit, to: String) -> void:
	for door in V2Layout.doorways(room):
		if door.to != to:
			continue
		for wall in wall_count():
			var on := to_wall(wall, door.at, 0.0)
			if absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall):
				var into := Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
				var at := Vector3(door.at.x, V2Layout.floor_y(room) + door.height + DOOR_SIDE + 0.24, door.at.y)
				var board := Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), at + into * V2Layout.HALF_WALL)
				kit.plate("ash", Vector2(door.width + 2.0 * DOOR_SIDE - WornKit.GAP, 0.44), board, 0.02, 0.85)
				_sign(kit, V2Layout.title(to), board * ShipKit.at(0, 0, 0.02), 1.15)


## Dark behind all of a slope, also under the frames across it, and a strip along its foot, where
## the wall's panels end.
func slope_seams(kit: WornKit) -> void:
	for slope: Dictionary in slopes():
		var face := slope_face(slope, slope.from, slope.to)
		kit.plate("soot", Vector2(face.length, face.height), face.at(face.length / 2.0, face.height / 2.0, -0.014), 0.008, 0.8)
		kit.tube("gun", 0.032, [face.at(0.0, 0.0, 0.01).origin, face.at(face.length, 0.0, 0.01).origin], Transform3D.IDENTITY, false, 0.55, 0.0, 8)


## Where a slope comes down to the frame, the door sign sits near its foot, standing a little
## less off the slope so it keeps inside the 12 cm reach limit.
func _sign_on_slope(kit: WornKit, text: String, at: Vector3, into: Vector3, wide: float) -> void:
	for slope: Dictionary in slopes():
		var along := at.x if slope.wall in ["fore", "aft"] else at.z
		var face := slope_face(slope, along, along)
		if face.frame.basis.z.dot(into) > 0.5 and along > slope.from and along < slope.to:
			var place := face.at(0, WornKit.SIGN_HIGH / 2.0 + 0.04, V2Panels.DEPTH + 0.012)
			_sign(kit, text, place, wide - 0.16, WornKit.SIGN_HIGH, 0.016)


## A lit door sign, sized to its text within `width`, and recorded for tests.
func _sign(kit: WornKit, text: String, place: Transform3D, width: float, high := WornKit.SIGN_HIGH, off := WornKit.SIGN_OFF) -> void:
	var wide := clampf(WornKit.sign_width(text), 0.72, minf(width, 1.8))
	kit.door_sign(text, place, wide, high, off)
	signs.append({"text": text, "at": place.origin})


## A board that points the way, where passages meet: a row for each of up to three places. A row
## is a room's id, or a name of its own, and whether it's to the right of whoever stands before
## the board. `at` is the board's middle on the wall, facing out.
static func direction_board(kit: WornKit, at: Transform3D, rows: Array) -> void:
	const ROW := 0.21
	var size := Vector2(0.98, rows.size() * ROW + 0.08)
	kit.plate("gun", size + Vector2.ONE * 0.08, at, 0.022)
	kit.plate("umber", size, at * ShipKit.at(0, 0, 0.022), 0.008)
	kit.bolts(at * ShipKit.at(0, 0, 0.030), size + Vector2.ONE * 0.04, 0.02, 0.008)
	for i in rows.size():
		var place: String = rows[i][0]
		var title := V2Layout.title(place) if place in V2Layout.rooms() else place
		kit.name_plate("%s ->" % title if rows[i][1] else "<- %s" % title,
			at * ShipKit.at(0, ((rows.size() - 1) / 2.0 - i) * ROW, 0.032), 0.88, "petrol")


# --- Rails ---------------------------------------------------------------------------------------

## The worn look round the part of every rail that's in this room, with brackets to the wall. A
## railing has the one on top of it already (V2Room).
func _dress_rails() -> void:
	var rails := get_node_or_null("../../Rails")
	if rails == null:
		return  # The room by itself.
	var kit := WornKit.new(room.hash() % 1000)
	var exact := V2Layout.outline(room)
	var outline := Geometry2D.offset_polygon(exact, 0.01)[0]
	for rail: GripRail in rails.get_children():
		if not rail.visible or rail.ring_radius > 0.0 or rail.name.contains("Railing"):
			continue
		var half := rail.axis() * rail.length / 2.0
		var raw_from := rail.position - half
		var raw_to := rail.position + half
		var ends := PackedVector2Array([_flat(raw_from), _flat(raw_to)])
		var upright := absf(rail.axis().y) > 0.9
		var from := raw_from
		var to := raw_to
		if upright:
			if V2Layout.tall_at(ends[0]) != "" and not V2Layout.is_tall(room):
				continue  # The tall room it stands in draws all of it.
			if not Geometry2D.is_point_in_polygon(ends[0], outline) or from.y > V2Layout.top_y(room) or to.y < V2Layout.floor_y(room):
				continue
		else:
			var inside := Geometry2D.intersect_polyline_with_polygon(ends, exact)
			if inside.is_empty() or from.y > V2Layout.top_y(room) or from.y < V2Layout.floor_y(room):
				continue
			from = Vector3(inside[0][0].x, from.y, inside[0][0].y)
			to = Vector3(inside[0][-1].x, to.y, inside[0][-1].y)
		if from.distance_to(to) < 0.1:
			continue
		if upright:  # A ladder goes on to the next deck.
			var low := V2Layout.floor_y(room)
			var high := V2Layout.top_y(room) + SLAB
			from.y = clampf(from.y, low, high)
			to.y = clampf(to.y, low, high)
		var dir := from.direction_to(to)
		var draw_from := from - dir * 0.004 if from.distance_to(raw_from) < 0.002 else from
		var draw_to := to + dir * 0.004 if to.distance_to(raw_to) < 0.002 else to
		kit.grab_rail([draw_from, draw_to], RAIL_LOOK, false)
		if rail.rungs == 0:
			_brackets(kit, from, to)
		for i in rail.rungs:
			var on := rail.position - half + rail.axis() * (rail.rung_start + i * rail.rung_spacing)
			if on.y > from.y and on.y < to.y:
				kit.tube("iron", GripRail.RUNG_RADIUS + 0.004, [on, on + rail.basis.z * rail.rung_reach], Transform3D.IDENTITY, false, 0.42, 0.45, 10)
	add_child(kit.build("Rails"))


## From the rail to the nearest wall, or up to the ceiling, thin enough for a hand to slide past.
func _brackets(kit: WornKit, from: Vector3, to: Vector3) -> void:
	const NEAR := 0.4
	var middle := (from + to) / 2.0
	var way := Vector3.ZERO
	var off := NEAR
	var top := INF
	for wall in wall_count():
		var out := to_wall(wall, _flat(middle), middle.y)
		if out.x > 0.0 and out.x < wall_length(wall) and out.y < off:
			off = out.y
			way = -Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
			top = _wall_top(wall)
	var under := V2Layout.top_y(room) - middle.y
	if under < off or way == Vector3.ZERO and under < HANGERS and absf(from.y - to.y) < 0.01:
		off = under
		way = Vector3.UP
		top = INF
	if way == Vector3.ZERO:
		return
	var count := maxi(1, roundi(from.distance_to(to) / BRACKETS))
	for i in count + 1:
		var at := from.lerp(to, lerpf(0.06, from.distance_to(to) - 0.06, float(i) / count) / from.distance_to(to))
		if at.y < top:
			kit.tube("iron", 0.012, [at, at + way * off], Transform3D.IDENTITY, false, 0.42, 0.45, 6)


static func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)
