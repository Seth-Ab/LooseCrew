extends WornRoom
## The crew deck's washroom (docs/SHIP_V2.md, The washroom): stained tiles and old enamel, a
## shower stall with a curtain, a basin with a dull steel mirror, a toilet for when there's no
## gravity, towels and a duck. Only looks. Its furniture fills the layout's blocks, Shower,
## Basin and Toilet.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")

const FLOOR := 3.5
const HIGH := 3.5
## The walls' faces.
const GALLERY := 5.8
const OUTER := 9.45
const FORE := -9.1
const AFT := -7.0
const BEND := 2.6
const LEAN := 0.9
## Tiles go this high, about this big.
const TILED := 1.9
const TILE := 0.25
const TILES := {"cream": 6, "husk": 4, "wool": 2, "shell": 2}
const DOOR_Z := -8.05
## The frame between the basin and the wet end.
const FRAME_X := 8.26

var _worn: WornKit
var _random := RandomNumberGenerator.new()


func _dress() -> void:
	_random.seed = room.hash()
	for name: String in ["Shower", "Basin", "Toilet"]:
		(get_node(name) as GrayBlock).drawn = false
	_worn = WornKit.new(room.hash() % 1000)
	_worn.handles = false
	_worn.wear = 0.85
	_wet_floor()
	_walls()
	_ceiling()
	_frame_between()
	_shower()
	_basin()
	_toilet()
	_towels()
	_dress_doorways(_worn, 2.95)
	add_child(_worn.build())


func _cube(tint: String, x: Vector2, h: Vector2, z: Vector2, rough := 0.55, metal := 0.0) -> void:
	_worn.block(tint, Vector3(x.y - x.x, h.y - h.x, z.y - z.x), ShipKit.at((x.x + x.y) / 2.0, FLOOR + (h.x + h.y) / 2.0, (z.x + z.y) / 2.0), rough, metal)


func _at(x: float, h: float, z: float) -> Vector3:
	return Vector3(x, FLOOR + h, z)


func _stand(x: float, h: float, z: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), _at(x, h, z))


func _tube(tint: String, radius: float, points: Array, curved := false, metal := 0.45) -> void:
	_worn.tube(tint, radius, PackedVector3Array(points), Transform3D.IDENTITY, curved, 0.35, metal, 8)


func _tint() -> String:
	var total := 0
	for one: int in TILES.values():
		total += one
	var pick := _random.randi() % total
	for tint: String in TILES:
		pick -= TILES[tint]
		if pick < 0:
			return tint
	return "cream"


## Small enamel tiles on a wall, a few of them gone or odd.
func _tiles(on: ShipKit.Wall) -> void:
	backing(_worn, on)
	var count := Vector2i(maxi(1, roundi(on.length / TILE)), maxi(1, roundi(on.height / TILE)))
	var cell := Vector2(on.length / count.x, on.height / count.y)
	for i in count.x:
		for j in count.y:
			var tint := _tint()
			var odd := _random.randf()
			if odd < 0.02:
				tint = "umber"
			var deep := 0.006 if odd < 0.02 else 0.013
			_worn.plate(tint, cell - Vector2.ONE * 0.009, on.at((i + 0.5) * cell.x, (j + 0.5) * cell.y, -0.001), deep, 0.25)


func _wet_floor() -> void:
	var on := ShipKit.Wall.new()
	on.frame = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(GALLERY, FLOOR, AFT))
	backing(_worn, flat_part_of(on, OUTER - GALLERY, AFT - FORE))
	var count := Vector2i(12, 7)
	var cell := Vector2((OUTER - GALLERY) / count.x, (AFT - FORE) / count.y)
	for i in count.x:
		for j in count.y:
			_worn.plate("deck" if (i + j) % 2 == 0 else "husk", cell - Vector2.ONE * 0.012, on.at((i + 0.5) * cell.x, (j + 0.5) * cell.y, -0.018), 0.018, 0.4)
	# The drain.
	_worn.turned("iron", [Vector2(0.17, 0), Vector2(0.17, 0.006), Vector2(0.13, 0.008), Vector2(0.12, 0.002), Vector2(0, 0.002)], _stand(7.75, 0.005, -8.05), 0.4, 0.45, 20)
	for i in 5:
		var x := -0.08 + i * 0.04
		var long := sqrt(0.12 * 0.12 - x * x) * 1.8
		_cube("soot", Vector2(7.75 + x - 0.008, 7.75 + x + 0.008), Vector2(0.006, 0.019), Vector2(-8.05 - long / 2.0, -8.05 + long / 2.0), 0.8)


static func flat_part_of(on: ShipKit.Wall, long: float, high: float) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	out.frame = on.frame
	out.length = long
	out.height = high
	return out


func _walls() -> void:
	var column := Vector2(DOOR_Z - 0.75, DOOR_Z + 0.75)
	var spans: Array[Array] = [["fore", FORE, GALLERY, OUTER], ["aft", AFT, GALLERY, OUTER], ["starboard", OUTER, FORE, AFT]]
	for free: Vector2 in between(FORE, AFT, [column]):
		spans.append(["port", GALLERY, free.x, free.y])
	for span: Array in spans:
		_tiles(flat_wall(span[0], span[1], span[2], span[3], FLOOR, FLOOR + TILED))
		var low := FLOOR + TILED + (0.006 if span[0] in ["fore", "aft"] else 0.0)  # No shared corners.
		var upper := flat_wall(span[0], span[1], span[2], span[3], low, FLOOR + BEND)
		if span[0] == "port":
			flat_plates(_worn, upper, ["petrol"], 0.9)
			flat_plates(_worn, flat_wall(span[0], span[1], span[2], span[3], FLOOR + BEND, FLOOR + HIGH), ["umber"], 0.9)
		else:
			V2Panels.calm(_worn, upper, "petrol", "petrol")
	flat_plates(_worn, flat_wall("port", GALLERY, column.x, column.y, FLOOR + 2.95, FLOOR + HIGH), ["umber"], 0.9)
	# The line over the tiles.
	var line := FLOOR + TILED
	for run: Array in [[Vector3(GALLERY + 0.02, line, FORE + 0.02), Vector3(OUTER - 0.02, line, FORE + 0.02)],
			[Vector3(OUTER - 0.02, line, FORE + 0.02), Vector3(OUTER - 0.02, line, AFT - 0.02)],
			[Vector3(OUTER - 0.02, line, AFT - 0.02), Vector3(GALLERY + 0.02, line, AFT - 0.02)]]:
		_tube("oxide", 0.022, run, false, 0.0)
	# Over the bend: the upright walls go on, and the outer one leans in.
	V2Panels.calm(_worn, flat_wall("fore", FORE, GALLERY, OUTER - LEAN, FLOOR + BEND, FLOOR + HIGH), "steel")
	V2Panels.calm(_worn, flat_wall("aft", AFT, GALLERY, OUTER - LEAN, FLOOR + BEND, FLOOR + HIGH), "steel")
	for end: Array in [[FORE, Vector3.BACK], [AFT, Vector3.FORWARD]]:
		var z: float = end[0]
		var out: Vector3 = end[1]
		var corners := PackedVector3Array([_at(OUTER - LEAN, BEND, z), _at(OUTER, BEND, z), _at(OUTER - LEAN, HIGH, z)])
		piece(_worn, "umber", corners, out)
		piece(_worn, "soot", Transform3D(Basis.IDENTITY, -out * 0.012) * corners, out, 0.008, 0.0)
	var into := Vector3(-1, -1, 0).normalized()
	for i in 3:
		var z0 := FORE + i * (AFT - FORE) / 3.0
		var z1 := z0 + (AFT - FORE) / 3.0
		var corners := PackedVector3Array([_at(OUTER, BEND, z0), _at(OUTER, BEND, z1), _at(OUTER - LEAN, HIGH, z1), _at(OUTER - LEAN, HIGH, z0)])
		piece(_worn, "umber" if i != 1 else "petrol", corners, into)
		piece(_worn, "soot", Transform3D(Basis.IDENTITY, -into * 0.012) * corners, into, 0.008, 0.0)
		for z: float in [z0 + 0.07, z1 - 0.07]:
			for up: float in [0.08, 0.82]:
				_worn.bolt(Transform3D(Basis(Vector3.BACK, Vector3(-1, 1, 0).normalized(), into), _at(OUTER - up, BEND + up, z)) * ShipKit.at(0, 0, 0.03), 0.013)
	_worn.tube("gun", 0.033, [_at(OUTER - 0.022, BEND, FORE), _at(OUTER - 0.022, BEND, AFT)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)


func _ceiling() -> void:
	var lamp: Light3D = get_node("Light")
	var tray := Vector2(lamp.position.x, lamp.position.z)
	var area := Rect2(GALLERY, FORE, OUTER - LEAN - GALLERY, AFT - FORE)
	WornRoom.ceiling(_worn, area, FLOOR + HIGH, [tray], {"gun": 2, "umber": 3, "ash": 1}, true)
	lamp_tray(_worn, Vector3(tray.x, FLOOR + HIGH, tray.y), true, true)
	# Pipes along both corners, into the walls at their ends.
	for side: Array in [[FORE, 1.0], [AFT, -1.0]]:
		for i in 3:
			var z: float = side[0] + side[1] * [0.07, 0.07, 0.19][i]
			var h: float = HIGH - [0.21, 0.08, 0.075][i]
			_worn.duct([_at(GALLERY, h, z), _at(OUTER - LEAN + (HIGH - h) - 0.03, h, z)], [0.045, 0.035, 0.05][i], ["brass", "petrol", "oxide"][i])


## The eight-sided frame before the wet end, shallow enough to walk past.
func _frame_between() -> void:
	var half := (AFT - FORE) / 2.0
	const CUT := 0.245
	const IN := 0.09
	var outline := PackedVector2Array([Vector2(-half + 0.05, 0), Vector2(half - 0.05, 0), Vector2(half, 0.05), Vector2(half, HIGH - CUT),
		Vector2(half - CUT, HIGH), Vector2(-half + CUT, HIGH), Vector2(-half, HIGH - CUT), Vector2(-half, 0.05)])
	var hole := PackedVector2Array([Vector2(-half + 0.14, 0.02), Vector2(half - 0.14, 0.02), Vector2(half - IN, 0.09), Vector2(half - IN, HIGH - CUT - 0.04),
		Vector2(half - CUT - 0.04, HIGH - IN), Vector2(-half + CUT + 0.04, HIGH - IN), Vector2(-half + IN, HIGH - CUT - 0.04), Vector2(-half + IN, 0.09)])
	var place := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), _at(FRAME_X, 0, (FORE + AFT) / 2.0))
	_worn.prism("gun", outline, 0.14, place, hole)
	for way: float in [-1.0, 1.0]:
		for spot: Vector2 in [Vector2(-half + 0.045, 0.7), Vector2(-half + 0.045, 1.6), Vector2(-half + 0.045, 2.6), Vector2(half - 0.045, 0.7), Vector2(half - 0.045, 1.6), Vector2(half - 0.045, 2.6), Vector2(-0.4, HIGH - 0.045), Vector2(0.4, HIGH - 0.045)]:
			_worn.bolt(Transform3D(Basis(Vector3.UP, way * PI / 2.0), _at(FRAME_X + way * 0.07, spot.y, (FORE + AFT) / 2.0 + spot.x)), 0.018, 0.011)


func _shower() -> void:
	const X := Vector2(8.46, 9.44)
	const Z := Vector2(-9.09, -8.11)
	# The tray, with a high lip.
	_cube("cream", Vector2(X.x, X.y), Vector2(0.0, 0.04), Vector2(Z.x, Z.y), 0.2)
	for side: Array in [[Vector2(X.x, X.x + 0.09), Z], [Vector2(X.y - 0.07, X.y), Z], [Vector2(X.x + 0.091, X.y - 0.071), Vector2(Z.x, Z.x + 0.07)], [Vector2(X.x + 0.091, X.y - 0.071), Vector2(Z.y - 0.09, Z.y)]]:
		SoftParts.rounded_box(_worn, "cream", Vector3(side[0].y - side[0].x, 0.15, side[1].y - side[1].x), 0.035, ShipKit.at((side[0].x + side[0].y) / 2.0, FLOOR + 0.115, (side[1].x + side[1].y) / 2.0), 0.2)
	_worn.turned("iron", [Vector2(0.07, 0), Vector2(0.07, 0.006), Vector2(0, 0.006)], _stand(8.98, 0.04, -8.6), 0.4, 0.45, 14)
	# Posts and the rail the curtain hangs from.
	for at: Vector2 in [Vector2(X.x + 0.04, Z.y - 0.04), Vector2(X.x + 0.04, Z.x + 0.04), Vector2(X.y - 0.04, Z.y - 0.04)]:
		_tube("bare", 0.022, [_at(at.x, 0.18, at.y), _at(at.x, 2.06, at.y)])
	_tube("bare", 0.02, [_at(X.x + 0.04, 2.06, Z.x), _at(X.x + 0.04, 2.06, Z.y - 0.04), _at(X.y, 2.06, Z.y - 0.04)])
	# The curtain: gathered at the fore side of the front, and drawn along the aft side.
	for run: Array in [[Vector3(X.x + 0.045, 0, Z.x + 0.08), Vector3(0, 0, 0.055), 7], [Vector3(X.x + 0.09, 0, Z.y - 0.045), Vector3(0.09, 0, 0), 10]]:
		var from: Vector3 = run[0]
		var step: Vector3 = run[1]
		var long := Vector2(step.x, step.z).length()
		var turn := atan2(-step.z, step.x)
		for i: int in run[2]:
			var at: Vector3 = from + step * (i + 0.5)
			var fold := turn + (0.6 if i % 2 == 0 else -0.6)
			_worn.block("wool_blue" if i % 3 else "shell", Vector3(long * 1.18, 1.7, 0.008), Transform3D(Basis(Vector3.UP, fold), Vector3(at.x, FLOOR + 1.13, at.z)), 0.7)
			_worn.turned("brass", [Vector2(0.026, -0.008), Vector2(0.034, -0.008), Vector2(0.034, 0.008), Vector2(0.026, 0.008)], Transform3D(Basis(Vector3.UP, turn + PI / 2.0), Vector3(at.x, FLOOR + 2.055, at.z)), 0.4, 0.4, 10)
	# Pipe, head and taps on the outer wall.
	_tube("brass", 0.024, [_at(9.4, 0.9, -8.75), _at(9.4, 1.98, -8.75), _at(9.34, 2.04, -8.73), _at(9.1, 2.03, -8.65)], true)
	_worn.turned("brass", [Vector2(0.03, 0.06), Vector2(0.095, 0), Vector2(0.095, -0.015), Vector2(0, -0.015)], _stand(9.07, 1.97, -8.64), 0.3, 0.45, 18)
	for i in 2:
		var z := -8.86 + i * 0.22
		_worn.turned("oxide" if i == 0 else "petrol", [Vector2(0.015, 0), Vector2(0.055, 0.04), Vector2(0.05, 0.06), Vector2(0, 0.065)], Transform3D(Basis(Vector3.UP, -PI / 2.0), _at(9.425, 1.05, z)), 0.35, 0.3, 8)
	_tube("brass", 0.018, [_at(9.4, 1.05, -8.86), _at(9.4, 1.05, -8.64)])
	# Soap and bottles in the corner.
	_cube("bare", Vector2(9.15, 9.43), Vector2(1.3, 1.32), Vector2(-9.08, -8.93), 0.4, 0.45)
	for i in 3:
		var high := 0.14 + 0.05 * (i % 2)
		_worn.turned(["vinyl", "petrol", "sand"][i], [Vector2(0.032, 0), Vector2(0.032, high), Vector2(0.012, high + 0.025), Vector2(0.012, high + 0.05), Vector2(0, high + 0.05)], _stand(9.19 + i * 0.09, 1.32, -9.01), 0.3, 0.0, 12)
	# A board over the stall with its rule.
	_cube("umber", Vector2(8.46, 8.49), Vector2(1.99, 2.098), Vector2(-9.05, -8.12))
	_worn.sticker(Vector2(0.62, 0.075), Transform3D(Basis(Vector3.UP, -PI / 2.0), _at(8.459, 2.045, -8.58)), "paper", "TWO MINUTES. THAT MEANS YOU")


func _basin() -> void:
	const X := Vector2(6.57, 8.03)
	_cube("petrol", X, Vector2(0.08, 0.68), Vector2(-7.36, -7.01))
	_cube("gun", Vector2(X.x + 0.04, X.y - 0.04), Vector2(0.0, 0.08), Vector2(-7.33, -7.01))
	var front := Transform3D(Basis(Vector3.UP, PI), _at(7.3, 0, -7.36))
	for x: float in [-0.36, 0.36]:
		_worn.plate("umber", Vector2(0.68, 0.5), front * ShipKit.at(x, 0.38, 0), 0.012)
		_worn.bolts(front * ShipKit.at(x, 0.38, 0.012), Vector2(0.68, 0.5), 0.04, 0.01)
		_worn.block("iron", Vector3(0.02, 0.15, 0.014), front * ShipKit.at(x * 0.15, 0.45, 0.019), 0.42, 0.45)
	# The top, in brushed steel, with the enamel bowl sunk in.
	for part: Array in [[Vector2(6.56, 7.02), Vector2(-7.39, -7.01)], [Vector2(7.6, 8.04), Vector2(-7.39, -7.01)], [Vector2(7.02, 7.6), Vector2(-7.39, -7.33)], [Vector2(7.02, 7.6), Vector2(-7.07, -7.01)]]:
		_cube("steel", part[0], Vector2(0.68, 0.73), part[1], 0.3, 0.45)
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), _at(7.31, 0, -7.2))
	_worn.prism("cream", WornKit.octagon(Vector2(0.62, 0.31), 0.11), 0.05, flat * ShipKit.at(0, 0, 0.742), WornKit.octagon(Vector2(0.5, 0.2), 0.07), 0.15)
	_worn.prism("cream", WornKit.octagon(Vector2(0.53, 0.23), 0.08), 0.014, flat * ShipKit.at(0, 0, 0.69), PackedVector2Array(), 0.12)
	_worn.turned("iron", [Vector2(0.025, 0), Vector2(0.025, 0.004), Vector2(0, 0.004)], _stand(7.31, 0.697, -7.2), 0.4, 0.45, 10)
	# The tap, from the wall.
	_tube("brass", 0.02, [_at(7.31, 0.73, -7.035), _at(7.31, 0.9, -7.035), _at(7.31, 0.93, -7.075), _at(7.31, 0.87, -7.1)], true)
	for x: float in [7.14, 7.48]:
		_worn.turned("oxide" if x < 7.3 else "petrol", [Vector2(0.012, 0), Vector2(0.038, 0.03), Vector2(0.03, 0.045), Vector2(0, 0.048)], Transform3D(Basis(Vector3.UP, PI), _at(x, 0.84, -7.015)), 0.35, 0.3, 8)
	# The duck.
	var wear := _worn.wear
	_worn.wear = 0.2
	SoftParts.rounded_box(_worn, "sand", Vector3(0.14, 0.075, 0.09), 0.033, ShipKit.at(6.79, FLOOR + 0.767, -7.24), 0.3)
	SoftParts.rounded_box(_worn, "sand", Vector3(0.062, 0.062, 0.062), 0.029, ShipKit.at(6.835, FLOOR + 0.815, -7.24), 0.3)
	_cube("warning", Vector2(6.862, 6.895), Vector2(0.805, 0.818), Vector2(-7.256, -7.224), 0.4)
	for z: float in [-7.263, -7.217]:
		_worn.turned("ink", [Vector2(0.007, 0), Vector2(0, 0.006)], Transform3D(Basis(Vector3.UP, 0.0 if z > -7.24 else PI), _at(6.847, 0.828, z + (0.006 if z > -7.24 else -0.006))), 0.2, 0.0, 8)
	_worn.wear = wear
	_worn.turned("cream", [Vector2(0.035, 0), Vector2(0.04, 0.09), Vector2(0.032, 0.09), Vector2(0.03, 0.01), Vector2(0, 0.01)], _stand(7.83, 0.73, -7.17), 0.25, 0.0, 12)
	for i in 3:
		_tube(["vinyl", "petrol", "olive"][i], 0.006, [_at(7.83 + (i - 1) * 0.01, 0.74, -7.17), _at(7.83 + (i - 1) * 0.045, 0.845, -7.17 + (i % 2) * 0.02)], false, 0.0)
	# The mirror: a dull steel plate in a heavy eight-sided frame, with a shelf and a lamp.
	var wall := Transform3D(Basis(Vector3.UP, PI), _at(7.3, 0, -7.0))
	var size := Vector2(0.82, 0.74)
	_worn.prism("gun", WornKit.octagon(size, 0.2), 0.05, wall * ShipKit.at(0, 1.46, 0.035), WornKit.octagon(size - Vector2.ONE * 0.13, 0.155))
	var worn_by := _worn.wear
	_worn.wear = 0.2
	_worn.prism("steel", WornKit.octagon(size - Vector2.ONE * 0.12, 0.16), 0.008, wall * ShipKit.at(0, 1.46, 0.024), PackedVector2Array(), 0.18)
	_worn.wear = worn_by
	_worn.block("bare", Vector3(0.9, 0.018, 0.09), wall * ShipKit.at(0, 1.02, 0.065), 0.35, 0.45)
	_worn.tube("brass", 0.005, [wall * Vector3(-0.44, 1.07, 0.11), wall * Vector3(0.44, 1.07, 0.11)], Transform3D.IDENTITY, false, 0.4, 0.45, 6)
	for i in 4:
		var high := 0.07 + 0.03 * (i % 3)
		_worn.turned(["petrol", "cream", "vinyl", "sand"][i], [Vector2(0.026, 0), Vector2(0.028, high), Vector2(0.012, high + 0.018), Vector2(0, high + 0.018)], wall * ShipKit.at(-0.3 + i * 0.19, 1.03, 0.065, Vector3(-PI / 2.0, 0, 0)), 0.3, 0.0, 10)
	_worn.block("gun", Vector3(0.6, 0.06, 0.08), wall * ShipKit.at(0, 1.92, 0.05))
	_worn.lamp("amber", Vector3(0.52, 0.012, 0.05), wall * ShipKit.at(0, 1.884, 0.06), 0.3)


func _toilet() -> void:
	const AT := Vector2(9.12, -7.35)
	_worn.turned("cream", [Vector2(0.15, 0), Vector2(0.15, 0.03), Vector2(0.11, 0.06), Vector2(0.13, 0.22), Vector2(0.21, 0.36), Vector2(0.22, 0.39), Vector2(0.17, 0.39), Vector2(0.12, 0.3), Vector2(0, 0.29)], _stand(AT.x, 0.0, AT.y), 0.15, 0.0, 22)
	_worn.turned("vinyl", [Vector2(0.14, 0.39), Vector2(0.225, 0.39), Vector2(0.23, 0.425), Vector2(0.19, 0.45), Vector2(0.14, 0.43), Vector2(0.14, 0.391)], _stand(AT.x, 0.0, AT.y), 0.6, 0.0, 22, true)
	# Straps over the thighs, with their buckles.
	for z: float in [-0.13, 0.13]:
		_cube("pad_dark", Vector2(AT.x - 0.27, AT.x - 0.22), Vector2(0.16, 0.465), Vector2(AT.y + z - 0.004, AT.y + z + 0.004), 0.8)
		_cube("pad_dark", Vector2(AT.x - 0.22, AT.x + 0.14), Vector2(0.457, 0.466), Vector2(AT.y + z - 0.025, AT.y + z + 0.025), 0.8)
		_cube("iron", Vector2(AT.x - 0.11, AT.x - 0.05), Vector2(0.466, 0.485), Vector2(AT.y + z - 0.035, AT.y + z + 0.035), 0.35, 0.45)
	# What it's all pumped into, on the outer wall, and the hose.
	var wall := Transform3D(Basis(Vector3.UP, -PI / 2.0), _at(OUTER, 0, AT.y))
	_worn.plate("gun", Vector2(0.46, 0.72), wall * ShipKit.at(0, 0.98, 0), 0.055)
	_worn.plate("oxide", Vector2(0.4, 0.66), wall * ShipKit.at(0, 0.98, 0.055), 0.02)
	_worn.bolts(wall * ShipKit.at(0, 0.98, 0.075), Vector2(0.4, 0.66), 0.04, 0.012)
	_worn.dial(0.065, wall * ShipKit.at(-0.08, 1.15, 0.075), 0.75)
	_worn.block("iron", Vector3(0.03, 0.04, 0.02), wall * ShipKit.at(0.09, 1.12, 0.085), 0.4, 0.45)
	_worn.tube("grip", 0.016, [wall * Vector3(0.09, 1.12, 0.09), wall * Vector3(0.09, 0.96, 0.09)], Transform3D.IDENTITY, false, 0.6, 0.0, 10)
	_worn.name_plate("HOLD ON", Transform3D(Basis(Vector3.UP, -PI / 2.0), _at(OUTER - 0.012, 1.52, -7.26)), 0.42, "ink")
	_tube("rubber", 0.035, [_at(9.32, 0.33, -7.35), _at(9.4, 0.4, -7.23), _at(9.38, 0.66, -7.23)], true, 0.0)
	_worn.duct([_at(9.39, 1.31, -7.55), _at(9.4, 2.6, -7.55), _at(8.65, 3.35, -7.55), _at(8.52, HIGH, -7.55)], 0.035, "putty")
	# Spare paper, on a peg, held down by a strap.
	var aft := Transform3D(Basis(Vector3.UP, PI), _at(8.62, 0, AFT))
	_tube("brass", 0.008, [aft * Vector3(0, 0.78, 0), aft * Vector3(0, 0.78, 0.11)])
	_worn.turned("letters", [Vector2(0.02, 0.012), Vector2(0.055, 0.012), Vector2(0.055, 0.095), Vector2(0.02, 0.095)], aft * ShipKit.at(0, 0.78, 0), 0.95, 0.0, 18)


func _towels() -> void:
	var wall := Transform3D(Basis.IDENTITY, _at(0, 0, FORE))
	_worn.tube("brass", 0.016, [wall * Vector3(6.15, 1.62, 0.085), wall * Vector3(7.75, 1.62, 0.085)], Transform3D.IDENTITY, false, 0.35, 0.45, 8)
	for x: float in [6.18, 7.72]:
		_tube("brass", 0.014, [wall * Vector3(x, 1.62, 0.012), wall * Vector3(x, 1.62, 0.085)])
	var tints: Array[String] = ["rug", "wool_blue", "wool"]
	for i in 3:
		var x := 6.45 + i * 0.47
		var long: float = [0.68, 0.55, 0.72][i]
		SoftParts.rounded_box(_worn, tints[i], Vector3(0.36, long, 0.03), 0.013, wall * ShipKit.at(x, 1.645 - long / 2.0, 0.1), 0.95, 0.0, 2)
		for k in 2:
			_worn.block("letters", Vector3(0.362, 0.018, 0.004), wall * ShipKit.at(x, 1.7 - long + k * 0.045, 0.116), 0.95)
	# Hooks with somebody's cap and a washbag.
	for x: float in [8.0, 8.12]:
		_tube("iron", 0.01, [wall * Vector3(x, 1.75, 0.012), wall * Vector3(x, 1.73, 0.07), wall * Vector3(x, 1.77, 0.09)], true)
	SoftParts.rounded_box(_worn, "olive", Vector3(0.2, 0.3, 0.07), 0.033, wall * ShipKit.at(8.06, 1.56, 0.052), 0.9)
	_worn.name_plate("WASH YOUR HANDS. ALL OF THEM", wall * ShipKit.at(6.95, 2.2, 0.042), 1.5, "ink")
	# A locked box of medicines over the towels' end.
	var aft := Transform3D(Basis(Vector3.UP, PI), _at(6.22, 0, AFT))
	_worn.block("cream", Vector3(0.44, 0.52, 0.09), aft * ShipKit.at(0, 1.5, 0.058), 0.3)
	_cube("warning", Vector2(6.18, 6.26), Vector2(1.4, 1.62), Vector2(-7.107, -7.104))
	_cube("warning", Vector2(6.11, 6.18), Vector2(1.47, 1.55), Vector2(-7.107, -7.104))
	_cube("warning", Vector2(6.26, 6.33), Vector2(1.47, 1.55), Vector2(-7.107, -7.104))
