class_name SuitRig
extends RefCounted
## The bones of the padded work suit every species wears, at rest: standing with the arms
## out to the sides, facing +Z, feet at the origin. tools/make_crew_meshes.gd shapes the
## suit round them and SuitFigure poses it, so a changed joint means making the mesh again.
##
## No bone has a parent: SuitFigure works out where each one goes in the body's own space.
## The shoulder, elbow, hip and knee are bones of their own that turn half as far as what
## they join, which keeps the cloth round where it bends.
##
## A limb's bones point along their local -Y. An elbow or knee bends toward its bones'
## local -Z, round X. In a hand, fingers point along -Y and the palm faces +Z.

enum { HIPS, CHEST }
## The bones of one side, after those two: `bone(part, side)`.
enum { SHOULDER, UPPER, ELBOW, FORE, HAND, FINGERS, TIPS, THUMB, HIP, THIGH, KNEE, SHIN, FOOT }
const PARTS := 13
const COUNT := 2 + 2 * PARTS

const NECK := Vector3(0, 1.46, 0)
const WAIST := Vector3(0, 1.08, 0)
# These are the left side's. The right side's X is negative.
const SHOULDER_AT := Vector3(0.205, 1.385, -0.005)
const HIP_AT := Vector3(0.1, 0.93, 0.0)
const KNEE_AT := Vector3(0.122, 0.5, 0.012)
const ANKLE_AT := Vector3(0.14, 0.1, -0.005)
const ARM_OUT := deg_to_rad(36.0)
const UPPER_LENGTH := 0.3
const FORE_LENGTH := 0.29

# In a hand's own space.
const KNUCKLES := Vector3(0, -0.1, 0.004)
const FINGER_JOINT := Vector3(0, -0.149, 0.006)
const THUMB_AT := Vector3(0.036, -0.03, 0.014)  # The left hand's.
## The middle of a rail in the fist, and of what the flat palm lies on.
const FIST := Vector3(0, -0.088, 0.066)
const PALM := Vector3(0, -0.072, 0.036)


static func bone(part: int, side: float) -> int:
	return 2 + part + (PARTS if side > 0.0 else 0)


static func on_side(at: Vector3, side: float) -> Vector3:
	return Vector3(at.x * side, at.y, at.z)


static func arm_direction(side: float) -> Vector3:
	return Vector3(side * sin(ARM_OUT), -cos(ARM_OUT), 0)


static func elbow(side: float) -> Vector3:
	return on_side(SHOULDER_AT, side) + arm_direction(side) * UPPER_LENGTH


static func wrist(side: float) -> Vector3:
	return elbow(side) + arm_direction(side) * FORE_LENGTH


## The turn of a limb's bone that points along `way`, whose joint sticks out toward `pole`.
static func limb_basis(way: Vector3, pole: Vector3) -> Basis:
	var y := -way.normalized()
	var x := pole.cross(way).normalized()
	return Basis(x, y, x.cross(y))


## The turn of a hand whose fingers point along `fingers` and whose palm faces `palm`.
static func hand_basis(fingers: Vector3, palm: Vector3) -> Basis:
	var y := -fingers.normalized()
	var x := y.cross(palm).normalized()
	return Basis(x, y, x.cross(y))


## Where every bone is at rest.
static func rest() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	out.resize(COUNT)
	out[HIPS] = Transform3D(Basis.IDENTITY, WAIST)
	out[CHEST] = Transform3D(Basis.IDENTITY, NECK)
	for s: float in [-1.0, 1.0]:
		var way := arm_direction(s)
		var arm := limb_basis(way, Vector3.FORWARD)
		out[bone(SHOULDER, s)] = Transform3D(Basis.IDENTITY, on_side(SHOULDER_AT, s))
		out[bone(UPPER, s)] = Transform3D(arm, on_side(SHOULDER_AT, s))
		out[bone(ELBOW, s)] = Transform3D(arm, elbow(s))
		out[bone(FORE, s)] = Transform3D(arm, elbow(s))
		var hand := Transform3D(hand_basis(way, Vector3(-s, 0, 0)), wrist(s))
		out[bone(HAND, s)] = hand
		out[bone(FINGERS, s)] = hand * Transform3D(Basis.IDENTITY, KNUCKLES)
		out[bone(TIPS, s)] = hand * Transform3D(Basis.IDENTITY, FINGER_JOINT)
		out[bone(THUMB, s)] = hand * Transform3D(Basis.IDENTITY, on_side(THUMB_AT, s))
		var hip := on_side(HIP_AT, s)
		var knee := on_side(KNEE_AT, s)
		var ankle := on_side(ANKLE_AT, s)
		var thigh := limb_basis(knee - hip, Vector3.BACK)
		var shin := limb_basis(ankle - knee, Vector3.BACK)
		out[bone(HIP, s)] = Transform3D(Basis.IDENTITY, hip)
		out[bone(THIGH, s)] = Transform3D(thigh, hip)
		out[bone(KNEE, s)] = Transform3D(thigh.slerp(shin, 0.5), knee)
		out[bone(SHIN, s)] = Transform3D(shin, knee)
		out[bone(FOOT, s)] = Transform3D(Basis.IDENTITY, ankle)
	return out


## How much each bone moves a point of the suit at rest, as {bone: share}. `arm` is how much
## of the point belongs to the arm on its side and not to the chest, 0 to 1.
static func weights(at: Vector3, arm := 0.0) -> Dictionary:
	var chest := smoothstep(1.0, 1.16, at.y)
	var out := {HIPS: 1.0 - chest, CHEST: chest}
	var s := signf(at.x) if at.x != 0.0 else 1.0
	if arm > 0.0:
		var along := (at - on_side(SHOULDER_AT, s)).dot(arm_direction(s))
		_shift(out, bone(SHOULDER, s), arm * smoothstep(-0.07, 0.02, along))
		_shift(out, bone(UPPER, s), arm * smoothstep(0.02, 0.13, along))
		_shift(out, bone(ELBOW, s), arm * smoothstep(UPPER_LENGTH - 0.09, UPPER_LENGTH - 0.01, along))
		_shift(out, bone(FORE, s), arm * smoothstep(UPPER_LENGTH + 0.01, UPPER_LENGTH + 0.09, along))
	elif at.y < 1.0:
		# Between the legs, each takes its share.
		var mine := 0.5 + 0.5 * smoothstep(0.0, 0.035, absf(at.x))
		for side: float in [s, -s]:
			var share := mine if side == s else 1.0 - mine
			var down := HIP_AT.y - at.y
			var leg := smoothstep(-0.06, 0.05, down)
			if share <= 0.0 or leg <= 0.0:
				continue
			var part := {HIPS: 1.0}
			_shift(part, bone(HIP, side), leg)
			_shift(part, bone(THIGH, side), smoothstep(0.04, 0.17, down))
			_shift(part, bone(KNEE, side), smoothstep(0.33, 0.42, down))
			_shift(part, bone(SHIN, side), smoothstep(0.44, 0.53, down))
			if side == s:
				out[HIPS] = 0.0
				out[CHEST] = 0.0
			for id: int in part:
				out[id] = out.get(id, 0.0) + part[id] * share
	return out


## Moves `share` of all the weight to `to`.
static func _shift(all: Dictionary, to: int, share: float) -> void:
	for id: int in all:
		all[id] *= 1.0 - share
	all[to] = all.get(to, 0.0) + share
