class_name V2EngineRoom
extends WornRoom
## The engine room, two decks tall and the heart of the ship: an eight-sided room of big panels,
## the gas column with the three fuel cells in the middle, and a stern wall with the four drives
## (engine_bay_v2.gd) in deep housings, between them the trunk that all their pipes come from.
## Compare it with v2_engine2.jpg in docs/design/jerry-rig-v2/img/ (tools/ship_shots.sh
## --world=jerry_rig_v2 --views=engine-stern,engine-deck).
##
## The observation deck and its catwalks (observation_v2.gd) stand in it. This room has the walls
## and the ceiling for all of it.

## Where the walls bend and where the observation deck's floor is, from the deck up.
const TIERS: Array[float] = [0.0, 1.4, 3.5, 5.2, 7.8]
## Where the two sheets over the last bend meet.
const SEAM := 6.5
## What the two upright tiers of each bay are, from the bow or from port. No two beside or
## over each other are the same.
const BAYS := {
	"port": [["plain", "steel"], ["service", "ribbed"], ["cables", "vent"]],
	"port_aft": [["vent", "moulded"], ["patched", "service"]],
	"stern": [["locker", "steel"], ["plain", "ribbed"], ["cables", "service"], ["service", "cables"], ["ribbed", "plain"], ["vent", "steel"]],
	"starboard_aft": [["pipes", "patched"], ["cables", "steel"]],
	"starboard": [["steel", "pipes"], ["patched", "moulded"], ["locker", "track"]],
}
const PAINT := {"main": "umber", "lower": "alloy", "kick": "gun", "header": "ash", "accent": "oxide"}
const PAINT_2 := {"main": "ash", "lower": "umber", "kick": "gun", "header": "umber", "accent": "petrol"}
const SLOPE_TINTS: Array[String] = ["umber", "gun", "alloy", "umber", "ash"]
## Where the frames up the side walls and the beams over the ceiling are.
const FRAMES: Array[float] = [15.5, 18.0]
const LAMPS: Array[Vector2] = [Vector2(-3.3, 13.95), Vector2(3.3, 13.95), Vector2(-1.7, 21.3), Vector2(1.7, 21.3)]
const COLUMN := Vector3(0, 0, 17.6)
## The stern's relief. The drives' housings: eight-sided, this wide and deep, round a hole for the
## drive's mount. The trunk: the back half of an eight-sided column in the middle of the wall.
const DRIVES: Array[Vector2] = [Vector2(-3.4, 1.9), Vector2(3.4, 1.9), Vector2(-3.4, 5.9), Vector2(3.4, 5.9)]
const HOUSING := 2.7
const HOUSING_HOLE := 2.24
const HOUSING_DEEP := 0.4
const TRUNK := 0.95
## The posts between the lower drives and the corners: middle, and how wide and deep.
const POST := Vector3(5.1, 0.36, 0.5)
## How high the pipes from the trunk to the housings are.
const LAMP_Z := 16.7
const PIPES_AT: Array[float] = [2.45, 5.9]


## What's solid of the relief, for players, and for the rails, which keep clear of it.
func _ready() -> void:
	var z := V2Layout.outline(room)[0].y
	for at in V2Layout.outline(room):
		z = maxf(z, at.y)
	z -= V2Layout.HALF_WALL
	_block("Trunk", "cylinder", Vector3(2.0 * TRUNK + 0.06, V2Layout.top_y(room), 2.0 * TRUNK + 0.06), Vector3(0, V2Layout.top_y(room) / 2.0, z))
	var side := (HOUSING - HOUSING_HOLE) / 2.0
	var mid := (HOUSING + HOUSING_HOLE) / 4.0
	var long := HOUSING * 0.42
	for at in DRIVES:
		for i in 8:
			var way := Vector2.from_angle(i * PI / 4.0)
			_block("Housing", "box", Vector3(side, long, HOUSING_DEEP), Vector3(at.x + way.x * mid, at.y + way.y * mid, z - HOUSING_DEEP / 2.0), Vector3(0, 0, i * PI / 4.0))
	for way: float in [-1.0, 1.0]:
		_block("Post", "box", Vector3(POST.y, TIERS[3], POST.z), Vector3(way * POST.x, TIERS[3] / 2.0, z - POST.z / 2.0))
		for y in PIPES_AT:
			_block("Feed", "cylinder", Vector3(0.26, 1.3, 0.26), Vector3(way * 1.5, y, z - 0.2), Vector3(0, 0, PI / 2.0))
	# The long lamps on the slopes, over people's heads.
	var over := TIERS[3] - SEAM - 0.1 * sqrt(0.5)
	for way: float in [-1.0, 1.0]:
		_block("SlopeLamp", "box", Vector3(0.21, 0.26, 1.7), Vector3(way * (V2Layout.outline(room)[1].abs().x - V2Layout.HALF_WALL + over), SEAM - 0.1 * sqrt(0.5), LAMP_Z), Vector3(0, 0, way * PI / 4.0))
	super()


func _block(title: String, shape: String, size: Vector3, at: Vector3, turn := Vector3.ZERO) -> void:
	var out := GrayBlock.new()
	out.name = title
	out.shape = shape
	out.size = size
	out.position = at
	out.rotation = turn
	out.drawn = false
	add_child(out, true)


func _dress() -> void:
	var walls := WornKit.new(230)
	walls.handles = false
	walls.tidy()
	for wall in wall_count():
		if wall_faces(wall).y < 0.7:
			_wall_bays(walls, wall)
	_fore(walls)
	_frames(walls)
	_corners(walls)
	_add_still(walls, "Dressing1")
	var rest := WornKit.new(231)
	rest.handles = false
	rest.tidy()
	_ceiling(rest)
	_deck(rest)
	_pipes(rest)
	_dress_doorways(rest, V2Layout.data.floors.crew - 0.5)
	_add_still(rest, "Dressing2")
	var stern := WornKit.new(233)
	stern.handles = false
	stern.tidy()
	_stern(stern)
	_add_still(stern, "Stern")
	var things := WornKit.new(232)
	things.tidy()
	_column(things)
	_console(things, get_node("Terminal"), Vector3(-1.9, 0, 12.91), 0.0)
	_console(things, get_node("Terminal2"), Vector3(-6.1, 0, 19.45), PI / 2.0)
	_bench(things, get_node("Workbench"))
	add_child(things.build("Furniture"))
	_alarm_lenses()


## The undrawn shell throws the walls' shadows.
func _add_still(kit: WornKit, title: String) -> void:
	var mesh := kit.build(title)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


# --- Walls -----------------------------------------------------------------------------------

## A place on a wall's face, `t` of the way along it at height `y`.
func _on(wall: int, t: float, y: float) -> Vector3:
	var a := _corner(wall, y, false)
	var b := _corner(wall + 1, y, false)
	var at := a.lerp(b, t)
	return Vector3(at.x, y, at.y)


func _name_of(wall: int) -> String:
	var into := wall_faces(wall)
	if into.y < -0.7:
		return "stern"
	var side := "port" if into.x > 0.0 else "starboard"
	return side if absf(into.y) < 0.02 else side + "_aft"


## The part of a wall between two places along it and two heights, and the way it faces.
func _quad(wall: int, t0: float, t1: float, low: float, high: float) -> Array:
	var corners := PackedVector3Array([_on(wall, t0, low), _on(wall, t1, low), _on(wall, t1, high), _on(wall, t0, high)])
	var out := (corners[1] - corners[0]).cross(corners[3] - corners[0]).normalized()
	if out.dot(Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)) < 0.0:
		out = -out
	return [corners, out]


## A flat sheet over a quad, its face `front` off the wall's.
func _sheet(kit: WornKit, quad: Array, tint: String, front: float, deep := 0.016, gap := WornKit.GAP) -> void:
	var corners: PackedVector3Array = quad[0].duplicate()
	# At the foot, which leans out, "off" is level: the sheet stays between the same heights.
	var out: Vector3 = quad[1]
	var level := Vector3(out.x, 0, out.z).normalized() if out.y > 0.1 else out
	for i in corners.size():
		corners[i] += level * front - out * deep
	piece(kit, tint, corners, quad[1], deep, gap)


func _upright(wall: int, t0: float, t1: float, low: float, high: float) -> ShipKit.Wall:
	var into := Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
	var out := ShipKit.Wall.new()
	var x := Vector3.UP.cross(into)
	var a := _on(wall, t0, low)
	var b := _on(wall, t1, low)
	out.frame = Transform3D(Basis(x, Vector3.UP, into), a if a.dot(x) < b.dot(x) else b)
	out.length = a.distance_to(b)
	out.height = high - low
	return out


func _wall_bays(kit: WornKit, wall: int) -> void:
	var title := _name_of(wall)
	var designs: Array = BAYS[title]
	var stern := title == "stern"
	if stern:  # Behind the posts in its corners.
		_sheet(kit, _quad(wall, 0.0, 1.0, TIERS[1], TIERS[3]), "soot", -0.014, 0.006, 0.0)
	for i in designs.size():
		var t0 := float(i) / designs.size()
		var t1 := float(i + 1) / designs.size()
		# Counted from the bow, or from port, whichever way the wall runs.
		var first := _on(wall, 0.0, 2.0)
		var last := _on(wall, 1.0, 2.0)
		var flipped := first.x > last.x if stern else first.z > last.z
		var number := designs.size() - 1 - i if flipped else i
		var tint: String = SLOPE_TINTS[(number + wall) % SLOPE_TINTS.size()]
		# The foot: flat, because the rail runs just in front of where it leans. Beside the
		# stern ladder it's further back still.
		var back := -0.012
		if title == "port" and number == 0:
			back = -0.095
		if stern:
			back = 0.014
		# The stern's run on behind the leaning side walls, so that no crack shows in the corners.
		var u0 := t0 - (0.01 if stern and i == 0 else 0.0)
		var u1 := t1 + (0.01 if stern and i == designs.size() - 1 else 0.0)
		var past := 0.0 if stern else 0.007  # Past the bend, where two feet lean apart.
		_sheet(kit, _quad(wall, u0 - past, u1 + past, TIERS[0], TIERS[1]), "soot", back - 0.012, 0.006, 0.0)
		_sheet(kit, _quad(wall, u0, u1, TIERS[0], 0.62), "gun", back)
		_sheet(kit, _quad(wall, u0, u1, 0.62, TIERS[1]), tint, back)
		for t: float in [0.04, 0.5, 0.96]:
			for y: float in [0.1, 0.54, 0.72, 1.3]:
				var quad := _quad(wall, t0, t1, TIERS[0], TIERS[1])
				var out: Vector3 = quad[1]
				var at := _on(wall, lerpf(t0, t1, t), y) + out * back
				kit.bolt(Transform3D(Basis(Quaternion(Vector3.BACK, out)), at), 0.014, 0.008)
		for tier: int in [1, 2]:
			var s0 := t0
			var s1 := t1
			if stern:  # The posts in the corners cover what's left.
				var clear := 0.05 / wall_length(wall)
				s0 = maxf(s0, clear)
				s1 = minf(s1, 1.0 - clear)
			var on := _upright(wall, s0, s1, TIERS[tier], TIERS[tier + 1])
			var design: String = designs[number][tier - 1]
			V2Panels.bay(kit, on, design, PAINT if (number + tier) % 2 else PAINT_2)
		# The top, leaning in: two sheets, the lower one raised.
		var soot := _quad(wall, t0, t1, TIERS[3], TIERS[4])
		_sheet(kit, soot, "soot", -0.008, 0.006, 0.0)
		_sheet(kit, _quad(wall, t0, t1, TIERS[3], SEAM), tint, 0.02)
		_sheet(kit, _quad(wall, t0, t1, SEAM, TIERS[4]), SLOPE_TINTS[(number + wall + 2) % SLOPE_TINTS.size()], 0.008)
		for y: float in [TIERS[3] + 0.15, SEAM - 0.15, SEAM + 0.15, TIERS[4] - 0.14]:
			for t: float in [0.06, 0.94]:
				var out: Vector3 = soot[1]
				var at := _on(wall, lerpf(t0, t1, t), y) + out * (0.02 if y < SEAM else 0.008)
				kit.bolt(Transform3D(Basis(Quaternion(Vector3.BACK, out)), at), 0.016, 0.01)
	if not stern:
		_on_slope(kit, wall, designs.size())
	# The bends are covered.
	for y: float in [TIERS[3]]:
		kit.tube("gun", 0.05, [_on(wall, 0.0, y), _on(wall, 1.0, y)], Transform3D.IDENTITY, false)
	if not stern:
		var up: Vector3 = _quad(wall, 0, 1, 0, 1.4)[1]
		var into := Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
		var off := into * -0.012 if up.y > 0.0 else Vector3.ZERO
		kit.tube("gun", 0.03, [_on(wall, 0.0, TIERS[1]) + off, _on(wall, 1.0, TIERS[1]) + off], Transform3D.IDENTITY, false)


## What's on the part that leans in: vents, hatches, bays of cable and a long lamp, as in the picture.
func _on_slope(kit: WornKit, wall: int, bays: int) -> void:
	for i in bays:
		var t := (i + 0.5) / bays
		var out: Vector3 = _quad(wall, 0, 1, TIERS[3], TIERS[4])[1]
		var along := (_on(wall, 1.0, 6.0) - _on(wall, 0.0, 6.0)).normalized()
		if along.cross(Vector3.UP).dot(out) < 0.0:
			along = -along
		var face := func(at: float, y: float, off: float) -> Transform3D:
			return Transform3D(Basis(along, out.cross(along), out), _on(wall, at, y) + out * off)
		match (i + wall) % 3:
			0:
				kit.vent("ash", Vector2(1.0, 0.55), face.call(t - 0.12 / bays, 5.75, 0.02))
				kit.hatch("ash", "oxide", Vector2(0.6, 0.6), face.call(t + 0.26 / bays, 7.0, 0.008))
			1:
				kit.open_bay("ash", Vector2(1.1, 0.6), face.call(t, 5.85, 0.02))
				kit.vent("gun", Vector2(0.7, 0.4), face.call(t + 0.2 / bays, 7.1, 0.008))
			_:
				kit.hatch("ash", "putty", Vector2(0.7, 0.7), face.call(t - 0.2 / bays, 5.85, 0.02))
				kit.dials("ash", Vector2(0.55, 0.3), face.call(t + 0.2 / bays, 5.8, 0.02))
	if absf(wall_faces(wall).y) < 0.02:  # Over the platforms.
		var up: Vector3 = _quad(wall, 0, 1, TIERS[3], TIERS[4])[1]
		var t := inverse_lerp(_on(wall, 0.0, 6.0).z, _on(wall, 1.0, 6.0).z, LAMP_Z)
		kit.tube_lamp(Transform3D(Basis(Vector3.BACK, up.cross(Vector3.BACK), up), _on(wall, t, SEAM) + up * 0.009), 1.5, "amber", true)


# --- The stern ---------------------------------------------------------------------------------

## Relief over the stern's panels: the housings round the drives, the trunk between them with a
## window on each deck, the pipes that join them, and a post on each side.
func _stern(kit: WornKit) -> void:
	var z := wall_at("aft")
	var back := Vector3(0, PI, 0)
	for number in DRIVES.size():
		var at := DRIVES[number]
		var tint: String = ["umber", "alloy", "alloy", "umber"][number]
		var outer := WornKit.octagon(Vector2.ONE * HOUSING, HOUSING * 0.2929)
		var hole := WornKit.octagon(Vector2.ONE * HOUSING_HOLE, HOUSING_HOLE * 0.2929)
		kit.prism(tint, outer, HOUSING_DEEP - 0.06, ShipKit.at(at.x, at.y, z - (HOUSING_DEEP - 0.06) / 2.0, back), hole)
		kit.prism("gun", WornKit.octagon(Vector2.ONE * (HOUSING - 0.1), (HOUSING - 0.1) * 0.2929), 0.06, ShipKit.at(at.x, at.y, z - HOUSING_DEEP + 0.03, back), hole)
		for i in 8:
			for k: float in [-0.3, 0.3]:
				var way := Vector2.from_angle(i * PI / 4.0) * (HOUSING + HOUSING_HOLE - 0.1) / 4.0 + Vector2.from_angle(i * PI / 4.0 + PI / 2.0) * k
				kit.bolt(ShipKit.at(at.x + way.x, at.y + way.y, z - HOUSING_DEEP, back), 0.026, 0.012)
			if i % 2:  # Ribs on its slanted sides.
				var out := Vector2.from_angle(i * PI / 4.0) * (HOUSING / 2.0 - 0.03)
				kit.block("gun", Vector3(0.07, 0.6, HOUSING_DEEP - 0.1), ShipKit.at(at.x + out.x, at.y + out.y, z - HOUSING_DEEP / 2.0 + 0.03, Vector3(0, 0, i * PI / 4.0)))
	_trunk(kit, z)
	for side: float in [-1.0, 1.0]:
		var x := side * POST.x
		kit.block("gun", Vector3(POST.y, TIERS[3], POST.z - 0.02), ShipKit.at(x, TIERS[3] / 2.0, z - POST.z / 2.0 + 0.01))
		kit.block("umber", Vector3(POST.y * 0.55, TIERS[3] - 0.5, 0.02), ShipKit.at(x, TIERS[3] / 2.0, z - POST.z + 0.01))
		for i in 9:
			kit.bolt(ShipKit.at(x, 0.5 + i * (TIERS[3] - 1.0) / 8.0, z - POST.z, back), 0.024, 0.008)
		for y in PIPES_AT:
			var tint := "oxide" if y < 3.0 else "sand"
			kit.tube(tint, 0.11, [Vector3(side * 0.88, y, z - 0.2), Vector3(side * 2.1, y, z - 0.2)], Transform3D.IDENTITY, false, 0.5, 0.15, 16)
			for at: float in [1.02, 1.5, 1.98]:
				kit.tube("gun", 0.128, [Vector3(side * (at - 0.03), y, z - 0.2), Vector3(side * (at + 0.03), y, z - 0.2)], Transform3D.IDENTITY, false, 0.55, 0.0, 16)


## The trunk everything the drives burn and make goes through, with its bands and two windows.
func _trunk(kit: WornKit, z: float) -> void:
	var top := V2Layout.top_y(room)
	var up := ShipKit.at(0, 0, z, Vector3(-PI / 2.0, PI / 8.0, 0))
	var column := func(tint: String, low: float, high: float, apothem: float) -> void:
		var r := apothem / cos(PI / 8.0)
		kit.turned(tint, [Vector2(0, low), Vector2(r, low), Vector2(r, high), Vector2(0, high)], up, 0.55, 0.05, 8)
	column.call("umber", 0.0, top, TRUNK - 0.05)
	for band: Array in [[0.0, 0.3, 0.0], [1.0, 1.14, 0.015], [3.3, 3.62, 0.0], [4.32, 4.46, 0.015], [6.75, 6.9, 0.015], [top - 0.22, top, 0.0]]:
		column.call("gun", band[0], band[1], TRUNK - band[2])
	for y: float in [2.2, 5.5]:  # A window onto what glows inside.
		for i: int in [-1, 0, 1]:
			var turn := Vector3(0, PI + i * PI / 4.0, 0)
			var face := ShipKit.at(0, 0, z) * ShipKit.at(0, y, 0, turn) * ShipKit.at(0, 0, TRUNK - 0.05)
			if i == 0:
				var hole := WornKit.octagon(Vector2(0.44, 0.44), 0.129)
				kit.lamp("amber", Vector3(0.46, 0.46, 0.01), face * ShipKit.at(0, 0, 0.004), 0.5)
				kit.prism("brass", WornKit.octagon(Vector2(0.64, 0.64), 0.187), 0.05, face * ShipKit.at(0, 0, 0.025), hole)
				for k in 8:
					var on := Vector2.from_angle(k * PI / 4.0) * 0.27
					kit.bolt(face * ShipKit.at(on.x, on.y, 0.05), 0.018, 0.01)
				kit.block("gun", Vector3(0.035, 0.44, 0.02), face * ShipKit.at(0, 0, 0.03))
				kit.name_plate("MAIN TRUNK" if y < 3.0 else "HOT", face * ShipKit.at(0, -0.72, 0), 0.56, "oxide")
			else:
				kit.vent("ash", Vector2(0.5, 0.75), face)
				kit.dials("ash", Vector2(0.5, 0.26), face * ShipKit.at(0, -0.72, 0))


## The wall with the doors, up to the observation deck. Flat beside the rails.
func _fore(kit: WornKit) -> void:
	var z := wall_at("fore")
	var taken := door_spans("fore")
	var flat: Array[Vector2] = [Vector2(-1.4, -0.9 - DOOR_SIDE), Vector2(0.9 + DOOR_SIDE, 1.4)]
	taken.append_array(flat)
	for one in flat:
		flat_plates(kit, flat_wall("fore", z, one.x, one.y, 0.0, 3.0), ["gun"])
	var designs: Array[String] = ["steel", "vent", "service", "moulded", "patched", "ribbed"]
	var number := 0
	for free in between(-5.4, 5.4, taken):
		V2Panels.bay(kit, flat_wall("fore", z, free.x, free.y, 0.0, 3.0), designs[number % designs.size()], PAINT if number % 2 else PAINT_2)
		number += 1
	for side: float in [-1.0, 1.0]:  # The corners, where the side walls lean away.
		piece(kit, "gun", [Vector3(side * 5.36, 0, z), Vector3(side * 5.54, 0, z), Vector3(side * 6.92, 1.4, z), Vector3(side * 6.8, 3.012, z), Vector3(side * 5.36, 3.012, z)], Vector3.BACK, 0.02)


## Heavy frames up the side walls and into the ceiling's beams, flat at the foot.
func _frames(kit: WornKit) -> void:
	const WIDE := 0.136
	for wall in wall_count():
		var title := _name_of(wall) if wall_faces(wall).y < 0.7 else ""
		if title not in ["port", "starboard"]:
			continue
		var a := _on(wall, 0.0, 2.0).z
		var b := _on(wall, 1.0, 2.0).z
		for z: float in FRAMES:
			var t := clampf(inverse_lerp(a, b, z), 0.0, 1.0)
			var half := WIDE / absf(b - a)
			var end := 0.006 / absf(b - a)
			var t0 := clampf(t - half, end, 1.0 - end)
			var t1 := clampf(t + half, end, 1.0 - end)
			_sheet(kit, _quad(wall, clampf(t - half, 0.0, 1.0), clampf(t + half, 0.0, 1.0), TIERS[0], TIERS[1]), "gun", -0.005, 0.02, 0.0)
			# One piece up to where the wall leans in, and a thinner one from there.
			for part: Vector2 in [Vector2(TIERS[1] + 0.005, TIERS[3] - 0.005), Vector2(TIERS[3], TIERS[4])]:
				var leans := part.x > TIERS[2]
				var in_by := end if leans else 0.0
				var quad := _quad(wall, t0 + in_by, t1 - in_by, part.x, part.y)
				var deep := 0.046 if leans else 0.078
				_sheet(kit, quad, "gun", deep, deep, 0.0)
				var out: Vector3 = quad[1]
				var narrow := half * 0.6
				_sheet(kit, _quad(wall, clampf(t - narrow, 2.0 * end, 1.0 - 2.0 * end), clampf(t + narrow, 2.0 * end, 1.0 - 2.0 * end), part.x + 0.04, part.y - 0.04), "iron", deep + 0.012, 0.012, 0.0)
				var bolts := 4 if leans else 9
				for i in bolts:
					var at := _on(wall, clampf(t, narrow, 1.0 - narrow), lerpf(part.x + 0.2, part.y - 0.2, i / (bolts - 1.0))) + out * (deep + 0.012)
					kit.bolt(Transform3D(Basis(Quaternion(Vector3.BACK, out)), at), 0.02, 0.012)


## A post up every corner from over the rail, which covers where two walls' panels end.
func _corners(kit: WornKit) -> void:
	for wall in wall_count():
		if wall_faces(wall).y < 0.7:
			for t: float in ([0.0, 1.0] if wall_faces((wall + 1) % wall_count()).y >= 0.7 else [0.0]):
				kit.tube("gun", 0.055, [_on(wall, t, TIERS[1]), _on(wall, t, TIERS[3]), _on(wall, t, TIERS[4])], Transform3D.IDENTITY, false)


# --- Over and under ----------------------------------------------------------------------------

func _ceiling(kit: WornKit) -> void:
	var top := V2Layout.top_y(room)
	const HALF := 2.7
	const FORE := 12.9
	const AFT := 24.2
	V2Panels.ceiling(kit, Rect2(-HALF, FORE, 2.0 * HALF, AFT - FORE), top, LAMPS, ["umber", "gun", "alloy", "umber"], Vector2(1.8, 2.3))
	for at in LAMPS:
		lamp_tray(kit, Vector3(at.x, top, at.y), true)
	# Beside that, pieces cut to the walls.
	var half := func(z: float) -> float:
		var out := 0.0
		for wall in wall_count():
			var a := _on(wall, 0.0, top)
			var b := _on(wall, 1.0, top)
			if a.x > 0.0 and b.x > 0.0 and absf(a.z - b.z) > 0.05 and z > minf(a.z, b.z) - 0.02 and z < maxf(a.z, b.z) + 0.02:
				out = maxf(out, lerpf(a.x, b.x, clampf(inverse_lerp(a.z, b.z, z), 0.0, 1.0)))
		return out
	var bend := 20.2  # Where the side walls turn in, at the ceiling.
	for wall in wall_count():
		if absf(wall_faces(wall).y) < 0.02:
			bend = maxf(_on(wall, 0.0, top).z, _on(wall, 1.0, top).z)
	var rows: Array[float] = [FORE, 15.2, 17.7, bend, 22.2, AFT]
	for side: float in [-1.0, 1.0]:
		for i in rows.size() - 1:
			var corners := PackedVector3Array([Vector3(side * HALF, top, rows[i]), Vector3(side * half.call(rows[i]), top, rows[i]),
				Vector3(side * half.call(rows[i + 1]), top, rows[i + 1]), Vector3(side * HALF, top, rows[i + 1])])
			for layer: Array in [["soot", -0.008, 0.006, 0.0], [["umber", "gun", "alloy"][(i + int(side)) % 3], -0.016, 0.016, WornKit.GAP]]:
				var at := PackedVector3Array()
				for corner in corners:
					at.append(corner + Vector3.UP * (layer[1] + (layer[2] if layer[0] != "soot" else 0.0)))
				piece(kit, layer[0], at, Vector3.DOWN, layer[2], layer[3])
	for z: float in FRAMES:
		var wide: float = 2.0 * half.call(z) - 0.02
		var on := ceiling_wall(Rect2(-wide / 2.0, z - 0.14, wide, 0.28), top)
		for band in BANDS:
			kit.plate("gun", Vector2(band.x, wide), on.at(0.14, wide / 2.0), band.y)


func _deck(kit: WornKit) -> void:
	const GRID := Rect2(-2.6, 15.0, 5.2, 5.2)
	const HALF := 4.6
	kit.deck(Rect2(-HALF, 12.9, 2.0 * HALF, GRID.position.y - 12.9), 0.0, 1.5)
	kit.deck(Rect2(-HALF, GRID.end.y, 2.0 * HALF, 24.2 - GRID.end.y), 0.0, 1.5)
	for side: float in [-1.0, 1.0]:
		var strip := Rect2(GRID.end.x if side > 0.0 else -HALF, GRID.position.y, HALF - GRID.end.x, GRID.size.y)
		kit.deck(strip, 0.0, 1.5)
		grated(kit, Rect2(HALF if side > 0.0 else -5.5, 12.9, 0.9, 11.3), 0.0)
	grated(kit, GRID, 0.0)


## Pipes that go somewhere: along the foot of the side walls and under where they lean in, and
## from the cap of the gas column over the ceiling to the trunk in the stern.
func _pipes(kit: WornKit) -> void:
	for wall in wall_count():
		if wall_faces(wall).y >= 0.7 or _name_of(wall) == "stern":
			continue
		var into := Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
		for run: Array in [[0.2, "oxide"], [0.42, "petrol"]]:
			kit.duct([_on(wall, 0.01, run[0]) + into * 0.045, _on(wall, 0.99, run[0]) + into * 0.045], 0.038, run[1])
		kit.duct([_on(wall, 0.01, 5.03) + into * 0.06, _on(wall, 0.99, 5.03) + into * 0.06], 0.045, "sand")
	# From the column's cap over the ceiling to the trunk.
	for side: float in [-1.0, 1.0]:
		kit.duct([Vector3(side * 0.42, 7.74, 18.1), Vector3(side * 0.42, 7.74, 23.28)], 0.045, "sand")
		kit.duct([Vector3(side * 0.56, 7.74, 18.0), Vector3(side * 0.56, 7.74, 23.4)], 0.035, "oxide")


# --- The gas column --------------------------------------------------------------------------------

## Its heavy foot, its cap and the cage round the fuel cells. All inside the GasColumn block.
func _column(kit: WornKit) -> void:
	var up := ShipKit.at(COLUMN.x, 0, COLUMN.z, Vector3(-PI / 2.0, 0, 0))
	(get_node("GasColumnTop") as GrayBlock).drawn = false
	kit.turned("gun", [Vector2(1.3, 0), Vector2(1.3, 0.16), Vector2(1.12, 0.22), Vector2(1.12, 0.26)], up, 0.5, 0.3, 32)
	kit.turned("umber", [Vector2(1.12, 0.26), Vector2(1.12, 0.95)], up, 0.55, 0.1, 32)
	kit.turned("brass", [Vector2(1.12, 0.95), Vector2(1.19, 1.0), Vector2(1.19, 1.12), Vector2(1.13, 1.17), Vector2(0, 1.17)], up, 0.45, 0.45, 32)
	kit.turned("brass", [Vector2(0, 5.43), Vector2(1.11, 5.43), Vector2(1.18, 5.48), Vector2(1.18, 5.66), Vector2(1.08, 5.7)], up, 0.45, 0.45, 32)
	kit.turned("sand", [Vector2(1.08, 5.7), Vector2(1.1, 5.82), Vector2(0.62, 6.5), Vector2(0.54, 6.55)], up, 0.5, 0.15, 32)
	kit.turned("brass", [Vector2(0.6, 6.55), Vector2(0.62, 6.72), Vector2(0.48, 6.78)], up, 0.45, 0.45, 32)
	kit.turned("sand", [Vector2(0.42, 6.78), Vector2(0.42, 7.64)], up, 0.5, 0.15, 24)
	kit.turned("gun", [Vector2(0.42, 7.64), Vector2(0.66, 7.66), Vector2(0.66, 7.82)], up, 0.5, 0.3, 24)
	for i in 24:
		var way := Vector2.from_angle(i * TAU / 24.0)
		for at: Array in [[1.19, 1.06], [1.18, 5.57], [1.12, 0.34]]:
			var out := Vector3(way.x, 0, way.y)
			kit.bolt(Transform3D(Basis(Quaternion(Vector3.BACK, out)), COLUMN + out * at[0] + Vector3.UP * at[1]), 0.022, 0.012)
	# The cage: none of its bars in front of a cell's middle.
	for i in 12:
		var way := Vector2.from_angle((i + 0.5) * TAU / 12.0) * 1.09
		var at := COLUMN + Vector3(way.x, 0, way.y)
		kit.tube("iron", 0.022, [at + Vector3.UP * 1.14, at + Vector3.UP * 5.45], Transform3D.IDENTITY, false, 0.42, 0.45, 8)
	for y: float in [2.55, 4.15]:
		var ring := PackedVector3Array()
		for i in 49:
			var way := Vector2.from_angle(i * TAU / 48.0) * 1.09
			ring.append(COLUMN + Vector3(way.x, y, way.y))
		kit.tube("gun", 0.04, ring)
	# The spindle between the cells, with a feed to each.
	kit.tube("gun", 0.11, [COLUMN + Vector3.UP * 1.15, COLUMN + Vector3.UP * 5.45], Transform3D.IDENTITY, false, 0.55, 0.0, 14)
	for at: Vector3 in [Vector3(0, 0, -0.6), Vector3(-0.52, 0, 0.3), Vector3(0.52, 0, 0.3)]:
		for y: float in [1.2, 5.4]:
			kit.tube("brass", 0.06, [COLUMN + Vector3.UP * y, COLUMN + at * 0.55 + Vector3.UP * y], Transform3D.IDENTITY, false)
	kit.hazard(Vector2(0.9, 0.09), ShipKit.at(0, 0.45, COLUMN.z - 1.125, Vector3(0, PI, 0)))


# --- What's to work at -------------------------------------------------------------------------------

func _console(kit: WornKit, block: GrayBlock, at: Vector3, turn: float) -> void:
	block.drawn = false
	V2Fittings.terminal(kit, ShipKit.at(at.x, at.y, at.z, Vector3(0, turn, 0)), "working" if turn else "screen")


## A workbench in the corner, and the tools on a board over it.
func _bench(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var mid := block.position
	var floor_at := Vector3(mid.x, 0, mid.z)
	kit.block("steel", Vector3(0.68, 0.05, 0.53), ShipKit.at(mid.x, 0.8, mid.z), 0.4, 0.5)
	kit.block("petrol", Vector3(0.6, 0.5, 0.45), ShipKit.at(mid.x, 0.49, mid.z - 0.02))
	for y: float in [0.34, 0.5, 0.66]:
		kit.plate("oxide" if y > 0.6 else "petrol", Vector2(0.54, 0.14), ShipKit.at(mid.x, y, mid.z + 0.205), 0.016)
		kit.block("iron", Vector3(0.16, 0.022, 0.02), ShipKit.at(mid.x, y + 0.02, mid.z + 0.232), 0.42, 0.45)
	for x: float in [-0.31, 0.31]:
		for z: float in [-0.23, 0.23]:
			kit.block("gun", Vector3(0.05, 0.78, 0.05), ShipKit.at(floor_at.x + x, 0.39, floor_at.z + z))
	# A vise, a box and a spanner.
	kit.block("gun", Vector3(0.12, 0.08, 0.14), ShipKit.at(mid.x - 0.22, 0.865, mid.z + 0.12))
	kit.block("iron", Vector3(0.14, 0.05, 0.03), ShipKit.at(mid.x - 0.22, 0.91, mid.z + 0.2), 0.42, 0.45)
	kit.block("oxide", Vector3(0.24, 0.1, 0.16), ShipKit.at(mid.x + 0.17, 0.875, mid.z - 0.1, Vector3(0, 0.2, 0)))
	kit.block("bare", Vector3(0.26, 0.014, 0.028), ShipKit.at(mid.x + 0.06, 0.832, mid.z + 0.14, Vector3(0, -0.35, 0)), 0.35, 0.6)
	var z := wall_at("fore")
	var board := ShipKit.at(5.0, 1.55, z + 0.05)
	kit.plate("umber", Vector2(0.84, 0.7), board, 0.02)
	kit.bolts(board * ShipKit.at(0, 0, 0.02), Vector2(0.84, 0.7), 0.04)
	for i in 4:
		var x := -0.28 + i * 0.13
		var long := 0.34 - i * 0.045
		kit.block("bare", Vector3(0.028, long, 0.012), board * ShipKit.at(x, 0.2 - long / 2.0, 0.036), 0.35, 0.6)
		kit.prism("bare", WornKit.octagon(Vector2(0.07, 0.07), 0.022), 0.019, board * ShipKit.at(x, 0.2 - long, 0.036))
		kit.bolt(board * ShipKit.at(x, 0.23, 0.02), 0.012, 0.03)
	kit.block("vinyl", Vector3(0.05, 0.16, 0.03), board * ShipKit.at(0.25, -0.02, 0.04))
	kit.block("iron", Vector3(0.14, 0.06, 0.035), board * ShipKit.at(0.25, 0.09, 0.042), 0.42, 0.45)
	kit.name_plate("PUT IT BACK", board * ShipKit.at(0, -0.25, 0.02), 0.6, "oxide")
