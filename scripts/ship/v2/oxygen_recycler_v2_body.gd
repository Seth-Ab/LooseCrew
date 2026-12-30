extends Node3D
## The oxygen recycler of the Jerry-Rig v2 in worn paint: two ribbed scrubber drums either side
## of the cartridge's place, in a cabinet with cut corners. The system, its lamp and its text are
## oxygen_recycler.gd, and it collides as the same box as today's.


func _ready() -> void:
	var kit := WornKit.new(90)
	kit.tidy()
	var up := Vector3(-PI / 2.0, 0, 0)
	kit.block("gun", Vector3(1.64, 0.2, 0.9), ShipKit.at(0, 0.1, 0))
	kit.hazard(Vector2(1.5, 0.07), ShipKit.at(0, 0.11, 0.451))
	kit.block("petrol", Vector3(0.84, 1.75, 0.78), ShipKit.at(0, 1.075, -0.02))
	kit.block("gun", Vector3(1.62, 0.12, 0.84), ShipKit.at(0, 2.0, -0.01))
	for side: float in [-1.0, 1.0]:
		var x := side * 0.6
		kit.turned("bone", [Vector2(0.17, 0.2), Vector2(0.2, 0.26), Vector2(0.2, 1.8), Vector2(0.17, 1.86), Vector2(0.17, 1.95)],
			ShipKit.at(x, 0, 0.18, up), 0.5, 0.15, 24)
		for y: float in [0.45, 0.7, 0.95, 1.2, 1.45, 1.7]:
			kit.turned("gun", [Vector2(0.2, -0.03), Vector2(0.222, -0.02), Vector2(0.222, 0.02), Vector2(0.2, 0.03)],
				ShipKit.at(x, y, 0.18, up), 0.45, 0.35, 24)
		kit.block("gun", Vector3(0.4, 1.7, 0.4), ShipKit.at(x, 1.07, -0.24))
		# Out of the top and up into the leaning wall.
		kit.duct([Vector3(side * 0.55, 2.0, -0.2), Vector3(side * 0.55, 2.62, -0.2), Vector3(side * 0.55, 3.0, -0.95)], 0.08, "sand")
		kit.block("iron", Vector3(0.05, 0.45, 0.04), ShipKit.at(side * 0.4, 2.25, 0.33), 0.42, 0.45)
	# Where the cartridge goes: a dull frame that shows in red light too.
	kit.plate("soot", Vector2(0.64, 0.98), ShipKit.at(0, 1.15, 0.37), 0.04, 0.8)
	for way: float in [-1.0, 1.0]:
		kit.plate("cream", Vector2(0.06, 1.1), ShipKit.at(way * 0.35, 1.15, 0.37), 0.075)
		kit.plate("cream", Vector2(0.64, 0.06), ShipKit.at(0, 1.15 + way * 0.52, 0.37), 0.075)
	kit.sticker(Vector2(0.42, 0.08), ShipKit.at(0, 1.8, 0.371), "paper", "CARTRIDGE")
	kit.vent("gun", Vector2(0.66, 0.3), ShipKit.at(0, 0.39, 0.37))
	for i in 2:
		kit.dial(0.075, ShipKit.at(-0.22 + i * 0.2, 1.93, 0.4), 0.4 + i * 0.3)
	kit.block("gun", Vector3(1.34, 0.28, 0.06), ShipKit.at(0, 2.43, 0.35))
	kit.name_plate("OXYGEN RECYCLER", ShipKit.at(0, 2.43, 0.38), 1.2)
	add_child(kit.build("Dressing"))
