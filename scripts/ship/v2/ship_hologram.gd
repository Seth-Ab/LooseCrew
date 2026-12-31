extends Node3D
## Projects a miniature ~1.3 m hologram of the real Jerry-Rig v2 hull (Exterior/Hull/Mesh)
## above the bridge's central projector pedestal (matching hologram-1.png). Slowly turns in
## _process, casts no shadow, sends nothing over the network, and snaps off in an alarm.
## Its MeshInstance3D is named `Projection` so V2Room dressing checks skip it cleanly.

const HOLO_SHADER := preload("res://scripts/ship/v2/ship_hologram.gdshader")
## Target hologram length along the ship's fore-aft axis, in meters.
const LENGTH := 1.32
## Slow rotation speed (rad/s) around Y.
const TURN_SPEED := 0.22
## Gentle pitch/roll tilt so the hull silhouette reads cleanly from every angle on deck.
const TILT := Vector3(0.14, 0.55, -0.06)

var _pivot := Node3D.new()
var _mesh_node := MeshInstance3D.new()
var _bound := false


func _ready() -> void:
	_pivot.name = "Pivot"
	_pivot.rotation = TILT
	add_child(_pivot)
	_mesh_node.name = "Projection"
	_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_node.layers = 1
	var mat := ShaderMaterial.new()
	mat.shader = HOLO_SHADER
	_mesh_node.material_override = mat
	_pivot.add_child(_mesh_node)
	visible = false
	_bind_hull.call_deferred()


func _bind_hull() -> void:
	var hull_mesh := get_node_or_null("../../../../Exterior/Hull/Mesh") as MeshInstance3D
	if hull_mesh == null or hull_mesh.mesh == null:
		return
	var src: Mesh = hull_mesh.mesh
	var aabb := src.get_aabb()
	if aabb.size.z < 0.1:
		return
	var k := LENGTH / aabb.size.z
	_mesh_node.mesh = src
	_mesh_node.scale = Vector3.ONE * k
	_mesh_node.position = -aabb.get_center() * k
	_bound = true


func _process(delta: float) -> void:
	if not _bound:
		_bind_hull()
	var on := _bound and LifeSupport.failed_systems(get_tree()).is_empty()
	visible = on
	if on:
		_pivot.rotation.y += delta * TURN_SPEED
