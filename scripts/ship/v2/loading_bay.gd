class_name LoadingBay
extends Node3D
## The loading bay under the Jerry-Rig v2's cargo lift (docs/SHIP_V2.md, The cargo lift): a
## plain, closed, gray room that stands in for wherever the ship is. It isn't a room of the
## ship. CargoLift builds it, and draws it only when it can be seen.

## Where it is: x and z round the lift, the floor and the ceiling.
const AREA := Rect2(-6.0, 1.4, 12.0, 12.0)
const PIT := 0.2  # The platform settles into the floor.
const WALL := 0.3

var _body: StaticBody3D
var _kit := WornKit.new(2335)


func _ready() -> void:
	var lift: Dictionary = V2Layout.data.lift
	var place := Rect2(lift.x0, lift.z0, lift.x1 - lift.x0, lift.z1 - lift.z0)
	var floor_y := -CargoLift.DEPTH
	var top := CargoLift.SHAFT_BOTTOM
	var opening := Rect2(-CargoLift.TRUNK_HALF, place.position.y, 2.0 * CargoLift.TRUNK_HALF, place.size.y)
	_body = StaticBody3D.new()
	_body.name = "Body"
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	# The floor, round the pit, and the ceiling, round the shaft.
	for piece in _round(AREA.grow(WALL), place):
		_solid("gun", piece, floor_y - WALL, floor_y)
	_solid("soot", place, floor_y - PIT - WALL, floor_y - PIT)
	for piece in _round(AREA.grow(WALL), opening):
		_solid("gun", piece, top, top + 0.06)
	var outer := AREA.grow(WALL)
	for wall: Rect2 in [Rect2(outer.position.x, outer.position.y, WALL, outer.size.y), Rect2(AREA.end.x, outer.position.y, WALL, outer.size.y),
			Rect2(AREA.position.x, outer.position.y, AREA.size.x, WALL), Rect2(AREA.position.x, AREA.end.y, AREA.size.x, WALL)]:
		_solid("ash", wall, floor_y, top)
	_dress(place, opening, floor_y, top)
	add_child(_kit.build("Dressing"))


## Whether a place is in here or in the shaft over it, so under the hold's floor but not out
## in space.
static func holds(at: Vector3) -> bool:
	return at.y > -CargoLift.DEPTH - WALL and at.y < 0.0 and AREA.has_point(Vector2(at.x, at.z))


static func _round(all: Rect2, hole: Rect2) -> Array[Rect2]:
	return [Rect2(all.position.x, all.position.y, all.size.x, hole.position.y - all.position.y),
		Rect2(all.position.x, hole.end.y, all.size.x, all.end.y - hole.end.y),
		Rect2(all.position.x, hole.position.y, hole.position.x - all.position.x, hole.size.y),
		Rect2(hole.end.x, hole.position.y, all.end.x - hole.end.x, hole.size.y)]


func _solid(tint: String, area: Rect2, low: float, high: float) -> void:
	var size := Vector3(area.size.x, high - low, area.size.y)
	var at := Vector3(area.get_center().x, (low + high) / 2.0, area.get_center().y)
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	_body.add_child(shape)
	_kit.block(tint, size, Transform3D(Basis.IDENTITY, at))


## Plates, ribs and stripes, a few crates of other people's, and the lamps.
func _dress(place: Rect2, opening: Rect2, floor_y: float, top: float) -> void:
	_kit.deck(Rect2(AREA.position.x, AREA.position.y, AREA.size.x, place.position.y - AREA.position.y), floor_y + 0.004, 1.75)
	_kit.deck(Rect2(AREA.position.x, place.end.y, AREA.size.x, AREA.end.y - place.end.y), floor_y + 0.004, 1.75)
	for side: Rect2 in [Rect2(AREA.position.x, place.position.y, place.position.x - AREA.position.x, place.size.y),
			Rect2(place.end.x, place.position.y, AREA.end.x - place.end.x, place.size.y)]:
		_kit.deck(side, floor_y + 0.004, 1.75)
	var rim := place.grow(0.26)
	var middle := rim.get_center()
	for way: float in [-1.0, 1.0]:  # Stripes round where the platform comes down.
		for bar: Array in [[Vector2(rim.size.x, 0.22), Vector2(0, way * (rim.size.y - 0.22) / 2.0), 0.0],
				[Vector2(place.size.y, 0.22), Vector2(way * (rim.size.x - 0.22) / 2.0, 0), PI / 2.0]]:
			var on := Transform3D(Basis(Vector3.UP, bar[2]) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(middle.x + bar[1].x, floor_y + 0.02, middle.y + bar[1].y))
			_kit.hazard(bar[0] - Vector2(0.02, 0.04), on)
	# Where a customer's cargo waits, beside where the platform comes down.
	var spot: Vector3 = $CargoSpot.position
	var flat := Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(spot.x, floor_y + 0.012, spot.z))
	for way: float in [-1.0, 1.0]:
		_kit.plate("bone", Vector2(1.2, 0.07), flat * ShipKit.at(0, way * 0.565, 0), 0.008)
		_kit.plate("bone", Vector2(0.07, 1.06), flat * ShipKit.at(way * 0.565, 0, 0), 0.008)
	_kit.stencil("CARGO", flat * ShipKit.at(0, -0.78, 0), 0.2)
	var high := top - floor_y
	# Upright ribs round the walls, and a band at hand height.
	for k in 5:
		var along := 1.2 + k * 2.4
		for wall: Array in [[Vector3(AREA.position.x + 0.05, 0, AREA.position.y + along), Vector3(0.1, high, 0.18)],
				[Vector3(AREA.end.x - 0.05, 0, AREA.position.y + along), Vector3(0.1, high, 0.18)],
				[Vector3(AREA.position.x + along, 0, AREA.position.y + 0.05), Vector3(0.18, high, 0.1)],
				[Vector3(AREA.position.x + along, 0, AREA.end.y - 0.05), Vector3(0.18, high, 0.1)]]:
			_kit.block("gun", wall[1], Transform3D(Basis.IDENTITY, wall[0] + Vector3(0, floor_y + high / 2.0, 0)))
		_kit.block("gun", Vector3(AREA.size.x, 0.16, 0.2), ShipKit.at(0, top - 0.08, AREA.position.y + along))
	for turn in 4:
		var basis := Basis(Vector3.UP, turn * PI / 2.0)
		var on := Transform3D(basis, Vector3(AREA.get_center().x, floor_y + 1.2, AREA.get_center().y) - basis.z * (AREA.size.x / 2.0 - 0.02))
		_kit.hazard(Vector2(AREA.size.x - 0.2, 0.14), on)
		_kit.stencil(["LOADING BAY", "BAY 1", "LOADING BAY", "KEEP CLEAR"][turn], on * ShipKit.at(1.2 if turn % 2 == 0 else -1.2, 1.3, 0.01), 0.42)
	# Crates against the walls.
	for crate: Array in [[Vector3(-4.9, 0, 3.0), 1.2, "olive", "DEPOT 4"], [Vector3(-4.9, 0, 4.5), 0.9, "putty", "KETTLE"],
			[Vector3(-4.9, 1.2, 3.0), 0.8, "oxide", "RUSH"], [Vector3(4.8, 0, 11.6), 1.4, "navy", "MAGPIE"], [Vector3(3.2, 0, 12.2), 0.9, "olive", "LOT 41"],
			[Vector3(4.9, 0, 2.6), 1.0, "bone", "KETTLE"]]:
		var size: float = crate[1]
		var at: Vector3 = crate[0] + Vector3(0, floor_y + size / 2.0, 0)
		var box := BoxShape3D.new()
		box.size = Vector3.ONE * size
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = at
		_body.add_child(shape)
		_kit.block(crate[2], Vector3.ONE * (size - 0.06), Transform3D(Basis.IDENTITY, at))
		for i in 4:
			var a := -1.0 if i < 2 else 1.0
			var b := -1.0 if i % 2 == 0 else 1.0
			_kit.block("gun", Vector3(0.07, size, 0.07), Transform3D(Basis.IDENTITY, at + Vector3(a, 0, b) * (size - 0.07) / 2.0))
			_kit.block("gun", Vector3(size, 0.07, 0.07), Transform3D(Basis.IDENTITY, at + Vector3(0, a, b) * (size - 0.07) / 2.0))
			_kit.block("gun", Vector3(0.07, 0.07, size), Transform3D(Basis.IDENTITY, at + Vector3(a, b, 0) * (size - 0.07) / 2.0))
		for turn in 4:
			var basis := Basis(Vector3.UP, turn * PI / 2.0)
			_kit.stencil(crate[3], Transform3D(basis, at + basis.z * (size / 2.0 - 0.02)), size * 0.16, "letters", true)
