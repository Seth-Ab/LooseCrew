extends WornRoom
## The main deck's suit room (docs/PLAN.md, V2, 4H): six empty suit bays with iron hooks
## along the starboard wall, a worn bench to port, a maintenance terminal on the aft wall,
## grating underfoot, overhead pipes and warm low light. Compare it with v2_airlock.jpg in
## docs/design/jerry-rig-v2/img/ (tools/ship_shots.sh --world=jerry_rig_v2).
##
## Nothing here collides: the layout's shell and GrayBlocks (Hooks1..6, Bench, Terminal) stay
## solid underneath. Orange stays for doorways and yellow for grab rails.

const WALL_MIX := {"ash": 6, "putty": 6, "olive": 3, "gun": 2}
const BENCH_WALL_MIX := {"petrol": 4, "putty": 5, "ash": 3}
const CEILING_MIX := {"gun": 4, "ash": 3, "putty": 1}
const LAMPS: Array[Vector2] = [Vector2(0.45, -19.85), Vector2(0.45, -17.45)]
const LAMP_LONG := 1.25
const LAMP_TRAY := Vector2(1.5, 0.32)
const PIPE_COLORS: Array[String] = ["oxide", "petrol", "putty"]


func _dress() -> void:
	var top := V2Layout.top_y(room)
	var kit := WornKit.new(228)
	kit.handles = false
	_dress_walls(kit, top)
	_dress_doorways(kit, top)
	_dress_floor(kit)
	_dress_ceiling(kit, top)
	_dress_hooks(kit)
	_dress_bench(kit)
	_dress_terminal(kit)
	_dress_overhead(kit, top)
	add_child(kit.build("Dressing"))
	for light: Light3D in find_children("AlarmLight*", "Light3D", false):
		_alarm_lens(light, top)


# --- Walls -----------------------------------------------------------------------------------

func _dress_walls(kit: WornKit, top: float) -> void:
	var corners := _inner_corners()
	for wall in wall_count():
		var a := corners[wall]
		var b := corners[(wall + 1) % corners.size()]
		var span := _wall_between(wall, a, b, 0.0, top)
		var into := wall_faces(wall)
		if into.y > 0.9:  # Fore wall: solid header band so stencils never cross an open cable bay.
			backing(kit, _wall_between(wall, a, b, 0.0, top, -0.06, span.length + 0.06))
			kit.plates(_wall_between(wall, a, b, 0.0, 2.08), 0.38, WALL_MIX)
			flat_plates(kit, _wall_between(wall, a, b, 2.08, top), ["ash", "putty"], 1.1)
			for along: float in [span.length * 0.25, span.length * 0.75]:
				kit.rib(span, along, top, Vector2(0.18, 0.07))
			var plaque := span.at(span.length * 0.5, 2.52, 0.015)
			kit.plate("gun", Vector2(1.7, 0.44), plaque, 0.022)
			kit.bolts(plaque * ShipKit.at(0, 0, 0.022), Vector2(1.7, 0.44), 0.04, 0.01)
			_stencil(kit, "SUIT ROOM", plaque * ShipKit.at(0, 0.06, 0.022), 1.55)
			kit.sticker(Vector2(0.32, 0.09), plaque * ShipKit.at(0, -0.12, 0.022), "paper", "CHECK SEALS")
		elif into.x < -0.9:  # Starboard wall: six suit bays + door to breakers_bow.
			var door := _door_on(wall)
			var frame_fore := door.x - DOOR_SIDE
			var frame_aft := door.y + DOOR_SIDE
			var rack_end := minf(frame_fore, span.length)
			if rack_end > 0.02:
				backing(kit, _wall_between(wall, a, b, 0.0, top, -0.06, rack_end))
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, 0.0, rack_end), ["ash", "putty"], 0.9)
			if span.length - frame_aft > 0.02:
				backing(kit, _wall_between(wall, a, b, 0.0, top, frame_aft, span.length + 0.06))
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, frame_aft, span.length), ["gun"], 0.4)
		elif into.y < -0.9:  # Aft wall: door to fore passage, SuitDoor rail, Terminal.
			var door := _door_on(wall)
			var frame_starboard := door.x - DOOR_SIDE
			var frame_port := door.y + DOOR_SIDE
			# SuitDoor rail stands just starboard of the doorway frame (at x = +1.0).
			var rail_clear := maxf(0.0, frame_starboard - 0.65)
			if frame_starboard > 0.02:
				backing(kit, _wall_between(wall, a, b, 0.0, top, -0.06, frame_starboard))
			if rail_clear > 0.02:
				kit.plates(_wall_between(wall, a, b, 0.0, top, 0.0, rail_clear), 0.35, WALL_MIX)
			if frame_starboard - rail_clear > 0.02:
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, rail_clear, frame_starboard), ["ash", "putty"], 0.65)
			if span.length - frame_port > 0.02:
				backing(kit, _wall_between(wall, a, b, 0.0, top, frame_port, span.length + 0.06))
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, frame_port, span.length), ["putty", "ash"], 0.75)
		elif into.x > 0.9:  # Port wall: door to airlock + bench toward the bow.
			var door := _door_on(wall)
			var frame_aft := door.x - DOOR_SIDE
			var frame_fore := door.y + DOOR_SIDE
			if frame_aft > 0.02:
				backing(kit, _wall_between(wall, a, b, 0.0, top, -0.06, frame_aft))
				kit.plates(_wall_between(wall, a, b, 0.0, top, 0.0, frame_aft), 0.3, WALL_MIX)
			if span.length - frame_fore > 0.02:
				backing(kit, _wall_between(wall, a, b, 0.0, top, frame_fore, span.length + 0.06))
				# Petrol & putty plates over the bench, like the starboard wall in v2_airlock.jpg.
				flat_plates(kit, _wall_between(wall, a, b, 0.0, 0.48, frame_fore, span.length), ["gun", "ash"], 0.9)
				kit.plates(_wall_between(wall, a, b, 0.48, top, frame_fore, span.length), 0.42, BENCH_WALL_MIX)
		else:  # Angled fore-starboard hull wall.
			backing(kit, _wall_between(wall, a, b, 0.0, top, -0.06, span.length + 0.06))
			kit.plates(span, 0.3, WALL_MIX)


## The doorway on `wall`, as [start, end] measured along the inner face from `_corner(wall)`.
func _door_on(wall: int) -> Vector2:
	var a := _corner(wall, 0.0, false)
	var along := (a.direction_to(_corner(wall + 1, 0.0, false)))
	for door in V2Layout.doorways(room):
		var on := to_wall(wall, door.at, 0.0)
		if absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall):
			var mid: float = (door.at - a).dot(along)
			return Vector2(mid - door.width / 2.0, mid + door.width / 2.0)
	return Vector2.ZERO


# --- Floor and ceiling -----------------------------------------------------------------------

func _dress_floor(kit: WornKit) -> void:
	var corners := _inner_corners()
	var b := _room_box(corners)
	# Dark backing under the entire room so no seam can ever leak.
	kit.prism("soot", _floor_poly(corners), 0.02, ShipKit.at(0, -0.045, 0, Vector3(-PI / 2.0, 0, 0)), PackedVector2Array(), 0.8)
	# Grating over the two main rectangular regions, and a dark tread plate in the cut corner.
	kit.grating(Rect2(b.port_x, b.cut_z, b.star_x - b.port_x, b.aft_z - b.cut_z), 0.0, 1.1)
	kit.grating(Rect2(b.port_x, b.fore_z, b.cut_x - b.port_x, b.cut_z - b.fore_z), 0.0, 1.1)
	var wedge := PackedVector2Array([Vector2(b.cut_x, b.fore_z), Vector2(b.star_x, b.cut_z), Vector2(b.cut_x, b.cut_z)])
	kit.prism("deck_dark", _floor_poly(wedge), 0.03, ShipKit.at(0, -0.015, 0, Vector3(-PI / 2.0, 0, 0)), PackedVector2Array(), 0.5)
	# Threshold framing along the airlock doorway to echo the step in v2_airlock.jpg.
	kit.plate("gun", Vector2(0.14, 1.8), ShipKit.at(b.port_x + 0.07, -0.02, -17.95, Vector3(-PI / 2.0, 0, 0)), 0.024)


func _dress_ceiling(kit: WornKit, top: float) -> void:
	var corners := _inner_corners()
	var b := _room_box(corners)
	# Solid ceiling backing across the whole outline, above the trays.
	kit.prism("soot", _ceiling_poly(corners), 0.02, ShipKit.at(0, top + 0.07, 0, Vector3(PI / 2.0, 0, 0)), PackedVector2Array(), 0.8)
	# Cut corner triangle plate flush at the ceiling.
	var wedge := PackedVector2Array([Vector2(b.cut_x, b.fore_z), Vector2(b.star_x, b.cut_z), Vector2(b.cut_x, b.cut_z)])
	kit.prism("gun", _ceiling_poly(wedge), 0.024, ShipKit.at(0, top + 0.012, 0, Vector3(PI / 2.0, 0, 0)), PackedVector2Array(), 0.55)
	# Split the main ceiling into strips around the two lamp trays.
	var bands: Array[Vector2] = []
	var z_cursor: float = b.fore_z
	for lamp in LAMPS:
		var z0 := lamp.y - LAMP_TRAY.y / 2.0
		var z1 := lamp.y + LAMP_TRAY.y / 2.0
		if z0 > z_cursor + 0.02:
			bands.append(Vector2(z_cursor, z0))
		_lamp_band(kit, lamp, b.port_x, b.star_x, b.cut_x, b.cut_z, top)
		z_cursor = z1
	if b.aft_z > z_cursor + 0.02:
		bands.append(Vector2(z_cursor, b.aft_z))
	for band in bands:
		if band.x < b.cut_z and band.y > b.cut_z:
			kit.plates(ceiling_wall(Rect2(b.port_x, band.x, b.cut_x - b.port_x, b.cut_z - band.x), top), 0.0, CEILING_MIX)
			kit.plates(ceiling_wall(Rect2(b.port_x, b.cut_z, b.star_x - b.port_x, band.y - b.cut_z), top), 0.0, CEILING_MIX)
		else:
			var x_end: float = b.cut_x if band.y <= b.cut_z + 0.001 else b.star_x
			kit.plates(ceiling_wall(Rect2(b.port_x, band.x, x_end - b.port_x, band.y - band.x), top), 0.0, CEILING_MIX)
	# Shallow ceiling beams between the lamps.
	for z: float in [-20.55, -18.65]:
		kit.plate("gun", Vector2(b.star_x - b.port_x - 0.12, 0.16), ShipKit.at((b.port_x + b.star_x) / 2.0, top, z, Vector3(PI / 2.0, 0, 0)), 0.055)


func _lamp_band(kit: WornKit, lamp: Vector2, port_x: float, star_x: float, cut_x: float, cut_z: float, top: float) -> void:
	const DEEP := 0.055
	var z0 := lamp.y - LAMP_TRAY.y / 2.0
	var z1 := lamp.y + LAMP_TRAY.y / 2.0
	var x0 := lamp.x - LAMP_TRAY.x / 2.0
	var x1 := lamp.x + LAMP_TRAY.x / 2.0
	var right_end := cut_x if z1 <= cut_z + 0.001 else star_x
	if x0 > port_x + 0.02:
		kit.plates(ceiling_wall(Rect2(port_x, z0, x0 - port_x, LAMP_TRAY.y), top), 0.0, CEILING_MIX)
	if right_end > x1 + 0.02:
		kit.plates(ceiling_wall(Rect2(x1, z0, right_end - x1, LAMP_TRAY.y), top), 0.0, CEILING_MIX)
	backing(kit, ceiling_wall(Rect2(x0, z0, LAMP_TRAY.x, LAMP_TRAY.y), top + DEEP))
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(LAMP_TRAY.x, DEEP + 0.025, 0.014), ShipKit.at(lamp.x, top + DEEP / 2.0 - 0.012, lamp.y + side * (LAMP_TRAY.y / 2.0 - 0.007)))
		kit.block("gun", Vector3(0.014, DEEP + 0.025, LAMP_TRAY.y), ShipKit.at(lamp.x + side * (LAMP_TRAY.x / 2.0 - 0.007), top + DEEP / 2.0 - 0.012, lamp.y))
	kit.tube_lamp(ShipKit.at(lamp.x, top + DEEP, lamp.y, Vector3(PI / 2.0, 0, 0)), LAMP_LONG, "amber", true)


# --- Six suit places, bench and terminal -----------------------------------------------------

## Six empty suit places along the starboard wall, one per cabin, each inside its Hooks block.
func _dress_hooks(kit: WornKit) -> void:
	var wall_x: float = _room_box(_inner_corners()).star_x  # Starboard inner wall face (3.35).
	for i in 6:
		var block: GrayBlock = get_node("Hooks%d" % (i + 1))
		block.drawn = false
		var z := block.position.z
		# Place on the starboard wall facing port (-X), at floor level.
		var place := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(wall_x, 0.0, z))
		var bay_w := 0.24 if i == 5 else 0.34  # Slot 6 stays clear of the breakers_bow door frame.
		# Backplate strip with bolts.
		kit.plate("gun", Vector2(bay_w, 1.84), place * ShipKit.at(0, 0.94, 0.015), 0.02)
		kit.plate("ash", Vector2(bay_w - 0.05, 1.56), place * ShipKit.at(0, 0.96, 0.035), 0.014)
		kit.bolts(place * ShipKit.at(0, 0.96, 0.049), Vector2(bay_w - 0.05, 1.56), 0.025, 0.008)
		# Heavy iron suit hook at the top (like rooms3.py), plus crossbar for shoulders.
		kit.plate("iron", Vector2(0.08, 0.12), place * ShipKit.at(0, 1.78, 0.049), 0.016, 0.42, 0.45)
		kit.tube("iron", 0.016, [Vector3(0, 1.80, 0.05), Vector3(0, 1.80, 0.29), Vector3(0, 1.66, 0.29)], place, false, 0.42, 0.45, 10)
		kit.tube("iron", 0.012, [Vector3(-bay_w * 0.36, 1.66, 0.29), Vector3(bay_w * 0.36, 1.66, 0.29)], place, false, 0.42, 0.45, 8)
		# Lower air-line peg & pressure dial on the backplate.
		kit.dial(0.042, place * ShipKit.at(0, 1.38, 0.049), 0.15 + i * 0.11)
		kit.tube("iron", 0.01, [Vector3(0, 1.12, 0.049), Vector3(0, 1.12, 0.16), Vector3(0, 1.05, 0.16)], place, false, 0.42, 0.45, 8)
		# Boot tray / foot grate at the bottom of the bay.
		kit.block("gun", Vector3(bay_w, 0.07, 0.32), place * ShipKit.at(0, 0.035, 0.17))
		for bar in 3:
			kit.block("iron", Vector3(bay_w - 0.04, 0.012, 0.022), place * ShipKit.at(0, 0.076, 0.09 + bar * 0.085), 0.42, 0.45)
		# Cabin number stenciled above the hook (clear of the door frame at slot 6).
		var label_place := place * ShipKit.at(0, 2.04, 0.04)
		kit.plate("gun", Vector2(0.18, 0.18), place * ShipKit.at(0, 2.04, 0.015), 0.025)
		_stencil(kit, "0%d" % (i + 1), label_place, 0.14)
	# Overhead rack signboard on the upper starboard wall, centered over bays 1..5.
	var header := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(wall_x, 2.52, -19.2))
	kit.plate("gun", Vector2(1.85, 0.34), header * ShipKit.at(0, 0, 0.015), 0.022)
	kit.bolts(header * ShipKit.at(0, 0, 0.037), Vector2(1.85, 0.34), 0.035, 0.009)
	_stencil(kit, "SUITS 01-06", header * ShipKit.at(0, 0, 0.037), 1.65)


## The locker-room bench on the port wall, inside its Bench GrayBlock.
func _dress_bench(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Bench")
	block.drawn = false
	var seat_y := block.size.y - 0.035
	# Worn oxide plank seat, like v2_airlock.jpg.
	kit.block("oxide", Vector3(block.size.x - 0.02, 0.065, block.size.z - 0.02), ShipKit.at(block.position.x, seat_y, block.position.z))
	kit.bolts(ShipKit.at(block.position.x, seat_y + 0.033, block.position.z, Vector3(-PI / 2.0, 0, 0)), Vector2(block.size.x - 0.04, block.size.z - 0.04), 0.06, 0.011)
	# Three sturdy gun-gray steel legs and a lower brace.
	var leg_h := block.size.y - 0.068
	for frac: float in [-0.42, 0.0, 0.42]:
		var z := block.position.z + frac * block.size.z
		kit.block("gun", Vector3(block.size.x - 0.06, leg_h, 0.07), ShipKit.at(block.position.x, leg_h / 2.0, z))
		kit.block("iron", Vector3(block.size.x - 0.03, 0.02, 0.11), ShipKit.at(block.position.x, 0.01, z), 0.42, 0.45)
	kit.block("gun", Vector3(0.05, 0.05, block.size.z - 0.16), ShipKit.at(block.position.x - 0.04, 0.14, block.position.z))


## Maintenance terminal on the aft wall, inside its Terminal GrayBlock.
func _dress_terminal(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Terminal")
	block.drawn = false
	var aft_z: float = _room_box(_inner_corners()).aft_z  # Aft inner wall face (-16.25).
	var place := Transform3D(Basis(Vector3.UP, PI), Vector3(block.position.x, 0.0, aft_z))
	V2Fittings.terminal(kit, place)
	kit.bulkhead_lamp(place * ShipKit.at(0.16, 1.68, 0.015), "amber", true, 0.035)
	kit.sticker(Vector2(0.22, 0.08), place * ShipKit.at(-0.16, 1.68, 0.016), "paper", "CHECK ME")


## Overhead ducts and cable loom tucked tight in the upper corners (<= 0.10 m off walls).
func _dress_overhead(kit: WornKit, top: float) -> void:
	var b := _room_box(_inner_corners())
	# Three pipes along the upper port corner (over the bench and airlock door).
	var offsets: Array[Vector2] = [Vector2(0.055, 0.17), Vector2(0.055, 0.065), Vector2(0.165, 0.06)]
	for i in PIPE_COLORS.size():
		var x: float = b.port_x + offsets[i].x
		var y := top - offsets[i].y
		kit.duct([Vector3(x, y, b.fore_z + 0.03), Vector3(x, y, b.aft_z - 0.03)], 0.042, PIPE_COLORS[i])
	# Cable loom running along the upper fore wall into the port pipes.
	kit.loom(Vector3(b.port_x + 0.08, top - 0.08, b.fore_z + 0.06), Vector3(b.cut_x - 0.08, top - 0.08, b.fore_z + 0.06), 7, 0.025, 0.08)


func _stencil(kit: WornKit, text: String, place: Transform3D, width: float) -> void:
	var worn_by := kit.wear
	var rusty_by := kit.rust
	kit.wear = 0.35
	kit.rust = 0.1
	kit.stencil(text.to_upper(), place, minf(LETTERS, width / (text.length() * 0.78)))
	kit.wear = worn_by
	kit.rust = rusty_by


## Extracts the room's axis-aligned inner bounds and the fore-starboard chamfer corners,
## independent of polygon winding start index.
func _room_box(corners: PackedVector2Array) -> Dictionary:
	var port_x := INF
	var star_x := -INF
	var fore_z := INF
	var aft_z := -INF
	for p in corners:
		port_x = minf(port_x, p.x)
		star_x = maxf(star_x, p.x)
		fore_z = minf(fore_z, p.y)
		aft_z = maxf(aft_z, p.y)
	var cut_x := star_x
	var cut_z := fore_z
	for p in corners:
		if absf(p.y - fore_z) < 0.01 and p.x > port_x + 0.1:
			cut_x = p.x
		if absf(p.x - star_x) < 0.01 and p.y < aft_z - 0.1:
			cut_z = p.y
	return {"port_x": port_x, "star_x": star_x, "fore_z": fore_z, "aft_z": aft_z, "cut_x": cut_x, "cut_z": cut_z}


## A lamp that stays dark until its alarm light comes on.
func _alarm_lens(light: Light3D, top: float) -> void:
	var kit := WornKit.new(229)
	kit.bulkhead_lamp(ShipKit.at(0, top + 0.05 - light.position.y, 0, Vector3(PI / 2.0, 0, 0)), "failed", true, 0.06)
	var lens := kit.build("Lens")
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.add_child(lens)


# --- Inner polygon helpers -------------------------------------------------------------------

func _inner_corners() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in wall_count():
		out.append(_corner(i, 0.0, false))
	return out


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


## World XZ polygon -> counterclockwise XY polygon for a prism rotated -PI/2 around X (+Z up).
static func _floor_poly(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(points.size() - 1, -1, -1):
		out.append(Vector2(points[i].x, -points[i].y))
	return out


## World XZ polygon -> counterclockwise XY polygon for a prism rotated +PI/2 around X (+Z down).
static func _ceiling_poly(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(Vector2(point.x, point.y))
	return out
