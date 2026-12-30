class_name EngineBayV2
extends EngineBay
## A drive bay of the Jerry-Rig v2: huge, strange industrial turbines with flared bolted bell
## mouths, deep incandescent furnace throats, protruding iron wire cages, spinning turbine rotors,
## and thick curled pipes & hoses plunging back into the stern bulkhead (matching v2_engine2.jpg).
## An empty bay shows a bolted octagonal blast cover with dangling cut wires and bay signage.

## What each kind of drive is painted: [body, trim, accent].
const PAINTS := {
	"scrap": ["sand", "oxide", "umber"],
	"standard": ["bone", "brass", "oxide"],
	"efficient": ["petrol", "brass", "alloy"],
	"heavy": ["oxide", "gun", "brass"],
}
const BLADE_COUNTS := {"scrap": 9, "standard": 11, "efficient": 13, "heavy": 8}

var _throat: MeshInstance3D


func show_state(type: String, hose: bool, on: bool, running: bool) -> void:
	var fitted := _shown != null and _type == ""
	if _shown:
		_shown.free()
	_core = null
	_throat = null
	_guard = null
	var kit := WornKit.new(60 + number)
	kit.tidy()
	kit.wear = 1.05
	kit.grime = 1.3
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


## Rich saturated furnace glow inside the drive throat: pulsing softly, never casting shadows.
func _process(delta: float) -> void:
	super(delta)
	if not _kind.is_empty():
		var lit := _core.material_override as StandardMaterial3D
		var p := pulse(_type)
		var base := _throat_tint(_type)
		lit.albedo_color = base.lerp(Color.WHITE, 0.28) * (1.05 * p)
		if _throat:
			var tmat := _throat.material_override as StandardMaterial3D
			tmat.albedo_color = base * (0.82 * p)


## Rich, saturated furnace glow per drive kind (matching the fiery orange-amber throats of v2_engine2.jpg).
static func _throat_tint(type: String) -> Color:
	var c := ShipKit.color(KINDS[type].glow)
	if type == "scrap":
		return Color(c.r, c.g * 0.46, c.b * 0.16)
	if type == "standard":
		return Color(1.0, 0.62, 0.28)
	if type == "heavy":
		return Color(1.0, 0.34, 0.12)
	return Color(c.r * 0.48, c.g * 0.96, c.b)


static func _bow(z := 0.0) -> Transform3D:
	return ShipKit.at(0, 0, z, Vector3(0, PI, 0))


func _mount(kit: WornKit, type: String) -> void:
	var plate := WornKit.octagon(Vector2(2.24, 2.24), 0.66)
	kit.prism("gun", plate, 0.08, _bow() * ShipKit.at(0, 0, 0.04), WornKit.octagon(Vector2(1.9, 1.9), 0.56))
	kit.prism("alloy", WornKit.octagon(Vector2(1.9, 1.9), 0.56), 0.068, _bow() * ShipKit.at(0, 0, 0.034))
	for point in WornKit.octagon(Vector2(2.06, 2.06), 0.61):
		kit.bolt(_bow(-0.08) * ShipKit.at(point.x * 0.985, point.y * 0.985, 0), 0.028, 0.02)
	_collide_round(kit, 1.12, 0.22, -0.11)
	if type != "":
		return
	# Empty bay: dark octagonal blast bulkhead with cross-bracing, dangling cut wires (as in v2_engine2.jpg).
	kit.turned("umber", [Vector2(0.84, 0), Vector2(0.84, 0.09), Vector2(0.76, 0.14), Vector2(0, 0.14)], _bow(), 0.55, 0.0, 8)
	for i in 8:
		var at := Vector2.from_angle(i * PI / 4.0) * 0.68
		kit.bolt(_bow(-0.14) * ShipKit.at(at.x, at.y, 0), 0.03, 0.02)
	for i in 5:
		var wx := -0.34 + i * 0.17
		var wire: String = WornKit.WIRES[(i + number) % WornKit.WIRES.size()]
		var drop := 0.28 + (i % 3) * 0.14
		kit.tube(wire, 0.014, [Vector3(wx, 0.68, -0.11), Vector3(wx + 0.03 * (i - 2), 0.68 - drop * 0.5, -0.17),
			Vector3(wx - 0.02 * (i - 2), 0.68 - drop, -0.16)], Transform3D.IDENTITY, true, 0.65, 0.0, 6)
	kit.hazard(Vector2(0.98, 0.13), _bow(-0.142) * ShipKit.at(0, -0.34, 0))
	kit.name_plate("BAY %d" % number, _bow(-0.142) * ShipKit.at(0, 0.16, 0), 0.66, "oxide")
	kit.name_plate("NO UNIT", _bow(-0.142) * ShipKit.at(0, -0.07, 0), 0.66, "gun")


func _collide_round(kit: WornKit, radius: float, long: float, z: float) -> void:
	_collide_round_at(kit, radius, long, Vector3(0, 0, z))


func _collide_round_at(kit: WornKit, radius: float, long: float, at: Vector3) -> void:
	var round := CylinderShape3D.new()
	round.radius = radius
	round.height = long
	kit._collide(round, ShipKit.at(at.x, at.y, at.z, Vector3(PI / 2.0, 0, 0)))


func _drive(kit: WornKit, type: String, upper: bool) -> void:
	var kind: Dictionary = KINDS[type]
	# Bigger, chunkier flared bell scale (strictly inside the octagonal housing & collision cylinder!).
	var r: float = minf(kind.radius * 1.16, 1.02)
	var long: float = kind.length
	var tint: String = PAINTS[type][0]
	var trim: String = PAINTS[type][1]
	var accent: String = PAINTS[type][2]
	_collide_round(kit, r * 1.09, long + 0.18, -(long + 0.16) / 2.0)
	# Sculpted bulbous turbine housing with a wide flared intake bell and DEEP recessed throat cavity.
	var throat_depth := minf(0.56, long * 0.40)
	kit.turned(tint, [
		Vector2(r * 0.72, 0), Vector2(r * 1.06, 0.10), Vector2(r * 1.06, 0.28),
		Vector2(r * 0.86, 0.38), Vector2(r * 0.90, long - 0.52),
		Vector2(r * 1.08, long - 0.34), Vector2(r * 1.08, long - 0.04),
		Vector2(r * 0.96, long - 0.008), Vector2(r * 0.84, long - 0.008),
		Vector2(r * 0.74, long - throat_depth), Vector2(0, long - throat_depth),
	], _bow(), 0.46, 0.26, 32)
	# Heavy bolted flared lip collar round the mouth (as in v2_engine2.jpg).
	kit.turned(trim, [
		Vector2(r * 1.02, long - 0.11), Vector2(r * 1.09, long - 0.08),
		Vector2(r * 1.09, long - 0.008), Vector2(r * 1.00, long + 0.01),
		Vector2(r * 0.84, long + 0.01), Vector2(r * 0.82, long - 0.09),
	], _bow(), 0.44, 0.42, 32)
	for i in 18:
		var at := Vector2.from_angle(i * TAU / 18.0) * r * 0.95
		kit.bolt(_bow(-long - 0.01) * ShipKit.at(at.x, at.y, 0), 0.028, 0.014)
	# Reinforcing coils / cooling fins along the barrel.
	for i: int in kind.coils:
		var z: float = 0.42 + (long - 0.92) * i / maxf(1.0, kind.coils - 1.0)
		var ring_tint := trim if i % 2 == 0 else accent
		var band := 0.03 if type == "efficient" else 0.052
		kit.turned(ring_tint, [Vector2(r * 0.87, z - band), Vector2(r * 1.03, z - band * 0.8),
			Vector2(r * 1.03, z + band * 0.8), Vector2(r * 0.87, z + band)], _bow(), 0.44, 0.42, 32)
	# Heavy radial cooling ribs & armored brackets around the barrel.
	var rib_n := 8 if type in ["heavy", "standard"] else 6
	for i in rib_n:
		var a := i * TAU / rib_n + 0.22
		var pos := Vector2.from_angle(a) * (r * 0.95)
		kit.block("gun", Vector3(0.06, 0.12, long * 0.58), ShipKit.at(pos.x, pos.y, -long * 0.52, Vector3(0, 0, a - PI / 2.0)))
	# Seven curled external fuel & bleed pipes looping straight from the flared mouth back into the stern wall!
	for i in 7:
		var angle := PI / 2.0 + (i - 3) * 0.36
		var way := Vector3(cos(angle), sin(angle), 0)
		var pipe_tint: String = ["brass", "oxide", "gun", "sand", "petrol", "oxide", "brass"][i]
		kit.tube(pipe_tint, 0.034, [
			way * r * 0.86 + Vector3(0, 0, -0.02),
			way * r * 1.07 + Vector3(0, 0, -0.26),
			way * r * 1.04 + Vector3(0, 0, -long * 0.56),
			way * r * 1.05 + Vector3(0, 0, -long + 0.24),
			way * r * 0.88 + Vector3(0, 0, -long + 0.10),
		], Transform3D.IDENTITY, true, 0.46, 0.35, 8)
	# Thick flexible umbilical hoses looping out of the lower flanks straight into bolted sockets on the stern wall!
	for side: float in [-1.0, 1.0]:
		var hose_tint := "vinyl" if type in ["heavy", "scrap"] else "rubber"
		kit.tube(hose_tint, 0.044, [
			Vector3(side * r * 0.88, -r * 0.32, -long + 0.28),
			Vector3(side * (r * 1.06), -r * 0.52, -long * 0.55),
			Vector3(side * (r * 1.04), -r * 0.42, -0.18),
			Vector3(side * r * 0.90, -r * 0.26, -0.02),
		], Transform3D.IDENTITY, true, 0.65, 0.0, 10)
		kit.turned("brass", [Vector2(0.072, -0.06), Vector2(0.072, 0.02), Vector2(0.048, 0.03)],
			_bow(-0.04) * ShipKit.at(-side * r * 0.90, -r * 0.26, 0), 0.42, 0.45, 12)
	# Kind-specific strange machinery details so every drive looks distinct and hand-built.
	if type == "scrap":
		for z: float in [-long * 0.38, -long * 0.58]:
			kit.turned("oxide", [Vector2(r * 0.88, -0.035), Vector2(r * 0.98, -0.025), Vector2(r * 0.98, 0.025), Vector2(r * 0.88, 0.035)],
				ShipKit.at(0, 0, z, Vector3(0.09, 0, 0)), 0.72, 0.0, 24)
		# Bolted scrap-iron bleed canister strapped awkwardly to the top-side.
		kit.turned("olive", [Vector2(0, -0.26), Vector2(0.11, -0.22), Vector2(0.11, 0.22), Vector2(0, 0.26)],
			ShipKit.at(r * 0.66, r * 0.66, -long * 0.48, Vector3(0, 0, -0.5)), 0.55, 0.2, 14)
	elif type == "standard":
		for side: float in [-1.0, 1.0]:
			kit.turned("brass", [Vector2(0.085, 0), Vector2(0.085, 0.16), Vector2(0.05, 0.22), Vector2(0, 0.22)],
				ShipKit.at(side * r * 0.84, r * 0.46, -long * 0.48, Vector3(-PI / 2.0, 0, -side * 0.55)), 0.42, 0.45, 14)
	elif type == "efficient":
		for side: float in [-1.0, 1.0]:
			kit.block("gun", Vector3(0.11, 0.13, long * 0.74), ShipKit.at(side * r * 0.95, 0.0, -long * 0.52))
			kit.lamp("cool", Vector3(0.035, 0.05, long * 0.54), ShipKit.at(side * (r * 0.99 + 0.01), 0.0, -long * 0.52), 0.5)
	elif type == "heavy":
		# Twin side booster bottles (kept strictly inside collision radius) + heavy bolted collar clamps.
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * (r + 0.04), -0.35, 0)
			kit.turned("bone", [Vector2(0.08, long / 2.0 - 0.56), Vector2(0.168, long / 2.0 - 0.46), Vector2(0.168, long / 2.0 + 0.46),
				Vector2(0.08, long / 2.0 + 0.56), Vector2(0, long / 2.0 + 0.56)], _bow() * ShipKit.at(-at.x, at.y, 0), 0.5, 0.2, 20)
			_collide_round_at(kit, 0.17, 1.12, Vector3(at.x, at.y, -long / 2.0))
			for z: float in [-0.32, 0.32]:
				kit.block("gun", Vector3(r * 0.28, 0.07, 0.09), ShipKit.at(side * r * 0.88, at.y, -long / 2.0 + z))
			kit.tube("brass", 0.032, [Vector3(at.x, at.y + 0.16, -long * 0.5), Vector3(side * r * 0.84, at.y + 0.34, -long * 0.5)],
				Transform3D.IDENTITY, false, 0.42, 0.45, 8)
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.08, 0.18, 0.24), ShipKit.at(side * r * 0.5, -r * 0.72, -0.2, Vector3(0, 0, side * 0.6)))
	if not upper:
		# Lower drives sit solidly on the raised Bay 1/2 drive beds (y = 0.34).
		var deck_y := 0.34
		var legs := position.y - r - deck_y
		for z: float in [-long + 0.32, -0.42]:
			kit.block("gun", Vector3(r * 1.48, 0.12, 0.16), ShipKit.at(0, -r - 0.05, z))
			for side: float in [-1.0, 1.0]:
				kit.block("gun", Vector3(0.12, legs - 0.04, 0.14), ShipKit.at(side * r * 0.60, deck_y + (legs - 0.04) / 2.0 - position.y, z))
				kit.block("iron", Vector3(0.18, 0.04, 0.20), ShipKit.at(side * r * 0.60, deck_y + 0.015 - position.y, z), 0.42, 0.45)
			kit.solid(Vector3(r * 1.48, legs, 0.16), ShipKit.at(0, deck_y + legs / 2.0 - position.y, z))
	var way := Vector3(-signf(position.x), 0, 0)
	var at := way * (r * 1.01 + 0.005) + Vector3(0, -r * 0.12, -long * 0.5)
	kit.sticker(Vector2(0.28, 0.22), Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), at), "paper", str(number))


func _drive_port(kit: WornKit, type: String, hose: bool, on: bool, running: bool, upper: bool) -> void:
	var r: float = minf((KINDS[type].radius if type != "" else 0.8) * 1.16, 1.02)
	var box := port + Vector3(0.0 if upper else 0.12, 0, 0.12)
	if upper:
		kit.tube("brass", 0.04, [port + Vector3(0, 0.1, 0.2), Vector3(port.x, port.y + 0.55, -0.065),
			Vector3(port.x, 3.0 - position.y, -0.065), Vector3(-position.x * 0.16, 4.3 - position.y, -0.065),
			Vector3(-position.x * 0.1, -r * 0.75, -0.075)], Transform3D.IDENTITY, false)
	else:
		var front: float = -KINDS[type].length + 0.32
		var low := 0.055 - position.y
		var deck_y := 0.34 - position.y
		var step_z := V2Layout.ENGINE_STERN_Z - position.z - 0.06
		kit.tube("brass", 0.05, [
			Vector3(port.x + 0.24, low, port.z + 0.14),
			Vector3(0, low, port.z + 0.14),
			Vector3(0, low, step_z),
			Vector3(0, deck_y + 0.055, step_z),
			Vector3(0, deck_y + 0.055, front),
		], Transform3D.IDENTITY, false)
		kit.tube("brass", 0.06, [Vector3(0, deck_y + 0.055, front), Vector3(0, -r * 0.9, front)], Transform3D.IDENTITY, false)
		var post := port.y + position.y - 0.1
		var foot := Vector3(port.x + 0.24, post / 2.0 - position.y, port.z + 0.12)
		kit.block("gun", Vector3(0.1, post, 0.1), Transform3D(Basis.IDENTITY, foot))
		kit.solid(Vector3(0.1, post, 0.1), Transform3D(Basis.IDENTITY, foot))
	kit.block("gun", Vector3(0.5, 0.44, 0.2), Transform3D(Basis.IDENTITY, box))
	kit.solid(Vector3(0.5, 0.44, 0.2), Transform3D(Basis.IDENTITY, box))
	var face := func(x: float, y: float, z: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, PI), port + Vector3(x, y, z))
	kit.turned("bare", PackedVector2Array([Vector2(0.11, -0.022), Vector2(0.11, -0.013), Vector2(0.095, -0.0115), Vector2(0, -0.0115)]), face.call(0.0, 0.0, 0.0), 0.4, 0.5, 20)
	kit.turned("vinyl" if hose else "ink", [Vector2(0.062, -0.0125), Vector2(0.062, -0.0085), Vector2(0, -0.0085)], face.call(0.0, 0.0, 0.0), 0.6, 0.0, 16)
	if running:
		kit.lamp("working", Vector3(0.06, 0.06, 0.012), face.call(0.15, 0.12, 0.016), 0.5)
	else:
		kit.plate("ash", Vector2(0.06, 0.06), face.call(0.15, 0.12, 0.022), 0.012)
	kit.block("grip", Vector3(0.045, 0.19, 0.012), face.call(0.15, -0.06, 0.015) * ShipKit.at(0, 0, 0, Vector3(0, 0, 0.0 if on else 1.35)), 0.7)
	kit.sticker(Vector2(0.28, 0.065), face.call(-0.07 if upper else -0.02, 0.165, 0.019), "paper", "drive %d" % number)


## Deep incandescent furnace throat, spinning turbine fan blades, and protruding iron bar cage
## bolted over the mouth. All moving & glowing parts cast NO shadows.
func _fan(type: String, running: bool) -> void:
	var kind: Dictionary = KINDS[type]
	var r: float = minf(kind.radius * 1.16, 1.02)
	var long: float = kind.length
	var throat_depth := minf(0.56, long * 0.40)
	var base_col := _throat_tint(type) if running else ShipKit.color("cold").darkened(0.65)
	# 1) Deep glowing conical furnace throat liner inside the flared intake mouth.
	_throat = MeshInstance3D.new()
	_throat.name = "Throat"
	var cone := CylinderMesh.new()
	cone.top_radius = r * 0.81
	cone.bottom_radius = r * 0.66
	cone.height = throat_depth - 0.05
	cone.radial_segments = 28
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	_throat.mesh = cone
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.cull_mode = BaseMaterial3D.CULL_FRONT
	tmat.albedo_color = base_col * (0.82 if running else 0.5)
	_throat.material_override = tmat
	_throat.rotation.x = -PI / 2.0
	_throat.position.z = -long + throat_depth * 0.52
	_throat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shown.add_child(_throat)
	# 2) Hot inner core disc at the back of the throat.
	_core = MeshInstance3D.new()
	_core.name = "Core"
	var disc := CylinderMesh.new()
	disc.top_radius = r * 0.70
	disc.bottom_radius = r * 0.70
	disc.height = 0.02
	disc.radial_segments = 28
	disc.rings = 0
	_core.mesh = disc
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = base_col.lerp(Color.WHITE, 0.28) if running else base_col
	_core.material_override = lit
	_core.rotation.x = PI / 2.0
	_core.position.z = -long + throat_depth - 0.03
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shown.add_child(_core)
	# 3) Spinning heavy turbine blades silhouetted cleanly in front of the incandescent throat.
	var blades: int = BLADE_COUNTS.get(type, 11)
	var kit := WornKit.new(70 + number)
	kit.tidy()
	for i in blades:
		var turn := ShipKit.at(0, 0, 0, Vector3(0, 0, i * TAU / blades))
		kit.block("iron", Vector3(r * 0.19, r * 0.64, 0.018), turn * ShipKit.at(0, r * 0.45, 0, Vector3(0, 0.54, 0)), 0.42, 0.45)
	kit.turned("bare", [Vector2(r * 0.22, -0.05), Vector2(r * 0.22, 0.06), Vector2(r * 0.12, 0.14), Vector2(0, 0.16)], _bow(), 0.38, 0.52, 20)
	_guard = kit.build("Guard")
	(_guard as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guard.position.z = -long + throat_depth * 0.48
	_shown.add_child(_guard)
	# 4) Protruding iron bar intake cage bolted to the flared bell mouth (sticks 0.14 m proud, strictly inside collision!).
	var grid := WornKit.new(75 + number)
	grid.tidy()
	var z_lip := -long - 0.005
	var z_mid := -long - 0.095
	var z_tip := -long - 0.145
	# Concentric domed guard hoops.
	for hoop: Array in [[r * 0.72, z_mid], [r * 0.42, z_tip], [r * 0.16, z_tip]]:
		var ring := PackedVector3Array()
		for i in 33:
			var at := Vector2.from_angle(i * TAU / 32.0) * float(hoop[0])
			ring.append(Vector3(at.x, at.y, float(hoop[1])))
		grid.tube("gun", 0.016, ring, Transform3D.IDENTITY, false, 0.48, 0.35, 8)
	# Eight bent cage ribs curving from the bolted lip out over the mouth to the center hub ring.
	var ribs := 8 if type in ["heavy", "standard"] else 6
	for i in ribs:
		var a := i * TAU / ribs + PI / ribs
		var dir := Vector2.from_angle(a)
		grid.tube("iron", 0.016, [
			Vector3(dir.x * r * 0.88, dir.y * r * 0.88, z_lip + 0.02),
			Vector3(dir.x * r * 0.72, dir.y * r * 0.72, z_mid),
			Vector3(dir.x * r * 0.42, dir.y * r * 0.42, z_tip),
			Vector3(dir.x * r * 0.16, dir.y * r * 0.16, z_tip),
		], Transform3D.IDENTITY, false, 0.44, 0.42, 6)
	var grid_mesh := grid.build("Grid")
	grid_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shown.add_child(grid_mesh)
