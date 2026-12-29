extends CosmeticModel
## A workshop lamp, clamped to a scrap of deck plate so it stands on anything.
##
## It's lit while it's on, and dark in an alarm whatever `on` says, so the red
## reads clearly. The light is small and casts no shadow, because every light costs
## drawing time.

## Where the arm bends, and where it holds the shade.
const FOOT := Vector3(0.0, 0.075, -0.045)
const ELBOW := Vector3(-0.08, 0.2, -0.045)
const HEAD := Vector3(0.05, 0.272, -0.02)
## The way the shade points.
const TOWARD := Vector3(0.66, -0.5, 0.56)
## The shade's mouth and back, and how deep it is.
const MOUTH := 0.082
const BACK := 0.036
const DEEP := 0.12
const RANGE := 1.5
## The exterior's visual layer, which the ship's room lights leave out too.
const EXTERIOR_LAYER := 2

var _kit := ShipKit.new()
var _glow: Node3D
var _dark: Node3D
var _light := OmniLight3D.new()


func _ready() -> void:
	# In the shade's own space its mouth is at the origin and it opens downward.
	var toward := TOWARD.normalized()
	var over := (Vector3.UP - toward * toward.y).normalized()
	var shade := Transform3D(Basis(over.cross(toward), -toward, over), HEAD + over * 0.07 + toward * 0.055)
	_foot()
	_arm(shade)
	_shade(shade)
	add_child(_kit.build("Lamp"))

	var bulb := shade.translated_local(Vector3(0, 0.03, 0))
	_glow = _bulb("Glow", bulb, "lamp", ShipKit.GLOW)
	_dark = _bulb("Dark", bulb, "bone", ShipKit.GLOSS)
	_light.name = "Light"
	_light.position = bulb.origin
	_light.light_color = ShipKit.color("window")
	_light.light_energy = 0.4
	_light.omni_range = RANGE
	_light.shadow_enabled = false
	_light.light_cull_mask &= ~EXTERIOR_LAYER
	add_child(_light)
	_show_lit(false)


func show_state(state: Dictionary) -> void:
	_show_lit(state.on and not state.alarm)


func _show_lit(lit: bool) -> void:
	_glow.visible = lit
	_dark.visible = not lit
	_light.visible = lit


func _bulb(called: String, place: Transform3D, tint: String, material: Material) -> Node3D:
	var kit := ShipKit.new()
	kit.ball(tint, 0.03, place, material)
	var out := kit.build(called)
	add_child(out)
	return out


## The plate, the clamp that bites its back edge, and the switch.
func _foot() -> void:
	_kit.block("steel", Vector3(0.2, 0.012, 0.15), ShipKit.at(0, 0.022, 0), 0.005)
	for x: float in [-0.08, 0.08]:
		_kit.cylinder("ink", 0.012, 0.016, ShipKit.at(x, 0.008, 0.055))
		_kit.cylinder("ink", 0.012, 0.016, ShipKit.at(x, 0.008, -0.055))
	_kit.block("dark", Vector3(0.044, 0.015, 0.08), ShipKit.at(0, 0.0085, -0.05), 0.004)
	_kit.block("dark", Vector3(0.044, 0.08, 0.018), ShipKit.at(0, 0.041, -0.084), 0.004)
	_kit.block("dark", Vector3(0.044, 0.018, 0.08), ShipKit.at(0, 0.072, -0.053), 0.004)
	# The screw, its pad and its bar.
	_kit.cylinder("steel", 0.006, 0.075, ShipKit.at(0, 0.066, -0.022))
	_kit.cylinder("dark", 0.014, 0.008, ShipKit.at(0, 0.032, -0.022))
	_bar("steel", 0.0035, Vector3(-0.03, 0.1, -0.03), Vector3(0.03, 0.1, -0.014))
	_kit.block("ink", Vector3(0.036, 0.018, 0.05), ShipKit.at(0.066, 0.036, 0.02), 0.005)
	_kit.block("bone", Vector3(0.014, 0.008, 0.024), ShipKit.at(0.066, 0.046, 0.02, Vector3(0.2, 0, 0)), 0.003)


## Two pairs of bars with a knuckle at each joint, and the cable along them.
func _arm(shade: Transform3D) -> void:
	for joint: Vector3 in [FOOT, ELBOW, HEAD]:
		_bar("dark", 0.013, joint - Vector3(0, 0, 0.017), joint + Vector3(0, 0, 0.017))
		_bar("steel", 0.007, joint + Vector3(0, 0, 0.017), joint + Vector3(0, 0, 0.024))
	for side: float in [-0.01, 0.01]:
		var off := Vector3(0, 0, side)
		_bar("frame", 0.0045, FOOT + off, ELBOW + off)
		_bar("frame", 0.0045, ELBOW + off, HEAD + off)
	_bar("dark", 0.008, HEAD, shade * Vector3(0, 0.055, -0.056))
	# Somebody has mended the lower half with tape.
	_bar("tape", 0.0165, FOOT.lerp(ELBOW, 0.42), FOOT.lerp(ELBOW, 0.6))
	_kit.tube("ink", 0.0035, PackedVector3Array([shade * Vector3(0, DEEP + 0.018, 0), HEAD + Vector3(-0.05, 0.035, -0.02),
		ELBOW.lerp(HEAD, 0.4) + Vector3(0, -0.012, -0.018), ELBOW + Vector3(-0.022, 0.0, -0.02),
		FOOT.lerp(ELBOW, 0.5) + Vector3(-0.012, -0.01, -0.018), Vector3(-0.055, 0.034, 0.0),
		Vector3(0.0, 0.032, 0.035), Vector3(0.05, 0.034, 0.024)]))


func _shade(place: Transform3D) -> void:
	_kit.lathe("slate", PackedVector2Array([Vector2(MOUTH, 0), Vector2(BACK, DEEP), Vector2(0.018, DEEP + 0.014),
		Vector2(0, DEEP + 0.014), Vector2(0, DEEP), Vector2(BACK - 0.003, DEEP - 0.003), Vector2(MOUTH - 0.003, 0)]), place, ShipKit.MATTE)
	_kit.lathe("pale", PackedVector2Array([Vector2(MOUTH - 0.0035, 0.001), Vector2(BACK - 0.0035, DEEP - 0.004),
		Vector2(0, DEEP - 0.004), Vector2(0, DEEP - 0.005), Vector2(BACK - 0.0045, DEEP - 0.005),
		Vector2(MOUTH - 0.0045, 0.001)]), place, ShipKit.MATTE)
	_kit.torus("steel", MOUTH - 0.001, 0.0025, place)
	_kit.cylinder("ink", 0.012, 0.014, place.translated_local(Vector3(0, DEEP + 0.016, 0)))
	_kit.cylinder("steel", 0.014, 0.06, place.translated_local(Vector3(0, DEEP - 0.034, 0)))
	# Taped where it cracked, and chipped down to the metal.
	_on_shade("tape", place, Vector2(136, 156), Vector2(0.012, 0.075))
	_on_shade("steel", place, Vector2(172, 190), Vector2(0.004, 0.013))
	_on_shade("steel", place, Vector2(118, 125), Vector2(0.004, 0.02))
	_on_shade("steel", place, Vector2(168, 180), Vector2(0.08, 0.088))


## A patch on the outside of the shade: `turn` in degrees round it, and `along`
## from its mouth.
func _on_shade(tint: String, place: Transform3D, turn: Vector2, along: Vector2) -> void:
	const STEPS := 4
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in STEPS + 1:
		var way := Vector2.from_angle(deg_to_rad(lerpf(turn.x, turn.y, i / float(STEPS))))
		for y: float in [along.x, along.y]:
			var out := lerpf(MOUTH, BACK, y / DEEP) + 0.0015
			vertices.append(Vector3(way.x * out, y, way.y * out))
			normals.append(Vector3(way.x * DEEP, MOUTH - BACK, way.y * DEEP).normalized())
		if i < STEPS:
			var a := i * 2
			indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	_kit.shape(tint, [vertices, normals, indices], place)


func _bar(tint: String, radius: float, from: Vector3, to: Vector3) -> void:
	var turn := Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	_kit.cylinder(tint, radius, from.distance_to(to), Transform3D(turn, (from + to) / 2.0))
