class_name SternNozzle
extends Node3D
## The outside end of a thruster bay, on the stern: a nozzle that matches the
## thruster fitted inside, or a taped-over cap. Only a running one glows and has a
## plume. EngineView finds it through the "stern_nozzles" group and tells it what
## to show. It's drawn on the exterior's visual layer. +Z is away from the ship.

const EXTERIOR_LAYER := 2
const LYING := Vector3(PI / 2.0, 0, 0)

@export var bay := 1

var _shown: Node3D
var _plume: Node3D
var _type := ""


func _ready() -> void:
	add_to_group("stern_nozzles")
	show_state("", false)


func _process(_delta: float) -> void:
	if _plume:
		_plume.scale.z = 0.8 + 0.25 * EngineBay.pulse(_type)


func show_state(type: String, running: bool) -> void:
	if _shown:
		_shown.free()
	_plume = null
	_type = type
	var kit := ShipKit.new()
	if type == "":
		kit.cylinder("frame", 1.18, 0.22, ShipKit.at(0, 0, 0.11, LYING), -1.0, ShipKit.MATTE, 28)
		kit.cylinder("bone", 1.0, 0.1, ShipKit.at(0, 0, 0.25, LYING), -1.0, ShipKit.MATTE, 28)
		for lean: float in [0.78, -0.78]:
			kit.block("tape", Vector3(1.9, 0.12, 0.06), ShipKit.at(0, 0, 0.32, Vector3(0, 0, lean)), 0.02)
		kit.round_solid(1.18, 0.35, ShipKit.at(0, 0, 0.17, LYING))
	else:
		_nozzle(kit, type, running)
	_shown = kit.build("Shown")
	add_child(_shown)
	if running:
		_add_plume(EngineBay.KINDS[type])
	for node: Node in [_shown] + _shown.find_children("*", "VisualInstance3D", true, false):
		(node as VisualInstance3D).layers = EXTERIOR_LAYER
	set_process(running)


func _nozzle(kit: ShipKit, type: String, running: bool) -> void:
	var kind: Dictionary = EngineBay.KINDS[type]
	var f: float = kind.nozzle
	var length: float = 1.7 * (kind.stretch if kind.stretch > 1.0 else f)
	kit.lathe(kind.nozzle_tint, [Vector2(0.8 * f, 0), Vector2(1.05 * f, 0), Vector2(1.45 * f, length), Vector2(1.25 * f, length)],
		ShipKit.at(0, 0, 0, LYING))
	kit.cylinder("frame", 1.25, 0.16, ShipKit.at(0, 0, 0.07, LYING), -1.0, ShipKit.MATTE, 28)
	kit.torus(kind.trim, 1.36 * f, 0.07, ShipKit.at(0, 0, length, LYING), ShipKit.MATTE)
	if type == "heavy":
		kit.torus("navy", 1.2 * f, 0.08, ShipKit.at(0, 0, length * 0.5, LYING), ShipKit.MATTE)
	elif type == "scrap":
		kit.torus("tape", 1.21 * f, 0.035, ShipKit.at(0, 0, length * 0.4, Vector3(PI / 2.0, 0.08, 0)), ShipKit.MATTE)
	kit.cylinder(kind.glow if running else "ink", 0.84 * f, 0.1, ShipKit.at(0, 0, 0.15, LYING), -1.0, ShipKit.GLOW, 24)
	kit.round_solid(1.45 * f, length, ShipKit.at(0, 0, length / 2.0, LYING))


## Three cones of light, one inside the other, narrowing away from the ship.
func _add_plume(kind: Dictionary) -> void:
	_plume = Node3D.new()
	_plume.name = "Plume"
	_plume.position.z = 0.35
	for cone: Vector2 in [Vector2(1.0, 0.1), Vector2(0.72, 0.14), Vector2(0.42, 0.26)]:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = 1.15 * kind.nozzle * cone.x
		mesh.top_radius = 0.0
		mesh.height = kind.plume * cone.x + 0.6
		mesh.radial_segments = 28
		mesh.rings = 1
		mesh.cap_bottom = false
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		light.cull_mode = BaseMaterial3D.CULL_DISABLED
		light.albedo_color = Color(ShipKit.color(kind.glow), cone.y)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = light
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = ShipKit.at(0, 0, mesh.height / 2.0, LYING)
		_plume.add_child(node)
	_shown.add_child(_plume)
