class_name HookLooks
extends RefCounted
## What the grappling hook looks like, built with WornKit: a tool somebody aboard put together
## from a pipe, a small winch and a taped grip. Only looks: what collides is the box in the
## item's scene, and the workshop's holster (SparesSocket) is shaped round it: its fork holds
## the barrel at z -0.16 and its pocket the grip, up to z 0.13 and down to y -0.068.
##
## It points to -Z. The claw is folded on the muzzle, and while the line is out it's at the
## line's far end instead, open. The scene's Band runs round the back end, between BAND_FORE
## and BAND_AFT, and gets its eight-sided shape here.

const AXIS_Y := 0.02  # The barrel's middle.
const MUZZLE := Vector3(0, AXIS_Y, -0.212)
const DRUM := Vector3(0, -0.06, -0.078)
const BAND_SIZE := Vector2(0.09, 0.15)
const BAND_FORE := 0.17
const BAND_AFT := 0.23
const PRONGS := 4
## The line ends in the open claw's eye, this far from where the claw holds on.
const EYE := 0.1
const LINE_RADIUS := 0.006


## Adds everything but the claw.
static func tool(item: Item) -> void:
	var kit := _kit(item)
	var ahead := ShipKit.at(0, AXIS_Y, 0, Vector3(0, PI, 0))
	# The barrel, an old pipe, with a clamp at each end of the winch.
	kit.turned("iron", [Vector2(0.036, -0.004), Vector2(0.036, 0.198), Vector2(0.041, 0.2), Vector2(0.041, 0.212), Vector2(0.029, 0.212),
		Vector2(0.027, 0.17), Vector2(0, 0.17)], ahead, 0.42, 0.45, 18)
	for z: float in [0.022, 0.128]:
		kit.turned("brass", [Vector2(0.035, z - 0.006), Vector2(0.0405, z - 0.006), Vector2(0.0405, z + 0.006), Vector2(0.035, z + 0.006)], ahead, 0.4, 0.45, 18)
	_winch(kit)
	# The back end, round the band, and a ring to hang it by.
	kit.prism("gun", WornKit.octagon(Vector2(0.078, 0.13), 0.022), 0.1, ShipKit.at(0, 0, 0.196))
	for z: float in [BAND_FORE - 0.005, BAND_AFT + 0.005]:
		kit.prism("rubber", WornKit.octagon(BAND_SIZE - Vector2.ONE * 0.004, 0.024), 0.01, ShipKit.at(0, 0, z), PackedVector2Array(), 0.85)
	var ring := PackedVector3Array()
	for i in 9:
		var way := Vector2.from_angle(lerpf(-1.75, 1.75, i / 8.0)) * 0.018
		ring.append(Vector3(0, way.y, 0.247 + way.x))
	kit.tube("iron", 0.0045, ring, Transform3D.IDENTITY, false, 0.42, 0.45, 6)
	var looks := kit.build("Looks")
	item.add_child(looks)

	# The grip, in worn yellow tape: it's there to be held. The black shows between the turns.
	var grip := _kit(item)
	grip.wear = 0.6
	grip.prism("rubber", WornKit.octagon(Vector2(0.082, 0.124), 0.026), 0.152, ShipKit.at(0, 0, 0.074), PackedVector2Array(), 0.9)
	for i in 5:
		grip.prism("grip", WornKit.octagon(Vector2(0.09, 0.134), 0.029), 0.022, ShipKit.at(0, 0, 0.016 + i * 0.028, Vector3(0.05, 0, 0)), PackedVector2Array(), 0.8)
	looks.add_child(grip.build("Grip"))


## The drum with the line on it, between two plates that don't match, and its crank.
static func _winch(kit: WornKit) -> void:
	var across := Transform3D(Basis(Vector3.UP, PI / 2.0), DRUM)
	kit.turned("gun", [Vector2(0.016, -0.05), Vector2(0.016, 0.05), Vector2(0, 0.05)], across, 0.5, 0.2, 12)
	for way: float in [-1.0, 1.0]:
		kit.turned("alloy", [Vector2(0, way * 0.031 - 0.003), Vector2(0.044, way * 0.031 - 0.003), Vector2(0.044, way * 0.031 + 0.003), Vector2(0, way * 0.031 + 0.003)],
			across, 0.42, 0.45, 20)
	var turns := PackedVector2Array()
	for i in 15:
		turns.append(Vector2(0.033 if i % 2 == 0 else 0.0375, lerpf(-0.028, 0.028, i / 14.0)))
	kit.turned("bare", turns, across, 0.45, 0.4, 18)
	# From the drum up into the pipe.
	kit.tube("bare", 0.005, [DRUM + Vector3(0, 0.02, -0.032), Vector3(0, -0.008, -0.124)], Transform3D.IDENTITY, false, 0.45, 0.4, 6)
	# The plates: (toward the back, up), from the drum's middle.
	var plate := PackedVector2Array([Vector2(-0.03, -0.022), Vector2(0.012, -0.03), Vector2(0.074, 0.012), Vector2(0.074, 0.104), Vector2(0.03, 0.112), Vector2(-0.034, 0.07)])
	for way: float in [-1.0, 1.0]:
		var on := Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), DRUM + Vector3(way * 0.0425, 0, 0))
		kit.prism("umber" if way > 0.0 else "petrol", plate, 0.007, on)
		var face := Transform3D(Basis(Vector3.UP, way * PI / 2.0), DRUM + Vector3(way * 0.046, 0, 0))
		for at: Vector2 in [Vector2(0.06, 0.022), Vector2(0.06, 0.096), Vector2(-0.02, 0.066)]:
			kit.bolt(face * ShipKit.at(-way * at.x, at.y, 0), 0.0065, 0.005)
	# The crank, on the side away from the hand.
	var crank := Transform3D(Basis(Vector3.UP, -PI / 2.0), DRUM + Vector3(-0.046, 0, 0))
	kit.turned("brass", [Vector2(0.011, 0), Vector2(0.011, 0.012), Vector2(0, 0.012)], crank, 0.4, 0.45, 8)
	kit.block("iron", Vector3(0.012, 0.05, 0.005), crank * ShipKit.at(-0.012, -0.012, 0.01, Vector3(0, 0, -0.8)), 0.42, 0.45)
	kit.turned("rubber", [Vector2(0.004, 0), Vector2(0.0085, 0.004), Vector2(0.0085, 0.022), Vector2(0, 0.022)], crank * ShipKit.at(-0.026, -0.026, 0.011), 0.8, 0.0, 10)


## The claw on the muzzle, its prongs closed over each other.
static func folded(item: Item) -> MeshInstance3D:
	var kit := _kit(item)
	var place := Transform3D(Basis.IDENTITY, MUZZLE)
	kit.turned("gun", [Vector2(0, -0.022), Vector2(0.018, -0.022), Vector2(0.024, -0.012), Vector2(0.026, 0.012)], place, 0.5, 0.2, 12)
	_prongs(kit, place, [Vector2(0.021, -0.004), Vector2(0.039, -0.018), Vector2(0.036, -0.036), Vector2(0.016, -0.054)], Vector2(0.004, -0.064))
	return kit.build("Claw")


## The claw at the end of the line, for the scene's AnchorMark: it holds on at the origin, to
## something at -Z.
static func open(item: Item) -> ArrayMesh:
	var kit := _kit(item)
	kit.turned("gun", [Vector2(0, 0.062), Vector2(0.026, 0.066), Vector2(0.024, 0.084), Vector2(0.012, 0.09), Vector2(0.01, EYE), Vector2(0, EYE)], Transform3D.IDENTITY, 0.5, 0.2, 12)
	_prongs(kit, Transform3D.IDENTITY, [Vector2(0.018, 0.074), Vector2(0.052, 0.076), Vector2(0.074, 0.048), Vector2(0.076, 0.018)], Vector2(0.068, -0.012))
	return _mesh_of(kit)


## Prongs along `points` (distance from Z, z), each with a point that ends at `tip`.
static func _prongs(kit: WornKit, place: Transform3D, points: Array[Vector2], tip: Vector2) -> void:
	for i in PRONGS:
		var turned := place * Transform3D(Basis(Vector3.BACK, TAU * (i + 0.5) / PRONGS), Vector3.ZERO)
		var line := PackedVector3Array()
		for point in points:
			line.append(Vector3(point.x, 0, point.y))
		kit.tube("steel", 0.0075, line, turned, true, 0.4, 0.5, 8)
		var from := line[-1]
		var to := Vector3(tip.x, 0, tip.y)
		var way := from.direction_to(to)
		kit.turned("steel", [Vector2(0.0075, -0.002), Vector2(0.0075, 0.002), Vector2(0.001, from.distance_to(to))],
			turned * Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), from), 0.4, 0.5, 8)
		kit.turned("iron", [Vector2(0.0, -0.011), Vector2(0.008, -0.011), Vector2(0.008, 0.011), Vector2(0, 0.011)],
			turned * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), line[0]), 0.42, 0.45, 8)


## The state band's shape.
static func band() -> ArrayMesh:
	var kit := WornKit.new()
	kit.prism("bone", WornKit.octagon(BAND_SIZE, 0.025), BAND_AFT - BAND_FORE, Transform3D.IDENTITY)
	return _mesh_of(kit)


## The line, 1 m of it along Z. It has to be seen across a dark hold, so it shines a little.
static func line() -> ArrayMesh:
	var kit := WornKit.new()
	kit.tube("bare", LINE_RADIUS, [Vector3(0, 0, -0.5), Vector3(0, 0, 0.5)], Transform3D.IDENTITY, false, 0.45, 0.4, 8)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = WornKit.color("letters")
	skin.roughness = 0.5
	skin.emission_enabled = true
	skin.emission = WornKit.color("letters")
	skin.emission_energy_multiplier = 0.35
	var mesh := _mesh_of(kit)
	mesh.surface_set_material(0, skin)
	return mesh


static func _mesh_of(kit: WornKit) -> ArrayMesh:
	var made := kit.build()
	var mesh: ArrayMesh = made.mesh
	made.free()  # Only its mesh is wanted.
	return mesh


## Each is worn its own way, and the same way on every peer, by its name.
static func _kit(item: Item) -> WornKit:
	var kit := WornKit.new(absi(String(item.name).hash()) % 900 + 1)
	kit.wear = 1.0
	kit.rust = 0.6
	kit.dust = 0.3
	kit.grime = 0.8
	return kit
