extends FlightLever
## The flight lever in the Jerry-Rig v2's worn look. It works as FlightLever does.


func _ready() -> void:
	super()
	get_node("Base").free()
	_lever.free()
	var kit := WornKit.new(233)
	kit.block("gun", Vector3(0.21, 0.02, 0.31), ShipKit.at(0, 0.006, 0))
	for side: float in [-1.0, 1.0]:  # The quadrant it moves in.
		kit.prism("alloy", [Vector2(-0.11, 0), Vector2(0.09, 0), Vector2(0.05, 0.045), Vector2(-0.07, 0.045)], 0.012,
			ShipKit.at(side * 0.028, 0.016, -0.02, Vector3(0, PI / 2.0, 0)))
		for z: float in [-0.13, 0.13]:
			kit.bolt(ShipKit.at(side * 0.085, 0.016, z, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.006)
	kit.block("soot", Vector3(0.03, 0.006, 0.2), ShipKit.at(0, 0.017, -0.02))
	var base := kit.build("Base")
	add_child(base)
	kit = WornKit.new(234)
	kit.tube("bare", 0.013, [Vector3.ZERO, Vector3(0, 0.2, 0)], Transform3D.IDENTITY, false, 0.4, 0.5, 10)
	kit.tube("grip", 0.024, [Vector3(-0.065, 0.21, 0), Vector3(0.065, 0.21, 0)], Transform3D.IDENTITY, false, 0.45, 0.0, 12)
	for side: float in [-1.0, 1.0]:
		kit._ball("grip", 0.024, Vector3(side * 0.065, 0.21, 0))
	_lever = kit.build("Lever")
	_lever.position = Vector3(0, 0.01, -0.02)
	_lever.rotation.x = -TIP if _forward else TIP
	add_child(_lever)
