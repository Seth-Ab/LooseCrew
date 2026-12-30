extends WornRoom
## The six cabins of the Jerry-Rig v2 (docs/SHIP_V2.md, The cabins). The same room, each lived in
## by somebody else (cab_moss.jpg and the other five): LOOKS says what differs.
##
## Everything is written in the cabin's own terms, so that the starboard ones are mirrored and the
## two with their door at the fore end (2 and 5) turn round. `a` goes from the gallery wall (0)
## to the outer wall (DEEP), `h` is over the floor, and `b` goes along the ship from the middle,
## toward the end with the door. Signs and letters are never mirrored.
##
## The wall at the door end stays empty for what players buy (DecorWall). The eight sides are in
## the ends, the ceiling and the ribs flat on them, so the whole room is in sight from the door.

const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")

const FLOOR := 3.5
## The inside of the room: from wall to wall, the half of its length, and its height.
const INNER := 5.8  # |x| of the gallery wall's face.
const DEEP := 4.4
const HIGH := 3.5
## Where the outer wall starts to lean in, and how far it gets.
const BEND := 2.6
const LEAN := 0.9
## What's cut off the corners at the floor and at the ceiling, at both ends.
const FOOT := 0.4
const TOP := 0.5
## The ribs flat on the two end walls and over the ceiling: how far from the gallery wall.
const RIBS: Array[float] = [1.263, 3.263]
## The bunk's side housings and the box over it, from here to the outer wall.
const ALCOVE := DEEP - 0.5
## How high the punching bag's chain is fixed, under the leaning wall.
const HANG := 3.22
## The cloth of each cabin's colors.
const CLOTH := {"petrol": "wool_blue", "oxide": "rug", "sand": "wool", "vinyl": "vinyl", "navy": "pad_dark", "olive": "leaf_dark"}
## The belongings along the far wall were laid out for a room half this long, and are drawn this
## much bigger, about a place on the floor that was at WAS_A and is now at NOW_A.
const WAS := 2.75
const WAS_A := 2.5
const NOW_A := 2.62
const GROW := 1.13

const LOOKS := {
	"cabin_1": {"number": "1", "accent": "petrol", "lower": "olive", "main": "putty", "glow": "working", "nook": ["vent", "cables"], "desk": "seeds"},
	"cabin_2": {"number": "2", "accent": "oxide", "lower": "oxide", "main": "umber", "glow": "amber", "nook": ["pipes", "steel"], "desk": "mugs"},
	"cabin_3": {"number": "3", "accent": "sand", "lower": "umber", "main": "husk", "glow": "amber", "nook": ["service", "vent"], "desk": "stones"},
	"cabin_4": {"number": "4", "accent": "vinyl", "lower": "shell", "main": "ash", "glow": "cool", "nook": ["pipes", "cables"], "desk": "jar"},
	"cabin_5": {"number": "5", "accent": "navy", "lower": "umber", "main": "shell", "glow": "cool", "nook": ["cables", "service"], "desk": "sleeves"},
	"cabin_6": {"number": "6", "accent": "olive", "lower": "umber", "main": "husk", "glow": "amber", "nook": ["steel", "vent"], "desk": "tools"},
}

var _worn: WornKit
var _look: Dictionary
var _m := -1.0  # Which side of the ship.
var _s := 1.0  # Which way along the ship the door is.
var _zc := 0.0
var _door_b := 1.9
## Half the room's length.
var _half := 3.1
## Added to every place (into the room, along it), for parts laid out somewhere else.
var _shift := Vector2.ZERO
var _growing := false
var _random := RandomNumberGenerator.new()


func _dress() -> void:
	_look = LOOKS[room]
	var area := inner()
	_m = signf(area.get_center().x)
	_zc = area.get_center().y
	_half = area.size.y / 2.0
	var door: Dictionary = V2Layout.doorways(room)[0]
	_s = signf(door.at.y - _zc)
	_door_b = (door.at.y - _zc) * _s
	_random.seed = room.hash()
	for name: String in ["Bunk", "Locker"]:
		(get_node(name) as GrayBlock).drawn = false
	_worn = WornKit.new(room.hash() % 1000)
	_worn.handles = false
	_worn.wear = 0.75
	_floor_and_top()
	_gallery_wall()
	_end_walls()
	_outer_wall()
	_slants()
	_ribs()
	_alcove()
	_shift = Vector2(0.3, 0.0)
	_bunk()
	_shift = Vector2.ZERO
	_locker()
	_shift = Vector2(0.0, 0.71)
	_desk()
	_shift = Vector2.ZERO
	_coat()
	_rug()
	_decor_wall()
	_sitting()
	_belongings()
	call("_more_%s" % _look.number)
	_dress_doorways(_worn, 2.95)
	add_child(_worn.build())


# --- The cabin's own terms ---------------------------------------------------------------------

func _at(a: float, h: float, b: float) -> Vector3:
	return Vector3(_m * (INNER + a + _shift.x), FLOOR + h, _zc + _s * (b + _shift.y))


## A way, as far into the room's depth, up and along as given.
func _way(a: float, h: float, b: float) -> Vector3:
	return Vector3(_m * a, h, _s * b).normalized()


## A place on a face that looks along `out`, with Y up (or along `up`, on a floor).
func _face(a: float, h: float, b: float, out: Vector3, up := Vector3.UP) -> Transform3D:
	return Transform3D(Basis(up.cross(out), up, out).orthonormalized(), _at(a, h, b))


## A turned thing standing up: its Z is up.
func _stand(a: float, h: float, b: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), _at(a, h, b))


func _cube(tint: String, a: Vector2, h: Vector2, b: Vector2, rough := 0.55, metal := 0.0) -> void:
	_worn.block(tint, Vector3(a.y - a.x, h.y - h.x, b.y - b.x), Transform3D(Basis.IDENTITY, _at((a.x + a.y) / 2.0, (h.x + h.y) / 2.0, (b.x + b.y) / 2.0)), rough, metal)


func _lamp(tint: String, a: Vector2, h: Vector2, b: Vector2, power := 0.4) -> void:
	_worn.lamp(tint, Vector3(a.y - a.x, h.y - h.x, b.y - b.x), Transform3D(Basis.IDENTITY, _at((a.x + a.y) / 2.0, (h.x + h.y) / 2.0, (b.x + b.y) / 2.0)), power)


## What's solid where the dressing sticks out, undrawn.
func _solid(name: String, a: Vector2, h: Vector2, b: Vector2) -> void:
	_solid_box(name, Vector3(a.y - a.x, h.y - h.x, b.y - b.x), Transform3D(Basis.IDENTITY, _at((a.x + a.y) / 2.0, (h.x + h.y) / 2.0, (b.x + b.y) / 2.0)))


func _solid_box(name: String, size: Vector3, place: Transform3D) -> void:
	var block := GrayBlock.new()
	block.name = name
	block.size = size
	block.tint = "bone"
	block.drawn = false
	if _growing:  # As its belongings are drawn.
		block.size = size * GROW
		place.origin = _grown() * place.origin
	block.transform = place
	add_child(block, true)


## A flat stretch of one of the four walls: "outer", "gallery", "far" or "door".
func _side(which: String, from: float, to: float, low: float, high: float) -> ShipKit.Wall:
	var outer := "port" if _m < 0 else "starboard"
	var gallery := "starboard" if _m < 0 else "port"
	if which == "outer" or which == "gallery":
		var z0 := _zc + _s * from
		var z1 := _zc + _s * to
		return flat_wall(outer if which == "outer" else gallery, _m * (INNER + (DEEP if which == "outer" else 0.0)), minf(z0, z1), maxf(z0, z1), FLOOR + low, FLOOR + high)
	var b := -_half if which == "far" else _half
	var side := "fore" if _s * b < 0.0 else "aft"
	var x0 := _m * (INNER + from)
	var x1 := _m * (INNER + to)
	return flat_wall(side, _zc + _s * b, minf(x0, x1), maxf(x0, x1), FLOOR + low, FLOOR + high)


## A flat piece through places given as (a, h, b), facing `out`, with dark behind it.
func _piece(tint: String, corners: Array[Vector3], out: Vector3, deep := 0.03, behind := true) -> void:
	var points := PackedVector3Array()
	var back := PackedVector3Array()
	for corner in corners:
		var at := _at(corner.x, corner.y, corner.z)
		points.append(at)
		back.append(at - out * 0.012)
	piece(_worn, tint, points, out, deep)
	if behind:
		piece(_worn, "soot", back, out, 0.008, 0.0)


# --- The shell -------------------------------------------------------------------------------

func _floor_and_top() -> void:
	var area := inner()
	_worn.deck(area, FLOOR, 1.1)
	var flat := Rect2(Vector2(minf(_at(0, 0, 0).x, _at(DEEP - LEAN, 0, 0).x), area.position.y), Vector2(DEEP - LEAN, area.size.y))
	var lamp: Light3D = get_node("Light")
	var tray := Vector2(lamp.position.x, lamp.position.z)
	WornRoom.ceiling(_worn, flat, FLOOR + HIGH, [tray], {"gun": 3, "umber": 3, "ash": 1})
	lamp_tray(_worn, Vector3(tray.x, FLOOR + HIGH, tray.y), true)
	# Pipes and a bundle of cable under the ceiling on the gallery side, from slant to slant.
	var pipe_tints: Array[String] = [_look.accent, "putty"]
	for i in 2:
		var off: float = [0.09, 0.055][i]
		var high: float = [3.38, 3.27][i]
		_worn.duct([_at(off, high, 0.25 - _half), _at(off, high, _half - 0.25)], [0.045, 0.03][i], pipe_tints[i])
	for i in 2:
		var cable_at := Vector2(0.16 + i * 0.045, 3.43 - i * 0.012)
		_worn.tube(["rubber", "vinyl"][i], 0.012, [_at(cable_at.x, cable_at.y, 0.3 - _half), _at(cable_at.x, cable_at.y, _half - 0.3)], Transform3D.IDENTITY, false, 0.6, 0.0, 6)


func _gallery_wall() -> void:
	var column := Vector2(_door_b - 0.825, _door_b + 0.825)
	for free: Vector2 in between(-_half, _half, [column]):
		flat_plates(_worn, _side("gallery", free.x, free.y, 0.0, 0.3), ["gun"], 1.4)
		flat_plates(_worn, _side("gallery", free.x, free.y, 0.3, 1.2), [_look.lower], 1.0)
		flat_plates(_worn, _side("gallery", free.x, free.y, 1.2, 2.4), [_look.main, "umber"], 0.9)
		flat_plates(_worn, _side("gallery", free.x, free.y, 2.4, HIGH), ["umber"], 1.3)
	flat_plates(_worn, _side("gallery", column.x, minf(column.y, _half), 2.95, HIGH), ["umber"], 1.0)


func _end_walls() -> void:
	var flat := DEEP - LEAN
	V2Panels.calm(_worn, _side("far", 0.0, 1.25, 0.0, HIGH - TOP), "steel")
	V2Panels.calm(_worn, _side("far", 1.25, flat, 0.0, HIGH - TOP), "steel")
	V2Panels.calm(_worn, _side("door", 0.0, 1.25, 0.0, HIGH - TOP), "steel")
	V2Panels.calm(_worn, _side("door", 1.25, flat, 0.0, HIGH - TOP), _look.main, _look.lower)
	for end: float in [-1.0, 1.0]:
		var b := end * _half
		var out := _way(0, 0, -end)
		# Behind the slant at the top, and in the corner under the leaning wall.
		_piece("umber", [Vector3(0, HIGH - TOP, b), Vector3(flat, HIGH - TOP, b), Vector3(flat, HIGH, b), Vector3(0, HIGH, b)], out)
		_piece("gun", [Vector3(flat, 0, b), Vector3(DEEP, 0, b), Vector3(DEEP, 0.294, b), Vector3(flat, 0.294, b)], out, 0.045)
		var back := end * (_half + 0.025)  # Behind the seam, so nothing shows through it.
		_piece("soot", [Vector3(flat, 0.27, back), Vector3(DEEP, 0.27, back), Vector3(DEEP, 0.33, back), Vector3(flat, 0.33, back)], out, 0.008, false)
		_piece(_look.lower, [Vector3(flat, 0.3, b), Vector3(DEEP, 0.3, b), Vector3(DEEP, 1.12, b), Vector3(flat, 1.12, b)], out)
		_piece("umber", [Vector3(flat, 1.12, b), Vector3(DEEP, 1.12, b), Vector3(DEEP, BEND, b), Vector3(flat, BEND, b)], out)
		_piece("umber", [Vector3(flat, BEND, b), Vector3(DEEP, BEND, b), Vector3(flat, HIGH, b)], out)


func _outer_wall() -> void:
	# The two nooks beside the alcove, with a bay each.
	V2Panels.bay(_worn, _side("outer", -_half, -1.35, 0.0, BEND), _look.nook[0], {"main": _look.main, "lower": _look.lower, "kick": "gun", "header": "umber", "accent": _look.accent})
	V2Panels.bay(_worn, _side("outer", 1.35, _half, 0.0, BEND), _look.nook[1], {"main": _look.main, "lower": _look.lower, "kick": "gun", "header": "umber", "accent": _look.accent})
	var on := _side("outer", -1.35, 1.35, 0.0, BEND)
	var window: Dictionary = windows[0]
	var middle := on.length / 2.0
	var size := Vector2(window.width, window.top - window.sill)
	var hole := Rect2(Vector2(middle, window.sill) - Vector2(size.x / 2.0, 0), size).grow(0.05)
	for part: Array in [
		[Rect2(0, 0, on.length, 0.6), "gun"], [Rect2(0, 0.6, on.length, hole.position.y - 0.6), _look.lower],
		[Rect2(0, hole.position.y, hole.position.x, hole.size.y), "umber"], [Rect2(hole.end.x, hole.position.y, on.length - hole.end.x, hole.size.y), "umber"],
		[Rect2(0, hole.end.y, on.length, BEND - hole.end.y), _look.main]]:
		backing(_worn, V2Panels.flat_part(on, part[0]))
		V2Panels.sheets(_worn, on, part[0], part[1])
	_worn.prism("soot", WornKit.octagon(hole.size + Vector2.ONE * 0.012, 0.002), 0.008,
		on.at(middle, (window.sill + window.top) / 2.0, 0.006), WornKit.octagon(size - Vector2.ONE * 0.012, 0.24), 0.8)
	# The window's eight-sided frame, which reaches back to the glass.
	const BACK := 0.118  # Under 0.12, or the hole check takes it for one.
	const FRONT := 0.075
	var ring := size + Vector2.ONE * 0.28
	var place := on.at(middle, (window.sill + window.top) / 2.0, (FRONT - BACK) / 2.0)
	_worn.prism("gun", WornKit.octagon(ring, 0.3), FRONT + BACK, place, WornKit.octagon(size, 0.24))
	var lip := place * ShipKit.at(0, 0, (FRONT + BACK) / 2.0 + 0.006)
	_worn.prism("iron", WornKit.octagon(size + Vector2.ONE * 0.05, 0.255), 0.01, lip, WornKit.octagon(size, 0.24))
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			_worn.bolt(place * ShipKit.at(x * 0.4, y * (ring.y / 2.0 - 0.05), (FRONT + BACK) / 2.0), 0.018, 0.012)
			_worn.bolt(place * ShipKit.at(x * (ring.x / 2.0 - 0.05), y * 0.12, (FRONT + BACK) / 2.0), 0.018, 0.012)
	# The leaning part over it all, which is the ceiling over the bunk.
	var out := _way(-1, -1, 0)
	var cuts: Array[float] = [-_half, -1.35, 0.0, 1.35, _half]
	var tints: Array[String] = ["umber", _look.main, "umber", "ash"]
	for i in 4:
		var b0 := cuts[i]
		var b1 := cuts[i + 1]
		var mid := BEND + LEAN * 0.5
		var a_mid := DEEP - LEAN * 0.5
		_piece(tints[i], [Vector3(DEEP, BEND, b0), Vector3(DEEP, BEND, b1), Vector3(a_mid, mid, b1), Vector3(a_mid, mid, b0)], out)
		_piece(tints[(i + 2) % 4], [Vector3(a_mid, mid, b0), Vector3(a_mid, mid, b1), Vector3(DEEP - LEAN, HIGH, b1), Vector3(DEEP - LEAN, HIGH, b0)], out)
		for corner: Vector2 in [Vector2(b0 + 0.08, 0.1), Vector2(b1 - 0.08, 0.1), Vector2(b0 + 0.08, 0.9), Vector2(b1 - 0.08, 0.9)]:
			var up := corner.y * LEAN
			_worn.bolt(_face(DEEP - up, BEND + up, corner.x, out, _way(-1, 1, 0)) * ShipKit.at(0, 0, 0.03), 0.014)
	_worn.tube("gun", 0.035, [_at(DEEP - 0.02, BEND - 0.01, -_half), _at(DEEP - 0.02, BEND - 0.01, _half)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)


## A slant across a corner between a wall and the floor or the ceiling: from (b0, h0) to (b1, h1),
## `from` to `to` deep into the room. Solid, with plates on it.
func _slant(from: float, to: float, p0: Vector2, p1: Vector2, tint: String, name: String) -> void:
	var span := p1 - p0
	var normal := Vector2(-span.y, span.x).normalized()
	var toward := Vector2(0, HIGH / 2.0) - (p0 + p1) / 2.0
	if normal.dot(toward) < 0.0:
		normal = -normal
	var out := _way(0, normal.y, normal.x)
	var mid := (p0 + p1) / 2.0
	var long := span.length()
	var up := out.cross(_way(1, 0, 0)).normalized()
	var face := _face((from + to) / 2.0, mid.y, mid.x, out, up)
	_solid_box(name, Vector3(to - from, long, 0.1), face * ShipKit.at(0, 0, -0.05))
	var count := maxi(1, roundi((to - from) / 0.9))
	var wide := (to - from) / count
	_worn.plate("soot", Vector2(to - from, long + 0.04), face * ShipKit.at(0, 0, -0.05), 0.006, 0.8)
	for i in count:
		var place := face * ShipKit.at((i + 0.5) * wide - (to - from) / 2.0, 0, -0.035)
		var size := Vector2(wide, long) - Vector2.ONE * WornKit.GAP
		_worn.plate(tint if i % 2 == 0 else "umber", size, place, 0.025)
		_worn.bolts(place * ShipKit.at(0, 0, 0.025), size, 0.05, 0.011)


func _slants() -> void:
	var flat := DEEP - LEAN
	for end: float in [-1.0, 1.0]:
		_slant(0.0, flat + 0.05, Vector2(end * _half, HIGH - TOP), Vector2(end * (_half - TOP), HIGH), _look.main, "TopSlant")
	# At the floor only where nothing stands against the wall.
	_slant(0.62, 1.38, Vector2(-_half, FOOT), Vector2(-_half + FOOT, 0), "gun", "FootSlant")
	_slant(0.42, 3.4, Vector2(_half, FOOT), Vector2(_half - FOOT, 0), "gun", "FootSlant")


## Shallow eight-sided ribs, flat on the end walls and the ceiling. On the far wall the outer one
## starts over what stands there.
func _ribs() -> void:
	for a: float in RIBS:
		for end: String in ["far", "door"]:
			# Just under the ceiling plates, whose faces would otherwise flicker through.
			var on := _side(end, 0.0, DEEP, 0.0, HIGH - 0.006)
			var x := absf(_at(a, 0, 0).x - on.at(0, 0).origin.x)
			var foot := FOOT
			if end == "far":
				foot = 2.92 if a > 2.0 else 0.0
			WornRoom.frame(_worn, on, x, _half, TOP, foot)
		for end: float in [-1.0, 1.0]:  # Where a rib hangs under the slant, it's as solid as it.
			var out := _way(0, -1, -end)
			var on_slant := _face(a, HIGH - TOP / 2.0, end * (_half - TOP / 2.0), out, out.cross(_way(1, 0, 0)).normalized())
			_solid_box("RibCorner", Vector3(0.29, TOP * sqrt(2.0) + 0.2, 0.085), on_slant * ShipKit.at(0, 0, 0.0425))


## The two housings beside the bunk and the box over it, with a light strip underneath.
func _alcove() -> void:
	var into := _way(-1, 0, 0)
	for end: float in [-1.0, 1.0]:
		var b := Vector2(minf(end * 1.0, end * 1.35), maxf(end * 1.0, end * 1.35))
		_solid("Housing", Vector2(ALCOVE - 0.045, DEEP), Vector2(0, 2.25), b)
		_cube("umber", Vector2(ALCOVE + 0.02, DEEP - 0.01), Vector2(0.0, 2.256), Vector2(b.x + 0.013, b.y - 0.013))
		var mid := end * 1.175
		var front := _face(ALCOVE + 0.02, 0, mid, into)
		for part: Array in [[0.02, 0.45, "gun"], [0.47, 1.25, _look.accent], [1.27, 2.24, _look.main]]:
			var size := Vector2(0.32, part[1] - part[0])
			_worn.plate(part[2], size, front * ShipKit.at(0, (part[0] + part[1]) / 2.0, 0), 0.02)
			_worn.bolts(front * ShipKit.at(0, (part[0] + part[1]) / 2.0, 0.02), size, 0.04, 0.01)
		for i in 5:
			_worn.plate("soot", Vector2(0.22, 0.016), front * ShipKit.at(0, 0.1 + i * 0.055, 0.02), 0.004, 0.8)
		if end < 0.0:
			_worn.dial(0.07, front * ShipKit.at(0, 1.75, 0.02), 0.6)
			_worn.sticker(Vector2(0.2, 0.08), front * ShipKit.at(0, 1.55, 0.022), "paper", "air")
		else:
			for i in 3:
				_worn.plate("soot", Vector2(0.05, 0.08), front * ShipKit.at((i - 1) * 0.08, 1.7, 0.02), 0.004, 0.8)
				_worn.block("iron", Vector3(0.022, 0.05, 0.012), front * ShipKit.at((i - 1) * 0.08, 1.7 + 0.01 * (i % 2 * 2 - 1), 0.022), 0.42, 0.45)
			_worn.lamp(_look.glow, Vector3(0.03, 0.03, 0.01), front * ShipKit.at(0.07, 1.9, 0.02), 0.6)
	_solid("Soffit", Vector2(ALCOVE - 0.045, DEEP), Vector2(2.25, BEND), Vector2(-1.35, 1.35))
	_cube("gun", Vector2(ALCOVE + 0.02, DEEP - 0.01), Vector2(2.26, BEND - 0.006), Vector2(-1.348, 1.348))
	var front := _face(ALCOVE + 0.02, 0, 0, into)
	for i in 3:
		var size := Vector2(0.86, 0.28)
		var x := (i - 1) * 0.89
		_worn.plate(_look.accent if i == 1 else "umber", size, front * ShipKit.at(x, 2.43, 0), 0.016)
		_worn.bolts(front * ShipKit.at(x, 2.43, 0.016), size, 0.04, 0.011)
	_worn.name_plate("CABIN %s" % _look.number, front * ShipKit.at(0, 2.43, 0.016), 0.6, "ink")
	for x: float in [-0.89, 0.89]:
		_worn.plate("soot", Vector2(0.4, 0.09), front * ShipKit.at(x, 2.43, 0.016), 0.004, 0.8)
		for i in 4:
			_worn.block("gun", Vector3(0.36, 0.008, 0.006), front * ShipKit.at(x, 2.4 + i * 0.022, 0.022))
	_lamp("amber", Vector2(ALCOVE + 0.18, ALCOVE + 0.3), Vector2(2.249, 2.262), Vector2(-0.65, 0.65), 0.16)
	_cube("iron", Vector2(ALCOVE + 0.14, ALCOVE + 0.34), Vector2(2.252, 2.262), Vector2(-0.72, -0.655), 0.42, 0.45)
	_cube("iron", Vector2(ALCOVE + 0.14, ALCOVE + 0.34), Vector2(2.252, 2.262), Vector2(0.655, 0.72), 0.42, 0.45)


func _bunk() -> void:
	_cube(_look.accent, Vector2(3.23, 4.08), Vector2(0.0, 0.27), Vector2(-0.99, 0.99))
	_cube("gun", Vector2(3.215, 4.085), Vector2(0.25, 0.29), Vector2(-0.995, 0.995))
	var front := _face(3.23, 0, 0, _way(-1, 0, 0))
	for x: float in [-0.5, 0.5]:
		_worn.plate("umber", Vector2(0.9, 0.19), front * ShipKit.at(x, 0.13, 0), 0.012)
		_worn.block("iron", Vector3(0.26, 0.022, 0.014), front * ShipKit.at(x, 0.16, 0.019), 0.42, 0.45)
		_worn.bolts(front * ShipKit.at(x, 0.13, 0.012), Vector2(0.9, 0.19), 0.035, 0.01)
	var wear := _worn.wear
	_worn.wear = 0.25
	SoftParts.rounded_box(_worn, "cream", Vector3(0.84, 0.14, 1.95), 0.05, Transform3D(Basis.IDENTITY, _at(3.65, 0.355, 0)), 0.9, 0.0, 3, Vector3(0.0, 0.008, 0.0))
	SoftParts.rounded_box(_worn, CLOTH[_look.accent], Vector3(0.855, 0.075, 1.33), 0.035, Transform3D(Basis.IDENTITY, _at(3.648, 0.425, -0.3)), 0.95, 0.0, 3, Vector3(0.004, 0.012, 0.004))
	SoftParts.rounded_box(_worn, "wool", Vector3(0.862, 0.035, 0.17), 0.015, Transform3D(Basis.IDENTITY, _at(3.648, 0.462, 0.31)), 0.95, 0.0, 2)
	SoftParts.rounded_box(_worn, "letters", Vector3(0.62, 0.11, 0.4), 0.05, Transform3D(Basis(Vector3.UP, 0.05 * _s), _at(3.69, 0.44, 0.73)), 0.95, 0.0, 3, Vector3(0.02, 0.022, 0.02))
	_worn.wear = wear
	_worn.tube("iron", 0.012, [_at(3.215, 0.31, -0.95), _at(3.215, 0.47, -0.9), _at(3.215, 0.47, -0.45), _at(3.215, 0.31, -0.4)], Transform3D.IDENTITY, false, 0.42, 0.45, 8)
	# The step up to it.
	_cube("gun", Vector2(2.86, 3.2), Vector2(0.0, 0.075), Vector2(-0.98, 0.98))
	_cube("deck", Vector2(2.89, 3.18), Vector2(0.075, 0.087), Vector2(-0.95, 0.95), 0.5)
	for i in 7:
		_cube("iron", Vector2(2.93, 3.14), Vector2(0.087, 0.092), Vector2(-0.86 + i * 0.27, -0.76 + i * 0.27), 0.42, 0.45)


func _locker() -> void:
	var block: GrayBlock = get_node("Locker")
	var b := (block.position.z - _zc) * _s
	const FRONT := 0.565
	_cube("gun", Vector2(0.0, FRONT), Vector2(0.0, 1.985), Vector2(b - 0.296, b + 0.296))
	for end: float in [-1.0, 1.0]:  # Its sides, in the same paint.
		var side := _face(0.29, 0, b + end * 0.294, _way(0, 0, end))
		for part: Vector2 in [Vector2(0.06, 0.98), Vector2(1.0, 1.95)]:
			_worn.plate(_look.accent, Vector2(0.53, part.y - part.x), side * ShipKit.at(0, (part.x + part.y) / 2.0, 0), 0.008)
			_worn.bolts(side * ShipKit.at(0, (part.x + part.y) / 2.0, 0.008), Vector2(0.53, part.y - part.x), 0.04, 0.009)
	var front := _face(FRONT, 0, b, _way(1, 0, 0))
	for x: float in [-0.14, 0.14]:
		_worn.plate(_look.accent, Vector2(0.262, 1.8), front * ShipKit.at(x, 1.02, 0), 0.02)
		for i in 5:
			_worn.plate("soot", Vector2(0.16, 0.016), front * ShipKit.at(x, 1.76 - i * 0.045, 0.02), 0.003, 0.8)
			_worn.plate("soot", Vector2(0.16, 0.016), front * ShipKit.at(x, 0.44 - i * 0.045, 0.02), 0.003, 0.8)
		_worn.block("iron", Vector3(0.025, 0.15, 0.022), front * ShipKit.at(x * 0.25, 1.05, 0.031), 0.42, 0.45)
		for h: float in [0.35, 1.0, 1.7]:
			_worn.block("iron", Vector3(0.025, 0.09, 0.012), front * ShipKit.at(x * 1.9, h, 0.02), 0.42, 0.45)
	_worn.name_plate("No. %s" % _look.number, front * ShipKit.at(0, 1.4, 0.02), 0.4, "ink")
	_worn.sticker(Vector2(0.16, 0.12), front * ShipKit.at(-0.14, 0.75, 0.022), "paper")
	_worn.sticker(Vector2(0.12, 0.09), front * ShipKit.at(0.15, 0.88, 0.022), "sand")


## A fold-down desk with a nook of shelves over it, at the far end of the gallery wall.
func _desk() -> void:
	_solid("Desk", Vector2(0, 0.43), Vector2(0.42, 1.12), Vector2(-2.16, -0.76))
	SoftParts.rounded_tabletop(_worn, "umber", "iron", Vector3(1.38, 0.045, 0.4), 0.07, Transform3D(Basis(Vector3.UP, PI / 2.0), _at(0.225, 0.775, -1.46)), false)
	for b: float in [-1.98, -0.94]:
		_worn.tube("iron", 0.014, [_at(0.02, 0.45, b), _at(0.36, 0.745, b)], Transform3D.IDENTITY, false, 0.42, 0.45, 8)
		_cube("gun", Vector2(0.01, 0.04), Vector2(0.4, 0.76), Vector2(b - 0.035, b + 0.035))
	# The nook: a deep frame on the wall, with two shelves and a light at its top.
	var face := _face(0.0, 0, -1.46, _way(1, 0, 0))
	_worn.plate("soot", Vector2(1.2, 0.9), face * ShipKit.at(0, 1.73, 0.022), 0.006, 0.8)
	for side: float in [-1.0, 1.0]:
		_worn.block("gun", Vector3(0.06, 0.98, 0.075), face * ShipKit.at(side * 0.63, 1.73, 0.06))
		_worn.block("gun", Vector3(1.2, 0.06, 0.075), face * ShipKit.at(0, 1.73 + side * 0.46, 0.06))
	for h: float in [1.283, 1.72]:
		_worn.block(_look.accent, Vector3(1.19, 0.022, 0.085), face * ShipKit.at(0, h, 0.07))
		_worn.tube("brass", 0.005, [face * Vector3(-0.595, h + 0.07, 0.108), face * Vector3(0.595, h + 0.07, 0.108)], Transform3D.IDENTITY, false, 0.42, 0.45, 6)
	_worn.lamp("amber", Vector3(0.7, 0.012, 0.03), face * ShipKit.at(0, 2.155, 0.06), 0.25)
	const TINTS: Array[String] = ["petrol", "oxide", "sand", "cream", "navy", "olive", "brass"]
	var x := -0.53
	while x < 0.5:  # Books and tins below, a few things above.
		var wide := _random.randf_range(0.035, 0.07)
		var tall := _random.randf_range(0.2, 0.34)
		_worn.block(TINTS[_random.randi() % TINTS.size()], Vector3(wide - 0.008, tall, 0.07), face * ShipKit.at(x + wide / 2.0, 1.301 + tall / 2.0, 0.065))
		x += wide + (0.14 if _random.randf() < 0.12 else 0.0)
	for spot: float in [-0.42, -0.12, 0.33]:
		var high := _random.randf_range(0.1, 0.2)
		var foot := face * ShipKit.at(spot, 1.731, 0.065, Vector3(-PI / 2.0, 0, 0))
		_worn.turned(TINTS[_random.randi() % TINTS.size()], [Vector2(0.038, 0), Vector2(0.042, high), Vector2(0.03, high + 0.012), Vector2(0, high + 0.012)], foot, 0.55, 0.0, 12)
	_worn.sticker(Vector2(0.2, 0.25), face * ShipKit.at(0.1, 1.93, 0.03), "paper")
	_desk_things()


func _desk_things() -> void:
	const TOP_OF := 0.8
	match _look.desk:
		"seeds":
			for i in 3:
				_cube("umber", Vector2(0.1, 0.32), Vector2(TOP_OF, TOP_OF + 0.05), Vector2(-2.05 + i * 0.22, -1.87 + i * 0.22))
				for k in 3:
					_leaf(_at(0.15 + k * 0.06, TOP_OF + 0.08, -1.96 + i * 0.22), 0.03, 0.5)
			_worn.turned("brass", [Vector2(0.09, 0), Vector2(0.095, 0.16), Vector2(0.04, 0.19), Vector2(0, 0.19)], _stand(0.2, TOP_OF, -1.05), 0.4, 0.4, 16)
			_worn.tube("brass", 0.014, [_at(0.2, TOP_OF + 0.05, -1.13), _at(0.2, TOP_OF + 0.2, -1.24)], Transform3D.IDENTITY, false, 0.4, 0.4, 8)
			_worn.tube("brass", 0.008, [_at(0.2, TOP_OF + 0.17, -1.01), _at(0.2, TOP_OF + 0.27, -1.05), _at(0.2, TOP_OF + 0.2, -1.1)], Transform3D.IDENTITY, true, 0.4, 0.4, 8)
		"mugs":
			for spot: Vector2 in [Vector2(0.18, -1.9), Vector2(0.27, -1.68), Vector2(0.15, -1.12)]:
				_cup(spot.x, TOP_OF, spot.y, "sand" if spot.y < -1.5 else "petrol")
			SoftParts.rounded_box(_worn, "letters", Vector3(0.26, 0.06, 0.34), 0.025, Transform3D(Basis(Vector3.UP, 0.2), _at(0.21, TOP_OF + 0.03, -1.4)), 0.95)
		"stones":
			for i in 5:
				_rock(_at(0.18 + 0.08 * (i % 2), TOP_OF + 0.045, -2.0 + i * 0.2), 0.07 + 0.012 * (i % 3), ["oxide", "ash", "sand", "husk", "bone"][i])
			_worn.turned("iron", [Vector2(0.09, 0), Vector2(0.09, 0.012), Vector2(0.015, 0.02), Vector2(0.015, 0.1), Vector2(0.05, 0.11), Vector2(0.05, 0.16), Vector2(0, 0.16)], _stand(0.18, TOP_OF, -0.93), 0.4, 0.4, 14)
		"jar":
			_worn.turned("cream", [Vector2(0.08, 0), Vector2(0.11, 0.08), Vector2(0.1, 0.17), Vector2(0.055, 0.2), Vector2(0.06, 0.23)], _stand(0.2, TOP_OF, -1.8), 0.3, 0.0, 18)
			for i in 6:
				var turn := i * 1.05
				_worn.tube("leaf" if i % 2 else "vinyl", 0.008, [_at(0.2, TOP_OF + 0.18, -1.8), _at(0.2 + cos(turn) * 0.09, TOP_OF + 0.29, -1.8 + sin(turn) * 0.09)], Transform3D.IDENTITY, false, 0.9, 0.0, 6)
			for i in 3:
				_rock(_at(0.2 + 0.05 * i, TOP_OF + 0.025, -1.45 + i * 0.13), 0.05, ["cream", "sand", "vinyl"][i])
			_cup(0.18, TOP_OF, -0.95, "vinyl")
		"sleeves":
			for i in 7:
				_cube(["navy", "cream", "oxide", "petrol", "sand", "ink", "olive"][i], Vector2(0.06, 0.34), Vector2(TOP_OF, TOP_OF + 0.27), Vector2(-2.07 + i * 0.035, -2.045 + i * 0.035), 0.8)
			_worn.turned("ink", [Vector2(0.14, 0), Vector2(0.14, 0.008), Vector2(0, 0.008)], _stand(0.21, TOP_OF, -1.36), 0.35, 0.0, 28)
			_worn.turned("oxide", [Vector2(0.045, 0.008), Vector2(0.045, 0.01), Vector2(0, 0.01)], _stand(0.21, TOP_OF, -1.36), 0.8, 0.0, 16)
			_cup(0.2, TOP_OF, -0.95, "navy")
		"tools":
			for i in 4:
				var b := -2.0 + i * 0.16
				_worn.tube("iron", 0.012, [_at(0.1, TOP_OF + 0.013, b), _at(0.33, TOP_OF + 0.013, b + 0.05)], Transform3D.IDENTITY, false, 0.4, 0.45, 8)
				_worn.tube("oxide" if i % 2 else "olive", 0.022, [_at(0.1, TOP_OF + 0.023, b), _at(0.18, TOP_OF + 0.023, b + 0.017)], Transform3D.IDENTITY, false, 0.6, 0.0, 8)
			for i in 3:
				_worn.turned("brass", [Vector2(0.05, 0), Vector2(0.05, 0.11), Vector2(0.035, 0.125), Vector2(0, 0.125)], _stand(0.16 + 0.1 * (i % 2), TOP_OF, -1.28 + i * 0.17), 0.3, 0.4, 14)


func _cup(a: float, h: float, b: float, tint: String) -> void:
	_worn.turned(tint, [Vector2(0.038, 0), Vector2(0.046, 0.1), Vector2(0.037, 0.1), Vector2(0.033, 0.02), Vector2(0, 0.02)], _stand(a, h, b), 0.35, 0.0, 14)
	_worn.tube(tint, 0.008, [_at(a + 0.04, h + 0.08, b), _at(a + 0.08, h + 0.055, b), _at(a + 0.04, h + 0.025, b)], Transform3D.IDENTITY, true, 0.35, 0.0, 6)


func _leaf(at: Vector3, radius: float, lean := 0.6) -> void:
	var turn := Basis.from_euler(Vector3(-PI / 2.0 + _random.randf_range(-lean, lean), _random.randf_range(-lean, lean), _random.randf() * TAU), EULER_ORDER_XYZ)
	var tint := "leaf" if _random.randf() < 0.65 else "leaf_dark"
	_worn.turned(tint, [Vector2(0.004, -0.004), Vector2(radius, 0.0), Vector2(radius * 0.65, 0.008), Vector2(0, 0.01)], Transform3D(turn, at), 0.75, 0.0, 9)


func _rock(at: Vector3, size: float, tint: String) -> void:
	var turn := Basis.from_euler(Vector3(_random.randf_range(-0.5, 0.5), _random.randf() * TAU, _random.randf_range(-0.5, 0.5)))
	var r := size * 0.62
	var high := size * _random.randf_range(0.75, 1.0)
	var profile := PackedVector2Array([Vector2(0.002, -high * 0.5), Vector2(r * _random.randf_range(0.7, 0.95), -high * 0.34),
		Vector2(r * _random.randf_range(0.9, 1.15), high * 0.02), Vector2(r * _random.randf_range(0.45, 0.8), high * 0.4), Vector2(0.002, high * 0.52)])
	var upright := Basis(Vector3.RIGHT, -PI / 2.0)
	_worn.turned(tint, profile, Transform3D(turn * upright, at), 0.92, 0.0, 5 + _random.randi() % 3)


func _rug() -> void:
	var at := _at(2.15, 0.0, 0.0)
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), at)
	var size := Vector2(1.7, 3.1)
	var outer := WornKit.octagon(size, 0.2)
	var inner_of := WornKit.octagon(size - Vector2.ONE * 0.16, 0.16)
	_worn.prism("rug_dark", outer, 0.016, flat * ShipKit.at(0, 0, 0.012), inner_of, 0.95)
	_worn.prism(CLOTH[_look.accent], inner_of, 0.012, flat * ShipKit.at(0, 0, 0.01), PackedVector2Array(), 0.95)
	_worn.prism("wool", WornKit.octagon(size - Vector2.ONE * 0.42, 0.11), 0.004, flat * ShipKit.at(0, 0, 0.018), WornKit.octagon(size - Vector2.ONE * 0.52, 0.08), 0.95)
	for end: float in [-1.0, 1.0]:
		for i in 22:
			var x := -0.6 + i * 0.056
			_worn.tube("wool", 0.005, [at + Vector3(x, 0.012, end * 1.548), at + Vector3(x + 0.008, 0.01, end * 1.63)], Transform3D.IDENTITY, false, 0.95, 0.0, 4)


## The empty wall: a calm frame with hooks, for what players will buy.
func _decor_wall() -> void:
	var on := _face(2.25, 0, _half, _way(0, 0, -1))
	_worn.plate("pad", Vector2(1.43, 1.265), on * ShipKit.at(0, 1.65, 0.05), 0.012, 0.95)
	for side: float in [-1.0, 1.0]:
		_worn.block("brass", Vector3(1.53, 0.065, 0.035), on * ShipKit.at(0, 1.65 + side * 0.65, 0.065), 0.42, 0.45)
		_worn.block("brass", Vector3(0.065, 1.235, 0.035), on * ShipKit.at(side * 0.7325, 1.65, 0.065), 0.42, 0.45)
	for x: float in [-0.5, -0.17, 0.17, 0.5]:
		for h: float in [1.3, 2.05]:
			_worn.turned("gun", [Vector2(0.03, 0), Vector2(0.03, 0.008), Vector2(0, 0.008)], on * ShipKit.at(x, h, 0.06), 0.5, 0.2, 10)
			_worn.tube("brass", 0.008, [on * Vector3(x, h, 0.06), on * Vector3(x, h - 0.02, 0.095), on * Vector3(x, h + 0.015, 0.11)], Transform3D.IDENTITY, true, 0.4, 0.4, 6)


## A coat on a row of hooks, on the gallery wall between the locker and the desk.
func _coat() -> void:
	var on := _face(0.0, 0, -2.0, _way(1, 0, 0))
	_worn.block("gun", Vector3(0.6, 0.09, 0.022), on * ShipKit.at(0, 1.82, 0.03))
	for x: float in [-0.22, 0.0, 0.22]:
		_worn.tube("brass", 0.009, [on * Vector3(x, 1.81, 0.04), on * Vector3(x, 1.79, 0.09), on * Vector3(x, 1.83, 0.1)], Transform3D.IDENTITY, true, 0.4, 0.4, 6)
	var tint: String = CLOTH[_look.accent]
	SoftParts.rounded_box(_worn, tint, Vector3(0.44, 0.66, 0.07), 0.034, on * ShipKit.at(0.11, 1.43, 0.066), 0.95, 0.0, 3, Vector3(0.012, 0.01, 0.01))
	for x: float in [-0.14, 0.36]:
		SoftParts.rounded_box(_worn, tint, Vector3(0.11, 0.56, 0.06), 0.028, on * ShipKit.at(x, 1.42, 0.056, Vector3(0, 0, 0.09 * signf(x - 0.11))), 0.95, 0.0, 2)
	_worn.tube(tint, 0.028, [on * Vector3(0.0, 1.73, 0.08), on * Vector3(0.11, 1.81, 0.08), on * Vector3(0.22, 1.73, 0.08)], Transform3D.IDENTITY, true, 0.95, 0.0, 8)


## The corner to sit in, by the outer wall at the door end: a padded chair, a small round table
## and a lamp on the wall.
func _sitting() -> void:
	var tint: String = CLOTH[_look.accent]
	var toward := _way(-1.0, 0, -0.45)
	var seat := Transform3D(Basis.looking_at(toward), _at(3.92, 0.0, 2.3))
	_solid_box("Chair", Vector3(0.66, 1.02, 0.66), seat * ShipKit.at(0, 0.51, 0))
	_worn.turned("gun", [Vector2(0.24, 0), Vector2(0.24, 0.03), Vector2(0.06, 0.07), Vector2(0.05, 0.24), Vector2(0.14, 0.28)], _stand(3.92, 0.0, 2.3), 0.5, 0.2, 16)
	var wear := _worn.wear
	_worn.wear = 0.3
	SoftParts.rounded_box(_worn, "umber", Vector3(0.6, 0.08, 0.6), 0.035, seat * ShipKit.at(0, 0.31, 0), 0.6)
	SoftParts.rounded_box(_worn, tint, Vector3(0.48, 0.13, 0.52), 0.06, seat * ShipKit.at(0, 0.41, -0.02), 0.95, 0.0, 3, Vector3(0.0, 0.015, 0.0))
	SoftParts.rounded_box(_worn, tint, Vector3(0.54, 0.6, 0.14), 0.065, seat * ShipKit.at(0, 0.7, 0.22, Vector3(0.14, 0, 0)), 0.95, 0.0, 3, Vector3(0.0, 0.0, 0.016))
	for side: float in [-1.0, 1.0]:
		SoftParts.rounded_box(_worn, tint, Vector3(0.12, 0.1, 0.5), 0.048, seat * ShipKit.at(side * 0.26, 0.57, 0.0), 0.95, 0.0, 3)
		SoftParts.rounded_box(_worn, "umber", Vector3(0.05, 0.24, 0.36), 0.022, seat * ShipKit.at(side * 0.27, 0.41, 0.03), 0.6)
	SoftParts.rounded_box(_worn, "letters", Vector3(0.3, 0.24, 0.09), 0.043, seat * ShipKit.at(0.04, 0.6, 0.11, Vector3(0.22, 0, 0.12)), 0.95, 0.0, 3, Vector3(0.0, 0.0, 0.02))
	_worn.wear = wear
	# The table.
	var at := _stand(3.62, 0.0, 1.66)
	_solid("Table", Vector2(3.37, 3.87), Vector2(0, 0.72), Vector2(1.41, 1.91))
	_worn.turned("gun", [Vector2(0.18, 0), Vector2(0.17, 0.025), Vector2(0.04, 0.06), Vector2(0.035, 0.54), Vector2(0.09, 0.56)], at, 0.5, 0.2, 18)
	_worn.turned("umber", [Vector2(0.09, 0.555), Vector2(0.235, 0.562), Vector2(0.25, 0.576), Vector2(0.246, 0.596), Vector2(0.23, 0.6), Vector2(0, 0.6)], at, 0.4, 0.0, 28)
	_worn.turned("brass", [Vector2(0.248, 0.566), Vector2(0.256, 0.573), Vector2(0.256, 0.588), Vector2(0.249, 0.594)], at, 0.4, 0.4, 28)
	_cup(3.55, 0.6, 1.62, "sand" if _look.accent != "sand" else "petrol")
	# The lamp over the chair.
	_worn.bulkhead_lamp(_face(DEEP - 0.055, 1.82, 2.2, _way(-1, 0, 0)), "amber", true, 0.06)
	_solid("Sconce", Vector2(DEEP - 0.2, DEEP), Vector2(1.7, 1.94), Vector2(2.08, 2.32))


## What stands along the far wall, laid out for WAS and drawn GROW times as big.
func _belongings() -> void:
	var room_kit := _worn
	_worn = WornKit.new(room.hash() % 1000 + 1)
	_worn.handles = false
	_worn.wear = 0.75
	# Laid out in a room of the old length, whose far wall is this room's.
	_shift = Vector2(0.0, WAS - _half)
	_growing = true
	call("_props_%s" % _look.number)
	_growing = false
	_shift = Vector2.ZERO
	var mesh := _worn.build("Belongings")
	mesh.transform = _grown()
	add_child(mesh)
	_worn = room_kit


## From where the belongings are laid out to where they're drawn: bigger, about the floor at the
## far wall.
func _grown() -> Transform3D:
	var from := Vector3(_m * (INNER + WAS_A), FLOOR, _zc - _s * _half)
	var to := Vector3(_m * (INNER + NOW_A), FLOOR, _zc - _s * _half)
	return Transform3D(Basis.from_scale(Vector3.ONE * GROW), to - from * GROW)


# --- Who lives where -------------------------------------------------------------------------

## A shelf unit on the far wall: two posts and boards at `levels`, `out` off the wall.
func _shelves(a: Vector2, levels: Array[float], out: float, tint: String) -> void:
	var b := -WAS + 0.07
	for x: float in [a.x + 0.03, a.y - 0.03]:
		_cube("gun", Vector2(x - 0.03, x + 0.03), Vector2(0.0, levels[-1] + 0.1), Vector2(b, b + 0.06))
	for h in levels:
		_cube(tint, Vector2(a.x, a.y), Vector2(h - 0.03, h), Vector2(b + 0.062, -WAS + out))
		_cube("iron", Vector2(a.x, a.y), Vector2(h - 0.045, h - 0.031), Vector2(-WAS + out - 0.02, -WAS + out + 0.004), 0.42, 0.45)
		for x: float in [a.x + 0.03, a.y - 0.03]:
			_worn.tube("iron", 0.012, [_at(x, h - 0.2, b + 0.06), _at(x, h - 0.04, -WAS + out - 0.05)], Transform3D.IDENTITY, false, 0.42, 0.45, 6)


func _pot(a: float, h: float, b: float, size: float, tint: String, stems := 5, reach := 1.0) -> void:
	_worn.turned(tint, [Vector2(size * 0.7, 0), Vector2(size, size * 1.5), Vector2(size * 1.12, size * 1.52), Vector2(size * 1.12, size * 1.75), Vector2(size * 0.9, size * 1.75), Vector2(size * 0.9, size * 1.6)], _stand(a, h, b), 0.6, 0.0, 16)
	_worn.turned("grime", [Vector2(size * 0.91, size * 1.55), Vector2(0, size * 1.66)], _stand(a, h, b), 0.95, 0.0, 14)
	var from := _at(a, h + size * 1.55, b)
	for i in stems:
		var turn := i * TAU / stems + _random.randf()
		var tall := size * _random.randf_range(1.6, 3.2) * reach
		var tip := from + Vector3(cos(turn) * size * 1.1, tall, sin(turn) * size * 1.1)
		_worn.tube("leaf_dark", size * 0.08, [from, from.lerp(tip, 0.5) + Vector3.UP * tall * 0.12, tip], Transform3D.IDENTITY, true, 0.8, 0.0, 6)
		_leaf(tip, size * 0.75, 0.55)
		_leaf(from.lerp(tip, 0.62) + Vector3(0, tall * 0.1, 0), size * 0.5, 0.8)


## Moss: plants, and lamps to grow them.
func _props_1() -> void:
	_solid("Plants", Vector2(1.5, 3.55), Vector2(0, 2.45), Vector2(-WAS, -2.27))
	var levels: Array[float] = [0.5, 1.22, 1.92]
	_shelves(Vector2(1.52, 3.53), levels, 0.44, "umber")
	for h: float in [1.22, 1.92]:
		_lamp("working", Vector2(1.65, 3.4), Vector2(h - 0.062, h - 0.046), Vector2(-2.55, -2.5), 0.18)
		_cube("gun", Vector2(1.62, 3.43), Vector2(h - 0.046, h - 0.03), Vector2(-2.57, -2.48))
	var pots: Array[String] = ["oxide", "sand", "husk", "petrol", "vinyl"]
	for row in 3:
		for i in 4 if row != 1 else 3:
			var a := 1.8 + i * (0.48 if row != 1 else 0.68) + _random.randf_range(-0.04, 0.04)
			_pot(a, levels[row], -2.45, _random.randf_range(0.065, 0.085), pots[(i + row * 2) % 5], 5, 0.85 if row < 2 else 0.6)
	for i in 3:  # Trailing over the edge of the top shelf.
		var a := 1.9 + i * 0.62
		var trail: Array[Vector3] = [_at(a, 2.0, -2.42), _at(a + 0.04, 1.95, -2.3), _at(a + 0.08, 1.62 - i * 0.07, -2.295)]
		_worn.tube("leaf_dark", 0.008, PackedVector3Array(trail), Transform3D.IDENTITY, true, 0.8, 0.0, 6)
		for k in 5:
			_leaf(trail[1].lerp(trail[2], k / 4.0), 0.035, 0.4)
	_solid("BigPlant", Vector2(3.36, 4.02), Vector2(0, 1.35), Vector2(-2.25, -1.38))
	_pot(3.72, 0.0, -1.8, 0.2, "oxide", 8, 0.95)


func _more_1() -> void:
	# A pot hanging over the sitting corner, and a seedling on the table.
	for x: float in [-0.09, 0.09]:
		_worn.tube("iron", 0.005, [_at(3.3 + x, 2.55, 2.45), _at(3.3, HIGH - 0.01, 2.45)], Transform3D.IDENTITY, false, 0.4, 0.45, 5)
	_pot(3.3, 2.4, 2.45, 0.1, "sand", 7, 0.7)
	_solid("Hanging", Vector2(3.13, 3.5), Vector2(2.04, 2.85), Vector2(2.23, 2.67))
	_solid("TablePot", Vector2(3.62, 3.86), Vector2(0.7, 0.92), Vector2(1.6, 1.84))
	for i in 4:
		var from := _at(3.3, 2.52, 2.45) + Vector3(cos(i * 1.7), 0, sin(i * 1.7)) * 0.11
		var down := from + Vector3(0, -0.3 - 0.07 * (i % 3), 0)
		_worn.tube("leaf_dark", 0.006, [from, down], Transform3D.IDENTITY, false, 0.8, 0.0, 5)
		for k in 4:
			_leaf(from.lerp(down, 0.3 + k * 0.23), 0.032, 0.5)
	_pot(3.74, 0.6, 1.72, 0.05, "oxide", 5, 0.8)


## Burp: a bath big enough to live in, towels and a stool.
func _props_2() -> void:
	_solid("Tub", Vector2(1.55, 3.6), Vector2(0, 0.72), Vector2(-WAS, -1.65))
	var mid := _at(2.575, 0.0, -2.175)
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), mid)
	var outer := _oval(Vector2(1.98, 1.02))
	var lip := _oval(Vector2(1.78, 0.82))
	_worn.prism("gun", _oval(Vector2(1.84, 0.9)), 0.08, flat * ShipKit.at(0, 0, 0.05), PackedVector2Array(), 0.6)
	_worn.prism("shell", _oval(Vector2(1.92, 0.96)), 0.52, flat * ShipKit.at(0, 0, 0.35), lip, 0.35)
	_worn.prism("cream", outer, 0.07, flat * ShipKit.at(0, 0, 0.64), _oval(Vector2(1.764, 0.806)), 0.25)
	_worn.prism("petrol", _oval(Vector2(1.77, 0.81)), 0.012, flat * ShipKit.at(0, 0, 0.53), PackedVector2Array(), 0.08)
	for h: float in [0.17, 0.46]:
		var band := PackedVector3Array()
		for point in _oval(Vector2(1.93, 0.97)):
			band.append(flat * Vector3(point.x, point.y, h))
		band.append(band[0])
		_worn.tube("brass", 0.016, band, Transform3D.IDENTITY, false, 0.4, 0.4, 6)
	for i in 9:  # Bubbles and a lily of soap.
		_worn.turned("letters", [Vector2(0.001, 0.5), Vector2(_random.randf_range(0.02, 0.05), 0.54), Vector2(0, 0.555)],
			flat * ShipKit.at(_random.randf_range(-0.55, 0.55), _random.randf_range(-0.22, 0.22), 0), 0.2, 0.0, 9)
	SoftParts.rounded_box(_worn, "vinyl", Vector3(0.14, 0.05, 0.09), 0.022, flat * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.55, 0.1, 0.56)), 0.4)
	_worn.tube("brass", 0.03, [_at(2.0, 0.64, -2.64), _at(2.0, 1.12, -2.64), _at(2.0, 1.2, -2.5), _at(2.0, 1.06, -2.38)], Transform3D.IDENTITY, true, 0.35, 0.45, 10)
	for a: float in [1.85, 2.15]:
		_worn.tube("brass", 0.025, [_at(a, 0.82, -WAS + 0.012), _at(a, 0.82, -2.66)], Transform3D.IDENTITY, false, 0.4, 0.4, 10)
		_worn.turned("oxide" if a < 2.0 else "petrol", [Vector2(0.012, 0), Vector2(0.05, 0.02), Vector2(0.045, 0.035), Vector2(0, 0.04)], _face(a, 0.82, -2.64, _way(0, 0, 1)), 0.4, 0.3, 8)
	# Towels on a rail on the wall.
	_solid("Towels", Vector2(1.58, 3.12), Vector2(1.22, 1.9), Vector2(-WAS, -2.63))
	_worn.tube("brass", 0.018, [_at(1.6, 1.85, -2.665), _at(3.1, 1.85, -2.665)], Transform3D.IDENTITY, false, 0.35, 0.45, 8)
	for a: float in [1.63, 3.07]:
		_worn.tube("brass", 0.014, [_at(a, 1.85, -WAS + 0.04), _at(a, 1.85, -2.665)], Transform3D.IDENTITY, false, 0.4, 0.4, 8)
	var towels: Array[String] = ["wool_blue", "rug", "wool"]
	for i in 3:
		var a := 1.92 + i * 0.44
		SoftParts.rounded_box(_worn, towels[i], Vector3(0.33, 0.6 - i * 0.05, 0.035), 0.016, Transform3D(Basis.IDENTITY, _at(a, 1.56 + i * 0.025, -2.657)), 0.95, 0.0, 2)
		for k in 2:
			_cube("letters", Vector2(a - 0.165, a + 0.165), Vector2(1.37 + i * 0.05 + k * 0.05, 1.39 + i * 0.05 + k * 0.05), Vector2(-2.641, -2.6345), 0.9)
	_solid("Tap", Vector2(1.78, 2.22), Vector2(0.72, 1.25), Vector2(-WAS, -2.33))
	_solid("Stool", Vector2(3.5, 4.0), Vector2(0, 0.66), Vector2(-1.75, -1.4))
	_stool(3.75, -1.575)
	_cup(3.75, 0.47, -1.575, "sand")


func _more_2() -> void:
	SoftParts.rounded_box(_worn, "wool_blue", Vector3(0.16, 0.05, 0.24), 0.022, Transform3D(Basis(Vector3.UP, 0.3), _at(3.68, 0.626, 1.74)), 0.95)


func _oval(size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 24:
		var turn := i * TAU / 24.0
		var c := cos(turn)
		var s := sin(turn)
		out.append(Vector2(signf(c) * pow(absf(c), 0.7) * size.x, signf(s) * pow(absf(s), 0.85) * size.y) / 2.0)
	return out


func _stool(a: float, b: float) -> void:
	_worn.turned("gun", [Vector2(0.17, 0), Vector2(0.17, 0.025), Vector2(0.04, 0.05), Vector2(0.04, 0.38), Vector2(0.1, 0.4)], _stand(a, 0.0, b), 0.5, 0.2, 14)
	_worn.turned(_look.accent, [Vector2(0.15, 0.4), Vector2(0.17, 0.42), Vector2(0.15, 0.465), Vector2(0, 0.47)], _stand(a, 0.0, b), 0.6, 0.0, 16, true)


## Dot: rocks from everywhere, a punching bag and a dumbbell.
func _props_3() -> void:
	_solid("Rocks", Vector2(1.5, 3.5), Vector2(0, 2.45), Vector2(-WAS, -2.28))
	var levels: Array[float] = [0.35, 0.95, 1.55, 2.12]
	_shelves(Vector2(1.52, 3.48), levels, 0.43, "umber")
	var tints: Array[String] = ["oxide", "ash", "sand", "husk", "bone", "petrol", "pad_dark"]
	for row in 4:
		var a := 1.72
		while a < 3.3:
			var size := _random.randf_range(0.17, 0.26) * (1.0 - row * 0.08)
			_rock(_at(a + size * 0.6, levels[row] + size * 0.42, -2.48), size, tints[_random.randi() % tints.size()])
			a += size * 1.5 + 0.07


func _more_3() -> void:
	# The bag, on its chain.
	_solid("Bag", Vector2(3.51, 3.93), Vector2(0.68, 2.05), Vector2(-2.01, -1.59))
	_solid("BagChain", Vector2(3.67, 3.77), Vector2(2.05, HANG), Vector2(-1.85, -1.75))
	_worn.turned("vinyl", [Vector2(0.001, 0.7), Vector2(0.13, 0.71), Vector2(0.19, 0.78), Vector2(0.2, 1.1), Vector2(0.2, 1.55), Vector2(0.185, 1.84), Vector2(0.11, 1.92), Vector2(0.001, 1.93)], _stand(3.72, 0.0, -1.8), 0.55, 0.0, 24, true)
	for h: float in [0.84, 1.76]:
		_worn.turned("gun", [Vector2(0.19, h), Vector2(0.208, h), Vector2(0.208, h + 0.035), Vector2(0.19, h + 0.035)], _stand(3.72, 0.0, -1.8), 0.5, 0.2, 24)
	for x: float in [-0.12, 0.12]:
		_worn.tube("iron", 0.008, [_at(3.72 + x, 1.86, -1.8), _at(3.72, 2.1, -1.8)], Transform3D.IDENTITY, false, 0.4, 0.45, 6)
	for i in 14:
		var h := 2.1 + i * 0.079
		var across := Vector3.RIGHT if i % 2 else Vector3.BACK
		var at := _at(3.72, h, -1.8)
		_worn.tube("iron", 0.007, [at + Vector3.UP * 0.05, at + across * 0.022 + Vector3.UP * 0.025, at + across * 0.022 - Vector3.UP * 0.025,
			at - Vector3.UP * 0.05, at - across * 0.022 - Vector3.UP * 0.025, at - across * 0.022 + Vector3.UP * 0.025, at + Vector3.UP * 0.05], Transform3D.IDENTITY, false, 0.4, 0.45, 5)
	_worn.turned("gun", [Vector2(0.09, 0), Vector2(0.09, 0.02), Vector2(0.03, 0.05)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), _at(3.72, HANG, -1.8)), 0.5, 0.2, 14)
	_solid("ChainMount", Vector2(3.6, 3.84), Vector2(HANG - 0.08, HANG + 0.1), Vector2(-1.92, -1.68))
	# The dumbbell, under it.
	_solid("Dumbbell", Vector2(3.47, 3.97), Vector2(0, 0.34), Vector2(-2.18, -1.42))
	_worn.tube("iron", 0.028, [_at(3.72, 0.16, -2.13), _at(3.72, 0.16, -1.47)], Transform3D.IDENTITY, false, 0.4, 0.45, 10)
	for b: float in [-2.08, -1.51]:
		_worn.turned("gun", [Vector2(0.13, -0.06), Vector2(0.16, -0.035), Vector2(0.16, 0.035), Vector2(0.13, 0.06), Vector2(0, 0.065)], _face(3.72, 0.16, b, _way(0, 0, 1)), 0.55, 0.2, 8)
		_worn.turned("gun", [Vector2(0.13, -0.06), Vector2(0, -0.065)], _face(3.72, 0.16, b, _way(0, 0, 1)), 0.55, 0.2, 8)
	_rock(_at(3.73, 0.66, 1.73), 0.11, "bone")


## Fern: an aquarium as long as the wall, and what keeps it alive.
func _props_4() -> void:
	_solid("Tank", Vector2(1.5, 3.45), Vector2(0, 2.2), Vector2(-WAS, -2.2))
	_cube("gun", Vector2(1.52, 3.43), Vector2(0.0, 0.74), Vector2(-2.68, -2.22))
	var front := _face(2.475, 0, -2.22, _way(0, 0, 1))
	for x: float in [-0.47, 0.47]:
		_worn.plate("vinyl", Vector2(0.9, 0.6), front * ShipKit.at(x, 0.37, 0), 0.012)
		_worn.bolts(front * ShipKit.at(x, 0.37, 0.012), Vector2(0.9, 0.6), 0.05, 0.012)
		_worn.block("iron", Vector3(0.022, 0.16, 0.012), front * ShipKit.at(x * 0.1, 0.45, 0.018), 0.42, 0.45)
	# The water glows from the back, and the frame stands round it.
	_cube("petrol", Vector2(1.58, 3.37), Vector2(0.84, 1.86), Vector2(-2.68, -2.665), 0.1)
	_lamp("cool", Vector2(1.66, 3.3), Vector2(1.815, 1.838), Vector2(-2.55, -2.4), 0.3)
	for i in 5:  # Light falling through.
		_lamp("cool", Vector2(1.8 + i * 0.32, 1.83 + i * 0.32), Vector2(1.15 + 0.1 * (i % 2), 1.81), Vector2(-2.664, -2.66), 0.04)
	_cube("umber", Vector2(1.52, 3.43), Vector2(0.74, 0.86), Vector2(-2.7, -2.215))
	_cube("umber", Vector2(1.52, 3.43), Vector2(1.84, 2.0), Vector2(-2.7, -2.215))
	for x: float in [1.52, 3.35]:
		_cube("umber", Vector2(x, x + 0.08), Vector2(0.86, 1.84), Vector2(-2.7, -2.215))
	for h: float in [0.8, 1.92]:
		for i in 9:
			_worn.bolt(_face(1.65 + i * 0.205, h, -2.215, _way(0, 0, 1)), 0.013, 0.008)
	for i in 14:  # Gravel.
		_rock(_at(1.66 + i * 0.125, 0.875, -2.45 + 0.05 * (i % 3 - 1)), 0.09, ["sand", "husk", "ash", "bone"][i % 4])
	for i in 13:
		var a := 1.7 + i * 0.125 + _random.randf_range(-0.04, 0.04)
		var tall := _random.randf_range(0.28, 0.82)
		var b := _random.randf_range(-2.56, -2.34)
		var tint: String = ["leaf", "vinyl", "sand", "leaf_dark", "oxide"][i % 5]
		_worn.tube(tint, _random.randf_range(0.012, 0.022), [_at(a, 0.88, b), _at(a + _random.randf_range(-0.07, 0.07), 0.88 + tall * 0.55, b), _at(a + _random.randf_range(-0.09, 0.09), 0.88 + tall, b)], Transform3D.IDENTITY, true, 0.7, 0.0, 6)
	for i in 3:  # Fish.
		var at := _at(1.95 + i * 0.55, 1.35 + 0.18 * (i % 2), -2.4)
		var way := _way(1 if i != 1 else -1, 0, 0)
		var body := Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), at)
		var tint: String = ["sand", "vinyl", "brass"][i]
		_worn.turned(tint, [Vector2(0.002, -0.08), Vector2(0.035, -0.035), Vector2(0.045, 0.02), Vector2(0.025, 0.065), Vector2(0.001, 0.08)], body, 0.3, 0.2, 10, true)
		_worn.tube(tint, 0.008, [body * Vector3(0, 0.045, -0.12), body * Vector3(0, 0, -0.07), body * Vector3(0, -0.045, -0.12)], Transform3D.IDENTITY, false, 0.4, 0.2, 5)
	for i in 16:
		_lamp("letters", Vector2(2.9, 2.912), Vector2(0.95 + i * 0.053, 0.962 + i * 0.053), Vector2(-2.3 - 0.01 * (i % 3), -2.288 - 0.01 * (i % 3)), 0.12)
	# The filter in the nook, with its hoses to the tank.
	_solid("Filter", Vector2(3.45, 3.95), Vector2(0, 1.35), Vector2(-2.45, -1.95))
	_worn.turned("vinyl", [Vector2(0.2, 0.06), Vector2(0.2, 0.95), Vector2(0.14, 1.04), Vector2(0.06, 1.06), Vector2(0, 1.06)], _stand(3.7, 0.0, -2.2), 0.35, 0.2, 20)
	_worn.turned("gun", [Vector2(0.22, 0), Vector2(0.22, 0.07), Vector2(0.2, 0.08)], _stand(3.7, 0.0, -2.2), 0.5, 0.2, 20)
	for h: float in [0.3, 0.72]:
		_worn.turned("brass", [Vector2(0.2, h), Vector2(0.215, h), Vector2(0.215, h + 0.035), Vector2(0.2, h + 0.035)], _stand(3.7, 0.0, -2.2), 0.4, 0.4, 20)
	_worn.dial(0.07, _face(3.495, 0.55, -2.2, _way(-1, 0, 0)), 0.4)
	_worn.tube("rubber", 0.028, [_at(3.68, 1.05, -2.2), _at(3.62, 1.28, -2.3), _at(3.42, 1.15, -2.45)], Transform3D.IDENTITY, true, 0.6, 0.0, 10)
	_worn.tube("rubber", 0.028, [_at(3.55, 0.2, -2.3), _at(3.48, 0.45, -2.42), _at(3.41, 0.55, -2.45)], Transform3D.IDENTITY, true, 0.6, 0.0, 10)
	# Food on top.
	for i in 4:
		var high := 0.09 + 0.02 * (i % 2)
		_worn.turned(["sand", "vinyl", "husk", "petrol"][i], [Vector2(0.05, 0), Vector2(0.05, high), Vector2(0.03, high + 0.015), Vector2(0, high + 0.015)], _stand(1.7 + i * 0.16, 2.0, -2.42), 0.5, 0.0, 12)


func _more_4() -> void:
	_rock(_at(3.73, 0.64, 1.73), 0.09, "vinyl")
	_rock(_at(3.66, 0.625, 1.8), 0.055, "cream")


## Ink: a record player with a big horn, records, and curtains round the bunk.
func _props_5() -> void:
	_solid("Player", Vector2(1.55, 3.0), Vector2(0, 0.95), Vector2(-WAS, -2.12))
	_solid("Horn", Vector2(2.0, 3.1), Vector2(0.95, 2.05), Vector2(-WAS, -2.0))
	SoftParts.rounded_box(_worn, "umber", Vector3(1.38, 0.72, 0.52), 0.05, Transform3D(Basis.IDENTITY, _at(2.27, 0.46, -2.415)), 0.4)
	for a: float in [1.72, 2.82]:
		_worn.turned("gun", [Vector2(0.045, 0), Vector2(0.03, 0.11)], _stand(a, 0.0, -2.42), 0.5, 0.2, 10)
	var front := _face(2.27, 0, -2.155, _way(0, 0, 1))
	for x: float in [-0.34, 0.34]:
		_worn.plate("soot", Vector2(0.56, 0.44), front * ShipKit.at(x, 0.45, 0), 0.008, 0.9)
		for i in 9:
			_worn.block("brass", Vector3(0.016, 0.4, 0.008), front * ShipKit.at(x - 0.24 + i * 0.06, 0.45, 0.012), 0.4, 0.4)
	_cube("gun", Vector2(1.66, 2.46), Vector2(0.82, 0.86), Vector2(-2.62, -2.2), 0.4)
	_worn.turned("ink", [Vector2(0.19, 0), Vector2(0.19, 0.012), Vector2(0, 0.012)], _stand(1.98, 0.86, -2.41), 0.3, 0.0, 32)
	for r: float in [0.09, 0.125, 0.16]:
		_worn.turned("gun", [Vector2(r, 0.012), Vector2(r + 0.006, 0.0128), Vector2(r + 0.012, 0.012)], _stand(1.98, 0.86, -2.41), 0.4, 0.2, 32)
	_worn.turned("oxide", [Vector2(0.06, 0.012), Vector2(0.06, 0.015), Vector2(0.006, 0.016), Vector2(0.006, 0.035), Vector2(0, 0.035)], _stand(1.98, 0.86, -2.41), 0.7, 0.0, 16)
	_worn.tube("bare", 0.009, [_at(2.3, 0.86, -2.58), _at(2.3, 0.93, -2.58), _at(2.1, 0.9, -2.44)], Transform3D.IDENTITY, false, 0.35, 0.45, 8)
	# The horn: up out of the case, round and wide open toward the room.
	_worn.tube("brass", 0.035, [_at(2.62, 0.86, -2.55), _at(2.62, 1.18, -2.56), _at(2.56, 1.36, -2.5)], Transform3D.IDENTITY, true, 0.3, 0.45, 12)
	var mouth := _face(2.56, 1.36, -2.5, _way(-0.35, 0.45, 0.45), _way(0, 0.7, -0.7))
	_worn.turned("brass", [Vector2(0.036, -0.02), Vector2(0.06, 0.12), Vector2(0.11, 0.22), Vector2(0.21, 0.3), Vector2(0.33, 0.35), Vector2(0.3, 0.335), Vector2(0.19, 0.28), Vector2(0.09, 0.2), Vector2(0.03, 0.04), Vector2(0, 0.04)], mouth, 0.3, 0.45, 26)
	# Records on a shelf over it, and round things on the wall.
	_solid("RecordShelf", Vector2(1.55, 3.05), Vector2(2.07, 2.42), Vector2(-WAS, -2.635))
	_cube("gun", Vector2(1.55, 3.05), Vector2(2.07, 2.1), Vector2(-2.69, -2.64))
	var x := 1.6
	var tints: Array[String] = ["navy", "cream", "oxide", "petrol", "sand", "ink", "olive", "vinyl"]
	while x < 2.95:
		var wide := _random.randf_range(0.016, 0.035)
		_cube(tints[_random.randi() % tints.size()], Vector2(x, x + wide - 0.003), Vector2(2.101, 2.41), Vector2(-2.69, -2.642), 0.8)
		x += wide + (0.09 if _random.randf() < 0.06 else 0.0)
	for spot: Vector3 in [Vector3(1.62, 1.55, 0.19), Vector3(3.2, 2.4, 0.14), Vector3(3.14, 1.45, 0.17)]:
		var on := _face(spot.x, spot.y, -WAS + 0.055, _way(0, 0, 1))
		_worn.turned("gun", [Vector2(spot.z, 0), Vector2(spot.z, 0.03), Vector2(spot.z * 0.8, 0.045), Vector2(spot.z * 0.74, 0.03), Vector2(0, 0.03)], on, 0.45, 0.25, 24)
		for r: float in [0.55, 0.35]:
			_worn.turned("brass", [Vector2(spot.z * r, 0.03), Vector2(spot.z * r + 0.012, 0.038), Vector2(spot.z * r + 0.022, 0.03)], on, 0.35, 0.4, 24)
		_worn.turned("soot", [Vector2(spot.z * 0.2, 0.031), Vector2(0, 0.045)], on, 0.9, 0.0, 16)
	_solid("Records", Vector2(3.45, 3.95), Vector2(0, 0.6), Vector2(-2.35, -1.75))
	_cube("umber", Vector2(3.47, 3.93), Vector2(0.0, 0.05), Vector2(-2.33, -1.77))
	for side: Array in [[Vector2(3.47, 3.93), Vector2(-2.33, -2.3)], [Vector2(3.47, 3.93), Vector2(-1.8, -1.77)], [Vector2(3.47, 3.5), Vector2(-2.3, -1.8)], [Vector2(3.9, 3.93), Vector2(-2.3, -1.8)]]:
		_cube("sand", side[0], Vector2(0.05, 0.32), side[1])
	var b := -2.27
	while b < -1.85:
		_cube(tints[_random.randi() % tints.size()], Vector2(3.53, 3.87), Vector2(0.05, _random.randf_range(0.4, 0.5)), Vector2(b, b + 0.022), 0.8)
		b += 0.042


func _more_5() -> void:
	# Curtains tied back beside the window.
	for end: float in [-1.0, 1.0]:
		for i in 6:
			var at := end * (0.97 - i * 0.018)
			_worn.tube("pad_dark" if i % 2 else "navy", 0.028, [_at(DEEP - 0.07, 2.18, at), _at(DEEP - 0.075 - 0.012 * (i % 2), 1.45, at), _at(DEEP - 0.07, 1.1, end * (0.96 - i * 0.012)), _at(DEEP - 0.075, 0.55, end * (0.97 - i * 0.018))], Transform3D.IDENTITY, true, 0.95, 0.0, 8)
		_cube("brass", Vector2(DEEP - 0.115, DEEP - 0.03), Vector2(1.08, 1.12), Vector2(minf(end * 0.865, end * 0.995), maxf(end * 0.865, end * 0.995)), 0.4, 0.4)
	_worn.tube("brass", 0.012, [_at(DEEP - 0.07, 2.19, -1.0), _at(DEEP - 0.07, 2.19, 1.0)], Transform3D.IDENTITY, false, 0.4, 0.4, 8)
	for i in 3:
		_cube(["navy", "cream", "oxide"][i], Vector2(3.63, 3.84), Vector2(0.6 + i * 0.012, 0.612 + i * 0.012), Vector2(1.66 + i * 0.012, 1.88 + i * 0.012), 0.8)


## Tick: a wall of six-sided cells, with something glowing in most.
func _props_6() -> void:
	_solid("Comb", Vector2(1.44, 3.62), Vector2(0, 2.5), Vector2(-WAS, -2.3))
	const R := 0.2
	var hex := PackedVector2Array()
	var hole := PackedVector2Array()
	for i in 6:
		var way := Vector2.from_angle(PI / 2.0 + i * PI / 3.0)
		hex.append(way * R)
		hole.append(way * (R - 0.028))
	var on := _face(2.52, 0, -WAS + 0.06, _way(0, 0, 1))
	var step := R * sqrt(3.0) + 0.006
	for row in 7:
		var h := 0.28 + row * R * 1.53
		for i in 6:
			var x := -0.9 + i * step + (step / 2.0 if row % 2 else 0.0) - 0.0
			if x > 0.9:
				continue
			var place := on * ShipKit.at(x, h, 0.18)
			_worn.prism("sand" if (i + row) % 4 else "brass", hex, 0.36, place, hole, 0.5)
			_worn.prism("umber", hole, 0.012, on * ShipKit.at(x, h, 0.01), PackedVector2Array(), 0.8)
			var pick := _random.randi() % 5
			var back := on * ShipKit.at(x, h, 0.02)
			if pick < 2:
				_worn._add(WornKit.LAMP, WornKit._lathe([Vector2(0.001, 0.09), Vector2(0.06, 0.12), Vector2(0.082, 0.18), Vector2(0.06, 0.24), Vector2(0.001, 0.27)], 14, true), back * ShipKit.at(0, -0.05, 0), "screen", 0.0, 0.0, 0.07)
			elif pick == 2:
				_worn.turned("brass", [Vector2(0.075, 0.02), Vector2(0.09, 0.17), Vector2(0.05, 0.22), Vector2(0, 0.22)], back, 0.3, 0.4, 14)
			elif pick == 3:
				_worn.block(["oxide", "olive", "cream"][(i + row) % 3], Vector3(0.14, 0.1, 0.2), back * ShipKit.at(0, -0.09, 0.14))
	_solid("Jars", Vector2(3.4, 3.98), Vector2(0, 0.62), Vector2(-2.3, -1.6))
	for spot: Vector3 in [Vector3(3.68, -1.8, 0.16), Vector3(3.58, -2.12, 0.13), Vector3(3.83, -2.1, 0.11)]:
		var r := spot.z
		_worn.turned("sand", [Vector2(r * 0.6, 0), Vector2(r, r * 0.9), Vector2(r * 0.85, r * 2.0), Vector2(r * 0.45, r * 2.3), Vector2(r * 0.55, r * 2.55)], _stand(spot.x, 0.0, spot.y), 0.25, 0.2, 18, true)
		_worn.turned("brass", [Vector2(r * 0.56, r * 2.55), Vector2(r * 0.56, r * 2.75), Vector2(0, r * 2.8)], _stand(spot.x, 0.0, spot.y), 0.3, 0.45, 18)


func _more_6() -> void:
	_worn.turned("brass", [Vector2(0.06, 0), Vector2(0.075, 0.1), Vector2(0.04, 0.13), Vector2(0, 0.13)], _stand(3.72, 0.6, 1.74), 0.3, 0.4, 14)
	# A lamp like a ball by the bunk, on a stalk from the nook.
	_worn.tube("iron", 0.012, [_at(DEEP - 0.02, 1.35, 1.55), _at(DEEP - 0.06, 1.55, 1.55)], Transform3D.IDENTITY, false, 0.4, 0.45, 8)
	_worn._add(WornKit.LAMP, WornKit._lathe([Vector2(0.001, 0), Vector2(0.04, 0.012), Vector2(0.054, 0.056), Vector2(0.04, 0.1), Vector2(0.001, 0.112)], 16, true), _stand(DEEP - 0.06, 1.55, 1.55), "screen", 0.0, 0.0, 0.1)
