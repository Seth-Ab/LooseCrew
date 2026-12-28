extends Node3D
## What the engine room is dressed with: slate panels two decks high, the tank
## shelf, and the places for the emergency battery and the fuel pump. The engines (engine_view.gd), the gravity stabilizer
## (gravity_stabilizer_view.gd), the observation deck, the oxygen recycler, the
## gravity switch and the rails are their own scenes and scripts. Only the shelf and
## the fitted upgrades collide.

const ROOM := AABB(Vector3(-6.85, 0, 4.15), Vector3(13.7, 6.5, 7.7))
## The two rows of bays meet at a band round the room.
const LOWER_HEIGHT := 3.1
const BAND_Y := 3.2
const UPPER_BASE := 3.3


func _ready() -> void:
	var kit := ShipKit.new()
	_walls(kit)
	kit.tiles(ROOM)
	kit.ceiling(ROOM, "tug")
	# Port of the stabilizer's grease pump.
	kit.shelf(Vector2(1, 0.62), ShipKit.at(2.55, 0, 4.48))
	# From the stern wall, clear of the thruster bay, into the recycler's aft pipe.
	kit.tube("brass", 0.075, [Vector3(-4.86, 2.6, 11.83), Vector3(-5.6, 2.9, 11.3), Vector3(-6.35, 3.1, 10.2),
		Vector3(-6.5, 3.05, 9.1), Vector3(-6.6, 2.9, 8.55)])
	kit.upgrade("battery", kit.mount("Emergency battery", Vector2(1.5, 1.3),
		ShipKit.at(-6.79, 1.5, 5.75, Vector3(0, PI / 2.0, 0))), _battery())
	kit.upgrade("fuel_pump", kit.mount("Fuel pump", Vector2(1.1, 1.0),
		ShipKit.at(6.79, 1.6, 6.2, Vector3(0, -PI / 2.0, 0))), _fuel_pump())
	add_child(kit.build("Dressing"))


## A dark case with three brass cells.
func _battery() -> Node3D:
	var kit := ShipKit.new()
	var size := Vector3(0.5, 1.3, 1.5)
	var place := ShipKit.at(-6.58, 1.5, 5.75)
	kit.block("dark", size, place)
	for i in 3:
		var z := 5.29 + i * 0.46
		kit.block("brass", Vector3(0.12, 1.05, 0.4), ShipKit.at(-6.3, 1.5, z))
		kit.block("pale", Vector3(0.05, 0.1, 0.2), ShipKit.at(-6.22, 1.75, z), 0.02)
	kit.solid(size, place)
	kit.solid(Vector3(0.12, 1.05, 1.32), ShipKit.at(-6.3, 1.5, 5.75))
	return kit.build()


## An olive box with a steel drum half sunk into it. The starboard rail runs right
## under it, and people walk past, so it's higher and flatter than on the design page.
func _fuel_pump() -> Node3D:
	var kit := ShipKit.new()
	var middle := Vector2(1.85, 6.2)  # Height and z.
	kit.block("olive", Vector3(0.2, 0.85, 0.9), ShipKit.at(6.73, middle.x, middle.y))
	kit.cylinder("steel", 0.17, 0.5, ShipKit.at(6.67, middle.x, middle.y, Vector3(PI / 2.0, 0, 0)))
	kit.solid(Vector3(0.33, 0.85, 0.9), ShipKit.at(6.665, middle.x, middle.y))
	return kit.build()


func _walls(kit: ShipKit) -> void:
	var fore := ShipKit.wall(ROOM, "fore")
	var aft := ShipKit.wall(ROOM, "aft")
	var port := ShipKit.wall(ROOM, "port")
	var starboard := ShipKit.wall(ROOM, "starboard")
	_wall(kit, fore, "dDx..pDd", "pDpppxpp", [fore.span(-1.0, 1.0)], [fore.span(-0.85, 0.85)])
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
