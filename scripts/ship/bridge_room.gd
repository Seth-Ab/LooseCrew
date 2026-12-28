extends Node3D
## What the bridge is dressed with: the nose of a tour ship, with teal panels.
## The view through the window is its own node (WindowView), the console is
## scenes/ship/bridge_console.tscn, and bridge_ladder.gd builds the platform and
## ladder. The seats, the tank shelf and a fitted switchboard collide.

const ROOM := AABB(Vector3(-4.85, 0, -13.85), Vector3(9.7, 3, 6.7))
## The ceiling rises over the ladder: this far to each side, aft of LOFT_FORE,
## sloping up to LOFT_TOP at LOFT_BEND.
const LOFT_X := 3.2
const LOFT_FORE := -11.45
const LOFT_BEND := -8.6
const LOFT_TOP := 6.5


func _ready() -> void:
	var kit := ShipKit.new()
	_walls(kit)
	_loft(kit)
	kit.block("frame", Vector3(6.3, 1.34, 0.06), ShipKit.at(0, 1.9, -13.82))
	_seat(kit, "brass", ShipKit.at(-1.15, 0, -11.45, Vector3(0, 0.12, 0)), true)
	_seat(kit, "plum", ShipKit.at(1.2, 0, -11.5, Vector3(0, -0.15, 0)))
	kit.shelf(Vector2(1.2, 0.62), ShipKit.at(-4.52, 0, -8.2, Vector3(0, PI / 2.0, 0)))
	# A cable that came loose from the port wall.
	kit.tube("dark", 0.03, [Vector3(-4.8, 2.45, -13), Vector3(-4.7, 2.2, -11.5), Vector3(-4.72, 2.4, -10),
		Vector3(-4.72, 2.1, -8.9)])
	kit.mount("Contract terminal", Vector2(1.5, 1.1), ShipKit.at(4.79, 1.55, -10.4, Vector3(0, -PI / 2.0, 0)))
	kit.upgrade("switchboard", kit.mount("Call box switchboard", Vector2(1.2, 0.9),
		ShipKit.at(3.1, 1.6, -7.2, Vector3(0, PI, 0))), _switchboard())
	kit.sign_plate("Aft to engine room", ShipKit.at(0, 2.74, -7.3, Vector3(0, PI, 0)), Vector2(1.5, 0.24))
	add_child(kit.build("Dressing"))


func _walls(kit: ShipKit) -> void:
	var fore := ShipKit.wall(ROOM, "fore")
	var port := ShipKit.wall(ROOM, "port")
	var starboard := ShipKit.wall(ROOM, "starboard")
	var aft := ShipKit.wall(ROOM, "aft")
	# The window interrupts the ribs like a doorway does.
	kit.bays(fore, "d.....d", "teal", [fore.span(-3.15, 3.15)])
	kit.bays(port, "dDpbd", "teal")
	# The open bay is beside the contract terminal's mount, not behind it.
	kit.bays(starboard, "dxpDd", "teal")
	kit.bays(aft, "dp....bd", "teal", [aft.span(-1.0, 1.0)])
	for side: ShipKit.Wall in [fore, port, starboard]:
		kit.cornice(side)
	kit.strips(port)
	kit.strips(starboard, [1])
	# Aft, the cornice makes way for the raised ceiling.
	for from: float in [0.0, aft.length / 2.0 + LOFT_X]:
		var end := ShipKit.Wall.new()
		end.frame = aft.at(from, 0)
		end.length = aft.length / 2.0 - LOFT_X
		end.height = aft.height
		kit.cornice(end, from == 0.0, from > 0.0)
		kit.strips(end)

	kit.tiles(ROOM)
	kit.ceiling(ROOM, "teal", func(cell: Rect2) -> bool: return cell.get_center().y > LOFT_FORE)
	for x: float in [-3.8, 3.8]:
		for z: float in [-10.5, -8.63]:
			kit.panel("panel", Vector2(1.1, 1.71), ShipKit.at(x, ROOM.end.y, z, Vector3(PI / 2.0, 0, 0)), 0.04, 0.1)


## The raised part over the ladder.
func _loft(kit: ShipKit) -> void:
	for side: float in [-1.0, 1.0]:
		kit.panel("teal" if side < 0.0 else "panel", Vector2(1.02, 2.3), ShipKit.at(side * 1.5, 4.95, -7.15, Vector3(0, PI, 0)))
		kit.panel("panel", Vector2(1.02, 2.3), ShipKit.at(side * 2.6, 4.95, -7.15, Vector3(0, PI, 0)))
		kit.panel("panel", Vector2(1.25, 2.9), ShipKit.at(side * LOFT_X, 4.85, -7.95, Vector3(0, -side * PI / 2.0, 0)))
		kit.block("frame", Vector3(0.09, 3.45, 0.1), ShipKit.at(side * (LOFT_X - 0.04), 4.78, -8.68), 0.02)
		kit.strip(ShipKit.at(side * 1.7, LOFT_TOP - 0.02, -7.9, Vector3(PI / 2.0, 0, 0)))
	var up := Vector3(0, LOFT_TOP - ROOM.end.y, LOFT_BEND - LOFT_FORE).normalized()
	var slope := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
	for x: float in [-2.35, -0.79, 0.79, 2.35]:
		kit.panel("panel", Vector2(1.44, 3.9), Transform3D(slope, Vector3(x, 4.75, (LOFT_FORE + LOFT_BEND) / 2.0)), 0.035, 0.1)
	kit.block("frame", Vector3(LOFT_X * 2.0 + 0.1, 0.16, 0.1), ShipKit.at(0, 3.02, LOFT_FORE + 0.02), 0.03)


## Where the bridge will call the ship's call boxes from: two rows of plugs.
func _switchboard() -> Node3D:
	var kit := ShipKit.new()
	var size := Vector3(1.2, 0.9, 0.22)
	var place := ShipKit.at(3.1, 1.6, -7.3)
	kit.block("bone", size, place)
	for i in 8:
		kit.cylinder("cart" if i == 2 else "dark", 0.045, 0.06,
			ShipKit.at(2.68 + (i % 4) * 0.28, 1.78 - floorf(i / 4.0) * 0.3, -7.43, Vector3(PI / 2.0, 0, 0)))
	kit.solid(size, place)
	return kit.build()


## A pilot seat standing on `place`, facing its -Z.
func _seat(kit: ShipKit, tint: String, place: Transform3D, taped := false) -> void:
	var lean := Vector3(0.12, 0, 0)
	kit.cylinder("dark", 0.28, 0.07, place * ShipKit.at(0, 0.04, 0))
	kit.cylinder("steel", 0.06, 0.42, place * ShipKit.at(0, 0.25, 0))
	kit.block(tint, Vector3(0.62, 0.17, 0.6), place * ShipKit.at(0, 0.5, 0), 0.07)
	kit.block(tint, Vector3(0.6, 0.82, 0.16), place * ShipKit.at(0, 0.95, 0.27, lean), 0.07)
	kit.block(tint, Vector3(0.36, 0.22, 0.13), place * ShipKit.at(0, 1.44, 0.33, lean), 0.06)
	for side: float in [-1.0, 1.0]:
		kit.block("dark", Vector3(0.09, 0.08, 0.44), place * ShipKit.at(side * 0.35, 0.72, 0.03), 0.03)
	if taped:
		kit.block("tape", Vector3(0.64, 0.07, 0.19), place * ShipKit.at(0, 1.05, 0.28, Vector3(0.12, 0, 0.25)), 0.01)
		kit.block("tape", Vector3(0.64, 0.07, 0.19), place * ShipKit.at(0, 0.95, 0.27, Vector3(0.12, 0, -0.3)), 0.01)
	kit.solid(Vector3(0.62, 0.59, 0.6), place * ShipKit.at(0, 0.295, 0))
	kit.solid(Vector3(0.6, 1.0, 0.16), place * ShipKit.at(0, 1.05, 0.28, lean))
