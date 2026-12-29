extends Node3D
## What the crew-deck hall and the common space round the hatch are dressed with:
## a sleeper ship's hallway, and a lounge of one crate and two stools. Only the
## lounge and the fitted camera screens collide. bridge_ladder.gd frames the opening at the hall's fore end,
## and observation_deck.gd the doorway at its aft end.

const DECK_Y := 3.5
const FORE := -6.85
const AFT := 3.35
## Aft of here the hall's starboard side opens into the common space.
const OPEN_Z := -1.85
const COMMON := AABB(Vector3(0, DECK_Y, OPEN_Z), Vector3(6.85, 3, AFT - OPEN_Z))
## The room on the other side of the hall's end, behind the wall of Crew 3.
const CREW_3_X := 1.65
## The first four go right round the hall. The rest only stand on the port wall.
const RIBS: Array[float] = [-6.72, -5.44, -3.56, -1.86, -1.2, 0.62, 2.0, 3.22]
const WHOLE_RIBS := 4
## The side doorways: which side, the middle's z, the width and the sign.
const DOORS: Array = [
	[-1, -4.5, 1.4, "Crew 1"],
	[-1, -0.3, 1.4, "Crew 2"],
	[1, -4.5, 1.4, "Crew 3"],
]
const DOOR_DEPTH := 0.42
## Each frame stands this far proud of the opening it lines, or the two flicker.
const PROUD := 0.005
const HATCH := Vector2(2.85, 2)
## Tiles whose middle is nearer the hatch than this are left out.
const HATCH_CLEAR := 1.9
## The aft cornice stops here, clear of the observation deck's sign.
const AFT_CORNICE_X := 1.0
const TABLE := Vector3(5.9, DECK_Y, 2.6)
const STOOLS: Array[Vector2] = [Vector2(4.9, 2.9), Vector2(5.9, 1.75)]


func _ready() -> void:
	var kit := ShipKit.new()
	_hall(kit)
	_common_space(kit)
	_floor(kit)
	_lounge(kit)
	add_child(kit.build("Dressing"))


func _hall(kit: ShipKit) -> void:
	for i in RIBS.size():
		if i < WHOLE_RIBS:
			kit.hall_rib(RIBS[i], DECK_Y)
		else:
			kit.block("frame", Vector3(0.1, 2.1, ShipKit.RIB_WIDTH), ShipKit.at(-1.33, DECK_Y + 1.5, RIBS[i]), 0.02)
	kit.hall_bays(-1, RIBS, "p.xp.dp", "plum", DECK_Y)
	kit.hall_bays(1, RIBS.slice(0, WHOLE_RIBS), "p.p", "plum", DECK_Y)
	# Each side of the opening to the bridge ladder.
	for side: float in [-1.0, 1.0]:
		kit.panel("panel", Vector2(0.32, 1.95), ShipKit.at(side * 1.09, DECK_Y + 1.48, FORE))
	for door: Array in DOORS:
		var turn: float = -door[0] * PI / 2.0
		kit.doorway(ShipKit.at(door[0] * 1.5, DECK_Y - PROUD, door[1], Vector3(0, turn, 0)), door[2] - 2.0 * PROUD, DOOR_DEPTH)
		# On the slope above the door, facing down into the hall.
		kit.sign_plate(door[3], ShipKit.at(door[0] * 1.1, DECK_Y + 2.755, door[1], Vector3(PI / 4.0, turn, 0)), Vector2(0.9, 0.24))


func _common_space(kit: ShipKit) -> void:
	var aft := ShipKit.wall(COMMON, "aft")
	var starboard := ShipKit.wall(COMMON, "starboard")
	var fore := ShipKit.wall(AABB(Vector3(CREW_3_X, DECK_Y, OPEN_Z), Vector3(COMMON.end.x - CREW_3_X, 3, 1)), "fore")
	kit.bays(aft, "dDppd", "bone", [aft.span(-0.85, 0.85)])
	# The open bay is beside the camera screens' mount, not behind it.
	kit.bays(starboard, "xdDd", "bone")
	kit.bays(fore, "dpbd", "bone")
	kit.cornice(starboard)
	kit.strips(starboard)
	kit.cornice(fore, false)
	aft.length -= AFT_CORNICE_X
	kit.cornice(aft, true, false)
	kit.ceiling(COMMON, "bone")
	var screens := ShipKit.at(6.79, DECK_Y + 1.55, 0.7, Vector3(0, -PI / 2.0, 0))
	kit.upgrade("camera_screens", kit.mount("Camera screens", Vector2(1.1, 0.9), screens), _camera_screens(screens))


## Four dark screens in one frame. The design page has none.
func _camera_screens(place: Transform3D) -> Node3D:
	var kit := ShipKit.new()
	var size := Vector3(1.1, 0.9, 0.12)
	var middle := place * ShipKit.at(0, 0, 0.04)
	kit.block("frame", size, middle, 0.03)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.block("ink", Vector3(0.47, 0.37, 0.03), place * ShipKit.at(x * 0.255, y * 0.205, 0.1), 0.012, ShipKit.GLOSS)
	kit.solid(size, middle)
	return kit.build()


func _floor(kit: ShipKit) -> void:
	kit.tiles(COMMON, func(cell: Rect2) -> bool: return cell.get_center().distance_to(HATCH) < HATCH_CLEAR)
	# The whole hall, then the port half beside the common space's own tiles.
	_hall_tiles(kit, FORE, OPEN_Z, -0.86, 0.86)
	_hall_tiles(kit, OPEN_Z, AFT, -0.86, -0.015)


func _hall_tiles(kit: ShipKit, from: float, to: float, port: float, starboard: float) -> void:
	var count := roundi((to - from) / 1.24)
	var step := (to - from) / count
	for i in count:
		kit.panel("tile", Vector2(starboard - port, step - 0.03), ShipKit.at((port + starboard) / 2.0, DECK_Y,
			from + (i + 0.5) * step, Vector3(-PI / 2.0, 0, 0)), 0.012, 0.05)


func _lounge(kit: ShipKit) -> void:
	var turn := Vector3(0, 0.1, 0)
	var top := Vector3(1.1, 0.07, 0.7)
	var top_place := ShipKit.at(TABLE.x - 0.05, TABLE.y + 0.75, TABLE.z, turn)
	kit.crate("bone", Vector3(1, 0.7, 0.8), ShipKit.at(TABLE.x, TABLE.y + 0.35, TABLE.z, turn))
	kit.block("panel", top, top_place)
	kit.solid(top, top_place)
	for stool in STOOLS:
		kit.cylinder("teal", 0.2, 0.42, ShipKit.at(stool.x, DECK_Y + 0.21, stool.y), -1.0, ShipKit.MATTE)
		kit.cylinder("dark", 0.21, 0.05, ShipKit.at(stool.x, DECK_Y + 0.44, stool.y))
		kit.round_solid(0.21, 0.465, ShipKit.at(stool.x, DECK_Y + 0.2325, stool.y))
