extends Node3D
## What both artillery rooms are dressed with, until M5 gives them guns: a gun
## ring bolted shut in the outer wall and a rack of spent shells. The ring, the
## rack and the empty mount mirror each other, so reloading will work the same way
## on both sides. Only the rack and a fitted call box collide, and the shells are part of it, not items.

## The port room. The starboard one mirrors it.
const ROOM := AABB(Vector3(-6.85, 0, -6.85), Vector3(5.2, 3, 4.7))
const DOOR := Vector2(-5.5, -3.5)
const RING := Vector2(-4.5, 1.5)  # Its middle on the outer wall: z and height.
const SHELLS := 4
const SHELL_RADIUS := 0.13
const SHELL_TALL := 0.62
const RACK := Vector3(5.27, 0, -2.6)
const RACK_WIDTH := 1.85

## -1 for port and 1 for starboard.
@export_enum("Port:-1", "Starboard:1") var side := -1
## The ship its panels came from, and its bays (see ShipKit.bays()).
@export var donor := "olive"
@export var fore_bays := "dbpd"
@export var aft_bays := "dpxd"
@export var dead_aft_strips: Array[int] = []

## The bolted cap with its sign. A gun takes its place: call fit().
var cap: ShipKit.Mount


func _ready() -> void:
	var kit := ShipKit.new()
	var room := ROOM
	if side > 0:
		room.position.x = -ROOM.end.x
	_walls(kit, room)
	kit.ceiling(room, donor)
	kit.tiles(room)
	_ring(kit, ShipKit.wall(room, "starboard" if side > 0 else "port"))
	_rack(kit)
	var box := ShipKit.at(side * 3.4, 1.6, -6.79)
	kit.upgrade("call_box", kit.mount("Call box", Vector2(0.9, 0.7), box), _call_box(box))
	add_child(kit.build("Dressing"))


## A small box with a speaker. The design page has none.
func _call_box(place: Transform3D) -> Node3D:
	var kit := ShipKit.new()
	var size := Vector3(0.36, 0.46, 0.12)
	var middle := place * ShipKit.at(0, 0, 0.04)
	var speaker := place * ShipKit.at(0, 0.06, 0.1)
	kit.block("bone", size, middle, 0.03)
	kit.cylinder("dark", 0.13, 0.012, speaker * ShipKit.at(0, 0, 0, Vector3(PI / 2.0, 0, 0)), -1.0, ShipKit.MATTE)
	kit.torus("steel", 0.13, 0.012, speaker * ShipKit.at(0, 0, 0.004, Vector3(PI / 2.0, 0, 0)))
	for i in 5:
		var y := (i - 2) * 0.042
		kit.block("steel", Vector3(2.0 * sqrt(0.12 * 0.12 - y * y), 0.012, 0.012), speaker * ShipKit.at(0, y, 0.008), 0.004)
	kit.panel("dark", Vector2(0.2, 0.05), place * ShipKit.at(0, -0.15, 0.1), 0.008, 0.01)
	kit.solid(size, middle)
	return kit.build()


func _walls(kit: ShipKit, room: AABB) -> void:
	var fore := ShipKit.wall(room, "fore")
	var aft := ShipKit.wall(room, "aft")
	var outer := ShipKit.wall(room, "starboard" if side > 0 else "port")
	var inner := ShipKit.wall(room, "port" if side > 0 else "starboard")
	kit.bays(fore, fore_bays, donor)
	kit.bays(aft, aft_bays, donor)
	kit.bays(outer, "d..d", donor)
	kit.bays(inner, "d..d", donor, [inner.span(DOOR.x, DOOR.y)])
	for wall: ShipKit.Wall in [fore, aft, outer, inner]:
		kit.cornice(wall)
	kit.strips(fore)
	kit.strips(aft, dead_aft_strips)


func _ring(kit: ShipKit, on: ShipKit.Wall) -> void:
	var middle := on.at(on.span(RING.x, RING.x).x, RING.y)
	kit.octagon("frame", 1.25, 0.18, middle, 0.99, 0.05)
	kit.octagon("steel", 1.0, 0.13, middle, 0.86, 0.02)
	# What shows through the ring without its cap, in front of the wall's ribs.
	kit.octagon("dark", 1.0, 0.08, middle)

	var bolted := ShipKit.new()
	bolted.octagon(donor, 0.95, 0.03, ShipKit.at(0, 0, 0.08))
	for i in 8:
		var at := Vector2.from_angle(i * TAU / 8.0) * 0.72
		bolted.cylinder("steel", 0.04, 0.03, ShipKit.at(at.x, at.y, 0.12, Vector3(PI / 2.0, 0, 0)))
	bolted.sign_plate("No gun yet", ShipKit.at(0, 0, 0.11, Vector3(0, 0, 0.05)), Vector2(1.1, 0.26))
	cap = ShipKit.Mount.new()
	cap.name = "GunCap"
	cap.transform = middle
	cap.add_child(bolted.build("Plate"))
	kit.add_node(cap)


func _rack(kit: ShipKit) -> void:
	var rack := ShipKit.at(side * RACK.x, RACK.y, RACK.z)
	kit.block("frame", Vector3(RACK_WIDTH, 0.16, 0.5), rack * ShipKit.at(0, 0.08, 0), 0.03)
	kit.block("frame", Vector3(RACK_WIDTH, 0.08, 0.06), rack * ShipKit.at(0, 0.55, 0.22), 0.015)
	for end: float in [-1.0, 1.0]:
		kit.block("frame", Vector3(0.06, 0.5, 0.06), rack * ShipKit.at(end * (RACK_WIDTH / 2.0 - 0.03), 0.34, 0.22), 0.015)
		kit.block("dark", Vector3(0.02, 0.06, 0.36), rack * ShipKit.at(end * (RACK_WIDTH / 2.0 - 0.03), 0.55, 0.04), 0.005)
	# A strap holds them in, so they don't look like something to take.
	kit.block("dark", Vector3(RACK_WIDTH - 0.04, 0.06, 0.02), rack * ShipKit.at(0, 0.55, -SHELL_RADIUS - 0.01), 0.005)
	for i in SHELLS:
		# The odd one out is nearest the door.
		var tint := "steel" if i == SHELLS - 1 else "brass"
		# Its round bottom end is inside the rack.
		var straight := SHELL_TALL - SHELL_RADIUS
		kit.capsule(tint, SHELL_RADIUS, straight, rack * ShipKit.at(side * (0.63 - i * 0.42), 0.16 + straight / 2.0, 0))
	# Back to the wall, so nothing drifts in behind it.
	var depth := -RACK.z + 0.25 + ROOM.end.z
	kit.solid(Vector3(RACK_WIDTH, 0.16 + SHELL_TALL, depth), ShipKit.at(side * RACK.x, (0.16 + SHELL_TALL) / 2.0, ROOM.end.z - depth / 2.0))
