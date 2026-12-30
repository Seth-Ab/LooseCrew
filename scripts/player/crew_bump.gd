class_name CrewBump
extends RefCounted
## How the body of one of the species shows that it touched a crewmate: it rocks away from
## them, the shoulder on their side gives, free limbs swing on, and it settles within a second.
## On foot a brush only turns the shoulders, so that the two squeeze past. Just before a
## contact ahead, a free hand comes up between them.
##
## It only looks. Player gives each crewmate it draws one of these, every peer works it out
## from the places and velocities it already has, and nothing here may move a player or send
## anything. SuitFigure turns what's below ("For the figure") into a pose, where working
## hands stay on their target. PlayerPush is what really parts two players.
##
## One contact is one bump: the next needs the two to have been PARTED from each other.

## Two bodies touch this far apart, middle to middle, and have parted this far apart.
const CONTACT := 0.7
const PARTED := 0.85
## No second bump with the same crewmate sooner than this, however unevenly positions come.
const AGAIN_S := 0.35
## How fast two come together for the least and for the most there is, in meters a second.
const SOFT_SPEED := 0.5
const FULL_SPEED := 6.0
## How far off the middle a contact is to be all of a bump, or a brush with BRUSH_SHARE of it.
const HEAD_ON := 0.25
const GRAZING := 0.6
const BRUSH_SHARE := 0.25
## The most a body does: how far it rocks (radians) and shifts (meters) on foot and in zero-g,
## and how far the shoulders turn from a bump and to squeeze past.
const ROCK := 0.34
const SHIFT := 0.07
const DRIFT_ROCK := 0.22
const DRIFT_SHIFT := 0.12
const TWIST := 0.35
const SQUEEZE := 0.7
## In zero-g the hips turn the other way, which folds the body round the contact.
const FOLD := 0.5
## How far the near shoulder gives, and the foot that catches a stagger steps.
const GIVE := 0.045
const STEP := 0.16
## How fast free hands and feet carry on.
const LIMB_KICK := 1.8
## The spring all that hangs on. KICK is the speed that takes it to 1.
const STIFFNESS := 150.0
const DAMPING := 14.0
const KICK := 24.0
## Bracing: how long before a contact, from what speed, and how quickly the hand comes and goes.
const BRACE_S := 0.28
const BRACE_SPEED := 1.5
const BRACE_UP_S := 0.12
const BRACE_DOWN_S := 0.35
const BRACE_AHEAD := 0.42
## Free hands and feet stay this far from the middle of someone else's torso.
const ROOM := 0.27
## Nobody further away than this matters.
const NEAR := 4.0

# --- For the figure ---
## Which way and how much the body gives, in the world. About 1 long at the most.
var push := CrewBody.Spring.new()
## How far the shoulders turn to their left, in radians (in x).
var twist := CrewBody.Spring.new()
## What free limbs get in this frame, in the world.
var kick := Vector3.ZERO
## The side of the shoulder that gives: -1 right, 1 left.
var side := -1.0
var floating := false
## Which hand braces, or "", how far up it is, 0 to 1, and which way the contact is.
var brace_hand := &""
var brace := 0.0
var brace_way := Vector3.BACK
## The torsos of those near: {"low", "high", "home": which way this body is from it}.
var torsos: Array[Dictionary] = []

## Bumps so far and how strong the last was, 0 to 1, for tests.
var count := 0
var strength := 0.0

# By crewmate: whether they touch, how fast they came together, which way the shoulders turn.
var _met := {}


class Meeting:
	var touching := false
	var closing := 0.0
	var turn := 0.0
	var since := INF


## One frame, before the body's tick(). `at` is where its feet are. Each of `others` is
## {"id", "at", "velocity", "low" and "high": the ends of their torso}: leave out whoever this
## body holds or is held by.
func tick(body: CrewBody, delta: float, at: Vector3, velocity: Vector3, others: Array[Dictionary], gravity: bool) -> void:
	kick = Vector3.ZERO
	floating = not gravity
	torsos.clear()
	var squeeze := 0.0
	var bracing := false
	var here := {}
	for other in others:
		var gap := PlayerPush.gap(other.at - at)
		var far := gap.length()
		if far > NEAR:
			continue
		var way := gap / far if far > 0.01 else Vector3.ZERO
		here[other.id] = true
		if far < 1.5:
			torsos.append({"low": other.low, "high": other.high, "home": -way})
		var fresh := not _met.has(other.id)
		if fresh:
			_met[other.id] = Meeting.new()
			_met[other.id].touching = far < PARTED
		var met: Meeting = _met[other.id]
		met.since += delta
		var toward: Vector3 = velocity - other.velocity
		var closing := toward.dot(way)
		# The push apart slows them down just before they touch, so what counts is a moment old.
		met.closing = maxf(closing, met.closing - 40.0 * delta)
		var speed := toward.length()
		var miss := gap.slide(toward / speed).length() if speed > 0.1 else INF
		var local := (body.global_basis.inverse() * way).normalized()
		if not met.touching:
			# Whoever is ahead and a bit to the left makes the left shoulder give. Straight ahead,
			# both turn the same way, which gets them past each other.
			var near := signf(local.x) if absf(local.x) > 0.12 else -1.0
			met.turn = near if local.z > -0.2 else -near
			var soon := closing > BRACE_SPEED and (far - CONTACT) / closing < BRACE_S
			if soon and miss < GRAZING + 0.1:
				squeeze = met.turn
			if soon and local.z > 0.5 and miss < CONTACT * 0.6:
				bracing = _brace(body, way, near) or bracing
			if far < CONTACT:
				met.touching = true
				if met.closing > SOFT_SPEED and met.since > AGAIN_S:
					met.since = 0.0
					side = near
					_hit(way, met, miss, gravity)
		elif far > PARTED:
			met.touching = false
			met.closing = 0.0
		else:
			# Squeezing past each other, but not while only being pushed apart.
			var passing := (toward - way * minf(closing, 0.0)).length()
			var deep := clampf((PARTED - far) / 0.3, 0.0, 1.0)
			if absf(met.turn) > 0.0 and passing > SOFT_SPEED:
				squeeze = met.turn * deep * smoothstep(SOFT_SPEED, 2.5, passing)
			bracing = bracing or met.since < 0.15
	for id: Variant in _met.keys():
		if not here.has(id):
			_met.erase(id)
	push.follow(Vector3.ZERO, STIFFNESS, DAMPING, delta)
	twist.follow(Vector3(squeeze * SQUEEZE if gravity else 0.0, 0, 0), STIFFNESS, DAMPING, delta)
	if body.reach.has(brace_hand):
		brace_hand = &""
		brace = 0.0
	brace = move_toward(brace, 1.0 if bracing and brace_hand != &"" else 0.0, delta / (BRACE_UP_S if bracing else BRACE_DOWN_S))
	if brace == 0.0:
		brace_hand = &""


## Forgets everybody and stands as if nothing happened, as for someone who blacks out.
func clear() -> void:
	push.stop(Vector3.ZERO)
	twist.stop(Vector3.ZERO)
	kick = Vector3.ZERO
	brace = 0.0
	brace_hand = &""
	torsos.clear()
	_met.clear()


## How strong a contact is, 0 to 1, by how fast the two came together and how far off the
## middle it is.
static func strength_of(closing: float, miss: float) -> float:
	return clampf((closing - SOFT_SPEED) / (FULL_SPEED - SOFT_SPEED), 0.0, 1.0) \
		* lerpf(BRUSH_SHARE, 1.0, smoothstep(GRAZING, HEAD_ON, miss))


func _hit(way: Vector3, met: Meeting, miss: float, gravity: bool) -> void:
	count += 1
	strength = strength_of(met.closing, miss)
	var away := -way
	if gravity:
		away.y = 0.0
	push.velocity = (push.velocity + away * strength * KICK).limit_length(KICK)
	twist.velocity.x = clampf(twist.velocity.x + met.turn * strength * TWIST * KICK, -TWIST * KICK, TWIST * KICK)
	kick = way * strength * LIMB_KICK


## Picks the hand that comes up, once: the one across from the shoulder that gives, if it's free.
func _brace(body: CrewBody, way: Vector3, near: float) -> bool:
	brace_way = way
	if brace_hand == &"":
		var first := &"hand_r" if near > 0.0 else &"hand_l"
		var second := &"hand_l" if near > 0.0 else &"hand_r"
		brace_hand = first if not body.reach.has(first) else second if not body.reach.has(second) else &""
	return brace_hand != &""


## Where a free hand or foot that wants to be at `point` goes: out of everybody's torso. From
## its very middle that's back toward this body, so it doesn't jump from one side to the other.
func give_way(point: Vector3) -> Vector3:
	for torso in torsos:
		var middle := Geometry3D.get_closest_point_to_segment(point, torso.low, torso.high)
		var out := point - middle
		var far := out.length()
		if far < ROOM:
			out = out / ROOM + (torso.home as Vector3) * (1.0 - far / ROOM)
			if out.length() > 0.01:
				point = middle + out.normalized() * ROOM
	return point
