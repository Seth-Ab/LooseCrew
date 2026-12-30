class_name CrateLooks
extends RefCounted
## What a customer's crate looks like, built with WornKit: boards in a dark frame, two straps,
## the customer's name, what's in it and what using it costs. Only looks: what collides are
## the boxes in the crate's scene. The scene's Band runs round it at BAND_Y, over the straps,
## and nothing here may stick out as far there. It's a hoop, so it doesn't fill an open crate.
##
## Sealed, the lid is on, with paper tape and a red seal over the joint, front and back. Once
## it's opened, the lid hangs folded behind it, the straps are loose and each half of the torn
## tape has its half of the seal.

const HALF := Crate.SIZE / 2.0
const WALL := Crate.WALL
const BAND_Y := 0.02
const BAND_HALF := 0.02
## The boards are this far behind the frame.
const INSET := 0.008
const JOINT := HALF.y - WALL  # Where the lid starts.
const STRAP_X := 0.232
const STRAP_WIDE := 0.045
const TAPE_WIDE := 0.07
const TAPE_FOOT := 0.112
const SEAL := 0.027
const BOARDS := 3


## The state band, 5 mm proud of the frame. The scene says where it goes.
static func band() -> ArrayMesh:
	var shape := WornKit.Shape.new()
	var up := Vector3(0, BAND_HALF, 0)
	var lip := 0.01
	for i in 4:
		var turn := Basis(Vector3.UP, PI / 2.0 * i)
		var out := (HALF.z if i % 2 == 0 else HALF.x) + 0.005
		var right := turn.x * ((HALF.x if i % 2 == 0 else HALF.z) + 0.005)
		shape.rect(turn.z * out, right, up)
		for way: float in [-1.0, 1.0]:  # Its upper and lower edges, back to the boards.
			shape.rect(turn.z * (out - lip) + up * way, right, turn.z * -way * lip)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = shape.vertices
	arrays[Mesh.ARRAY_NORMAL] = shape.normals
	arrays[Mesh.ARRAY_INDEX] = shape.indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


static func box(item: Item) -> MeshInstance3D:
	var kit := _kit(item)
	var high := JOINT + HALF.y
	var middle := (JOINT - HALF.y) / 2.0
	var deep := WALL - INSET
	kit.block("pad_dark", Vector3(HALF.x * 2.0 - 0.02, WALL, HALF.z * 2.0 - 0.02), ShipKit.at(0, WALL / 2.0 - HALF.y, 0), 0.9)
	for way: float in [-1.0, 1.0]:
		kit.block("bone", Vector3(HALF.x * 2.0 - INSET * 2.0, high, deep), ShipKit.at(0, middle, way * (HALF.z - INSET - deep / 2.0)))
		kit.block("bone", Vector3(deep, high, HALF.z * 2.0 - WALL * 2.0), ShipKit.at(way * (HALF.x - INSET - deep / 2.0), middle, 0))
		# Padding round the cartridge, so an empty crate shows what's missing.
		kit.block("pad", Vector3(HALF.x * 2.0 - WALL * 2.0, 0.15, 0.022), ShipKit.at(0, 0.075 - HALF.y + WALL, way * (HALF.z - WALL - 0.011)), 0.9)
		for x: float in [-1.0, 1.0]:
			kit.block("gun", Vector3(0.036, high, 0.036), ShipKit.at(x * (HALF.x - 0.018), middle, way * (HALF.z - 0.018)))
			kit.block("wool", Vector3(STRAP_WIDE, high, 0.012), ShipKit.at(x * STRAP_X, middle, way * (HALF.z - 0.005)), 0.9)
			kit.block("iron", Vector3(0.058, 0.04, 0.012), ShipKit.at(x * STRAP_X, -0.06, way * (HALF.z + 0.005)), 0.42, 0.45)
		for y: float in [0.016 - HALF.y, JOINT - 0.012]:
			var wide := 0.032 if y < 0.0 else 0.024
			kit.block("gun", Vector3(HALF.x * 2.0 - 0.072, wide, 0.014), ShipKit.at(0, y, way * (HALF.z - 0.0085)))
			kit.block("gun", Vector3(0.014, wide, HALF.z * 2.0 - 0.072), ShipKit.at(way * (HALF.x - 0.0085), y, 0))
		# A dark edge above and below the band.
		for y: float in [BAND_Y - BAND_HALF - 0.004, BAND_Y + BAND_HALF + 0.004]:
			kit.block("rubber", Vector3(HALF.x * 2.0 + 0.006, 0.008, 0.02), ShipKit.at(0, y, way * (HALF.z - 0.007)), 0.85)
			kit.block("rubber", Vector3(0.02, 0.008, HALF.z * 2.0 - 0.034), ShipKit.at(way * (HALF.x - 0.007), y, 0), 0.85)
		# A slot for a hand in each end.
		kit.block("soot", Vector3(0.006, 0.036, 0.12), ShipKit.at(way * (HALF.x - INSET), 0.092, 0), 0.9)
		var face := _face(way) * ShipKit.at(0, 0, -INSET)
		var worn_by := kit.wear
		kit.wear = 0.5  # Still to be read.
		kit.stencil("HALFWAY DEPOT", face * ShipKit.at(0, 0.076, 0), 0.038, "ink")
		kit.sticker(Vector2(0.3, 0.046), face * ShipKit.at(0, -0.05, 0), "paper")
		kit.stencil("RECYCLER CARTRIDGE", face * ShipKit.at(0, -0.05, 0.004), 0.025, "ink")
		kit.sticker(Vector2(0.34, 0.058), face * ShipKit.at(0, -0.115, 0), "warning")
		kit.stencil("IF USED: HALF PAY", face * ShipKit.at(0, -0.115, 0.004), 0.03, "letters")
		kit.wear = worn_by
	return kit.build("Box")


static func closed(item: Item) -> MeshInstance3D:
	var kit := _kit(item)
	var deep := (HALF.z * 2.0 - 0.008) / BOARDS
	for i in BOARDS:
		kit.block("bone", Vector3(HALF.x * 2.0 - 0.06, WALL - 0.004, deep - 0.004), ShipKit.at(0, JOINT + WALL / 2.0 - 0.002, (i - (BOARDS - 1) / 2.0) * deep))
	kit.block("soot", Vector3(HALF.x * 2.0 - 0.08, WALL - 0.012, HALF.z * 2.0 - 0.02), ShipKit.at(0, JOINT + WALL / 2.0 - 0.002, 0), 0.9)
	for x: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.034, WALL, HALF.z * 2.0), ShipKit.at(x * (HALF.x - 0.017), JOINT + WALL / 2.0, 0))
		kit.block("wool", Vector3(STRAP_WIDE, WALL + 0.001, HALF.z * 2.0 + 0.002), ShipKit.at(x * STRAP_X, JOINT + WALL / 2.0, 0), 0.9)
	_worn_little(kit)
	kit.block("paper", Vector3(TAPE_WIDE, 0.003, HALF.z * 2.0), ShipKit.at(0, HALF.y - 0.002, 0), 0.8)
	for way: float in [-1.0, 1.0]:
		var face := _face(way)
		kit.block("paper", Vector3(TAPE_WIDE, HALF.y - TAPE_FOOT, 0.01), face * ShipKit.at(0, (HALF.y + TAPE_FOOT) / 2.0, -0.003), 0.8)
		kit.prism("warning", _disc(0.0, TAU), 0.009, face * ShipKit.at(0, JOINT, 0.0055))
		kit.stencil("HD", face * ShipKit.at(0, JOINT, 0.01), 0.022)
	return kit.build("LidClosed")


static func opened(item: Item) -> MeshInstance3D:
	var kit := _kit(item)
	# The lid's boards fold together, so they hang above the band.
	var deep := (HALF.z * 2.0 - 0.008) / BOARDS
	var thick := 0.008
	var top := HALF.y - 0.004
	for i in BOARDS:
		kit.block("bone", Vector3(HALF.x * 2.0 - 0.03 - i * 0.012, deep, thick), ShipKit.at(0, top - deep / 2.0, -HALF.z - 0.002 - thick * (i + 0.5) - i * 0.001))
	for x: float in [-1.0, 1.0]:
		kit.turned("iron", [Vector2(0.008, -0.03), Vector2(0.008, 0.03), Vector2(0, 0.03)], ShipKit.at(x * 0.12, top - 0.004, -HALF.z - 0.004, Vector3(0, PI / 2.0, 0)), 0.42, 0.45, 8)
		for way: float in [-1.0, 1.0]:  # The straps' loose ends.
			kit.block("wool", Vector3(STRAP_WIDE, 0.06, 0.005), _face(way) * ShipKit.at(x * STRAP_X, JOINT - 0.03, 0.013, Vector3(0.35, 0, 0)), 0.9)
	_worn_little(kit)
	var tear := [0.007, 0.003, 0.01]
	for way: float in [-1.0, 1.0]:
		var face := _face(way)
		if way > 0.0:
			kit.block("paper", Vector3(TAPE_WIDE, JOINT - 0.01 - TAPE_FOOT, 0.01), face * ShipKit.at(0, (JOINT - 0.01 + TAPE_FOOT) / 2.0, -0.003), 0.8)
			for i in tear.size():
				var x := (i - 1) * TAPE_WIDE / 3.0
				var half := TAPE_WIDE / 6.0
				kit.prism("paper", [Vector2(x - half, 0), Vector2(x + half, 0), Vector2(x + half * 0.3, tear[i])], 0.01, face * ShipKit.at(0, JOINT - 0.01, -0.003), PackedVector2Array(), 0.8)
			kit.prism("warning", _disc(PI - 0.3, TAU - 0.3), 0.009, face * ShipKit.at(0, JOINT - 0.002, 0.0055))
		else:  # The other half came off with the lid.
			var on := face * ShipKit.at(0, 0, 0.029)
			kit.block("paper", Vector3(TAPE_WIDE, deep - 0.02, 0.002), on * ShipKit.at(0, top - deep / 2.0 + 0.01, 0), 0.8)
	return kit.build("LidOpen")


## The front (1) or the back (-1) as a wall: its middle, facing out.
static func _face(way: float) -> Transform3D:
	return ShipKit.at(0, 0, way * HALF.z, Vector3(0, 0.0 if way > 0.0 else PI, 0))


## The seal, or the piece of it between two angles.
static func _disc(from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var whole := is_equal_approx(to - from, TAU)
	for i in 14 if whole else 9:
		out.append(Vector2.from_angle(lerpf(from, to, i / (14.0 if whole else 8.0))) * SEAL)
	return out


## The tape and the seal are new, however old the crate is.
static func _worn_little(kit: WornKit) -> void:
	kit.wear = 0.2
	kit.rust = 0.0
	kit.grime = 0.3


static func _kit(item: Item) -> WornKit:
	var kit := WornKit.new(absi(String(item.name).hash()) % 900 + 1)
	kit.wear = 1.0
	kit.rust = 0.5
	kit.dust = 0.4
	kit.grime = 0.8
	return kit
