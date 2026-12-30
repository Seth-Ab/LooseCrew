extends WornRoom
## The bridge (#221): an eight-sided room behind a heavy frame, and fore of that the pilots' pit
## under a big glass nose of flat panes. Four angled teal crew desks with padded swivel chairs
## (including the contract and maintenance stations) face forward over the pit, a holographic
## star projector with a glowing cone of light stands to port, yellow grab rails line the pit
## edge and projector, overhead looms and utility lamps sit over the pilots, and aft stand crew
## lockers, a chart tube rack, a fire extinguisher, a padded bench and flight coats.
##
## The nose's measurements are in the layout, and V2Room builds what's solid of it. The pilot's
## desk, the star chart, the flight lever and the contract terminal are the ship's own
## (v2_bridge_console.tscn, v2_contract_terminal.tscn), not this room's.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")
const RAIL_SCENE := preload("res://scenes/ship/grip_rail.tscn")
## The side wall with a long lamp where it leans in, counted from the bow.
const LAMP_WALL := 1
const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"}
const CEILING_TINTS: Array[String] = ["ash", "umber", "putty", "umber", "gun"]
## Where the walls start to be cut up into pieces over the panels.
const PANELS := 2.0
## The wall with the door goes on higher, over the frame.
const AFT_PANELS := 2.4
## What's left clear at both ends of a wall, for the post in the corner.
const CORNER := 0.035
## Aft it's more, or its kick plate runs into the side walls'.
const AFT_CORNER := 0.06
const LAMPS: Array[Vector2] = [Vector2(-1.9, -18.4), Vector2(1.9, -18.4)]
## Where the code book hangs (CodeBookHook), along its wall from the middle of it, and how high.
const HOOK_AT := Vector2(-5.012, -19.241)
const HOOK_CLEAR := Rect2(-0.19, 1.28, 0.38, 0.46)

var _low := 0.0
var _pit := 0.0
var _fore := 0.0  # Where the pit and the glass start.
var _bend := 0.0


## The nose has no slopes, but panes and panels that lean: how far a place in it is from the nearest.
func off_slopes(at: Vector3) -> float:
	var out := super(at)
	if at.z < V2Layout.data.nose.z:
		for pane: Array in nose_panes():
			out = minf(out, maxf(0.0, (at - pane[0][0]).dot(pane[1])))
	return out


func _dress() -> void:
	_low = V2Layout.floor_y(room)
	_pit = V2Layout.data.nose.pit
	_fore = V2Layout.data.nose.z
	_bend = V2Layout.leans_from(room)
	var walls := _kit_of(221)
	_side_walls(walls)
	_aft_wall(walls)
	_corners(walls)
	_ceiling(walls)
	_deck(walls)
	_dress_doorways(walls, AFT_PANELS)
	_add(walls, "Dressing")
	var nose := _kit_of(223)
	_portal(nose)
	_under_glass(nose)
	_pit_deck(nose)
	_add(nose, "Nose")
	var things := _kit_of(222)
	_overhead_lamps(things)
	_looms(things)
	for name: String in ["SeatPort", "SeatStarboard"]:
		_seat(things, name)
	_projector(things)
	_captain_dais(things)
	_build_chair(things, get_node("CaptainSeat"), get_node("CaptainSeatBack"), "vinyl", "rug_dark", "sand", false, "CAPT")
	_crew_desk(things, get_node("SideDesk"), get_node("SideScreens"), "systems")
	_contract_wings(things)
	_crew_desk(things, get_node("NavDesk"), get_node("NavScreens"), "nav")
	_crew_desk(things, get_node("Terminal"), get_node("TerminalScreens"), "maintenance")
	for i in range(1, 5):
		_crew_chair(things, "CrewSeat%d" % i, "CrewSeatBack%d" % i, i)
	_lockers(things)
	_chart_rack(things)
	_extinguisher(things)
	_bench(things)
	_coats(things)
	_floor_ducts(things)
	_on_walls(things)
	_add(things, "Furniture")
	_charm()
	_alarm_lenses()


## Adds the bridge's extra yellow grab rails (ring around central ship-hologram pedestal &
## pit-edge rails) into `Rails`, then dresses all bridge rails and adds stanchions/brackets.
func _dress_rails() -> void:
	var rails := get_node_or_null("../../Rails")
	if rails != null:
		_add_ring_rail(rails, "BridgePedestalRing", Vector3(0.0, _low + 0.86, -19.50), 0.61)
		_add_grip_rail(rails, "BridgePitRailPort", Vector3(-2.85, _low + 0.95, -21.02), Vector3(-0.95, _low + 0.95, -21.02))
		_add_grip_rail(rails, "BridgePitRailStarboard", Vector3(0.95, _low + 0.95, -21.02), Vector3(2.85, _low + 0.95, -21.02))
	super()
	# Add worn ring look, stanchions & mounting brackets inside a "Rails"-named mesh.
	var kit := _kit_of(224)
	# Yellow worn grab ring + 6 radial iron brackets round the central hologram pedestal.
	var ring_pts := PackedVector3Array()
	var ring_y := _low + 0.86
	for k in 25:
		var a := TAU * k / 24.0
		ring_pts.append(Vector3(cos(a) * 0.61, ring_y, -19.50 + sin(a) * 0.61))
	kit.grab_rail(ring_pts, RAIL_LOOK, false)
	for k in 6:
		var a := TAU * k / 6.0 + PI / 6.0
		var inner := Vector3(cos(a) * 0.46, ring_y, -19.50 + sin(a) * 0.46)
		var outer := Vector3(cos(a) * 0.61, ring_y, -19.50 + sin(a) * 0.61)
		kit.tube("iron", 0.016, [inner, outer], Transform3D.IDENTITY, false, 0.45, 0.45, 8)
	# Stanchions & mid knee-bar for the two pit-edge grab rails (open sightline over the pit).
	for span: Array in [[-2.85, -0.95], [0.95, 2.85]]:
		var x0: float = span[0]
		var x1: float = span[1]
		var z := -21.02
		var posts: Array[float] = [x0 + 0.04, (x0 + x1) * 0.5, x1 - 0.04]
		for px: float in posts:
			kit.tube("gun", 0.022, [Vector3(px, _low, z), Vector3(px, _low + 0.95, z)], Transform3D.IDENTITY, false, 0.5, 0.3, 8)
			kit.turned("gun", [Vector2(0.055, 0), Vector2(0.055, 0.03), Vector2(0.028, 0.05)],
				ShipKit.at(px, _low, z, Vector3(-PI / 2.0, 0, 0)), 0.5, 0.3, 10)
		kit.tube("gun", 0.016, [Vector3(x0 + 0.04, _low + 0.48, z), Vector3(x1 - 0.04, _low + 0.48, z)], Transform3D.IDENTITY, false, 0.5, 0.3, 8)
	# Heavy end-mounts tying the overhead pilot grab bar into the upper portal frame.
	var over_y := V2Room.nose_at(0, 2, 1.0).y - V2Rails.OVERHEAD.y
	var over_z := V2Room.nose_at(0, 2, 1.0).z - V2Rails.OVERHEAD.z
	for side: float in [-1.0, 1.0]:
		var end_at := Vector3(side * V2Rails.OVERHEAD.x, over_y, over_z)
		var rib_at := Vector3(side * (V2Rails.OVERHEAD.x + 0.55), over_y + 0.30, over_z + 0.25)
		kit.tube("iron", 0.018, [end_at, rib_at], Transform3D.IDENTITY, false, 0.45, 0.45, 8)
		kit.block("gun", Vector3(0.09, 0.09, 0.09), ShipKit.at(end_at.x, end_at.y, end_at.z))
	var old_rails := get_node_or_null("Rails")
	var mounts := kit.build("Rails")
	mounts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if old_rails != null:
		old_rails.add_child(mounts)
	else:
		add_child(mounts)


static func _add_grip_rail(parent: Node, title: String, from: Vector3, to: Vector3) -> void:
	if parent.has_node(title):
		return
	var rail: GripRail = RAIL_SCENE.instantiate()
	rail.name = title
	rail.length = from.distance_to(to)
	rail.transform = Transform3D(Basis(Quaternion(Vector3.UP, from.direction_to(to))), (from + to) / 2.0)
	parent.add_child(rail)


static func _add_ring_rail(parent: Node, title: String, center: Vector3, radius: float) -> void:
	if parent.has_node(title):
		return
	var rail: GripRail = RAIL_SCENE.instantiate()
	rail.name = title
	rail.position = center
	rail.ring_radius = radius
	parent.add_child(rail)


static func _kit_of(seed: int) -> WornKit:
	var kit := WornKit.new(seed)
	kit.handles = false
	kit.tidy()
	return kit


func _add(kit: WornKit, title: String) -> void:
	var mesh := kit.build(title)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


# --- Where things are ------------------------------------------------------------------------

func _top(z: float) -> float:
	return V2Layout.ceiling_y(room, z)


## Out of the glass over the pilots.
func _down() -> Vector3:
	var a := nose_at(0, 2, 1)
	var b := nose_at(1, 2, 1)
	return Vector3(0, b.z - a.z, a.y - b.y).normalized()


## Where a wall's face starts at a height.
func _at(wall: int, y: float) -> Vector3:
	var at := _corner(wall, y, false)
	return Vector3(at.x, y, at.y)


func _into(wall: int) -> Vector3:
	return Vector3(wall_faces(wall).x, 0, wall_faces(wall).y)


## A place on a wall's face, `t` of the way along it.
func _on(wall: int, t: float, y: float) -> Vector3:
	return _at(wall, y).lerp(_at(wall + 1, y), t)


## A side wall aft of the nose.
func _is_side(wall: int) -> bool:
	return not _is_end(wall) and not _is_nose(wall)


func _is_end(wall: int) -> bool:
	return absf(_into(wall).x) < 0.01


## The upright part of a wall.
func _upright(wall: int) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	var into := _into(wall)
	var x := Vector3.UP.cross(into)
	var a := _at(wall, _low)
	var b := _at(wall + 1, _low)
	out.frame = Transform3D(Basis(x, Vector3.UP, into), a if a.dot(x) < b.dot(x) else b)
	out.length = a.distance_to(b)
	out.height = PANELS
	return out


## Which of the three on its side a wall is, from the bow.
func _from_bow(wall: int) -> int:
	var number := 0
	for other in wall_count():
		if _is_side(other) and signf(_into(other).x) == signf(_into(wall).x) \
				and _on(other, 0.5, _low).z < _on(wall, 0.5, _low).z:
			number += 1
	return number


# --- Walls -----------------------------------------------------------------------------------

func _side_walls(kit: WornKit) -> void:
	for wall in wall_count():
		if not _is_side(wall):
			continue
		var on := _upright(wall)
		var behind := V2Panels.flat_part(on, Rect2(0, 0, on.length, on.height))
		behind.frame = on.frame * ShipKit.at(0, 0, -0.006)
		backing(kit, behind)
		var inner := V2Panels.flat_part(on, Rect2(CORNER, 0, on.length - 2.0 * CORNER, on.height))
		var port := on.frame.origin.x < 0.0
		match _from_bow(wall):
			0:
				V2Panels.railed(kit, inner, "moulded", PAINT)
			1:
				if port:
					_hook_wall(kit, on)
				else:
					V2Panels.railed(kit, inner, "steel", PAINT)
			_:
				V2Panels.railed(kit, inner, "steel", PAINT)
				if port:  # A locked rack of breakers, and what comes out of it.
					V2Fittings.breakers(kit, inner.at(inner.length * 0.5, 1.56, 0.018), Vector2(1.14, 0.7), 6, 17)
					for i in 3:
						var x := inner.length * 0.5 - 0.14 + i * 0.14
						kit.tube(WornKit.WIRES[i + 2], 0.016, [inner.at(x, 1.9, 0.05).origin, inner.at(x + 0.03 * i, on.height - 0.01, 0.05).origin], Transform3D.IDENTITY, false, 0.6, 0.0, 6)
		_above(kit, wall)


## What's over a side wall's panels leans well in: a big sheet with a thick band along its foot,
## or open cables between two.
func _above(kit: WornKit, wall: int) -> void:
	var top := V2Layout.top_y(room)
	var out := (_into(wall) + Vector3.DOWN).normalized()
	var part := func(t0: float, t1: float, low: float, high: float) -> PackedVector3Array:
		return PackedVector3Array([_on(wall, t0, low), _on(wall, t1, low), _on(wall, t1, high), _on(wall, t0, high)])
	var number := _from_bow(wall)
	var tint: String = ["umber", "putty", "umber"][number]
	_skin(kit, "ash", part.call(0.0, 1.0, _bend, _bend + 0.26), out, "soot", 0.045)
	var count := 1 if number == 0 else 2
	for i in count:
		_skin(kit, tint if i == 0 else "alloy", part.call(float(i) / count, float(i + 1) / count, _bend + 0.26, top), out, "soot")
	for i in 2 * count + 1:
		for y: float in [_bend + 0.06, _bend + 0.2, _bend + 0.36, top - 0.12]:
			var t := lerpf(0.07, 0.93, i / (2.0 * count))
			if count == 2 and i == 2:
				t -= 0.045
			kit.bolt(Transform3D(Basis(Quaternion(Vector3.BACK, out)), _on(wall, t, y) + out * (0.045 if y < _bend + 0.26 else 0.028)), 0.014, 0.009)
	kit.tube("gun", 0.034, [_on(wall, 0.0, _bend), _on(wall, 1.0, _bend)], Transform3D.IDENTITY, false)
	if number == LAMP_WALL:
		var place := _slope_lamp(wall)
		kit.tube_lamp(place, 1.2, "amber", true)
		var block := GrayBlock.new()  # Somebody floating there bumps into it.
		block.name = "SlopeLamp"
		block.size = Vector3(1.38, 0.21, 0.17)
		block.transform = place * ShipKit.at(0, 0, 0.06)
		block.drawn = false
		add_child(block, true)


## Where a long lamp hangs on a wall that leans in, near the pilots: X along it, Z off the wall.
func _slope_lamp(wall: int) -> Transform3D:
	var a := _on(wall, 0.0, 6.2)
	var b := _on(wall, 1.0, 6.2)
	var along := a.direction_to(b)
	var face := along.cross(_on(wall, 0.0, 6.6) - a).normalized()
	if face.dot(_into(wall)) < 0.0:
		face = -face
	return Transform3D(Basis(along, face.cross(along), face), a.lerp(b, 0.36 if a.z < b.z else 0.64) + face * 0.024)


## A flat piece on a face, with the dark behind it.
func _skin(kit: WornKit, tint: String, corners: PackedVector3Array, out: Vector3, dark: String, deep := 0.028) -> void:
	var shape := PackedVector3Array()
	for corner in corners:
		if shape.is_empty() or not (corner.distance_to(shape[-1]) < 0.015 or corner.distance_to(shape[0]) < 0.015):
			shape.append(corner)
	if shape.size() < 3:
		return
	var behind := PackedVector3Array()
	for corner in shape:
		behind.append(corner - out * 0.014)
	piece(kit, dark, behind, out, 0.008, 0.0)
	piece(kit, tint, shape, out, deep)


## A flat bar from one point to another, its face `wide.x` across and toward `out`.
static func _flat_bar(kit: WornKit, from: Vector3, to: Vector3, out: Vector3, wide: Vector2, tint := "gun") -> void:
	var y := from.direction_to(to)
	var place := Transform3D(Basis(y.cross(out).normalized(), y, out).orthonormalized(), (from + to) / 2.0)
	kit.block(tint, Vector3(wide.x, from.distance_to(to), wide.y), place)


## The code book's wall: plates behind the rail, and dark where the hook hangs.
func _hook_wall(kit: WornKit, on: ShipKit.Wall) -> void:
	var at: float = (on.frame.affine_inverse() * Vector3(HOOK_AT.x, _low, HOOK_AT.y)).x
	var hole := Rect2(HOOK_CLEAR.position + Vector2(at, 0), HOOK_CLEAR.size)
	var right := on.length - CORNER
	V2Panels.sheet(kit, on, Rect2(CORNER, 0, right - CORNER, V2Panels.KICK), PAINT.kick, 0.045)
	V2Panels.sheets(kit, on, Rect2(CORNER, V2Panels.KICK, right - CORNER, V2Panels.HAND.x - V2Panels.KICK), PAINT.lower)
	flat_plates(kit, V2Panels.flat_part(on, Rect2(CORNER, V2Panels.HAND.x, right - CORNER, V2Panels.HAND.y - V2Panels.HAND.x)), ["ash"], 1.2, false)
	V2Panels.sheets(kit, on, Rect2(CORNER, V2Panels.HAND.y, right - CORNER, hole.position.y - V2Panels.HAND.y), "umber")
	V2Panels.sheets(kit, on, Rect2(CORNER, hole.position.y, hole.position.x - CORNER, hole.size.y), "umber")
	V2Panels.sheets(kit, on, Rect2(hole.end.x, hole.position.y, right - hole.end.x, hole.size.y), "umber")
	V2Panels.sheets(kit, on, Rect2(CORNER, hole.end.y, right - CORNER, on.height - hole.end.y), PAINT.header)
	kit.name_plate("Headings", on.at(at, hole.end.y + 0.17, V2Panels.DEPTH), 0.5)


## Aft: the door to the mess, big panels beside it, and over them what the leaning walls leave.
func _aft_wall(kit: WornKit) -> void:
	for wall in wall_count():
		if not _is_end(wall) or _into(wall).z > 0.0:
			continue
		var z := _at(wall, _low).z
		var half := absf(_at(wall, _low).x)
		var number := 0
		for side: float in [-1.0, 1.0]:  # Dark in the corners, behind the thin part of the posts.
			backing(kit, flat_wall("aft", z, minf(side * (half - AFT_CORNER), side * (half + 0.1)), maxf(side * (half - AFT_CORNER), side * (half + 0.1)), _low, _low + AFT_PANELS))
		for free in between(-half + AFT_CORNER, half - AFT_CORNER, door_spans("aft")):
			var on := flat_wall("aft", z, free.x, free.y, _low, _low + AFT_PANELS)
			V2Panels.railed(kit, on, ["moulded", "steel"][number % 2], PAINT)
			number += 1
		# Over the panels, in three bays, where the side walls lean in.
		var top := V2Layout.top_y(room)
		var high := absf(_at(wall, top).x)
		var from := _low + AFT_PANELS
		var low_half := absf(_at(wall, from).x)
		var cuts: Array[float] = [-1.0, -0.35, 0.35, 1.0]
		for i in 3:
			_skin(kit, ["umber", "ash", "umber"][i], [Vector3(cuts[i] * low_half, from, z), Vector3(cuts[i + 1] * low_half, from, z),
				Vector3(cuts[i + 1] * high, top, z), Vector3(cuts[i] * high, top, z)], Vector3(0, 0, -1), "soot")
		# The door's name, over the frame, which reaches up to the panels' top.
		_sign(kit, V2Layout.title("mess"), ShipKit.at(0, from + 0.27, z - 0.03, Vector3(0, PI, 0)), 1.8, WornKit.SIGN_HIGH, 0.024)
		for side: float in [-1.0, 1.0]:
			kit.bulkhead_lamp(ShipKit.at(side * 3.3, _low + 2.18, z + 0.002, Vector3(0, PI, 0)), "amber", true, 0.05)
		kit.tube("gun", 0.032, [Vector3(-low_half, from, z - 0.03), Vector3(low_half, from, z - 0.03)], Transform3D.IDENTITY, false)


## A heavy post up every corner, bent where the walls lean in, and the creases under the ceiling.
func _corners(kit: WornKit) -> void:
	var top := V2Layout.top_y(room)
	for wall in wall_count():
		if _at(wall, _low).z < _fore + 0.01:
			continue
		# Thin where the rails pass it.
		var under := _low + V2Panels.HAND.x
		var over := _low + V2Panels.HAND.y
		kit.tube("gun", 0.058, [_at(wall, _low), _at(wall, under)], Transform3D.IDENTITY, false)
		kit.tube("gun", 0.018, [_at(wall, under - 0.01), _at(wall, over + 0.01)], Transform3D.IDENTITY, false)
		kit.tube("gun", 0.066, [_at(wall, over), _at(wall, _bend), _at(wall, top)], Transform3D.IDENTITY, false)
		var foot := _at(wall, _low)
		kit.turned("gun", [Vector2(0.085, 0), Vector2(0.085, 0.09), Vector2(0.06, 0.12)], ShipKit.at(foot.x, _low, foot.z, Vector3(-PI / 2.0, 0, 0)), 0.55, 0.0, 8)
	for wall in wall_count():
		if _is_side(wall) or _is_end(wall) and _into(wall).z < 0.0:
			kit.tube("gun", 0.06, [_at(wall, top), _at(wall + 1, top)], Transform3D.IDENTITY, false)


# --- The nose (panes, ribs and sill owned by `windows`; _canopy removed per windows) ------------

## The middle of the nose, for which way is in.
const INSIDE := Vector3(0, 4.7, -23.0)


## The heavy eight-sided frame the glass starts from: a band on every side of it, a raised edge
## and a row of bolts.
func _portal(kit: WornKit) -> void:
	var over := portal()
	var line := PackedVector2Array()
	for at in over:
		line.append(Vector2(at.x, at.y))
	var middle := Vector2(INSIDE.x, INSIDE.y)
	# Each a ring of flat pieces with sharp corners: how far in, how deep, along the ship from and to.
	for ring: Array in [["gun", -0.16, 0.173, 0.346], ["alloy", 0.173, 0.18, 0.17]]:
		var outer := beside(line, ring[1], middle)
		var inner := beside(line, ring[2], middle)
		for i in line.size() - 1:
			var corners := PackedVector3Array()
			for at: Vector2 in [outer[i], outer[i + 1], inner[i + 1], inner[i]]:
				corners.append(Vector3(at.x, at.y, over[0].z - ring[3] / 2.0))
			piece(kit, ring[0], corners, Vector3.BACK, ring[3], 0.0)
	for i in over.size() - 1:
		var a := over[i]
		var b := over[i + 1]
		var y := a.direction_to(b)
		var into := Vector3(-y.y, y.x, 0)
		if into.dot(INSIDE - a) < 0.0:
			into = -into
		var long := a.distance_to(b)
		var count := maxi(2, roundi(long / 0.34))
		for side: float in [-1.0, 1.0]:
			for k in count:
				var at := a.lerp(b, (k + 0.5) / count) + into * 0.173 + Vector3(0, 0, side * 0.128)
				kit.bolt(Transform3D(Basis(Quaternion(Vector3.BACK, into)), at), 0.018, 0.011)
			# A plate on the face toward the room, and on the one toward the glass.
			var face := Transform3D(Basis(y.cross(Vector3(0, 0, side)), y, Vector3(0, 0, side)).orthonormalized(), (a + b) / 2.0 + into * 0.03 + Vector3(0, 0, side * 0.172))
			kit.plate("umber", Vector2(0.14, long - 0.24), face, 0.008)


## What stands between the pit's floor and the glass: plates and cables, and a ledge under the panes.
func _under_glass(kit: WornKit) -> void:
	var sill: float = V2Layout.data.nose.sill
	var feet: Array[Vector3] = [nose_at(0, 0, -1), nose_at(1, 0, -1), nose_at(2, 0, -1), nose_at(2, 0, 1), nose_at(1, 0, 1), nose_at(0, 0, 1)]
	for i in feet.size() - 1:
		var on := _face(feet[i], feet[i + 1], _pit, sill)
		if i in [0, 4]:
			on = V2Panels.flat_part(on, Rect2(0.16 if i == 0 else 0.0, 0, on.length - 0.16, on.height))
		backing(kit, on)
		V2Panels.sheet(kit, on, Rect2(0, 0, on.length, V2Panels.KICK), PAINT.kick, 0.045)
		var over := Rect2(0, V2Panels.KICK, on.length, on.height - V2Panels.KICK - 0.02)
		if i == 2:
			V2Panels._cables(kit, on, over, PAINT)
		else:
			V2Panels.sheets(kit, on, over, PAINT.main if i in [1, 3] else PAINT.lower)
		var along := feet[i].direction_to(feet[i + 1]) * 0.09
		_flat_bar(kit, feet[i] + along, feet[i + 1] - along, Vector3.UP, Vector2(0.2, 0.09), "alloy")
		if i > 0:  # A post in each corner.
			kit.tube("gun", 0.055, [Vector3(feet[i].x, _pit, feet[i].z), Vector3(feet[i].x, sill - 0.05, feet[i].z)], Transform3D.IDENTITY, false)
	# The step up to the room: plates, and a line to mind along the edge.
	var edge := nose_at(0, 0, 1).x
	var steps: Dictionary = V2Layout.data.nose.steps
	for part: Vector2 in [Vector2(-edge, steps.x0), Vector2(steps.x1, edge)]:
		var on := flat_wall("aft", _fore, part.x, part.y, _pit, _low - 0.006)
		backing(kit, on)
		V2Panels.sheets(kit, on, Rect2(0, 0, on.length, on.height - 0.13), "umber")
		kit.plate("gun", Vector2(on.length, 0.11), on.at(on.length / 2.0, on.height - 0.057), 0.05)
		for k in 2:
			kit.vent("ash", Vector2(0.62, 0.24), on.at(on.length * (0.3 + 0.4 * k), 0.24, V2Panels.DEPTH))
		kit.hazard(Vector2(part.y - part.x - 0.3, 0.09), ShipKit.at((part.x + part.y) / 2.0, _low + 0.015, _fore + 0.22, Vector3(-PI / 2.0, 0, 0)))


## The flat wall between two places on a floor, as seen from inside the nose.
func _face(a: Vector3, b: Vector3, low: float, high: float) -> ShipKit.Wall:
	var into := (b - a).cross(Vector3.UP).normalized()
	if into.dot(INSIDE - a) < 0.0:
		into = -into
	var x := Vector3.UP.cross(into)
	var out := ShipKit.Wall.new()
	var from := a if a.dot(x) < b.dot(x) else b
	out.frame = Transform3D(Basis(x, Vector3.UP, into), Vector3(from.x, low, from.z))
	out.length = a.distance_to(b)
	out.height = high - low
	return out


## Plates and gratings in the pit, and four steps down to it.
func _pit_deck(kit: WornKit) -> void:
	var outline := PackedVector2Array()
	for at: Vector3 in [nose_at(0, 0, -1), nose_at(0, 0, 1), nose_at(1, 0, 1), nose_at(2, 0, 1), nose_at(2, 0, -1), nose_at(1, 0, -1)]:
		outline.append(Vector2(at.x, at.z))
	var rows: Array[float] = [-21.1, -22.2, -23.4, -24.6, -25.6]
	var columns: Array[float] = [-4.7, -2.3, -0.75, 0.75, 2.3, 4.7]
	for i in rows.size() - 1:
		for k in columns.size() - 1:
			var cell := PackedVector2Array([Vector2(columns[k], rows[i]), Vector2(columns[k + 1], rows[i]), Vector2(columns[k + 1], rows[i + 1]), Vector2(columns[k], rows[i + 1])])
			for shape in Geometry2D.intersect_polygons(outline, cell):
				for part: Array in [["soot", -0.05, 0.01, 0.0], ["deck" if (i + k) % 2 else "deck_dark", -0.03, 0.03, WornKit.GAP]]:
					var corners := PackedVector3Array()
					for at in shape:
						corners.append(Vector3(at.x, _pit + part[1], at.y))
					piece(kit, part[0], corners, Vector3.UP, part[2], part[3])
	var steps: Dictionary = V2Layout.data.nose.steps
	const STEPS := 4
	var rise := (_low - _pit) / STEPS
	var run: float = (_fore - steps.z) / STEPS
	var wide: float = steps.x1 - steps.x0
	kit.block("gun", Vector3(wide, 0.16, 0.03), ShipKit.at(0, _low - 0.09, _fore - 0.004))  # The edge over the first.
	for i in STEPS:
		var top := _pit + rise * (STEPS - i) - rise * 0.5 - 0.008
		var z := _fore - run * i - run / 2.0
		kit.block("gun", Vector3(wide - 0.08, top - _pit, run), ShipKit.at(0, (top + _pit) / 2.0 - 0.01, z))
		kit.block("deck", Vector3(wide, 0.05, run + 0.04), ShipKit.at(0, top - 0.005, z - 0.02))
		kit.hazard(Vector2(wide - 0.06, 0.045), ShipKit.at(0, top - 0.005, z - run / 2.0 - 0.04, Vector3(0, PI, 0)))


## How far the starboard face is from the middle, at a place along the ship and a height.
func _half_width(z: float, y: float) -> float:
	var points: Array[Vector2] = []  # (z, x)
	for wall in wall_count():
		var at := _at(wall, y)
		if at.x > 0.0:
			points.append(Vector2(at.z, at.x))
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for i in points.size() - 1:
		if z <= points[i + 1].x:
			return lerpf(points[i].y, points[i + 1].y, clampf(inverse_lerp(points[i].x, points[i + 1].x, z), 0.0, 1.0))
	return points[-1].y


# --- Ceiling and floor -----------------------------------------------------------------------------

func _ceiling(kit: WornKit) -> void:
	var top := V2Layout.top_y(room)
	var aft := _at_aft()
	# Sheets and lamp trays in the middle, and pieces cut to the walls.
	const MIDDLE_HALF := 2.9
	V2Panels.ceiling(kit, Rect2(-MIDDLE_HALF, _fore, 2.0 * MIDDLE_HALF, aft - _fore), top, LAMPS, ["ash", "putty", "umber"], Vector2(1.45, 1.65))
	var rows: Array[float] = [_fore, -20.0, -17.9, aft]
	for way: float in [-1.0, 1.0]:
		for i in rows.size() - 1:
			var z0 := rows[i]
			var z1 := rows[i + 1]
			_skin(kit, CEILING_TINTS[i + 1], [Vector3(way * MIDDLE_HALF, top, z0), Vector3(way * _half_width(z0, top), top, z0),
				Vector3(way * _half_width(z1, top), top, z1), Vector3(way * MIDDLE_HALF, top, z1)], Vector3.DOWN, "soot")
	for at in LAMPS:
		lamp_tray(kit, Vector3(at.x, top, at.y), true)


## The face of the wall with the door.
func _at_aft() -> float:
	var aft := -INF
	for wall in wall_count():
		aft = maxf(aft, _at(wall, _low).z)
	return aft


func _deck(kit: WornKit) -> void:
	const MIDDLE_HALF := 2.4
	var outline := PackedVector2Array()
	for wall in wall_count():
		if _at(wall, _low).z > _fore - 0.5:
			var at := _corner(wall, _low, false)
			outline.append(Vector2(at.x, maxf(at.y, _fore)))
	var long := _at_aft() - _fore
	kit.deck(Rect2(-MIDDLE_HALF, _fore, 2.0 * MIDDLE_HALF, long), _low, 1.25)
	const ROWS := 4
	for i in ROWS:
		for way: float in [-1.0, 1.0]:
			var strip := Rect2(MIDDLE_HALF if way > 0.0 else -10.0, _fore + i * long / ROWS, 10.0 - MIDDLE_HALF, long / ROWS)
			for shape in Geometry2D.intersect_polygons(outline, [strip.position, Vector2(strip.end.x, strip.position.y), strip.end, Vector2(strip.position.x, strip.end.y)]):
				for part: Array in [["soot", -0.05, 0.01, 0.0], ["deck" if (i + int(way)) % 2 else "deck_dark", -0.03, 0.03, WornKit.GAP]]:
					var corners := PackedVector3Array()
					for at in shape:
						corners.append(Vector3(at.x, _low + part[1], at.y))
					piece(kit, part[0], corners, Vector3.UP, part[2], part[3])


# --- Overhead (switch panel removed; clean cockpit lamps & sweeping cable looms remain) -----------

## A place on the glass over the pilots: X to starboard, Y up the slope and Z out of it.
func _on_slope(x: float, z: float) -> Transform3D:
	var down := _down()
	return Transform3D(Basis(Vector3.RIGHT, down.cross(Vector3.RIGHT), down), Vector3(x, _top(z), z) + down * 0.004)


## Three compact hooded cockpit down-lamps over the pilots, mounted cleanly on the upper portal
## cross-beam (replacing the removed roof switch panel).
func _overhead_lamps(kit: WornKit) -> void:
	for x: float in [-1.05, 0.0, 1.05]:
		var place := ShipKit.at(x, V2Layout.top_y(room) - 0.17, _fore - 0.06, Vector3(PI / 2.0 + 0.22, 0, 0))
		kit.bulkhead_lamp(place, "amber", true, 0.055)
	# Two neat conduit junction boxes flanking the overhead lamps on the portal header.
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.24, 0.11, 0.12), ShipKit.at(side * 1.9, V2Layout.top_y(room) - 0.17, _fore - 0.04))


## Heavy industrial cable looms sweeping in from both upper corners along the nose ribs.
func _looms(kit: WornKit) -> void:
	for side: float in [-1.0, 1.0]:
		var corner := nose_at(0, 2, side) + Vector3(-side * 0.18, -0.14, -0.26)
		var rib_fore := nose_at(0, 2, side).lerp(nose_at(1, 2, side), 0.65) + Vector3(-side * 0.04, -0.10, 0.0)
		var rib_side := nose_at(0, 2, side).lerp(nose_at(0, 1, side), 0.58) + Vector3(-side * 0.13, -0.12, -0.22)
		var rib_in := Vector3(side * 1.85, V2Layout.top_y(room) - 0.18, _fore - 0.12)
		kit.loom(corner, rib_fore, 6, 0.03, 0.05)
		kit.loom(corner, rib_side, 5, 0.025, 0.03)
		kit.loom(corner, rib_in, 5, 0.024, 0.04)
		for at: Vector3 in [corner, rib_fore, rib_side, rib_in]:
			var way := (INSIDE - at).normalized()
			kit.block("gun", Vector3(0.15, 0.13, 0.05), Transform3D(Basis(Quaternion(Vector3.BACK, way)), at - way * 0.02))


# --- Seats ------------------------------------------------------------------------------------------

## A worn pilot's seat inside the two blocks that stand for it. Nobody can sit yet.
func _seat(kit: WornKit, name: String) -> void:
	var seat: GrayBlock = get_node(name)
	var back: GrayBlock = get_node(name.replace("Seat", "SeatBack"))
	var port := seat.position.x < 0.0
	_build_chair(kit, seat, back, "vinyl" if port else "wool_blue", "rug_dark" if port else "pad_dark",
		"umber" if port else "sand", port, "" if port else "Moss")


## A big padded swivel crew chair at one of the four angled upper-deck stations.
func _crew_chair(kit: WornKit, seat_name: String, back_name: String, index: int) -> void:
	var seat: GrayBlock = get_node(seat_name)
	var back: GrayBlock = get_node(back_name)
	var styles: Array = [
		["wool_blue", "pad_dark", "umber", false, ""],
		["pad_dark", "rug_dark", "sand", true, ""],
		["wool_blue", "pad_dark", "sand", false, "Dot"],
		["vinyl", "rug_dark", "umber", false, ""],
	]
	var s: Array = styles[(index - 1) % styles.size()]
	_build_chair(kit, seat, back, s[0], s[1], s[2], s[3], s[4])


## Shared builder for both pilots' seats and rotated crew chairs, strictly inside their GrayBlocks.
static func _build_chair(kit: WornKit, seat: GrayBlock, back: GrayBlock,
		soft: String, pipe: String, patch: String, taped: bool, tag: String) -> void:
	seat.drawn = false
	back.drawn = false
	var mid := seat.transform
	var up := mid * ShipKit.at(0, -seat.size.y / 2.0, 0, Vector3(-PI / 2.0, 0, 0))
	kit.turned("gun", [Vector2(0.26, 0), Vector2(0.26, 0.03), Vector2(0.1, 0.07), Vector2(0.075, 0.09), Vector2(0.075, 0.18), Vector2(0.11, 0.2), Vector2(0.11, 0.23), Vector2(0, 0.23)], up, 0.45, 0.4, 16)
	for i in 4:
		kit.bolt(up * ShipKit.at(cos(i * PI / 2.0 + 0.8) * 0.19, sin(i * PI / 2.0 + 0.8) * 0.19, 0.045), 0.018)
	# Pan and fat worn seat cushion.
	SoftParts.rounded_box(kit, "umber", Vector3(0.48, 0.07, 0.5), 0.03, mid * ShipKit.at(0, 0.0, -0.02), 0.55, 0.0, 2)
	SoftParts.cushion(kit, soft, Vector3(0.43, 0.15, 0.5), mid * ShipKit.at(0, 0.1, -0.035), true, 0.03, 0, pipe, 0.4)
	for side: float in [-1.0, 1.0]:  # Padded armrests, each on a dark stalk, inside seat block.
		kit.block("gun", Vector3(0.035, 0.16, 0.09), mid * ShipKit.at(side * 0.258, 0.065, 0.05))
		SoftParts.rounded_box(kit, soft, Vector3(0.088, 0.085, 0.44), 0.038, mid * ShipKit.at(side * 0.258, 0.20, -0.01), 0.62, 0.0, 2, Vector3(0.006, 0.008, 0.006))
	# Backrest: tufted cushions before & behind, side bolsters, chunky headrest on steel rods.
	var rest := back.transform
	SoftParts.rounded_box(kit, "umber", Vector3(0.3, 0.6, 0.05), 0.022, rest * ShipKit.at(0, -0.19, 0.005), 0.5, 0.0, 3)
	SoftParts.cushion(kit, soft, Vector3(0.37, 0.52, 0.09), rest * ShipKit.at(0, -0.13, -0.024, Vector3(0, PI, 0)), false, 0.0, 2, pipe, 0.25)
	for side: float in [-1.0, 1.0]:
		SoftParts.rounded_box(kit, soft, Vector3(0.11, 0.5, 0.128), 0.05, rest * ShipKit.at(side * 0.225, -0.11, -0.003), 0.62, 0.0, 3, Vector3(0.012, 0.012, 0.01))
	var behind := rest * ShipKit.at(0, -0.12, 0.022)
	SoftParts.cushion(kit, soft, Vector3(0.36, 0.44, 0.075), behind, false, 0.0, 2, pipe)
	for side: float in [-1.0, 1.0]:
		kit.tube("bare", 0.012, [Vector3(side * 0.07, 0.11, 0.012), Vector3(side * 0.07, 0.21, 0.012)], rest, false, 0.4, 0.5, 8)
	SoftParts.rounded_box(kit, soft, Vector3(0.36, 0.2, 0.13), 0.062, rest * ShipKit.at(0, 0.245, 0), 0.62, 0.0, 3, Vector3(0.012, 0.016, 0.014))
	kit.tube(pipe, 0.006, SoftParts._rounded_rect_loop(0.31, 0.15, 0.05, 0.062, "z"), rest * ShipKit.at(0, 0.245, 0), false, 0.7, 0.0, 4)
	# Lived-in patches, tape or crew tag.
	SoftParts.rounded_box(kit, patch, Vector3(0.11, 0.085, 0.012), 0.005, rest * ShipKit.at(0.07 if taped else -0.08, 0.245, -0.061, Vector3(0, 0, 0.14)), 0.9, 0.0, 2)
	SoftParts.rounded_box(kit, patch, Vector3(0.13, 0.014, 0.11), 0.005, mid * ShipKit.at(-0.09 if taped else 0.1, 0.166, -0.17, Vector3(0, 0.3, 0)), 0.9, 0.0, 2)
	if taped:
		for turn: float in [0.55, -0.6]:
			kit.plate("ash", Vector2(0.3, 0.045), behind * ShipKit.at(0.01, -0.06, 0.034 + 0.003 * signf(turn), Vector3(0, 0, turn)), 0.003)
	elif tag != "":
		kit.sticker(Vector2(0.2, 0.065), behind * ShipKit.at(0, -0.07, 0.039, Vector3(0, 0, -0.04)), "paper", tag)


# --- Hologram Projector Pedestal -------------------------------------------------------------------

## Dark weathered eight-sided pedestal with a steel emitter ring and bright round cyan lens.
## The floating holographic chart and its light cone rise from here (StarMapProjection).
func _projector(kit: WornKit) -> void:
	var block: GrayBlock = get_node("StarMap")
	block.drawn = false
	var foot := block.position - Vector3.UP * block.size.y / 2.0
	var up := ShipKit.at(foot.x, foot.y, foot.z, Vector3(-PI / 2.0, 0, 0))
	var ring := func(wide: float) -> PackedVector2Array: return WornKit.octagon(Vector2(wide, wide), wide * 0.29)
	# Sleek dark octagonal pedestal strictly within the 1.08 m cylinder block.
	kit.prism("gun", ring.call(1.04), 0.08, up * ShipKit.at(0, 0, 0.04))
	kit.prism("umber", ring.call(0.88), 0.62, up * ShipKit.at(0, 0, 0.39))
	kit.prism("gun", ring.call(0.96), 0.06, up * ShipKit.at(0, 0, 0.73))
	kit.prism("alloy", ring.call(1.02), 0.07, up * ShipKit.at(0, 0, 0.795))
	for i in 8:
		var turn := i * TAU / 8.0
		var face := ShipKit.at(foot.x, foot.y + 0.39, foot.z, Vector3(0, turn, 0)) * ShipKit.at(0, 0, 0.441)
		match i % 4:
			0:
				kit.vent("ash", Vector2(0.28, 0.34), face)
			1:
				kit.dials("ash", Vector2(0.28, 0.38), face)
			2:
				kit.hatch("ash", "putty", Vector2(0.28, 0.42), face)
			_:
				kit.plate("ash", Vector2(0.28, 0.42), face, 0.014)
				kit.bolts(face * ShipKit.at(0, 0, 0.014), Vector2(0.28, 0.42), 0.028, 0.009)
				if i == 3:
					kit.sticker(Vector2(0.22, 0.075), face * ShipKit.at(0, 0.04, 0.016, Vector3(0, 0, 0.05)), "paper", "lens hot")
	# Low round worn brass-and-steel projector dish with recessed dark rim panels (hologram-1.png)
	# and a bright round cyan lens ringed by glowing emitter arcs (hologram-2.png).
	var deck := up * ShipKit.at(0, 0, 0.83)
	kit.turned("gun", [
		Vector2(0.42, 0.0), Vector2(0.41, 0.018), Vector2(0.38, 0.025), Vector2(0.0, 0.025),
	], deck, 0.5, 0.3, 32)
	kit.turned("brass", [
		Vector2(0.39, 0.018), Vector2(0.37, 0.048), Vector2(0.31, 0.068),
		Vector2(0.24, 0.072), Vector2(0.22, 0.065), Vector2(0.21, 0.032), Vector2(0.0, 0.032),
	], deck, 0.38, 0.55, 32)
	# Steel inner lens bezel lip.
	kit.turned("steel", [
		Vector2(0.235, 0.062), Vector2(0.23, 0.076), Vector2(0.205, 0.076),
		Vector2(0.20, 0.040), Vector2(0.0, 0.040),
	], deck, 0.32, 0.58, 32)
	# Six dark recessed rim panels let into the sloped brass bezel (matching hologram-1.png).
	for k in 6:
		var ang := k * TAU / 6.0 + PI / 6.0
		var tilt := Transform3D(Basis(Vector3.BACK, ang) * Basis(Vector3.UP, -0.32), Vector3(cos(ang) * 0.305, sin(ang) * 0.305, 0.056))
		kit.plate("gun", Vector2(0.075, 0.13), deck * tilt, 0.010, 0.55)
		kit.plate("soot", Vector2(0.052, 0.095), deck * tilt * ShipKit.at(0, 0, 0.008), 0.006, 0.85)
	# Smooth round glowing cyan lens recessed inside the steel collar.
	var lens_r := 0.20
	var disc := WornKit.Shape.new()
	disc.vertices.append(Vector3(0, 0, 0.056))
	disc.normals.append(Vector3.BACK)
	disc.uvs.append(Vector2.ZERO)
	disc.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
	const LENS_SIDES := 28
	for k in LENS_SIDES:
		var a := TAU * k / LENS_SIDES
		disc.vertices.append(Vector3(cos(a) * lens_r, sin(a) * lens_r, 0.056))
		disc.normals.append(Vector3.BACK)
		disc.uvs.append(Vector2(cos(a), sin(a)) * lens_r)
		disc.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
	for k in LENS_SIDES:
		disc.indices.append_array([0, 1 + (k + 1) % LENS_SIDES, 1 + k])
	kit._add(WornKit.LAMP, disc, deck, "cool", 0.0, 0.0, 1.25)
	for i in 8:
		kit.bolt(deck * ShipKit.at(cos(i * TAU / 8.0) * 0.44, sin(i * TAU / 8.0) * 0.44, 0), 0.016)
	# Power cable feeding the projector base.
	kit.tube("rubber", 0.018, [Vector3(-0.38, 0.20, 0.26), Vector3(-0.48, 0.12, 0.14), Vector3(-0.50, 0.02, 0.02)], ShipKit.at(foot.x, foot.y, foot.z), true)


## Raised octagonal steel commander's dais behind the central ship-hologram pedestal.
func _captain_dais(kit: WornKit) -> void:
	var block: GrayBlock = get_node("CaptainDais")
	block.drawn = false
	var sz := block.size
	var foot := block.position - Vector3.UP * sz.y / 2.0
	var up := ShipKit.at(foot.x, foot.y, foot.z, Vector3(-PI / 2.0, 0, 0))
	var outer := WornKit.octagon(Vector2(sz.x - 0.02, sz.z - 0.02), 0.22)
	var top_poly := WornKit.octagon(Vector2(sz.x - 0.08, sz.z - 0.08), 0.20)
	kit.prism("gun", outer, sz.y - 0.03, up * ShipKit.at(0, 0, (sz.y - 0.03) / 2.0))
	kit.prism("deck_dark", top_poly, 0.03, up * ShipKit.at(0, 0, sz.y - 0.015))
	kit.hazard(Vector2(sz.x - 0.44, 0.055), ShipKit.at(foot.x, foot.y + sz.y - 0.045, foot.z + sz.z / 2.0 - 0.006))
	kit.hazard(Vector2(sz.x - 0.44, 0.055), ShipKit.at(foot.x, foot.y + sz.y - 0.045, foot.z - sz.z / 2.0 + 0.006, Vector3(0, PI, 0)))
	for sx: float in [-1.0, 1.0]:
		kit.hazard(Vector2(sz.z - 0.44, 0.055), ShipKit.at(foot.x + sx * (sz.x / 2.0 - 0.006), foot.y + sz.y - 0.045, foot.z, Vector3(0, sx * PI / 2.0, 0)))
		# Low corner deck marker lamps on the dais edge.
		kit.lamp("amber", Vector3(0.06, 0.022, 0.014), ShipKit.at(foot.x + sx * (sz.x / 2.0 - 0.22), foot.y + 0.08, foot.z + sz.z / 2.0 - 0.008), 0.14)


## Wide teal crew desk extensions bolted seamlessly to both sides of the Contract Terminal
## so the desk carries the large contract screen with room for notes, switches & a mug.
func _contract_wings(kit: WornKit) -> void:
	for entry: Array in [["ContractDeskWing", true], ["ContractDeskForeWing", false]]:
		var block: GrayBlock = get_node(entry[0])
		block.drawn = false
		var is_main: bool = entry[1]
		var sz := block.size
		var on := block.transform * ShipKit.at(0, -sz.y / 2.0, 0)
		kit.block("gun", Vector3(sz.x - 0.02, 0.09, sz.z - 0.18), on * ShipKit.at(0, 0.045, -0.06))
		kit.block("petrol", Vector3(sz.x - 0.01, 0.77, sz.z - 0.22), on * ShipKit.at(0, 0.475, -0.07))
		kit.block("gun", Vector3(sz.x - 0.01, 0.05, sz.z - 0.02), on * ShipKit.at(0, 0.885, 0.0))
		kit.block("petrol", Vector3(sz.x, 0.055, sz.z), on * ShipKit.at(0, 0.935, 0.0))
		kit.block("alloy", Vector3(sz.x, 0.022, sz.z), on * ShipKit.at(0, 0.969, 0.0))
		var front_z := sz.z / 2.0 - 0.18
		if is_main:
			kit.hatch("petrol", "umber", Vector2(sz.x - 0.14, 0.52), on * ShipKit.at(0, 0.47, front_z))
			kit.hazard(Vector2(sz.x - 0.12, 0.045), on * ShipKit.at(0, 0.11, front_z + 0.004))
			# Small auxiliary keypad, manifest clip & crew mug on the wide right desk wing.
			var pad := on * ShipKit.at(-0.08, 0.985, 0.08, Vector3(-PI / 2.0 + 0.12, 0, 0))
			kit.plate("gun", Vector2(0.28, 0.20), pad, 0.01)
			for r in 3:
				for c in 4:
					var kpos := pad * ShipKit.at((c - 1.5) * 0.058, (r - 1) * 0.055, 0.016)
					if (r + c) % 3 == 0:
						kit.lamp("amber" if (r + c) % 2 == 0 else "working", Vector3(0.036, 0.036, 0.012), kpos, 0.22)
					else:
						kit.block("cream" if (r + c) % 2 == 1 else "vinyl", Vector3(0.038, 0.038, 0.012), kpos, 0.5)
			kit.sticker(Vector2(0.18, 0.22), on * ShipKit.at(0.17, 0.982, 0.06, Vector3(-PI / 2.0, -0.15, 0)), "paper", "manifest")
			var mug := on * ShipKit.at(0.19, 0.982, -0.17, Vector3(-PI / 2.0, 0, 0))
			kit.turned("olive", [Vector2(0.032, 0), Vector2(0.035, 0.082), Vector2(0.030, 0.082), Vector2(0.028, 0.018), Vector2(0, 0.018)], mug, 0.5, 0.0, 12)
		else:
			kit.vent("alloy", Vector2(sz.x - 0.10, 0.52), on * ShipKit.at(0, 0.47, front_z))
			kit.sticker(Vector2(0.20, 0.14), on * ShipKit.at(0, 0.982, 0.06, Vector3(-PI / 2.0, 0.18, 0)), "paper", "dockets")


# --- Crew Desks (Teal Metal, Sloped Switch Tops, Boxy Tube Monitors) -------------------------------

## Teal metal crew station desk with sloped switch/lamp panel, boxy CRT monitors, and station props.
func _crew_desk(kit: WornKit, desk: GrayBlock, screens: GrayBlock, style: String) -> void:
	desk.drawn = false
	screens.drawn = false
	var size := desk.size
	var on := desk.transform * ShipKit.at(0, -size.y / 2.0, 0)
	const SURFACE := 0.90
	var seed_val: int = {"systems": 57, "nav": 83, "maintenance": 109}.get(style, 57)
	# Teal metal body with dark kick plinth, recessed knee well, side cheek ribs & dressed back.
	kit.block("gun", Vector3(size.x - 0.04, 0.09, size.z - 0.14), on * ShipKit.at(0, 0.045, -0.05))
	kit.block("petrol", Vector3(size.x - 0.03, SURFACE - 0.14, size.z - 0.12), on * ShipKit.at(0, 0.09 + (SURFACE - 0.14) / 2.0, -0.05))
	for side: float in [-1.0, 1.0]:
		kit.block("petrol", Vector3(0.08, SURFACE - 0.04, size.z - 0.04), on * ShipKit.at(side * (size.x / 2.0 - 0.045), (SURFACE - 0.04) / 2.0, 0.0))
		kit.block("gun", Vector3(0.03, SURFACE - 0.08, 0.04), on * ShipKit.at(side * (size.x / 2.0 - 0.02), SURFACE / 2.0, size.z / 2.0 - 0.03))
	kit.block("alloy", Vector3(size.x, 0.045, size.z), on * ShipKit.at(0, SURFACE - 0.012, 0))
	var front := on * ShipKit.at(0, 0.43, size.z / 2.0 - 0.11)
	kit.hatch("petrol", "umber", Vector2(size.x * 0.36, 0.48), front * ShipKit.at(-size.x * 0.21, 0, 0))
	kit.vent("alloy", Vector2(size.x * 0.36, 0.48), front * ShipKit.at(size.x * 0.21, 0, 0))
	kit.hazard(Vector2(size.x - 0.22, 0.042), on * ShipKit.at(0, 0.11, size.z / 2.0 - 0.11))
	# Back face of desk (visible from pit & aisle): vents, service plate, and cable drops.
	var back := on * ShipKit.at(0, 0.44, -size.z / 2.0 + 0.012, Vector3(0, PI, 0))
	kit.vent("umber", Vector2(size.x * 0.38, 0.50), back * ShipKit.at(-size.x * 0.22, 0, 0))
	kit.plate("ash", Vector2(size.x * 0.38, 0.50), back * ShipKit.at(size.x * 0.22, 0, 0), 0.014)
	kit.bolts(back * ShipKit.at(size.x * 0.22, 0, 0.014), Vector2(size.x * 0.38, 0.50), 0.035, 0.009)
	# Sloped instrument console top full of worn toggle switches, glowing lamps, and knobs.
	var panel_w := size.x - 0.34 if style != "maintenance" else size.x - 0.22
	var panel_x := -0.04 if style != "maintenance" else 0.0
	var slope := on * ShipKit.at(panel_x, SURFACE + 0.045, 0.075, Vector3(-PI / 2.0 + 0.26, 0, 0))
	kit.block("gun", Vector3(panel_w + 0.05, 0.33, 0.048), slope * ShipKit.at(0, 0, -0.016))
	kit.plate("umber", Vector2(panel_w, 0.29), slope, 0.014)
	var random := RandomNumberGenerator.new()
	random.seed = seed_val
	if style == "maintenance":
		# Left half: classic locked maintenance keyboard shutter ("keys jam").
		var shut := slope * ShipKit.at(-panel_w * 0.23, 0.0, 0.015)
		for i in 5:
			kit.block("alloy", Vector3(panel_w * 0.44, 0.036, 0.012), shut * ShipKit.at(0, (i - 2) * 0.042, 0.006), 0.5)
		for side: float in [-1.0, 1.0]:
			kit.block("gun", Vector3(0.025, 0.23, 0.024), shut * ShipKit.at(side * (panel_w * 0.22 + 0.012), 0, 0.004))
		kit.sticker(Vector2(0.20, 0.058), shut * ShipKit.at(0.04, -0.01, 0.014), "paper", "keys jam")
		# Right half: rows of diagnostic switches & glowing status lamps.
		for row in 3:
			for col in 5:
				var at := slope * ShipKit.at(panel_w * 0.08 + col * 0.078, (row - 1) * 0.082, 0.015)
				if random.randf() < 0.48:
					kit.lamp(["amber", "working", "failed", "cool"][random.randi() % 4], Vector3(0.034, 0.036, 0.013), at * ShipKit.at(0, 0, 0.006), 0.22)
				else:
					kit.plate("alloy", Vector2(0.026, 0.036), at, 0.004)
					kit.block("bare", Vector3(0.009, 0.009, 0.024), at * ShipKit.at(0, 0, 0.014, Vector3(0.45 if random.randf() < 0.5 else -0.45, 0, 0)), 0.4, 0.5)
	else:
		var cols := maxi(8, roundi(panel_w / 0.075))
		for row in 3:
			for col in cols:
				var at := slope * ShipKit.at((col - (cols - 1) / 2.0) * (panel_w - 0.08) / maxf(1.0, cols - 1), (row - 1) * 0.082, 0.015)
				var pick := random.randf()
				if pick < 0.36:
					kit.lamp(["amber", "working", "failed", "cool"][random.randi() % 4], Vector3(0.034, 0.038, 0.014), at * ShipKit.at(0, 0, 0.007), 0.22)
				elif pick < 0.68:
					kit.block("cream" if random.randf() < 0.7 else "vinyl", Vector3(0.038, 0.042, 0.016), at * ShipKit.at(0, 0, 0.008), 0.5)
				else:
					kit.plate("alloy", Vector2(0.026, 0.038), at, 0.004)
					kit.block("bare", Vector3(0.009, 0.009, 0.024), at * ShipKit.at(0, 0, 0.014, Vector3(0.48 if random.randf() < 0.5 else -0.48, 0, 0)), 0.4, 0.5)
	# Two boxy tube monitors leaning gently back on stout swivel stalks.
	var stand := screens.transform * ShipKit.at(0, -screens.size.y / 2.0, 0)
	var sep := minf(0.64, screens.size.x * 0.49)
	var scr_w := minf(0.45, sep - 0.16)
	for i in 2:
		var case := stand * ShipKit.at((i - 0.5) * sep, 0.25, -0.012, Vector3(-0.08, (0.5 - i) * 0.10, 0))
		kit.block("gun", Vector3(0.16, 0.14, 0.14), stand * ShipKit.at((i - 0.5) * sep, -0.03, -0.015))
		_monitor(kit, case, Vector2(scr_w, 0.31))
		var glass := case * ShipKit.at(0, 0, 0.079)
		_draw_crt_graphic(kit, glass, Vector2(scr_w, 0.31), style, i)
	# Station-specific props strictly inside desk bounds: coffee flask in holder, mug, notes.
	var up := Vector3(-PI / 2.0, 0, 0)
	if style == "nav":
		# Coffee flask in a bolted steel ring holder on the right edge of the nav desk!
		var hold := on * ShipKit.at(size.x / 2.0 - 0.11, SURFACE + 0.012, 0.13, up)
		kit.turned("gun", [Vector2(0.056, 0), Vector2(0.056, 0.022), Vector2(0.048, 0.024), Vector2(0.046, 0.008), Vector2(0, 0.008)], hold, 0.45, 0.45, 16)
		kit.turned("steel", [Vector2(0.053, 0.055), Vector2(0.053, 0.072), Vector2(0.047, 0.072), Vector2(0.047, 0.055)], hold, 0.35, 0.55, 16)
		for k in 3:
			var a := k * TAU / 3.0
			kit.tube("iron", 0.005, [Vector3(cos(a) * 0.05, sin(a) * 0.05, 0.015), Vector3(cos(a) * 0.05, sin(a) * 0.05, 0.068)], hold, false, 0.4, 0.5, 6)
		# Tall worn insulated coffee flask sitting snugly inside the holder (total height 0.115 m inside desk top!).
		kit.turned("oxide", [Vector2(0.041, 0.010), Vector2(0.042, 0.088), Vector2(0.036, 0.098), Vector2(0.036, 0.105)], hold, 0.48, 0.15, 16)
		kit.turned("rubber", [Vector2(0.0435, 0.032), Vector2(0.0435, 0.062), Vector2(0.042, 0.062), Vector2(0.042, 0.032)], hold, 0.85, 0.0, 16)
		kit.turned("brass", [Vector2(0.038, 0.100), Vector2(0.038, 0.122), Vector2(0.033, 0.126), Vector2(0, 0.126)], hold, 0.38, 0.55, 16)
		kit.sticker(Vector2(0.11, 0.08), stand * ShipKit.at(-0.46, 0.09, 0.095, Vector3(-0.08, 0, 0.06)), "paper", "drift +2")
	elif style == "systems":
		var mug := on * ShipKit.at(size.x / 2.0 - 0.11, SURFACE + 0.012, 0.13, up)
		kit.turned("sand", [Vector2(0.034, 0), Vector2(0.038, 0.09), Vector2(0.032, 0.09), Vector2(0.03, 0.02), Vector2(0, 0.02)], mug, 0.5, 0.0, 14)
		kit.tube("sand", 0.007, [Vector3(0.034, 0, 0.025), Vector3(0.062, 0, 0.035), Vector3(0.062, 0, 0.066), Vector3(0.034, 0, 0.075)], mug, true, 0.5, 0.0, 6)
		kit.sticker(Vector2(0.13, 0.09), on * ShipKit.at(-size.x / 2.0 + 0.11, SURFACE + 0.014, 0.18, Vector3(-PI / 2.0, 0.25, 0)), "paper", "burn log")
		kit.sticker(Vector2(0.11, 0.085), stand * ShipKit.at(0.51, 0.09, 0.095, Vector3(-0.08, 0, -0.08)), "letters", "sticks")
	elif style == "maintenance":
		# Small tin + diagnostic checklist note on the maintenance desk.
		kit.turned("olive", [Vector2(0.042, 0), Vector2(0.042, 0.065), Vector2(0.036, 0.07), Vector2(0, 0.07)], on * ShipKit.at(size.x / 2.0 - 0.09, SURFACE + 0.012, 0.06, up), 0.48, 0.2, 14)
		kit.sticker(Vector2(0.12, 0.085), stand * ShipKit.at(-0.48, 0.09, 0.095, Vector3(-0.08, 0, 0.05)), "paper", "bay 3 ok")


## Draws distinct retro CRT patterns on each crew station's monitors.
static func _draw_crt_graphic(kit: WornKit, glass: Transform3D, sz: Vector2, style: String, idx: int) -> void:
	if style == "systems":
		if idx == 0:
			V2Fittings._bars(kit, glass, "screen")
		else:
			kit.lamp("working", Vector3(sz.x - 0.02, sz.y - 0.02, 0.002), glass, 0.015)
			for line in 3:
				var points := PackedVector3Array()
				for k in 33:
					points.append(Vector3(-sz.x * 0.42 + k * sz.x * 0.84 / 32.0, 0.08 - line * 0.08 + sin(k * (0.55 + line * 0.3)) * (0.028 - line * 0.005), 0.004))
				kit._add(WornKit.LAMP, WornKit._tube(points, 0.0045, true, 4), glass, "working", 0.0, 0.0, 0.22)
	elif style == "nav":
		if idx == 0:  # Polar radar scope (concentric rings, crosshairs, glowing blips).
			kit.lamp("working", Vector3(sz.x - 0.02, sz.y - 0.02, 0.002), glass, 0.016)
			for r: float in [0.045, 0.09, 0.128]:
				var ring := PackedVector3Array()
				for k in 25:
					var a := TAU * k / 24.0
					ring.append(Vector3(cos(a) * r, sin(a) * r, 0.004))
				kit._add(WornKit.LAMP, WornKit._tube(ring, 0.0032, true, 4), glass, "working", 0.0, 0.0, 0.20)
			kit._add(WornKit.LAMP, WornKit._tube(PackedVector3Array([Vector3(-0.135, 0, 0.004), Vector3(0.135, 0, 0.004)]), 0.0025, true, 4), glass, "working", 0.0, 0.0, 0.16)
			kit._add(WornKit.LAMP, WornKit._tube(PackedVector3Array([Vector3(0, -0.135, 0.004), Vector3(0, 0.135, 0.004)]), 0.0025, true, 4), glass, "working", 0.0, 0.0, 0.16)
			for blip: Vector2 in [Vector2(0.05, 0.07), Vector2(-0.08, 0.03), Vector2(0.09, -0.05)]:
				kit.lamp("amber", Vector3(0.016, 0.016, 0.003), glass * ShipKit.at(blip.x, blip.y, 0.005), 0.30)
		else:  # Amber telemetry rows.
			kit.lamp("screen", Vector3(sz.x - 0.02, sz.y - 0.02, 0.002), glass, 0.016)
			var widths: Array[float] = [0.76, 0.54, 0.68, 0.42, 0.72, 0.48]
			for row in 6:
				var w: float = sz.x * widths[row]
				kit.lamp("screen", Vector3(w, 0.016, 0.002), glass * ShipKit.at(-sz.x * 0.42 + w / 2.0, 0.105 - row * 0.042, 0.004), 0.19)
	else:  # Maintenance station: amber diagnostic bars + system status grid.
		if idx == 0:
			V2Fittings._bars(kit, glass, "screen")
		else:
			kit.lamp("cool", Vector3(sz.x - 0.02, sz.y - 0.02, 0.002), glass, 0.015)
			for r in 4:
				for c in 4:
					var col_tint := "failed" if (r == 2 and c == 3) else ("amber" if (r + c) % 3 == 0 else "working")
					kit.lamp(col_tint, Vector3(0.055, 0.032, 0.002), glass * ShipKit.at((c - 1.5) * 0.082, (1.5 - r) * 0.062, 0.004), 0.20)


## A desk with keys and two monitors, inside two blocks. Kept for observation_v2.gd.
static func desk_of_screens(kit: WornKit, desk: GrayBlock, screens: GrayBlock) -> void:
	desk.drawn = false
	screens.drawn = false
	var size := desk.size
	var on := desk.transform * ShipKit.at(0, -size.y / 2.0, 0)
	const SURFACE := 0.93
	kit.block("gun", Vector3(size.x - 0.04, 0.1, size.z - 0.14), on * ShipKit.at(0, 0.05, -0.05))
	kit.block("petrol", Vector3(size.x - 0.03, SURFACE - 0.14, size.z - 0.1), on * ShipKit.at(0, 0.1 + (SURFACE - 0.14) / 2.0, -0.04))
	kit.block("alloy", Vector3(size.x, 0.05, size.z), on * ShipKit.at(0, SURFACE - 0.015, 0))
	var front := on * ShipKit.at(0, 0.44, size.z / 2.0 - 0.09)
	kit.hatch("ash", "putty", Vector2(0.55, 0.5), front * ShipKit.at(-0.32, 0, 0))
	kit.vent("ash", Vector2(0.55, 0.5), front * ShipKit.at(0.32, 0, 0))
	var keys := on * ShipKit.at(0, SURFACE + 0.022, 0.1, Vector3(-PI / 2.0 + 0.14, 0, 0))
	kit.plate("gun", Vector2(0.82, 0.3), keys, 0.015)
	var random := RandomNumberGenerator.new()
	random.seed = 57
	for row in 3:
		for column in 11:
			var at := keys * ShipKit.at((column - 5) * 0.069, (row - 1) * 0.085, 0.015)
			if random.randf() < 0.3:
				kit.lamp(["amber", "working", "failed", "cool"][random.randi() % 4], Vector3(0.036, 0.04, 0.014), at * ShipKit.at(0, 0, 0.007), 0.2)
			else:
				kit.block("cream" if random.randf() < 0.7 else "vinyl", Vector3(0.04, 0.045, 0.018), at * ShipKit.at(0, 0, 0.009), 0.5)
	var stand := screens.transform * ShipKit.at(0, -screens.size.y / 2.0, 0)
	for i in 2:
		var case := stand * ShipKit.at((i - 0.5) * 0.65, 0.27, -0.014, Vector3(-0.08, (0.5 - i) * 0.08, 0))
		kit.block("gun", Vector3(0.16, 0.16, 0.14), stand * ShipKit.at((i - 0.5) * 0.66, -0.035, -0.02))
		_monitor(kit, case, Vector2(0.46, 0.33))
		var glass := case * ShipKit.at(0, 0, 0.079)
		if i == 0:
			V2Fittings._bars(kit, glass, "screen")
		else:
			kit.lamp("working", Vector3(0.44, 0.31, 0.002), glass, 0.015)
			for line in 3:
				var points := PackedVector3Array()
				for k in 33:
					points.append(Vector3(-0.19 + k * 0.38 / 32.0, 0.085 - line * 0.085 + sin(k * (0.55 + line * 0.3)) * (0.03 - line * 0.006), 0.004))
				kit._add(WornKit.LAMP, WornKit._tube(points, 0.0045, true, 4), glass, "working", 0.0, 0.0, 0.22)
	var up := Vector3(-PI / 2.0, 0, 0)
	var mug := on * ShipKit.at(0.56, SURFACE + 0.01, 0.12, up)
	kit.turned("sand", [Vector2(0.034, 0), Vector2(0.038, 0.09), Vector2(0.032, 0.09), Vector2(0.03, 0.02), Vector2(0, 0.02)], mug, 0.5, 0.0, 14)
	kit.tube("sand", 0.007, [Vector3(0.034, 0, 0.025), Vector3(0.064, 0, 0.035), Vector3(0.064, 0, 0.066), Vector3(0.034, 0, 0.075)], mug, true, 0.5, 0.0, 6)
	kit.turned("oxide", [Vector2(0.045, 0), Vector2(0.045, 0.06), Vector2(0.04, 0.066), Vector2(0, 0.066)], on * ShipKit.at(-0.56, SURFACE + 0.01, 0.05, up), 0.45, 0.3, 16)
	kit.sticker(Vector2(0.13, 0.1), on * ShipKit.at(-0.55, SURFACE + 0.012, 0.21, Vector3(-PI / 2.0, 0.3, 0)), "paper", "burn log")
	kit.sticker(Vector2(0.11, 0.09), stand * ShipKit.at(0.53, 0.09, 0.0965, Vector3(-0.08, 0, -0.08)), "letters", "sticks")


## A chunky old monitor, its glass at 0.078 before its middle and `screen` big.
static func _monitor(kit: WornKit, case: Transform3D, screen: Vector2) -> void:
	var outer := screen + Vector2(0.11, 0.12)
	kit.prism("cream", WornKit.octagon(outer, 0.045), 0.13, case * ShipKit.at(0, 0, 0.005))
	kit.block("shell", Vector3(outer.x * 0.72, outer.y * 0.72, 0.045), case * ShipKit.at(0, 0, -0.072))
	kit.prism("cream", WornKit.octagon(outer, 0.045), 0.035, case * ShipKit.at(0, 0, 0.0885), WornKit.octagon(screen, 0.03))
	kit.lamp("working", Vector3(0.02, 0.014, 0.004), case * ShipKit.at(outer.x / 2.0 - 0.07, -outer.y / 2.0 + 0.03, 0.1075), 0.15)


# --- Lived-In Bridge Props (Lockers, Chart Rack, Extinguisher, Bench, Coats, Floor Ducts) ----------

## Twin crew flight-gear lockers on the aft-port wall, strictly inside BridgeLockers.
func _lockers(kit: WornKit) -> void:
	var block: GrayBlock = get_node("BridgeLockers")
	block.drawn = false
	var sz := block.size
	var base := block.transform * ShipKit.at(0, -sz.y / 2.0, 0, Vector3(0, PI, 0))
	kit.block("gun", Vector3(sz.x - 0.02, 0.10, sz.z - 0.04), base * ShipKit.at(0, 0.05, 0))
	kit.block("ash", Vector3(sz.x - 0.02, sz.y - 0.12, sz.z - 0.06), base * ShipKit.at(0, 0.10 + (sz.y - 0.12) / 2.0, -0.02))
	kit.block("gun", Vector3(sz.x, 0.04, sz.z - 0.02), base * ShipKit.at(0, sz.y - 0.02, 0))
	var front_z := sz.z / 2.0 - 0.05
	for i in 2:
		var x := (i - 0.5) * (sz.x * 0.48)
		var door_w := sz.x * 0.45
		var door_h := sz.y - 0.22
		var face := base * ShipKit.at(x, 0.12 + door_h / 2.0, front_z)
		kit.plate("petrol" if i == 0 else "putty", Vector2(door_w, door_h), face, 0.028)
		for k in 4:
			kit.plate("soot", Vector2(door_w * 0.62, 0.02), face * ShipKit.at(0, door_h / 2.0 - 0.18 - k * 0.055, 0.029), 0.004, 0.8)
			kit.plate("soot", Vector2(door_w * 0.62, 0.02), face * ShipKit.at(0, -door_h / 2.0 + 0.16 + k * 0.055, 0.029), 0.004, 0.8)
		kit.plate("gun", Vector2(0.05, 0.18), face * ShipKit.at(door_w / 2.0 - 0.07, -0.04, 0.028), 0.006)
		kit.block("iron", Vector3(0.02, 0.13, 0.018), face * ShipKit.at(door_w / 2.0 - 0.07, -0.04, 0.042), 0.42, 0.45)
		kit.sticker(Vector2(0.16, 0.055), face * ShipKit.at(-0.04, 0.18, 0.03), "paper", "CREW 01" if i == 0 else "FLIGHT")
	kit.name_plate("CREW GEAR", base * ShipKit.at(0, sz.y + 0.14, -sz.z / 2.0 + 0.055), 0.72)


## Honeycomb steel chart-tube rack in the aft-port corner, packed with rolled star charts.
func _chart_rack(kit: WornKit) -> void:
	var block: GrayBlock = get_node("ChartRack")
	block.drawn = false
	var sz := block.size
	var base := block.transform * ShipKit.at(0, -sz.y / 2.0, 0, Vector3(0, PI, 0))
	kit.block("gun", Vector3(sz.x, 0.08, sz.z - 0.02), base * ShipKit.at(0, 0.04, 0))
	kit.block("umber", Vector3(sz.x, sz.y - 0.12, 0.04), base * ShipKit.at(0, sz.y / 2.0, -sz.z / 2.0 + 0.02))
	for side: float in [-1.0, 1.0]:
		kit.block("alloy", Vector3(0.035, sz.y - 0.08, sz.z - 0.02), base * ShipKit.at(side * (sz.x / 2.0 - 0.018), sz.y / 2.0 + 0.02, 0))
	kit.block("alloy", Vector3(sz.x, 0.035, sz.z - 0.02), base * ShipKit.at(0, sz.y - 0.018, 0))
	# Three shelves dividing rolled chart tubes.
	for row in range(1, 3):
		kit.block("gun", Vector3(sz.x - 0.07, 0.022, sz.z - 0.06), base * ShipKit.at(0, 0.08 + row * (sz.y - 0.12) / 3.0, -0.01))
	var rng := RandomNumberGenerator.new()
	rng.seed = 311
	var caps: Array[String] = ["brass", "oxide", "petrol", "navy", "sand"]
	for row in 3:
		var y_base := 0.14 + row * (sz.y - 0.12) / 3.0
		for col in 5:
			if rng.randf() < 0.15:
				continue  # A couple of empty slots feel lived-in.
			var x := -sz.x * 0.38 + col * (sz.x * 0.76 / 4.0)
			var y := y_base + (col % 2) * 0.065
			var stick := rng.randf_range(0.28, 0.35)
			var at := base * ShipKit.at(x, y, -sz.z / 2.0 + 0.04)
			kit.turned("paper" if (row + col) % 2 == 0 else "cream",
				[Vector2(0.032, 0), Vector2(0.032, stick), Vector2(0.026, stick), Vector2(0.026, 0)], at, 0.72, 0.0, 12)
			kit.turned(caps[(row * 5 + col) % caps.size()],
				[Vector2(0.035, stick - 0.024), Vector2(0.035, stick + 0.004), Vector2(0, stick + 0.004)], at, 0.45, 0.35, 12)
	kit.name_plate("CHARTS", base * ShipKit.at(0, sz.y + 0.16, -sz.z / 2.0 + 0.05), 0.52)


## Wall-mounted red fire extinguisher beside the mess doorway, strictly inside Extinguisher.
func _extinguisher(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Extinguisher")
	block.drawn = false
	var base := block.transform * ShipKit.at(0, -block.size.y / 2.0, 0, Vector3(0, PI, 0))
	var wall_z := -block.size.z / 2.0 + 0.015
	# Steel wall bracket + two clamping straps.
	kit.plate("gun", Vector2(0.14, 0.62), base * ShipKit.at(0, 0.35, wall_z), 0.014)
	for y: float in [0.18, 0.44]:
		kit.block("iron", Vector3(0.16, 0.032, 0.15), base * ShipKit.at(0, y, wall_z + 0.075), 0.42, 0.45)
	# Red extinguisher bottle with brass valve, pressure dial, rubber squeeze handle & nozzle horn.
	var cyl := base * ShipKit.at(0, 0.06, 0.01, Vector3(-PI / 2.0, 0, 0))
	kit.turned("warning", [
		Vector2(0.068, 0.0), Vector2(0.072, 0.02), Vector2(0.072, 0.43),
		Vector2(0.062, 0.47), Vector2(0.032, 0.50), Vector2(0.022, 0.52), Vector2(0, 0.52),
	], cyl, 0.42, 0.12, 18)
	kit.turned("brass", [Vector2(0.024, 0.52), Vector2(0.024, 0.57), Vector2(0.018, 0.59), Vector2(0, 0.59)], cyl, 0.38, 0.55, 12)
	kit.block("rubber", Vector3(0.022, 0.026, 0.11), base * ShipKit.at(0.04, 0.62, 0.01, Vector3(0, 0, 0.28)), 0.8)
	kit.tube("rubber", 0.012, [Vector3(-0.02, 0.59, 0.01), Vector3(-0.075, 0.55, 0.03), Vector3(-0.085, 0.36, 0.04)], base, true, 0.85, 0.0, 8)
	kit.turned("rubber", [Vector2(0.014, 0), Vector2(0.028, 0.07), Vector2(0.024, 0.07), Vector2(0.012, 0)],
		base * ShipKit.at(-0.085, 0.36, 0.04, Vector3(PI / 2.0, 0, 0)), 0.85, 0.0, 10)
	kit.dial(0.022, base * ShipKit.at(0, 0.575, 0.04), 0.72)
	kit.sticker(Vector2(0.09, 0.13), base * ShipKit.at(0, 0.31, 0.084), "paper", "CO2")
	kit.name_plate("FIRE", base * ShipKit.at(0, 0.88, wall_z + 0.02), 0.36)


## Padded briefing bench on the aft-starboard wall with under-seat gear box, inside BridgeBench.
func _bench(kit: WornKit) -> void:
	var block: GrayBlock = get_node("BridgeBench")
	block.drawn = false
	var sz := block.size
	var base := block.transform * ShipKit.at(0, -sz.y / 2.0, 0, Vector3(0, PI, 0))
	# Heavy steel legs & lower rack shelf.
	for sx: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.055, sz.y - 0.12, sz.z - 0.06), base * ShipKit.at(sx * (sz.x / 2.0 - 0.09), (sz.y - 0.12) / 2.0, 0))
	kit.block("gun", Vector3(sz.x - 0.14, 0.04, sz.z - 0.04), base * ShipKit.at(0, sz.y - 0.13, 0))
	kit.block("alloy", Vector3(sz.x - 0.24, 0.025, sz.z - 0.14), base * ShipKit.at(0, 0.11, -0.02))
	# Gear crate & coiled strap stowed under the bench.
	kit.block("olive", Vector3(0.46, 0.19, 0.30), base * ShipKit.at(-0.34, 0.22, -0.02))
	kit.block("iron", Vector3(0.14, 0.02, 0.015), base * ShipKit.at(-0.34, 0.26, 0.135), 0.42, 0.45)
	kit.sticker(Vector2(0.16, 0.055), base * ShipKit.at(-0.34, 0.20, 0.135), "paper", "spare kit")
	kit.block("petrol", Vector3(0.32, 0.15, 0.26), base * ShipKit.at(0.32, 0.20, -0.01))
	# Plump tufted vinyl bench cushion on top.
	SoftParts.cushion(kit, "vinyl", Vector3(sz.x - 0.04, 0.11, sz.z - 0.04),
		base * ShipKit.at(0, sz.y - 0.058, 0), true, 0.015, 3, "rug_dark", 0.3)


## Flight coats hung cleanly on a wall-mounted peg rail over the aft-starboard bench (<= 11 cm off wall).
func _coats(kit: WornKit) -> void:
	var z := _at_aft()
	var rail := ShipKit.at(2.22, _low + 1.72, z - 0.036, Vector3(0, PI, 0))
	kit.plate("umber", Vector2(1.24, 0.11), rail, 0.018)
	kit.bolts(rail * ShipKit.at(0, 0, 0.018), Vector2(1.24, 0.11), 0.035, 0.008)
	for i in 4:
		var x := (i - 1.5) * 0.32
		kit.tube("brass", 0.009, [Vector3(x, -0.01, 0.015), Vector3(x, -0.01, 0.058), Vector3(x, 0.025, 0.068)], rail, true, 0.38, 0.55, 6)
	# Two draped crew flight jackets hanging from hooks 0 and 2 (protruding <= 11 cm from wall).
	for coat: Array in [[-0.48, "wool_blue", "pad_dark", 0.68, 0.04], [0.16, "olive", "umber", 0.62, -0.05]]:
		var cx: float = coat[0]
		var main_c: String = coat[1]
		var trim_c: String = coat[2]
		var h: float = coat[3]
		var sway: float = coat[4]
		var at := rail * ShipKit.at(cx, -h * 0.52 - 0.04, 0.042, Vector3(0, 0, sway))
		# Softly tapered draped jacket torso with rounded hem and folded collar.
		SoftParts.rounded_box(kit, main_c, Vector3(0.28, h, 0.058), 0.026, at, 0.88, 0.0, 2, Vector3(0.01, 0.01, 0.01))
		SoftParts.rounded_box(kit, trim_c, Vector3(0.18, 0.09, 0.054), 0.022, at * ShipKit.at(0, h * 0.46, 0.006), 0.85, 0.0, 2)
		# Draped sleeves hanging loosely down the sides.
		for side: float in [-1.0, 1.0]:
			SoftParts.rounded_box(kit, main_c, Vector3(0.082, h * 0.84, 0.048), 0.024,
				at * ShipKit.at(side * 0.148, -0.03, -0.005, Vector3(0, 0, -side * 0.14)), 0.88, 0.0, 2)
			SoftParts.rounded_box(kit, trim_c, Vector3(0.078, 0.045, 0.05), 0.014,
				at * ShipKit.at(side * 0.178, -h * 0.42, -0.004, Vector3(0, 0, -side * 0.14)), 0.85, 0.0, 2)
		# Center zipper placket, patch pocket & chest badge.
		kit.plate("gun", Vector2(0.018, h * 0.78), at * ShipKit.at(0, -0.02, 0.030), 0.005)
		kit.plate(trim_c, Vector2(0.085, 0.095), at * ShipKit.at(-0.07, -0.14, 0.030), 0.006)
		kit.plate("hazard", Vector2(0.058, 0.024), at * ShipKit.at(0.065, 0.14, 0.030), 0.004)
	kit.name_plate("FLIGHT GEAR", rail * ShipKit.at(0, 0.22, 0.004), 0.68)


## Industrial cable ducts along the floor edge of the side/aft walls, plus low armored floor
## cable channels feeding the freestanding crew desks and star projector (<= 2.8 cm tall).
func _floor_ducts(kit: WornKit) -> void:
	# Side-wall floor edge ducts (<= 0.11 m off wall, safely within 12 cm reach limit).
	for wall in wall_count():
		if not _is_side(wall):
			continue
		var on := _upright(wall)
		var len_ := on.length - 0.12
		if len_ < 0.3:
			continue
		var mid := on.at(on.length * 0.5, 0.045, 0.05)
		kit.block("gun", Vector3(len_, 0.09, 0.095), mid)
		kit.plate("alloy", Vector2(len_ - 0.08, 0.055), on.at(on.length * 0.5, 0.05, 0.098), 0.008)
		for i in 2:
			var y := 0.095 + i * 0.024
			kit.tube(["rubber", "wire_red"][i], 0.011,
				[on.at(0.08, y, 0.045).origin, on.at(on.length - 0.08, y, 0.045).origin], Transform3D.IDENTITY, false, 0.7, 0.0, 6)
	# Low armored floor cable-covers feeding each desk & central pedestal from the walls (<= 2.6 cm tall).
	var runs: Array = [
		[Vector3(0.0, _low + 0.012, -19.50), Vector3(0.0, _low + 0.012, -21.05)],
		[Vector3(-4.55, _low + 0.012, -20.20), Vector3(-3.80, _low + 0.012, -20.20)],
		[Vector3(-5.65, _low + 0.012, -17.55), Vector3(-5.05, _low + 0.012, -17.55)],
		[Vector3(4.60, _low + 0.012, -20.00), Vector3(3.90, _low + 0.012, -20.00)],
		[Vector3(5.65, _low + 0.012, -18.08), Vector3(5.05, _low + 0.012, -18.08)],
	]
	for run: Array in runs:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var dir := a.direction_to(b)
		var side := dir.cross(Vector3.UP).normalized()
		var place := Transform3D(Basis(side, Vector3.UP, dir), (a + b) / 2.0)
		kit.block("gun", Vector3(0.14, 0.024, a.distance_to(b)), place)
		kit.hazard(Vector2(0.04, a.distance_to(b) - 0.04), place * ShipKit.at(0, 0.013, 0, Vector3(-PI / 2.0, 0, 0)))


## Notes, a clipboard chart and a few plates on the walls.
func _on_walls(kit: WornKit) -> void:
	for wall in wall_count():
		if not _is_side(wall) or _from_bow(wall) != 1 or _into(wall).x > 0.0:
			continue
		var on := _upright(wall)
		var board := on.at(on.length / 2.0, 1.58, V2Panels.DEPTH + 0.002)
		kit.plate("alloy", Vector2(1.1, 0.62), board, 0.016)
		kit.plate("pad", Vector2(1.02, 0.54), board * ShipKit.at(0, 0, 0.016), 0.006)
		for note: Array in [[-0.34, 0.09, 0.2, 0.26, "depot 0611\nfull tank"], [-0.08, -0.08, 0.22, 0.14, "call yard\nre bay 3"], [0.2, 0.1, 0.26, 0.2, ""], [0.38, -0.13, 0.14, 0.16, "Ink: 40"]]:
			var place := board * ShipKit.at(note[0], note[1], 0.025, Vector3(0, 0, note[0] * 0.18 - 0.02))
			kit.sticker(Vector2(note[2], note[3]), place, "paper" if note[4] else "letters", note[4])
			kit.turned("warning", [Vector2(0.011, 0), Vector2(0.009, 0.009), Vector2(0, 0.009)], place * ShipKit.at(0, note[3] * 0.4, 0.002), 0.5, 0.0, 8)


## Somebody's lucky charm hanging on a cord right off the yellow overhead grab bar in front of
## the nose window (physically anchored now that the roof switch panel is gone).
func _charm() -> void:
	var kit := WornKit.new(63)
	var over_y := V2Room.nose_at(0, 2, 1.0).y - V2Rails.OVERHEAD.y
	var over_z := V2Room.nose_at(0, 2, 1.0).z - V2Rails.OVERHEAD.z
	var from := Vector3(0.62, over_y - 0.015, over_z)
	var at := from + Vector3(0, -0.26, 0)
	kit.turned("rubber", [Vector2(0.044, -0.016), Vector2(0.044, 0.016), Vector2(0.036, 0.016), Vector2(0.036, -0.016)],
		ShipKit.at(from.x, over_y, over_z, Vector3(0, PI / 2.0, 0)), 0.7, 0.0, 12)
	kit.tube("rubber", 0.0045, [from, at], Transform3D.IDENTITY, false, 0.6, 0.0, 5)
	var place := ShipKit.at(at.x, at.y - 0.075, at.z, Vector3(0, 0.35, 0.05))
	SoftParts.throw_pillow(kit, "vinyl", "rug_dark", Vector3(0.11, 0.15, 0.045), place)
	kit.turned("brass", [Vector2(0.026, 0), Vector2(0.026, 0.006), Vector2(0, 0.006)], place * ShipKit.at(0, 0, 0.022), 0.4, 0.5, 14)
	kit._ball("cream", 0.018, at)
	var mesh := kit.build("Strings")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
