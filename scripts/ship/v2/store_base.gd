extends WornRoom
## Base class for the seven store rooms of the Jerry-Rig v2 (parts, tools, air, filters, gas,
## pantry, cables). Handles solid relief GrayBlocks added before V2Room builds, rectangular
## and angled/leaning shells, angled ceiling slopes, stepped structural ribs, sills, overhead
## pipes, doorways, and alarm lenses.

const StoreParts := preload("res://scripts/ship/v2/store_parts.gd")
const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")

const DEFAULT_PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "oxide"}
const WARM_PAINT := {"main": "bone", "lower": "sand", "kick": "umber", "header": "putty", "accent": "oxide"}
const CEILING_TINTS: Array[String] = ["ash", "putty", "umber", "gun"]
## Depth of the 45-degree upper wall-ceiling slopes in rectangular stores.
const STORE_SLOPE := 0.44


func _ready() -> void:
	_setup_solids()
	super()


## Override in subclasses to add solid GrayBlocks (drawn = false) before V2Room/V2Rails run.
func _setup_solids() -> void:
	pass


## Adds an invisible solid GrayBlock for deep architecture/furniture (> 0.12 m into the room).
func _add_solid(title: String, size: Vector3, at: Vector3, rot := Vector3.ZERO, shape := "box") -> GrayBlock:
	var b := GrayBlock.new()
	b.name = title
	b.shape = shape
	b.size = size
	b.position = at
	b.rotation = rot
	b.drawn = false
	add_child(b, true)
	return b


## Adds a solid 45-degree bevel block in the upper corner of a straight wall so deep ceiling
## slopes (and their panels, gauges, and 8 cm structural ribs) stay within 1 cm of solid collision.
func _add_slope_solid(title: String, side: String, at_coord: float, from: float, to: float, top_y: float, cut: float) -> void:
	var length := to - from
	if length < 0.05:
		return
	var mid := (from + to) * 0.5
	var diag := cut * sqrt(2.0) + 0.06
	var extra := 0.078  # Covers V2Panels (0.047 m), gauges (0.062 m), and frame() ribs (0.08 m).
	var thick := cut * 0.7071 + extra
	var inset := cut * 0.5 - (cut * 0.7071 - extra) * 0.5 * 0.7071
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO
	var sz := Vector3.ZERO
	match side:
		"port":
			pos = Vector3(at_coord + inset, top_y - inset, mid)
			rot = Vector3(0, 0, -PI * 0.25)
			sz = Vector3(thick, diag, length)
		"starboard":
			pos = Vector3(at_coord - inset, top_y - inset, mid)
			rot = Vector3(0, 0, PI * 0.25)
			sz = Vector3(thick, diag, length)
		"fore":
			pos = Vector3(mid, top_y - inset, at_coord + inset)
			rot = Vector3(PI * 0.25, 0, 0)
			sz = Vector3(length, diag, thick)
		"aft":
			pos = Vector3(mid, top_y - inset, at_coord - inset)
			rot = Vector3(-PI * 0.25, 0, 0)
			sz = Vector3(length, diag, thick)
	_add_solid(title, sz, pos, rot)


## Adds a built WornKit mesh with shadows disabled (the undrawn Shell casts wall shadows).
func _add_still(kit: WornKit, title: String) -> MeshInstance3D:
	var mesh := kit.build(title)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	return mesh


## Builds a doorway sill for every framed doorway in this room.
func _dress_sills(kit: WornKit) -> void:
	var low := V2Layout.floor_y(room)
	for door in V2Layout.doorways(room):
		if door.open:
			continue
		var into := Vector3.ZERO
		for wall in wall_count():
			var on := to_wall(wall, door.at, low)
			if absf(on.y + V2Layout.HALF_WALL) < 0.02 and on.x > 0.0 and on.x < wall_length(wall):
				into = Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)
		var at := Vector3(door.at.x, low, door.at.y) + into * V2Layout.HALF_WALL
		var place := Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), at)
		StoreParts.sill(kit, place, door.width)


## Dresses the wall containing this room's doorway, keeping flat plates beside the doorway for
## the grab rail (automatically clipped outside doorway frames!) and normal panels elsewhere.
func _dress_door_wall(kit: WornKit, side: String, from: float, to: float, low: float, top: float,
		flat_zones: Array[Vector2], panel_design := "steel", paint := DEFAULT_PAINT) -> void:
	var at := wall_at(side)
	var doors := door_spans(side)
	var taken := doors.duplicate()
	for fz in flat_zones:
		taken.append(fz)
	var free := between(from, to, taken)
	for span in free:
		var w := flat_wall(side, at, span.x, span.y, low, top)
		if w.length < 0.65:
			flat_plates(kit, w, [paint.lower, paint.header], 0.8)
		else:
			V2Panels.bay(kit, w, panel_design, paint)
	for fz in flat_zones:
		for clean in between(maxf(from, fz.x), minf(to, fz.y), doors.duplicate()):
			if clean.y - clean.x > 0.04:
				var w := flat_wall(side, at, clean.x, clean.y, low, top)
				flat_plates(kit, w, [paint.lower, paint.header], 0.75)


## Dresses a non-doorway wall with panels below a ceiling slope of `cut` m (or full height if cut <= 0).
## `rib_coords` splits panels and slopes cleanly around gun-gray frame() ribs (zero rib/panel overlap).
## `corner_inset` trims ends from perpendicular walls so kick plates and moulded rims never intersect.
func _dress_plain_wall(kit: WornKit, side: String, from: float, to: float, low: float, top: float,
		cut := 0.0, bays := 2, designs: Array[String] = ["steel", "ribbed"],
		slope_details: Array[String] = ["plain", "gauges"], paint := DEFAULT_PAINT, seed := 1,
		rib_coords: Array[float] = [], corner_inset := 0.0) -> void:
	var at := wall_at(side)
	var wall_top := top - cut
	if corner_inset > 0.005:
		backing(kit, flat_wall(side, at, from, from + corner_inset, low, top))
		backing(kit, flat_wall(side, at, to - corner_inset, to, low, top))
	var start := from + corner_inset
	var finish := to - corner_inset
	var taken: Array[Vector2] = []
	var hr := BANDS[0].x * 0.5
	for r in rib_coords:
		taken.append(Vector2(r - hr, r + hr))
		backing(kit, flat_wall(side, at, maxf(from, r - hr), minf(to, r + hr), low, top))
	var segments := between(start, finish, taken)
	var seg_idx := 0
	for seg in segments:
		var sub_bays := 1 if not rib_coords.is_empty() else bays
		var step := (seg.y - seg.x) / maxi(1, sub_bays)
		for i in sub_bays:
			var a := seg.x + i * step
			var b := a + step
			var w := flat_wall(side, at, a, b, low, wall_top)
			V2Panels.bay(kit, w, designs[seg_idx % designs.size()], paint)
			if cut > 0.05:
				# Extend outer slope ends to the full wall bounds so no corner ceiling sliver opens up.
				var sa := from if seg_idx == 0 and i == 0 else a
				var sb := to if seg_idx == segments.size() * sub_bays - 1 else b
				var full := flat_wall(side, at, sa, sb, low, top)
				var st: String = ["putty", "bone", "ash"][(seg_idx + seed) % 3]
				StoreParts.slope_bay(kit, full, cut, st, slope_details[seg_idx % slope_details.size()], seed + seg_idx * 3)
			seg_idx += 1


## Flat bolted ceiling sheets (24 mm thick) so structural frames (50 mm) and caged ceiling lamps
## (42 mm housing) sit cleanly proud with zero coplanar overlap.
func _flat_ceiling(kit: WornKit, area: Rect2, y: float, tints: Array[String], cell_size := Vector2(1.4, 1.4)) -> void:
	if area.size.x < 0.04 or area.size.y < 0.04:
		return
	var cw := ceiling_wall(area, y)
	backing(kit, cw)
	var nx := maxi(1, roundi(area.size.x / cell_size.x))
	var nz := maxi(1, roundi(area.size.y / cell_size.y))
	var dx := area.size.x / nx
	var dz := area.size.y / nz
	var idx := 0
	for j in nz:
		for i in nx:
			var sub := ceiling_wall(Rect2(area.position.x + i * dx, area.position.y + j * dz, dx, dz), y)
			V2Panels.sheet(kit, sub, Rect2(0, 0, sub.length, sub.height), tints[idx % tints.size()], 0.024, false)
			idx += 1


## Dresses a wall on the crew deck whose outer port wall leans in above y = 6.1 (pantry & cables).
## `low` is 3.5, `bend` is 6.1, `top` is 7.0. Handles the trapezoidal end walls cleanly with zero holes!
func _dress_crew_outer_wall(kit: WornKit, area: Rect2, low: float, bend: float, top: float,
		paint := DEFAULT_PAINT, slope_tint := "putty") -> void:
	var port_x := area.position.x
	var z0 := area.position.y
	var z1 := area.end.y
	# Upright lower part (3.5..6.1).
	var upright := flat_wall("port", port_x, z0, z1, low, bend)
	V2Panels.bay(kit, upright, "steel", paint)
	# Leaning upper hull wall (6.1..7.0, x goes from port_x to port_x + (top - bend)).
	var lean := top - bend
	var out := Vector3(1.0, -1.0, 0.0).normalized()
	var a := Vector3(port_x, bend, z1)
	var b := Vector3(port_x, bend, z0)
	var c := Vector3(port_x + lean, top, z0)
	var d := Vector3(port_x + lean, top, z1)
	piece(kit, "soot", [a - out * 0.012, b - out * 0.012, c - out * 0.012, d - out * 0.012], out, 0.008, 0.0)
	var m_bot := a.lerp(b, 0.5)
	var m_top := d.lerp(c, 0.5)
	var halves: Array[PackedVector3Array] = [
		PackedVector3Array([a, m_bot, m_top, d]),
		PackedVector3Array([m_bot, b, c, m_top]),
	]
	for i in 2:
		var part := halves[i]
		var t: String = slope_tint if i == 0 else String(paint.main)
		piece(kit, t, part, out, V2Panels.DEPTH)
		var raised := PackedVector3Array()
		for pt in part:
			raised.append(pt + out * V2Panels.DEPTH)
		piece(kit, t, raised, out, 0.010, 0.24)
	# Trim tubes at bend and ceiling edge.
	kit.tube("gun", 0.026, [a + Vector3(0.02, -0.008, 0), b + Vector3(0.02, -0.008, 0)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	kit.tube("gun", 0.024, [d + Vector3(0.018, -0.018, 0), c + Vector3(0.018, -0.018, 0)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)


## Covers the upper-port trapezoidal slice of a crew-deck fore or aft wall (y from bend to top)
## where the outer port wall leans in from x = port_x to x = port_x + (top - bend).
func _dress_crew_end_wall_upper(kit: WornKit, side: String, area: Rect2, bend: float, top: float, tint := "ash") -> void:
	var z := area.position.y if side == "fore" else area.end.y
	var out := Vector3.BACK if side == "fore" else Vector3.FORWARD
	var x0 := area.position.x
	var x1 := area.end.x
	var lean := top - bend
	var corners := PackedVector3Array([
		Vector3(x0, bend, z), Vector3(x1, bend, z),
		Vector3(x1, top, z), Vector3(x0 + lean, top, z),
	])
	if side == "aft":
		corners.reverse()
	var back_c := PackedVector3Array()
	for pt in corners:
		back_c.append(pt - out * 0.012)
	piece(kit, "soot", back_c, out, 0.008, 0.0)
	piece(kit, tint, corners, out, 0.028, WornKit.GAP)
	# Horizontal gun-gray seam strip sealing the y=bend transition cleanly (zero hole between lower & upper wall).
	kit.tube("gun", 0.022, [Vector3(x0 + 0.02, bend, z) + out * 0.022, Vector3(x1 - 0.02, bend, z) + out * 0.022], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	# Corner rib covering the sloped seam between end wall and leaning port wall.
	var p0 := Vector3(x0, bend, z) + (out + Vector3.RIGHT).normalized() * 0.025
	var p1 := Vector3(x0 + lean, top, z) + (out + Vector3.RIGHT).normalized() * 0.025
	kit.tube("gun", 0.030, [p0, p1], Transform3D.IDENTITY, false, 0.55, 0.0, 8)


## Gun-gray vertical bulkhead corner post sealing the 6 cm corner_inset seam cleanly without
## sharing any plane with adjacent wall panels, backings, deck plates, or upper ceiling slopes.
func _corner_post(kit: WornKit, x_wall: float, x_in: float, z_wall: float, z_in: float, y0: float, y1: float) -> void:
	var x_a := x_wall - x_in * 0.006
	var x_b := x_wall + x_in * 0.061
	var z_a := z_wall - z_in * 0.006
	var z_b := z_wall + z_in * 0.062
	var sz := Vector3(absf(x_b - x_a), (y1 - y0) + 0.012, absf(z_b - z_a))
	var mid := Vector3((x_a + x_b) * 0.5, (y0 + y1) * 0.5, (z_a + z_b) * 0.5)
	kit.block("gun", sz, ShipKit.at(mid.x, mid.y, mid.z))


## Heavy gun-gray ceiling rib beam running across the room between two X coordinates (or Z),
## with bolted vertical legs running down walls that don't have a doorway there.
func _ceiling_beam(kit: WornKit, from: Vector3, to: Vector3, drop := 0.08, width := 0.16) -> void:
	var dir := from.direction_to(to)
	var span := from.distance_to(to)
	var side := Vector3.UP.cross(dir).normalized()
	var mid := (from + to) * 0.5 - Vector3.UP * (drop * 0.5)
	kit.block("gun", Vector3(width, drop, span), Transform3D(Basis(side, Vector3.UP, dir), mid))
	kit.block("alloy", Vector3(width * 0.62, 0.018, span - 0.04), Transform3D(Basis(side, Vector3.UP, dir), mid - Vector3.UP * (drop * 0.5 + 0.009)))
