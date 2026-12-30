class_name EngineBayV2
extends EngineBay
## A drive bay of the Jerry-Rig v2: a big round drive with a fan behind a bolted ring, or a
## covered hatch where there's none. What's solid is today's bay's, and the drive stays inside
## it. The ports and levers are where they are.

## What each kind of drive is painted.
const PAINTS := {"scrap": ["sand", "umber"], "standard": ["bone", "brass"], "efficient": ["sand", "petrol"], "heavy": ["oxide", "brass"]}
const BLADES := 11


func show_state(type: String, hose: bool, on: bool, running: bool) -> void:
	var fitted := _shown != null and _type == ""
	if _shown:
		_shown.free()
	var kit := WornKit.new(60 + number)
	kit.tidy()
	var upper := port.y < -2.0
	_mount(kit, type)
	if type != "":
		_drive(kit, type, upper)
	if upper or type != "":
		_drive_port(kit, type, hose, on, running, upper)
	_shown = kit.build("Shown")
	add_child(_shown)
	if type != "":
		_fan(type, running)
	_type = type
	_kind = KINDS[type] if running else {}
	set_process(running)
	if type != "" and fitted:
		_clear_out(KINDS[type])


## A little deeper than outside, so that it reads as burning and not as a window.
func _process(delta: float) -> void:
	super(delta)
	if not _kind.is_empty():
		var lit := _core.material_override as StandardMaterial3D
		lit.albedo_color = (lit.albedo_color * 0.78 + Color(0.06, 0.02, 0.0)).clamp()


## Turned round, so that a lathe's height goes toward the bow.
static func _bow(z := 0.0) -> Transform3D:
	return ShipKit.at(0, 0, z, Vector3(0, PI, 0))


func _mount(kit: WornKit, type: String) -> void:
	var plate := WornKit.octagon(Vector2(2.2, 2.2), 0.66)
	kit.prism("gun", plate, 0.078, _bow() * ShipKit.at(0, 0, 0.039), WornKit.octagon(Vector2(1.9, 1.9), 0.56))
	kit.prism("alloy", WornKit.octagon(Vector2(1.9, 1.9), 0.56), 0.068, _bow() * ShipKit.at(0, 0, 0.034))
	for point in WornKit.octagon(Vector2(2.05, 2.05), 0.61):
		kit.bolt(_bow(-0.078) * ShipKit.at(point.x * 0.985, point.y * 0.985, 0), 0.028, 0.02)
	_collide_round(kit, 1.1, 0.2, -0.1)
	if type != "":
		return
	# A lid over the hole, striped, with its number.
	kit.turned("umber", [Vector2(0.8, 0), Vector2(0.8, 0.09), Vector2(0.72, 0.13), Vector2(0, 0.13)], _bow(), 0.55, 0.0, 8)
	for i in 8:
		var at := Vector2.from_angle(i * PI / 4.0) * 0.64
		kit.bolt(_bow(-0.13) * ShipKit.at(at.x, at.y, 0), 0.03, 0.02)
	for y: float in [-0.34, 0.34]:
		kit.hazard(Vector2(0.9, 0.12), _bow(-0.13) * ShipKit.at(0, y, 0))
	kit.name_plate("BAY %d" % number, _bow(-0.13) * ShipKit.at(0, 0.11, 0), 0.62)
	kit.name_plate("NO DRIVE", _bow(-0.13) * ShipKit.at(0, -0.12, 0), 0.62, "gun")


func _collide_round(kit: WornKit, radius: float, long: float, z: float) -> void:
	_collide_round_at(kit, radius, long, Vector3(0, 0, z))


func _collide_round_at(kit: WornKit, radius: float, long: float, at: Vector3) -> void:
	var round := CylinderShape3D.new()
	round.radius = radius
	round.height = long
	kit._collide(round, ShipKit.at(at.x, at.y, at.z, Vector3(PI / 2.0, 0, 0)))


func _drive(kit: WornKit, type: String, upper: bool) -> void:
	var kind: Dictionary = KINDS[type]
	var r: float = kind.radius
	var long: float = kind.length
	var tint: String = PAINTS[type][0]
	var trim: String = PAINTS[type][1]
	_collide_round(kit, r * 1.05, long, -long / 2.0)
	# The housing, open at the bow, with the fan's cavity in its mouth.
	kit.turned(tint, [Vector2(r * 0.7, 0), Vector2(r * 1.0, 0.1), Vector2(r * 1.0, 0.3), Vector2(r * 0.88, 0.36),
		Vector2(r * 0.88, long - 0.42), Vector2(r * 1.02, long - 0.34), Vector2(r * 1.02, long - 0.02), Vector2(r * 0.96, long - 0.006),
		Vector2(r * 0.8, long - 0.006), Vector2(r * 0.76, long - 0.26), Vector2(0, long - 0.26)], _bow(), 0.5, 0.25, 32)
	# The bolted ring round the mouth.
	kit.turned(trim, [Vector2(r * 0.99, long - 0.07), Vector2(r * 1.05, long - 0.05), Vector2(r * 1.05, long - 0.005),
		Vector2(r * 0.99, long), Vector2(r * 0.84, long), Vector2(r * 0.82, long - 0.07)], _bow(), 0.45, 0.4, 32)
	for i in 14:
		var at := Vector2.from_angle(i * TAU / 14.0) * r * 0.915
		kit.bolt(_bow(-long) * ShipKit.at(at.x, at.y, 0), 0.026, 0.01)
	# Hoops along it, more of them on the thrifty one.
	for i: int in kind.coils:
		var z: float = 0.42 + (long - 0.86) * i / maxf(1.0, kind.coils - 1.0)
		kit.turned(trim, [Vector2(r * 0.87, z - 0.045), Vector2(r * 0.98, z - 0.04), Vector2(r * 0.98, z + 0.04), Vector2(r * 0.87, z + 0.045)], _bow(), 0.45, 0.4, 32)
	# Pipes that curl over the top, from the wall to the ring.
	for i in 3:
		var angle := PI / 2.0 + (i - 1) * 0.62
		var way := Vector3(cos(angle), sin(angle), 0)
		kit.tube(["brass", "gun", "oxide"][i], 0.035, [way * r * 0.75 + Vector3(0, 0, -0.05), way * r * 0.96 + Vector3(0, 0, -0.34),
			way * r * 0.95 + Vector3(0, 0, -long * 0.6), way * r * 0.93 + Vector3(0, 0, -long + 0.3), way * r * 0.8 + Vector3(0, 0, -long + 0.18)])
	if type == "scrap":
		for z: float in [-long * 0.45, -long * 0.56]:
			kit.turned("sand", [Vector2(r * 0.875, -0.025), Vector2(r * 0.9, -0.02), Vector2(r * 0.9, 0.02), Vector2(r * 0.875, 0.025)],
				ShipKit.at(0, 0, z, Vector3(0.05, 0, 0)), 0.8, 0.0, 24)
	if type == "heavy":  # A tank on each side, as solid as today's.
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * (r + 0.12), -0.35, 0)
			kit.turned("bone", [Vector2(0.08, long / 2.0 - 0.54), Vector2(0.168, long / 2.0 - 0.45), Vector2(0.168, long / 2.0 + 0.45),
				Vector2(0.08, long / 2.0 + 0.54), Vector2(0, long / 2.0 + 0.54)], _bow() * ShipKit.at(-at.x, at.y, 0), 0.5, 0.2, 20)
			_collide_round_at(kit, 0.17, 1.09, Vector3(at.x, at.y, -long / 2.0))
			for z: float in [-0.3, 0.3]:  # What holds it.
				kit.block("gun", Vector3(r * 0.25, 0.06, 0.08), ShipKit.at(side * r * 0.89, at.y, -long / 2.0 + z))
	for side: float in [-1.0, 1.0]:  # Gussets down to the mount.
		kit.block("gun", Vector3(0.07, 0.16, 0.22), ShipKit.at(side * r * 0.5, -r * 0.68, -0.2, Vector3(0, 0, side * 0.6)))
	if not upper:
		var legs := position.y - r
		for z: float in [-long + 0.3, -0.4]:
			kit.block("gun", Vector3(r * 1.5, 0.12, 0.16), ShipKit.at(0, -r - 0.06, z))
			for side: float in [-1.0, 1.0]:
				kit.block("gun", Vector3(0.11, legs - 0.05, 0.13), ShipKit.at(side * r * 0.62, (legs - 0.05) / 2.0 - position.y, z))
				kit.block("iron", Vector3(0.14, 0.03, 0.17), ShipKit.at(side * r * 0.62, 0.015 - position.y, z), 0.42, 0.45)
			kit.solid(Vector3(r * 1.5, legs, 0.16), ShipKit.at(0, legs / 2.0 - position.y, z))
	# The number, on the side that faces the room.
	var way := Vector3(-signf(position.x), 0, 0)
	var at := way * (r * 0.985 + 0.005) + Vector3(0, -r * 0.12, -long * 0.5)
	kit.sticker(Vector2(0.26, 0.2), Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), at), "paper", str(number))


func _drive_port(kit: WornKit, type: String, hose: bool, on: bool, running: bool, upper: bool) -> void:
	var r: float = KINDS[type].radius if type != "" else 0.8
	var box := port + Vector3(0.0 if upper else 0.12, 0, 0.12)
	if upper:
		# Down the wall from the drive, close to it.
		kit.tube("brass", 0.04, [port + Vector3(0, 0.1, 0.2), Vector3(port.x, port.y + 0.55, -0.065),
			Vector3(port.x, 3.0 - position.y, -0.065), Vector3(-position.x * 0.16, 4.3 - position.y, -0.065),
			Vector3(-position.x * 0.1, -r * 0.75, -0.075)], Transform3D.IDENTITY, false)
	else:
		# The feed goes down, along the deck to the front legs and up between them.
		var front: float = -KINDS[type].length + 0.3
		var low := 0.055 - position.y
		kit.tube("brass", 0.05, [Vector3(port.x + 0.24, low, port.z + 0.14), Vector3(0, low, front - 0.04), Vector3(0, low, front)], Transform3D.IDENTITY, false)
		kit.tube("brass", 0.06, [Vector3(0, low, front), Vector3(0, -r * 0.9, front)], Transform3D.IDENTITY, false)
		var post := port.y + position.y - 0.1
		var foot := Vector3(port.x + 0.24, post / 2.0 - position.y, port.z + 0.12)
		kit.block("gun", Vector3(0.1, post, 0.1), Transform3D(Basis.IDENTITY, foot))
		kit.solid(Vector3(0.1, post, 0.1), Transform3D(Basis.IDENTITY, foot))
	kit.block("gun", Vector3(0.5, 0.44, 0.2), Transform3D(Basis.IDENTITY, box))
	kit.solid(Vector3(0.5, 0.44, 0.2), Transform3D(Basis.IDENTITY, box))
	var face := func(x: float, y: float, z: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, PI), port + Vector3(x, y, z))
	# All of it lies on the box's face, which is 2 cm behind the port.
	kit.turned("bare", PackedVector2Array([Vector2(0.11, -0.022), Vector2(0.11, -0.013), Vector2(0.095, -0.0115), Vector2(0, -0.0115)]), face.call(0.0, 0.0, 0.0), 0.4, 0.5, 20)
	kit.turned("vinyl" if hose else "ink", [Vector2(0.062, -0.0125), Vector2(0.062, -0.0085), Vector2(0, -0.0085)], face.call(0.0, 0.0, 0.0), 0.6, 0.0, 16)
	if running:
		kit.lamp("working", Vector3(0.06, 0.06, 0.012), face.call(0.15, 0.12, 0.016), 0.5)
	else:
		kit.plate("ash", Vector2(0.06, 0.06), face.call(0.15, 0.12, 0.022), 0.012)
	# The lever: up when it's on, across when it's off.
	kit.block("grip", Vector3(0.045, 0.19, 0.012), face.call(0.15, -0.06, 0.015) * ShipKit.at(0, 0, 0, Vector3(0, 0, 0.0 if on else 1.35)), 0.7)
	kit.sticker(Vector2(0.34, 0.07), face.call(-0.02 if upper else 0.1, 0.16, 0.019), "paper", "THRUSTER %d" % number)


## The glowing core at the back of the mouth, and the fan that turns in front of it.
func _fan(type: String, running: bool) -> void:
	var kind: Dictionary = KINDS[type]
	var r: float = kind.radius
	_core = MeshInstance3D.new()
	_core.name = "Core"
	var disc := CylinderMesh.new()
	disc.top_radius = r * 0.56
	disc.bottom_radius = r * 0.56
	disc.height = 0.02
	disc.radial_segments = 32
	disc.rings = 0
	_core.mesh = disc
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = ShipKit.color(kind.glow if running else "cold")
	if not running:
		lit.albedo_color = lit.albedo_color.darkened(0.6)
	_core.material_override = lit
	_core.rotation.x = PI / 2.0
	_core.position.z = -kind.length + 0.235
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shown.add_child(_core)
	var grid := WornKit.new(75 + number)
	grid.tidy()
	for radius: float in [r * 0.22, r * 0.4, r * 0.58]:
		var ring := PackedVector3Array()
		for i in 33:
			var at := Vector2.from_angle(i * TAU / 32.0) * radius
			ring.append(Vector3(at.x, at.y, -kind.length + 0.215))
		grid.tube("gun", 0.012, ring, Transform3D.IDENTITY, false)
	_shown.add_child(grid.build("Grid"))

	var kit := WornKit.new(70 + number)
	kit.tidy()
	for i in BLADES:
		var turn := ShipKit.at(0, 0, 0, Vector3(0, 0, i * TAU / BLADES))
		kit.block("iron", Vector3(r * 0.17, r * 0.56, 0.012), turn * ShipKit.at(0, r * 0.44, 0, Vector3(0, 0.5, 0)), 0.42, 0.45)
	kit.turned("bare", [Vector2(r * 0.19, -0.05), Vector2(r * 0.19, 0.03), Vector2(r * 0.12, 0.07), Vector2(0, 0.08)], _bow(), 0.4, 0.5, 20)
	_guard = kit.build("Guard")
	(_guard as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guard.position.z = -kind.length + 0.11
	_shown.add_child(_guard)
