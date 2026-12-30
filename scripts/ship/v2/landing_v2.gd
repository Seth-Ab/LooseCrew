extends WornRoom
## The crew deck's landing, where the fore ladder rises between the mess and the hold, open to
## the two-deck hold along its aft railing: a framed lookout gallery with a sloped fore cornice,
## a padded lookout bench under a framed ship's deck map, a bulkhead ship's clock over the
## maintenance terminal, a red fire point, and grated deck around the ladder opening.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")

const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"}
const CEILING_TINTS: Array[String] = ["ash", "putty", "ash"]
const CUT := 0.90
const FRAMES: Array[float] = [-3.95, -1.48, 1.48, 3.95]
const LAMPS: Array[float] = [-3.1, 0.0, 3.1]
const LIT: Array[float] = [-3.1, 3.1]
const LAMP_Z := -7.70

var _area: Rect2
var _low := 0.0
var _top := 0.0
var _fore := 0.0
var _aft := 0.0
var _hole: Rect2


func _ready() -> void:
	# Solid slope slab strictly inside the upper fore corner (z in [-9.10, -8.20], y in [6.10, 7.00]).
	var slope_len := CUT * sqrt(2.0) - 0.06
	var slope := GrayBlock.new()
	slope.name = "ForeSlope"
	slope.size = Vector3(11.0, 0.06, slope_len)
	slope.position = Vector3(0.0, 7.0 - CUT / 2.0 + 0.021, -9.10 + CUT / 2.0 - 0.021)
	slope.rotation = Vector3(-PI / 4.0, 0.0, 0.0)
	slope.drawn = false
	add_child(slope)

	# Solid lookout bench (right of terminal).
	var bench := GrayBlock.new()
	bench.name = "Bench"
	bench.size = Vector3(0.92, 0.48, 0.48)
	bench.position = Vector3(0.82, 3.5 + 0.24, -9.10 + 0.24)
	bench.drawn = false
	add_child(bench)

	# Solid fire point cabinet/extinguisher volume (left of terminal).
	var fire := GrayBlock.new()
	fire.name = "FirePoint"
	fire.size = Vector3(0.42, 0.88, 0.24)
	fire.position = Vector3(-0.84, 3.5 + 1.24, -9.10 + 0.12)
	fire.drawn = false
	add_child(fire)
	super()


func _dress() -> void:
	_area = inner()
	_low = V2Layout.floor_y(room)
	_top = V2Layout.top_y(room)
	_fore = _area.position.y
	_aft = _area.end.y + V2Layout.HALF_WALL
	var opening: Array = V2Layout.data.ladders.fore.opening
	_hole = Rect2(opening[0], opening[2], opening[1] - opening[0], opening[3] - opening[2])

	var kit := WornKit.new(430)
	kit.handles = false
	kit.tidy()

	_fore_wall(kit)
	_side_walls(kit)
	_fore_slope_and_frames(kit)
	_ceiling_and_lamps(kit)
	_deck(kit)
	_hold_edge_beam(kit)
	_dress_doorways(kit, _top - _low - CUT)
	_mess_slope_signs(kit)
	_wash_door_header(kit)
	_terminal(kit)
	_clock(kit)
	_ship_map(kit)
	_bench(kit)
	_fire_point(kit)
	_wayfinding(kit)

	var mesh := kit.build("Dressing")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	_alarm_lenses()


# --- Walls and architectural frames ----------------------------------------------------------

func _fore_wall(kit: WornKit) -> void:
	var framed := _frame_spans()
	var doors := door_spans("fore")
	var wall_top := _top - CUT
	# Center lookout bay split around the terminal so each piece gets a calm panel behind its prop.
	var split: Array[Vector2] = [Vector2(-0.34, -0.34), Vector2(0.34, 0.34)]
	for free in between(_area.position.x, _area.end.x, doors + framed + split):
		var mid := (free.x + free.y) / 2.0
		var design := "plain"
		if mid < -4.0:
			design = "patched"
		elif mid < -0.35:
			design = "steel"
		elif mid < 0.35:
			design = "blank"
		elif mid < 1.4:
			design = "steel"
		else:
			design = "locker"
		V2Panels.bay(kit, flat_wall("fore", _fore, free.x, free.y, _low, wall_top), design, PAINT)
	for f in framed:
		backing(kit, flat_wall("fore", _fore, f.x - 0.01, f.y + 0.01, _low, _top))


func _side_walls(kit: WornKit) -> void:
	# Port wall: flat behind the fore ladder opening, service bay aft of the ladder.
	var port_x := _area.position.x
	var ladder_aft := _hole.end.y
	flat_plates(kit, flat_wall("port", port_x, _fore, ladder_aft, _low, _top - CUT), ["ash", "gun"], 0.8)
	V2Panels.bay(kit, flat_wall("port", port_x, ladder_aft, _aft, _low, _top - CUT), "service", PAINT)
	# Upper port wall: rectangle aft of fore slope, triangle/trapezoid above y = _top - CUT.
	V2Panels.sheets(kit, flat_wall("port", port_x, _fore + CUT, _aft, _top - CUT, _top), Rect2(0, 0, _aft - (_fore + CUT), CUT), "ash")
	piece(kit, "ash", PackedVector3Array([
		Vector3(port_x, _top - CUT, _fore),
		Vector3(port_x, _top - CUT, _fore + CUT),
		Vector3(port_x, _top, _fore + CUT),
	]), Vector3.RIGHT, 0.03)
	backing(kit, flat_wall("port", port_x, _fore, _aft, _top - CUT, _top))

	# Starboard wall: Washroom door at z = -8.05 (spans -8.80..-7.30).
	var star_x := _area.end.x
	for free in between(_fore, _aft, door_spans("starboard")):
		V2Panels.bay(kit, flat_wall("starboard", star_x, free.x, free.y, _low, _top - CUT), "blank", PAINT)
	# Keep the upper wall clear of _wash_door_header (y = 5.96..6.44, z = -8.80..-7.30).
	var wash_top := _low + 2.94
	V2Panels.sheets(kit, flat_wall("starboard", star_x, _fore + CUT, _aft, wash_top, _top), Rect2(0, 0, _aft - (_fore + CUT), _top - wash_top), "ash")
	V2Panels.sheets(kit, flat_wall("starboard", star_x, -7.30, _aft, _top - CUT, wash_top), Rect2(0, 0, _aft - (-7.30), wash_top - (_top - CUT)), "ash")
	piece(kit, "ash", PackedVector3Array([
		Vector3(star_x, wash_top, _fore + CUT),
		Vector3(star_x, wash_top, _fore + (wash_top - (_top - CUT))),
		Vector3(star_x, _top, _fore + CUT),
	]), Vector3.LEFT, 0.03)
	backing(kit, flat_wall("starboard", star_x, _fore, _aft, _top - CUT, _top))


func _fore_slope_and_frames(kit: WornKit) -> void:
	var framed := _frame_spans()
	var slope_designs: Array[String] = ["plain", "ribbed", "vent", "ribbed", "plain"]
	var pieces := between(_area.position.x, _area.end.x, framed.duplicate())
	for i in pieces.size():
		var sw := _fore_slope_wall(pieces[i].x, pieces[i].y)
		V2Panels.slope(kit, sw, slope_designs[i % slope_designs.size()], "putty")
	# Backing behind the frames on the slope, plus a clean foot tube along y = _top - CUT.
	for f in framed:
		var sw := _fore_slope_wall(f.x - 0.01, f.y + 0.01)
		kit.plate("soot", Vector2(sw.length, sw.height), sw.at(sw.length / 2.0, sw.height / 2.0, -0.012), 0.006, 0.8)
	kit.tube("gun", 0.030, [Vector3(_area.position.x, _top - CUT, _fore + 0.01), Vector3(_area.end.x, _top - CUT, _fore + 0.01)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	# Heavy structural ribs running up the fore wall, across the slope, and over the ceiling to the hold edge.
	var whole := flat_wall("fore", _fore, _area.position.x, _area.end.x, _low, _top)
	for x in FRAMES:
		frame(kit, whole, x - _area.position.x, _aft - _fore, CUT)


func _fore_slope_wall(from_x: float, to_x: float) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	var up := (Vector3.UP + Vector3.BACK).normalized()
	var into := (Vector3.BACK - Vector3.UP).normalized()
	out.frame = Transform3D(Basis(Vector3.RIGHT, up, into), Vector3(from_x, _top - CUT, _fore))
	out.length = to_x - from_x
	out.height = CUT * sqrt(2.0)
	return out


func _frame_spans() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for x in FRAMES:
		out.append(Vector2(x - BANDS[0].x / 2.0, x + BANDS[0].x / 2.0))
	return out


# --- Ceiling, floor, hold beam and doors -----------------------------------------------------

func _ceiling_and_lamps(kit: WornKit) -> void:
	var framed := _frame_spans()
	var z0 := _fore + CUT
	var z_len := _aft - z0
	for f in framed:
		var cw := ceiling_wall(Rect2(f.x - 0.01, z0, f.y - f.x + 0.02, z_len), _top)
		kit.plate("soot", Vector2(cw.length, cw.height), cw.at(cw.length / 2.0, cw.height / 2.0, -0.014), 0.004, 0.8)
	for free in between(_area.position.x, _area.end.x, framed.duplicate()):
		var trays: Array[Vector2] = []
		for lx in LAMPS:
			if lx - TRAY.y / 2.0 > free.x + 0.02 and lx + TRAY.y / 2.0 < free.y - 0.02:
				trays.append(Vector2(lx, LAMP_Z))
				lamp_tray(kit, Vector3(lx, _top, LAMP_Z), lx in LIT, true)
		V2Panels.ceiling(kit, Rect2(free.x, z0, free.y - free.x, z_len), _top, trays, CEILING_TINTS, Vector2(1.8, 1.4), true)


func _deck(kit: WornKit) -> void:
	var hold_edge := absf(V2Layout.outline("hold")[0].x)
	# Grated overlook deck across the hold span.
	grated(kit, Rect2(-hold_edge, _fore, 2.0 * hold_edge, _aft - _fore), _low)
	# Starboard end: flat steel deck for STARBOARD GALLERY floor plate.
	flat_deck(kit, Rect2(hold_edge, _fore, _area.end.x - hold_edge, _aft - _fore), _low, 2)
	# Port end: cut cleanly around the fore ladder hole (_hole: x -5.50..-4.30, z -9.10..-7.90).
	flat_deck(kit, Rect2(_area.position.x, _hole.end.y, -hold_edge - _area.position.x, _aft - _hole.end.y), _low, 1)
	flat_deck(kit, Rect2(_hole.end.x, _fore, -hold_edge - _hole.end.x, _hole.size.y), _low, 1)
	# Safety coaming and hazard stripes along the open aft and starboard rims of the fore ladder hole.
	kit.block("gun", Vector3(_hole.size.x + 0.04, 0.032, 0.045), ShipKit.at(_hole.get_center().x + 0.02, _low + 0.008, _hole.end.y + 0.022))
	kit.hazard(Vector2(_hole.size.x, 0.06), ShipKit.at(_hole.get_center().x, _low + 0.003, _hole.end.y + 0.075, Vector3(-PI / 2.0, 0, 0)))
	kit.block("gun", Vector3(0.045, 0.032, _hole.size.y), ShipKit.at(_hole.end.x + 0.022, _low + 0.008, _hole.get_center().y))
	kit.hazard(Vector2(0.06, _hole.size.y), ShipKit.at(_hole.end.x + 0.075, _low + 0.003, _hole.get_center().y, Vector3(-PI / 2.0, 0, 0)))


## Clean steel ceiling trim beam along the aft hold edge (z = -6.85), matching gallery.gd.
func _hold_edge_beam(kit: WornKit) -> void:
	var hold_edge := absf(V2Layout.outline("hold")[0].x)
	kit.block("gun", Vector3(2.0 * hold_edge, 0.06, 0.05), ShipKit.at(0.0, _top - 0.03, _aft - 0.025))


## Place lit MESS AND REC HALL door signs neatly on the fore slope above each Mess doorway.
func _mess_slope_signs(kit: WornKit) -> void:
	for door in V2Layout.doorways(room):
		if door.to == "mess":
			var sw := _fore_slope_wall(door.at.x - 1.0, door.at.x + 1.0)
			var place := sw.at(1.0, WornKit.SIGN_HIGH / 2.0 + 0.06, V2Panels.DEPTH + 0.012)
			_sign(kit, V2Layout.title("mess"), place, 1.55, WornKit.SIGN_HIGH, 0.018)


## Add the WASHROOM door sign over the starboard doorway (since _dress_doorways stopped at top - CUT).
func _wash_door_header(kit: WornKit) -> void:
	for door in V2Layout.doorways(room):
		if door.to == "wash":
			var place := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(_area.end.x, _low + door.height + DOOR_SIDE + 0.24, door.at.y))
			kit.plate("ash", Vector2(door.width + 2.0 * DOOR_SIDE - WornKit.GAP, 0.44), place, 0.02, 0.85)
			_sign(kit, V2Layout.title("wash"), place * ShipKit.at(0, 0, 0.02), 1.15, WornKit.SIGN_HIGH)


# --- Lookout fittings and storytelling -------------------------------------------------------

func _terminal(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Terminal")
	block.drawn = false
	var place := ShipKit.at(block.position.x, _low, _fore)
	V2Fittings.terminal(kit, place)
	kit.bulkhead_lamp(place * ShipKit.at(0.18, 1.66, 0.015), "amber", true, 0.035)


## Classic bulkhead ship's clock centered above the terminal so crew coming up the ladder see it.
func _clock(kit: WornKit) -> void:
	var at := ShipKit.at(0.0, _low + 2.06, _fore + V2Panels.DEPTH + 0.004)
	kit.turned("gun", [Vector2(0.24, 0.0), Vector2(0.24, 0.028), Vector2(0.21, 0.038), Vector2(0.195, 0.038), Vector2(0.195, 0.018), Vector2(0.0, 0.018)], at, 0.48, 0.25, 28)
	kit.turned("brass", [Vector2(0.215, 0.028), Vector2(0.215, 0.044), Vector2(0.192, 0.044), Vector2(0.192, 0.028)], at, 0.38, 0.45, 28)
	kit.turned("letters", [Vector2(0.190, 0.018), Vector2(0.190, 0.021), Vector2(0.0, 0.021)], at, 0.72, 0.0, 28)
	for i in 12:
		kit.block("ink", Vector3(0.009 if i % 3 else 0.014, 0.026 if i % 3 else 0.042, 0.003),
			at * ShipKit.at(0, 0, 0.025, Vector3(0, 0, i * PI / 6.0)) * ShipKit.at(0, 0.156, 0))
	kit.block("ink", Vector3(0.014, 0.10, 0.003), at * ShipKit.at(0, 0, 0.029, Vector3(0, 0, -0.85)) * ShipKit.at(0, 0.040, 0))
	kit.block("ink", Vector3(0.009, 0.145, 0.003), at * ShipKit.at(0, 0, 0.034, Vector3(0, 0, 1.35)) * ShipKit.at(0, 0.060, 0))
	kit.turned("brass", [Vector2(0.016, 0.036), Vector2(0.016, 0.042), Vector2(0.0, 0.042)], at, 0.38, 0.45, 12)
	kit.name_plate("SHIP TIME", at * ShipKit.at(0, 0.33, 0.0), 0.56, "navy")


## Big old framed cutaway deck map of the Jerry-Rig v2 above the lookout bench.
func _ship_map(kit: WornKit) -> void:
	var at := ShipKit.at(0.82, _low + 1.56, _fore + V2Panels.DEPTH + 0.004)
	var size := Vector2(0.92, 0.64)
	kit.plate("umber", size + Vector2.ONE * 0.06, at, 0.024)
	kit.plate("navy", size, at * ShipKit.at(0, 0, 0.024), 0.006, 0.55)
	kit.bolts(at * ShipKit.at(0, 0, 0.024), size + Vector2.ONE * 0.03, 0.02, 0.01)
	# Ship hull silhouette (bow to left, stern to right) in aged bone/sand blueprint lines.
	var hull := PackedVector2Array([
		Vector2(-0.38, 0.0), Vector2(-0.28, 0.14), Vector2(-0.08, 0.19), Vector2(0.24, 0.19),
		Vector2(0.37, 0.13), Vector2(0.37, -0.13), Vector2(0.24, -0.19), Vector2(-0.08, -0.19), Vector2(-0.28, -0.14),
	])
	kit.prism("sand", hull, 0.004, at * ShipKit.at(0, 0.01, 0.033))
	var inner_hull := PackedVector2Array([
		Vector2(-0.35, 0.0), Vector2(-0.26, 0.12), Vector2(-0.07, 0.165), Vector2(0.22, 0.165),
		Vector2(0.34, 0.11), Vector2(0.34, -0.11), Vector2(0.22, -0.165), Vector2(-0.07, -0.165), Vector2(-0.26, -0.12),
	])
	kit.prism("navy", inner_hull, 0.004, at * ShipKit.at(0, 0.01, 0.037))
	# Key rooms marked on the blueprint: Bridge, Mess, Hold, Engine Room.
	kit.plate("petrol", Vector2(0.11, 0.12), at * ShipKit.at(-0.25, 0.01, 0.041), 0.004)
	kit.plate("olive", Vector2(0.11, 0.16), at * ShipKit.at(-0.12, 0.01, 0.041), 0.004)
	kit.plate("letters", Vector2(0.22, 0.14), at * ShipKit.at(0.08, 0.01, 0.041), 0.004)
	kit.plate("oxide", Vector2(0.11, 0.16), at * ShipKit.at(0.26, 0.01, 0.041), 0.004)
	# Glowing amber "you are here" indicator right between Mess and Hold.
	kit.lamp("screen", Vector3(0.026, 0.026, 0.008), at * ShipKit.at(-0.04, 0.01, 0.045), 0.24)
	kit.sticker(Vector2(0.46, 0.07), at * ShipKit.at(0.0, -0.23, 0.031), "paper", "JERRY-RIG II  CREW DECK")
	kit.name_plate("DECK PLAN", at * ShipKit.at(0.0, 0.44, 0.0), 0.66, "navy")


## Padded lookout bench strictly inside the solid Bench GrayBlock (0.82, 3.74, -8.86; 0.92 x 0.48 x 0.48).
func _bench(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Bench")
	var base := ShipKit.at(block.position.x, _low, block.position.z)
	for sx: float in [-0.39, 0.39]:
		for sz: float in [-0.18, 0.18]:
			kit.block("gun", Vector3(0.045, 0.34, 0.045), base * ShipKit.at(sx, 0.17, sz))
		kit.block("alloy", Vector3(0.035, 0.03, 0.36), base * ShipKit.at(sx, 0.12, 0.0))
	for k in 3:
		kit.block("alloy", Vector3(0.76, 0.02, 0.06), base * ShipKit.at(0.0, 0.13, -0.10 + k * 0.10))
	kit.block("umber", Vector3(0.90, 0.045, 0.46), base * ShipKit.at(0.0, 0.355, 0.0))
	SoftParts.cushion(kit, "vinyl", Vector3(0.88, 0.105, 0.44), base * ShipKit.at(0.0, 0.425, 0.0), true, 0.012, 3, "rug_dark", 0.25)
	# Slim padded backrest bolster flat against the steel wall behind the bench (<= 0.108 m off wall).
	SoftParts.cushion(kit, "pad", Vector3(0.88, 0.30, 0.065), ShipKit.at(block.position.x, _low + 0.74, _fore + 0.072), false, 0.0, 3, "rug_dark", 0.2)


## Industrial red fire point: extinguisher in wall brackets, break-glass alarm box, fire blanket.
func _fire_point(kit: WornKit) -> void:
	var block: GrayBlock = get_node("FirePoint")
	var at := ShipKit.at(block.position.x, block.position.y, _fore + V2Panels.DEPTH + 0.004)
	kit.plate("oxide", Vector2(0.56, 1.06), at, 0.018)
	kit.hazard(Vector2(0.52, 0.055), at * ShipKit.at(0, -0.47, 0.020))
	kit.name_plate("FIRE POINT", at * ShipKit.at(0, 0.64, 0.0), 0.64, "oxide")
	var ext_at := ShipKit.at(block.position.x - 0.06, block.position.y - 0.34, _fore + 0.13, Vector3(-PI / 2.0, 0, 0))
	kit.turned("warning", [
		Vector2(0.0, 0.0), Vector2(0.082, 0.0), Vector2(0.084, 0.03),
		Vector2(0.084, 0.46), Vector2(0.072, 0.51), Vector2(0.032, 0.54), Vector2(0.0, 0.54),
	], ext_at, 0.42, 0.1, 18)
	kit.turned("brass", [Vector2(0.028, 0.54), Vector2(0.028, 0.61), Vector2(0.016, 0.62), Vector2(0.0, 0.62)], ext_at, 0.38, 0.45, 12)
	kit.block("iron", Vector3(0.016, 0.018, 0.11), ShipKit.at(block.position.x - 0.06, block.position.y + 0.29, _fore + 0.16, Vector3(0.25, 0, 0)), 0.42, 0.45)
	kit.tube("rubber", 0.012, [
		Vector3(block.position.x - 0.06, block.position.y + 0.24, _fore + 0.15),
		Vector3(block.position.x + 0.06, block.position.y + 0.12, _fore + 0.17),
		Vector3(block.position.x + 0.06, block.position.y - 0.18, _fore + 0.16),
	], Transform3D.IDENTITY, true, 0.7, 0.0, 6)
	kit.turned("rubber", [Vector2(0.014, 0.0), Vector2(0.030, 0.11), Vector2(0.026, 0.11), Vector2(0.012, 0.0)],
		ShipKit.at(block.position.x + 0.06, block.position.y - 0.18, _fore + 0.16, Vector3(PI / 2.0, 0, 0)), 0.75, 0.0, 10)
	for sy: float in [-0.20, 0.06]:
		kit.block("iron", Vector3(0.22, 0.032, 0.045), ShipKit.at(block.position.x - 0.06, block.position.y + sy, _fore + 0.055), 0.42, 0.45)
	kit.sticker(Vector2(0.11, 0.14), ShipKit.at(block.position.x - 0.06, block.position.y - 0.06, _fore + 0.218), "paper", "CO2")
	var call_at := at * ShipKit.at(0.17, 0.24, 0.020)
	kit.block("warning", Vector3(0.11, 0.13, 0.048), call_at * ShipKit.at(0, 0, 0.024))
	kit.plate("letters", Vector2(0.072, 0.072), call_at * ShipKit.at(0, -0.008, 0.048), 0.004)
	kit.lamp("failed", Vector3(0.022, 0.016, 0.006), call_at * ShipKit.at(0, 0.045, 0.052), 0.16)


## Enamel directional plaques over the fore ladder and in the starboard corner.
func _wayfinding(kit: WornKit) -> void:
	var ladder_wall := flat_wall("port", _area.position.x, _fore, _hole.end.y, _low, _top)
	kit.name_plate("FORE LADDER", ladder_wall.at(ladder_wall.length * 0.5, 2.34, 0.020), 0.76, "olive")
	kit.name_plate("HOLD LOOKOUT", ShipKit.at(4.72, _low + 2.48, _fore + V2Panels.DEPTH + 0.005), 0.88, "petrol")
