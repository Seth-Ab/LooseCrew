extends WornRoom
## The bridge (#221): an eight-sided room behind a heavy frame, and fore of that the pilots' pit
## under a big glass nose of flat panes. A switch panel hangs over two padded seats, a projector
## to port has the star chart over it, a second desk of screens stands to starboard, and aft are
## the maintenance terminal and the door. Compare it with v2_cockpit.jpg in
## docs/design/jerry-rig-v2/img/ (tools/ship_shots.sh --world=jerry_rig_v2 --views=bridge,bridge-desk,bridge-pilot,bridge-aft).
##
## The nose's measurements are in the layout, and V2Room builds what's solid of it. The pilot's
## desk, the star chart, the flight lever and the contract terminal are the ship's own
## (v2_bridge_console.tscn, v2_contract_terminal.tscn), not this room's.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")
## The side wall with a long lamp where it leans in, counted from the bow.
const LAMP_WALL := 1
const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"}
const CEILING_TINTS: Array[String] = ["ash", "umber", "putty", "umber", "gun"]
## Where the walls start to be cut up into pieces over the panels.
const PANELS := 2.0
## The wall with the door goes on higher, over the frame.
const AFT_PANELS := 2.4
## What's left clear at both ends of a wall, for the post in the corner.
const CORNER := 0.035
## Aft it's more, or its kick plate runs into the side walls'.
const AFT_CORNER := 0.06
const LAMPS: Array[Vector2] = [Vector2(-1.9, -18.4), Vector2(1.9, -18.4)]
## Where the code book hangs (CodeBookHook), along its wall from the middle of it, and how high.
const HOOK_AT := Vector2(-5.012, -19.241)
const HOOK_CLEAR := Rect2(-0.19, 1.28, 0.38, 0.46)

var _low := 0.0
var _pit := 0.0
var _fore := 0.0  # Where the pit and the glass start.
var _bend := 0.0


## The nose has no slopes, but panes and panels that lean: how far a place in it is from the nearest.
func off_slopes(at: Vector3) -> float:
	var out := super(at)
	if at.z < V2Layout.data.nose.z:
		for pane: Array in nose_panes():
			out = minf(out, maxf(0.0, (at - pane[0][0]).dot(pane[1])))
	return out


func _dress() -> void:
	_low = V2Layout.floor_y(room)
	_pit = V2Layout.data.nose.pit
	_fore = V2Layout.data.nose.z
	_bend = V2Layout.leans_from(room)
	var walls := _kit_of(221)
	_side_walls(walls)
	_aft_wall(walls)
	_corners(walls)
	_ceiling(walls)
	_deck(walls)
	_dress_doorways(walls, AFT_PANELS)
	_add(walls, "Dressing")
	var nose := _kit_of(223)
	_canopy(nose)
	_portal(nose)
	_under_glass(nose)
	_pit_deck(nose)
	_add(nose, "Nose")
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


## Out of the glass over the pilots.
func _down() -> Vector3:
	var a := nose_at(0, 2, 1)
	var b := nose_at(1, 2, 1)
	return Vector3(0, b.z - a.z, a.y - b.y).normalized()


## Where a wall's face starts at a height.
func _at(wall: int, y: float) -> Vector3:
	var at := _corner(wall, y, false)
	return Vector3(at.x, y, at.y)


func _into(wall: int) -> Vector3:
	return Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)


## A place on a wall's face, `t` of the way along it.
func _on(wall: int, t: float, y: float) -> Vector3:
	return _at(wall, y).lerp(_at(wall + 1, y), t)


## A side wall aft of the nose.
func _is_side(wall: int) -> bool:
	return not _is_end(wall) and not _is_nose(wall)


func _is_end(wall: int) -> bool:
	return absf(_into(wall).x) < 0.01


## The upright part of a wall.
func _upright(wall: int) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	var into := _into(wall)
	var x := Vector3.UP.cross(into)
	var a := _at(wall, _low)
	var b := _at(wall + 1, _low)
	out.frame = Transform3D(Basis(x, Vector3.UP, into), a if a.dot(x) < b.dot(x) else b)
	out.length = a.distance_to(b)
	out.height = PANELS
	return out


## Which of the three on its side a wall is, from the bow.
func _from_bow(wall: int) -> int:
	var number := 0
	for other in wall_count():
		if _is_side(other) and signf(_into(other).x) == signf(_into(wall).x) \
				and _on(other, 0.5, _low).z < _on(wall, 0.5, _low).z:
			number += 1
	return number


# --- Walls -----------------------------------------------------------------------------------

func _side_walls(kit: WornKit) -> void:
	for wall in wall_count():
		if not _is_side(wall):
			continue
		var on := _upright(wall)
		var behind := V2Panels.flat_part(on, Rect2(0, 0, on.length, on.height))
		behind.frame = on.frame * ShipKit.at(0, 0, -0.006)
		backing(kit, behind)
		var inner := V2Panels.flat_part(on, Rect2(CORNER, 0, on.length - 2.0 * CORNER, on.height))
		var port := on.frame.origin.x < 0.0
		match _from_bow(wall):
			0:
				V2Panels.railed(kit, inner, "moulded", PAINT)
			1:
				if port:
					_hook_wall(kit, on)
				else:
					V2Panels.railed(kit, inner, "steel", PAINT)
			_:
				V2Panels.railed(kit, inner, "steel", PAINT)
				if port:  # A locked rack of breakers, and what comes out of it.
					V2Fittings.breakers(kit, inner.at(inner.length * 0.5, 1.56, 0.018), Vector2(1.14, 0.7), 6, 17)
					for i in 3:
						var x := inner.length * 0.5 - 0.14 + i * 0.14
						kit.tube(WornKit.WIRES[i + 2], 0.016, [inner.at(x, 1.9, 0.05).origin, inner.at(x + 0.03 * i, on.height - 0.01, 0.05).origin], Transform3D.IDENTITY, false, 0.6, 0.0, 6)
		_above(kit, wall)


## What's over a side wall's panels leans well in: a big sheet with a thick band along its foot,
## or open cables between two.
func _above(kit: WornKit, wall: int) -> void:
	var top := V2Layout.top_y(room)
	var out := (_into(wall) + Vector3.DOWN).normalized()
	var part := func(t0: float, t1: float, low: float, high: float) -> PackedVector3Array:
		return PackedVector3Array([_on(wall, t0, low), _on(wall, t1, low), _on(wall, t1, high), _on(wall, t0, high)])
	var number := _from_bow(wall)
	var tint: String = ["umber", "putty", "umber"][number]
	_skin(kit, "ash", part.call(0.0, 1.0, _bend, _bend + 0.26), out, "soot", 0.045)
	var count := 1 if number == 0 else 2
	for i in count:
		_skin(kit, tint if i == 0 else "alloy", part.call(float(i) / count, float(i + 1) / count, _bend + 0.26, top), out, "soot")
	for i in 2 * count + 1:
		for y: float in [_bend + 0.06, _bend + 0.2, _bend + 0.36, top - 0.12]:
			var t := lerpf(0.07, 0.93, i / (2.0 * count))
			if count == 2 and i == 2:
				t -= 0.045
			kit.bolt(Transform3D(Basis(Quaternion(Vector3.BACK, out)), _on(wall, t, y) + out * (0.045 if y < _bend + 0.26 else 0.028)), 0.014, 0.009)
	kit.tube("gun", 0.034, [_on(wall, 0.0, _bend), _on(wall, 1.0, _bend)], Transform3D.IDENTITY, false)
	if number == LAMP_WALL:
		var place := _slope_lamp(wall)
		kit.tube_lamp(place, 1.2, "amber", true)
		var block := GrayBlock.new()  # Somebody floating there bumps into it.
		block.name = "SlopeLamp"
		block.size = Vector3(1.38, 0.21, 0.17)
		block.transform = place * ShipKit.at(0, 0, 0.06)
		block.drawn = false
		add_child(block, true)


## Where a long lamp hangs on a wall that leans in, near the pilots: X along it, Z off the wall.
func _slope_lamp(wall: int) -> Transform3D:
	var a := _on(wall, 0.0, 6.2)
	var b := _on(wall, 1.0, 6.2)
	var along := a.direction_to(b)
	var face := along.cross(_on(wall, 0.0, 6.6) - a).normalized()
	if face.dot(_into(wall)) < 0.0:
		face = -face
	return Transform3D(Basis(along, face.cross(along), face), a.lerp(b, 0.36 if a.z < b.z else 0.64) + face * 0.024)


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


## Aft: the door to the mess, big panels beside it, and over them what the leaning walls leave.
func _aft_wall(kit: WornKit) -> void:
	for wall in wall_count():
		if not _is_end(wall) or _into(wall).z > 0.0:
			continue
		var z := _at(wall, _low).z
		var half := absf(_at(wall, _low).x)
		var number := 0
		for side: float in [-1.0, 1.0]:  # Dark in the corners, behind the thin part of the posts.
			backing(kit, flat_wall("aft", z, minf(side * (half - AFT_CORNER), side * (half + 0.1)), maxf(side * (half - AFT_CORNER), side * (half + 0.1)), _low, _low + AFT_PANELS))
		for free in between(-half + AFT_CORNER, half - AFT_CORNER, door_spans("aft")):
			var on := flat_wall("aft", z, free.x, free.y, _low, _low + AFT_PANELS)
			V2Panels.railed(kit, on, ["moulded", "steel"][number % 2], PAINT)
			number += 1
		# Over the panels, in three bays, where the side walls lean in.
		var top := V2Layout.top_y(room)
		var high := absf(_at(wall, top).x)
		var from := _low + AFT_PANELS
		var low_half := absf(_at(wall, from).x)
		var cuts: Array[float] = [-1.0, -0.35, 0.35, 1.0]
		for i in 3:
			_skin(kit, ["umber", "ash", "umber"][i], [Vector3(cuts[i] * low_half, from, z), Vector3(cuts[i + 1] * low_half, from, z),
				Vector3(cuts[i + 1] * high, top, z), Vector3(cuts[i] * high, top, z)], Vector3(0, 0, -1), "soot")
		# The door's name, over the frame, which reaches up to the panels' top.
		_sign(kit, V2Layout.title("mess"), ShipKit.at(0, from + 0.27, z - 0.03, Vector3(0, PI, 0)), 1.8, WornKit.SIGN_HIGH, 0.024)
		for side: float in [-1.0, 1.0]:
			kit.bulkhead_lamp(ShipKit.at(side * 3.3, _low + 2.18, z + 0.002, Vector3(0, PI, 0)), "amber", true, 0.05)
		kit.tube("gun", 0.032, [Vector3(-low_half, from, z - 0.03), Vector3(low_half, from, z - 0.03)], Transform3D.IDENTITY, false)


## A heavy post up every corner, bent where the walls lean in, and the creases under the ceiling.
func _corners(kit: WornKit) -> void:
	var top := V2Layout.top_y(room)
	for wall in wall_count():
		if _at(wall, _low).z < _fore + 0.01:
			continue
		# Thin where the rails pass it.
		var under := _low + V2Panels.HAND.x
		var over := _low + V2Panels.HAND.y
		kit.tube("gun", 0.058, [_at(wall, _low), _at(wall, under)], Transform3D.IDENTITY, false)
		kit.tube("gun", 0.018, [_at(wall, under - 0.01), _at(wall, over + 0.01)], Transform3D.IDENTITY, false)
		kit.tube("gun", 0.066, [_at(wall, over), _at(wall, _bend), _at(wall, top)], Transform3D.IDENTITY, false)
		var foot := _at(wall, _low)
		kit.turned("gun", [Vector2(0.085, 0), Vector2(0.085, 0.09), Vector2(0.06, 0.12)], ShipKit.at(foot.x, _low, foot.z, Vector3(-PI / 2.0, 0, 0)), 0.55, 0.0, 8)
	for wall in wall_count():
		if _is_side(wall) or _is_end(wall) and _into(wall).z < 0.0:
			kit.tube("gun", 0.06, [_at(wall, top), _at(wall + 1, top)], Transform3D.IDENTITY, false)


# --- The nose -------------------------------------------------------------------------------------

## The middle of the nose, for which way is in.
const INSIDE := Vector3(0, 4.7, -23.0)


## A flat steel bar along an edge of the glass, its narrow side to the pane, with a bright strip on it.
func _strut(kit: WornKit, a: Vector3, b: Vector3, wide := 0.17, more := 0.0) -> void:
	var y := a.direction_to(b)
	var out := INSIDE - (a + b) / 2.0
	out = (out - y * out.dot(y)).normalized()
	_flat_bar(kit, a, b, out, Vector2(wide, 0.13 + more), "ash")
	_flat_bar(kit, a + out * (0.071 + more / 2.0), b + out * (0.071 + more / 2.0), out, Vector2(wide * 0.45, 0.014), "putty")


## The struts between the panes, and a bolted plate where they meet.
func _canopy(kit: WornKit) -> void:
	for edge: Array in nose_edges():
		_strut(kit, edge[0], edge[1], 0.17, 0.004 * (nose_edges().find(edge) % 4))
	# Two thin ones across the fore pane, which leave its middle clear.
	for side: float in [-1.0, 1.0]:
		var foot := nose_at(2, 0, side) * Vector3(0.52, 1, 1)
		var head := nose_at(2, 2, side) * Vector3(0.62, 1, 1)
		_flat_bar(kit, foot, head, Vector3.BACK, Vector2(0.05, 0.05))
	for side: float in [-1.0, 1.0]:
		for ring: int in [1, 2]:
			for i in 3:
				var at := nose_at(ring, i, side)
				var way := (INSIDE - at).normalized()
				var place := Transform3D(Basis(Quaternion(Vector3.BACK, way)), at + way * 0.05)
				kit.prism("gun", WornKit.octagon(Vector2(0.25, 0.25), 0.075), 0.075, place)
				for k in 4:
					kit.bolt(place * ShipKit.at(cos(k * PI / 2.0 + PI / 4.0) * 0.075, sin(k * PI / 2.0 + PI / 4.0) * 0.075, 0.0375), 0.015, 0.01)


## The heavy eight-sided frame the glass starts from: a band on every side of it, a raised edge
## and a row of bolts.
func _portal(kit: WornKit) -> void:
	var over := portal()
	var line := PackedVector2Array()
	for at in over:
		line.append(Vector2(at.x, at.y))
	var middle := Vector2(INSIDE.x, INSIDE.y)
	# Each a ring of flat pieces with sharp corners: how far in, how deep, along the ship from and to.
	for ring: Array in [["gun", -0.16, 0.173, 0.346], ["alloy", 0.173, 0.18, 0.17]]:
		var outer := beside(line, ring[1], middle)
		var inner := beside(line, ring[2], middle)
		for i in line.size() - 1:
			var corners := PackedVector3Array()
			for at: Vector2 in [outer[i], outer[i + 1], inner[i + 1], inner[i]]:
				corners.append(Vector3(at.x, at.y, over[0].z - ring[3] / 2.0))
			piece(kit, ring[0], corners, Vector3.BACK, ring[3], 0.0)
	for i in over.size() - 1:
		var a := over[i]
		var b := over[i + 1]
		var y := a.direction_to(b)
		var into := Vector3(-y.y, y.x, 0)
		if into.dot(INSIDE - a) < 0.0:
			into = -into
		var long := a.distance_to(b)
		var count := maxi(2, roundi(long / 0.34))
		for side: float in [-1.0, 1.0]:
			for k in count:
				var at := a.lerp(b, (k + 0.5) / count) + into * 0.173 + Vector3(0, 0, side * 0.128)
				kit.bolt(Transform3D(Basis(Quaternion(Vector3.BACK, into)), at), 0.018, 0.011)
			# A plate on the face toward the room, and on the one toward the glass.
			var face := Transform3D(Basis(y.cross(Vector3(0, 0, side)), y, Vector3(0, 0, side)).orthonormalized(), (a + b) / 2.0 + into * 0.03 + Vector3(0, 0, side * 0.172))
			kit.plate("umber", Vector2(0.14, long - 0.24), face, 0.008)


## What stands between the pit's floor and the glass: plates and cables, and a ledge under the panes.
func _under_glass(kit: WornKit) -> void:
	var sill: float = V2Layout.data.nose.sill
	var feet: Array[Vector3] = [nose_at(0, 0, -1), nose_at(1, 0, -1), nose_at(2, 0, -1), nose_at(2, 0, 1), nose_at(1, 0, 1), nose_at(0, 0, 1)]
	for i in feet.size() - 1:
		var on := _face(feet[i], feet[i + 1], _pit, sill)
		if i in [0, 4]:
			on = V2Panels.flat_part(on, Rect2(0.16 if i == 0 else 0.0, 0, on.length - 0.16, on.height))
		backing(kit, on)
		V2Panels.sheet(kit, on, Rect2(0, 0, on.length, V2Panels.KICK), PAINT.kick, 0.045)
		var over := Rect2(0, V2Panels.KICK, on.length, on.height - V2Panels.KICK - 0.02)
		if i == 2:
			V2Panels._cables(kit, on, over, PAINT)
		else:
			V2Panels.sheets(kit, on, over, PAINT.main if i in [1, 3] else PAINT.lower)
		var along := feet[i].direction_to(feet[i + 1]) * 0.09
		_flat_bar(kit, feet[i] + along, feet[i + 1] - along, Vector3.UP, Vector2(0.2, 0.09), "alloy")
		if i > 0:  # A post in each corner.
			kit.tube("gun", 0.055, [Vector3(feet[i].x, _pit, feet[i].z), Vector3(feet[i].x, sill - 0.05, feet[i].z)], Transform3D.IDENTITY, false)
	# The step up to the room: plates, and a line to mind along the edge.
	var edge := nose_at(0, 0, 1).x
	var steps: Dictionary = V2Layout.data.nose.steps
	for part: Vector2 in [Vector2(-edge, steps.x0), Vector2(steps.x1, edge)]:
		var on := flat_wall("aft", _fore, part.x, part.y, _pit, _low - 0.006)
		backing(kit, on)
		V2Panels.sheets(kit, on, Rect2(0, 0, on.length, on.height - 0.13), "umber")
		kit.plate("gun", Vector2(on.length, 0.11), on.at(on.length / 2.0, on.height - 0.057), 0.05)
		for k in 2:
			kit.vent("ash", Vector2(0.62, 0.24), on.at(on.length * (0.3 + 0.4 * k), 0.24, V2Panels.DEPTH))
		kit.hazard(Vector2(part.y - part.x - 0.3, 0.09), ShipKit.at((part.x + part.y) / 2.0, _low + 0.015, _fore + 0.22, Vector3(-PI / 2.0, 0, 0)))


## The flat wall between two places on a floor, as seen from inside the nose.
func _face(a: Vector3, b: Vector3, low: float, high: float) -> ShipKit.Wall:
	var into := (b - a).cross(Vector3.UP).normalized()
	if into.dot(INSIDE - a) < 0.0:
		into = -into
	var x := Vector3.UP.cross(into)
	var out := ShipKit.Wall.new()
	var from := a if a.dot(x) < b.dot(x) else b
	out.frame = Transform3D(Basis(x, Vector3.UP, into), Vector3(from.x, low, from.z))
	out.length = a.distance_to(b)
	out.height = high - low
	return out


## Plates and gratings in the pit, and four steps down to it.
func _pit_deck(kit: WornKit) -> void:
	var outline := PackedVector2Array()
	for at: Vector3 in [nose_at(0, 0, -1), nose_at(0, 0, 1), nose_at(1, 0, 1), nose_at(2, 0, 1), nose_at(2, 0, -1), nose_at(1, 0, -1)]:
		outline.append(Vector2(at.x, at.z))
	var rows: Array[float] = [-21.1, -22.2, -23.4, -24.6, -25.6]
	var columns: Array[float] = [-4.7, -2.3, -0.75, 0.75, 2.3, 4.7]
	for i in rows.size() - 1:
		for k in columns.size() - 1:
			var cell := PackedVector2Array([Vector2(columns[k], rows[i]), Vector2(columns[k + 1], rows[i]), Vector2(columns[k + 1], rows[i + 1]), Vector2(columns[k], rows[i + 1])])
			for shape in Geometry2D.intersect_polygons(outline, cell):
				for part: Array in [["soot", -0.05, 0.01, 0.0], ["deck" if (i + k) % 2 else "deck_dark", -0.03, 0.03, WornKit.GAP]]:
					var corners := PackedVector3Array()
					for at in shape:
						corners.append(Vector3(at.x, _pit + part[1], at.y))
					piece(kit, part[0], corners, Vector3.UP, part[2], part[3])
	var steps: Dictionary = V2Layout.data.nose.steps
	const STEPS := 4
	var rise := (_low - _pit) / STEPS
	var run: float = (_fore - steps.z) / STEPS
	var wide: float = steps.x1 - steps.x0
	kit.block("gun", Vector3(wide, 0.16, 0.03), ShipKit.at(0, _low - 0.09, _fore - 0.004))  # The edge over the first.
	for i in STEPS:
		var top := _pit + rise * (STEPS - i) - rise * 0.5 - 0.008
		var z := _fore - run * i - run / 2.0
		kit.block("gun", Vector3(wide - 0.08, top - _pit, run), ShipKit.at(0, (top + _pit) / 2.0 - 0.01, z))
		kit.block("deck", Vector3(wide, 0.05, run + 0.04), ShipKit.at(0, top - 0.005, z - 0.02))
		kit.hazard(Vector2(wide - 0.06, 0.045), ShipKit.at(0, top - 0.005, z - run / 2.0 - 0.04, Vector3(0, PI, 0)))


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
	var aft := _at_aft()
	# Sheets and lamp trays in the middle, and pieces cut to the walls.
	const MIDDLE_HALF := 2.9
	V2Panels.ceiling(kit, Rect2(-MIDDLE_HALF, _fore, 2.0 * MIDDLE_HALF, aft - _fore), top, LAMPS, ["ash", "putty", "umber"], Vector2(1.45, 1.65))
	var rows: Array[float] = [_fore, -20.0, -17.9, aft]
	for way: float in [-1.0, 1.0]:
		for i in rows.size() - 1:
			var z0 := rows[i]
			var z1 := rows[i + 1]
			_skin(kit, CEILING_TINTS[i + 1], [Vector3(way * MIDDLE_HALF, top, z0), Vector3(way * _half_width(z0, top), top, z0),
				Vector3(way * _half_width(z1, top), top, z1), Vector3(way * MIDDLE_HALF, top, z1)], Vector3.DOWN, "soot")
	for at in LAMPS:
		lamp_tray(kit, Vector3(at.x, top, at.y), true)


## The face of the wall with the door.
func _at_aft() -> float:
	var aft := -INF
	for wall in wall_count():
		aft = maxf(aft, _at(wall, _low).z)
	return aft


func _deck(kit: WornKit) -> void:
	const MIDDLE_HALF := 2.4
	var outline := PackedVector2Array()
	for wall in wall_count():
		if _at(wall, _low).z > _fore - 0.5:
			var at := _corner(wall, _low, false)
			outline.append(Vector2(at.x, maxf(at.y, _fore)))
	var long := _at_aft() - _fore
	kit.deck(Rect2(-MIDDLE_HALF, _fore, 2.0 * MIDDLE_HALF, long), _low, 1.25)
	const ROWS := 4
	for i in ROWS:
		for way: float in [-1.0, 1.0]:
			var strip := Rect2(MIDDLE_HALF if way > 0.0 else -10.0, _fore + i * long / ROWS, 10.0 - MIDDLE_HALF, long / ROWS)
			for shape in Geometry2D.intersect_polygons(outline, [strip.position, Vector2(strip.end.x, strip.position.y), strip.end, Vector2(strip.position.x, strip.end.y)]):
				for part: Array in [["soot", -0.05, 0.01, 0.0], ["deck" if (i + int(way)) % 2 else "deck_dark", -0.03, 0.03, WornKit.GAP]]:
					var corners := PackedVector3Array()
					for at in shape:
						corners.append(Vector3(at.x, _low + part[1], at.y))
					piece(kit, part[0], corners, Vector3.UP, part[2], part[3])


# --- Overhead ---------------------------------------------------------------------------------------

## A place on the glass over the pilots: X to starboard, Y up the slope and Z out of it.
func _on_slope(x: float, z: float) -> Transform3D:
	var down := _down()
	return Transform3D(Basis(Vector3.RIGHT, down.cross(Vector3.RIGHT), down), Vector3(x, _top(z), z) + down * 0.004)


## The pilots' switch panel over the windows, and a long lamp to each side of it.
func _overhead(kit: WornKit) -> void:
	var place := _on_slope(0.0, -21.78)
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
	for side: float in [-1.0, 1.0]:  # What holds it.
		kit.block("gun", Vector3(0.09, 0.95, 0.05), place * ShipKit.at(side * 0.75, 0, 0.0))


## Bundles of cable that hang from the frame's upper corners down along the struts.
func _looms(kit: WornKit) -> void:
	for side: float in [-1.0, 1.0]:
		var a := nose_at(0, 2, side) + Vector3(-side * 0.2, -0.14, -0.3)
		var b := nose_at(0, 2, side).lerp(nose_at(1, 2, side), 0.62) + Vector3(-side * 0.04, -0.11, 0)
		var c := nose_at(0, 2, side).lerp(nose_at(0, 1, side), 0.55) + Vector3(-side * 0.13, -0.13, -0.24)
		kit.loom(a, b, 6, 0.03, 0.05)
		kit.loom(a, c, 5, 0.025, 0.03)
		for at: Vector3 in [a, b, c]:
			var way := (INSIDE - at).normalized()
			kit.block("gun", Vector3(0.16, 0.14, 0.055), Transform3D(Basis(Quaternion(Vector3.BACK, way)), at - way * 0.02))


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
		kit.sticker(Vector2(0.2, 0.065), behind * ShipKit.at(0, -0.07, 0.039, Vector3(0, 0, -0.04)), "paper", "Moss")


## The star projector, eight-sided, inside the round block. The chart floats over it (StarMapProjection).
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
				kit.sticker(Vector2(0.24, 0.085), face * ShipKit.at(0, 0.04, 0.016, Vector3(0, 0, 0.06)), "paper", "bulb out")
	var deck := up * ShipKit.at(0, 0, 0.815)
	kit.turned("iron", [Vector2(0.34, 0), Vector2(0.32, 0.035), Vector2(0.24, 0.045), Vector2(0.23, 0.02), Vector2(0, 0.02)], deck, 0.42, 0.45, 32)
	kit.lamp("cool", Vector3(0.3, 0.3, 0.03), deck * ShipKit.at(0, 0, 0.035), 0.9)
	kit.lamp("cool", Vector3(0.3, 0.3, 0.03), deck * ShipKit.at(0, 0, 0.039, Vector3(0, 0, PI / 4.0)), 0.9)
	for i in 8:
		kit.bolt(deck * ShipKit.at(cos(i * TAU / 8.0) * 0.45, sin(i * TAU / 8.0) * 0.45, 0), 0.022)
	# A cable from it into the deck.
	kit.tube("rubber", 0.018, [Vector3(-0.44, 0.22, 0.3), Vector3(-0.57, 0.15, 0.16), Vector3(-0.6, 0.12, 0.012)], ShipKit.at(foot.x, foot.y, foot.z), true)


## The second desk, to starboard: two screens, rows of lamps, and somebody's mug and notes.
func _side_desk(kit: WornKit) -> void:
	desk_of_screens(kit, get_node("SideDesk"), get_node("SideScreens"))


## A desk with keys and two monitors, inside two blocks. The engine room's platform has one too.
static func desk_of_screens(kit: WornKit, desk: GrayBlock, screens: GrayBlock) -> void:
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
	kit.sticker(Vector2(0.13, 0.1), on * ShipKit.at(-0.55, SURFACE + 0.012, 0.21, Vector3(-PI / 2.0, 0.3, 0)), "paper", "burn log")
	kit.sticker(Vector2(0.11, 0.09), stand * ShipKit.at(0.53, 0.09, 0.0965, Vector3(-0.08, 0, -0.08)), "letters", "sticks")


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
		if not _is_side(wall) or _from_bow(wall) != 1 or _into(wall).x > 0.0:
			continue
		var on := _upright(wall)
		var board := on.at(on.length / 2.0, 1.58, V2Panels.DEPTH + 0.002)
		kit.plate("alloy", Vector2(1.1, 0.62), board, 0.016)
		kit.plate("pad", Vector2(1.02, 0.54), board * ShipKit.at(0, 0, 0.016), 0.006)
		for note: Array in [[-0.34, 0.09, 0.2, 0.26, "depot 0611\nfull tank"], [-0.08, -0.08, 0.22, 0.14, "call yard\nre bay 3"], [0.2, 0.1, 0.26, 0.2, ""], [0.38, -0.13, 0.14, 0.16, "Ink: 40"]]:
			var place := board * ShipKit.at(note[0], note[1], 0.025, Vector3(0, 0, note[0] * 0.18 - 0.02))
			kit.sticker(Vector2(note[2], note[3]), place, "paper" if note[4] else "letters", note[4])
			kit.turned("warning", [Vector2(0.011, 0), Vector2(0.009, 0.009), Vector2(0, 0.009)], place * ShipKit.at(0, note[3] * 0.4, 0.002), 0.5, 0.0, 8)


## Somebody's lucky charm on a cord from the switch panel.
func _charm() -> void:
	var kit := WornKit.new(63)
	var from := Vector3(0.62, _top(-22.1) - 0.1, -22.1)
	var at := from + Vector3(0, -0.25, 0)
	kit.tube("rubber", 0.0045, [from, at], Transform3D.IDENTITY, false, 0.6, 0.0, 5)
	var place := ShipKit.at(at.x, at.y - 0.075, at.z, Vector3(0, 0.35, 0.05))
	SoftParts.throw_pillow(kit, "vinyl", "rug_dark", Vector3(0.11, 0.15, 0.045), place)
	kit.turned("brass", [Vector2(0.026, 0), Vector2(0.026, 0.006), Vector2(0, 0.006)], place * ShipKit.at(0, 0, 0.022), 0.4, 0.5, 14)
	kit._ball("cream", 0.018, at)
	var mesh := kit.build("Strings")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
