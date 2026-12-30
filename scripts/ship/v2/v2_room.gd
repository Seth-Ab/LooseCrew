class_name V2Room
extends Node3D
## One room of the Jerry-Rig v2, in gray blocks. It builds the room's shell from the layout
## (V2Layout): floor, ceiling and walls with their doorways, windows, signs and railings. The
## room's scene (scenes/ship/v2/) adds the furniture (GrayBlock) and the light.
##
## Every room is closed by itself. A wall between two rooms is two halves, one in each
## room's scene, and both leave the same doorways open. So one room can be rebuilt without
## touching its neighbors, and nothing between two rooms can leak.
##
## The hold and the engine room are two decks tall. The crew deck's rooms round the hold
## have a railing where they look into it, and the observation deck stands in the engine
## room, which has the walls and the ceiling for both.
##
## Everything solid is made of convex blocks, so nothing ends up inside a hollow wall.
## Positions are the ship's, so a room's scene goes at the ship's origin.
##
## A finished room has a script of its own that extends WornRoom. Its walls are the same solid
## blocks, which nobody sees any more, so dressing it never changes where people get to.

## Floors and ceilings are this thick, and walls go this far into them.
const SLAB := 0.25
const FRAME := 0.12
const FRAME_DEPTH := 0.03
const POST_SPACING := 1.6
const GUARD_BAR := 0.06
## The gun's blister, from the wall out: how far, as a share of the way to its end, and how
## wide, as a share of its opening. The last one is the end's inside.
const BLISTER_STEPS: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(0.45, 0.92), Vector2(0.74, 0.68), Vector2(0.9, 0.36)]

@export var room := ""
## Glass in the outer walls: "x" and "z" of its middle on the wall's line, its "width", and
## its "sill" and "top" over the floor.
@export var windows: Array[Dictionary] = []

## The railings this room built, for V2Rails to put a rail on: the two ends of each one's
## top, in the middle of it.
var railings: Array[PackedVector3Array] = []
## What the signs here say, for tests: {"text", "at"}.
var signs: Array[Dictionary] = []

var _kit := ShipKit.new()
var _worn_railings: WornKit  # Null while they're plain.
var _outline: PackedVector2Array
var _floor := 0.0
var _parts: Array[Array] = []  # Per wall: [from, to, kind] along it, see _parts_of().
var _outside: Array[bool] = []  # Per wall: whether there's only space behind it.


func _ready() -> void:
	if not V2Layout.data.rooms.has(room):
		push_error("no room '%s' in the v2 layout" % room)
		return
	_outline = V2Layout.outline(room)
	_floor = V2Layout.floor_y(room)
	for i in _outline.size():
		_outside.append(_is_outside(i))
		_parts.append(_parts_of(i))
	if is_dressed() or _looks_into_dressed():
		_worn_railings = WornKit.new(room.hash() % 1000)
	_floor_and_ceiling()
	for i in _outline.size():
		_wall(i)
	var worn_signs: WornKit
	if not is_dressed():
		worn_signs = WornKit.new(room.hash() % 1000 + 7)
		worn_signs.tidy()
		for door in V2Layout.doorways(room):
			_door_signs(door, worn_signs)
	for slope in slopes():
		_solid_slope(slope)
	for guard: Dictionary in V2Layout.data.railing.guards:
		if guard.room == room:
			_railing(Vector2(guard.x, guard.z0), Vector2(guard.x, guard.z1))
	if room in V2Layout.data.blister.rooms:
		_blister()
	if room == V2Layout.data.nose.room:
		_nose()
	if room == V2Layout.data.catwalks.room:
		_catwalks()
	var shell: GeometryInstance3D = _kit.build("Shell")
	if is_dressed():  # It still keeps the light of other rooms out.
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shell)
	if worn_signs:
		var built := worn_signs.build("Signs")
		if built.mesh.get_surface_count() > 0:
			built.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(built)
		else:
			built.free()
	if _worn_railings and not railings.is_empty():
		add_child(_worn_railings.build("Railings"))


## Whether the room's own script draws its walls, floor, ceiling, frames and signs.
func is_dressed() -> bool:
	return false


# --- For V2Rails ------------------------------------------------------------------------

func wall_count() -> int:
	return _outline.size()


func wall_length(wall: int) -> float:
	return _length(wall)


## The way into the room from a wall, on the plan (x, z).
func wall_faces(wall: int) -> Vector2:
	return _in(wall)


## A place on the plan, as how far along a wall it is and how far into the room from the
## wall's face at height `y`.
func to_wall(wall: int, at: Vector2, y: float) -> Vector2:
	var from := at - _start(wall)
	return Vector2(from.dot(_along(wall)), from.dot(_in(wall)) - _depth(wall, y, false))


func from_wall(wall: int, along: float, into: float, y: float) -> Vector3:
	var at := _beside(wall, along, _depth(wall, y, false) + into)
	return Vector3(at.x, y, at.y)


## The slopes in this room's corners (docs/SHIP_V2.md), as the layout has them.
func slopes() -> Array:
	return V2Layout.data.slopes.filter(func(one: Dictionary) -> bool: return one.room == room)


## A slope's face between two places along its wall: X along it, Y up and Z into the room.
func slope_face(slope: Dictionary, from: float, to: float) -> ShipKit.Wall:
	var out := _slope_foot(slope, from, to)
	var up := out.frame.basis.y
	var into := out.frame.basis.z
	out.frame.basis.y = (up + into).normalized()
	out.frame.basis.z = (into - up).normalized()
	out.height = slope.cut * sqrt(2.0)
	return out


## How far a place is in front of the nearest slope beside it, or INF. With a bit of slack at a
## slope's ends, for what closes them.
func off_slopes(at: Vector3) -> float:
	var off := INF
	for slope: Dictionary in slopes():
		var face := slope_face(slope, slope.from, slope.to)
		var here := face.frame.affine_inverse() * at
		if here.x > -0.04 and here.x < face.length + 0.04 and here.y > -0.01 and here.y < face.height + 0.01:
			off = minf(off, here.z)
	return off


## For V2View: where this room looks down into a tall one, as the two ends of each edge.
func open_edges() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for wall in _parts.size():
		for part: Array in _parts[wall]:
			if part[2] == "open":
				out.append(PackedVector2Array([_beside(wall, part[0], 0.0), _beside(wall, part[1], 0.0)]))
	return out


# --- What the layout says about each wall ----------------------------------------------

func _start(wall: int) -> Vector2:
	return _outline[posmod(wall, _outline.size())]


func _length(wall: int) -> float:
	return _start(wall).distance_to(_start(wall + 1))


func _along(wall: int) -> Vector2:
	return _start(wall).direction_to(_start(wall + 1))


func _in(wall: int) -> Vector2:
	return V2Layout.inward(_along(wall))


## A place on a wall's line, a bit into the room or, below 0, behind the wall.
func _beside(wall: int, along: float, into: float) -> Vector2:
	return _start(wall) + _along(wall) * along + _in(wall) * into


func _is_outside(wall: int) -> bool:
	var length := _length(wall)
	for i in 40:
		var beyond := _beside(wall, length * (i + 0.5) / 40.0, -0.05)
		if V2Layout.room_at(V2Layout.deck(room), beyond) != "" or V2Layout.tall_at(beyond) != "":
			return false
	return true


## A wall in stretches: "wall", "open" where the crew deck looks down into a tall room, or
## "none" where that room has the wall for both decks.
func _parts_of(wall: int) -> Array:
	var length := _length(wall)
	var cuts: Array[float] = [0.0, length]
	for tall: String in V2Layout.tall_rooms():
		for point in V2Layout.outline(tall):
			var along := (point - _start(wall)).dot(_along(wall))
			if absf((point - _start(wall)).dot(_in(wall))) < 0.01 and along > 0.01 and along < length - 0.01:
				cuts.append(along)
	cuts.sort()
	var out := []
	for i in cuts.size() - 1:
		var kind := "wall"
		var middle := (cuts[i] + cuts[i + 1]) / 2.0
		var beyond := _beside(wall, middle, -0.05)
		if V2Layout.deck(room) == "crew" and V2Layout.room_at("crew", beyond) == "":
			if V2Layout.tall_at(beyond) != "":
				kind = "open"
			elif V2Layout.tall_at(_beside(wall, middle, 0.05)) != "":
				kind = "none"
		out.append([cuts[i], cuts[i + 1], kind])
	return out


## How high a wall goes. A tall room's stops at the crew deck, where the rooms up there
## have their own wall or railing: under their floor, or level with it.
func _wall_top(wall: int) -> float:
	if not V2Layout.is_tall(room):
		return V2Layout.top_y(room) + SLAB
	var middle := _length(wall) / 2.0
	if V2Layout.room_at("crew", _beside(wall, middle, -0.05)) == "":
		return V2Layout.top_y(room) + SLAB
	var crew: float = V2Layout.data.floors.crew
	return crew if V2Layout.room_at("crew", _beside(wall, middle, 0.05)) == "" else crew - SLAB


## How far from its line a wall's face is, into the room, or its back, behind it.
func _depth(wall: int, y: float, back: bool) -> float:
	if back:
		return -V2Layout.HALF_WALL if _outside[wall] else 0.0
	return V2Layout.HALF_WALL + (V2Layout.lean(room, y) if _leans(wall) else 0.0)


## Walls across the ship stand straight.
func _leans(wall: int) -> bool:
	return _outside[wall] and absf(_along(wall).y) > 0.1


## Where the faces of two walls meet, at the start of `wall`. Next to an opening, a wall
## goes on to its line.
func _corner(wall: int, y: float, back: bool) -> Vector2:
	var before := posmod(wall - 1, _outline.size())
	if _is_nose(wall) != _is_nose(before):  # It ends at the frame, however far it leans in.
		var on := before if _is_nose(wall) else wall
		var at := _start(on) + _in(on) * _depth(on, y, back)
		return at + _along(on) * (V2Layout.data.nose.z - at.y) / _along(on).y
	var count := _outline.size()
	var next := posmod(wall, count)
	var a := _in(before)
	var b := _in(next)
	var a_depth := _depth(before, y, back) if _parts[before][-1][2] == "wall" else 0.0
	var b_depth := _depth(next, y, back) if _parts[next][0][2] == "wall" else 0.0
	var cross := a.cross(b)
	if absf(cross) < 0.001:
		return _start(next) + b * b_depth
	return _start(next) + Vector2(a_depth * b.y - b_depth * a.y, b_depth * a.x - a_depth * b.x) / cross


# --- Walls -------------------------------------------------------------------------------

func _wall(wall: int) -> void:
	if _is_nose(wall):
		return
	var length := _length(wall)
	var bottom := _floor - SLAB
	var top := _wall_top(wall)
	var holes := _holes_in(wall, top)
	var cuts: Array[float] = [0.0, length]
	for part: Array in _parts[wall]:
		cuts.append(part[1])
	for hole in holes:
		cuts.append_array([hole.from, hole.to])
	cuts.sort()
	for i in cuts.size() - 1:
		var from := cuts[i]
		var to := cuts[i + 1]
		if to - from < 0.001:
			continue
		var middle := (from + to) / 2.0
		if _kind_at(wall, middle) != "wall":
			continue
		var y := bottom
		for hole in holes:  # From the lowest up.
			if hole.from < middle and hole.to > middle:
				_wall_piece(wall, from, to, y, hole.bottom)
				y = hole.top
		_wall_piece(wall, from, to, y, top)
	for hole in holes:
		if hole.glass:
			_pane(wall, hole)
	for part: Array in _parts[wall]:
		if part[2] == "open":
			_open_edge(wall, part[0], part[1])


func _kind_at(wall: int, along: float) -> String:
	for part: Array in _parts[wall]:
		if along >= part[0] and along <= part[1]:
			return part[2]
	return "none"


func _holes_in(wall: int, top: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for door in V2Layout.doorways(room):
		if _is_on(wall, door.at):
			var middle: float = (door.at - _start(wall)).dot(_along(wall))
			out.append({"from": middle - door.width / 2.0, "to": middle + door.width / 2.0, "bottom": _floor - SLAB,
				"top": top if door.open else _floor + door.height, "glass": false})
	for window in windows:
		var at := Vector2(window.x, window.z)
		if _is_on(wall, at):
			var middle := (at - _start(wall)).dot(_along(wall))
			out.append({"from": middle - window.width / 2.0, "to": middle + window.width / 2.0,
				"bottom": _floor + window.sill, "top": _floor + window.top, "glass": true})
	var blister: Dictionary = V2Layout.data.blister
	if room in blister.rooms and _outside[wall] and absf(_along(wall).y) > 0.9:
		var middle: float = absf(blister.z - _start(wall).y)
		out.append({"from": middle - blister.opening / 2.0, "to": middle + blister.opening / 2.0,
			"bottom": _floor - SLAB, "top": top, "glass": false})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.bottom < b.bottom)
	return out


func _is_on(wall: int, at: Vector2) -> bool:
	var along := (at - _start(wall)).dot(_along(wall))
	return absf((at - _start(wall)).dot(_in(wall))) < 0.02 and along > 0.0 and along < _length(wall)


## A stretch of wall between two heights, in blocks that end where it bends, or the wall
## it meets in a corner does.
func _wall_piece(wall: int, from: float, to: float, low: float, high: float) -> void:
	var levels: Array[float] = [low, high]
	if _leans(wall) or _leans(posmod(wall - 1, _outline.size())) or _leans(posmod(wall + 1, _outline.size())):
		for bend: float in [0.0, V2Layout.data.lean.engine_room_below, V2Layout.leans_from(room), V2Layout.top_y(room)]:
			if bend > low + 0.001 and bend < high - 0.001:
				levels.append(bend)
	levels.sort()
	for i in levels.size() - 1:
		if levels[i + 1] - levels[i] > 0.001:
			_prism("wall", _wall_ring(wall, from, to, levels[i]), _wall_ring(wall, from, to, levels[i + 1]))


## The four corners of a stretch of wall at a height, or under the ceiling if that's lower.
func _wall_ring(wall: int, from: float, to: float, y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for corner: Array in [[from, true], [to, true], [to, false], [from, false]]:
		var along: float = corner[0]
		var here := minf(y, V2Layout.ceiling_y(room, _beside(wall, along, 0.0).y) + SLAB)
		var at: Vector2
		if along < 0.001:
			at = _corner(wall, here, corner[1])
		elif along > _length(wall) - 0.001:
			at = _corner(wall + 1, here, corner[1])
		else:
			at = _beside(wall, along, _depth(wall, here, corner[1]))
		out.append(Vector3(at.x, here, at.y))
	return out


func _pane(wall: int, hole: Dictionary) -> void:
	var rings: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for i in 2:
		for corner: Array in [[hole.from, -0.03], [hole.to, -0.03], [hole.to, 0.03], [hole.from, 0.03]]:
			var at := _beside(wall, corner[0], corner[1])
			rings[i].append(Vector3(at.x, hole.top if i else hole.bottom, at.y))
	_prism("glass", rings[0], rings[1], ShipKit.GLASS)


# --- The bridge's nose ---------------------------------------------------------------------------

const GLASS_THICK := 0.12
const STRUT := 0.1
const PORTAL := 0.345


## Whether a wall is part of the glass nose, which has walls of its own.
func _is_nose(wall: int) -> bool:
	return room == V2Layout.data.nose.room and _start(wall).y < V2Layout.data.nose.z + 0.01 and _start(wall + 1).y < V2Layout.data.nose.z + 0.01


## A point of a ring of the nose, from the sill up, to starboard (1) or to port (-1).
static func nose_at(ring: int, point: int, side: float) -> Vector3:
	var data: Dictionary = V2Layout.data.nose.rings[ring]
	return Vector3(side * data.points[point][0], data.points[point][1], data.z)


## The flat panes of the nose from the inside, each with its corners in order and the way into the room.
static func nose_panes() -> Array:
	var out := []
	for ring: int in [0, 1]:
		for side: float in [-1.0, 1.0]:
			for i: int in [0, 1]:
				var a := nose_at(ring, i, side)
				var b := nose_at(ring + 1, i, side)
				var c := nose_at(ring + 1, i + 1, side)
				var d := nose_at(ring, i + 1, side)
				out.append(PackedVector3Array([a, b, c]))
				out.append(PackedVector3Array([a, c, d]))
		out.append(PackedVector3Array([nose_at(ring, 2, -1), nose_at(ring, 2, 1), nose_at(ring + 1, 2, 1), nose_at(ring + 1, 2, -1)]))
	out.append(PackedVector3Array([nose_at(2, 0, -1), nose_at(2, 0, 1), nose_at(2, 1, 1), nose_at(2, 2, 1), nose_at(2, 2, -1), nose_at(2, 1, -1)]))
	var middle := Vector3(0, 4.6, V2Layout.data.nose.rings[1].z + 0.6)
	return out.map(func(corners: PackedVector3Array) -> Array:
		var into := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
		return [corners, into if into.dot(middle - corners[0]) > 0.0 else -into])


## Where struts run: along every edge between panes that don't lie in one plane, as pairs of points.
static func nose_edges() -> Array:
	var out := []
	for side: float in [-1.0, 1.0]:
		for ring: int in [0, 1]:
			for i: int in [0, 1, 2]:
				out.append([nose_at(ring, i, side), nose_at(ring + 1, i, side)])
			for i: int in [0, 1]:
				out.append([nose_at(ring + 1, i, side), nose_at(ring + 1, i + 1, side)])
		out.append([nose_at(0, 1, side), nose_at(1, 2, side)])
	for ring: int in [1, 2]:
		out.append([nose_at(ring, 2, -1), nose_at(ring, 2, 1)])
	out.append([nose_at(2, 0, -1), nose_at(2, 0, 1)])
	return out


## The heavy frame between the room and its nose, from the pit's floor up and over.
static func portal() -> PackedVector3Array:
	var pit := Vector3(1, 0, 1)
	var up := Vector3.UP * float(V2Layout.data.nose.pit)
	return PackedVector3Array([nose_at(0, 0, -1) * pit + up, nose_at(0, 1, -1), nose_at(0, 2, -1), nose_at(0, 2, 1), nose_at(0, 1, 1), nose_at(0, 0, 1) * pit + up])


## Floor, steps, the panels under the sill, and the glass.
func _nose() -> void:
	var data: Dictionary = V2Layout.data.nose
	var pit: float = data.pit
	var low := pit - SLAB
	for ring: int in [0, 1]:
		var rings: Array[PackedVector3Array] = []
		for y: float in [low, pit]:
			var corners := PackedVector3Array()
			for at: Vector3 in [nose_at(ring, 0, -1), nose_at(ring, 0, 1), nose_at(ring + 1, 0, 1), nose_at(ring + 1, 0, -1)]:
				corners.append(Vector3(at.x + signf(at.x) * V2Layout.HALF_WALL, y, at.z - (V2Layout.HALF_WALL if at.z < data.rings[2].z + 0.1 else 0.0)))
			rings.append(corners)
		_prism("floor", rings[0], rings[1])
		for side: float in [-1.0, 1.0]:
			_nose_wall(nose_at(ring, 0, side), nose_at(ring + 1, 0, side), low)
	_nose_wall(nose_at(2, 0, -1), nose_at(2, 0, 1), low)
	var edge := absf(nose_at(0, 0, 1).x) + V2Layout.HALF_WALL
	_box("wall", Vector3(-edge, low, data.z), Vector3(edge, _floor - SLAB, data.z + 0.06))
	var steps: Dictionary = data.steps  # Solid as a ramp under the steps' edges.
	_prism("floor", PackedVector3Array([Vector3(steps.x0, pit, data.z), Vector3(steps.x1, pit, data.z), Vector3(steps.x1, pit, steps.z), Vector3(steps.x0, pit, steps.z)]),
		PackedVector3Array([Vector3(steps.x0, _floor, data.z), Vector3(steps.x1, _floor, data.z), Vector3(steps.x1, pit, steps.z), Vector3(steps.x0, pit, steps.z)]))
	for pane: Array in nose_panes():
		var outer := PackedVector3Array()
		for corner: Vector3 in pane[0]:
			outer.append(corner - pane[1] * GLASS_THICK)
		_prism("glass", pane[0], outer, ShipKit.GLASS)
	for edge_of: Array in nose_edges():
		_nose_bar(edge_of[0], edge_of[1], STRUT)
	var over := portal()
	for i in over.size() - 1:
		_nose_bar(over[i], over[i + 1], PORTAL)


## A panel from the pit's floor to the sill.
func _nose_wall(a: Vector3, b: Vector3, low: float) -> void:
	var out := (b - a).cross(Vector3.UP).normalized()
	if out.dot(Vector3(0, a.y, V2Layout.data.nose.rings[1].z + 0.6) - a) > 0.0:
		out = -out
	var rings: Array[PackedVector3Array] = []
	for y: float in [low, a.y]:
		var ring := PackedVector3Array()
		for at: Vector3 in [a, b, b + out * V2Layout.HALF_WALL, a + out * V2Layout.HALF_WALL]:
			ring.append(Vector3(at.x, y, at.z))
		rings.append(ring)
	_prism("wall", rings[0], rings[1])


## A solid square bar from one point to another, as long as it takes to close the corner there.
func _nose_bar(a: Vector3, b: Vector3, thick: float) -> void:
	var y := a.direction_to(b)
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var place := Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
	var size := Vector3(thick, a.distance_to(b) + thick * 0.4, thick)
	_kit.block("frame", size, place, 0.005)
	_kit.solid(size, place)


# --- Catwalks ---------------------------------------------------------------------------------------

func _catwalks() -> void:
	var data: Dictionary = V2Layout.data.catwalks
	for corners: Array in data.floors:
		var rings: Array[PackedVector3Array] = []
		for y: float in [_floor - data.thick, _floor]:
			var ring := PackedVector3Array()
			for at: Array in corners:
				ring.append(Vector3(at[0], y, at[1]))
			rings.append(ring)
		_prism("floor", rings[0], rings[1])
	var ends: Array[Vector2] = []
	for line: Array in data.railings:
		var a := Vector2(line[0][0], line[0][1])
		var b := Vector2(line[1][0], line[1][1])
		if ends.has(b) and not ends.has(a):  # One post where two meet.
			var turned := a
			a = b
			b = turned
		_railing(a, b, not ends.has(a))
		ends.append_array([a, b])


# --- Slopes -----------------------------------------------------------------------------------

## The flat wall behind a slope, from its lower edge up.
func _slope_foot(slope: Dictionary, from: float, to: float) -> ShipKit.Wall:
	var low := V2Layout.top_y(room) - float(slope.cut)
	var line := 0.0
	var on_side: bool = slope.wall in ["port", "starboard"]
	var first: bool = slope.wall in ["port", "fore"]
	line = INF if first else -INF
	for point in _outline:
		var at := point.x if on_side else point.y
		line = minf(line, at) if first else maxf(line, at)
	line += V2Layout.HALF_WALL * (1.0 if first else -1.0)
	return WornRoom.flat_wall(slope.wall, line, from, to, low, low + slope.cut)


## A solid wedge in the corner. A mitred end meets the one on the next wall.
func _solid_slope(slope: Dictionary) -> void:
	var ends: Array[PackedVector3Array] = []
	for end: Array in [[slope.from, slope.mitre_from], [slope.to, -slope.mitre_to]]:
		var ring := PackedVector3Array()
		var points: Array[Vector2] = [Vector2(0, 0), Vector2(0, slope.cut), Vector2(slope.cut, slope.cut)]
		for point in points:  # Off the wall, and up it.
			var along: float = end[0] + end[1] * point.x
			ring.append(_slope_foot(slope, along, along).at(0, point.y, point.x).origin)
		ends.append(ring)
	_prism("wall", ends[0], ends[1])


# --- Railings ------------------------------------------------------------------------------

## The crew deck's edge over a tall room. Where that room has no wall below it, the floor
## goes on a little, for the railing to stand on.
func _open_edge(wall: int, from: float, to: float) -> void:
	var a := _beside(wall, from, 0.0)
	var b := _beside(wall, to, 0.0)
	var middle := (from + to) / 2.0
	if V2Layout.tall_at(_beside(wall, middle, 0.05)) != "":
		_box("floor", Vector3(minf(a.x, b.x), _floor - 2.0 * SLAB, a.y), Vector3(maxf(a.x, b.x), _floor, a.y + 0.1))
	if room == V2Layout.data.catwalks.room:
		return  # Its railings go round the catwalks, which start here.
	var gap: Dictionary = V2Layout.data.railing.gap
	if absf(a.y - gap.z) < 0.01 and absf(b.y - gap.z) < 0.01:
		var left := minf(a.x, b.x)
		var right := maxf(a.x, b.x)
		if gap.x0 > left + 0.01:
			_railing(Vector2(left, a.y), Vector2(gap.x0, a.y))
		if gap.x1 < right - 0.01:
			_railing(Vector2(gap.x1, a.y), Vector2(right, a.y))
	else:
		_railing(a, b)


## Whether an edge here is over a tall room that's finished, so that its railing is part of that.
func _looks_into_dressed() -> bool:
	for edge in open_edges():
		var middle := (edge[0] + edge[1]) / 2.0
		var tall := V2Layout.tall_at(middle - V2Layout.inward(edge[0].direction_to(edge[1])) * 0.05)
		if get_parent().get_children().any(func(one: Node) -> bool: return one is V2Room and one.room == tall and one.is_dressed()):
			return true
	return false


## Bars between posts, with room for a hand, a line or a small thing between them. Not `first` where
## the last one's post already stands at `a`.
func _railing(a: Vector2, b: Vector2, first := true) -> void:
	var height: float = V2Layout.data.railing.height
	var length := a.distance_to(b)
	var middle := (a + b) / 2.0
	var turn := Vector3(0, -(b - a).angle(), 0)
	var place := func(along: float, y: float) -> Transform3D:
		var at := middle + (b - a).normalized() * along
		return ShipKit.at(at.x, _floor + y, at.y, turn)
	for bar: Array in [[height - 0.04, 0.08], [height * 0.62, GUARD_BAR], [height * 0.34, GUARD_BAR], [0.06, 0.12]]:
		_bar(Vector3(length, bar[1], GUARD_BAR), place.call(0.0, bar[0]))
	railings.append(PackedVector3Array([Vector3(a.x, _floor + height, a.y), Vector3(b.x, _floor + height, b.y)]))
	# Two railings meet at a corner, over the edge of a hole: neither ends on the same level below.
	var lift := 0.004 if absf(b.x - a.x) > absf(b.y - a.y) else 0.0075
	var posts := maxi(1, ceili(length / POST_SPACING))
	for i in posts + 1:
		var along := clampf(length * i / posts, 0.04, length - 0.04) - length / 2.0
		_bar(Vector3(0.08, height, 0.08), place.call(along, height / 2.0))
		if _worn_railings and (first or i > 0):
			_worn_railings.block("gun", Vector3(0.05, height - 0.04 - lift, 0.05), place.call(along, (height - 0.04 + lift) / 2.0))
			var foot_along := clampf(along, -length / 2.0 + 0.09, length / 2.0 - 0.09)
			_worn_railings.block("gun", Vector3(0.08, 0.014, 0.08), place.call(foot_along, 0.007))
	if _worn_railings:
		_worn_railings.block("gun", Vector3(maxf(0.04, length - 0.016), 0.05, 0.04), place.call(0.0, height - 0.055))
		for y: float in [0.62, 0.34]:
			_worn_railings.tube("gun", 0.02, [Vector3(-length / 2.0 + 0.008, 0, 0), Vector3(length / 2.0 - 0.008, 0, 0)], place.call(0.0, height * y), false)
		_worn_railings.block("ash", Vector3(maxf(0.04, length - 0.016), 0.113 - lift, 0.02), place.call(0.0, (0.127 + lift) / 2.0))
		# The rail that V2Rails puts on it, slightly longer so its end caps clear GripRail's.
		_worn_railings.grab_rail([Vector3(-length / 2.0 - 0.004, 0, 0), Vector3(length / 2.0 + 0.004, 0, 0)], WornRoom.RAIL_LOOK, false, place.call(0.0, height + V2Rails.ON_RAILING))


func _bar(size: Vector3, place: Transform3D) -> void:
	if _worn_railings == null:
		_kit.block("frame", size, place, 0.01)
	_kit.solid(size, place)


# --- Floors and ceilings --------------------------------------------------------------------

func _floor_and_ceiling() -> void:
	var in_tall := V2Layout.tall_at(_middle()) != "" and not V2Layout.is_tall(room)
	var floor_holes: Array[Rect2] = []
	var ceiling_holes: Array[Rect2] = []
	for ladder: Dictionary in V2Layout.data.ladders.values():
		if ladder.opening != null:
			var hole := Rect2(ladder.opening[0], ladder.opening[2], ladder.opening[1] - ladder.opening[0], ladder.opening[3] - ladder.opening[2])
			if ladder.to == room:
				floor_holes.append(_to_the_wall(hole))
			elif ladder.from == room and not V2Layout.is_tall(room):
				ceiling_holes.append(_to_the_wall(hole))
	var lift: Dictionary = V2Layout.data.lift
	if room == lift.room:  # The cargo lift's platform fills this (CargoLift).
		floor_holes.append(Rect2(lift.x0, lift.z0, lift.x1 - lift.x0, lift.z1 - lift.z0))
	# Under the observation deck there's no other ceiling, so its floor is as thick as both.
	var under := _floor - SLAB * (2.0 if in_tall else 1.0)
	_slab("floor", floor_holes, func(_z: float) -> float: return under, func(_z: float) -> float: return _floor)
	if not in_tall:
		_slab("panel", ceiling_holes, func(z: float) -> float: return V2Layout.ceiling_y(room, z),
			func(z: float) -> float: return V2Layout.ceiling_y(room, z) + SLAB)


func _middle() -> Vector2:
	var sum := Vector2.ZERO
	for point in _outline:
		sum += point
	return sum / _outline.size()


## A hole that ends at a wall's face goes on to the wall's line: the wall fills the rest.
func _to_the_wall(hole: Rect2) -> Rect2:
	var low := hole.position
	var high := hole.end
	for point in _outline:
		if absf(point.x - low.x) < V2Layout.HALF_WALL + 0.01: low.x = point.x
		if absf(point.x - high.x) < V2Layout.HALF_WALL + 0.01: high.x = point.x
		if absf(point.y - low.y) < V2Layout.HALF_WALL + 0.01: low.y = point.y
		if absf(point.y - high.y) < V2Layout.HALF_WALL + 0.01: high.y = point.y
	return Rect2(low, high - low)


## The whole outline between two heights, which may change with z, but for the holes. It's
## cut across the ship into blocks that each have two straight sides.
func _slab(tint: String, holes: Array[Rect2], low: Callable, high: Callable) -> void:
	var cuts: Array[float] = []
	for point in _outline:
		cuts.append(point.y)
	for hole in holes:
		cuts.append_array([hole.position.y, hole.end.y])
	if room == V2Layout.data.nose.room:  # The pit and the glass over it are built by themselves.
		cuts.assign(cuts.filter(func(z: float) -> bool: return z > V2Layout.data.nose.z - 0.001))
	cuts.sort()
	for i in cuts.size() - 1:
		var fore := cuts[i]
		var aft := cuts[i + 1]
		if aft - fore < 0.001:
			continue
		var middle := (fore + aft) / 2.0
		var pieces: Array[Vector4] = [_sides(middle, fore, aft)]  # Port at fore and aft, then starboard.
		for hole in holes:
			if hole.position.y < middle and hole.end.y > middle:
				var whole: Vector4 = pieces.pop_back()
				if hole.position.x > whole.x + 0.001:
					pieces.append(Vector4(whole.x, whole.y, hole.position.x, hole.position.x))
				if hole.end.x < whole.z - 0.001:
					pieces.append(Vector4(hole.end.x, hole.end.x, whole.z, whole.w))
		for piece in pieces:
			var rings: Array[PackedVector3Array] = []
			for level: Callable in [low, high]:
				rings.append(PackedVector3Array([Vector3(piece.x, level.call(fore), fore), Vector3(piece.z, level.call(fore), fore),
					Vector3(piece.w, level.call(aft), aft), Vector3(piece.y, level.call(aft), aft)]))
			_prism(tint, rings[0], rings[1])


## Where the outline's two sides that pass `middle` are at two places along the ship.
func _sides(middle: float, fore: float, aft: float) -> Vector4:
	var found: Array[Vector2] = []
	for i in _outline.size():
		var a := _start(i)
		var b := _start(i + 1)
		if (a.y > middle) != (b.y > middle):
			found.append(Vector2(remap(fore, a.y, b.y, a.x, b.x), remap(aft, a.y, b.y, a.x, b.x)))
	if found[0].x + found[0].y > found[1].x + found[1].y:
		found.reverse()
	return Vector4(found[0].x, found[0].y, found[1].x, found[1].y)


# --- Doorways ---------------------------------------------------------------------------------

## The orange frame on this room's side, and the name of the room behind it. Where passages
## meet, the name is on the floor.
func _door_signs(door: Dictionary, kit: WornKit) -> void:
	for wall in _outline.size():
		if not _is_on(wall, door.at):
			continue
		var into := Vector3(_in(wall).x, 0, _in(wall).y)
		var at := Vector3(door.at.x, _floor, door.at.y)
		var title := V2Layout.title(door.to)
		if door.open:
			var flat := Transform3D(Basis((-into).cross(Vector3.UP), -into, Vector3.UP), at + into * 0.6)
			kit.floor_plate(title, flat, minf(1.4, door.width - 0.2))
			signs.append({"text": title, "at": flat.origin})
			return
		var place := Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), at + into * V2Layout.HALF_WALL)
		var width: float = door.width
		var height: float = door.height
		for side: float in [-1.0, 1.0]:
			_kit.block("door", Vector3(FRAME, height + FRAME, FRAME_DEPTH),
				place * ShipKit.at(side * (width + FRAME) / 2.0, (height + FRAME) / 2.0, FRAME_DEPTH / 2.0), 0.006)
		_kit.block("door", Vector3(width, FRAME, FRAME_DEPTH), place * ShipKit.at(0, height + FRAME / 2.0, FRAME_DEPTH / 2.0), 0.006)
		var top := V2Layout.ceiling_y(room, door.at.y) - _floor
		var y := minf(height + FRAME + 0.06 + WornKit.SIGN_HIGH / 2.0, top - WornKit.SIGN_HIGH / 2.0 - 0.04)
		var sign_at := place * ShipKit.at(0, y, 0)
		var wide := clampf(WornKit.sign_width(title), 0.72, minf(width + 2.0 * FRAME + 0.16, 1.8))
		kit.door_sign(title, sign_at, wide)
		signs.append({"text": title, "at": sign_at.origin})
		return


# --- The blisters -------------------------------------------------------------------------------

## The round opening in the outer wall, and the bulge behind it for the gunner.
func _blister() -> void:
	var blister: Dictionary = V2Layout.data.blister
	var side := signf(_middle().x)
	var radius: float = blister.opening / 2.0
	var middle := Vector2(blister.z, blister.y)
	var top := V2Layout.top_y(room)
	var low := PackedVector2Array()  # As (z, y), from one side to the other.
	var high := PackedVector2Array()
	for i in 9:
		var point := Vector2.from_angle(PI + i * PI / 8.0) * radius
		low.append(Vector2(middle.x + point.x, maxf(middle.y + point.y, _floor)))
		high.append(Vector2(middle.x + point.x, minf(middle.y - point.y, top)))
	var wall_x := _outer_x()
	for i in 8:
		for piece: Array in [[low[i], low[i + 1], _floor - SLAB], [high[i], high[i + 1], top + SLAB]]:
			var rings: Array[PackedVector3Array] = []
			for x: float in [wall_x - V2Layout.HALF_WALL, wall_x + V2Layout.HALF_WALL]:
				rings.append(PackedVector3Array([Vector3(side * x, piece[0].y, piece[0].x), Vector3(side * x, piece[1].y, piece[1].x),
					Vector3(side * x, piece[2], piece[1].x), Vector3(side * x, piece[2], piece[0].x)]))
			_prism("wall", rings[0], rings[1])
	var opening := low.duplicate()
	for i in range(7, 0, -1):
		opening.append(high[i])
	var steps := BLISTER_STEPS.map(func(step: Vector2) -> Vector2:
		return Vector2(lerpf(wall_x + V2Layout.HALF_WALL, blister.reaches_x, step.x), step.y))
	for step in steps.size() - 1:
		for i in opening.size():
			var rings: Array[PackedVector3Array] = []
			for end in 2:
				var at: Vector2 = steps[step + end]
				var ring := PackedVector3Array()
				for corner: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, V2Layout.HALF_WALL], [i, V2Layout.HALF_WALL]]:
					ring.append(_on_blister(opening[corner[0] % opening.size()], middle, at, corner[1], side))
				rings.append(ring)
			_prism("wall" if step == 0 else "glass", rings[0], rings[1], ShipKit.MATTE if step == 0 else ShipKit.GLASS)
	var last: Vector2 = steps[-1]
	var caps: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for point in opening:
		caps[0].append(_on_blister(point, middle, last, V2Layout.HALF_WALL, side))
		caps[1].append(_on_blister(point, middle, Vector2(blister.reaches_x, last.y), V2Layout.HALF_WALL, side))
	_prism("glass", caps[0], caps[1], ShipKit.GLASS)


func _on_blister(point: Vector2, middle: Vector2, step: Vector2, out: float, side: float) -> Vector3:
	var at := middle + (point - middle) * step.y + (point - middle).normalized() * out
	return Vector3(side * step.x, at.y, at.x)


func _outer_x() -> float:
	var out := 0.0
	for point in _outline:
		out = maxf(out, absf(point.x))
	return out


# --- Blocks ---------------------------------------------------------------------------------------

func _box(tint: String, low: Vector3, high: Vector3) -> void:
	var rings: Array[PackedVector3Array] = []
	for y: float in [low.y, high.y]:
		rings.append(PackedVector3Array([Vector3(low.x, y, low.z), Vector3(high.x, y, low.z), Vector3(high.x, y, high.z), Vector3(low.x, y, high.z)]))
	_prism(tint, rings[0], rings[1])


## A solid block between two outlines with the same number of corners, in the same order.
## It must have no dents. Corners may fall together, which makes it a wedge.
func _prism(tint: String, low: PackedVector3Array, high: PackedVector3Array, material: Material = ShipKit.MATTE) -> void:
	var middle := Vector3.ZERO
	for i in low.size():
		middle += (low[i] + high[i]) / (2.0 * low.size())
	var faces: Array[PackedVector3Array] = [low, high]
	for i in low.size():
		var j := (i + 1) % low.size()
		faces.append(PackedVector3Array([low[i], low[j], high[j], high[i]]))
	var drawn := 0
	for corners in faces:
		var flat := PackedVector3Array()
		for corner in corners:
			if flat.is_empty() or not (corner.is_equal_approx(flat[-1]) or corner.is_equal_approx(flat[0])):
				flat.append(corner)
		if flat.size() < 3 or (flat[1] - flat[0]).cross(flat[2] - flat[0]).length() < 0.00001:
			continue
		_kit.face(tint, flat, (flat[0] + flat[1] + flat[2]) / 3.0 - middle, material)
		drawn += 1
	if drawn < 4:
		return
	var solid := low.duplicate()
	solid.append_array(high)
	_kit.hull_solid(solid)
