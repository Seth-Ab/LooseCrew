class_name GasTank
extends Node3D
## A glass fuel cell standing on the engine room floor, or the marked place for
## one. EngineView tells it what to show. Every cell shows the same level,
## because they're joined by a pipe.

## How high the gas stands when it's full, and where it starts.
const GAS_HEIGHT := 2.2
const GAS_FLOOR := 0.36

## 1 is the cell the ship starts with. The others join up with it.
@export var number := 1

var _shown: Node3D


## `level` is 0 to 1, and `text` goes on the plate.
func show_level(fitted: bool, level: float, text: String) -> void:
	if _shown:
		_shown.free()
	var kit := ShipKit.new()
	if fitted:
		_cell(kit, text)
	else:
		kit.cylinder("dark", 0.78, 0.05, ShipKit.at(0, 0.03, 0), -1.0, ShipKit.MATTE, 28)
		kit.torus("pale", 0.66, 0.025, ShipKit.at(0, 0.06, 0), ShipKit.MATTE)
	_shown = kit.build("Shown")
	add_child(_shown)
	if not fitted:
		_shown.add_child(ShipKit.lettering("Fuel cell", ShipKit.at(0, 0.075, 0, Vector3(-PI / 2.0, PI, 0)), Vector2(0.9, 0.16), "pale", 500))
		return
	if level > 0.002:
		_column("Gas", 0.6, GAS_HEIGHT * level, GAS_FLOOR + GAS_HEIGHT * level / 2.0, "fuel")
		_column("GasTop", 0.6, 0.03, GAS_FLOOR + GAS_HEIGHT * level, "fuel_top")
	var glass := _column("Glass", 0.7, 2.24, 1.47, "tape")
	(glass.mesh as CylinderMesh).cap_top = false
	(glass.mesh as CylinderMesh).cap_bottom = false
	var clear := glass.material_override as StandardMaterial3D
	clear.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color.a = 0.2
	clear.roughness = 0.08
	clear.metallic = 0.2


func _cell(kit: ShipKit, text: String) -> void:
	kit.cylinder("dark", 0.86, 0.24, ShipKit.at(0, 0.12, 0), 0.8, ShipKit.MATTE, 32)
	kit.cylinder("steel", 0.8, 0.12, ShipKit.at(0, 0.3, 0), -1.0, ShipKit.GLOSS, 32)
	kit.cylinder("steel", 0.8, 0.14, ShipKit.at(0, 2.62, 0), -1.0, ShipKit.GLOSS, 32)
	kit.cylinder("bone" if number == 1 else "navy", 0.74, 0.3, ShipKit.at(0, 2.84, 0), 0.4, ShipKit.MATTE, 32)
	kit.cylinder("dark", 0.16, 0.2, ShipKit.at(0, 3.08, 0), -1.0, ShipKit.MATTE)
	kit.torus("grip", 0.13, 0.03, ShipKit.at(0, 3.2, 0))
	for i in 4:
		var angle := PI / 4.0 + i * PI / 2.0
		kit.block("frame", Vector3(0.09, 2.3, 0.09), ShipKit.at(0.76 * cos(angle), 1.46, 0.76 * sin(angle), Vector3(0, -angle, 0)), 0.02)
	for y: float in [1.05, 1.88]:
		kit.torus("frame", 0.76, 0.032, ShipKit.at(0, y, 0), ShipKit.MATTE)
	kit.sign_plate(text, ShipKit.at(0, 2.0, -0.81, Vector3(0, PI, 0)), Vector2(0.62, 0.34))
	if number > 1:
		var x := position.x
		kit.tube("steel", 0.06, [Vector3(0, 0.32, 0.7), Vector3(-0.2 * x, 0.3, 0.95), Vector3(-0.65 * x, 0.45, 0.9)])
	kit.round_solid(0.84, 3.1, ShipKit.at(0, 1.55, 0))


func _column(part: String, radius: float, height: float, y: float, tint: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 32
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = ShipKit.color(tint)
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.position.y = y
	_shown.add_child(node)
	return node
