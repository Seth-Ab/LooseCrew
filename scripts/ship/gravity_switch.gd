extends StaticBody3D
## Wall switch for the ship-wide gravity. Interacting asks the host to flip it.
## The lamp and label show the replicated state, so every switch agrees.

@onready var _lamp: MeshInstance3D = $Lamp
@onready var _label: Label3D = $Label

var _lamp_material := StandardMaterial3D.new()


func _ready() -> void:
	_lamp_material.emission_enabled = true
	_lamp.material_override = _lamp_material
	var kit := ShipKit.new()
	kit.block("dark", Vector3(0.45, 0.55, 0.12), ShipKit.at(0, 0, 0.06), 0.03)
	add_child(kit.build("Plate"))
	add_child(ShipKit.lettering("Gravity", ShipKit.at(0, 0.16, 0.125), Vector2(0.36, 0.13), "pale"))
	GameState.gravity_changed.connect(_show)
	_show(GameState.gravity_on)


func interact_hint() -> String:
	return "Turn gravity %s" % ("off" if GameState.gravity_on else "on")


func interact(_player: Node) -> void:
	GameState.request_toggle_gravity()


func _show(on: bool) -> void:
	var color := Color(0.2, 0.9, 0.3) if on else Color(1.0, 0.25, 0.2)
	_lamp_material.albedo_color = color
	_lamp_material.emission = color
	_label.text = "ON" if on else "OFF"
	_label.modulate = color
