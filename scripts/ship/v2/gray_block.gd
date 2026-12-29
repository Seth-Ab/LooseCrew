@tool
class_name GrayBlock
extends StaticBody3D
## A plain block that stands for something big in the Jerry-Rig v2's gray box: a desk, a
## bunk, a stack of crates. Its room's own ticket replaces it with the real thing.
## Its colors are the ship's (ShipKit.COLORS). Orange, yellow and the others with a meaning
## stay out of it.

@export_enum("box", "cylinder", "ball") var shape := "box":
	set(value):
		shape = value
		_rebuild()
## A cylinder stands along Y: x is how wide it is, and y how high. A ball only has x.
@export var size := Vector3.ONE:
	set(value):
		size = value
		_rebuild()
@export var tint := "steel":
	set(value):
		tint = value
		_rebuild()
## Off for a mark on the floor or a wall, that nobody should trip over.
@export var solid := true:
	set(value):
		solid = value
		_rebuild()
## Off once its room's dressing shows what it stood for. It stays as solid, and rails still
## keep clear of it (V2Rails), so the dressing has to stay inside it.
@export var drawn := true:
	set(value):
		drawn = value
		_rebuild()

static var _materials := {}

var _mesh: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		add_child(_mesh)
		_shape = CollisionShape3D.new()
		add_child(_shape)
	match shape:
		"box":
			var box := BoxMesh.new()
			box.size = size
			var box_shape := BoxShape3D.new()
			box_shape.size = size
			_mesh.mesh = box
			_shape.shape = box_shape
		"cylinder":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = size.x / 2.0
			cylinder.bottom_radius = size.x / 2.0
			cylinder.height = size.y
			cylinder.radial_segments = 24
			cylinder.rings = 1
			var cylinder_shape := CylinderShape3D.new()
			cylinder_shape.radius = size.x / 2.0
			cylinder_shape.height = size.y
			_mesh.mesh = cylinder
			_shape.shape = cylinder_shape
		"ball":
			var ball := SphereMesh.new()
			ball.radius = size.x / 2.0
			ball.height = size.x
			ball.radial_segments = 24
			ball.rings = 12
			var ball_shape := SphereShape3D.new()
			ball_shape.radius = size.x / 2.0
			_mesh.mesh = ball
			_shape.shape = ball_shape
	_shape.disabled = not solid
	_mesh.visible = drawn
	_mesh.material_override = _material(tint)


static func _material(of: String) -> StandardMaterial3D:
	if not _materials.has(of):
		var made := StandardMaterial3D.new()
		made.albedo_color = ShipKit.COLORS.get(of, Color.MAGENTA)
		made.roughness = 0.85
		_materials[of] = made
	return _materials[of]
