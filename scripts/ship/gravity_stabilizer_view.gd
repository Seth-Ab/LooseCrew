class_name GravityStabilizerView
extends Node3D
## Shows the gravity stabilizer: a gyroscope of three nested rings round a glowing
## core, with a control stand on its port side. It never decides anything.
## Whatever owns the machine's wear calls show_state() on every peer. Until that
## exists (M4) it shows the day-one state. It spins while gravity is on: each peer
## turns its own copy, following the gravity state the host replicates.
##
## A state is a Dictionary:
##     {"grease", "align", "coil": 0 to 100, how good each part still is,
##      "failed": broken down, so it stands still even if gravity is on,
##      "mk2": the better model, whether or not the upgrade is fitted (for presets)}

const PRESETS := {
	"day-one": {"grease": 62.0, "align": 78.0, "coil": 70.0, "failed": false, "mk2": false},
	"dry": {"grease": 8.0, "align": 78.0, "coil": 70.0, "failed": false, "mk2": false},
	"crooked": {"grease": 62.0, "align": 8.0, "coil": 70.0, "failed": false, "mk2": false},
	"flicker": {"grease": 62.0, "align": 78.0, "coil": 20.0, "failed": false, "mk2": false},
	"failed": {"grease": 30.0, "align": 40.0, "coil": 0.0, "failed": true, "mk2": false},
	"better": {"grease": 100.0, "align": 100.0, "coil": 100.0, "failed": false, "mk2": true},
}
## A part above this is fine, and below it needs work.
const LOW := 50.0
## Below this the rings wobble.
const WOBBLE_BELOW := 65.0
## How fast the outer, middle and inner ring turn, in radians per second.
const RING_SPEEDS := Vector3(0.9, 1.5, 2.3)
## How quickly it gets up to speed and slows down, per second.
const SPIN_UP := 1.2
const SPIN_DOWN := 0.8
## How brightly the core still shows when it's off.
const DARK := 0.12
const CORE_HEIGHT := 1.62

# The control stand, from the middle of the machine. Players work it from port.
# Any closer and the guard ring pokes through the gauges.
const STAND_X := -1.26
const GAUGES := Vector3(STAND_X + 0.07, 0.85, 0)
const PUMP := Vector3(STAND_X - 0.02, 1.0, -0.98)
const WHEEL := Vector3(STAND_X - 0.17, 0.3, -0.3)
const COIL := Vector3(STAND_X - 0.24, 0.32, 0.36)
## Turns a shape that stands along Y to lie along X.
const LYING := Vector3(0, 0, PI / 2.0)
const TO_PORT := Vector3(0, -PI / 2.0, 0)

var state := {}
## 0 is standing still, 1 is full speed.
var spin := 0.0

var _time := 0.0
var _upgraded := false
var _shown: Node3D
var _gyro: Node3D
var _rings: Array[Node3D] = []
var _core_material := _unshaded()
var _halo: MeshInstance3D
var _halo_material := _unshaded()


func _ready() -> void:
	add_to_group("gravity_stabilizers")
	_build_gyro()
	spin = 1.0 if GameState.gravity_on else 0.0
	show_preset("day-one")


func show_preset(preset: String) -> void:
	if not PRESETS.has(preset):
		push_warning("Unknown stabilizer preset '%s'. Known: %s" % [preset, ", ".join(PRESETS.keys())])
		return
	show_state(PRESETS[preset])


func show_state(to: Dictionary) -> void:
	state = to.duplicate()
	if _shown:
		_shown.free()
	var kit := ShipKit.new()
	_frame(kit)
	_stand(kit)
	_shown = kit.build("Shown")
	add_child(_shown)


## ShipUpgrades fits the better model, whatever state the machine is in.
func fit_mk2(fitted: bool) -> void:
	if _upgraded != fitted:
		_upgraded = fitted
		show_state(state)


func is_mk2() -> bool:
	return _upgraded or state.mk2


func is_running() -> bool:
	return GameState.gravity_on and not state.failed


func _process(delta: float) -> void:
	_time += delta
	var running := is_running()
	spin = lerpf(spin, 1.0 if running else 0.0, 1.0 - exp(-delta * (SPIN_UP if running else SPIN_DOWN)))
	if not running and spin < 0.01:
		spin = 0.0
	# Dry bearings catch, so it turns in jerks.
	var dry: float = 1.0 - state.grease / 100.0
	var speed := spin * (1.0 - 0.75 * dry * maxf(0.0, sin(_time * 3.1) * sin(_time * 1.7 + 1.0)))
	_rings[0].rotation.y = wrapf(_rings[0].rotation.y + delta * RING_SPEEDS.x * speed, -PI, PI)
	_rings[1].rotate_object_local(Vector3.RIGHT, delta * RING_SPEEDS.y * speed)
	_rings[2].rotate_object_local(Vector3.BACK, delta * RING_SPEEDS.z * speed)
	# Out of line, the whole thing wobbles.
	var wobble: float = maxf(0.0, WOBBLE_BELOW - state.align) / 100.0 * 0.22 * spin
	_gyro.rotation = Vector3(wobble * sin(_time * 4.3), 0, wobble * cos(_time * 3.7))
	# A worn coil flickers.
	var bright := 0.92 + 0.08 * sin(_time * 2.0)
	if state.coil < LOW:
		bright = 0.55 + 0.4 * absf(sin(_time * 7.0) * sin(_time * 2.3))
	bright = lerpf(DARK, bright, spin)
	_core_material.albedo_color = ShipKit.color("lilac") * bright
	_core_material.albedo_color.a = 1.0
	_halo_material.albedo_color.a = 0.2 * bright * spin
	_halo.scale = Vector3.ONE * lerpf(0.8, 1.0 + 0.08 * sin(_time * 2.0), spin)


## The base, the mount under the observation deck and what joins them.
func _frame(kit: ShipKit) -> void:
	var eighth := Vector3(0, PI / 8.0, 0)
	kit.cylinder("dark", 1.0, 0.2, ShipKit.at(0, 0.1, 0, eighth), -1.0, ShipKit.MATTE, 8)
	kit.cylinder("frame", 0.86, 0.2, ShipKit.at(0, 0.3, 0, eighth), 0.7, ShipKit.MATTE, 8)
	kit.cylinder("steel", 0.3, 0.34, ShipKit.at(0, 0.56, 0), 0.2)
	kit.cylinder("frame", 0.62, 0.16, ShipKit.at(0, 3.14, 0, eighth), -1.0, ShipKit.MATTE, 8)
	kit.cylinder("steel", 0.2, 0.42, ShipKit.at(0, 2.88, 0), 0.3)
	for i in 4:
		var out := Vector3.RIGHT.rotated(Vector3.UP, -PI / 4.0 - i * PI / 2.0)
		kit.tube("teal" if i == 1 else "frame", 0.05, [out * 0.8 + Vector3.UP * 0.3, out * 0.98 + Vector3.UP * 0.9,
			out * 0.98 + Vector3.UP * 2.3, out * 0.55 + Vector3.UP * 3.1], Transform3D.IDENTITY, ShipKit.MATTE)
	kit.torus("frame", 1.0, 0.035, ShipKit.at(0, 0.92, 0), ShipKit.MATTE)
	if is_mk2():
		for angle: float in [0.35, -0.35]:
			var at := Vector3(0.95 * cos(angle), 1.5, 0.95 * sin(angle))
			kit.capsule("bone", 0.12, 0.8, Transform3D(Basis.IDENTITY, at), ShipKit.MATTE)
			kit.torus("steel", 0.13, 0.025, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.3))
	kit.sign_plate("Gravity stabilizer", ShipKit.at(-0.68, 3.0, 0, TO_PORT), Vector2(1.3, 0.2))
	# The power cable, to the starboard wall.
	kit.tube("dark", 0.05, [Vector3(0.6, 0.35, 0.6), Vector3(1.3, 0.1, 1.0), Vector3(1.85, 0.15, 0.45), Vector3(2.3, 1.0, 0.25)],
		Transform3D.IDENTITY, ShipKit.MATTE)
	# Up to the deck, so nothing drifts in between the rings.
	kit.round_solid(1.03, 3.2, ShipKit.at(0, 1.6, 0))


func _stand(kit: ShipKit) -> void:
	kit.block("dark", Vector3(0.24, 0.62, 1.5), ShipKit.at(STAND_X + 0.1, 0.31, 0), 0.04)
	kit.solid(Vector3(0.24, 0.62, 1.5), ShipKit.at(STAND_X + 0.1, 0.31, 0))
	var panel := ShipKit.at(STAND_X + 0.12, 0.8, 0, Vector3(-0.95, -PI / 2.0, 0))
	kit.block("frame", Vector3(1.5, 0.66, 0.12), panel, 0.04)
	kit.solid(Vector3(1.5, 0.66, 0.12), panel)
	var parts := {"Grease": state.grease, "Align": state.align, "Coil": state.coil}
	for i in parts.size():
		var part: String = parts.keys()[i]
		var level: float = parts[part]
		var tint := gauge_tint(level)
		var row := panel * ShipKit.at(0, 0.19 - i * 0.19, 0.062)
		_letter(kit, part, row * ShipKit.at(-0.5, 0, 0.012))
		kit.panel("ink", Vector2(0.76, 0.11), row * ShipKit.at(0.14, 0, 0), 0.012, 0.03)
		var length := maxf(0.02, 0.72 * level / 100.0)
		kit.block(tint, Vector3(length, 0.075, 0.02), row * ShipKit.at(length / 2.0 - 0.22, 0, 0.014), 0.005, ShipKit.GLOW)
		kit.ball(tint, 0.03, row * ShipKit.at(0.62, 0, 0.01), ShipKit.GLOW)

	# The grease pump.
	kit.cylinder("brass", 0.09, 0.36, ShipKit.at(STAND_X + 0.1, 0.72, -0.92))
	kit.cylinder("steel", 0.05, 0.12, ShipKit.at(STAND_X + 0.1, 0.95, -0.92))
	kit.block("grip", Vector3(0.06, 0.06, 0.4), Transform3D(Basis.from_euler(Vector3(0.35, 1.1, 0)), PUMP), 0.02, ShipKit.GLOSS)
	kit.block("dark", Vector3(0.26, 0.54, 0.26), ShipKit.at(STAND_X + 0.1, 0.27, -0.92), 0.03)
	kit.solid(Vector3(0.26, 1.0, 0.26), ShipKit.at(STAND_X + 0.1, 0.5, -0.92))
	kit.tube("dark", 0.025, [Vector3(STAND_X + 0.15, 0.6, -0.92), Vector3(STAND_X + 0.1, 0.4, -0.85), Vector3(-0.5, 0.35, -0.75)],
		Transform3D.IDENTITY, ShipKit.MATTE)

	# The hand wheel that lines the rings up.
	kit.cylinder("steel", 0.04, 0.2, ShipKit.at(STAND_X - 0.07, 0.3, -0.3, LYING))
	kit.torus("grip", 0.19, 0.028, Transform3D(Basis.from_euler(LYING), WHEEL))
	for turn: float in [0.0, PI / 3.0, -PI / 3.0]:
		kit.block("grip", Vector3(0.36, 0.03, 0.03), Transform3D(Basis.from_euler(Vector3(0, PI / 2.0, turn)), WHEEL), 0.01, ShipKit.GLOSS)

	# The coil in its socket.
	var alive: bool = state.coil > 0.0
	kit.cylinder("frame", 0.17, 0.12, ShipKit.at(STAND_X - 0.03, 0.32, 0.36, LYING), -1.0, ShipKit.MATTE)
	kit.cylinder("lilac" if alive else "cold", 0.12, 0.26, ShipKit.at(STAND_X - 0.1, 0.32, 0.36, LYING), -1.0,
		ShipKit.GLOW if alive else ShipKit.MATTE)
	kit.torus("steel", 0.125, 0.022, ShipKit.at(STAND_X - 0.23, 0.32, 0.36, LYING))


static func gauge_tint(level: float) -> String:
	if level <= 0.0:
		return "alarm"
	return "door" if level < LOW else "cart"


func _letter(kit: ShipKit, text: String, place: Transform3D) -> void:
	kit.add_node(ShipKit.lettering(text, place, Vector2(0.4, 0.12), "pale", 700))


## The moving part. Each ring carries the next one, and the inner ring the core.
func _build_gyro() -> void:
	_gyro = Node3D.new()
	_gyro.name = "Gyro"
	_gyro.position.y = CORE_HEIGHT
	add_child(_gyro)
	var parent := _gyro
	for ring: Array in [["Outer", 0.88, "bone", Vector3(0, 0.4, 0)], ["Middle", 0.7, "teal", Vector3(0.9, 0, 0)],
			["Inner", 0.53, "brass", Vector3(0, 0, 1.1)]]:
		var kit := ShipKit.new()
		kit.torus(ring[2], ring[1], 0.05, ShipKit.at(0, 0, 0, Vector3(PI / 2.0, 0, 0)))
		for side: float in [-1.0, 1.0]:
			kit.ball("steel", 0.075, ShipKit.at(0, side * ring[1], 0))
		var node := kit.build(ring[0]) as MeshInstance3D
		# A shadow that turns has to be drawn every frame, with all the others here.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.rotation = ring[3]
		parent.add_child(node)
		_rings.append(node)
		parent = node
	parent.add_child(_ball("Core", 0.3, _core_material))
	_halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_material.albedo_color = ShipKit.color("lilac")
	_halo = _ball("Halo", 0.4, _halo_material)
	parent.add_child(_halo)


static func _ball(part: String, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _unshaded() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
