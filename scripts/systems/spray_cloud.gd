class_name SprayCloud
extends GPUParticles3D
## The white cloud from a fire extinguisher's horn, blown along this node's -Z. Only looks:
## each peer draws its own, from whether the extinguisher sprays, and nothing is sent for it.
## What it leaves in the air stays where it was sprayed, drifts out and fades.

const LIFE_S := 1.7
const PUFFS := 220
## How fast the air stops a puff (m/s²). With the speed it leaves at, that's how far it gets.
const DRAG := 8.0
const SPREAD_DEG := 9.0
## How fast it sinks with gravity on (m/s²).
const SINK := 0.5

static var _look: QuadMesh

var _blown := ParticleProcessMaterial.new()


func _init() -> void:
	name = "Cloud"
	emitting = false
	amount = PUFFS
	lifetime = LIFE_S
	local_coords = false
	draw_order = DRAW_ORDER_VIEW_DEPTH
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Whoever sprays without gravity leaves the cloud behind, so it's far ahead of the horn.
	visibility_aabb = AABB(Vector3(-4, -4, -12), Vector3(8, 8, 14))
	_blown.direction = Vector3.FORWARD
	_blown.spread = SPREAD_DEG
	_blown.gravity = Vector3.ZERO
	_blown.damping_min = DRAG
	_blown.damping_max = DRAG
	_blown.angle_min = 0.0
	_blown.angle_max = 360.0
	_blown.scale_min = 0.8
	_blown.scale_max = 1.2
	var grows := Curve.new()
	grows.add_point(Vector2(0.0, 0.17))
	grows.add_point(Vector2(0.4, 0.6))
	grows.add_point(Vector2(1.0, 1.0))
	_blown.scale_curve = CurveTexture.new()
	_blown.scale_curve.curve = grows
	var fades := Gradient.new()
	fades.set_color(0, Color(1, 1, 1, 0.55))
	fades.set_color(1, Color(1, 1, 1, 0))
	fades.add_point(0.45, Color(1, 1, 1, 0.2))
	_blown.color_ramp = GradientTexture1D.new()
	_blown.color_ramp.gradient = fades
	process_material = _blown
	draw_pass_1 = _puff()


## `far` is how far the cloud gets from the horn before it stops, in meters.
func show_spray(on: bool, far := 0.0) -> void:
	if on:
		var speed := sqrt(2.0 * DRAG * maxf(far, 0.05))
		_blown.initial_velocity_min = speed * 0.75
		_blown.initial_velocity_max = speed
		_blown.gravity = Vector3.DOWN * (SINK if GameState.gravity_on else 0.0)
	if emitting != on:
		emitting = on


## One soft puff, lit by the room, so that it's red in an alarm.
static func _puff() -> QuadMesh:
	if _look:
		return _look
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(1, Color(1, 1, 1, 0))
	soft.add_point(0.5, Color(1, 1, 1, 0.45))
	var picture := GradientTexture2D.new()
	picture.gradient = soft
	picture.width = 64
	picture.height = 64
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = picture
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.roughness = 1.0
	paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	paint.proximity_fade_enabled = true
	paint.proximity_fade_distance = 0.25
	# Thin right in front of the eyes, so that whoever sprays still sees where to.
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 0.3
	paint.distance_fade_max_distance = 1.6
	_look = QuadMesh.new()
	_look.size = Vector2(0.75, 0.75)
	_look.material = paint
	return _look
