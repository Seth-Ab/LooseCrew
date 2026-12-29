class_name NumberWheel
extends TurnControl
## A wheel with a number for each step on its rim, one showing in the window. It goes
## round and round: after the last number comes 0.

const MIDDLE := 0.02
const RADIUS := 0.075

## How far round to its foot the number that counts is, for a wheel on a desk that players
## look down at from in front.
@export var lean := 0.0

var _wheel: Node3D


func _wraps() -> bool:
	return true


## A higher number comes up from below.
func _pose() -> void:
	_wheel.rotation.x = lean - TAU * _at / steps


func _build() -> void:
	var kit := ShipKit.new()
	# A frame round the window, with the wheel standing out of it.
	for side: float in [-1.0, 1.0]:
		kit.block("dark", Vector3(0.05, 0.26, 0.03), ShipKit.at(side * 0.075, 0, 0.015), 0.01)
		kit.block("grip", Vector3(0.02, 0.012, 0.006), ShipKit.at(side * 0.06, MIDDLE - RADIUS * sin(lean), 0.032), 0.002)
	kit.block("dark", Vector3(0.12, 0.05, 0.03), ShipKit.at(0, 0.105, 0.015), 0.01)
	kit.block("dark", Vector3(0.12, 0.09, 0.03), ShipKit.at(0, -0.085, 0.015), 0.01)
	add_child(kit.build("Base"))
	_title(0.1)
	kit = ShipKit.new()
	kit.cylinder("bone", RADIUS, 0.09, ShipKit.at(0, 0, 0, Vector3(0, 0, PI / 2.0)), -1.0, ShipKit.GLOSS, 40)
	for i in steps:
		var turn_to := TAU * i / steps
		var place := Transform3D(Basis(Vector3.RIGHT, turn_to), Vector3.ZERO) * ShipKit.at(0, 0, RADIUS + 0.001)
		kit.add_node(ShipKit.lettering(str(i), place, Vector2(0.06, minf(0.045, TAU * RADIUS / steps * 0.9))))
		kit.block("ink", Vector3(0.09, 0.002, 0.002),
			Transform3D(Basis(Vector3.RIGHT, turn_to + PI / steps), Vector3.ZERO) * ShipKit.at(0, 0, RADIUS), 0.0005)
	_wheel = kit.build("Wheel")
	# Its middle is behind the panel, so only the front of the rim shows.
	_wheel.position = Vector3(0, MIDDLE, -0.02)
	add_child(_wheel)
	_solid(Vector3(0.2, 0.26, 0.06))
