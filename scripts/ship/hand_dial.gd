class_name HandDial
extends TurnControl
## A dial with a pointer and a mark for each step, from the lowest at the lower left
## round to the highest at the lower right. It stops at both ends.

## How far it turns from one end to the other.
const SWEEP := deg_to_rad(270.0)
const MIDDLE := 0.02

var _knob: Node3D


func _angle(at: float) -> float:
	return SWEEP / 2.0 - SWEEP * at / (steps - 1)


func _pose() -> void:
	_knob.rotation.z = _angle(_at)


func _build() -> void:
	var kit := ShipKit.new()
	_plate(kit, Vector2(0.28, 0.32))
	for i in steps:
		var out := Vector2(-sin(_angle(i)), cos(_angle(i)))
		kit.block("pale", Vector3(0.006, 0.016, 0.004),
			ShipKit.at(out.x * 0.09, MIDDLE + out.y * 0.09, 0.032, Vector3(0, 0, _angle(i))), 0.001)
		if i == 0 or i == steps - 1:
			add_child(ShipKit.lettering(str(i), ShipKit.at(out.x * 0.115, MIDDLE + out.y * 0.115, 0.0315),
				Vector2(0.03, 0.026), "pale", 800))
	add_child(kit.build("Base"))
	_title(0.13)
	kit = ShipKit.new()
	kit.cylinder("steel", 0.07, 0.014, ShipKit.at(0, 0, 0.007, Vector3(PI / 2.0, 0, 0)))
	kit.cylinder("grip", 0.056, 0.04, ShipKit.at(0, 0, 0.03, Vector3(PI / 2.0, 0, 0)), 0.05)
	kit.block("ink", Vector3(0.01, 0.05, 0.006), ShipKit.at(0, 0.024, 0.051), 0.002)
	_knob = kit.build("Knob")
	_knob.position = Vector3(0, MIDDLE, 0.03)
	add_child(_knob)
	_solid(Vector3(0.28, 0.32, 0.08))
