extends Node3D
## What the main corridor is dressed with: a station module, bought whole. It's
## the crew locker's hallway too. Nothing here collides or crosses the floor.

const FORE := -6.85
const AFT := 3.85
const RIBS: Array[float] = [-6.72, -5.74, -3.26, -1.74, 0.4, 2.74, 3.72]
## The side doorways: which side, the middle's z, the width and the sign.
const DOORS: Array = [
	[-1, -4.5, 2.0, "Artillery port"],
	[1, -4.5, 2.0, "Artillery starboard"],
	[-1, 1.5, 2.0, "Utility"],
	[1, -0.6, 1.8, "Cargo and ladder"],
]
## The doorways at the ends, to the bridge and the engine room.
const END_DOORS: Array[float] = [-7.0, 4.0]
const DOOR_DEPTH := 0.42
## Each frame stands this far proud of the opening it lines, or the two flicker.
const PROUD := 0.005
## The end signs hang under the ceiling rail, which would cross their lettering.
const END_SIGN_Y := 2.59
const TILE := Vector2(1.72, 1.2)
const TILE_STEP := 1.24


func _ready() -> void:
	var kit := ShipKit.new()
	for z in RIBS:
		kit.hall_rib(z)
	kit.hall_bays(-1, RIBS, "p.db.p", "teal")
	kit.hall_bays(1, RIBS, "p.x.pp", "teal")
	_floor(kit)
	for z in END_DOORS:
		kit.doorway(ShipKit.at(0, -PROUD, z), 2.0 - 2.0 * PROUD, DOOR_DEPTH)
	for door: Array in DOORS:
		var turn: float = -door[0] * PI / 2.0
		kit.doorway(ShipKit.at(door[0] * 1.5, -PROUD, door[1], Vector3(0, turn, 0)), door[2] - 2.0 * PROUD, DOOR_DEPTH)
		# On the slope above the door, facing down into the hall.
		kit.sign_plate(door[3], ShipKit.at(door[0] * 1.1, 2.755, door[1], Vector3(PI / 4.0, turn, 0)), Vector2(1.5, 0.24))
	kit.sign_plate("Bridge", ShipKit.at(0, END_SIGN_Y, -6.62), Vector2(1.0, 0.24))
	kit.sign_plate("Engine room", ShipKit.at(0, END_SIGN_Y, 3.61, Vector3(0, PI, 0)))
	add_child(kit.build("Dressing"))


func _floor(kit: ShipKit) -> void:
	var from := FORE + 0.02
	while from < AFT - 0.3:
		# The last tile is cut to fit.
		var length := minf(TILE.y, AFT - 0.02 - from)
		kit.panel("tile", Vector2(TILE.x, length), ShipKit.at(0, 0, from + length / 2.0, Vector3(-PI / 2.0, 0, 0)), 0.012, 0.05)
		from += TILE_STEP
