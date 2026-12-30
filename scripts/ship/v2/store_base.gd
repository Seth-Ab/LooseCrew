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
## the grab rail and normal panels elsewhere.
func _dress_door_wall(kit: WornKit, side: String, from: float, to: float, low: float, top: float,
		flat_zones: Array[Vector2], panel_design := "steel", paint := DEFAULT_PAINT) -> void:
	var at := wall_at(side)
	var taken := door_spans(side)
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
		var clamped := Vector2(maxf(from, fz.x), minf(to, fz.y))
		if clamped.y - clamped.x > 0.04:
			var w := flat_wall(side, at, clamped.x, clamped.y, low, top)
			flat_plates(kit, w, [paint.lower, paint.header], 0.75)


## Dresses a non-doorway wall with panels below a ceiling slope of `cut` m (or full height if cut <= 0).
func _dress_plain_wall(kit: WornKit, side: String, from: float, to: float, low: float, top: float,
		cut := 0.0, bays := 2, designs: Array[String] = ["steel", "ribbed"],
		slope_details: Array[String] = ["plain", "gauges"], paint := DEFAULT_PAINT, seed := 1) -> void:
	var at := wall_at(side)
	var wall_top := top - cut
	var step := (to - from) / maxi(1, bays)
	for i in bays:
		var a := from + i * step
		var b := a + step
		var w := flat_wall(side, at, a, b, low, wall_top)
		V2Panels.bay(kit, w, designs[i % designs.size()], paint)
		if cut > 0.05:
			var full := flat_wall(side, at, a, b, low, top)
			var st: String = ["putty", "bone", "ash"][(i + seed) % 3]
			StoreParts.slope_bay(kit, full, cut, st, slope_details[i % slope_details.size()], seed + i * 3)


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
	# Corner rib covering the sloped seam between end wall and leaning port wall.
	var p0 := Vector3(x0, bend, z) + (out + Vector3.RIGHT).normalized() * 0.025
	var p1 := Vector3(x0 + lean, top, z) + (out + Vector3.RIGHT).normalized() * 0.025
	kit.tube("gun", 0.030, [p0, p1], Transform3D.IDENTITY, false, 0.55, 0.0, 8)


## Heavy gun-gray ceiling rib beam running across the room between two X coordinates (or Z),
## with bolted vertical legs running down walls that don't have a doorway there.
func _ceiling_beam(kit: WornKit, from: Vector3, to: Vector3, drop := 0.08, width := 0.16) -> void:
	var dir := from.direction_to(to)
	var span := from.distance_to(to)
	var side := Vector3.UP.cross(dir).normalized()
	var mid := (from + to) * 0.5 - Vector3.UP * (drop * 0.5)
	kit.block("gun", Vector3(width, drop, span), Transform3D(Basis(side, Vector3.UP, dir), mid))
	kit.block("alloy", Vector3(width * 0.62, 0.018, span - 0.04), Transform3D(Basis(side, Vector3.UP, dir), mid - Vector3.UP * (drop * 0.5 + 0.009)))
