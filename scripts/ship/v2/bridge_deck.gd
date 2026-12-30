extends WornRoom
## The bridge (#221): a many-sided glass nose with thick worn frames, ribs that run up over
## the sloped ceiling, a switch panel over the pilots, two padded seats, a dead old projector
## in the middle, a second desk of screens to starboard and the maintenance terminal aft.
## Compare it with v2_cockpit.jpg in docs/design/jerry-rig-v2/img/
## (tools/ship_shots.sh --world=jerry_rig_v2 --views=bridge,bridge-desk,bridge-aft).
##
## The pilot's desk, the star chart, the flight lever and the contract terminal are the ship's
## own (v2_bridge_console.tscn, v2_contract_terminal.tscn), not this room's.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")
const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"}
const CEILING_TINTS: Array[String] = ["ash", "umber", "putty", "umber", "gun"]
## Where the walls start to be cut up into pieces over the panels.
const PANELS := 2.4
## What's left clear at both ends of a wall, for the post in the corner.
const CORNER := 0.035
## Aft it's more, or its kick plate runs into the side walls'.
const AFT_CORNER := 0.06
## A window's frame: round the glass, back to the pane and out of the wall (the rails pass it).
const RIM := 0.11
const RIM_BACK := 0.125
const RIM_FRONT := 0.02
## The ribs over the sloped ceiling, from the two ends of the fore window's wall to the ridge.
const NOSE_AT_RIDGE := 1.55
const CROSS_RIB := -21.75
const LAMPS: Array[Vector2] = [Vector2(-2.0, -17.6), Vector2(2.0, -17.6)]
## Where the code book hangs (CodeBookHook), along its wall from the middle of it, and how high.
const HOOK_AT := Vector2(-5.012, -19.241)
const HOOK_CLEAR := Rect2(-0.19, 1.28, 0.38, 0.46)

var _low := 0.0
var _ridge := 0.0  # Where the ceiling starts to come down.
var _bend := 0.0


## The bridge's own ceiling comes down to the bow, which tests and nobody else ask about.
func off_slopes(at: Vector3) -> float:
	var out := super(at)
	var high := V2Layout.ceiling_y(room, at.z)
	var ridge: float = V2Layout.data.bridge_ceiling.slopes_from_z
	if at.z < ridge + 0.04 and at.y <= high + 0.03 and at.y > high - 0.6:
		out = minf(out, maxf(0.0, (high - at.y) * -_down().y))
	return out


func _dress() -> void:
	_low = V2Layout.floor_y(room)
	_ridge = V2Layout.data.bridge_ceiling.slopes_from_z
	_bend = V2Layout.data.lean.crew_deck_above
	var walls := _kit_of(221)
	_side_walls(walls)
	_fore_wall(walls)
	_aft_wall(walls)
	_corners(walls)
	_ceiling(walls)
	_deck(walls)
	_dress_doorways(walls, PANELS)
	_add(walls, "Dressing")
	var things := _kit_of(222)
	_overhead(things)
	_looms(things)
	for name: String in ["SeatPort", "SeatStarboard"]:
		_seat(things, name)
	_projector(things)
	_side_desk(things)
	_terminal(things)
	_on_walls(things)
	_add(things, "Furniture")
	_charm()
	_alarm_lenses()


static func _kit_of(seed: int) -> WornKit:
	var kit := WornKit.new(seed)
	kit.handles = false
	kit.tidy()
	return kit


func _add(kit: WornKit, title: String) -> void:
	var mesh := kit.build(title)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


# --- Where things are ------------------------------------------------------------------------

func _top(z: float) -> float:
	return V2Layout.ceiling_y(room, z)


## Out of the sloped ceiling.
func _down() -> Vector3:
	var slope: Dictionary = V2Layout.data.bridge_ceiling
	var rise: float = (V2Layout.top_y(room) - float(slope.fore_y)) / (float(slope.slopes_from_z) - float(slope.fore_z))
	return Vector3(0, -1, rise).normalized()


## Where a wall's face starts at a height.
func _at(wall: int, y: float) -> Vector3:
	var at := _corner(wall, y, false)
	return Vector3(at.x, y, at.y)


func _into(wall: int) -> Vector3:
	return Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)


## A place on a wall's face, `t` of the way along it.
func _on(wall: int, t: float, y: float) -> Vector3:
	return _at(wall, y).lerp(_at(wall + 1, y), t)


## How high the ceiling is at a place along a wall.
func _high(wall: int, t: float) -> float:
	# The mitre of a leaning corner moves along the ship, so ask again at that height.
	return _top(_on(wall, t, _top(_on(wall, t, _low).z)).z)


## Where along a wall its top has a corner: its ends, under the ridge, and where the ceiling
## crosses the height at which the wall starts to lean.
func _samples(wall: int) -> Array[float]:
	var out: Array[float] = [0.0, 1.0]
	var a := _on(wall, 0.0, _low).z
	var b := _on(wall, 1.0, _low).z
	var slope: Dictionary = V2Layout.data.bridge_ceiling
	var bend_z: float = lerpf(slope.fore_z, _ridge, inverse_lerp(slope.fore_y, V2Layout.top_y(room), _bend))
	for z: float in [_ridge, bend_z]:
		if (a - z) * (b - z) < -0.0001:
			out.append(inverse_lerp(a, b, z))
	out.sort()
	return out


func _is_end(wall: int) -> bool:
	return absf(_into(wall).x) < 0.01


## The upright part of a wall as high as PANELS, or as the ceiling lets it.
func _upright(wall: int) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	var into := _into(wall)
	var x := Vector3.UP.cross(into)
	var a := _at(wall, _low)
	var b := _at(wall + 1, _low)
	out.frame = Transform3D(Basis(x, Vector3.UP, into), a if a.dot(x) < b.dot(x) else b)
	out.length = a.distance_to(b)
	out.height = minf(PANELS, minf(_high(wall, 0.0), _high(wall, 1.0)) - _low)
	return out


## Which of the four on its side a wall is, from the bow.
func _from_bow(wall: int) -> int:
	var number := 0
	for other in wall_count():
		if not _is_end(other) and signf(_into(other).x) == signf(_into(wall).x) \
				and _on(other, 0.5, _low).z < _on(wall, 0.5, _low).z:
			number += 1
	return number


# --- Walls -----------------------------------------------------------------------------------

func _side_walls(kit: WornKit) -> void:
	for wall in wall_count():
		if _is_end(wall):
			continue
		var on := _upright(wall)
		if _from_bow(wall) > 1:  # A window's wall has the dark only round its glass.
			backing(kit, on)
		var inner := V2Panels.flat_part(on, Rect2(CORNER, 0, on.length - 2.0 * CORNER, on.height))
		var port := on.frame.origin.x < 0.0
		match _from_bow(wall):
			0, 1:
				for window: Dictionary in windows:
					if _is_on(wall, Vector2(window.x, window.z)):
						_window_wall(kit, on, window)
			2:
				if port:
					_hook_wall(kit, on)
				else:
					V2Panels.railed(kit, inner, "steel", PAINT)
			_:
				if port:
					V2Panels.railed(kit, inner, "steel", PAINT)
					# A locked rack of breakers, and what comes out of it.
					V2Fittings.breakers(kit, inner.at(inner.length * 0.5, 1.82, 0.018), Vector2(1.14, 0.8), 6, 17)
					for i in 3:
						var x := inner.length * 0.5 - 0.14 + i * 0.14
						kit.tube(WornKit.WIRES[i + 2], 0.016, [inner.at(x, 2.21, 0.05).origin, inner.at(x + 0.03 * i, on.height - 0.02, 0.05).origin], Transform3D.IDENTITY, false, 0.6, 0.0, 6)
				else:
					V2Panels.railed(kit, inner, "steel", PAINT)
		_above(kit, wall, on.height)


## What's over a wall's panels, cut to the ceiling: upright up to the bend, and leaning in from there.
func _above(kit: WornKit, wall: int, height: float) -> void:
	var from := _low + height
	var samples := _samples(wall)
	var into := _into(wall)
	for i in samples.size() - 1:
		var a := samples[i]
		var b := samples[i + 1]
		var high_a := _high(wall, a)
		var high_b := _high(wall, b)
		var tint: String = CEILING_TINTS[(wall + i) % 4]
		var lower := PackedVector3Array([_on(wall, a, from), _on(wall, b, from),
			_on(wall, b, clampf(high_b, from, _bend)), _on(wall, a, clampf(high_a, from, _bend))])
		_skin(kit, tint, lower, into, "soot")
		if maxf(high_a, high_b) > _bend + 0.01:
			var upper := PackedVector3Array([_on(wall, a, _bend), _on(wall, b, _bend),
				_on(wall, b, maxf(high_b, _bend)), _on(wall, a, maxf(high_a, _bend))])
			_skin(kit, "putty" if tint == "umber" else "umber", upper, (into + Vector3.DOWN).normalized(), "soot")
	if from < _bend - 0.05:
		kit.tube("gun", 0.022, [_on(wall, 0.0, from) + into * 0.02, _on(wall, 1.0, from) + into * 0.02], Transform3D.IDENTITY, false)


## A flat piece on a face, with the dark behind it.
func _skin(kit: WornKit, tint: String, corners: PackedVector3Array, out: Vector3, dark: String, deep := 0.028) -> void:
	var shape := PackedVector3Array()
	for corner in corners:
		if shape.is_empty() or not (corner.distance_to(shape[-1]) < 0.015 or corner.distance_to(shape[0]) < 0.015):
			shape.append(corner)
	if shape.size() < 3:
		return
	var behind := PackedVector3Array()
	for corner in shape:
		behind.append(corner - out * 0.014)
	piece(kit, dark, behind, out, 0.008, 0.0)
	piece(kit, tint, shape, out, deep)


## The dark behind a wall's plates, but not over its glass, which the frame's edge covers.
func _backing_round(kit: WornKit, on: ShipKit.Wall, hole: Rect2) -> void:
	for part: Rect2 in [Rect2(0, 0, on.length, hole.position.y), Rect2(0, hole.end.y, on.length, on.height - hole.end.y),
			Rect2(0, hole.position.y, hole.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, on.length - hole.end.x, hole.size.y)]:
		if part.size.x > 0.02 and part.size.y > 0.02:
			backing(kit, V2Panels.flat_part(on, part))


## Big sheets round a window, flat where the rail passes, and its thick frame.
func _window_wall(kit: WornKit, on: ShipKit.Wall, window: Dictionary) -> void:
	var middle: float = (on.frame.affine_inverse() * Vector3(window.x, _low, window.z)).x
	var size := Vector2(window.width, window.top - window.sill)
	var hole := Rect2(Vector2(middle - size.x / 2.0, window.sill), size).grow(RIM - 0.02)
	var kick := V2Panels.KICK
	_backing_round(kit, on, hole.grow(0.02 - RIM))
	V2Panels.sheet(kit, on, Rect2(CORNER, 0, on.length - 2.0 * CORNER, kick), PAINT.kick, 0.045)
	V2Panels.sheets(kit, on, Rect2(CORNER, kick, on.length - 2.0 * CORNER, hole.position.y - kick), PAINT.lower)
	var top := minf(hole.end.y, on.height)
	for part: Array in [[CORNER, hole.position.x - CORNER], [hole.end.x, on.length - CORNER - hole.end.x]]:
		if part[1] < 0.05:
			continue
		flat_plates(kit, V2Panels.flat_part(on, Rect2(part[0], hole.position.y, part[1], V2Panels.HAND.y - hole.position.y)), ["ash"], 1.2, false)
		V2Panels.sheets(kit, on, Rect2(part[0], V2Panels.HAND.y, part[1], top - V2Panels.HAND.y), PAINT.main)
	if on.height - top > 0.05:
		V2Panels.sheets(kit, on, Rect2(CORNER, top, on.length - 2.0 * CORNER, on.height - top), PAINT.header)
	_window_frame(kit, on, middle, window)


## An eight-sided frame as thick as the wall, with the struts that cross a pane in its reveal.
func _window_frame(kit: WornKit, on: ShipKit.Wall, middle: float, window: Dictionary) -> void:
	var size := Vector2(window.width, window.top - window.sill)
	var ring := size + Vector2.ONE * 2.0 * RIM
	var center := on.at(middle, (window.sill + window.top) / 2.0)
	var place := center * ShipKit.at(0, 0, (RIM_FRONT - RIM_BACK) / 2.0)
	kit.prism("gun", WornKit.octagon(ring, 0.17), RIM_FRONT + RIM_BACK, place, WornKit.octagon(size - Vector2.ONE * 0.04, 0.26))
	# A lip nearer the glass, and bolts round the face.
	kit.prism("alloy", WornKit.octagon(size - Vector2.ONE * 0.03, 0.255), 0.03, center * ShipKit.at(0, 0, -0.075), WornKit.octagon(size - Vector2.ONE * 0.13, 0.22))
	for i in roundi(size.x / 0.3) + 1:
		var x := lerpf(-size.x / 2.0 + 0.24, size.x / 2.0 - 0.24, float(i) / roundi(size.x / 0.3))
		for way: float in [-1.0, 1.0]:
			kit.bolt(center * ShipKit.at(x, way * (ring.y / 2.0 - 0.052), RIM_FRONT), 0.015, 0.008)
	# The struts: each from over the glass to under it, leaning out to the sides.
	var half := size.y / 2.0
	var struts: Array = [[-0.85, -1.3], [0.85, 1.3]] if size.x > 3.0 else [[0.1 * signf(-middle + on.length / 2.0), 0.3 * signf(-middle + on.length / 2.0)]]
	for strut: Array in struts:
		_flat_bar(kit, center * Vector3(strut[0], half, -0.055), center * Vector3(strut[1], -half, -0.055), on.frame.basis.z, Vector2(0.075, 0.05))
		for end: float in [1.0, -1.0]:
			var at: float = strut[0] if end > 0.0 else strut[1]
			kit.prism("gun", WornKit.octagon(Vector2(0.18, 0.13), 0.04), 0.06, center * ShipKit.at(at, end * (half - 0.03), -0.052))
	if size.x > 3.0:
		var y := half - 0.27
		_flat_bar(kit, center * Vector3(-size.x / 2.0, y, -0.066), center * Vector3(size.x / 2.0, y, -0.066), on.frame.basis.z, Vector2(0.035, 0.025))


## A flat bar from one point to another, its face `wide.x` across and toward `out`.
static func _flat_bar(kit: WornKit, from: Vector3, to: Vector3, out: Vector3, wide: Vector2, tint := "gun") -> void:
	var y := from.direction_to(to)
	var place := Transform3D(Basis(y.cross(out).normalized(), y, out).orthonormalized(), (from + to) / 2.0)
	kit.block(tint, Vector3(wide.x, from.distance_to(to), wide.y), place)


## The code book's wall: plates behind the rail, and dark where the hook hangs.
func _hook_wall(kit: WornKit, on: ShipKit.Wall) -> void:
	var at: float = (on.frame.affine_inverse() * Vector3(HOOK_AT.x, _low, HOOK_AT.y)).x
	var hole := Rect2(HOOK_CLEAR.position + Vector2(at, 0), HOOK_CLEAR.size)
	var right := on.length - CORNER
	V2Panels.sheet(kit, on, Rect2(CORNER, 0, right - CORNER, V2Panels.KICK), PAINT.kick, 0.045)
	V2Panels.sheets(kit, on, Rect2(CORNER, V2Panels.KICK, right - CORNER, V2Panels.HAND.x - V2Panels.KICK), PAINT.lower)
	flat_plates(kit, V2Panels.flat_part(on, Rect2(CORNER, V2Panels.HAND.x, right - CORNER, V2Panels.HAND.y - V2Panels.HAND.x)), ["ash"], 1.2, false)
	V2Panels.sheets(kit, on, Rect2(CORNER, V2Panels.HAND.y, right - CORNER, hole.position.y - V2Panels.HAND.y), "umber")
	V2Panels.sheets(kit, on, Rect2(CORNER, hole.position.y, hole.position.x - CORNER, hole.size.y), "umber")
	V2Panels.sheets(kit, on, Rect2(hole.end.x, hole.position.y, right - hole.end.x, hole.size.y), "umber")
	V2Panels.sheets(kit, on, Rect2(CORNER, hole.end.y, right - CORNER, on.height - hole.end.y), PAINT.header)
	kit.name_plate("Headings", on.at(at, hole.end.y + 0.17, V2Panels.DEPTH), 0.5)


func _fore_wall(kit: WornKit) -> void:
	for wall in wall_count():
		if not _is_end(wall) or _into(wall).z < 0.0:
			continue
		var on := _upright(wall)
		var window: Dictionary = windows.filter(func(one: Dictionary) -> bool: return _is_on(wall, Vector2(one.x, one.z)))[0]
		var middle: float = (on.frame.affine_inverse() * Vector3(window.x, _low, window.z)).x
		var hole := Rect2(Vector2(middle - window.width / 2.0, window.sill), Vector2(window.width, window.top - window.sill)).grow(RIM - 0.02)
		_backing_round(kit, on, hole.grow(0.02 - RIM))
		V2Panels.sheet(kit, on, Rect2(CORNER, 0, on.length - 2.0 * CORNER, V2Panels.KICK), PAINT.kick, 0.045)
		# Cables and pipes run under the glass, behind the desk.
		var under := Rect2(CORNER, V2Panels.KICK, on.length - 2.0 * CORNER, hole.position.y - V2Panels.KICK)
		V2Panels._cables(kit, on, under, PAINT)
		for part: Array in [[CORNER, hole.position.x - CORNER], [hole.end.x, on.length - CORNER - hole.end.x]]:
			V2Panels.sheets(kit, on, Rect2(part[0], hole.position.y, part[1], hole.size.y), PAINT.header)
		V2Panels.sheets(kit, on, Rect2(CORNER, hole.end.y, on.length - 2.0 * CORNER, on.height - hole.end.y), PAINT.header)
		_window_frame(kit, on, middle, window)


## Aft: the door to the mess, big panels beside it, and over them what the leaning walls leave.
func _aft_wall(kit: WornKit) -> void:
	for wall in wall_count():
		if not _is_end(wall) or _into(wall).z > 0.0:
			continue
		var z := _at(wall, _low).z
		var half := absf(_at(wall, _low).x)
		var number := 0
		for side: float in [-1.0, 1.0]:  # Dark in the corners, behind the thin part of the posts.
			backing(kit, flat_wall("aft", z, minf(side * (half - AFT_CORNER), side * (half + 0.1)), maxf(side * (half - AFT_CORNER), side * (half + 0.1)), _low, _low + PANELS))
		for free in between(-half + AFT_CORNER, half - AFT_CORNER, door_spans("aft")):
			var on := flat_wall("aft", z, free.x, free.y, _low, _low + PANELS)
			V2Panels.railed(kit, on, ["moulded", "steel"][number % 2], PAINT)
			number += 1
		# Over the panels, in three bays.
		var top := V2Layout.top_y(room)
		var high := absf(_at(wall, top).x)
		var from := _low + PANELS
		var cuts: Array[float] = [-1.0, -0.35, 0.35, 1.0]
		for i in 3:
			var out := Vector3(0, 0, -1)
			var a := Vector3(cuts[i] * half, from, z)
			var b := Vector3(cuts[i + 1] * half, from, z)
			var bend_a := Vector3(cuts[i] * half, _bend, z)
			var bend_b := Vector3(cuts[i + 1] * half, _bend, z)
			_skin(kit, ["umber", "ash", "umber"][i], [a, b, bend_b, bend_a], out, "soot")
			_skin(kit, ["putty", "gun", "putty"][i], [bend_a, bend_b, Vector3(cuts[i + 1] * high, top, z), Vector3(cuts[i] * high, top, z)], out, "soot")
		# The door's name, over the frame, which reaches up to the panels' top.
		_sign(kit, V2Layout.title("mess"), ShipKit.at(0, from + 0.27, z - 0.03, Vector3(0, PI, 0)), 1.8, WornKit.SIGN_HIGH, 0.024)
		for side: float in [-1.0, 1.0]:
			kit.bulkhead_lamp(ShipKit.at(side * 3.3, _low + 2.18, z + 0.002, Vector3(0, PI, 0)), "amber", true, 0.05)
		kit.tube("gun", 0.032, [Vector3(-half, from, z - 0.03), Vector3(half, from, z - 0.03)], Transform3D.IDENTITY, false)


## A heavy post up every corner, the creases under the ceiling, and the ribs of the nose.
func _corners(kit: WornKit) -> void:
	for wall in wall_count():
		var high := _high(wall, 0.0)
		# Thin where the rails pass it.
		var under := _low + V2Panels.HAND.x
		var over := _low + V2Panels.HAND.y
		kit.tube("gun", 0.058, [_at(wall, _low), _at(wall, under)], Transform3D.IDENTITY, false)
		kit.tube("gun", 0.018, [_at(wall, under - 0.01), _at(wall, over + 0.01)], Transform3D.IDENTITY, false)
		var points := PackedVector3Array([_at(wall, over), _at(wall, minf(high, _bend))])
		if high > _bend + 0.02:
			points.append(_at(wall, high))
		kit.tube("gun", 0.058, points, Transform3D.IDENTITY, false)
		var foot := _at(wall, _low)
		kit.turned("gun", [Vector2(0.085, 0), Vector2(0.085, 0.09), Vector2(0.06, 0.12)], ShipKit.at(foot.x, _low, foot.z, Vector3(-PI / 2.0, 0, 0)), 0.55, 0.0, 8)
		var crease := PackedVector3Array()
		for t in _samples(wall):
			crease.append(_on(wall, t, _high(wall, t)))
		kit.tube("gun", 0.072, crease, Transform3D.IDENTITY, false)
	var down := _down()
	var face_z := _at(0, _low).z
	for wall in wall_count():
		face_z = minf(face_z, _at(wall, _low).z)
	for side: float in [-1.0, 1.0]:
		var corner := Vector3.ZERO
		for wall in wall_count():
			var at := _at(wall, _top(face_z))
			if absf(_at(wall, _low).z - face_z) < 0.01 and signf(at.x) == side:
				corner = at
		var ridge := Vector3(side * NOSE_AT_RIDGE, V2Layout.top_y(room), _ridge)
		_flat_bar(kit, corner + down * 0.05, ridge + down * 0.05, down, Vector2(0.17, 0.08))
		var long := corner.distance_to(ridge)
		for i in 7:
			kit.bolt(Transform3D(Basis(Vector3.RIGHT, Vector3.RIGHT.cross(-down), down).orthonormalized(), corner.lerp(ridge, (i + 0.5) / 7.0) + down * 0.09), 0.018 if long > 0.0 else 0.0)
	for rib: Array in [[_ridge, 0.24, 0.1], [CROSS_RIB, 0.13, 0.065]]:
		var y := _top(rib[0])
		var half := _half_width(rib[0], y)
		kit.block("gun", Vector3(2.0 * half, rib[2], rib[1]), ShipKit.at(0, y - rib[2] / 2.0, rib[0]))


## How far the starboard face is from the middle, at a place along the ship and a height.
func _half_width(z: float, y: float) -> float:
	var points: Array[Vector2] = []  # (z, x)
	for wall in wall_count():
		var at := _at(wall, y)
		if at.x > 0.0:
			points.append(Vector2(at.z, at.x))
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for i in points.size() - 1:
		if z <= points[i + 1].x:
			return lerpf(points[i].y, points[i + 1].y, clampf(inverse_lerp(points[i].x, points[i + 1].x, z), 0.0, 1.0))
	return points[-1].y


# --- Ceiling and floor -----------------------------------------------------------------------------

func _ceiling(kit: WornKit) -> void:
	var top := V2Layout.top_y(room)
	var aft := _ridge
	for wall in wall_count():
		aft = maxf(aft, _at(wall, _low).z)
	# The flat part: sheets and lamp trays in the middle, and pieces cut to the walls.
	const MIDDLE_HALF := 3.3
	V2Panels.ceiling(kit, Rect2(-MIDDLE_HALF, _ridge, 2.0 * MIDDLE_HALF, aft - _ridge), top, LAMPS, ["ash", "putty", "umber"], Vector2(1.65, 1.75))
	for way: float in [-1.0, 1.0]:
		var rows: Array[float] = [_ridge, -17.9, aft]
		for i in rows.size() - 1:
			var z0 := rows[i]
			var z1 := rows[i + 1]
			_skin(kit, CEILING_TINTS[i + 1], [Vector3(way * MIDDLE_HALF, top, z0), Vector3(way * _half_width(z0, top), top, z0),
				Vector3(way * _half_width(z1, top), top, z1), Vector3(way * MIDDLE_HALF, top, z1)], Vector3.DOWN, "soot")
	for at in LAMPS:
		lamp_tray(kit, Vector3(at.x, top, at.y), true)
	# The sloped part, in three columns.
	var fore := aft
	for wall in wall_count():
		fore = minf(fore, _at(wall, _low).z)
	var down := _down()
	var rows: Array[float] = [fore, -22.1, CROSS_RIB, -20.0, _ridge]
	for i in rows.size() - 1:
		var z0 := rows[i]
		var z1 := rows[i + 1]
		var y0 := _top(z0)
		var y1 := _top(z1)
		var w0 := _half_width(z0, y0)
		var w1 := _half_width(z1, y1)
		for column: Array in [[-1.0, -0.42], [-0.42, 0.0], [0.0, 0.42], [0.42, 1.0]]:
			var tint: String = CEILING_TINTS[(i * 3 + int((column[0] + 1.0) * 4.0)) % CEILING_TINTS.size()]
			_skin(kit, tint, [Vector3(column[0] * w0, y0, z0), Vector3(column[1] * w0, y0, z0),
				Vector3(column[1] * w1, y1, z1), Vector3(column[0] * w1, y1, z1)], down, "soot")


func _deck(kit: WornKit) -> void:
	const MIDDLE_HALF := 2.4
	var outline := PackedVector2Array()
	var box := Rect2()
	for wall in wall_count():
		outline.append(_corner(wall, _low, false))
		box = box.expand(outline[-1]) if wall else Rect2(outline[0], Vector2.ZERO)
	var fore := box.position.y
	var long := box.size.y
	kit.deck(Rect2(-MIDDLE_HALF, fore, 2.0 * MIDDLE_HALF, long), _low, 1.25)
	const ROWS := 5
	for i in ROWS:
		for way: float in [-1.0, 1.0]:
			var strip := Rect2(MIDDLE_HALF if way > 0.0 else -10.0, fore + i * long / ROWS, 10.0 - MIDDLE_HALF, long / ROWS)
			for shape in Geometry2D.intersect_polygons(outline, [strip.position, Vector2(strip.end.x, strip.position.y), strip.end, Vector2(strip.position.x, strip.end.y)]):
				for part: Array in [["soot", -0.05, 0.01, 0.0], ["deck" if (i + int(way)) % 2 else "deck_dark", -0.03, 0.03, WornKit.GAP]]:
					var corners := PackedVector3Array()
					for at in shape:
						corners.append(Vector3(at.x, _low + part[1], at.y))
					piece(kit, part[0], corners, Vector3.UP, part[2], part[3])
	# A line to mind, where the pilots' part starts.
	kit.hazard(Vector2(4.4, 0.09), ShipKit.at(0, _low + 0.015, -20.05, Vector3(-PI / 2.0, 0, 0)))


# --- Overhead ---------------------------------------------------------------------------------------

## A place on the sloped ceiling: X to starboard, Y up the slope and Z out of it.
func _on_slope(x: float, z: float) -> Transform3D:
	var down := _down()
	return Transform3D(Basis(Vector3.RIGHT, down.cross(Vector3.RIGHT), down), Vector3(x, _top(z), z))


## The pilots' switch panel over the windows, and a long lamp to each side of it.
func _overhead(kit: WornKit) -> void:
	var place := _on_slope(0.0, -21.05)
	var random := RandomNumberGenerator.new()
	random.seed = 41
	kit.prism("gun", WornKit.octagon(Vector2(2.3, 0.86), 0.16), 0.05, place * ShipKit.at(0, 0, 0.045))
	for i in 3:
		var x := (i - 1) * 0.73
		var panel := place * ShipKit.at(x, 0, 0.07)
		kit.plate("alloy", Vector2(0.68, 0.72), panel, 0.012)
		kit.bolts(panel * ShipKit.at(0, 0, 0.012), Vector2(0.68, 0.72), 0.035, 0.009)
		var face := panel * ShipKit.at(0, 0, 0.012)
		for row in 3:
			for column in 6:
				var at := face * ShipKit.at((column - 2.5) * 0.098, (row - 1) * 0.2, 0)
				if random.randf() < 0.55:  # A toggle.
					kit.plate("gun", Vector2(0.036, 0.055), at, 0.006)
					kit.block("bare", Vector3(0.012, 0.012, 0.03), at * ShipKit.at(0, 0, 0.018, Vector3(0.5 if random.randf() < 0.5 else -0.5, 0, 0)), 0.4, 0.5)
				else:  # A lit button.
					var tint: String = ["amber", "amber", "working", "cool", "failed"][random.randi() % 5]
					kit.lamp(tint, Vector3(0.04, 0.03, 0.012), at * ShipKit.at(0, 0, 0.006), 0.16)
			kit.plate("paper", Vector2(0.5, 0.022), face * ShipKit.at(0, (row - 1) * 0.2 - 0.075, 0), 0.0035)
	for side: float in [-1.0, 1.0]:
		var lamp := _on_slope(side * 2.35, -20.75) * ShipKit.at(0, 0, -0.018, Vector3(0, 0, PI / 2.0 - side * 0.12))
		kit.plate("gun", Vector2(1.35, 0.2), lamp * ShipKit.at(0, 0, -0.008), 0.012)
		kit.tube_lamp(lamp, 1.15, "amber", true)


## Bundles of cable that run up the nose, from a junction box on one rib to one on the next.
func _looms(kit: WornKit) -> void:
	var down := _down()
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * 2.52, _top(-23.25), -23.25) + down * 0.048
		var b := Vector3(side * 3.45, _top(CROSS_RIB), CROSS_RIB) + down * 0.05
		var over := Vector3(side * 3.5, V2Layout.top_y(room) - 0.06, _ridge)
		kit.loom(a, b, 6, 0.03, 0.012)
		kit.loom(b, over, 5, 0.025, 0.008)
		for place: Transform3D in [_on_slope(a.x, -23.25), _on_slope(b.x, CROSS_RIB), ShipKit.at(over.x, V2Layout.top_y(room), _ridge, Vector3(PI / 2.0, 0, 0))]:
			kit.block("gun", Vector3(0.24, 0.2, 0.108), place * ShipKit.at(0, 0, 0.054))
			kit.plate("alloy", Vector2(0.16, 0.12), place * ShipKit.at(0, 0, 0.108), 0.006)
			kit.bolts(place * ShipKit.at(0, 0, 0.114), Vector2(0.16, 0.12), 0.02, 0.008)


# --- Furniture --------------------------------------------------------------------------------------

## A worn pilot's seat inside the two blocks that stand for it. Nobody can sit yet.
func _seat(kit: WornKit, name: String) -> void:
	var seat: GrayBlock = get_node(name)
	var back: GrayBlock = get_node(name.replace("Seat", "SeatBack"))
	seat.drawn = false
	back.drawn = false
	var port := seat.position.x < 0.0
	var soft := "vinyl" if port else "wool_blue"
	var pipe := "rug_dark" if port else "pad_dark"
	var mid := ShipKit.at(seat.position.x, seat.position.y, seat.position.z)
	var foot := seat.position - Vector3.UP * seat.size.y / 2.0
	var up := ShipKit.at(foot.x, foot.y, foot.z, Vector3(-PI / 2.0, 0, 0))
	kit.turned("gun", [Vector2(0.26, 0), Vector2(0.26, 0.03), Vector2(0.1, 0.07), Vector2(0.075, 0.09), Vector2(0.075, 0.18), Vector2(0.11, 0.2), Vector2(0.11, 0.23), Vector2(0, 0.23)], up, 0.45, 0.4, 16)
	for i in 4:
		kit.bolt(up * ShipKit.at(cos(i * PI / 2.0 + 0.8) * 0.19, sin(i * PI / 2.0 + 0.8) * 0.19, 0.045), 0.018)
	# The pan, and the fat cushion on it that somebody has sat hollow.
	SoftParts.rounded_box(kit, "umber", Vector3(0.48, 0.07, 0.5), 0.03, mid * ShipKit.at(0, 0.0, -0.02), 0.55, 0.0, 2)
	SoftParts.cushion(kit, soft, Vector3(0.43, 0.15, 0.5), mid * ShipKit.at(0, 0.1, -0.035), true, 0.03, 0, pipe, 0.4)
	for side: float in [-1.0, 1.0]:  # Padded armrests, each on a stalk.
		kit.block("gun", Vector3(0.035, 0.17, 0.09), mid * ShipKit.at(side * 0.262, 0.07, 0.05))
		SoftParts.rounded_box(kit, soft, Vector3(0.09, 0.09, 0.44), 0.04, mid * ShipKit.at(side * 0.263, 0.214, -0.01), 0.62, 0.0, 2, Vector3(0.006, 0.008, 0.006))
	# The back: fat tufted cushions before and behind a thin core, rolls at its sides and a headrest.
	var rest := ShipKit.at(back.position.x, back.position.y, back.position.z)
	SoftParts.rounded_box(kit, "umber", Vector3(0.3, 0.6, 0.05), 0.022, rest * ShipKit.at(0, -0.19, 0.005), 0.5, 0.0, 3)
	SoftParts.cushion(kit, soft, Vector3(0.37, 0.52, 0.09), rest * ShipKit.at(0, -0.13, -0.024, Vector3(0, PI, 0)), false, 0.0, 2, pipe, 0.25)
	for side: float in [-1.0, 1.0]:
		SoftParts.rounded_box(kit, soft, Vector3(0.11, 0.5, 0.132), 0.052, rest * ShipKit.at(side * 0.225, -0.11, -0.003), 0.62, 0.0, 3, Vector3(0.012, 0.012, 0.01))
	var behind := rest * ShipKit.at(0, -0.12, 0.022)
	SoftParts.cushion(kit, soft, Vector3(0.36, 0.44, 0.075), behind, false, 0.0, 2, pipe)
	for side: float in [-1.0, 1.0]:
		kit.tube("bare", 0.012, [Vector3(side * 0.07, 0.11, 0.012), Vector3(side * 0.07, 0.21, 0.012)], rest, false, 0.4, 0.5, 8)
	SoftParts.rounded_box(kit, soft, Vector3(0.36, 0.2, 0.135), 0.065, rest * ShipKit.at(0, 0.248, 0), 0.62, 0.0, 3, Vector3(0.012, 0.016, 0.014))
	kit.tube(pipe, 0.006, SoftParts._rounded_rect_loop(0.31, 0.15, 0.05, 0.064, "z"), rest * ShipKit.at(0, 0.248, 0), false, 0.7, 0.0, 4)
	# Worn through and patched, and taped up.
	var patch := "umber" if port else "sand"
	SoftParts.rounded_box(kit, patch, Vector3(0.11, 0.085, 0.012), 0.005, rest * ShipKit.at(0.07 if port else -0.08, 0.25, -0.063, Vector3(0, 0, 0.14)), 0.9, 0.0, 2)
	SoftParts.rounded_box(kit, patch, Vector3(0.13, 0.014, 0.11), 0.005, mid * ShipKit.at(-0.09 if port else 0.1, 0.166, -0.17, Vector3(0, 0.3, 0)), 0.9, 0.0, 2)
	if port:
		for turn: float in [0.55, -0.6]:
			kit.plate("ash", Vector2(0.3, 0.045), behind * ShipKit.at(0.01, -0.06, 0.034 + 0.003 * signf(turn), Vector3(0, 0, turn)), 0.003)
	else:
		kit.sticker(Vector2(0.2, 0.065), behind * ShipKit.at(0, -0.07, 0.039, Vector3(0, 0, -0.04)), "paper", "PILOT")


## A star projector that hasn't lit for years, eight-sided, inside the round block.
func _projector(kit: WornKit) -> void:
	var block: GrayBlock = get_node("StarMap")
	block.drawn = false
	var foot := block.position - Vector3.UP * block.size.y / 2.0
	var up := ShipKit.at(foot.x, foot.y, foot.z, Vector3(-PI / 2.0, 0, 0))
	var ring := func(wide: float) -> PackedVector2Array: return WornKit.octagon(Vector2(wide, wide), wide * 0.29)
	kit.prism("gun", ring.call(1.26), 0.08, up * ShipKit.at(0, 0, 0.04))
	kit.prism("umber", ring.call(1.06), 0.6, up * ShipKit.at(0, 0, 0.38))
	kit.prism("gun", ring.call(1.16), 0.06, up * ShipKit.at(0, 0, 0.71))
	kit.prism("alloy", ring.call(1.26), 0.075, up * ShipKit.at(0, 0, 0.7775))
	for i in 8:
		var turn := i * TAU / 8.0
		var face := ShipKit.at(foot.x, foot.y + 0.38, foot.z, Vector3(0, turn, 0)) * ShipKit.at(0, 0, 0.531)
		match i % 4:
			0:
				kit.vent("ash", Vector2(0.34, 0.34), face)
			1:
				kit.dials("ash", Vector2(0.34, 0.4), face)
			2:
				kit.hatch("ash", "putty", Vector2(0.34, 0.44), face)
			_:
				kit.plate("ash", Vector2(0.34, 0.44), face, 0.015)
				kit.bolts(face * ShipKit.at(0, 0, 0.015), Vector2(0.34, 0.44), 0.03, 0.01)
				kit.sticker(Vector2(0.24, 0.085), face * ShipKit.at(0, 0.04, 0.016, Vector3(0, 0, 0.06)), "paper", "NO BULB")
	var deck := up * ShipKit.at(0, 0, 0.815)
	kit.turned("iron", [Vector2(0.34, 0), Vector2(0.32, 0.035), Vector2(0.24, 0.045), Vector2(0.23, 0.02), Vector2(0, 0.02)], deck, 0.42, 0.45, 32)
	kit.turned("rubber", [Vector2(0.22, 0.02), Vector2(0.18, 0.055), Vector2(0.11, 0.072), Vector2(0, 0.08)], deck, 0.15, 0.2, 32, true)
	for i in 8:
		kit.bolt(deck * ShipKit.at(cos(i * TAU / 8.0) * 0.45, sin(i * TAU / 8.0) * 0.45, 0), 0.022)
	# A dead cable from it into the deck.
	kit.tube("rubber", 0.018, [Vector3(-0.44, 0.22, 0.3), Vector3(-0.57, 0.15, 0.16), Vector3(-0.6, 0.12, 0.012)], ShipKit.at(foot.x, foot.y, foot.z), true)


## The second desk, to starboard: two screens, rows of lamps, and somebody's mug and notes.
func _side_desk(kit: WornKit) -> void:
	var desk: GrayBlock = get_node("SideDesk")
	var screens: GrayBlock = get_node("SideScreens")
	desk.drawn = false
	screens.drawn = false
	var size := desk.size
	var on := desk.transform * ShipKit.at(0, -size.y / 2.0, 0)
	const SURFACE := 0.93
	# Its body, set back for knees, and the top.
	kit.block("gun", Vector3(size.x - 0.04, 0.1, size.z - 0.14), on * ShipKit.at(0, 0.05, -0.05))
	kit.block("petrol", Vector3(size.x - 0.03, SURFACE - 0.14, size.z - 0.1), on * ShipKit.at(0, 0.1 + (SURFACE - 0.14) / 2.0, -0.04))
	kit.block("alloy", Vector3(size.x, 0.05, size.z), on * ShipKit.at(0, SURFACE - 0.015, 0))
	var front := on * ShipKit.at(0, 0.44, size.z / 2.0 - 0.09)
	kit.hatch("ash", "putty", Vector2(0.55, 0.5), front * ShipKit.at(-0.32, 0, 0))
	kit.vent("ash", Vector2(0.55, 0.5), front * ShipKit.at(0.32, 0, 0))
	# Keys and lamps, tipped a little toward whoever stands there.
	var keys := on * ShipKit.at(0, SURFACE + 0.022, 0.1, Vector3(-PI / 2.0 + 0.14, 0, 0))
	kit.plate("gun", Vector2(0.82, 0.3), keys, 0.015)
	var random := RandomNumberGenerator.new()
	random.seed = 57
	for row in 3:
		for column in 11:
			var at := keys * ShipKit.at((column - 5) * 0.069, (row - 1) * 0.085, 0.015)
			if random.randf() < 0.3:
				kit.lamp(["amber", "working", "failed", "cool"][random.randi() % 4], Vector3(0.036, 0.04, 0.014), at * ShipKit.at(0, 0, 0.007), 0.2)
			else:
				kit.block("cream" if random.randf() < 0.7 else "vinyl", Vector3(0.04, 0.045, 0.018), at * ShipKit.at(0, 0, 0.009), 0.5)
	# The two monitors, side by side, leaning back a touch.
	var stand := screens.transform * ShipKit.at(0, -screens.size.y / 2.0, 0)
	for i in 2:
		var case := stand * ShipKit.at((i - 0.5) * 0.65, 0.27, -0.014, Vector3(-0.08, (0.5 - i) * 0.08, 0))
		kit.block("gun", Vector3(0.16, 0.16, 0.14), stand * ShipKit.at((i - 0.5) * 0.66, -0.035, -0.02))
		_monitor(kit, case, Vector2(0.46, 0.33))
		var glass := case * ShipKit.at(0, 0, 0.079)
		if i == 0:
			V2Fittings._bars(kit, glass, "screen")
		else:
			kit.lamp("working", Vector3(0.44, 0.31, 0.002), glass, 0.015)
			for line in 3:
				var points := PackedVector3Array()
				for k in 33:
					points.append(Vector3(-0.19 + k * 0.38 / 32.0, 0.085 - line * 0.085 + sin(k * (0.55 + line * 0.3)) * (0.03 - line * 0.006), 0.004))
				kit._add(WornKit.LAMP, WornKit._tube(points, 0.0045, true, 4), glass, "working", 0.0, 0.0, 0.22)
	# A mug, a tin and notes on what's left of the top.
	var up := Vector3(-PI / 2.0, 0, 0)
	var mug := on * ShipKit.at(0.56, SURFACE + 0.01, 0.12, up)
	kit.turned("sand", [Vector2(0.034, 0), Vector2(0.038, 0.09), Vector2(0.032, 0.09), Vector2(0.03, 0.02), Vector2(0, 0.02)], mug, 0.5, 0.0, 14)
	kit.tube("sand", 0.007, [Vector3(0.034, 0, 0.025), Vector3(0.064, 0, 0.035), Vector3(0.064, 0, 0.066), Vector3(0.034, 0, 0.075)], mug, true, 0.5, 0.0, 6)
	kit.turned("oxide", [Vector2(0.045, 0), Vector2(0.045, 0.06), Vector2(0.04, 0.066), Vector2(0, 0.066)], on * ShipKit.at(-0.56, SURFACE + 0.01, 0.05, up), 0.45, 0.3, 16)
	kit.sticker(Vector2(0.13, 0.1), on * ShipKit.at(-0.55, SURFACE + 0.012, 0.21, Vector3(-PI / 2.0, 0.3, 0)), "paper", "BURN LOG")
	kit.sticker(Vector2(0.11, 0.09), stand * ShipKit.at(0.53, 0.09, 0.0965, Vector3(-0.08, 0, -0.08)), "letters", "DON'T")


## A chunky old monitor, its glass at 0.078 before its middle and `screen` big.
static func _monitor(kit: WornKit, case: Transform3D, screen: Vector2) -> void:
	var outer := screen + Vector2(0.11, 0.12)
	kit.prism("cream", WornKit.octagon(outer, 0.045), 0.13, case * ShipKit.at(0, 0, 0.005))
	kit.block("shell", Vector3(outer.x * 0.72, outer.y * 0.72, 0.045), case * ShipKit.at(0, 0, -0.072))
	kit.prism("cream", WornKit.octagon(outer, 0.045), 0.035, case * ShipKit.at(0, 0, 0.0885), WornKit.octagon(screen, 0.03))
	kit.lamp("working", Vector3(0.02, 0.014, 0.004), case * ShipKit.at(outer.x / 2.0 - 0.07, -outer.y / 2.0 + 0.03, 0.1075), 0.15)


func _terminal(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Terminal")
	block.drawn = false
	var at := block.position
	V2Fittings.terminal(kit, ShipKit.at(at.x, _low, at.z + block.size.z / 2.0, Vector3(0, PI, 0)))


## Notes, a clipboard chart and a few plates on the walls.
func _on_walls(kit: WornKit) -> void:
	for wall in wall_count():
		if _is_end(wall) or _from_bow(wall) != 2 or _into(wall).x > 0.0:
			continue
		# Over the second desk.
		var on := _upright(wall)
		var board := on.at(on.length / 2.0, 1.95, V2Panels.DEPTH + 0.002)
		kit.plate("alloy", Vector2(1.1, 0.62), board, 0.016)
		kit.plate("pad", Vector2(1.02, 0.54), board * ShipKit.at(0, 0, 0.016), 0.006)
		for note: Array in [[-0.34, 0.09, 0.2, 0.26, "FUEL\nAT DEPOT"], [-0.08, -0.08, 0.22, 0.14, "WHO TOOK\nMY MUG"], [0.2, 0.1, 0.26, 0.2, ""], [0.38, -0.13, 0.14, 0.16, "PAY DAY"]]:
			var place := board * ShipKit.at(note[0], note[1], 0.025, Vector3(0, 0, note[0] * 0.18 - 0.02))
			kit.sticker(Vector2(note[2], note[3]), place, "paper" if note[4] else "letters", note[4])
			kit.turned("warning", [Vector2(0.011, 0), Vector2(0.009, 0.009), Vector2(0, 0.009)], place * ShipKit.at(0, note[3] * 0.4, 0.002), 0.5, 0.0, 8)


## Somebody's lucky charm on a cord from the ridge.
func _charm() -> void:
	var kit := WornKit.new(63)
	var from := Vector3(0.62, _top(-20.25) - 0.02, -20.25)
	var at := from + Vector3(0, -0.25, 0)
	kit.tube("rubber", 0.0045, [from, at], Transform3D.IDENTITY, false, 0.6, 0.0, 5)
	var place := ShipKit.at(at.x, at.y - 0.075, at.z, Vector3(0, 0.35, 0.05))
	SoftParts.throw_pillow(kit, "vinyl", "rug_dark", Vector3(0.11, 0.15, 0.045), place)
	kit.turned("brass", [Vector2(0.026, 0), Vector2(0.026, 0.006), Vector2(0, 0.006)], place * ShipKit.at(0, 0, 0.022), 0.4, 0.5, 14)
	kit._ball("cream", 0.018, at)
	var mesh := kit.build("Strings")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
