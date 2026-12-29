extends Node3D
## What the cargo room is dressed with: a shipping container with one end cut off
## and a ladder welded in. It also builds the ladder's rungs, up through the
## hatch, and what's on the hatch lid. Only the crates and a fitted winch, down to
## its hook, collide. The rails you hold are under Rails in jerry_rig.tscn, and the
## hatch itself is under Hatch.

const ROOM := AABB(Vector3(1.65, 0, -1.85), Vector3(5.2, 3, 5.7))
const DECK_Y := 3.5
const HATCH := Vector2(2.85, 2)
## Half the hatch opening, with a margin. The ceiling and the port wall's cornice
## stay out of it.
const HATCH_CLEAR := 1.25
const LADDER := Vector2(1.79, 2)
const RUNGS := 9
const RUNG_SPACING := 0.5
## The opening is an octagon this far across, half of it, with sides this long.
const HATCH_HALF := 1.2
const HATCH_SIDE := 1.4
## The side of the lid that faces the hatch.
const LID_X := 4.25


func _ready() -> void:
	var kit := ShipKit.new()
	_walls(kit)
	_ceiling(kit)
	kit.tiles(ROOM)
	for i in 5:
		kit.block("steel", Vector3(0.04, 0.03, 2.6), ShipKit.at(4.2 + i * 0.45, 0.02, 1.1), 0.01)
	kit.crate("teal", Vector3(1.6, 1.2, 1.4), ShipKit.at(6, 0.6, -1.1), true)
	kit.crate("bone", Vector3(1.2, 0.8, 1), ShipKit.at(6, 1.6, -1.1, Vector3(0, 0.14, 0)))
	kit.crate("olive", Vector3(1.2, 1, 1.2), ShipKit.at(6.2, 0.5, 3.2, Vector3(0, -0.08, 0)))
	_ladder(kit)
	_hatch(kit)
	add_child(kit.build("Dressing"))


func _walls(kit: ShipKit) -> void:
	var fore := ShipKit.wall(ROOM, "fore")
	var aft := ShipKit.wall(ROOM, "aft")
	var port := ShipKit.wall(ROOM, "port")
	var starboard := ShipKit.wall(ROOM, "starboard")
	kit.bays(fore, "dDDd", "navy")
	kit.bays(aft, "Dbxd", "navy")
	kit.bays(starboard, "dDpD", "navy")
	kit.bays(port, "....", "navy", [port.span(-1.5, 0.3)])
	kit.cornice(fore)
	kit.cornice(starboard)
	kit.strips(starboard)
	# The port cornice only runs from the fore wall to the ladder, so the aft one
	# goes straight into the port wall.
	kit.cornice(aft, true, false)
	port.frame = port.at(port.span(HATCH.y - HATCH_CLEAR, ROOM.end.z).y, 0)
	port.length = HATCH.y - HATCH_CLEAR - ROOM.position.z
	kit.cornice(port, false)


func _ceiling(kit: ShipKit) -> void:
	var opening := Rect2(HATCH, Vector2.ZERO).grow(HATCH_CLEAR)
	kit.ceiling(ROOM, "navy", func(cell: Rect2) -> bool: return cell.intersects(opening))
	# A shorter panel in what's left between the hatch and the fore wall.
	kit.panel("panel", Vector2(1.89, 1.86), ShipKit.at(3.225, ROOM.end.y, -0.29, Vector3(PI / 2.0, 0, 0)), 0.04, 0.1)
	kit.upgrade("winch", kit.mount("Cargo winch", Vector2(1, 1),
		ShipKit.at(4.95, 2.97, 0.6, Vector3(PI / 2.0, 0, 0))), _winch())


## A drum under the ceiling, with a cable and a hook, all solid. The hook hangs low
## enough that a walking player meets its side, not its underside, and slides off.
func _winch() -> Node3D:
	const HOOK := 0.09
	var kit := ShipKit.new()
	var housing := Vector3(0.6, 0.3, 0.5)
	kit.block("dark", housing, ShipKit.at(4.95, 2.78, 0.6))
	kit.cylinder("brass", 0.14, 0.46, ShipKit.at(4.95, 2.58, 0.6, Vector3(0, 0, PI / 2.0)))
	kit.cylinder("steel", 0.012, 1.1, ShipKit.at(4.95, 2.0, 0.6))
	var bend := PackedVector3Array()
	for i in 9:
		# Three quarters of a turn, over the top and open at the front.
		var at := Vector2.from_angle(i / 8.0 * PI * 1.5) * HOOK
		bend.append(Vector3(at.x, at.y, 0))
	kit.tube("grip", 0.025, bend, ShipKit.at(4.95, 1.37, 0.6))
	kit.solid(housing, ShipKit.at(4.95, 2.78, 0.6))
	kit.solid(Vector3(0.46, 0.2, 0.28), ShipKit.at(4.95, 2.54, 0.6))
	# The cable, a little fatter than it looks, and the hook with its hole filled in.
	kit.round_solid(0.03, 1.1, ShipKit.at(4.95, 2.0, 0.6))
	kit.solid(Vector3(0.23, 0.23, 0.06), ShipKit.at(4.95, 1.37, 0.6))
	return kit.build()


func _ladder(kit: ShipKit) -> void:
	# The plate stops at the crew deck, or it would bar the way off the ladder.
	kit.block("dark", Vector3(0.1, DECK_Y - 0.05, 0.86), ShipKit.at(1.68, (DECK_Y + 0.05) / 2.0, LADDER.y), 0.02)
	for i in RUNGS:
		kit.cylinder("steel", 0.028, 0.6, ShipKit.at(LADDER.x, 0.35 + i * RUNG_SPACING, LADDER.y, Vector3(PI / 2.0, 0, 0)))


func _hatch(kit: ShipKit) -> void:
	# The opening's straight sides are the edges of the floor round it, so they
	# need lining. Its corners are part of Hatch and already orange.
	for i in 4:
		var turn := Basis.from_euler(Vector3(0, i * PI / 2.0, 0))
		var middle := Vector3(HATCH.x, (ROOM.end.y + DECK_Y) / 2.0, HATCH.y)
		kit.panel("door", Vector2(HATCH_SIDE, DECK_Y - ROOM.end.y), Transform3D(turn, middle - turn.z * HATCH_HALF), 0.004, 0.002)

	# What's on the lid.
	kit.sign_plate("Mind your head", ShipKit.at(LID_X, DECK_Y + 1.4, HATCH.y, Vector3(0, -PI / 2.0, 0)))
	var wheel := ShipKit.at(LID_X - 0.06, DECK_Y + 0.95, HATCH.y, Vector3(0, 0, PI / 2.0))
	kit.torus("steel", 0.16, 0.03, wheel)
	kit.cylinder("steel", 0.035, 0.08, wheel * ShipKit.at(0, -0.02, 0))
	for turn: float in [0.0, PI / 2.0]:
		kit.cylinder("steel", 0.014, 0.32, wheel * ShipKit.at(0, 0, 0, Vector3(PI / 2.0, turn, 0)))
