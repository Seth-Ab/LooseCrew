extends "res://scripts/ship/window_view.gd"
## The one sky round the Jerry-Rig v2, seen through every window and from outside. It's on the
## outside's visual layer, goes wherever the camera is, as if it were endlessly far, and follows
## ShipState on each peer as the bridge window always did (window_view.gd): nothing is sent.
##
## The ship flies toward -Z, so on the way the stars spread from a point ahead, pass the sides
## going aft and close in behind. Nothing turns or drifts as a whole. The planet is the place the
## ship is at: it slides aft out of sight on leaving, and grows where it belongs on arriving.

const SKY_SHADER := preload("res://scripts/ship/v2/v2_sky.gdshader")
const STARS_SHADER := preload("res://scripts/ship/v2/v2_stars.gdshader")
const PLANET_SHADER := preload("res://scripts/ship/v2/v2_planet.gdshader")
const LAYER := 2
## Stars that pass by, and stars so far that they never do.
const MOVING := 2600
const STILL := 2200
## How far out things are drawn (m), from the camera. Beyond every part of the ship.
const FAR := 450.0
const STAR_AT := 420.0
const PLANET_AT := 370.0
## Ahead and to starboard, a little up: in the bridge's glass and the starboard windows.
const HOME := Vector3(0.56, 0.1, -0.82)
const AFT := Vector3(0.55, -0.05, 0.83)
## Its radius seen from the ship, in degrees.
const PLANET_SPAN := 21.0

var _stars: MultiMeshInstance3D
var _planet: MeshInstance3D


func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = FAR
	sphere.height = FAR * 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	mesh = sphere
	material_override = _material(SKY_SHADER, -30)
	_quiet(self)
	_stars = MultiMeshInstance3D.new()
	_stars.name = "Stars"
	_stars.multimesh = _field()
	_stars.material_override = _material(STARS_SHADER, -20)
	_quiet(_stars)
	add_child(_stars)
	_planet = MeshInstance3D.new()
	_planet.name = "Planet"
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 64
	ball.rings = 32
	_planet.mesh = ball
	_planet.material_override = _material(PLANET_SHADER, 0)
	_quiet(_planet)
	add_child(_planet)
	_place_planet()


func show_trip(to_speed: float, on_the_way: bool, delta: float) -> void:
	super(to_speed, on_the_way, delta)
	var stars := _stars.material_override as ShaderMaterial
	stars.set_shader_parameter("travel", travel)
	stars.set_shader_parameter("flow", flow)
	_leaving = on_the_way
	_place_planet()


var _leaving := false


func _place_planet() -> void:
	var away := smoothstep(0.0, 1.0, planet_away)
	_planet.visible = away < 0.995
	var way := HOME.normalized()
	if _leaving:
		way = way.slerp(AFT.normalized(), away)
	var material_of := _planet.material_override as ShaderMaterial
	material_of.set_shader_parameter("centre", way * PLANET_AT)
	material_of.set_shader_parameter("radius", PLANET_AT * sin(deg_to_rad(PLANET_SPAN)) * (1.0 - away))


static func _material(shader: Shader, order: int) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	out.render_priority = order
	return out


## It casts no shadow, and is never culled: it goes with the camera.
static func _quiet(part: GeometryInstance3D) -> void:
	part.layers = LAYER
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)


## One quad per star. Its custom data: the angle round the ship's way, where on it it starts,
## how many 64ths of the flow it goes at (0 for one that stays), and a number of its own.
static func _field() -> MultiMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var out := MultiMesh.new()
	out.transform_format = MultiMesh.TRANSFORM_3D
	out.use_custom_data = true
	out.mesh = quad
	out.instance_count = MOVING + STILL
	var random := RandomNumberGenerator.new()
	random.seed = 4021
	for i in out.instance_count:
		out.set_instance_transform(i, Transform3D.IDENTITY)
		var rate := float(random.randi_range(13, 32)) / 64.0 if i < MOVING else 0.0
		out.set_instance_custom_data(i, Color(random.randf() * TAU, random.randf(), rate, random.randf()))
	return out
