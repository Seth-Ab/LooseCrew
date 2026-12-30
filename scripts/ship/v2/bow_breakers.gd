extends WornRoom
## The bow's breaker closet, off the suit room (docs/PLAN.md, V2, 4H): built like the port
## passage's breaker closet (breaker_closet.gd), with locked breaker banks in cold green
## light. Its cabinet fills the layout's Breakers GrayBlock; only looks until stage 5.

const MIX := {"ash": 4, "putty": 3, "gun": 2}
const LAMP_LONG := 0.85


func _dress() -> void:
	var top := V2Layout.top_y(room)
	var corners := _inner_corners()
	var kit := WornKit.new(232)
	kit.handles = false
	kit.wear = 0.7
	var cabinet: GrayBlock = get_node("Breakers")
	cabinet.drawn = false
	_cabinet(kit, cabinet, 0.0, 11)
	var over: float = cabinet.size.y
	# Walls: fore (behind cabinet), angled starboard hull (breakers in sight from the door),
	# aft (second breaker panel), and port (doorway + BreakersBowDoor rail).
	for wall in wall_count():
		var a := corners[wall]
		var b := corners[(wall + 1) % corners.size()]
		var span := _wall_between(wall, a, b, 0.0, top)
		var into := wall_faces(wall)
		if into.y > 0.9:  # Fore wall behind the cabinet.
			_wall_back(kit, _wall_between(wall, a, b, 0.0, top, -0.06, span.length + 0.06))
			kit.plates(_wall_between(wall, a, b, over, top), 0.25, MIX)
			var cab_end := cabinet.position.x + cabinet.size.x / 2.0 - a.x
			if span.length - cab_end > 0.01:
				flat_plates(kit, _wall_between(wall, a, b, 0.0, over, cab_end, span.length), ["gun"], 0.4)
		elif into.x < -0.5 and absf(into.y) > 0.1:  # Angled starboard wall facing the doorway.
			var panel := Vector2(1.48, 1.85)
			var mid := span.length * 0.52
			_wall_back(kit, _wall_between(wall, a, b, 0.0, top, -0.06, span.length + 0.06))
			V2Fittings.breakers(kit, span.at(mid, 1.15), panel, 6, 17)
			kit.plates(_wall_between(wall, a, b, 1.15 + panel.y / 2.0, top), 0.2, MIX)
			kit.plates(_wall_between(wall, a, b, 0.0, 1.15 - panel.y / 2.0), 0.0, MIX)
			if mid - panel.x / 2.0 > 0.02:
				kit.plates(_wall_between(wall, a, b, 1.15 - panel.y / 2.0, 1.15 + panel.y / 2.0, 0.0, mid - panel.x / 2.0), 0.0, MIX)
			if span.length - (mid + panel.x / 2.0) > 0.02:
				kit.plates(_wall_between(wall, a, b, 1.15 - panel.y / 2.0, 1.15 + panel.y / 2.0, mid + panel.x / 2.0, span.length), 0.0, MIX)
		elif into.y < -0.9:  # Aft wall: a second flat breaker panel clear of the port grab rail.
			var panel := Vector2(1.1, 1.85)
			var mid := span.length * 0.42
			_wall_back(kit, _wall_between(wall, a, b, 0.0, top, -0.06, span.length + 0.06))
			V2Fittings.breakers(kit, span.at(mid, 1.15), panel, 4, 23)
			kit.plates(_wall_between(wall, a, b, 1.15 + panel.y / 2.0, top), 0.2, MIX)
			kit.plates(_wall_between(wall, a, b, 0.0, 1.15 - panel.y / 2.0), 0.0, MIX)
			if mid - panel.x / 2.0 > 0.02:
				kit.plates(_wall_between(wall, a, b, 1.15 - panel.y / 2.0, 1.15 + panel.y / 2.0, 0.0, mid - panel.x / 2.0), 0.0, MIX)
			if span.length - (mid + panel.x / 2.0) > 0.02:
				flat_plates(kit, _wall_between(wall, a, b, 1.15 - panel.y / 2.0, 1.15 + panel.y / 2.0, mid + panel.x / 2.0, span.length), ["putty", "ash"], 0.6)
		else:  # Port wall: doorway to suit room, flat beside it for the grab rail.
			var door := _door_on(wall)
			var frame_aft := maxf(0.0, door.x - DOOR_SIDE)
			var frame_fore := minf(span.length, door.y + DOOR_SIDE)
			if frame_aft > 0.01:
				_wall_back(kit, _wall_between(wall, a, b, 0.0, top, -0.06, frame_aft))
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, 0.0, frame_aft), ["putty", "ash"], 0.6)
			if span.length - frame_fore > 0.01:
				_wall_back(kit, _wall_between(wall, a, b, 0.0, top, frame_fore, span.length + 0.06))
				flat_plates(kit, _wall_between(wall, a, b, 0.0, top, frame_fore, span.length), ["putty", "ash"], 0.6)
	_dress_doorways(kit, top)
	_dress_floor_and_ceiling(kit, corners, top)
	# Conduits and cable loom above the fore cabinet.
	var b := _room_box(corners)
	for i in 4:
		var x: float = b.port_x + 0.14 + i * 0.24
		kit.duct([Vector3(x, over, b.fore_z + 0.05), Vector3(x, top, b.fore_z + 0.05)], 0.028, "ash" if i % 2 else "putty")
	kit.loom(Vector3(b.port_x + 0.08, over + 0.45, b.fore_z + 0.06), Vector3(b.rect_x1 - 0.06, over + 0.35, b.fore_z + 0.06), 6, 0.025, 0.1)
	add_child(kit.build("Dressing"))
	for light: Light3D in find_children("AlarmLight*", "Light3D", false):
		_alarm_lens(light, top)


func _wall_back(kit: WornKit, on: ShipKit.Wall) -> void:
	kit.plate("soot", Vector2(on.length, on.height), on.at(on.length / 2.0, on.height / 2.0, -0.015), 0.004, 0.8)


func _cabinet(kit: WornKit, block: GrayBlock, turn: float, seed: int) -> void:
	var on := Transform3D(Basis(Vector3.UP, turn), block.position)
	var size := (on.basis.inverse() * block.size).abs()
	var deep := size.z - V2Fittings.GRILLE_REACH - 0.02
	kit.block("gun", Vector3(size.x, size.y, deep), on * ShipKit.at(0, 0, (deep - size.z) / 2.0))
	V2Fittings.breakers(kit, on * ShipKit.at(0, 0, deep - size.z / 2.0), Vector2(size.x, size.y), 6, seed)


func _dress_floor_and_ceiling(kit: WornKit, corners: PackedVector2Array, top: float) -> void:
	var b := _room_box(corners)
	kit.prism("soot", _floor_poly(corners), 0.02, ShipKit.at(0, -0.045, 0, Vector3(-PI / 2.0, 0, 0)), PackedVector2Array(), 0.8)
	kit.deck(Rect2(b.port_x, b.fore_z, b.rect_x1 - b.port_x, b.aft_z - b.fore_z), 0.0, 0.8)
	var wedge := PackedVector2Array([Vector2(b.rect_x1, b.fore_z), b.aft_star, Vector2(b.rect_x1, b.aft_z)])
	kit.prism("deck_dark", _floor_poly(wedge), 0.03, ShipKit.at(0, -0.015, 0, Vector3(-PI / 2.0, 0, 0)), PackedVector2Array(), 0.5)
	kit.prism("soot", _ceiling_poly(corners), 0.02, ShipKit.at(0, top + 0.05, 0, Vector3(PI / 2.0, 0, 0)), PackedVector2Array(), 0.8)
	kit.plates(ceiling_wall(Rect2(b.port_x, b.fore_z, b.rect_x1 - b.port_x, b.aft_z - b.fore_z), top), 0.15, {"gun": 3, "ash": 1})
	kit.prism("gun", _ceiling_poly(wedge), 0.024, ShipKit.at(0, top + 0.012, 0, Vector3(PI / 2.0, 0, 0)), PackedVector2Array(), 0.55)
	var lamp: Light3D = get_node("Light")
	kit.tube_lamp(ShipKit.at(lamp.position.x, top + 0.02, lamp.position.z, Vector3(PI / 2.0, PI / 2.0, 0)), LAMP_LONG, "cool", true)


func _room_box(corners: PackedVector2Array) -> Dictionary:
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


func _door_on(wall: int) -> Vector2:
	var a := _corner(wall, 0.0, false)
	var along := a.direction_to(_corner(wall + 1, 0.0, false))
	for door in V2Layout.doorways(room):
		var on := to_wall(wall, door.at, 0.0)
		if absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall):
			var mid: float = (door.at - a).dot(along)
			return Vector2(mid - door.width / 2.0, mid + door.width / 2.0)
	return Vector2.ZERO


func _alarm_lens(light: Light3D, top: float) -> void:
	var kit := WornKit.new(233)
	kit.bulkhead_lamp(ShipKit.at(0, top + 0.05 - light.position.y, 0, Vector3(PI / 2.0, 0, 0)), "failed", true, 0.06)
	var lens := kit.build("Lens")
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.add_child(lens)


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
