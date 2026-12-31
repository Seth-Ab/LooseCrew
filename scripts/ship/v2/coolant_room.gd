extends WornRoom
## The ship's coolant room (coolant), off the aft passage right next to the engine room:
## dim teal and frost, with one bolted window of glowing swirling coolant between two fat
## vertical tanks with sight glasses, a pump with a spinning cast-iron flywheel, thick
## insulated pipes with big hand wheels, a ribbed heat exchanger, a gauge manifold, a
## recessed drain grate in the floor, frost buildup, and slow condensation drips.

const COOLANT_SHADER := preload("res://scripts/ship/v2/coolant_glow.gdshader")

const PAINT := {"main": "ash", "lower": "umber", "kick": "gun", "header": "petrol", "accent": "petrol"}
const SLOPE_CUT := 0.36

var _coolant_mat: ShaderMaterial
var _flywheel: MeshInstance3D
var _drip: MeshInstance3D
var _phase := 0.0
var _run_level := 1.0
var _drip_t := 0.0


func _ready() -> void:
	_setup_solids()
	super()


func _setup_solids() -> void:
	var b := inner()
	var top := V2Layout.top_y(room)
	_add_slope_solid("SlopeStarboard", "starboard", b.end.x, b.position.y, b.end.y, top, SLOPE_CUT)
	_add_slope_solid("SlopeFore", "fore", b.position.y, b.position.x + 0.06, b.end.x - SLOPE_CUT, top, SLOPE_CUT)
	_add_slope_solid("SlopeAft", "aft", b.end.y, b.position.x + 0.06, b.end.x - SLOPE_CUT, top, SLOPE_CUT)


func _add_slope_solid(title: String, side: String, at_coord: float, from: float, to: float, top_y: float, cut: float) -> void:
	var length := to - from
	if length < 0.05:
		return
	var mid := (from + to) * 0.5
	var diag := cut * sqrt(2.0) + 0.05
	var extra := 0.072
	var thick := cut * 0.7071 + extra
	var inset := cut * 0.5 - (cut * 0.7071 - extra) * 0.5 * 0.7071
	var b := GrayBlock.new()
	b.name = title
	b.drawn = false
	b.tint = "navy"
	match side:
		"starboard":
			b.position = Vector3(at_coord - inset, top_y - inset, mid)
			b.rotation = Vector3(0, 0, PI * 0.25)
			b.size = Vector3(thick, diag, length)
		"fore":
			b.position = Vector3(mid, top_y - inset, at_coord + inset)
			b.rotation = Vector3(PI * 0.25, 0, 0)
			b.size = Vector3(length, diag, thick)
		"aft":
			b.position = Vector3(mid, top_y - inset, at_coord - inset)
			b.rotation = Vector3(-PI * 0.25, 0, 0)
			b.size = Vector3(length, diag, thick)
	add_child(b, true)


func _process(delta: float) -> void:
	var alarm := not LifeSupport.failed_systems(get_tree()).is_empty()
	_run_level = move_toward(_run_level, 0.0 if alarm else 1.0, delta / V2Lighting.FADE_S)
	_phase += delta * _run_level
	if _coolant_mat:
		_coolant_mat.set_shader_parameter("phase", _phase)
		_coolant_mat.set_shader_parameter("level", _run_level)
	if _flywheel:
		_flywheel.rotate_object_local(Vector3.BACK, 2.4 * delta * _run_level)
	if _drip:
		_drip_t = fmod(_drip_t + delta * 0.36 * _run_level, 1.0)
		var fall := clampf((_drip_t - 0.56) / 0.44, 0.0, 1.0)
		_drip.visible = _run_level > 0.05 and _drip_t > 0.48
		_drip.position.y = lerpf(0.90, 0.02, fall * fall)
		var stretch := 1.0 + fall * 1.4
		_drip.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch))


func _dress() -> void:
	var b := inner()
	var low := V2Layout.floor_y(room)
	var top := V2Layout.top_y(room)
	var wall_top := top - SLOPE_CUT
	var port_x := b.position.x
	var star_x := b.end.x
	var fore_z := b.position.y
	var aft_z := b.end.y

	var kit := WornKit.new(563)
	kit.handles = false
	kit.wear = 0.85
	kit.rust = 0.55
	kit.dust = 0.25
	kit.grime = 1.05

	var tanks: GrayBlock = get_node("CoolantTanks")
	var pump: GrayBlock = get_node("CoolantPump")
	var exch: GrayBlock = get_node("HeatExchanger")
	for blk: GrayBlock in [tanks, pump, exch]:
		blk.drawn = false

	_dress_port_wall(kit, port_x, fore_z, aft_z, low, top)
	_dress_starboard_wall(kit, star_x, fore_z, aft_z, low, wall_top, top)
	_dress_fore_wall(kit, fore_z, port_x, star_x, low, wall_top, top)
	_dress_aft_wall(kit, aft_z, port_x, star_x, low, wall_top, top)
	_dress_ceiling_and_floor(kit, b, low, top)
	_dress_doorways(kit, top - low)

	# Heavy coolant machinery.
	_dress_coolant_tanks(kit, tanks)
	_dress_coolant_pump(kit, pump)
	_dress_heat_exchanger(kit, exch)

	var mesh := kit.build("Dressing")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

	_build_coolant_windows(tanks)
	_build_flywheel(pump)
	_build_drip()
	_alarm_lenses()


# --- Walls, slopes, ceiling pipes, and floor drain grate --------------------------------------

func _dress_port_wall(kit: WornKit, port_x: float, fore_z: float, aft_z: float, low: float, top: float) -> void:
	var door := V2Layout.doorways(room)[0]
	var door_a: float = door.at.y - door.width / 2.0 - DOOR_SIDE
	var door_b: float = door.at.y + door.width / 2.0 + DOOR_SIDE
	for beside: Vector2 in [Vector2(fore_z + 0.048, door_a), Vector2(door_b, aft_z - 0.048)]:
		if beside.y - beside.x > 0.02:
			flat_plates(kit, flat_wall("port", port_x, beside.x, beside.y, low, low + 1.3), ["umber"], 0.8)
			flat_plates(kit, flat_wall("port", port_x, beside.x, beside.y, low + 1.3, top), ["ash"], 0.8)
	for cz: float in [fore_z + 0.024, aft_z - 0.024]:
		kit.block("gun", Vector3(0.048, top - low, 0.048), ShipKit.at(port_x + 0.024, (low + top) * 0.5, cz))
		backing(kit, flat_wall("port", port_x, cz - 0.024, cz + 0.024, low, top))


func _dress_starboard_wall(kit: WornKit, star_x: float, fore_z: float, aft_z: float, low: float, wall_top: float, top: float) -> void:
	V2Panels.calm(kit, flat_wall("starboard", star_x, fore_z, aft_z, low, wall_top), "steel", "umber")
	var sw := _slope_strip(flat_wall("starboard", star_x, fore_z, aft_z, low, top), SLOPE_CUT)
	V2Panels.slope(kit, sw, "ribbed", "petrol")
	kit.tube("gun", 0.026, [Vector3(star_x - 0.02, wall_top, fore_z), Vector3(star_x - 0.02, wall_top, aft_z)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)


func _dress_fore_wall(kit: WornKit, fore_z: float, port_x: float, star_x: float, low: float, wall_top: float, top: float) -> void:
	var rail_x := port_x + 0.42  # Keep port end flat for CoolantDoor grab rail at (5.90, 10.90).
	backing(kit, flat_wall("fore", fore_z, port_x, star_x, low, top))
	flat_plates(kit, flat_wall("fore", fore_z, port_x + 0.048, rail_x, low, wall_top), ["umber", "ash"], 0.75, false)
	V2Panels.calm(kit, flat_wall("fore", fore_z, rail_x, star_x - 0.048, low, wall_top), "steel", "umber")
	var sw := _slope_strip(flat_wall("fore", fore_z, port_x + 0.048, star_x - SLOPE_CUT, low, top), SLOPE_CUT)
	V2Panels.slope(kit, sw, "plain", "gun")
	var cap := flat_wall("fore", fore_z, star_x - SLOPE_CUT, star_x, wall_top, top)
	kit.plate("gun", Vector2(cap.length, cap.height), cap.at(cap.length * 0.5, cap.height * 0.5), 0.024)
	kit.tube("gun", 0.026, [Vector3(port_x + 0.04, wall_top, fore_z + 0.02), Vector3(star_x - SLOPE_CUT + 0.005, wall_top, fore_z + 0.02)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)

	# --- RepairSpot: recessed 0.62 x 0.62 m coolant filter/bleed service hatch at (6.72, 1.20, 10.70) ---
	_repair_hatch(kit, ShipKit.at(6.72, 1.20, fore_z + 0.036))

	# --- Gauge manifold on the starboard half of the fore wall (x = 7.22..8.06, <= 0.11 m off wall) ---
	_gauge_manifold(kit, fore_z)


func _dress_aft_wall(kit: WornKit, aft_z: float, port_x: float, star_x: float, low: float, wall_top: float, top: float) -> void:
	# Backs directly onto the engine room: heavy dark bolted bulkhead + thick insulated pipe trunks!
	backing(kit, flat_wall("aft", aft_z, port_x, star_x, low, top))
	V2Panels.calm(kit, flat_wall("aft", aft_z, port_x + 0.048, star_x - 0.048, low, wall_top), "steel", "umber")
	var sw := _slope_strip(flat_wall("aft", aft_z, port_x + 0.048, star_x - SLOPE_CUT, low, top), SLOPE_CUT)
	V2Panels.slope(kit, sw, "plain", "petrol")
	var cap := flat_wall("aft", aft_z, star_x - SLOPE_CUT, star_x, wall_top, top)
	kit.plate("gun", Vector2(cap.length, cap.height), cap.at(cap.length * 0.5, cap.height * 0.5), 0.024)
	kit.tube("gun", 0.026, [Vector3(port_x + 0.04, wall_top, aft_z - 0.02), Vector3(star_x - SLOPE_CUT + 0.005, wall_top, aft_z - 0.02)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	for cz: float in [10.724, aft_z - 0.024]:
		kit.block("gun", Vector3(0.048, wall_top - low, 0.048), ShipKit.at(star_x - 0.024, (low + wall_top) * 0.5, cz))

	# Thick horizontal insulated pipe trunk along the aft wall upper slope (inside SlopeAft solid!)
	# connecting from starboard tanks toward the port/engine bulkhead penetrations.
	_lagged_pipe(kit, Vector3(6.48, 2.74, aft_z - 0.16), Vector3(8.56, 2.74, aft_z - 0.16), 0.068, "bone")
	kit.block("gun", Vector3(0.18, 0.18, 0.16), ShipKit.at(6.48, 2.74, aft_z - 0.08))
	# Three vertical insulated risers hugging the aft wall (<= 0.115 m off wall), each anchored cleanly
	# at BOTH ends into bolted floor/pump junction flanges and upper engine-room bulkhead flanges!
	var risers: Array[Array] = [
		[6.48, 0.02, 2.74, "bone"],    # Full floor-to-trunk feed riser with floor gland box.
		[6.59, 0.92, 1.88, "petrol"],  # Aligns directly with CoolantPump suction riser!
		[7.05, 0.92, 1.88, "bone"],    # Aligns directly with CoolantPump discharge riser!
	]
	for r: Array in risers:
		var rx: float = r[0]
		var r_bot: float = r[1]
		var r_top: float = r[2]
		var rtint: String = r[3]
		_lagged_pipe(kit, Vector3(rx, r_bot, aft_z - 0.055), Vector3(rx, r_top, aft_z - 0.055), 0.042, rtint)
		# Bolted floor or lower bulkhead gland collar closing the bottom end cleanly.
		if r_bot < 0.1:
			kit.turned("gun", [Vector2(0.085, 0), Vector2(0.085, 0.06), Vector2(0.062, 0.08), Vector2(0, 0.08)],
				ShipKit.at(rx, 0.0, aft_z - 0.055, Vector3(-PI / 2.0, 0, 0)), 0.5, 0.3, 12)
		else:
			kit.block("gun", Vector3(0.14, 0.12, 0.11), ShipKit.at(rx, r_bot, aft_z - 0.055))
		# Heavy bolted steel flange box where pipe punches through into the engine room.
		kit.turned("gun", [Vector2(0.090, 0), Vector2(0.090, 0.032), Vector2(0.068, 0.050), Vector2(0, 0.050)],
			ShipKit.at(rx, r_top, aft_z - 0.005, Vector3(0, PI, 0)), 0.5, 0.3, 12)
		# Frost rime ring around cold bulkhead penetration (0.055 + 0.058 = 0.113 m < 0.12 m).
		_frost_collar(kit, ShipKit.at(rx, r_top - 0.14, aft_z - 0.055, Vector3(-PI / 2.0, 0, 0)), 0.044)
	# Horizontal insulated pipe tying HeatExchanger bottom manifold directly into the aft tank & pump riser!
	_lagged_pipe(kit, Vector3(7.05, 0.92, aft_z - 0.055), Vector3(8.22, 0.92, aft_z - 0.055), 0.038, "petrol")
	kit.block("gun", Vector3(0.14, 0.14, 0.12), ShipKit.at(8.22, 0.92, aft_z - 0.055))
	# Vertical supply & return pipes connecting HeatExchanger (x = 7.78, y = 0.92..2.28) cleanly to
	# floor manifold below and aft upper pipe trunk above (hugging aft wall <= 0.11 m)!
	for hx: float in [7.58, 7.98]:
		_lagged_pipe(kit, Vector3(hx, 0.02, aft_z - 0.055), Vector3(hx, 1.00, aft_z - 0.055), 0.040, "petrol" if hx < 7.7 else "bone")
		kit.turned("gun", [Vector2(0.082, 0), Vector2(0.082, 0.055), Vector2(0.060, 0.075), Vector2(0, 0.075)],
			ShipKit.at(hx, 0.0, aft_z - 0.055, Vector3(-PI / 2.0, 0, 0)), 0.5, 0.3, 12)
		_lagged_pipe(kit, Vector3(hx, 2.20, aft_z - 0.055), Vector3(hx, 2.74, aft_z - 0.055), 0.040, "bone" if hx < 7.7 else "petrol")
		kit.block("gun", Vector3(0.13, 0.12, 0.11), ShipKit.at(hx, 2.74, aft_z - 0.055))


func _dress_ceiling_and_floor(kit: WornKit, b: Rect2, low: float, top: float) -> void:
	# Dark damp deck plates + central recessed drain grate!
	kit.plate("soot", b.size, ShipKit.at(b.get_center().x, low - 0.042, b.get_center().y, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.8)
	kit.deck(b, low, 0.85)
	_floor_drain_grate(kit, Rect2(6.95, 11.20, 0.96, 0.66), low)

	# Ceiling sheets inside slopes + heavy gun-gray portal ribs + overhead insulated pipe + dim teal lamp.
	var ceil_rect := Rect2(b.position.x, b.position.y + SLOPE_CUT, b.size.x - SLOPE_CUT, b.size.y - 2.0 * SLOPE_CUT)
	backing(kit, ceiling_wall(b, top))
	var nx := 3
	var dx := ceil_rect.size.x / nx
	for i in nx:
		var sub := ceiling_wall(Rect2(ceil_rect.position.x + i * dx, ceil_rect.position.y, dx, ceil_rect.size.y), top)
		V2Panels.sheet(kit, sub, Rect2(0, 0, sub.length, sub.height), "gun" if i == 1 else "umber", 0.024, false)
	for rx: float in [6.80, 7.98]:
		kit.block("gun", Vector3(0.14, 0.08, ceil_rect.size.y), ShipKit.at(rx, top - 0.040, ceil_rect.get_center().y))
	# Overhead insulated pipe hugging the ceiling (center y = 2.950, radius = 0.046 => lowest y = 2.886, 0.114 m < 0.12 m!)
	_lagged_pipe(kit, Vector3(6.95, 2.950, 11.52), Vector3(8.56, 2.950, 11.52), 0.046, "bone")
	kit.block("gun", Vector3(0.18, 0.104, 0.16), ShipKit.at(6.95, 2.952, 11.52))
	# Frosted collar directly above the drain grate at x = 7.45, z = 11.52 (0.046 + 0.018 = 0.064 -> y = 2.886).
	_frost_collar(kit, ShipKit.at(7.45, 2.950, 11.52, Vector3(0, PI / 2.0, 0)), 0.046)
	# Dim cool-teal caged ceiling tube lamp.
	var lamp: Light3D = get_node("Light")
	kit.tube_lamp(ShipKit.at(lamp.position.x, top + 0.02, lamp.position.z, Vector3(PI / 2.0, PI / 2.0, 0)), 0.84, "cool", true)


func _floor_drain_grate(kit: WornKit, area: Rect2, y: float) -> void:
	var mid := area.get_center()
	# Dark wet condensation ring around the grate rim. All of it is over the deck's treads.
	kit.plate("umber", area.size + Vector2.ONE * 0.18, ShipKit.at(mid.x, y + 0.001, mid.y, Vector3(-PI / 2.0, 0, 0)), 0.011, 0.16, 0.25)
	# Beveled iron coaming frame + dark sump floor + parallel steel grate bars.
	kit.plate("gun", area.size + Vector2.ONE * 0.06, ShipKit.at(mid.x, y + 0.003, mid.y, Vector3(-PI / 2.0, 0, 0)), 0.013, 0.45, 0.35)
	kit.plate("soot", area.size - Vector2.ONE * 0.04, ShipKit.at(mid.x, y + 0.009, mid.y, Vector3(-PI / 2.0, 0, 0)), 0.0095, 0.85)
	var bars := 13
	for i in bars:
		var bx := lerpf(area.position.x + 0.04, area.end.x - 0.04, float(i) / (bars - 1))
		kit.block("iron", Vector3(0.022, 0.005, area.size.y - 0.04), ShipKit.at(bx, y + 0.022, mid.y), 0.36, 0.5)
	for cz: float in [mid.y - 0.14, mid.y + 0.14]:
		kit.block("iron", Vector3(area.size.x - 0.04, 0.004, 0.018), ShipKit.at(mid.x, y + 0.0195, cz), 0.36, 0.5)


func _repair_hatch(kit: WornKit, at: Transform3D) -> void:
	# 0.62 x 0.62 m bolted coolant filter/valve service hatch centered on RepairSpot (y = 1.20).
	var sz := Vector2(0.62, 0.62)
	kit.plate("gun", sz + Vector2.ONE * 0.06, at, 0.024)
	kit.plate("petrol", sz, at * ShipKit.at(0, 0, 0.024), 0.018)
	kit.plate("umber", sz - Vector2.ONE * 0.09, at * ShipKit.at(0, 0, 0.042), 0.010)
	kit.bolts(at * ShipKit.at(0, 0, 0.042), sz - Vector2.ONE * 0.04, 0.03, 0.011)
	for hy: float in [-0.18, 0.18]:
		kit.block("iron", Vector3(0.026, 0.075, 0.022), at * ShipKit.at(-sz.x * 0.5 + 0.01, hy, 0.042), 0.42, 0.45)
	kit.block("gun", Vector3(0.036, 0.14, 0.016), at * ShipKit.at(sz.x * 0.5 - 0.07, 0, 0.052))
	# Frost rime crust along bottom lip of the cold service hatch.
	kit.plate("cream", Vector2(sz.x - 0.12, 0.032), at * ShipKit.at(0, -sz.y * 0.5 + 0.02, 0.044), 0.009, 0.92)
	kit.hazard(Vector2(sz.x - 0.04, 0.042), at * ShipKit.at(0, -sz.y * 0.5 - 0.055, 0.004))
	kit.sticker(Vector2(0.24, 0.055), at * ShipKit.at(0, 0.20, 0.053), "paper", "filter hatch")


func _gauge_manifold(kit: WornKit, fore_z: float) -> void:
	# Fore wall gauge manifold (x = 7.22..8.06, y = 0.72..2.02, <= 0.11 m off wall).
	var mid_x := 7.64
	var base := ShipKit.at(mid_x, 1.38, fore_z + 0.030)
	kit.plate("gun", Vector2(0.84, 1.18), base, 0.020)
	kit.bolts(base * ShipKit.at(0, 0, 0.020), Vector2(0.84, 1.18), 0.03, 0.009)
	# Heavy horizontal brass/steel manifold bar with bolted end caps, fed by 4 vertical pipes
	# terminated cleanly in top and bottom header gland bars!
	var p_left := (base * ShipKit.at(-0.36, -0.18, 0.042)).origin
	var p_right := (base * ShipKit.at(0.36, -0.18, 0.042)).origin
	kit.duct([p_left, p_right], 0.026, "brass")
	for end_x: float in [-0.36, 0.36]:
		kit.turned("gun", [Vector2(0.036, -0.02), Vector2(0.036, 0.02), Vector2(0, 0.02)],
			base * ShipKit.at(end_x, -0.18, 0.042, Vector3(0, PI / 2.0, 0)), 0.48, 0.3, 10)
	# Bolted top & bottom manifold gland boxes closing every vertical pipe end cleanly.
	for gy: float in [-0.55, 0.55]:
		kit.block("alloy", Vector3(0.76, 0.075, 0.065), base * ShipKit.at(0, gy, 0.036), 0.38, 0.5)
	var pipe_tints: Array[String] = ["petrol", "bone", "petrol", "oxide"]
	var labels: Array[String] = ["PSI", "FLOW", "IN", "OUT"]
	var levels: Array[float] = [0.64, 0.78, 0.28, 0.56]
	for i in 4:
		var px := -0.27 + i * 0.18
		var bot := (base * ShipKit.at(px, -0.53, 0.040)).origin
		var top_p := (base * ShipKit.at(px, 0.53, 0.040)).origin
		kit.duct([bot, top_p], 0.017, pipe_tints[i])
		# Analog pressure/temp gauge mounted cleanly in front of the pipe with clear label plate!
		kit.dial(0.068, base * ShipKit.at(px, 0.24, 0.038), levels[i])
		kit.block("gun", Vector3(0.13, 0.046, 0.022), base * ShipKit.at(px, 0.095, 0.044))
		kit.sticker(Vector2(0.115, 0.036), base * ShipKit.at(px, 0.095, 0.056), "paper", labels[i])
		# Capped brass bleed plug below the bar (non-interactive look).
		kit.turned("brass", [Vector2(0.018, 0), Vector2(0.018, 0.026), Vector2(0.012, 0.032), Vector2(0, 0.032)],
			base * ShipKit.at(px, -0.36, 0.042), 0.35, 0.55, 10)
		if i == 1:
			_frost_collar(kit, base * ShipKit.at(px, -0.46, 0.040, Vector3(-PI / 2.0, 0, 0)), 0.022)
	# Name plate #2: MANIFOLD directly over the fore gauge manifold.
	kit.name_plate("MANIFOLD", ShipKit.at(mid_x, 2.16, fore_z + 0.042), 0.72, "petrol")


# --- Twin vertical tanks, glowing coolant window, pump with flywheel, ribbed heat exchanger --

func _dress_coolant_tanks(kit: WornKit, block: GrayBlock) -> void:
	# Block at (8.55, 1.26, 11.65), size (0.80, 2.52, 1.82), facing -X into room.
	var on := Transform3D(Basis(Vector3.UP, -PI / 2.0), block.position)  # +Z = -X (into room), +X = -Z (fore).
	var foot := on * ShipKit.at(0, -block.size.y * 0.5, 0)
	var front_z := block.size.x * 0.5  # 0.40

	# Heavy floor cradle plinth under both tanks.
	kit.block("gun", Vector3(1.74, 0.14, 0.72), foot * ShipKit.at(0, 0.07, -0.02))
	# Two fat vertical pressure tanks at local x = -0.48 (aft) and +0.48 (fore).
	for side: float in [-1.0, 1.0]:
		var tx := side * 0.48
		var up := foot * ShipKit.at(tx, 0.0, 0.02, Vector3(-PI / 2.0, 0, 0))
		# Fat cylindrical domed pressure vessel (radius = 0.34 m, y = 0.14..2.38).
		kit.turned("petrol" if side > 0.0 else "ash", [
			Vector2(0.24, 0.14), Vector2(0.32, 0.22), Vector2(0.34, 0.34),
			Vector2(0.34, 2.08), Vector2(0.30, 2.24), Vector2(0.18, 2.36), Vector2(0.0, 2.38),
		], up, 0.46, 0.15, 24, true)
		# Three heavy gun-gray clamping bands + bolts around each tank.
		for by: float in [0.58, 1.24, 1.90]:
			kit.turned("gun", [Vector2(0.342, by - 0.032), Vector2(0.356, by - 0.028), Vector2(0.356, by + 0.028), Vector2(0.342, by + 0.032)], up, 0.52, 0.25, 24)
		# Bolted top outlet flange + thick insulated vertical riser straight into the ceiling header!
		kit.turned("alloy", [Vector2(0.115, 2.36), Vector2(0.115, 2.46), Vector2(0.088, 2.49), Vector2(0, 2.49)], up, 0.38, 0.5, 14)
		var t_bot := (foot * ShipKit.at(tx, 2.44, 0.02)).origin
		var t_top := (foot * ShipKit.at(tx, 2.94, 0.02)).origin
		_lagged_pipe(kit, t_bot, t_top, 0.062, "bone")
		kit.block("gun", Vector3(0.18, 0.14, 0.18), foot * ShipKit.at(tx, 2.92, 0.02))
		# Frost buildup around the cold lower tank shoulder & base flange!
		_frost_collar(kit, foot * ShipKit.at(tx, 0.28, 0.02, Vector3(-PI / 2.0, 0, 0)), 0.348)
		_frost_collar(kit, foot * ShipKit.at(tx, 0.54, 0.02, Vector3(-PI / 2.0, 0, 0)), 0.358)
		# Vertical sight-glass column mounted on the room-facing front of each tank (+Z = +0.36).
		var sg := foot * ShipKit.at(tx, 1.32, 0.355)
		kit.block("gun", Vector3(0.10, 0.88, 0.04), sg * ShipKit.at(0, 0, -0.015))
		for end_y: float in [-0.42, 0.42]:
			kit.turned("brass", [Vector2(0.044, 0), Vector2(0.044, 0.045), Vector2(0, 0.045)], sg * ShipKit.at(0, end_y, -0.01), 0.35, 0.55, 12)
		# Protective brass guard rods flanking the sight glass.
		for gx: float in [-0.036, 0.036]:
			kit.tube("brass", 0.006, [Vector3(gx, -0.40, 0.026), Vector3(gx, 0.40, 0.026)], sg, false, 0.35, 0.55, 6)
	# Overhead horizontal insulated crossover pipe joining BOTH tank top headers to the ceiling & aft pipes!
	var hdr_a := (foot * ShipKit.at(-0.80, 2.92, 0.02)).origin
	var hdr_b := (foot * ShipKit.at(0.52, 2.92, 0.02)).origin
	_lagged_pipe(kit, hdr_a, hdr_b, 0.056, "bone")
	kit.block("gun", Vector3(0.16, 0.16, 0.16), foot * ShipKit.at(0.13, 2.92, 0.02))  # Tee joint to ceiling drain pipe (z=11.52).
	# Upper insulated cross-pipe joining the aft tank into the aft slope trunk (z=12.44, y=2.74)!
	var aft_link_a := (foot * ShipKit.at(-0.48, 2.74, 0.02)).origin
	var aft_link_b := (foot * ShipKit.at(-0.79, 2.74, 0.02)).origin
	_lagged_pipe(kit, aft_link_a, aft_link_b, 0.062, "bone")
	kit.block("gun", Vector3(0.16, 0.16, 0.16), foot * ShipKit.at(-0.48, 2.74, 0.02))

	# --- Central cross-plenum housing & ONE BIG GLOWING COOLANT WINDOW between the two tanks ---
	var plen := foot * ShipKit.at(0.0, 1.38, 0.06)
	kit.block("gun", Vector3(0.42, 0.64, 0.54), plen)
	# Bolted octagonal viewport frame facing straight toward the doorway!
	var win := foot * ShipKit.at(0.0, 1.38, 0.33)
	kit.prism("iron", WornKit.octagon(Vector2(0.48, 0.48), 0.13), 0.055, win * ShipKit.at(0, 0, 0.028), WornKit.octagon(Vector2(0.36, 0.36), 0.10))
	for bi in 8:
		var ang := bi * TAU / 8.0 + PI / 8.0
		kit.bolt(win * ShipKit.at(cos(ang) * 0.215, sin(ang) * 0.215, 0.055), 0.012, 0.010)
	# Heavy iron cross guard bars over the glowing coolant glass (so it looks rugged and pressurized).
	kit.block("iron", Vector3(0.38, 0.016, 0.014), win * ShipKit.at(0, 0, 0.052), 0.42, 0.45)
	kit.block("iron", Vector3(0.016, 0.38, 0.014), win * ShipKit.at(0, 0, 0.052), 0.42, 0.45)
	# Name plate #1: COOLANT directly above the glowing plenum window.
	kit.name_plate("COOLANT", foot * ShipKit.at(0.0, 1.84, 0.34), 0.62, "navy")

	# Lower insulated crossover pipe between the two tanks + BIG HAND WHEEL #1 (locked behind guard bar)!
	var p_a := (foot * ShipKit.at(-0.34, 0.72, 0.16)).origin
	var p_b := (foot * ShipKit.at(0.34, 0.72, 0.16)).origin
	_lagged_pipe(kit, p_a, p_b, 0.068, "bone")
	_hand_wheel(kit, foot * ShipKit.at(0.0, 0.72, 0.33), 0.15, "oxide")
	# Frost crust on lower valve body.
	_frost_collar(kit, foot * ShipKit.at(0.0, 0.72, 0.22), 0.072)
	# Keep strictly inside block front_z = 0.40: wheel is at z = 0.33 + 0.03 = 0.36 <= 0.40!
	assert(front_z >= 0.38)


func _dress_coolant_pump(kit: WornKit, block: GrayBlock) -> void:
	# Block at (6.87, 0.51, 12.32), size (0.98, 1.02, 0.56), facing -Z into room.
	var on := Transform3D(Basis(Vector3.UP, PI), block.position)  # +Z = -Z (into room), +X = -X (port).
	var foot := on * ShipKit.at(0, -block.size.y * 0.5, 0)
	# Stepped heavy cast-iron vibration base plinth.
	kit.block("gun", Vector3(0.92, 0.14, 0.50), foot * ShipKit.at(0, 0.07, 0))
	kit.hazard(Vector2(0.86, 0.045), foot * ShipKit.at(0, 0.05, 0.252))
	# Ribbed horizontal electric drive motor on the port half (local x = +0.22 -> world x = 6.65).
	var mot := foot * ShipKit.at(0.22, 0.40, -0.02, Vector3(0, PI / 2.0, 0))
	kit.turned("petrol", [Vector2(0.18, -0.22), Vector2(0.20, -0.18), Vector2(0.20, 0.18), Vector2(0.17, 0.22), Vector2(0, 0.22)], mot, 0.48, 0.2, 18)
	for fin in 7:
		var fx := -0.15 + fin * 0.05
		kit.turned("gun", [Vector2(0.20, fx - 0.008), Vector2(0.224, fx - 0.006), Vector2(0.224, fx + 0.006), Vector2(0.20, fx + 0.008)], mot, 0.5, 0.3, 18)
	# Cast-iron centrifugal pump volute on the starboard half (local x = -0.18 -> world x = 7.05).
	var vol := foot * ShipKit.at(-0.18, 0.50, -0.06)
	kit.turned("umber", [Vector2(0.24, -0.12), Vector2(0.24, 0.10), Vector2(0.12, 0.14), Vector2(0, 0.14)], vol, 0.45, 0.35, 20)
	# Discharge pipe riser up from volute into aft-wall riser box, plus suction pipe with BIG HAND WHEEL #2!
	var dp0 := (foot * ShipKit.at(-0.18, 0.64, -0.06)).origin
	var dp1 := (foot * ShipKit.at(-0.18, 0.92, -0.06)).origin
	var dp2 := (foot * ShipKit.at(-0.18, 0.92, -0.22)).origin
	_lagged_pipe(kit, dp0, dp1, 0.055, "bone")
	_lagged_pipe(kit, dp1, dp2, 0.044, "bone")
	var sp0 := (foot * ShipKit.at(0.28, 0.565, -0.04)).origin
	var sp1 := (foot * ShipKit.at(0.28, 0.92, -0.04)).origin
	var sp2 := (foot * ShipKit.at(0.28, 0.92, -0.22)).origin
	_lagged_pipe(kit, sp0, sp1, 0.052, "petrol")
	_lagged_pipe(kit, sp1, sp2, 0.044, "petrol")
	_hand_wheel(kit, foot * ShipKit.at(0.28, 0.82, 0.14), 0.135, "oxide")
	# Protective steel safety guard hoop around the rotating flywheel (flywheel sits at local (-0.18, 0.50, 0.16)).
	var guard := foot * ShipKit.at(-0.18, 0.50, 0.22)
	var arc := PackedVector3Array()
	for k in 15:
		var ang := lerpf(-PI * 0.25, PI * 1.25, float(k) / 14.0)
		arc.append(Vector3(cos(ang) * 0.275, sin(ang) * 0.275, 0.0))
	kit.tube("iron", 0.011, arc, guard, false, 0.42, 0.45, 6)
	kit.tube("iron", 0.008, [Vector3(-0.26, 0.0, 0.015), Vector3(0.26, 0.0, 0.015)], guard, false, 0.42, 0.45, 5)
	_frost_collar(kit, foot * ShipKit.at(-0.18, 0.82, -0.06, Vector3(-PI / 2.0, 0, 0)), 0.064)


func _dress_heat_exchanger(kit: WornKit, block: GrayBlock) -> void:
	# Block at (7.78, 1.60, 12.36), size (0.72, 1.36, 0.48), facing -Z into room.
	var on := Transform3D(Basis(Vector3.UP, PI), block.position)
	var w := block.size.x  # 0.72
	var h := block.size.y  # 1.36
	var d := block.size.z  # 0.48
	# Heavy wall mounting brackets top & bottom.
	for sy: float in [-0.56, 0.56]:
		kit.block("gun", Vector3(w - 0.06, 0.14, d - 0.06), on * ShipKit.at(0, sy, -0.02))
		kit.bolts(on * ShipKit.at(0, sy, d * 0.5 - 0.05), Vector2(w - 0.08, 0.12), 0.025, 0.010)
	# Central pressure core drum behind the cooling ribs.
	kit.block("umber", Vector3(w - 0.14, h - 0.28, d - 0.16), on * ShipKit.at(0, 0, -0.04))
	# 17 closely spaced metallic cooling ribs/fins giving an unmistakable radiator silhouette!
	for r in 17:
		var ry := lerpf(-0.46, 0.46, float(r) / 16.0)
		kit.block("alloy" if r % 2 == 0 else "ash", Vector3(w - 0.04, 0.018, d - 0.05), on * ShipKit.at(0, ry, 0.0), 0.38, 0.5)
	# Four vertical brass tie-rods clamping all the heat-exchanger ribs together.
	for sx: float in [-w * 0.5 + 0.06, w * 0.5 - 0.06]:
		kit.tube("brass", 0.010, [Vector3(sx, -0.58, d * 0.5 - 0.055), Vector3(sx, 0.58, d * 0.5 - 0.055)], on, false, 0.35, 0.55, 6)
	# Frost buildup clinging thickly along the cold bottom header and rib edge!
	kit.block("cream", Vector3(w - 0.12, 0.045, 0.09), on * ShipKit.at(0, -0.50, d * 0.5 - 0.08), 0.92, 0.0)
	for ic in 5:
		var ix := -0.22 + ic * 0.11
		var il := 0.045 + (ic % 3) * 0.022
		kit.turned("letters", [Vector2(0.012, 0), Vector2(0.004, il), Vector2(0, il)],
			on * ShipKit.at(ix, -0.58, d * 0.5 - 0.08, Vector3(PI / 2.0, 0, 0)), 0.85, 0.0, 6)


# --- Live animated elements (coolant shader windows, rotating flywheel, condensation drip) ---

func _build_coolant_windows(tanks: GrayBlock) -> void:
	_coolant_mat = ShaderMaterial.new()
	_coolant_mat.shader = COOLANT_SHADER
	_coolant_mat.set_shader_parameter("dark_color", WornKit.color("petrol"))
	_coolant_mat.set_shader_parameter("light_color", WornKit.color("cool"))
	_coolant_mat.set_shader_parameter("phase", 0.0)
	_coolant_mat.set_shader_parameter("level", 1.0)

	var on := Transform3D(Basis(Vector3.UP, -PI / 2.0), tanks.position)
	var foot := on * ShipKit.at(0, -tanks.size.y * 0.5, 0)

	# Main octagonal glowing coolant plenum window between the two tanks.
	var main_q := QuadMesh.new()
	main_q.size = Vector2(0.38, 0.38)
	var win := MeshInstance3D.new()
	win.name = "CoolantWindow"
	win.mesh = main_q
	win.material_override = _coolant_mat
	win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	win.transform = foot * ShipKit.at(0.0, 1.38, 0.355)
	add_child(win)

	# Twin vertical glowing sight-glass strips on the front of both tanks.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var sq := QuadMesh.new()
		sq.size = Vector2(0.056, 0.78)
		var sg := MeshInstance3D.new()
		sg.name = "SightGlass%d" % i
		sg.mesh = sq
		sg.material_override = _coolant_mat
		sg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sg.transform = foot * ShipKit.at(side * 0.48, 1.32, 0.368)
		add_child(sg)


func _build_flywheel(pump: GrayBlock) -> void:
	var fkit := WornKit.new(571)
	fkit.wear = 0.7
	fkit.rust = 0.4
	# Heavy spoked cast-iron flywheel (radius 0.25 m) centered at origin in XY plane.
	var rim := PackedVector3Array()
	for k in 29:
		var ang := k * TAU / 28.0
		rim.append(Vector3(cos(ang) * 0.225, sin(ang) * 0.225, 0.0))
	fkit.tube("iron", 0.028, rim, Transform3D.IDENTITY, false, 0.42, 0.5, 10)
	# Painted oxide balance stripe on one spoke/rim segment so rotation reads instantly!
	fkit.block("oxide", Vector3(0.055, 0.055, 0.060), ShipKit.at(0.225, 0.0, 0.0), 0.55)
	for s in 6:
		var ang := s * TAU / 6.0
		fkit.block("gun", Vector3(0.028, 0.20, 0.024), ShipKit.at(cos(ang) * 0.115, sin(ang) * 0.115, 0.0, Vector3(0, 0, ang - PI / 2.0)), 0.48, 0.35)
	fkit.turned("brass", [Vector2(0.055, -0.03), Vector2(0.055, 0.032), Vector2(0.034, 0.042), Vector2(0, 0.042)], Transform3D.IDENTITY, 0.35, 0.55, 14)

	_flywheel = fkit.build("PumpFlywheel")
	_flywheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var on := Transform3D(Basis(Vector3.UP, PI), pump.position)
	var foot := on * ShipKit.at(0, -pump.size.y * 0.5, 0)
	# Local (-0.18, 0.50, 0.15) -> world (7.05, 0.50, 12.17), strictly inside CoolantPump!
	_flywheel.transform = foot * ShipKit.at(-0.18, 0.50, 0.15)
	add_child(_flywheel)


func _build_drip() -> void:
	var dkit := WornKit.new(575)
	dkit.lamp("cool", Vector3(0.014, 0.022, 0.014), Transform3D.IDENTITY, 0.45)
	_drip = dkit.build("WaterDrip")
	_drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Drops straight off the frosted fore manifold return pipe (z = 10.78, only 0.08 m off fore wall).
	_drip.position = Vector3(7.55, 0.90, 10.78)
	add_child(_drip)


# --- Shared coolant prop helpers --------------------------------------------------------------

## Thick insulated/lagged pipe with periodic alloy strap bands along its length.
func _lagged_pipe(kit: WornKit, from: Vector3, to: Vector3, radius: float, tint: String) -> void:
	kit.duct([from, to], radius, tint)
	var dist := from.distance_to(to)
	var bands := maxi(1, floori(dist / 0.38))
	var dir := from.direction_to(to)
	var basis := Basis(Quaternion(Vector3.BACK, dir))
	for i in range(1, bands + 1):
		var at := from.lerp(to, float(i) / (bands + 1))
		kit.turned("alloy", [
			Vector2(radius + 0.002, -0.012), Vector2(radius + 0.009, -0.010),
			Vector2(radius + 0.009, 0.010), Vector2(radius + 0.002, 0.012),
		], Transform3D(basis, at), 0.36, 0.5, 14)


## Big spoked valve hand wheel with a locking chain/guard bar across it (clearly scenery, not E).
func _hand_wheel(kit: WornKit, at: Transform3D, radius: float, tint: String) -> void:
	# Brass valve stem back into the pipe.
	kit.turned("brass", [Vector2(0.026, -0.10), Vector2(0.026, 0.018), Vector2(0, 0.018)], at, 0.35, 0.55, 12)
	var ring := PackedVector3Array()
	for k in 25:
		var ang := k * TAU / 24.0
		ring.append(Vector3(cos(ang) * radius, sin(ang) * radius, 0.0))
	kit.tube(tint, 0.017, ring, at, false, 0.52, 0.1, 8)
	for s in 5:
		var ang := s * TAU / 5.0
		kit.tube("iron", 0.009, [Vector3.ZERO, Vector3(cos(ang) * radius, sin(ang) * radius, 0.0)], at, false, 0.42, 0.45, 6)
	# Locking iron pin/strap across the wheel rim so it reads as locked/non-interactive.
	kit.block("gun", Vector3(radius * 1.4, 0.022, 0.016), at * ShipKit.at(0, 0, 0.018, Vector3(0, 0, 0.35)))


## Matte pale frost rime ring around a cold pipe or tank shoulder.
func _frost_collar(kit: WornKit, at: Transform3D, radius: float) -> void:
	kit.turned("cream", [
		Vector2(radius, -0.042), Vector2(radius + 0.014, -0.018),
		Vector2(radius + 0.018, 0.008), Vector2(radius + 0.010, 0.036), Vector2(radius, 0.048),
	], at, 0.94, 0.0, 14)


func _slope_strip(wall: ShipKit.Wall, cut: float) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	var x := wall.frame.basis.x
	var up := wall.frame.basis.y
	var into := wall.frame.basis.z
	out.frame = Transform3D(Basis(x, (up + into).normalized(), (into - up).normalized()), wall.at(0, wall.height - cut).origin)
	out.length = wall.length
	out.height = cut * sqrt(2.0)
	return out
