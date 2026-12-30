extends "res://scripts/ship/v2/store_base.gd"
## Parts store (main deck, port bow): tapering hull room dressed like store.jpg, with a 4-tier
## open shelf along the angled outer wall packed with boxes, parts bins, tins, coils and a
## glowing work lantern, a spare thruster fan with radiating ducts on the fore back wall,
## overhead pipes, angled ceiling slope, heavy ribs, and a thick doorway sill.

const SLOPE_CUT := 0.40


func _setup_solids() -> void:
	# Solid backing for the hero spare thruster fan and the low parts rack under it on the fore wall.
	_add_solid("ThrusterBack", Vector3(0.94, 0.98, 0.36), Vector3(-6.30, 1.86, -13.57))
	_add_solid("ForeRack", Vector3(0.92, 0.94, 0.40), Vector3(-6.30, 0.47, -13.55))
	# Solid bevel block behind the angled outer wall's 45-degree ceiling slope.
	var outer_a := Vector2(-6.793, -13.75)
	var outer_b := Vector2(-7.890, -10.55)
	var mid := outer_a.lerp(outer_b, 0.5)
	var along := outer_a.direction_to(outer_b)
	var into := Vector2(along.y, -along.x)  # Inward normal (+0.946, +0.324).
	if into.x < 0.0:
		into = -into
	var length := outer_a.distance_to(outer_b)
	var diag := SLOPE_CUT * sqrt(2.0) + 0.06
	var extra := 0.078
	var thick := SLOPE_CUT * 0.7071 + extra
	var inset := SLOPE_CUT * 0.5 - (SLOPE_CUT * 0.7071 - extra) * 0.5 * 0.7071
	var yaw := atan2(into.x, into.y)
	var pos := Vector3(mid.x + into.x * inset, 3.0 - inset, mid.y + into.y * inset)
	_add_solid("OuterSlope", Vector3(length, diag, thick), pos, Vector3(PI * 0.25, yaw, 0.0))


func _dress() -> void:
	var top := V2Layout.top_y(room)
	var corners := _inner_corners()
	var kit := WornKit.new(301)
	kit.handles = false
	kit.wear = 0.75
	kit.rust = 0.4
	kit.grime = 0.85

	# Dress all four walls of the trapezoid using exact inner corners.
	for wall in wall_count():
		var a := corners[wall]
		var b := corners[(wall + 1) % corners.size()]
		var span := _wall_between(wall, a, b, 0.0, top)
		var into := wall_faces(wall)
		if into.x < -0.9:  # Starboard doorway wall (flat behind grab rail at z = -12.05).
			var door := _door_on(wall)
			var frame_lo := maxf(0.0, door.x - DOOR_SIDE)
			var frame_hi := minf(span.length, door.y + DOOR_SIDE)
			if frame_lo > 0.02:
				var w := _wall_between(wall, a, b, 0.0, top, 0.0, frame_lo)
				flat_plates(kit, w, ["putty", "ash"], 0.75)
			if span.length - frame_hi > 0.02:
				# Rail sits near frame_hi + 0.05..0.55; keep that stretch flat, hang coils further fore.
				var rail_end := minf(span.length, frame_hi + 0.52)
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, frame_hi, rail_end), ["putty", "ash"], 0.65)
				if span.length - rail_end > 0.15:
					var fore_w := _wall_between(wall, a, b, 0.0, top, rail_end, span.length)
					V2Panels.bay(kit, fore_w, "steel", DEFAULT_PAINT)
					_wall_coil_hooks(kit, fore_w)
		elif into.x > 0.5 and absf(into.y) > 0.1:  # Angled outer port hull wall (with 45-deg ceiling slope).
			var mid := span.length * 0.5
			var hr := BANDS[0].x * 0.5
			backing(kit, _wall_between(wall, a, b, 0.0, top, mid - hr, mid + hr))
			V2Panels.bay(kit, _wall_between(wall, a, b, 0.0, top - SLOPE_CUT, 0.0, mid - hr), "steel", DEFAULT_PAINT)
			V2Panels.bay(kit, _wall_between(wall, a, b, 0.0, top - SLOPE_CUT, mid + hr, span.length), "ribbed", DEFAULT_PAINT)
			StoreParts.slope_bay(kit, _wall_between(wall, a, b, 0.0, top, 0.0, mid - hr), SLOPE_CUT, "putty", "gauges", 11)
			StoreParts.slope_bay(kit, _wall_between(wall, a, b, 0.0, top, mid + hr, span.length), SLOPE_CUT, "bone", "vent", 17)
			# Upper rib over Shelf up across slope and ceiling (foot=2.02 avoids coplanar overlap with Shelf!).
			frame(kit, span, mid, 0.95, SLOPE_CUT, 2.02)
		elif into.y > 0.9:  # Fore back wall (inset 5.5 cm from side walls so kick plates never overlap).
			backing(kit, _wall_between(wall, a, b, 0.0, top, 0.0, 0.055))
			backing(kit, _wall_between(wall, a, b, 0.0, top, span.length - 0.055, span.length))
			V2Panels.bay(kit, _wall_between(wall, a, b, 0.0, top, 0.055, span.length - 0.055), "steel", DEFAULT_PAINT)
		else:  # Aft end wall (inset 6 cm from doorway wall & outer wall).
			backing(kit, _wall_between(wall, a, b, 0.0, top, 0.0, 0.06))
			backing(kit, _wall_between(wall, a, b, 0.0, top, span.length - 0.06, span.length))
			V2Panels.bay(kit, _wall_between(wall, a, b, 0.0, top, 0.06, span.length - 0.06), "patched", DEFAULT_PAINT)

	_dress_floor_and_ceiling(kit, corners, top)
	_dress_doorways(kit, top)
	_dress_sills(kit)
	# Overhead pipes running along the ceiling from aft wall to fore wall above the thruster fan.
	StoreParts.ceiling_pipes(kit, Vector3(-6.22, top - 0.055, -10.58), Vector3(-6.22, top - 0.055, -13.72),
		Vector3.RIGHT, ["putty", "petrol", "oxide"], 0.032)
	# Ceiling cross beams tying the structure together.
	_ceiling_beam(kit, Vector3(-7.00, top, -12.15), Vector3(-5.82, top, -12.15), 0.075, 0.14)
	_add_still(kit, "Dressing")

	# Furniture & store props.
	var things := WornKit.new(302)
	things.handles = false
	things.wear = 0.72
	things.rust = 0.38
	things.grime = 0.78
	var shelf: GrayBlock = get_node("Shelf")
	shelf.drawn = false
	var cells := StoreParts.open_rack(things, shelf, PI * 0.5, [0.07, 0.55, 1.03, 1.51], "oxide", "umber", 2, false)
	for i in cells.size():
		StoreParts.populate_general_cell(things, cells[i], 310 + i * 29, 0.28)
	# Hero spare thruster fan on the fore back wall.
	StoreParts.thruster_fan(things, ShipKit.at(-6.30, 1.84, -13.735), 0.38, 0.31)
	things.name_plate("PARTS STORE", ShipKit.at(-6.30, 2.54, -13.695), 0.78, "oxide")
	# Low 2-tier parts rack tucked beneath the thruster fan, with a stenciled crate 41!
	var fore_rack: GrayBlock = get_node("ForeRack")
	var f_cells := StoreParts.open_rack(things, fore_rack, 0.0, [0.07, 0.52], "oxide", "umber", 1, true)
	StoreParts.crate(things, f_cells[0].place * ShipKit.at(-0.14, 0, 0.01, Vector3(0, 0.06, 0)), Vector3(0.36, 0.34, 0.30), "oxide", "41")
	StoreParts.hose_coil(things, f_cells[0].place * ShipKit.at(0.22, 0, 0.0), 0.11, 4, 0.022, ["rubber", "wire_red", "rubber", "wire_brown"])
	StoreParts.populate_general_cell(things, f_cells[1], 399, 0.4)
	_add_still(things, "Furniture")
	_alarm_lenses()


func _wall_coil_hooks(kit: WornKit, on: ShipKit.Wall) -> void:
	# Shallow hanging spare belts & wire coils on pegs (<= 0.09 m off wall).
	kit.plate("gun", Vector2(on.length - 0.14, 0.07), on.at(on.length * 0.5, 1.85, 0.036), 0.014)
	var count := maxi(2, floori((on.length - 0.2) / 0.34))
	for i in count:
		var x := lerpf(0.22, on.length - 0.22, float(i) / maxf(1, count - 1))
		var peg := on.at(x, 1.85, 0.05)
		kit.bolt(peg, 0.014, 0.035)
		for k in 2:
			var ring := PackedVector3Array()
			var r := 0.11 - 0.016 * k
			for n in 17:
				var ang := n * TAU / 16.0
				ring.append(Vector3(cos(ang) * r, sin(ang) * r - r, 0.016 + k * 0.018))
			kit.tube(["rubber", "wire_red", "wire_blue"][(i + k) % 3], 0.012, ring, peg, false, 0.65, 0.0, 6)
	kit.name_plate("COILS", on.at(on.length * 0.5, 2.22, 0.036), minf(0.56, on.length * 0.65), "petrol")


func _dress_floor_and_ceiling(kit: WornKit, corners: PackedVector2Array, top: float) -> void:
	var b := _trap_box(corners)
	kit.prism("soot", _floor_poly(corners), 0.02, ShipKit.at(0, -0.045, 0, Vector3(-PI * 0.5, 0, 0)), PackedVector2Array(), 0.8)
	# Rectangular inboard deck strip + dark deck wedge against the angled outer wall (zero overlap).
	kit.deck(Rect2(b.rect_x0, b.fore_z, b.star_x - b.rect_x0, b.aft_z - b.fore_z), 0.0, 0.85)
	var wedge := PackedVector2Array([Vector2(b.rect_x0, b.fore_z), Vector2(b.rect_x0, b.aft_z), b.aft_port])
	kit.prism("deck_dark", _floor_poly(wedge), 0.03, ShipKit.at(0, -0.015, 0, Vector3(-PI * 0.5, 0, 0)), PackedVector2Array(), 0.5)
	# Ceiling backing + flat 24 mm sheets + caged lamp (zero coplanar overlap with beam or lamp housing).
	kit.prism("soot", _ceiling_poly(corners), 0.02, ShipKit.at(0, top + 0.05, 0, Vector3(PI * 0.5, 0, 0)), PackedVector2Array(), 0.8)
	_flat_ceiling(kit, Rect2(b.rect_x0, b.fore_z, b.star_x - b.rect_x0, b.aft_z - b.fore_z), top, ["ash", "putty", "gun"], Vector2(0.95, 1.1))
	kit.prism("gun", _ceiling_poly(wedge), 0.024, ShipKit.at(0, top + 0.012, 0, Vector3(PI * 0.5, 0, 0)), PackedVector2Array(), 0.55)
	var lamp: Light3D = get_node("Light")
	StoreParts.ceiling_lamp(kit, Vector3(lamp.position.x, top, lamp.position.z - 0.55), 0.95, "amber", false, true)


func _trap_box(corners: PackedVector2Array) -> Dictionary:
	var star_x := -INF
	var fore_z := INF
	var aft_z := -INF
	for p in corners:
		star_x = maxf(star_x, p.x)
		fore_z = minf(fore_z, p.y)
		aft_z = maxf(aft_z, p.y)
	var rect_x0 := -INF
	var aft_port := Vector2.ZERO
	for p in corners:
		if absf(p.y - fore_z) < 0.01 and p.x < star_x - 0.1:
			rect_x0 = p.x
		if absf(p.y - aft_z) < 0.01 and p.x < star_x - 0.1:
			aft_port = p
	return {"star_x": star_x, "rect_x0": rect_x0, "fore_z": fore_z, "aft_z": aft_z, "aft_port": aft_port}


func _inner_corners() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in wall_count():
		out.append(_corner(i, 0.0, false))
	return out


func _door_on(wall: int) -> Vector2:
	var a := _corner(wall, 0.0, false)
	var along := a.direction_to(_corner(wall + 1, 0.0, false))
	for door in V2Layout.doorways(room):
		var on := to_wall(wall, door.at, 0.0)
		if absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall):
			var mid: float = (door.at - a).dot(along)
			return Vector2(mid - door.width * 0.5, mid + door.width * 0.5)
	return Vector2.ZERO


func _wall_between(wall: int, a: Vector2, b: Vector2, low: float, high: float, from := 0.0, to := -1.0) -> ShipKit.Wall:
	var total := a.distance_to(b)
	var end := total if to < 0.0 else to
	var start := minf(from, end)
	var along := a.direction_to(b)
	var p := a + along * start
	var into := Vector3(wall_faces(wall).x, 0.0, wall_faces(wall).y)
	var out := ShipKit.Wall.new()
	out.frame = Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), Vector3(p.x, low, p.y))
	out.length = end - start
	out.height = high - low
	return out


static func _floor_poly(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(points.size() - 1, -1, -1):
		out.append(Vector2(points[i].x, -points[i].y))
	return out


static func _ceiling_poly(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pt in points:
		out.append(Vector2(pt.x, pt.y))
	return out
