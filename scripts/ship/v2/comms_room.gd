extends WornRoom
## The ship's radio room (comms), off the suit room: narrow amber-lit booth with
## receiver racks, tuning dials, analog meters, a big round green-trace oscilloscope,
## a patch panel that's a map of the ship, a headset on a hook, a hand microphone, a heavy
## antenna coaxial feed piercing the ceiling, and a slim operator's ledge to lean on.
## Everything mounts on the walls so two players can turn round.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")
const SCOPE_SHADER := preload("res://scripts/ship/v2/comms_scope.gdshader")

const MIX := {"umber": 3, "putty": 3, "ash": 2, "gun": 2}
const LAMP_LONG := 0.88
const UPPER_SLOPE := 0.25
## What's on the patch panel, from the top: the rooms where they are on the ship, with the bow on
## top, and then what isn't a room. `top` is each part's height over the panel's middle.
const PATCH_DECKS: Array[Dictionary] = [
	{"title": "CREW DECK", "top": 0.596, "rows": [["BRIDGE"], ["MESS"], ["CABINS P", "LANDING", "CABINS S"], ["LOOKOUT"]]},
	{"title": "MAIN DECK", "top": 0.148, "rows": [["SUITS"], ["WORKSHOP"], ["GUN P", "HOLD", "GUN S"], ["ENGINE"]]},
	{"top": -0.300, "rows": [["RADIO", "CH. A", "ALL", "MUSIC"]]},
]
const PATCH_WIDE := 0.572
const PATCH_COLUMN := 0.188
const PATCH_ROW := 0.108
const PATCH_CORDS: Array[String] = ["wire_red", "wire_blue", "sand"]

var _scope_mat: ShaderMaterial
var _phase := 0.0
var _run_level := 1.0


func _process(delta: float) -> void:
	if _scope_mat == null:
		return
	var alarm := not LifeSupport.failed_systems(get_tree()).is_empty()
	_run_level = move_toward(_run_level, 0.0 if alarm else 1.0, delta / V2Lighting.FADE_S)
	_phase += delta * _run_level
	_scope_mat.set_shader_parameter("phase", _phase)
	_scope_mat.set_shader_parameter("level", _run_level)


func _dress() -> void:
	var top := V2Layout.top_y(room)
	var corners := _inner_corners()
	var kit := WornKit.new(241)
	kit.handles = false
	kit.wear = 0.65
	kit.rust = 0.35

	var ledge: GrayBlock = get_node("OperatorLedge")
	var rack: GrayBlock = get_node("RadioRack")
	var stool: GrayBlock = get_node("OperatorStool")
	ledge.drawn = false
	rack.drawn = false
	stool.drawn = false

	# Walls: fore (patch panel + flat rail clearance), angled starboard (receiver rack, scope,
	# antenna feed), aft (RepairSpot service hatch + headset on hook), port (doorway + CommsDoor rail).
	var star_span: ShipKit.Wall
	for wall in wall_count():
		var a := corners[wall]
		var b := corners[(wall + 1) % corners.size()]
		var span := _wall_between(wall, a, b, 0.0, top)
		var into := wall_faces(wall)
		if into.y > 0.9:
			_dress_fore_wall(kit, wall, a, b, span, top)
		elif into.x < -0.5 and absf(into.y) > 0.1:
			star_span = span
			_dress_starboard_wall(kit, wall, a, b, span, top)
		elif into.y < -0.9:
			_dress_aft_wall(kit, wall, a, b, span, top)
		else:
			_dress_port_wall(kit, wall, a, b, span, top)

	_dress_operator_ledge(kit, ledge)
	_dress_radio_rack(kit, rack)
	_dress_stool(kit, stool)
	if star_span:
		_dress_antenna_feed(kit, star_span, top)
	_dress_doorways(kit, top)
	_dress_floor_and_ceiling(kit, corners, top)

	var mesh := kit.build("Dressing")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	_build_scope_trace(rack)
	_alarm_lenses()


# --- Walls ------------------------------------------------------------------------------------

func _dress_fore_wall(kit: WornKit, wall: int, a: Vector2, b: Vector2, span: ShipKit.Wall, top: float) -> void:
	_wall_back(kit, _wall_between(wall, a, b, 0.0, top, -0.05, span.length + 0.05))
	# Keep port end (x = 3.65..4.02, along = 0.0..0.37) flat for CommsDoor grab rail.
	var rail_end := 0.37
	flat_plates(kit, _wall_between(wall, a, b, 0.0, top, 0.0, rail_end), ["putty", "ash"], 0.65, false)
	# Rest of fore wall: calm steel behind the patch panel, plus mitered trapezoid meeting the starboard slope.
	V2Panels.calm(kit, _wall_between(wall, a, b, 0.0, top - UPPER_SLOPE, rail_end, span.length), "steel", "umber")
	var slope_top_x := b.x - UPPER_SLOPE / 0.91037
	piece(kit, "ash", [
		Vector3(a.x + rail_end, top - UPPER_SLOPE, a.y),
		Vector3(b.x, top - UPPER_SLOPE, b.y),
		Vector3(slope_top_x, top, b.y),
		Vector3(a.x + rail_end, top, a.y),
	], Vector3.BACK, 0.028)
	kit.tube("gun", 0.022, [Vector3(b.x, top - UPPER_SLOPE, b.y + 0.02), Vector3(slope_top_x, top, b.y + 0.02)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	# Patch panel (along = 0.39..1.01, y = 0.84..2.08, <= 0.105 m off wall), clear of the flat port end.
	_patch_panel(kit, span.at(0.70, 1.46, 0.038))
	kit.name_plate("PATCH PANEL", span.at(0.70, 2.22, 0.042), 0.62, "navy")


func _dress_starboard_wall(kit: WornKit, wall: int, a: Vector2, b: Vector2, span: ShipKit.Wall, top: float) -> void:
	_wall_back(kit, _wall_between(wall, a, b, 0.0, top, -0.05, span.length + 0.05))
	var wall_top := top - UPPER_SLOPE
	# Lower wall beneath operator's ledge: dark rolled steel kick + horizontal coax conduit trunk.
	V2Panels.sheet(kit, span, Rect2(0.0, 0.0, span.length, 0.28), "alloy", 0.032)
	V2Panels.sheets(kit, span, Rect2(0.0, 0.28, span.length, 0.62), "umber")
	V2Panels.sheets(kit, span, Rect2(0.0, 0.90, span.length, wall_top - 0.90), "putty")
	# Baseboard cable chase and sloped knee braces under the operator's ledge (<= 0.11 m off wall).
	kit.block("gun", Vector3(span.length - 0.16, 0.08, 0.07), span.at(span.length * 0.5, 0.22, 0.068))
	for i in 3:
		var y_c := 0.42 + i * 0.055
		kit.duct([span.at(0.14, y_c, 0.065).origin, span.at(span.length - 0.14, y_c, 0.065).origin], 0.018, ["oxide", "rubber", "brass"][i])
	# Overhead mitered ceiling slope meeting fore and aft walls cleanly with zero overhang.
	var out := (span.frame.basis.z + Vector3.DOWN).normalized()
	var dx_top := UPPER_SLOPE / 0.91037
	var p0 := Vector3(a.x, wall_top, a.y)
	var p1 := Vector3(b.x, wall_top, b.y)
	var p2 := Vector3(b.x - dx_top, top, b.y)
	var p3 := Vector3(a.x - dx_top, top, a.y)
	piece(kit, "soot", [p0 - out * 0.012, p1 - out * 0.012, p2 - out * 0.012, p3 - out * 0.012], out, 0.008, 0.0)
	piece(kit, "umber", [p0, p1, p2, p3], out, 0.030)
	kit.tube("gun", 0.024, [p0 + span.frame.basis.z * 0.02, p1 + span.frame.basis.z * 0.02], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	# Two shallow gun-gray vertical framing ribs flanking the rack (8 cm deep).
	for rx: float in [0.18, span.length - 0.14]:
		kit.block("gun", Vector3(0.09, wall_top, 0.065), span.at(rx, wall_top * 0.5, 0.033))


func _dress_aft_wall(kit: WornKit, wall: int, a: Vector2, b: Vector2, span: ShipKit.Wall, top: float) -> void:
	_wall_back(kit, _wall_between(wall, a, b, 0.0, top, -0.05, span.length + 0.05))
	var wall_top := top - UPPER_SLOPE
	# Span goes from aft-starboard (x=5.567) to aft-port (x=3.65), length 1.917 m.
	# Keep port end (along > 1.55 => x < 4.02) flat beside doorway corner.
	var port_flat := span.length - 0.36
	V2Panels.calm(kit, _wall_between(wall, a, b, 0.0, wall_top, 0.0, port_flat), "steel", "putty")
	var slope_top_x := a.x - UPPER_SLOPE / 0.91037
	piece(kit, "ash", [
		Vector3(a.x, wall_top, a.y),
		Vector3(a.x - port_flat, wall_top, a.y),
		Vector3(a.x - port_flat, top, a.y),
		Vector3(slope_top_x, top, a.y),
	], Vector3.FORWARD, 0.028)
	kit.tube("gun", 0.022, [Vector3(a.x, wall_top, a.y - 0.02), Vector3(slope_top_x, top, a.y - 0.02)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	flat_plates(kit, _wall_between(wall, a, b, 0.0, top, port_flat, span.length), ["putty", "ash"], 0.65, false)

	# RepairSpot at world (4.55, 1.20, -16.25) -> along = 5.567 - 4.55 = 1.017 m.
	var repair_along := a.x - 4.55
	_repair_hatch(kit, span.at(repair_along, 1.20, 0.036))

	# Headset on a hook right beside the operator's ledge.
	_headset_on_hook(kit, span.at(0.46, 1.32, 0.038))

	# Secondary shallow receiver & antenna rotor control bank above the transceiver hatch (<= 0.108 m off wall).
	_aft_rotor_and_receiver(kit, span, repair_along, top)

	# Clipped message slips / radio traffic board on the port side of the hatch (clear of port rail corner).
	var board := span.at(repair_along + 0.44, 1.36, 0.036)
	kit.plate("alloy", Vector2(0.26, 0.46), board, 0.014)
	kit.plate("pad", Vector2(0.22, 0.42), board * ShipKit.at(0, 0, 0.014), 0.006)
	var slips: Array[Array] = [
		[0.0, 0.13, 0.17, 0.10, "04:12 yard\nch 04 clear", 0.04],
		[-0.01, 0.0, 0.18, 0.10, "06:40 beacon\n12 weak", -0.05],
		[0.01, -0.13, 0.16, 0.09, "drift +0.3\nretune", 0.03],
	]
	for sl: Array in slips:
		var sp := board * ShipKit.at(sl[0], sl[1], 0.022, Vector3(0, 0, sl[5]))
		kit.sticker(Vector2(sl[2], sl[3]), sp, "paper", sl[4])
		kit.turned("warning", [Vector2(0.008, 0), Vector2(0.006, 0.007), Vector2(0, 0.007)], sp * ShipKit.at(0, sl[3] * 0.36, 0.002), 0.5, 0.0, 8)
	# Overhead bundled cable loom draping cleanly across the aft wall into the starboard receiver rack!
	kit.loom(span.at(0.10, 2.52, 0.068).origin, span.at(port_flat - 0.06, 2.48, 0.068).origin, 6, 0.024, 0.11)
	for lx: float in [0.10, port_flat - 0.06]:
		kit.block("gun", Vector3(0.10, 0.12, 0.065), span.at(lx, 2.50, 0.040))


func _dress_port_wall(kit: WornKit, wall: int, a: Vector2, b: Vector2, span: ShipKit.Wall, top: float) -> void:
	var door := _door_on(wall)
	var frame_aft := maxf(0.0, door.x - DOOR_SIDE)
	var frame_fore := minf(span.length, door.y + DOOR_SIDE)
	if frame_aft > 0.01:
		_wall_back(kit, _wall_between(wall, a, b, 0.0, top, -0.05, frame_aft))
		flat_plates(kit, _wall_between(wall, a, b, 0.0, top, 0.0, frame_aft), ["putty", "ash"], 0.6, false)
	if span.length - frame_fore > 0.01:
		_wall_back(kit, _wall_between(wall, a, b, 0.0, top, frame_fore, span.length + 0.05))
		flat_plates(kit, _wall_between(wall, a, b, 0.0, top, frame_fore, span.length), ["putty", "ash"], 0.6, false)
	# Corner posts sealing every vertical seam cleanly.
	for sx: float in [0.02, span.length - 0.02]:
		kit.block("gun", Vector3(0.044, top, 0.044), span.at(sx, top * 0.5, 0.022))


# --- Operator's ledge, receiver rack, oscilloscope, handset -----------------------------------

func _dress_operator_ledge(kit: WornKit, block: GrayBlock) -> void:
	# Block at y = 0.90, size (1.56, 0.18, 0.28) -> y = 0.81..0.99.
	# Worktop sits at local y = 0.0 (world y = 0.90) so hand mic & logbook sit cleanly on top
	# in front of RadioRack and strictly inside y <= 0.99!
	var on := block.transform
	var sz := block.size  # (1.56, 0.18, 0.28)
	# Main steel worktop ledge + front dark rubber elbow bumper to lean on.
	kit.block("alloy", Vector3(sz.x - 0.02, 0.044, sz.z - 0.05), on * ShipKit.at(0, -0.002, -0.022), 0.36, 0.45)
	SoftParts.rounded_box(kit, "rubber", Vector3(sz.x - 0.02, 0.048, 0.050), 0.018, on * ShipKit.at(0, -0.002, sz.z * 0.5 - 0.027), 0.85, 0.0, 2)
	# Under-apron and 3 heavy iron support brackets tucked strictly inside the block.
	kit.block("gun", Vector3(sz.x - 0.06, 0.062, sz.z - 0.09), on * ShipKit.at(0, -0.054, -0.035))
	for i in 3:
		var bx := (i - 1) * (sz.x * 0.38)
		kit.block("iron", Vector3(0.045, 0.064, sz.z - 0.06), on * ShipKit.at(bx, -0.056, -0.02), 0.42, 0.45)
	# Small logbook & pencil resting flat on the front-right of the ledge (in front of RadioRack!).
	kit.plate("paper", Vector2(0.20, 0.11), on * ShipKit.at(0.46, 0.027, 0.060, Vector3(-PI / 2.0, 0.10, 0)), 0.008, 0.85)
	kit.plate("navy", Vector2(0.21, 0.12), on * ShipKit.at(0.46, 0.023, 0.060, Vector3(-PI / 2.0, 0.10, 0)), 0.004, 0.7)
	kit.tube("brass", 0.004, [Vector3(0.32, 0.027, 0.07), Vector3(0.40, 0.027, 0.04)], on, false, 0.45, 0.35, 6)
	# Hand microphone on a low desktop cradle on the front-left of the ledge + coiled cord!
	_hand_microphone(kit, on * ShipKit.at(-0.56, 0.020, 0.062))


func _hand_microphone(kit: WornKit, at: Transform3D) -> void:
	# Low steel cradle + chunky retro CB handset resting angled on the ledge (strictly within local y <= +0.074).
	kit.block("gun", Vector3(0.10, 0.014, 0.095), at * ShipKit.at(0, 0.007, 0))
	for sx: float in [-0.04, 0.04]:
		kit.block("iron", Vector3(0.012, 0.032, 0.032), at * ShipKit.at(sx, 0.022, 0.006), 0.42, 0.45)
	var mic := at * ShipKit.at(0, 0.040, 0.006, Vector3(-0.72, 0.18, 0))
	SoftParts.rounded_box(kit, "rubber", Vector3(0.076, 0.102, 0.044), 0.015, mic, 0.78, 0.0, 2)
	kit.plate("alloy", Vector2(0.054, 0.050), mic * ShipKit.at(0, 0.016, 0.022), 0.005, 0.38, 0.45)
	for row in 4:
		kit.plate("soot", Vector2(0.042, 0.004), mic * ShipKit.at(0, 0.030 - row * 0.009, 0.0275), 0.002, 0.85)
	kit.block("iron", Vector3(0.012, 0.046, 0.018), mic * ShipKit.at(-0.040, -0.004, 0.0), 0.42, 0.45)
	# Helical coiled cord from bottom of handset into brass jack on the ledge apron.
	var coil := PackedVector3Array()
	for i in 21:
		var t := float(i) / 20.0
		var ang := t * TAU * 5.0
		coil.append(Vector3(-0.012 + cos(ang) * 0.013 - t * 0.095, 0.012 - t * 0.074, 0.016 + sin(ang) * 0.012 - t * 0.045))
	kit.tube("rubber", 0.006, coil, at, true, 0.75, 0.0, 5)
	kit.turned("brass", [Vector2(0.014, 0), Vector2(0.014, 0.015), Vector2(0, 0.015)], at * ShipKit.at(-0.108, -0.062, -0.026), 0.35, 0.55, 10)


func _dress_radio_rack(kit: WornKit, block: GrayBlock) -> void:
	var on := block.transform
	var sz := block.size  # (1.62, 1.24, 0.22)
	var body_d := sz.z - 0.070  # 0.150 m housing, leaving 0.070 m in front for scope hood, bezels & guards.
	var back_z := -sz.z * 0.5
	var face_z := back_z + body_d  # +0.040 in block local Z.

	# Outer steel 19-inch equipment cabinet frame in gun gray.
	kit.block("gun", Vector3(sz.x - 0.01, sz.y - 0.01, body_d), on * ShipKit.at(0, 0, back_z + body_d * 0.5))
	# Three vertical rack bays: left (tuning receiver), center (big round scope + speaker), right (meters + guarded switches).
	var cols: Array[Vector2] = [Vector2(-0.52, 0.48), Vector2(0.0, 0.50), Vector2(0.52, 0.48)]  # (center_x, width)
	for c in cols:
		var fx := c.x
		var fw := c.y
		# Vertical chrome/alloy rack mounting rails with screws.
		for sx: float in [-fw * 0.5 - 0.014, fw * 0.5 + 0.014]:
			if sx * fx < 0.0:
				continue  # The middle bay's own are there.
			kit.plate("alloy", Vector2(0.022, sz.y - 0.08), on * ShipKit.at(fx + sx, 0, face_z), 0.010, 0.42, 0.45)

	# --- Left bay: dual stacked HF/VHF receiver units with dark-bezel analog frequency scales & guarded tuning knobs ---
	for u in 2:
		var uy := -0.29 + u * 0.58
		var unit := on * ShipKit.at(-0.52, uy, face_z)
		kit.plate("petrol" if u == 0 else "umber", Vector2(0.46, 0.52), unit, 0.014)
		kit.bolts(unit * ShipKit.at(0, 0, 0.014), Vector2(0.46, 0.52), 0.028, 0.008)
		# Dark recessed vintage frequency scale behind glass (low warm amber glow so ticks & red needle read clearly!).
		var win := unit * ShipKit.at(0, 0.13, 0.014)
		kit.plate("gun", Vector2(0.40, 0.16), win, 0.012)
		kit.plate("soot", Vector2(0.36, 0.12), win * ShipKit.at(0, 0, 0.012), 0.004, 0.88)
		# Narrow warm-amber backlit graduation strip (low power = rich golden amber, NEVER white!).
		kit.lamp("amber", Vector3(0.33, 0.022, 0.003), win * ShipKit.at(0, 0.022, 0.018), 0.09)
		kit.lamp("screen", Vector3(0.33, 0.016, 0.003), win * ShipKit.at(0, -0.022, 0.018), 0.08)
		# Crisp dark vertical frequency graduation ticks + red tuning pointer needle across both bands!
		for ti in 13:
			var tx := -0.15 + ti * 0.025
			var th := 0.095 if ti % 3 == 0 else 0.055
			kit.block("gun", Vector3(0.004, th, 0.005), win * ShipKit.at(tx, 0.0, 0.022))
		kit.block("warning", Vector3(0.010, 0.108, 0.008), win * ShipKit.at(-0.05 + u * 0.11, 0.0, 0.026))
		kit.sticker(Vector2(0.16, 0.036), unit * ShipKit.at(-0.10, 0.225, 0.015), "paper", "VHF BAND" if u == 1 else "HF BAND")
		# Large main tuning knob + 2 smaller gain/squelch knobs (recessed behind roll-bar guards so not pressable).
		for k in 3:
			var kx := -0.13 + k * 0.13
			var kr := 0.036 if k == 1 else 0.022
			kit.turned("rubber", [Vector2(kr, 0), Vector2(kr, 0.026), Vector2(kr * 0.84, 0.030), Vector2(0, 0.030)],
				unit * ShipKit.at(kx, -0.09, 0.014), 0.72, 0.0, 14)
			kit.turned("alloy", [Vector2(kr * 0.55, 0.030), Vector2(kr * 0.55, 0.034), Vector2(0, 0.034)],
				unit * ShipKit.at(kx, -0.09, 0.014), 0.36, 0.5, 12)
		# Protective iron guard bar across the knobs.
		kit.tube("iron", 0.007, [Vector3(-0.20, -0.09, 0.014), Vector3(-0.20, -0.09, 0.050), Vector3(0.20, -0.09, 0.050), Vector3(0.20, -0.09, 0.014)], unit, false, 0.42, 0.45, 6)
		kit.vent("gun", Vector2(0.36, 0.07), unit * ShipKit.at(0, -0.20, 0.014))

	# --- Center bay: BIG ROUND OSCILLOSCOPE + speaker grille below + carrier meter above ---
	var mid_unit := on * ShipKit.at(0.0, 0.0, face_z)
	kit.plate("ash", Vector2(0.48, sz.y - 0.10), mid_unit, 0.014)
	# Big round hooded CRT scope bezel at local y = -0.08 (world y = 1.52, eye height!).
	var scope_at := mid_unit * ShipKit.at(0, -0.08, 0.014)
	kit.turned("gun", [
		Vector2(0.195, 0.0), Vector2(0.195, 0.038), Vector2(0.175, 0.052),
		Vector2(0.158, 0.052), Vector2(0.158, 0.010), Vector2(0.0, 0.010)
	], scope_at, 0.48, 0.25, 28)
	# Thin alloy bezel ring + 6 rim bolts around the scope hood.
	kit.turned("alloy", [Vector2(0.184, 0.036), Vector2(0.184, 0.044), Vector2(0.168, 0.044)], scope_at, 0.36, 0.5, 28)
	for b_i in 6:
		var ang := b_i * TAU / 6.0 + PI / 6.0
		kit.bolt(scope_at * ShipKit.at(cos(ang) * 0.184, sin(ang) * 0.184, 0.038), 0.008, 0.007)
	# Top carrier monitor meter & dual guarded indicator strip above the scope.
	kit.dial(0.072, mid_unit * ShipKit.at(-0.11, 0.34, 0.016), 0.68)
	kit.dial(0.072, mid_unit * ShipKit.at(0.11, 0.34, 0.016), 0.42)
	kit.sticker(Vector2(0.12, 0.032), mid_unit * ShipKit.at(-0.11, 0.23, 0.016), "paper", "SIG")
	kit.sticker(Vector2(0.12, 0.032), mid_unit * ShipKit.at(0.11, 0.23, 0.016), "paper", "SWR")
	# Perforated monitor speaker grille under the scope.
	kit.vent("gun", Vector2(0.40, 0.19), mid_unit * ShipKit.at(0, -0.43, 0.014))

	# --- Right bay: analog meter cluster + guarded toggle shutter + antenna coupler ---
	var r_unit := on * ShipKit.at(0.52, 0.0, face_z)
	kit.plate("olive", Vector2(0.46, 0.54), r_unit * ShipKit.at(0, 0.29, 0), 0.014)
	kit.plate("umber", Vector2(0.46, 0.54), r_unit * ShipKit.at(0, -0.29, 0), 0.014)
	# Upper right: 4 VU / signal meters in a 2x2 grid with labels.
	var labels: Array[String] = ["RF", "TX", "GAIN", "BUS"]
	var levels: Array[float] = [0.74, 0.22, 0.58, 0.85]
	for m in 4:
		var mx := -0.105 + (m % 2) * 0.21
		var my := 0.40 - (m / 2) * 0.22
		kit.dial(0.064, r_unit * ShipKit.at(mx, my, 0.016), levels[m])
		kit.sticker(Vector2(0.10, 0.030), r_unit * ShipKit.at(mx, my - 0.088, 0.016), "paper", labels[m])
	# Lower right: locked toggle bank behind an alloy slatted guard shutter (cannot look interactive!).
	var bank := r_unit * ShipKit.at(0, -0.24, 0.014)
	kit.plate("soot", Vector2(0.36, 0.24), bank, 0.008, 0.85)
	for row in 2:
		for col in 5:
			var tx := -0.13 + col * 0.065
			var ty := 0.055 - row * 0.11
			kit.plate("alloy", Vector2(0.022, 0.036), bank * ShipKit.at(tx, ty, 0.010), 0.006)
			kit.block("bare", Vector3(0.008, 0.008, 0.018), bank * ShipKit.at(tx, ty, 0.020, Vector3(0.45 if (col + row) % 2 == 0 else -0.45, 0, 0)), 0.4, 0.5)
	# Bolted steel cage frame & horizontal safety bars over the toggle bank.
	kit._frame("gun", Vector2(0.40, 0.28), Vector2(0.34, 0.22), bank, 0.038)
	for gy: float in [-0.055, 0.0, 0.055]:
		kit.tube("iron", 0.005, [Vector3(-0.18, gy, 0.034), Vector3(0.18, gy, 0.034)], bank, false, 0.42, 0.45, 5)
	# Heavy brass antenna coupler dial below the cage.
	kit.turned("brass", [Vector2(0.044, 0), Vector2(0.044, 0.022), Vector2(0.034, 0.028), Vector2(0, 0.028)],
		r_unit * ShipKit.at(0, -0.46, 0.014), 0.35, 0.55, 16)


func _build_scope_trace(rack: GrayBlock) -> void:
	_scope_mat = ShaderMaterial.new()
	_scope_mat.shader = SCOPE_SHADER
	_scope_mat.set_shader_parameter("trace_color", WornKit.color("working"))
	_scope_mat.set_shader_parameter("back_color", WornKit.color("soot"))
	_scope_mat.set_shader_parameter("phase", 0.0)
	_scope_mat.set_shader_parameter("level", 1.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.312, 0.312)
	var screen := MeshInstance3D.new()
	screen.name = "ScopeTrace"
	screen.mesh = quad
	screen.material_override = _scope_mat
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Inside the round hood at local z = face_z + 0.030 (face_z = 0.040 -> z = 0.070, 6 mm in front of hood back).
	screen.transform = rack.transform * ShipKit.at(0.0, -0.08, 0.070)
	add_child(screen)


# --- Antenna feed through ceiling, patch panel, headset, RepairSpot hatch --------------------

func _dress_antenna_feed(kit: WornKit, star_span: ShipKit.Wall, top: float) -> void:
	# Rises cleanly from RadioRack (y = 2.22), hugs up the face of the ceiling slope with a
	# mid-slope clamp, and plunges straight through the bolted octagonal ceiling gland collar!
	var along := star_span.length * 0.56
	var p_base := star_span.at(along, 2.20, 0.064).origin
	var p_knee := star_span.at(along, top - UPPER_SLOPE + 0.02, 0.064).origin
	var p_top_s := star_span.at(along, top - 0.040, UPPER_SLOPE + 0.015).origin
	var p_roof := star_span.at(along, top, UPPER_SLOPE + 0.015).origin
	kit.duct([p_base, p_knee, p_top_s, p_roof], 0.034, "oxide")
	# Parallel braided feeder + brass ground line flanking the main trunk into bolted slope flange collars.
	for side: float in [-1.0, 1.0]:
		var s_base := star_span.at(along + side * 0.11, 2.20, 0.068).origin
		var s_top := star_span.at(along + side * 0.11, top - UPPER_SLOPE + 0.04, 0.068).origin
		kit.duct([s_base, s_top], 0.018, "brass" if side > 0.0 else "rubber")
		kit.block("gun", Vector3(0.065, 0.055, 0.065), star_span.at(along + side * 0.11, top - UPPER_SLOPE + 0.01, 0.068))
		for ry: float in [2.40, 2.60]:
			kit.turned("cream", [Vector2(0.030, -0.014), Vector2(0.036, 0.0), Vector2(0.030, 0.014)],
				star_span.at(along + side * 0.11, ry, 0.068) * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0)), 0.45, 0.0, 12)
	# Heavy octagonal bolted steel ceiling gland collar where the antenna trunk pierces the roof.
	var gland_at := ShipKit.at(p_roof.x, top - 0.028, p_roof.z, Vector3(PI / 2.0, 0, 0))
	kit.prism("gun", WornKit.octagon(Vector2(0.30, 0.30), 0.085), 0.056, gland_at)
	kit.turned("brass", [Vector2(0.054, 0.0), Vector2(0.054, 0.050), Vector2(0.042, 0.075), Vector2(0.042, 0.088)],
		ShipKit.at(p_roof.x, top - 0.088, p_roof.z, Vector3(-PI / 2.0, 0, 0)), 0.35, 0.55, 16)
	kit.name_plate("ANTENNA FEED", star_span.at(along - 0.44, 2.48, 0.044), 0.62, "oxide")


## The patch panel: a map of the ship to join rooms by (docs/systems/information.md). Not in use
## yet, so it's only looks: every lamp is dark, every socket has its cover on and the three cords
## are parked on their reels.
func _patch_panel(kit: WornKit, at: Transform3D) -> void:
	# 0.62 x 1.24 m (total depth <= 0.065 m from its back => <= 0.105 m off wall).
	var sz := Vector2(0.62, 1.24)
	kit.plate("gun", sz, at, 0.018)
	kit.bolts(at * ShipKit.at(0, 0, 0.018), sz, 0.014, 0.007)
	# People have to read it, so it's kept cleaner than the walls.
	var worn_by := kit.wear
	var rusty_by := kit.rust
	kit.wear = 0.06
	kit.rust = 0.02
	var face := at * ShipKit.at(0, 0, 0.018)
	for deck: Dictionary in PATCH_DECKS:
		var top: float = deck.top
		kit.plate("soot", Vector2(PATCH_WIDE, PATCH_ROW * deck.rows.size() + 0.008), face * ShipKit.at(0, top - PATCH_ROW * deck.rows.size() * 0.5, 0), 0.006, 0.85)
		var on := face * ShipKit.at(0, 0, 0.006)
		if deck.has("title"):
			kit.stencil(deck.title, on * ShipKit.at(-PATCH_COLUMN, top - PATCH_ROW * 0.5, 0), 0.024)
		for row in deck.rows.size():
			var names: Array = deck.rows[row]
			var apart := PATCH_COLUMN if names.size() < 4 else PATCH_WIDE / 4.0
			for i in names.size():
				_patch_place(kit, on * ShipKit.at((i - (names.size() - 1) * 0.5) * apart, top - PATCH_ROW * (row + 0.5), 0), names[i], apart - 0.014)
	# The cords' reels in the panel's foot.
	kit.plate("soot", Vector2(PATCH_WIDE, 0.144), face * ShipKit.at(0, -0.523, 0), 0.006, 0.85)
	for i in 3:
		_patch_cord(kit, face * ShipKit.at((i - 1) * PATCH_COLUMN, -0.523, 0.006), i + 1, PATCH_CORDS[i])
	kit.wear = worn_by
	kit.rust = rusty_by


## One place on the patch panel: its name, a dark lamp over it and a covered socket under it.
func _patch_place(kit: WornKit, at: Transform3D, title: String, wide: float) -> void:
	kit.plate("navy", Vector2(wide, 0.040), at * ShipKit.at(0, 0.004, 0), 0.004, 0.6)
	# Light letters on dark: the lamp right over the panel shines on the top names and pales dark ones.
	kit.stencil(title, at * ShipKit.at(0, 0.004, 0.004), 0.029)
	kit.turned("gun", [Vector2(0.009, 0), Vector2(0.009, 0.004), Vector2(0.006, 0.008), Vector2(0, 0.009)], at * ShipKit.at(0, 0.036, 0), 0.3, 0.0, 10)
	kit.turned("alloy", [Vector2(0.015, 0), Vector2(0.015, 0.007), Vector2(0.012, 0.010), Vector2(0, 0.010)], at * ShipKit.at(0, -0.034, 0), 0.42, 0.45, 14)


## A cord parked in the patch panel's foot: its two plugs side by side, pulled straight down onto
## the reel under them. Both plugs have as many pale rings as the cord's number.
func _patch_cord(kit: WornKit, at: Transform3D, number: int, tint: String) -> void:
	var side := Vector3(0, PI / 2.0, 0)
	# The reel, half sunk in the panel, with the cord wound on it.
	kit.turned(tint, [Vector2(0.017, -0.040), Vector2(0.017, 0.040)], at * ShipKit.at(0, -0.042, 0.016, side), 0.65, 0.0, 14)
	for end: float in [-1.0, 1.0]:
		kit.turned("iron", [Vector2(0, -0.003), Vector2(0.025, -0.003), Vector2(0.025, 0.003), Vector2(0, 0.003)], at * ShipKit.at(end * 0.043, -0.042, 0.016, side), 0.42, 0.45, 16)
		var x := end * 0.024
		kit.tube(tint, 0.0055, [Vector3(x, -0.034, 0.030), Vector3(x, 0.004, 0.022)], at, false, 0.65, 0.0, 6)
		# The plug stands in a clip, its tip up.
		var plug := at * ShipKit.at(x, 0.002, 0.022, Vector3(-PI / 2.0, 0, 0))
		kit.block("gun", Vector3(0.026, 0.008, 0.016), at * ShipKit.at(x, 0.047, 0.008))
		kit.turned(tint, [Vector2(0, 0), Vector2(0.011, 0), Vector2(0.011, 0.040), Vector2(0.006, 0.043)], plug, 0.6, 0.0, 12)
		kit.turned("brass", [Vector2(0.005, 0.043), Vector2(0.005, 0.060), Vector2(0, 0.064)], plug, 0.36, 0.55, 8)
		for ring in number:
			var y := 0.009 + ring * 0.011
			kit.turned("cream", [Vector2(0.0128, y - 0.003), Vector2(0.0128, y + 0.003)], plug, 0.6, 0.0, 12)
	kit.stencil(str(number), at * ShipKit.at(-0.066, 0.026, 0), 0.026)


func _headset_on_hook(kit: WornKit, at: Transform3D) -> void:
	# Wall mount plate & iron peg (<= 0.095 m off wall).
	kit.plate("gun", Vector2(0.11, 0.14), at, 0.012)
	kit.tube("iron", 0.009, [Vector3(0, 0.03, 0.010), Vector3(0, 0.03, 0.068), Vector3(0, 0.052, 0.072)], at, false, 0.42, 0.45, 6)
	# Curved padded headband draping down from the hook.
	var arch := PackedVector3Array()
	for i in 11:
		var ang := lerpf(PI * 0.12, PI * 0.88, float(i) / 10.0)
		arch.append(Vector3(cos(ang) * 0.095, -0.055 + sin(ang) * 0.095, 0.044))
	kit.tube("pad_dark", 0.013, arch, at, true, 0.85, 0.0, 6)
	# Two chunky 1970s oxide earcups with dark rubber cushions.
	for side: float in [-1.0, 1.0]:
		var cup := at * ShipKit.at(side * 0.088, -0.078, 0.044, Vector3(0, side * 0.25, 0))
		kit.turned("oxide", [Vector2(0.046, -0.020), Vector2(0.052, -0.005), Vector2(0.048, 0.016), Vector2(0.0, 0.022)], cup, 0.48, 0.0, 14)
		kit.turned("rubber", [Vector2(0.048, -0.024), Vector2(0.050, -0.014), Vector2(0.034, -0.014), Vector2(0.034, -0.024)], cup, 0.85, 0.0, 14)
	# Slim boom microphone curving from the left earcup.
	kit.tube("iron", 0.004, [Vector3(-0.085, -0.10, 0.050), Vector3(-0.055, -0.155, 0.058), Vector3(-0.015, -0.165, 0.056)], at, true, 0.42, 0.45, 5)
	kit._ball("rubber", 0.012, (at * ShipKit.at(-0.015, -0.165, 0.056)).origin)
	# Cord looping down to a wall jack box below.
	kit.block("gun", Vector3(0.07, 0.07, 0.028), at * ShipKit.at(-0.08, -0.44, 0.014))
	kit.tube("rubber", 0.0055, [Vector3(-0.085, -0.12, 0.044), Vector3(-0.095, -0.32, 0.058), Vector3(-0.08, -0.42, 0.032)], at, true, 0.78, 0.0, 5)


func _repair_hatch(kit: WornKit, at: Transform3D) -> void:
	# 0.62 x 0.62 m recessed transceiver service hatch centered on RepairSpot (y = 1.20).
	var sz := Vector2(0.62, 0.62)
	kit.plate("gun", sz + Vector2.ONE * 0.06, at, 0.024)
	kit.plate("oxide", sz, at * ShipKit.at(0, 0, 0.024), 0.018)
	kit.plate("umber", sz - Vector2.ONE * 0.09, at * ShipKit.at(0, 0, 0.042), 0.010)
	kit.bolts(at * ShipKit.at(0, 0, 0.042), sz - Vector2.ONE * 0.04, 0.03, 0.011)
	# Two recessed latch bars + hinge knuckles on the left edge (non-interactive look).
	for hy: float in [-0.18, 0.18]:
		kit.block("iron", Vector3(0.026, 0.075, 0.022), at * ShipKit.at(-sz.x * 0.5 + 0.01, hy, 0.042), 0.42, 0.45)
	kit.block("gun", Vector3(0.036, 0.14, 0.016), at * ShipKit.at(sz.x * 0.5 - 0.07, 0, 0.052))
	kit.hazard(Vector2(sz.x - 0.04, 0.042), at * ShipKit.at(0, -sz.y * 0.5 - 0.055, 0.004))
	kit.sticker(Vector2(0.24, 0.055), at * ShipKit.at(0, 0.20, 0.053), "paper", "transceiver")


## Secondary shallow receiver unit + antenna rotor azimuth control on the aft wall (<= 0.105 m off wall).
func _aft_rotor_and_receiver(kit: WornKit, span: ShipKit.Wall, repair_along: float, top: float) -> void:
	# Left (starboard-side) unit: Antenna Rotor azimuth compass box (above headset, along = 0.46, y = 1.98).
	var rotor := span.at(0.46, 1.98, 0.036)
	kit.plate("gun", Vector2(0.42, 0.46), rotor, 0.028)
	kit.plate("ash", Vector2(0.36, 0.40), rotor * ShipKit.at(0, 0, 0.028), 0.012)
	kit.dial(0.115, rotor * ShipKit.at(0, 0.04, 0.042), 0.62)
	kit.sticker(Vector2(0.22, 0.042), rotor * ShipKit.at(0, -0.14, 0.042), "paper", "ROTOR AZM")
	# Vertical conduit from rotor box up into a bolted ceiling collar.
	kit.duct([span.at(0.46, 2.21, 0.058).origin, span.at(0.46, top - 0.02, 0.058).origin], 0.018, "brass")
	kit.block("gun", Vector3(0.075, 0.055, 0.075), span.at(0.46, top - 0.03, 0.058))

	# Right (center-port) unit: Auxiliary receiver chassis above the RepairSpot hatch (along = repair_along, y = 1.98).
	var aux := span.at(repair_along, 1.98, 0.036)
	kit.plate("gun", Vector2(0.64, 0.46), aux, 0.028)
	kit.plate("olive", Vector2(0.58, 0.40), aux * ShipKit.at(0, 0, 0.028), 0.012)
	kit.bolts(aux * ShipKit.at(0, 0, 0.040), Vector2(0.58, 0.40), 0.025, 0.008)
	# Twin circular analog tuning/S-meter dials + guarded knobs + speaker vent.
	kit.dial(0.072, aux * ShipKit.at(-0.16, 0.07, 0.042), 0.46)
	kit.dial(0.072, aux * ShipKit.at(0.02, 0.07, 0.042), 0.78)
	kit.vent("gun", Vector2(0.16, 0.24), aux * ShipKit.at(0.18, 0.0, 0.040))
	kit.sticker(Vector2(0.18, 0.038), aux * ShipKit.at(-0.07, -0.05, 0.042), "paper", "AUX RX")
	for k in 3:
		kit.turned("rubber", [Vector2(0.018, 0), Vector2(0.018, 0.022), Vector2(0, 0.022)],
			aux * ShipKit.at(-0.18 + k * 0.11, -0.13, 0.040), 0.75, 0.0, 12)
	kit.tube("iron", 0.006, [Vector3(-0.24, -0.13, 0.040), Vector3(-0.24, -0.13, 0.068), Vector3(0.08, -0.13, 0.068), Vector3(0.08, -0.13, 0.040)], aux, false, 0.42, 0.45, 5)
	kit.duct([span.at(repair_along, 2.21, 0.058).origin, span.at(repair_along, top - 0.02, 0.058).origin], 0.020, "oxide")
	kit.block("gun", Vector3(0.080, 0.055, 0.080), span.at(repair_along, top - 0.03, 0.058))


## Compact tucked operator's stool under the wide aft end of the ledge (leaves middle clear for two players).
func _dress_stool(kit: WornKit, stool: GrayBlock) -> void:
	var foot := stool.position - Vector3.UP * stool.size.y * 0.5
	var up := ShipKit.at(foot.x, foot.y, foot.z, Vector3(-PI / 2.0, 0, 0))
	for leg in 4:
		var ang := leg * TAU / 4.0 + PI / 4.0
		var tip := Vector3(cos(ang) * 0.155, 0.02, sin(ang) * 0.155)
		kit.tube("gun", 0.013, [Vector3(0, 0.06, 0), tip], ShipKit.at(foot.x, foot.y, foot.z), false, 0.48, 0.3, 6)
		kit.turned("rubber", [Vector2(0.016, 0), Vector2(0.016, 0.022), Vector2(0, 0.022)],
			ShipKit.at(foot.x + tip.x, foot.y, foot.z + tip.z, Vector3(-PI / 2.0, 0, 0)), 0.85, 0.0, 10)
	kit.turned("alloy", [Vector2(0.026, 0.04), Vector2(0.026, 0.41), Vector2(0.075, 0.42), Vector2(0, 0.42)], up, 0.36, 0.5, 14)
	var ring := PackedVector3Array()
	for k in 21:
		var a := k * TAU / 20.0
		ring.append(Vector3(cos(a) * 0.135, 0.18, sin(a) * 0.135))
	kit.tube("alloy", 0.008, ring, ShipKit.at(foot.x, foot.y, foot.z), false, 0.36, 0.5, 6)
	kit.turned("vinyl", [Vector2(0.165, 0.42), Vector2(0.170, 0.470), Vector2(0.150, 0.495), Vector2(0.09, 0.500), Vector2(0, 0.500)], up, 0.65, 0.0, 20, true)


# --- Floor, ceiling, and geometry helpers -----------------------------------------------------

func _dress_floor_and_ceiling(kit: WornKit, corners: PackedVector2Array, top: float) -> void:
	var b := _room_box(corners)
	# Floor backing + gridded deck plates + angled starboard wedge.
	kit.prism("soot", _floor_poly(corners), 0.02, ShipKit.at(0, -0.045, 0, Vector3(-PI / 2.0, 0, 0)), PackedVector2Array(), 0.8)
	kit.deck(Rect2(b.port_x, b.fore_z, b.rect_x1 - b.port_x, b.aft_z - b.fore_z), 0.0, 0.8)
	var wedge := PackedVector2Array([Vector2(b.rect_x1, b.fore_z), b.aft_star, Vector2(b.rect_x1, b.aft_z)])
	kit.prism("deck_dark", _floor_poly(wedge), 0.03, ShipKit.at(0, -0.015, 0, Vector3(-PI / 2.0, 0, 0)), PackedVector2Array(), 0.5)
	# Rubber anti-fatigue floor mat in front of the angled operator's ledge.
	kit.plate("rubber", Vector2(1.15, 0.44), ShipKit.at(4.65, 0.008, -17.12, Vector3(-PI / 2.0, -1.14417, 0)), 0.006, 0.88)

	# Ceiling backing + calm sheets + gun-gray cross rib + warm amber cage tube lamp.
	kit.prism("soot", _ceiling_poly(corners), 0.02, ShipKit.at(0, top + 0.05, 0, Vector3(PI / 2.0, 0, 0)), PackedVector2Array(), 0.8)
	kit.plates(ceiling_wall(Rect2(b.port_x, b.fore_z, b.rect_x1 - b.port_x, b.aft_z - b.fore_z), top), 0.0, {"gun": 2, "umber": 2, "ash": 1})
	kit.prism("gun", _ceiling_poly(wedge), 0.024, ShipKit.at(0, top + 0.012, 0, Vector3(PI / 2.0, 0, 0)), PackedVector2Array(), 0.55)
	# Shallow ceiling cross beam dividing the booth cleanly.
	kit.block("gun", Vector3(1.25, 0.075, 0.12), ShipKit.at(4.32, top - 0.038, -17.15))
	var lamp: Light3D = get_node("Light")
	kit.tube_lamp(ShipKit.at(lamp.position.x, top + 0.02, lamp.position.z, Vector3(PI / 2.0, PI / 2.0, 0)), LAMP_LONG, "amber", true)


func _wall_back(kit: WornKit, on: ShipKit.Wall) -> void:
	kit.plate("soot", Vector2(on.length, on.height), on.at(on.length / 2.0, on.height / 2.0, -0.015), 0.004, 0.8)


func _room_box(corners: PackedVector2Array) -> Dictionary:
	var port_x := INF
	var fore_z := INF
	var aft_z := -INF
	for p in corners:
		port_x = minf(port_x, p.x)
		fore_z = minf(fore_z, p.y)
		aft_z = maxf(aft_z, p.y)
	var rect_x1 := INF
	var aft_star := Vector2.ZERO
	for p in corners:
		if absf(p.y - fore_z) < 0.01 and p.x > port_x + 0.1:
			rect_x1 = p.x
		if absf(p.y - aft_z) < 0.01 and p.x > port_x + 0.1:
			aft_star = p
	return {"port_x": port_x, "rect_x1": rect_x1, "fore_z": fore_z, "aft_z": aft_z, "aft_star": aft_star}


func _door_on(wall: int) -> Vector2:
	var a := _corner(wall, 0.0, false)
	var along := a.direction_to(_corner(wall + 1, 0.0, false))
	for door in V2Layout.doorways(room):
		var on := to_wall(wall, door.at, 0.0)
		if absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall):
			var mid: float = (door.at - a).dot(along)
			return Vector2(mid - door.width / 2.0, mid + door.width / 2.0)
	return Vector2.ZERO


func _inner_corners() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in wall_count():
		out.append(_corner(i, 0.0, false))
	return out


func _wall_between(wall: int, a: Vector2, b: Vector2, low: float, high: float, from := 0.0, to := -1.0) -> ShipKit.Wall:
	var total := a.distance_to(b)
	var end := total if to < 0.0 else to
	var start := minf(from, end)
	var along := a.direction_to(b)
	var p := a + along * start
	var into := Vector3(wall_faces(wall).x, 0.0, wall_faces(wall).y)
	var out := ShipKit.Wall.new()
	out.frame = Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), Vector3(p.x, low, p.y))
	out.length = end - start
	out.height = high - low
	return out


static func _floor_poly(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(points.size() - 1, -1, -1):
		out.append(Vector2(points[i].x, -points[i].y))
	return out


static func _ceiling_poly(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(Vector2(point.x, point.y))
	return out
