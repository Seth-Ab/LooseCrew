extends WornRoom
## The ship's computer room (computer), off the starboard passage: cool pale light,
## the only tidy room aboard. Tall mainframe cabinets with slowly turning tape reels
## behind glass, a wall of small lamps blinking in calm patterns, one open maintenance
## bay with pulled-out circuit boards under a warm work lamp (RepairSpot), an operator
## console with tube screen, guarded keys and a round stool, cooling slots along the
## floor, and spare tape spools and punched-card trays on a high shelf.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")
const LAMPS_SHADER := preload("res://scripts/ship/v2/computer_lamps.gdshader")

const PAINT := {"main": "bone", "lower": "ash", "kick": "alloy", "header": "putty", "accent": "navy"}
const SLOPE_CUT := 0.36
## How far the tape cabinets' handles and drawers stand out of their fronts, inside the block.
const HANDLES := 0.1

var _lamps_mat: ShaderMaterial
var _reels: Array[MeshInstance3D] = []
var _reel_speeds: Array[float] = [0.62, -0.58, -0.46, 0.52]
var _phase := 0.0
var _run_level := 1.0


func _ready() -> void:
	_setup_solids()
	super()


func _setup_solids() -> void:
	var b := inner()
	var top := V2Layout.top_y(room)
	# Solid upper bevel along the starboard outer wall above TapeCabinets (x = 8.59..8.95, y = 2.64..3.00).
	_add_slope_solid("SlopeStarboard", "starboard", b.end.x, b.position.y, b.end.y, top, SLOPE_CUT)
	# Solid upper bevels along fore and aft walls (trimmed clear of starboard slope & port wall).
	_add_slope_solid("SlopeFore", "fore", b.position.y, b.position.x + 0.06, b.end.x - SLOPE_CUT, top, SLOPE_CUT)
	_add_slope_solid("SlopeAft", "aft", b.end.y, b.position.x + 0.06, b.end.x - SLOPE_CUT, top, SLOPE_CUT)


func _add_slope_solid(title: String, side: String, at_coord: float, from: float, to: float, top_y: float, cut: float) -> void:
	var length := to - from
	if length < 0.05:
		return
	var mid := (from + to) * 0.5
	var diag := cut * sqrt(2.0) + 0.05
	var extra := 0.070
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
	if _lamps_mat:
		_lamps_mat.set_shader_parameter("phase", _phase)
		_lamps_mat.set_shader_parameter("level", _run_level)
	# Gentle start-stop mainframe tape seek motion around each reel's own local hub axis, still in alarm.
	for i in _reels.size():
		var pulse := 0.55 + 0.45 * sin(_phase * 0.55 + i * 1.4)
		_reels[i].rotate_object_local(Vector3.BACK, _reel_speeds[i] * pulse * delta * _run_level)


func _dress() -> void:
	var b := inner()
	var low := V2Layout.floor_y(room)
	var top := V2Layout.top_y(room)
	var wall_top := top - SLOPE_CUT
	var port_x := b.position.x
	var star_x := b.end.x
	var fore_z := b.position.y
	var aft_z := b.end.y

	var kit := WornKit.new(521)
	kit.handles = false
	kit.tidy()
	kit.wear = 0.28
	kit.rust = 0.08
	kit.dust = 0.15
	kit.grime = 0.30

	var cabs: GrayBlock = get_node("TapeCabinets")
	var desk: GrayBlock = get_node("ConsoleDesk")
	var screen: GrayBlock = get_node("ConsoleScreen")
	var stool: GrayBlock = get_node("ConsoleStool")
	var shelf: GrayBlock = get_node("SpoolShelf")
	for blk: GrayBlock in [cabs, desk, screen, stool, shelf]:
		blk.drawn = false

	# --- Shell walls, upper slopes & clean structural portal framing ---
	_dress_port_wall(kit, port_x, fore_z, aft_z, low, top)
	_dress_starboard_wall(kit, star_x, fore_z, aft_z, low, wall_top, top)
	_dress_fore_wall(kit, fore_z, port_x, star_x, low, wall_top, top)
	_dress_aft_wall(kit, aft_z, port_x, star_x, low, wall_top, top)
	_dress_ceiling_and_floor(kit, b, low, top)
	_dress_doorways(kit, top - low)

	# --- Mainframe furniture ---
	_dress_tape_cabinets(kit, cabs)
	_dress_console(kit, desk, screen, stool)
	_dress_spool_shelf(kit, shelf)

	var mesh := kit.build("Dressing")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

	_build_lamp_matrix(fore_z)
	_build_tape_reels(cabs)
	_alarm_lenses()


# --- Walls, ceiling, and cooling-slot floor ---------------------------------------------------

func _dress_port_wall(kit: WornKit, port_x: float, fore_z: float, aft_z: float, low: float, top: float) -> void:
	var door := V2Layout.doorways(room)[0]
	var door_a: float = door.at.y - door.width / 2.0 - DOOR_SIDE
	var door_b: float = door.at.y + door.width / 2.0 + DOOR_SIDE
	for beside: Vector2 in [Vector2(fore_z + 0.048, door_a), Vector2(door_b, aft_z - 0.048)]:
		if beside.y - beside.x > 0.02:
			flat_plates(kit, flat_wall("port", port_x, beside.x, beside.y, low, low + 1.25), ["ash"], 0.9)
			flat_plates(kit, flat_wall("port", port_x, beside.x, beside.y, low + 1.25, top), ["bone"], 0.9)
	# Corner posts sealing vertical seams cleanly.
	for cz: float in [fore_z + 0.024, aft_z - 0.024]:
		kit.block("gun", Vector3(0.048, top - low, 0.048), ShipKit.at(port_x + 0.024, (low + top) * 0.5, cz))
		var strip := flat_wall("port", port_x, cz - 0.024, cz + 0.024, low, top)
		backing(kit, strip)


func _dress_starboard_wall(kit: WornKit, star_x: float, fore_z: float, aft_z: float, low: float, wall_top: float, top: float) -> void:
	var full := flat_wall("starboard", star_x, fore_z, aft_z, low, wall_top)
	V2Panels.calm(kit, full, "bone", "ash")
	# Upper cooling plenum slope along starboard wall with twin slatted exhaust grilles.
	var sw := _slope_strip(flat_wall("starboard", star_x, fore_z, aft_z, low, top), SLOPE_CUT)
	V2Panels.slope(kit, sw, "vent", "putty")
	kit.tube("gun", 0.026, [Vector3(star_x - 0.02, wall_top, fore_z), Vector3(star_x - 0.02, wall_top, aft_z)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	# Overhead tidy bus-duct trays connecting top of TapeCabinets into the upper ceiling plenum (<= 0.11 m off wall).
	for cz: float in [0.64, 1.40, 2.16]:
		kit.block("alloy", Vector3(0.105, 0.34, 0.22), ShipKit.at(star_x - 0.055, 2.52, cz))
		kit.bolts(ShipKit.at(star_x - 0.108, 2.52, cz, Vector3(0, -PI / 2.0, 0)), Vector2(0.20, 0.30), 0.025, 0.008)


func _dress_fore_wall(kit: WornKit, fore_z: float, port_x: float, star_x: float, low: float, wall_top: float, top: float) -> void:
	var rail_x := port_x + 0.42  # Keep port end flat for ComputerDoor grab rail at (5.90, 0.65).
	backing(kit, flat_wall("fore", fore_z, port_x, star_x, low, top))
	flat_plates(kit, flat_wall("fore", fore_z, port_x + 0.048, rail_x, low, wall_top), ["ash", "bone"], 0.75, false)
	V2Panels.calm(kit, flat_wall("fore", fore_z, rail_x, star_x - 0.048, low, wall_top), "bone", "ash")
	# Upper slope along fore wall (trimmed clear of starboard slope corner).
	var sw := _slope_strip(flat_wall("fore", fore_z, port_x + 0.048, star_x - SLOPE_CUT, low, top), SLOPE_CUT)
	V2Panels.slope(kit, sw, "plain", "ash")
	# Triangular/flat cap filling the fore-starboard corner above wall_top.
	var cap := flat_wall("fore", fore_z, star_x - SLOPE_CUT, star_x, wall_top, top)
	kit.plate("gun", Vector2(cap.length, cap.height), cap.at(cap.length * 0.5, cap.height * 0.5), 0.024)
	kit.tube("gun", 0.026, [Vector3(port_x + 0.04, wall_top, fore_z + 0.02), Vector3(star_x - SLOPE_CUT + 0.005, wall_top, fore_z + 0.02)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)

	kit.plate("soot", Vector2(0.78, wall_top - low - 0.05), ShipKit.at(star_x - 0.4, (low + wall_top) / 2.0, fore_z + 0.036), 0.006)  # Behind the cabinets.

	# --- Wall of small lamps in rows behind dark glass (x = 6.38..8.18, y = 1.00..1.98, <= 0.105 m off wall) ---
	var panel_x := 7.28
	var panel_y := 1.49
	var frame_sz := Vector2(1.76, 0.94)
	var face := ShipKit.at(panel_x, panel_y, fore_z + 0.036)
	kit.plate("navy", frame_sz + Vector2(0.08, 0.08), face, 0.026)
	kit.bolts(face * ShipKit.at(0, 0, 0.026), frame_sz + Vector2(0.08, 0.08), 0.025, 0.009)
	kit._frame("alloy", frame_sz, frame_sz - Vector2(0.10, 0.10), face * ShipKit.at(0, 0, 0.026), 0.030)
	# Subtle horizontal anodized divider bars across the smoked glass face (clearly behind glass, not buttons!).
	for bar_y: float in [-0.21, 0.0, 0.21]:
		kit.block("gun", Vector3(frame_sz.x - 0.10, 0.012, 0.012), face * ShipKit.at(0, bar_y, 0.056))
	# Recessed cooling louver vents beneath the lamp wall feeding into the floor cooling channel.
	for vx: float in [6.76, 7.28, 7.80]:
		kit.vent("gun", Vector2(0.44, 0.52), ShipKit.at(vx, 0.56, fore_z + 0.036))
	# Name plate #1: MAINFRAME directly over the register lamp wall.
	kit.name_plate("MAINFRAME", ShipKit.at(panel_x, 2.22, fore_z + 0.042), 0.92, "navy")
	# Small gauge strip beside the lamp panel on the left (TEMP / LOAD).
	kit.dial(0.062, ShipKit.at(6.14, 1.66, fore_z + 0.038), 0.34)
	kit.dial(0.062, ShipKit.at(6.14, 1.38, fore_z + 0.038), 0.52)
	kit.sticker(Vector2(0.10, 0.030), ShipKit.at(6.14, 1.56, fore_z + 0.038), "paper", "TEMP")
	kit.sticker(Vector2(0.10, 0.030), ShipKit.at(6.14, 1.28, fore_z + 0.038), "paper", "LOAD")


func _dress_aft_wall(kit: WornKit, aft_z: float, port_x: float, star_x: float, low: float, wall_top: float, top: float) -> void:
	backing(kit, flat_wall("aft", aft_z, port_x, star_x, low, top))
	V2Panels.calm(kit, flat_wall("aft", aft_z, port_x + 0.048, star_x - 0.048, low, wall_top), "bone", "ash")
	var sw := _slope_strip(flat_wall("aft", aft_z, port_x + 0.048, star_x - SLOPE_CUT, low, top), SLOPE_CUT)
	V2Panels.slope(kit, sw, "plain", "ash")
	var cap := flat_wall("aft", aft_z, star_x - SLOPE_CUT, star_x, wall_top, top)
	kit.plate("gun", Vector2(cap.length, cap.height), cap.at(cap.length * 0.5, cap.height * 0.5), 0.024)
	kit.tube("gun", 0.026, [Vector3(port_x + 0.04, wall_top, aft_z - 0.02), Vector3(star_x - SLOPE_CUT + 0.005, wall_top, aft_z - 0.02)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	# Corner posts on starboard corners.
	for cz: float in [0.224, aft_z - 0.024]:
		kit.block("gun", Vector3(0.048, wall_top - low, 0.048), ShipKit.at(star_x - 0.024, (low + wall_top) * 0.5, cz))


func _dress_ceiling_and_floor(kit: WornKit, b: Rect2, low: float, top: float) -> void:
	# Raised-tile computer room floor with dark recessed cooling slots along the cabinets and fore wall.
	kit.plate("soot", b.size, ShipKit.at(b.get_center().x, low - 0.042, b.get_center().y, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.8)
	kit.deck(b, low, 0.60)
	# Cooling slot channels along the floor (slotted brushed-alloy grates over dark recessed plenums).
	_cooling_slot_channel(kit, Rect2(7.96, 0.28, 0.30, 2.24), low, true)
	_cooling_slot_channel(kit, Rect2(6.34, 0.24, 1.56, 0.28), low, false)

	# Clean ceiling sheets inside the slopes + two structural ceiling portal ribs + dual cool tube lamps.
	var ceil_rect := Rect2(b.position.x, b.position.y + SLOPE_CUT, b.size.x - SLOPE_CUT, b.size.y - 2.0 * SLOPE_CUT)
	backing(kit, ceiling_wall(b, top))
	var nx := 3
	var nz := 2
	var dx := ceil_rect.size.x / nx
	var dz := ceil_rect.size.y / nz
	for j in nz:
		for i in nx:
			var sub := ceiling_wall(Rect2(ceil_rect.position.x + i * dx, ceil_rect.position.y + j * dz, dx, dz), top)
			V2Panels.sheet(kit, sub, Rect2(0, 0, sub.length, sub.height), "ash" if (i + j) % 2 == 0 else "bone", 0.024, false)
	# Two crisp structural ceiling ribs running fore-to-aft across the room.
	for rx: float in [6.68, 7.98]:
		kit.block("gun", Vector3(0.12, 0.072, ceil_rect.size.y), ShipKit.at(rx, top - 0.036, ceil_rect.get_center().y))
		kit.block("alloy", Vector3(0.06, 0.016, ceil_rect.size.y - 0.06), ShipKit.at(rx, top - 0.078, ceil_rect.get_center().y))
	# Dual cool pale fluorescent ceiling tube lamps centered in the middle bay.
	for lz: float in [1.02, 1.76]:
		kit.tube_lamp(ShipKit.at(7.32, top + 0.015, lz, Vector3(PI / 2.0, 0.0, 0)), 0.92, "cool", true)


func _cooling_slot_channel(kit: WornKit, area: Rect2, y: float, along_z: bool) -> void:
	# Flush-mounted slotted brushed-steel floor plenum grille (15 mm proud of the deck, over its treads, crisp dark recess).
	var mid := area.get_center()
	kit.plate("gun", area.size, ShipKit.at(mid.x, y + 0.001, mid.y, Vector3(-PI / 2.0, 0, 0)), 0.011, 0.45)
	kit.plate("soot", area.size - Vector2.ONE * 0.05, ShipKit.at(mid.x, y + 0.012, mid.y, Vector3(-PI / 2.0, 0, 0)), 0.003, 0.9)
	var span := area.size.y - 0.07 if along_z else area.size.x - 0.07
	var count := maxi(4, roundi(span / 0.052))
	for i in count:
		var t := lerpf(-0.5, 0.5, (i + 0.5) / count) * span
		var pos := Vector3(mid.x, y + 0.016, mid.y + t) if along_z else Vector3(mid.x + t, y + 0.016, mid.y)
		var bar := Vector3(area.size.x - 0.05, 0.005, 0.015) if along_z else Vector3(0.015, 0.005, area.size.y - 0.05)
		kit.block("steel", bar, ShipKit.at(pos.x, pos.y, pos.z), 0.30, 0.6)


func _slope_strip(wall: ShipKit.Wall, cut: float) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	var x := wall.frame.basis.x
	var up := wall.frame.basis.y
	var into := wall.frame.basis.z
	out.frame = Transform3D(Basis(x, (up + into).normalized(), (into - up).normalized()), wall.at(0, wall.height - cut).origin)
	out.length = wall.length
	out.height = cut * sqrt(2.0)
	return out


# --- Mainframe tape cabinets & open maintenance bay (RepairSpot) ------------------------------

func _dress_tape_cabinets(kit: WornKit, block: GrayBlock) -> void:
	# Block at (8.64, 1.18, 1.40), size (0.62, 2.36, 2.28), facing -X into the room!
	var on := Transform3D(Basis(Vector3.UP, -PI / 2.0), block.position + Vector3(HANDLES / 2.0, 0, 0))  # +Z points -X (into room), +X points -Z (fore).
	var foot := on * ShipKit.at(0, -block.size.y * 0.5, 0)
	var depth := block.size.x - HANDLES  # 0.62 m
	var height := block.size.y  # 2.36 m
	var total_w := block.size.z  # 2.28 m
	var front_z := depth * 0.5 - 0.025  # Cabinet front face sits 2.5 cm inside block front for bezels/doors.

	# Three side-by-side 0.74 m wide cabinets: local x = +0.76 (fore, z=0.64), 0.0 (mid open bay, z=1.40), -0.76 (aft, z=2.16).
	var bay_xs: Array[float] = [0.76, 0.0, -0.76]
	var bay_w := 0.72
	for bi in 3:
		var bx := bay_xs[bi]
		var is_open := bi == 1
		# Plinth base + top ventilated header cap.
		kit.block("gun", Vector3(bay_w, 0.10, depth - 0.05), foot * ShipKit.at(bx, 0.05, -0.02))
		kit.block("gun", Vector3(bay_w, 0.16, depth - 0.03), foot * ShipKit.at(bx, height - 0.08, -0.015))
		if is_open:
			_open_maintenance_bay(kit, foot * ShipKit.at(bx, 0.0, 0.0), bay_w, height, depth, front_z)
		else:
			_tape_drive_cabinet(kit, foot * ShipKit.at(bx, 0.0, 0.0), bay_w, height, depth, front_z, "TAPE 01" if bi == 2 else "TAPE 02")
	# Vertical navy separator pilasters between the three cabinets.
	for sx: float in [-total_w * 0.5 + 0.015, -0.38, 0.38, total_w * 0.5 - 0.015]:
		kit.block("navy", Vector3(0.032, height - 0.04, depth - 0.021), foot * ShipKit.at(sx, height * 0.5, -0.0105))


func _tape_drive_cabinet(kit: WornKit, foot: Transform3D, w: float, h: float, d: float, front_z: float, label: String) -> void:
	# Lower vacuum column & drive electronics door (y = 0.10..1.18).
	kit.block("bone", Vector3(w, 1.08, d - 0.04), foot * ShipKit.at(0, 0.64, -0.02))
	var lower_face := foot * ShipKit.at(0, 0.64, front_z)
	kit.plate("navy", Vector2(w - 0.08, 0.96), lower_face, 0.014)
	kit.vent("gun", Vector2(w - 0.18, 0.28), lower_face * ShipKit.at(0, -0.26, 0.014))
	# Twin tall vertical vacuum-column sight strips with tape loops inside.
	for side: float in [-0.14, 0.14]:
		kit.plate("soot", Vector2(0.11, 0.44), lower_face * ShipKit.at(side, 0.16, 0.016), 0.006, 0.85)
		kit.plate("alloy", Vector2(0.13, 0.014), lower_face * ShipKit.at(side, 0.38, 0.020), 0.006, 0.38, 0.5)
		kit.plate("alloy", Vector2(0.13, 0.014), lower_face * ShipKit.at(side, -0.06, 0.020), 0.006, 0.38, 0.5)
		kit.tube("rubber", 0.006, [Vector3(side - 0.022, 0.37, 0.022), Vector3(side, -0.01, 0.022), Vector3(side + 0.022, 0.37, 0.022)], lower_face, true, 0.8, 0.0, 5)
	# Upper recessed tape-transport compartment (y = 1.18..2.20): back housing behind the spinning reels!
	var recess_d := 0.16
	var back_d := d - 0.04 - recess_d
	kit.block("bone", Vector3(w, 1.02, back_d), foot * ShipKit.at(0, 1.69, -d * 0.5 + back_d * 0.5))
	var reel_back := foot * ShipKit.at(0, 1.69, front_z - recess_d)
	# Clean brushed-alloy tape transport backplate inside the glass compartment.
	kit.plate("alloy", Vector2(w - 0.08, 0.92), reel_back, 0.010, 0.36, 0.5)
	# Side walls of recessed tape bay.
	for sx: float in [-w * 0.5 + 0.02, w * 0.5 - 0.02]:
		kit.block("gun", Vector3(0.04, 1.02, recess_d), foot * ShipKit.at(sx, 1.69, front_z - recess_d * 0.5))
	# Tape path guides, pinch rollers & central magnetic read/write head assembly between/below the reels.
	kit.block("gun", Vector3(0.18, 0.09, 0.055), reel_back * ShipKit.at(0, -0.18, 0.032))
	kit.block("brass", Vector3(0.07, 0.05, 0.068), reel_back * ShipKit.at(0, -0.18, 0.038), 0.34, 0.55)
	for rx: float in [-0.21, -0.11, 0.11, 0.21]:
		kit.turned("steel", [Vector2(0.018, 0), Vector2(0.018, 0.045), Vector2(0, 0.045)],
			reel_back * ShipKit.at(rx, -0.14 if absf(rx) < 0.15 else -0.06, 0.010), 0.32, 0.55, 10)
	# Magnetic tape ribbon path threading from both reels over the guides and head.
	kit.tube("rubber", 0.005, [
		Vector3(-0.16, 0.08, 0.040), Vector3(-0.21, -0.06, 0.040), Vector3(-0.11, -0.14, 0.040),
		Vector3(0.0, -0.17, 0.045), Vector3(0.11, -0.14, 0.040), Vector3(0.21, -0.06, 0.040), Vector3(0.16, 0.08, 0.040),
	], reel_back, false, 0.75, 0.0, 4)
	# Status header strip behind glass at top of compartment (dim calm lamps, unreachable behind glass).
	kit.plate("soot", Vector2(w - 0.14, 0.11), reel_back * ShipKit.at(0, 0.37, 0.012), 0.006, 0.85)
	for li in 4:
		kit.lamp("working" if li < 2 else "cool", Vector3(0.032, 0.022, 0.008), reel_back * ShipKit.at(-0.15 + li * 0.10, 0.37, 0.018), 0.26)
	# Outer glazed cabinet door frame (aluminum bezel + thin glass mullions so reels clearly sit behind glass!).
	kit._frame("alloy", Vector2(w - 0.02, 1.00), Vector2(w - 0.12, 0.88), foot * ShipKit.at(0, 1.69, front_z - 0.018), 0.026)
	kit.block("gun", Vector3(0.012, 0.88, 0.012), foot * ShipKit.at(0, 1.69, front_z - 0.004))  # Subtle vertical mullion seam.
	kit.block("iron", Vector3(0.018, 0.11, 0.016), foot * ShipKit.at(w * 0.5 - 0.04, 1.69, front_z + 0.010), 0.42, 0.45)  # Locked clasp.
	kit.sticker(Vector2(0.22, 0.055), foot * ShipKit.at(0, 2.27, front_z + 0.002), "paper", label)


func _open_maintenance_bay(kit: WornKit, foot: Transform3D, w: float, h: float, d: float, front_z: float) -> void:
	# Lower closed power-supply drawer (y = 0.10..0.84).
	kit.block("gun", Vector3(w, 0.74, d - 0.04), foot * ShipKit.at(0, 0.47, -0.02))
	kit.plate("ash", Vector2(w - 0.08, 0.64), foot * ShipKit.at(0, 0.47, front_z), 0.016)
	kit.vent("gun", Vector2(w - 0.20, 0.38), foot * ShipKit.at(0, 0.44, front_z + 0.016))
	# Upper header bay above the open bay (y = 1.56..2.20).
	kit.block("bone", Vector3(w, 0.64, d - 0.04), foot * ShipKit.at(0, 1.88, -0.02))
	kit.vent("gun", Vector2(w - 0.14, 0.34), foot * ShipKit.at(0, 1.96, front_z))
	# Name plate #2: CORE BAY right above the open maintenance bay.
	kit.name_plate("CORE BAY", foot * ShipKit.at(0, 1.67, front_z + 0.012), 0.56, "navy")

	# --- THE OPEN BAY (y = 0.84..1.56, centered on RepairSpot y = 1.20!) ---
	var bay_h := 0.70
	var bay_y := 1.20
	var recess_d := 0.34
	var back_d := d - 0.04 - recess_d
	kit.block("gun", Vector3(w, bay_h, back_d), foot * ShipKit.at(0, bay_y, -d * 0.5 + back_d * 0.5))
	# Open bay floor, ceiling, side walls & dark backplane.
	var bay_mid := foot * ShipKit.at(0, bay_y, front_z - recess_d)
	kit.plate("soot", Vector2(w - 0.06, bay_h - 0.04), bay_mid, 0.010, 0.85)
	for sy: float in [-bay_h * 0.5 + 0.015, bay_h * 0.5 - 0.015]:
		kit.block("alloy", Vector3(w - 0.04, 0.028, recess_d - 0.005), foot * ShipKit.at(0, bay_y + sy, front_z - recess_d * 0.5 - 0.0025), 0.38, 0.5)
	for sx: float in [-w * 0.5 + 0.018, w * 0.5 - 0.018]:
		kit.block("gun", Vector3(0.036, bay_h, recess_d), foot * ShipKit.at(sx, bay_y, front_z - recess_d * 0.5))
	# Backplane card-edge bus bars in brass & oxide.
	for by: float in [-0.18, 0.0, 0.18]:
		kit.plate("brass", Vector2(w - 0.12, 0.032), bay_mid * ShipKit.at(0, by, 0.012), 0.008, 0.36, 0.55)
	# Six vertical circuit boards on card guides — three seated, three pulled partway out!
	var pulls: Array[float] = [0.02, 0.13, 0.04, 0.18, 0.03, 0.11]
	var board_tints: Array[String] = ["leaf_dark", "olive", "leaf_dark", "petrol", "olive", "leaf_dark"]
	for i in 6:
		var bx := -0.25 + i * 0.10
		var pull := pulls[i]
		var board_d := 0.24
		var bz := 0.016 + board_d * 0.5 + pull  # Max bz + board_d/2 = 0.016 + 0.24 + 0.18 - 0.12 = 0.316 <= recess_d (0.34)!
		var b_at := bay_mid * ShipKit.at(bx, 0.0, bz)
		# Fiberglass PCB card + brass edge handle + IC chips on its face.
		kit.block(board_tints[i], Vector3(0.010, 0.54, board_d), b_at, 0.45, 0.0)
		kit.block("alloy", Vector3(0.016, 0.56, 0.014), bay_mid * ShipKit.at(bx, 0.0, bz + board_d * 0.5), 0.36, 0.5)
		kit.block("brass", Vector3(0.022, 0.08, 0.020), bay_mid * ShipKit.at(bx, 0.0, bz + board_d * 0.5 + 0.014), 0.35, 0.55)
		for chip in 4:
			var cy := -0.18 + chip * 0.12
			kit.block("rubber", Vector3(0.018, 0.055, 0.038), b_at * ShipKit.at(0.0065, cy, -0.04 + (chip % 2) * 0.08), 0.75, 0.0)
		# Ribbon cable looping from the backplane to the pulled-out boards.
		if pull > 0.08:
			kit.tube("wire_red" if i == 3 else "sand", 0.007, [
				Vector3(bx + 0.02, -0.22, 0.03),
				Vector3(bx + 0.03, -0.27, bz * 0.55),
				Vector3(bx + 0.01, -0.16, bz + 0.05),
			], bay_mid, true, 0.65, 0.0, 4)
	# Articulated warm work lamp mounted at the top lip of the open bay (strictly inside block front!).
	var lamp_at := foot * ShipKit.at(0.16, 1.53, front_z - 0.055)
	kit.block("gun", Vector3(0.055, 0.036, 0.055), lamp_at)
	kit.tube("brass", 0.009, [Vector3(0, 0, 0), Vector3(-0.08, -0.02, 0.03), Vector3(-0.15, -0.05, 0.01)], lamp_at, true, 0.36, 0.55, 6)
	var shade := lamp_at * ShipKit.at(-0.15, -0.065, 0.01, Vector3(1.15, 0.0, 0.25))
	kit.turned("oxide", [Vector2(0.022, 0.0), Vector2(0.058, 0.052), Vector2(0.052, 0.056), Vector2(0.020, 0.01)], shade, 0.48, 0.0, 14)
	kit.lamp("amber", Vector3(0.044, 0.044, 0.016), shade * ShipKit.at(0, 0, 0.044), 0.72)
	kit.hazard(Vector2(w - 0.08, 0.036), foot * ShipKit.at(0, 0.84, front_z + 0.006))


func _build_tape_reels(cabs: GrayBlock) -> void:
	# Four rotating flanged magnetic tape reels (two in fore cabinet, two in aft cabinet).
	var on := Transform3D(Basis(Vector3.UP, -PI / 2.0), cabs.position + Vector3(HANDLES / 2.0, 0, 0))
	var foot := on * ShipKit.at(0, -cabs.size.y * 0.5, 0)
	var front_z := (cabs.size.x - HANDLES) * 0.5 - 0.025
	var reel_z := front_z - 0.105  # Safely behind the glass door frame (front_z - 0.018)!
	var spots: Array[Vector3] = [
		Vector3(0.76 - 0.16, 1.80, reel_z),
		Vector3(0.76 + 0.16, 1.80, reel_z),
		Vector3(-0.76 - 0.16, 1.80, reel_z),
		Vector3(-0.76 + 0.16, 1.80, reel_z),
	]
	var tape_rads: Array[float] = [0.112, 0.082, 0.095, 0.108]
	for i in 4:
		var rkit := WornKit.new(540 + i)
		rkit.tidy()
		rkit.wear = 0.2
		# Outer transparent-look spoked flange + dark wound magnetic tape pack + central alloy lock hub.
		rkit.turned("cream", [Vector2(0.132, -0.012), Vector2(0.132, -0.006), Vector2(0.048, -0.006), Vector2(0.048, -0.012)], Transform3D.IDENTITY, 0.42, 0.0, 20)
		rkit.turned("rubber", [Vector2(tape_rads[i], -0.006), Vector2(tape_rads[i], 0.008), Vector2(0.046, 0.008), Vector2(0.046, -0.006)], Transform3D.IDENTITY, 0.78, 0.0, 20)
		# Front rim + 3 bold spokes so rotation is clearly visible at a glance!
		rkit.turned("shell", [Vector2(0.132, 0.008), Vector2(0.132, 0.014), Vector2(0.118, 0.014), Vector2(0.118, 0.008)], Transform3D.IDENTITY, 0.42, 0.0, 20)
		for s in 3:
			var ang := s * TAU / 3.0 + i * 0.45
			rkit.block("cream" if s == 0 else "alloy", Vector3(0.022, 0.086, 0.008), ShipKit.at(cos(ang) * 0.078, sin(ang) * 0.078, 0.011, Vector3(0, 0, ang - PI / 2.0)), 0.4, 0.2)
		rkit.turned("alloy", [Vector2(0.046, 0.0), Vector2(0.046, 0.022), Vector2(0.030, 0.026), Vector2(0, 0.026)], Transform3D.IDENTITY, 0.34, 0.55, 14)
		var node := rkit.build("TapeReel%d" % i)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = foot * ShipKit.at(spots[i].x, spots[i].y, spots[i].z)
		add_child(node)
		_reels.append(node)


func _build_lamp_matrix(fore_z: float) -> void:
	_lamps_mat = ShaderMaterial.new()
	_lamps_mat.shader = LAMPS_SHADER
	_lamps_mat.set_shader_parameter("c_cool", WornKit.color("cool"))
	_lamps_mat.set_shader_parameter("c_amber", WornKit.color("amber"))
	_lamps_mat.set_shader_parameter("c_work", WornKit.color("working"))
	_lamps_mat.set_shader_parameter("c_back", WornKit.color("soot"))
	_lamps_mat.set_shader_parameter("phase", 0.0)
	_lamps_mat.set_shader_parameter("level", 1.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.66, 0.84)
	var screen := MeshInstance3D.new()
	screen.name = "LampMatrix"
	screen.mesh = quad
	screen.material_override = _lamps_mat
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.transform = ShipKit.at(7.28, 1.49, fore_z + 0.068)
	add_child(screen)


# --- Operator console, tube screen, round stool & spool/card shelf ----------------------------

func _dress_console(kit: WornKit, desk: GrayBlock, screen: GrayBlock, stool: GrayBlock) -> void:
	# Console desk facing -Z (into room): position (7.20, 0.45, 2.31), size (1.40, 0.90, 0.58).
	# Desk surface sits at y = 0.82 so keyboard, guard cover, and printout stack stay strictly inside y <= 0.90.
	var on := Transform3D(Basis(Vector3.UP, PI), desk.position)
	var foot := on * ShipKit.at(0, -desk.size.y * 0.5, 0)
	var w := desk.size.x
	var h := 0.82
	var d := desk.size.z
	# Recessed leg pedestals on left and right, leaving clean knee space in front of the stool.
	kit.block("navy", Vector3(0.32, h - 0.06, d - 0.06), foot * ShipKit.at(-w * 0.5 + 0.18, (h - 0.06) * 0.5, -0.02))
	kit.block("navy", Vector3(0.32, h - 0.06, d - 0.06), foot * ShipKit.at(w * 0.5 - 0.18, (h - 0.06) * 0.5, -0.02))
	kit.block("gun", Vector3(w - 0.68, h - 0.14, 0.10), foot * ShipKit.at(0, (h - 0.14) * 0.5, -d * 0.5 + 0.06))
	# Drawer fronts on the left pedestal.
	for dr in 3:
		var df := foot * ShipKit.at(-w * 0.5 + 0.18, 0.18 + dr * 0.22, d * 0.5 - 0.048)
		kit.plate("ash", Vector2(0.26, 0.18), df, 0.012)
		kit.block("alloy", Vector3(0.09, 0.016, 0.014), df * ShipKit.at(0, 0.02, 0.018), 0.36, 0.5)
	# Brushed steel desktop slab.
	kit.block("steel", Vector3(w, 0.048, d), foot * ShipKit.at(0, h - 0.024, 0), 0.34, 0.55)
	# Sloped keyboard deck with protective smoked/alloy guard frame so keys clearly aren't pressable!
	var kb := foot * ShipKit.at(0.14, h + 0.010, 0.09, Vector3(-PI / 2.0 + 0.16, 0, 0))
	kit.plate("gun", Vector2(0.56, 0.22), kb, 0.018)
	for row in 4:
		for col in 12:
			kit.block("cream" if row < 3 else "shell", Vector3(0.032, 0.028, 0.014),
				kb * ShipKit.at(-0.22 + col * 0.040, 0.065 - row * 0.044, 0.022), 0.45)
	# Hinged guard rail framing the keyboard top (non-interactive dust cover rim).
	kit._frame("alloy", Vector2(0.58, 0.24), Vector2(0.52, 0.18), kb * ShipKit.at(0, 0, 0.018), 0.022)
	# Fanfold computer printout stack on the right side of the desk + brass paperweight.
	var paper_at := foot * ShipKit.at(-0.42, h + 0.002, 0.04)
	kit.block("paper", Vector3(0.30, 0.055, 0.24), paper_at * ShipKit.at(0, 0.028, 0, Vector3(0, 0.08, 0)), 0.85)
	kit.turned("brass", [Vector2(0.028, 0), Vector2(0.028, 0.022), Vector2(0.020, 0.026), Vector2(0, 0.026)],
		paper_at * ShipKit.at(0.04, 0.055, -0.02, Vector3(-PI / 2.0, 0, 0)), 0.34, 0.55, 14)

	# --- Chunky 1970s CRT tube screen (inside ConsoleScreen block) ---
	var sc_on := Transform3D(Basis(Vector3.UP, PI), screen.position)
	var sc_sz := screen.size  # (0.64, 0.54, 0.44)
	# Swivel base pedestal.
	kit.block("gun", Vector3(0.36, 0.07, 0.30), sc_on * ShipKit.at(0, -sc_sz.y * 0.5 + 0.035, -0.02))
	# Chunky rounded-profile cream monitor shell + rear CRT neck housing.
	var body := sc_on * ShipKit.at(0, 0.04, 0.02, Vector3(-0.08, 0, 0))
	kit.prism("cream", WornKit.octagon(Vector2(0.56, 0.42), 0.05), 0.22, body * ShipKit.at(0, 0, -0.03))
	kit.block("shell", Vector3(0.40, 0.32, 0.10), body * ShipKit.at(0, 0, -0.165))
	kit.prism("cream", WornKit.octagon(Vector2(0.567, 0.427), 0.05), 0.042, body * ShipKit.at(0, 0, 0.10), WornKit.octagon(Vector2(0.44, 0.31), 0.035))
	# Glowing calm tube display with terminal text bars (no interactive look).
	var glass := body * ShipKit.at(0, 0, 0.082)
	kit.lamp("cool", Vector3(0.42, 0.29, 0.004), glass, 0.06)
	var line_lens: Array[float] = [0.30, 0.22, 0.34, 0.18, 0.28, 0.32, 0.14]
	for li in line_lens.size():
		var lw := line_lens[li]
		kit.lamp("working" if li == 0 else "cool", Vector3(lw, 0.014, 0.004),
			glass * ShipKit.at(-0.18 + lw * 0.5, 0.10 - li * 0.034, 0.005), 0.28 if li == 0 else 0.18)

	# --- Round operator stool (inside ConsoleStool cylinder block) ---
	var st_foot := stool.position - Vector3.UP * stool.size.y * 0.5
	var st_up := ShipKit.at(st_foot.x, st_foot.y, st_foot.z, Vector3(-PI / 2.0, 0, 0))
	# Five-leg alloy spider base with rubber feet + central steel column + chrome foot ring.
	for leg in 5:
		var ang := leg * TAU / 5.0 + 0.2
		var tip := Vector3(cos(ang) * 0.185, 0.025, sin(ang) * 0.185)
		kit.tube("alloy", 0.014, [Vector3(0, 0.07, 0), tip], ShipKit.at(st_foot.x, st_foot.y, st_foot.z), false, 0.36, 0.5, 6)
		kit.turned("rubber", [Vector2(0.018, 0), Vector2(0.018, 0.024), Vector2(0, 0.024)],
			ShipKit.at(st_foot.x + tip.x, st_foot.y, st_foot.z + tip.z, Vector3(-PI / 2.0, 0, 0)), 0.85, 0.0, 10)
	kit.turned("steel", [Vector2(0.028, 0.04), Vector2(0.028, 0.43), Vector2(0.08, 0.44), Vector2(0, 0.44)], st_up, 0.32, 0.55, 14)
	var ring := PackedVector3Array()
	for k in 25:
		var a := k * TAU / 24.0
		ring.append(Vector3(cos(a) * 0.155, 0.19, sin(a) * 0.155))
	kit.tube("steel", 0.009, ring, ShipKit.at(st_foot.x, st_foot.y, st_foot.z), false, 0.32, 0.55, 6)
	# Plump rounded padded stool seat top.
	kit.turned("gun", [Vector2(0.185, 0.43), Vector2(0.192, 0.455), Vector2(0, 0.455)], st_up, 0.5, 0.2, 20)
	kit.turned("wool_blue", [Vector2(0.192, 0.455), Vector2(0.196, 0.505), Vector2(0.175, 0.534), Vector2(0.10, 0.540), Vector2(0, 0.540)], st_up, 0.85, 0.0, 22, true)


func _dress_spool_shelf(kit: WornKit, block: GrayBlock) -> void:
	# High wall-mounted shelf on aft wall: position (7.25, 1.88, 2.46), size (1.56, 0.56, 0.26).
	var on := Transform3D(Basis(Vector3.UP, PI), block.position)
	var w := block.size.x  # 1.56
	var h := block.size.y  # 0.56
	var d := block.size.z  # 0.26
	# Two brushed-alloy shelf planks + steel vertical wall standards & angled support brackets.
	for sy: float in [-h * 0.5 + 0.015, 0.0]:
		kit.block("alloy", Vector3(w - 0.02, 0.024, d - 0.02), on * ShipKit.at(0, sy, 0), 0.38, 0.5)
	for sx: float in [-w * 0.5 + 0.06, 0.0, w * 0.5 - 0.06]:
		kit.block("gun", Vector3(0.032, h - 0.02, 0.028), on * ShipKit.at(sx, 0, -d * 0.5 + 0.016))
		for sy: float in [-h * 0.5 + 0.04, 0.025]:
			kit.block("iron", Vector3(0.022, 0.048, d - 0.04), on * ShipKit.at(sx, sy, 0), 0.42, 0.45)

	# Upper tier (y = 0.012..0.27): 10 upright round magnetic tape spools in colorful canisters!
	var spool_tints: Array[String] = ["cream", "petrol", "navy", "oxide", "sand", "cream", "ash", "petrol", "cream", "navy"]
	for i in 10:
		var sx := -0.64 + i * 0.142
		var tint := spool_tints[i]
		# Upright disc canister facing sideways (axis along X).
		var sp := on * ShipKit.at(sx, 0.128, 0.0, Vector3(0, PI / 2.0, 0))
		kit.turned(tint, [Vector2(0.110, -0.020), Vector2(0.110, 0.020), Vector2(0.032, 0.020), Vector2(0.032, -0.020)], sp, 0.48, 0.0, 18)
		kit.turned("alloy", [Vector2(0.032, -0.022), Vector2(0.032, 0.022), Vector2(0, 0.022)], sp, 0.36, 0.5, 12)
		# Wire divider rod beside every second spool.
		if i % 2 == 1:
			kit.tube("iron", 0.004, [Vector3(sx + 0.07, 0.012, -0.09), Vector3(sx + 0.07, 0.22, -0.09), Vector3(sx + 0.07, 0.22, 0.08), Vector3(sx + 0.07, 0.012, 0.08)], on, false, 0.42, 0.45, 5)

	# Lower tier (y = -0.265..-0.015): 4 neat steel trays packed with punched-card decks!
	for t in 4:
		var tx := -0.54 + t * 0.36
		var tray := on * ShipKit.at(tx, -0.262, 0.01)
		kit.block("gun", Vector3(0.28, 0.075, 0.20), tray * ShipKit.at(0, 0.038, 0))
		# Stacked upright cream punched-card deck peeking above the tray rim + colored index tabs.
		kit.block("paper", Vector3(0.25, 0.125, 0.16), tray * ShipKit.at(0, 0.088, 0), 0.85)
		for tab in 3:
			kit.block("oxide" if tab == 1 else "navy", Vector3(0.008, 0.145, 0.164), tray * ShipKit.at(-0.08 + tab * 0.08, 0.098, 0), 0.6)
		kit.plate("alloy", Vector2(0.08, 0.024), tray * ShipKit.at(0, 0.04, 0.102), 0.005, 0.38, 0.5)
