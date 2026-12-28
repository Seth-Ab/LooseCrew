class_name TurnKey
extends HandControl
## A key with two positions, 0 (upright) and 1 (turned right). Holding E for HOLD_MS
## turns it to the other one. It goes most of the way meanwhile, on every peer, and
## springs back if E is let go too early.

const HOLD_MS := 600
const TURN := PI / 2.0
## How far it goes before it catches.
const STRAIN := 0.7
## Slower than the others, so it takes about as long as the hold.
const STRAIN_EASE := 5.0

var _key: Node3D
# Whether the hand on it now has turned it already.
var _done := false


func interact(player: Node) -> void:
	_done = false
	super(player)


## E was down for HOLD_MS (Player).
func held() -> void:
	_done = true
	_set_value(1 - value)


func _is_held_kind() -> bool:
	return true


func _action_hint() -> String:
	return "Hold E: turn the %s %s" % [title.to_lower(), "back" if value == 1 else "on"]


func _on_state(p_value: int, p_holder: int) -> void:
	if p_holder == 0:
		_done = false
	elif p_value != _host_value:
		_done = true


func _is_straining() -> bool:
	return not _done and (_mine or (holder != 0 and holder != multiplayer.get_unique_id()))


func _goal() -> float:
	return lerpf(value, 1 - value, STRAIN) if _is_straining() else float(value)


func _process(delta: float) -> void:
	super(delta * (STRAIN_EASE / EASE if _is_straining() else 1.0))


func _pose() -> void:
	_key.rotation.z = -TURN * _at


func _build() -> void:
	var kit := ShipKit.new()
	_plate(kit, Vector2(0.2, 0.26))
	kit.cylinder("steel", 0.045, 0.02, ShipKit.at(0, 0.02, 0.036, Vector3(PI / 2.0, 0, 0)))
	for place: Transform3D in [ShipKit.at(0, 0.086, 0.032), ShipKit.at(0.066, 0.02, 0.032, Vector3(0, 0, PI / 2.0))]:
		kit.block("pale", Vector3(0.007, 0.022, 0.004), place, 0.001)
	add_child(kit.build("Base"))
	_title(0.1)
	kit = ShipKit.new()
	kit.block("ink", Vector3(0.008, 0.035, 0.03), ShipKit.at(0, 0, 0.012), 0.002)
	kit.block("brass", Vector3(0.012, 0.075, 0.035), ShipKit.at(0, 0, 0.04), 0.005)
	_key = kit.build("Key")
	_key.position = Vector3(0, 0.02, 0.042)
	add_child(_key)
	_solid(Vector3(0.2, 0.26, 0.09))
