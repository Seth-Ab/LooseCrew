extends WornRoom
## The crew deck's aft passage, open to the hold over its railing (docs/PLAN.md, V2, 4C): grated
## between the galleries, with a maintenance terminal in the middle and the two doors to the
## observation deck.

## What the bays are, by the middle of each across the ship.
const BAYS := {-5.1: "blank", -2.4: "moulded", -1.2: "service", 0.0: "steel", 1.2: "cables", 2.4: "patched", 5.1: "blank"}
const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "olive"}
const SLOPES: Array[String] = ["plain", "vent", "plain"]
const CEILING_TINTS: Array[String] = ["ash", "putty", "ash"]
## Between them, the wall behind the terminal is in three.
const TERMINAL_BAY := 0.62
## Frames across the passage, between the terminal and the doors (x).
const FRAMES: Array[float] = [-1.9, 1.9]
## Lamps across the ceiling, forward of the rail, and those that burn. Each of these has a light.
const LAMPS: Array[float] = [-3.3, 0.0, 3.3]
const LIT: Array[float] = [-3.3, 3.3]
const LAMP_Z := 11.25


func _dress() -> void:
	var kit := WornKit.new(224)
	kit.handles = false
	kit.tidy()
	var area := inner()
	var fore := area.position.y - V2Layout.HALF_WALL
	var low := V2Layout.floor_y(room)
	var top := V2Layout.top_y(room)
	var aft := wall_at("aft")
	var whole := flat_wall("aft", aft, area.position.x, area.end.x, low, top)
	var cut := 0.0
	for slope: Dictionary in slopes():
		cut = slope.cut
	var taken := door_spans("aft")
	var framed: Array[Vector2] = []
	for x in FRAMES:
		framed.append(Vector2(x - BANDS[0].x / 2.0, x + BANDS[0].x / 2.0))
	for x: float in [-TERMINAL_BAY, TERMINAL_BAY]:
		taken.append(Vector2(x, x))
	for free in between(area.position.x, area.end.x, taken + framed):
		V2Panels.bay(kit, flat_wall("aft", aft, free.x, free.y, low, top - cut), V2Hold.nearest(BAYS, (free.x + free.y) / 2.0), PAINT)
	for side: String in ["port", "starboard"]:
		for free in between(fore, aft - 0.048, door_spans(side)):
			V2Panels.bay(kit, flat_wall(side, wall_at(side), free.x, free.y, low, top - cut), "blank", PAINT)
		backing(kit, flat_wall(side, wall_at(side), aft - 0.048, aft, low, top - cut))
	for slope: Dictionary in slopes():
		if slope.wall != "aft":
			V2Panels.slope(kit, slope_face(slope, fore, aft), "ribbed", "putty")
			continue
		var pieces := between(slope.from, slope.to, framed.duplicate())
		for i in pieces.size():
			V2Panels.slope(kit, slope_face(slope, pieces[i].x, pieces[i].y), SLOPES[i % SLOPES.size()], "putty")
	for way: float in [-1.0, 1.0]:  # Over the seam where two slopes meet.
		var corner := Vector3(way * area.end.x, top - cut, aft)
		kit.tube("gun", 0.05, [corner, corner + Vector3(-way, 1, -1) * cut], Transform3D.IDENTITY, false)
	for x in FRAMES:
		frame(kit, whole, area.end.x - x, aft - fore, cut)
	var trays: Array[Vector2] = []
	for x in LAMPS:
		trays.append(Vector2(x, LAMP_Z))
		lamp_tray(kit, Vector3(x, top, LAMP_Z), x in LIT, true)
	V2Panels.ceiling(kit, Rect2(area.position.x + cut, fore, area.size.x - 2.0 * cut, aft - cut - fore), top, trays, CEILING_TINTS, Vector2(1.8, 1.8), true)
	# Plain plates where the names are, in line with the galleries.
	var hold := V2Layout.outline("hold")
	var edge := absf(hold[0].x)
	grated(kit, Rect2(-edge, fore, 2.0 * edge, aft - fore), low)
	for x: float in [area.position.x, edge]:
		flat_deck(kit, Rect2(x, fore, area.end.x - edge, aft - fore), low, 2)
	for way: float in [-1.0, 1.0]:
		_end_post(kit, Vector2(way * edge, fore), Vector2(way, 1.0), false)
	slope_seams(kit)
	_dress_doorways(kit, top - low - cut)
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
