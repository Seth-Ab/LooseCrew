class_name SuitLimp
extends RefCounted
## A body of one of the species with nobody holding it up: how the suit falls, comes to rest
## and drifts while its player is blacked out. SuitFigure makes one from the pose and speed the
## body had, calls tick() every frame and draws what shape() makes of it.
##
## It's a small solver of its own: points at the suit's joints that fall, are pulled back to
## each other and to what a joint allows, and stop at the ship (layer 1). They push nothing,
## and nothing but the ship stops them. Players and items don't see them.
##
## It only looks. Every peer works it out from what it already has, nothing is sent, and
## limbs differ a little between screens. The player's real place still counts: the waist
## stays within ROAM of `middle`, the middle of the player's body.
##
## The limits are in one place, _limb() and the functions beside it. They hold for the points
## loosely and for what's drawn exactly, because shape() puts the suit together from the chest
## outward with the same limits.

## The points. The ones in pairs are the right side's, and the left side's is the next.
enum { WAIST = 0, SHOULDER = 1, HIP = 3, HEAD = 5, ELBOW = 6, WRIST = 8, PALM = 10, KNEE = 12, ANKLE = 14, TOE = 16, PACK = 18, FEELER = 19 }
## How big each is, and how easily it moves (1 / mass).
const SIZES: Array[float] = [0.19, 0.18, 0.18, 0.17, 0.17, 0.17, 0.08, 0.08, 0.075, 0.075, 0.07, 0.07, 0.105, 0.105, 0.1, 0.1, 0.105, 0.105, 0.14]
const LIGHT: Array[float] = [0.3, 0.35, 0.35, 0.3, 0.3, 0.6, 1.0, 1.0, 1.4, 1.4, 3.0, 3.0, 0.7, 0.7, 0.9, 0.9, 2.5, 2.5, 0.8]
## What's between two points and also stops at the ship: [one, other, size].
const BETWEEN: Array[Array] = [[1, 2, 0.18], [1, 6, 0.085], [2, 7, 0.085], [6, 8, 0.08], [7, 9, 0.08], [3, 12, 0.11], [4, 13, 0.11], [12, 14, 0.09], [13, 15, 0.09]]

const GRAVITY := 9.8
## How far the waist gets from the middle of the player to the side, and up and down.
const ROAM := 0.4
const ROAM_UP := 0.35
const ROAM_DOWN := 0.85
## In zero-g the waist is drawn back there softly instead, and this fast the body turns, in
## radians a second.
const HOME_PULL := 6.0
const HOME_DRAG := 3.0
const TUMBLE := 0.75
## And how much hands and feet want to hang half bent, as they do with nobody using them.
const SLACK := 5.0
## Which way someone who stands still tips over, in meters a second.
const NUDGE := 0.7
const MAX_SPEED := 9.0
## Longest step and the times the joints are pulled together in each.
const STEP_S := 1.0 / 85.0
const ROUNDS := 3
const FRICTION := 14.0
## How stiff the joints are, per second.
const RUB := 9.0
## With gravity on, whatever still moves is stilled from the first to the second of these.
const CALM_FROM_S := 0.8
const CALM_BY_S := 1.9
## Below this speed for a moment it's at rest, and costs nothing until something changes.
const REST_SPEED := 0.05
const REST_S := 0.15

# The limits, in radians. How far the hips fold forward and back, turn and tilt under the chest.
const FOLD := 1.0
const ARCH := 0.3
const TWIST := 0.5
const TILT := 0.4
const NOD := 0.85
const NOD_BACK := 0.4
const NOD_SIDE := 0.5
## How far an upper arm goes across the chest and behind the back, as shares of its length.
const ARM_ACROSS := 0.35
const ARM_BACK := 0.35
const THIGH_BACK := 0.35
const THIGH_UP := 2.0
const THIGH_IN := 0.12
const THIGH_OUT := 0.85
const ELBOW_BEND := 2.4
const KNEE_BEND := 2.3
## How far the way an elbow or knee sticks out may be from where it belongs.
const ELBOW_SIDE := 1.0
const KNEE_SIDE := 0.5
const WRIST_BEND := 1.1
## The angle between shin and foot. Upright on the floor it's half of PI.
const FOOT_UP := 1.85
const FOOT_DOWN := 0.65

const HEAD_FAR := 0.178
const PALM_FAR := 0.11
const TOE_FAR := 0.14
const PACK_AT := Vector3(0, 0.12, -0.42)  # From the waist.
## Elbows and hands stay out of the torso, and knees and ankles off each other.
const TORSO := 0.17
const LEGS := 0.17

static var _balls := {}

## Where the points are, in the world.
var points := PackedVector3Array()
var asleep := false
## Seconds since it went limp, and how fast it's still moving, for tests.
var age := 0.0
var fastest := 0.0

var _speeds := PackedVector3Array()
var _sizes: Array[float] = []
var _light: Array[float] = []
var _pack := false
# What hangs off the head: SpeciesHead.feelers().
var _feelers: Array[Dictionary] = []
# For each point, and then each of BETWEEN: the planes it's near, as [point, normal].
var _planes: Array[Array] = []
var _query := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _gravity := true
var _middle := Vector3.ZERO
var _still := 0.0
var _whirl := Vector3.ZERO
var _pack_far: Array[float] = []
var _thigh := SuitRig.HIP_AT.distance_to(SuitRig.KNEE_AT)
var _shin := SuitRig.KNEE_AT.distance_to(SuitRig.ANKLE_AT)
# What _limb() found: which way both halves of a limb point and where its joint sticks out.
var _upper := Vector3.ZERO
var _lower := Vector3.ZERO
var _out := Vector3.ZERO
# What _as_one() found.
var _center := Vector3.ZERO
var _moved := Vector3.ZERO
var _turned := Vector3.ZERO


## Starts from the joints as they're drawn (`at`, one for each point but PACK and the feelers,
## in the world), moving at `velocity`. `seed_` picks the way it tips and turns, the same on
## every peer.
func _init(at: PackedVector3Array, velocity: Vector3, middle: Vector3, gravity: bool, pack: bool, feelers: Array[Dictionary], seed_: int, space: PhysicsDirectSpaceState3D) -> void:
	points = at.duplicate()
	_sizes = SIZES.duplicate()
	_light = LIGHT.duplicate()
	_pack = pack
	_feelers = feelers
	_middle = middle
	_gravity = gravity
	_query.collision_mask = 1
	_ray.collision_mask = 1
	var chest := _chest_turn()
	points.append(points[WAIST] + chest * PACK_AT)
	for to in [SuitRig.on_side(SuitRig.SHOULDER_AT, -1.0), SuitRig.on_side(SuitRig.SHOULDER_AT, 1.0), SuitRig.WAIST]:
		_pack_far.append((SuitRig.WAIST + PACK_AT).distance_to(to))
	var head := _head_turn(chest)
	for feeler in _feelers:
		points.append(points[HEAD] + head * (feeler.tip as Vector3))
		_sizes.append(feeler.size)
		_light.append(8.0)
	for i in points.size() + BETWEEN.size():
		_planes.append([])
	_speeds.resize(points.size())
	# Whatever was through a wall comes back out of it, from the middle outward.
	_pull_out(middle, WAIST, space)
	for link: Array in [[WAIST, SHOULDER], [WAIST, SHOULDER + 1], [WAIST, HIP], [WAIST, HIP + 1], [WAIST, HEAD], [SHOULDER, ELBOW], [ELBOW, WRIST], [WRIST, PALM],
			[HIP, KNEE], [KNEE, ANKLE], [ANKLE, TOE]]:
		_pull_out(points[link[0]], link[1], space)
		if link[0] != WAIST:
			_pull_out(points[link[0] + 1], link[1] + 1, space)
	_find_planes(space)
	for i in 6:
		_solve()
	var way := fmod(absf(float(seed_)) * 2.399963, TAU)
	var tip := Vector3(sin(way), 0, cos(way))
	_whirl = (Vector3.UP * 0.5 + tip).normalized() * TUMBLE
	for i in points.size():
		_speeds[i] = velocity.limit_length(MAX_SPEED)
		if gravity:
			# Higher up it tips faster, and the knees give.
			_speeds[i] += tip * NUDGE * clampf(points[i].y - points[ANKLE].y, 0.0, 1.5)
	if not gravity:
		_spin()


## One frame. `middle` is where the middle of the player's body is.
func tick(delta: float, middle: Vector3, gravity: bool, pack: bool, space: PhysicsDirectSpaceState3D) -> void:
	age += delta
	if gravity != _gravity or pack != _pack or middle.distance_to(_middle) > 0.02:
		asleep = false
		_still = 0.0
		if gravity != _gravity:
			age = 0.0
			if not gravity:
				_spin()
		if pack and not _pack:
			points[PACK] = points[WAIST] + _chest_turn() * PACK_AT
			_speeds[PACK] = _speeds[WAIST]
		_gravity = gravity
		_pack = pack
		_middle = middle
	if asleep or delta < 0.0005:
		return
	_middle = middle
	delta = minf(delta, 0.05)
	_find_planes(space)
	var before := points.duplicate()
	var steps := ceili(delta / STEP_S)
	for i in steps:
		_step(delta / steps)
	_stop_at_walls(before, space)
	if gravity:
		# Joints and floor may go on arguing about a centimeter for ever.
		var move := 1.0 - smoothstep(CALM_FROM_S, CALM_BY_S, age)
		for i in points.size():
			points[i] = before[i].lerp(points[i], move)
	fastest = 0.0
	for i in FEELER:
		if i != PACK or _pack:
			fastest = maxf(fastest, points[i].distance_to(before[i]) / delta)
	_still = _still + delta if gravity and fastest < REST_SPEED else 0.0
	if _still > REST_S:
		asleep = true
		_speeds.fill(Vector3.ZERO)


## How the suit is drawn: {"chest", "hips": their turns, "waist": a place, "head": its turn,
## "arms", "legs": one for each side, right first, and "feelers": how far each is bent, as an
## axis times an angle in the head's space}. An arm or leg is {"root", "joint", "end", "out":
## where the joint sticks out to, "way": where the hand or the toes point}. All in the world.
func shape() -> Dictionary:
	var chest := _chest_turn()
	var hips := _hips_under(chest, _hips_turn())
	var waist := points[WAIST]
	var neck := waist + chest * (SuitRig.NECK - SuitRig.WAIST)
	var head := chest * _nod(chest, points[HEAD] - neck)
	var out := {"chest": chest, "hips": hips, "waist": waist, "head": head, "arms": [], "legs": [], "feelers": []}
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var arm := _put_together(chest, s, true, waist + chest * (SuitRig.on_side(SuitRig.SHOULDER_AT, s) - SuitRig.WAIST), ELBOW + i, WRIST + i)
		arm.way = _off(arm.end, _within(points[PALM + i] - points[WRIST + i], _lower, WRIST_BEND), PALM + i, PALM_FAR)
		out.arms.append(arm)
		var leg := _put_together(hips, s, false, waist + hips * (SuitRig.on_side(SuitRig.HIP_AT, s) - SuitRig.WAIST), KNEE + i, ANKLE + i)
		leg.way = _off(leg.end, _foot(points[TOE + i] - points[ANKLE + i]), TOE + i, TOE_FAR)
		out.legs.append(leg)
	for i in _feelers.size():
		var rest: Vector3 = (_feelers[i].tip - _feelers[i].base).normalized()
		var way := _within(head.inverse() * (points[FEELER + i] - points[HEAD]) - (_feelers[i].base as Vector3), rest, _feelers[i].bend)
		var axis := rest.cross(way)
		out.feelers.append(axis.normalized() * rest.angle_to(way) if axis.length() > 0.001 else Vector3.ZERO)
	return out


## An arm or leg from its `root` through the points `mid` and `tip`, within the limits. If that
## leaves its end in something the point is outside of, it's bent out of there.
func _put_together(on: Basis, s: float, arm: bool, root: Vector3, mid: int, tip: int) -> Dictionary:
	var first := SuitRig.UPPER_LENGTH if arm else _thigh
	var second := SuitRig.FORE_LENGTH if arm else _shin
	_limb(on, s, arm, points[mid] - root, points[tip] - points[mid])
	var joint := root + _upper * first
	var end := _clear_of(joint + _lower * second, tip)
	if end != joint + _lower * second:
		end = root + (end - root).limit_length((first + second) * 0.999)
		joint = SuitFigure.joint_between(root, end, first, second, _out, Vector3.BACK)
		_limb(on, s, arm, joint - root, end - joint)
		joint = root + _upper * first
		end = joint + _lower * second
	return {"root": root, "joint": joint, "end": end, "out": _out}


func _clear_of(end: Vector3, i: int) -> Vector3:
	for plane: Array in _planes[i]:
		var deep := _sizes[i] * 0.8 - (end - (plane[0] as Vector3)).dot(plane[1])
		if deep > 0.0:
			end += plane[1] * deep
	return end


## The same for the way a hand or the toes point.
func _off(end: Vector3, way: Vector3, i: int, far: float) -> Vector3:
	var tip := end + way * far
	for plane: Array in _planes[i]:
		var deep := _sizes[i] * 0.8 - (tip - (plane[0] as Vector3)).dot(plane[1])
		if deep > 0.0:
			tip += plane[1] * deep
	return end.direction_to(tip)


# --- The limits ----------------------------------------------------------------------------

func _chest_turn() -> Basis:
	return _frame(points[SHOULDER + 1] - points[SHOULDER], (points[SHOULDER] + points[SHOULDER + 1]) * 0.5 - points[WAIST])


func _hips_turn() -> Basis:
	return _frame(points[HIP + 1] - points[HIP], points[WAIST] - (points[HIP] + points[HIP + 1]) * 0.5)


## A turn whose Y is `up` and whose X is as near `left` as that lets it.
static func _frame(left: Vector3, up: Vector3) -> Basis:
	var y := up.normalized()
	var x := left.slide(y).normalized()
	return Basis(x, y, x.cross(y))


## The hips' turn, as far as the waist lets them turn under the chest.
static func _hips_under(chest: Basis, hips: Basis) -> Basis:
	var by := (chest.transposed() * hips).get_euler(EULER_ORDER_XYZ)
	return chest * Basis.from_euler(Vector3(clampf(by.x, -FOLD, ARCH), clampf(by.y, -TWIST, TWIST), clampf(by.z, -TILT, TILT)), EULER_ORDER_XYZ)


## How the head turns on the neck, in the chest's space, when its middle is `way` from there.
static func _nod(chest: Basis, way: Vector3) -> Basis:
	var local := (chest.transposed() * way).normalized()
	var side := clampf(asin(clampf(-local.x, -1.0, 1.0)), -NOD_SIDE, NOD_SIDE)
	return Basis(Vector3.RIGHT, clampf(atan2(local.z, local.y), -NOD_BACK, NOD)) * Basis(Vector3.BACK, side)


func _head_turn(chest: Basis) -> Basis:
	return chest * _nod(chest, points[HEAD] - points[WAIST] - chest * (SuitRig.NECK - SuitRig.WAIST))


## `way`, or what's nearest to it within `most` radians of `axis`.
static func _within(way: Vector3, axis: Vector3, most: float) -> Vector3:
	way = way.normalized()
	var angle := axis.angle_to(way)
	if angle <= most:
		return way if way != Vector3.ZERO else axis
	var turn := axis.cross(way)
	return axis.rotated(turn.normalized(), most) if turn.length() > 0.001 else axis


## Works out how an arm or a leg may be that wants to go along `first` and then `second`, on
## the chest or the hips (`on`): _upper, _lower and _out.
func _limb(on: Basis, s: float, arm: bool, first: Vector3, second: Vector3) -> void:
	var back := on.transposed()
	var u := (back * first).normalized()
	var pole: Vector3
	if arm:
		# Not far across the chest or behind the back.
		if u.x * s < -ARM_ACROSS or u.z < -ARM_BACK:
			u = Vector3(maxf(u.x * s, -ARM_ACROSS) * s, u.y, maxf(u.z, -ARM_BACK)).normalized()
		pole = Vector3(s * 0.6, -0.4, -0.7) + Vector3(s * 0.5, 0, 0.9) * smoothstep(0.35, 0.95, u.y)
	else:
		var out := asin(clampf(u.x * s, -1.0, 1.0))
		var up := atan2(u.z, -u.y)
		if up < -2.4:
			up = THIGH_UP
		if out < -THIGH_IN or out > THIGH_OUT or up < -THIGH_BACK or up > THIGH_UP:
			out = clampf(out, -THIGH_IN, THIGH_OUT)
			up = clampf(up, -THIGH_BACK, THIGH_UP)
			u = Vector3(sin(out) * s, -cos(up) * cos(out), sin(up) * cos(out))
		pole = Vector3(s * 0.14, 0.7 * maxf(u.z, 0.0), 1.0)
	pole = pole.normalized().slide(u)
	var clear := pole.length()
	pole = pole / clear if clear > 0.001 else u.cross(Vector3.RIGHT).normalized()
	var f := (back * second).normalized()
	var along := u.dot(f)
	var side := f - u * along
	var bent := side.length()
	# The joint sticks out to the other side of where the lower half goes.
	var q := -side / bent if bent > 0.001 else pole
	var off := pole.signed_angle_to(q, u)
	var most := lerpf(PI, ELBOW_SIDE if arm else KNEE_SIDE, smoothstep(0.1, 0.45, clear))
	if absf(off) > most:
		# Bent the wrong way it's straight, not bent as much the right way.
		bent *= maxf(cos(absf(off) - most), 0.0)
		q = pole.rotated(u, signf(off) * most)
	var angle := minf(atan2(bent, along), ELBOW_BEND if arm else KNEE_BEND)
	f = u * cos(angle) - q * sin(angle)
	_upper = on * u
	_lower = on * f
	_out = on * (q if angle < 0.05 else (u - f).normalized())


## Where the toes of the leg _limb() was last asked about may point.
func _foot(way: Vector3) -> Vector3:
	var front := _out.slide(_lower)
	front = front.normalized() if front.length() > 0.01 else _lower.cross(Vector3.RIGHT).normalized()
	var across := _lower.cross(front)
	way = way.normalized()
	var angle := clampf(atan2(way.dot(front), way.dot(_lower)), FOOT_DOWN, FOOT_UP)
	return (_lower * cos(angle) + front * sin(angle) + across * clampf(way.dot(across), -0.3, 0.3)).normalized()


# --- The solver ----------------------------------------------------------------------------

func _step(dt: float) -> void:
	var from := points.duplicate()
	var hold := 0.25
	if _gravity:
		hold += 8.0 * smoothstep(CALM_FROM_S, CALM_BY_S, age)
	var keep := exp(-hold * dt)
	_rub(dt)
	var pull := Vector3.DOWN * GRAVITY
	if not _gravity:
		pull = (_middle + Vector3.UP * 0.1 - points[WAIST]) * HOME_PULL - _speeds[WAIST] * HOME_DRAG
	for i in points.size():
		_speeds[i] = (_speeds[i] + pull * dt) * keep
	if not _gravity:
		_hang(dt)
	for i in points.size():
		points[i] += _speeds[i] * dt
	for i in ROUNDS:
		_solve()
	var grip := (FRICTION if _gravity else 1.0) * dt
	for i in points.size():
		var speed := ((points[i] - from[i]) / dt).limit_length(MAX_SPEED)
		for plane: Array in _planes[i]:
			var normal: Vector3 = plane[1]
			if (points[i] - (plane[0] as Vector3)).dot(normal) < _sizes[i] + 0.004:
				# Being pushed out of something isn't a jump off it.
				var off := speed.dot(normal)
				speed = speed.slide(normal)
				speed = speed.move_toward(Vector3.ZERO, grip) + normal * minf(off, 0.3)
		_speeds[i] = speed


## Zero-g: how hands and feet hang.
func _hang(dt: float) -> void:
	var chest := _chest_turn()
	var hips := _hips_turn()
	var pose: Dictionary = SuitFigure.POSES.out
	for i in 2:
		var hand: Vector3 = points[WAIST] + chest * (pose[SuitFigure.HANDS[i]] - SuitRig.WAIST)
		var foot: Vector3 = points[WAIST] + hips * (pose[SuitFigure.FEET[i]] - SuitRig.WAIST)
		_speeds[WRIST + i] += (hand - points[WRIST + i]) * SLACK * dt
		_speeds[ANKLE + i] += (foot - points[ANKLE + i]) * SLACK * dt
	var head := _head_turn(chest)
	for i in _feelers.size():
		_speeds[FEELER + i] += (points[HEAD] + head * (_feelers[i].tip as Vector3) - points[FEELER + i]) * SLACK * dt


## Sets the whole body turning about its waist.
func _spin() -> void:
	for i in points.size():
		_speeds[i] += _whirl.cross(points[i] - points[WAIST])


## Pulls the points together once.
func _solve() -> void:
	var from := points.duplicate()
	# The two halves of the torso keep their shape, and the waist bends only so far.
	var chest := _chest_turn()
	var hips := _hips_turn()
	var allowed := _hips_under(chest, hips)
	var turn := (allowed * hips.transposed()).get_rotation_quaternion()
	if absf(turn.w) < 0.99999:
		var half := Quaternion.IDENTITY.slerp(turn, 0.5)
		hips = Basis(half) * hips
		chest = Basis(half.inverse()) * chest
	_keep_shape(chest, SHOULDER, SuitRig.SHOULDER_AT)
	_keep_shape(hips, HIP, SuitRig.HIP_AT)
	if _pack:
		_apart(PACK, SHOULDER, _pack_far[0], _pack_far[0])
		_apart(PACK, SHOULDER + 1, _pack_far[1], _pack_far[1])
		_apart(PACK, WAIST, _pack_far[2], _pack_far[2])
	else:
		points[PACK] = points[WAIST] + chest * PACK_AT

	var neck := points[WAIST] + chest * (SuitRig.NECK - SuitRig.WAIST)
	var nod := chest * _nod(chest, points[HEAD] - neck)
	var short := neck + nod.y * HEAD_FAR - points[HEAD]
	points[HEAD] += short * 0.7
	points[SHOULDER] -= short * 0.15
	points[SHOULDER + 1] -= short * 0.15
	for i in _feelers.size():
		var base: Vector3 = _feelers[i].base
		var rest: Vector3 = _feelers[i].tip - base
		var way := _within(nod.transposed() * (points[FEELER + i] - points[HEAD]) - base, rest.normalized(), _feelers[i].bend)
		var goal := points[HEAD] + nod * (base + way * rest.length())
		points[HEAD] -= (goal - points[FEELER + i]) * 0.05
		points[FEELER + i] = goal

	var top := (points[SHOULDER] + points[SHOULDER + 1]) * 0.5
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_limb(chest, s, true, points[ELBOW + i] - points[SHOULDER + i], points[WRIST + i] - points[ELBOW + i])
		_toward(SHOULDER + i, ELBOW + i, _upper * SuitRig.UPPER_LENGTH)
		_toward(ELBOW + i, WRIST + i, _lower * SuitRig.FORE_LENGTH)
		_toward(WRIST + i, PALM + i, _within(points[PALM + i] - points[WRIST + i], _lower, WRIST_BEND) * PALM_FAR)
		_limb(hips, s, false, points[KNEE + i] - points[HIP + i], points[ANKLE + i] - points[KNEE + i])
		_toward(HIP + i, KNEE + i, _upper * _thigh)
		_toward(KNEE + i, ANKLE + i, _lower * _shin)
		_toward(ANKLE + i, TOE + i, _foot(points[TOE + i] - points[ANKLE + i]) * TOE_FAR)
		for part: int in [ELBOW + i, WRIST + i, PALM + i]:
			var inside := points[part] - Geometry3D.get_closest_point_to_segment(points[part], points[WAIST], top)
			var far := inside.length()
			if far < TORSO + _sizes[part] and far > 0.001:
				points[part] += inside / far * (TORSO + _sizes[part] - far)
	_apart(KNEE, KNEE + 1, LEGS, INF)
	_apart(ANKLE, ANKLE + 1, LEGS, INF)

	_undo_push(from)

	# Never far from the player.
	var off := points[WAIST] - _middle
	var side := Vector3(off.x, 0, off.z).limit_length(ROAM)
	var back := side + Vector3.UP * clampf(off.y, -ROAM_DOWN, ROAM_UP) - off
	if back != Vector3.ZERO:
		for i in HEAD + 1:
			points[i] += back

	for i in points.size():
		for plane: Array in _planes[i]:
			var deep: float = _sizes[i] - (points[i] - (plane[0] as Vector3)).dot(plane[1])
			if deep > 0.0:
				points[i] += plane[1] * deep
	for k in BETWEEN.size():
		var a: int = BETWEEN[k][0]
		var b: int = BETWEEN[k][1]
		for plane: Array in _planes[points.size() + k]:
			var deep: float = BETWEEN[k][2] - ((points[a] + points[b]) * 0.5 - (plane[0] as Vector3)).dot(plane[1])
			if deep > 0.0:
				points[a] += plane[1] * deep
				points[b] += plane[1] * deep


## A body can't push or turn itself, but limits that move only one of two parts would do it,
## and it would never lie still. So this takes out whatever moved or turned all of it.
func _undo_push(from: PackedVector3Array) -> void:
	var moves := points.duplicate()
	for i in points.size():
		moves[i] -= from[i]
	_as_one(from, moves)
	for i in points.size():
		points[i] -= _moved + _turned.cross(from[i] - _center)


## Joints that nobody uses still rub: every part is drawn to moving as all of the body does.
func _rub(dt: float) -> void:
	_as_one(points, _speeds)
	var share := 1.0 - exp(-RUB * dt)
	var turn := _turned if _gravity else _turned.limit_length(TUMBLE * 1.5)
	for i in points.size():
		_speeds[i] = _speeds[i].lerp(_moved + turn.cross(points[i] - _center), share) + (turn - _turned).cross(points[i] - _center) * (1.0 - share)


## Finds how all of the points move as one: _moved, and _turned about their _center.
func _as_one(at: PackedVector3Array, moves: PackedVector3Array) -> void:
	var mass := 0.0
	_center = Vector3.ZERO
	_moved = Vector3.ZERO
	for i in at.size():
		if i != PACK or _pack:
			var m := 1.0 / _light[i]
			mass += m
			_center += at[i] * m
			_moved += moves[i] * m
	_center /= mass
	_moved /= mass
	_turned = Vector3.ZERO
	var x := Vector3.ZERO
	var y := Vector3.ZERO
	var z := Vector3.ZERO
	for i in at.size():
		if i != PACK or _pack:
			var m := 1.0 / _light[i]
			var out := at[i] - _center
			_turned += out.cross(moves[i] - _moved) * m
			# The inertia, a column at a time.
			var far := out.length_squared()
			x += (Vector3(far, 0, 0) - out * out.x) * m
			y += (Vector3(0, far, 0) - out * out.y) * m
			z += (Vector3(0, 0, far) - out * out.z) * m
	_turned = Basis(x, y, z).inverse() * _turned


## Puts the waist and a pair of points back where they belong to each other.
func _keep_shape(turn: Basis, pair: int, at: Vector3) -> void:
	var right := turn * (SuitRig.on_side(at, -1.0) - SuitRig.WAIST)
	var left := turn * (SuitRig.on_side(at, 1.0) - SuitRig.WAIST)
	var middle := (points[WAIST] + points[pair] + points[pair + 1] - right - left) / 3.0
	points[WAIST] = middle
	points[pair] = middle + right
	points[pair + 1] = middle + left


## Pulls two points together that should be `by` apart, the lighter one more.
func _toward(one: int, other: int, by: Vector3) -> void:
	var short := points[one] + by - points[other]
	var share := _light[other] / (_light[one] + _light[other])
	points[other] += short * share
	points[one] -= short * (1.0 - share)


func _apart(one: int, other: int, least: float, most: float) -> void:
	var way := points[other] - points[one]
	var far := way.length()
	if far > 0.001 and (far < least or far > most):
		_toward(one, other, way / far * clampf(far, least, most))


# --- The ship ------------------------------------------------------------------------------

## Finds what each point is near. One is found at a time, so in a corner the others are
## remembered from the frames before, for as long as the point hasn't moved along them.
func _find_planes(space: PhysicsDirectSpaceState3D) -> void:
	for i in _planes.size():
		var between := i - points.size()
		if i == PACK and not _pack:
			_planes[i].clear()
			continue
		var at := points[i] if between < 0 else (points[BETWEEN[between][0]] + points[BETWEEN[between][1]]) * 0.5
		var size: float = _sizes[i] if between < 0 else BETWEEN[between][2]
		var near: Array = _planes[i]
		for k in range(near.size() - 1, -1, -1):
			var from: Vector3 = at - near[k][0]
			if from.slide(near[k][1]).length() > 0.1 or from.length() > size + 0.3:
				near.remove_at(k)
		_query.shape = _ball(size + 0.05)
		_query.transform = Transform3D(Basis.IDENTITY, at)
		var hit := space.get_rest_info(_query)
		if hit.is_empty():
			continue
		var out: Vector3 = at - hit.point
		var normal: Vector3 = out.normalized() if out.length() > 0.01 else hit.normal
		if normal.dot(hit.normal) < 0.0:
			normal = hit.normal
		for k in range(near.size() - 1, -1, -1):
			if (near[k][1] as Vector3).dot(normal) > 0.8:
				near.remove_at(k)
		near.append([hit.point, normal])
		if near.size() > 3:
			near.remove_at(0)


## Whatever moved so far in this frame that it could be through something, isn't.
func _stop_at_walls(before: PackedVector3Array, space: PhysicsDirectSpaceState3D) -> void:
	for i in points.size():
		if (i != PACK or _pack) and before[i].distance_to(points[i]) > _sizes[i] * 0.4:
			_pull_out(before[i], i, space)


## Puts a point that's behind something, as seen from `from`, in front of it.
func _pull_out(from: Vector3, i: int, space: PhysicsDirectSpaceState3D) -> void:
	var way := points[i] - from
	if way.length() < 0.001:
		return
	_ray.from = from
	_ray.to = points[i] + way.normalized() * _sizes[i] * 0.5
	var hit := space.intersect_ray(_ray)
	if hit.is_empty() or hit.normal == Vector3.ZERO:
		return
	points[i] = hit.position + hit.normal * _sizes[i]
	_speeds[i] = _speeds[i].slide(hit.normal)
	_planes[i].append([hit.position, hit.normal])


static func _ball(size: float) -> SphereShape3D:
	var key := roundi(size * 1000.0)
	if not _balls.has(key):
		_balls[key] = SphereShape3D.new()
		_balls[key].radius = size
	return _balls[key]
