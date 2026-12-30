extends WornRoom
## The main deck's cross passages: fore (between suit room and workshop) and aft (between hold
## and engine room). Both are 11 m wide across the ship and 1.9 m clear front-to-back, broken
## up by heavy eight-sided frames into a rhythm of short bays centered on the doors, with floor
## plates at the open turns, direction boards, and corner pipes. Aft runs warmer and dirtier
## toward the engine room, with thick flanged pipes emerging through the engine bulkhead.

const RAIL_BAND := Vector2(0.86, 1.14)
## Rib flange width along X and step depth off the walls/ceiling (<= 0.11 m, no collision).
const RIB_W := 0.30
const RIB_CAP_W := 0.18
const RIB_D0 := 0.055
const RIB_D1 := 0.095
## Where the inner wall (shared with workshop/hold) stops at the open turns into port/starboard.
const TURN_X := 3.80
const FORE_FRAMES: Array[float] = [-3.02, -1.26, 1.26, 3.02]
const AFT_FRAMES: Array[float] = [-2.44, 2.44]
const LAMPS_X: Array[float] = [-3.3, 0.0, 3.3]

const FORE_MIX := {"bone": 6, "putty": 7, "ash": 3, "umber": 4, "husk": 1}
const FORE_DARK := {"putty": 5, "ash": 4, "gun": 3, "alloy": 3}
const AFT_MIX := {"umber": 7, "putty": 5, "alloy": 4, "oxide": 3, "ash": 2}
const AFT_DARK := {"umber": 5, "gun": 4, "alloy": 4, "oxide": 2}

var _aft := false
var _port := 0.0
var _starboard := 0.0
var _fore := 0.0
var _aft_z := 0.0
var _top := 0.0
var _outer_side := ""
var _inner_side := ""
var _outer_z := 0.0
var _inner_z := 0.0
var _open_z := 0.0
var _mid_z := 0.0
var _term_span := Vector2.ZERO


func _dress() -> void:
	_aft = room == "aft"
	var area := inner()
	_port = area.position.x
	_starboard = area.end.x
	_fore = area.position.y
	_aft_z = area.end.y
	_top = V2Layout.top_y(room)
	_outer_side = "aft" if _aft else "fore"
	_inner_side = "fore" if _aft else "aft"
	_outer_z = _aft_z if _aft else _fore
	_inner_z = _fore if _aft else _aft_z
	_open_z = (_fore - V2Layout.HALF_WALL) if _aft else (_aft_z + V2Layout.HALF_WALL)
	_mid_z = (_fore + _aft_z) / 2.0

	var term: GrayBlock = get_node("Terminal")
	_term_span = Vector2(term.position.x - term.size.x / 2.0 - 0.04, term.position.x + term.size.x / 2.0 + 0.04)

	var kit := WornKit.new(410 if _aft else 402)
	kit.handles = false
	if _aft:
		kit.wear = 1.0
		kit.rust = 0.8
		kit.grime = 1.35
	else:
		kit.wear = 0.8
		kit.rust = 0.5
		kit.grime = 1.0

	_outer_wall(kit)
	_inner_wall(kit)
	_end_walls(kit)
	_inner_turn_caps(kit)
	_frames(kit)
	_ceiling_and_lamps(kit)
	_deck(kit)
	_overhead_pipes(kit)
	_dress_doorways(kit, _top - SLOPE)
	_hold_slope_sign(kit)
	_terminal(kit)
	_direction_boards(kit)
	if _aft:
		_engine_wall_pipes(kit)
	else:
		_fore_loop_board(kit)

	var mesh := kit.build("Dressing")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	_alarm_lenses()


# --- Walls -----------------------------------------------------------------------------------

func _mix() -> Dictionary:
	return AFT_MIX if _aft else FORE_MIX


func _dark() -> Dictionary:
	return AFT_DARK if _aft else FORE_DARK


func _frame_xs() -> Array[float]:
	return AFT_FRAMES if _aft else FORE_FRAMES


func _frame_spans(xs: Array[float]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for x in xs:
		out.append(Vector2(x - RIB_W / 2.0, x + RIB_W / 2.0))
	return out


func _outer_wall(kit: WornKit) -> void:
	var doors := door_spans(_outer_side)
	var extra_xs: Array[float] = _frame_xs().duplicate()
	if _aft:
		extra_xs.append_array([-4.82, 4.82])
	else:
		extra_xs.append(TURN_X)  # Starboard turn portal leg (port side has terminal below y=1.65).
	var ribs := _frame_spans(extra_xs)
	var no_slope: Array[Vector2] = doors + ribs + ([_term_span] as Array[Vector2])
	for free in between(_port, _starboard, no_slope):
		_low_slope(kit, _outer_side, _outer_z, free)
		backing(kit, flat_wall(_outer_side, _outer_z, free.x, free.y, SLOPE - 0.01, SLOPE + 0.02))
		var wall := flat_wall(_outer_side, _outer_z, free.x, free.y, SLOPE + 0.02, _top - SLOPE)
		if _aft and free.x > -2.30 and free.y < -1.10:
			V2Panels.calm(kit, wall, "steel")
		elif not _aft and free.x > 1.30 and free.y < 2.90:
			V2Panels.calm(kit, wall, "steel")
		else:
			kit.plates(wall, 0.35, _mix())
	# Flat behind the terminal.
	flat_plates(kit, flat_wall(_outer_side, _outer_z, _term_span.x, _term_span.y, 0.0, _top - SLOPE), ["umber", "ash"], 0.7)
	# Backing behind ribs and upper pipe corner.
	for r in ribs:
		backing(kit, flat_wall(_outer_side, _outer_z, r.x - 0.01, r.y + 0.01, 0.0, _top))
	backing(kit, flat_wall(_outer_side, _outer_z, _port, _starboard, _top - SLOPE, _top))


func _inner_wall(kit: WornKit) -> void:
	var doors := door_spans(_inner_side)
	var ribs := _frame_spans(_frame_xs())
	var inner_end := TURN_X - 0.14
	for free in between(-inner_end, inner_end, doors + ribs):
		_low_slope(kit, _inner_side, _inner_z, free)
		backing(kit, flat_wall(_inner_side, _inner_z, free.x, free.y, SLOPE - 0.01, SLOPE + 0.02))
		kit.plates(flat_wall(_inner_side, _inner_z, free.x, free.y, SLOPE + 0.02, RAIL_BAND.x), 0.25, _dark())
		flat_plates(kit, flat_wall(_inner_side, _inner_z, free.x, free.y, RAIL_BAND.x, RAIL_BAND.y), ["ash", "gun"])
		kit.plates(flat_wall(_inner_side, _inner_z, free.x, free.y, RAIL_BAND.y, _top - SLOPE - 0.02), 0.35, _mix())
		backing(kit, flat_wall(_inner_side, _inner_z, free.x, free.y, _top - SLOPE - 0.02, _top - SLOPE + 0.01))
	for r in ribs:
		backing(kit, flat_wall(_inner_side, _inner_z, r.x - 0.01, r.y + 0.01, 0.0, RAIL_BAND.x))
		flat_plates(kit, flat_wall(_inner_side, _inner_z, r.x, r.y, RAIL_BAND.x, RAIL_BAND.y), ["ash", "gun"])
		backing(kit, flat_wall(_inner_side, _inner_z, r.x - 0.01, r.y + 0.01, RAIL_BAND.y, _top))
	# Flat plates behind the grab rail at both 14 cm inner turn gussets.
	for sx: float in [-1.0, 1.0]:
		var gx0 := inner_end if sx > 0.0 else -TURN_X
		var gx1 := TURN_X if sx > 0.0 else -inner_end
		flat_plates(kit, flat_wall(_inner_side, _inner_z, gx0, gx1, RAIL_BAND.x, RAIL_BAND.y), ["ash", "gun"])
	# Upper 45-degree slope along the inner wall, between ribs.
	for free in between(-TURN_X, TURN_X, ribs):
		var sw := slope_wall(flat_wall(_inner_side, _inner_z, free.x, free.y, 0.0, _top))
		if _aft and free.x < 1.55 and free.y > -1.55:
			backing(kit, sw)
			kit.plate("ash", Vector2(sw.length, sw.height), sw.at(sw.length / 2.0, sw.height / 2.0), 0.015)
		else:
			kit.plates(sw, 0.25, _mix())
	for r in ribs:
		var sw := slope_wall(flat_wall(_inner_side, _inner_z, r.x - 0.01, r.y + 0.01, 0.0, _top))
		kit.plate("soot", Vector2(sw.length, sw.height), sw.at(sw.length / 2.0, sw.height / 2.0, -0.012), 0.004, 0.8)


## End walls at port (-5.50) and starboard (+5.50), facing along X into the cross-passage.
func _end_walls(kit: WornKit) -> void:
	var z0 := minf(_outer_z, _open_z)
	var z1 := maxf(_outer_z, _open_z)
	for side: String in ["port", "starboard"]:
		var x := _port if side == "port" else _starboard
		var wall := flat_wall(side, x, z0, z1, 0.0, _top)
		V2Panels.calm(kit, wall, "steel")
		for ez: float in [z0 + 0.04, z1 - 0.04]:
			kit.block("gun", Vector3(0.08, _top, 0.08), ShipKit.at(x + (0.04 if side == "port" else -0.04), _top / 2.0, ez))


## Covers the 0.15 m wall-end thickness where workshop/hold walls end at the open turns.
func _inner_turn_caps(kit: WornKit) -> void:
	var z0 := minf(_inner_z, _open_z)
	var z1 := maxf(_inner_z, _open_z)
	var mid := (z0 + z1) / 2.0
	var deep := absf(z1 - z0) - 0.008
	for sign_x: float in [-1.0, 1.0]:
		var x := sign_x * TURN_X
		kit.block("gun", Vector3(0.056, _top, deep), ShipKit.at(x + sign_x * 0.032, _top / 2.0, mid))
		var in_dir := 1.0 if _aft else -1.0
		kit.block("gun", Vector3(0.136, RAIL_BAND.x, RIB_D0), ShipKit.at(x - sign_x * 0.068, RAIL_BAND.x / 2.0, _inner_z + in_dir * RIB_D0 / 2.0))
		kit.block("gun", Vector3(0.136, _top - SLOPE - RAIL_BAND.y, RIB_D0), ShipKit.at(x - sign_x * 0.068, (RAIL_BAND.y + _top - SLOPE) / 2.0, _inner_z + in_dir * RIB_D0 / 2.0))


## A low 45-degree corner slope along a fore/aft wall, with closed triangular end caps.
func _low_slope(kit: WornKit, side: String, at_z: float, span: Vector2) -> void:
	var base := flat_wall(side, at_z, span.x, span.y, 0.0, SLOPE)
	var x := base.frame.basis.x
	var into := base.frame.basis.z
	var slope := ShipKit.Wall.new()
	slope.frame = Transform3D(Basis(x, (Vector3.UP - into).normalized(), (into + Vector3.UP).normalized()), base.at(0, 0, SLOPE).origin)
	slope.length = base.length
	slope.height = SLOPE * sqrt(2.0)
	kit.plates(slope, 0.25, _mix())
	# Closed end caps perpendicular to X.
	var cap := PackedVector2Array([Vector2.ZERO, Vector2(SLOPE - 0.008, 0), Vector2(0, SLOPE - 0.008)])
	var dir_z := into.z  # +1 on fore wall, -1 on aft wall.
	var rot := Basis(Vector3(0, 0, dir_z), Vector3.UP, Vector3(-dir_z, 0, 0))
	for cx: float in [span.x + 0.011, span.y - 0.011]:
		kit.prism("gun", cap, 0.014, Transform3D(rot, Vector3(cx, 0, at_z)))


# --- Heavy eight-sided frames ----------------------------------------------------------------

func _frames(kit: WornKit) -> void:
	for x in _frame_xs():
		_eight_sided_rib(kit, x)
	# Portal headers at the open turn boundaries (x = +-3.80): tie the turn into the frame rhythm.
	for sign_x: float in [-1.0, 1.0]:
		var x := sign_x * TURN_X
		_turn_portal_beam(kit, x, not _aft and sign_x > 0.0)
	if _aft:
		for x: float in [-4.82, 4.82]:
			_outer_half_rib(kit, x)


## Full eight-sided rib across the passage at X: stepped gun-gray steel ring with bolts,
## open across RAIL_BAND on the inner wall so the grab rail passes undisturbed.
func _eight_sided_rib(kit: WornKit, x: float) -> void:
	var worn_by := kit.wear
	var rusty_by := kit.rust
	kit.wear = 1.05
	kit.rust = 0.85
	var half_w := absf(_aft_z - _fore) / 2.0
	var hall := WornKit.Hall.new(half_w * 2.0, _top, SLOPE)
	var outer := hall.outline(0.0)
	var inner0 := hall.outline(RIB_D0)
	var inner1 := hall.outline(RIB_D1)
	# Map hall X -> ship Z: when not aft, outer wall is fore (-Z -> hall -X = port) and inner is aft (+Z -> hall +X = starboard).
	# Rotate +90 deg around Y so local +X goes to -Z, or -90 deg so local +X goes to +Z.
	# With Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT): local X -> +Z, local Y -> +Y, local Z -> -X.
	var place := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x, 0.0, _mid_z))
	var rail_side := "port" if _aft else "starboard"
	var pipe_corner := "starboard_high" if _aft else "port_high"
	for i in 8:
		var j := (i + 1) % 8
		var side_name: String = WornKit.Hall.SIDES[i]
		if side_name == "floor":
			continue
		if side_name == rail_side:
			var low_y := minf(outer[i].y, outer[j].y)
			var high_y := maxf(outer[i].y, outer[j].y)
			var x_out := outer[i].x
			var x_in0 := inner0[i].x
			var x_in1 := inner1[i].x
			var low_in0 := minf(inner0[i].y, inner0[j].y)
			var high_in0 := maxf(inner0[i].y, inner0[j].y)
			var low_in1 := minf(inner1[i].y, inner1[j].y)
			var high_in1 := maxf(inner1[i].y, inner1[j].y)
			for seg: Array in [[low_y, RAIL_BAND.x, low_in0, RAIL_BAND.x, low_in1, RAIL_BAND.x], [RAIL_BAND.y, high_y, RAIL_BAND.y, high_in0, RAIL_BAND.y, high_in1]]:
				var p0 := PackedVector2Array([Vector2(x_out, seg[0]), Vector2(x_out, seg[1]), Vector2(x_in0, seg[3]), Vector2(x_in0, seg[2])])
				var p1 := PackedVector2Array([Vector2(x_in0, seg[2]), Vector2(x_in0, seg[3]), Vector2(x_in1, seg[5]), Vector2(x_in1, seg[4])])
				if side_name == "port":
					p0.reverse()
					p1.reverse()
				kit.prism("gun", p0, RIB_W, place)
				kit.prism("gun", p1, RIB_CAP_W, place)
		elif side_name == pipe_corner:
			var corner := Vector2(outer[j].x, outer[i].y) if pipe_corner == "port_high" else Vector2(outer[i].x, outer[j].y)
			kit.prism("gun", [outer[i], corner, outer[j], inner0[j], inner0[i]], RIB_W, place)
			kit.prism("gun", [inner0[i], inner0[j], inner1[j], inner1[i]], RIB_CAP_W, place)
		else:
			kit.prism("gun", [outer[i], outer[j], inner0[j], inner0[i]], RIB_W, place)
			kit.prism("gun", [inner0[i], inner0[j], inner1[j], inner1[i]], RIB_CAP_W, place)
	# Low threshold strip across the floor between the slope toes.
	kit.plate("gun", Vector2(RIB_W - 0.02, half_w * 2.0 - 2.0 * SLOPE - 0.08), ShipKit.at(x, 0.0, _mid_z, Vector3(-PI / 2.0, 0, 0)), 0.014)
	# Bolts along both wall legs.
	for y: float in [0.42, 0.74, 1.32, 1.82, 2.32, 2.62]:
		for dx: float in [-0.12, 0.12]:
			kit.bolt(Transform3D(Basis.IDENTITY, Vector3(x + dx, y, _fore + RIB_D0)), 0.012)
			kit.bolt(Transform3D(Basis(Vector3.UP, PI), Vector3(x + dx, y, _aft_z - RIB_D0)), 0.012)
	kit.wear = worn_by
	kit.rust = rusty_by


## Ceiling beam + outer-wall corbel (or full outer leg) right at the turn boundary x = +-3.80.
func _turn_portal_beam(kit: WornKit, x: float, full_outer_leg: bool) -> void:
	var span_z := absf(_outer_z - _inner_z)
	var mid := (_outer_z + _inner_z) / 2.0
	kit.block("gun", Vector3(RIB_W, RIB_D0, span_z), ShipKit.at(x, _top - RIB_D0 / 2.0, mid))
	kit.block("gun", Vector3(RIB_CAP_W, RIB_D1 - RIB_D0, span_z - 0.16), ShipKit.at(x, _top - (RIB_D0 + RIB_D1) / 2.0, mid))
	var out_dir := -1.0 if _aft else 1.0
	var corner_z := _outer_z + out_dir * RIB_D0 / 2.0
	if full_outer_leg:
		kit.block("gun", Vector3(RIB_W, _top, RIB_D0), ShipKit.at(x, _top / 2.0, corner_z))
		kit.block("gun", Vector3(RIB_CAP_W, _top - 0.2, RIB_D1 - RIB_D0), ShipKit.at(x, _top / 2.0, _outer_z + out_dir * (RIB_D0 + RIB_D1) / 2.0))
	else:
		# Upper corbel strictly inside the pipe corner above wall plates (y = _top - SLOPE.._top).
		kit.block("gun", Vector3(RIB_W, SLOPE, RIB_D0), ShipKit.at(x, _top - SLOPE / 2.0, corner_z))


## Half-frame on the aft wall and ceiling near the port/starboard ends of aft passage.
func _outer_half_rib(kit: WornKit, x: float) -> void:
	var span_z := absf(_outer_z - _open_z)
	var mid := (_outer_z + _open_z) / 2.0
	kit.block("gun", Vector3(RIB_W, RIB_D0, span_z), ShipKit.at(x, _top - RIB_D0 / 2.0, mid))
	kit.block("gun", Vector3(RIB_CAP_W, RIB_D1 - RIB_D0, span_z - 0.16), ShipKit.at(x, _top - (RIB_D0 + RIB_D1) / 2.0, mid))
	kit.block("gun", Vector3(RIB_W, _top, RIB_D0), ShipKit.at(x, _top / 2.0, _outer_z - RIB_D0 / 2.0))
	kit.block("gun", Vector3(RIB_CAP_W, _top - 0.2, RIB_D1 - RIB_D0), ShipKit.at(x, _top / 2.0, _outer_z - (RIB_D0 + RIB_D1) / 2.0))


# --- Ceiling, floor and pipes ----------------------------------------------------------------

func _ceiling_and_lamps(kit: WornKit) -> void:
	var z_min := (_fore + SLOPE + 0.032) if _aft else _fore
	var z_max := _aft_z if _aft else (_aft_z - SLOPE - 0.032)
	var lamp_z := (_mid_z + 0.32) if _aft else (_mid_z - 0.32)
	var all_xs: Array[float] = _frame_xs().duplicate()
	all_xs.append_array([-TURN_X, TURN_X])
	if _aft:
		all_xs.append_array([-4.82, 4.82])
	var ceil_ribs := _frame_spans(all_xs)
	# Backing above every ceiling rib so zero seam cracks show, and plates strictly between ribs.
	for r in ceil_ribs:
		kit.plate("soot", Vector2(z_max - z_min, r.y - r.x + 0.02),
			ceiling_wall(Rect2(r.x - 0.01, z_min, r.y - r.x + 0.02, z_max - z_min), _top).at((z_max - z_min) / 2.0, (r.y - r.x + 0.02) / 2.0, -0.014), 0.004, 0.8)
	for free in between(_port, _starboard, ceil_ribs.duplicate()):
		var trays: Array[Vector2] = []
		for lx in LAMPS_X:
			if lx - TRAY.y / 2.0 > free.x + 0.02 and lx + TRAY.y / 2.0 < free.y - 0.02:
				trays.append(Vector2(lx, lamp_z))
				lamp_tray(kit, Vector3(lx, _top, lamp_z), true, true)
		ceiling(kit, Rect2(free.x, z_min, free.y - free.x, z_max - z_min), _top, trays, _dark(), true)
	# Backing strip along the inner slope seam.
	if _aft:
		backing(kit, ceiling_wall(Rect2(_port, _fore + SLOPE - 0.02, _starboard - _port, z_min - (_fore + SLOPE) + 0.02), _top))
	else:
		backing(kit, ceiling_wall(Rect2(_port, z_max, _starboard - _port, _aft_z - SLOPE - z_max + 0.02), _top))
	# Ceiling strips over the two open turns (between inner_z and open_z, |x| > TURN_X + RIB_W/2).
	var turn_z0 := minf(_inner_z, _open_z)
	var turn_z1 := maxf(_inner_z, _open_z)
	var turn_xs: Array[float] = []
	if _aft:
		turn_xs = [-4.82, 4.82]
	var turn_ribs := _frame_spans(turn_xs)
	for x_span: Vector2 in [Vector2(_port, -TURN_X - RIB_W / 2.0), Vector2(TURN_X + RIB_W / 2.0, _starboard)]:
		for free in between(x_span.x, x_span.y, turn_ribs.duplicate()):
			var turn_ceil := ceiling_wall(Rect2(free.x, turn_z0, free.y - free.x, turn_z1 - turn_z0), _top)
			kit.plates(turn_ceil, 0.1, _dark())


func _deck(kit: WornKit) -> void:
	var z0 := minf(_outer_z, _open_z)
	var z1 := maxf(_outer_z, _open_z)
	# Flat bolted steel plates at both open turns (for PORT/STARBOARD PASSAGE floor plates).
	for x_span: Vector2 in [Vector2(_port, -TURN_X), Vector2(TURN_X, _starboard)]:
		flat_deck(kit, Rect2(x_span.x, z0, x_span.y - x_span.x, z1 - z0), 0.0, 2)
	# Center passage deck: distinct crossing plate in fore, heavy grating in aft.
	var mid_z0 := minf(_outer_z, _inner_z)
	var mid_z1 := maxf(_outer_z, _inner_z)
	if _aft:
		grated(kit, Rect2(-TURN_X, mid_z0, 2.0 * TURN_X, mid_z1 - mid_z0), 0.0)
	else:
		kit.deck(Rect2(-TURN_X, mid_z0, TURN_X - 1.26, mid_z1 - mid_z0), 0.0, 0.9)
		flat_deck(kit, Rect2(-1.26, mid_z0, 2.52, mid_z1 - mid_z0), 0.0, 1)
		kit.deck(Rect2(1.26, mid_z0, TURN_X - 1.26, mid_z1 - mid_z0), 0.0, 0.9)
		# Subtle hazard border strips marking the Suit Room <-> Workshop crossing.
		for sx: float in [-1.14, 1.14]:
			kit.hazard(Vector2(0.06, 1.25), ShipKit.at(sx, 0.004, _mid_z, Vector3(-PI / 2.0, 0, 0)))


## Overhead pipes running along the outer upper corner and terminating in flanged boxes in the end walls.
func _overhead_pipes(kit: WornKit) -> void:
	var out_dir := -1.0 if _aft else 1.0
	var tints: Array[String] = ["oxide", "brass", "alloy"]
	var radii: Array[float] = [0.068, 0.056, 0.050]
	if not _aft:
		tints = ["petrol", "oxide", "putty"]
		radii = [PIPE, PIPE, PIPE]
	for i in PIPES.size():
		var z := _outer_z + out_dir * PIPES[i].x
		var y := _top - PIPES[i].y
		kit.duct([Vector3(_port + 0.03, y, z), Vector3(_starboard - 0.03, y, z)], radii[i], tints[i])
	# Flanged manifold boxes on both end walls where the overhead pipes enter.
	for sx: float in [-1.0, 1.0]:
		var ex := _port if sx < 0.0 else _starboard
		var box_z := _outer_z + out_dir * 0.14
		kit.block("gun", Vector3(0.08, 0.28, 0.26), ShipKit.at(ex - sx * 0.04, _top - 0.14, box_z))


## Hold doorway in aft is 2.5 m tall, so its door sign sits on the inner upper slope.
func _hold_slope_sign(kit: WornKit) -> void:
	if not _aft:
		return
	var on := slope_wall(flat_wall("fore", _fore, -1.55, 1.55, 0.0, _top))
	_sign(kit, V2Layout.title("hold"), on.at(on.length / 2.0, on.height * 0.34, 0.015), 1.4, 0.22, 0.014)


# --- Fittings and storytelling ---------------------------------------------------------------

func _terminal(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Terminal")
	block.drawn = false
	var turn := PI if _aft else 0.0
	var place := Transform3D(Basis(Vector3.UP, turn), Vector3(block.position.x, 0.0, _outer_z))
	V2Fittings.terminal(kit, place)
	kit.bulkhead_lamp(place * ShipKit.at(0.16, 1.68, 0.018), "amber", true, 0.035)
	kit.sticker(Vector2(0.24, 0.08), place * ShipKit.at(-0.16, 1.68, 0.020), "paper", "ENGINE LOG" if _aft else "AIRLOCK LOG")


## Steel-framed direction boards on both end walls so crew rounding the loop see where each way leads.
func _direction_boards(kit: WornKit) -> void:
	for side: String in ["port", "starboard"]:
		var x := _port if side == "port" else _starboard
		var wall := flat_wall(side, x, minf(_outer_z, _open_z), maxf(_outer_z, _open_z), 0.0, _top)
		var at := wall.at(wall.length * 0.5, 1.66, V2Panels.DEPTH + 0.005)
		kit.plate("gun", Vector2(1.06, 0.72), at, 0.022)
		kit.plate("umber", Vector2(0.98, 0.64), at * ShipKit.at(0, 0, 0.022), 0.008)
		kit.bolts(at * ShipKit.at(0, 0, 0.030), Vector2(0.98, 0.64), 0.035, 0.01)
		var header := "AFT LOOP" if _aft else "FORE LOOP"
		kit.name_plate(header, at * ShipKit.at(0, 0.22, 0.032), 0.86, "oxide" if _aft else "navy")
		var rows: Array[String]
		if _aft:
			rows = ["ENGINE ROOM ->" if side == "port" else "<- ENGINE ROOM", "HOLD ->" if side == "port" else "<- HOLD"]
		else:
			rows = ["SUIT ROOM ->" if side == "port" else "<- SUIT ROOM", "WORKSHOP ->" if side == "port" else "<- WORKSHOP"]
		for k in rows.size():
			kit.name_plate(rows[k], at * ShipKit.at(0, -0.02 - k * 0.20, 0.032), 0.86, "petrol" if k == 0 else "olive")


## Fore passage: ship main-deck loop schematic board on the starboard-side fore wall.
func _fore_loop_board(kit: WornKit) -> void:
	var wall := flat_wall("fore", _fore, 1.44, 2.84, 0.0, _top)
	var at := wall.at(0.70, 1.58, V2Panels.DEPTH + 0.005)
	kit.plate("gun", Vector2(1.08, 0.68), at, 0.022)
	kit.plate("navy", Vector2(1.00, 0.60), at * ShipKit.at(0, 0, 0.022), 0.006, 0.55)
	# Crisp schematic of the main deck loop in pale steel lines.
	kit.plate("letters", Vector2(0.76, 0.018), at * ShipKit.at(0, 0.14, 0.030), 0.004)
	kit.plate("letters", Vector2(0.76, 0.018), at * ShipKit.at(0, -0.14, 0.030), 0.004)
	kit.plate("letters", Vector2(0.018, 0.30), at * ShipKit.at(-0.37, 0.0, 0.030), 0.004)
	kit.plate("letters", Vector2(0.018, 0.30), at * ShipKit.at(0.37, 0.0, 0.030), 0.004)
	kit.plate("sand", Vector2(0.24, 0.16), at * ShipKit.at(-0.14, 0.0, 0.030), 0.004)
	kit.plate("petrol", Vector2(0.28, 0.16), at * ShipKit.at(0.16, 0.0, 0.030), 0.004)
	kit.lamp("screen", Vector3(0.026, 0.026, 0.008), at * ShipKit.at(-0.37, 0.0, 0.034), 0.22)
	kit.name_plate("MAIN DECK MAP", at * ShipKit.at(0, 0.44, 0.0), 0.84, "navy")
	kit.sticker(Vector2(0.36, 0.07), at * ShipKit.at(0, -0.22, 0.031), "paper", "YOU ARE AT FORE")


## Aft passage: thick flanged pipes emerging through the engine bulkhead, with gauges and shutoff valve.
func _engine_wall_pipes(kit: WornKit) -> void:
	# Outer end risers + two main framing risers (x = -2.14, -1.42) + center valve riser stopping at y = 1.92.
	var tall_x: Array[float] = [-5.20, -2.14, -1.42, 1.35, 5.20]
	var tall_tints: Array[String] = ["oxide", "oxide", "alloy", "oxide", "brass"]
	var tall_radii: Array[float] = [0.056, 0.054, 0.050, 0.050, 0.056]
	for i in tall_x.size():
		var px := tall_x[i]
		var r := tall_radii[i]
		var pz := _aft_z - 0.054
		var collar_at := ShipKit.at(px, 0.58, _aft_z, Vector3(0, PI, 0))
		kit.turned("gun", [Vector2(r + 0.045, 0.0), Vector2(r + 0.045, 0.032), Vector2(r + 0.022, 0.038), Vector2(r + 0.022, 0.052)], collar_at, 0.5, 0.35, 12)
		kit.duct([Vector3(px, 0.58, _aft_z + 0.01), Vector3(px, 0.58, pz), Vector3(px, _top - 0.16, pz)], r, tall_tints[i])
		for cy: float in [1.15, 2.15]:
			kit.block("iron", Vector3(r * 2.4, 0.045, 0.035), ShipKit.at(px, cy, _aft_z - 0.025), 0.42, 0.45)
	# Center valve feed pipe: emerges from bulkhead at y = 0.58 and terminates cleanly into the brass crossover header at y = 1.92.
	var mid_x := -1.78
	var mid_z := _aft_z - 0.054
	kit.turned("gun", [Vector2(0.088, 0.0), Vector2(0.088, 0.032), Vector2(0.066, 0.038), Vector2(0.066, 0.052)], ShipKit.at(mid_x, 0.58, _aft_z, Vector3(0, PI, 0)), 0.5, 0.35, 12)
	kit.duct([Vector3(mid_x, 0.58, _aft_z + 0.01), Vector3(mid_x, 0.58, mid_z), Vector3(mid_x, 1.92, mid_z)], 0.044, "brass")
	# Flanged horizontal crossover manifold tying all three main engine risers together at y = 1.92.
	kit.duct([Vector3(-2.20, 1.92, mid_z), Vector3(-1.36, 1.92, mid_z)], 0.046, "brass")
	kit.block("gun", Vector3(0.14, 0.12, 0.08), ShipKit.at(mid_x, 1.92, mid_z))
	# Clear window between the outer risers: gauges flanking the valve riser, and unobstructed ENGINE FEED plate above!
	var panel := flat_wall("aft", _aft_z, -2.25, -1.31, 0.0, _top)
	kit.dial(0.064, panel.at(0.30, 1.62, 0.040), 0.72)
	kit.dial(0.064, panel.at(0.64, 1.62, 0.040), 0.45)
	kit.bulkhead_lamp(panel.at(0.47, 2.08, 0.040), "amber", true, 0.038)
	var valve := ShipKit.at(mid_x, 1.24, _aft_z - 0.095, Vector3(0, PI, 0))
	var ring := PackedVector3Array()
	for k in 17:
		var a := TAU * float(k) / 16.0
		ring.append(Vector3(cos(a) * 0.095, sin(a) * 0.095, 0.0))
	kit.tube("warning", 0.012, ring, valve, false, 0.5, 0.0, 6)
	for k in 2:
		kit.block("warning", Vector3(0.18, 0.014, 0.014), valve * ShipKit.at(0, 0, 0, Vector3(0, 0, k * PI / 2.0)))
	kit.turned("brass", [Vector2(0.024, -0.04), Vector2(0.024, 0.016), Vector2(0.0, 0.016)], valve, 0.4, 0.45, 10)
	kit.name_plate("ENGINE FEED", panel.at(0.47, 2.38, 0.040), 0.58, "oxide")
	kit.hazard(Vector2(0.84, 0.055), panel.at(0.47, 0.36, 0.040))
