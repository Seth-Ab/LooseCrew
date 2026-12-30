extends GravityStabilizerView
## The gravity stabilizer of the Jerry-Rig v2 (docs/SHIP_V2.md, "The stabilizer room"): spinning
## rings round a glowing core, held in an eight-sided frame on a heavy mount. It spins, wobbles,
## jerks and flickers as today's does (GravityStabilizerView). It doesn't collide: the room's
## GrayBlock does.

const CORE_Y := 1.48
## The frame the rings turn in: how far its inside is from the core.
const FRAME := 0.9
const BAND := 0.1
const PALE := Color(0.5, 0.74, 1.0)
## The soft light round the core: each shell's size and how much of it shows.
const HAZE: Array[Vector2] = [Vector2(0.44, 0.09), Vector2(0.55, 0.045)]

var _glow: OmniLight3D
var _hazes: Array[StandardMaterial3D] = []


func _ready() -> void:
	super()
	_glow = OmniLight3D.new()
	_glow.name = "CoreGlow"
	_glow.position.y = CORE_Y
	_glow.light_color = Color(0.55, 0.7, 1.0)
	_glow.omni_range = 4.2
	_glow.omni_attenuation = 1.0
	add_child(_glow)


func show_state(to: Dictionary) -> void:
	state = to.duplicate()
	if _shown:
		_shown.free()
	var kit := WornKit.new(232)
	kit.handles = false
	_mount(kit)
	_cradle(kit)
	_gauges(kit)
	_cables(kit)
	if is_mk2():
		_mk2(kit)
	_shown = kit.build("Shown")
	add_child(_shown)


func _process(delta: float) -> void:
	super(delta)
	# The core's own color, at today's brightness.
	var bright := _core_material.albedo_color.v / ShipKit.color("lilac").v
	_core_material.albedo_color = Color(PALE * bright, 1.0)
	_halo_material.albedo_color = Color(PALE, _halo_material.albedo_color.a)
	var shine := clampf(bright - DARK, 0.0, 1.0)
	_glow.light_energy = 1.3 * shine
	for i in _hazes.size():
		_hazes[i].albedo_color.a = HAZE[i].y * shine * spin


static func _up(y: float) -> Transform3D:
	return ShipKit.at(0, y, 0, Vector3(-PI / 2.0, 0, 0))


static func _eight(out: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 8:
		points.append(Vector2.from_angle(PI / 8.0 + i * PI / 4.0) * out / cos(PI / 8.0))
	return points


## The plinth on the floor, the column up to the rings and the one down from the ceiling.
func _mount(kit: WornKit) -> void:
	var turn := ShipKit.at(0, 0, 0, Vector3(0, PI / 8.0, 0))
	kit.turned("gun", [Vector2(0.98, 0.0), Vector2(0.98, 0.14), Vector2(0.9, 0.22), Vector2(0.0, 0.22)], turn * _up(0), 0.55, 0.2, 8)
	kit.turned("umber", [Vector2(0.68, 0.22), Vector2(0.68, 0.34), Vector2(0.58, 0.42), Vector2(0.0, 0.42)], turn * _up(0), 0.5, 0.3, 8)
	for i in 8:
		var out := Basis(Vector3.UP, i * PI / 4.0)
		var face := Transform3D(out, out.z * 0.93)
		kit.hazard(Vector2(0.62, 0.07), face * ShipKit.at(0, 0.09, 0.0))
		kit.bolt(Transform3D(out, out.z * 0.78 + Vector3.UP * 0.225) * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0)), 0.035, 0.025)
	# Bottom column, with its collars.
	kit.turned("alloy", [Vector2(0.24, 0.4), Vector2(0.24, 0.46), Vector2(0.14, 0.5), Vector2(0.14, 0.56), Vector2(0.2, 0.58),
		Vector2(0.2, 0.61), Vector2(0.0, 0.61)], _up(0), 0.4, 0.5, 16)
	# Top mount: a disk on the ceiling and a neck down to the rings.
	kit.turned("gun", [Vector2(0.0, 2.36), Vector2(0.2, 2.36), Vector2(0.2, 2.41), Vector2(0.14, 2.45), Vector2(0.14, 2.72),
		Vector2(0.3, 2.78), Vector2(0.56, 2.84), Vector2(0.56, 2.97), Vector2(0.0, 2.97)], turn * _up(0), 0.5, 0.35, 8)
	for i in 4:
		var out := Basis(Vector3.UP, PI / 4.0 + i * PI / 2.0)
		kit.duct([out.z * 0.2 + Vector3.UP * 2.45, out.z * 0.42 + Vector3.UP * 2.6, out.z * 0.42 + Vector3.UP * 2.86], 0.035,
			"sand" if i % 2 == 0 else "oxide")
	kit.name_plate("GRAVITY STABILIZER", ShipKit.at(-0.62, 2.9, 0, Vector3(0, -PI / 2.0, 0)), 0.82, "navy")


## The eight-sided frame round the rings, fore and aft of the core, and what props it up.
func _cradle(kit: WornKit) -> void:
	var place := ShipKit.at(0, CORE_Y, 0, Vector3(0, -PI / 2.0, 0))
	kit.prism("oxide", _eight(FRAME + BAND), 0.1, place, _eight(FRAME))
	kit.prism("gun", _eight(FRAME + BAND - 0.025), 0.14, place, _eight(FRAME + 0.035))
	for i in 8:
		var angle := i * PI / 4.0
		var way := Vector2.from_angle(angle)
		var at := place * ShipKit.at(way.x * (FRAME + 0.05), way.y * (FRAME + 0.05), 0, Vector3(0, 0, angle - PI / 2.0))
		# A clamp over the middle of each side, with a bead of light on both faces.
		kit.block("iron", Vector3(0.16, 0.11, 0.17), at, 0.42, 0.45)
		for front: float in [-1.0, 1.0]:
			kit.lamp("cool", Vector3(0.05, 0.05, 0.012), at * ShipKit.at(0, 0, front * 0.09), 0.55 if state.coil > 0.0 else 0.08)
	for side: float in [-1.0, 1.0]:
		var from := Vector3(0, 0.3, side * 0.62)
		kit.beam(from, Vector3(0, CORE_Y - 0.62, side * 0.82), Vector2(0.08, 0.08))
		kit.turned("iron", [Vector2(0.07, -0.02), Vector2(0.07, 0.05), Vector2(0.0, 0.05)], ShipKit.at(0, 0.4, side * 0.62, Vector3(-PI / 2.0, 0, 0)), 0.42, 0.45, 10)


## Grease, alignment and coil, on the side of the plinth toward the door.
func _gauges(kit: WornKit) -> void:
	var panel := ShipKit.at(-0.72, 0.6, 0, Vector3(0, -PI / 2.0, 0)) * ShipKit.at(0, 0, 0, Vector3(-0.5, 0, 0))
	kit.plate("gun", Vector2(0.9, 0.34), panel, 0.05)
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.06, 0.24, 0.1), ShipKit.at(-0.64, 0.48, side * 0.36))
	var levels: Array[float] = [state.grease, state.align, state.coil]
	var names := ["GREASE", "ALIGN", "COIL"]
	for i in 3:
		var at := panel * ShipKit.at((i - 1) * 0.28, 0.03, 0.05)
		kit.dial(0.075, at, levels[i] / 100.0)
		kit.sticker(Vector2(0.2, 0.05), at * ShipKit.at(0, -0.13, 0.004), "paper", names[i])
		var tint := "failed" if levels[i] <= 0.0 else "screen" if levels[i] < LOW else "working"
		kit.lamp(tint, Vector3(0.035, 0.035, 0.015), at * ShipKit.at(0.11, 0.1, 0.006), 0.6)


## Thick cables along the floor to boxes on the walls, and pipes along the ceiling.
func _cables(kit: WornKit) -> void:
	# The machine stands 1.05 m from the wall behind it and 2.02 from the ones fore and aft.
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var x := 0.35 + i * 0.2
			kit.tube("rubber" if i == 0 else "wire_red", 0.05, [Vector3(x * 0.8, 0.14, side * 0.62), Vector3(x, 0.055, side * 1.1),
				Vector3(x + 0.12, 0.055, side * 1.55), Vector3(x + 0.12, 0.06, side * 1.93)])
		kit.block("gun", Vector3(0.46, 0.11, 0.09), ShipKit.at(0.57, 0.057, side * 1.975))
		# A clamp over both, halfway.
		kit.block("iron", Vector3(0.36, 0.025, 0.08), ShipKit.at(0.56, 0.108, side * 1.32), 0.42, 0.45)
		# Overhead: from the top mount to a box where the slope starts.
		kit.duct([Vector3(0.2, 2.945, side * 0.28), Vector3(0.22, 2.945, side * 0.9), Vector3(0.22, 2.945, side * 1.4)], 0.042, "putty")
		kit.block("gun", Vector3(0.2, 0.1, 0.12), ShipKit.at(0.22, 2.945, side * 1.42))


func _mk2(kit: WornKit) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(0.55, 0.0, side * 0.62)
		kit.turned("bone", [Vector2(0.12, 0.3), Vector2(0.14, 0.36), Vector2(0.14, 0.98), Vector2(0.1, 1.05), Vector2(0.0, 1.05)],
			ShipKit.at(at.x, 0, at.z, Vector3(-PI / 2.0, 0, 0)), 0.5, 0.2, 14)
		for y: float in [0.52, 0.8]:
			kit.turned("brass", [Vector2(0.14, -0.02), Vector2(0.158, 0.0), Vector2(0.14, 0.02)], ShipKit.at(at.x, y, at.z, Vector3(-PI / 2.0, 0, 0)), 0.3, 0.6, 14)


## The moving part. Each ring carries the next one, and the inner ring the core.
func _build_gyro() -> void:
	_gyro = Node3D.new()
	_gyro.name = "Gyro"
	_gyro.position.y = CORE_Y
	add_child(_gyro)
	var parent := _gyro
	var turns := [Vector3(0, 0.4, 0), Vector3(0.9, 0, 0), Vector3(0, 0, 1.1)]
	var radii: Array[float] = [0.8, 0.64, 0.49]
	var tints := ["alloy", "oxide", "brass"]
	for n in 3:
		var kit := WornKit.new(233 + n)
		var radius := radii[n]
		var points := PackedVector3Array()
		for i in 49:
			var way := Vector2.from_angle(i * TAU / 48.0) * radius
			points.append(Vector3(way.x, way.y, 0))
		kit.tube(tints[n], 0.05 - n * 0.006, points, Transform3D.IDENTITY, false, 0.4, 0.5, 10)
		for side: float in [-1.0, 1.0]:
			kit.turned("gun", [Vector2(0.0, -0.085), Vector2(0.065, -0.07), Vector2(0.075, 0.0), Vector2(0.065, 0.07), Vector2(0.0, 0.085)],
				ShipKit.at(0, side * radius, 0, Vector3(-PI / 2.0, 0, 0)), 0.45, 0.5, 12)
		# Weights and beads of light round each ring, so that its turning shows.
		for i in 6:
			var angle := PI / 6.0 + i * PI / 3.0
			var way := Vector2.from_angle(angle)
			var at := ShipKit.at(way.x * radius, way.y * radius, 0, Vector3(0, 0, angle))
			kit.block("iron", Vector3(0.1 - n * 0.01, 0.07, 0.11 - n * 0.012), at, 0.42, 0.45)
			if n == 0:
				for front: float in [-1.0, 1.0]:
					kit.lamp("cool", Vector3(0.045, 0.028, 0.012), at * ShipKit.at(0.0, 0, front * 0.058), 0.45)
		var node := kit.build(["Outer", "Middle", "Inner"][n])
		# A shadow that turns has to be drawn every frame, with all the others here.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.rotation = turns[n]
		parent.add_child(node)
		_rings.append(node)
		parent = node
	parent.add_child(_ball("Core", 0.22, _core_material))
	# A cage round the core, which turns with the inner ring.
	var cage := WornKit.new(236)
	for turn: Vector3 in [Vector3.ZERO, Vector3(0, PI / 3.0, 0), Vector3(0, -PI / 3.0, 0), Vector3(PI / 2.0, 0, 0)]:
		var loop := PackedVector3Array()
		for i in 33:
			var way := Vector2.from_angle(i * TAU / 32.0) * 0.27
			loop.append(Vector3(way.x, way.y, 0))
		cage.tube("iron", 0.011, loop, ShipKit.at(0, 0, 0, turn), false, 0.4, 0.5, 6)
	for side: float in [-1.0, 1.0]:
		cage.tube("iron", 0.02, [Vector3(0, side * 0.27, 0), Vector3(0, side * 0.45, 0)], Transform3D.IDENTITY, false, 0.4, 0.5, 8)
	var bars := cage.build("Cage")
	bars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bars)
	for i in HAZE.size():
		var haze := _unshaded()
		haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		haze.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		haze.albedo_color = Color(PALE, HAZE[i].y)
		_hazes.append(haze)
		parent.add_child(_ball("Haze%d" % i, HAZE[i].x, haze))
	_halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_material.albedo_color = PALE
	_halo = _ball("Halo", 0.31, _halo_material)
	parent.add_child(_halo)
