extends Node3D
## The way between the bridge and the crew deck: a small platform high on the
## bridge's aft wall, level with the opening at the fore end of the crew hall,
## with a ladder off its port end. The rails you hold (the ladder's uprights and
## the guard rails) are under Rails in jerry_rig.tscn, and the raised ceiling and
## the opening are under Hull. Only the platform itself collides.

const DECK_Y := 3.5
const PORT := -1.5
const STARBOARD := 1.3
const Z := -7.7
const DEPTH := 1.1
const THICKNESS := 0.18
const LADDER_X := -1.6
const RUNGS := 9
const RUNG_SPACING := 0.39


func _ready() -> void:
	var kit := ShipKit.new()
	_platform(kit)
	_ladder(kit)
	kit.doorway(ShipKit.at(0, DECK_Y, -7), 1.5, 0.44)
	# The hall's floor carries on through the wall.
	kit.panel("floor", Vector2(1.5, 0.31), ShipKit.at(0, DECK_Y, -6.995, Vector3(-PI / 2.0, 0, 0)), 0.004, 0.002)
	# On the walls above the opening, one each side.
	kit.sign_plate("Down to bridge", ShipKit.at(0, DECK_Y + 2.74, -6.85), Vector2(1.4, 0.24))
	kit.sign_plate("Crew deck", ShipKit.at(0, DECK_Y + 2.72, -7.15, Vector3(0, PI, 0)), Vector2(1.1, 0.24))
	add_child(kit.build("Dressing"))


func _platform(kit: ShipKit) -> void:
	var width := STARBOARD - PORT
	var x := (PORT + STARBOARD) / 2.0
	kit.solid(Vector3(width, THICKNESS, DEPTH), ShipKit.at(x, DECK_Y - THICKNESS / 2.0, Z))
	# The tiles bring the top up to the deck.
	kit.block("floor", Vector3(width, THICKNESS, DEPTH), ShipKit.at(x, DECK_Y - THICKNESS / 2.0 - 0.012, Z), 0.03)
	for side: float in [-1.0, 1.0]:
		kit.panel("tile", Vector2(width / 2.0 - 0.05, 1.04),
			ShipKit.at(x + side * width / 4.0, DECK_Y - 0.012, Z, Vector3(-PI / 2.0, 0, 0)), 0.012, 0.05)

	# Beams round the open sides. The port one is orange: the way to the ladder.
	kit.block("frame", Vector3(width, 0.24, 0.09), ShipKit.at(x, DECK_Y - 0.125, -8.27), 0.02)
	kit.block("frame", Vector3(0.09, 0.24, 1.14), ShipKit.at(STARBOARD + 0.02, DECK_Y - 0.125, Z), 0.02)
	kit.block("door", Vector3(0.1, 0.24, 1.14), ShipKit.at(PORT - 0.02, DECK_Y - 0.125, Z), 0.02)

	# A light on the underside, over the way aft.
	kit.strip(ShipKit.at(x, DECK_Y - THICKNESS - 0.027, -7.8, Vector3(PI / 2.0, 0, 0)), 1.2)

	# Posts under the guard rails, and a bar halfway up.
	for post: float in [-1.38, -0.05, 1.24]:
		kit.block("frame", Vector3(0.06, 1, 0.06), ShipKit.at(post, DECK_Y + 0.5, -8.2), 0.015)
	kit.block("frame", Vector3(0.06, 1, 0.06), ShipKit.at(1.25, DECK_Y + 0.5, -7.22), 0.015)
	kit.block("steel", Vector3(width - 0.12, 0.05, 0.04), ShipKit.at(x, DECK_Y + 0.5, -8.2), 0.015)
	kit.block("steel", Vector3(0.04, 0.05, 0.98), ShipKit.at(1.25, DECK_Y + 0.5, Z), 0.015)

	# Braces down to the wall.
	for brace: float in [-1.36, 1.16]:
		kit.block("frame", Vector3(0.09, 0.09, 1.15), ShipKit.at(brace, DECK_Y - 0.5, -7.56, Vector3(0.78, 0, 0)), 0.02)


func _ladder(kit: ShipKit) -> void:
	for i in RUNGS:
		kit.cylinder("steel", 0.026, 0.6, ShipKit.at(LADDER_X, 0.35 + i * RUNG_SPACING, Z, Vector3(PI / 2.0, 0, 0)))
	for z: float in [-7.4, -8.0]:
		kit.block("dark", Vector3(0.16, 0.06, 0.05), ShipKit.at(LADDER_X + 0.06, 3.42, z), 0.01)
