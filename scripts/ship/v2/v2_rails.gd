class_name V2Rails
extends Node3D
## The Jerry-Rig v2's grab rails (docs/SHIP_V2.md, Rails). The ladders are in the scene, and
## this builds the rest beside them, as children with a name of their own. Where they go comes
## from the layout and the rooms' own walls and furniture, so a moved wall, doorway or crate
## moves them too, and none crosses a doorway or something that stands at a wall, be it the
## room's own or one of the ship's systems.
##
## It needs the rooms built, so `Rails` comes after `Rooms` in the ship's scene.

const RAIL := preload("res://scenes/ship/grip_rail.tscn")
## Over the floor, in the middle of the rail.
const HEIGHT := 1.0
## From the face of a wall to the middle of a rail on it, with room for fingers behind.
const OFF_WALL := 0.1
const UNDER_CEILING := 0.25
## The rails round each deck's loop hang this far over the floor, however high the ceiling is:
## with gravity on they're over everybody's head, and without it in reach from the doorways.
const LOOP_HEIGHT := 2.75
## The middle of the rail on a railing is this far over the railing's top.
const ON_RAILING := 0.01
## And its collision is slimmer: without gravity people go over a railing, close under the ceiling.
const RAILING_CATCH := 0.05
## From a doorway's opening to the middle of a rail beside it, or to the end of one that stops there.
const BESIDE_DOOR := 0.25
const FROM_CORNER := 0.1
const FROM_FURNITURE := 0.1
## The rail at the edge of each wing of the pilot's desk, from the middle of the console, on
## its port side. As in the current ship.
const DESK_RAIL := Vector3(-2.049, 0.95, 0.808)
const DESK_RAIL_TURN := Vector3(0, 40, 90)
const DESK_RAIL_LENGTH := 1.44
## From the middle of a turret's hatch to the upright on each side of it, and how high that goes.
const BESIDE_HATCH := 2.0
const HATCH_UPRIGHT := Vector2(1.05, 1.9)
## How far to the side the uprights in the engine room's fore corners are.
const CORNER_X := 4.5
## The rail along the front of the air store's shelf: off its face, and under its top.
const SHELF_RAIL := Vector2(0.07, 0.06)
## From the code book's hook to the upright beside it, along its wall.
const BESIDE_BOOK := 0.36
## Half the length of the rail over the pilots, and how far under and fore of the frame's top it is.
const OVERHEAD := Vector3(1.75, 0.42, 0.3)
## The rail on the hose rack's bar, over its middle. The rack stands away from every wall.
const RACK_RAIL := Vector3(0, 1.095, 0)
const RACK_RAIL_LENGTH := 1.9
## How much of the wall in front of a rail furniture may not stand in.
const HAND_ROOM := 0.3
const SHORTEST := 0.6
## Half the width of what a hand catches a ladder by, between its uprights.
const LADDER_CATCH := 0.3
## The ring round the gas column on the crew deck, over the floor there.
const UPPER_RING := 1.5
## A rail beside a doorway stands from here to here over the floor.
const UPRIGHT := Vector2(0.4, 1.9)
## The rails along the hold's ceiling, from its side walls.
const HOLD_CEILING_IN := 0.4
## The two along the suit room's ceiling, from its middle and from its ends.
const SUIT_CEILING := Vector2(0.95, 0.5)

## The passages round the hold, and what's in the middle of each deck's loop.
const LOOPS := {"main": ["fore", "starboard", "aft", "port"], "crew": ["landing", "gallery_starboard", "crew_aft", "gallery_port"]}
const INSIDE_LOOP: Array[String] = ["workshop", "hold"]
## Rooms with a rail along these walls, by the way the wall is from the middle of the room.
const LONG_WALLS := {
	"bridge": ["port", "starboard"],
	"mess": ["fore", "aft"],
	"workshop": ["port", "starboard"],
	"engine": ["port", "starboard", "aft"],
	"stabilizer": ["fore", "aft"],
}
const SIDES := {"port": Vector2.LEFT, "starboard": Vector2.RIGHT, "fore": Vector2.UP, "aft": Vector2.DOWN}
## Rooms with an upright beside a doorway, and the room that doorway goes to.
const DOORS := {
	"suit": "fore", "comms": "suit", "parts": "port", "tools": "starboard",
	"gun_port": "port", "gun_starboard": "starboard", "shells_port": "gun_port", "shells_starboard": "gun_starboard",
	"breakers_port": "port", "computer": "starboard", "air": "port", "filters": "port", "gas": "starboard", "stabilizer": "starboard",
	"pantry": "mess", "wash": "landing", "cables": "aft", "coolant": "aft",
	"cabin_1": "gallery_port", "cabin_2": "gallery_port", "cabin_3": "crew_aft",
	"cabin_4": "gallery_starboard", "cabin_5": "gallery_starboard", "cabin_6": "crew_aft",
}

## Doorways on the way through the ship with nothing else to hold near them: a room, and
## where its doorways go. They have an upright on both sides.
const WAYS := {"bridge": ["mess"], "hold": ["workshop", "aft"], "engine": ["aft"]}

var _rooms := {}  # The V2Room of each id.
var _ladders: Array[GripRail] = []


func _ready() -> void:
	for room: V2Room in get_node("../Rooms").get_children():
		_rooms[room.room] = room
	for rail: GripRail in get_children():
		_ladders.append(rail)
	for deck: String in LOOPS:
		_ceiling_loop(deck)
	for id: String in LOOPS.main:
		_inner_wall(id)
	for id: String in _rooms:
		_railings(id)
	for id: String in LONG_WALLS:
		for side: String in LONG_WALLS[id]:
			_long_wall(id, side)
	for id: String in DOORS:
		_beside_doorway(id, DOORS[id])
	for id: String in WAYS:
		for to: String in WAYS[id]:
			_both_sides(id, to)
	_hold()
	_suit()
	_gas_column()
	_desk()
	_nose()
	_engine_corners()
	_hatches()
	_air_shelf()
	_code_book()
	_hose_rack()
	for name: String in V2Layout.data.ladders:
		_ladder_catch(name)


# --- The loops ---------------------------------------------------------------------------

## Four rails under the ceiling, which meet in the corners.
func _ceiling_loop(deck: String) -> void:
	var loop: Array = LOOPS[deck]
	var y: float = V2Layout.data.floors[deck] + LOOP_HEIGHT
	var x := _middle(loop[1]).x
	if deck == "main":
		# Between the hole for the fore ladder and the wall, so that nobody bumps into it on the
		# way up. The other side is the same, mirrored.
		var hole: Array = V2Layout.data.ladders.fore.opening
		x = (minf(absf(hole[0]), absf(hole[1])) + _inner_x(loop[1]) + V2Layout.HALF_WALL) / 2.0
	var fore := _middle(loop[0]).y
	var aft := _middle(loop[2]).y
	for guard: Dictionary in V2Layout.data.railing.guards:
		if guard.room == loop[0]:
			# Between the railing beside the ladder's opening and the one along the hold: whoever
			# hangs from the rail has their feet lower than both.
			var edge := -INF
			for point in V2Layout.outline(loop[0]):
				edge = maxf(edge, point.y)
			fore = (guard.z1 + edge) / 2.0
	var corners: Array[Vector3] = [Vector3(-x, y, fore), Vector3(x, y, fore), Vector3(x, y, aft), Vector3(-x, y, aft)]
	for i in 4:
		_rail("%sCeiling" % _title(loop[i]), corners[i], corners[(i + 1) % 4])


## The main deck's passages: along the walls of the rooms in the middle.
func _inner_wall(id: String) -> void:
	var room: V2Room = _rooms[id]
	for wall in room.wall_count():
		var from := INF
		var to := -INF
		for inner in INSIDE_LOOP:
			var on_wall: Array[float] = []
			for point in V2Layout.outline(inner):
				var at := room.to_wall(wall, point, HEIGHT)
				if absf(at.y + V2Layout.HALF_WALL) < 0.01:
					on_wall.append(at.x)
			if on_wall.size() == 2:
				from = minf(from, on_wall.min())
				to = maxf(to, on_wall.max())
		if to > from:
			_wall_rail(id, wall, maxf(from, 0.0), minf(to, room.wall_length(wall)), "%sWall" % _title(id))


## One on top of every railing.
func _railings(id: String) -> void:
	var count := 0
	for ends: PackedVector3Array in _rooms[id].railings:
		count += 1
		var rail := _rail("%sRailing%d" % [_title(id), count], ends[0] + Vector3.UP * ON_RAILING, ends[1] + Vector3.UP * ON_RAILING)
		rail.catch_radius = RAILING_CATCH


# --- Rooms ----------------------------------------------------------------------------------

func _long_wall(id: String, side: String) -> void:
	var room: V2Room = _rooms[id]
	var number := 0
	for wall in room.wall_count():
		if room.wall_faces(wall).dot(SIDES[side]) < -0.7 and not room._is_nose(wall):
			number = _wall_rail(id, wall, 0.0, room.wall_length(wall), _title(id) + _title(side), number)


## A rail along a wall between two places on it, but for the doorways and what stands there.
## Returns the number of the last piece, counting on from `number`.
func _wall_rail(id: String, wall: int, from: float, to: float, title: String, number := 0) -> int:
	var room: V2Room = _rooms[id]
	var y := V2Layout.floor_y(id) + HEIGHT
	if from < 0.001:
		from = _clear_of_corner(room, wall, -1, y, OFF_WALL if _goes_on(room, wall, -1) else FROM_CORNER)
	if to > room.wall_length(wall) - 0.001:
		to = _clear_of_corner(room, wall, 1, y, OFF_WALL if _goes_on(room, wall, 1) else FROM_CORNER)
	for piece in _free(id, wall, Vector2(from, to), Vector2(y, y)):
		if piece.y - piece.x >= SHORTEST:
			number += 1
			_rail("%s%d" % [title, number], room.from_wall(wall, piece.x, OFF_WALL, y), room.from_wall(wall, piece.y, OFF_WALL, y))
	return number


## Whether the wall before or after this one only bends a little, so that rails on both meet.
func _goes_on(room: V2Room, wall: int, step: int) -> bool:
	return room.wall_faces(wall).dot(room.wall_faces(posmod(wall + step, room.wall_count()))) > 0.8


## How far along a wall a rail on it may go before it comes too close to the next wall
## (`step` 1) or the one before (-1).
func _clear_of_corner(room: V2Room, wall: int, step: int, y: float, room_for: float) -> float:
	var other := posmod(wall + step, room.wall_count())
	var along := room.wall_length(wall) if step > 0 else 0.0
	for i in 200:
		var at := room.from_wall(wall, along, OFF_WALL, y)
		if room.to_wall(other, Vector2(at.x, at.z), y).y > room_for - 0.001:
			break
		along -= step * 0.01
	return along


## What's left of a stretch of wall between two heights: x to y along it, in order.
func _free(id: String, wall: int, stretch: Vector2, heights: Vector2) -> Array[Vector2]:
	var room: V2Room = _rooms[id]
	var taken: Array[Vector2] = []
	for door in V2Layout.doorways(id):
		var at := room.to_wall(wall, door.at, heights.x)
		if absf(at.y + V2Layout.HALF_WALL) < 0.02 and at.x > 0.0 and at.x < room.wall_length(wall):
			var half: float = door.width / 2.0 + BESIDE_DOOR
			taken.append(Vector2(at.x - half, at.x + half))
	for block in room.get_children():
		if block is GrayBlock and block.solid:
			var half: Vector3 = block.size / 2.0 if block.shape == "box" else \
				Vector3(block.size.x, block.size.y if block.shape == "cylinder" else block.size.x, block.size.x) / 2.0
			_take(taken, room, wall, block.transform * AABB(-half, half * 2.0), block.transform, half, heights)
	for system in get_parent().get_children():
		if system is CollisionObject3D and V2Layout.room_of(system.position) == id:
			for part in system.get_children():
				if part is CollisionShape3D and part.shape is BoxShape3D:
					var place: Transform3D = system.transform * part.transform
					var half: Vector3 = part.shape.size / 2.0
					_take(taken, room, wall, place * AABB(-half, half * 2.0), place, half, heights)
	for rail in _ladders:
		if not Geometry2D.is_point_in_polygon(Vector2(rail.position.x, rail.position.z), V2Layout.outline(id)):
			continue
		var half := Vector3(FROM_FURNITURE, rail.length / 2.0 + 0.5, FROM_FURNITURE)
		var upright := Transform3D(Basis.IDENTITY, rail.position)
		_take(taken, room, wall, upright * AABB(-half, half * 2.0), upright, half, heights)
	if id == V2Layout.data.nose.room:  # The frame the glass nose starts from.
		for side: float in [-1.0, 1.0]:
			var post := Transform3D(Basis.IDENTITY, V2Room.nose_at(0, 0, side))
			var half := Vector3(V2Room.PORTAL, 4.0, V2Room.PORTAL) / 2.0
			_take(taken, room, wall, post * AABB(-half, half * 2.0), post, half, heights)
	taken.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var out: Array[Vector2] = []
	var from := stretch.x
	for gap in taken:
		if minf(gap.x, stretch.y) > from:
			out.append(Vector2(from, minf(gap.x, stretch.y)))
		from = maxf(from, gap.y)
	if from < stretch.y:
		out.append(Vector2(from, stretch.y))
	return out


## Adds the part of the wall that something in the room, as big as `half`, stands at, if it does.
func _take(taken: Array[Vector2], room: V2Room, wall: int, around: AABB, place: Transform3D, half: Vector3, heights: Vector2) -> void:
	if around.position.y > heights.y or around.end.y < heights.x - FROM_FURNITURE:
		return
	var low := Vector2(INF, INF)
	var high := -low
	for i in 8:
		var corner := place * (half * Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1))
		var at := room.to_wall(wall, Vector2(corner.x, corner.z), heights.x)
		low = low.min(at)
		high = high.max(at)
	if low.y < HAND_ROOM:
		taken.append(Vector2(low.x - FROM_FURNITURE, high.x + FROM_FURNITURE))


## On the side of the doorway with more wall. If something stands there, on the other side,
## and if there's no room there either, just round the corner.
func _beside_doorway(id: String, to: String) -> void:
	var room: V2Room = _rooms[id]
	var door: Dictionary = V2Layout.doorways(id).filter(func(one: Dictionary) -> bool: return one.to == to)[0]
	var heights := UPRIGHT + Vector2.ONE * V2Layout.floor_y(id)
	var places: Array[Vector2] = []  # A wall, and how far along it.
	for wall in room.wall_count():
		var at := room.to_wall(wall, door.at, heights.x)
		var length := room.wall_length(wall)
		if absf(at.y + V2Layout.HALF_WALL) > 0.02 or at.x < 0.0 or at.x > length:
			continue
		var out: float = door.width / 2.0 + BESIDE_DOOR
		# Both the same: toward the bow, or port in a wall across the ship.
		var ahead := room.from_wall(wall, 1.0, 0.0, 0.0) - room.from_wall(wall, 0.0, 0.0, 0.0)
		var first := signf(length - 2.0 * at.x) if absf(length - 2.0 * at.x) > 0.01 else -signf(ahead.x + ahead.z)
		places.append_array([Vector2(wall, at.x + out * first), Vector2(wall, at.x - out * first)])
		var round_it := V2Layout.HALF_WALL + BESIDE_DOOR
		var next := posmod(wall + 1, room.wall_count())
		var before := posmod(wall - 1, room.wall_count())
		var corners: Array[Vector2] = [Vector2(next, round_it), Vector2(before, room.wall_length(before) - round_it)]
		if first < 0.0:
			corners.reverse()
		places.append_array(corners)
	for place in places:
		var wall := int(place.x)
		var inside := V2Layout.HALF_WALL + FROM_CORNER
		for piece in _free(id, wall, Vector2(inside, room.wall_length(wall) - inside), heights):
			if place.y > piece.x - 0.01 and place.y < piece.y + 0.01:
				_rail("%sDoor" % _title(id), room.from_wall(wall, place.y, OFF_WALL, heights.x), room.from_wall(wall, place.y, OFF_WALL, heights.y))
				return
	push_error("no room for a rail beside the doorway of %s" % id)


## Of the doorway nearest to the ship's middle line, if there are several.
func _both_sides(id: String, to: String) -> void:
	var room: V2Room = _rooms[id]
	var doors := V2Layout.doorways(id).filter(func(one: Dictionary) -> bool: return one.to == to)
	doors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.at.x) < absf(b.at.x))
	var heights := UPRIGHT + Vector2.ONE * V2Layout.floor_y(id)
	for wall in room.wall_count():
		var at := room.to_wall(wall, doors[0].at, heights.x)
		if absf(at.y + V2Layout.HALF_WALL) > 0.02 or at.x < 0.0 or at.x > room.wall_length(wall):
			continue
		for side: float in [-1.0, 1.0]:
			var along: float = at.x + side * (doors[0].width / 2.0 + BESIDE_DOOR)
			var foot := room.from_wall(wall, along, OFF_WALL, heights.x)
			_rail("%sTo%s%s" % [_title(id), _title(to), "Port" if foot.x < 0.0 else "Starboard"], foot, room.from_wall(wall, along, OFF_WALL, heights.y))


## An upright in each corner and two along the ceiling. The corner with the ladder has that:
## anything over it would be in the way of whoever comes up without gravity.
func _hold() -> void:
	var outline := V2Layout.outline("hold")
	var top := V2Layout.top_y("hold")
	var inside := V2Layout.HALF_WALL + OFF_WALL
	for corner in outline:
		var at := corner - _way_out("hold", corner) * inside
		if _ladders.any(func(ladder: GripRail) -> bool: return Vector2(ladder.position.x, ladder.position.z).distance_to(at) < 0.3):
			continue
		_rail("HoldCorner%s%s" % ["Fore" if corner.y < _middle("hold").y else "Aft", "Port" if corner.x < 0.0 else "Starboard"],
			Vector3(at.x, FROM_CORNER, at.y), Vector3(at.x, top - FROM_CORNER, at.y))
	for side: float in [-1.0, 1.0]:
		var x := side * (absf(outline[0].x) - V2Layout.HALF_WALL - HOLD_CEILING_IN)
		var z := outline[0].y
		var ends := Vector2(z, z)
		for point in outline:
			ends = Vector2(minf(ends.x, point.y), maxf(ends.y, point.y))
		_rail("HoldCeiling%s" % ("Port" if side < 0.0 else "Starboard"),
			Vector3(x, top - UNDER_CEILING, ends.x + inside), Vector3(x, top - UNDER_CEILING, ends.y - inside))


## Two along the ceiling, from the round outer door to the other end, for whoever brings something
## in without gravity.
func _suit() -> void:
	var middle := _middle("suit")
	var half := absf(V2Layout.outline("suit")[0].x - middle.x) - V2Layout.HALF_WALL - SUIT_CEILING.y
	var y := V2Layout.top_y("suit") - UNDER_CEILING
	for side: float in [-1.0, 1.0]:
		var z := middle.y + side * SUIT_CEILING.x
		_rail("SuitCeiling%s" % ("Fore" if side < 0.0 else "Aft"), Vector3(middle.x - half, y, z), Vector3(middle.x + half, y, z))


## A ring round it over the floor, and one a bit over the observation deck's railing, in reach
## from there.
func _gas_column() -> void:
	var column: GrayBlock = _rooms.engine.get_node("GasColumn")
	var heights := {"Lower": HEIGHT, "Upper": V2Layout.data.floors.crew + UPPER_RING}
	for title: String in heights:
		var ring: GripRail = RAIL.instantiate()
		ring.name = "GasColumn%s" % title
		ring.position = Vector3(column.position.x, heights[title], column.position.z)
		ring.ring_radius = column.size.x / 2.0 + OFF_WALL
		add_child(ring)


## Along the edge of the desk's wings, for whoever works there without gravity.
func _desk() -> void:
	var console: Node3D = get_node("../BridgeConsole")
	for side: float in [1.0, -1.0]:
		var rail: GripRail = RAIL.instantiate()
		rail.name = "DeskRail%s" % ("Port" if side > 0.0 else "Starboard")
		rail.length = DESK_RAIL_LENGTH
		rail.position = console.position + DESK_RAIL * Vector3(side, 1, 1)
		rail.rotation_degrees = DESK_RAIL_TURN * Vector3(1, side, 1)
		add_child(rail)


## One over the pilots, behind the glass, for whoever comes in from the room without gravity.
func _nose() -> void:
	var at := V2Room.nose_at(0, 2, 1.0) + Vector3(0, -OVERHEAD.y, -OVERHEAD.z)
	_rail("BridgeOverhead", Vector3(-OVERHEAD.x, at.y, at.z), Vector3(OVERHEAD.x, at.y, at.z))


## In the engine room's fore corners, beside its outer doors: whoever drifts in there past the
## machinery has nothing else to hold.
func _engine_corners() -> void:
	var z: float = _rooms.engine.inner().position.y + OFF_WALL
	for side: float in [-1.0, 1.0]:
		var x := side * CORNER_X
		_rail("EngineFore%s" % ("Port" if side < 0.0 else "Starboard"), Vector3(x, UPRIGHT.x, z), Vector3(x, UPRIGHT.y, z))


## An upright on each side of a turret's hatch, for whoever opens it without gravity.
func _hatches() -> void:
	var blister: Dictionary = V2Layout.data.blister
	for id: String in ["gun_port", "gun_starboard"]:
		var room: V2Room = _rooms[id]
		var side := signf(room.inner().get_center().x)
		var x: float = room.inner().get_center().x + side * (room.inner().size.x / 2.0 - OFF_WALL)
		for end: float in [-1.0, 1.0]:
			var z: float = blister.z + end * BESIDE_HATCH
			_rail("%sHatch%s" % [_title(id), "Fore" if end < 0.0 else "Aft"], Vector3(x, HATCH_UPRIGHT.x, z), Vector3(x, HATCH_UPRIGHT.y, z))


## Along the front of the air store's shelf, for whoever takes a tank from it without gravity.
func _air_shelf() -> void:
	var shelf: GrayBlock = _rooms.air.get_node("OuterShelf")
	var front := shelf.position + Vector3(shelf.size.x / 2.0 + SHELF_RAIL.x, shelf.size.y / 2.0 - SHELF_RAIL.y, 0)
	var half := Vector3(0, 0, shelf.size.z / 2.0 - 0.75)
	_rail("AirShelf", front - half, front + half)


func _code_book() -> void:
	var hook: Node3D = get_node("../CodeBookHook")
	var foot := hook.position + hook.basis * Vector3(-BESIDE_BOOK, 0, OFF_WALL)
	foot.y = V2Layout.floor_y("bridge")
	_rail("BridgeCodeBook", foot + Vector3.UP * UPRIGHT.x * 2.0, foot + Vector3.UP * UPRIGHT.y)


func _hose_rack() -> void:
	var middle := (_rooms.engine.get_node("Engines/HoseRack") as Node3D).position + RACK_RAIL
	_rail("HoseRack", middle + Vector3.LEFT * RACK_RAIL_LENGTH / 2.0, middle + Vector3.RIGHT * RACK_RAIL_LENGTH / 2.0)


## Something for hands only, between a ladder's uprights. Without gravity a hand that reaches
## between two rungs would hold the wall behind them instead, and get nowhere.
func _ladder_catch(name: String) -> void:
	var pair := _ladders.filter(func(rail: GripRail) -> bool: return rail.name.begins_with("Ladder%s" % _title(name)))
	var middle: Vector3 = (pair[0].position + pair[1].position) / 2.0
	var half: Vector3 = Vector3.UP * pair[0].length / 2.0
	var rail := _rail("Ladder%sCatch" % _title(name), middle - half, middle + half)
	rail.visible = false
	rail.blocks_bodies = false
	rail.catch_radius = LADDER_CATCH


# --- Helpers ----------------------------------------------------------------------------------

func _rail(title: String, from: Vector3, to: Vector3) -> GripRail:
	var rail: GripRail = RAIL.instantiate()
	rail.name = title
	rail.length = from.distance_to(to)
	rail.transform = Transform3D(Basis(Quaternion(Vector3.UP, from.direction_to(to))), (from + to) / 2.0)
	add_child(rail)
	return rail


func _title(id: String) -> String:
	return id.to_pascal_case()


func _middle(id: String) -> Vector2:
	var sum := Vector2.ZERO
	for point in V2Layout.outline(id):
		sum += point
	return sum / V2Layout.outline(id).size()


## How far from the ship's middle a side passage's inner wall is.
func _inner_x(id: String) -> float:
	var near := INF
	for point in V2Layout.outline(id):
		near = minf(near, absf(point.x))
	return near


## From the middle of a room to one of its corners, as 1 or -1 in x and z.
func _way_out(id: String, corner: Vector2) -> Vector2:
	return (corner - _middle(id)).sign()
