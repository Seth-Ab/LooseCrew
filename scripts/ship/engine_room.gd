extends Node3D
## What the engine room is dressed with: slate panels two decks high, the tank
## shelf and two empty mounts. The observation deck, the oxygen recycler, the
## gravity switch and the rails are their own scenes and scripts. Only the shelf
## collides.

const ROOM := AABB(Vector3(-6.85, 0, 4.15), Vector3(13.7, 6.5, 7.7))
## The two rows of bays meet at a band round the room.
const LOWER_HEIGHT := 3.1
const BAND_Y := 3.2
const UPPER_BASE := 3.3

## Room for the parts that aren't built yet, from the floor tiles up and short of
## the walls' own dressing. tools/rooms_test.gd checks that they're empty, and
## tools/movement_test.gd stands something solid in each. Take one out when its
## part goes in.
const KEPT_CLEAR := {
	# Four thrusters on the stern wall (#38), straight behind the nozzles outside.
	"thruster bay 1": AABB(Vector3(-4.75, 0.55, 9.6), Vector3(2.3, 2.3, 2.1)),
	"thruster bay 2": AABB(Vector3(2.45, 0.55, 9.6), Vector3(2.3, 2.3, 2.1)),
	"thruster bay 3": AABB(Vector3(-4.75, 4.15, 9.6), Vector3(2.3, 1.85, 2.1)),
	"thruster bay 4": AABB(Vector3(2.45, 4.15, 9.6), Vector3(2.3, 1.85, 2.1)),
	# The gas tank and a place for a spare on each side (#38).
	"gas tank": AABB(Vector3(-0.86, 0.05, 7.34), Vector3(1.72, 3.15, 1.72)),
	"spare tank, port": AABB(Vector3(-2.61, 0.05, 7.34), Vector3(1.72, 3.15, 1.72)),
	"spare tank, starboard": AABB(Vector3(0.89, 0.05, 7.34), Vector3(1.72, 3.15, 1.72)),
	# Under the observation deck, beside the tank shelf (#39).
	"gravity stabilizer": AABB(Vector3(3.5, 0.05, 4.8), Vector3(2.2, 3.1, 1.9)),
}


func _ready() -> void:
	var kit := ShipKit.new()
	_walls(kit)
	kit.tiles(ROOM)
	kit.ceiling(ROOM, "tug")
	kit.shelf(Vector2(1, 0.62), ShipKit.at(3, 0, 4.48))
	# From the stern wall, clear of the thruster bay, into the recycler's aft pipe.
	kit.tube("brass", 0.075, [Vector3(-4.86, 2.6, 11.83), Vector3(-5.6, 2.9, 11.3), Vector3(-6.35, 3.1, 10.2),
		Vector3(-6.5, 3.05, 9.1), Vector3(-6.6, 2.9, 8.55)])
	kit.mount("Emergency battery", Vector2(1.5, 1.3), ShipKit.at(-6.79, 1.5, 5.75, Vector3(0, PI / 2.0, 0)))
	kit.mount("Fuel pump", Vector2(1.1, 1.0), ShipKit.at(6.79, 1.6, 6.2, Vector3(0, -PI / 2.0, 0)))
	add_child(kit.build("Dressing"))


func _walls(kit: ShipKit) -> void:
	var fore := ShipKit.wall(ROOM, "fore")
	var aft := ShipKit.wall(ROOM, "aft")
	var port := ShipKit.wall(ROOM, "port")
	var starboard := ShipKit.wall(ROOM, "starboard")
	_wall(kit, fore, "dDx..pDd", "pDppppxp", [fore.span(-1.0, 1.0)], [fore.span(-0.85, 0.85)])
	_wall(kit, aft, "dDbpxDpd", "pxDppbDp")
	_wall(kit, port, "DpxpD", "pDpbp")
	_wall(kit, starboard, "DpbxD", "xpDpp")
	kit.strips(port, [2])
	kit.strips(starboard)
	kit.strips(aft)


func _wall(kit: ShipKit, on: ShipKit.Wall, lower: String, upper: String, lower_doors: Array[Vector2] = [],
		upper_doors: Array[Vector2] = []) -> void:
	kit.bays(on, lower, "tug", lower_doors, 0.0, LOWER_HEIGHT, false)
	kit.panel("frame", Vector2(on.length, 0.2), on.at(on.length / 2.0, BAND_Y), 0.12, 0.03)
	kit.bays(on, upper, "tug", upper_doors, UPPER_BASE, on.height - UPPER_BASE)
	kit.cornice(on)
