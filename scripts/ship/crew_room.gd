extends Node3D
## A crew room on day one: a bunk, a locker and an empty wall. The bare rooms are
## the point, because crew members fill them as they finish jobs. All three are
## crew_room.tscn, and the starboard one is mirrored, so nobody gets a worse room.

## Its origin is on the floor, in the middle of the fore wall. Positions here are
## measured from there, with X toward the hull (see _place).
const WIDTH := 5.2
const HEIGHT := 3.0
const BUNK := Vector2(1.45, 0.65)  # Out toward the hull, then aft.
const BUNK_SIZE := Vector2(2.05, 0.95)
const BUNK_TOP := 0.5
const LOCKER := Vector2(-1.1, 0.33)
const LOCKER_SIZE := Vector3(0.7, 1.5, 0.5)

## -1 for port and 1 for starboard.
@export_enum("Port:-1", "Starboard:1") var side := -1
## How far it is from the fore wall to the aft one.
@export var length := 4.7
## The doorway's edges, aft of the fore wall.
@export var door := Vector2(1.65, 3.05)
## Its panels' color, and its bays (see ShipKit.bays()).
@export var donor := "plum"
@export var fore_bays := "dppd"
@export var aft_bays := "dpxd"
@export var dead_fore_strips: Array[int] = []

## Marks where the first cosmetic goes. Call its fit() when there is one.
var wall_space: ShipKit.Mount


func _ready() -> void:
	var kit := ShipKit.new()
	var room := AABB(Vector3(-WIDTH / 2.0, 0, 0), Vector3(WIDTH, HEIGHT, length))
	_walls(kit, room)
	kit.ceiling(room, donor)
	kit.tiles(room)
	_bunk(kit)
	_locker(kit)
	# In front of the wall's ribs.
	wall_space = kit.mount("Your stuff here", Vector2(1.2, 0.8), _place(BUNK.x, 1.6, 0.065))
	add_child(kit.build("Dressing"))


## `x` is toward the hull, on either side of the ship.
func _place(x: float, y: float, z: float, turn := 0.0) -> Transform3D:
	return ShipKit.at(side * x, y, z, Vector3(0, -side * turn, 0))


func _walls(kit: ShipKit, room: AABB) -> void:
	var fore := ShipKit.wall(room, "fore")
	var aft := ShipKit.wall(room, "aft")
	var outer := ShipKit.wall(room, "starboard" if side > 0 else "port")
	var inner := ShipKit.wall(room, "port" if side > 0 else "starboard")
	kit.bays(fore, fore_bays, donor)
	kit.bays(aft, aft_bays, donor)
	kit.bays(outer, "dppd", donor)
	kit.bays(inner, "d..d", donor, [inner.span(door.x, door.y)])
	for wall: ShipKit.Wall in [fore, aft, outer, inner]:
		kit.cornice(wall)
	kit.strips(fore, dead_fore_strips)
	kit.strips(aft)


func _bunk(kit: ShipKit) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.block("frame", Vector3(0.07, 0.42, 0.07), _place(BUNK.x + x * 0.98, 0.21, BUNK.y + z * 0.42), 0.015)
	kit.block("frame", Vector3(BUNK_SIZE.x, 0.09, BUNK_SIZE.y), _place(BUNK.x, 0.43, BUNK.y), 0.03)
	for i in 6:
		kit.block("steel", Vector3(0.07, 0.03, 0.86), _place(BUNK.x - 0.8 + i * 0.32, BUNK_TOP - 0.01, BUNK.y), 0.01)
	# One blanket, folded, instead of a mattress.
	for layer in 2:
		kit.block("bone", Vector3(0.95 - layer * 0.03, 0.07, 0.8 - layer * 0.03),
			_place(BUNK.x + 0.3, BUNK_TOP + 0.035 + layer * 0.06, BUNK.y, 0.08), 0.03)
	kit.solid(Vector3(0.95, 0.13, 0.8), _place(BUNK.x + 0.3, BUNK_TOP + 0.065, BUNK.y, 0.08))
	# Up to both walls, so nothing gets stuck behind it.
	_solid_to_wall(kit, BUNK.x - BUNK_SIZE.x / 2.0, WIDTH / 2.0, BUNK_TOP, BUNK.y + BUNK_SIZE.y / 2.0)


func _locker(kit: ShipKit) -> void:
	var front := LOCKER.y + LOCKER_SIZE.z / 2.0
	kit.block("panel", LOCKER_SIZE, _place(LOCKER.x, LOCKER_SIZE.y / 2.0 + 0.01, LOCKER.y))
	for y: float in [0.42, 1.12]:
		kit.panel(donor if y < 1.0 else "frame", Vector2(0.62, 0.62), _place(LOCKER.x, y, front), 0.03, 0.04)
		kit.block("dark", Vector3(0.03, 0.14, 0.03), _place(LOCKER.x + 0.23, y, front + 0.035), 0.01)
	_solid_to_wall(kit, LOCKER.x - LOCKER_SIZE.x / 2.0, LOCKER.x + LOCKER_SIZE.x / 2.0, LOCKER_SIZE.y, front)


func _solid_to_wall(kit: ShipKit, from: float, to: float, height: float, depth: float) -> void:
	kit.solid(Vector3(to - from, height, depth), _place((from + to) / 2.0, height / 2.0, depth / 2.0))
