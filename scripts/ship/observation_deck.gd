extends Node3D
## The observation deck: a balcony in the top half of the engine room, level
## with the crew deck, through the doorway at the aft end of the crew hall. It runs
## from wall to wall, and its starboard end is the floor of the electrical room
## (electrical_room.gd). In zero-g, the way between here and the engine room is over
## the railing. The rails you hold (the top of the railing and the uprights beside the doorway)
## are under Rails in jerry_rig.tscn, and the doorway's walls are under Hull.

const DECK_Y := 3.5
const PORT := -6.85
const STARBOARD := 6.85
## Where the railing stops: the electrical room's wall.
const RAILING_END := 3.94
const FORE := 4.15
const AFT := 6.5
const THICKNESS := 0.24
const RAILING_Z := AFT - 0.08
const WIDTH := STARBOARD - PORT
const DEPTH := AFT - FORE
const MIDDLE := Vector2((PORT + STARBOARD) / 2.0, (FORE + AFT) / 2.0)


func _ready() -> void:
	var kit := ShipKit.new()
	_doorway(kit)
	_deck(kit)
	_railing(kit)
	_furniture(kit)
	add_child(kit.build("Dressing"))


func _doorway(kit: ShipKit) -> void:
	# One frame through both walls and the space between them.
	kit.doorway(ShipKit.at(0, DECK_Y, 3.75), 1.7, 0.92)
	kit.panel("floor", Vector2(1.7, 0.81), ShipKit.at(0, DECK_Y, 3.75, Vector3(-PI / 2.0, 0, 0)), 0.004, 0.002)
	kit.sign_plate("Observation deck", ShipKit.at(0, DECK_Y + 2.76, 3.35, Vector3(0, PI, 0)), Vector2(1.6, 0.24))
	# On the cornice's slope, facing down, beside the end of the ceiling rail.
	kit.sign_plate("Crew deck", ShipKit.at(-0.75, 6.5 - ShipKit.CORNICE / 2.0, FORE + ShipKit.CORNICE / 2.0,
		Vector3(PI / 4.0, 0, 0)), Vector2(1.1, 0.24))


func _deck(kit: ShipKit) -> void:
	var underside := DECK_Y - THICKNESS
	kit.solid(Vector3(WIDTH, THICKNESS, DEPTH), ShipKit.at(MIDDLE.x, DECK_Y - THICKNESS / 2.0, MIDDLE.y))
	# The tiles bring the top up to the deck, and the panels the bottom down.
	kit.block("floor", Vector3(WIDTH, THICKNESS - 0.024, DEPTH), ShipKit.at(MIDDLE.x, DECK_Y - THICKNESS / 2.0, MIDDLE.y), 0.03)
	kit.tiles(AABB(Vector3(PORT, DECK_Y - 0.012, FORE), Vector3(WIDTH, 0, DEPTH)))
	var panels := roundi(WIDTH / ShipKit.CEILING_PANEL)
	for i in panels:
		kit.panel("panel", Vector2(WIDTH / panels - 0.1, DEPTH - 0.1), ShipKit.at(PORT + (i + 0.5) * WIDTH / panels,
			underside + 0.012, MIDDLE.y, Vector3(PI / 2.0, 0, 0)), 0.012, 0.05)
	for x: float in [-4.6, -1.4, 1.8, 4.4, 6.1]:
		kit.strip(ShipKit.at(x, underside - 0.01, 5.55, Vector3(PI / 2.0, 0, 0)))

	# A beam along the open side.
	kit.block("frame", Vector3(WIDTH, 0.34, 0.12), ShipKit.at(MIDDLE.x, DECK_Y - 0.13, AFT + 0.03), 0.03)
	add_child(ShipKit.lettering("Observation deck", ShipKit.at(0, DECK_Y - 0.13, AFT + 0.093), Vector2(2.6, 0.2), "pale"))

	# Braces down to the wall. Their feet stay above the engine room door.
	for x: float in [-4.6, -0.8, 3.2]:
		kit.block("frame", Vector3(0.12, 0.12, 1.5), ShipKit.at(x, DECK_Y - 0.55, 4.72, Vector3(-0.72, 0, 0)), 0.03)


## Each bar and post collides by itself, so hands, lines and small things fit
## between them but a player doesn't.
func _railing(kit: ShipKit) -> void:
	var length := RAILING_END - PORT
	var middle := (PORT + RAILING_END) / 2.0
	var x := PORT + 0.35
	while x < RAILING_END - 0.2:
		_bar(kit, "frame", Vector3(0.07, 1.08, 0.07), Vector3(x, DECK_Y + 0.54, RAILING_Z))
		x += 1.72
	_bar(kit, "frame", Vector3(0.09, 1.12, 0.09), Vector3(RAILING_END - 0.06, DECK_Y + 0.56, RAILING_Z))
	_bar(kit, "steel", Vector3(length, 0.05, 0.04), Vector3(middle, DECK_Y + 0.55, RAILING_Z))
	_bar(kit, "tug", Vector3(length, 0.16, 0.03), Vector3(middle, DECK_Y + 0.09, RAILING_Z))


func _bar(kit: ShipKit, tint: String, size: Vector3, center: Vector3) -> void:
	var place := ShipKit.at(center.x, center.y, center.z)
	kit.block(tint, size, place, 0.015)
	kit.solid(size, place)


func _furniture(kit: ShipKit) -> void:
	# Three joined seats off a tour ship, facing the engines.
	for i in 3:
		var x := -4.6 + i * 0.74
		var tint := "teal" if i == 1 else "plum"
		var back := ShipKit.at(x, DECK_Y + 0.86, 4.88, Vector3(-0.14, 0, 0))
		kit.block(tint, Vector3(0.66, 0.16, 0.56), ShipKit.at(x, DECK_Y + 0.46, 5.15), 0.06)
		kit.block(tint, Vector3(0.66, 0.72, 0.15), back, 0.06)
		kit.solid(Vector3(0.74, 0.72, 0.15), back)
	kit.solid(Vector3(2.14, 0.54, 0.56), ShipKit.at(-3.86, DECK_Y + 0.27, 5.15))
	kit.block("steel", Vector3(2.3, 0.08, 0.1), ShipKit.at(-3.86, DECK_Y + 0.35, 5.15), 0.02)
	for x: float in [-4.7, -3.02]:
		kit.block("frame", Vector3(0.09, 0.34, 0.5), ShipKit.at(x, DECK_Y + 0.17, 5.15), 0.02)

	kit.crate("bone", Vector3(0.8, 0.6, 0.7), ShipKit.at(2.1, DECK_Y + 0.3, 4.62, Vector3(0, 0.12, 0)), true)

	# The mount hangs on a board that stands proud of the wall's ribs.
	kit.panel("panel", Vector2(1.5, 1.1), ShipKit.at(-5.4, DECK_Y + 1.65, FORE), 0.09)
	kit.mount("Your stuff here", Vector2(1.3, 0.9), ShipKit.at(-5.4, DECK_Y + 1.65, FORE + 0.09))
