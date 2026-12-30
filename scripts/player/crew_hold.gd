class_name CrewHold
extends RefCounted
## How a crewmate of one of the species holds on to the ship and moves along it. Player has
## one, tells it each frame what's held and where, and it tells the body (CrewBody) where
## the hands and feet go and how the rest hangs from them.
##
## Along a rail or a ladder one arm does the work: it reaches ahead, grabs, and pulls the
## body up to and past its fist. A closed fist stays where it is on the rail. Then the same
## arm lets go and reaches again. Its steps follow from the distance covered, so they keep
## time with any speed, and only the short reach runs by the clock. Whoever stops ends with
## the hand exactly on the grip point. With gravity on, the feet step from rung to rung.
## Where the grip is on the hidden rail down a ladder's middle, there's nothing to see at that
## point, so the hand takes the nearest rung instead, or an upright above the last one.
##
## Only looks, worked out on each peer from what's already replicated and the rail itself:
## nothing is sent for it, and nothing here moves the player.

## The working hand's reach: how long it takes at a crawl and at full speed.
const REACH_SLOW_S := 0.26
const REACH_FAST_S := 0.14
const FULL_SPEED := 3.0
## The fist goes from this far ahead of the shoulder to as far behind it, or less on a rail
## that's further away.
const SPAN := 0.45
## How far from the shoulder a fist gets with the chest's help, and one that only steadies.
const FAR_ARM := 0.93
const EASY_ARM := 0.76
## Each hand is this far beside a rung's middle, and changes its mind about which at this speed.
const ON_RUNG_BESIDE := 0.1
const RUNG_SPEED := 8.0
## How far a reaching hand comes off the rail.
const LIFT := 0.09
## Faster than this along the rail is moving, and slower than the other is standing still.
const MOVING := 0.25
const STILL := 0.1
## How long to stand still before the hand goes to the grip point, and the other one helps.
const SETTLE_S := 0.06
const STEADY_S := 0.3
## Nearer than this to its grip point, a resting fist stays where it is.
const CLOSE := 0.012
const TOUCH := 0.004
## A hand that pushes off stays on at most this long, while the arm straightens.
const PUSH_S := 0.3
const PUSH_SPEED := 1.0
## Where each hold is seen from: the direction from here to the grip decides the pose.
const CHEST := Vector3(0, 1.35, 0)
## How far a boot's ankle is above and behind the rung it stands on, how high above the feet
## the body's rungs are, and how far a leg gets.
const ON_RUNG := 0.126
const INSTEP := 0.05
const STEP_HIGH := 0.36
const LEG := 0.93

## The hand that holds on, or "" with nothing held.
var hand := &""
## Whether its fist is closed on the ship. Where it is then: it doesn't move along a rail.
var closed := false
var fist := Vector3.ZERO
## Meters per second along the rail, by its axis.
var speed := 0.0
## The rail it holds, or null, and the upright with the rungs of the ladder it's part of.
var rail: GripRail
var ladder: GripRail

var _wall := {}
var _asked := Vector3.INF
var _base := Vector3.ZERO
var _way := 1.0
var _left_is := 1.0  # Which way along the ladder's Z the body's left is.
var _quiet := 0.0
var _part := 1.0
var _reach_s := REACH_SLOW_S
var _reach_way := 1.0
var _from := Vector3.ZERO
var _place := Vector3.ZERO
var _land := Vector3.ZERO
var _steady: Variant = null
var _asked_steady := false
var _push_left := 0.0
var _push_far := 0.0
var _flow := Vector3.ZERO
var _last := Vector3.INF
var _weight := 0.0


## Holds on for this frame. `point` is the replicated grip point, `shift` how far the body is
## drawn from the place that came with it, and `busy` whether the right hand is.
func hold(body: CrewBody, delta: float, point: Vector3, shift: Vector3, busy: bool, gravity: bool) -> void:
	_find(body, point)
	var base := rail.closest_point(point + shift) if rail else point
	if ladder and hand == &"":
		_left_is = 1.0 if ladder.global_basis.z.dot(body.global_basis.x) > 0.0 else -1.0
	_follow(body, delta)
	if hand == &"" or base.distance_to(_base) > 1.0:
		_start(body, base, busy)
	elif busy and hand == &"hand_r":
		hand = &"hand_l"
		_reach(body.limb_position(hand))
	var place := base
	var along := Vector3.UP
	if rail:
		along = rail.axis(base)
		_measure(base, along, delta)
		place = _slide(body, base, along, delta, busy)
	else:
		speed = 0.0
		_quiet += delta
		fist = base
		closed = body.figure.hands[hand].missed < TOUCH
	_base = base
	body.reach[hand] = place
	body.holds[hand] = {"along": _runs(place)} if rail else _wall.duplicate()
	if rail:
		body.holds[hand].loose = 0.0 if closed or _part > 0.7 and _part < 1.0 else 1.0
		_steady_body(body, base, along, busy)
	_push_left = PUSH_S
	_push_far = 0.0
	_weight = move_toward(_weight, 1.0 if gravity else 0.0, delta * 4.0)
	var climbing := gravity and rail != null and _step(body, along)
	_hang(body, base, climbing)


## Not holding on: the hand that just pushed off stays until the arm is straight.
func let_go(body: CrewBody, delta: float, velocity: Vector3, gravity: bool) -> void:
	_follow(body, delta)
	if hand == &"":
		return
	_push_left -= delta
	var far := _shoulder(body, hand).distance_to(fist)
	if gravity or not closed or _push_left <= 0.0 or velocity.length() < PUSH_SPEED \
			or far > SuitFigure.ARM + SuitFigure.SHRUG or far < _push_far - 0.01:
		hand = &""
		closed = false
		return
	_push_far = far
	body.reach[hand] = fist
	body.holds[hand] = {"along": _runs(fist)} if is_instance_valid(rail) else _wall.duplicate()
	if is_instance_valid(rail):
		body.holds[hand].loose = 1.0 - _push_left / PUSH_S


## Forgets what was held, as for someone who blacks out.
func drop() -> void:
	hand = &""
	closed = false
	_last = Vector3.INF
	_flow = Vector3.ZERO


## What's at the grip point. The rail stays the same for as long as the point is on it.
func _find(body: CrewBody, point: Vector3) -> void:
	if not is_instance_valid(rail):
		rail = null
	if not is_instance_valid(ladder):
		ladder = null
	if rail and rail.closest_point(point).distance_to(point) < 0.03:
		return
	if rail == null and hand != &"" and point.distance_to(_asked) < 0.001:
		return
	_asked = point
	_wall = CrewGrip.on_ship(body.get_world_3d(), body.to_global(CrewBody.EYES), point)
	var found: GripRail = _wall.get("rail")
	ladder = _wall.get("ladder")
	if found != rail:
		rail = found
		hand = &""


func _start(body: CrewBody, base: Vector3, busy: bool) -> void:
	# The nearer hand, or the free one.
	hand = &"hand_r" if body.to_local(base).x < 0.0 and not busy else &"hand_l"
	closed = false
	_part = 1.0
	_base = base
	_land = _spot(base, _side(hand)) if rail else base
	speed = 0.0
	_quiet = 0.0
	_steady = null
	_asked_steady = false


## Holds this rail from now on, for a scene that knows it without asking the physics.
func take(on: GripRail, of: GripRail) -> void:
	rail = on
	ladder = of


func _measure(base: Vector3, along: Vector3, delta: float) -> void:
	if delta > 0.0:
		speed = lerpf(speed, (base - _base).dot(along) / delta, 1.0 - exp(-14.0 * delta))
	if absf(speed) > MOVING:
		_way = signf(speed)
	_quiet = _quiet + delta if absf(speed) < STILL else 0.0
	if absf(speed) > MOVING:
		_steady = null
		_asked_steady = false


## Where the working hand is on or over the rail.
func _slide(body: CrewBody, base: Vector3, along: Vector3, delta: float, busy: bool) -> Vector3:
	var moving := absf(speed) > MOVING
	var way := along * _way
	var shoulder := _shoulder(body, hand)
	var missed: float = body.figure.hands[hand].missed
	if closed:
		var land := _landing(base, way, shoulder, 0.0)
		var off := fist.distance_to(_spot(base, _side(hand)))
		var behind := (fist - shoulder).dot(way) < 0.0
		var done := behind and (fist.distance_to(shoulder) > _limit(shoulder) or (shoulder - fist).dot(way) > SPAN)
		if moving and done and (land - fist).dot(way) > 0.12 or _quiet > SETTLE_S and off > CLOSE or missed > TOUCH * 2.0:
			# The arm on the side they're going to reaches best.
			var side := (body.global_basis.inverse() * way).x
			var before := hand
			if moving and not busy and absf(side) > 0.5:
				hand = &"hand_l" if side > 0.0 else &"hand_r"
				shoulder = _shoulder(body, hand)
			_reach(fist if hand == before else body.limb_position(hand))
		else:
			return fist
	elif _part < 1.0 and _way != _reach_way:
		_reach(_place)  # They turned back.
		_reach_s = REACH_FAST_S
	_part = minf(_part + delta / _reach_s, 1.0)
	var goal := _landing(base, way, shoulder, (1.0 - _part) * _reach_s)
	# From one rung to another the goal moves in steps, and the hand mustn't.
	_land = _land.move_toward(goal, RUNG_SPEED * delta) if _by_rungs() else goal
	var land := _land
	if _part >= 1.0:
		fist = land
		# The first time, only once the arm gets there.
		closed = missed < TOUCH and land.is_equal_approx(goal)
		return land
	var out := (body.to_global(CHEST) - land).slide(along).normalized()
	_place = _from.lerp(land, smoothstep(0.0, 1.0, _part)) + out * sin(PI * _part) * LIFT * clampf(_from.distance_to(land) / 0.3, 0.0, 1.0)
	return _place


func _reach(from: Vector3) -> void:
	closed = false
	_from = from
	_place = from
	_land = from
	_part = 0.0
	_reach_way = _way
	_reach_s = lerpf(REACH_SLOW_S, REACH_FAST_S, clampf(absf(speed) / FULL_SPEED, 0.0, 1.0))


## Where a hand comes down that lets the body pull itself on, `left` seconds from now: as far
## ahead as the arm gets, and less far the slower they go, down to the grip point at rest.
func _landing(base: Vector3, way: Vector3, shoulder: Vector3, left: float) -> Vector3:
	var on := absf(speed) * left
	var far := (shoulder - base).dot(way) + SPAN
	var limit := _limit(shoulder)
	for i in 5:
		if (rail.closest_point(base + way * (far + on)) - way * on).distance_to(shoulder) <= limit:
			break
		far -= SPAN * 0.2
	return _spot(base + way * (maxf(far, 0.0) * clampf(absf(speed) - MOVING, 0.0, 1.0) + on), _side(hand))


## Whether the grip is on a ladder's hidden middle.
func _by_rungs() -> bool:
	return ladder != null and ladder != rail


## Where a hand holds what's nearest to `point`.
func _spot(point: Vector3, side: float) -> Vector3:
	var at := rail.closest_point(point)
	if not _by_rungs():
		return at
	var up := ladder.axis()
	var first := _first_rung()
	var rung := roundf((at - first).dot(up) / ladder.rung_spacing)
	var beside := ladder.global_basis.z.normalized() * _left_is * side
	if rung > ladder.rungs - 0.5:
		return at + beside * absf(ladder.rung_reach)
	return first + up * maxf(rung, 0.0) * ladder.rung_spacing + beside * ON_RUNG_BESIDE


## The middle of the lowest rung.
func _first_rung() -> Vector3:
	return ladder.global_position + ladder.axis() * (ladder.rung_start - ladder.length / 2.0) + ladder.global_basis.z * ladder.rung_reach


## Which way what a hand holds at `at` runs.
func _runs(at: Vector3) -> Vector3:
	if _by_rungs() and (at - _first_rung()).dot(ladder.axis()) < (ladder.rungs - 0.5) * ladder.rung_spacing:
		return ladder.global_basis.z.normalized()
	return rail.axis(at)


func _limit(shoulder: Vector3) -> float:
	return maxf(FAR_ARM, shoulder.distance_to(rail.closest_point(shoulder)) + 0.03)


## Where a shoulder is, with the lean the body had in the last frame.
static func _shoulder(body: CrewBody, which: StringName) -> Vector3:
	return body.figure.global_transform * SuitRig.on_side(SuitRig.SHOULDER_AT, _side(which))


static func _side(which: StringName) -> float:
	return -1.0 if which == &"hand_r" else 1.0


## At rest the free hand takes hold too, of a ladder's other upright or further along the rail.
func _steady_body(body: CrewBody, base: Vector3, along: Vector3, busy: bool) -> void:
	if busy or not closed or _quiet < STEADY_S and _steady == null:
		return
	var other := &"hand_l" if hand == &"hand_r" else &"hand_r"
	var shoulder := _shoulder(body, other)
	if not _asked_steady:
		_asked_steady = true
		var at := Vector3.INF
		if _by_rungs():
			at = _spot(base, _side(other))
		elif rail.rungs > 0:
			at = rail.closest_point(base - along * 0.2 * signf(along.y)) + rail.global_basis.z * rail.rung_reach * 2.0
		elif body.to_local(base).y < CHEST.y + 0.55:  # Overhead they hang by one.
			var left := (body.global_basis * Vector3(_side(other), -0.6, 0)).dot(along)
			at = rail.closest_point(base + along * signf(left) * 0.36)
		if at.is_finite() and at.distance_to(fist) > 0.15 and at.distance_to(shoulder) < EASY_ARM:
			_steady = at
	if _steady != null:
		if (_steady as Vector3).distance_to(shoulder) > EASY_ARM + 0.05:
			_steady = null
			return
		body.reach[other] = _steady
		body.holds[other] = {"along": _runs(_steady)}


## Puts the feet on the rungs, one on the even and one on the odd ones. Where each is follows
## from how high the body is, so they keep time by themselves, up and down.
func _step(body: CrewBody, along: Vector3) -> bool:
	if ladder == null or ladder.rungs < 2 or absf(along.y) < 0.9:
		return false
	var across := ladder.global_basis.z.normalized()
	var first := _first_rung()
	var feet := body.global_position
	var to := (first - feet).slide(along).slide(across)
	var facing := to.normalized()
	if to.length() > 0.8 or facing.dot(body.global_basis.z) < 0.35:
		return false
	var high := (feet + along * STEP_HIGH - first).dot(along) / ladder.rung_spacing
	var left := across * (1.0 if across.dot(body.global_basis.x) > 0.0 else -1.0)
	var rest := clampf(_quiet / 0.2, 0.0, 1.0)
	for id: StringName in SuitFigure.FEET:
		var odd := 0.0 if id == &"foot_r" else 1.0
		var pair := (high - odd) / 2.0
		var part := pair - floorf(pair)
		var lifted := smoothstep(0.28, 0.72, part)
		var stepped := lerpf(lifted, roundf(part), rest)
		var rung := clampf((floorf(pair) + stepped) * 2.0 + odd, 0.0, ladder.rungs - 1.0)
		var at := first + along * (rung * ladder.rung_spacing + ON_RUNG) - facing * (INSTEP + 0.13 * sin(PI * stepped)) \
			+ left * (0.1 if odd else -0.1)
		if at.distance_to(feet + Vector3.UP * SuitRig.HIP_AT.y) < LEG:
			body.steps[id] = {"at": at, "facing": facing}
	return not body.steps.is_empty()


## How the body is moving, as drawn.
func _follow(body: CrewBody, delta: float) -> void:
	var at := body.global_position
	if delta > 0.0 and _last.is_finite():
		var now := (at - _last) / delta
		_flow = _flow.lerp(now if now.length() < 8.0 else Vector3.ZERO, 1.0 - exp(-14.0 * delta))
	_last = at


## Hangs the body from its hand by where that is, with the legs trailing behind it.
func _hang(body: CrewBody, base: Vector3, climbing: bool) -> void:
	body.grip_pose = pose_for(body.to_local(base) - CHEST, _side(hand), _weight)
	var flow := body.global_basis.inverse() * _flow
	body.swing_goal = (Vector3.UP.cross(flow) * 0.16).limit_length(0.5) * lerpf(1.0, 0.35, _weight)
	if climbing:
		# Hips toward the ladder, so that the feet get to its rungs.
		var to: Vector3 = body.global_basis.inverse() * (body.steps.values()[0].facing as Vector3)
		body.grip_pose.turn = Vector3.DOWN.cross(to) * 0.2
		body.grip_pose.chest = Vector3(0.1, 0, 0)
		body.swing_goal = Vector3.ZERO


## The pose of someone whose grip is in the direction `to` from the chest, in the body's own
## space: some of each of SuitFigure's four, made for the right hand and mirrored for the left.
static func pose_for(to: Vector3, side: float, weight: float) -> Dictionary:
	var way := to.normalized()
	var shares := {
		"grip_over": pow(maxf(way.y, 0.0), 2.0),
		"grip_below": pow(maxf(-way.y, 0.0), 2.0),
		"grip_front": pow(maxf(way.z, 0.0), 2.0),
		"grip_beside": way.x * way.x + pow(minf(way.z, 0.0), 2.0),
	}
	var out := {"lift": 0.0, "toes": 0.0}
	for key: String in ["turn", "chest", "head", "hand_r", "hand_l", "foot_r", "foot_l"]:
		out[key] = Vector3.ZERO
	for id: String in shares:
		var pose: Dictionary = SuitFigure.POSES[id]
		out.toes += pose.toes * shares[id]
		for key: String in ["turn", "chest", "head"]:
			out[key] += (pose[key] as Vector3) * shares[id] * Vector3(1, -side, -side)
		for part: String in ["hand", "foot"]:
			for end: String in ["_r", "_l"]:
				var from: String = part + (end if side < 0.0 else "_l" if end == "_r" else "_r")
				out[part + end] += (pose[from] as Vector3) * shares[id] * Vector3(-side, 1, 1)
	# With weight, everything hangs straight down.
	var hang: Dictionary = SuitFigure.POSES.grip_weight
	out.toes = lerpf(out.toes, hang.toes, weight)
	out.turn *= 1.0 - 0.85 * weight
	for key: String in ["foot_r", "foot_l", "hand_r", "hand_l"]:
		out[key] = (out[key] as Vector3).lerp(hang[key], weight)
	return out
