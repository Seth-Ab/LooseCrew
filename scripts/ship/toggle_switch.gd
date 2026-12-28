class_name ToggleSwitch
extends HandControl
## A switch. A tap of E flips it between 0 (down) and 1 (up).

const TIP := 0.5

var _toggle: Node3D


func interact(_player: Node) -> void:
	_set_value(1 - value)


func _action_hint() -> String:
	return "E: turn the %s %s" % [title.to_lower(), "off" if value == 1 else "on"]


func _pose() -> void:
	_toggle.rotation.x = lerpf(TIP, -TIP, _at)


func _build() -> void:
	var kit := ShipKit.new()
	_plate(kit, Vector2(0.2, 0.26))
	kit.cylinder("steel", 0.03, 0.02, ShipKit.at(0, 0.02, 0.036, Vector3(PI / 2.0, 0, 0)))
	add_child(kit.build("Base"))
	add_child(ShipKit.lettering("ON", ShipKit.at(0, 0.105, 0.0315), Vector2(0.06, 0.024), "pale", 800))
	add_child(ShipKit.lettering("OFF", ShipKit.at(0, -0.062, 0.0315), Vector2(0.06, 0.024), "pale", 800))
	_title(0.1)
	kit = ShipKit.new()
	kit.cylinder("steel", 0.009, 0.06, ShipKit.at(0, 0, 0.03, Vector3(PI / 2.0, 0, 0)))
	kit.ball("grip", 0.017, ShipKit.at(0, 0, 0.066))
	_toggle = kit.build("Toggle")
	_toggle.position = Vector3(0, 0.02, 0.04)
	add_child(_toggle)
	_solid(Vector3(0.2, 0.26, 0.09))
