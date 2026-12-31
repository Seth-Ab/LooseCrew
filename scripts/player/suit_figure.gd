class_name SuitFigure
extends Node3D
## A crew member of one of the species: a padded work suit with elbows and knees that every
## species shares, and a head of its own (SpeciesHead). CrewBody makes one when the look has
## a `species`, leans it with the rest of the body, and has it pose itself every frame.
##
## The suit is one skinned mesh from tools/make_crew_meshes.gd, plus the hard gear on it,
## built with WornKit so that it wears the same paint as the ship. SuitRig has the bones.
##
## Free hands and feet hang on springs in the world, so they lag and settle. A working hand
## is the exception: its grip ends up exactly on its target. To get there without looking
## stretched, the chest turns and leans toward what's far away and the shoulder reaches out.
## Only what's still too far, for the moment of a catch, stretches the arm, by MAX_STRETCH.
##
## CrewBump says how it reacts to touching a crewmate. That moves the upper body, the hips and
## the free limbs, and never so far that a working hand couldn't stay on its target.
##
## In the poses "out" and "collapsed" nobody holds the body up: `limp` (SuitLimp) then says
## where all of it is, from the pose and speed it had. That's the one way to make it go limp.

## What a vertex is made of, for the shaders.
const KIND := {"cloth": 0, "seam": 1, "web": 2, "trim": 3, "leather": 4, "rubber": 5, "patch": 6, "skin": 7, "eye": 8}
const MESH := "res://assets/crew/suit.res"  # Loaded late: the tool that makes it needs this script.
const SHADER := preload("res://scripts/player/crew_suit.gdshader")

## The middle of the head.
const HEAD_AT := Vector3(0, 1.638, 0.008)
const ARM := SuitRig.UPPER_LENGTH + SuitRig.FORE_LENGTH
const MAX_STRETCH := 1.35
## The chest helps with what's further from the shoulder than this.
const EASY_REACH := 0.6
const MAX_TWIST := 0.75
const SHRUG := 0.075
## How long a hand takes to get from where it was to what it reaches for.
const REACH_S := 0.15
## How long a foot takes onto a ladder.
const STEP_ON_S := 0.2
## The stride CrewBody gets at a walk.
const FULL_STRIDE := 0.26
## How far a head turns on its neck, and how fast it follows the eyes.
const HEAD_TURN := 1.0
const HEAD_SPEED := 9.0
## How long it takes to go from the pose it had to a limp body, and from there back up.
const SLUMP_S := 0.12
const WAKE_S := 0.5
## A limp body whose player is suddenly further away than this goes limp again there.
const LIMP_LEASH := 1.0
## What the upper body turns about when it's bumped, and how far from the shoulder that may
## take what a hand works on.
const BUMP_AT := Vector3(0, 0.95, 0)
const BUMP_REACH := 0.7

## Wrists and ankles in meters, facing +Z (so the right hand is at -X). "turn" leans the
## whole body, "chest" only its upper half, and "head" the head. "feet": standing on the
## floor. "exact": hands that hold still. "toes" is how far free feet point down.
const POSES := {
	"stand": {"lift": 0.0, "turn": Vector3.ZERO, "chest": Vector3(0.03, 0, 0), "head": Vector3.ZERO, "feet": true,
		"hand_r": Vector3(-0.335, 0.845, 0.075), "hand_l": Vector3(0.345, 0.84, 0.05),
		"foot_r": Vector3(-0.145, 0.1, 0.015), "foot_l": Vector3(0.155, 0.1, -0.02)},
	"wave": {"lift": 0.0, "turn": Vector3.ZERO, "chest": Vector3(0, 0, 0.06), "head": Vector3(-0.05, 0, -0.08), "feet": true,
		"hand_r": Vector3(-0.46, 1.66, 0.16), "hand_l": Vector3(0.345, 0.84, 0.05),
		"foot_r": Vector3(-0.145, 0.1, 0.015), "foot_l": Vector3(0.155, 0.1, -0.02)},
	"grip": {"lift": 0.3, "turn": Vector3(0.1, 0, 0), "chest": Vector3.ZERO, "head": Vector3(-0.1, 0, 0), "toes": 0.55,
		"exact": [&"hand_r"],
		"hand_r": Vector3(-0.32, 1.6, 0.4), "hand_l": Vector3(0.44, 1.0, 0.2),
		"foot_r": Vector3(-0.15, 0.3, -0.3), "foot_l": Vector3(0.15, 0.2, -0.16)},
	# Holding on to something overhead, beside, below or in front, with the right hand.
	# CrewHold mixes them by where it is. With gravity on, the feet and the free hand hang.
	"grip_over": {"lift": 0.0, "turn": Vector3(0.06, 0, -0.12), "chest": Vector3(-0.05, 0, -0.1), "head": Vector3(-0.3, 0, 0), "toes": 0.85,
		"hand_r": Vector3(-0.3, 1.9, 0.1), "hand_l": Vector3(0.4, 0.92, 0.12),
		"foot_r": Vector3(-0.12, 0.12, -0.12), "foot_l": Vector3(0.13, 0.22, -0.02)},
	"grip_beside": {"lift": 0.0, "turn": Vector3(0.12, 0, 0.42), "chest": Vector3(0, 0, -0.1), "head": Vector3(-0.05, 0, -0.2), "toes": 0.6,
		"hand_r": Vector3(-0.6, 1.4, 0.1), "hand_l": Vector3(0.5, 1.12, 0.22),
		"foot_r": Vector3(-0.1, 0.36, -0.2), "foot_l": Vector3(0.24, 0.16, -0.06)},
	"grip_below": {"lift": 0.0, "turn": Vector3(0.95, 0, 0.1), "chest": Vector3(-0.15, 0, 0), "head": Vector3(-0.5, 0, 0), "toes": 0.8,
		"hand_r": Vector3(-0.3, 0.9, 0.3), "hand_l": Vector3(0.5, 1.15, 0.25),
		"foot_r": Vector3(-0.16, 0.2, -0.1), "foot_l": Vector3(0.17, 0.34, -0.26)},
	"grip_front": {"lift": 0.0, "turn": Vector3(0.36, 0, 0.04), "chest": Vector3(-0.05, 0, 0), "head": Vector3(-0.2, 0, 0), "toes": 0.65,
		"hand_r": Vector3(-0.3, 1.5, 0.5), "hand_l": Vector3(0.42, 1.02, 0.24),
		"foot_r": Vector3(-0.15, 0.36, -0.28), "foot_l": Vector3(0.16, 0.22, -0.1)},
	"grip_weight": {"toes": 0.2,
		"hand_r": Vector3(-0.35, 0.86, 0.1), "hand_l": Vector3(0.35, 0.86, 0.1),
		"foot_r": Vector3(-0.14, 0.11, -0.02), "foot_l": Vector3(0.14, 0.13, 0.04)},
	"drift": {"lift": 0.36, "turn": Vector3(0.12, 0.2, 0.1), "chest": Vector3(0.06, 0, 0), "head": Vector3(-0.1, 0, -0.05), "toes": 0.6,
		"hand_r": Vector3(-0.5, 1.18, 0.3), "hand_l": Vector3(0.46, 1.02, 0.31),
		"foot_r": Vector3(-0.17, 0.2, -0.16), "foot_l": Vector3(0.18, 0.3, 0.06)},
	"catch": {"lift": 0.3, "turn": Vector3(0.1, 0, 0), "chest": Vector3(0, 0.35, 0), "head": Vector3(-0.1, -0.1, 0), "toes": 0.6,
		"exact": [&"hand_r"],
		"hand_r": Vector3(-0.28, 1.64, 0.52), "hand_l": Vector3(0.48, 1.0, 0.06),
		"foot_r": Vector3(-0.16, 0.24, -0.3), "foot_l": Vector3(0.18, 0.18, -0.14)},
	"carry": {"lift": 0.0, "turn": Vector3.ZERO, "chest": Vector3(-0.04, 0, 0), "head": Vector3(0.05, 0, 0), "feet": true,
		"exact": [&"hand_r", &"hand_l"], "holds": true,
		"hand_r": Vector3(-0.215, 0.98, 0.33), "hand_l": Vector3(0.215, 0.9, 0.33),
		"foot_r": Vector3(-0.15, 0.1, 0.03), "foot_l": Vector3(0.155, 0.1, -0.03)},
	# Out cold: how a limp body wants to hang in zero-g. The rest of it comes from SuitLimp.
	"out": {"lift": 0.36, "turn": Vector3(0.22, -0.15, 0.12), "chest": Vector3(0.16, 0, 0), "head": Vector3(0.45, 0.1, 0.15), "toes": 0.75,
		"hand_r": Vector3(-0.36, 1.12, 0.42), "hand_l": Vector3(0.4, 1.02, 0.4),
		"foot_r": Vector3(-0.16, 0.26, -0.14), "foot_l": Vector3(0.18, 0.2, -0.04)},
	# The same with gravity on, where nothing but SuitLimp decides.
	"collapsed": {"lift": 0.0, "turn": Vector3.ZERO, "chest": Vector3.ZERO, "head": Vector3.ZERO,
		"hand_r": Vector3(-0.335, 0.845, 0.075), "hand_l": Vector3(0.345, 0.84, 0.05),
		"foot_r": Vector3(-0.145, 0.1, 0.015), "foot_l": Vector3(0.155, 0.1, -0.02)},
	# In a ball turret's seat. The hands and feet go where BallTurret says.
	"sit": {"lift": 0.0, "seat": true, "turn": Vector3.ZERO, "chest": Vector3(0.04, 0, 0), "head": Vector3.ZERO, "toes": 0.0,
		"hand_r": Vector3(-0.3, 1.14, 0.48), "hand_l": Vector3(0.3, 1.14, 0.48),
		"foot_r": Vector3(-0.16, 0.72, 0.43), "foot_l": Vector3(0.16, 0.72, 0.43)},
	# Flying with the jetpack: legs trail below the pods.
	"fly": {"lift": 0.0, "turn": Vector3(0.1, 0, 0), "chest": Vector3.ZERO, "head": Vector3.ZERO, "toes": 0.7,
		"hand_r": Vector3(-0.4, 0.9, 0.16), "hand_l": Vector3(0.4, 0.9, 0.16),
		"foot_r": Vector3(-0.13, 0.2, -0.28), "foot_l": Vector3(0.14, 0.26, -0.2)},
}
## How far fingers, their tips and the thumb close, in radians: at rest, round a rail, on an
## item, flat on a wall, and spread to wave.
const CURLS := {"rest": Vector3(0.4, 0.5, 0.1), "fist": Vector3(0.82, 1.22, 0.75), "hold": Vector3(0.42, 0.6, 0.15),
	"flat": Vector3(0.05, 0.12, -0.1), "open": Vector3(-0.05, 0.08, -0.25)}

const NAME_HIGH := 0.076
## What's written on the suit: the number on the chest and on the back, and the name across
## the shoulders. The middle and half the size of each, in meters on the suit at rest.
const MARKS: Array[Vector4] = [Vector4(0, 1.352, 0.075, 0.0375), Vector4(0, 1.2, 0.1, 0.09), Vector4(0, 1.355, 0.155, NAME_HIGH / 2.0)]
## Where each is in the picture of them, as shares of it: corner and size.
const MARK_FROM: Array[Vector4] = [Vector4(0.66, 0.26, 0.33, 0.165), Vector4(0.01, 0.26, 0.62, 0.56), Vector4(0.01, 0.01, 0.98, 0.24)]
const _MAX_PICTURES := 24
const HANDS: Array[StringName] = [&"hand_r", &"hand_l"]
const FEET: Array[StringName] = [&"foot_r", &"foot_l"]

static var _suit: ArrayMesh
static var _gear: ArrayMesh
static var _pictures := {}


class Hand:
	var side: float
	# The wrist, in the world.
	var spring := CrewBody.Spring.new()
	# Working hands: how far into reaching for the target, 0 to 1, and from where.
	var reached := 0.0
	var from := Transform3D.IDENTITY
	var turn := Basis.IDENTITY
	var curl := Vector3(0.4, 0.5, 0.1)
	var flip := 1.0
	# How far the shoulder reaches out.
	var shrug := Vector3.ZERO
	# Where things ended up, for tests: shoulder, elbow, wrist.
	var joints := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var grip := Vector3.ZERO
	# How far that ended from what it works on.
	var missed := INF
	# The way the elbow sticks out.
	var out := Vector3.BACK


class Foot:
	var side: float
	var spring := CrewBody.Spring.new()
	# How far onto a rung, 0 to 1.
	var on := 0.0
	var turn := Quaternion.IDENTITY
	var joints := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var out := Vector3.BACK


var head: SpeciesHead
## Where the body is while nobody holds it up, or null.
var limp: SuitLimp
var hands := {}
var feet := {}

var _bones := Skeleton3D.new()
var _material := ShaderMaterial.new()
var _pack: MeshInstance3D
var _pods: Node3D
var _flames: Array[MeshInstance3D] = []
var _neck := Node3D.new()
var _twist := Vector3.ZERO
var _chest_lean := Vector3.ZERO
var _head_turn := Quaternion.IDENTITY
var _chest := Transform3D.IDENTITY
var _speed := Vector3.ZERO
# The reaction to a bump, in this node's space: which way and how far the body
# gives, about 1 at most, and how that moves the upper body.
var _give := Vector3.ZERO
var _bumped := Transform3D.IDENTITY
var _hips := Transform3D.IDENTITY
# From a normal pose to a limp body or back: how far, 0 to 1, and what it was before, in
# this node's space.
var _change := 1.0
var _before := {}
# This node's place in the last frame, and the middle of the player when they went limp.
var _was := Transform3D.IDENTITY
var _limp_from := Vector3.ZERO
var _seed := 0


func _init(look: Dictionary) -> void:
	_seed = look.number
	var rest := SuitRig.rest()
	for i in rest.size():
		_bones.add_bone("b%d" % i)
		_bones.set_bone_rest(i, rest[i])
		_bones.set_bone_pose(i, rest[i])
	add_child(_bones)
	var skin := _bones.create_skin_from_rest_transforms()
	if _gear == null:
		_suit = load(MESH)
		_gear = _make_gear()
	for mesh: ArrayMesh in [_suit, _gear]:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		_bones.add_child(part)
		part.skin = skin
		part.skeleton = NodePath("..")
		if mesh == _suit:
			part.material_override = _material
	_material.shader = SHADER
	share_noise(_material)
	var suit := CrewLook.color("suit_color", look.suit_color)
	_material.set_shader_parameter("suit", dulled(suit))
	_material.set_shader_parameter("trim", _dulled_trim(CrewLook.color("trim_color", look.trim_color)))
	_material.set_shader_parameter("letters", WornKit.color("ink" if dulled(suit).get_luminance() > 0.38 else "letters"))
	_material.set_shader_parameter("mark_at", MARKS)
	_material.set_shader_parameter("mark_from", MARK_FROM)
	add_child(_neck)
	head = SpeciesHead.make(look.species)
	head.position = HEAD_AT - SuitRig.NECK
	_neck.add_child(head)
	_pack = _make_pack()
	add_child(_pack)
	_pods = _make_pods()
	add_child(_pods)
	for id in HANDS:
		hands[id] = Hand.new()
		hands[id].side = -1.0 if id == &"hand_r" else 1.0
	for id in FEET:
		feet[id] = Foot.new()
		feet[id].side = -1.0 if id == &"foot_r" else 1.0


## A suit's color after years of work: darker and grayer, but still that color.
static func dulled(color: Color) -> Color:
	return Color.from_hsv(color.h, color.s * 0.68, color.v * 0.5)


static func _dulled_trim(color: Color) -> Color:
	return color.lerp(WornKit.color("bone"), 0.55).darkened(0.16)


## Gives a material the ship's own noise, dirt and dust.
static func share_noise(to: ShaderMaterial) -> void:
	to.set_shader_parameter("worn", WornKit.NOISE)
	to.set_shader_parameter("dents", WornKit.DENTS)
	to.set_shader_parameter("grime_tint", WornKit.color("grime"))
	to.set_shader_parameter("dust_tint", WornKit.color("dust"))


func set_gear(tank: bool, jetpack: bool) -> void:
	_pack.visible = tank
	head.set_breather(tank)
	_pods.visible = jetpack


## What a hand holds on to with, in the world: the middle of its fist or its palm.
func grip_position(id: StringName) -> Vector3:
	return to_global(hands[id].grip)


func foot_position(id: StringName) -> Vector3:
	return to_global(feet[id].joints[2])


## How the upper body has turned from where the pose has it, in this node's space, for what
## it wears on its back.
func chest_turn() -> Transform3D:
	return _chest * Transform3D(Basis.IDENTITY, -SuitRig.NECK)


# --- Posing --------------------------------------------------------------------------------

## Poses the figure for this frame, toward the pose `now`. `body` has what's going on (reach, holds, stride and so
## on), `travel` is how far it moved in the world since the last one, and `at_once` skips
## easing. The body has already leaned this node.
func pose(body: CrewBody, now: Dictionary, pose_name: String, delta: float, travel: Vector3, at_once: bool, open: float) -> void:
	if pose_name == "out" or pose_name == "collapsed":
		_go_limp(body, pose_name == "collapsed", delta, travel, at_once, open)
		_was = global_transform
		return
	if limp:
		limp = null
		_change = 1.0 if at_once else 0.0
		_remember()
	_change = 1.0 if at_once else minf(_change + delta / WAKE_S, 1.0)
	# On the way up from the floor, that's where everything goes. _ease() takes it there.
	_pose_awake(body, now, pose_name, delta, travel, at_once or _change < 1.0, open)
	_ease()
	_was = global_transform


func _pose_awake(body: CrewBody, now: Dictionary, pose_name: String, delta: float, travel: Vector3, at_once: bool, open: float) -> void:
	var standing: bool = now.get("feet", false)
	var ease_ := 1.0 if at_once else 1.0 - exp(-7.0 * delta)
	var quick := 1.0 if at_once else 1.0 - exp(-13.0 * delta)
	var gait := clampf(body.stride_size / FULL_STRIDE, 0.0, 1.0)
	var step := sin(body.stride)
	var breath := sin(body.time * 2.0)
	var into := global_transform.affine_inverse()

	# The chest helps hands that reach far.
	var want := Vector3.ZERO
	for id in HANDS:
		if body.reach.has(id):
			var shoulder := SuitRig.on_side(SuitRig.SHOULDER_AT, hands[id].side)
			var to: Vector3 = into * (body.reach[id] as Vector3)
			var short := shoulder.distance_to(to) - EASY_REACH
			if short > 0.0:
				var arm := shoulder - SuitRig.NECK
				want += arm.cross(to - shoulder).normalized() * minf(short / arm.length() * 1.3, MAX_TWIST)
	_twist = _twist.lerp(want.limit_length(MAX_TWIST), quick)
	_chest_lean = _chest_lean.lerp(now.chest, ease_)
	var lean := _chest_lean + Vector3(0.012 * breath + 0.17 * gait, -0.16 * gait * step, 0.02 * gait * cos(body.stride))
	_chest = Transform3D(_turn(_twist) * Basis.from_euler(lean), SuitRig.NECK)
	var hips_turn := _feel_bump(body)
	_chest = _bumped * _chest
	var waist := _chest * (SuitRig.WAIST - SuitRig.NECK)
	var sag := 0.014 + gait * (0.035 + 0.03 * absf(step)) if standing else 0.0
	if standing:
		sag += 0.03 * minf(_give.length(), 1.0)
	var hips := Transform3D(_turn(hips_turn) * _turn(_twist * 0.35) * Basis.from_euler(Vector3(lean.x * 0.3, 0.14 * gait * step, 0)), waist + Vector3.DOWN * sag)
	_hips = hips
	_show_torso()

	for id in HANDS:
		_pose_hand(hands[id], id, body, now, pose_name, delta, travel, at_once, into)
	for id in FEET:
		_pose_foot(feet[id], id, hips, body, now, now[id], delta, travel, at_once, standing, gait)
	_pose_head(body, now, delta, travel, at_once, open)

	var blast := body.thrust * (0.8 + 0.25 * sin(body.time * 40.0))
	for flame in _flames:
		flame.visible = blast > 0.05
		flame.scale = Vector3(1.0, maxf(blast, 0.01), 1.0)


## Works out how a bump moves the upper body in this frame. Returns how it turns the hips.
func _feel_bump(body: CrewBody) -> Vector3:
	_give = Vector3.ZERO
	_bumped = Transform3D.IDENTITY
	var bump := body.bump
	if bump == null:
		return Vector3.ZERO
	var give := global_basis.orthonormalized().inverse() * bump.push.position
	var twist := bump.twist.position.x
	if give.length() < 0.0005 and absf(twist) < 0.0005:
		return Vector3.ZERO
	# Not so far that a hand would lose what it's on.
	var share := 1.0
	for id in HANDS:
		if body.reach.has(id):
			var to := to_local(body.reach[id])
			var shoulder := _chest * (SuitRig.on_side(SuitRig.SHOULDER_AT, hands[id].side) - SuitRig.NECK)
			var now := shoulder.distance_to(to)
			var then := (_bump_by(give, twist, bump.floating) * shoulder).distance_to(to)
			var most := maxf(now, BUMP_REACH)
			if then > most:
				share = minf(share, (most - now) / (then - now))
	_give = give * share
	twist *= share
	_bumped = _bump_by(_give, twist, bump.floating)
	var over := Vector3.UP.cross(_give)
	return Vector3.UP * twist * 0.4 + (-over * CrewBump.DRIFT_ROCK * CrewBump.FOLD if bump.floating else over * CrewBump.ROCK * 0.3)


static func _bump_by(give: Vector3, twist: float, floating: bool) -> Transform3D:
	var over := Vector3.UP.cross(give) * (CrewBump.DRIFT_ROCK if floating else CrewBump.ROCK)
	var turn := _turn(over) * Basis(Vector3.UP, twist)
	return Transform3D(turn, BUMP_AT + give * (CrewBump.DRIFT_SHIFT if floating else CrewBump.SHIFT) - turn * BUMP_AT)


func _pose_head(body: CrewBody, now: Dictionary, delta: float, travel: Vector3, at_once: bool, open: float) -> void:
	var look := Quaternion.from_euler(now.head)
	if body.look_basis is Basis:
		look = (global_basis.orthonormalized().inverse() * (body.look_basis as Basis).orthonormalized()).get_rotation_quaternion()
	var angle := absf(wrapf(look.get_angle(), -PI, PI))
	var goal := Quaternion.IDENTITY.slerp(look, minf(1.0, HEAD_TURN / maxf(angle, 0.001)) * 0.88)
	_head_turn = _head_turn.slerp(goal, 1.0 if at_once else 1.0 - exp(-HEAD_SPEED * delta)).normalized()
	# A bump takes the head along, and nods it a bit less than the chest.
	var nod := _turn(Vector3.UP.cross(_give) * CrewBump.ROCK * 0.6).get_rotation_quaternion()
	_neck.quaternion = nod * _head_turn
	_measure(delta, travel, at_once)
	head.talk = body.talk
	head.pose(delta, _neck.quaternion.inverse() * look, _neck.global_basis.inverse() * _speed, open, false)


func _measure(delta: float, travel: Vector3, at_once: bool) -> void:
	if delta > 0.0:
		_speed = _speed.lerp(travel / delta, 1.0 - exp(-10.0 * delta)) if not at_once else Vector3.ZERO


func _pose_hand(hand: Hand, id: StringName, body: CrewBody, now: Dictionary, pose_name: String, delta: float,
		travel: Vector3, at_once: bool, into: Transform3D) -> void:
	var s := hand.side
	var gait := clampf(body.stride_size / FULL_STRIDE, 0.0, 1.0)
	var working := body.reach.has(id)
	var exact: bool = now.get("exact", []).has(id)
	var standing: bool = now.get("feet", false)
	var rest_shoulder := _chest * (SuitRig.on_side(SuitRig.SHOULDER_AT, s) - SuitRig.NECK)
	var bump := body.bump if not working and not exact else null
	var brace := bump.brace if bump and bump.brace_hand == id else 0.0
	var brace_way := Vector3.BACK
	if bump and s == bump.side:
		rest_shoulder += _give * CrewBump.GIVE
	var wrist := Vector3.ZERO
	var turn := Basis.IDENTITY
	var offset := SuitRig.PALM
	var curl: Vector3 = CURLS.rest
	if working:
		var target: Vector3 = into * (body.reach[id] as Vector3)
		var hold: Dictionary = body.holds.get(id, {})
		turn = _grasp(hand, hold, into.basis.orthonormalized(), rest_shoulder.direction_to(target))
		offset = SuitRig.PALM if hold.has("facing") else SuitRig.FIST
		curl = CURLS.fist if not hold.has("facing") else CURLS.hold if hold.get("round", false) else CURLS.flat
		curl = curl.lerp(CURLS.open, hold.get("loose", 0.0))
		wrist = target - turn * offset
	else:
		wrist = now[id]
		if pose_name == "wave" and id == &"hand_r":
			wrist.x += 0.07 * sin(body.time * 7.0)
			curl = CURLS.open
		elif exact:
			curl = CURLS.hold if now.get("holds", false) else CURLS.fist
		elif standing:
			wrist = _chest * (wrist - SuitRig.NECK)
			# Elbows bend to run, and arms swing against the legs.
			wrist += Vector3(-s * 0.02, 0.15, 0.13) * gait
			wrist += Vector3(-s * 0.05 * sin(body.stride) * s, 0.07 * sin(body.stride) * s, 0.23 * sin(body.stride) * s) * gait
			wrist.y += 0.004 * sin(body.time * 2.0)
		else:
			wrist.y += 0.03 * sin(body.time * 1.1 + s)
			wrist.z += 0.035 * cos(body.time * 0.8 + s * 2.0)

	if brace > 0.0:
		brace_way = (global_basis.orthonormalized().inverse() * bump.brace_way).normalized()
		wrist = wrist.lerp(Vector3(s * 0.05, 1.27, 0.0) + brace_way * CrewBump.BRACE_AHEAD, smoothstep(0.0, 1.0, brace))
		curl = curl.lerp(CURLS.flat, brace)
	var goal := to_global(wrist)
	if bump:
		goal = bump.give_way(goal)
	if at_once:
		hand.spring.stop(goal)
		hand.reached = 1.0 if working else 0.0
	elif working:
		if hand.reached == 0.0:
			hand.from = Transform3D(hand.turn, into * hand.spring.position)
		hand.reached = minf(hand.reached + delta / REACH_S, 1.0)
		var part := smoothstep(0.0, 1.0, hand.reached)
		wrist = hand.from.origin.lerp(wrist, part)
		turn = Basis(hand.from.basis.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), part))
		hand.spring.stop(to_global(wrist))
	else:
		hand.reached = 0.0
		hand.spring.position += travel * (0.94 if standing else 0.85)
		if exact:
			hand.spring.follow(goal, 700.0, 2.0 * sqrt(700.0), delta)
		else:
			if bump:
				hand.spring.velocity += bump.kick
			hand.spring.follow(goal, lerpf(190.0 if standing else 75.0, 480.0, brace), lerpf(15.0 if standing else 7.0, 34.0, brace), delta)
		wrist = into * hand.spring.position

	# The shoulder reaches out for what the arm can't get to, and then the arm stretches.
	var short := maxf(rest_shoulder.distance_to(wrist) - ARM * 0.985, 0.0)
	var shoulder := rest_shoulder + rest_shoulder.direction_to(wrist) * minf(short, SHRUG)
	var limit := ARM * (MAX_STRETCH if working else 1.0)
	wrist = shoulder + (wrist - shoulder).limit_length(limit * 0.999)
	var way := shoulder.direction_to(wrist)
	var pole := _chest.basis * Vector3(s * 0.6, -0.4, -0.7)
	# With the arm up or straight back, elbows point out and forward instead.
	pole += Vector3(s * 0.5, 0, 0.9) * smoothstep(0.35, 0.95, way.y)
	var stretch := maxf(shoulder.distance_to(wrist) / (ARM * 0.999), 1.0)
	var upper := SuitRig.UPPER_LENGTH * stretch
	var fore := SuitRig.FORE_LENGTH * stretch
	# Across the body the elbow drops, and with the arm swept back it lifts.
	var spare := _chest.basis * Vector3(s * 0.3, 1.0 if way.dot(pole) > 0.0 else -1.0, -0.2)
	var elbow := joint_between(shoulder, wrist, upper, fore, pole, spare)
	var out := _square(way, pole, spare)
	if not working:
		var fingers := elbow.direction_to(wrist)
		var palm := _chest.basis * Vector3(-s, 0, -0.35)
		if exact and now.get("holds", false):
			# On both sides of what's carried.
			fingers = Vector3(-s * 0.1, -0.2, 1.0)
			palm = Vector3(-s, 0, 0.1)
		elif exact:
			palm = Vector3(-s * 0.5, -0.8, 0)
		elif pose_name == "wave" and id == &"hand_r":
			palm = Vector3.BACK
		turn = SuitRig.hand_basis(fingers, palm)
		if brace > 0.0:
			var flat := SuitRig.hand_basis((Vector3.UP + Vector3(-s * 0.35, 0, 0)).slide(brace_way).normalized(), brace_way)
			turn = Basis(turn.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), brace))
		turn = turn if at_once else Basis(hand.turn.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), 1.0 - exp(-12.0 * delta)))
	hand.turn = turn
	hand.curl = curl if at_once else hand.curl.lerp(curl, 1.0 - exp(-18.0 * delta))
	hand.joints = PackedVector3Array([shoulder, elbow, wrist])
	hand.grip = wrist + turn * offset
	hand.missed = hand.grip.distance_to(into * (body.reach[id] as Vector3)) if working else INF
	_set_arm(hand, out, stretch)


## Puts the bones of an arm where its joints, turn and curl have it. `out` is the way the
## elbow sticks out.
func _set_arm(hand: Hand, out: Vector3, stretch := 1.0) -> void:
	var s := hand.side
	var shoulder := hand.joints[0]
	var elbow := hand.joints[1]
	var wrist := hand.joints[2]
	hand.out = out
	var up := SuitRig.limb_basis(elbow - shoulder, out)
	var down := SuitRig.limb_basis(wrist - elbow, out)
	_place(SuitRig.SHOULDER, s, _chest.basis.slerp(up * SuitRig.limb_basis(SuitRig.arm_direction(s), Vector3.FORWARD).inverse(), 0.5), shoulder)
	_place(SuitRig.UPPER, s, up * Basis.from_scale(Vector3(1, stretch, 1)), shoulder)
	_place(SuitRig.ELBOW, s, up.slerp(down, 0.5), elbow)
	_place(SuitRig.FORE, s, down * Basis.from_scale(Vector3(1, stretch, 1)), elbow)
	var at := Transform3D(hand.turn, wrist)
	_bones.set_bone_pose(SuitRig.bone(SuitRig.HAND, s), at)
	var fingers_at := at * Transform3D(Basis(Vector3.RIGHT, -hand.curl.x), SuitRig.KNUCKLES)
	_bones.set_bone_pose(SuitRig.bone(SuitRig.FINGERS, s), fingers_at)
	_bones.set_bone_pose(SuitRig.bone(SuitRig.TIPS, s), fingers_at * Transform3D(Basis(Vector3.RIGHT, -hand.curl.y), SuitRig.FINGER_JOINT - SuitRig.KNUCKLES))
	# The thumb closes toward the fingers, across the palm.
	_bones.set_bone_pose(SuitRig.bone(SuitRig.THUMB, s), at * Transform3D(Basis(Vector3.RIGHT, -hand.curl.z) * Basis(Vector3.BACK, -s * hand.curl.z * 0.7),
		SuitRig.on_side(SuitRig.THUMB_AT, s)))


## Which way a working hand turns: round a rail that runs `along`, or with its palm `facing`
## something. `way` is from the shoulder to the target.
func _grasp(hand: Hand, hold: Dictionary, into: Basis, way: Vector3) -> Basis:
	var s := hand.side
	if hold.has("facing"):
		var palm: Vector3 = (into * (hold.facing as Vector3)).normalized()
		# Fingers up a wall, and forward along an item.
		var up := way * 1.4 + Vector3(-s * 0.1, -0.25, 0.3) if hold.get("round", false) else Vector3(0, 1.0, 0) + way * 0.5
		var fingers := up.slide(palm)
		if fingers.length() < 0.1:
			fingers = Vector3.BACK.slide(palm)
		return SuitRig.hand_basis(fingers.normalized(), palm)
	var along: Vector3 = (into * (hold.along as Vector3)).normalized() if hold.has("along") else Vector3(s, 0, 0)
	var fingers := way.slide(along)
	if fingers.length() < 0.2:
		fingers += (_chest.basis * Vector3(-s * 0.3, 0.3, 1.0)).slide(along)
	fingers = fingers.normalized()
	var palm := along.cross(fingers)
	# Overhand on what lies across, and from the outside on what stands up.
	var wish := palm.dot(_chest.basis * Vector3(-s, -0.9, -0.2))
	if absf(wish) > 0.2:
		hand.flip = signf(wish)
	palm *= hand.flip
	# The wrist gives a little, so the fist doesn't stand off the forearm.
	var bent := (fingers + palm * 0.25).normalized()
	return SuitRig.hand_basis(bent, palm)


func _pose_foot(foot: Foot, id: StringName, hips: Transform3D, body: CrewBody, now: Dictionary, ankle: Vector3, delta: float,
		travel: Vector3, at_once: bool, standing: bool, gait: float) -> void:
	var s := foot.side
	var pitch := 0.0
	if standing and gait > 0.0:
		var ahead := -sin(body.stride) * s
		var rising := maxf(-cos(body.stride) * s, 0.0)
		ankle.x = lerpf(ankle.x, s * 0.1, gait)
		ankle.z += ahead * body.stride_size * 1.4
		ankle.y += (rising * 0.17 + maxf(-ahead, 0.0) * 0.1) * gait
		pitch = (maxf(-ahead, 0.0) * 0.75 + rising * 0.3 - maxf(ahead, 0.0) * 0.28) * gait
	elif not standing:
		ankle.y += 0.03 * sin(body.time * 1.1 + s + 2.0)
		ankle.z += 0.035 * cos(body.time * 0.8 + s * 2.0)
	if standing and body.bump:
		# One foot steps back to catch the body, and both stay on the floor.
		ankle += Vector3(_give.x, 0, _give.z) * CrewBump.STEP * (1.0 if s == body.bump.side else 0.2)
	var goal := to_global(ankle)
	if body.bump and not standing:
		goal = body.bump.give_way(goal)
	if at_once:
		foot.spring.stop(goal)
	elif standing:
		foot.spring.stop((foot.spring.position + travel).lerp(goal, 1.0 - exp(-30.0 * delta)))
	else:
		foot.spring.position += travel * 0.85
		if body.bump:
			foot.spring.velocity += body.bump.kick
		foot.spring.follow(goal, 60.0, 7.0, delta)
	var step: Dictionary = body.steps.get(id, {})
	foot.on = move_toward(foot.on, 0.0 if step.is_empty() else 1.0, 1.0 if at_once else delta / STEP_ON_S)
	if not step.is_empty():
		foot.spring.stop(foot.spring.position.lerp(step.at, smoothstep(0.0, 1.0, foot.on)))
	var hip := hips * (SuitRig.on_side(SuitRig.HIP_AT, s) - SuitRig.WAIST)
	var thigh := SuitRig.HIP_AT.distance_to(SuitRig.KNEE_AT)
	var shin := SuitRig.KNEE_AT.distance_to(SuitRig.ANKLE_AT)
	ankle = to_local(foot.spring.position)
	ankle = hip + (ankle - hip).limit_length((thigh + shin) * 0.999)
	var way := hip.direction_to(ankle)
	var pole := hips.basis * Vector3(s * 0.14, 0, 1) + Vector3.UP * 0.7 * maxf(way.z, 0.0)
	var knee := joint_between(hip, ankle, thigh, shin, pole, Vector3.BACK)
	var out := _square(way, pole, Vector3.BACK)
	foot.joints = PackedVector3Array([hip, knee, ankle])
	var up := SuitRig.limb_basis(knee - hip, out)
	var down := SuitRig.limb_basis(ankle - knee, out)
	var turn := Basis.from_euler(Vector3(pitch, s * 0.2 * (1.0 - 0.7 * gait), 0)) if standing \
		else down * Basis(Vector3.RIGHT, now.get("toes", 0.5))
	if not step.is_empty():
		var toes := (global_basis.inverse() * (step.facing as Vector3)).normalized()
		var up_ := (global_basis.inverse() * Vector3.UP).slide(toes).normalized()
		turn = Basis(up_.cross(toes), up_, toes)
	foot.turn = turn.get_rotation_quaternion() if at_once else foot.turn.slerp(turn.get_rotation_quaternion(), 1.0 - exp(-(30.0 if standing else 12.0) * delta))
	_set_leg(foot, hips, out)


## The same for a leg.
func _set_leg(foot: Foot, hips: Transform3D, out: Vector3) -> void:
	var s := foot.side
	var hip := foot.joints[0]
	var knee := foot.joints[1]
	var ankle := foot.joints[2]
	foot.out = out
	var up := SuitRig.limb_basis(knee - hip, out)
	var down := SuitRig.limb_basis(ankle - knee, out)
	var thigh_rest := SuitRig.limb_basis(SuitRig.on_side(SuitRig.KNEE_AT - SuitRig.HIP_AT, s), Vector3.BACK)
	_place(SuitRig.HIP, s, hips.basis.slerp((up * thigh_rest.inverse()).orthonormalized(), 0.5), hip)
	_place(SuitRig.THIGH, s, up, hip)
	_place(SuitRig.KNEE, s, up.slerp(down, 0.5), knee)
	_place(SuitRig.SHIN, s, down, knee)
	_place(SuitRig.FOOT, s, Basis(foot.turn), ankle)


# --- Going limp ----------------------------------------------------------------------------

## One frame of a body that nobody holds up. It starts from whatever pose the last frame had.
## Someone who's first seen like this, or who's moved elsewhere, falls from standing there.
func _go_limp(body: CrewBody, gravity: bool, delta: float, travel: Vector3, at_once: bool, open: float) -> void:
	var middle := body.to_global(CrewBody.MIDDLE)
	var space := get_world_3d().direct_space_state
	if at_once or limp and middle.distance_to(_limp_from) > LIMP_LEASH:
		limp = null
		_change = 1.0
		_pose_awake(body, POSES["stand" if gravity else "drift"], "stand" if gravity else "drift", 0.0, Vector3.ZERO, true, open)
		_was = global_transform
		_speed = Vector3.ZERO
	if limp == null:
		_limp_from = middle
		limp = SuitLimp.new(_joints_of(_was), _speed, middle, gravity, _pack.visible, head.feelers(),
			_seed + roundi(body.global_position.x) + 7 * roundi(body.global_position.z), space)
		_change = 1.0 if at_once else 0.0
		_remember(global_transform.affine_inverse() * _was)
	limp.tick(delta, middle, gravity, _pack.visible, space)
	_change = minf(_change + delta / SLUMP_S, 1.0)

	var into := global_transform.affine_inverse()
	var flat := into.basis.orthonormalized()
	var now := limp.shape()
	var chest: Basis = flat * (now.chest as Basis)
	var waist: Vector3 = into * (now.waist as Vector3)
	_chest = Transform3D(chest, waist + chest * (SuitRig.NECK - SuitRig.WAIST))
	_hips = Transform3D(flat * (now.hips as Basis), waist)
	_twist = Vector3.ZERO
	_chest_lean = Vector3.ZERO
	for flame in _flames:
		flame.visible = false
	var quick := 1.0 if at_once else 1.0 - exp(-20.0 * delta)
	for i in 2:
		var hand: Hand = hands[HANDS[i]]
		var arm: Dictionary = now.arms[i]
		hand.joints = PackedVector3Array([into * (arm.root as Vector3), into * (arm.joint as Vector3), into * (arm.end as Vector3)])
		hand.out = flat * (arm.out as Vector3)
		var along := flat * (arm.way as Vector3)
		# The palm stays on the inside of the elbow.
		var palm := (chest * Vector3(-hand.side, 0, -0.35)).slide(along)
		palm = palm if palm.length() > 0.2 else -hand.out.slide(along)
		var turn := SuitRig.hand_basis(along, palm.normalized())
		# Only its roll eases: fingers that lag behind end up in the floor.
		turn = Basis(hand.turn.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), quick))
		hand.turn = Basis(Quaternion(-turn.y, along)) * turn
		hand.curl = hand.curl.lerp(CURLS.rest, quick)
		hand.reached = 0.0
		hand.shrug = Vector3.ZERO

		var foot: Foot = feet[FEET[i]]
		var leg: Dictionary = now.legs[i]
		foot.joints = PackedVector3Array([into * (leg.root as Vector3), into * (leg.joint as Vector3), into * (leg.end as Vector3)])
		foot.out = flat * (leg.out as Vector3)
		var toes := flat * (leg.way as Vector3)
		var up := foot.joints[2].direction_to(foot.joints[1]).slide(toes).normalized()
		foot.turn = foot.turn.slerp(Basis(up.cross(toes), up, toes).get_rotation_quaternion(), quick).normalized()
		foot.on = 0.0
	_head_turn = (flat * (now.head as Basis)).get_rotation_quaternion()
	_neck.quaternion = _head_turn
	_show_torso()
	for id in HANDS:
		hands[id].missed = INF
		_set_arm(hands[id], hands[id].out)
	for id in FEET:
		_set_leg(feet[id], _hips, feet[id].out)
	_ease()
	for id in HANDS:
		hands[id].grip = hands[id].joints[2] + hands[id].turn * SuitRig.PALM
		hands[id].spring.stop(to_global(hands[id].joints[2]))
	for id in FEET:
		feet[id].spring.stop(to_global(feet[id].joints[2]))
	_measure(delta, travel, at_once)
	head.droop.assign(now.feelers)
	head.talk = 0.0
	head.pose(delta, Quaternion.IDENTITY, Vector3.ZERO, open, true)


func _show_torso() -> void:
	_bones.set_bone_pose(SuitRig.CHEST, _chest)
	_bones.set_bone_pose(SuitRig.HIPS, _hips)
	_pack.transform = _chest * Transform3D(Basis.IDENTITY, -SuitRig.NECK)
	_pods.transform = _hips * Transform3D(Basis.IDENTITY, -SuitRig.WAIST)
	_neck.position = _chest.origin


## Takes the pose just made only as far as the _change is, from the one there was _before.
## The limbs turn about their shoulders and hips, so they never fold up on the way.
func _ease() -> void:
	if _change >= 1.0:
		return
	var part := smoothstep(0.0, 1.0, _change)
	var chest := _chest
	var hips := _hips
	var sag := hips.origin - chest * (SuitRig.WAIST - SuitRig.NECK)
	_chest = (_before.chest as Transform3D).interpolate_with(chest, part)
	_hips = Transform3D((_before.hips as Transform3D).basis.slerp(hips.basis, part), _chest * (SuitRig.WAIST - SuitRig.NECK) + sag * part)
	for id in HANDS + FEET:
		var arm := hands.has(id)
		var limb: RefCounted = hands[id] if arm else feet[id]
		var from := chest if arm else hips
		var to := _chest if arm else _hips
		var was: Dictionary = _before[id]
		var goal := _limb_turn(limb, from.basis)
		# The goal may move, and with it the shorter way round. This stays on the one it took.
		if goal.dot(was.goal) < 0.0:
			goal = -goal
		was.goal = goal
		var turn := to.basis * Basis((was.turn as Quaternion).slerpni(goal, part).normalized())
		var root := to * (from.affine_inverse() * (limb.joints[0] as Vector3))
		var first := SuitRig.UPPER_LENGTH if arm else SuitRig.HIP_AT.distance_to(SuitRig.KNEE_AT)
		var second := SuitRig.FORE_LENGTH if arm else SuitRig.KNEE_AT.distance_to(SuitRig.ANKLE_AT)
		var far := lerpf(was.far, limb.joints[0].distance_to(limb.joints[2]), part)
		# Only an arm that works again stretches.
		var stretch := maxf(far / (ARM * 0.999), 1.0) if arm and limb.missed < INF else 1.0
		first *= stretch
		second *= stretch
		var end := root - turn.y * minf(far, (first + second) * 0.999)
		limb.out = turn.z
		limb.joints = PackedVector3Array([root, joint_between(root, end, first, second, turn.z, Vector3.BACK), end])
		var tip := to.basis * Basis((was.tip as Quaternion).slerp(_tip_turn(limb, from.basis), part).normalized())
		if arm:
			limb.turn = tip
			limb.grip = end + tip * SuitRig.PALM
			_set_arm(limb, limb.out, stretch)
		else:
			limb.turn = tip.get_rotation_quaternion()
			_set_leg(limb, _hips, limb.out)
	_neck.quaternion = (_before.head as Quaternion).slerp(_neck.quaternion, part).normalized()
	_show_torso()


## Keeps the pose as it's drawn now, to go on from. `by` is how far that's from here.
func _remember(by := Transform3D.IDENTITY) -> void:
	_before = {"chest": by * _chest, "hips": by * _hips, "head": by.basis.get_rotation_quaternion() * _neck.quaternion}
	for id in HANDS + FEET:
		var limb: RefCounted = hands[id] if hands.has(id) else feet[id]
		var on := _chest.basis if hands.has(id) else _hips.basis
		var turn := _limb_turn(limb, on)
		_before[id] = {"turn": turn, "goal": turn, "far": limb.joints[0].distance_to(limb.joints[2]), "tip": _tip_turn(limb, on)}


## How an arm or a leg as a whole is turned from the chest or the hips it's `on`.
static func _limb_turn(limb: RefCounted, on: Basis) -> Quaternion:
	return (on.transposed() * SuitRig.limb_basis(limb.joints[2] - limb.joints[0], limb.out)).get_rotation_quaternion()


## The same for its hand or foot.
static func _tip_turn(limb: RefCounted, on: Basis) -> Quaternion:
	return (on.transposed() * Basis(limb.turn)).get_rotation_quaternion()


## Where the joints are for a body at `at`, in the order SuitLimp has them.
func _joints_of(at: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array([_chest * (SuitRig.WAIST - SuitRig.NECK)])
	for id in HANDS:
		out.append(_chest * (SuitRig.on_side(SuitRig.SHOULDER_AT, hands[id].side) - SuitRig.NECK))
	for id in FEET:
		out.append(feet[id].joints[0])
	out.append(_neck.transform * (Vector3.UP * SuitLimp.HEAD_FAR))
	for joint: int in [1, 2]:
		for id in HANDS:
			out.append(hands[id].joints[joint])
	for id in HANDS:
		out.append(hands[id].joints[2] + hands[id].turn * (Vector3.DOWN * SuitLimp.PALM_FAR))
	for joint: int in [1, 2]:
		for id in FEET:
			out.append(feet[id].joints[joint])
	for id in FEET:
		out.append(feet[id].joints[2] + feet[id].turn * (Vector3.BACK * SuitLimp.TOE_FAR))
	return at * out


func _place(part: int, side: float, turn: Basis, at: Vector3) -> void:
	_bones.set_bone_pose(SuitRig.bone(part, side), Transform3D(turn, at))


## Where the elbow or knee between two points goes, bent toward `pole`.
static func joint_between(from: Vector3, to: Vector3, first: float, second: float, pole: Vector3, spare: Vector3) -> Vector3:
	var far := clampf(from.distance_to(to), absf(first - second) + 0.001, first + second)
	var way := from.direction_to(to)
	var along := (first * first - second * second + far * far) / (2.0 * far)
	return from + way * along + _square(way, pole, spare) * sqrt(maxf(first * first - along * along, 0.0))


## The part of `pole` at right angles to `way`. It fades to `spare`'s where the two line up,
## so a joint never flips over.
static func _square(way: Vector3, pole: Vector3, spare: Vector3) -> Vector3:
	var out := pole.normalized().slide(way)
	return (out + spare.slide(way) * smoothstep(0.6, 0.1, out.length())).normalized()


static func _turn(by: Vector3) -> Basis:
	return Basis(by.normalized(), by.length()) if by.length() > 0.0001 else Basis.IDENTITY


# --- Gear ----------------------------------------------------------------------------------

## The hard things on the suit, in the ship's own paint: the control box on the chest with
## its hose, the buckle and the knee pads.
static func _make_gear() -> ArrayMesh:
	var kit := WornKit.new(3)
	kit.wear = 1.1
	kit.rust = 0.35
	var box := ShipKit.at(0, 1.225, 0.182, Vector3(-0.06, 0, 0))
	kit.prism("gun", WornKit.octagon(Vector2(0.176, 0.112), 0.014), 0.05, box)
	kit.prism("ash", WornKit.octagon(Vector2(0.15, 0.086), 0.01), 0.008, box * ShipKit.at(0, 0, 0.028))
	for i in 3:
		kit.prism("soot", WornKit.octagon(Vector2(0.029, 0.029), 0.004), 0.007, box * ShipKit.at(-0.046 + i * 0.037, 0.014, 0.034))
		kit.lamp(["amber", "working", "failed"][i], Vector3(0.02, 0.02, 0.005), box * ShipKit.at(-0.046 + i * 0.037, 0.014, 0.037), 0.12)
	kit.plate("bone", Vector2(0.094, 0.016), box * ShipKit.at(-0.009, -0.022, 0.032), 0.002)
	kit.turned("bare", [Vector2(0.011, 0), Vector2(0.011, 0.012), Vector2(0.008, 0.015), Vector2(0, 0.015)], box * ShipKit.at(0.056, -0.021, 0.031), 0.4, 0.5, 10)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.bolt(box * ShipKit.at(x * 0.079, y * 0.046, 0.025), 0.0055, 0.006)
	kit.turned("iron", [Vector2(0.017, 0), Vector2(0.017, 0.02), Vector2(0.012, 0.024), Vector2(0, 0.024)], box * ShipKit.at(0.058, 0.05, 0.0, Vector3(-PI / 2.0, 0, 0)))
	kit.tube("rubber", 0.0125, [Vector3(0.058, 1.29, 0.184), Vector3(0.082, 1.35, 0.196), Vector3(0.158, 1.43, 0.135), Vector3(0.178, 1.485, 0.0),
		Vector3(0.158, 1.445, -0.12), Vector3(0.125, 1.412, -0.175)], Transform3D.IDENTITY, true, 0.75, 0.0, 10)
	var buckle := ShipKit.at(0, 1.036, 0.166)
	kit.prism("brass", WornKit.octagon(Vector2(0.088, 0.062), 0.01), 0.014, buckle, PackedVector2Array(), 0.4)
	kit.prism("brass", WornKit.octagon(Vector2(0.05, 0.034), 0.006), 0.008, buckle * ShipKit.at(0, 0, 0.01), PackedVector2Array(), 0.35)
	for s: float in [-1.0, 1.0]:
		var pad := ShipKit.at(s * 0.124, 0.497, 0.104, Vector3(0.02, s * 0.12, 0))
		kit.prism("gun", WornKit.octagon(Vector2(0.126, 0.152), 0.028), 0.026, pad)
		kit.prism("ash", WornKit.octagon(Vector2(0.094, 0.112), 0.022), 0.012, pad * ShipKit.at(0, 0, 0.018))
		for y: float in [-0.028, 0.0, 0.028]:
			kit.block("gun", Vector3(0.066, 0.012, 0.007), pad * ShipKit.at(0, y, 0.026), 0.6)
		for x: float in [-1.0, 1.0]:
			kit.bolt(pad * ShipKit.at(x * 0.053, 0, 0.012), 0.006, 0.006)
	return _skinned(kit.build())


## Hangs a kit's mesh on the suit's bones: what's below the hips on the knees.
static func _skinned(part: MeshInstance3D) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in part.mesh.get_surface_count():
		var arrays := part.mesh.surface_get_arrays(i)
		var bones := PackedInt32Array()
		var shares := PackedFloat32Array()
		for at: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			var all := {SuitRig.bone(SuitRig.KNEE, signf(at.x)): 1.0} if at.y < 0.7 \
				else SuitRig.weights(at) if at.y > 1.11 else {SuitRig.HIPS: 1.0}
			var ids := all.keys()
			for k in 4:
				bones.append(ids[k] if k < ids.size() else 0)
				shares.append(all[ids[k]] if k < ids.size() else 0.0)
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = shares
		var custom := 0
		for k in 4:
			custom |= (part.mesh as ArrayMesh).surface_get_format(i) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, custom)
		out.surface_set_material(i, part.mesh.surface_get_material(i))
	part.free()
	return out


## The frame an air tank sits on, on the back.
static func _make_pack() -> MeshInstance3D:
	var kit := WornKit.new(8)
	kit.wear = 1.2
	kit.prism("bone", WornKit.octagon(Vector2(0.3, 0.44), 0.05), 0.045, ShipKit.at(0, 1.2, -0.215, Vector3(0, PI, 0)))
	for x: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.035, 0.47, 0.04), ShipKit.at(x * 0.1, 1.2, -0.25))
	for y: float in [1.06, 1.33]:
		kit.block("gun", Vector3(0.27, 0.04, 0.05), ShipKit.at(0, y, -0.255))
	return kit.build("Pack")


## The jetpack's two thruster pods, on the belt.
func _make_pods() -> Node3D:
	var out := Node3D.new()
	var kit := WornKit.new(9)
	kit.wear = 1.2
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color("#73bfff", 0.85)
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.262, 0.985, -0.07)
		kit.turned("bone", [Vector2(0.0, -0.13), Vector2(0.04, -0.125), Vector2(0.056, -0.1), Vector2(0.058, 0.08), Vector2(0.045, 0.115), Vector2(0, 0.13)],
			Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), at), 0.45, 0.2, 20, true)
		for y: float in [-0.055, 0.045]:
			kit.turned("gun", [Vector2(0.056, -0.011), Vector2(0.064, -0.009), Vector2(0.064, 0.009), Vector2(0.056, 0.011)],
				Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), at + Vector3(0, y, 0)))
		kit.turned("iron", [Vector2(0.03, 0.0), Vector2(0.05, 0.055), Vector2(0.046, 0.055), Vector2(0.026, 0.0)],
			Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, -0.115, 0)))
		kit.block("gun", Vector3(0.05, 0.06, 0.05), Transform3D(Basis.IDENTITY, at + Vector3(-s * 0.06, 0.03, 0)))
		var cone := CrewMesh.Builder.new()
		cone.add(glow, CrewMesh.cylinder(0.036, 0.0, 0.17), CrewMesh.place(Vector3(0, -0.085, 0)))
		var flame := cone.instance()
		flame.position = at + Vector3(0, -0.165, 0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visible = false
		out.add_child(flame)
		_flames.append(flame)
	out.add_child(kit.build("Pods"))
	return out


# --- The name and number -------------------------------------------------------------------

## Shows the picture of a look's name and number, drawn a frame later if there's none yet.
## Until then the suit has none.
func paint(look: Dictionary) -> void:
	var key := "%d/%s" % [look.number, look.name]
	if not _pictures.has(key):
		var canvas := SubViewport.new()
		canvas.size = Vector2i(512, 512)
		canvas.disable_3d = true
		canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
		canvas.add_child(Marks.new(str(look.number), look.name.to_upper()))
		add_child(canvas)
		await RenderingServer.frame_post_draw
		var image := canvas.get_texture().get_image()
		canvas.queue_free()
		image.generate_mipmaps()
		if _pictures.size() >= _MAX_PICTURES:
			_pictures.erase(_pictures.keys()[0])
		_pictures[key] = ImageTexture.create_from_image(image)
	_material.set_shader_parameter("marks", _pictures[key])


class Marks:
	extends Control

	var _texts: Array[String] = []


	func _init(number: String, called: String) -> void:
		_texts = [number, number, called]
		size = Vector2(512, 512)


	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		for i in 3:
			var at := MARK_FROM[i] * 512.0
			var font: Font = WornKit.LABEL_FONT if i == 2 else WornKit.STENCIL_FONT
			var text := _texts[i]
			if text == "":
				continue
			var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
			var high := font.get_ascent(100) * 0.72  # Capitals and digits.
			# The picture's meters aren't square.
			var meters := MARKS[i].z / at.z / (MARKS[i].w / at.w)
			var pixels := minf(at.w * 0.86 / high, at.z * 0.94 / wide * meters)
			draw_set_transform(Vector2(at.x + at.z / 2.0, at.y + at.w / 2.0), 0.0, Vector2(pixels / meters, pixels))
			draw_string(font, Vector2(-wide / 2.0, high / 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100, Color.WHITE)
