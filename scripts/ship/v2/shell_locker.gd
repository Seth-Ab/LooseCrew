extends WornRoom
## A shell locker of the Jerry-Rig v2 (docs/SHIP_V2.md, "The gun rooms"): a narrow closet with
## shells standing in a rack behind bars, a hoist's hook and the tally. Starboard is port's
## mirror image, and the signs aren't mirrored.

const GunRoom := preload("res://scripts/ship/v2/gun_room.gd")
const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")

const INNER := 5.8
const FORE := -10.25
const AFT := -8.4
## The outer wall leans out toward the stern: how far out its face gets.
const WIDE := 8.5
const EAVES := 2.45
## The rack's front, and its bars just behind that.
const RACK_DEEP := 0.48
const BARS := 0.17

var side := -1.0


func _dress() -> void:
	side = signf(V2Layout.outline(room)[0].x)
	var port := side < 0.0
	var kit := WornKit.new(47 if port else 53)
	kit.handles = false
	var rack: GrayBlock = get_node("Shells")
	rack.drawn = false
	var area := Rect2(minf(side * INNER, side * WIDE), FORE, WIDE - INNER, AFT - FORE)
	kit.deck(area, 0.0, 0.95)
	_cage(kit)
	_outer(kit, _outer_wall(), port)
	_inner(kit, port)
	# Beside the door, flat behind the rail, and the fore wall round the rack.
	var doors := door_spans("aft")
	for part in between(minf(side * (INNER + 0.05), side * 8.4), maxf(side * (INNER + 0.05), side * 8.4), doors):
		V2Panels.railed(kit, flat_wall("aft", AFT, part.x, part.y, 0.0, EAVES), "patched")
	var from := minf(side * INNER, side * 8.02)
	V2Panels.calm(kit, flat_wall("fore", FORE, from, from + 8.02 - INNER, 0.0, EAVES + 0.02), "steel")
	# The ceiling, and the hoist that brings a shell to the door.
	var tray := Vector2(side * 6.55, -9.1)
	var trays: Array[Vector2] = [tray]
	V2Panels.ceiling(kit, area.grow_side(SIDE_TOP, -0.55).grow_side(SIDE_BOTTOM, -0.55), 3.0, trays, ["umber", "gun"], Vector2(0.9, 0.8))
	lamp_tray(kit, Vector3(tray.x, 3.0, tray.y), true)
	# The corner beyond the fore slope's end, against the hull.
	V2Panels.slope(kit, ceiling_wall(Rect2(minf(side * 7.9, side * WIDE), FORE, WIDE - 7.9, 0.44), 3.0), "blank", "gun")
	_dark(kit, flat_wall("fore", FORE, minf(side * 7.9, side * 8.1), maxf(side * 7.9, side * 8.1), EAVES, 3.0))
	_dark(kit, flat_wall("aft", AFT, minf(side * (INNER - 0.15), side * (INNER + 0.07)), maxf(side * (INNER - 0.15), side * (INNER + 0.07)), 0.0, EAVES))
	# And where the aft wall meets the slanted one.
	_dark(kit, flat_wall("aft", AFT, minf(side * 8.38, side * WIDE), maxf(side * 8.38, side * WIDE), 0.0, EAVES))
	_hoist(kit)
	_slopes(kit)
	_dress_doorways(kit, EAVES)
	add_child(kit.build())


## Dark behind a corner, a little further back than the dark behind the plates.
func _dark(kit: WornKit, on: ShipKit.Wall) -> void:
	kit.plate("soot", Vector2(on.length, on.height), on.at(on.length / 2.0, on.height / 2.0, -0.022), 0.008, 0.8)


func _at(out: float, y: float, z: float) -> Vector3:
	return Vector3(side * out, y, z)


func _still(out: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, _at(out, y, z))


## The slanted wall against the hull, from its fore end to its aft one, as a wall to dress.
func _outer_wall() -> ShipKit.Wall:
	var found := 0
	for wall in wall_count():
		if wall_faces(wall).x * side < -0.9:
			found = wall
	var faces := wall_faces(found)
	var into := Vector3(faces.x, 0, faces.y)
	var x := Vector3.UP.cross(into)
	var a := from_wall(found, 0.0, 0.0, 0.0)
	var way := a.direction_to(from_wall(found, wall_length(found), 0.0, 0.0))
	var ends: Array[Vector3] = []
	for z: float in [FORE, AFT]:
		ends.append(a + way * ((z - a.z) / way.z))
	var out := ShipKit.Wall.new()
	out.frame = Transform3D(Basis(x, Vector3.UP, into), ends[0] if (ends[1] - ends[0]).dot(x) > 0.0 else ends[1])
	out.length = ends[0].distance_to(ends[1])
	out.height = 3.0
	return out


## The rack, with shells behind bars.
func _cage(kit: WornKit) -> void:
	var place := ShipKit.at(side * 6.8, 0.0, FORE)
	GunRoom.rack(kit, place, 1.9, RACK_DEEP - 0.05, GunRoom.TIERS, 11)
	var z := FORE + RACK_DEEP - 0.012
	for i in 10:
		var x := 6.8 - 0.9 + i * 0.2
		kit.tube("iron", 0.011, [_at(x, 0.04, z), _at(x, 2.08, z)], Transform3D.IDENTITY, false, 0.45, 0.45, 6)
	for y: float in [0.05, 1.04, 2.08]:
		kit.block("gun", Vector3(1.9, 0.07, 0.024), _still(6.8, y, z))
	# Padded edges, where a head or a shoulder would meet them.
	for x: float in [5.9, 7.7]:
		SoftParts.rounded_box(kit, "vinyl", Vector3(0.08, 1.1, 0.05), 0.02, _still(x, 1.25, z - 0.005))
	SoftParts.rounded_box(kit, "vinyl", Vector3(1.78, 0.07, 0.05), 0.02, _still(6.8, 2.1, z - 0.005))
	kit.block("brass", Vector3(0.07, 0.09, 0.04), _still(6.3, 1.04, z + 0.008), 0.45, 0.5)
	kit.block("gun", Vector3(1.18, 0.2, 0.02), _still(6.8, 2.24, z - 0.016))
	kit.name_plate("LIVE SHELLS", _still(6.8, 2.24, z - 0.006), 1.1, "navy")


## The slanted wall: the tally, a sling on a hook and a brush for the barrels.
func _outer(kit: WornKit, on: ShipKit.Wall, port: bool) -> void:
	V2Panels.calm(kit, V2Panels.flat_part(on, Rect2(0, 0, on.length, EAVES + 0.55)), "steel")
	var middle := on.length * 0.52
	var board := on.at(middle, 1.62, 0.035)
	kit.plate("gun", Vector2(0.82, 0.66), board, 0.02)
	kit.name_plate("SHOTS FIRED", board * ShipKit.at(0, 0.21, 0.02), 0.7)
	kit.plate("paper", Vector2(0.66, 0.32), board * ShipKit.at(0, -0.09, 0.02), 0.005)
	for i in 4:
		kit.stencil("0", board * ShipKit.at(-0.21 + i * 0.14, -0.09, 0.027), 0.17, "ink")
	kit.bulkhead_lamp(on.at(on.length * 0.52, 2.2, 0.003), "amber", true, 0.045)
	# A sling for carrying a shell, and the long brush, in clips.
	var hook := on.at(on.length * (0.2 if port else 0.82), 1.1, 0.04)
	kit.bolt(hook, 0.025, 0.03)
	var sling := PackedVector3Array([hook * Vector3(0, 0, 0.03), hook * Vector3(-0.11, -0.28, 0.03), hook * Vector3(-0.08, -0.5, 0.045),
		hook * Vector3(0.08, -0.5, 0.045), hook * Vector3(0.11, -0.28, 0.03), hook * Vector3(0, 0, 0.03)])
	kit.tube("pad", 0.022, sling, Transform3D.IDENTITY, true, 0.8)
	var y := 0.62
	kit.tube("iron", 0.016, [on.at(0.25, y, 0.065).origin, on.at(on.length - 0.45, y, 0.065).origin], Transform3D.IDENTITY, false, 0.45, 0.45)
	kit.tube("wire_brown", 0.048, [on.at(on.length - 0.45, y, 0.065).origin, on.at(on.length - 0.22, y, 0.065).origin], Transform3D.IDENTITY, false, 0.9)
	for x: float in [0.45, on.length - 0.7]:
		kit.block("gun", Vector3(0.06, 0.07, 0.07), on.at(x, y, 0.04))


func _inner(kit: WornKit, port: bool) -> void:
	var names := "starboard" if port else "port"
	var wall := flat_wall(names, side * INNER, FORE + RACK_DEEP, AFT, 0.0, EAVES)
	V2Panels.bay(kit, flat_wall(names, side * INNER, FORE, AFT, 0.0, EAVES + 0.02), "patched" if port else "cables")
	var on := wall.at(wall.length / 2.0, 1.45, 0.054)
	kit.dials("gun", Vector2(0.55, 0.4), on)
	kit.sticker(Vector2(0.42, 0.24), wall.at(wall.length / 2.0, 0.9, 0.04), "paper", "COUNT TWICE")


func _hoist(kit: WornKit) -> void:
	kit.block("gun", Vector3(0.09, 0.05, 1.5), _still(7.0, 2.965, -9.15))
	for z: float in [-9.7, -8.7]:
		kit.block("iron", Vector3(0.22, 0.012, 0.08), _still(7.0, 2.985, z), 0.45, 0.45)
	kit.block("hazard", Vector3(0.17, 0.045, 0.24), _still(7.0, 2.93, -9.35))
	kit.tube("iron", 0.009, [_at(7.0, 2.915, -9.35), _at(7.0, 2.895, -9.35), _at(7.035, 2.892, -9.35), _at(7.05, 2.91, -9.35)], Transform3D.IDENTITY, false, 0.45, 0.45, 6)


func _slopes(kit: WornKit) -> void:
	for slope: Dictionary in slopes():
		V2Panels.slope(kit, slope_face(slope, slope.from, slope.to), "plain", "gun" if slope.wall in ["fore", "aft"] else "umber")
		for end: Array in [[slope.from, slope.mitre_from, -1.0], [slope.to, slope.mitre_to, 1.0]]:
			if end[1] > 0.0:
				continue
			var foot := _slope_foot(slope, end[0], end[0])
			var out := Vector3(0, 0, end[2]) if slope.wall in ["port", "starboard"] else Vector3(end[2], 0, 0)
			piece(kit, "gun", [foot.at(0, 0, 0).origin, foot.at(0, slope.cut, slope.cut).origin, foot.at(0, slope.cut, 0).origin], out, 0.02, 0.0)
	slope_seams(kit)
