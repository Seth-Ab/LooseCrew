extends WornRoom
## The crew deck's mess and rec hall, where everybody starts (docs/PLAN.md, V2, 4F): the long
## table and the galley to port, couches round a small projection of a ship to starboard, two
## arcade machines that are out of order, windows with the bridge's sky on both sides, strings
## of lamps somebody hung by hand, and something of the crew's in every corner. Compare it with mess.jpg in docs/design/jerry-rig-v2/img/
## (tools/ship_shots.sh --world=jerry_rig_v2 --views=mess).
##
## Its sides are three walls each that bend with the hull, and from V2Layout's `crew_deck_above`
## on they lean in as far as they go up. Slopes over the walls fore and aft do the same, and
## meet the leaning sides cleanly along four corner creases covered by corner ribs.
##
## What's solid is the layout's shell and the GrayBlocks in the scene, which this draws over.
## Only the projection hangs free in the room: it's light.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")

const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"}
const CEILING_TINTS: Array[String] = ["ash", "putty", "ash", "gun"]
const SLOPE_TINTS: Array[String] = ["putty", "bone", "putty", "ash"]
## What's over the rail along both long walls, from port to starboard.
const FORE := ["steel", "bone"]
const AFT := ["moulded", "moulded", "steel", "patched"]
## The three outer walls of each side, from the bow: a design of V2Panels, "window" or "jars".
const OUTER := {"port": ["window", "window", "jars"], "starboard": ["window", "window", "pipes"]}
const SIDE_WINDOW := 0.13  # How wide a window's frame is.
const WALL := 2.6  # Up to the slopes.
const SLOPES := {"fore": ["plain", "vent", "ribbed", "plain", "vent"], "aft": ["plain", "plain", "vent", "plain", "plain", "ribbed", "vent"]}
## Lamps in the ceiling (x, z), beside the beams.
const LAMPS: Array[Vector2] = [Vector2(0, -12.7), Vector2(4.4, -12.7)]
## The strings of small lamps, from hook to hook (x, z), and how low each hangs between two.
const STRINGS := [
	[[Vector2(-6.0, -14.2), Vector2(-3.9, -14.9), Vector2(-1.3, -13.95), Vector2(1.9, -14.85), Vector2(4.1, -14.0), Vector2(6.0, -14.35)], [0.17, 0.27, 0.36, 0.15, 0.22]],
	[[Vector2(-7.5, -10.9), Vector2(-5.6, -11.9), Vector2(-2.3, -10.45), Vector2(0.8, -11.45), Vector2(2.7, -10.35), Vector2(6.1, -11.2), Vector2(7.6, -10.6)], [0.19, 0.38, 0.3, 0.14, 0.34, 0.12]],
	[[Vector2(-1.3, -13.95), Vector2(0.8, -11.45), Vector2(2.6, -13.3), Vector2(6.1, -11.2)], [0.24, 0.2, 0.37]]]
const HOOK := 0.1  # Under the ceiling, also of a beam.
const BULBS := Vector2(0.34, 0.6)
const BULB := 0.034
const DECK := 6.2  # Whole deck plates to both sides of the middle, up to here.
const JARS: Array[String] = ["olive", "sand", "oxide", "petrol", "sand", "oxide", "olive", "cream", "petrol", "oxide"]
const TURN := 0.12  # The projection's, in radians a second.

var _low := 0.0
var _top := 0.0
var _bend := 0.0  # Where the outer walls start to lean.
var _area: Rect2
var _projection: Node3D


func _dress() -> void:
	_area = inner()
	_low = V2Layout.floor_y(room)
	_top = V2Layout.top_y(room)
	_bend = V2Layout.data.lean.crew_deck_above
	var kit := WornKit.new(226)
	kit.handles = false
	kit.tidy()
	for wall in wall_count():
		if _leans(wall):
			_outer(kit, wall)
	_long_walls(kit)
	_ceiling(kit)
	_deck(kit)
	_dress_doorways(kit, WALL)
	var walls := kit.build("Dressing")
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(walls)
	var things := WornKit.new(227)
	things.handles = false
	things.tidy()
	_table(things)
	_galley(things)
	_couches(things)
	_low_table(things)
	_arcade(things, get_node("Arcade1"), "oxide", "COMET")
	_arcade(things, get_node("Arcade2"), "navy", "ORE RUN")
	_fridge(things)
	_corner_chest(things)
	_bookcase(things)
	_cupboard(things)
	_jukebox(things)
	_plant(things)
	_on_table(things)
	_on_walls(things)
	var furniture := things.build("Furniture")
	furniture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(furniture)
	_strings()
	_project()
	_alarm_lenses()


func _process(delta: float) -> void:
	_projection.rotate_y(TURN * delta)


# --- Walls -----------------------------------------------------------------------------------

## Where a wall's face starts at a height.
func _at(wall: int, y: float) -> Vector3:
	var at := _corner(wall, y, false)
	return Vector3(at.x, y, at.y)


func _into(wall: int) -> Vector3:
	return Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)


## The room's outline at a height, just inside its walls.
func _outline_at(y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for wall in wall_count():
		out.append(_corner(wall, y, false))
	return out


## An outer wall's upright part.
func _upright(wall: int) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	var into := _into(wall)
	var x := Vector3.UP.cross(into)
	var a := _at(wall, _low)
	var b := _at(wall + 1, _low)
	out.frame = Transform3D(Basis(x, Vector3.UP, into), a if a.dot(x) < b.dot(x) else b)
	out.length = a.distance_to(b)
	out.height = _bend - _low
	return out


## Which of the three on its side a wall is, from the bow.
func _from_bow(wall: int) -> int:
	var number := 0
	for other in wall_count():
		if _leans(other) and signf(_into(other).x) == signf(_into(wall).x) and _at(other, _low).z + _at(other + 1, _low).z < _at(wall, _low).z + _at(wall + 1, _low).z:
			number += 1
	return number


func _outer(kit: WornKit, wall: int) -> void:
	var on := _upright(wall)
	var design: String = OUTER["port" if on.frame.origin.x < 0.0 else "starboard"][_from_bow(wall)]
	match design:
		"window":
			for window: Dictionary in windows:
				if _is_on(wall, Vector2(window.x, window.z)):
					_window(kit, on, window)
		"jars":
			V2Panels.bay(kit, on, "plain", PAINT)
			_jars(kit, on)
			# Centered over the jar shelves (clear of the cooker hood aft of them).
			kit.bulkhead_lamp(on.at(on.length - 0.62, 2.24, 0.02), "amber", true, 0.03)
		_:
			V2Panels.bay(kit, on, design, PAINT)
	# The part that leans in, trimmed cleanly to the crease where it meets fore or aft.
	var out := (_into(wall) + Vector3.DOWN).normalized()
	var prev_wall := posmod(wall - 1, wall_count())
	var next_wall := posmod(wall + 1, wall_count())
	var a := _at(wall, _bend)
	var b := _at(wall + 1, _bend)
	var d := _crease(wall, wall) if not _leans(prev_wall) else _at(wall, _top)
	var c := _crease(wall, wall + 1) if not _leans(next_wall) else _at(wall + 1, _top)
	piece(kit, "soot", [a - out * 0.012, b - out * 0.012, c - out * 0.012, d - out * 0.012], out, 0.008, 0.0)
	# Split along a line perpendicular to a..b so the interior panel seam stays straight.
	var along := (b - a).normalized()
	var s_mid := 0.5 * ((d - a).dot(along) + (c - a).dot(along))
	var m_bot := a + along * s_mid
	var m_top := d + along * (s_mid - (d - a).dot(along))
	var halves: Array[PackedVector3Array] = [
		PackedVector3Array([a, m_bot, m_top, d]),
		PackedVector3Array([m_bot, b, c, m_top]),
	]
	for i in 2:
		var part := halves[i]
		var tint: String = SLOPE_TINTS[(wall + i) % SLOPE_TINTS.size()]
		piece(kit, tint, part, out, V2Panels.DEPTH)
		var raised := PackedVector3Array()
		for k in part.size():
			raised.append(part[k] + out * V2Panels.DEPTH)
		piece(kit, tint, raised, out, 0.012, 0.28)
	# Proud seam trim along the bend and the ceiling edge.
	var bend_off := (_into(wall) + out).normalized() * 0.028
	kit.tube("gun", 0.028, [a + bend_off, b + bend_off], Transform3D.IDENTITY, false)
	var top_off := (Vector3.DOWN + out).normalized() * 0.024
	kit.tube("gun", 0.024, [d + top_off, c + top_off], Transform3D.IDENTITY, false)
	for end in 2:  # Where it meets fore or aft: a full corner rib from floor to ceiling.
		var beside := next_wall if end else prev_wall
		if not _leans(beside):
			_corner_rib(kit, wall, wall + end, beside)
	if _leans(next_wall):
		_frame(kit, wall)


## A structural corner rib and conduit covering the seam from the floor, up the vertical corner,
## across the knee at the bend, and straight up the corner crease to the ceiling.
func _corner_rib(kit: WornKit, wall: int, foot: int, beside: int) -> void:
	var p_low := _at(foot, _low)
	var p_bend := _at(foot, _bend)
	var p_top := _crease(wall, foot)
	var into_w := _into(wall)
	var into_l := _into(beside)
	var out_w := (into_w + Vector3.DOWN).normalized()
	var out_l := (into_l + Vector3.DOWN).normalized()
	var b_vert := (into_w + into_l).normalized()
	var b_slope := (out_w + out_l).normalized()
	var v_off := b_vert * 0.032
	var s_off := b_slope * 0.038
	var q_low := p_low + v_off
	var q_bend := p_bend + (v_off + s_off) * 0.5
	var q_top := p_top + s_off
	# Main heavy gun-gray corner rib covering both cut panel edges.
	kit.tube("gun", 0.052, [q_low, q_bend, q_top], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	# Secondary alloy spine conduit proud on its face (10-sided so no facet parallels the 8-sided rib).
	var spine_low := q_low + b_vert * 0.052
	var spine_bend := q_bend + (b_vert + b_slope).normalized() * 0.052
	var spine_top := q_top + b_slope * 0.052
	kit.tube("alloy", 0.018, [spine_low, spine_bend, spine_top], Transform3D.IDENTITY, false, 0.45, 0.35, 10)
	# Floor foot collar, knee gusset at the bend, and ceiling junction flange.
	kit.turned("gun", [Vector2(0.082, 0), Vector2(0.082, 0.038), Vector2(0.062, 0.055), Vector2(0, 0.055)],
		Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), q_low), 0.55, 0.0, 10)
	kit.turned("gun", [Vector2(0.082, 0), Vector2(0.082, 0.038), Vector2(0.062, 0.055), Vector2(0, 0.055)],
		Transform3D(Basis(Vector3.RIGHT, PI * 0.5), q_top), 0.55, 0.0, 10)
	# Bolted strap clamps along the vertical leg and the sloped crease.
	for t: float in [0.22, 0.55, 0.85]:
		var at := q_low.lerp(q_bend, t)
		kit.turned("iron", [Vector2(0.060, -0.026), Vector2(0.060, 0.026), Vector2(0.052, 0.026)],
			Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at), 0.42, 0.45, 8)
	var knee_basis := WornKit._along(q_low, q_top).basis
	kit.turned("gun", [Vector2(0.070, -0.048), Vector2(0.070, 0.048), Vector2(0.056, 0.058)],
		Transform3D(knee_basis, q_bend), 0.55, 0.0, 8)
	var slope_basis := WornKit._along(q_bend, q_top).basis
	for t: float in [0.33, 0.68]:
		var at := q_bend.lerp(q_top, t)
		kit.turned("iron", [Vector2(0.060, -0.024), Vector2(0.060, 0.024), Vector2(0.052, 0.024)],
			Transform3D(slope_basis, at), 0.42, 0.45, 8)


## Where a leaning wall meets the slope beside it, under the ceiling.
func _crease(wall: int, foot: int) -> Vector3:
	var a := _at(wall, _top)
	var b := _at(wall + 1, _top)
	var z := _at(foot, _low).z
	z += (_top - _bend) * (1.0 if z < _area.get_center().y else -1.0)
	return Vector3(remap(z, a.z, b.z, a.x, b.x), _top, z)


## Over the seam between two outer walls, up into the ceiling's beam.
func _frame(kit: WornKit, wall: int) -> void:
	var into := (_into(wall) + _into(wall + 1)).normalized()
	var on := ShipKit.Wall.new()
	on.frame = Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), _at(wall + 1, _low))
	on.height = _top - _low
	frame(kit, on, 0.0, _top - _bend, _top - _bend)


## Panels round a window, and its frame, which reaches back to the glass.
func _window(kit: WornKit, on: ShipKit.Wall, window: Dictionary) -> void:
	var middle: float = (on.frame.affine_inverse() * Vector3(window.x, _low, window.z)).x
	var size := Vector2(window.width, window.top - window.sill)
	var hole := Rect2(Vector2(middle, window.sill) - Vector2(size.x / 2.0, 0), size).grow(0.05)
	for part: Array in [
		[Rect2(0, 0, on.length, V2Panels.KICK), PAINT.kick], [Rect2(0, V2Panels.KICK, on.length, hole.position.y - V2Panels.KICK), PAINT.lower],
		[Rect2(0, hole.position.y, hole.position.x, hole.size.y), PAINT.main], [Rect2(hole.end.x, hole.position.y, on.length - hole.end.x, hole.size.y), PAINT.main],
		[Rect2(0, hole.end.y, on.length, on.height - hole.end.y), PAINT.main]]:
		backing(kit, V2Panels.flat_part(on, part[0]))
		V2Panels.sheets(kit, on, part[0], part[1])
	const BACK := 0.125
	const FRONT := 0.06
	const CUT := 0.2
	var ring := size + Vector2.ONE * 2.0 * SIDE_WINDOW
	var place := on.at(middle, (window.sill + window.top) / 2.0, (FRONT - BACK) / 2.0)
	kit.prism("gun", WornKit.octagon(ring, 0.12), FRONT + BACK, place, WornKit.octagon(size, CUT))
	for turn in 8:
		var way := Vector2(ring.x / 2.0 - 0.06, ring.y / 2.0 - 0.06) * Vector2([-1, 1][turn % 2], [-1, 1][turn / 2 % 2])
		var at := Vector2(way.x * 0.62, way.y) if turn < 4 else Vector2(way.x, way.y * 0.45)
		kit.bolt(place * ShipKit.at(at.x, at.y, (FRONT + BACK) / 2.0), 0.016, 0.011)


## Tins, jars and hanging pans on Wall 2's fore half, ending cleanly before the rib and hood.
## Note: Wall 2's `on` has x=0 at the aft corner and x=on.length at Rib 2 (fore end).
func _jars(kit: WornKit, on: ShipKit.Wall) -> void:
	const RADIUS := 0.036
	var x0 := on.length - 1.04  # Cleanly clear of the stove hood and splashback aft of here.
	var x1 := on.length - 0.20  # Cleanly clear of Frame rib 2 at the fore end.
	var span := x1 - x0
	var mid := (x0 + x1) * 0.5
	for row in 2:
		var y := 1.44 + row * 0.38
		# Wooden shelf with two dark iron wall brackets, all <= 0.116 m off raw wall.
		kit.block("umber", Vector3(span, 0.024, 0.08), on.at(mid, y, 0.075))
		for bx: float in [x0 + 0.08, x1 - 0.08]:
			kit.block("iron", Vector3(0.022, 0.07, 0.072), on.at(bx, y - 0.044, 0.072), 0.42, 0.45)
		var count := 5
		for i in count:
			if i == 2 and row == 1:
				continue  # One is in use.
			var high: float = [0.16, 0.20, 0.13, 0.18, 0.15][(i + row * 2) % 5]
			var foot := on.at(x0 + 0.09 + (i + 0.5) * (span - 0.18) / count, y + 0.012, 0.076, Vector3(-PI / 2.0, 0, 0))
			kit.turned(JARS[(i + row * 4) % JARS.size()], [Vector2(RADIUS, 0), Vector2(RADIUS, high), Vector2(RADIUS * 0.86, high)], foot, 0.55, 0.0, 14)
			kit.turned("alloy", [Vector2(RADIUS * 0.9, high - 0.005), Vector2(RADIUS * 0.9, high + 0.022), Vector2(0, high + 0.022)], foot, 0.42, 0.45, 14)
		kit.tube("brass", 0.005, [on.at(x0 + 0.02, y + 0.075, 0.112).origin, on.at(x1 - 0.02, y + 0.075, 0.112).origin], Transform3D.IDENTITY, false, 0.42, 0.45, 6)
	# Pan rail below the lower shelf with hanging skillets and ladle (<= 0.115 m off raw wall).
	var rail_y := 1.34
	kit.tube("steel", 0.009, [on.at(x0 + 0.04, rail_y, 0.068).origin, on.at(x1 - 0.04, rail_y, 0.068).origin], Transform3D.IDENTITY, false, 0.4, 0.45, 8)
	for bx: float in [x0 + 0.05, x1 - 0.05]:
		kit.turned("iron", [Vector2(0.018, 0), Vector2(0.014, 0.036)], on.at(bx, rail_y, 0.035), 0.42, 0.45, 8)
	# Two cast-iron/alloy skillets and a brass-bottom saucepan hanging flat against the wall.
	var pans: Array = [[x0 + 0.18, 0.105, "iron", "alloy"], [x0 + 0.45, 0.088, "alloy", "brass"], [x0 + 0.68, 0.045, "steel", "steel"]]
	for idx in pans.size():
		var px: float = pans[idx][0]
		var pr: float = pans[idx][1]
		var body_t: String = pans[idx][2]
		var rim_t: String = pans[idx][3]
		var hook := on.at(px, rail_y, 0.072)
		kit.tube("iron", 0.004, [Vector3(0, 0.012, 0), Vector3(0, -0.022, 0.008)], hook, false, 0.42, 0.45, 5)
		if idx < 2:  # Skillets hanging by their handles.
			kit.block("iron", Vector3(0.02, 0.11, 0.008), hook * ShipKit.at(0, -0.065, 0.006), 0.42, 0.45)
			var pan_at := hook * ShipKit.at(0, -0.11 - pr, -0.018)
			kit.turned(body_t, [Vector2(pr, 0), Vector2(pr, 0.036), Vector2(pr - 0.008, 0.036), Vector2(pr - 0.01, 0.008), Vector2(0, 0.008)], pan_at, 0.45, 0.4, 18)
			kit.turned(rim_t, [Vector2(pr * 0.72, -0.002), Vector2(pr * 0.72, 0.0), Vector2(0, 0.0)], pan_at, 0.42, 0.45, 16)
		else:  # Soup ladle.
			kit.block("steel", Vector3(0.012, 0.17, 0.006), hook * ShipKit.at(0, -0.095, 0.006), 0.4, 0.45)
			kit.turned("steel", [Vector2(pr, 0), Vector2(pr, 0.028), Vector2(pr * 0.85, 0.028), Vector2(0, 0.008)], hook * ShipKit.at(0, -0.18 - pr * 0.5, -0.008), 0.4, 0.45, 14)


## Fore and aft: flat behind the rails, and corner-trimmed slopes above.
func _long_walls(kit: WornKit) -> void:
	for side: String in ["fore", "aft"]:
		var from := 0.0
		for at in _outline_at(_low):
			if absf(at.y - wall_at(side)) < 0.01:
				from = minf(from, at.x)
		var designs: Array = FORE if side == "fore" else AFT
		var number := 0
		for free in between(from, -from, door_spans(side)):
			var on := flat_wall(side, wall_at(side), free.x, free.y, _low, _low + WALL)
			V2Panels.railed(kit, on, designs[number % designs.size()], PAINT)
			number += 1
	for slope: Dictionary in slopes():
		_long_slope(kit, slope)
	# What there is to eat.
	var board := flat_wall("fore", wall_at("fore"), -4.4, -3.2, _low, _low + WALL).at(0.6, 1.8, V2Panels.DEPTH)
	kit.plate("alloy", Vector2(1.16, 0.86), board, 0.02)
	kit.plate("rubber", Vector2(1.06, 0.76), board * ShipKit.at(0, 0, 0.02), 0.004)
	for i in 4:
		kit.stencil(["TODAY", "STEW", "TOMORROW", "MORE STEW"][i], board * ShipKit.at(0, 0.25 - i * 0.165, 0.024), [0.07, 0.1, 0.07, 0.1][i])


## Covers a fore or aft ceiling slope with rectangular bays in the middle and exact piece()-cut
## trapezoids at both ends so every corner meets the leaning side walls in one clean crease line.
func _long_slope(kit: WornKit, slope: Dictionary) -> void:
	var is_fore: bool = slope.wall == "fore"
	var z_bot := wall_at(slope.wall)
	var z_top := z_bot + (float(slope.cut) if is_fore else -float(slope.cut))
	var into := Vector3.BACK if is_fore else Vector3.FORWARD
	var out := (into + Vector3.DOWN).normalized()
	# Find the exact bottom and top x coordinates where the leaning walls meet this slope.
	var bot_x := 0.0
	var top_x := 0.0
	for wall in wall_count():
		if not _leans(wall):
			continue
		for end in 2:
			var beside := posmod(wall + (1 if end else -1), wall_count())
			if not _leans(beside):
				var p_b := _at(wall + end, _bend)
				if absf(p_b.z - z_bot) < 0.05 and p_b.x > 0.0:
					bot_x = p_b.x
					top_x = _crease(wall, wall + end).x
	var p_bl := Vector3(-bot_x, _bend, z_bot)
	var p_br := Vector3(bot_x, _bend, z_bot)
	var p_tr := Vector3(top_x, _top, z_top)
	var p_tl := Vector3(-top_x, _top, z_top)
	piece(kit, "soot", [p_bl - out * 0.014, p_br - out * 0.014, p_tr - out * 0.014, p_tl - out * 0.014], out, 0.008, 0.0)
	var bend_off := (into + out).normalized() * 0.028
	kit.tube("gun", 0.028, [p_bl + bend_off, p_br + bend_off], Transform3D.IDENTITY, false)
	var top_off := (Vector3.DOWN + out).normalized() * 0.024
	kit.tube("gun", 0.024, [p_tl + top_off, p_tr + top_off], Transform3D.IDENTITY, false)
	# Middle rectangular bays strictly inside ±mid_x (cleanly clear of the slanted corner lines).
	var mid_x := 5.1 if is_fore else 7.7
	var designs: Array = SLOPES[slope.wall]
	var wide := (2.0 * mid_x) / designs.size()
	for i in designs.size():
		V2Panels.slope(kit, slope_face(slope, -mid_x + i * wide, -mid_x + (i + 1) * wide), designs[i], SLOPE_TINTS[(i + 1) % SLOPE_TINTS.size()])
	# Port and starboard corner trapezoids cut cleanly to the crease lines.
	var ends: Array = [
		[PackedVector3Array([p_bl, Vector3(-mid_x, _bend, z_bot), Vector3(-mid_x, _top, z_top), p_tl]), SLOPE_TINTS[0]],
		[PackedVector3Array([Vector3(mid_x, _bend, z_bot), p_br, p_tr, Vector3(mid_x, _top, z_top)]), SLOPE_TINTS[2]],
	]
	for end_part: Array in ends:
		var corners: PackedVector3Array = end_part[0]
		var tint: String = end_part[1]
		piece(kit, tint, corners, out, V2Panels.DEPTH)
		var raised := PackedVector3Array()
		for k in corners.size():
			raised.append(corners[k] + out * V2Panels.DEPTH)
		piece(kit, tint, raised, out, 0.012, 0.28)


# --- Ceiling and floor -----------------------------------------------------------------------------

## Sheets, those at the sides cut along the walls, with a beam across where the frames are.
func _ceiling(kit: WornKit) -> void:
	var z_fore := _area.position.y + (_top - _bend) - 0.02
	var z_aft := _area.end.y - (_top - _bend) + 0.02
	var outline := _outline_at(_top)
	var beams: Array[Vector2] = []
	for at in outline:
		if at.x > 0.0 and at.y > z_fore + 0.1 and at.y < z_aft - 0.1:
			beams.append(at)
	beams.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	var ends: Array[float] = [z_fore, beams[0].y, beams[1].y, z_aft]
	var middle := 5.1  # Whole sheets to both sides of the middle, up to here.
	var number := 0
	for i in ends.size() - 1:
		var trays: Array[Vector2] = LAMPS.filter(func(at: Vector2) -> bool: return at.y > ends[i] and at.y < ends[i + 1])
		V2Panels.ceiling(kit, Rect2(-middle, ends[i], 2.0 * middle, ends[i + 1] - ends[i]), _top, trays, CEILING_TINTS, Vector2(1.75, 1.4))
		for way: float in [-1.0, 1.0]:
			var strip := Rect2(middle if way > 0.0 else -10.0, ends[i], 10.0 - middle, ends[i + 1] - ends[i])
			for shape in _cut(outline, strip):
				_flat_piece(kit, "soot", shape, _top + 0.012, Vector3.DOWN, 0.008, 0.0)
				_flat_piece(kit, CEILING_TINTS[number % CEILING_TINTS.size()], shape, _top, Vector3.DOWN, V2Panels.DEPTH)
				number += 1
	for beam in beams:
		var on := ceiling_wall(Rect2(-beam.x, beam.y - 0.14, 2.0 * beam.x, 0.28), _top)
		kit.plate("gun", Vector2(BANDS[0].x, 2.0 * beam.x), on.at(0.14, beam.x), BANDS[0].y)
		kit.plate("gun", Vector2(BANDS[1].x, 2.0 * beam.x), on.at(0.14, beam.x, BANDS[0].y), BANDS[1].y - BANDS[0].y)
	for at in LAMPS:
		lamp_tray(kit, Vector3(at.x, _top, at.y), true)


func _deck(kit: WornKit) -> void:
	# Port and center get standard treaded deck plates; under the starboard lounge rug we lay
	# flush smooth plates with no treads or bolts so nothing pokes through the woven rug.
	var rug_x := 2.4
	var rug_z0 := -14.75
	var rug_z1 := -11.05
	kit.deck(Rect2(-DECK, _area.position.y, DECK + rug_x, _area.size.y), _low, 1.5)
	kit.deck(Rect2(rug_x, _area.position.y, DECK - rug_x, rug_z0 - _area.position.y), _low, 1.5)
	kit.deck(Rect2(rug_x, rug_z1, DECK - rug_x, _area.end.y - rug_z1), _low, 1.5)
	# Smooth flush plates under the rug zone (top at _low, no raised treads or bolts).
	var smooth_area := Rect2(rug_x, rug_z0, DECK - rug_x, rug_z1 - rug_z0)
	kit.plate("soot", smooth_area.size, ShipKit.at(smooth_area.get_center().x, _low - 0.05, smooth_area.get_center().y, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.8)
	var cols := 2
	var rows := 2
	var cell := smooth_area.size / Vector2(cols, rows)
	for ci in cols:
		for ri in rows:
			var tint := "deck" if (ci + ri) % 2 == 0 else "deck_dark"
			var place := ShipKit.at(smooth_area.position.x + (ci + 0.5) * cell.x, _low - 0.03, smooth_area.position.y + (ri + 0.5) * cell.y, Vector3(-PI / 2.0, 0, 0))
			kit.plate(tint, cell - Vector2.ONE * 0.016, place, 0.03, 0.5)
	var outline := _outline_at(_low)
	const ROWS := 4
	for i in ROWS:
		for way: float in [-1.0, 1.0]:
			var strip := Rect2(DECK if way > 0.0 else -10.0, _area.position.y + i * _area.size.y / ROWS, 10.0 - DECK, _area.size.y / ROWS)
			for shape in _cut(outline, strip):
				_flat_piece(kit, "soot", shape, _low - 0.05, Vector3.UP, 0.01, 0.0)
				_flat_piece(kit, "deck" if (i + int(way)) % 2 else "deck_dark", shape, _low - 0.03, Vector3.UP, 0.03)
	# Woven rug with thickness, gently wavy edge, and wool fringe under the couches.
	var low_table: GrayBlock = get_node("LowTable")
	SoftParts.rug(kit, Vector2(3.35, 2.78), ShipKit.at(low_table.position.x + 0.08, _low, low_table.position.z, Vector3(0, 0.04, 0)))


static func _cut(outline: PackedVector2Array, area: Rect2) -> Array[PackedVector2Array]:
	return Geometry2D.intersect_polygons(outline, [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])


static func _flat_piece(kit: WornKit, tint: String, shape: PackedVector2Array, y: float, out: Vector3, deep: float, gap := WornKit.GAP) -> void:
	var corners := PackedVector3Array()
	for at in shape:
		corners.append(Vector3(at.x, y, at.y))
	piece(kit, tint, corners, out, deep, gap)


## Small lamps on wires from hook to hook, each hanging as somebody left it. Nobody bumps into
## them: they're soft, and over everybody's head.
func _strings() -> void:
	var kit := WornKit.new(31)
	var random := RandomNumberGenerator.new()
	random.seed = 31
	var seen_hooks := {}
	for string: Array in STRINGS:
		var hooks: Array = string[0]
		for i in hooks.size() - 1:
			var from := Vector3(hooks[i].x, _top - HOOK, hooks[i].y)
			var to := Vector3(hooks[i + 1].x, _top - HOOK, hooks[i + 1].y)
			var sag: float = string[1][i]
			var long := from.distance_to(to)
			var low := random.randf_range(0.42, 0.58)  # Never quite in the middle.
			var hang := func(t: float) -> Vector3:
				var side := t / low if t < low else (1.0 - t) / (1.0 - low)
				return from.lerp(to, t) + Vector3.DOWN * sag * side * (2.0 - side)
			var wire := PackedVector3Array()
			for k in 13:
				wire.append(hang.call(k / 12.0))
			kit.tube("rubber", 0.006, wire, Transform3D.IDENTITY, true, 0.6, 0.0, 5)
			var along := random.randf_range(0.2, 0.45)
			while along < long - 0.15:
				_bulb(kit, hang.call(along / long), random)
				along += random.randf_range(BULBS.x, BULBS.y)
			for hook: Vector3 in [from, to]:
				var hk := Vector2i(roundi(hook.x * 100.0), roundi(hook.z * 100.0))
				if seen_hooks.has(hk):
					continue
				seen_hooks[hk] = true
				kit.tube("iron", 0.007, [hook + Vector3(0, HOOK, 0), hook + Vector3(0.012, 0.01, 0), hook + Vector3(0, -0.012, 0), hook + Vector3(-0.014, 0.008, 0)], Transform3D.IDENTITY, true, 0.42, 0.45, 6)
	var mesh := kit.build("Strings")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## One on its bit of wire, a little askew. Some are weak, and a few are gone.
func _bulb(kit: WornKit, at: Vector3, random: RandomNumberGenerator) -> void:
	var tilt := Basis.from_euler(Vector3(random.randf_range(-0.28, 0.28), random.randf_range(0, TAU), random.randf_range(-0.28, 0.28)))
	var down := Transform3D(tilt * Basis(Vector3.RIGHT, PI / 2.0), at)
	var lead := random.randf_range(0.015, 0.07)
	kit.turned("rubber", [Vector2(0.005, 0), Vector2(0.005, lead), Vector2(0.016, lead), Vector2(0.016, lead + 0.034), Vector2(0, lead + 0.034)], down, 0.6, 0.0, 8)
	if random.randf() < 0.08:
		return
	var bulb := PackedVector2Array()
	for k in 7:
		bulb.append(Vector2.from_angle(lerpf(-0.42 * PI, 0.5 * PI, k / 6.0)) * BULB * Vector2(1.0, 1.15))
	kit._add(WornKit.LAMP, WornKit._lathe(bulb, 10, true), down * ShipKit.at(0, 0, lead + 0.064), "amber", 0.0, 0.0, random.randf_range(0.6, 0.8) if random.randf() < 0.85 else 0.22)


# --- To port: the table and the galley ---------------------------------------------------------------

func _table(kit: WornKit) -> void:
	const SLAB_HIGH := 0.062
	var block: GrayBlock = get_node("Table")
	block.drawn = false
	var size := block.size
	# Rounded-corner tabletop with brushed metal edge band and rivets.
	SoftParts.rounded_tabletop(kit, "cream", "alloy", Vector3(size.x, SLAB_HIGH, size.z), 0.16,
		block.transform * ShipKit.at(0, (size.y - SLAB_HIGH) * 0.5, 0))
	SoftParts.rounded_box(kit, "alloy", Vector3(size.x - 0.14, 0.036, size.z - 0.14), 0.015,
		block.transform * ShipKit.at(0, size.y * 0.5 - SLAB_HIGH - 0.018, 0), 0.45, 0.35, 2)
	# Two rounded pedestal columns on curved oval feet bolted to the deck.
	var leg_h := size.y - SLAB_HIGH - 0.036 - 0.048
	for side: float in [-1.0, 1.0]:
		var lx := side * 1.25
		SoftParts.rounded_box(kit, "gun", Vector3(0.46, leg_h, 0.38), 0.09,
			block.transform * ShipKit.at(lx, -size.y * 0.5 + 0.048 + leg_h * 0.5, 0), 0.55, 0.0, 3)
		SoftParts.rounded_box(kit, "gun", Vector3(0.72, 0.05, 0.72), 0.022,
			block.transform * ShipKit.at(lx, 0.025 - size.y * 0.5, 0), 0.55, 0.0, 2)
		for sx: float in [-0.26, 0.26]:
			for sz: float in [-0.26, 0.26]:
				kit.bolt(block.transform * ShipKit.at(lx + sx, 0.05 - size.y * 0.5, sz, Vector3(-PI * 0.5, 0, 0)), 0.014, 0.008)
	for name: String in ["BenchFore", "BenchAft"]:
		_seat(kit, get_node(name), 6, true, true)
	# Lamps low over it, each on a rod.
	for i in 3:
		var shade: GrayBlock = get_node("Shade%d" % (i + 1))
		var rod: GrayBlock = get_node("ShadeRod%d" % (i + 1))
		var wide := shade.size.x / 2.0
		var high := shade.size.y
		var place := shade.transform * ShipKit.at(0, -high / 2.0, 0, Vector3(-PI / 2.0, 0, 0))
		kit.turned("oxide", [Vector2(wide - 0.015, 0.012), Vector2(wide, 0.0), Vector2(wide, 0.02), Vector2(0.07, high - 0.03), Vector2(0.05, high), Vector2(0, high)], place, 0.55, 0.0, 28)
		kit.turned("cream", [Vector2(0.0, high - 0.05), Vector2(0.06, high - 0.05), Vector2(wide - 0.015, 0.012)], place, 0.55, 0.0, 28)
		var bulb := PackedVector2Array()
		for k in 6:
			bulb.append(Vector2.from_angle(lerpf(-0.5 * PI, 0.4 * PI, k / 5.0)) * 0.055)
		kit._add(WornKit.LAMP, WornKit._lathe(bulb, 14, true), place * ShipKit.at(0, 0, 0.07), "amber", 0.0, 0.0, 0.9)
		kit.block("gun", rod.size, rod.transform)  # Painted: bare metal this thin shimmers.


## A bench or couch base: plump rounded cushions with piping, buttons and a sagging middle,
## resting on a rounded plinth frame. `inset_lo` / `inset_hi` trim seat cushions clear of armrests.
func _seat(kit: WornKit, block: GrayBlock, count: int, along_x := true, is_bench := false,
		inset_lo := 0.0, inset_hi := 0.0) -> void:
	const CUSHION := 0.145
	block.drawn = false
	var size := block.size
	var base_h := size.y - CUSHION
	# Recessed dark plinth with soft rounded edges and warm wood trim rail.
	SoftParts.rounded_box(kit, "gun", Vector3(size.x - 0.06, base_h - 0.03, size.z - 0.06), 0.035,
		block.transform * ShipKit.at(0, -CUSHION * 0.5 - 0.015, 0), 0.58, 0.0, 2)
	SoftParts.rounded_box(kit, "umber", Vector3(size.x - 0.03, 0.042, size.z - 0.03), 0.018,
		block.transform * ShipKit.at(0, size.y * 0.5 - CUSHION - 0.02, 0), 0.55, 0.0, 2)
	var total := size.x if along_x else size.z
	var long := total - inset_lo - inset_hi
	var start := -total * 0.5 + inset_lo
	var depth := size.z if along_x else size.x
	for i in count:
		var at := start + (i + 0.5) * long / count
		var mid_dist := absf(float(i) - (count - 1) * 0.5) / maxf(count * 0.5, 1.0)
		var sag := (0.018 if not is_bench else 0.012) * maxf(0.0, 1.0 - mid_dist * 1.4)
		var worn_extra := 0.45 * maxf(0.0, 1.0 - mid_dist * 1.3)
		var csize := Vector3(long / count - 0.01, CUSHION, depth)
		var cplace := block.transform * ShipKit.at(at if along_x else 0.0, (size.y - CUSHION) * 0.5, 0.0 if along_x else at,
			Vector3(0, 0.0 if along_x else PI * 0.5, 0))
		SoftParts.cushion(kit, "vinyl", csize, cplace, true, sag, 2 if not is_bench else 1, "rug_dark", worn_extra)


## One unified galley along port walls 1 and 2: continuous mitred brushed-steel worktops notched
## cleanly around the hull rib, cabinets underneath all the way, a recessed sink with tap under
## the window, a 4-burner stove with oven door and cooker hood, and splashbacks.
func _galley(kit: WornKit) -> void:
	var fore: GrayBlock = get_node("GalleyFore")
	var aft: GrayBlock = get_node("GalleyAft")
	fore.drawn = false
	aft.drawn = false
	const WORK_H := 0.045
	const COUNTER_H := 0.90
	var top_y := _low + COUNTER_H
	var work_y := top_y - WORK_H
	# Find port Wall 1 (mid-port, under Window 1) and Wall 2 (aft-port, stove/jars).
	var w1 := -1
	var w2 := -1
	for wall in wall_count():
		if _leans(wall) and _into(wall).x > 0.0:
			var idx := _from_bow(wall)
			if idx == 1:
				w1 = wall
			elif idx == 2:
				w2 = wall
	# Inner wall corner points at y = _low (d = 0.15 from wall lines):
	# Note: on port walls, outline runs aft -> fore, so `wall+1` is fore end and `wall` is aft end.
	var p1_fore := _corner(w1 + 1, _low, false)  # C_01 (-7.666, -13.733)
	var p1_aft := _corner(w1, _low, false)       # C_12 (-8.659, -11.547)
	var p2_aft := _corner(w2, _low, false)       # C_AP (-9.299, -9.400)
	var t1 := (p1_aft - p1_fore).normalized()    # Fore -> Aft along W1
	var n1 := Vector2(_into(w1).x, _into(w1).z)
	var t2 := (p2_aft - p1_aft).normalized()     # Fore -> Aft along W2
	var n2 := Vector2(_into(w2).x, _into(w2).z)
	var l1 := p1_fore.distance_to(p1_aft)
	var l2 := p1_aft.distance_to(p2_aft)
	# Back of counter sits at panel face (0.036 off raw wall); front at 0.62 off raw wall.
	const BACK := 0.036
	const FRONT := 0.62
	const RIB_HALF := 0.145
	const RIB_OUT := 0.084  # Frame rib 2 reaches 0.08 off raw wall -> notch cleanly with 4 mm air.
	# Exact mitre intersection points between W1 and W2 at BACK, RIB_OUT, and FRONT.
	var m_front := _line_hit(p1_aft + n1 * FRONT, t1, p1_aft + n2 * FRONT, t2)
	var m_rib := _line_hit(p1_aft + n1 * RIB_OUT, t1, p1_aft + n2 * RIB_OUT, t2)
	# Aft wall panel face (z = -9.40 - 0.036 = -9.436).
	var z_aft_face := wall_at("aft") - 0.036
	var aft_back := _line_hit(p1_aft + n2 * BACK, t2, Vector2(-9.0, z_aft_face), Vector2.RIGHT)
	var aft_front := _line_hit(p1_aft + n2 * FRONT, t2, Vector2(-9.0, z_aft_face), Vector2.RIGHT)
	# --- 1. Fore Worktop (W1, with recessed sink cutout under Window 1!) ---
	var s1_start := 0.18  # Clear of Frame rib 1.
	var s1_rib := l1 - RIB_HALF
	var sink_mid := 1.24
	var sink_half_w := 0.28
	var sink_back := 0.13  # Off raw wall (leaves 0.094 rim behind basin for the tap).
	var sink_front := 0.51
	var sink_s0 := sink_mid - sink_half_w
	var sink_s1 := sink_mid + sink_half_w
	# Build Fore worktop around the sink cutout in 4 clean convex slabs (zero overlap!).
	var w1_pt := func(s: float, d: float) -> Vector2: return p1_fore + t1 * s + n1 * d
	# (a) Fore end up to sink_s0
	_worktop_poly(kit, [w1_pt.call(s1_start, BACK), w1_pt.call(sink_s0, BACK), w1_pt.call(sink_s0, FRONT), w1_pt.call(s1_start, FRONT)], work_y, WORK_H)
	# (b) Strip behind sink and strip in front of sink
	_worktop_poly(kit, [w1_pt.call(sink_s0, BACK), w1_pt.call(sink_s1, BACK), w1_pt.call(sink_s1, sink_back), w1_pt.call(sink_s0, sink_back)], work_y, WORK_H)
	_worktop_poly(kit, [w1_pt.call(sink_s0, sink_front), w1_pt.call(sink_s1, sink_front), w1_pt.call(sink_s1, FRONT), w1_pt.call(sink_s0, FRONT)], work_y, WORK_H)
	# (c) Aft of sink up to the mitre line, cleanly notched around Frame rib 2!
	_worktop_poly(kit, [w1_pt.call(sink_s1, BACK), w1_pt.call(s1_rib, BACK), w1_pt.call(s1_rib, RIB_OUT), w1_pt.call(sink_s1, RIB_OUT)], work_y, WORK_H)
	_worktop_poly(kit, [w1_pt.call(sink_s1, RIB_OUT), m_rib, m_front, w1_pt.call(sink_s1, FRONT)], work_y, WORK_H)
	# Recessed stainless sink basin, drain strainer, drying grooves, and gooseneck tap!
	var sink_frame := _wall_xform(p1_fore + t1 * sink_mid + n1 * ((sink_back + sink_front) * 0.5), t1, n1, top_y)
	var sw := sink_half_w * 2.0
	var sd := sink_front - sink_back
	const SINK_DEEP := 0.16
	kit.block("alloy", Vector3(sd, 0.012, sw), sink_frame * ShipKit.at(0, -SINK_DEEP, 0), 0.35, 0.5)
	kit.turned("soot", [Vector2(0.036, 0), Vector2(0.036, 0.004), Vector2(0, 0.004)], sink_frame * ShipKit.at(0, -SINK_DEEP + 0.006, 0, Vector3(-PI * 0.5, 0, 0)), 0.85, 0.0, 14)
	kit.turned("steel", [Vector2(0.044, 0), Vector2(0.044, 0.005), Vector2(0.034, 0.005), Vector2(0.034, 0)], sink_frame * ShipKit.at(0, -SINK_DEEP + 0.006, 0, Vector3(-PI * 0.5, 0, 0)), 0.35, 0.55, 16)
	for sz: float in [-1.0, 1.0]:
		kit.block("steel", Vector3(sd, SINK_DEEP, 0.012), sink_frame * ShipKit.at(0, -SINK_DEEP * 0.5, sz * (sw * 0.5 - 0.006)), 0.35, 0.55)
	for sx: float in [-1.0, 1.0]:
		kit.block("steel", Vector3(0.012, SINK_DEEP, sw - 0.024), sink_frame * ShipKit.at(sx * (sd * 0.5 - 0.006), -SINK_DEEP * 0.5, 0), 0.35, 0.55)
	# Draining board grooves on fore side of sink.
	var drain_at := _wall_xform(p1_fore + t1 * (sink_s0 - 0.24) + n1 * ((sink_back + sink_front) * 0.5), t1, n1, top_y)
	for gi in 5:
		kit.block("alloy", Vector3(0.012, 0.005, 0.34), drain_at * ShipKit.at((gi - 2) * 0.06, 0.0025, 0), 0.4, 0.45)
	# Gooseneck ship tap + hot/cold lever valves (strictly inside GalleyTap GrayBlock).
	var tap_base := _wall_xform(p1_fore + t1 * sink_mid + n1 * 0.095, t1, n1, top_y)
	kit.turned("alloy", [Vector2(0.032, 0), Vector2(0.026, 0.025), Vector2(0.016, 0.03)], tap_base * ShipKit.at(0, 0, 0, Vector3(-PI * 0.5, 0, 0)), 0.38, 0.45, 14)
	kit.tube("steel", 0.013, [Vector3(0, 0.015, 0), Vector3(0, 0.165, 0), Vector3(0.045, 0.22, 0), Vector3(0.115, 0.22, 0), Vector3(0.145, 0.175, 0)], tap_base, true, 0.35, 0.55, 10)
	for side: float in [-1.0, 1.0]:
		var valve := tap_base * ShipKit.at(0.005, 0.0, side * 0.085)
		kit.turned("alloy", [Vector2(0.02, 0), Vector2(0.016, 0.042), Vector2(0, 0.042)], valve * ShipKit.at(0, 0, 0, Vector3(-PI * 0.5, 0, 0)), 0.4, 0.45, 10)
		kit.block("oxide" if side < 0 else "petrol", Vector3(0.018, 0.014, 0.052), valve * ShipKit.at(0, 0.048, side * 0.02), 0.5)
	# --- 2. Aft Worktop (W2, meeting Fore worktop on the exact mitre line, to the aft wall!) ---
	var w2_pt := func(s: float, d: float) -> Vector2: return p1_aft + t2 * s + n2 * d
	var s2_rib := RIB_HALF
	var s2_aft_back := (aft_back - p1_aft).dot(t2)
	_worktop_poly(kit, [w2_pt.call(s2_rib, BACK), aft_back, w2_pt.call(s2_aft_back, RIB_OUT), w2_pt.call(s2_rib, RIB_OUT)], work_y, WORK_H)
	_worktop_poly(kit, [m_rib, w2_pt.call(s2_aft_back, RIB_OUT), aft_front, m_front], work_y, WORK_H)
	# Smooth rolled bullnose lip along the entire continuous front edge of both worktops!
	var p_f0: Vector2 = w1_pt.call(s1_start + 0.01, FRONT - 0.018)
	var p_fm := m_front - (n1 + n2).normalized() * 0.018
	var p_f1 := aft_front - n2 * 0.018
	kit.tube("steel", 0.018, [Vector3(p_f0.x, top_y - 0.018, p_f0.y), Vector3(p_fm.x, top_y - 0.018, p_fm.y), Vector3(p_f1.x, top_y - 0.018, p_f1.y)], Transform3D.IDENTITY, false, 0.36, 0.55, 8)
	# --- 3. Splashbacks (cleanly ending before ribs and Window 1 frame at y=1.02) ---
	var sb1_mid := (s1_start + s1_rib - 0.02) * 0.5
	var sb1_len := (s1_rib - 0.02) - s1_start
	kit.block("alloy", Vector3(0.018, 0.10, sb1_len), _wall_xform(p1_fore + t1 * sb1_mid + n1 * (BACK + 0.009), t1, n1, top_y + 0.05), 0.42, 0.4)
	# Wall 2 splashback: low strip under shelves (s2 = 0.16..1.02), tall steel sheet behind stove (1.02..1.88)!
	var stove_s := 1.45
	kit.block("alloy", Vector3(0.018, 0.12, 0.86), _wall_xform(p1_aft + t2 * 0.59 + n2 * (BACK + 0.009), t2, n2, top_y + 0.06), 0.42, 0.4)
	kit.block("steel", Vector3(0.016, 0.90, 0.86), _wall_xform(p1_aft + t2 * stove_s + n2 * (BACK + 0.008), t2, n2, top_y + 0.45), 0.38, 0.5)
	kit.block("alloy", Vector3(0.018, 0.12, maxf(0.1, s2_aft_back - 1.88)), _wall_xform(p1_aft + t2 * ((1.88 + s2_aft_back) * 0.5) + n2 * (BACK + 0.009), t2, n2, top_y + 0.06), 0.42, 0.4)
	# --- 4. Four-Burner Stove, Control Fascia, Oven Door & Cooker Hood (on Wall 2) ---
	var hob_at := _wall_xform(p1_aft + t2 * stove_s + n2 * 0.34, t2, n2, top_y)
	kit.block("rubber", Vector3(0.48, 0.004, 0.72), hob_at * ShipKit.at(0, 0.002, 0), 0.85)
	for bi in 4:
		var bx := -0.115 if bi < 2 else 0.115
		var bz := -0.18 if bi % 2 == 0 else 0.18
		var br := 0.105 if bi in [0, 3] else 0.082
		var ring := hob_at * ShipKit.at(bx, 0.004, bz, Vector3(-PI * 0.5, 0, 0))
		kit.turned("iron", [Vector2(br, 0), Vector2(br, 0.005), Vector2(br - 0.022, 0.005), Vector2(br - 0.022, 0)], ring, 0.45, 0.4, 20)
		kit.turned("iron", [Vector2(br * 0.45, 0), Vector2(br * 0.45, 0.005), Vector2(0, 0.005)], ring, 0.45, 0.4, 14)
	# Subtle low pot-retaining rail around hob (<= 0.010 m over top_y so inside GrayBlock +12 mm).
	kit.tube("iron", 0.003, [Vector3(-0.22, 0.007, -0.34), Vector3(0.22, 0.007, -0.34), Vector3(0.22, 0.007, 0.34), Vector3(-0.22, 0.007, 0.34), Vector3(-0.22, 0.007, -0.34)], hob_at, false, 0.45, 0.45, 6)
	# Cooker Hood over the stove (strictly inside GalleyHood GrayBlock, duct meets the upper slope!).
	var hood_at := _wall_xform(p1_aft + t2 * stove_s + n2 * 0.22, t2, n2, _low + 1.80)
	var hood_w := 0.80
	# Sloped canopy profile extruded along Z (wall length).
	var canopy := PackedVector2Array([Vector2(-0.18, 0.0), Vector2(0.22, 0.0), Vector2(0.22, 0.075), Vector2(0.02, 0.26), Vector2(-0.18, 0.26)])
	kit.prism("alloy", canopy, hood_w, hood_at, PackedVector2Array(), 0.42)
	# Vertical flue chimney going cleanly from top of canopy (y=2.06) up to y=2.60 (meeting the slope!).
	kit.block("alloy", Vector3(0.20, 0.54, 0.36), hood_at * ShipKit.at(-0.08, 0.53, 0), 0.42, 0.4)
	kit.block("gun", Vector3(0.23, 0.03, 0.40), hood_at * ShipKit.at(-0.08, 0.78, 0), 0.55)  # Ceiling collar.
	# Underside grease filter mesh and warm under-hood strip lamp.
	kit.block("soot", Vector3(0.28, 0.008, 0.66), hood_at * ShipKit.at(0.02, 0.002, 0), 0.85)
	for fi in 6:
		kit.block("iron", Vector3(0.24, 0.006, 0.012), hood_at * ShipKit.at(0.035, -0.002, -0.25 + fi * 0.10), 0.45, 0.45)
	kit.lamp("amber", Vector3(0.04, 0.008, 0.54), hood_at * ShipKit.at(-0.12, -0.002, 0), 0.55)
	# --- 5. Continuous Cabinets Under Both Counters ---
	const KICK_H := 0.12
	const CAB_FRONT := FRONT - 0.05  # 0.57 off raw wall (5 cm worktop overhang).
	const KICK_FRONT := CAB_FRONT - 0.05
	# Carcass polygons meeting cleanly at the mitre line.
	var m_cab := _line_hit(p1_aft + n1 * CAB_FRONT, t1, p1_aft + n2 * CAB_FRONT, t2)
	var m_kick := _line_hit(p1_aft + n1 * KICK_FRONT, t1, p1_aft + n2 * KICK_FRONT, t2)
	var aft_cab := _line_hit(p1_aft + n2 * CAB_FRONT, t2, Vector2(-9.0, z_aft_face), Vector2.RIGHT)
	var aft_kick := _line_hit(p1_aft + n2 * KICK_FRONT, t2, Vector2(-9.0, z_aft_face), Vector2.RIGHT)
	# Toe kick (gun gray).
	_solid_slab(kit, "gun", [w1_pt.call(s1_start + 0.02, RIB_OUT), m_rib, m_kick, w1_pt.call(s1_start + 0.02, KICK_FRONT)], _low, KICK_H)
	_solid_slab(kit, "gun", [m_rib, w2_pt.call(s2_aft_back, RIB_OUT), aft_kick, m_kick], _low, KICK_H)
	# Main cabinet carcass (gun gray, from KICK_H to work_y).
	_solid_slab(kit, "gun", [w1_pt.call(s1_start + 0.02, RIB_OUT), m_rib, m_cab, w1_pt.call(s1_start + 0.02, CAB_FRONT)], _low + KICK_H, COUNTER_H - WORK_H - KICK_H)
	_solid_slab(kit, "gun", [m_rib, w2_pt.call(s2_aft_back, RIB_OUT), aft_cab, m_cab], _low + KICK_H, COUNTER_H - WORK_H - KICK_H)
	# Cabinet doors along Fore counter (3 doors: bone, olive, bone).
	var cab_h := COUNTER_H - WORK_H - KICK_H - 0.04
	var cab_y := _low + KICK_H + 0.02 + cab_h * 0.5
	var f_start := s1_start + 0.06
	var f_end := (m_cab - p1_fore).dot(t1) - 0.04
	for di in 3:
		var ds0 := lerpf(f_start, f_end, float(di) / 3.0)
		var ds1 := lerpf(f_start, f_end, float(di + 1) / 3.0)
		var dw := ds1 - ds0 - 0.024
		var dplace := _wall_xform(p1_fore + t1 * ((ds0 + ds1) * 0.5) + n1 * CAB_FRONT, t1, n1, cab_y)
		_cabinet_door(kit, "olive" if di == 1 else "bone", dw, cab_h, dplace, di == 1)
	# Cabinet fronts along Aft counter: drawer+door (fore half), Oven Door + knob fascia (stove), slim tray door (aft).
	var a_start := (m_cab - p1_aft).dot(t2) + 0.04
	var stove_s0 := stove_s - 0.38
	var stove_s1 := stove_s + 0.38
	var a_end := (aft_cab - p1_aft).dot(t2) - 0.03
	# Fore drawer + door on W2.
	if stove_s0 - a_start > 0.35:
		var mid_s := (a_start + stove_s0) * 0.5
		var dw := stove_s0 - a_start - 0.03
		var top_dr := _wall_xform(p1_aft + t2 * mid_s + n2 * CAB_FRONT, t2, n2, _low + COUNTER_H - WORK_H - 0.11)
		kit.block("bone", Vector3(0.022, 0.15, dw), top_dr * ShipKit.at(0.011, 0, 0), 0.52)
		kit.block("iron", Vector3(0.02, 0.018, 0.14), top_dr * ShipKit.at(0.028, 0, 0), 0.42, 0.45)
		var low_dr := _wall_xform(p1_aft + t2 * mid_s + n2 * CAB_FRONT, t2, n2, _low + KICK_H + 0.28)
		_cabinet_door(kit, "petrol", dw, 0.50, low_dr, false)
	# Stove control fascia (4 knobs + amber indicator) + Oven Door with window, inner rack and bar handle!
	var fascia_at := _wall_xform(p1_aft + t2 * stove_s + n2 * CAB_FRONT, t2, n2, _low + COUNTER_H - WORK_H - 0.075)
	kit.block("gun", Vector3(0.022, 0.11, 0.74), fascia_at * ShipKit.at(0.011, 0, 0), 0.5)
	for ki in 4:
		var kz := -0.24 + ki * 0.14
		var kp := fascia_at * ShipKit.at(0.022, 0, kz, Vector3(0, PI * 0.5, 0))
		kit.turned("cream", [Vector2(0.022, 0), Vector2(0.02, 0.018), Vector2(0, 0.018)], kp, 0.45, 0.0, 12)
		kit.block("ink", Vector3(0.006, 0.018, 0.006), fascia_at * ShipKit.at(0.041, 0.006, kz), 0.6)
	kit.lamp("amber", Vector3(0.008, 0.016, 0.032), fascia_at * ShipKit.at(0.024, 0, 0.30), 0.35)
	var oven_at := _wall_xform(p1_aft + t2 * stove_s + n2 * CAB_FRONT, t2, n2, _low + KICK_H + 0.31)
	kit.block("alloy", Vector3(0.026, 0.56, 0.72), oven_at * ShipKit.at(0.013, 0, 0), 0.42, 0.35)
	kit.block("gun", Vector3(0.008, 0.32, 0.54), oven_at * ShipKit.at(0.026, -0.02, 0), 0.55)
	kit.block("soot", Vector3(0.006, 0.27, 0.48), oven_at * ShipKit.at(0.030, -0.02, 0), 0.25)
	for ry: float in [-0.08, 0.04]:  # Oven racks visible inside the glass.
		kit.block("iron", Vector3(0.004, 0.006, 0.44), oven_at * ShipKit.at(0.033, ry, 0), 0.45, 0.45)
	# Oven pull bar handle (strictly inside GalleyAft +12 mm front limit).
	for sz: float in [-0.24, 0.24]:
		kit.block("gun", Vector3(0.024, 0.022, 0.020), oven_at * ShipKit.at(0.032, 0.21, sz), 0.5)
	kit.tube("alloy", 0.010, [Vector3(0.044, 0.21, -0.26), Vector3(0.044, 0.21, 0.26)], oven_at, false, 0.42, 0.4, 8)
	# Narrow vertical tray cabinet between stove and aft wall.
	if a_end - stove_s1 > 0.14:
		var t_mid := (stove_s1 + a_end) * 0.5
		var tw := a_end - stove_s1 - 0.02
		var t_at := _wall_xform(p1_aft + t2 * t_mid + n2 * CAB_FRONT, t2, n2, cab_y)
		_cabinet_door(kit, "bone", tw, cab_h, t_at, false)
	# Tidy towel bar + hanging tea towel on the open aft wall strip between GalleyAft and Pantry door.
	var aft_w := flat_wall("aft", wall_at("aft"), -8.55, -8.05, _low, _low + WALL)
	kit.tube("alloy", 0.008, [aft_w.at(0.08, 1.05, 0.068).origin, aft_w.at(0.42, 1.05, 0.068).origin], Transform3D.IDENTITY, false, 0.42, 0.4, 8)
	for bx: float in [0.08, 0.42]:
		kit.turned("iron", [Vector2(0.016, 0), Vector2(0.012, 0.034)], aft_w.at(bx, 1.05, 0.035), 0.42, 0.45, 8)
	SoftParts.rounded_box(kit, "wool", Vector3(0.18, 0.30, 0.016), 0.006, aft_w.at(0.25, 0.90, 0.072), 0.92, 0.0, 2)


static func _line_hit(p1: Vector2, d1: Vector2, p2: Vector2, d2: Vector2) -> Vector2:
	var det := d1.x * d2.y - d1.y * d2.x
	if absf(det) < 1e-6:
		return (p1 + p2) * 0.5
	var dp := p2 - p1
	var t := (dp.x * d2.y - dp.y * d2.x) / det
	return p1 + d1 * t


static func _wall_xform(pos2: Vector2, along: Vector2, normal: Vector2, y: float) -> Transform3D:
	# Local +X = into room (normal), +Y = UP, +Z = along wall (fore -> aft).
	var bx := Vector3(normal.x, 0, normal.y).normalized()
	var bz := Vector3(along.x, 0, along.y).normalized()
	if bx.cross(Vector3.UP).dot(bz) < 0.0:
		bz = -bz
	return Transform3D(Basis(bx, Vector3.UP, bz), Vector3(pos2.x, y, pos2.y))


static func _worktop_poly(kit: WornKit, pts: Array, y_bot: float, thick: float) -> void:
	_solid_slab(kit, "steel", pts, y_bot, thick)


static func _solid_slab(kit: WornKit, tint: String, pts: Array, y_bot: float, thick: float) -> void:
	var corners := PackedVector3Array()
	for p: Vector2 in pts:
		corners.append(Vector3(p.x, y_bot, p.y))
	piece(kit, tint, corners, Vector3.UP, thick, 0.0)


static func _cabinet_door(kit: WornKit, tint: String, width: float, height: float, place: Transform3D, vented: bool) -> void:
	kit.block(tint, Vector3(0.022, height, width), place * ShipKit.at(0.011, 0, 0), 0.52)
	if vented:
		for vi in 4:
			kit.block("soot", Vector3(0.004, 0.016, width * 0.55), place * ShipKit.at(0.023, height * 0.25 - vi * 0.042, 0), 0.85)
	kit.block("iron", Vector3(0.022, 0.14, 0.018), place * ShipKit.at(0.028, 0.06, width * 0.5 - 0.055), 0.42, 0.45)
	for hy: float in [-height * 0.34, height * 0.34]:
		kit.block("iron", Vector3(0.016, 0.075, 0.018), place * ShipKit.at(0.018, hy, -width * 0.5 + 0.006), 0.42, 0.45)


# --- To starboard: couches, the projection and the arcade --------------------------------------------------

func _couches(kit: WornKit) -> void:
	for name: String in ["CouchFore", "CouchSide", "CouchAft"]:
		var block: GrayBlock = get_node(name)
		var along_x := name != "CouchSide"
		var inset_lo := 0.19 if along_x else 0.19
		var inset_hi := 0.0 if along_x else 0.19
		var count := 4 if name == "CouchFore" else 3
		_seat(kit, block, count, along_x, false, inset_lo, inset_hi)
		var back: GrayBlock = get_node(name + "Back")
		back.drawn = false
		var size := back.size
		var out := {"CouchFore": Vector3.BACK, "CouchSide": Vector3.LEFT, "CouchAft": Vector3.FORWARD}[name] as Vector3
		var deep := size.z if along_x else size.x
		var long := size.x if along_x else size.z
		# Backboard frame (rounded) behind the plump backrest cushions.
		var frame_size := Vector3(long - 0.02, size.y - 0.03, 0.052)
		var yaw := {"CouchFore": 0.0, "CouchSide": -PI * 0.5, "CouchAft": PI}[name] as float
		var frame_at := back.transform * Transform3D(Basis(Vector3.UP, yaw), -out * (deep * 0.5 - 0.026) + Vector3.DOWN * 0.015)
		SoftParts.rounded_box(kit, "gun", frame_size, 0.02, frame_at, 0.55, 0.0, 2)
		for i in count:
			var at := (i + 0.5) * long / count - long * 0.5
			var mid_dist := absf(float(i) - (count - 1) * 0.5) / maxf(count * 0.5, 1.0)
			var c_at := back.transform * Transform3D(Basis(Vector3.UP, yaw),
				(Vector3.RIGHT if along_x else Vector3.BACK) * at + out * 0.024)
			SoftParts.cushion(kit, "vinyl", Vector3(long / count - 0.01, size.y - 0.008, deep - 0.056),
				c_at, false, 0.0, 2, "rug_dark", 0.35 * maxf(0.0, 1.0 - mid_dist * 1.3))
	# One-piece plush rounded armrests rising smoothly from the wood plinth beside the seat cushions.
	for arm_name: String in ["ArmFore", "ArmAft", "ArmSideFore", "ArmSideAft"]:
		var arm: GrayBlock = get_node(arm_name)
		arm.drawn = false
		var s := arm.size
		var along_z := s.z > s.x
		var rot := Vector3(0, PI * 0.5 if along_z else 0.0, 0)
		var w := s.z if along_z else s.x
		var d := s.x if along_z else s.z
		var full_h := s.y + 0.145  # Down to the wood plinth at y = 3.805, top at 4.19.
		var place := arm.transform * ShipKit.at(0, -0.0725, 0, rot)
		SoftParts.rounded_box(kit, "vinyl", Vector3(w, full_h, d), 0.072,
			place, 0.6, 0.0, 2, Vector3(0.006, 0.018, 0.008))
		# Subtle piping loop hugging the upper seam of the rounded armrest bolster.
		var loop: PackedVector3Array = SoftParts._rounded_rect_loop(w - 0.04, d - 0.04, 0.045, full_h * 0.5 - 0.068, "y")
		kit.tube("rug_dark", 0.006, loop, place, false, 0.7, 0.0, 4)


## Smooth rounded table with a metal edge band, smoked glass top and brass projector lens.
func _low_table(kit: WornKit) -> void:
	var block: GrayBlock = get_node("LowTable")
	block.drawn = false
	var size := block.size
	var up := block.transform * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0))
	SoftParts.rounded_box(kit, "gun", Vector3(size.x - 0.14, size.y - 0.075, size.z - 0.14), 0.16,
		block.transform * ShipKit.at(0, -0.038, 0), 0.55, 0.0, 3)
	SoftParts.rounded_tabletop(kit, "husk", "alloy", Vector3(size.x, 0.072, size.z), 0.22,
		block.transform * ShipKit.at(0, size.y * 0.5 - 0.036, 0), true)
	kit.prism("rubber", SoftParts._rounded_rect_2d(size.x - 0.16, size.z - 0.16, 0.16, 6), 0.006, up * ShipKit.at(0, 0, size.y * 0.5 + 0.001), PackedVector2Array(), 0.28)
	kit.turned("brass", [Vector2(0.135, 0), Vector2(0.135, 0.009), Vector2(0.082, 0.011), Vector2(0.078, 0.004)], up * ShipKit.at(0, 0, size.y * 0.5 + 0.001), 0.42, 0.45, 24)
	kit.lamp("cool", Vector3(0.1, 0.1, 0.004), up * ShipKit.at(0, 0, size.y * 0.5 + 0.005, Vector3(0, 0, PI / 4.0)), 0.5)


## A small ship of light over the low table, that turns slowly on each peer. Nothing goes by it.
func _project() -> void:
	const LINE := 0.0035
	const RINGS: Array[Vector3] = [Vector3(-0.42, 0.1, 0.06), Vector3(-0.3, 0.22, 0.13), Vector3(-0.1, 0.3, 0.18), Vector3(0.12, 0.3, 0.18), Vector3(0.3, 0.25, 0.16), Vector3(0.42, 0.16, 0.11)]
	var kit := WornKit.new(3)
	var before := PackedVector2Array()
	for i in RINGS.size():
		var ring := WornKit.octagon(Vector2(RINGS[i].y, RINGS[i].z), RINGS[i].z * 0.3)
		for k in 8:
			var here := Vector3(ring[k].x, ring[k].y, RINGS[i].x)
			var next := Vector3(ring[(k + 1) % 8].x, ring[(k + 1) % 8].y, RINGS[i].x)
			_line(kit, here, next, LINE)
			if i > 0:
				_line(kit, Vector3(before[k].x, before[k].y, RINGS[i - 1].x), here, LINE)
		before = ring
	_projection = kit.build("Projection")
	_projection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var low_table: GrayBlock = get_node("LowTable")
	_projection.position = low_table.position + Vector3.UP * (low_table.size.y / 2.0 + 0.5)
	add_child(_projection)


static func _line(kit: WornKit, from: Vector3, to: Vector3, radius: float) -> void:
	kit._add(WornKit.LAMP, WornKit._tube([from, to], radius, false, 4), Transform3D.IDENTITY, "cool", 0.0, 0.0, 0.32)


## Retro arcade cabinet with curved side silhouette, T-molding trim, curved CRT bezel and shutter.
func _arcade(kit: WornKit, block: GrayBlock, tint: String, title: String) -> void:
	block.drawn = false
	var size := block.size
	var deep := size.z * 0.5
	var high := size.y * 0.5
	var place := block.transform * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var across := place * Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO)
	# Smoothly rounded side profile (5 strictly convex sections with bevelled/curved noses).
	var side: Array[PackedVector2Array] = [
		[Vector2(-deep, -high), Vector2(deep - 0.08, -high), Vector2(deep - 0.08, -0.02), Vector2(-deep, -0.02)],
		[Vector2(-deep, -0.02), Vector2(deep - 0.08, -0.02), Vector2(deep - 0.04, 0.01), Vector2(-deep, 0.01)],
		[Vector2(-deep, 0.01), Vector2(deep - 0.04, 0.01), Vector2(deep - 0.005, 0.05), Vector2(deep - 0.005, 0.11), Vector2(deep - 0.04, 0.15), Vector2(deep - 0.24, 0.22), Vector2(-deep, 0.22)],
		[Vector2(-deep, 0.22), Vector2(deep - 0.24, 0.22), Vector2(deep - 0.33, 0.67), Vector2(-deep, 0.67)],
		[Vector2(-deep, 0.67), Vector2(deep - 0.33, 0.67), Vector2(deep - 0.12, 0.70), Vector2(deep - 0.09, 0.75), Vector2(deep - 0.09, high - 0.05), Vector2(deep - 0.15, high), Vector2(-deep + 0.05, high), Vector2(-deep, high - 0.05)],
	]
	for part in side:
		kit.prism("shell", part, size.x - 0.064, across)
		for way: float in [-1.0, 1.0]:
			kit.prism(tint, part, 0.032, across * ShipKit.at(0, 0, way * (size.x * 0.5 - 0.016)))
	# Rounded rubber/cream T-molding trim running along both curved front side edges.
	var edge_pts := PackedVector3Array([
		Vector3(0, -high + 0.01, deep - 0.08),
		Vector3(0, -0.02, deep - 0.08),
		Vector3(0, 0.05, deep - 0.008),
		Vector3(0, 0.11, deep - 0.008),
		Vector3(0, 0.15, deep - 0.042),
		Vector3(0, 0.22, deep - 0.24),
		Vector3(0, 0.67, deep - 0.33),
		Vector3(0, 0.71, deep - 0.12),
		Vector3(0, 0.76, deep - 0.092),
		Vector3(0, high - 0.05, deep - 0.092),
		Vector3(0, high - 0.004, deep - 0.15),
		Vector3(0, high - 0.004, -deep + 0.05),
	])
	for way: float in [-1.0, 1.0]:
		kit.tube("cream", 0.011, edge_pts, place * ShipKit.at(way * (size.x * 0.5 - 0.014), 0, 0), false, 0.5, 0.0, 6)
	# Rounded CRT monitor bezel + slightly curved dark glass screen.
	var tilt := -atan2(0.09, 0.45)
	var screen := place * ShipKit.at(0, 0.445, deep - 0.285, Vector3(tilt, 0, 0))
	SoftParts.rounded_box(kit, "cream", Vector3(size.x - 0.08, 0.44, 0.024), 0.012, screen * ShipKit.at(0, 0, 0.006), 0.48, 0.0, 2)
	SoftParts.rounded_box(kit, "rubber", Vector3(size.x - 0.20, 0.34, 0.028), 0.012, screen * ShipKit.at(0, 0, 0.012), 0.22, 0.0, 3, Vector3(0, 0, 0.01))
	kit.sticker(Vector2(0.34, 0.09), screen * ShipKit.at(0, -0.02, 0.028), "paper", "OUT OF ORDER")
	# Rounded roll-down shutter over the controls.
	var shutter := place * ShipKit.at(0, 0.175, deep - 0.135, Vector3(-atan2(0.20, 0.09), 0, 0))
	for i in 5:
		SoftParts.rounded_box(kit, "alloy", Vector3(size.x - 0.12, 0.038, 0.016), 0.006, shutter * ShipKit.at(0, (i - 2) * 0.042, 0.004), 0.45, 0.3, 2)
	# Rounded marquee box.
	SoftParts.rounded_box(kit, "bone", Vector3(size.x - 0.08, 0.17, 0.024), 0.01, place * ShipKit.at(0, 0.79, deep - 0.093), 0.5, 0.0, 2)
	kit.stencil(title, place * ShipKit.at(0, 0.79, deep - 0.080), 0.085, "warning")
	# Rounded coin door.
	SoftParts.rounded_box(kit, "gun", Vector3(0.30, 0.34, 0.024), 0.01, place * ShipKit.at(0, -0.45, deep - 0.075), 0.55, 0.0, 2)
	kit.plate("soot", Vector2(0.05, 0.008), place * ShipKit.at(0, -0.36, deep - 0.062), 0.002, 0.8)


# --- What makes it theirs ------------------------------------------------------------------------------

## A block as seen from its front: X along it, Y up, Z out of it, from the middle of its foot.
static func _front(block: GrayBlock, turn := 0.0) -> Transform3D:
	var deep := block.size.z / 2.0
	return block.transform * Transform3D(Basis(Vector3.UP, turn), Vector3.DOWN * block.size.y / 2.0) * ShipKit.at(0, 0, deep)


## A chunky crew-sized mug (default ~1.6x old size) with a bold handle and optional coffee inside.
static func _mug(kit: WornKit, tint: String, place: Transform3D, handle := true, scale := 1.0, coffee := -1.0) -> void:
	var r := 0.054 * scale
	var h := 0.132 * scale
	kit.turned(tint, [Vector2(r * 0.9, 0), Vector2(r, h * 0.12), Vector2(r * 1.02, h), Vector2(r * 0.84, h), Vector2(r * 0.8, h * 0.2), Vector2(0, h * 0.2)], place, 0.48, 0.0, 16)
	if coffee >= 0.0:
		var cy := h * lerpf(0.3, 0.82, coffee)
		kit.turned("soot", [Vector2(r * 0.82, cy), Vector2(0, cy)], place, 0.22, 0.0, 14)
	if handle:
		kit.tube(tint, 0.01 * scale, [
			Vector3(0, r * 0.88, h * 0.78),
			Vector3(0, r * 1.68, h * 0.74),
			Vector3(0, r * 1.72, h * 0.34),
			Vector3(0, r * 0.88, h * 0.24),
		], place, true, 0.48, 0.0, 8)


## Rounded 1950s fridge tucked in the galley beside the pantry door, clear of every window.
func _fridge(kit: WornKit) -> void:
	SoftParts.fridge_1950s(kit, get_node("Fridge"), PI)


## Low rounded coffee sideboard in the fore-port corner the fridge left, well under the window.
func _corner_chest(kit: WornKit) -> void:
	var block: GrayBlock = get_node("CornerChest")
	var size := block.size
	var on := _front(block)
	var cab_h := 0.68
	var foot_h := 0.06
	# Four stubby feet.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.turned("gun", [Vector2(0.032, 0), Vector2(0.026, foot_h + 0.01)],
				on * ShipKit.at(sx * (size.x * 0.5 - 0.1), 0, -size.z * 0.5 + sz * (size.z * 0.5 - 0.09), Vector3(-PI * 0.5, 0, 0)), 0.55, 0.0, 10)
	# Rounded wooden sideboard body + cream rounded top with alloy edge band.
	SoftParts.rounded_box(kit, "umber", Vector3(size.x - 0.02, cab_h - foot_h - 0.04, size.z - 0.04), 0.03,
		on * ShipKit.at(0, foot_h + (cab_h - foot_h - 0.04) * 0.5, -size.z * 0.5), 0.58, 0.0, 2)
	SoftParts.rounded_tabletop(kit, "cream", "alloy", Vector3(size.x, 0.042, size.z), 0.06,
		on * ShipKit.at(0, cab_h - 0.021, -size.z * 0.5), false)
	for i in 2:
		var dx := (i - 0.5) * (size.x - 0.10) * 0.5
		var dw := (size.x - 0.14) * 0.5
		SoftParts.rounded_box(kit, ["petrol", "olive"][i], Vector3(dw, cab_h - foot_h - 0.12, 0.024), 0.01,
			on * ShipKit.at(dx, foot_h + (cab_h - foot_h - 0.04) * 0.5, -0.015), 0.52, 0.0, 2)
		kit.block("brass", Vector3(0.018, 0.10, 0.016), on * ShipKit.at(dx + (0.5 - i) * (dw - 0.07), foot_h + 0.34, 0.002), 0.42, 0.45)
	# On top: a chunky crew coffee percolator/urn, a sugar canister, and a big mug (total <= 0.92 m).
	var up := Vector3(-PI * 0.5, 0, 0)
	var urn := on * ShipKit.at(-0.18, cab_h, -size.z * 0.5, up)
	kit.turned("alloy", [Vector2(0.095, 0), Vector2(0.105, 0.02), Vector2(0.09, 0.03), Vector2(0.10, 0.16), Vector2(0.09, 0.18), Vector2(0.095, 0.195), Vector2(0.03, 0.22), Vector2(0, 0.22)], urn, 0.38, 0.45, 18)
	kit.turned("rubber", [Vector2(0.022, 0.22), Vector2(0.018, 0.24), Vector2(0, 0.24)], urn, 0.7, 0.0, 10)
	kit.tube("rubber", 0.01, [Vector3(0.095, 0, 0.155), Vector3(0.145, 0, 0.145), Vector3(0.145, 0, 0.065), Vector3(0.095, 0, 0.055)], urn, true, 0.7, 0.0, 6)
	kit.tube("brass", 0.01, [Vector3(-0.095, 0, 0.07), Vector3(-0.135, 0, 0.07), Vector3(-0.135, 0, 0.045)], urn, false, 0.42, 0.45, 8)
	kit.turned("sand", [Vector2(0.062, 0), Vector2(0.062, 0.14), Vector2(0.056, 0.155), Vector2(0, 0.155)], on * ShipKit.at(0.07, cab_h, -size.z * 0.5 - 0.02, up), 0.5, 0.0, 16)
	_mug(kit, "oxide", on * ShipKit.at(0.24, cab_h, -size.z * 0.5 + 0.02, up) * ShipKit.at(0, 0, 0, Vector3(0, 0, 0.8)), true, 0.92, -1.0)


## Books, games and a radio on top, flat against the fore wall clear of the starboard window.
func _bookcase(kit: WornKit) -> void:
	const CASE := 1.48
	const TINTS: Array[String] = ["oxide", "navy", "sand", "petrol", "olive", "paper", "warning", "navy", "olive", "oxide"]
	var block: GrayBlock = get_node("Bookcase")
	var size := block.size
	var on := _front(block)
	var random := RandomNumberGenerator.new()
	random.seed = 8
	kit.block("umber", Vector3(size.x - 0.072, CASE - 0.034, 0.028), on * ShipKit.at(0, (CASE - 0.034) / 2.0, 0.014 - size.z))
	for way: float in [-1.0, 1.0]:
		SoftParts.rounded_box(kit, "umber", Vector3(0.036, CASE - 0.034, size.z), 0.012,
			on * ShipKit.at(way * (size.x / 2.0 - 0.018), (CASE - 0.034) / 2.0, -size.z / 2.0), 0.58, 0.0, 2)
	for i in 5:
		var y: float = [0.08, 0.43, 0.78, 1.13, CASE - 0.017][i]
		var shelf_w := size.x if i == 4 else size.x - 0.072
		var shelf_d := size.z if i == 4 else size.z - 0.028
		var shelf_z := -size.z / 2.0 if i == 4 else -size.z / 2.0 + 0.014
		SoftParts.rounded_box(kit, "umber", Vector3(shelf_w, 0.034, shelf_d), 0.01,
			on * ShipKit.at(0, y, shelf_z), 0.58, 0.0, 2)
		if i == 4:
			continue
		kit.tube("brass", 0.006, [on * Vector3(-size.x / 2.0 + 0.03, y + 0.11, -0.015), on * Vector3(size.x / 2.0 - 0.03, y + 0.11, -0.015)], Transform3D.IDENTITY, false, 0.42, 0.45, 6)
		if i == 1:  # Boxes of games, lying.
			for k in 3:
				kit.block(TINTS[k * 2 + 1], Vector3(0.46 - k * 0.04, 0.068, 0.30), on * ShipKit.at(-0.05 + k * 0.03, y + 0.052 + k * 0.07, -0.22, Vector3(0, 0.06 * (k - 1), 0)))
			continue
		var x := -size.x / 2.0 + 0.045
		while x < size.x / 2.0 - 0.09:
			var wide := random.randf_range(0.026, 0.055)
			var high := random.randf_range(0.19, 0.27)
			if random.randf() > 0.1:
				kit.block(TINTS[random.randi() % TINTS.size()], Vector3(wide, high, 0.2), on * ShipKit.at(x + wide / 2.0, y + 0.017 + high / 2.0, -0.15), 0.7)
			x += wide + 0.003
	var radio := on * ShipKit.at(-0.04, CASE + 0.14, -0.20, Vector3(0, 0.12, 0))
	SoftParts.rounded_box(kit, "oxide", Vector3(0.46, 0.26, 0.18), 0.042, radio, 0.48, 0.0, 3)
	kit.vent("cream", Vector2(0.2, 0.17), radio * ShipKit.at(-0.09, 0, 0.088))
	kit.lamp("amber", Vector3(0.13, 0.04, 0.006), radio * ShipKit.at(0.11, 0.05, 0.092), 0.35)
	for x: float in [0.075, 0.145]:
		kit.turned("cream", [Vector2(0.022, 0), Vector2(0.018, 0.018), Vector2(0, 0.018)], radio * ShipKit.at(x, -0.045, 0.088), 0.5, 0.0, 12)


## Open shelves of plates, pans, big mugs and tins beside the fridge and pantry door.
func _cupboard(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Cupboard")
	var size := block.size
	var on := _front(block, PI)
	kit.block("gun", Vector3(size.x - 0.02, size.y - 0.02, 0.02), on * ShipKit.at(0, size.y / 2.0, 0.01 - size.z))
	for way: float in [-1.0, 1.0]:
		SoftParts.rounded_box(kit, "putty", Vector3(0.036, size.y, size.z), 0.01,
			on * ShipKit.at(way * (size.x / 2.0 - 0.018), size.y / 2.0, -size.z / 2.0), 0.55, 0.0, 2)
	for y: float in [0.05, 0.78, 1.15, 1.52, size.y - 0.02]:
		SoftParts.rounded_box(kit, "putty", Vector3(size.x - 0.06, 0.036, size.z), 0.01,
			on * ShipKit.at(0, y, -size.z / 2.0), 0.55, 0.0, 2)
	for y: float in [0.87, 1.24, 1.61]:
		kit.tube("brass", 0.006, [on * Vector3(-size.x / 2.0 + 0.03, y, -0.012), on * Vector3(size.x / 2.0 - 0.03, y, -0.012)], Transform3D.IDENTITY, false, 0.42, 0.45, 6)
	for i in 2:  # Rounded lower doors.
		var door := on * ShipKit.at((i - 0.5) * (size.x - 0.08) / 2.0, 0.42, -0.018)
		SoftParts.rounded_box(kit, ["petrol", "bone"][i], Vector3((size.x - 0.12) / 2.0, 0.66, 0.022), 0.008, door, 0.52, 0.0, 2)
		kit.block("alloy", Vector3(0.02, 0.13, 0.02), door * ShipKit.at((0.5 - i) * 0.42, 0.12, 0.014), 0.45, 0.35)
	var up := Vector3(-PI / 2.0, 0, 0)
	# Bigger plates in stacks + stew pot.
	for i in 2:
		for k in 5 - i:
			kit.turned(["cream", "sand"][i], [Vector2(0.10, 0), Vector2(0.155, 0.015), Vector2(0.15, 0.02), Vector2(0, 0.008)],
				on * ShipKit.at(-0.34 + i * 0.35, 0.80 + k * 0.019, -0.20, up), 0.5, 0.0, 20)
	kit.turned("oxide", [Vector2(0.145, 0), Vector2(0.155, 0.19), Vector2(0.135, 0.21), Vector2(0.024, 0.235), Vector2(0.024, 0.26), Vector2(0, 0.26)],
		on * ShipKit.at(0.37, 0.80, -0.20, up), 0.5, 0.0, 20)
	# Bigger chunky mugs with handles + steel bowl.
	for i in 4:
		_mug(kit, JARS[i], on * ShipKit.at(-0.43 + i * 0.165, 1.168, -0.17 - 0.03 * (i % 2), up) * ShipKit.at(0, 0, 0, Vector3(0, 0, 0.6 * i)), true, 1.0, -1.0)
	kit.turned("steel", [Vector2(0.11, 0), Vector2(0.165, 0.12), Vector2(0.155, 0.12), Vector2(0.10, 0.015), Vector2(0, 0.015)],
		on * ShipKit.at(0.36, 1.168, -0.20, up), 0.4, 0.5, 20)
	for i in 4:
		var high: float = [0.22, 0.28, 0.18, 0.25][i]
		kit.turned(JARS[(i * 3) % JARS.size()], [Vector2(0.088, 0), Vector2(0.088, high), Vector2(0.078, high + 0.022), Vector2(0, high + 0.022)],
			on * ShipKit.at(-0.39 + i * 0.255, 1.538, -0.19, up), 0.5, 0.0, 16)


## An old music machine with a round top. It only hums.
func _jukebox(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Jukebox")
	var size := block.size
	var on := _front(block, PI)
	var arch := func(wide: float, high: float) -> PackedVector2Array:
		var out := PackedVector2Array([Vector2(-wide / 2.0, 0), Vector2(wide / 2.0, 0)])
		for k in 9:
			var way := Vector2.from_angle(PI * k / 8.0)
			out.append(Vector2(way.x * wide / 2.0, high - wide / 2.0 + way.y * wide / 2.0))
		return out
	kit.prism("umber", arch.call(size.x, size.y), size.z - 0.06, on * ShipKit.at(0, 0, -size.z / 2.0 - 0.03))
	kit.prism("oxide", arch.call(size.x - 0.1, size.y - 0.06), 0.03, on * ShipKit.at(0, 0, -0.045))
	for part: Array in [["screen", 0.36, 0.42], ["amber", 0.305, 0.34]]:
		var points := PackedVector3Array([Vector3(part[1], 0.5, -0.022)])
		for k in 9:
			var way: Vector2 = Vector2.from_angle(PI * k / 8.0) * part[1]
			points.append(Vector3(way.x, size.y - 0.44 + way.y, -0.022))
		points.append(Vector3(-part[1], 0.5, -0.022))
		for k in points.size() - 1:
			kit._add(WornKit.LAMP, WornKit._tube([points[k], points[k + 1]], 0.014, false, 8), on, part[0], 0.0, 0.0, part[2])
	kit.plate("soot", Vector2(0.5, 0.34), on * ShipKit.at(0, 1.13, -0.03), 0.006, 0.4)
	kit.turned("rubber", [Vector2(0.14, 0), Vector2(0.14, 0.006), Vector2(0, 0.006)], on * ShipKit.at(0, 1.13, -0.024), 0.3, 0.0, 28)
	kit.turned("sand", [Vector2(0.045, 0), Vector2(0.045, 0.004), Vector2(0, 0.004)], on * ShipKit.at(0, 1.13, -0.018), 0.5, 0.0, 16)
	for i in 10:
		kit.block("cream", Vector3(0.036, 0.028, 0.014), on * ShipKit.at(-0.2 + i * 0.0445, 0.87, -0.022), 0.4)
	kit.plate("steel", Vector2(0.56, 0.1), on * ShipKit.at(0, 0.76, -0.03), 0.012)
	kit.stencil("HUMDINGER", on * ShipKit.at(0, 0.76, -0.018), 0.05, "warning")
	kit.vent("sand", Vector2(0.52, 0.5), on * ShipKit.at(0, 0.38, -0.055))


## A big one in a round drum, with BASIL wrapped cleanly around its curved side.
func _plant(kit: WornKit) -> void:
	const DRUM := 0.52
	var block: GrayBlock = get_node("Plant")
	var foot := block.transform * ShipKit.at(0, -block.size.y / 2.0, 0)
	var up := foot * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0))
	kit.turned("petrol", [Vector2(0.27, 0), Vector2(0.27, 0.16), Vector2(0.285, 0.17), Vector2(0.285, 0.19), Vector2(0.27, 0.2), Vector2(0.27, 0.36), Vector2(0.285, 0.37), Vector2(0.285, 0.39),
		Vector2(0.27, 0.4), Vector2(0.27, DRUM), Vector2(0.245, DRUM), Vector2(0.245, DRUM - 0.06), Vector2(0, DRUM - 0.06)], up, 0.55, 0.0, 24)
	# Round soil bed filling the drum.
	kit.turned("soot", [Vector2(0.244, 0), Vector2(0.244, 0.014), Vector2(0, 0.014)], up * ShipKit.at(0, 0, DRUM - 0.058), 0.92, 0.0, 24)
	# Curved stencil wrapped smoothly onto the drum's radius (0.274 m = 4 mm proud of 0.27 m drum).
	SoftParts.curved_stencil(kit, "BASIL", 0.274, foot * Transform3D(Basis(Vector3.UP, PI + 0.5), Vector3(0, 0.28, 0)), 0.072, "letters")
	var random := RandomNumberGenerator.new()
	random.seed = 12
	for i in 17:
		var turn := i * 2.4
		var high := lerpf(1.32, 0.42, i / 16.0) * random.randf_range(0.92, 1.0)
		var out := lerpf(0.1, 0.3, i / 16.0)
		var way := Vector3(cos(turn), 0, sin(turn))
		var top := Vector3.UP * (DRUM + high * 0.72) + way * out * 0.55
		kit.tube("leaf_dark", 0.008, [foot * (Vector3.UP * (DRUM - 0.06) + way * 0.05), foot * (Vector3.UP * (DRUM + high * 0.4) + way * out * 0.25), foot * top], Transform3D.IDENTITY, true, 0.7, 0.0, 5)
		var long := random.randf_range(0.24, 0.32)
		var along := (way * 0.42 + Vector3.UP * lerpf(0.9, 0.25, i / 16.0)).normalized()
		var across := along.cross(Vector3.UP).normalized()
		var leaf := Transform3D(Basis(across, along, across.cross(along)), top)
		var wide := long * 0.21
		for half: float in [-1.0, 1.0]:
			var shape: PackedVector2Array = [Vector2(0, 0), Vector2(wide * 0.8, long * 0.28), Vector2(wide, long * 0.5), Vector2(wide * 0.6, long * 0.8), Vector2(0, long)]
			if half < 0.0:
				for k in shape.size():
					shape[k].x *= -1.0
				shape.reverse()
			kit.prism("leaf" if i % 3 else "leaf_dark", shape, 0.004, foot * leaf * Transform3D(Basis(Vector3.UP, half * -0.45), Vector3.ZERO), PackedVector2Array(), 0.8)


## Supper's things (scaled ~1.6x for bulky crew gloves), plus puffy cushions and draped blanket.
func _on_table(kit: WornKit) -> void:
	var up := Vector3(-PI / 2.0, 0, 0)
	var block: GrayBlock = get_node("Tray")
	var size := block.size
	var on := block.transform * ShipKit.at(0, -size.y / 2.0, 0)
	# Rounded wooden serving tray with raised rim and carry handles.
	SoftParts.rounded_box(kit, "umber", Vector3(size.x, 0.018, size.z), 0.008, on * ShipKit.at(0, 0.009, 0), 0.6, 0.0, 2)
	for way: float in [-1.0, 1.0]:
		SoftParts.rounded_box(kit, "umber", Vector3(size.x, 0.044, 0.018), 0.007, on * ShipKit.at(0, 0.040, way * (size.z * 0.5 - 0.009)), 0.6, 0.0, 2)
		SoftParts.rounded_box(kit, "umber", Vector3(0.018, 0.044, size.z - 0.036), 0.007, on * ShipKit.at(way * (size.x * 0.5 - 0.009), 0.040, 0), 0.6, 0.0, 2)
		kit.tube("iron", 0.009, [Vector3(way * (size.x * 0.5 - 0.012), 0.048, -0.09), Vector3(way * (size.x * 0.5 - 0.012), 0.088, -0.07),
			Vector3(way * (size.x * 0.5 - 0.012), 0.088, 0.07), Vector3(way * (size.x * 0.5 - 0.012), 0.048, 0.09)], on, true, 0.42, 0.45, 6)
	# Big stew pot with side handles and domed lid.
	var pot_at := on * ShipKit.at(-0.56, 0.018, 0, up)
	kit.turned("alloy", [Vector2(0.17, 0), Vector2(0.215, 0.19), Vector2(0.222, 0.19), Vector2(0.215, 0.212), Vector2(0.035, 0.255), Vector2(0.035, 0.29), Vector2(0, 0.29)], pot_at, 0.4, 0.45, 24)
	for side: float in [-1.0, 1.0]:
		kit.tube("iron", 0.011, [Vector3(0, side * 0.205, 0.155), Vector3(0, side * 0.255, 0.155), Vector3(0, side * 0.255, 0.115), Vector3(0, side * 0.20, 0.115)], pot_at, true, 0.42, 0.45, 6)
	# Stack of 4 big chunky bowls.
	for k in 4:
		kit.turned("sand", [Vector2(0.082, 0), Vector2(0.15, 0.072), Vector2(0.138, 0.072), Vector2(0.075, 0.016), Vector2(0, 0.016)],
			on * ShipKit.at(-0.14, 0.018 + k * 0.032, 0.02, up), 0.5, 0.0, 20)
	# Four bigger condiment bottles with corks/caps (label replaces middle band so no surfaces overlap).
	for i in 4:
		var high: float = [0.24, 0.19, 0.27, 0.16][i]
		var bp := on * ShipKit.at(0.18 + i * 0.115, 0.018, 0.09 * (i % 2) - 0.045, up)
		var btint: String = ["warning", "olive", "sand", "steel"][i]
		kit.turned(btint, [Vector2(0.042, 0), Vector2(0.042, high * 0.2)], bp, 0.5, 0.0, 14)
		kit.turned("paper", [Vector2(0.043, high * 0.2), Vector2(0.043, high * 0.48)], bp, 0.85, 0.0, 14)
		kit.turned(btint, [Vector2(0.042, high * 0.48), Vector2(0.042, high * 0.58), Vector2(0.019, high * 0.78), Vector2(0.019, high), Vector2(0, high)], bp, 0.5, 0.0, 14)
	# Napkin holder box.
	SoftParts.rounded_box(kit, "paper", Vector3(0.15, 0.14, 0.16), 0.012, on * ShipKit.at(0.72, 0.088, 0), 0.88, 0.0, 2)
	# Three crew-sized mugs with handles & coffee + three big plates beside them.
	var mug_turns: Array[float] = [0.4, -0.7, 2.3]
	var coffees: Array[float] = [0.85, 0.45, 0.15]
	for i in 3:
		var mug: GrayBlock = get_node("Mug%d" % (i + 1))
		var foot := mug.transform * ShipKit.at(0, -mug.size.y / 2.0, 0)
		_mug(kit, ["oxide", "petrol", "sand"][i], foot * ShipKit.at(0, 0, 0, up) * ShipKit.at(0, 0, 0, Vector3(0, 0, mug_turns[i])), true, 1.0, coffees[i])
		var plate_b: GrayBlock = get_node("Plate%d" % (i + 1))
		var pfoot := plate_b.transform * ShipKit.at(0, -plate_b.size.y / 2.0, 0) * ShipKit.at(0, 0, 0, up)
		kit.turned(["petrol", "oxide", "olive"][i], [Vector2(0.125, 0), Vector2(0.192, 0.015), Vector2(0.185, 0.019), Vector2(0.118, 0.007), Vector2(0, 0.007)], pfoot, 0.45, 0.0, 24)
	# A game of cards nobody finished, spread cleanly on the low table.
	var low_table: GrayBlock = get_node("LowTable")
	var card_spots: Array = [
		Vector3(-0.34, 0.18, 0.25), Vector3(-0.22, 0.27, -0.18), Vector3(-0.08, 0.22, 0.42),
		Vector3(0.06, 0.29, -0.35), Vector3(0.20, 0.21, 0.15), Vector3(-0.30, 0.03, -0.48),
		Vector3(0.24, 0.07, 0.60),
	]
	for i in card_spots.size():
		var c: Vector3 = card_spots[i]
		kit.block(["paper", "letters", "warning"][i % 3], Vector3(0.082, 0.0025, 0.118),
			low_table.transform * ShipKit.at(c.x, low_table.size.y / 2.0 + 0.0055, c.y, Vector3(0, c.z, 0)), 0.8)
	# Real puffy throw pillows with pinched seams, piping and center buttons!
	for i in 2:
		var cushion: GrayBlock = get_node("Cushion%d" % (i + 1))
		var along_x := i == 0
		var face := cushion.transform * ShipKit.at(0, 0, 0, Vector3(0, 0.0 if along_x else -PI / 2.0, 0))
		var wide := maxf(cushion.size.x, cushion.size.z)
		var thick := minf(cushion.size.x, cushion.size.z)
		SoftParts.throw_pillow(kit, ["wool", "wool_blue"][i], ["rug_dark", "wool"][i], Vector3(wide, cushion.size.y, thick), face)
	# Striped woven blanket draped in soft vertical folds over CouchAftBack!
	var back: GrayBlock = get_node("CouchAftBack")
	var bplace := back.transform * ShipKit.at(-0.29, back.size.y * 0.5, 0, Vector3(0, PI, 0))
	SoftParts.draped_blanket(kit, ["wool_blue", "wool", "wool_blue", "rug", "wool_blue"], 0.66, back.size.z * 0.5, 0.38, 0.29, bplace)


## A proper dartboard, board of pictures and notes, six bigger mugs on hooks, clock and posters.
func _on_walls(kit: WornKit) -> void:
	var fore := flat_wall("fore", wall_at("fore"), -10.0, 10.0, _low, _low + WALL)  # So X is 10 more than the ship's.
	var aft := flat_wall("aft", wall_at("aft"), -10.0, 10.0, _low, _low + WALL)
	var off := V2Panels.DEPTH + 0.012
	# Proper bristle dartboard with 20 wedges, double/triple rings, wires, numbers, darts and holes.
	SoftParts.dartboard(kit, fore.at(12.0, 1.74, off))
	# Pictures and notes.
	var board := fore.at(13.75, 1.76, off)
	kit.plate("umber", Vector2(1.5, 0.86), board, 0.025)
	kit.plate("wool", Vector2(1.42, 0.78), board * ShipKit.at(0, 0, 0.025), 0.004, 0.95)
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for i in 11:
		var at := Vector2(-0.56 + (i % 4) * 0.36 + random.randf_range(-0.025, 0.025), 0.24 - (i / 4) * 0.25 + random.randf_range(-0.015, 0.015))
		var place := board * ShipKit.at(at.x, at.y, 0.033, Vector3(0, 0, random.randf_range(-0.1, 0.1)))
		if i in [2, 7, 9]:
			kit.sticker(Vector2(0.26, 0.12), place, "paper", ["RENT IS DUE", "WHO TOOK MY SPOON", "SING QUIETER"][[2, 7, 9].find(i)])
			kit.turned("warning", [Vector2(0.008, 0), Vector2(0.008, 0.01), Vector2(0, 0.01)], place * ShipKit.at(0, 0.048, 0.004), 0.5, 0.0, 8)
		else:
			var size := Vector2(0.19, 0.15) if i % 2 else Vector2(0.15, 0.19)
			kit.plate("letters", size, place, 0.0035, 0.8)
			kit.plate(["navy", "petrol", "oxide", "sand", "olive"][i % 5], size - Vector2(0.026, 0.04), place * ShipKit.at(0, 0.008, 0.0035), 0.0035, 0.5)
			kit.turned(["sand", "letters", "leaf", "oxide"][i % 4], [Vector2(0.028, 0), Vector2(0.028, 0.0035), Vector2(0, 0.0035)], place * ShipKit.at(0.015, 0.0, 0.007), 0.6, 0.0, 14)
			kit.turned("warning", [Vector2(0.008, 0), Vector2(0.008, 0.01), Vector2(0, 0.01)], place * ShipKit.at(0, 0.055, 0.007), 0.5, 0.0, 8)
	# Bigger mugs on hooks (fore port steel panel is at DEPTH = 0.035, so mugs stay <= 0.118 m off wall!).
	var hooks := fore.at(7.92, 1.84, V2Panels.DEPTH)
	kit.plate("umber", Vector2(1.36, 0.13), hooks * ShipKit.at(0, 0.06, 0), 0.012)
	for i in 6:
		var hook := hooks * ShipKit.at(-0.54 + i * 0.216, 0.05, 0.012)
		kit.tube("brass", 0.006, [hook * Vector3.ZERO, hook * Vector3(0, -0.012, 0.032), hook * Vector3(0, 0.012, 0.038)], Transform3D.IDENTITY, true, 0.42, 0.45, 6)
		if i != 4:  # Somebody's drinking.
			# Radius 0.040 m centered at z = 0.035 + 0.042 = 0.077 -> max off wall = 0.117 m < 0.12 m!
			var mplace := hook * ShipKit.at(-0.062, -0.112, 0.030, Vector3(-PI / 2.0, 0, 0)) * ShipKit.at(0, 0, 0, Vector3(0, 0, -PI / 2.0))
			_mug_hung(kit, ["oxide", "petrol", "sand", "olive", "navy", "cream"][i], mplace)
	# To aft: posters on both sides of a clock.
	var clock := aft.at(10.0, 1.95, off)
	kit.turned("gun", [Vector2(0.2, 0), Vector2(0.2, 0.035), Vector2(0.175, 0.035), Vector2(0.175, 0.018), Vector2(0, 0.018)], clock, 0.5, 0.0, 28)
	kit.turned("letters", [Vector2(0.172, 0.018), Vector2(0.172, 0.02), Vector2(0, 0.02)], clock, 0.7, 0.0, 28)
	for i in 12:
		kit.block("ink", Vector3(0.008, 0.024 if i % 3 else 0.04, 0.002), clock * ShipKit.at(0, 0, 0.023, Vector3(0, 0, i * PI / 6.0)) * ShipKit.at(0, 0.142, 0))
	kit.block("ink", Vector3(0.012, 0.09, 0.003), clock * ShipKit.at(0, 0, 0.0265, Vector3(0, 0, -1.05)) * ShipKit.at(0, 0.035, 0))
	kit.block("ink", Vector3(0.008, 0.13, 0.003), clock * ShipKit.at(0, 0, 0.031, Vector3(0, 0, 0.9)) * ShipKit.at(0, 0.055, 0))
	_poster(kit, aft.at(9.05, 1.76, off) * ShipKit.at(0, 0, 0, Vector3(0, 0, 0.012)), "navy", "sand", "SEE THE RINGS", true)
	_poster(kit, aft.at(10.95, 1.74, off) * ShipKit.at(0, 0, 0, Vector3(0, 0, -0.02)), "oxide", "letters", "TWO MOONS DINER", false)


## Tall chunky mug on a wall hook (0.040 m radius, 0.128 m tall, bold side handle) staying <= 12 cm off wall.
static func _mug_hung(kit: WornKit, tint: String, place: Transform3D) -> void:
	const R := 0.040
	const H := 0.128
	kit.turned(tint, [Vector2(R * 0.9, 0), Vector2(R, H * 0.12), Vector2(R, H), Vector2(R * 0.84, H), Vector2(R * 0.8, H * 0.2), Vector2(0, H * 0.2)], place, 0.48, 0.0, 14)
	kit.tube(tint, 0.009, [
		Vector3(0, R * 0.88, H * 0.80),
		Vector3(0, R * 1.95, H * 0.74),
		Vector3(0, R * 1.95, H * 0.30),
		Vector3(0, R * 0.88, H * 0.22),
	], place, true, 0.48, 0.0, 8)


## Flat shapes in a thin frame: a world, with a ring or with two moons.
func _poster(kit: WornKit, place: Transform3D, ground: String, world: String, text: String, ringed: bool) -> void:
	const SIZE := Vector2(0.62, 0.86)
	kit.plate("umber", SIZE + Vector2.ONE * 0.04, place, 0.012)
	kit.plate(ground, SIZE, place * ShipKit.at(0, 0, 0.012), 0.003, 0.8)
	var disc := func(radius: float, at: Vector2, tint: String, z: float) -> void:
		kit.turned(tint, [Vector2(radius, 0), Vector2(radius, 0.0035), Vector2(0, 0.0035)], place * ShipKit.at(at.x, at.y, 0.015 + z), 0.8, 0.0, 30)
	disc.call(0.17, Vector2(0, 0.1), world, 0.0)
	disc.call(0.13, Vector2(-0.03, 0.12), "rug" if ringed else "sand", 0.0035)
	if ringed:
		for i in 2:
			kit.block(["letters", "oxide"][i], Vector3(0.56 - i * 0.08, 0.016, 0.003), place * ShipKit.at(0, 0.1 - i * 0.03, 0.024, Vector3(0, 0, 0.3)), 0.8)
	else:
		disc.call(0.045, Vector2(0.2, 0.31), "letters", 0.0)
		disc.call(0.03, Vector2(-0.22, -0.06), "navy", 0.0)
	kit.sticker(Vector2(0.56, 0.13), place * ShipKit.at(0, -0.32, 0.016), "paper", text)
