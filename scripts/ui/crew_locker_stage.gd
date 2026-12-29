class_name CrewLockerStage
extends SubViewport
## The 3D side of the crew locker: up to six crew members standing in a stretch
## of the Jerry-Rig's octagonal hall. It has its own world, so it never touches
## the ship behind the menu. The hall's section and colors match
## scenes/ship/jerry_rig.tscn, but it's only scenery.

const LIGHTS := {"ship": "Ship light", "alarm": "Alarm", "shape": "Silhouette"}
const MIN_DISTANCE := 1.2
const MAX_DISTANCE := 10.0
## Closer than this the camera frames the face.
const FACE_DISTANCE := 2.4
const _FOV := 44.0
const _NEAR := 0.05
const _SECTION: Array[Vector2] = [Vector2(-0.9, 0), Vector2(0.9, 0), Vector2(1.35, 0.45),
	Vector2(1.35, 2.55), Vector2(0.9, 3), Vector2(-0.9, 3), Vector2(-1.35, 2.55), Vector2(-1.35, 0.45)]
const _HALL_BACK := -7.0
const _HALL_FRONT := 13.0
## Where each crew member stands in the line-up, the edited one first. The flat floor is 0.9
## either side, and those behind look out between the ones in front.
const _LINE_UP: Array[Vector3] = [Vector3.ZERO, Vector3(-0.85, 0, -0.25), Vector3(0.85, 0, -0.25),
	Vector3(-0.4, 0, -1.1), Vector3(0.42, 0, -1.1), Vector3(-0.87, 0, -2.2)]
## How far each of them turns away from the edited one's yaw.
const _TURNS: Array[float] = [0.0, 0.18, -0.18, 0.1, -0.1, 0.2]

## Which way the edited crew member faces. The view eases toward these.
var yaw := 0.0
var distance := 3.6
var pose := "stand"
var light := "ship"

var _bodies: Array[CrewBody] = []
var _yaws: Array[float] = []
var _hall := Node3D.new()
var _rail: MeshInstance3D
var _camera := Camera3D.new()
var _environment := Environment.new()
var _sky_light: ShaderMaterial
var _key := SpotLight3D.new()
var _rim := OmniLight3D.new()
var _alarm := OmniLight3D.new()
var _shown_distance := 3.6
var _shown_height := 1.0
var _time := 0.0


func _init() -> void:
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _ready() -> void:
	add_child(_hall)
	_build_hall()
	_build_lights()
	_camera.projection = Camera3D.PROJECTION_FRUSTUM
	_camera.near = _NEAR
	_camera.far = 60.0
	add_child(_camera)
	var rail := CrewMesh.Builder.new()
	rail.add(CrewMesh.material(ShipKit.color("grip"), 0.4, 0.2), CrewMesh.cylinder(0.025, 0.025, 2.55),
		CrewMesh.place(Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 2.0)))
	_rail = rail.instance()
	add_child(_rail)


static func _make_tank() -> Node3D:
	var tank := CrewMesh.Builder.new()
	tank.add(CrewMesh.material(Color("#c7ccd6"), 0.45), CrewMesh.capsule(0.14, 0.32, 24))
	tank.add(CrewMesh.material(ShipKit.color("pale")), CrewMesh.cylinder(0.145, 0.145, 0.12), CrewMesh.place(Vector3(0, 0.05, 0)))
	tank.add(CrewMesh.material(Color("#33363d")), CrewMesh.cylinder(0.04, 0.05, 0.1), CrewMesh.place(Vector3(0, 0.33, 0)))
	return tank.instance()


## Shows these looks, the edited crew member's first.
func show_crew(looks: Array) -> void:
	looks = looks.slice(0, _LINE_UP.size())
	while _bodies.size() < looks.size():
		var body := CrewBody.new()
		body.position = _LINE_UP[_bodies.size()]
		var tank := _make_tank()
		tank.name = "Tank"
		body.add_child(tank)
		add_child(body)
		_bodies.append(body)
		_yaws.append(yaw)
	for i in _bodies.size():
		_bodies[i].visible = i < looks.size()
		if i < looks.size():
			_bodies[i].set_look(looks[i])


## Jumps to the current distance and turn.
func settle() -> void:
	_shown_distance = distance
	for i in _bodies.size():
		_yaws[i] = yaw
		_bodies[i].settle()


func _process(delta: float) -> void:
	_time += delta
	var ease := 1.0 - exp(-8.0 * delta)
	var posed: Dictionary = CrewBody.POSES[pose]
	var shown := 0
	for i in _bodies.size():
		var body := _bodies[i]
		if not body.visible:
			continue
		shown += 1
		_yaws[i] = lerpf(_yaws[i], yaw + _TURNS[i], ease)
		body.rotation.y = _yaws[i]
		body.tick(delta, pose)
		var tank: Node3D = body.get_node("Tank")
		tank.visible = pose == "carry"
		tank.position = body.body_transform().origin - body.global_position + Vector3(0, 0.86, 0.42)
	_rail.visible = pose == "grip"
	if _rail.visible:
		var palm := _bodies[0].limb_position(&"hand_r")
		_rail.position = Vector3(0, palm.y, palm.z)
	_apply_light()

	var close := _shown_distance < FACE_DISTANCE
	var standing: bool = posed.get("feet", false)
	_shown_distance = lerpf(_shown_distance, distance, ease)
	var height := 1.0 if standing else 1.34
	if close:
		height = lerpf(1.42, 1.0, smoothstep(1.6, FACE_DISTANCE, _shown_distance)) if standing \
			else 1.55 + posed.lift * 0.8
	_shown_height = lerpf(_shown_height, height, ease)
	# Step back in a narrow view so nobody is cut off.
	var aspect := size.x / maxf(size.y, 1.0)
	var back := _shown_distance * maxf(1.0, (0.98 if shown > 1 else 0.6) / aspect)
	_camera.position = Vector3(0, _shown_height + 0.18, back)
	_camera.look_at(Vector3(0, _shown_height - 0.02, 0))
	_camera.size = 2.0 * _NEAR * tan(deg_to_rad(_FOV / 2.0))
	_camera.frustum_offset = Vector2(0, -_camera.size * (0.02 if close else 0.06))


func _apply_light() -> void:
	var alarm := light == "alarm"
	var shape := light == "shape"
	_hall.visible = not shape
	_environment.background_color = Color("#e9ebee") if shape else Color("#4d525c")
	_environment.fog_enabled = not shape
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if shape \
		else Environment.AMBIENT_SOURCE_SKY
	_environment.ambient_light_energy = 0.16 if alarm else 0.62
	_key.visible = not shape
	_rim.visible = not shape
	_key.light_energy = 0.1 if alarm else 1.25
	_rim.light_energy = 0.1 if alarm else 0.75
	_alarm.visible = alarm
	_alarm.light_energy = 0.5 + 2.2 * (0.5 + 0.5 * sin(_time * TAU))


func _build_lights() -> void:
	# Light from above is cooler and brighter than what bounces off the floor.
	var shader := Shader.new()
	shader.code = """shader_type sky;
void sky() {
	vec3 up = vec3(0.791, 0.847, 1.0);
	vec3 down = vec3(0.144, 0.122, 0.107);
	COLOR = mix(down, up, clamp(EYEDIR.y * 0.75 + 0.5, 0.0, 1.0));
}"""
	_sky_light = ShaderMaterial.new()
	_sky_light.shader = shader
	var sky := Sky.new()
	sky.sky_material = _sky_light
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_environment.background_mode = Environment.BG_COLOR
	_environment.sky = sky
	_environment.ambient_light_color = Color.BLACK  # For the silhouettes.
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_environment.tonemap_exposure = 0.7
	_environment.tonemap_white = 6.0
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_light_color = Color("#4d525c")
	_environment.fog_depth_begin = 9.0
	_environment.fog_depth_end = 26.0
	_environment.fog_density = 1.0
	var world := WorldEnvironment.new()
	world.environment = _environment
	add_child(world)

	_key.light_color = Color("#fff1dc")
	_key.spot_range = 16.0
	_key.spot_attenuation = 0.0
	_key.spot_angle = 43.0
	_key.shadow_enabled = true
	_key.shadow_normal_bias = 1.0
	_key.shadow_bias = 0.03
	_key.position = Vector3(1.05, 2.75, 3.6)
	add_child(_key)
	_key.look_at(Vector3(0, 0.9, 0))
	_rim.light_color = Color("#bcd6ff")
	_rim.omni_range = 7.0
	_rim.omni_attenuation = 0.5
	_rim.position = Vector3(-0.7, 2.6, -1.7)
	add_child(_rim)
	_alarm.light_color = Color("#ff1a0d")
	_alarm.omni_range = 12.0
	_alarm.omni_attenuation = 0.5
	_alarm.position = Vector3(0, 2.6, 1.3)
	add_child(_alarm)


# --- The hall -------------------------------------------------------------------

static func _quad(b: CrewMesh.Builder, material: Material, corners: Array, inside: Vector3) -> void:
	var points := PackedVector3Array(corners)
	var normal := (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	var middle := (points[0] + points[2]) / 2.0
	var facing_in := normal.dot(inside - middle) > 0.0
	if not facing_in:
		normal = -normal
	var order := PackedInt32Array([0, 2, 1, 0, 3, 2] if facing_in else [0, 1, 2, 0, 2, 3])
	b.add(material, [points, PackedVector3Array([normal, normal, normal, normal]), order])


static func _section(scale: float, floor_y: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p in _SECTION:
		out.append(Vector2(p.x, floor_y) if p.y == 0.0 else Vector2(p.x * scale, 1.5 + (p.y - 1.5) * scale))
	return out


func _build_hall() -> void:
	var b := CrewMesh.Builder.new()
	var wall := CrewMesh.material(ShipKit.color("wall"))
	var floor_plate := CrewMesh.material(ShipKit.color("floor"))
	var frame := CrewMesh.material(ShipKit.color("frame"))
	var panel := CrewMesh.material(ShipKit.color("panel"))
	var orange := CrewMesh.material(ShipKit.color("door"))
	var rail := CrewMesh.material(ShipKit.color("grip"), 0.4, 0.2)
	var lamp := StandardMaterial3D.new()
	lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp.albedo_color = ShipKit.color("lamp")
	var inner := _section(0.94, -0.03)
	var outer := _section(1.05, -0.08)
	for i in 8:
		var p := _SECTION[i]
		var q := _SECTION[(i + 1) % 8]
		_quad(b, floor_plate if i == 0 else wall, [Vector3(p.x, p.y, _HALL_BACK), Vector3(q.x, q.y, _HALL_BACK),
			Vector3(q.x, q.y, _HALL_FRONT), Vector3(p.x, p.y, _HALL_FRONT)], Vector3(0, 1.5, 3))
	for step in 10:
		var z := -6.0 + step * 2.0
		for i in 8:
			var a := inner[i]
			var c := inner[(i + 1) % 8]
			var a2 := outer[i]
			var c2 := outer[(i + 1) % 8]
			_quad(b, frame, [Vector3(a.x, a.y, z), Vector3(c.x, c.y, z), Vector3(c.x, c.y, z + 0.17),
				Vector3(a.x, a.y, z + 0.17)], Vector3(0, 1.5, z))
			for face: float in [0.0, 0.17]:
				_quad(b, frame, [Vector3(a.x, a.y, z + face), Vector3(c.x, c.y, z + face),
					Vector3(c2.x, c2.y, z + face), Vector3(a2.x, a2.y, z + face)],
					Vector3(0, 1.5, z + (10.0 if face > 0.0 else -10.0)))
		for s: float in [-1.0, 1.0]:
			b.add(lamp, CrewMesh.box(Vector3(0.13, 0.03, 1.25)),
				CrewMesh.place(Vector3(s * 1.105, 2.755, z + 1.08), Vector3.ONE, Vector3(0, 0, -s * PI / 4.0)))
			b.add(panel, CrewMesh.box(Vector3(0.03, 0.8, 1.3)), CrewMesh.place(Vector3(s * 1.34, 1.72, z + 1.08)))
	b.add(CrewMesh.material(Color("#565c68")), CrewMesh.box(Vector3(2.8, 3.1, 0.02)), CrewMesh.place(Vector3(0, 1.5, -6.91)))
	b.add(CrewMesh.material(Color("#3c414c")), CrewMesh.box(Vector3(1.3, 2.15, 0.1)), CrewMesh.place(Vector3(0, 1.07, -6.85)))
	b.add(orange, CrewMesh.box(Vector3(1.5, 0.14, 0.14)), CrewMesh.place(Vector3(0, 2.22, -6.82)))
	for s: float in [-1.0, 1.0]:
		b.add(orange, CrewMesh.box(Vector3(0.12, 2.2, 0.14)), CrewMesh.place(Vector3(s * 0.7, 1.1, -6.82)))
		b.add(rail, CrewMesh.cylinder(0.025, 0.025, _HALL_FRONT - _HALL_BACK),
			CrewMesh.place(Vector3(s * 1.22, 1.05, 3), Vector3.ONE, Vector3(PI / 2.0, 0, 0)))
	_hall.add_child(b.instance())
