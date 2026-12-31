extends RefCounted
## Shared architecture and prop builders for the seven store rooms of the Jerry-Rig v2
## (parts, tools, air, filters, gas, pantry, cables). All geometry joins each room's WornKit
## mesh using only WornKit.COLORS (and ShipKit.color("fuel") for spare gas cells, matching
## gas_tank_v2.gd). Nothing here collides; callers back deep assemblies with solid GrayBlocks.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")
const GAS_GLOW := preload("res://scripts/ship/v2/gas_glow.gdshader")

const POST := 0.044
const BOARD := 0.026
const LIP_H := 0.046
const LIP_D := 0.016
const SILL_H := 0.020
const PROP_TINTS: Array[String] = ["petrol", "olive", "bone", "putty", "oxide", "sand", "navy", "ash", "cream", "husk"]

static var _gas_mat: ShaderMaterial
static var _glass_mat: StandardMaterial3D


# --- Architecture helpers --------------------------------------------------------------------

## A thick worn metal threshold sill across the inside edge of a doorway (< 3 cm high, clear of doorway rays).
static func sill(kit: WornKit, place: Transform3D, width: float) -> void:
	var wide := width + 0.24
	kit.block("gun", Vector3(wide, SILL_H, 0.24), place * ShipKit.at(0, SILL_H * 0.5, 0.13))
	kit.plate("alloy", Vector2(wide - 0.08, 0.16), place * ShipKit.at(0, SILL_H, 0.13, Vector3(-PI * 0.5, 0, 0)), 0.003, 0.42, 0.45)
	for i in 5:
		var x := lerpf(-wide * 0.42, wide * 0.42, float(i) / 4.0)
		kit.bolt(place * ShipKit.at(x, SILL_H + 0.003, 0.07, Vector3(-PI * 0.5, 0, 0)), 0.010, 0.003)
		kit.bolt(place * ShipKit.at(x, SILL_H + 0.003, 0.19, Vector3(-PI * 0.5, 0, 0)), 0.010, 0.003)


## An angled 45-degree ceiling slope along a wall, cut `cut` m off both wall and ceiling.
## `detail` is "plain", "ribbed", "vent", or "gauges".
static func slope_bay(kit: WornKit, wall: ShipKit.Wall, cut: float, tint: String, detail := "plain", seed := 1) -> void:
	var x := wall.frame.basis.x
	var up := wall.frame.basis.y
	var into := wall.frame.basis.z
	var s_up := (up + into).normalized()
	var s_out := (into - up).normalized()
	var face := ShipKit.Wall.new()
	face.frame = Transform3D(Basis(x, s_up, s_out), wall.at(0, wall.height - cut).origin)
	face.length = wall.length
	face.height = cut * sqrt(2.0)
	kit.plate("soot", Vector2(face.length, face.height), face.at(face.length * 0.5, face.height * 0.5, -0.014), 0.008, 0.8)
	var usable := Rect2(0.0, 0.025, face.length, face.height - 0.05)
	if detail == "gauges" and face.length > 0.7:
		V2Panels.sheet(kit, face, usable, tint, 0.03)
		var n := mini(3, maxi(2, floori(face.length / 0.42)))
		var mid_x := face.length * 0.5
		var mid_y := face.height * 0.5
		var step := 0.165
		for i in n:
			var gx := mid_x + (i - (n - 1) * 0.5) * step
			kit.dial(0.056, face.at(gx, mid_y + 0.015, 0.032), fmod(0.28 + 0.23 * (i + seed), 0.82) + 0.1)
		kit.sticker(Vector2(minf(0.36, face.length * 0.5), 0.06), face.at(mid_x, mid_y - 0.12, 0.032), "paper", "bled 12th")
	elif detail == "vent" and face.length > 0.55:
		var vw := minf(face.length * 0.52, 0.9)
		if face.length - vw > 0.14:
			V2Panels.sheet(kit, face, Rect2(0.0, 0.025, face.length - vw, usable.size.y), tint, 0.03)
		kit.vent(tint, Vector2(vw, usable.size.y) - Vector2.ONE * WornKit.GAP, face.at(face.length - vw * 0.5, face.height * 0.5))
	elif detail == "ribbed":
		V2Panels.sheet(kit, face, usable, tint, 0.03)
		for i in 2:
			kit.plate(tint, Vector2(maxf(0.1, face.length - 0.18), 0.08), face.at(face.length * 0.5, 0.025 + usable.size.y * (0.32 + i * 0.36), 0.03), 0.016)
	else:
		V2Panels.sheets(kit, face, usable, tint, true)
	# Trim tubes sealing the lower wall crease and upper ceiling crease.
	kit.tube("gun", 0.024, [face.at(0.0, 0.01, 0.012).origin, face.at(face.length, 0.01, 0.012).origin], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	kit.tube("gun", 0.022, [face.at(0.0, face.height - 0.01, 0.012).origin, face.at(face.length, face.height - 0.01, 0.012).origin], Transform3D.IDENTITY, false, 0.55, 0.0, 8)


## Overhead pipe run along a ceiling with flanged wall-entry boxes at both ends (never open-ended).
static func ceiling_pipes(kit: WornKit, from: Vector3, to: Vector3, side_dir: Vector3, tints: Array[String], radius := 0.04) -> void:
	var count := tints.size()
	var span := from.distance_to(to)
	if span < 0.25:
		return
	var dir := from.direction_to(to)
	var up := dir.cross(side_dir).normalized()
	if up.y < 0.0:
		up = -up
	var spread := radius * 2.75
	for i in count:
		var off := side_dir * ((i - (count - 1) * 0.5) * spread)
		var a := from + off
		var b := to + off
		kit.duct([a, b], radius, tints[i])
	# Wall-entry manifold collars at both ends so every pipe terminates cleanly into structure.
	var box_w := (count - 1) * spread + radius * 2.6
	var box_h := radius * 2.3
	var end_basis := Basis(side_dir.normalized(), up, dir).orthonormalized()
	for end_at: Vector3 in [from, to]:
		var toward := dir if end_at == from else -dir
		kit.block("gun", Vector3(box_w, box_h, 0.08), Transform3D(end_basis, end_at + toward * 0.035))
	# Ceiling hanger straps along the run.
	var hangers := maxi(1, roundi(span / 1.4))
	for h in hangers:
		var p := from.lerp(to, float(h + 0.5) / hangers)
		kit.block("iron", Vector3(box_w + 0.04, 0.012, 0.035), Transform3D(end_basis, p - up * (radius + 0.005)), 0.42, 0.45)


## A caged ceiling tube lamp matching store.jpg, strictly <= 0.11 m under the ceiling (`at.y`).
static func ceiling_lamp(kit: WornKit, at: Vector3, length := 0.95, tint := "amber", across := false, lit := true) -> void:
	var place := ShipKit.at(at.x, at.y, at.z, Vector3(0, PI * 0.5 if across else 0.0, 0))
	# Housing sits cleanly from -0.028 to -0.056 (proud of 24 mm ceiling sheets, zero coplanar overlap).
	kit.block("gun", Vector3(0.22, 0.028, length + 0.14), place * ShipKit.at(0, -0.042, 0))
	kit.tube_lamp(place * ShipKit.at(0, 0.032, 0, Vector3(PI * 0.5, PI * 0.5, 0)), length, tint, lit)
	# Thin protective cage hoops around the tube (lowest point at y = -0.098 <= 0.12 m!).
	for i in 4:
		var z := lerpf(-length * 0.4, length * 0.4, float(i) / 3.0)
		var hoop := PackedVector3Array([
			Vector3(-0.075, -0.052, z), Vector3(-0.065, -0.092, z),
			Vector3(0.065, -0.092, z), Vector3(0.075, -0.052, z),
		])
		kit.tube("iron", 0.0055, hoop, place, false, 0.42, 0.45, 5)


## A small bulkhead sconce lamp on a wall or slope.
static func sconce(kit: WornKit, place: Transform3D, tint := "amber", lit := true) -> void:
	kit.bulkhead_lamp(place, tint, lit, 0.06)


# --- Open Shelving (store.jpg style) ---------------------------------------------------------

## Builds a multi-tier open store rack strictly inside `block` (within 4 mm of its faces).
## `front_turn` rotates block local +Z to point out of the rack's front (0, PI, PI/2, -PI/2).
## `levels` are heights (m) above the block's bottom for each shelf surface.
## Returns an Array of Dictionaries describing each (bay, level) shelf cell:
##   {"place": Transform3D, "width": float, "depth": float, "height": float, "bay": int, "level": int}
static func open_rack(kit: WornKit, block: GrayBlock, front_turn: float,
		levels: Array[float] = [0.07, 0.55, 1.03, 1.51], lip_tint := "oxide",
		board_tint := "umber", bays := 0, backed := true, top_cap := false) -> Array[Dictionary]:
	var across := absf(sin(front_turn)) > 0.5
	var w: float = block.size.z if across else block.size.x
	var h: float = block.size.y
	var d: float = block.size.x if across else block.size.z
	var frame := block.transform * Transform3D(Basis(Vector3.UP, front_turn), Vector3.ZERO)
	var bay_count := bays if bays > 0 else maxi(1, roundi(w / 1.45))
	var post_xs: Array[float] = []
	for i in bay_count + 1:
		post_xs.append(lerpf(-w * 0.5 + POST * 0.5 + 0.005, w * 0.5 - POST * 0.5 - 0.005, float(i) / bay_count))
	var z_front_post := d * 0.5 - LIP_D - 0.008 - POST * 0.5
	var z_back_post := -d * 0.5 + 0.018 + POST * 0.5
	var cap_drop := 0.036 if top_cap else 0.008
	var post_h := h - cap_drop
	var post_y := -cap_drop * 0.5 + 0.004
	# Vertical corner & bay posts (shortened strictly beneath top_cap when top_cap is true).
	for x in post_xs:
		kit.block("gun", Vector3(POST, post_h, POST), frame * ShipKit.at(x, post_y, z_front_post))
		kit.block("gun", Vector3(POST, post_h, POST), frame * ShipKit.at(x, post_y, z_back_post))
		# Foot pads slightly wider than posts on bottom.
		kit.block("alloy", Vector3(POST + 0.016, 0.014, POST + 0.016), frame * ShipKit.at(x, -h * 0.5 + 0.007, z_front_post))
	# Side end braces & horizontal cross-ties between front and back posts.
	var brace_d := maxf(0.05, z_front_post - z_back_post - POST - 0.010)
	var brace_z := (z_front_post + z_back_post) * 0.5
	for level in levels:
		var ly := -h * 0.5 + level - BOARD * 0.5
		for x in post_xs:
			kit.block("gun", Vector3(0.022, 0.030, brace_d), frame * ShipKit.at(x, ly, brace_z))
	# Diagonal X-brace bars inset cleanly inside the outer bay ends (never touching room walls).
	for side_idx: int in [0, post_xs.size() - 1]:
		var sx := post_xs[side_idx] + (0.024 if side_idx == 0 else -0.024)
		var y0 := -h * 0.5 + 0.14
		var y1 := h * 0.5 - 0.16
		kit.tube("iron", 0.008, [Vector3(sx, y0, z_back_post + 0.026), Vector3(sx, y1, z_front_post - 0.026)], frame, false, 0.42, 0.45, 5)
		kit.tube("iron", 0.008, [Vector3(sx, y1, z_back_post + 0.026), Vector3(sx, y0, z_front_post - 0.026)], frame, false, 0.42, 0.45, 5)
	# Optional dark back sheet (strictly behind back posts' inner edge, no coplanar overlap).
	if backed:
		var back_w := w - POST * 2.0 - 0.024
		var back_h := h - 0.10
		if back_w > 0.1 and back_h > 0.1:
			kit.block("soot", Vector3(back_w, back_h, 0.008), frame * ShipKit.at(0, 0, -d * 0.5 + 0.020), 0.85)
	# Shelf boards (per bay, strictly between posts) and continuous worn painted front edge lips!
	var board_d := maxf(0.12, d - LIP_D - 0.036)
	var board_z := -d * 0.5 + 0.026 + board_d * 0.5
	var lip_z := d * 0.5 - LIP_D * 0.5 - 0.003
	var lip_w := w - 0.008
	var cells: Array[Dictionary] = []
	for li in levels.size():
		var level := levels[li]
		var top_y := -h * 0.5 + level
		# Full-width painted front edge band (oxide or umber, like store.jpg!).
		kit.block(lip_tint, Vector3(lip_w, LIP_H, LIP_D), frame * ShipKit.at(0, top_y - LIP_H * 0.5 + 0.006, lip_z))
		for x in post_xs:
			kit.bolt(frame * ShipKit.at(x, top_y - LIP_H * 0.5 + 0.006, lip_z + LIP_D * 0.5), 0.009, 0.006)
		for bi in bay_count:
			var x0 := post_xs[bi] + POST * 0.5 + 0.004
			var x1 := post_xs[bi + 1] - POST * 0.5 - 0.004
			var bw := x1 - x0
			var bx := (x0 + x1) * 0.5
			kit.block(board_tint, Vector3(bw, BOARD, board_d), frame * ShipKit.at(bx, top_y - BOARD * 0.5, board_z))
			var next_y := (levels[li + 1] - LIP_H + 0.004) if li + 1 < levels.size() else (h - (0.04 if top_cap else 0.01))
			cells.append({
				"place": frame * ShipKit.at(bx, top_y, board_z),
				"width": maxf(0.1, bw - 0.02),
				"depth": maxf(0.1, board_d - 0.03),
				"height": maxf(0.1, next_y - level - 0.015),
				"bay": bi,
				"level": li,
				"lip_z": lip_z - board_z,
			})
	if top_cap:
		kit.block("gun", Vector3(lip_w, 0.028, d - 0.012), frame * ShipKit.at(0, h * 0.5 - 0.016, 0))
	return cells


## Horizontal steel retaining bar across the front of a shelf cell (keeps lookalike items clearly secured).
static func retaining_bar(kit: WornKit, cell: Dictionary, y_off: float, tint := "iron") -> void:
	var half_w: float = cell.width * 0.5 + 0.006
	var z: float = cell.lip_z - 0.006
	var p: Transform3D = cell.place
	kit.tube(tint, 0.010, [Vector3(-half_w, y_off, z), Vector3(half_w, y_off, z)], p, false, 0.42, 0.45, 8)
	for sx: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.018, 0.044, 0.016), p * ShipKit.at(sx * (half_w - 0.006), y_off, z))


## Buckled retaining strap across a shelf cell (for air bottles and canisters).
static func strap_band(kit: WornKit, cell: Dictionary, y_off: float, buckles := 2, tint := "pad_dark") -> void:
	var half_w: float = cell.width * 0.5 + 0.008
	var z: float = cell.lip_z - 0.012
	var p: Transform3D = cell.place
	kit.block(tint, Vector3(half_w * 2.0, 0.042, 0.009), p * ShipKit.at(0, y_off, z), 0.85)
	for i in buckles:
		var bx := lerpf(-half_w * 0.55, half_w * 0.55, float(i) / maxf(1, buckles - 1)) if buckles > 1 else 0.0
		kit.block("brass", Vector3(0.052, 0.054, 0.016), p * ShipKit.at(bx, y_off, z + 0.003), 0.42, 0.45)


## Vertical barred security cage across a front face (with optional brass padlock).
static func wire_cage(kit: WornKit, place: Transform3D, size: Vector2, bar_step := 0.14, padlocked := true) -> void:
	const FRAME := 0.045
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	# Perimeter frame.
	for sy: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(size.x, FRAME, 0.03), place * ShipKit.at(0, sy * (hh - FRAME * 0.5), 0))
	for sx: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(FRAME, size.y - FRAME * 2.0, 0.03), place * ShipKit.at(sx * (hw - FRAME * 0.5), 0, 0))
	# Vertical iron bars.
	var inner_w := size.x - FRAME * 2.0
	var inner_h := size.y - FRAME * 2.0
	var n := maxi(2, roundi(inner_w / bar_step))
	for i in range(1, n):
		var x := lerpf(-inner_w * 0.5, inner_w * 0.5, float(i) / n)
		kit.tube("iron", 0.008, [Vector3(x, -inner_h * 0.5, 0), Vector3(x, inner_h * 0.5, 0)], place, false, 0.42, 0.45, 6)
	# Horizontal crossbars.
	var h_bars := maxi(1, floori(inner_h / 0.45))
	for j in range(1, h_bars + 1):
		var y := lerpf(-inner_h * 0.5, inner_h * 0.5, float(j) / (h_bars + 1))
		kit.block("gun", Vector3(inner_w, 0.022, 0.014), place * ShipKit.at(0, y, 0.009))
	if padlocked:
		var lk := place * ShipKit.at(hw - FRAME * 0.5, minf(0.16, inner_h * 0.25), 0.020)
		kit.block("iron", Vector3(0.026, 0.074, 0.006), lk * ShipKit.at(0, 0.02, 0), 0.42, 0.45)
		kit.block("brass", Vector3(0.030, 0.042, 0.008), lk * ShipKit.at(0, -0.034, 0.007), 0.4, 0.45)


# --- Store Props -----------------------------------------------------------------------------

## A sturdy industrial storage box, lidded case, or open parts bin standing on `place` (Y=0 is bottom).
static func box(kit: WornKit, place: Transform3D, size: Vector3, tint: String, style := 0, label := "") -> void:
	match style % 3:
		0:  # Bolted lidded case with top lip and front handle.
			var body_h := size.y * 0.80
			var lid_h := size.y * 0.20
			kit.block(tint, Vector3(size.x - 0.008, body_h, size.z - 0.008), place * ShipKit.at(0, body_h * 0.5, 0))
			kit.block(tint, Vector3(size.x, lid_h, size.z), place * ShipKit.at(0, body_h + lid_h * 0.5, 0))
			kit.block("gun", Vector3(size.x * 0.34, 0.018, 0.018), place * ShipKit.at(0, body_h * 0.62, size.z * 0.5 + 0.005))
			for sx: float in [-0.34, 0.34]:
				kit.block("alloy", Vector3(0.022, lid_h + 0.04, 0.012), place * ShipKit.at(sx * size.x, body_h, size.z * 0.5 + 0.004))
		1:  # Open-front parts bin with dipped front lip.
			var wall_t := 0.016
			kit.block(tint, Vector3(size.x, wall_t, size.z), place * ShipKit.at(0, wall_t * 0.5, 0))
			for sx: float in [-1.0, 1.0]:
				kit.block(tint, Vector3(wall_t, size.y - wall_t, size.z), place * ShipKit.at(sx * (size.x - wall_t) * 0.5, wall_t + (size.y - wall_t) * 0.5, 0))
			kit.block(tint, Vector3(size.x - wall_t * 2.0, size.y - wall_t, wall_t), place * ShipKit.at(0, wall_t + (size.y - wall_t) * 0.5, -size.z * 0.5 + wall_t * 0.5))
			var front_h := size.y * 0.52
			kit.block(tint, Vector3(size.x - wall_t * 2.0, front_h, wall_t), place * ShipKit.at(0, wall_t + front_h * 0.5, size.z * 0.5 - wall_t * 0.5))
			# Parts tucked inside the bin.
			kit.block("alloy", Vector3(size.x * 0.62, size.y * 0.42, size.z * 0.52), place * ShipKit.at(-size.x * 0.08, wall_t + size.y * 0.21, -0.01))
			kit.turned("brass", [Vector2(size.x * 0.14, 0), Vector2(size.x * 0.14, size.y * 0.52), Vector2(0, size.y * 0.52)],
				place * ShipKit.at(size.x * 0.18, wall_t, 0.02, Vector3(-PI * 0.5, 0, 0)), 0.42, 0.45, 10)
		_:  # Ribbed transit box with corner guards (body strictly inset >= 6 mm from guards on all faces).
			kit.block(tint, Vector3(maxf(0.04, size.x - 0.048), maxf(0.04, size.y - 0.014), maxf(0.04, size.z - 0.014)),
				place * ShipKit.at(0, size.y * 0.5, 0))
			for sx: float in [-1.0, 1.0]:
				kit.block("gun", Vector3(0.022, size.y, size.z), place * ShipKit.at(sx * (size.x * 0.5 - 0.011), size.y * 0.5, 0))
	if label != "" and size.x > 0.14 and size.y > 0.11:
		var front_z := size.z * 0.5 - (0.004 if style % 3 == 0 else (0.0 if style % 3 == 1 else 0.007))
		kit.sticker(Vector2(minf(0.16, size.x * 0.65), minf(0.05, size.y * 0.34)),
			place * ShipKit.at(0, size.y * 0.36, front_z + 0.002), "paper", label)


## A heavy floor cargo crate with dark corner framing and stenciled number (like crate 41 in store.jpg!).
static func crate(kit: WornKit, place: Transform3D, size: Vector3, tint := "oxide", code := "41") -> void:
	const F := 0.048
	var inner := size - Vector3.ONE * 0.036
	kit.block(tint, inner, place * ShipKit.at(0, size.y * 0.5, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.block("gun", Vector3(F, size.y, F), place * ShipKit.at(sx * (size.x - F) * 0.5, size.y * 0.5, sz * (size.z - F) * 0.5))
		kit.block("gun", Vector3(F, F, size.z - F * 2.0), place * ShipKit.at(sx * (size.x - F) * 0.5, size.y - F * 0.5, 0))
		kit.block("gun", Vector3(F, F, size.z - F * 2.0), place * ShipKit.at(sx * (size.x - F) * 0.5, F * 0.5, 0))
	for sz: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(size.x - F * 2.0, F, F), place * ShipKit.at(0, size.y - F * 0.5, sz * (size.z - F) * 0.5))
		kit.block("gun", Vector3(size.x - F * 2.0, F, F), place * ShipKit.at(0, F * 0.5, sz * (size.z - F) * 0.5))
	# Straps over the top and down the front (strictly proud of frame, non-overlapping at corners).
	for sx: float in [-0.26, 0.26]:
		kit.block("sand", Vector3(0.036, size.y - 0.008, 0.008), place * ShipKit.at(sx * size.x, (size.y - 0.008) * 0.5, size.z * 0.5 + 0.006))
		kit.block("sand", Vector3(0.028, 0.008, size.z - 0.008), place * ShipKit.at(sx * size.x, size.y + 0.005, 0))
	if code != "":
		kit.stencil(code, place * ShipKit.at(0, size.y * 0.5, inner.z * 0.5 + 0.004), minf(0.14, size.y * 0.28), "letters")


## A cylindrical metal tin or canister with rolled top/bottom rims.
static func tin(kit: WornKit, place: Transform3D, radius: float, height: float, tint: String, lid_tint := "alloy") -> void:
	var up := place * ShipKit.at(0, 0, 0, Vector3(-PI * 0.5, 0, 0))
	var profile := PackedVector2Array([
		Vector2(radius * 0.96, 0.0), Vector2(radius * 1.02, 0.006), Vector2(radius * 1.02, 0.016),
		Vector2(radius, 0.020), Vector2(radius, height - 0.020), Vector2(radius * 1.03, height - 0.015),
		Vector2(radius * 1.03, height), Vector2(radius * 0.88, height), Vector2(radius * 0.88, height - 0.005),
	])
	kit.turned(tint, profile, up, 0.5, 0.0, 14)
	kit.turned(lid_tint, [Vector2(radius * 0.87, height - 0.004), Vector2(radius * 0.87, height + 0.002), Vector2(0, height + 0.002)], up, 0.42, 0.45, 14)


## A pressurized blue air bottle with domed shoulder, collar, brass valve, rubber bands, and optional mini gauge.
static func bottle_air(kit: WornKit, place: Transform3D, radius := 0.072, height := 0.38, tint := "petrol", has_gauge := true) -> void:
	var up := place * ShipKit.at(0, 0, 0, Vector3(-PI * 0.5, 0, 0))
	var cyl_h := height * 0.68
	var dome_h := height * 0.84
	var neck_h := height * 0.91
	var profile := PackedVector2Array([
		Vector2(radius * 0.95, 0.0), Vector2(radius, 0.014), Vector2(radius, cyl_h),
		Vector2(radius * 0.88, lerpf(cyl_h, dome_h, 0.45)), Vector2(radius * 0.52, dome_h),
		Vector2(radius * 0.28, neck_h), Vector2(0.0, neck_h),
	])
	kit.turned(tint, profile, up, 0.48, 0.0, 14, true)
	# Rubber protective bands around body.
	for frac: float in [0.22, 0.62]:
		var by := height * frac
		kit.turned("rubber", [Vector2(radius + 0.004, by - 0.012), Vector2(radius + 0.005, by + 0.012), Vector2(radius - 0.001, by + 0.012)], up, 0.88, 0.0, 14)
	# Brass valve neck and handwheel.
	kit.turned("brass", [Vector2(radius * 0.24, neck_h - 0.004), Vector2(radius * 0.24, height * 0.97), Vector2(radius * 0.14, height), Vector2(0, height)], up, 0.4, 0.45, 10)
	kit.turned("gun", [Vector2(radius * 0.46, height * 0.96), Vector2(radius * 0.46, height * 0.99), Vector2(radius * 0.16, height * 0.99), Vector2(radius * 0.16, height * 0.96)], up, 0.5, 0.0, 10)
	if has_gauge:
		kit.dial(radius * 0.34, place * ShipKit.at(0, height * 0.44, radius - 0.002), 0.72)


## A pantry jar with tapered neck, contents color, and cork/brass lid.
static func jar(kit: WornKit, place: Transform3D, radius := 0.055, height := 0.18, tint := "olive", lid_tint := "sand") -> void:
	var up := place * ShipKit.at(0, 0, 0, Vector3(-PI * 0.5, 0, 0))
	var profile := PackedVector2Array([
		Vector2(radius * 0.92, 0.0), Vector2(radius, 0.012), Vector2(radius, height * 0.68),
		Vector2(radius * 0.76, height * 0.82), Vector2(radius * 0.72, height * 0.88), Vector2(0, height * 0.88),
	])
	kit.turned(tint, profile, up, 0.38, 0.0, 12, true)
	kit.turned(lid_tint, [Vector2(radius * 0.78, height * 0.86), Vector2(radius * 0.78, height), Vector2(0, height)], up, 0.55, 0.0, 12)
	kit.sticker(Vector2(radius * 1.1, height * 0.28), place * ShipKit.at(0, height * 0.42, radius + 0.001), "paper")


## A plump woven grain/ration sack using SoftParts.rounded_box with a gathered tied neck.
static func sack(kit: WornKit, place: Transform3D, size: Vector3, tint := "wool") -> void:
	var body_h := size.y * 0.84
	SoftParts.rounded_box(kit, tint, Vector3(size.x, body_h, size.z), minf(size.x, size.z) * 0.36,
		place * ShipKit.at(0, body_h * 0.5, 0), 0.92, 0.0, 2, Vector3(0.018, 0.014, 0.018))
	var up := place * ShipKit.at(0, body_h - 0.02, 0, Vector3(-PI * 0.5, 0, 0))
	var r := minf(size.x, size.z) * 0.22
	kit.turned("pad_dark", [Vector2(r * 0.9, 0.0), Vector2(r * 0.75, 0.022), Vector2(r * 0.9, 0.036)], up, 0.9, 0.0, 10)
	kit.turned(tint, [Vector2(r * 0.7, 0.02), Vector2(r * 1.25, size.y * 0.18), Vector2(0, size.y * 0.15)], up, 0.92, 0.0, 10)


## A hanging woven rope hammock/net full of weird lumpy alien fruit!
## `place` is centered at the top attachment line, hanging downward along -Y by `drop`.
## `rope_up` extends taut suspension cords upward from the net corners into a ceiling/slope above.
static func fruit_net(kit: WornKit, place: Transform3D, width := 0.72, drop := 0.26, depth := 0.24, seed := 1, rope_up := 0.0) -> void:
	var hw := width * 0.46
	var fruit_tints: Array[String] = ["leaf", "sand", "oxide", "vinyl", "petrol", "leaf_dark", "olive"]
	# Hanging ropes & anchor hooks (extending upward by rope_up if suspended below a slope/ceiling).
	for sx: float in [-1.0, 1.0]:
		var anchor_y := rope_up
		kit.block("iron", Vector3(0.028, 0.032, 0.028), place * ShipKit.at(sx * hw, anchor_y - 0.012, 0), 0.42, 0.45)
		if rope_up > 0.02:
			kit.tube("wool", 0.007, [Vector3(sx * hw, anchor_y - 0.01, 0), Vector3(sx * hw, -0.02, 0)], place, false, 0.9, 0.0, 5)
		else:
			kit.tube("wool", 0.006, [Vector3(sx * hw, 0.0, 0), Vector3(sx * hw, -0.04, 0)], place, false, 0.9, 0.0, 5)
	for strand in 5:
		var z_off := lerpf(-depth * 0.44, depth * 0.44, float(strand) / 4.0)
		var pts := PackedVector3Array()
		for k in 9:
			var t := float(k) / 8.0
			var x := lerpf(-hw, hw, t)
			var sag := sin(t * PI)
			var y := -drop * (0.28 + 0.72 * sag) * (1.0 - 0.16 * absf(z_off) / maxf(0.01, depth * 0.5))
			pts.append(Vector3(x, y, z_off * sag))
		kit.tube("wool", 0.0055, pts, place, true, 0.9, 0.0, 5)
	# Cross-mesh diagonal cords wrapping the belly of the net.
	for i in 5:
		var x := lerpf(-hw * 0.72, hw * 0.72, float(i) / 4.0)
		var sag := sin(lerpf(0.14, 0.86, float(i) / 4.0) * PI)
		var y_bot := -drop * (0.28 + 0.72 * sag)
		var y_top := y_bot + depth * 0.48
		var arc := PackedVector3Array([
			Vector3(x, y_top, -depth * 0.42 * sag), Vector3(x, y_bot - 0.008, 0.0), Vector3(x, y_top, depth * 0.42 * sag),
		])
		kit.tube("wool", 0.0048, arc, place, true, 0.9, 0.0, 5)
	# Weird alien fruits nestled inside the hammock (bulbous ribbed gourds, twin pods, spiky pears).
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 97 + 13
	for i in 7:
		var fx := lerpf(-hw * 0.62, hw * 0.62, float(i) / 6.0) + rng.randf_range(-0.02, 0.02)
		var fz := rng.randf_range(-depth * 0.24, depth * 0.24)
		var sag := sin(clampf((fx / hw + 1.0) * 0.5, 0.1, 0.9) * PI)
		var fy := -drop * (0.28 + 0.65 * sag) + 0.055 + (0.035 if i % 2 else 0.0)
		var r := rng.randf_range(0.044, 0.068)
		var tint := fruit_tints[(i + seed) % fruit_tints.size()]
		var fplace := place * ShipKit.at(fx, fy, fz, Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0, TAU), rng.randf_range(-0.4, 0.4)))
		var prof := PackedVector2Array([
			Vector2(0.0, -r), Vector2(r * 0.78, -r * 0.68), Vector2(r * 1.04, -r * 0.08),
			Vector2(r * 0.82, r * 0.56), Vector2(r * 0.34, r * 0.95), Vector2(0.0, r * 1.05),
		])
		kit.turned(tint, prof, fplace, 0.52, 0.0, 9, true)
		# Quirky little alien stem / tuft on top.
		kit.tube("leaf_dark", 0.006, [Vector3(0, 0, r * 0.9), Vector3(0.015, 0.01, r * 1.32)], fplace, false, 0.7, 0.0, 4)


## Stacked coils of hose or thick cable standing flat on `place` (Y=0 is bottom).
static func hose_coil(kit: WornKit, place: Transform3D, radius := 0.14, turns := 3, tube_r := 0.022,
		tints: Array[String] = ["rubber", "wire_red", "rubber"]) -> void:
	for k in turns:
		var r := radius - 0.006 * (k % 2)
		var ring := PackedVector3Array()
		for n in 17:
			var a := n * TAU / 16.0
			ring.append(Vector3(cos(a) * r, tube_r + k * tube_r * 1.88, sin(a) * r))
		kit.tube(tints[k % tints.size()], tube_r, ring, place, false, 0.65, 0.0, 6)


## A flanged cable drum/spool wound thick with cable turns.
## If `upright` is true, stands vertically on its two flange rims (axis along local X, rolling along Z).
## If `upright` is false, sits flat on one flange (axis along local Y).
static func cable_drum(kit: WornKit, place: Transform3D, radius := 0.18, width := 0.18,
		wire_tint := "wire_blue", flange_tint := "umber", upright := true) -> void:
	var flange_t := clampf(width * 0.11, 0.012, 0.028)
	var core_r := radius * 0.42
	var wound_r := radius * 0.84
	var axis_tf := place * ShipKit.at(0, radius, 0, Vector3(0, PI * 0.5, 0)) if upright else place * ShipKit.at(0, width * 0.5, 0, Vector3(-PI * 0.5, 0, 0))
	# Two outer flanges with recessed hub hole.
	for sz: float in [-1.0, 1.0]:
		var z0 := sz * (width * 0.5 - flange_t)
		var z1 := sz * width * 0.5
		var lo := minf(z0, z1)
		var hi := maxf(z0, z1)
		kit.turned(flange_tint, [
			Vector2(radius * 0.18, lo), Vector2(radius, lo), Vector2(radius, hi),
			Vector2(radius * 0.18, hi), Vector2(radius * 0.18, lo),
		], axis_tf, 0.58, 0.0, 18)
	# Axle boss & bolts.
	kit.turned("iron", [Vector2(radius * 0.24, -width * 0.52), Vector2(radius * 0.24, width * 0.52), Vector2(0, width * 0.52)], axis_tf, 0.42, 0.45, 10)
	# Wound cable bulk + visible ribbed outer turns.
	var inner_w := width - flange_t * 2.0 - 0.004
	kit.turned(wire_tint, [
		Vector2(core_r, -inner_w * 0.5), Vector2(wound_r - 0.012, -inner_w * 0.5),
		Vector2(wound_r - 0.012, inner_w * 0.5), Vector2(core_r, inner_w * 0.5),
	], axis_tf, 0.65, 0.0, 18)
	var turns := clampi(roundi(inner_w / 0.024), 3, 10)
	var wire_r := clampf(inner_w / (turns * 2.1), 0.008, 0.018)
	for i in turns:
		var tz := lerpf(-inner_w * 0.5 + wire_r, inner_w * 0.5 - wire_r, float(i) / maxf(1, turns - 1))
		var ring := PackedVector3Array()
		for k in 17:
			var a := k * TAU / 16.0
			ring.append(Vector3(cos(a) * (wound_r - wire_r * 0.4), sin(a) * (wound_r - wire_r * 0.4), tz))
		kit.tube(wire_tint, wire_r, ring, axis_tf, false, 0.65, 0.0, 6)


## A recycler filter cartridge standing on `place` (Y=0 is bottom).
## Can glow softly (`glow_tint != ""`) or look spent and grimy (`dirty = true`).
static func cartridge(kit: WornKit, place: Transform3D, size := Vector3(0.22, 0.36, 0.22),
		tint := "olive", glowing := false, dirty := false, glow_tint := "cool") -> void:
	var w_by := kit.wear
	var r_by := kit.rust
	var g_by := kit.grime
	if dirty:
		kit.wear = 2.0
		kit.rust = 1.8
		kit.grime = 2.0
		tint = "umber"
	var cap_h := size.y * 0.14
	var body_h := size.y - cap_h * 2.0
	var bw := size.x * 0.88
	var bd := size.z * 0.88
	# Bottom & top heavy caps.
	kit.block("gun", Vector3(size.x, cap_h, size.z), place * ShipKit.at(0, cap_h * 0.5, 0))
	kit.block("gun", Vector3(size.x, cap_h, size.z), place * ShipKit.at(0, size.y - cap_h * 0.5, 0))
	# Main canister core.
	kit.block(tint, Vector3(bw, body_h, bd), place * ShipKit.at(0, cap_h + body_h * 0.5, 0))
	# Mid-waist metal band & corner ribs.
	kit.block("alloy" if not dirty else "oxide", Vector3(bw + 0.016, body_h * 0.22, bd + 0.016), place * ShipKit.at(0, size.y * 0.5, 0))
	if dirty:
		# Grimy oil/rust stain streak strictly proud of the mid-waist band (+5 mm clear).
		kit.block("soot", Vector3(bw * 0.42, body_h * 0.55, 0.004), place * ShipKit.at(bw * 0.14, size.y * 0.44, bd * 0.5 + 0.012), 0.92)
	# Top port nozzle + carry handle.
	kit.turned("iron", [Vector2(size.x * 0.22, 0), Vector2(size.x * 0.22, 0.03), Vector2(0, 0.03)],
		place * ShipKit.at(0, size.y, 0, Vector3(-PI * 0.5, 0, 0)), 0.42, 0.45, 10)
	kit.tube("iron", 0.008, [Vector3(-size.x * 0.34, size.y, 0), Vector3(-size.x * 0.30, size.y + 0.04, 0),
		Vector3(size.x * 0.30, size.y + 0.04, 0), Vector3(size.x * 0.34, size.y, 0)], place, false, 0.42, 0.45, 5)
	if glowing and not dirty:
		# Softly glowing fresh-media sight slits cleanly proud of the mid-waist band (+5 mm clear).
		for sx: float in [-0.26, 0.26]:
			kit.lamp(glow_tint, Vector3(bw * 0.16, body_h * 0.48, 0.004), place * ShipKit.at(sx * bw, size.y * 0.5, bd * 0.5 + 0.012), 0.18)
	kit.wear = w_by
	kit.rust = r_by
	kit.grime = g_by


## A caged portable ship lantern (like the glowing teal/amber lanterns sitting on shelves in store.jpg!).
static func lantern(kit: WornKit, place: Transform3D, height := 0.26, glow_tint := "cool") -> void:
	var r := height * 0.28
	var up := place * ShipKit.at(0, 0, 0, Vector3(-PI * 0.5, 0, 0))
	kit.turned("alloy", [Vector2(r * 1.15, 0), Vector2(r * 1.15, height * 0.14), Vector2(r, height * 0.16), Vector2(0, height * 0.16)], up, 0.45, 0.3, 12)
	kit.turned("alloy", [Vector2(r, height * 0.78), Vector2(r * 1.15, height * 0.80), Vector2(r * 1.15, height * 0.92), Vector2(r * 0.65, height), Vector2(0, height)], up, 0.45, 0.3, 12)
	kit.lamp(glow_tint, Vector3(r * 1.32, height * 0.58, r * 1.32), place * ShipKit.at(0, height * 0.47, 0), 0.42)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		kit.tube("gun", 0.007, [Vector3(cos(a) * r * 1.04, height * 0.14, sin(a) * r * 1.04),
			Vector3(cos(a) * r * 1.04, height * 0.80, sin(a) * r * 1.04)], place, false, 0.5, 0.0, 5)
	kit.tube("iron", 0.008, [Vector3(-r * 0.6, height * 0.94, 0), Vector3(-r * 0.55, height * 1.18, 0),
		Vector3(r * 0.55, height * 1.18, 0), Vector3(r * 0.6, height * 0.94, 0)], place, false, 0.42, 0.45, 5)


## A big wall-mounted spare thruster fan (matching store.jpg's hero back wall!).
## `place` is on the back wall facing out along +Z. Extends `depth` (~0.34 m) forward along +Z.
static func thruster_fan(kit: WornKit, place: Transform3D, radius := 0.42, depth := 0.32) -> void:
	# Curved radial intake/exhaust manifold tubes fanning out into the back wall (like store.jpg!).
	for i in 8:
		var a := lerpf(-0.18, PI + 0.18, float(i) / 7.0)
		var r0 := radius * 0.78
		var r1 := radius * 1.24
		var pts := PackedVector3Array([
			Vector3(cos(a) * r0, sin(a) * r0, depth * 0.32),
			Vector3(cos(a) * (r0 + (r1 - r0) * 0.62), sin(a) * (r0 + (r1 - r0) * 0.62), depth * 0.46),
			Vector3(cos(a) * r1, sin(a) * r1, 0.0),
		])
		kit.tube("umber" if i % 2 else "alloy", 0.036, pts, place, true, 0.48, 0.35, 8)
		kit.turned("gun", [Vector2(0.056, 0), Vector2(0.056, 0.025), Vector2(0.038, 0.032)],
			place * ShipKit.at(cos(a) * r1, sin(a) * r1, 0.0), 0.55, 0.0, 10)
	# Heavy circular housing shroud + dark inner rotor well.
	kit.turned("soot", [Vector2(radius * 0.84, 0.01), Vector2(radius * 0.84, depth * 0.14), Vector2(0, depth * 0.14)], place, 0.9, 0.0, 24)
	kit.turned("sand", [
		Vector2(radius * 0.84, 0.0), Vector2(radius * 1.02, 0.0), Vector2(radius * 1.06, depth * 0.25),
		Vector2(radius * 1.06, depth * 0.82), Vector2(radius * 0.98, depth), Vector2(radius * 0.82, depth),
		Vector2(radius * 0.82, depth * 0.16),
	], place, 0.52, 0.0, 24)
	# Heavy bolted front flange ring.
	for i in 12:
		var a := i * TAU / 12.0
		kit.bolt(place * ShipKit.at(cos(a) * radius * 0.92, sin(a) * radius * 0.92, depth), 0.016, 0.014)
	# 12 angled radial turbine blades.
	for i in 12:
		var a := i * TAU / 12.0
		var blade_tf := place * Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.UP, 0.46), Vector3(0, 0, depth * 0.50))
		kit.block("steel", Vector3(radius * 0.62, 0.068, 0.012), blade_tf * ShipKit.at(radius * 0.46, 0, 0), 0.4, 0.45)
	# Central brass spinner cone.
	kit.turned("brass", [
		Vector2(radius * 0.25, depth * 0.15), Vector2(radius * 0.25, depth * 0.62),
		Vector2(radius * 0.14, depth * 0.86), Vector2(0.0, depth * 0.94),
	], place, 0.38, 0.5, 16, true)


## A chunky cast-iron bench vise bolted onto a worktop (`place` Y=0 is worktop surface, +Z is front).
static func bench_vise(kit: WornKit, place: Transform3D) -> void:
	kit.turned("gun", [Vector2(0.13, 0), Vector2(0.13, 0.026), Vector2(0.105, 0.032), Vector2(0, 0.032)],
		place * ShipKit.at(0, 0, 0, Vector3(-PI * 0.5, 0, 0)), 0.55, 0.0, 12)
	kit.block("petrol", Vector3(0.14, 0.13, 0.21), place * ShipKit.at(0, 0.095, -0.02))
	# Fixed rear jaw & sliding front jaw with brushed steel jaw plates.
	kit.block("petrol", Vector3(0.19, 0.12, 0.052), place * ShipKit.at(0, 0.165, -0.07))
	kit.block("steel", Vector3(0.19, 0.062, 0.014), place * ShipKit.at(0, 0.19, -0.037), 0.38, 0.5)
	kit.block("petrol", Vector3(0.19, 0.12, 0.052), place * ShipKit.at(0, 0.165, 0.062))
	kit.block("steel", Vector3(0.19, 0.062, 0.014), place * ShipKit.at(0, 0.19, 0.029), 0.38, 0.5)
	# Leadscrew & cross T-handle sticking out in front.
	kit.tube("iron", 0.016, [Vector3(0, 0.105, 0.088), Vector3(0, 0.105, 0.155)], place, false, 0.42, 0.45, 8)
	kit.tube("steel", 0.009, [Vector3(-0.105, 0.105, 0.146), Vector3(0.105, 0.105, 0.146)], place, false, 0.38, 0.5, 6)


## A twin-wheel cast-iron bench grinder bolted to a worktop (`place` Y=0 is worktop surface, +Z is front).
static func bench_grinder(kit: WornKit, place: Transform3D) -> void:
	# Cast pedestal foot + power toggle.
	kit.block("gun", Vector3(0.24, 0.06, 0.18), place * ShipKit.at(0, 0.03, 0))
	kit.block("petrol", Vector3(0.15, 0.07, 0.14), place * ShipKit.at(0, 0.095, 0))
	kit.lamp("working", Vector3(0.022, 0.016, 0.008), place * ShipKit.at(0.05, 0.035, 0.092), 0.25)
	# Cylindrical central motor body along X.
	kit.turned("petrol", [Vector2(0.075, -0.10), Vector2(0.088, -0.08), Vector2(0.088, 0.08), Vector2(0.075, 0.10)],
		place * ShipKit.at(0, 0.18, 0, Vector3(0, PI * 0.5, 0)), 0.48, 0.0, 14)
	# Twin abrasive wheels + oxide half-guards + tool rests on both sides!
	for sx: float in [-1.0, 1.0]:
		var wx := sx * 0.155
		kit.turned("ash" if sx < 0 else "putty", [Vector2(0.018, -0.022), Vector2(0.092, -0.022), Vector2(0.092, 0.022), Vector2(0.018, 0.022)],
			place * ShipKit.at(wx, 0.18, 0, Vector3(0, PI * 0.5, 0)), 0.90, 0.0, 16)
		# Heavy oxide rear/top wheel guard hood + tool rest strictly narrower than wheel (no coplanar sides).
		kit.block("oxide", Vector3(0.058, 0.19, 0.12), place * ShipKit.at(wx, 0.20, -0.045))
		kit.block("alloy", Vector3(0.034, 0.018, 0.075), place * ShipKit.at(wx, 0.125, 0.085))


## A heavy natural-draping cable loom hanging from an iron J-hook (`hook_tf` is on the wall/rail, +Z out).
## Pinched tightly at the hook, widening into a weighted rounded teardrop belly with tight rubber
## tie-collars wrapping the vertical bundles and optional dangling brass plug connectors!
static func hanging_loom(kit: WornKit, hook_tf: Transform3D, drop := 0.62, belly_w := 0.11,
		tints: Array[String] = ["wire_red", "rubber", "wire_blue"], has_plug := true) -> void:
	# Heavy iron J-hook projecting cleanly out from the wall rail.
	kit.tube("iron", 0.011, [Vector3(0, 0, 0), Vector3(0, 0, 0.046), Vector3(0, 0.026, 0.050)], hook_tf, false, 0.42, 0.45, 6)
	var strands := tints.size()
	for k in strands:
		var spread := 1.0 + 0.16 * (k - (strands - 1) * 0.5)
		var drop_k := drop * (0.94 + 0.05 * k)
		var z_base := 0.018 + k * 0.010
		var pts := PackedVector3Array()
		var steps := 20
		for n in steps + 1:
			var a := n * TAU / steps  # 0 at top hook, PI at bottom belly.
			var t_down := (1.0 - cos(a)) * 0.5  # 0 at hook -> 1 at bottom.
			# Teardrop silhouette: narrow pinch near hook, natural sagging belly lower down!
			var pinch := pow(t_down, 0.62)
			var lx := sin(a) * belly_w * spread * (0.18 + 0.82 * pinch)
			var ly := -t_down * drop_k
			var lz := z_base + 0.006 * sin(a * 2.0) * pinch
			pts.append(Vector3(lx, ly, lz))
		kit.tube(tints[k], 0.0105, pts, hook_tf, false, 0.68, 0.0, 6)
	# Tight dark rubber zip-tie collars wrapping the left & right vertical bundle legs (never across empty space!).
	var z_mid := 0.018 + (strands - 1) * 0.005
	for frac: float in [0.22, 0.62]:
		var y_t := -drop * frac
		var pinch := pow(frac, 0.62)
		var sin_v := sqrt(maxf(0.0, 1.0 - pow(1.0 - 2.0 * frac, 2.0)))
		var x_leg := sin_v * belly_w * (0.18 + 0.82 * pinch)
		for sx: float in [-1.0, 1.0]:
			kit.block("rubber", Vector3(0.036, 0.022, 0.044), hook_tf * ShipKit.at(sx * x_leg, y_t, z_mid), 0.88)
	# Optional loose tail with a heavy brass multi-pin connector hanging off the bottom!
	if has_plug:
		var tail := PackedVector3Array([
			Vector3(belly_w * 0.55, -drop * 0.72, z_mid + 0.01),
			Vector3(belly_w * 0.36, -drop * 1.06, z_mid + 0.014),
		])
		kit.tube(tints[0], 0.011, tail, hook_tf, false, 0.68, 0.0, 6)
		kit.turned("brass", [Vector2(0.017, 0), Vector2(0.017, 0.045), Vector2(0.012, 0.052), Vector2(0, 0.052)],
			hook_tf * ShipKit.at(belly_w * 0.36, -drop * 1.06, z_mid + 0.014, Vector3(PI * 0.5, 0, 0)), 0.4, 0.5, 10)


## A floor-standing industrial drill press (`place` Y=0 is floor, +Z faces into room). Fits in 0.48 x 1.78 x 0.46 m.
static func drill_press(kit: WornKit, place: Transform3D) -> void:
	# Heavy cast base plate bolted to floor.
	kit.block("gun", Vector3(0.42, 0.065, 0.44), place * ShipKit.at(0, 0.0325, 0))
	for sx: float in [-0.16, 0.16]:
		for sz: float in [-0.17, 0.17]:
			kit.bolt(place * ShipKit.at(sx, 0.065, sz, Vector3(-PI * 0.5, 0, 0)), 0.012, 0.008)
	# Upright turned steel column.
	var col_z := -0.10
	kit.turned("steel", [Vector2(0.052, 0.06), Vector2(0.044, 0.12), Vector2(0.042, 1.54), Vector2(0.052, 1.56)],
		place * ShipKit.at(0, 0, col_z, Vector3(-PI * 0.5, 0, 0)), 0.38, 0.5, 16)
	# Adjustable slotted circular worktable at y = 0.96 with clamp collar.
	kit.block("petrol", Vector3(0.11, 0.09, 0.18), place * ShipKit.at(0, 0.92, col_z + 0.06))
	kit.turned("alloy", [Vector2(0.19, 0), Vector2(0.19, 0.032), Vector2(0, 0.032)],
		place * ShipKit.at(0, 0.965, 0.04, Vector3(-PI * 0.5, 0, 0)), 0.42, 0.45, 20)
	# Upper cast head & belt guard hood (petrol with brass belt plate).
	kit.block("petrol", Vector3(0.24, 0.22, 0.42), place * ShipKit.at(0, 1.56, 0.0))
	kit.block("oxide", Vector3(0.26, 0.11, 0.44), place * ShipKit.at(0, 1.71, 0.0))
	kit.block("gun", Vector3(0.16, 0.20, 0.16), place * ShipKit.at(0, 1.50, -0.16))  # Rear motor.
	# Chuck, spindle, and drill bit pointing down toward the table.
	kit.turned("steel", [Vector2(0.036, 0), Vector2(0.036, 0.08), Vector2(0.028, 0.14), Vector2(0.008, 0.16), Vector2(0.006, 0.28), Vector2(0, 0.29)],
		place * ShipKit.at(0, 1.45, 0.08, Vector3(PI * 0.5, 0, 0)), 0.38, 0.5, 12)
	# 3-spoke feed handwheel on the right (+X) side of the head.
	var hub := place * ShipKit.at(0.135, 1.50, 0.06)
	kit.turned("iron", [Vector2(0.034, 0), Vector2(0.034, 0.03), Vector2(0, 0.03)], hub * ShipKit.at(0, 0, 0, Vector3(0, PI * 0.5, 0)), 0.42, 0.45, 10)
	for i in 3:
		var a := i * TAU / 3.0 + 0.3
		var tip := Vector3(0.025, cos(a) * 0.17, sin(a) * 0.17)
		kit.tube("steel", 0.008, [Vector3(0.015, 0, 0), tip], hub, false, 0.4, 0.5, 6)
		kit.turned("rubber", [Vector2(0.018, 0), Vector2(0.018, 0.022), Vector2(0, 0.025)],
			hub * Transform3D(Basis(Quaternion(Vector3.BACK, tip.normalized())), tip), 0.85, 0.0, 8)
	# Power switch box & warning sticker on front.
	kit.block("gun", Vector3(0.065, 0.09, 0.04), place * ShipKit.at(-0.08, 1.48, 0.21))
	kit.lamp("working", Vector3(0.02, 0.014, 0.01), place * ShipKit.at(-0.08, 1.50, 0.232), 0.22)


## Standing rack holding long tools (prybars, sledgehammer, pipe wrenches, steel rods, spirit level).
## `place` Y=0 is floor, +Z faces out. Fits inside (width, height, depth).
static func long_tool_rack(kit: WornKit, place: Transform3D, width := 0.54, height := 1.65, depth := 0.26) -> void:
	# Steel floor drip trough + upper slotted retainer bar.
	kit.block("gun", Vector3(width, 0.08, depth), place * ShipKit.at(0, 0.04, 0))
	for sx: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.035, 1.12, 0.035), place * ShipKit.at(sx * (width * 0.5 - 0.02), 0.60, -depth * 0.36))
	kit.block("oxide", Vector3(width, 0.055, 0.045), place * ShipKit.at(0, 1.10, depth * 0.18))
	kit.block("gun", Vector3(width - 0.016, 0.04, depth * 0.6), place * ShipKit.at(0, 1.10, -depth * 0.12))
	# 6 varied long tools leaning slightly inside the rack.
	var xs: Array[float] = [-0.20, -0.12, -0.04, 0.04, 0.12, 0.20]
	var scale_x := width / 0.54
	for i in xs.size():
		var x: float = xs[i] * scale_x
		var lean := Vector3(-0.04, 0, (i % 3 - 1) * 0.025)
		match i % 4:
			0:  # Heavy prybar (oxide painted shaft + hooked steel chisel end).
				var h_bar := minf(height - 0.06, 1.48)
				kit.tube("oxide", 0.015, [Vector3(x, 0.08, 0.03), Vector3(x, h_bar - 0.14, -0.02), Vector3(x, h_bar, 0.05)], place, true, 0.55, 0.0, 6)
			1:  # Sledgehammer (sand wood handle + heavy gun iron head at top).
				var h_s := minf(height - 0.18, 1.32)
				kit.tube("sand", 0.018, [Vector3(x, 0.08, 0.02), Vector3(x, h_s, -0.02)], place, false, 0.72, 0.0, 8)
				kit.block("gun", Vector3(0.14, 0.065, 0.068), place * ShipKit.at(x, h_s - 0.02, -0.02, lean))
			2:  # Long pipe wrench (oxide handle + alloy jaw).
				var h_w := minf(height - 0.28, 1.18)
				kit.block("oxide", Vector3(0.028, h_w, 0.022), place * ShipKit.at(x, 0.08 + h_w * 0.5, 0.01, lean))
				kit.block("alloy", Vector3(0.085, 0.11, 0.034), place * ShipKit.at(x + 0.015, h_w + 0.04, 0.01, lean))
			3:  # Long brushed steel conduit/pry rod or spirit level.
				var h_r := minf(height - 0.04, 1.56)
				kit.tube("steel", 0.012, [Vector3(x, 0.08, -0.01), Vector3(x, h_r, -0.04)], place, false, 0.38, 0.5, 8)


## A pegboard tool wall mounted on `on` inside `area` (reaches <= 0.08 m off `on`).
static func tool_pegboard(kit: WornKit, on: ShipKit.Wall, area: Rect2) -> void:
	V2Panels.sheet(kit, on, area, "shell", 0.024)
	var rows := 2 if area.size.y > 0.78 else 1
	var cols := maxi(4, roundi(area.size.x / 0.19))
	for row in rows:
		var y := area.position.y + area.size.y * (0.88 if rows == 1 else (0.90 if row == 0 else 0.46))
		for i in cols:
			var x := area.position.x + (i + 0.5) * area.size.x / cols
			var hung := on.at(x, y, 0.025)
			kit.bolt(hung * ShipKit.at(0, 0.012, 0), 0.010, 0.035)
			match (i + row * 3) % 5:
				0:  # Open-end spanner.
					var l := 0.28 + 0.04 * (i % 3)
					kit.plate("steel", Vector2(0.026, l * 0.78), hung * ShipKit.at(0, -l * 0.5, 0.006), 0.010, 0.38, 0.5)
					for end: float in [0.08, 0.92]:
						kit.turned("steel", [Vector2(0.030, 0), Vector2(0.030, 0.014), Vector2(0.015, 0.014), Vector2(0.015, 0)],
							hung * ShipKit.at(0, -l * end, 0.005), 0.38, 0.5, 10)
				1:  # Hammer / mallet.
					kit.block("alloy", Vector3(0.12, 0.042, 0.034), hung * ShipKit.at(0, -0.024, 0.024))
					kit.block("sand", Vector3(0.022, 0.24, 0.018), hung * ShipKit.at(0, -0.15, 0.022))
					kit.block("rubber", Vector3(0.028, 0.09, 0.024), hung * ShipKit.at(0, -0.25, 0.022))
				2:  # Screwdriver.
					var tint: String = ["oxide", "petrol", "olive", "sand"][i % 4]
					kit.tube(tint, 0.016, [Vector3(0, 0, 0.022), Vector3(0, -0.10, 0.022)], hung, false)
					kit.tube("steel", 0.0055, [Vector3(0, -0.10, 0.022), Vector3(0, -0.28, 0.022)], hung, false, 0.38, 0.5, 6)
				3:  # Hacksaw frame.
					kit.tube("petrol", 0.008, [Vector3(-0.04, 0, 0.02), Vector3(-0.04, -0.28, 0.02), Vector3(0.04, -0.28, 0.02), Vector3(0.04, -0.03, 0.02)], hung, false)
					kit.block("steel", Vector3(0.012, 0.24, 0.004), hung * ShipKit.at(0.04, -0.16, 0.02), 0.38, 0.5)
					kit.block("oxide", Vector3(0.03, 0.09, 0.022), hung * ShipKit.at(0.02, -0.02, 0.02))
				4:  # Coiled wire / C-clamp.
					kit.tube("oxide", 0.011, [Vector3(0.04, -0.02, 0.022), Vector3(-0.04, -0.04, 0.022), Vector3(-0.04, -0.19, 0.022), Vector3(0.04, -0.19, 0.022)], hung, true)
					kit.tube("steel", 0.006, [Vector3(0.02, -0.06, 0.022), Vector3(0.02, -0.24, 0.022)], hung, false, 0.38, 0.5, 6)


## The line frame: numbered sources on the left, numbered places on the right and a few straight
## cords between them that never cross (docs/systems/information.md). Only looks. The frame fills
## `area`, and what's on it keeps to the part from `from` to `to` along it, where people can see it.
static func line_frame(kit: WornKit, on: ShipKit.Wall, area: Rect2, from: float, to: float) -> void:
	const ROWS := 8
	const CORDS: Array[Array] = [[0, 0, "wire_red"], [2, 1, "sand"], [4, 4, "wire_blue"], [5, 7, "petrol"]]
	V2Panels.sheet(kit, on, area, "gun", 0.024)
	var worn_by := kit.wear
	var rusty_by := kit.rust
	V2Panels.sheet(kit, on, area.grow(-0.05), "umber", 0.032)
	kit.wear = 0.06
	kit.rust = 0.02
	var top := area.end.y - 0.17
	var pitch := (top - area.position.y - 0.08) / ROWS
	var used := {}
	for cord in CORDS:
		used[Vector2i(0, cord[0])] = true
		used[Vector2i(1, cord[1])] = true
	for side in 2:
		var out := -1.0 if side == 0 else 1.0  # From the sockets to their numbers.
		var x := from + 0.13 if side == 0 else to - 0.13
		kit.plate("soot", Vector2(0.24, top - area.position.y - 0.07), on.at(x, (top + area.position.y + 0.07) * 0.5, 0.032), 0.006, 0.85)
		kit.stencil("SOURCES" if side == 0 else "PLACES", on.at(x, top + 0.05, 0.032), 0.042)
		for row in ROWS:
			var y := top - pitch * (row + 0.5)
			kit.plate("cream", Vector2(0.10, pitch - 0.012), on.at(x + out * 0.06, y, 0.038), 0.004, 0.6)
			kit.stencil(str(row + 1), on.at(x + out * 0.06, y, 0.042), 0.050, "ink")
			kit.turned("brass", [Vector2(0.016, 0), Vector2(0.016, 0.010), Vector2(0.009, 0.010), Vector2(0.009, 0.002), Vector2(0, 0.002)],
				on.at(x - out * 0.075, y, 0.038), 0.4, 0.5, 12)
			if used.has(Vector2i(side, row)):
				kit.lamp("working", Vector3(0.012, 0.012, 0.006), on.at(x - out * 0.025, y, 0.040), 0.25)
			else:
				kit.block("gun", Vector3(0.012, 0.012, 0.006), on.at(x - out * 0.025, y, 0.040))
	for cord in CORDS:
		var a := on.at(from + 0.205, top - pitch * (cord[0] + 0.5), 0.064)
		var b := on.at(to - 0.205, top - pitch * (cord[1] + 0.5), 0.064)
		for end: Transform3D in [a, b]:
			kit.turned("rubber", [Vector2(0.013, -0.018), Vector2(0.013, 0.010), Vector2(0.009, 0.014), Vector2(0, 0.014)], end, 0.78, 0.0, 12)
		kit.tube(cord[2], 0.009, [a.origin, b.origin], Transform3D.IDENTITY, false, 0.65, 0.0, 8)
	kit.wear = worn_by
	kit.rust = rusty_by


## Twin floor-mounted hose windlass drums with hand cranks and thick coiled fuel hoses.
## `place` Y=0 is floor, +Z faces into room. Fits inside (width, height, depth).
static func hose_windlass(kit: WornKit, place: Transform3D, width := 1.9, height := 1.6, depth := 0.52) -> void:
	# Heavy floor base beams & three A-frame side stanchions.
	kit.block("gun", Vector3(width, 0.06, depth), place * ShipKit.at(0, 0.03, 0))
	var posts := [-width * 0.46, 0.0, width * 0.46]
	for px in posts:
		kit.block("gun", Vector3(0.07, height - 0.12, 0.14), place * ShipKit.at(px, height * 0.5, 0))
		kit.block("oxide", Vector3(0.08, 0.14, 0.22), place * ShipKit.at(px, height * 0.34, 0))
		kit.block("oxide", Vector3(0.08, 0.14, 0.22), place * ShipKit.at(px, height * 0.74, 0))
	# Top header bar with warning stripes & name plate.
	kit.block("gun", Vector3(width, 0.09, 0.18), place * ShipKit.at(0, height - 0.045, 0))
	kit.hazard(Vector2(width - 0.14, 0.05), place * ShipKit.at(0, height - 0.045, 0.092))
	# Four big wound fuel hose drums (2 bays x 2 tiers).
	var drum_w := width * 0.41
	var drum_r := minf(depth * 0.44, 0.22)
	var wire_tints: Array[String] = ["rubber", "vinyl", "wire_red", "rubber"]
	var idx := 0
	for bx: float in [-width * 0.23, width * 0.23]:
		for by: float in [height * 0.34, height * 0.74]:
			cable_drum(kit, place * ShipKit.at(bx, by - drum_r, 0), drum_r, drum_w, wire_tints[idx], "gun", true)
			# Brass coupling nozzle clamped upright cleanly inside the windlass depth.
			kit.turned("brass", [Vector2(0.026, 0), Vector2(0.026, 0.09), Vector2(0.018, 0.12), Vector2(0, 0.12)],
				place * ShipKit.at(bx + drum_w * 0.34, by - 0.06, drum_r - 0.04, Vector3(-PI * 0.5, 0, 0)), 0.4, 0.5, 10)
			idx += 1
	# Hand cranks on outer stanchions.
	for sx: float in [-1.0, 1.0]:
		var cx := sx * (width * 0.49)
		kit.tube("iron", 0.014, [Vector3(cx, height * 0.34, 0), Vector3(cx + sx * 0.03, height * 0.34, 0),
			Vector3(cx + sx * 0.03, height * 0.34 + 0.16, 0.08)], place, false, 0.42, 0.45, 6)


## Retro rounded-corner pantry cold box strictly inside `block` (built with SoftParts.rounded_box).
static func cold_box(kit: WornKit, block: GrayBlock, front_turn := 0.0) -> void:
	var across := absf(sin(front_turn)) > 0.5
	var w: float = block.size.z if across else block.size.x
	var h: float = block.size.y
	var d: float = block.size.x if across else block.size.z
	var on := block.transform * Transform3D(Basis(Vector3.UP, front_turn), Vector3.DOWN * h * 0.5)
	var foot_h := 0.07
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.turned("rubber", [Vector2(0.04, 0), Vector2(0.04, 0.018), Vector2(0.032, foot_h)],
				on * ShipKit.at(sx * (w * 0.5 - 0.10), 0, sz * (d * 0.5 - 0.10), Vector3(-PI * 0.5, 0, 0)), 0.85, 0.0, 10)
	var body_h := h - foot_h - 0.01
	var body_d := d - 0.11
	var body_z := -d * 0.5 + body_d * 0.5 + 0.005
	var w_by := kit.wear
	kit.wear = 0.32
	# Softly rounded retro cream body.
	SoftParts.rounded_box(kit, "cream", Vector3(w - 0.012, body_h, body_d), 0.11,
		on * ShipKit.at(0, foot_h + body_h * 0.5, body_z), 0.42, 0.0, 3, Vector3(0.010, 0.030, 0.008))
	var front_z := body_z + body_d * 0.5
	# Dark rubber perimeter seal.
	SoftParts.rounded_box(kit, "rubber", Vector3(w - 0.06, body_h - 0.10, 0.028), 0.06,
		on * ShipKit.at(0, foot_h + body_h * 0.5 - 0.01, front_z + 0.004), 0.88, 0.0, 2)
	# Two rounded bulging doors (upper freezer, lower main chiller).
	var door_d := 0.068
	var door_z := front_z + door_d * 0.5 + 0.002
	var lower_h := body_h * 0.58
	var upper_h := body_h * 0.32
	var lower_y := foot_h + 0.05 + lower_h * 0.5
	var upper_y := foot_h + 0.05 + lower_h + 0.028 + upper_h * 0.5
	SoftParts.rounded_box(kit, "cream", Vector3(w - 0.032, lower_h, door_d), 0.065,
		on * ShipKit.at(0, lower_y, door_z), 0.40, 0.0, 3, Vector3(0.006, 0.006, 0.018))
	SoftParts.rounded_box(kit, "olive", Vector3(w - 0.032, upper_h, door_d), 0.065,
		on * ShipKit.at(0, upper_y, door_z), 0.42, 0.0, 3, Vector3(0.006, 0.006, 0.018))
	# Heavy cast-alloy latch bars & hinges (strictly proud of the +0.018 rounded door crown!).
	var face_z := door_z + door_d * 0.5 + 0.020
	for hy: float in [lower_y + lower_h * 0.20, upper_y - upper_h * 0.10]:
		var hx := -w * 0.34
		kit.block("alloy", Vector3(0.044, 0.22, 0.026), on * ShipKit.at(hx, hy, face_z + 0.012), 0.42, 0.45)
		kit.block("gun", Vector3(0.050, 0.046, 0.022), on * ShipKit.at(hx, hy + 0.078, face_z - 0.004))
		kit.block("gun", Vector3(0.050, 0.046, 0.022), on * ShipKit.at(hx, hy - 0.078, face_z - 0.004))
	# Temperature dial, glowing cool status lamp, crew fridge note, and badge cleanly proud of the crown!
	kit.dial(0.052, on * ShipKit.at(w * 0.22, upper_y + 0.03, face_z - 0.006), 0.22)
	kit.lamp("cool", Vector3(0.048, 0.018, 0.010), on * ShipKit.at(w * 0.22, upper_y - 0.09, face_z - 0.002), 0.28)
	kit.name_plate("COLD BOX", on * ShipKit.at(0.0, lower_y + lower_h * 0.28, face_z), minf(0.46, w * 0.55), "petrol")
	kit.sticker(Vector2(0.24, 0.13), on * ShipKit.at(0.14, lower_y - 0.04, face_z), "paper", "lunch, Burp")
	kit.wear = w_by


## A spare fuel gas cell standing on `place` (Y=0 is bottom), with brass end rings and a
## separate MeshInstance3D cylinder in the ship's dulled pink (matching gas_tank_v2.gd).
static func gas_cell(kit: WornKit, parent: Node3D, place: Transform3D, radius := 0.14, height := 1.15, fill := 0.82) -> void:
	var up := place * ShipKit.at(0, 0, 0, Vector3(-PI * 0.5, 0, 0))
	# Heavy floor cradle foot + top cap + brass rings.
	kit.turned("gun", [Vector2(radius * 1.16, 0), Vector2(radius * 1.16, 0.06), Vector2(radius * 1.04, 0.09), Vector2(0, 0.09)], up, 0.55, 0.0, 20)
	kit.turned("brass", [Vector2(radius * 1.08, 0.08), Vector2(radius * 1.12, 0.10), Vector2(radius * 1.12, 0.16), Vector2(radius * 0.98, 0.18)], up, 0.4, 0.48, 20)
	kit.turned("brass", [Vector2(radius * 0.98, height - 0.18), Vector2(radius * 1.12, height - 0.16), Vector2(radius * 1.12, height - 0.10), Vector2(radius * 1.08, height - 0.08)], up, 0.4, 0.48, 20)
	kit.turned("gun", [Vector2(radius * 1.14, height - 0.08), Vector2(radius * 1.14, height - 0.02), Vector2(radius * 0.55, height), Vector2(0, height)], up, 0.55, 0.0, 20)
	# Vertical protective guard ribs around the glass tube.
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		kit.tube("iron", 0.008, [Vector3(cos(a) * (radius + 0.015), 0.12, sin(a) * (radius + 0.015)),
			Vector3(cos(a) * (radius + 0.015), height - 0.12, sin(a) * (radius + 0.015))], place, false, 0.42, 0.45, 5)
	# Dulled-pink glowing fuel column + subtle tinted glass cylinder.
	var tube_lo := 0.16
	var tube_hi := height - 0.16
	var gas_h := (tube_hi - tube_lo) * clampf(fill, 0.15, 0.95)
	if _gas_mat == null:
		_gas_mat = ShaderMaterial.new()
		_gas_mat.shader = GAS_GLOW
		var pink := ShipKit.color("fuel")
		_gas_mat.set_shader_parameter("dark", pink.darkened(0.45))
		_gas_mat.set_shader_parameter("light", pink.darkened(0.08))
	if _glass_mat == null:
		_glass_mat = StandardMaterial3D.new()
		_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass_mat.albedo_color = ShipKit.color("fuel").darkened(0.55)
		_glass_mat.albedo_color.a = 0.20
		_glass_mat.roughness = 0.22
		_glass_mat.metallic = 0.18
	var gas_mesh := CylinderMesh.new()
	gas_mesh.top_radius = radius * 0.86
	gas_mesh.bottom_radius = radius * 0.86
	gas_mesh.height = gas_h
	gas_mesh.radial_segments = 20
	gas_mesh.rings = 1
	var gas_node := MeshInstance3D.new()
	gas_node.name = "SpareGas"
	gas_node.mesh = gas_mesh
	gas_node.transform = place * ShipKit.at(0, tube_lo + gas_h * 0.5, 0)
	gas_node.material_override = _gas_mat
	gas_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(gas_node)
	var glass_mesh := CylinderMesh.new()
	glass_mesh.top_radius = radius
	glass_mesh.bottom_radius = radius
	glass_mesh.height = tube_hi - tube_lo
	glass_mesh.radial_segments = 20
	glass_mesh.rings = 1
	glass_mesh.cap_top = false
	glass_mesh.cap_bottom = false
	var glass_node := MeshInstance3D.new()
	glass_node.name = "SpareGasGlass"
	glass_node.mesh = glass_mesh
	glass_node.transform = place * ShipKit.at(0, (tube_lo + tube_hi) * 0.5, 0)
	glass_node.material_override = _glass_mat
	glass_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(glass_node)


## Fills a shelf cell with an irregular, non-repeating mix of boxes, tins, bottles, coils, and occasional lantern.
static func populate_general_cell(kit: WornKit, cell: Dictionary, seed: int, lantern_chance := 0.18) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var w: float = cell.width
	var d: float = cell.depth
	var h: float = cell.height
	var p: Transform3D = cell.place
	var x := -w * 0.5 + 0.025
	var last_kind := -1
	var last_tint := ""
	var labels: Array[String] = ["BOLTS", "SEALS", "RELAYS", "GASKETS", "SPARES", "O-RINGS", "VALVES", "PINS"]
	var placed_lantern := false
	while x < w * 0.5 - 0.11:
		var remain := w * 0.5 - 0.025 - x
		var kind := rng.randi() % 5
		if kind == last_kind:
			kind = (kind + 1) % 5
		if kind == 4 and (placed_lantern or rng.randf() > lantern_chance or remain < 0.18):
			kind = (kind + 1) % 4
		var tint := PROP_TINTS[rng.randi() % PROP_TINTS.size()]
		if tint == last_tint:
			tint = PROP_TINTS[(PROP_TINTS.find(tint) + 2) % PROP_TINTS.size()]
		var yaw := rng.randf_range(-0.18, 0.18)
		var z_j := rng.randf_range(-0.025, 0.025)
		match kind:
			0:  # Box or parts bin.
				var bw := minf(remain, rng.randf_range(0.18, 0.34))
				var bh := minf(h - 0.03, rng.randf_range(0.15, 0.28))
				var bd := minf(d - 0.05, rng.randf_range(0.22, 0.34))
				box(kit, p * ShipKit.at(x + bw * 0.5, 0, z_j, Vector3(0, yaw * 0.5, 0)),
					Vector3(bw - 0.015, bh, bd), tint, rng.randi() % 3, labels[rng.randi() % labels.size()])
				x += bw + rng.randf_range(0.02, 0.05)
			1:  # Pair or cluster of tins.
				var r := rng.randf_range(0.048, 0.068)
				var span := minf(remain, r * 4.4)
				if span < r * 2.1:
					break
				var count := 2 if span >= r * 4.1 else 1
				for k in count:
					var th := minf(h - 0.03, rng.randf_range(0.14, 0.25))
					var t2 := tint if k == 0 else PROP_TINTS[(PROP_TINTS.find(tint) + 3) % PROP_TINTS.size()]
					tin(kit, p * ShipKit.at(x + r + k * (r * 2.15), 0, z_j + (0.025 if k == 1 else -0.02)), r, th, t2)
				x += count * (r * 2.15) + rng.randf_range(0.02, 0.05)
			2:  # Stacked coils of hose/wire.
				var r := minf(minf(remain * 0.46, d * 0.42), rng.randf_range(0.095, 0.13))
				if r < 0.075:
					break
				var turns := mini(4, maxi(2, floori((h - 0.04) / 0.044)))
				hose_coil(kit, p * ShipKit.at(x + r + 0.01, 0, z_j), r, turns, 0.020,
					["rubber", "wire_red" if rng.randi() % 2 else "wire_blue", "wire_brown"])
				x += r * 2.0 + rng.randf_range(0.03, 0.06)
			3:  # Small spare bottle + tin combo.
				var r := rng.randf_range(0.052, 0.066)
				if remain < r * 2.2:
					break
				var bh := minf(h - 0.03, rng.randf_range(0.24, 0.34))
				bottle_air(kit, p * ShipKit.at(x + r + 0.01, 0, z_j, Vector3(0, yaw, 0)), r, bh,
					"navy" if rng.randi() % 2 else "petrol", false)
				x += r * 2.0 + rng.randf_range(0.03, 0.06)
			4:  # Glowing caged work lantern (store.jpg signature detail!).
				var lh := minf(h - 0.05, 0.25)
				lantern(kit, p * ShipKit.at(x + 0.09, 0, z_j + 0.02, Vector3(0, yaw, 0)), lh, "cool" if rng.randi() % 2 else "amber")
				placed_lantern = true
				x += 0.20
		last_kind = kind
		last_tint = tint
