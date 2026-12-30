class_name UtilityRoom
extends Node3D
## What the utility room is dressed with: a freighter's galley, now full of
## spares. In a crisis everyone runs here, so the shelf is the clearest thing in
## it. A spent recycler cartridge gets rinsed under the galley's tap. The shelf, the crates and the counter collide. What rests on the shelf
## spawns from ItemSpawns in jerry_rig.tscn. The Jerry-Rig v2's workshop has the same shelf
## and counter (v2_workshop_parts.gd).

const ROOM := AABB(Vector3(-6.85, 0, -1.85), Vector3(5.2, 3, 5.7))
const SHELF := Vector2(-6.48, 1)
const SHELF_SIZE := Vector2(4, 0.68)
## Left clear on the shelf for the spare gravity coil, which comes later.
const COIL := Vector3(-6.5, 1.03, 0.9)
const TO_ROOM := Vector3(0, PI / 2.0, 0)


func _ready() -> void:
	var kit := ShipKit.new()
	_walls(kit)
	kit.ceiling(ROOM, "bone")
	kit.tiles(ROOM)
	spares(kit, ShipKit.at(SHELF.x, 0, SHELF.y, TO_ROOM), SHELF_SIZE, SHELF.x - ROOM.position.x)
	# Their labels face the room. Any more of a turn and their corners meet.
	kit.crate("bone", Vector3.ONE, ShipKit.at(-3.5, 0.5, 3.1, Vector3(0, PI + 0.07, 0)), true)
	kit.crate("teal", Vector3.ONE * 0.8, ShipKit.at(-2.5, 0.4, 3.2, Vector3(0, PI - 0.12, 0)))
	counter(kit, ShipKit.at(-4.2, 0, -1.5))
	add_child(kit.build("Dressing"))


func _walls(kit: ShipKit) -> void:
	var fore := ShipKit.wall(ROOM, "fore")
	var aft := ShipKit.wall(ROOM, "aft")
	var port := ShipKit.wall(ROOM, "port")
	var starboard := ShipKit.wall(ROOM, "starboard")
	kit.bays(fore, "DDbD", "bone")
	kit.bays(aft, "dxpd", "bone")
	kit.bays(port, "pppp", "bone")
	kit.bays(starboard, "d..d", "bone", [starboard.span(0.5, 2.5)])
	for side: ShipKit.Wall in [fore, aft, port, starboard]:
		kit.cornice(side)
	kit.strips(port)
	kit.strips(starboard)


## The shelf, facing its +Z, with its sign on the wall that's `to_wall` behind its middle.
static func spares(kit: ShipKit, place: Transform3D, size: Vector2, to_wall: float) -> void:
	kit.shelf(size, place)
	# A plain pale background, in front of the wall's ribs.
	var back := place * ShipKit.at(0, 1.95, -to_wall)
	kit.panel("bone", Vector2(size.x - 0.1, 1.1), back, 0.095)
	kit.add_node(ShipKit.lettering("Spares", back * ShipKit.at(0, 0.2, 0.1), Vector2(1.5, 0.36)))
	var clips := roundi(size.x)
	for i in clips:
		kit.block("steel", Vector3(0.3, 0.02, 0.05), back * ShipKit.at(((clips - 1) / 2.0 - i) * 0.967, -0.4, 0.115), 0.005)


## All that's left of the kitchen, away from the shelf: the counter with the tap. It faces
## its +Z, and the cradle, the pump and the hose stand on it from x 0.5 on.
static func counter(kit: ShipKit, place: Transform3D) -> void:
	kit.block("panel", Vector3(1.9, 0.08, 0.6), place * ShipKit.at(0, 0.95, 0), 0.02)
	kit.block("bone", Vector3(1.8, 0.91, 0.5), place * ShipKit.at(0, 0.455, -0.02), 0.02)
	for side: float in [-1.0, 1.0]:
		kit.panel("panel", Vector2(0.8, 0.36), place * ShipKit.at(side * 0.43, 0.66, 0.23), 0.03)
	kit.solid(Vector3(1.9, 0.99, 0.6), place * ShipKit.at(0, 0.495, 0))

	var mug := place * ShipKit.at(-0.6, 0.99, 0, Vector3(0, 0.5, 0))
	kit.cylinder("teal", 0.06, 0.14, mug * ShipKit.at(0, 0.07, 0))
	kit.cylinder("dark", 0.05, 0.004, mug * ShipKit.at(0, 0.141, 0))
	kit.torus("teal", 0.04, 0.011, mug * ShipKit.at(0.065, 0.07, 0, Vector3(PI / 2.0, 0, 0)))

	var pot := place * ShipKit.at(0, 0.99, 0)
	kit.cylinder("brass", 0.15, 0.2, pot * ShipKit.at(0, 0.1, 0))
	kit.cylinder("brass", 0.16, 0.025, pot * ShipKit.at(0, 0.21, 0))
	kit.ball("dark", 0.025, pot * ShipKit.at(0, 0.24, 0))
	for side: float in [-1.0, 1.0]:
		kit.block("dark", Vector3(0.07, 0.025, 0.08), pot * ShipKit.at(side * 0.175, 0.15, 0), 0.01)

	kit.tube("steel", 0.022, PackedVector3Array([
		Vector3(0.5, 0.99, -0.23), Vector3(0.5, 1.46, -0.23), Vector3(0.5, 1.56, -0.12), Vector3(0.5, 1.45, 0.02)]), place)
	# The cradle under the tap and the pump beside it are in utility.tscn (RinseCradle, RinsePump, RinseHose).
	kit.sign_plate("Rinse spent cartridges", place * ShipKit.at(0.3, 2.08, -0.262), Vector2(1.1, 0.17))
