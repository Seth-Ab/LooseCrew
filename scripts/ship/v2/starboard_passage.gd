extends WornRoom
## The main deck's starboard passage, sister to the port passage (port_passage.gd): same
## eight-sided bones, shallow ribs and corner pipes mirrored to starboard, with warmer umber
## and oxide accents, a crew notice board, and a halfway repair spot with an open junction
## panel and a bucket under a leaky pipe.

const RIBS: Array[float] = [-13.72, -12.32, -9.15, -7.20, -5.45, -2.75, -0.05, 3.65, 6.35, 8.40, 10.38]
const RIB_BANDS: Array[Vector2] = [Vector2(0.32, 0.05), Vector2(0.2, 0.08)]
const RAIL_BAND := Vector2(0.86, 1.14)
const TERMINAL := Vector2(7.25, 7.95)
## Alcove where the drip bucket sits flush with the outer wall, clear of the low slope.
const BUCKET_Z := -1.08
const BUCKET_SPAN := Vector2(-1.32, -0.84)
const LAMPS: Array[float] = [-11.2, -6.4, -3.9, -1.4, 2.0, 5.1, 9.4]
const LIT: Array[float] = [-11.2, -6.4, -1.4, 2.0, 9.4]
const LAMP_X := 4.76
const MIX := {"putty": 7, "umber": 5, "bone": 5, "ash": 3, "oxide": 2, "husk": 1}
const DARK_MIX := {"umber": 4, "putty": 4, "ash": 3, "gun": 3, "alloy": 3}
const PIPE_TINTS_S: Array[String] = ["oxide", "sand", "ash"]
const CALM_PORT := {-12.32: "putty", -5.45: "steel", 3.65: "moulded"}
const CALM_STARBOARD := {-9.15: "steel", -0.05: "moulded", 6.35: "olive"}

var _port := 0.0
var _starboard := 0.0
var _fore := 0.0
var _aft := 0.0
var _top := 0.0
var _hall: WornKit.Hall


func _ready() -> void:
	var bucket := GrayBlock.new()
	bucket.name = "DripBucket"
	bucket.shape = "cylinder"
	bucket.size = Vector3(0.28, 0.30, 0.28)
	bucket.position = Vector3(5.34, 0.15, BUCKET_Z)
	bucket.drawn = false
	add_child(bucket)
	super()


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
	# Three chunks along the 24 m length so what's behind the camera is culled.
	var cuts: Array[float] = [_fore, RIBS[4], RIBS[7], _aft]
	for i in 3:
		var kit := WornKit.new(312 + i)
		kit.handles = false
		_piece(kit, cuts[i], cuts[i + 1])
		if i == 0:
			_notice_board(kit)
			_dress_doorways(kit, _top - SLOPE)
		elif i == 1:
			_repair_spot(kit)
		elif i == 2:
			_terminal(kit)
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
	var a := maxf(_fore, from - 0.01)
	var b := minf(_aft, to + 0.01)
	for wall: ShipKit.Wall in [
		flat_wall("starboard", _starboard, a, b, 0.0, _top),
		flat_wall("port", _port, a, b, 0.0, RAIL_BAND.x),
		flat_wall("port", _port, a, b, RAIL_BAND.y, _top),
		_hall.wall("port_high", a, b),
		ceiling_wall(Rect2(_port + SLOPE, a, _starboard - _port - SLOPE, b - a), _top),
	]:
		kit.plate("soot", Vector2(wall.length, wall.height), wall.at(wall.length / 2.0, wall.height / 2.0, -0.014), 0.004, 0.8)
	flat_plates(kit, flat_wall("port", _port, from, to, RAIL_BAND.x, RAIL_BAND.y), ["ash", "gun"])


# --- Walls -----------------------------------------------------------------------------------

func _doors(on_starboard: bool) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for door in V2Layout.doorways(room):
		if not door.open and (door.at.x > _hall.at.x) == on_starboard:
			out.append(Vector3(door.at.y - door.width / 2.0 - DOOR_SIDE, door.at.y + door.width / 2.0 + DOOR_SIDE, door.height))
	return out


static func _spans(doors: Array[Vector3]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for door in doors:
		out.append(Vector2(door.x, door.y))
	return out


## Outer starboard wall: plates over the low slope, three pipes in the upper corner.
func _outer_side(kit: WornKit, fore: float, aft: float, bay_start: float) -> void:
	var doors := _doors(true)
	var taken := _spans(doors)
	# Keep the low slope clear at the terminal and at the drip bucket alcove.
	var no_slope: Array[Vector2] = taken + ([TERMINAL, BUCKET_SPAN] as Array[Vector2])
	for free in between(fore, aft, no_slope):
		_slope(kit, "starboard_low", free)
		var low_w := flat_wall("starboard", _starboard, free.x, free.y, 0.0, SLOPE + 0.03)
		kit.plate("soot", Vector2(low_w.length, low_w.height), low_w.at(low_w.length / 2.0, low_w.height / 2.0, -0.015), 0.004, 0.8)
		_plates_or_calm(kit, flat_wall("starboard", _starboard, free.x, free.y, SLOPE + 0.03, _top - SLOPE), CALM_STARBOARD, bay_start)
	for flat_span: Vector2 in [TERMINAL, BUCKET_SPAN]:
		var s_from := maxf(fore, flat_span.x)
		var s_to := minf(aft, flat_span.y)
		if s_to > s_from + 0.02:
			if flat_span == BUCKET_SPAN:
				flat_plates(kit, flat_wall("starboard", _starboard, s_from, s_to, 0.0, _top - SLOPE), ["umber", "putty"], 0.6)
			else:
				flat_plates(kit, flat_wall("starboard", _starboard, s_from, s_to, 0.0, _top - SLOPE), ["umber", "ash"], 0.7)
	for door in doors:
		_over(kit, "starboard", _starboard, door, fore, aft)
	backing(kit, flat_wall("starboard", _starboard, fore, aft, _top - SLOPE, _top))


## Inner port wall: flat band behind the grab rail, and a slope under the ceiling.
func _inner_side(kit: WornKit, fore: float, aft: float, bay_start: float) -> void:
	var doors := _doors(false)
	for free in between(fore, aft, _spans(doors)):
		_slope(kit, "port_low", free)
		var low_w := flat_wall("port", _port, free.x, free.y, 0.0, SLOPE + 0.03)
		kit.plate("soot", Vector2(low_w.length, low_w.height), low_w.at(low_w.length / 2.0, low_w.height / 2.0, -0.015), 0.004, 0.8)
		kit.plates(flat_wall("port", _port, free.x, free.y, SLOPE + 0.03, RAIL_BAND.x), 0.25, DARK_MIX)
		flat_plates(kit, flat_wall("port", _port, free.x, free.y, RAIL_BAND.x, RAIL_BAND.y), ["ash", "gun"])
		_plates_or_calm(kit, flat_wall("port", _port, free.x, free.y, RAIL_BAND.y, _top - SLOPE - 0.02), CALM_PORT, bay_start)
		backing(kit, flat_wall("port", _port, free.x, free.y, _top - SLOPE - 0.02, _top - SLOPE + 0.01))
	for door in doors:
		_over(kit, "port", _port, door, fore, aft)
	var slope := _hall.wall("port_high", fore, aft)
	if _is_name_over(fore, aft):
		backing(kit, slope)
		kit.plate("ash", Vector2(slope.length, slope.height), slope.at(slope.length / 2.0, slope.height / 2.0), 0.015)
	else:
		kit.plates(slope, 0.3, MIX)


func _plates_or_calm(kit: WornKit, on: ShipKit.Wall, calm: Dictionary, fore: float) -> void:
	# Keep the halfway open-panel bay and notice-board bay flat steel so wall props sit cleanly off them.
	if absf(fore - (-2.75)) < 0.05 and on.frame.basis.z.x < -0.5:
		V2Panels.calm(kit, on, "steel")
		return
	if absf(fore - (-7.20)) < 0.05 and on.frame.basis.z.x < -0.5:
		V2Panels.calm(kit, on, "steel")
		return
	for z: float in calm:
		if absf(z - fore) < 0.05:
			V2Panels.calm(kit, on, calm[z])
			return
	kit.plates(on, 0.4, MIX)


func _is_name_over(fore: float, aft: float) -> bool:
	return _doors(false).any(func(door: Vector3) -> bool: return door.z > 2.3 and door.x < aft and door.y > fore)


func _over(kit: WornKit, side: String, _x: float, door: Vector3, fore: float, aft: float) -> void:
	var middle := (door.x + door.y) / 2.0
	if middle < fore or middle >= aft or door.z < 2.3:
		return
	var on := _hall.wall("port_high" if side == "port" else "starboard_high", door.x, door.y)
	_sign(kit, V2Layout.title("hold"), on.at(on.length / 2.0, on.height * 0.34, 0.015), 1.4, 0.22, 0.014)


func _floor_name(kit: WornKit, text: String, at: Vector3, into: Vector3) -> void:
	var place := Transform3D(Basis((-into).cross(Vector3.UP), -into, Vector3.UP), at)
	kit.floor_plate(text, place, 1.06)
	signs.append({"text": text, "at": at})


func _slope(kit: WornKit, side: String, free: Vector2) -> void:
	kit.plates(_hall.wall(side, free.x, free.y), 0.3, MIX)
	var out := signf(_hall.at.x - _port) if side.begins_with("port") else -1.0
	var corner := _port if side.begins_with("port") else _starboard
	var cap := PackedVector2Array([Vector2.ZERO, Vector2(SLOPE - 0.008, 0), Vector2(0, SLOPE - 0.008)])
	if out < 0.0:
		cap = PackedVector2Array([Vector2.ZERO, Vector2(0, SLOPE - 0.008), Vector2(-(SLOPE - 0.008), 0)])
	for z: float in [free.x + 0.011, free.y - 0.011]:
		kit.prism("gun", cap, 0.014, ShipKit.at(corner, 0, z))


## Eight-sided rib: open to port for the grab rail, filled to starboard so the pipes pass through.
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
			"port":
				for part: Vector2 in [Vector2(outer[j].y, RAIL_BAND.x), Vector2(RAIL_BAND.y, outer[i].y)]:
					var a0 := inner0[j].y if is_equal_approx(part.x, outer[j].y) else part.x
					var b0 := inner0[i].y if is_equal_approx(part.y, outer[i].y) else part.y
					var a1 := inner1[j].y if is_equal_approx(part.x, outer[j].y) else part.x
					var b1 := inner1[i].y if is_equal_approx(part.y, outer[i].y) else part.y
					kit.prism("gun", [Vector2(outer[j].x, part.x), Vector2(inner0[j].x, a0), Vector2(inner0[i].x, b0), Vector2(outer[i].x, part.y)], RIB_BANDS[0].x, place)
					kit.prism("gun", [Vector2(inner0[j].x, a0), Vector2(inner1[j].x, a1), Vector2(inner1[i].x, b1), Vector2(inner0[i].x, b0)], RIB_BANDS[1].x, place)
			"starboard_high":
				var corner := Vector2(outer[i].x, outer[j].y)
				kit.prism("gun", [outer[i], corner, outer[j], inner0[j], inner0[i]], RIB_BANDS[0].x, place)
				kit.prism("gun", [inner0[i], inner0[j], inner1[j], inner1[i]], RIB_BANDS[1].x, place)
			_:
				kit.prism("gun", [outer[i], outer[j], inner0[j], inner0[i]], RIB_BANDS[0].x, place)
				kit.prism("gun", [inner0[i], inner0[j], inner1[j], inner1[i]], RIB_BANDS[1].x, place)
	kit.plate("gun", Vector2(_starboard - _port - 2.0 * SLOPE - 0.08, RIB_BANDS[0].x - 0.04), ShipKit.at(_hall.at.x, 0, z, Vector3(-PI / 2.0, 0, 0)), 0.014)
	for y: float in [0.4, 0.75, 1.3, 1.8, 2.3, 2.62]:
		for along: float in [-0.13, 0.13]:
			kit.bolt(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(_starboard - RIB_BANDS[0].y, y, z + along)), 0.012)
			kit.bolt(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(_port + RIB_BANDS[0].y, y, z + along)), 0.012)
	kit.wear = worn_by
	kit.rust = rusty_by


# --- Over and under ----------------------------------------------------------------------------

func _ceiling(kit: WornKit, fore: float, aft: float) -> void:
	var inside := _port + SLOPE + 0.032
	backing(kit, ceiling_wall(Rect2(_port + SLOPE - 0.02, fore, inside - (_port + SLOPE) + 0.02, aft - fore), _top))
	var taken: Array[Vector2] = []
	for z in LAMPS:
		taken.append(Vector2(z - TRAY.y / 2.0, z + TRAY.y / 2.0))
	for free in between(fore, aft, taken):
		var strip := ceiling_wall(Rect2(inside, free.x, _starboard - inside, free.y - free.x), _top)
		if strip.length < 0.05:
			backing(kit, strip)
		else:
			kit.plates(strip, 0.25, DARK_MIX)
	for z in LAMPS:
		var from := maxf(z - TRAY.y / 2.0, fore)
		var to := minf(z + TRAY.y / 2.0, aft)
		if to <= from + 0.02:
			continue
		for x: Vector2 in [Vector2(inside, LAMP_X - TRAY.x / 2.0), Vector2(LAMP_X + TRAY.x / 2.0, _starboard)]:
			kit.plates(ceiling_wall(Rect2(x.x, from, x.y - x.x, to - from), _top), 0.2, DARK_MIX)
		if z >= fore and z < aft:
			lamp_tray(kit, Vector3(LAMP_X, _top, z), z in LIT)


func _deck(kit: WornKit, fore: float, aft: float) -> void:
	const NAMED := 1.05
	var from := fore + (NAMED if fore == _fore else 0.0)
	var to := aft - (NAMED if aft == _aft else 0.0)
	kit.deck(Rect2(_port, from, _starboard - _port, to - from), 0.0, 0.85)
	for z: float in [_fore, _aft - NAMED]:
		if z >= fore and z < aft:
			var place := ShipKit.at(_hall.at.x, -0.03, z + NAMED / 2.0, Vector3(-PI / 2.0, 0, 0))
			kit.plate("deck", Vector2(_starboard - _port, NAMED), place, 0.03, 0.5)
			kit.bolts(place * ShipKit.at(0, 0, 0.03), Vector2(_starboard - _port, NAMED), 0.08, 0.014)


func _pipes(kit: WornKit, fore: float, aft: float) -> void:
	for i in PIPES.size():
		var x := _starboard - PIPES[i].x
		var y := _top - PIPES[i].y
		kit.duct([Vector3(x, y, fore), Vector3(x, y, aft)], PIPE, PIPE_TINTS_S[i])


# --- Story spots and terminal ------------------------------------------------------------------

## Crew notice board on the outer wall between the workshop and starboard gun bays.
func _notice_board(kit: WornKit) -> void:
	var on := flat_wall("starboard", _starboard, -7.0, -5.65, 0.0, _top)
	var board := on.at(0.68, 1.56, V2Panels.DEPTH + 0.005)
	kit.plate("umber", Vector2(0.96, 0.64), board, 0.022)
	kit.plate("wool", Vector2(0.88, 0.56), board * ShipKit.at(0, 0, 0.022), 0.005, 0.92)
	var notes: Array = [
		[Vector2(-0.27, 0.13), 0.04, "FIX DRIP BY GUN"],
		[Vector2(0.27, 0.13), -0.05, "TOOLS BACK"],
		[Vector2(-0.27, -0.13), -0.03, "NO CRATES HERE"],
		[Vector2(0.27, -0.13), 0.06, "SHIFT B CHECK"],
	]
	for n: Array in notes:
		var at := board * ShipKit.at(n[0].x, n[0].y, 0.031, Vector3(0, 0, n[1]))
		kit.sticker(Vector2(0.25, 0.13), at, "paper", n[2])
		kit.turned("warning", [Vector2(0.008, 0), Vector2(0.008, 0.01), Vector2(0, 0.01)], at * ShipKit.at(0, 0.048, 0.004), 0.5, 0.0, 8)
	# Small schematic card pinned cleanly in the center gap between the notes.
	var card := board * ShipKit.at(0.0, 0.0, 0.031, Vector3(0, 0, 0.02))
	kit.plate("navy", Vector2(0.13, 0.18), card, 0.004, 0.5)
	kit.plate("letters", Vector2(0.09, 0.014), card * ShipKit.at(0, 0.03, 0.004), 0.003)
	kit.plate("letters", Vector2(0.075, 0.014), card * ShipKit.at(0, -0.02, 0.004), 0.003)
	kit.turned("sand", [Vector2(0.008, 0), Vector2(0.008, 0.01), Vector2(0, 0.01)], card * ShipKit.at(0, 0.072, 0.005), 0.5, 0.0, 8)
	kit.name_plate("NOTICES", on.at(0.68, 2.02, V2Panels.DEPTH + 0.005), 0.52, "olive")


## Halfway repair spot: open junction panel with mended cables, leaky pipe collar and drip bucket.
func _repair_spot(kit: WornKit) -> void:
	# 1) Open electrical junction box with door swung back flat against the wall (<= 0.115 m off wall).
	var on := flat_wall("starboard", _starboard, -2.55, -1.35, 0.0, _top)
	var base_z := V2Panels.DEPTH + 0.005
	var box := on.at(0.76, 1.48, base_z)
	var bsize := Vector2(0.56, 0.68)
	kit.plate("gun", bsize + Vector2.ONE * 0.06, box, 0.024)
	kit.plate("soot", bsize - Vector2.ONE * 0.04, box * ShipKit.at(0, 0, 0.024), 0.006, 0.85)
	# Terminal blocks and brass splice lugs inside the open housing.
	for row in 3:
		var ry := -0.18 + row * 0.18
		kit.plate("alloy", Vector2(0.42, 0.07), box * ShipKit.at(0, ry, 0.030), 0.014)
		for k in 5:
			kit.bolt(box * ShipKit.at(-0.16 + k * 0.08, ry, 0.044), 0.01, 0.008)
	# Hinged oxide door swung open flat to the fore side (local -X).
	var door_at := box * ShipKit.at(-bsize.x - 0.03, 0.0, 0.008)
	kit.plate("oxide", bsize, door_at, 0.022)
	kit.plate("gun", bsize - Vector2.ONE * 0.08, door_at * ShipKit.at(0, 0, 0.022), 0.008)
	for hy: float in [-0.22, 0.22]:
		kit.block("iron", Vector3(0.045, 0.06, 0.024), box * ShipKit.at(-bsize.x / 2.0 - 0.025, hy, 0.028), 0.42, 0.45)
	# Mended cables looping out cleanly and taped with sand electrical tape (max Z <= 0.114 m).
	var wires: Array = [
		["wire_red", Vector3(-0.18, 0.24, 0.034), Vector3(-0.08, 0.06, 0.062), Vector3(0.04, -0.18, 0.036)],
		["wire_blue", Vector3(-0.10, 0.24, 0.034), Vector3(0.08, 0.02, 0.066), Vector3(0.16, -0.22, 0.036)],
		["wire_brown", Vector3(0.06, 0.24, 0.034), Vector3(0.18, 0.08, 0.058), Vector3(0.14, -0.12, 0.036)],
		["rubber", Vector3(-0.20, -0.22, 0.034), Vector3(-0.04, -0.06, 0.064), Vector3(0.18, 0.14, 0.036)],
		["wire_red", Vector3(0.16, 0.22, 0.034), Vector3(0.02, 0.10, 0.056), Vector3(-0.14, -0.16, 0.036)],
		["sand", Vector3(-0.12, -0.20, 0.034), Vector3(0.06, -0.04, 0.068), Vector3(0.18, 0.06, 0.036)],
	]
	for w: Array in wires:
		kit.tube(w[0], 0.011, [w[1], w[2], w[3]], box, true, 0.6, 0.0, 6)
		kit.block("sand", Vector3(0.026, 0.024, 0.024), box * ShipKit.at(w[2].x, w[2].y, w[2].z))
	# Small glowing status lamps and work sticker.
	kit.lamp("screen", Vector3(0.028, 0.022, 0.012), box * ShipKit.at(0.20, 0.27, 0.038), 0.22)
	kit.lamp("failed", Vector3(0.024, 0.018, 0.012), box * ShipKit.at(0.13, 0.27, 0.038), 0.18)
	kit.sticker(Vector2(0.32, 0.09), door_at * ShipKit.at(0, 0.12, 0.031), "paper", "LIVE - MENDING")
	kit.hazard(Vector2(0.46, 0.05), box * ShipKit.at(0, -bsize.y / 2.0 - 0.06, 0.002))
	# Mounted recessed into the steel panel (<= 0.111 m total reach off wall).
	kit.bulkhead_lamp(on.at(0.76, 1.48 + bsize.y / 2.0 + 0.12, 0.022), "amber", true, 0.028)

	# 2) Leaky pipe repair wrap directly over the drip bucket, plus damp drip streak down the alcove wall.
	var leak := Vector3(_starboard - PIPES[0].x, _top - PIPES[0].y, BUCKET_Z)
	kit.turned("brass", [Vector2(0.058, -0.08), Vector2(0.070, -0.07), Vector2(0.070, 0.07), Vector2(0.058, 0.08)],
		ShipKit.at(leak.x, leak.y, leak.z), 0.4, 0.45, 14)
	kit.turned("wool", [Vector2(0.062, -0.045), Vector2(0.078, -0.025), Vector2(0.078, 0.025), Vector2(0.062, 0.045)],
		ShipKit.at(leak.x, leak.y, leak.z), 0.9, 0.0, 12)
	kit.turned("alloy", [Vector2(0.005, 0.0), Vector2(0.012, 0.022), Vector2(0.0, 0.032)],
		ShipKit.at(leak.x, leak.y - 0.098, leak.z, Vector3(PI / 2.0, 0, 0)), 0.15, 0.6, 8)
	# Subtle damp vertical streak on the flat alcove wall behind the bucket.
	var streak_w := flat_wall("starboard", _starboard, BUCKET_SPAN.x, BUCKET_SPAN.y, 0.0, _top - SLOPE)
	kit.plate("soot", Vector2(0.055, 2.2), streak_w.at(0.24, 1.45, 0.020), 0.003, 0.16, 0.2)

	# 3) Worn ochre utility drip bucket strictly inside DripBucket GrayBlock (pos 5.34, 0.15, BUCKET_Z; r=0.14, h=0.30).
	var bplace := ShipKit.at(5.34, 0.0, BUCKET_Z, Vector3(-PI / 2.0, 0, 0))
	kit.turned("sand", [
		Vector2(0.0, 0.004), Vector2(0.105, 0.004), Vector2(0.132, 0.278),
		Vector2(0.138, 0.285), Vector2(0.138, 0.296), Vector2(0.125, 0.296),
		Vector2(0.118, 0.275), Vector2(0.098, 0.020), Vector2(0.0, 0.020),
	], bplace, 0.52, 0.15, 18)
	kit.turned("navy", [Vector2(0.114, 0.205), Vector2(0.114, 0.210), Vector2(0.0, 0.210)], bplace, 0.12, 0.4, 16)
	var bail := PackedVector3Array()
	for k in 9:
		var ang := lerpf(0.0, PI, float(k) / 8.0)
		bail.append(Vector3(cos(ang) * 0.134, 0.272 - sin(ang) * 0.09, sin(ang) * 0.134))
	kit.tube("iron", 0.005, bail, ShipKit.at(5.34, 0.0, BUCKET_Z, Vector3(0, -PI / 2.0, 0)), false, 0.42, 0.45, 5)


func _terminal(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Terminal")
	block.drawn = false
	var place := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(_starboard, 0, block.position.z))
	V2Fittings.terminal(kit, place)
	kit.bulkhead_lamp(place * ShipKit.at(-0.16, 1.68, 0.018), "amber", true, 0.035)
	kit.sticker(Vector2(0.24, 0.08), place * ShipKit.at(0.16, 1.68, 0.020), "paper", "LOG FAULTS")
