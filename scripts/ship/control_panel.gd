extends Node3D
## The test room's panel with one of each HandControl, to try them out. It stands off
## the wall by the depth of its box, and the number wheel turns inside that.

const SIZE := Vector3(1.42, 0.5, 0.1)


func _ready() -> void:
	var kit := ShipKit.new()
	# Open behind the wheel's window: it reaches further back than the panel's face.
	const WINDOW := Vector2(0.43, 0.53)
	var left := SIZE.x / 2.0 + WINDOW.x
	var right := SIZE.x / 2.0 - WINDOW.y
	kit.block("frame", Vector3(left, SIZE.y, SIZE.z), ShipKit.at(WINDOW.x - left / 2.0, 0, SIZE.z / 2.0), 0.01)
	kit.block("frame", Vector3(right, SIZE.y, SIZE.z), ShipKit.at(WINDOW.y + right / 2.0, 0, SIZE.z / 2.0), 0.01)
	for side: float in [-1.0, 1.0]:
		kit.block("frame", Vector3(WINDOW.y - WINDOW.x, 0.16, SIZE.z), ShipKit.at(0.48, side * 0.17, SIZE.z / 2.0), 0.001)
	kit.solid(SIZE, ShipKit.at(0, 0, SIZE.z / 2.0))
	add_child(kit.build())
