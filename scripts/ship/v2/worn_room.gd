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

## What the signs here say, for tests: {"text", "at"}.
var signs: Array[Dictionary] = []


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
static func flat_plates(kit: WornKit, on: ShipKit.Wall, tints: Array[String], size := 1.2) -> void:
	const DEPTH := 0.015
	backing(kit, on)
	var count := maxi(1, roundi(on.length / size))
	var wide := on.length / count
	for i in count:
		var place := on.at((i + 0.5) * wide, on.height / 2.0)
		var plate := Vector2(wide, on.height) - Vector2.ONE * WornKit.GAP
		kit.plate(tints[i % tints.size()], plate, place, DEPTH)
		kit.bolts(place * ShipKit.at(0, 0, DEPTH), plate, 0.035, 0.009)


## The dark behind and between plates.
static func backing(kit: WornKit, on: ShipKit.Wall) -> void:
	kit.plate("soot", Vector2(on.length, on.height), on.at(on.length / 2.0, on.height / 2.0, -0.01), 0.008, 0.8)


## Under a deck's edges, where it meets the walls: dark, or the next room shows through.
func _dress_under(kit: WornKit) -> void:
	const DEEP := 0.08
	var low := V2Layout.floor_y(room) - DEEP
	for wall in wall_count():
		var faces := wall_faces(wall)
		var out := Vector3(faces.x, 0, faces.y)
		var length := wall_length(wall)
		var at := V2Layout.outline(room)[wall].lerp(V2Layout.outline(room)[(wall + 1) % wall_count()], 0.5)
		var place := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), Vector3(at.x, low + DEEP / 2.0, at.y) + out * (V2Layout.HALF_WALL if not _is_open(wall) else 0.0))
		kit.plate("soot", Vector2(length, DEEP - 0.001), place * ShipKit.at(0, 0, -0.012), 0.01, 0.8)


## Whether a whole side of the room is one opening into the next passage.
func _is_open(wall: int) -> bool:
	return V2Layout.doorways(room).any(func(door: Dictionary) -> bool:
		var on := to_wall(wall, door.at, 0.0)
		return door.open and absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall))


# --- Doorways ---------------------------------------------------------------------------------

## The frame, the floor under the door and the sign of each doorway, and the plates over it up
## to `top`. Where passages meet there's only the name on the floor.
func _dress_doorways(kit: WornKit, top: float) -> void:
	for door in V2Layout.doorways(room):
		var into := Vector3.ZERO
		for wall in wall_count():
			var on := to_wall(wall, door.at, 0.0)
			if absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall):
				into = Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
		var at := Vector3(door.at.x, V2Layout.floor_y(room), door.at.y)
		if door.open:
			_floor_name(kit, V2Layout.title(door.to), at + into * 0.6, into)
			continue
		var place := Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), at + into * V2Layout.HALF_WALL)
		var clear := Vector2(door.width, door.height)
		var column := clear.x + 2.0 * DOOR_SIDE
		# Dark behind the frame, on both sides and over it.
		for side: float in [-1.0, 1.0]:
			kit.plate("soot", Vector2(DOOR_SIDE, clear.y), place * ShipKit.at(side * (clear.x + DOOR_SIDE) / 2.0, clear.y / 2.0, -0.01), 0.008, 0.8)
		kit.plate("soot", Vector2(column, top - clear.y), place * ShipKit.at(0, (top + clear.y) / 2.0, -0.01), 0.008, 0.8)
		kit.door_frame(clear, place, V2Layout.HALF_WALL)
		kit.plate("deck_dark", Vector2(clear.x, V2Layout.HALF_WALL), place * ShipKit.at(0, -0.01, -V2Layout.HALF_WALL / 2.0, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.5)
		var over := top - clear.y - DOOR_SIDE
		if over > 0.2:
			var board := Vector2(column, over) - Vector2.ONE * WornKit.GAP
			var on_wall := place * ShipKit.at(0, top - over / 2.0, 0)
			kit.plate("ash", board, on_wall, 0.02)
			kit.bolts(on_wall * ShipKit.at(0, 0, 0.02), board, 0.04, 0.011)
			_sign(kit, V2Layout.title(door.to), on_wall * ShipKit.at(0, 0, 0.02), column - 0.16)


## Sprayed on, and less worn than the wall: people have to read it.
func _sign(kit: WornKit, text: String, place: Transform3D, width: float) -> void:
	var worn_by := kit.wear
	var rusty_by := kit.rust
	kit.wear = 0.35
	kit.rust = 0.1
	kit.stencil(text.to_upper(), place, minf(LETTERS, width / (text.length() * 0.78)))
	kit.wear = worn_by
	kit.rust = rusty_by
	signs.append({"text": text, "at": place.origin})


func _floor_name(kit: WornKit, text: String, at: Vector3, into: Vector3) -> void:
	_sign(kit, text, Transform3D(Basis((-into).cross(Vector3.UP), -into, Vector3.UP), at), 1.5)


# --- Rails ---------------------------------------------------------------------------------------

## The worn look round the part of every rail that's in this room, with brackets to the wall.
func _dress_rails() -> void:
	var rails := get_node_or_null("../../Rails")
	if rails == null:
		return  # The room by itself.
	var kit := WornKit.new(room.hash() % 1000)
	var outline := Geometry2D.offset_polygon(V2Layout.outline(room), 0.01)[0]
	for rail: GripRail in rails.get_children():
		if not rail.visible or rail.ring_radius > 0.0:
			continue
		var half := rail.axis() * rail.length / 2.0
		var ends := PackedVector2Array([_flat(rail.position - half), _flat(rail.position + half)])
		var upright := absf(rail.axis().y) > 0.9
		var from := rail.position - half
		var to := rail.position + half
		if upright:
			if not Geometry2D.is_point_in_polygon(ends[0], outline) or from.y > V2Layout.top_y(room) or to.y < V2Layout.floor_y(room):
				continue
		else:
			var inside := Geometry2D.intersect_polyline_with_polygon(ends, outline)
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
		kit.grab_rail([from, to], RAIL_LOOK, false)
		if rail.rungs == 0:
			_brackets(kit, from, to)
		for i in rail.rungs:
			var on := rail.position - half + rail.axis() * (rail.rung_start + i * rail.rung_spacing)
			if on.y > from.y and on.y < to.y:
				kit.tube("iron", GripRail.RUNG_RADIUS + 0.004, [on, on + rail.basis.z * rail.rung_reach], Transform3D.IDENTITY, false, 0.42, 0.45, 10)
	add_child(kit.build("Rails"))


## From the rail to the nearest wall or the ceiling, thin enough for a hand to slide past.
func _brackets(kit: WornKit, from: Vector3, to: Vector3) -> void:
	const NEAR := 0.4
	var middle := (from + to) / 2.0
	var way := Vector3.ZERO
	var off := NEAR
	for wall in wall_count():
		var out := to_wall(wall, _flat(middle), middle.y)
		if out.x > 0.0 and out.x < wall_length(wall) and out.y < off:
			off = out.y
			way = -Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
	if V2Layout.top_y(room) - middle.y < off:
		off = V2Layout.top_y(room) - middle.y
		way = Vector3.UP
	if way == Vector3.ZERO:
		return
	var count := maxi(1, roundi(from.distance_to(to) / BRACKETS))
	for i in count + 1:
		var at := from.lerp(to, lerpf(0.06, from.distance_to(to) - 0.06, float(i) / count) / from.distance_to(to))
		kit.tube("iron", 0.012, [at, at + way * off], Transform3D.IDENTITY, false, 0.42, 0.45, 6)


static func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)
