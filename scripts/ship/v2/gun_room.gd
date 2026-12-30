extends WornRoom
## A gun room of the Jerry-Rig v2 (docs/SHIP_V2.md, "The gun rooms"), as in gun.jpg: the
## bolted red ring round the opening to the ball turret (BallTurret), an ammo box at each side
## of it that feeds the turret's belts, and racks of shells along the walls. Only looks.
## Starboard is port's mirror image, and the signs aren't mirrored.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")

## The inner faces of the walls: the outer one and the inner one from the ship's middle.
const OUTER := 8.95
const INNER := 5.8
const FORE := -8.1
const AFT := -0.1
const ZC := -3.8
const YC := 1.55
## Where the slopes start, over the floor.
const EAVES := 2.45
const SLOPE_CUT := 0.55
## The two frames across the room, along the ship.
const FRAMES: Array[float] = [-6.34, -1.25]
## The ring round the blister: inside, its lip and outside.
const RING := Vector3(1.525, 1.625, 1.88)
## A shell's height and half width.
const SHELL := 0.36
const SHELL_WIDE := 0.068
## Where the racks' shelves are.
const TIERS: Array[float] = [0.06, 0.55, 1.07, 1.59]

var side := -1.0


func _dress() -> void:
	side = signf(V2Layout.outline(room)[0].x)
	var port := side < 0.0
	var kit := WornKit.new(41 if port else 43)
	kit.handles = false
	kit.wear = 0.8
	for block: GrayBlock in find_children("*", "GrayBlock", false, false):
		block.drawn = false
	_deck(kit)
	_outer_wall(kit)
	_ring(kit)
	_rails_floor(kit)
	_ammo(kit)
	_racks(kit)
	_inner_wall(kit, port)
	_end_walls(kit, port)
	_ceiling(kit)
	_slopes(kit, port)
	_frames(kit)
	_dress_doorways(kit, EAVES)
	add_child(kit.build())


# --- Places ----------------------------------------------------------------------------------

## A place `out` from the ship's middle, on this side.
func _at(out: float, y: float, z: float) -> Vector3:
	return Vector3(side * out, y, z)


## Facing into the room from the outer wall, `off` in front of its face.
func _on_outer(z: float, y: float, off := 0.0) -> Transform3D:
	var into := Vector3(-side, 0, 0)
	return Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), _at(OUTER - off, y, z))


## A block's place, with its own axes along the ship's.
func _still(out: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, _at(out, y, z))


## Standing up: the shape's Z points at the ceiling.
func _up(out: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), _at(out, y, z))


## Lying along the gun: the shape's Z points out of the ship.
func _along_gun(out: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, side * PI / 2.0), _at(out, y, z))


func _side_wall(outer: bool, from: float, to: float, low: float, high: float) -> ShipKit.Wall:
	var names := ["port", "starboard"] if (side < 0.0) == outer else ["starboard", "port"]
	return flat_wall(names[0], side * (OUTER if outer else INNER), from, to, low, high)


# --- Floor and walls -------------------------------------------------------------------------

func _deck(kit: WornKit) -> void:
	var low := minf(side * INNER, side * OUTER)
	kit.deck(Rect2(low, FORE, OUTER - INNER, AFT - FORE), 0.0, 1.05)
	# Stripes round what turns, on the room's side.
	for i in 11:
		var angle := -PI / 2.0 + (i + 0.5) * PI / 11.0
		var at := _at(9.0 - cos(angle) * 1.13, 0.0, ZC + sin(angle) * 1.13)
		var place := Transform3D(Basis(Vector3.UP, atan2(at.x - side * 9.0, at.z - ZC)) * Basis(Vector3.RIGHT, -PI / 2.0), at)
		kit.hazard(Vector2(0.27, 0.09), place)


## A grated plate on the floor under the turret's opening, to step on to it.
func _rails_floor(kit: WornKit) -> void:
	kit.block("gun", Vector3(0.62, 0.012, 1.5), _still(8.63, 0.006, ZC), 0.55)
	for i in 9:
		kit.block("iron", Vector3(0.56, 0.008, 0.07), _still(8.63, 0.016, ZC - 0.64 + i * 0.16), 0.45, 0.45)


func _outer_wall(kit: WornKit) -> void:
	for part: Vector2 in [Vector2(FORE, ZC - 1.92), Vector2(ZC + 1.92, AFT)]:
		V2Panels.calm(kit, _side_wall(true, part.x, part.y, 0.0, EAVES + 0.02), "steel")
	# The corners round the ring, in one piece of dark steel each.
	var circle := PackedVector2Array()
	for i in 32:
		circle.append(Vector2(ZC, YC) + Vector2.from_angle(TAU * i / 32.0) * (RING.z - 0.03))
	for half: float in [-1.0, 1.0]:
		var field := PackedVector2Array([Vector2(ZC, 0.012), Vector2(ZC + half * 1.92, 0.012),
			Vector2(ZC + half * 1.92, 2.988), Vector2(ZC, 2.988)])
		for shape in Geometry2D.clip_polygons(field, circle):
			for convex in Geometry2D.decompose_polygon_in_convex(shape):
				_flat_piece(kit, "umber", convex, 0.0, 0.025, 0.0)
		for y: float in [0.3, 2.3]:
			kit.dial(0.09, _on_outer(ZC + half * 1.74, y, 0.028), 0.15 if half < 0.0 else 0.05)
		# Red lamps to each side of the ring.
		var lamp := _on_outer(ZC + half * 2.05, 2.08, 0.003)
		kit.bulkhead_lamp(lamp, "failed", true, 0.043)
		for bar: float in [-0.04, 0.04]:
			kit.tube("iron", 0.008, [lamp * Vector3(bar, -0.085, 0.045), lamp * Vector3(bar, 0, 0.098), lamp * Vector3(bar, 0.085, 0.045)])


## A piece of the outer wall from a shape on it, as (z, y).
func _flat_piece(kit: WornKit, tint: String, shape: PackedVector2Array, off: float, deep: float, gap := WornKit.GAP) -> void:
	var corners := PackedVector3Array()
	for point in shape:
		corners.append(_at(OUTER - off, point.y, point.x))
	piece(kit, tint, corners, Vector3(-side, 0, 0), deep, gap)


## The thick ring, red and bolted.
func _ring(kit: WornKit) -> void:
	var room_high := PackedVector2Array([Vector2(ZC - 3, 0.012), Vector2(ZC + 3, 0.012), Vector2(ZC + 3, 2.988), Vector2(ZC - 3, 2.988)])
	for layer: Array in [[RING.x + 0.006, RING.z, 0.0, 0.008], [RING.x + 0.1, RING.z, 0.02, 0.055], [RING.x, RING.y - 0.003, 0.0, 0.11]]:
		for i in 24:
			var turn: float = 0.0 if layer[3] > 0.01 else 0.5
			var a := Vector2.from_angle(TAU * (i + turn) / 24.0)
			var b := Vector2.from_angle(TAU * (i + turn + 1.0) / 24.0)
			var segment := PackedVector2Array([a * layer[0], a * layer[1], b * layer[1], b * layer[0]])
			for n in segment.size():
				segment[n] += Vector2(ZC, YC)
			for shape in Geometry2D.intersect_polygons(segment, room_high):
				_flat_piece(kit, "oxide" if layer[3] > 0.01 else "soot", shape, layer[2], layer[3],
						0.012 if layer[2] > 0.0 else (0.004 if layer[3] > 0.01 else 0.0))
	for i in 20:
		var at := Vector2(ZC, YC) + Vector2.from_angle(TAU * (i + 0.5) / 20.0) * 1.755
		if at.y > 0.09 and at.y < 2.91:
			kit.block("iron", Vector3(0.085, 0.085, 0.022), _on_outer(at.x, at.y, 0.083), 0.42, 0.45)
			kit.bolt(_on_outer(at.x, at.y, 0.094), 0.026, 0.02)


## Olive boxes of ammunition. The turret draws the belts that come out of them.
func _ammo(kit: WornKit) -> void:
	for half: float in [-1.0, 1.0]:
		var z := ZC + half * 1.38
		SoftParts.rounded_box(kit, "olive", Vector3(0.48, 0.66, 0.5), 0.035, _still(8.55, 0.34, z))
		kit.block("gun", Vector3(0.5, 0.045, 0.52), _still(8.55, 0.69, z), 0.55)
		for x: float in [-0.16, 0.16]:
			kit.block("iron", Vector3(0.04, 0.14, 0.012), _still(8.55 + x, 0.62, z - half * 0.265), 0.45, 0.45)
			kit.block("gun", Vector3(0.05, 0.68, 0.53), _still(8.55 + x, 0.34, z), 0.55)
		var front := _on_outer(z, 0.4, OUTER - 8.3)
		kit.stencil("LIVE", front, 0.13)


# --- Shells ----------------------------------------------------------------------------------

## A fat shell standing at a place: brass, a dark band and a dull red head.
static func shell(kit: WornKit, at: Vector3, high := SHELL, wide := SHELL_WIDE) -> void:
	var up := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), at)
	kit.turned("brass", [Vector2(0, 0), Vector2(wide, 0), Vector2(wide, 0.025), Vector2(wide * 0.92, 0.035), Vector2(wide * 0.92, high * 0.6)], up, 0.45, 0.5, 10)
	kit.turned("gun", [Vector2(wide * 0.96, high * 0.6), Vector2(wide * 0.96, high * 0.67)], up, 0.5, 0.3, 10)
	kit.turned("warning", [Vector2(wide * 0.9, high * 0.67), Vector2(wide * 0.8, high * 0.82), Vector2(wide * 0.45, high * 0.96), Vector2(0, high)], up, 0.45, 0.2, 10, true)


## A rack of shells `wide` along a wall. `place` is on the floor at the wall's face in the
## middle of the rack, Z into the room, and it reaches `deep` out.
static func rack(kit: WornKit, place: Transform3D, wide: float, deep := 0.4, tiers := TIERS, gaps := 7) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [0.04, deep - 0.033]:
			kit.block("gun", Vector3(0.05, tiers[-1] + SHELL + 0.04, 0.05), place * ShipKit.at(x * (wide / 2.0 - 0.025), (tiers[-1] + SHELL + 0.04) / 2.0, z))
	kit.plate("soot", Vector2(wide, tiers[-1] + SHELL), place * ShipKit.at(0, (tiers[-1] + SHELL) / 2.0, 0.002), 0.008, 0.8)
	var count := floori((wide - 0.08) / 0.155)
	var step := (wide - 0.08) / count
	for tier in tiers.size():
		var y: float = tiers[tier]
		kit.block("umber", Vector3(wide - 0.1, 0.035, deep - 0.05), place * ShipKit.at(0, y - 0.018, deep / 2.0))
		kit.block("oxide", Vector3(wide - 0.1, 0.055, 0.022), place * ShipKit.at(0, y - 0.022, deep - 0.012))
		kit.tube("iron", 0.012, [place * Vector3(-wide / 2.0 + 0.05, y + 0.2, deep - 0.03), place * Vector3(wide / 2.0 - 0.05, y + 0.2, deep - 0.03)], Transform3D.IDENTITY, false, 0.45, 0.45, 6)
		for i in count:
			if (i + tier * 3) % gaps == gaps - 2:
				continue  # One that's been taken.
			var x := -wide / 2.0 + 0.04 + (i + 0.5) * step
			shell(kit, place * Vector3(x, y, deep - 0.13))
			if deep > 0.3 and i + 1 < count:
				shell(kit, place * Vector3(x + step / 2.0, y, deep - 0.28), SHELL * 0.94)


func _racks(kit: WornKit) -> void:
	for part: Vector2 in [Vector2(FORE + 0.02, -6.52), Vector2(-1.08, AFT - 0.02)]:
		var z := (part.x + part.y) / 2.0
		rack(kit, _on_outer(z, 0.0), part.y - part.x, 0.4)
	# The rack on the aft wall, over the low shelf's place.
	rack(kit, Transform3D(Basis(Vector3.UP, PI), _at(7.6, 0.0, AFT)), 1.8, 0.4)


# --- The other walls -------------------------------------------------------------------------

func _inner_wall(kit: WornKit, port: bool) -> void:
	var door: Dictionary = V2Layout.doorways(room).filter(func(one: Dictionary) -> bool: return absf(one.at.x) < 6.0)[0]
	var low: float = door.at.y - door.width / 2.0 - DOOR_SIDE
	var high: float = door.at.y + door.width / 2.0 + DOOR_SIDE
	V2Panels.railed(kit, _side_wall(false, FORE, -6.5, 0.0, EAVES), "steel")
	V2Panels.railed(kit, _side_wall(false, -6.2, low, 0.0, EAVES), "moulded" if port else "patched")
	V2Panels.railed(kit, _side_wall(false, high, -1.4, 0.0, EAVES), "patched" if port else "moulded")
	V2Panels.railed(kit, _side_wall(false, -1.1, AFT, 0.0, EAVES), "steel")
	for strip: Vector2 in [Vector2(-6.5, -6.2), Vector2(-1.4, -1.1)]:
		flat_plates(kit, _side_wall(false, strip.x, strip.y, 0.0, EAVES), ["gun"], 0.5)
	var into := Vector3(side, 0, 0)
	var board := Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), _at(INNER, 0.0, -7.3))
	# The tally: nothing has been fired.
	kit.plate("gun", Vector2(0.76, 0.56), board * ShipKit.at(0, 1.78, 0.03), 0.02)
	kit.name_plate("TALLY", board * ShipKit.at(0, 1.93, 0.052), 0.68)
	for i in 4:
		var on := board * ShipKit.at(-0.21 + i * 0.14, 1.68, 0.05)
		kit.plate("paper", Vector2(0.11, 0.17), on, 0.006)
		kit.stencil("0", on * ShipKit.at(0, 0, 0.007), 0.13, "ink")
	# Ear covers on hooks.
	var hooks := Transform3D(board.basis, _at(INNER, 0.0, -2.2))
	kit.plate("gun", Vector2(0.9, 0.09), hooks * ShipKit.at(0, 1.86, 0.03), 0.02)
	for i in 3:
		var at := hooks * ShipKit.at(-0.3 + i * 0.3, 1.84, 0.075)
		kit.bolt(at, 0.018, 0.02)
		if i == (2 if port else 0):
			continue
		var band := PackedVector3Array()
		for n in 9:
			var turn := PI * n / 8.0
			band.append(at * Vector3(-cos(turn) * 0.095, -0.1 + sin(turn) * 0.1, 0))
		kit.tube("iron", 0.009, band, Transform3D.IDENTITY, false, 0.45, 0.4, 6)
		for x: float in [-0.095, 0.095]:
			SoftParts.rounded_box(kit, "olive" if i % 2 else "vinyl", Vector3(0.06, 0.11, 0.07), 0.025, at * ShipKit.at(x, -0.14, 0))


func _end_walls(kit: WornKit, port: bool) -> void:
	for end: Array in [["fore", FORE], ["aft", AFT]]:
		var spans := door_spans(end[0])
		var from := minf(side * INNER, side * OUTER)
		for part in between(from, from + OUTER - INNER, spans):
			V2Panels.calm(kit, flat_wall(end[0], end[1], part.x, part.y, 0.0, EAVES + 0.02), "steel")
	# A shell hoist's rail from the locker's door to the gun, flat on the ceiling.
	kit.block("gun", Vector3(0.09, 0.05, 4.1), _still(7.0, 2.965, -5.95))
	for z: float in [-7.9, -6.6, -5.3, -4.0]:
		kit.block("iron", Vector3(0.22, 0.012, 0.08), _still(7.0, 2.985, z), 0.45, 0.45)
	var trolley := -5.3 if port else -6.9
	kit.block("hazard", Vector3(0.17, 0.045, 0.24), _still(7.0, 2.93, trolley))
	kit.tube("iron", 0.009, [_at(7.0, 2.915, trolley), _at(7.0, 2.895, trolley), _at(7.035, 2.892, trolley), _at(7.05, 2.91, trolley)], Transform3D.IDENTITY, false, 0.45, 0.45, 6)


func _ceiling(kit: WornKit) -> void:
	var from := minf(side * (INNER + SLOPE_CUT), side * (OUTER - SLOPE_CUT))
	var area := Rect2(from, FORE + SLOPE_CUT, OUTER - INNER - 2.0 * SLOPE_CUT, AFT - FORE - 2.0 * SLOPE_CUT)
	var trays: Array[Vector2] = []
	for x: float in [6.55, 8.2]:
		trays.append(Vector2(side * x, -5.0))
		trays.append(Vector2(side * x, -2.6))
	V2Panels.ceiling(kit, area, 3.0, trays, ["umber", "gun"], Vector2(1.0, 1.4))
	for tray in trays:
		lamp_tray(kit, Vector3(tray.x, 3.0, tray.y), true)
	# Over the blister there's no slope: a flat strip, and a lintel with braces where it starts.
	var over := Rect2(minf(side * (OUTER - SLOPE_CUT), side * OUTER), ZC - 2.05, SLOPE_CUT, 4.1)
	V2Panels.slope(kit, ceiling_wall(over, 3.0), "ribbed", "gun")
	kit.block("gun", Vector3(0.14, 0.09, 4.1), _still(OUTER - SLOPE_CUT, 2.945, ZC))
	for i in 9:
		kit.bolt(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), _at(OUTER - SLOPE_CUT, 2.9, ZC - 1.8 + i * 0.45)), 0.022, 0.016)


func _slopes(kit: WornKit, port: bool) -> void:
	var designs: Array[String] = ["plain", "ribbed", "vent", "plain"]
	var number := 0 if port else 1
	for slope: Dictionary in slopes():
		var long: float = slope.to - slope.from
		var bays := maxi(1, roundi(long / 1.6))
		var whole := slope_face(slope, slope.from, slope.to)
		for i in bays:
			var bay := V2Panels.flat_part(whole, Rect2(i * whole.length / bays, 0, whole.length / bays, whole.height))
			# Over a door the sheet stays flat, for the sign.
			var over_door: bool = absf(whole.frame.basis.z.x) > 0.5 and absf(bay.at(bay.length / 2.0, 0).origin.z - ZC) < 1.3 \
					or absf(absf(bay.at(bay.length / 2.0, 0).origin.x) - 7.0) < 0.8
			V2Panels.slope(kit, bay, "plain" if over_door else designs[number % designs.size()], "umber" if number % 3 else "gun")
			number += 1
		# A closed end where the slope stops short of a corner.
		for end: Array in [[slope.from, slope.mitre_from, -1.0], [slope.to, slope.mitre_to, 1.0]]:
			if end[1] > 0.0:
				continue
			var foot := _slope_foot(slope, end[0], end[0])
			piece(kit, "gun", [foot.at(0, 0, 0).origin, foot.at(0, slope.cut, slope.cut).origin, foot.at(0, slope.cut, 0).origin],
				Vector3(0, 0, end[2]), 0.02, 0.0)
	slope_seams(kit)


## Two heavy frames one walks through, which make the gun's end a bay of its own.
func _frames(kit: WornKit) -> void:
	var reach := (OUTER - INNER) / 2.0
	for z in FRAMES:
		for outer: bool in [true, false]:
			var wall := _side_wall(outer, FORE, AFT, 0.0, 3.0)
			var x: float = (wall.frame.affine_inverse() * _at(OUTER if outer else INNER, 0.0, z)).x
			frame(kit, wall, x, reach, SLOPE_CUT)
