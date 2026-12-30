extends WornRoom
## The main deck's port passage, the new ship's first finished room (docs/PLAN.md, V2, 3C):
## patched plates between shallow ribs, sloped along the floor and over the inner wall, with
## pipes in the outer corner, a maintenance terminal and caged lamps. Compare it with pass.jpg
## and term.jpg in docs/design/jerry-rig-v2/img/ (tools/ship_shots.sh --world=jerry_rig_v2).
##
## The pictures' passage is 2.5 m wide and this one is 1.7, so its slopes and ribs are small
## enough for a player's shoulders not to notice: nothing here collides.

## Clear of the doorways on both sides, of the ladder and of the terminal.
const RIBS: Array[float] = [-13.72, -12.22, -9.29, -7.5, -5.72, -2.88, -0.02, 3.62, 6.65, 10.38]
## The rib's wide band and the narrow one on it: along the passage, and off the wall.
const RIB_BANDS: Array[Vector2] = [Vector2(0.32, 0.05), Vector2(0.2, 0.08)]
## The wall behind the rail along the inner side stays flat between these heights.
const RAIL_BAND := Vector2(0.86, 1.14)
## What's between the fore ladder and the ribs beside it stays flat too.
const LADDER := Vector2(-9.15, -7.64)
const TERMINAL := Vector2(-6.95, -6.25)
## Lamps along the ceiling, and those that burn. Each of these has a light in the scene.
const LAMPS: Array[float] = [-11.2, -6.6, -4.3, -1.5, 1.9, 5.1, 8.5]
const LIT: Array[float] = [-11.2, -6.6, -1.5, 1.9, 8.5]
const LAMP_X := -4.76
const MIX := {"bone": 6, "putty": 8, "ash": 3, "umber": 4, "husk": 1}
const DARK_MIX := {"putty": 5, "ash": 4, "gun": 3, "alloy": 3}
## Between these ribs (by the first one, z) a wall has a few big sheets instead of small plates,
## as in the hold, and what they are.
const CALM_PORT := {-5.72: "steel", 3.62: "moulded"}
const CALM_STARBOARD := {-12.22: "bone", -0.02: "moulded", 6.65: "steel"}

var _port := 0.0
var _starboard := 0.0
var _fore := 0.0
var _aft := 0.0
var _top := 0.0
var _hall: WornKit.Hall
var _hole: Rect2


func _dress() -> void:
	var outline := V2Layout.outline(room)
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	_port = bounds.position.x + V2Layout.HALF_WALL
	_starboard = bounds.end.x - V2Layout.HALF_WALL
	_fore = bounds.position.y
	_aft = bounds.end.y
	_top = V2Layout.top_y(room)
	_hall = WornKit.Hall.new(_starboard - _port, _top, SLOPE, Vector3((_port + _starboard) / 2.0, 0, 0))
	var opening: Array = V2Layout.data.ladders.fore.opening
	_hole = Rect2(opening[0], opening[2], opening[1] - opening[0], opening[3] - opening[2])
	# In three pieces, so that what's behind the camera isn't drawn.
	var cuts: Array[float] = [_fore, RIBS[4], RIBS[7], _aft]
	for i in 3:
		var kit := WornKit.new(212 + i)
		kit.handles = false
		_piece(kit, cuts[i], cuts[i + 1])
		if i == 0:
			_ladder_well(kit)
			_terminal(kit)
			_dress_doorways(kit, _top - SLOPE)
		var mesh := kit.build("Dressing%d" % (i + 1))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
	_alarm_lenses()


func _piece(kit: WornKit, fore: float, aft: float) -> void:
	var half_rib := RIB_BANDS[0].x / 2.0
	var ends: Array[float] = [fore]
	for z in RIBS:
		if z > fore + 0.01 and z < aft - 0.01:
			ends.append(z)
	ends.append(aft)
	for i in ends.size() - 1:
		var from := ends[i] + (half_rib if _is_rib(ends[i]) else 0.0)
		var to := ends[i + 1] - (half_rib if _is_rib(ends[i + 1]) else 0.0)
		if to > from + 0.02:
			_outer_side(kit, from, to, ends[i])
			_inner_side(kit, from, to, ends[i])
			_ceiling(kit, from, to)
	_deck(kit, fore, aft)
	_pipes(kit, fore, aft)
	for z in RIBS:
		if z > fore - 0.01 and z < aft - 0.01:
			# Cover the full rib span (extending to _fore/_aft at the passage ends so no 2 cm sliver is left).
			var back_from := _fore if z - half_rib < _fore + 0.03 else maxf(_fore, z - half_rib)
			var back_to := _aft if z + half_rib > _aft - 0.03 else minf(_aft, z + half_rib)
			_rib_backing(kit, back_from, back_to)
			_rib(kit, z)


func _is_rib(z: float) -> bool:
	for r in RIBS:
		if absf(r - z) < 0.01:
			return true
	return false


func _rib_backing(kit: WornKit, from: float, to: float) -> void:
	if to <= from + 0.002:
		return
	# Overlap 1 cm past the rib edge, 4 mm behind the wall backing, to seal seam cracks with no overlap.
	var a := maxf(_fore, from - 0.01)
	var b := minf(_aft, to + 0.01)
	for wall: ShipKit.Wall in [
		flat_wall("port", _port, a, b, 0.0, _top),
		flat_wall("starboard", _starboard, a, b, 0.0, RAIL_BAND.x),
		flat_wall("starboard", _starboard, a, b, RAIL_BAND.y, _top),
		_hall.wall("starboard_high", a, b),
		ceiling_wall(Rect2(_port, a, _starboard - SLOPE - _port, b - a), _top),
	]:
		kit.plate("soot", Vector2(wall.length, wall.height), wall.at(wall.length / 2.0, wall.height / 2.0, -0.014), 0.004, 0.8)
	flat_plates(kit, flat_wall("starboard", _starboard, from, to, RAIL_BAND.x, RAIL_BAND.y), ["ash", "gun"])


# --- Walls -----------------------------------------------------------------------------------

## The doorways in one wall, as where their columns start and end along the passage, and how high they are.
func _doors(on_port: bool) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for door in V2Layout.doorways(room):
		if not door.open and (door.at.x < _hall.at.x) == on_port:
			out.append(Vector3(door.at.y - door.width / 2.0 - DOOR_SIDE, door.at.y + door.width / 2.0 + DOOR_SIDE, door.height))
	return out


static func _spans(doors: Array[Vector3]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for door in doors:
		out.append(Vector2(door.x, door.y))
	return out


## To port: plates from the slope up to the ceiling, with the pipes in front of the upper corner.
func _outer_side(kit: WornKit, fore: float, aft: float, bay_start: float) -> void:
	var doors := _doors(true)
	var taken := _spans(doors)
	taken.append(LADDER)
	for free in between(fore, aft, taken + ([TERMINAL] as Array[Vector2])):
		_slope(kit, "port_low", free)
		backing(kit, flat_wall("port", _port, free.x, free.y, SLOPE - 0.01, SLOPE + 0.02))
		_plates_or_calm(kit, flat_wall("port", _port, free.x, free.y, SLOPE + 0.02, _top - SLOPE), CALM_PORT, bay_start)
	var term_from := maxf(fore, TERMINAL.x)
	var term_to := minf(aft, TERMINAL.y)
	if term_to > term_from + 0.02:
		_plates_or_calm(kit, flat_wall("port", _port, term_from, term_to, 0.0, _top - SLOPE), CALM_PORT, bay_start)
	for door in doors:
		_over(kit, "port", _port, door, fore, aft)
	# Behind the pipes it's dark.
	for free in between(fore, aft, [LADDER] as Array[Vector2]):
		backing(kit, flat_wall("port", _port, free.x, free.y, _top - SLOPE, _top))


## To starboard: the same with a flat band behind the rail, and a slope under the ceiling.
func _inner_side(kit: WornKit, fore: float, aft: float, bay_start: float) -> void:
	var doors := _doors(false)
	var free_spans := between(fore, aft, _spans(doors))
	for free in free_spans:
		_slope(kit, "starboard_low", free)
		backing(kit, flat_wall("starboard", _starboard, free.x, free.y, SLOPE - 0.01, SLOPE + 0.02))
		kit.plates(flat_wall("starboard", _starboard, free.x, free.y, SLOPE + 0.02, RAIL_BAND.x), 0.25, DARK_MIX)
		flat_plates(kit, flat_wall("starboard", _starboard, free.x, free.y, RAIL_BAND.x, RAIL_BAND.y), ["ash", "gun"])
		_plates_or_calm(kit, flat_wall("starboard", _starboard, free.x, free.y, RAIL_BAND.y, _top - SLOPE - 0.02), CALM_STARBOARD, bay_start)
		backing(kit, flat_wall("starboard", _starboard, free.x, free.y, _top - SLOPE - 0.02, _top - SLOPE + 0.01))
	for door in doors:
		_over(kit, "starboard", _starboard, door, fore, aft)
	var slope := _hall.wall("starboard_high", fore, aft)
	if _is_name_over(fore, aft):
		backing(kit, slope)
		kit.plate("ash", Vector2(slope.length, slope.height), slope.at(slope.length / 2.0, slope.height / 2.0), 0.015)
	else:
		kit.plates(slope, 0.3, MIX)


func _plates_or_calm(kit: WornKit, on: ShipKit.Wall, calm: Dictionary, fore: float) -> void:
	for z: float in calm:
		if absf(z - fore) < 0.05:
			V2Panels.calm(kit, on, calm[z])
			return
	kit.plates(on, 0.4, MIX)


## Whether a doorway here is so high that its name is on the slope over it.
func _is_name_over(fore: float, aft: float) -> bool:
	return _doors(false).any(func(door: Vector3) -> bool: return door.z > 2.3 and door.x < aft and door.y > fore)


## A doorway's column belongs to the piece its middle is in: _dress_doorways() has the rest.
func _over(kit: WornKit, side: String, x: float, door: Vector3, fore: float, aft: float) -> void:
	var middle := (door.x + door.y) / 2.0
	if middle < fore or middle >= aft or door.z < 2.3:
		return
	# The hold's: no room between the frame and the slope, so the name goes on the slope.
	var on := _hall.wall("starboard_high" if side == "starboard" else "port_high", door.x, door.y)
	_sign(kit, V2Layout.title("hold"), on.at(on.length / 2.0, on.height * 0.34, 0.015), 1.4, 0.22, 0.014)


## Narrower here, so the floor plate clears the slopes along both sides of the passage.
func _floor_name(kit: WornKit, text: String, at: Vector3, into: Vector3) -> void:
	var place := Transform3D(Basis((-into).cross(Vector3.UP), -into, Vector3.UP), at)
	kit.floor_plate(text, place, 1.06)
	signs.append({"text": text, "at": at})


## A slope along the floor, closed at both ends.
func _slope(kit: WornKit, side: String, free: Vector2) -> void:
	kit.plates(_hall.wall(side, free.x, free.y), 0.3, MIX)
	var out := signf(_hall.at.x - _port) if side.begins_with("port") else -1.0
	var corner := _port if side.begins_with("port") else _starboard
	var cap := PackedVector2Array([Vector2.ZERO, Vector2(SLOPE - 0.008, 0), Vector2(0, SLOPE - 0.008)])
	if out < 0.0:
		cap = PackedVector2Array([Vector2.ZERO, Vector2(0, SLOPE - 0.008), Vector2(-(SLOPE - 0.008), 0)])
	for z: float in [free.x + 0.011, free.y - 0.011]:
		kit.prism("gun", cap, 0.014, ShipKit.at(corner, 0, z))


## The frame round the passage. To starboard it's open where the rail passes, and to port it
## fills the corner, so that the pipes go through it.
func _rib(kit: WornKit, z: float) -> void:
	var worn_by := kit.wear
	var rusty_by := kit.rust
	kit.wear = 1.0
	kit.rust = 0.8
	var outer := _hall.outline(0.0)
	var inner0 := _hall.outline(RIB_BANDS[0].y)
	var inner1 := _hall.outline(RIB_BANDS[1].y)
	var place := ShipKit.at(_hall.at.x, 0, z)
	for i in 8:
		var j := (i + 1) % 8
		match WornKit.Hall.SIDES[i]:
			"floor":
				continue
			"starboard":
				for part: Vector2 in [Vector2(outer[i].y, RAIL_BAND.x), Vector2(RAIL_BAND.y, outer[j].y)]:
					var a0 := inner0[i].y if is_equal_approx(part.x, outer[i].y) else part.x
					var b0 := inner0[j].y if is_equal_approx(part.y, outer[j].y) else part.y
					var a1 := inner1[i].y if is_equal_approx(part.x, outer[i].y) else part.x
					var b1 := inner1[j].y if is_equal_approx(part.y, outer[j].y) else part.y
					kit.prism("gun", [Vector2(outer[i].x, part.x), Vector2(outer[j].x, part.y), Vector2(inner0[j].x, b0), Vector2(inner0[i].x, a0)], RIB_BANDS[0].x, place)
					kit.prism("gun", [Vector2(inner0[i].x, a0), Vector2(inner0[j].x, b0), Vector2(inner1[j].x, b1), Vector2(inner1[i].x, a1)], RIB_BANDS[1].x, place)
			"port_high":
				var corner := Vector2(outer[j].x, outer[i].y)
				kit.prism("gun", [outer[i], corner, outer[j], inner0[j], inner0[i]], RIB_BANDS[0].x, place)
				kit.prism("gun", [inner0[i], inner0[j], inner1[j], inner1[i]], RIB_BANDS[1].x, place)
			_:
				kit.prism("gun", [outer[i], outer[j], inner0[j], inner0[i]], RIB_BANDS[0].x, place)
				kit.prism("gun", [inner0[i], inner0[j], inner1[j], inner1[i]], RIB_BANDS[1].x, place)
	# On the floor it's a strip between the low-slope feet that nobody trips over.
	kit.plate("gun", Vector2(_starboard - _port - 2.0 * SLOPE - 0.08, RIB_BANDS[0].x - 0.02), ShipKit.at(_hall.at.x, 0, z, Vector3(-PI / 2.0, 0, 0)), 0.014)
	for y: float in [0.4, 0.75, 1.3, 1.8, 2.3, 2.62]:
		for along: float in [-0.13, 0.13]:
			kit.bolt(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(_starboard - RIB_BANDS[0].y, y, z + along)), 0.012)
			kit.bolt(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(_port + RIB_BANDS[0].y, y, z + along)), 0.012)
	kit.wear = worn_by
	kit.rust = rusty_by


# --- Over and under ----------------------------------------------------------------------------

## Plates round the lamps, which hang in trays above them. The slab over it is out of sight.
func _ceiling(kit: WornKit, fore: float, aft: float) -> void:
	var inside := _starboard - SLOPE - 0.032
	backing(kit, ceiling_wall(Rect2(inside, fore, _starboard - SLOPE - inside + 0.02, aft - fore), _top))
	var taken: Array[Vector2] = [Vector2(_hole.position.y - 0.005, _hole.end.y + 0.005)]
	for z in LAMPS:
		taken.append(Vector2(z - TRAY.y / 2.0, z + TRAY.y / 2.0))
	for free in between(fore, aft, taken):
		var strip := ceiling_wall(Rect2(_port, free.x, inside - _port, free.y - free.x), _top)
		if strip.length < 0.05:
			backing(kit, strip)
		else:
			kit.plates(strip, 0.25, DARK_MIX)
	for z in LAMPS:
		var from := maxf(z - TRAY.y / 2.0, fore)
		var to := minf(z + TRAY.y / 2.0, aft)
		if to <= from + 0.02:
			continue
		for x: Vector2 in [Vector2(_port, LAMP_X - TRAY.x / 2.0), Vector2(LAMP_X + TRAY.x / 2.0, inside)]:
			kit.plates(ceiling_wall(Rect2(x.x, from, x.y - x.x, to - from), _top), 0.2, DARK_MIX)
		if z >= fore and z < aft:
			lamp_tray(kit, Vector3(LAMP_X, _top, z), z in LIT)
	if fore < _hole.position.y and aft > _hole.end.y or fore < _hole.end.y and aft > _hole.end.y:
		var beside := ceiling_wall(Rect2(_hole.end.x + 0.005, _hole.position.y - 0.005, inside - _hole.end.x - 0.005, _hole.size.y + 0.01), _top)
		kit.plates(beside, 0.0, DARK_MIX)


func _deck(kit: WornKit, fore: float, aft: float) -> void:
	const NAMED := 1.05  # The ends stay flat, for the names on them.
	var from := fore + (NAMED if fore == _fore else 0.0)
	var to := aft - (NAMED if aft == _aft else 0.0)
	kit.deck(Rect2(_port, from, _starboard - _port, to - from), 0.0, 0.85)
	for z: float in [_fore, _aft - NAMED]:
		if z >= fore and z < aft:
			var place := ShipKit.at(_hall.at.x, -0.03, z + NAMED / 2.0, Vector3(-PI / 2.0, 0, 0))
			kit.plate("deck", Vector2(_starboard - _port, NAMED), place, 0.03, 0.5)
			kit.bolts(place * ShipKit.at(0, 0, 0.03), Vector2(_starboard - _port, NAMED), 0.08, 0.014)


## Three pipes in the corner over the outer wall. They end in the ribs beside the ladder.
func _pipes(kit: WornKit, fore: float, aft: float) -> void:
	for free in between(fore, aft, [Vector2(RIBS[2], RIBS[3])] as Array[Vector2]):
		for i in PIPES.size():
			var x := _port + PIPES[i].x
			var y := _top - PIPES[i].y
			kit.duct([Vector3(x, y, free.x), Vector3(x, y, free.y)], PIPE, PIPE_TINTS[i])


# --- The ladder and the terminal ------------------------------------------------------------------

## Flat behind the ladder, because its uprights stand close to the wall, and on through the
## opening over it.
func _ladder_well(kit: WornKit) -> void:
	const DEPTH := 0.008
	var wall := flat_wall("port", _port, LADDER.x, LADDER.y, 0.0, _top)
	backing(kit, wall)
	kit.plate("ash", Vector2(wall.length, wall.height) - Vector2.ONE * WornKit.GAP, wall.at(wall.length / 2.0, wall.height / 2.0), DEPTH)
	# The slab's edges, flush with the opening.
	var high := _top + SLAB
	for side: Array in [["fore", _hole.position.y], ["aft", _hole.end.y]]:
		var edge := flat_wall(side[0], side[1], _port, _hole.end.x, _top - 0.03, high)
		kit.plate("gun", Vector2(edge.length, edge.height), edge.at(edge.length / 2.0, edge.height / 2.0, -0.02), 0.02)
		kit.hazard(Vector2(edge.length, 0.06), edge.at(edge.length / 2.0, 0.05, 0.0))
	var inner := flat_wall("starboard", _hole.end.x, _hole.position.y, _hole.end.y, _top - 0.03, high)
	kit.plate("gun", Vector2(inner.length, inner.height), inner.at(inner.length / 2.0, inner.height / 2.0, -0.02), 0.02)
	kit.hazard(Vector2(inner.length, 0.06), inner.at(inner.length / 2.0, 0.05, 0.0))
	var outer := flat_wall("port", _port, _hole.position.y, _hole.end.y, _top, high)
	kit.plate("gun", Vector2(outer.length, outer.height), outer.at(outer.length / 2.0, outer.height / 2.0), DEPTH)


## In the place of the layout's block, with a small lamp on the wall over it.
func _terminal(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Terminal")
	block.drawn = false
	var place := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(_port, 0, block.position.z))
	V2Fittings.terminal(kit, place)
	kit.bulkhead_lamp(place * ShipKit.at(0.16, 1.68, 0.015), "amber", true, 0.035)
	kit.sticker(Vector2(0.22, 0.08), place * ShipKit.at(-0.16, 1.68, 0.066), "paper", "seal weeps")
