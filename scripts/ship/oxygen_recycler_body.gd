extends Node3D
## What the oxygen recycler looks like. The system itself, its status lamp and
## its text are oxygen_recycler.gd, and it collides as one box.


func _ready() -> void:
	var kit := ShipKit.new()
	kit.block("teal", Vector3(1.6, 2, 0.86), ShipKit.at(0, 1.02, 0), 0.12)
	kit.block("dark", Vector3(1.66, 0.2, 0.92), ShipKit.at(0, 0.12, 0), 0.05)
	kit.block("dark", Vector3(0.62, 0.95, 0.12), ShipKit.at(0, 1.15, 0.42), 0.04)
	for side: float in [-1.0, 1.0]:
		# Up out of the top and back into the wall.
		kit.tube("steel", 0.1, [Vector3(side * 0.55, 1.95, -0.2), Vector3(side * 0.55, 2.5, -0.2),
			Vector3(side * 0.55, 2.95, -0.22), Vector3(side * 0.55, 3.05, -0.46)])
		kit.torus("brass", 0.1, 0.03, ShipKit.at(side * 0.55, 2.15, -0.2))
		kit.panel("panel", Vector2(0.34, 0.7), ShipKit.at(side * 0.56, 1.15, 0.43), 0.02, 0.03)
		kit.block("steel", Vector3(0.05, 0.45, 0.04), ShipKit.at(side * 0.4, 2.2, 0.35), 0.015)
	# Between the socket's text and the status text, so it hides neither.
	kit.block("dark", Vector3(1.34, 0.28, 0.06), ShipKit.at(0, 2.43, 0.37), 0.02)
	kit.sign_plate("Oxygen recycler", ShipKit.at(0, 2.43, 0.4))
	add_child(kit.build("Dressing"))
