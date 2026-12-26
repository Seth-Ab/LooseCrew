@tool
class_name GripRail
extends StaticBody3D
## A handrail. It runs along its local Y axis, centered on the node. A player
## who grips it slides along that axis instead of across the surface, and with
## gravity on, rails are the only thing a player can grip (ladders and hatch
## rims are rails too).
##
## Rails block bodies and items like the rest of the ship. One with
## `blocks_bodies` off can still be gripped, but players and items pass through
## it: a ladder whose uprights stand in the way onto a platform, for example.

const RADIUS := 0.035
## A dark cap on each end. Rails shorter than two of them go without.
const CAP_RADIUS := 0.055
const CAP_LENGTH := 0.1
## The ship's layer, and the one for rails that only hands touch.
const LAYER_WORLD := 1
const LAYER_HANDHOLD := 8
const MATERIAL := preload("res://assets/materials/rail.tres")

@export var length := 2.0:
	set(value):
		length = maxf(value, 0.1)
		_rebuild()
@export var blocks_bodies := true:
	set(value):
		blocks_bodies = value
		collision_layer = LAYER_WORLD if value else LAYER_HANDHOLD

static var _dark: StandardMaterial3D

var _mesh: MeshInstance3D
var _caps: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	_rebuild()


## World-space direction of the rail.
func axis() -> Vector3:
	return global_basis.y.normalized()


## Closest point on the rail's center line to `point`, clamped to its ends.
func closest_point(point: Vector3) -> Vector3:
	var a := axis()
	var half := length * 0.5 * global_basis.y.length()
	var along := clampf(a.dot(point - global_position), -half, half)
	return global_position + a * along


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		_mesh.material_override = MATERIAL
		add_child(_mesh)
		_caps = MeshInstance3D.new()
		_caps.material_override = _cap_material()
		add_child(_caps)
		_shape = CollisionShape3D.new()
		add_child(_shape)
	var mesh := CylinderMesh.new()
	mesh.top_radius = RADIUS
	mesh.bottom_radius = RADIUS
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 1
	_mesh.mesh = mesh
	_caps.mesh = _cap_mesh()
	# The collision is fatter than the mesh so it's easier to catch.
	var shape := CylinderShape3D.new()
	shape.radius = RADIUS * 2.0
	shape.height = length
	_shape.shape = shape


## Both caps in one mesh.
func _cap_mesh() -> Mesh:
	if length <= CAP_LENGTH * 2.0:
		return null
	var cap := CylinderMesh.new()
	cap.top_radius = CAP_RADIUS
	cap.bottom_radius = CAP_RADIUS
	cap.height = CAP_LENGTH
	cap.radial_segments = 12
	cap.rings = 1
	var tool := SurfaceTool.new()
	for end: float in [-0.5, 0.5]:
		tool.append_from(cap, 0, Transform3D(Basis.IDENTITY, Vector3(0, end * (length - CAP_LENGTH - 0.02), 0)))
	return tool.commit()


static func _cap_material() -> StandardMaterial3D:
	if _dark == null:
		_dark = StandardMaterial3D.new()
		_dark.albedo_color = ShipKit.COLORS.dark
		_dark.roughness = 0.42
	return _dark
