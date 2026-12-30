extends "res://scripts/ship/v2/store_base.gd"
## Tool store (main deck, starboard bow, mirror of parts): tapering hull room with a combined
## workbench, cast-iron bench vise, tool pegboard wall and upper shelf along the angled outer
## wall, a floor-standing drill press and long-tool rack on the fore back wall, a second
## pegboard on the port wall, angled ceiling slope, overhead conduits, and doorway sill.

const SLOPE_CUT := 0.40


func _setup_solids() -> void:
	# Floor-standing drill press and standing long-tool rack side by side on the fore back wall.
	_add_solid("DrillPress", Vector3(0.46, 1.80, 0.46), Vector3(6.35, 0.90, -13.48))
	_add_solid("LongRack", Vector3(0.38, 1.68, 0.28), Vector3(5.96, 0.84, -13.58))
	# Solid bevel block behind the angled starboard outer wall's 45-degree ceiling slope.
	var outer_a := Vector2(6.793, -13.75)
	var outer_b := Vector2(7.890, -10.55)
	var mid := outer_a.lerp(outer_b, 0.5)
	var along := outer_a.direction_to(outer_b)
	var into := Vector2(-along.y, along.x)
	if into.x > 0.0:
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
	var kit := WornKit.new(311)
	kit.handles = false
	kit.wear = 0.72
	kit.rust = 0.36
	kit.grime = 0.8

	for wall in wall_count():
		var a := corners[wall]
		var b := corners[(wall + 1) % corners.size()]
		var span := _wall_between(wall, a, b, 0.0, top)
		var into := wall_faces(wall)
		if into.x > 0.9:  # Port doorway wall (flat behind grab rail at z = -12.05).
			var door := _door_on(wall)
			var frame_lo := maxf(0.0, door.x - DOOR_SIDE)
			var frame_hi := minf(span.length, door.y + DOOR_SIDE)
			# Note: on port wall, `along` runs from aft (+Z) to fore (-Z) or vice versa; check z of a.
			var a_is_fore := a.y < b.y
			if a_is_fore:
				# 0..frame_lo is fore of doorway; rail sits at frame_lo - 0.52..frame_lo!
				var rail_start := maxf(0.0, frame_lo - 0.52)
				if rail_start > 0.15:
					var fore_w := _wall_between(wall, a, b, 0.0, top, 0.0, rail_start)
					V2Panels.bay(kit, fore_w, "steel", DEFAULT_PAINT)
					StoreParts.tool_pegboard(kit, fore_w, Rect2(0.08, 1.05, fore_w.length - 0.16, 1.10))
					kit.name_plate("WRENCHES", fore_w.at(fore_w.length * 0.5, 2.34, 0.038), minf(0.72, fore_w.length * 0.75), "petrol")
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, rail_start, frame_lo), ["putty", "ash"], 0.65)
				if span.length - frame_hi > 0.02:
					flat_plates(kit, _wall_between(wall, a, b, 0.0, top, frame_hi, span.length), ["putty", "ash"], 0.65)
			else:
				if frame_lo > 0.02:
					flat_plates(kit, _wall_between(wall, a, b, 0.0, top, 0.0, frame_lo), ["putty", "ash"], 0.65)
				var rail_end := minf(span.length, frame_hi + 0.52)
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, frame_hi, rail_end), ["putty", "ash"], 0.65)
				if span.length - rail_end > 0.15:
					var fore_w := _wall_between(wall, a, b, 0.0, top, rail_end, span.length)
					V2Panels.bay(kit, fore_w, "steel", DEFAULT_PAINT)
					StoreParts.tool_pegboard(kit, fore_w, Rect2(0.08, 1.05, fore_w.length - 0.16, 1.10))
					kit.name_plate("WRENCHES", fore_w.at(fore_w.length * 0.5, 2.34, 0.038), minf(0.72, fore_w.length * 0.75), "petrol")
		elif into.x < -0.5 and absf(into.y) > 0.1:  # Angled starboard outer wall (with 45-deg slope).
			var mid := span.length * 0.5
			var hr := BANDS[0].x * 0.5
			backing(kit, _wall_between(wall, a, b, 0.0, top, mid - hr, mid + hr))
			V2Panels.bay(kit, _wall_between(wall, a, b, 0.0, top - SLOPE_CUT, 0.0, mid - hr), "ribbed", DEFAULT_PAINT)
			V2Panels.bay(kit, _wall_between(wall, a, b, 0.0, top - SLOPE_CUT, mid + hr, span.length), "steel", DEFAULT_PAINT)
			StoreParts.slope_bay(kit, _wall_between(wall, a, b, 0.0, top, 0.0, mid - hr), SLOPE_CUT, "bone", "vent", 21)
			StoreParts.slope_bay(kit, _wall_between(wall, a, b, 0.0, top, mid + hr, span.length), SLOPE_CUT, "putty", "gauges", 29)
			frame(kit, span, mid, 0.95, SLOPE_CUT, 2.02)
		elif into.y > 0.9:  # Fore back wall (inset 5.5 cm from side walls so kick plates never overlap).
			backing(kit, _wall_between(wall, a, b, 0.0, top, 0.0, 0.055))
			backing(kit, _wall_between(wall, a, b, 0.0, top, span.length - 0.055, span.length))
			V2Panels.bay(kit, _wall_between(wall, a, b, 0.0, top, 0.055, span.length - 0.055), "steel", DEFAULT_PAINT)
		else:  # Aft wall (inset cleanly from doorway frame column at x=5.80 so soot backing never touches it).
			backing(kit, _wall_between(wall, a, b, 0.0, top, 0.01, 0.06))
			backing(kit, _wall_between(wall, a, b, 0.0, top, span.length - 0.06, span.length - 0.01))
			V2Panels.bay(kit, _wall_between(wall, a, b, 0.0, top, 0.06, span.length - 0.06), "patched", DEFAULT_PAINT)

	_dress_floor_and_ceiling(kit, corners, top)
	_dress_doorways(kit, top)
	_dress_sills(kit)
	StoreParts.ceiling_pipes(kit, Vector3(6.22, top - 0.055, -10.58), Vector3(6.22, top - 0.055, -13.72),
		Vector3.RIGHT, ["oxide", "putty", "petrol"], 0.032)
	_ceiling_beam(kit, Vector3(5.82, top, -12.15), Vector3(7.00, top, -12.15), 0.075, 0.14)
	_add_still(kit, "Dressing")

	# Furniture: bench/vise/pegboard/shelf combo on Shelf, drill press & long-tool rack on fore wall.
	var things := WornKit.new(312)
	things.handles = false
	things.wear = 0.70
	things.rust = 0.34
	things.grime = 0.75
	_build_tool_bench_rack(things, get_node("Shelf"))
	StoreParts.drill_press(things, ShipKit.at(6.35, 0.0, -13.48))
	StoreParts.long_tool_rack(things, ShipKit.at(5.96, 0.0, -13.59), 0.30, 1.62, 0.24)
	things.name_plate("TOOL STORE", ShipKit.at(6.30, 2.38, -13.695), 0.78, "petrol")
	_add_still(things, "Furniture")
	_alarm_lenses()


## Builds a custom heavy tool bench + cast-iron bench vise + recessed pegboard tool wall + upper
## storage shelf strictly inside the angled outer `Shelf` GrayBlock (0.5 x 2.0 x 2.6 m).
func _build_tool_bench_rack(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	# Open rack structure with lower shelf, brushed-steel workbench top at y=0.92, and high shelf at y=1.58!
	var cells := StoreParts.open_rack(kit, block, -PI * 0.5, [0.07, 0.48, 0.92, 1.58], "umber", "alloy", 2, false)
	# Replace workbench shelf top boards (level 2) with bright brushed steel worktop sheen!
	for cell in cells:
		var p: Transform3D = cell.place
		if cell.level == 0:
			# Heavy toolboxes & oil cans on bottom tier.
			StoreParts.box(kit, p * ShipKit.at(-0.28, 0, 0.02, Vector3(0, 0.06, 0)), Vector3(0.42, 0.24, 0.32), "oxide", 0, "SOCKETS")
			StoreParts.tin(kit, p * ShipKit.at(0.16, 0, -0.02), 0.068, 0.22, "olive")
			StoreParts.tin(kit, p * ShipKit.at(0.32, 0, 0.03), 0.056, 0.17, "sand")
		elif cell.level == 1:
			# Drawers on bay 0, open parts & coils on bay 1.
			if cell.bay == 0:
				for r in 2:
					var dy := 0.09 + r * 0.17
					kit.block("petrol" if r == 0 else "putty", Vector3(cell.width - 0.04, 0.15, cell.depth - 0.04), p * ShipKit.at(0, dy, 0.0))
					kit.block("iron", Vector3(0.22, 0.020, 0.018), p * ShipKit.at(0, dy + 0.02, cell.depth * 0.5 - 0.01), 0.42, 0.45)
			else:
				StoreParts.populate_general_cell(kit, cell, 325, 0.0)
		elif cell.level == 2:
			# Brushed steel benchtop overlay (offset 4 mm above board so zero coplanar overlap).
			kit.block("steel", Vector3(cell.width, 0.010, cell.depth), p * ShipKit.at(0, 0.005, 0), 0.38, 0.52)
			# Pegboard tool wall along the back of this workbench bay!
			var peg_wall := ShipKit.Wall.new()
			peg_wall.frame = p * ShipKit.at(-cell.width * 0.5, 0.02, -cell.depth * 0.5 + 0.012)
			peg_wall.length = cell.width
			peg_wall.height = cell.height - 0.04
			StoreParts.tool_pegboard(kit, peg_wall, Rect2(0.02, 0.02, peg_wall.length - 0.04, peg_wall.height - 0.04))
			if cell.bay == 0:
				# Heavy cast-iron bench vise bolted right on the front edge of the bench!
				StoreParts.bench_vise(kit, p * ShipKit.at(-0.22, 0.010, 0.05))
				StoreParts.tin(kit, p * ShipKit.at(0.22, 0.010, -0.02), 0.052, 0.16, "oxide")
				StoreParts.box(kit, p * ShipKit.at(0.42, 0.010, 0.0, Vector3(0, -0.14, 0)), Vector3(0.20, 0.09, 0.18), "navy", 0, "BITS")
			else:
				# Twin-wheel bench grinder + glowing amber task lantern on bay 1!
				StoreParts.lantern(kit, p * ShipKit.at(-0.42, 0.010, 0.04, Vector3(0, 0.25, 0)), 0.24, "amber")
				StoreParts.bench_grinder(kit, p * ShipKit.at(-0.02, 0.010, 0.02))
				StoreParts.hose_coil(kit, p * ShipKit.at(0.38, 0.010, 0.0), 0.10, 3, 0.018, ["wire_red", "rubber", "wire_blue"])
		else:
			# Top shelf: heavy tool cases & spare abrasive wheels.
			StoreParts.populate_general_cell(kit, cell, 340 + cell.bay * 19, 0.2)


func _dress_floor_and_ceiling(kit: WornKit, corners: PackedVector2Array, top: float) -> void:
	var b := _trap_box(corners)
	kit.prism("soot", _floor_poly(corners), 0.02, ShipKit.at(0, -0.045, 0, Vector3(-PI * 0.5, 0, 0)), PackedVector2Array(), 0.8)
	kit.deck(Rect2(b.port_x, b.fore_z, b.rect_x1 - b.port_x, b.aft_z - b.fore_z), 0.0, 0.85)
	var wedge := PackedVector2Array([Vector2(b.rect_x1, b.fore_z), b.aft_star, Vector2(b.rect_x1, b.aft_z)])
	kit.prism("deck_dark", _floor_poly(wedge), 0.03, ShipKit.at(0, -0.015, 0, Vector3(-PI * 0.5, 0, 0)), PackedVector2Array(), 0.5)
	kit.prism("soot", _ceiling_poly(corners), 0.02, ShipKit.at(0, top + 0.05, 0, Vector3(PI * 0.5, 0, 0)), PackedVector2Array(), 0.8)
	_flat_ceiling(kit, Rect2(b.port_x, b.fore_z, b.rect_x1 - b.port_x, b.aft_z - b.fore_z), top, ["ash", "putty", "gun"], Vector2(0.95, 1.1))
	kit.prism("gun", _ceiling_poly(wedge), 0.024, ShipKit.at(0, top + 0.012, 0, Vector3(PI * 0.5, 0, 0)), PackedVector2Array(), 0.55)
	var lamp: Light3D = get_node("Light")
	StoreParts.ceiling_lamp(kit, Vector3(lamp.position.x, top, lamp.position.z - 0.55), 0.95, "amber", false, true)


func _trap_box(corners: PackedVector2Array) -> Dictionary:
	var port_x := INF
	var fore_z := INF
	var aft_z := -INF
	for p in corners:
		port_x = minf(port_x, p.x)
		fore_z = minf(fore_z, p.y)
		aft_z = maxf(aft_z, p.y)
	var rect_x1 := INF
	var aft_star := Vector2.ZERO
	for p in corners:
		if absf(p.y - fore_z) < 0.01 and p.x > port_x + 0.1:
			rect_x1 = p.x
		if absf(p.y - aft_z) < 0.01 and p.x > port_x + 0.1:
			aft_star = p
	return {"port_x": port_x, "rect_x1": rect_x1, "fore_z": fore_z, "aft_z": aft_z, "aft_star": aft_star}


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
