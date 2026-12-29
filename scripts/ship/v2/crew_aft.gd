extends WornRoom
## The crew deck's aft passage, open to the hold over its railing (docs/PLAN.md, V2, 4C): grated
## between the galleries, with a maintenance terminal in the middle and the two doors to the
## observation deck.

const MIX := {"bone": 6, "putty": 8, "ash": 3, "olive": 1}
const DARK_MIX := {"putty": 5, "ash": 4, "gun": 3}
## Frames across the passage, between the terminal and the doors (x).
const FRAMES: Array[float] = [-1.9, 1.9]
## Lamps across the ceiling, forward of the rail, and those that burn. Each of these has a light.
const LAMPS: Array[float] = [-3.3, 0.0, 3.3]
const LIT: Array[float] = [-3.3, 3.3]
const LAMP_Z := 11.25


func _dress() -> void:
	var kit := WornKit.new(224)
	kit.handles = false
	var area := inner()
	var fore := area.position.y - V2Layout.HALF_WALL
	var low := V2Layout.floor_y(room)
	var top := V2Layout.top_y(room)
	var aft := wall_at("aft")
	for free in between(area.position.x, area.end.x, door_spans("aft")):
		kit.plates(flat_wall("aft", aft, free.x, free.y, low, top - SLOPE), 0.27, MIX)
	var whole := flat_wall("aft", aft, area.position.x, area.end.x, low, top)
	kit.plates(slope_wall(whole), 0.2, MIX)
	for x in FRAMES:
		frame(kit, whole, area.end.x - x, aft - fore)
	for side: String in ["port", "starboard"]:
		for free in between(fore, aft, door_spans(side)):
			kit.plates(flat_wall(side, wall_at(side), free.x, free.y, low, top - SLOPE), 0.3, MIX)
		kit.plates(flat_wall(side, wall_at(side), fore, aft, top - SLOPE, top), 0.0, MIX)
	var trays: Array[Vector2] = []
	for x in LAMPS:
		trays.append(Vector2(x, LAMP_Z))
		lamp_tray(kit, Vector3(x, top, LAMP_Z), x in LIT, true)
	ceiling(kit, Rect2(area.position.x, fore, area.size.x, aft - SLOPE - fore), top, trays, DARK_MIX, true)
	# Plain plates where the names are, in line with the galleries.
	var hold := V2Layout.outline("hold")
	var edge := absf(hold[0].x)
	grated(kit, Rect2(-edge, fore, 2.0 * edge, aft - fore), low)
	for x: float in [area.position.x, edge]:
		flat_deck(kit, Rect2(x, fore, area.end.x - edge, aft - fore), low, 2)
	for way: float in [-1.0, 1.0]:
		_end_post(kit, Vector2(way * edge, fore), Vector2(way, 1.0), false)
	_dress_doorways(kit, top - low - SLOPE)
	_terminal(kit, aft, low)
	var mesh := kit.build("Dressing")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	_alarm_lenses()


func _terminal(kit: WornKit, aft: float, low: float) -> void:
	var block: GrayBlock = get_node("Terminal")
	block.drawn = false
	var place := Transform3D(Basis(Vector3.UP, PI), Vector3(block.position.x, low, aft))
	V2Fittings.terminal(kit, place)
	kit.bulkhead_lamp(place * ShipKit.at(0.16, 1.7, 0.015), "amber", true, 0.035)
