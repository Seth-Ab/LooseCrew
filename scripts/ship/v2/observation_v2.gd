class_name V2Observation
extends WornRoom
## The observation deck, a balcony over the engine room: plates with a grating along its open
## edge, a steel beam round that, its underside, which is the ceiling over the engine room's
## doors, and its wall with the two doors. The engine room has its other walls and its ceiling,
## and the railings are V2Room's.

const LADDER := Rect2(-6.8, 13.0, 1.2, 1.2)
const HALF := 6.8
const FORE := 12.9
const EDGE := 15.25
const UNDER := 3.0
## Over the doors, between the lamps' posts.
const LAMP := Vector2(0, 13.95)


func _dress() -> void:
	var kit := WornKit.new(240)
	kit.handles = false
	kit.tidy()
	_floor_deck(kit)
	_under(kit)
	_fore_wall(kit)
	_dress_doorways(kit, 6.1)
	var mesh := kit.build("Dressing")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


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
	kit.name_plate("NO STEP PAST THE RAIL", on.at(on.length / 2.0, on.height / 2.0, 0.03), 1.3, "oxide")


func _fore_wall(kit: WornKit) -> void:
	var z := wall_at("fore")
	var low := V2Layout.floor_y(room)
	const BEND := 6.1
	var designs: Array[String] = ["locker", "patched", "padded", "vent", "moulded", "service"]
	var number := 0
	# The posts in the corners (V2EngineRoom) cover what's left.
	for side: float in [-1.0, 1.0]:
		backing(kit, flat_wall("fore", z, side * (HALF - 0.02) - 0.02, side * (HALF - 0.02) + 0.02, low, BEND))
	for free in between(0.04 - HALF, HALF - 0.04, door_spans("fore")):
		var count := maxi(1, roundi((free.y - free.x) / 2.4))
		var wide := (free.y - free.x) / count
		for i in count:
			var on := flat_wall("fore", z, free.x + i * wide, free.x + (i + 1) * wide, low, BEND)
			V2Panels.bay(kit, on, designs[number % designs.size()], V2EngineRoom.PAINT if number % 2 else V2EngineRoom.PAINT_2)
			number += 1
	# Over that, where the side walls lean in.
	var top := V2Layout.top_y(room)
	for i in 4:
		var a := -1.0 + i / 2.0
		var b := a + 0.5
		var corners := PackedVector3Array([Vector3(a * HALF, BEND, z), Vector3(b * HALF, BEND, z),
			Vector3(b * (HALF - 1.7), top, z), Vector3(a * (HALF - 1.7), top, z)])
		piece(kit, V2EngineRoom.SLOPE_TINTS[i], corners, Vector3.BACK, 0.03)
	piece(kit, "soot", [Vector3(-HALF, BEND, z - 0.01), Vector3(HALF, BEND, z - 0.01), Vector3(HALF - 1.7, top, z - 0.01), Vector3(1.7 - HALF, top, z - 0.01)], Vector3.BACK, 0.006, 0.0)
	kit.tube("gun", 0.05, [Vector3(-HALF, BEND, z), Vector3(HALF, BEND, z)], Transform3D.IDENTITY, false)
	for x: float in [-1.4, 1.4]:
		kit.name_plate("ENGINE DECK" if x < 0.0 else "MIND THE GAS", ShipKit.at(x, 6.55, z + 0.03), 1.0)
