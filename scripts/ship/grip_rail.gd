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
## it. The bridge ladder has a hidden one round each upright, with a wide
## `catch_radius`, because its uprights stand too far apart to catch from between.
##
## With a `ring_radius` it's a ring round its local Y axis instead, to go round something
## with: A/D slide along it, and round it for as long as you keep facing the middle.
##
## An upright can carry one half of a ladder's `rungs`. They're as solid as the
## rail, and a hand that catches one holds the rail it belongs to.

const RADIUS := 0.035
## A dark cap on each end. Rails shorter than two of them go without.
const CAP_RADIUS := 0.055
const CAP_LENGTH := 0.1
const RUNG_RADIUS := 0.026
## The ship's layer, and the one for rails that only hands touch.
const LAYER_WORLD := 1
const LAYER_HANDHOLD := 8
## A ring's collision is this many straight pieces.
const RING_PIECES := 24
const MATERIAL := preload("res://assets/materials/rail.tres")

@export var length := 2.0:
	set(value):
		length = maxf(value, 0.1)
		_rebuild()
@export var blocks_bodies := true:
	set(value):
		blocks_bodies = value
		collision_layer = LAYER_WORLD if value else LAYER_HANDHOLD

## The radius of the rail's collision, fatter than the mesh so it's easier to catch.
@export var catch_radius := RADIUS * 2.0:
	set(value):
		catch_radius = value
		_rebuild()
## Above 0, the rail is a ring this wide from its middle, and `length` doesn't count.
@export var ring_radius := 0.0:
	set(value):
		ring_radius = maxf(value, 0.0)
		_rebuild()
## How many rungs reach from this rail toward the ladder's other upright.
@export var rungs := 0:
	set(value):
		rungs = value
		_rebuild()
## How far they reach along the rail's local Z: half the ladder's width, negative
## for the upright on the other side.
@export var rung_reach := 0.3:
	set(value):
		rung_reach = value
		_rebuild()
## The lowest rung's height above the rail's lower end, and the step between two.
@export var rung_start := 0.1:
	set(value):
		rung_start = value
		_rebuild()
@export var rung_spacing := 0.3:
	set(value):
		rung_spacing = value
		_rebuild()

static var _dark: StandardMaterial3D
static var _steel: StandardMaterial3D

var _mesh: MeshInstance3D
var _caps: MeshInstance3D
var _shape: CollisionShape3D
var _rung_mesh: MeshInstance3D
var _rung_shapes: Array[CollisionShape3D] = []
var _ring_shapes: Array[CollisionShape3D] = []


func _ready() -> void:
	_rebuild()


## World-space direction of the rail. A ring's is the one it has at `at`.
func axis(at := Vector3.ZERO) -> Vector3:
	if ring_radius > 0.0:
		return global_basis.y.cross(_out_on_ring(at)).normalized()
	return global_basis.y.normalized()


## Closest point on the rail's center line to `point`, clamped to its ends.
func closest_point(point: Vector3) -> Vector3:
	if ring_radius > 0.0:
		return global_position + _out_on_ring(point) * ring_radius
	var a := axis()
	var half := length * 0.5 * global_basis.y.length()
	var along := clampf(a.dot(point - global_position), -half, half)
	return global_position + a * along


## From a ring's middle toward `point`, level with the ring.
func _out_on_ring(point: Vector3) -> Vector3:
	var out := (point - global_position).slide(global_basis.y.normalized())
	return out.normalized() if out.length_squared() > 0.000001 else global_basis.x.normalized()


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
	for old in _ring_shapes:
		old.queue_free()
	_ring_shapes.clear()
	if ring_radius > 0.0:
		_build_ring()
		return
	_shape.transform = Transform3D.IDENTITY
	var mesh := CylinderMesh.new()
	mesh.top_radius = RADIUS
	mesh.bottom_radius = RADIUS
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 1
	_mesh.mesh = mesh
	_caps.mesh = _cap_mesh()
	var shape := CylinderShape3D.new()
	shape.radius = catch_radius
	shape.height = length
	_shape.shape = shape
	_rebuild_rungs()


func _build_ring() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = ring_radius - RADIUS
	ring.outer_radius = ring_radius + RADIUS
	ring.rings = 48
	ring.ring_segments = 10
	_mesh.mesh = ring
	_caps.mesh = null
	var piece := CapsuleShape3D.new()
	piece.radius = catch_radius
	piece.height = TAU * ring_radius / RING_PIECES + 2.0 * catch_radius
	_shape.shape = piece  # The first piece is the straight rail's own.
	_shape.position = Vector3(ring_radius, 0, 0)
	_shape.rotation = Vector3(PI / 2.0, 0, 0)
	for i in range(1, RING_PIECES):
		var turn := Basis.from_euler(Vector3(0, TAU * i / RING_PIECES, 0))
		var solid := CollisionShape3D.new()
		solid.shape = piece
		solid.transform = Transform3D(turn * Basis.from_euler(Vector3(PI / 2.0, 0, 0)), turn * Vector3(ring_radius, 0, 0))
		add_child(solid)
		_ring_shapes.append(solid)


func _rebuild_rungs() -> void:
	for old in _rung_shapes:
		old.queue_free()
	_rung_shapes.clear()
	if _rung_mesh:
		_rung_mesh.mesh = null
	if rungs <= 0:
		return
	if _rung_mesh == null:
		_rung_mesh = MeshInstance3D.new()
		_rung_mesh.material_override = _steel_material()
		add_child(_rung_mesh)
	var bar := CylinderMesh.new()
	bar.top_radius = RUNG_RADIUS
	bar.bottom_radius = RUNG_RADIUS
	bar.height = absf(rung_reach)
	bar.radial_segments = 12
	bar.rings = 1
	var shape := CylinderShape3D.new()
	# Fatter than it looks, as the rail is, so a tank thrown end on can't squeeze between two.
	shape.radius = RUNG_RADIUS * 2.0
	shape.height = absf(rung_reach)
	var tool := SurfaceTool.new()
	var across := Basis.from_euler(Vector3(PI / 2.0, 0, 0))
	for i in rungs:
		var at := Vector3(0, rung_start + i * rung_spacing - length / 2.0, rung_reach / 2.0)
		tool.append_from(bar, 0, Transform3D(across, at))
		var solid := CollisionShape3D.new()
		solid.shape = shape
		solid.transform = Transform3D(across, at)
		add_child(solid)
		_rung_shapes.append(solid)
	_rung_mesh.mesh = tool.commit()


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


static func _steel_material() -> StandardMaterial3D:
	if _steel == null:
		_steel = StandardMaterial3D.new()
		_steel.albedo_color = ShipKit.COLORS.steel
		_steel.roughness = 0.42
	return _steel


static func _cap_material() -> StandardMaterial3D:
	if _dark == null:
		_dark = StandardMaterial3D.new()
		_dark.albedo_color = ShipKit.COLORS.dark
		_dark.roughness = 0.42
	return _dark
