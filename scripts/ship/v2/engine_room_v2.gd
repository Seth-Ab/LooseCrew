class_name V2EngineRoom
extends WornRoom
## The engine room, two decks tall and the heart of the ship: a multi-level industrial space
## with a sunken open-grating walkway round the gas column (glowing fuel pipes and wet bilge
## underneath), raised machine beds with compressors, condensers, a generator, a pump skid and
## a steam-venting valve manifold to wind around, a stepped-up stern drive deck, and four deep
## thruster bays (engine_bay_v2.gd) flanking the central stern trunk.
##
## The observation deck and its catwalks (observation_v2.gd) stand in it. This room has the walls
## and the ceiling for all of it.

const STEAM_SHADER := preload("res://scripts/ship/v2/engine_steam.gdshader")
const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")
const EngineMachineryV2 := preload("res://scripts/ship/v2/engine_machinery_v2.gd")

## Where the walls bend and where the observation deck's floor is, from the deck up.
const TIERS: Array[float] = [0.0, 1.4, 3.5, 5.2, 7.8]
## Where the two sheets over the last bend meet.
const SEAM := 6.5
## What the two upright tiers of each bay are, from the bow or from port. No lockers anywhere:
## the starboard bays behind and beside the oxygen recycler are scrubber & air-manifold walls.
const BAYS := {
	"port": [["plain", "steel"], ["service", "ribbed"], ["cables", "vent"]],
	"port_aft": [["vent", "moulded"], ["patched", "service"]],
	"stern": [["pipes", "steel"], ["plain", "ribbed"], ["cables", "service"], ["service", "cables"], ["ribbed", "plain"], ["vent", "steel"]],
	"starboard_aft": [["pipes", "patched"], ["cables", "steel"]],
	"starboard": [["steel", "pipes"], ["scrubber", "moulded"], ["scrubber", "pipes"]],
}
const PAINT := {"main": "umber", "lower": "alloy", "kick": "gun", "header": "ash", "accent": "oxide"}
const PAINT_2 := {"main": "ash", "lower": "umber", "kick": "gun", "header": "umber", "accent": "petrol"}
const SLOPE_TINTS: Array[String] = ["umber", "gun", "alloy", "umber", "ash"]
## Where the frames up the side walls and the beams over the ceiling are.
const FRAMES: Array[float] = [15.5, 18.0]
const LAMPS: Array[Vector2] = [Vector2(-3.3, 13.95), Vector2(3.3, 13.95), Vector2(-1.7, 21.3), Vector2(1.7, 21.3)]
const COLUMN := Vector3(0, 0, 17.6)
## Sunken pit cutout in the main deck slab (single hole for V2Room._slab).
const PIT_HOLE := Rect2(-3.30, 14.10, 6.60, 6.25)
const PIT := V2Layout.ENGINE_PIT
const PIT_Y := V2Layout.ENGINE_PIT_Y
const BILGE_Y := V2Layout.ENGINE_BILGE_Y
const STERN_Z := V2Layout.ENGINE_STERN_Z
const STERN_RAMP := V2Layout.ENGINE_STERN_RAMP
const STERN_Y := V2Layout.ENGINE_STERN_Y
## The stern's relief. The drives' housings: eight-sided, this wide and deep, round a hole for the
## drive's mount. The trunk: the back half of an eight-sided column in the middle of the wall.
const DRIVES: Array[Vector2] = [Vector2(-3.4, 1.9), Vector2(3.4, 1.9), Vector2(-3.4, 5.9), Vector2(3.4, 5.9)]
const HOUSING := 2.7
const HOUSING_HOLE := 2.24
const HOUSING_DEEP := 0.4
const TRUNK := 0.95
## The posts between the lower drives and the corners: middle, and how wide and deep.
const POST := Vector3(5.1, 0.36, 0.5)
const LAMP_Z := 16.7
const PIPES_AT: Array[float] = [2.45, 5.9]

var _flywheel: Node3D
var _pump_rotor: Node3D


## What's solid of the relief and sunken grating slabs, for players and for the rails.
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
	# Solid walkable grating deck slabs spanning over the glowing pipe bilge at y = PIT_Y.
	# Four rectangles framing the gas column so players walk cleanly at y = -0.32 while
	# looking straight through the open iron bars into the y = -0.60 bilge.
	const GRATE_H := 0.06
	var gy := PIT_Y - GRATE_H / 2.0
	_block("PitGrateFore", "box", Vector3(PIT.size.x, GRATE_H, 16.24 - PIT.position.y), Vector3(0, gy, (PIT.position.y + 16.24) / 2.0))
	_block("PitGrateAft", "box", Vector3(PIT.size.x, GRATE_H, 19.70 - 18.96), Vector3(0, gy, (18.96 + 19.70) / 2.0))
	_block("PitGrateAftMid", "box", Vector3(2.50, GRATE_H, 19.95 - 19.70), Vector3(0, gy, (19.70 + 19.95) / 2.0))
	for sx: float in [-1.0, 1.0]:
		_block("PitGrateSide", "box", Vector3(PIT.end.x - 1.36, GRATE_H, 18.96 - 16.24), Vector3(sx * (1.36 + PIT.end.x) / 2.0, gy, 17.6))
	super()


func _process(delta: float) -> void:
	if _flywheel:
		_flywheel.rotate_z(1.15 * delta)
	if _pump_rotor:
		_pump_rotor.rotate_y(1.55 * delta)


## Overrides V2Room._floor_and_ceiling() to cut the sunken grated walkway pit around the gas
## column (down to y -0.60 inside the hull) with 5 smooth walkable ramps, plus the raised stern
## drive platform (+0.24 m) and its wide central ramp.
func _floor_and_ceiling() -> void:
	var ceiling_holes: Array[Rect2] = []
	for ladder: Dictionary in V2Layout.data.ladders.values():
		if ladder.opening != null and ladder.from == room and not V2Layout.is_tall(room):
			var hole := Rect2(ladder.opening[0], ladder.opening[2], ladder.opening[1] - ladder.opening[0], ladder.opening[3] - ladder.opening[2])
			ceiling_holes.append(_to_the_wall(hole))
	_slab("floor", [PIT_HOLE], func(_z: float) -> float: return -SLAB, func(_z: float) -> float: return 0.0)
	_slab("panel", ceiling_holes, func(z: float) -> float: return V2Layout.ceiling_y(room, z),
		func(z: float) -> float: return V2Layout.ceiling_y(room, z) + SLAB)
	# Solid bilge floor under the entire pit hole (0.15 m thick down to y -0.75, well inside hull).
	_box("floor", Vector3(PIT_HOLE.position.x - 0.08, BILGE_Y - 0.15, PIT_HOLE.position.y - 0.08),
		Vector3(PIT_HOLE.end.x + 0.08, BILGE_Y, PIT_HOLE.end.y + 0.08))
	# Sealed vertical pit perimeter walls closing any gap between y = 0 and y = -0.60.
	_box("wall", Vector3(PIT_HOLE.position.x - 0.08, BILGE_Y, PIT_HOLE.position.y - 0.08), Vector3(PIT_HOLE.end.x + 0.08, 0.0, PIT_HOLE.position.y))
	_box("wall", Vector3(PIT_HOLE.position.x - 0.08, BILGE_Y, PIT_HOLE.end.y), Vector3(PIT_HOLE.end.x + 0.08, 0.0, PIT_HOLE.end.y + 0.08))
	_box("wall", Vector3(PIT_HOLE.position.x - 0.08, BILGE_Y, PIT_HOLE.position.y), Vector3(PIT_HOLE.position.x, 0.0, PIT_HOLE.end.y))
	_box("wall", Vector3(PIT_HOLE.end.x, BILGE_Y, PIT_HOLE.position.y), Vector3(PIT_HOLE.end.x + 0.08, 0.0, PIT_HOLE.end.y))
	# Solid center-aft deck spine right under engine middle (0, 19.1) at y = PIT_Y.
	_box("floor", Vector3(-0.55, BILGE_Y, 18.85), Vector3(0.55, PIT_Y, 19.35))
	# Filled outer apron shoulders inside PIT_HOLE (flush at y = 0.0), leaving openings for the 5 ramps.
	# Fore shoulder outside fore ramp (x in [-1.05, 1.05]).
	_box("floor", Vector3(PIT_HOLE.position.x, BILGE_Y, PIT_HOLE.position.y), Vector3(-1.05, 0.0, PIT.position.y))
	_box("floor", Vector3(1.05, BILGE_Y, PIT_HOLE.position.y), Vector3(PIT_HOLE.end.x, 0.0, PIT.position.y))
	# Port shoulder outside port ramp (z in [16.90, 18.10]).
	_box("floor", Vector3(PIT_HOLE.position.x, BILGE_Y, PIT.position.y), Vector3(PIT.position.x, 0.0, 16.90))
	_box("floor", Vector3(PIT_HOLE.position.x, BILGE_Y, 18.10), Vector3(PIT.position.x, 0.0, PIT_HOLE.end.y))
	# Starboard shoulder outside starboard ramp (z in [16.40, 17.60]).
	_box("floor", Vector3(PIT.end.x, BILGE_Y, PIT.position.y), Vector3(PIT_HOLE.end.x, 0.0, 16.40))
	_box("floor", Vector3(PIT.end.x, BILGE_Y, 17.60), Vector3(PIT_HOLE.end.x, 0.0, PIT_HOLE.end.y))
	# Aft shoulder outside the two flanking aft ramps (|x| in [1.25, 2.55], z in [19.70, 20.35]).
	_box("floor", Vector3(PIT.position.x, BILGE_Y, 19.70), Vector3(-2.55, 0.0, PIT_HOLE.end.y))
	_box("floor", Vector3(2.55, BILGE_Y, 19.70), Vector3(PIT.end.x, 0.0, PIT_HOLE.end.y))
	_box("floor", Vector3(-1.25, BILGE_Y, PIT.end.y), Vector3(1.25, 0.0, PIT_HOLE.end.y))
	# Five smooth solid ramps connecting y = 0.0 to the sunken pit (y = PIT_Y, slope ~26 deg).
	_ramp_z(-1.05, 1.05, PIT_HOLE.position.y, PIT.position.y, 0.0, PIT_Y, BILGE_Y)
	_ramp_x(16.90, 18.10, PIT_HOLE.position.x, PIT.position.x, 0.0, PIT_Y, BILGE_Y)
	_ramp_x(16.40, 17.60, PIT.end.x, PIT_HOLE.end.x, PIT_Y, 0.0, BILGE_Y)
	_ramp_z(-2.55, -1.25, 19.70, PIT_HOLE.end.y, PIT_Y, 0.0, BILGE_Y)
	_ramp_z(1.25, 2.55, 19.70, PIT_HOLE.end.y, PIT_Y, 0.0, BILGE_Y)
	# Raised stern drive platform: central bridge at STERN_Y (+0.24) with open grated pipe trench
	# over the y = 0 floor, flanked by higher drive beds (+0.34) under Bay 1 and Bay 2!
	var aft_z := 24.35
	var s_fore := _sides((STERN_Z + aft_z) / 2.0, STERN_Z, aft_z)
	# Central trunk & Bay 3/4 deck (x in [-2.25, +2.25], y = STERN_Y).
	_box("floor", Vector3(-2.25, 0.0, STERN_Z), Vector3(2.25, STERN_Y, aft_z))
	# Flanking Bay 1 & Bay 2 raised drive beds (y = +0.34, trimmed cleanly to angled aft walls).
	_prism("floor",
		PackedVector3Array([Vector3(s_fore.x, 0.0, STERN_Z), Vector3(-2.25, 0.0, STERN_Z), Vector3(-2.25, 0.0, aft_z), Vector3(s_fore.y, 0.0, aft_z)]),
		PackedVector3Array([Vector3(s_fore.x, 0.34, STERN_Z), Vector3(-2.25, 0.34, STERN_Z), Vector3(-2.25, 0.34, aft_z), Vector3(s_fore.y, 0.34, aft_z)]))
	_prism("floor",
		PackedVector3Array([Vector3(2.25, 0.0, STERN_Z), Vector3(s_fore.z, 0.0, STERN_Z), Vector3(s_fore.w, 0.0, aft_z), Vector3(2.25, 0.0, aft_z)]),
		PackedVector3Array([Vector3(2.25, 0.34, STERN_Z), Vector3(s_fore.z, 0.34, STERN_Z), Vector3(s_fore.w, 0.34, aft_z), Vector3(2.25, 0.34, aft_z)]))
	# Wide smooth central ramp up onto the stern drive platform (slope ~23.6 deg).
	_ramp_z(-2.45, 2.45, STERN_RAMP, STERN_Z, 0.0, STERN_Y, 0.0)


## A solid wedge ramp sloping along Z from (z0, y0) to (z1, y1), down to `base_y`.
func _ramp_z(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, base_y: float) -> void:
	var low := PackedVector3Array([Vector3(x0, base_y, z0), Vector3(x1, base_y, z0), Vector3(x1, base_y, z1), Vector3(x0, base_y, z1)])
	var high := PackedVector3Array([Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)])
	_prism("floor", low, high)


## A solid wedge ramp sloping along X from (x0, y0) to (x1, y1), down to `base_y`.
func _ramp_x(z0: float, z1: float, x0: float, x1: float, y0: float, y1: float, base_y: float) -> void:
	var low := PackedVector3Array([Vector3(x0, base_y, z0), Vector3(x1, base_y, z0), Vector3(x1, base_y, z1), Vector3(x0, base_y, z1)])
	var high := PackedVector3Array([Vector3(x0, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y0, z1)])
	_prism("floor", low, high)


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
	_pit_and_bilge(rest)
	_stern_platform(rest)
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
	things.grime = 1.4
	things.wear = 1.05
	things.rust = 0.75
	_column(things)
	_console(things, get_node("Terminal"), Vector3(-1.9, 0, 12.91), 0.0)
	_console(things, get_node("Terminal2"), Vector3(-6.1, 0, 19.45), PI / 2.0)
	_bench(things, get_node("Workbench"))
	_machinery(things)
	_pipe_bridges(things)
	add_child(things.build("Furniture"))
	_under_grate_gas()
	_ceiling_strings()
	_animated_parts()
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
		var first := _on(wall, 0.0, 2.0)
		var last := _on(wall, 1.0, 2.0)
		var flipped := first.x > last.x if stern else first.z > last.z
		var number := designs.size() - 1 - i if flipped else i
		var tint: String = SLOPE_TINTS[(number + wall) % SLOPE_TINTS.size()]
		var back := -0.012
		if title == "port" and number == 0:
			back = -0.095
		if stern:
			back = 0.014
		var u0 := t0 - (0.01 if stern and i == 0 else 0.0)
		var u1 := t1 + (0.01 if stern and i == designs.size() - 1 else 0.0)
		var past := 0.0 if stern else 0.007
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
			if stern:
				var clear := 0.05 / wall_length(wall)
				s0 = maxf(s0, clear)
				s1 = minf(s1, 1.0 - clear)
			var on := _upright(wall, s0, s1, TIERS[tier], TIERS[tier + 1])
			var design: String = designs[number][tier - 1]
			if design == "scrubber":
				EngineMachineryV2.scrubber_wall(kit, on, number == 1)
			else:
				V2Panels.bay(kit, on, design, PAINT if (number + tier) % 2 else PAINT_2)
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
	kit.tube("gun", 0.05, [_on(wall, 0.0, TIERS[3]), _on(wall, 1.0, TIERS[3])], Transform3D.IDENTITY, false)
	if not stern:
		var up: Vector3 = _quad(wall, 0, 1, 0, 1.4)[1]
		var into := Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
		var off := into * -0.012 if up.y > 0.0 else Vector3.ZERO
		kit.tube("gun", 0.03, [_on(wall, 0.0, TIERS[1]) + off, _on(wall, 1.0, TIERS[1]) + off], Transform3D.IDENTITY, false)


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
	if absf(wall_faces(wall).y) < 0.02:
		var up: Vector3 = _quad(wall, 0, 1, TIERS[3], TIERS[4])[1]
		var t := inverse_lerp(_on(wall, 0.0, 6.0).z, _on(wall, 1.0, 6.0).z, LAMP_Z)
		kit.tube_lamp(Transform3D(Basis(Vector3.BACK, up.cross(Vector3.BACK), up), _on(wall, t, SEAM) + up * 0.009), 1.5, "amber", true)


# --- The stern ---------------------------------------------------------------------------------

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
			if i % 2:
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
		# Shutoff handwheel right on each lower drive feed pipe (stays inside Feed block).
		EngineMachineryV2.valve_wheel(kit, "brass", 0.105, ShipKit.at(side * 1.5, PIPES_AT[0], z - 0.31, back))


func _trunk(kit: WornKit, z: float) -> void:
	var top := V2Layout.top_y(room)
	var up := ShipKit.at(0, 0, z, Vector3(-PI / 2.0, PI / 8.0, 0))
	var column := func(tint: String, low: float, high: float, apothem: float) -> void:
		var r := apothem / cos(PI / 8.0)
		kit.turned(tint, [Vector2(0, low), Vector2(r, low), Vector2(r, high), Vector2(0, high)], up, 0.55, 0.05, 8)
	column.call("umber", STERN_Y, top, TRUNK - 0.05)
	for band: Array in [[STERN_Y, STERN_Y + 0.28, 0.0], [1.08, 1.22, 0.015], [3.3, 3.62, 0.0], [4.32, 4.46, 0.015], [6.75, 6.9, 0.015], [top - 0.22, top, 0.0]]:
		column.call("gun", band[0], band[1], TRUNK - band[2])
	for y: float in [2.25, 5.5]:
		for i: int in [-1, 0, 1]:
			var turn := Vector3(0, PI + i * PI / 4.0, 0)
			var face := ShipKit.at(0, 0, z) * ShipKit.at(0, y, 0, turn) * ShipKit.at(0, 0, TRUNK - 0.05)
			if i == 0:
				var hole := WornKit.octagon(Vector2(0.44, 0.44), 0.129)
				kit.lamp("amber", Vector3(0.46, 0.46, 0.01), face * ShipKit.at(0, 0, 0.004), 0.65)
				kit.prism("brass", WornKit.octagon(Vector2(0.64, 0.64), 0.187), 0.05, face * ShipKit.at(0, 0, 0.025), hole)
				for k in 8:
					var on := Vector2.from_angle(k * PI / 4.0) * 0.27
					kit.bolt(face * ShipKit.at(on.x, on.y, 0.05), 0.018, 0.01)
				kit.block("gun", Vector3(0.035, 0.44, 0.02), face * ShipKit.at(0, 0, 0.03))
				kit.name_plate("TRUNK 1" if y < 3.0 else "HOT", face * ShipKit.at(0, -0.72, 0), 0.56, "oxide")
			else:
				kit.vent("ash", Vector2(0.5, 0.75), face)
				kit.dials("ash", Vector2(0.5, 0.26), face * ShipKit.at(0, -0.72, 0))


## The wall with the doors, up to the observation deck. Flat beside the rails and in the
## 1.5 m span between the middle and starboard doors (left free for racks' tank rack).
func _fore(kit: WornKit) -> void:
	var z := wall_at("fore")
	var taken := door_spans("fore")
	var flat: Array[Vector2] = [Vector2(-1.4, -0.9 - DOOR_SIDE), Vector2(0.9 + DOOR_SIDE, 2.9 - DOOR_SIDE)]
	taken.append_array(flat)
	for one in flat:
		flat_plates(kit, flat_wall("fore", z, one.x, one.y, 0.0, 3.0), ["gun", "umber"])
	var designs: Array[String] = ["steel", "vent", "service", "moulded", "patched", "ribbed"]
	var number := 0
	for free in between(-5.4, 5.4, taken):
		V2Panels.bay(kit, flat_wall("fore", z, free.x, free.y, 0.0, 3.0), designs[number % designs.size()], PAINT if number % 2 else PAINT_2)
		number += 1
	for side: float in [-1.0, 1.0]:
		piece(kit, "gun", [Vector3(side * 5.36, 0, z), Vector3(side * 5.54, 0, z), Vector3(side * 6.92, 1.4, z), Vector3(side * 6.8, 3.012, z), Vector3(side * 5.36, 3.012, z)], Vector3.BACK, 0.02)
		# A strip over the seam where the side wall's foot meets the gratings.
		kit.block("gun", Vector3(0.2, 0.012, 7.2), ShipKit.at(side * 5.455, 0.05, 16.55, Vector3(0, 0, side * PI / 4.0)), 0.55, 0.3)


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


func _corners(kit: WornKit) -> void:
	for wall in wall_count():
		if wall_faces(wall).y < 0.7:
			for t: float in ([0.0, 1.0] if wall_faces((wall + 1) % wall_count()).y >= 0.7 else [0.0]):
				kit.tube("gun", 0.055, [_on(wall, t, TIERS[1]), _on(wall, t, TIERS[3]), _on(wall, t, TIERS[4])], Transform3D.IDENTITY, false)


# --- Over and under: ceiling, sculpted multi-level floor, sunken grate pit & stern deck ---------

func _ceiling(kit: WornKit) -> void:
	var top := V2Layout.top_y(room)
	const HALF := 2.7
	const FORE := 12.9
	const AFT := 24.2
	V2Panels.ceiling(kit, Rect2(-HALF, FORE, 2.0 * HALF, AFT - FORE), top, LAMPS, ["umber", "gun", "alloy", "umber"], Vector2(1.8, 2.3))
	for at in LAMPS:
		lamp_tray(kit, Vector3(at.x, top, at.y), true)
	var half := func(z: float) -> float:
		var out := 0.0
		for wall in wall_count():
			var a := _on(wall, 0.0, top)
			var b := _on(wall, 1.0, top)
			if a.x > 0.0 and b.x > 0.0 and absf(a.z - b.z) > 0.05 and z > minf(a.z, b.z) - 0.02 and z < maxf(a.z, b.z) + 0.02:
				out = maxf(out, lerpf(a.x, b.x, clampf(inverse_lerp(a.z, b.z, z), 0.0, 1.0)))
		return out
	var bend := 20.2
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


## Main deck (y = 0.0) around the sunken pit and fore of the stern drive platform:
## wet, grimy bolted deck plates with drain channels and two low step-over pipe crossings.
func _deck(kit: WornKit) -> void:
	var prev_grime := kit.grime
	var prev_rust := kit.rust
	var prev_wear := kit.wear
	kit.grime = 1.65
	kit.rust = 0.9
	kit.wear = 1.15
	# Fore entry apron (z = 12.90..14.10) across the full floor width.
	kit.deck(Rect2(-4.5, 12.9, 9.0, 1.2), 0.0, 1.2)
	for side: float in [-1.0, 1.0]:
		grated(kit, Rect2(4.5 if side > 0.0 else -5.5, 12.9, 1.0, 1.2), 0.0)
	# Fore pit shoulders outside the fore ramp.
	kit.deck(Rect2(-3.3, 14.1, 2.25, PIT.position.y - 14.1), 0.0, 1.2)
	kit.deck(Rect2(1.05, 14.1, 2.25, PIT.position.y - 14.1), 0.0, 1.2)
	# Outer side strips outside PIT_HOLE (x = -5.5..-3.3 and +3.3..+5.5, z = 14.1..20.35).
	for side: float in [-1.0, 1.0]:
		var x0 := 3.30 if side > 0.0 else -4.60
		kit.deck(Rect2(x0, 14.1, 1.30, 6.25), 0.0, 1.25)
		grated(kit, Rect2(4.60 if side > 0.0 else -5.50, 14.1, 0.90, 6.25), 0.0)
	# Inner port & starboard shoulders inside PIT_HOLE (outside the side ramps).
	kit.deck(Rect2(-3.30, PIT.position.y, 0.65, 16.90 - PIT.position.y), 0.0, 1.0)
	kit.deck(Rect2(-3.30, 18.10, 0.65, 20.35 - 18.10), 0.0, 1.0)
	kit.deck(Rect2(2.65, PIT.position.y, 0.65, 16.40 - PIT.position.y), 0.0, 1.0)
	kit.deck(Rect2(2.65, 17.60, 0.65, 20.35 - 17.60), 0.0, 1.0)
	# Aft pit shoulder behind the gas column (center) and outside the flanking ramps.
	kit.deck(Rect2(-1.25, PIT.end.y, 2.50, 20.35 - PIT.end.y), 0.0, 1.0)
	kit.deck(Rect2(-2.65, 19.70, 0.10, 0.65), 0.0, 1.0)
	kit.deck(Rect2(2.55, 19.70, 0.10, 0.65), 0.0, 1.0)
	# Hose rack deck & aft side approaches (z = 20.35..STERN_Z = 22.40).
	kit.deck(Rect2(-4.5, 20.35, 9.0, STERN_Z - 20.35), 0.0, 1.25)
	for side: float in [-1.0, 1.0]:
		grated(kit, Rect2(4.5 if side > 0.0 else -5.45, 20.35, 0.95, STERN_Z - 20.35), 0.0)
	# Wet dark oil-slick floor sheen patches on the walkways (slightly proud by 4 mm, low roughness).
	for slick: Array in [[-3.82, 16.6, 0.9, 1.4], [3.95, 16.8, 1.1, 1.8], [-1.7, 21.1, 1.5, 0.9], [1.9, 21.0, 1.3, 1.0]]:
		kit.plate("deck_dark", Vector2(slick[2], slick[3]),
			ShipKit.at(slick[0], 0.002, slick[1], Vector3(-PI / 2.0, 0, 0)), 0.004, 0.22, 0.35)
	# Two chunky beveled step-over pipe crossings linking machinery beds across the walkways,
	# plus stern feed crossings leading to Bay 1 and Bay 2.
	EngineMachineryV2.step_over_duct(kit, Vector3(-3.88, 0.0, 16.56), Vector3(-2.66, 0.0, 16.56))
	EngineMachineryV2.step_over_duct(kit, Vector3(3.36, 0.0, 18.22), Vector3(4.32, 0.0, 18.22))
	EngineMachineryV2.step_over_duct(kit, Vector3(-3.15, 0.0, 21.18), Vector3(-1.45, 0.0, 21.18))
	EngineMachineryV2.step_over_duct(kit, Vector3(1.45, 0.0, 21.18), Vector3(3.15, 0.0, 21.18))
	kit.grime = prev_grime
	kit.rust = prev_rust
	kit.wear = prev_wear


## The sunken open-grating walkway (y = -0.32), the wet dark bilge floor underneath (y = -0.60)
## with thick flanged pipes & keel ribs, the vertical pit curbs, and the 5 stepped ramps.
func _pit_and_bilge(kit: WornKit) -> void:
	var prev_grime := kit.grime
	var prev_rust := kit.rust
	kit.grime = 1.75
	kit.rust = 1.1
	# 1) Dark wet bilge floor plates covering the entire pit bottom at y = BILGE_Y.
	flat_deck(kit, PIT_HOLE, BILGE_Y, 4)
	# Glossy dark bilge sheen puddles under the grating to catch the warm pink/amber light softly.
	for sx: float in [-1.8, 0.0, 1.8]:
		for sz: float in [15.5, 17.6, 19.2]:
			kit.plate("soot", Vector2(1.4, 1.2), ShipKit.at(sx, BILGE_Y + 0.003, sz, Vector3(-PI / 2.0, 0, 0)), 0.004, 0.34, 0.24)
	# Structural bilge keel ribs across X and Z below the grating bars.
	for z: float in [15.1, 16.0, 17.0, 18.2, 19.3]:
		kit.block("gun", Vector3(PIT.size.x, 0.09, 0.07), ShipKit.at(0, BILGE_Y + 0.045, z))
	for x: float in [-2.15, -1.45, 1.45, 2.15]:
		kit.block("gun", Vector3(0.07, 0.09, PIT.size.y), ShipKit.at(x, BILGE_Y + 0.045, PIT.get_center().y))
	# Heavy flanged under-floor steam & coolant pipes running beneath the grating.
	var py := BILGE_Y + 0.14
	for sx: float in [-1.0, 1.0]:
		kit.duct([Vector3(sx * 1.92, py, PIT.position.y + 0.06), Vector3(sx * 1.92, py, PIT.end.y - 0.06)], 0.075, "oxide" if sx < 0 else "petrol")
		kit.duct([Vector3(sx * 2.34, py - 0.02, PIT.position.y + 0.06), Vector3(sx * 2.34, py - 0.02, PIT.end.y - 0.06)], 0.055, "sand")
	kit.duct([Vector3(PIT.position.x + 0.06, py + 0.02, 15.48), Vector3(PIT.end.x - 0.06, py + 0.02, 15.48)], 0.068, "brass")
	kit.duct([Vector3(PIT.position.x + 0.06, py, 19.50), Vector3(PIT.end.x - 0.06, py, 19.50)], 0.065, "petrol")
	# 2) Solid center-aft deck bridge right under engine middle (0, 19.1) at y = PIT_Y.
	flat_deck(kit, Rect2(-0.55, 18.85, 1.10, 0.50), PIT_Y)
	# 3) Real 3D open iron grating deck at y = PIT_Y across the sunken pit (excluding column).
	_open_grate(kit, Rect2(PIT.position.x, PIT.position.y, PIT.size.x, 16.24 - PIT.position.y), PIT_Y)
	_open_grate(kit, Rect2(PIT.position.x, 18.96, PIT.size.x, 19.70 - 18.96), PIT_Y)
	_open_grate(kit, Rect2(-1.25, 19.70, 2.50, 0.25), PIT_Y)
	for sx: float in [-1.0, 1.0]:
		var x0 := 1.36 if sx > 0 else PIT.position.x
		_open_grate(kit, Rect2(x0, 16.24, PIT.end.x - 1.36, 18.96 - 16.24), PIT_Y)
	# 4) Vertical steel pit side walls & hazard edges (between y = BILGE_Y and y = 0.0).
	_pit_wall_z(kit, -2.65, -1.05, PIT.position.y, 1.0)
	_pit_wall_z(kit, 1.05, 2.65, PIT.position.y, 1.0)
	_pit_wall_z(kit, -1.25, 1.25, PIT.end.y, -1.0)
	_pit_wall_x(kit, PIT.position.y, 16.90, PIT.position.x, 1.0)
	_pit_wall_x(kit, 18.10, 19.70, PIT.position.x, 1.0)
	_pit_wall_x(kit, PIT.position.y, 16.40, PIT.end.x, -1.0)
	_pit_wall_x(kit, 17.60, 19.70, PIT.end.x, -1.0)
	# Side cheeks flanking the 5 ramps so no bare shell shows beside any staircase.
	for sx: float in [-1.05, 1.05]:
		_pit_wall_x(kit, PIT_HOLE.position.y, PIT.position.y, sx, -signf(sx))
	for sz: float in [16.90, 18.10]:
		_pit_wall_z(kit, PIT_HOLE.position.x, PIT.position.x, sz, 1.0 if sz < 17.5 else -1.0)
	for sz: float in [16.40, 17.60]:
		_pit_wall_z(kit, PIT.end.x, PIT_HOLE.end.x, sz, 1.0 if sz < 17.0 else -1.0)
	for sx: float in [-2.55, -1.25, 1.25, 2.55]:
		var inside := 1.0 if sx in [-2.55, 1.25] else -1.0
		# On the inside the pit itself goes on beside the ramp for a bit.
		_pit_wall_x(kit, 19.70 if absf(sx) > 2.0 else PIT.end.y, PIT_HOLE.end.y, sx, inside, 0.006)
	for sx: float in [-2.6, 2.6]:  # What's left between the ramps and the pit's side walls.
		kit.block("gun", Vector3(0.14, 0.34, 0.016), ShipKit.at(sx, PIT_Y / 2.0 - 0.012, 19.694))
	for sx: float in [-1.0, 1.0]:  # The sides of the solid spine under the gratings.
		kit.block("gun", Vector3(0.012, PIT_Y - BILGE_Y - 0.03, 0.5), ShipKit.at(sx * 0.556, (PIT_Y + BILGE_Y) / 2.0 - 0.01, 19.1))
	# 5) Crisp stepped steel staircases dressing all 5 ramps (walking collision is the smooth wedge).
	_steps_z(kit, -1.05, 1.05, PIT_HOLE.position.y, PIT.position.y, 0.0, PIT_Y, 3)
	_steps_x(kit, 16.90, 18.10, PIT_HOLE.position.x, PIT.position.x, 0.0, PIT_Y, 3)
	_steps_x(kit, 16.40, 17.60, PIT.end.x, PIT_HOLE.end.x, PIT_Y, 0.0, 3)
	_steps_z(kit, -2.55, -1.25, 19.70, PIT_HOLE.end.y, PIT_Y, 0.0, 3)
	_steps_z(kit, 1.25, 2.55, 19.70, PIT_HOLE.end.y, PIT_Y, 0.0, 3)
	kit.grime = prev_grime
	kit.rust = prev_rust


## Real open 3D iron grating bars over a rectangle at top height `y` (thickness 0.055 m).
func _open_grate(kit: WornKit, area: Rect2, y: float) -> void:
	const BAR_W := 0.036
	const BAR_H := 0.038
	const STEP := 0.135
	var cx := area.get_center().x
	var cz := area.get_center().y
	# Steel perimeter frame beams.
	for sz: float in [area.position.y + 0.025, area.end.y - 0.025]:
		kit.block("gun", Vector3(area.size.x, 0.054, 0.05), ShipKit.at(cx, y - 0.029, sz))
	for sx: float in [area.position.x + 0.025, area.end.x - 0.025]:
		kit.block("gun", Vector3(0.05, 0.054, area.size.y), ShipKit.at(sx, y - 0.032, cz))
	# Transverse support bars underneath.
	var across := maxi(1, roundi(area.size.y / 0.65))
	for j in across:
		var z := area.position.y + (j + 0.5) * area.size.y / across
		kit.block("gun", Vector3(area.size.x - 0.08, 0.044, 0.04), ShipKit.at(cx, y - 0.034, z))
	# Longitudinal iron grating bars with open air between them so the glowing bilge shines up!
	var count := maxi(2, roundi((area.size.x - 0.1) / STEP))
	for i in count:
		var x := area.position.x + 0.05 + (i + 0.5) * (area.size.x - 0.1) / count
		kit.block("iron", Vector3(BAR_W, BAR_H, area.size.y - 0.1), ShipKit.at(x, y - 0.021, cz), 0.48, 0.35)


func _pit_wall_z(kit: WornKit, x0: float, x1: float, z: float, face_z: float) -> void:
	var w := x1 - x0
	if w < 0.04:
		return
	var h := -BILGE_Y
	var turn := 0.0 if face_z > 0.0 else PI
	var at := ShipKit.at((x0 + x1) / 2.0, BILGE_Y + h / 2.0 - 0.02, z, Vector3(0, turn, 0))
	kit.plate("gun", Vector2(w + 0.05, h), at, 0.028)
	# Wide solid steel curb cap overlapping both the pit wall and the y = 0.0 outer deck seam (zero slits!).
	kit.block("alloy", Vector3(w + 0.07, 0.044, 0.14), ShipKit.at((x0 + x1) / 2.0, -0.014, z - face_z * 0.032), 0.44, 0.32)
	if w > 0.45:
		kit.hazard(Vector2(w - 0.12, 0.065), ShipKit.at((x0 + x1) / 2.0, -0.14, z + face_z * 0.03, Vector3(0, turn, 0)))


## The caps on these are 3 mm lower than on the ones across, and `up` tells two in a row apart.
func _pit_wall_x(kit: WornKit, z0: float, z1: float, x: float, face_x: float, up := 0.0) -> void:
	var w := z1 - z0
	if w < 0.04:
		return
	var h := -BILGE_Y
	var turn := PI / 2.0 if face_x > 0.0 else -PI / 2.0
	var at := ShipKit.at(x, BILGE_Y + h / 2.0 - 0.02, (z0 + z1) / 2.0, Vector3(0, turn, 0))
	kit.plate("gun", Vector2(w + 0.05, h), at, 0.028)
	kit.block("alloy", Vector3(0.14, 0.044, w + 0.07), ShipKit.at(x - face_x * 0.032, -0.017 + up, (z0 + z1) / 2.0), 0.44, 0.32)
	if w > 0.45:
		kit.hazard(Vector2(w - 0.12, 0.065), ShipKit.at(x + face_x * 0.03, -0.14, (z0 + z1) / 2.0, Vector3(0, turn, 0)))


## Visual steel treads along a Z-ramp with solid steel vertical risers closing every edge (zero slits).
func _steps_z(kit: WornKit, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, count: int) -> void:
	var wide := x1 - x0
	var cx := (x0 + x1) / 2.0
	var run := (z1 - z0) / count
	var low_y := minf(y0, y1)
	var high_y := maxf(y0, y1)
	var face_turn := 0.0 if y0 > y1 else PI
	# Continuous solid backing riser under the upper landing so no slit can ever appear at the top step!
	var hi_z := z0 if y0 > y1 else z1
	var rise_h := high_y - low_y + 0.30
	kit.block("gun", Vector3(wide + 0.04, rise_h, 0.06), ShipKit.at(cx, high_y - rise_h / 2.0 - 0.004, hi_z))
	for i in count:
		var t_mid := (i + 0.5) / float(count)
		var top := lerpf(y0, y1, t_mid)
		var za := z0 + i * run
		var zb := za + run
		var cz := (za + zb) / 2.0
		var body_h := maxf(0.06, top - low_y + 0.30)
		kit.block("gun", Vector3(wide + 0.005 + i * 0.006, body_h, run + 0.04), ShipKit.at(cx, top - body_h / 2.0 - 0.004, cz))  # Out to the cheeks on both sides.
		kit.block("deck", Vector3(wide - 0.01, 0.038, run + 0.025), ShipKit.at(cx, top - 0.019, cz))
		var edge_z := zb if y0 > y1 else za
		kit.hazard(Vector2(wide - 0.1, 0.042), ShipKit.at(cx, top - 0.022, edge_z + (0.022 if y0 > y1 else -0.022), Vector3(0, face_turn, 0)))


## Visual steel treads along an X-ramp with solid steel vertical risers closing every edge (zero slits).
func _steps_x(kit: WornKit, z0: float, z1: float, x0: float, x1: float, y0: float, y1: float, count: int) -> void:
	var wide := z1 - z0
	var cz := (z0 + z1) / 2.0
	var run := (x1 - x0) / count
	var low_y := minf(y0, y1)
	var high_y := maxf(y0, y1)
	var face_turn := PI / 2.0 if y0 > y1 else -PI / 2.0
	var hi_x := x0 if y0 > y1 else x1
	var rise_h := high_y - low_y + 0.30
	kit.block("gun", Vector3(0.06, rise_h, wide + 0.04), ShipKit.at(hi_x, high_y - rise_h / 2.0 - 0.004, cz))
	for i in count:
		var t_mid := (i + 0.5) / float(count)
		var top := lerpf(y0, y1, t_mid)
		var xa := x0 + i * run
		var xb := xa + run
		var cx := (xa + xb) / 2.0
		var body_h := maxf(0.06, top - low_y + 0.30)
		kit.block("gun", Vector3(run + 0.04, body_h, wide + 0.005 + i * 0.006), ShipKit.at(cx, top - body_h / 2.0 - 0.004, cz))
		kit.block("deck", Vector3(run + 0.025, 0.038, wide - 0.01), ShipKit.at(cx, top - 0.019, cz))
		var edge_x := xb if y0 > y1 else xa
		kit.hazard(Vector2(wide - 0.1, 0.042), ShipKit.at(edge_x + (0.022 if y0 > y1 else -0.022), top - 0.022, cz, Vector3(0, face_turn, 0)))


## The multi-level stern drive zone: central bridge at +0.24 m with an inset grated pipe channel
## showing brass & oxide stern cross-pipes, flanked by twin +0.34 m raised steel drive beds under
## Bay 1 and Bay 2, with solid steel risers closing every edge.
func _stern_platform(kit: WornKit) -> void:
	var aft_z := 24.20
	var s := _sides((STERN_Z + aft_z) / 2.0, STERN_Z, aft_z)
	var inset: float = V2Layout.HALF_WALL + (float(V2Layout.data.lean.engine_room_below) - 0.34)
	var x0_f := s.x + inset
	var x1_f := s.z - inset
	var x0_a := s.y + inset
	var x1_a := s.w - inset
	# 1) Central trunk & Bay 3/4 deck at STERN_Y (+0.24 m): bolted plates + grated pipe channel!
	kit.deck(Rect2(-2.25, STERN_Z, 4.50, 0.44), STERN_Y, 1.1)
	kit.deck(Rect2(-2.25, 23.42, 4.50, aft_z - 23.42), STERN_Y, 1.1)
	# Recessed grated stern pipe trench (z = 22.84..23.42) with fat brass/oxide cross-pipes under iron bars!
	flat_deck(kit, Rect2(-2.25, 22.82, 4.50, 0.62), STERN_Y - 0.1)
	kit.duct([Vector3(-2.20, STERN_Y - 0.055, 23.02), Vector3(2.20, STERN_Y - 0.055, 23.02)], 0.042, "oxide")
	kit.duct([Vector3(-2.20, STERN_Y - 0.055, 23.22), Vector3(2.20, STERN_Y - 0.055, 23.22)], 0.038, "brass")
	_open_grate(kit, Rect2(-2.25, 22.84, 4.50, 0.58), STERN_Y)
	# 2) Twin higher drive beds (+0.34 m) under Bay 1 (port) and Bay 2 (starboard).
	var beds: Array = [
		[x0_f, -2.25, x0_a, -2.25, 1.0],
		[2.25, x1_f, 2.25, x1_a, -1.0],
	]
	for b: Array in beds:
		var poly := PackedVector3Array([Vector3(b[0], 0.32, STERN_Z), Vector3(b[1], 0.32, STERN_Z),
			Vector3(b[3], 0.32, aft_z), Vector3(b[2], 0.32, aft_z)])
		piece(kit, "soot", [Vector3(b[0], 0.30, STERN_Z), Vector3(b[1], 0.30, STERN_Z),
			Vector3(b[3], 0.30, aft_z), Vector3(b[2], 0.30, aft_z)], Vector3.UP, 0.01, 0.0)
		piece(kit, "deck", poly, Vector3.UP, 0.02, 0.01)
		# Solid steel vertical risers closing the front (z = STERN_Z) and inboard (x = ±2.25) edges!
		var fw: float = b[1] - b[0]
		var fcx: float = (b[0] + b[1]) / 2.0
		kit.block("gun", Vector3(fw + 0.04, 0.34, 0.06), ShipKit.at(fcx, 0.15, STERN_Z + 0.02))
		kit.block("alloy", Vector3(fw + 0.048, 0.04, 0.09), ShipKit.at(fcx, 0.325, STERN_Z + 0.02), 0.44, 0.32)
		kit.hazard(Vector2(fw - 0.14, 0.075), ShipKit.at(fcx, 0.25, STERN_Z - 0.014, Vector3(0, PI, 0)))
		# Inboard 0.10 m curb riser from +0.24 central deck up to +0.34 drive bed.
		var ix: float = -2.25 if b[4] > 0 else 2.25
		kit.block("gun", Vector3(0.06, 0.14, aft_z - STERN_Z), ShipKit.at(ix, 0.28, (STERN_Z + aft_z) / 2.0))
		kit.hazard(Vector2(aft_z - STERN_Z - 0.2, 0.055), ShipKit.at(ix + b[4] * 0.032, 0.295, (STERN_Z + aft_z) / 2.0, Vector3(0, b[4] * PI / 2.0, 0)))
	# 3) Wide smooth-ramped steel steps in the center (-2.45..+2.45, z = STERN_RAMP..STERN_Z),
	# with solid steel vertical riser & nosing bar sealing the landing seam completely.
	_steps_z(kit, -2.45, 2.45, STERN_RAMP, STERN_Z, 0.0, STERN_Y, 2)
	kit.block("gun", Vector3(4.952, STERN_Y + 0.03, 0.08), ShipKit.at(0, STERN_Y / 2.0 - 0.025, STERN_Z + 0.02))
	kit.block("alloy", Vector3(4.96, 0.045, 0.14), ShipKit.at(0, STERN_Y - 0.0185, STERN_Z + 0.03), 0.44, 0.32)
	kit.hazard(Vector2(4.76, 0.055), ShipKit.at(0, STERN_Y - 0.03, STERN_Z - 0.024, Vector3(0, PI, 0)))


func _pipes(kit: WornKit) -> void:
	for wall in wall_count():
		if wall_faces(wall).y >= 0.7 or _name_of(wall) == "stern":
			continue
		var into := Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
		for run: Array in [[0.2, "oxide"], [0.42, "petrol"]]:
			kit.duct([_on(wall, 0.01, run[0]) + into * 0.045, _on(wall, 0.99, run[0]) + into * 0.045], 0.038, run[1])
		kit.duct([_on(wall, 0.013, 5.03) + into * 0.064, _on(wall, 0.986, 5.03) + into * 0.064], 0.045, "sand")
	for side: float in [-1.0, 1.0]:
		kit.duct([Vector3(side * 0.42, 7.74, 18.1), Vector3(side * 0.42, 7.74, 23.28)], 0.045, "sand")
		kit.duct([Vector3(side * 0.56, 7.74, 18.0), Vector3(side * 0.56, 7.74, 23.4)], 0.035, "oxide")


# --- The gas column (heart of the room) ----------------------------------------------------------

## Heavy bilge sump pedestal from y = -0.60, stepped brass collar, caged fuel cells,
## and double-flared turbine cap up to y = 7.8 (matching v2_engine2.jpg).
func _column(kit: WornKit) -> void:
	var up := ShipKit.at(COLUMN.x, 0, COLUMN.z, Vector3(-PI / 2.0, 0, 0))
	(get_node("GasColumnTop") as GrayBlock).drawn = false
	# Bilge sump pedestal extending all the way down to y = BILGE_Y (-0.60).
	kit.turned("gun", [Vector2(1.36, BILGE_Y), Vector2(1.36, PIT_Y + 0.06), Vector2(1.26, PIT_Y + 0.11),
		Vector2(1.26, 0.16), Vector2(1.12, 0.22), Vector2(1.12, 0.26)], up, 0.5, 0.3, 32)
	kit.turned("umber", [Vector2(1.12, 0.26), Vector2(1.12, 0.95)], up, 0.55, 0.1, 32)
	kit.turned("brass", [Vector2(1.12, 0.95), Vector2(1.21, 1.0), Vector2(1.21, 1.13), Vector2(1.13, 1.18), Vector2(0, 1.18)], up, 0.45, 0.45, 32)
	# Upper stepped turbine bell cap (inspired closely by v2_engine2.jpg's double-cone cap).
	kit.turned("brass", [Vector2(0, 5.42), Vector2(1.12, 5.42), Vector2(1.22, 5.48), Vector2(1.22, 5.66), Vector2(1.06, 5.72)], up, 0.45, 0.45, 32)
	kit.turned("sand", [Vector2(1.06, 5.72), Vector2(1.08, 5.84), Vector2(0.56, 6.26), Vector2(0.46, 6.32)], up, 0.5, 0.15, 32)
	kit.turned("gun", [Vector2(0.46, 6.32), Vector2(0.46, 6.46)], up, 0.5, 0.3, 24)
	kit.turned("sand", [Vector2(0.46, 6.46), Vector2(0.92, 6.72), Vector2(0.96, 6.94), Vector2(0.54, 7.26), Vector2(0.44, 7.30)], up, 0.5, 0.15, 32)
	kit.turned("brass", [Vector2(0.44, 7.30), Vector2(0.44, 7.64), Vector2(0.68, 7.66), Vector2(0.68, 7.82)], up, 0.45, 0.45, 24)
	for i in 24:
		var way := Vector2.from_angle(i * TAU / 24.0)
		for at: Array in [[1.21, 1.06], [1.22, 5.57], [1.26, 0.08], [1.12, 0.34]]:
			var out := Vector3(way.x, 0, way.y)
			kit.bolt(Transform3D(Basis(Quaternion(Vector3.BACK, out)), COLUMN + out * at[0] + Vector3.UP * at[1]), 0.022, 0.012)
	# Heavy iron cage bars & double retaining rings round the glowing fuel cells.
	for i in 12:
		var way := Vector2.from_angle((i + 0.5) * TAU / 12.0) * 1.10
		var at := COLUMN + Vector3(way.x, 0, way.y)
		kit.tube("iron", 0.024, [at + Vector3.UP * 1.14, at + Vector3.UP * 5.45], Transform3D.IDENTITY, false, 0.42, 0.45, 8)
	for y: float in [2.45, 4.18]:
		var ring := PackedVector3Array()
		for i in 49:
			var way := Vector2.from_angle(i * TAU / 48.0) * 1.10
			ring.append(COLUMN + Vector3(way.x, y, way.y))
		kit.tube("gun", 0.042, ring)
	# Center spindle & radial brass fuel feeds at top and bottom of the cells.
	kit.tube("gun", 0.11, [COLUMN + Vector3.UP * 1.15, COLUMN + Vector3.UP * 5.45], Transform3D.IDENTITY, false, 0.55, 0.0, 14)
	for at: Vector3 in [Vector3(0, 0, -0.6), Vector3(-0.52, 0, 0.3), Vector3(0.52, 0, 0.3)]:
		for y: float in [1.2, 5.4]:
			kit.tube("brass", 0.06, [COLUMN + Vector3.UP * y, COLUMN + at * 0.55 + Vector3.UP * y], Transform3D.IDENTITY, false)
	# Pressure gauges around the pedestal waist so you read them from the sunken walkway.
	for a: float in [PI * 0.25, -PI * 0.25, PI * 0.75, -PI * 0.75]:
		var out := Vector3(sin(a), 0, cos(a))
		kit.dial(0.085, Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), COLUMN + out * 1.13 + Vector3.UP * 0.62), 0.45 + a * 0.12)
	# Curved steel warning band round the cylindrical pedestal (replaces flat sticking-out strips).
	kit.turned("hazard", [Vector2(1.124, 0.39), Vector2(1.132, 0.395), Vector2(1.132, 0.465), Vector2(1.124, 0.47)], up, 0.55, 0.15, 32)
	# Bolted flange collars where the glowing pink bilge conduits exit the column sump.
	for ang: float in [0.0, PI / 2.0, -PI / 2.0, PI * 0.25, -PI * 0.25, PI * 0.75, -PI * 0.75]:
		var out := Vector3(sin(ang), 0, cos(ang))
		var at := Transform3D(Basis(Quaternion(Vector3.BACK, out)), COLUMN + Vector3(0, BILGE_Y + 0.18, 0) + out * 1.34)
		kit.turned("brass", [Vector2(0.09, -0.04), Vector2(0.09, 0.04), Vector2(0.058, 0.05)], at, 0.44, 0.42, 12)


## Glowing pink fuel conduits radiating out from the gas column's lower sump right under the
## open iron grating (y = -0.44, below PIT_Y so _check_reach skips them, zero shadows).
func _under_grate_gas() -> void:
	var mat := GasTankV2._gas_material()
	var holder := Node3D.new()
	holder.name = "BilgeGasPipes"
	var spokes: Array = [
		[Vector3(-1.2, BILGE_Y + 0.18, 17.6), Vector3(-2.6, BILGE_Y + 0.18, 17.6)],
		[Vector3(1.2, BILGE_Y + 0.18, 17.6), Vector3(2.6, BILGE_Y + 0.18, 17.6)],
		[Vector3(0.0, BILGE_Y + 0.18, 16.4), Vector3(0.0, BILGE_Y + 0.18, 14.82)],
		[Vector3(-0.85, BILGE_Y + 0.18, 16.75), Vector3(-2.55, BILGE_Y + 0.18, 15.05)],
		[Vector3(0.85, BILGE_Y + 0.18, 16.75), Vector3(2.55, BILGE_Y + 0.18, 15.05)],
		[Vector3(-0.85, BILGE_Y + 0.18, 18.45), Vector3(-2.45, BILGE_Y + 0.18, 19.62)],
		[Vector3(0.85, BILGE_Y + 0.18, 18.45), Vector3(2.45, BILGE_Y + 0.18, 19.62)],
	]
	for idx in spokes.size():
		var a: Vector3 = spokes[idx][0]
		var b: Vector3 = spokes[idx][1]
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.055
		cyl.bottom_radius = 0.055
		cyl.height = a.distance_to(b)
		cyl.radial_segments = 12
		cyl.rings = 1
		var node := MeshInstance3D.new()
		node.name = "GasPipe%d" % idx
		node.mesh = cyl
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dir := a.direction_to(b)
		node.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), (a + b) / 2.0)
		holder.add_child(node)
	add_child(holder)


# --- Machinery, pipe bridges, chains & animated moving parts -------------------------------------

func _machinery(kit: WornKit) -> void:
	EngineMachineryV2.compressors(kit, get_node("Compressors"))
	EngineMachineryV2.valve_bank(kit, get_node("ValveBank"))
	EngineMachineryV2.separator_drum(kit, get_node("SeparatorDrum"))
	EngineMachineryV2.pump_skid(kit, get_node("PumpSkid"))
	EngineMachineryV2.condenser_bank(kit, get_node("CondenserBank"))
	EngineMachineryV2.low_coolant_header(kit, get_node("CoolantHeader"))
	EngineMachineryV2.generator_skid(kit, get_node("GeneratorSkid"))
	EngineMachineryV2.pipe_stanchion(kit, get_node("ValveTree"), "BYPASS", 1.0)
	EngineMachineryV2.stern_injector(kit, get_node("SternInjector"))
	EngineMachineryV2.stern_cooler(kit, get_node("SternCooler"))
	EngineMachineryV2.low_duck_pipe(kit, get_node("LowPipePort"), "oxide", 1)
	EngineMachineryV2.low_duck_pipe(kit, get_node("LowPipeStbd"), "sand", 0)
	# Warm caged bulkhead work lamps mounted where RecyclerLight & PortWorkLight shine from.
	kit.bulkhead_lamp(ShipKit.at(6.82, 2.55, 16.55, Vector3(0, -PI / 2.0, 0)), "amber", true, 0.065)
	kit.bulkhead_lamp(ShipKit.at(-6.74, 2.25, 16.55, Vector3(0, PI / 2.0, 0)), "amber", true, 0.065)


## Fat flanged overhead pipes crossing the walkways at y ~ 2.48 m, terminating cleanly inside
## bolted wall boxes on the hull side and the gas column / deck underside / stanchion caps inboard.
func _pipe_bridges(kit: WornKit) -> void:
	var bridges: Array = [
		[get_node("PipeBridgePort"), ["oxide", "sand", "petrol"], true, 0],
		[get_node("PipeBridgeForeStbd"), ["petrol", "brass", "oxide"], false, -1],
		[get_node("PipeBridgeAftStbd"), ["sand", "oxide", "petrol"], false, 0],
	]
	for item: Array in bridges:
		var block: GrayBlock = item[0]
		var tints: Array = item[1]
		var has_chains: bool = item[2]
		var turn_up: int = item[3]
		block.drawn = false
		var s := block.size
		var half_x := s.x / 2.0 - 0.02
		var on := block.transform
		var base_y := -s.y / 2.0 + 0.16 if turn_up != 0 else 0.02
		var top_y := s.y / 2.0 - 0.02
		for sx: float in [-1.0, 1.0]:
			if int(sx) == turn_up:
				kit.block("gun", Vector3(0.28, 0.10, s.z - 0.04), on * ShipKit.at(sx * (half_x - 0.14), top_y - 0.04, 0))
			else:
				kit.block("gun", Vector3(0.14, 0.34, s.z - 0.04), on * ShipKit.at(sx * (half_x - 0.06), base_y + 0.02, 0))
		var x0 := -half_x + (0.14 if turn_up == -1 else 0.04)
		var x1 := half_x - (0.14 if turn_up == 1 else 0.04)
		for i in 3:
			var oz := (i - 1) * 0.135
			var oy := base_y + (0.07 if i == 1 else 0.0)
			var rad := 0.062 if i == 1 else 0.046
			var pts := PackedVector3Array()
			if turn_up == -1:
				pts = PackedVector3Array([Vector3(x0, top_y, oz), Vector3(x0, oy + 0.22, oz), Vector3(x0 + 0.08, oy + 0.04, oz), Vector3(x0 + 0.28, oy, oz), Vector3(x1, oy, oz)])
			elif turn_up == 1:
				pts = PackedVector3Array([Vector3(x0, oy, oz), Vector3(x1 - 0.28, oy, oz), Vector3(x1 - 0.08, oy + 0.04, oz), Vector3(x1, oy + 0.22, oz), Vector3(x1, top_y, oz)])
			else:
				pts = PackedVector3Array([Vector3(x0, oy, oz), Vector3(x1, oy, oz)])
			kit.tube(tints[i], rad, pts, on, false, 0.48, 0.28, 12)
			for fx: float in [lerpf(x0, x1, 0.15), lerpf(x0, x1, 0.5), lerpf(x0, x1, 0.85)]:
				kit.tube("gun", rad + 0.018, [Vector3(fx - 0.03, oy, oz), Vector3(fx + 0.03, oy, oz)], on, false, 0.52, 0.2, 12)
		for hx: float in [lerpf(x0, x1, 0.28), lerpf(x0, x1, 0.72)]:
			kit.block("gun", Vector3(0.06, 0.28, s.z - 0.08), on * ShipKit.at(hx, base_y + 0.02, 0))
		kit.loom(on * Vector3(lerpf(x0, x1, 0.12), base_y - 0.04, 0.12), on * Vector3(lerpf(x0, x1, 0.88), base_y - 0.04, 0.12), 4, 0.04, 0.12)
		if has_chains:
			for cx: float in [-1.15, 0.55]:
				var c0 := on * Vector3(cx - 0.14, base_y - 0.04, -0.10)
				var c1 := on * Vector3(cx + 0.14, base_y - 0.04, -0.10)
				var sag := on * Vector3(cx, base_y - 0.24, -0.08)
				kit.tube("iron", 0.012, [c0, sag, c1], Transform3D.IDENTITY, true, 0.45, 0.4, 6)


## Dangling iron chains & heavy overhead cable looms hung from the high ceiling (within 0.65 m
## of y = 7.8 so "Strings" passes v2_test_rooms' ceiling-clearance rule).
func _ceiling_strings() -> void:
	var kit := WornKit.new(238)
	kit.tidy()
	var top := V2Layout.top_y(room)
	# Heavy catenary cable looms drooping between the ceiling beams and column cap.
	kit.loom(Vector3(-2.3, top - 0.05, 15.5), Vector3(-0.6, top - 0.08, 17.6), 5, 0.034, 0.34)
	kit.loom(Vector3(2.3, top - 0.05, 15.5), Vector3(0.6, top - 0.08, 17.6), 5, 0.034, 0.31)
	kit.loom(Vector3(-2.3, top - 0.05, 18.0), Vector3(-1.4, top - 0.05, 22.8), 6, 0.05, 0.37)
	kit.loom(Vector3(2.3, top - 0.05, 18.0), Vector3(1.4, top - 0.05, 22.8), 6, 0.036, 0.34)
	# Short dangling iron hoist chain loops hanging under the high beams.
	for at: Vector3 in [Vector3(-1.6, top - 0.06, 15.5), Vector3(1.9, top - 0.06, 18.0), Vector3(-0.9, top - 0.06, 21.8)]:
		var p0 := at + Vector3(-0.18, 0, 0)
		var p1 := at + Vector3(0.18, 0, 0)
		var sag := at + Vector3(0, -0.52, 0.04)
		kit.tube("iron", 0.014, [p0, sag, p1], Transform3D.IDENTITY, true, 0.45, 0.4, 6)
		kit.turned("gun", [Vector2(0.032, 0), Vector2(0.032, 0.06), Vector2(0, 0.06)],
			ShipKit.at(sag.x, sag.y - 0.06, sag.z, Vector3(-PI / 2.0, 0, 0)), 0.5, 0.35, 10)
	var mesh := kit.build("Strings")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## Moving shafts and live venting steam — every animated node has shadows DISABLED so shadows
## never redraw per frame. Each rotor sits strictly inside its machine's GrayBlock.
func _animated_parts() -> void:
	# 1) Aft-starboard Generator flywheel & drive shaft turning smoothly inside GeneratorSkid.
	var gen: GrayBlock = get_node("GeneratorSkid")
	var gen_top := gen.transform * ShipKit.at(0, -gen.size.y / 2.0 + 0.36, 0)
	var fw_kit := WornKit.new(235)
	fw_kit.tidy()
	fw_kit.turned("bare", [Vector2(0.065, -0.22), Vector2(0.065, 0.24), Vector2(0, 0.24)], Transform3D.IDENTITY, 0.38, 0.55, 14)
	fw_kit.turned("gun", [Vector2(0.32, -0.055), Vector2(0.36, -0.045), Vector2(0.36, 0.045), Vector2(0.32, 0.055),
		Vector2(0.24, 0.055), Vector2(0.24, -0.055)], Transform3D.IDENTITY, 0.45, 0.4, 24)
	for i in 6:
		var a := i * TAU / 6.0
		fw_kit.block("iron", Vector3(0.05, 0.22, 0.045), ShipKit.at(cos(a) * 0.17, sin(a) * 0.17, 0, Vector3(0, 0, a - PI / 2.0)), 0.42, 0.45)
	_flywheel = fw_kit.build("GeneratorFlywheel")
	(_flywheel as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flywheel.transform = gen_top * ShipKit.at(0.04, 0.58, -0.54)
	add_child(_flywheel)
	# 2) Aft-port Fuel Pump vertical eccentric shaft & spoked pulley turning inside PumpSkid.
	var pump: GrayBlock = get_node("PumpSkid")
	var pump_top := pump.transform * ShipKit.at(0, -pump.size.y / 2.0 + 0.34, 0)
	var pk := WornKit.new(236)
	pk.tidy()
	var up := Vector3(-PI / 2.0, 0, 0)
	pk.turned("bare", [Vector2(0.042, 0), Vector2(0.042, 0.76), Vector2(0, 0.76)], ShipKit.at(0, 0, 0, up), 0.38, 0.55, 12)
	for py: float in [0.22, 0.54]:
		pk.turned("brass" if py < 0.4 else "oxide", [Vector2(0.18, py - 0.03), Vector2(0.21, py - 0.025), Vector2(0.21, py + 0.025), Vector2(0.18, py + 0.03)],
			ShipKit.at(0, 0, 0, up), 0.44, 0.42, 18)
		for k in 2:  # Each goes right across.
			var a := k * PI / 2.0
			pk.block("iron", Vector3(0.36, 0.028, 0.034), ShipKit.at(0, py, 0, Vector3(0, a, 0)), 0.42, 0.45)
	_pump_rotor = pk.build("PumpRotor")
	(_pump_rotor as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pump_rotor.transform = pump_top * ShipKit.at(0.06, 0.46, -0.34)
	add_child(_pump_rotor)
	# 3) Live soft steam plume venting from the Port ValveBank relief nozzle (strictly inside ValveBank).
	var vb: GrayBlock = get_node("ValveBank")
	var vb_top := vb.transform * ShipKit.at(0, -vb.size.y / 2.0 + 0.28, 0)
	var nozzle := vb_top * ShipKit.at(0.24, 1.56, -0.15)
	var mat := ShaderMaterial.new()
	mat.shader = STEAM_SHADER
	mat.set_shader_parameter("tint", WornKit.color("paper").lerp(WornKit.color("ash"), 0.45))
	mat.set_shader_parameter("opacity", 0.46)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.52, 0.78)
	var steam := Node3D.new()
	steam.name = "ValveSteam"
	steam.transform = nozzle * ShipKit.at(0, 0.39, 0)
	for turn: float in [0.0, PI / 3.0, 2.0 * PI / 3.0]:
		var card := MeshInstance3D.new()
		card.mesh = quad
		card.material_override = mat
		card.rotation.y = turn
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steam.add_child(card)
	add_child(steam)


# --- What's to work at -------------------------------------------------------------------------------

func _console(kit: WornKit, block: GrayBlock, at: Vector3, turn: float) -> void:
	block.drawn = false
	V2Fittings.terminal(kit, ShipKit.at(at.x, at.y, at.z, Vector3(0, turn, 0)), "working" if turn else "screen")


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
	kit.block("gun", Vector3(0.12, 0.08, 0.14), ShipKit.at(mid.x - 0.22, 0.865, mid.z + 0.12))
	kit.block("iron", Vector3(0.14, 0.05, 0.03), ShipKit.at(mid.x - 0.22, 0.91, mid.z + 0.2), 0.42, 0.45)
	kit.block("oxide", Vector3(0.24, 0.1, 0.16), ShipKit.at(mid.x + 0.17, 0.875, mid.z - 0.1, Vector3(0, 0.2, 0)))
	kit.block("bare", Vector3(0.26, 0.014, 0.028), ShipKit.at(mid.x + 0.06, 0.832, mid.z + 0.14, Vector3(0, -0.35, 0)), 0.35, 0.6)
	var z := wall_at("fore")
	var board := ShipKit.at(5.0, 1.55, z + 0.05)
	kit.plate("umber", Vector2(0.84, 0.7), board, 0.02)
	kit.bolts(board * ShipKit.at(0, 0, 0.02), Vector2(0.84, 0.7), 0.04)
	for i in 4:
		var x := -0.277 + i * 0.13
		var long := 0.34 - i * 0.045
		kit.block("bare", Vector3(0.028, long, 0.012), board * ShipKit.at(x, 0.2 - long / 2.0, 0.036), 0.35, 0.6)
		kit.prism("bare", WornKit.octagon(Vector2(0.07, 0.07), 0.022), 0.026, board * ShipKit.at(x, 0.2 - long, 0.036))
		kit.bolt(board * ShipKit.at(x, 0.23, 0.02), 0.012, 0.03)
	kit.block("vinyl", Vector3(0.05, 0.16, 0.03), board * ShipKit.at(0.25, -0.02, 0.04))
	kit.block("iron", Vector3(0.14, 0.06, 0.035), board * ShipKit.at(0.25, 0.09, 0.042), 0.42, 0.45)
	kit.name_plate("TOOLS", board * ShipKit.at(0, -0.25, 0.02), 0.6, "oxide")
