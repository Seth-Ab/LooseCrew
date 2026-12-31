class_name MossHead
extends SpeciesHead
## Moss, a slug: a broad, blotched head with a long mouth, and an eye on each of two stalks.
## The eyes go where the player looks first and the head follows, and the stalks sway and
## lag behind on springs. The upper lids always hang half shut.

const MESH := "res://assets/crew/moss.res"  # Loaded late: the tool that makes it needs this script.

enum { HEAD }
## The bones of one side, after the head's own.
enum { LOW, HIGH, BALL, UPPER }
const PARTS := 4
const COUNT := 1 + 2 * PARTS

# The left side's: where a stalk starts, where it bends, and the middle of its eye.
const STALK := Vector3(0.07, 0.073, 0.035)
const STALK_BEND := Vector3(0.099, 0.212, 0.064)
const EYE := Vector3(0.145, 0.352, 0.095)
const EYE_SIZE := 0.057

const SKIN := Color("#6a7042")
const DARK_SKIN := Color("#364027")
const PALE_SKIN := Color("#807c57")
const MOUTH := Color("#17150c")
const IRIS := Color("#c79a22")
const EYE_WHITE := Color("#c4baa0")

## How far a stalk bends, and how far an eye turns on it, in radians.
const MAX_BEND := 0.6
const MAX_ROLL := 0.6
## Stalks that are a little out of step look alive.
const STIFFNESS: Array[float] = [95.0, 78.0]
const DAMPING := 0.42
## A stalk bends in two places, so its eye goes only this share of how far it bends.
const BEND_SHARE := 0.72
const LIMP_BEND := 1.1
## How far moving bends them back, in radians per m/s.
const DRAG := 0.09

static var _mesh: ArrayMesh

var _bones := Skeleton3D.new()
var _bend: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _bend_speed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _eyes: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _shut := 0.0
var _time := randf() * 10.0
var _breather: MeshInstance3D
var _talking: MeshInstance3D  # Dark between the lips while it talks.


static func bone(part: int, side: float) -> int:
	return 1 + part + (PARTS if side > 0.0 else 0)


func _init() -> void:
	for i in COUNT:
		_bones.add_bone("b%d" % i)
	for s: float in [-1.0, 1.0]:
		for joint: Array in [[LOW, STALK], [HIGH, STALK_BEND], [BALL, EYE], [UPPER, EYE]]:
			var at := Transform3D(Basis.IDENTITY, SuitRig.on_side(joint[1], s))
			_bones.set_bone_rest(bone(joint[0], s), at)
			_bones.set_bone_pose(bone(joint[0], s), at)
	add_child(_bones)
	var body := MeshInstance3D.new()
	if _mesh == null:
		_mesh = load(MESH)
	body.mesh = _mesh
	body.material_override = skin_material("moss", {"iris": IRIS, "white": EYE_WHITE})
	_bones.add_child(body)
	body.skin = _bones.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")
	_talking = _make_open_mouth()
	add_child(_talking)
	_breather = _make_breather()
	_breather.visible = false
	add_child(_breather)


func set_breather(on: bool) -> void:
	_breather.visible = on


func pose(delta: float, look: Quaternion, speed: Vector3, open: float, limp: bool) -> void:
	_time += delta
	_shut = lerpf(_shut, 1.0 if limp else 0.0, 1.0 - exp(-6.0 * delta))
	var open_mouth := clampf(talk, 0.0, 1.0)
	_talking.visible = open_mouth > 0.06 and not limp
	_talking.scale = Vector3(lerpf(0.8, 1.0, open_mouth), lerpf(0.15, 1.0, open_mouth), 1.0)
	var way := look.get_axis() * wrapf(look.get_angle(), -PI, PI) if look.get_angle() > 0.0001 else Vector3.ZERO
	# Moving forward drags the eyes back: a turn about X.
	var drag := Vector3(-speed.z, 0, speed.x).limit_length(6.0) * DRAG
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var idle := Vector3(0.045 * sin(_time * 0.9 + i * 1.7), 0, 0.05 * sin(_time * 0.7 + i * 2.3))
		var goal := (way * 0.55 + drag + idle).limit_length(MAX_BEND)
		if limp and droop.size() == 2:
			_bend[i] = _bend[i].lerp(droop[i] / BEND_SHARE, 1.0 - exp(-25.0 * delta))
			_bend_speed[i] = Vector3.ZERO
			goal = _bend[i]
		var left := minf(delta, 0.05)
		while left > 0.0:
			var step := minf(left, 0.008)
			_bend_speed[i] += (goal - _bend[i]) * STIFFNESS[i] * step
			_bend_speed[i] *= exp(-2.0 * sqrt(STIFFNESS[i]) * DAMPING * step)
			_bend[i] += _bend_speed[i] * step
			left -= step
		_bend[i] = _bend[i].limit_length(LIMP_BEND)
		var low := _turn(_bend[i] * 0.42)
		var high := _turn(_bend[i])
		var stalk := SuitRig.on_side(STALK, s)
		var bend_at := stalk + low * (SuitRig.on_side(STALK_BEND, s) - stalk)
		var eye_at := bend_at + high * (SuitRig.on_side(EYE, s) - SuitRig.on_side(STALK_BEND, s))
		_bones.set_bone_pose(bone(LOW, s), Transform3D(low, stalk))
		_bones.set_bone_pose(bone(HIGH, s), Transform3D(high, bend_at))
		# The eye looks where the player does, as far as it can roll.
		var rolled := high.get_rotation_quaternion().inverse() * look
		if limp:
			rolled = Quaternion(Vector3.RIGHT, 0.4)
		var far := absf(wrapf(rolled.get_angle(), -PI, PI))
		_eyes[i] = Quaternion.IDENTITY.slerp(rolled, minf(1.0, MAX_ROLL / maxf(far, 0.001)))
		_bones.set_bone_pose(bone(BALL, s), Transform3D(high * Basis(_eyes[i]), eye_at))
		var lid := -0.03 + (0.0 if limp else 0.35 * _eyes[i].get_euler().x)
		lid = lerpf(lid, 0.95, maxf(1.0 - open, _shut))
		_bones.set_bone_pose(bone(UPPER, s), Transform3D(high * Basis(Vector3.RIGHT, lid), eye_at))


func feelers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: float in [-1.0, 1.0]:
		out.append({"base": SuitRig.on_side(STALK, s), "tip": SuitRig.on_side(EYE, s), "size": EYE_SIZE, "bend": LIMP_BEND * BEND_SHARE})
	return out


func gaze() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for s: float in [-1.0, 1.0]:
		out.append(_bones.global_basis * _bones.get_bone_pose(bone(BALL, s)).basis * Vector3.BACK)
	return out


static func _turn(by: Vector3) -> Basis:
	return Basis(by.normalized(), by.length()) if by.length() > 0.0001 else Basis.IDENTITY


static func _make_open_mouth() -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 20
	ball.rings = 10
	var dark := StandardMaterial3D.new()
	dark.albedo_color = MOUTH
	dark.roughness = 0.9
	var made := MeshInstance3D.new()
	made.name = "Talking"
	# As big as when it's wide open, on the long line of the mouth.
	var shape := ArrayMesh.new()
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i] *= Vector3(0.15, 0.05, 0.05)
	arrays[Mesh.ARRAY_VERTEX] = points
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	shape.surface_set_material(0, dark)
	made.mesh = shape
	made.position = Vector3(0, -0.072, 0.193)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


static func _make_breather() -> MeshInstance3D:
	var kit := WornKit.new(5)
	kit.rust = 0.3
	var front := ShipKit.at(0, -0.055, 0.19, Vector3(0.12, 0, 0))
	kit.turned("rubber", [Vector2(0.098, 0.0), Vector2(0.094, 0.028), Vector2(0.066, 0.056), Vector2(0.0, 0.058)],
		front * Transform3D(Basis.from_scale(Vector3(1.0, 0.68, 1.0)), Vector3.ZERO), 0.7, 0.0, 22, true)
	kit.turned("iron", [Vector2(0.036, 0.05), Vector2(0.036, 0.078), Vector2(0.028, 0.084), Vector2(0, 0.084)], front)
	for s: float in [-1.0, 1.0]:
		kit.turned("wire_blue", [Vector2(0.03, 0.0), Vector2(0.034, 0.008), Vector2(0.034, 0.034), Vector2(0.024, 0.042), Vector2(0, 0.042)],
			front * ShipKit.at(s * 0.066, -0.012, 0.026, Vector3(0, s * 0.9, 0)), 0.5, 0.1)
		kit.tube("rubber", 0.009, [Vector3(s * 0.085, -0.03, 0.205), Vector3(s * 0.168, -0.01, 0.1),
			Vector3(s * 0.178, 0.0, -0.02), Vector3(s * 0.12, 0.01, -0.15), Vector3(0, 0.012, -0.187)], Transform3D.IDENTITY, true, 0.8)
	kit.tube("rubber", 0.015, [Vector3(0.09, -0.07, 0.235), Vector3(0.17, -0.12, 0.2), Vector3(0.215, -0.17, 0.08),
		Vector3(0.2, -0.17, -0.08), Vector3(0.12, -0.2, -0.24)], Transform3D.IDENTITY, true, 0.75, 0.0, 10)
	return kit.build("Breather")
