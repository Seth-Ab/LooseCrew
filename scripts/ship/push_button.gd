class_name PushButton
extends HandControl
## A button. A tap of E presses it. Its value counts the presses, so two players
## pressing at the same moment are two presses, and none gets lost.

const TRAVEL := 0.018

var _cap: Node3D


func interact(_player: Node) -> void:
	_set_value(value + 1)


func _result(_to: int) -> int:
	return _host_value + 1


func _action_hint() -> String:
	return "E: press the %s" % title.to_lower()


func _show_value(to: int) -> void:
	var pressed := to > value
	super(to)
	if pressed:
		_at = 1.0


## 0 out, 1 pressed in. It always comes back out.
func _goal() -> float:
	return 0.0


func _pose() -> void:
	_cap.position.z = 0.03 - _at * TRAVEL


func _build() -> void:
	var kit := ShipKit.new()
	_plate(kit, Vector2(0.2, 0.26))
	kit.cylinder("steel", 0.066, 0.02, ShipKit.at(0, 0.02, 0.036, Vector3(PI / 2.0, 0, 0)))
	add_child(kit.build("Base"))
	_title(0.1)
	kit = ShipKit.new()
	kit.cylinder("brick", 0.05, 0.05, ShipKit.at(0, 0.02, 0.022, Vector3(PI / 2.0, 0, 0)), 0.045)
	_cap = kit.build("Cap")
	add_child(_cap)
	_solid(Vector3(0.2, 0.26, 0.07))
