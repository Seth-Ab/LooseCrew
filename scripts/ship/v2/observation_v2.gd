class_name V2Observation
extends WornRoom
## The observation deck, a balcony over the engine room, and the catwalks that go on from it: a
## ring of open gratings round the gas column, a platform along each side wall, with a station to
## starboard and lockers to port, and an arm from the ring to each. Then its underside, which is
## the ceiling over the engine room's doors, and its wall with the two doors. The engine room has
## its other walls and its ceiling. The catwalks' places are in the layout, and V2Room builds
## what's solid of them, and the railings.

const BridgeDeck := preload("res://scripts/ship/v2/bridge_deck.gd")
const LADDER := Rect2(-6.8, 13.0, 1.2, 1.2)
const HALF := 6.8
const FORE := 12.9
const EDGE := 15.25
const UNDER := 3.0
const BEND := V2EngineRoom.TIERS[3]
## The wall with the doors has upright panels up to here, clear of where the side walls lean in.
const PANELS := 6.1
const PANELS_HALF := HALF - (PANELS - BEND)
## The catwalks' bars: how wide, how far apart, and how deep.
const BAR := Vector3(0.05, 0.13, 0.045)
## Over the doors, between the lamps' posts.
const LAMP := Vector2(0, 13.95)


func _dress() -> void:
	var kit := WornKit.new(240)
	kit.handles = false
	kit.tidy()
	_floor_deck(kit)
	_under(kit)
	_fore_wall(kit)
	_dress_doorways(kit, PANELS - V2Layout.floor_y(room))
	_sign_boards(kit, "crew_aft")
	var mesh := kit.build("Dressing")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	var walks := WornKit.new(241)
	walks.handles = false
	walks.tidy()
	for corners: Array in V2Layout.data.catwalks.floors:
		_grate(walks, corners)
	_add_solid(walks, "Catwalks")
	var things := WornKit.new(242)
	things.tidy()
	_station(things)
	_lockers(things)
	_add_solid(things, "Furniture")


func _add_solid(kit: WornKit, title: String) -> void:
	add_child(kit.build(title))


## A catwalk's piece: a steel edge, and bars across it with nothing under them.
func _grate(kit: WornKit, corners: Array) -> void:
	var y := V2Layout.floor_y(room)
	var thick: float = V2Layout.data.catwalks.thick
	var flat := PackedVector2Array()
	for at: Array in corners:
		flat.append(Vector2(at[0], at[1]))
	if Geometry2D.is_polygon_clockwise(flat):
		flat.reverse()
	var middle := Vector2.ZERO
	for at in flat:
		middle += at / flat.size()
	var edge := beside(flat, 0.06, middle, true)
	for i in flat.size():
		var next := (i + 1) % flat.size()
		var corners_at := PackedVector3Array()
		for at: Vector2 in [flat[i], flat[next], edge[next], edge[i]]:
			corners_at.append(Vector3(at.x, y - thick, at.y))
		piece(kit, "gun", corners_at, Vector3.UP, thick - 0.004, 0.004)
	var inner := Geometry2D.offset_polygon(flat, -0.06, Geometry2D.JOIN_MITER)
	if inner.is_empty():
		return
	var box := Rect2(inner[0][0], Vector2.ZERO)
	for at: Vector2 in inner[0]:
		box = box.expand(at)
	# Fine bars along the ship, and a few strong ones across, lower.
	for way: int in [0, 1]:
		var step := BAR.y if way == 0 else 0.62
		var count := maxi(1, roundi(box.size[way] / step))
		for i in count:
			var at := box.position[way] + (i + 0.5) * box.size[way] / count
			var from := Vector2(at, box.position.y - 1.0) if way == 0 else Vector2(box.position.x - 1.0, at)
			var to := Vector2(at, box.end.y + 1.0) if way == 0 else Vector2(box.end.x + 1.0, at)
			for line in Geometry2D.intersect_polyline_with_polygon([from, to], inner[0]):
				var long := line[0].distance_to(line[-1])
				if long < 0.04:
					continue
				var mid := (line[0] + line[-1]) / 2.0
				var size := Vector3(BAR.x, BAR.z, long + 0.02) if way == 0 else Vector3(long + 0.02, 0.1, 0.05)
				kit.block("iron" if way == 0 else "gun", size, ShipKit.at(mid.x, y - (0.006 if way == 0 else 0.03) - size.y / 2.0, mid.y), 0.5, 0.3)


## To starboard on its platform: a desk against the wall with two screens, for whoever minds the drives.
func _station(kit: WornKit) -> void:
	var desk: GrayBlock = get_node("Station")
	var screens: GrayBlock = get_node("StationScreens")
	desk.drawn = false
	screens.drawn = false
	BridgeDeck.desk_of_screens(kit, desk, screens)


## To port on its platform: three lockers, one of them red.
func _lockers(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Lockers")
	block.drawn = false
	var on := V2Fittings.side_of(block, PI / 2.0)
	kit.block("gun", block.size - Vector3.ONE * 0.04, block.transform)
	var wide := on.length / 3.0
	for i in 3:
		var place := on.at((i + 0.5) * wide, on.height / 2.0, -0.02)
		kit.plate(["petrol", "oxide", "petrol"][i], Vector2(wide - 0.03, on.height - 0.1), place, 0.02)
		for k in 2:
			kit.vent("ash", Vector2(wide * 0.6, 0.14), on.at((i + 0.5) * wide, on.height * (0.2 + 0.64 * k), 0.0))
		kit.block("iron", Vector3(0.03, 0.16, 0.012), on.at((i + 0.86) * wide, on.height * 0.5, 0.004), 0.42, 0.45)
	kit.name_plate("SUITS", on.at(1.5 * wide, on.height * 0.68, 0.0), wide - 0.08, "oxide")


func _floor_deck(kit: WornKit) -> void:
	var y := V2Layout.floor_y(room)
	const GRID := 14.45
	kit.deck(Rect2(LADDER.end.x, FORE, HALF - LADDER.end.x, GRID - FORE), y, 1.2)
	flat_deck(kit, Rect2(-HALF, FORE, LADDER.size.x, LADDER.position.y - FORE), y)
	flat_deck(kit, Rect2(-HALF, LADDER.end.y, LADDER.size.x, GRID - LADDER.end.y), y)
	grated(kit, Rect2(-HALF, GRID, 2.0 * HALF, EDGE - GRID), y)


func _under(kit: WornKit) -> void:
	var trays: Array[Vector2] = [LAMP]
	var tints: Array[String] = ["gun", "umber", "alloy"]
	V2Panels.ceiling(kit, Rect2(LADDER.end.x, FORE, HALF - LADDER.end.x, EDGE - FORE), UNDER, trays, tints, Vector2(2.4, 1.2))
	for part: Vector2 in [Vector2(FORE, LADDER.position.y), Vector2(LADDER.end.y, EDGE)]:
		V2Panels.slope(kit, ceiling_wall(Rect2(-HALF, part.x, LADDER.size.x, part.y - part.x), UNDER), "blank", "gun")
	lamp_tray(kit, Vector3(LAMP.x, UNDER, LAMP.y), true)
	for x: float in [-5.5, -2.7, 2.7, 5.5]:
		kit.block("gun", Vector3(0.16, 0.09, EDGE - FORE), ShipKit.at(x, UNDER - 0.045, (FORE + EDGE) / 2.0))
		for i in 3:
			kit.bolt(ShipKit.at(x, UNDER - 0.09, FORE + 0.3 + i * 0.85, Vector3(PI / 2.0, 0, 0)), 0.022, 0.012)
	# The sides of the hole for the ladder.
	var deck_at := V2Layout.floor_y(room)
	for face: Array in [["fore", LADDER.position.y, LADDER.position.x, LADDER.end.x], ["aft", LADDER.end.y, LADDER.position.x, LADDER.end.x],
			["starboard", LADDER.end.x, LADDER.position.y, LADDER.end.y]]:
		var side := flat_wall(face[0], face[1], face[2], face[3], UNDER + (0.004 if face[0] == "starboard" else 0.0), deck_at - (0.008 if face[0] == "starboard" else 0.004))
		kit.plate("gun", Vector2(side.length, side.height), side.at(side.length / 2.0, side.height / 2.0), 0.012)
	# The beam along the open edge.
	var on := flat_wall("fore", EDGE, -HALF, HALF, UNDER, V2Layout.floor_y(room))
	backing(kit, flat_wall("fore", EDGE, -HALF, HALF, UNDER, V2Layout.floor_y(room) - 0.014))
	kit.plate("gun", Vector2(on.length, on.height - 0.02), on.at(on.length / 2.0, on.height / 2.0), 0.03)
	for high: float in [0.02, on.height - 0.036]:
		kit.block("gun", Vector3(on.length, 0.04, 0.09), on.at(on.length / 2.0, high, 0.045))
	for i in 15:
		kit.block("gun", Vector3(0.025, on.height - 0.08, 0.075), on.at(0.02 + i * (on.length - 0.04) / 14.0, on.height / 2.0, 0.0375))
	for side: float in [-1.0, 1.0]:
		kit.hazard(Vector2(1.5, 0.16), on.at(on.length / 2.0 + side * 3.9, on.height / 2.0, 0.031))


func _fore_wall(kit: WornKit) -> void:
	var z := wall_at("fore")
	var low := V2Layout.floor_y(room)
	var designs: Array[String] = ["locker", "patched", "padded", "vent", "moulded", "service"]
	var number := 0
	for side: float in [-1.0, 1.0]:  # Beside them a sheet cut to the side wall.
		for layer: Array in [["soot", 0.0, -0.01, 0.006, 0.0], ["umber", 0.0, 0.0, 0.03, WornKit.GAP]]:
			piece(kit, layer[0], [Vector3(side * PANELS_HALF, low, z + layer[2]), Vector3(side * HALF, low, z + layer[2]), Vector3(side * HALF, BEND, z + layer[2]),
				Vector3(side * PANELS_HALF, PANELS, z + layer[2])], Vector3.BACK, layer[3], layer[4])
		for y: float in [0.2, 0.95, 1.7]:
			for x: float in [PANELS_HALF + 0.09, HALF - 0.09]:
				kit.bolt(ShipKit.at(side * x, low + y - 0.09, z + 0.03), 0.016, 0.01)
	for free in between(-PANELS_HALF, PANELS_HALF, door_spans("fore")):
		var count := maxi(1, roundi((free.y - free.x) / 2.4))
		var wide := (free.y - free.x) / count
		for i in count:
			var on := flat_wall("fore", z, free.x + i * wide, free.x + (i + 1) * wide, low, PANELS)
			V2Panels.bay(kit, on, designs[number % designs.size()], V2EngineRoom.PAINT if number % 2 else V2EngineRoom.PAINT_2)
			number += 1
	# Over that, where the side walls lean in.
	var top := V2Layout.top_y(room)
	const LEAN := V2EngineRoom.TIERS[4] - BEND
	const FOOT := PANELS_HALF
	for i in 4:
		var a := -1.0 + i / 2.0
		var b := a + 0.5
		var corners := PackedVector3Array([Vector3(a * FOOT, PANELS, z), Vector3(b * FOOT, PANELS, z),
			Vector3(b * (HALF - LEAN), top, z), Vector3(a * (HALF - LEAN), top, z)])
		piece(kit, V2EngineRoom.SLOPE_TINTS[i], corners, Vector3.BACK, 0.03)
	piece(kit, "soot", [Vector3(-FOOT, PANELS, z - 0.01), Vector3(FOOT, PANELS, z - 0.01), Vector3(HALF - LEAN, top, z - 0.01), Vector3(LEAN - HALF, top, z - 0.01)], Vector3.BACK, 0.006, 0.0)
	kit.tube("gun", 0.05, [Vector3(-FOOT, PANELS, z), Vector3(FOOT, PANELS, z)], Transform3D.IDENTITY, false)
	for x: float in [-1.4, 1.4]:
		kit.name_plate("ENGINE DECK" if x < 0.0 else "GAS", ShipKit.at(x, 5.75, z + V2Panels.DEPTH + 0.014), 1.0)
