class_name V2Layout
extends RefCounted
## The Jerry-Rig v2's measurements (docs/SHIP_V2.md), as docs/design/jerry-rig-v2/layout.py
## writes them. To change one, change it there and run that script: never repeat a number.
##
## An outline is the middle of a room's walls, as points of (x, z), and in here it always
## has the room on the same side: turn a wall's direction with inward() to point into it.

const FILE := preload("res://assets/ship/jerry_rig_v2.json")
## Outlines run along the middle of the walls, so half of each wall belongs to each room.
const HALF_WALL := 0.15

static var data: Dictionary = FILE.data

static var _outlines := {}


static func rooms() -> Array:
	return data.rooms.keys()


static func title(room: String) -> String:
	return data.rooms[room].title


static func deck(room: String) -> String:
	return data.rooms[room].deck


static func floor_y(room: String) -> float:
	return data.floors[deck(room)]


## Two rooms are two decks tall. The crew deck's rooms look down into them.
static func tall_rooms() -> Array:
	return data.tall.keys()


static func is_tall(room: String) -> bool:
	return data.tall.has(room)


## The ceiling, or for the bridge the highest part of it. The observation deck stands in the
## engine room, under that room's.
static func top_y(room: String) -> float:
	var middle := Vector2.ZERO
	for point in outline(room):
		middle += point / outline(room).size()
	var tall := room if is_tall(room) else tall_at(middle) if deck(room) == "crew" else ""
	return float(data.tall[tall] if tall != "" else data.ceilings[deck(room)])


static func outline(room: String) -> PackedVector2Array:
	if not _outlines.has(room):
		var points := PackedVector2Array()
		for point: Array in data.rooms[room].outline:
			points.append(Vector2(point[0], point[1]))
		var area := 0.0
		for i in points.size():
			area += points[i].cross(points[(i + 1) % points.size()])
		if area < 0.0:
			points.reverse()
		_outlines[room] = points
	return _outlines[room]


## From a wall's direction to the one into the room.
static func inward(along: Vector2) -> Vector2:
	return Vector2(-along.y, along.x)


## The room of a deck that `at` (x, z) is in, by the middle of its walls, or "".
static func room_at(on_deck: String, at: Vector2) -> String:
	for room: String in rooms():
		if deck(room) == on_deck and Geometry2D.is_point_in_polygon(at, outline(room)):
			return room
	return ""


## The tall room that `at` is in, or "".
static func tall_at(at: Vector2) -> String:
	for room: String in tall_rooms():
		if Geometry2D.is_point_in_polygon(at, outline(room)):
			return room
	return ""


## The sunken grated walkway around the engine room's gas column, and the raised drive deck.
const ENGINE_PIT := Rect2(-2.65, 14.75, 5.30, 5.20)
const ENGINE_PIT_Y := -0.32
const ENGINE_BILGE_Y := -0.60
const ENGINE_STERN_Z := 22.40
const ENGINE_STERN_RAMP := 21.85
const ENGINE_STERN_Y := 0.24


## The room that a place is in, or "" outside the ship. Between the decks, in a ladder's opening,
## the upper half belongs to the crew deck.
static func room_of(at: Vector3) -> String:
	var flat := Vector2(at.x, at.z)
	if at.y > data.nose.pit - 0.25 and in_pit(flat):
		return data.nose.room
	if at.y < data.floors.crew - 0.25:
		var low := ENGINE_BILGE_Y - 0.1 if in_engine_pit(flat) else -0.25
		return room_at("main", flat) if at.y > low else ""
	var up := room_at("crew", flat)
	if up == "":
		up = tall_at(flat)
	return up if up != "" and at.y <= top_y(up) else ""


## The doorways of a room: {"to", "at" (x, z), "width", "height", "open"}. An open one is
## where two passages meet: it's as high as they are, and has no frame.
static func doorways(room: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for door: Dictionary in data.doors:
		if room in [door.from, door.to]:
			out.append({"to": door.to if room == door.from else door.from, "at": Vector2(door.x, door.z),
				"width": float(door.width), "height": float(door.height),
				"open": door.height >= data.ceilings.main - 0.001})
	return out


## Where a doorway of the layout (one of data.doors) is: its origin on the floor in the middle
## of the wall, X along the wall and Z out of the room it's "from" into the one it goes "to".
static func door_place(door: Dictionary) -> Transform3D:
	var at := Vector2(door.x, door.z)
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var on := deck(door.from)
		if room_at(on, at - way * 0.3) == door.from and room_at(on, at + way * 0.3) == door.to:
			var into := Vector3(way.x, 0, way.y)
			return Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), Vector3(at.x, floor_y(door.from), at.y))
	push_error("the doorway %s to %s isn't between those rooms" % [door.from, door.to])
	return Transform3D.IDENTITY


## The height of a room's ceiling at z, in its middle. Only the bridge's isn't level.
static func ceiling_y(room: String, z: float) -> float:
	var rings: Array = data.nose.rings
	if room != data.nose.room or z >= data.nose.z:
		return top_y(room)
	for i in rings.size() - 1:
		if z >= rings[i + 1].z:
			return lerpf(rings[i].points[-1][1], rings[i + 1].points[-1][1], inverse_lerp(rings[i].z, rings[i + 1].z, z))
	return rings[-1].points[-1][1]


## Whether a place on the crew deck's plan is in the pilots' pit, under the glass nose.
static func in_pit(at: Vector2) -> bool:
	return at.y < data.nose.z and Geometry2D.is_point_in_polygon(at, outline(data.nose.room))


## Whether a place is on one of the engine room's catwalks, seen from above, or on the deck's edge beside one.
static func on_catwalk(at: Vector2) -> bool:
	return data.catwalks.floors.any(func(corners: Array) -> bool:
		var flat := PackedVector2Array()
		for corner: Array in corners:
			flat.append(Vector2(corner[0], corner[1]))
		return Geometry2D.offset_polygon(flat, HALF_WALL).any(func(whole: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, whole)))


## Whether a place on the main deck's plan is in the engine room's sunken pit (or its ramps).
static func in_engine_pit(at: Vector2) -> bool:
	return ENGINE_PIT.grow(0.68).has_point(at) and Geometry2D.is_point_in_polygon(at, outline("engine"))


## The height of a room's floor at a place in it.
static func floor_at(room: String, at: Vector2) -> float:
	if room == "engine":
		return _engine_floor_at(at)
	if room != data.nose.room or at.y >= data.nose.z:
		return floor_y(room)
	var steps: Dictionary = data.nose.steps
	if at.x > steps.x0 and at.x < steps.x1 and at.y > steps.z:
		return lerpf(data.nose.pit, floor_y(room), inverse_lerp(steps.z, data.nose.z, at.y))
	return data.nose.pit


static func _engine_floor_at(at: Vector2) -> float:
	# Aft-flank ramps from the sunken pit (z 19.70, y -0.32) up to the hose deck (z 20.35, y 0.0).
	if absf(at.x) >= 1.25 and absf(at.x) <= 2.55 and at.y >= 19.70 and at.y <= 20.35:
		return lerpf(ENGINE_PIT_Y, 0.0, inverse_lerp(19.70, 20.35, at.y))
	# Sunken grated walkway around the gas column.
	if ENGINE_PIT.has_point(at):
		return ENGINE_PIT_Y
	# Fore, port and starboard smooth ramps joining y = 0.0 to the sunken pit (y = -0.32).
	if absf(at.x) <= 1.05 and at.y >= 14.10 and at.y < ENGINE_PIT.position.y:
		return lerpf(0.0, ENGINE_PIT_Y, inverse_lerp(14.10, ENGINE_PIT.position.y, at.y))
	if at.x >= -3.30 and at.x < ENGINE_PIT.position.x and at.y >= 16.90 and at.y <= 18.10:
		return lerpf(0.0, ENGINE_PIT_Y, inverse_lerp(-3.30, ENGINE_PIT.position.x, at.x))
	if at.x > ENGINE_PIT.end.x and at.x <= 3.30 and at.y >= 16.40 and at.y <= 17.60:
		return lerpf(0.0, ENGINE_PIT_Y, inverse_lerp(3.30, ENGINE_PIT.end.x, at.x))
	# Raised stern drive deck: center bridge at +0.24 m (with open pipe trench grate),
	# flanking Bay 1 & Bay 2 drive beds stepped up to +0.34 m.
	if at.y >= ENGINE_STERN_Z:
		return 0.34 if absf(at.x) > 2.25 else ENGINE_STERN_Y
	if absf(at.x) <= 2.45 and at.y >= ENGINE_STERN_RAMP and at.y < ENGINE_STERN_Z:
		return lerpf(0.0, ENGINE_STERN_Y, inverse_lerp(ENGINE_STERN_RAMP, ENGINE_STERN_Z, at.y))
	return 0.0


## The height from which a room's outer walls lean in.
static func leans_from(room: String) -> float:
	return data.lean.above.get(room, data.lean.crew_deck_above)


## How far a wall against the outside leans in at a height, where the hull is round.
static func lean(room: String, y: float) -> float:
	if deck(room) == "crew" or room == "engine":
		if y > leans_from(room):
			return minf(y, top_y(room)) - leans_from(room)
	if room == "engine" and y < data.lean.engine_room_below:
		return data.lean.engine_room_below - maxf(y, 0.0)
	return 0.0


## Whether the player's feet at `feet` are inside the ship: in a room or on the ladder
## between two, and not below any floor.
static func holds(feet: Vector3) -> bool:
	var at := Vector2(feet.x, feet.z)
	var min_y := ENGINE_PIT_Y - 0.06 if in_engine_pit(at) else -0.05
	if feet.y < min_y:
		return false
	var tall := tall_at(at)
	if tall != "":
		return feet.y <= top_y(tall)
	if in_pit(at):
		return feet.y > data.nose.pit - 0.05 and feet.y <= data.ceilings.crew
	return feet.y <= data.ceilings.crew and room_at("main" if feet.y < data.floors.crew - 0.25 else "crew", at) != ""
