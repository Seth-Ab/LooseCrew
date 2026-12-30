extends WornRoom
## The main deck's airlock (docs/PLAN.md, V2, 4H): its inner door to the suit room works as a
## sliding door (V2Doors), and its heavy round outer door in the angled hull wall stays shut
## until going outside is decided (#13, #184). Compare it with v2_airlock.jpg in
## docs/design/jerry-rig-v2/img/ (tools/ship_shots.sh --world=jerry_rig_v2).
##
## Orange stays for ways through and yellow for things to hold, so the outer door's collar is
## weathered pale steel and gun metal, never yellow like the concept picture.

const WALL_MIX := {"ash": 6, "putty": 5, "olive": 3, "gun": 4}
const CEILING_MIX := {"gun": 4, "ash": 3, "putty": 1}
const LAMP_LONG := 1.1
const LAMP_TRAY := Vector2(0.32, 1.35)
const OUTER_RADIUS := 1.0
const WHEEL_RADIUS := 0.42
const PORTHOLE_RADIUS := 0.23


func _dress() -> void:
	var top := V2Layout.top_y(room)
	var kit := WornKit.new(230)
	kit.handles = false
	_dress_walls(kit, top)
	_dress_doorways(kit, top)
	_dress_floor(kit)
	_dress_ceiling(kit, top)
	_dress_outer_door(kit)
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
		if into.x < -0.9:  # Starboard wall: doorway to suit room fills almost all of it.
			var door := _door_on(wall)
			var frame_fore := maxf(0.0, door.x - DOOR_SIDE)
			var frame_aft := minf(span.length, door.y + DOOR_SIDE)
			if frame_fore > 0.005:
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, 0.0, frame_fore), ["gun"], 0.4)
			if span.length - frame_aft > 0.005:
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, frame_aft, span.length), ["gun"], 0.4)
		elif into.y > 0.9:  # Fore wall: AirlockDoor rail stands near the starboard corner.
			backing(kit, _wall_between(wall, a, b, 0.0, top, -0.06, span.length + 0.06))
			var rail_start := maxf(0.0, span.length - 0.65)
			if rail_start > 0.02:
				kit.plates(_wall_between(wall, a, b, 0.0, top, 0.0, rail_start), 0.35, WALL_MIX)
			if span.length - rail_start > 0.02:
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, rail_start, span.length), ["ash", "putty"], 0.65)
		elif into.y < -0.9:  # Aft wall: cycle gauges and locked pressure panel.
			backing(kit, _wall_between(wall, a, b, 0.0, top, -0.06, span.length + 0.06))
			kit.plates(span, 0.4, WALL_MIX)
			_pressure_panel(kit, span)
		else:  # Angled port hull wall: backing plates behind the round outer door.
			backing(kit, _wall_between(wall, a, b, 0.0, top, -0.06, span.length + 0.06))
			flat_plates(kit, span, ["ash", "gun", "putty"], 0.8)


## A non-working pressure & seal readout panel on the aft wall.
func _pressure_panel(kit: WornKit, wall: ShipKit.Wall) -> void:
	var at := wall.at(wall.length * 0.45, 1.35, 0.045)
	kit.plate("gun", Vector2(0.56, 0.46), at, 0.03)
	kit.bolts(at * ShipKit.at(0, 0, 0.03), Vector2(0.56, 0.46), 0.03, 0.008)
	kit.dial(0.065, at * ShipKit.at(-0.14, 0.08, 0.03), 0.82)
	kit.dial(0.065, at * ShipKit.at(0.06, 0.08, 0.03), 0.04)
	kit.lamp("failed", Vector3(0.04, 0.026, 0.012), at * ShipKit.at(0.2, 0.11, 0.036), 0.25)
	kit.lamp("working", Vector3(0.04, 0.026, 0.012), at * ShipKit.at(0.2, 0.05, 0.036), 0.02)
	kit.sticker(Vector2(0.44, 0.08), at * ShipKit.at(0, -0.1, 0.03), "warning", "OUTER SEAL LOCKED")
	kit.hazard(Vector2(0.52, 0.045), at * ShipKit.at(0, -0.19, 0.03))


func _door_on(wall: int) -> Vector2:
	var a := _corner(wall, 0.0, false)
	var along := a.direction_to(_corner(wall + 1, 0.0, false))
	for door in V2Layout.doorways(room):
		var on := to_wall(wall, door.at, 0.0)
		if absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall):
			var mid: float = (door.at - a).dot(along)
			return Vector2(mid - door.width / 2.0, mid + door.width / 2.0)
	return Vector2.ZERO


# --- The shut round outer door ---------------------------------------------------------------

## Replaces the OuterDoor GrayBlock with a heavy sealed hatch in the angled hull wall.
## Keeps every part <= 0.112 m off the wall face so nothing fails reach limits.
func _dress_outer_door(kit: WornKit) -> void:
	var block: GrayBlock = get_node("OuterDoor")
	block.drawn = false
	var hull_wall := _hull_wall()
	var a := _corner(hull_wall, 0.0, false)
	var b := _corner(hull_wall + 1, 0.0, false)
	var along_2d := a.direction_to(b)
	var wall := _wall_between(hull_wall, a, b, 0.0, V2Layout.top_y(room))
	var center_along := (Vector2(block.position.x, block.position.z) - a).dot(along_2d)
	var center := wall.at(center_along, block.position.y, 0.0)
	var worn_by := kit.wear
	var rusty_by := kit.rust
	kit.wear = 1.15
	kit.rust = 0.8
	# Heavy outer mounting collar in weathered pale steel (never yellow or orange).
	kit.turned("putty", [
		Vector2(OUTER_RADIUS, 0.0), Vector2(OUTER_RADIUS, 0.062),
		Vector2(OUTER_RADIUS - 0.08, 0.082), Vector2(OUTER_RADIUS - 0.21, 0.072),
		Vector2(OUTER_RADIUS - 0.21, 0.0),
	], center, 0.6, 0.0, 48, false)
	# 24 alternating dark dogging clamps and iron hex bolts round the collar.
	for i in 24:
		var angle := i * TAU / 24.0
		var ring_at := center * ShipKit.at(0, 0, 0, Vector3(0, 0, angle))
		if i % 2 == 0:
			kit.block("gun", Vector3(0.11, 0.055, 0.024), ring_at * ShipKit.at(OUTER_RADIUS - 0.11, 0, 0.082, Vector3(0, 0, PI / 4.0)))
		else:
			kit.bolt(ring_at * ShipKit.at(OUTER_RADIUS - 0.07, 0, 0.078), 0.022, 0.016)
	# Recessed dished center hatch leaf.
	kit.turned("ash", [
		Vector2(OUTER_RADIUS - 0.22, 0.0), Vector2(OUTER_RADIUS - 0.22, 0.044),
		Vector2(OUTER_RADIUS - 0.30, 0.062), Vector2(PORTHOLE_RADIUS + 0.08, 0.076),
		Vector2(0.0, 0.076),
	], center, 0.6, 0.0, 48, false)
	# Eight gun-gray radial reinforcing ribs on the hatch leaf.
	for i in 8:
		var angle := deg_to_rad(i * 45.0 + 22.5)
		kit.block("gun", Vector3(0.46, 0.072, 0.028), center * ShipKit.at(0, 0, 0, Vector3(0, 0, angle)) * ShipKit.at(0.55, 0, 0.068))
	# Central porthole bezel and pale cold space glass.
	kit.turned("iron", [
		Vector2(PORTHOLE_RADIUS + 0.09, 0.065), Vector2(PORTHOLE_RADIUS + 0.09, 0.096),
		Vector2(PORTHOLE_RADIUS + 0.04, 0.108), Vector2(PORTHOLE_RADIUS, 0.092),
	], center, 0.42, 0.45, 32, false)
	_porthole_glass(kit, center * ShipKit.at(0, 0, 0.082))
	# Heavy shut locking wheel in oxide with four iron spokes, bolted down.
	var wheel_pts := PackedVector3Array()
	for i in 25:
		var a_rad := i * TAU / 24.0
		wheel_pts.append(Vector3(cos(a_rad) * WHEEL_RADIUS, sin(a_rad) * WHEEL_RADIUS, 0.096))
	kit.tube("oxide", 0.016, wheel_pts, center, false, 0.5, 0.0, 8)
	for deg: float in [45.0, 135.0, 225.0, 315.0]:
		var a_rad := deg_to_rad(deg)
		kit.tube("iron", 0.013, [
			Vector3(cos(a_rad) * (PORTHOLE_RADIUS + 0.06), sin(a_rad) * (PORTHOLE_RADIUS + 0.06), 0.074),
			Vector3(cos(a_rad) * WHEEL_RADIUS, sin(a_rad) * WHEEL_RADIUS, 0.096),
		], center, false, 0.42, 0.45, 8)
	# Locking bar and hazard/sealed markings so it is unmistakably shut.
	kit.block("iron", Vector3(0.07, 0.24, 0.022), center * ShipKit.at(0, -WHEEL_RADIUS - 0.06, 0.094), 0.42, 0.45)
	kit.plate("brass", Vector2(0.055, 0.06), center * ShipKit.at(0, -WHEEL_RADIUS - 0.16, 0.084), 0.016, 0.4, 0.45)
	kit.wear = worn_by
	kit.rust = rusty_by
	kit.sticker(Vector2(0.46, 0.09), center * ShipKit.at(0, -0.66, 0.08), "warning", "SHUT - LOCKED")
	# Above the round door: OUTSIDE stencil and red/green status bulkhead lamps (red lit on left).
	_stencil(kit, "OUTSIDE", wall.at(center_along, 2.68, 0.02), 1.4)
	kit.hazard(Vector2(1.4, 0.065), wall.at(center_along, 2.47, 0.02))
	kit.bulkhead_lamp(wall.at(center_along - 0.88, 2.42, 0.005), "failed", true, 0.042)
	kit.bulkhead_lamp(wall.at(center_along + 0.88, 2.42, 0.005), "working", false, 0.042)


## Glowing round porthole glass built from overlapping thin lamp slabs so it stays circular.
func _porthole_glass(kit: WornKit, place: Transform3D) -> void:
	for i in 6:
		var rot := place * ShipKit.at(0, 0, 0, Vector3(0, 0, i * PI / 6.0))
		kit.lamp("cool", Vector3(PORTHOLE_RADIUS * 1.98, PORTHOLE_RADIUS * 0.56, 0.008), rot, 0.28)


func _hull_wall() -> int:
	for w in wall_count():
		var into := wall_faces(w)
		if into.x > 0.5 and absf(into.y) > 0.1:
			return w
	return 0


# --- Floor, ceiling and overhead -------------------------------------------------------------

func _dress_floor(kit: WornKit) -> void:
	var corners := _inner_corners()
	var b := _room_box(corners)
	kit.prism("soot", _floor_poly(corners), 0.02, ShipKit.at(0, -0.045, 0, Vector3(-PI / 2.0, 0, 0)), PackedVector2Array(), 0.8)
	kit.grating(Rect2(b.rect_x0, b.fore_z, b.star_x - b.rect_x0, b.aft_z - b.fore_z), 0.0, 1.0)
	var wedge := PackedVector2Array([Vector2(b.rect_x0, b.fore_z), Vector2(b.rect_x0, b.aft_z), b.aft_port])
	kit.prism("deck_dark", _floor_poly(wedge), 0.03, ShipKit.at(0, -0.015, 0, Vector3(-PI / 2.0, 0, 0)), PackedVector2Array(), 0.5)


func _dress_ceiling(kit: WornKit, top: float) -> void:
	var corners := _inner_corners()
	var b := _room_box(corners)
	kit.prism("soot", _ceiling_poly(corners), 0.02, ShipKit.at(0, top + 0.07, 0, Vector3(PI / 2.0, 0, 0)), PackedVector2Array(), 0.8)
	var wedge := PackedVector2Array([Vector2(b.rect_x0, b.fore_z), Vector2(b.rect_x0, b.aft_z), b.aft_port])
	kit.prism("gun", _ceiling_poly(wedge), 0.024, ShipKit.at(0, top + 0.012, 0, Vector3(PI / 2.0, 0, 0)), PackedVector2Array(), 0.55)
	var lamp: Light3D = get_node("Light")
	var lx := clampf(lamp.position.x, b.rect_x0 + LAMP_TRAY.x / 2.0 + 0.1, b.star_x - LAMP_TRAY.x / 2.0 - 0.1)
	var lz := clampf(lamp.position.z, b.fore_z + LAMP_TRAY.y / 2.0 + 0.1, b.aft_z - LAMP_TRAY.y / 2.0 - 0.1)
	const DEEP := 0.055
	var x0 := lx - LAMP_TRAY.x / 2.0
	var x1 := lx + LAMP_TRAY.x / 2.0
	var z0 := lz - LAMP_TRAY.y / 2.0
	var z1 := lz + LAMP_TRAY.y / 2.0
	kit.plates(ceiling_wall(Rect2(b.rect_x0, b.fore_z, b.star_x - b.rect_x0, z0 - b.fore_z), top), 0.0, CEILING_MIX)
	kit.plates(ceiling_wall(Rect2(b.rect_x0, z1, b.star_x - b.rect_x0, b.aft_z - z1), top), 0.0, CEILING_MIX)
	kit.plates(ceiling_wall(Rect2(b.rect_x0, z0, x0 - b.rect_x0, LAMP_TRAY.y), top), 0.0, CEILING_MIX)
	kit.plates(ceiling_wall(Rect2(x1, z0, b.star_x - x1, LAMP_TRAY.y), top), 0.0, CEILING_MIX)
	backing(kit, ceiling_wall(Rect2(x0, z0, LAMP_TRAY.x, LAMP_TRAY.y), top + DEEP))
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.014, DEEP + 0.025, LAMP_TRAY.y), ShipKit.at(lx + side * (LAMP_TRAY.x / 2.0 - 0.007), top + DEEP / 2.0 - 0.012, lz))
		kit.block("gun", Vector3(LAMP_TRAY.x, DEEP + 0.025, 0.014), ShipKit.at(lx, top + DEEP / 2.0 - 0.012, lz + side * (LAMP_TRAY.y / 2.0 - 0.007)))
	kit.tube_lamp(ShipKit.at(lx, top + DEEP, lz, Vector3(PI / 2.0, PI / 2.0, 0)), LAMP_LONG, "amber", true)


func _dress_overhead(kit: WornKit, top: float) -> void:
	var b := _room_box(_inner_corners())
	kit.duct([Vector3(b.rect_x0 + 0.08, top - 0.06, b.fore_z + 0.06), Vector3(b.star_x - 0.08, top - 0.06, b.fore_z + 0.06)], 0.04, "putty")
	kit.loom(Vector3(b.aft_port.x + 0.18, top - 0.07, b.aft_z - 0.06), Vector3(b.star_x - 0.08, top - 0.07, b.aft_z - 0.06), 6, 0.022, 0.07)


func _stencil(kit: WornKit, text: String, place: Transform3D, width: float) -> void:
	var worn_by := kit.wear
	var rusty_by := kit.rust
	kit.wear = 0.35
	kit.rust = 0.1
	kit.stencil(text.to_upper(), place, minf(LETTERS, width / (text.length() * 0.78)))
	kit.wear = worn_by
	kit.rust = rusty_by


func _room_box(corners: PackedVector2Array) -> Dictionary:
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
	return {"rect_x0": rect_x0, "star_x": star_x, "fore_z": fore_z, "aft_z": aft_z, "aft_port": aft_port}


func _alarm_lens(light: Light3D, top: float) -> void:
	var kit := WornKit.new(231)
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


static func _floor_poly(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(points.size() - 1, -1, -1):
		out.append(Vector2(points[i].x, -points[i].y))
	return out


static func _ceiling_poly(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(Vector2(point.x, point.y))
	return out
