class_name CrewBody
extends Node3D
## A crew member's visible body, built in code from a look (CrewLook) and posed
## every frame. It's modelled facing +Z with its feet at the origin, so a player
## (who faces -Z) holds it turned around.
##
## The body leans and turns as one piece (`_tilt`). The head, two hands and two
## feet hang off it, joined by bendy hoses with no elbows or knees. Each hand
## and foot is on a spring in world space, so free limbs trail and overshoot.
## A hand that's doing something is the exception: it has a target in `reach`
## and ends up exactly on it, with its arm stretching up to MAX_STRETCH.
##
## A look with a `species` has another body altogether, with elbows and knees: SuitFigure.
## It's still leaned, painted and told what to do from here.
##
## Nothing here is replicated. Player poses the body from what each peer already
## knows, so limbs differ a little between screens and working hands don't.

signal suit_painted

const ARM := 0.62
const LEG := 0.54
## How far a working arm may stretch, as a multiple of its length.
const MAX_STRETCH := 2.2
## From the wrist to the middle of the palm.
const PALM := 0.075
## How long a hand takes to get from where it was to what it reaches for.
const REACH_S := 0.15
## How loose the free limbs are, 0 to 1. A guess to tune in play.
const LOOSENESS := 0.55
## How much of the body's travel free limbs share without trailing behind it.
const TRAVEL_SHARE := 0.75
const MIDDLE := Vector3(0.0, 0.95, 0.0)
const EYES := Vector3(0.0, 1.6, 0.0)
const LIMBS: Array[StringName] = [&"hand_r", &"hand_l", &"foot_r", &"foot_l"]

## Hand and foot targets in meters, facing +Z (so the right hand is at -X).
## "turn" leans the body and "head" the head. "lift" floats the body up.
## "feet": standing on the floor. "exact": limbs that hold still at their target.
const POSES := {
	"stand": {"lift": 0.0, "turn": Vector3.ZERO, "head": Vector3.ZERO, "feet": true,
		"hand_r": Vector3(-0.35, 0.64, 0.07), "hand_l": Vector3(0.35, 0.64, 0.07),
		"foot_r": Vector3(-0.12, 0.1, 0), "foot_l": Vector3(0.12, 0.1, 0)},
	"wave": {"lift": 0.0, "turn": Vector3(0, 0, 0.04), "head": Vector3(-0.05, 0, -0.1), "feet": true,
		"hand_r": Vector3(-0.5, 1.56, 0.14), "hand_l": Vector3(0.35, 0.64, 0.07),
		"foot_r": Vector3(-0.13, 0.1, 0), "foot_l": Vector3(0.13, 0.1, 0)},
	"grip": {"lift": 0.36, "turn": Vector3(0.22, 0, -0.3), "head": Vector3(-0.25, 0, 0.12),
		"exact": [&"hand_r"],
		"hand_r": Vector3(-0.36, 1.66, 0.2), "hand_l": Vector3(0.5, 0.98, 0.25),
		"foot_r": Vector3(-0.16, 0.14, -0.3), "foot_l": Vector3(0.12, 0.06, -0.16)},
	"drift": {"lift": 0.42, "turn": Vector3(0.18, 0.3, 0.22), "head": Vector3(-0.1, 0, -0.12),
		"hand_r": Vector3(-0.62, 1.3, 0.3), "hand_l": Vector3(0.6, 1.02, 0.28),
		"foot_r": Vector3(-0.24, 0.12, -0.12), "foot_l": Vector3(0.24, 0.2, 0.2)},
	"catch": {"lift": 0.3, "turn": Vector3(0.12, 0, 0.1), "head": Vector3(-0.08, -0.2, 0), "stretch": true,
		"hand_r": Vector3(-0.46, 1.86, 0.78), "hand_l": Vector3(0.55, 0.95, -0.02),
		"foot_r": Vector3(-0.16, 0.12, -0.28), "foot_l": Vector3(0.2, 0.1, -0.12)},
	"carry": {"lift": 0.0, "turn": Vector3(-0.06, 0, 0), "head": Vector3(0.05, 0, 0), "feet": true,
		"exact": [&"hand_r", &"hand_l"],
		"hand_r": Vector3(-0.19, 0.85, 0.35), "hand_l": Vector3(0.19, 0.85, 0.35),
		"foot_r": Vector3(-0.14, 0.1, 0.02), "foot_l": Vector3(0.14, 0.1, -0.02)},
	"out": {"lift": 0.42, "turn": Vector3(0.3, -0.2, 0.16), "head": Vector3(0.42, 0.1, 0.22),
		"hand_r": Vector3(-0.38, 1.0, 0.42), "hand_l": Vector3(0.42, 0.95, 0.4),
		"foot_r": Vector3(-0.16, 0.16, -0.12), "foot_l": Vector3(0.18, 0.12, -0.02)},
	# In a ball turret's seat. The hands and feet go where BallTurret says.
	"sit": {"lift": 0.27, "seat": true, "turn": Vector3.ZERO, "head": Vector3.ZERO,
		"hand_r": Vector3(-0.3, 0.87, 0.48), "hand_l": Vector3(0.3, 0.87, 0.48),
		"foot_r": Vector3(-0.16, 0.45, 0.43), "foot_l": Vector3(0.16, 0.45, 0.43)},
	# Blacked out with gravity on: flat on the floor.
	"collapsed": {"lift": -0.72, "turn": Vector3(-1.5, 0, 0.1), "head": Vector3(-0.1, 0.3, 0.2),
		"hand_r": Vector3(-0.55, 0.95, -0.12), "hand_l": Vector3(0.5, 1.25, -0.12),
		"foot_r": Vector3(-0.2, 0.1, -0.06), "foot_l": Vector3(0.24, 0.12, -0.06)},
	# Flying with the jetpack: legs trail below the pods.
	"fly": {"lift": 0.0, "turn": Vector3(0.1, 0, 0), "head": Vector3.ZERO,
		"hand_r": Vector3(-0.42, 0.78, 0.2), "hand_l": Vector3(0.42, 0.78, 0.2),
		"foot_r": Vector3(-0.14, 0.12, -0.2), "foot_l": Vector3(0.14, 0.16, -0.12)},
}

## [torso width, limb width]
const _BUILDS := {"standard": [1.0, 1.0], "stout": [1.2, 1.2], "lanky": [0.86, 0.84]}
const _GEAR := Color("#33363d")
const _MAX_TEXTURES := 24

static var _torso: ArrayMesh
static var _hose_mesh: ArrayMesh
static var hose_shader: Shader = preload("res://scripts/player/crew_hose.gdshader")
static var _suit_textures := {}


## A point on a spring, in world space.
class Spring:
	var position := Vector3.ZERO
	var velocity := Vector3.ZERO

	func stop(at: Vector3) -> void:
		position = at
		velocity = Vector3.ZERO

	func follow(target: Vector3, stiffness: float, damping: float, delta: float) -> void:
		var left := minf(delta, 0.05)
		while left > 0.0:
			var step := minf(left, 0.008)
			velocity += (target - position) * stiffness * step
			velocity *= exp(-damping * step)
			position += velocity * step
			left -= step


class Limb:
	extends Spring
	var is_arm: bool
	var side: float  # -1 right, 1 left
	var length: float
	var hose: ShaderMaterial
	var end: Node3D
	var fingers: Node3D
	# Working hands: how far into reaching for the target, 0 to 1.
	var reached := 0.0
	var reach_from := Vector3.ZERO


## What each working hand is on: limb name -> the palm's place in the world.
var reach := {}
## How each of them holds it, for a figure with fingers: see CrewGrip.
var holds := {}
## A figure's feet on a ladder: limb name -> {"at": the ankle in the world, "facing": where the
## toes point}. And its pose while it holds on, instead of POSES' "grip": see CrewHold.
var steps := {}
var grip_pose := {}
## How far a figure's body swings about its eyes, as an axis times an angle in its own space.
var swing_goal := Vector3.ZERO
## A figure's reaction to touching crewmates, or null: see CrewBump.
var bump: CrewBump
## Which way the head looks in the world, or null to take it from the pose.
var look_basis: Variant = null
## Walking: how far through a two-step stride, in radians, and how big a step.
var stride := 0.0
var stride_size := 0.0
## The point the body leans about, and whether poses may float the body up.
var pivot := MIDDLE
var floats := true
var looseness := LOOSENESS
## How hard the jetpack is thrusting, 0 to 1.
var thrust := 0.0
## How wide the mouth is open in talking, 0 to 1.
var talk := 0.0
var look: Dictionary
## The body of a species, or null for today's.
var figure: SuitFigure
## Seconds since it was made, started anywhere so that no two breathe together.
var time: float:
	get:
		return _time + _phase

var _tilt := Node3D.new()
var _neck: Node3D
var _head: CrewHead
var _limbs := {}
var _harness: Node3D
var _jetpack: Node3D
var _flames: Array[MeshInstance3D] = []
var _torso_material: StandardMaterial3D
var _width := 1.0
var _closed := false
var _tank_on := false
var _jetpack_on := false
var _lift := 0.0
var _swing := Spring.new()
var _turn := Vector3.ZERO
var _head_turn := Vector3.ZERO
var _settled := false
var _last_origin := Vector3.ZERO
var _phase := randf() * 6.0
var _time := 0.0
var _painting := ""
var _figure_painted: SuitFigure
var _pose_name := ""


func _init() -> void:
	add_child(_tilt)


func _enter_tree() -> void:
	if not look.is_empty():
		_paint_suit()


## Rebuilds the body for `new_look`, which must be sanitized. Pose and springs
## carry on.
func set_look(new_look: Dictionary) -> void:
	if look == new_look:
		return
	look = new_look.duplicate()
	for child in _tilt.get_children():
		_tilt.remove_child(child)
		child.queue_free()
	_flames.clear()
	figure = null
	if look.has("species"):
		_limbs.clear()
		figure = SuitFigure.new(look)
		_tilt.add_child(figure)
		_settled = false
		figure.set_gear(_tank_on, _jetpack_on)
		if is_inside_tree():
			_paint_suit()
		return
	_width = _BUILDS[look.build][0]
	_build()
	_head.set_closed(_closed)
	set_gear(_tank_on, _jetpack_on)
	if is_inside_tree():
		_paint_suit()


func is_built() -> bool:
	return not look.is_empty()


## Shows the harness and breather of a worn air tank (the tank itself is an
## Item) and the jetpack's hip pods.
func set_gear(tank: bool, jetpack: bool) -> void:
	_tank_on = tank
	_jetpack_on = jetpack
	if figure:
		figure.set_gear(tank, jetpack)
		return
	_harness.visible = tank
	_head.set_breather(tank)
	_jetpack.visible = jetpack


## Snaps to the next pose instead of easing into it.
func settle() -> void:
	_settled = false


## The body's lean, for placing what it wears.
func body_transform() -> Transform3D:
	return _tilt.global_transform * figure.chest_turn() if figure else _tilt.global_transform


## Where a limb's palm (or ankle) is, in the world.
func limb_position(limb: StringName) -> Vector3:
	if figure:
		return figure.grip_position(limb) if limb in SuitFigure.HANDS else figure.foot_position(limb)
	var end: Node3D = _limbs[limb].end
	return end.to_global(Vector3.DOWN * PALM) if _limbs[limb].is_arm else end.global_position


# --- Building ------------------------------------------------------------------

func _build() -> void:
	var limb_width: float = _BUILDS[look.build][1]
	var suit := CrewLook.color("suit_color", look.suit_color)
	var trim := CrewLook.color("trim_color", look.trim_color)
	var two_tone: bool = look.suit == "dungarees" or look.suit == "jacket"
	var sleeve := trim if two_tone else suit
	var leg := Color("#3f434c") if look.suit == "jacket" else suit
	var cuff := CrewMesh.material(suit if two_tone else trim)

	if _torso == null:
		_torso = CrewSuit.torso()
	var torso := MeshInstance3D.new()
	torso.mesh = _torso
	torso.scale = Vector3(_width, 1.0, 0.82 * sqrt(_width))
	_torso_material = StandardMaterial3D.new()
	_torso_material.roughness = 0.92
	_torso_material.albedo_color = suit
	_torso_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	torso.material_override = _torso_material
	_tilt.add_child(torso)

	var joints := CrewMesh.Builder.new()
	joints.add(CrewMesh.material(suit if look.suit == "vest" else trim), CrewMesh.torus(0.088, 0.027),
		CrewMesh.place(Vector3(0, 1.262, 0)))
	for s: float in [-1.0, 1.0]:
		joints.add(CrewMesh.material(sleeve, 0.92), CrewMesh.ball(), CrewMesh.place(
			Vector3(s * 0.158 * _width, 1.128, 0), Vector3(0.079, 0.079, 0.077) * limb_width))
		joints.add(CrewMesh.material(leg, 0.92), CrewMesh.ball(), CrewMesh.place(
			Vector3(s * 0.098 * _width, 0.61, 0), Vector3(0.112, 0.1, 0.112) * limb_width))
	_tilt.add_child(joints.instance())

	_neck = Node3D.new()
	_neck.position = Vector3(0, 1.27, 0)
	_head = CrewHead.new(look)
	_head.position = Vector3(0, 0.27, 0)
	_neck.add_child(_head)
	_tilt.add_child(_neck)

	for id in LIMBS:
		if not _limbs.has(id):
			_limbs[id] = Limb.new()
		var limb: Limb = _limbs[id]
		limb.is_arm = id.begins_with("hand")
		limb.side = -1.0 if id.ends_with("_r") else 1.0
		limb.length = ARM if limb.is_arm else LEG
		if limb.is_arm:
			_add_hose(limb, sleeve, 0.073 * limb_width, 0.056 * limb_width)
			_build_hand(limb, cuff, sqrt(limb_width))
		else:
			_add_hose(limb, leg, 0.108 * limb_width, 0.084 * limb_width)
			_build_foot(limb, sqrt(limb_width))
	_build_harness()
	_build_jetpack(trim)


func _add_hose(limb: Limb, color: Color, start: float, end: float) -> void:
	if _hose_mesh == null:
		_hose_mesh = make_hose_mesh()
	limb.hose = ShaderMaterial.new()
	limb.hose.shader = hose_shader
	limb.hose.set_shader_parameter("color", color)
	limb.hose.set_shader_parameter("start_radius", start)
	limb.hose.set_shader_parameter("end_radius", end)
	var node := MeshInstance3D.new()
	node.mesh = _hose_mesh
	node.material_override = limb.hose
	# The shader moves the vertices, so the mesh's own bounds are meaningless.
	node.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	_tilt.add_child(node)
	limb.end = Node3D.new()
	_tilt.add_child(limb.end)


static func make_hose_mesh() -> ArrayMesh:
	const ALONG := 18
	const AROUND := 14
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in ALONG + 1:
		for j in AROUND + 1:
			var angle := TAU * j / AROUND
			vertices.append(Vector3(cos(angle), -float(i) / ALONG, sin(angle)))
			normals.append(Vector3(cos(angle), 0.0, sin(angle)))
			uvs.append(Vector2(float(i) / ALONG, float(j) / AROUND))
			if i < ALONG and j < AROUND:
				var a := i * (AROUND + 1) + j
				var b := a + AROUND + 1
				indices.append_array([a, b, a + 1, b, b + 1, a + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_hand(limb: Limb, cuff: Material, width: float) -> void:
	var glove := CrewMesh.material(Color("#3a3d45"))
	var palm := CrewMesh.Builder.new()
	palm.add(cuff, CrewMesh.cylinder(0.069, 0.066, 0.05), CrewMesh.place(Vector3(0, 0.03, 0), Vector3(width, 1, width)))
	palm.add(glove, CrewMesh.ball(), CrewMesh.place(Vector3(0, -0.055, 0), Vector3(0.077, 0.074, 0.05)))
	palm.add(glove, CrewMesh.capsule(0.026, 0.045), CrewMesh.place(
		Vector3(-limb.side * 0.066, -0.045, 0.03), Vector3.ONE, Vector3(0, 0, -limb.side * 0.55)))
	limb.end.add_child(palm.instance())
	var fingers := CrewMesh.Builder.new()
	for i in 3:
		fingers.add(glove, CrewMesh.capsule(0.0265, 0.05), CrewMesh.place(Vector3((i - 1) * 0.043, -0.028, 0)))
	limb.fingers = fingers.instance()
	limb.fingers.position = Vector3(0, -0.1, 0.004)
	limb.end.add_child(limb.fingers)


func _build_foot(limb: Limb, width: float) -> void:
	var boot := CrewMesh.material(_GEAR)
	var foot := CrewMesh.Builder.new()
	foot.add(boot, CrewMesh.cylinder(0.101, 0.092, 0.11), CrewMesh.place(Vector3(0, 0.035, 0), Vector3(width, 1, width)))
	foot.add(boot, CrewMesh.ball(), CrewMesh.place(Vector3(0, -0.035, 0.05), Vector3(0.088, 0.07, 0.145)))
	foot.add(CrewMesh.material(ShipKit.color("steel")), CrewMesh.cylinder(1, 1, 1, 28),
		CrewMesh.place(Vector3(0, -0.087, 0.05), Vector3(0.086, 0.026, 0.143)))
	limb.end.add_child(foot.instance())


func _build_harness() -> void:
	var strap := CrewMesh.material(_GEAR)
	var b := CrewMesh.Builder.new()
	b.add(strap, CrewMesh.box(Vector3(0.24, 0.42, 0.1)), CrewMesh.place(Vector3(0, 1.02, -0.225)))
	for s: float in [-1.0, 1.0]:
		b.add(strap, CrewMesh.tube(PackedVector3Array([Vector3(s * 0.1, 0.86, -0.2 * _width),
			Vector3(s * 0.215 * _width, 0.95, 0), Vector3(s * 0.15 * _width, 1.04, 0.168 * sqrt(_width)),
			Vector3(s * 0.125, 1.19, 0.115), Vector3(s * 0.115, 1.25, 0), Vector3(s * 0.1, 1.2, -0.16)]), 0.017))
	_harness = b.instance()
	_tilt.add_child(_harness)


func _build_jetpack(trim: Color) -> void:
	_jetpack = Node3D.new()
	_tilt.add_child(_jetpack)
	var b := CrewMesh.Builder.new()
	b.add(CrewMesh.material(_GEAR), CrewMesh.torus(0.212, 0.024),
		CrewMesh.place(Vector3(0, 0.76, 0), Vector3(_width, 1, 0.84 * sqrt(_width))))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color("#73bfff", 0.85)
	for s: float in [-1.0, 1.0]:
		var x := s * (0.212 * _width + 0.05)
		b.add(CrewMesh.material(trim, 0.4), CrewMesh.capsule(0.055, 0.15), CrewMesh.place(Vector3(x, 0.76, -0.09)))
		b.add(CrewMesh.material(ShipKit.color("steel"), 0.4, 0.5), CrewMesh.cylinder(0.032, 0.05, 0.05),
			CrewMesh.place(Vector3(x, 0.605, -0.09)))
		var cone := CrewMesh.Builder.new()
		cone.add(glow, CrewMesh.cylinder(0.036, 0.0, 0.17), CrewMesh.place(Vector3(0, -0.085, 0)))
		var flame := cone.instance()
		flame.position = Vector3(x, 0.585, -0.09)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_jetpack.add_child(flame)
		_flames.append(flame)
	_jetpack.add_child(b.instance())


## Draws the suit's number, name and cut into a texture, a frame later. Until
## then the torso is the plain suit color, or keeps the texture it had.
func _paint_suit() -> void:
	if figure:
		if DisplayServer.get_name() != "headless":
			_paint_figure(figure)
		return
	var key := CrewSuit.key(look)
	if _suit_textures.has(key):
		_wear_texture(key)
		return
	if DisplayServer.get_name() == "headless" or _painting == key:
		return
	_painting = key
	var canvas := SubViewport.new()
	canvas.size = CrewSuit.SIZE
	canvas.disable_3d = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
	canvas.add_child(CrewSuit.new(look))
	add_child(canvas)
	await RenderingServer.frame_post_draw
	var image := canvas.get_texture().get_image()
	canvas.queue_free()
	image.generate_mipmaps()
	if _suit_textures.size() >= _MAX_TEXTURES:
		_suit_textures.erase(_suit_textures.keys()[0])
	_suit_textures[key] = ImageTexture.create_from_image(image)
	if _painting == key:
		_painting = ""
	if CrewSuit.key(look) == key:
		_wear_texture(key)


func _wear_texture(key: String) -> void:
	_torso_material.albedo_texture = _suit_textures[key]
	_torso_material.albedo_color = Color.WHITE
	suit_painted.emit()


func _paint_figure(which: SuitFigure) -> void:
	await which.paint(look)
	_figure_painted = which
	suit_painted.emit()


func is_painted() -> bool:
	if figure:
		return _figure_painted == figure
	return _torso_material.albedo_texture != null


# --- Posing --------------------------------------------------------------------

## Moves toward `pose_name` (a POSES key). Call it once a frame, after placing
## this node and setting `reach`, `look_basis` and the rest.
func tick(delta: float, pose_name: String) -> void:
	var pose: Dictionary = (SuitFigure.POSES if figure else POSES)[pose_name]
	if figure and pose_name == "grip" and not grip_pose.is_empty():
		pose = grip_pose
	_pose_name = pose_name
	var standing: bool = pose.get("feet", false)
	var limp := pose_name == "out" or pose_name == "collapsed"
	_time += delta
	var t := _time
	var ease := 1.0 - exp(-7.0 * delta) if _settled else 1.0
	var lift: float = pose.lift if floats or pose.lift < 0.0 or pose.get("seat", false) else 0.0
	_lift = lerpf(_lift, lift, ease)
	_turn = _turn.lerp(pose.turn, ease)
	if figure and limp:
		# It leans by itself (SuitLimp).
		_lift = 0.0
		_turn = Vector3.ZERO
	_head_turn = _head_turn.lerp(pose.head, ease)
	if limp != _closed:
		_closed = limp
		if figure == null:
			_head.set_closed(limp)
	var sway := 0.0 if standing or pose_name == "collapsed" or figure and limp else 1.0
	var breath := sin(t * 2.1 + _phase)

	_tilt.basis = Basis.from_euler(_turn + Vector3(sway * 0.05 * sin(t * 0.7 + _phase), 0.0,
		sway * 0.06 * sin(t * 0.6 + _phase)), EULER_ORDER_XYZ)
	if figure:
		if _settled and not limp:
			_swing.follow(swing_goal, 38.0, 4.2, delta)
		else:
			_swing.stop(Vector3.ZERO if limp else swing_goal)
		if _swing.position.length() > 0.0001:
			_tilt.basis = Basis(_swing.position.normalized(), _swing.position.length()) * _tilt.basis
	var bob := sway * 0.05 * sin(t * 0.9 + _phase) if floats and pose_name != "grip" else 0.0
	if figure == null:
		bob += absf(sin(stride)) * stride_size * 0.12
	_tilt.position = pivot - _tilt.basis * pivot + Vector3.UP * (_lift + bob)
	var blink := 0.12 if fmod(t + _phase, 3.7) < 0.13 else 1.0
	if figure:
		var moved := _travel()
		figure.pose(self, pose, pose_name, delta, moved, not _settled, blink)
		_settled = true
		return

	if look_basis is Basis and not limp:
		var turn := (_tilt.global_basis.inverse() * (look_basis as Basis)).get_rotation_quaternion()
		# A head only turns so far on its neck.
		_neck.quaternion = Quaternion.IDENTITY.slerp(turn, minf(1.0, 0.95 / maxf(turn.get_angle(), 0.001)))
	else:
		_neck.rotation = _head_turn + Vector3(0.015 * breath, 0.06 * sin(t * 0.5 + _phase), 0.0)
	_head.set_eye_openness(blink)
	_head.set_talk(talk)
	var blast := thrust * (0.8 + 0.25 * sin(t * 40.0 + _phase))
	for flame in _flames:
		flame.visible = blast > 0.05
		flame.scale = Vector3(1.0, maxf(blast, 0.01), 1.0)

	var travel := _travel()
	for id in LIMBS:
		_pose_limb(_limbs[id], id, pose, delta, travel, standing, breath)
	_settled = true


## How far it has moved since the last frame.
func _travel() -> Vector3:
	var origin := global_position
	var travel := origin - _last_origin if _settled else Vector3.ZERO
	_last_origin = origin
	if travel.length() > 1.5:  # A respawn or a snap, not a move.
		_settled = false
	return travel


func _pose_limb(limb: Limb, id: StringName, pose: Dictionary, delta: float, travel: Vector3,
		standing: bool, breath: float) -> void:
	var s := limb.side
	var root := Vector3(s * 0.165 * _width, 1.135, 0.0) if limb.is_arm else Vector3(s * 0.098 * _width, 0.6, 0.0)
	var goal: Vector3 = pose[id]
	var exact: bool = pose.get("exact", []).has(id)
	var working := reach.has(id)
	if limb.is_arm:
		if not pose.get("exact", []).has(&"hand_l"):
			goal.x += s * (_width - 1.0) * 0.16
		if _pose_name == "wave" and id == &"hand_r":
			goal.x += 0.1 * sin(_time * 7.0)
		if standing:
			goal.y += 0.006 * breath
			goal.z += sin(stride) * s * stride_size
	elif standing and stride_size > 0.0:
		goal.z -= sin(stride) * s * stride_size
		goal.y += maxf(-cos(stride) * s, 0.0) * stride_size * 0.5
	if not standing and not exact:
		goal.y += 0.04 * sin(_time * 1.1 + _phase + s + (0.0 if limb.is_arm else 2.0))
		goal.z += 0.05 * cos(_time * 0.8 + _phase + s * 2.0)

	var target := _tilt.to_global(goal)
	if working:
		# Put the palm, not the wrist, on the target.
		var palm: Vector3 = reach[id]
		var from := _tilt.to_global(root)
		target = palm - from.direction_to(palm) * PALM
	if not _settled:
		limb.position = target
		limb.velocity = Vector3.ZERO
		limb.reached = 1.0 if working else 0.0
	elif working:
		if limb.reached == 0.0:
			limb.reach_from = _tilt.to_local(limb.position)
		limb.reached = minf(limb.reached + delta / REACH_S, 1.0)
		limb.position = _tilt.to_global(limb.reach_from).lerp(target, smoothstep(0.0, 1.0, limb.reached))
		limb.velocity = Vector3.ZERO
	elif not limb.is_arm and standing:
		limb.reached = 0.0
		limb.position = (limb.position + travel).lerp(target, 1.0 - exp(-30.0 * delta))
		limb.velocity = Vector3.ZERO
	else:
		limb.reached = 0.0
		limb.position += travel * TRAVEL_SHARE
		var stiffness := 700.0 if exact else lerpf(420.0, 34.0, looseness)
		var damping := 2.0 * sqrt(stiffness) * (1.0 if exact else lerpf(1.0, 0.2, looseness))
		limb.follow(target, stiffness, damping, delta)

	var tip := _tilt.to_local(limb.position)
	var stretch := MAX_STRETCH if working or (pose.get("stretch", false) and id == &"hand_r") else 1.06
	tip = root + (tip - root).limit_length(limb.length * stretch)
	var along := _bend_hose(limb, root, tip)
	if working:
		along = root.direction_to(tip)
	_turn_end(limb, tip, along, standing)
	if limb.fingers:
		var curl := -0.45
		if working or exact:
			curl = -1.5
		elif id == &"hand_r" and (_pose_name == "wave" or pose.get("stretch", false)):
			curl = -0.1
		limb.fingers.rotation.x = curl


## Bends the hose from `from` to `to`. Returns which way it points at the end.
func _bend_hose(limb: Limb, from: Vector3, to: Vector3) -> Vector3:
	var span := to - from
	var distance := maxf(span.length(), 0.001)
	var direction := span / distance if span.length() > 0.001 else Vector3.DOWN
	var pole := Vector3(limb.side * 0.8, -0.35, -0.7) if limb.is_arm else Vector3(limb.side * 0.15, 0, 1)
	var side := pole - direction * pole.dot(direction)
	side = side.normalized() if side.length() > 0.01 else direction.cross(Vector3.RIGHT).normalized()
	var slack := sqrt(maxf(limb.length * limb.length - distance * distance, 0.0)) * 0.5
	var bend := (from + to) * 0.5 + side * slack * 1.25
	limb.hose.set_shader_parameter("start", from)
	limb.hose.set_shader_parameter("bend", bend)
	limb.hose.set_shader_parameter("end", to)
	limb.hose.set_shader_parameter("across", direction.cross(side).normalized())
	limb.hose.set_shader_parameter("thin", sqrt(minf(1.0, limb.length / distance)))
	return (to - bend).normalized()


func _turn_end(limb: Limb, tip: Vector3, along: Vector3, standing: bool) -> void:
	limb.end.position = tip
	if not limb.is_arm and standing:
		limb.end.basis = Basis.IDENTITY
		return
	var up := -along
	var front := Vector3.BACK if absf(up.z) <= 0.85 else Vector3(0, -signf(up.z), 0)
	front = (front - up * front.dot(up)).normalized()
	limb.end.basis = Basis(up.cross(front), up, front)
