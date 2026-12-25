extends Node3D
## Every piece of the ship kit in one place: a small dressed room on the left, a
## stretch of hall on the right, and the palette in front. Open
## scenes/ship/kit_preview.tscn and run it (F6), or:
##     godot --path . scenes/ship/kit_preview.tscn

const ROOM := AABB(Vector3(-3.5, 0, -2.5), Vector3(7, 3, 5))
const HALL_X := 6.0


func _ready() -> void:
	_build_room()
	_build_hall()


func _build_room() -> void:
	var kit := ShipKit.new()
	# The bare walls, which are part of the hull aboard the ship.
	kit.block("floor", Vector3(7.2, 0.1, 5), ShipKit.at(0, -0.05, 0), 0.01)
	kit.block("wall", Vector3(7.2, 0.1, 5), ShipKit.at(0, 3.05, 0), 0.01)
	kit.block("wall", Vector3(7.2, 3, 0.1), ShipKit.at(0, 1.5, -2.55), 0.01)
	for x: float in [-3.55, 3.55]:
		kit.block("wall", Vector3(0.1, 3, 5), ShipKit.at(x, 1.5, 0), 0.01)

	var fore := ShipKit.wall(ROOM, "fore")
	var port := ShipKit.wall(ROOM, "port")
	var starboard := ShipKit.wall(ROOM, "starboard")
	var doors: Array[Vector2] = [fore.span(-1.0, 1.0)]
	kit.bays(fore, "db.xp", "teal", doors)
	kit.bays(port, "Dp.", "teal")
	kit.bays(starboard, ".pd", "teal")
	for side: ShipKit.Wall in [fore, port, starboard]:
		# The aft side is open, so cornices end square there.
		kit.cornice(side, side != port, side != starboard)
	kit.strips(fore, [2])
	kit.strips(port)
	kit.strips(starboard)
	kit.tiles(ROOM)
	kit.ceiling(ROOM, "teal")
	kit.doorway(ShipKit.at(0, 0, -2.5), 2.0, 0.3)
	kit.sign_plate("Way through", fore.at(3.5, 1.6))
	kit.mount("Empty mount", Vector2(1.1, 0.9), port.at(4.1, 1.5))
	kit.mount("You can't see me", Vector2(1.1, 0.9), starboard.at(0.8, 1.5)).fit()
	kit.block("pale", Vector3(1.1, 0.9, 0.12), starboard.at(0.8, 1.5, 0.06))

	kit.shelf(Vector2(2.4, 0.65), ShipKit.at(-2.1, 0, -1.9))
	kit.crate("olive", Vector3(1, 1, 1), ShipKit.at(2.5, 0.5, -1.6, Vector3(0, -0.2, 0)), true)
	kit.crate("navy", Vector3(0.7, 0.6, 0.7), ShipKit.at(2.5, 1.3, -1.6, Vector3(0, 0.15, 0)))
	# The basic shapes, on the shelf.
	kit.block("plum", Vector3(0.3, 0.3, 0.3), ShipKit.at(-3.0, 1.05, -1.9))
	kit.cylinder("steel", 0.13, 0.36, ShipKit.at(-2.55, 1.08, -1.9))
	kit.capsule("air", 0.12, 0.2, ShipKit.at(-2.1, 1.12, -1.9))
	kit.torus("brass", 0.14, 0.04, ShipKit.at(-1.65, 1.08, -1.9, Vector3(PI / 2.0, 0, 0)))
	kit.tube("fuel", 0.035, [Vector3(-1.4, 0.95, -1.9), Vector3(-1.35, 1.15, -1.9), Vector3(-1.15, 1.25, -1.85),
		Vector3(-1.0, 1.1, -1.8)])
	kit.ball("plum", 0.1, ShipKit.at(-3.0, 0.62, -1.9))
	kit.lathe("steel", [Vector2(0.08, 0), Vector2(0.1, 0), Vector2(0.16, 0.2), Vector2(0.14, 0.2)], ShipKit.at(-2.55, 0.53, -1.9))
	kit.octagon("frame", 0.2, 0.08, ShipKit.at(-1.65, 0.7, -1.95), 0.15, 0.02)
	kit.octagon("olive", 0.15, 0.04, ShipKit.at(-1.65, 0.7, -1.95))
	kit.drum("tug", 0.12, 0.3, ShipKit.at(-1.2, 0.65, -1.9), 0.08)
	kit.cutout("bone", PackedVector2Array([Vector2(-0.12, -0.1), Vector2(0.12, -0.1), Vector2(0, 0.12)]), 0.04, ShipKit.at(-2.1, 0.65, -1.75))
	kit.big_letters("ink", "JR", CrewSuit.font(), Vector2(0.4, 0.3), ShipKit.at(-2.1, 0.3, -1.55))
	var x := -3.3
	for tint: String in ShipKit.COLORS:
		kit.block(tint, Vector3(0.2, 0.12, 0.2), ShipKit.at(x, 0.06, 2.2), 0.02)
		x += 6.6 / (ShipKit.COLORS.size() - 1)
	add_child(kit.build("Room"))


func _build_hall() -> void:
	var kit := ShipKit.new()
	kit.block("floor", Vector3(2.0, 0.1, 5), ShipKit.at(0, -0.05, 0), 0.01)
	for side: float in [-1.0, 1.0]:
		kit.block("wall", Vector3(0.1, 2.1, 5), ShipKit.at(side * 1.4, 1.5, 0), 0.01)
		for y: float in [0.225, 2.775]:
			kit.block("wall", Vector3(0.64, 0.1, 5), ShipKit.at(side * 1.16, y, 0,
				Vector3(0, 0, side * PI / 4.0 * (1.0 if y < 1.0 else -1.0))), 0.01)
	kit.block("wall", Vector3(2.0, 0.1, 5), ShipKit.at(0, 3.05, 0), 0.01)
	var ribs: Array[float] = [-2.4, -1.2, 0.0, 1.2, 2.4]
	for z in ribs:
		kit.hall_rib(z)
	kit.hall_bays(-1, ribs, "pdbp", "teal")
	kit.hall_bays(1, ribs, "xp.p", "teal")
	kit.tiles(AABB(Vector3(-0.9, 0, -2.5), Vector3(1.8, 3, 5)))
	var hall := kit.build("Hall")
	hall.position.x = HALL_X
	add_child(hall)
