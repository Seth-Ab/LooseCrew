class_name V2Panels
extends RefCounted
## The big wall panels of the Jerry-Rig v2's larger rooms, a bay between two frames at a time.
## WornKit.plates() cuts a wall up at random into small plates, which is right for a narrow
## passage, but in a big room it's noise. Here every bay has one of DESIGNS, picked by hand in
## the room's script so that no two neighbors are alike, and the seams line up from bay to bay:
## a dark kick plate, a lower and an upper part, and over HEADER a third.
##
## They're also of different stuff: "steel" is old brown sheet, "moulded" plastic, "padded" sewn
## cloth and the rest mostly paint. "patched" is a bay of the passages' small plates, so that the
## two kinds of rooms belong together: a few in a big room are enough. calm() is the reverse, a
## few big sheets for a passage.
##
## A bay is a ShipKit.Wall. Nothing here collides or reaches further than WornKit.PLATE_REACH.

const DESIGNS: Array[String] = ["plain", "ribbed", "vent", "locker", "pipes", "service", "cables", "track", "steel", "moulded", "padded", "patched", "blank"]
const GAP := 0.014
const KICK := 0.3
const MIDDLE := 1.12
const HEADER := 2.4
## No sheet is wider than this.
const WIDEST := 1.75
const DEPTH := 0.035
const BOLTS := 0.62
## Narrower than this, a bay is one plain sheet from the kick plate up.
const NARROW := 0.6
## What the parts are painted in.
const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"}
## The flat strip behind a rail: from and to how high.
const HAND := Vector2(0.86, 1.14)
const PATCHES := {"bone": 6, "putty": 6, "ash": 3, "umber": 4, "husk": 1}


## Covers a bay. `paint` is as in PAINT, and `text` is sprayed on its upper part.
static func bay(kit: WornKit, on: ShipKit.Wall, design: String, paint := PAINT, text := "") -> void:
	WornRoom.backing(kit, on)
	var high := on.height
	sheet(kit, on, Rect2(0, 0, on.length, KICK), paint.kick, 0.045)
	var top := high
	if high > HEADER + 0.4:
		sheets(kit, on, Rect2(0, HEADER, on.length, high - HEADER), paint.header)
		top = HEADER
	if on.length < NARROW or design == "blank":
		sheet(kit, on, Rect2(0, KICK, on.length, top - KICK), paint.lower)
		return
	var lower := Rect2(0, KICK, on.length, MIDDLE - KICK)
	var upper := Rect2(0, MIDDLE, on.length, top - MIDDLE)
	var both := Rect2(0, KICK, on.length, top - KICK)
	match design:
		"locker":
			_lockers(kit, on, both, paint)
			return
		"pipes":
			_pipes(kit, on, both)
			return
		"track":
			sheets(kit, on, both, paint.main)
			for y: float in [0.28, 0.72]:
				_track(kit, on, both.position.y + both.size.y * y)
			return
		"patched":
			var part := flat_part(on, both)
			kit.plates(part, 0.45, PATCHES, Rect2(), WornKit.PLATE_SIZES, false)
			return
		"steel":
			sheets(kit, on, lower, "alloy")
			sheets(kit, on, upper, "umber")
			return
		"moulded":
			_moulded(kit, on, lower, "shell")
			_moulded(kit, on, upper, "husk")
			return
	sheets(kit, on, lower, paint.accent if design == "service" else paint.lower)
	match design:
		"ribbed":
			sheet(kit, on, upper, paint.main)
			var count := roundi((upper.size.x - 0.2) / 0.17)
			for i in count:
				kit.plate(paint.main, Vector2(0.075, upper.size.y - 0.26), on.at((i + 0.5) * (upper.size.x - 0.2) / count + 0.1, upper.get_center().y, DEPTH), 0.018)
		"vent":
			var deep := upper.size.y * 0.52
			sheets(kit, on, Rect2(upper.position, Vector2(upper.size.x, upper.size.y - deep)), paint.main)
			var grille := Rect2(0, top - deep, on.length, deep)
			kit.vent(paint.header, grille.size - Vector2.ONE * GAP, on.at(grille.get_center().x, grille.get_center().y))
		"service":
			sheet(kit, on, upper, "umber")
			_service(kit, on, upper, paint)
		"cables":
			_cables(kit, on, upper, paint)
		"padded":
			_padded(kit, on, upper)
		_:
			sheets(kit, on, upper, paint.main, true)
	if text:
		var place := on.at(on.length / 2.0, upper.get_center().y, DEPTH + (0.012 if design == "plain" else 0.018))
		kit.name_plate(text, place, minf(1.1, upper.size.x * 0.75))


## Part of a wall as a wall of its own.
static func flat_part(on: ShipKit.Wall, area: Rect2) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	out.frame = on.at(area.position.x, area.position.y)
	out.length = area.size.x
	out.height = area.size.y
	return out


## A stretch of passage in two rows of big sheets, `kind` "steel", "moulded" or a paint.
static func calm(kit: WornKit, on: ShipKit.Wall, kind: String, lower := "putty") -> void:
	WornRoom.backing(kit, on)
	var rows: Array[Rect2] = [Rect2(0, 0, on.length, on.height)]
	if on.height > 1.6:
		rows = [Rect2(0, 0, on.length, on.height * 0.4), Rect2(0, on.height * 0.4, on.length, on.height * 0.6)]
	for i in rows.size():
		var top := i == rows.size() - 1
		match kind:
			"moulded":
				_moulded(kit, on, rows[i], "husk" if top else "shell")
			"steel":
				sheets(kit, on, rows[i], "umber" if top else "alloy")
			_:
				sheets(kit, on, rows[i], kind if top else lower, true)


## A bay behind a rail (V2Rails.HEIGHT up): flat where the hand goes, sheets under it, and over it
## `kind`: "steel", "moulded", "padded", "patched" or a paint.
static func railed(kit: WornKit, on: ShipKit.Wall, kind: String, paint := PAINT) -> void:
	WornRoom.backing(kit, on)
	sheet(kit, on, Rect2(0, 0, on.length, KICK), paint.kick, 0.045)
	sheets(kit, on, Rect2(0, KICK, on.length, HAND.x - KICK), paint.lower)
	WornRoom.flat_plates(kit, flat_part(on, Rect2(0, HAND.x, on.length, HAND.y - HAND.x)), ["ash"], 1.2, false)
	var top := on.height
	if top > HEADER + 0.4:
		sheets(kit, on, Rect2(0, HEADER, on.length, top - HEADER), paint.header)
		top = HEADER
	var upper := Rect2(0, HAND.y, on.length, top - HAND.y)
	match kind:
		"moulded":
			_moulded(kit, on, upper, "husk")
		"padded":
			_padded(kit, on, upper)
		"patched":
			kit.plates(flat_part(on, upper), 0.45, PATCHES, Rect2(), WornKit.PLATE_SIZES, false)
		_:
			sheets(kit, on, upper, "umber" if kind == "steel" else kind, kind != "steel")


## One sheet of steel with bolts along its long sides. With `pressed`, its middle stands out.
static func sheet(kit: WornKit, on: ShipKit.Wall, area: Rect2, tint: String, deep := DEPTH, pressed := false) -> void:
	var size := area.size - Vector2.ONE * GAP
	if size.x < 0.02 or size.y < 0.02:
		return
	var place := on.at(area.get_center().x, area.get_center().y)
	kit.plate(tint, size, place, deep)
	if pressed and minf(size.x, size.y) > 0.6:
		kit.plate(tint, size - Vector2.ONE * 0.26, place * ShipKit.at(0, 0, deep), 0.012)
	var wide := size.x >= size.y
	var long := maxf(size.x, size.y)
	var count := maxi(1, roundi((long - 0.09) / BOLTS))
	for i in count + 1:
		for side: float in [-1.0, 1.0]:
			var a := lerpf(-0.5, 0.5, float(i) / count) * (long - 0.09)
			var b := side * (minf(size.x, size.y) / 2.0 - 0.045)
			kit.bolt(place * ShipKit.at(a if wide else b, b if wide else a, deep), 0.012, 0.009)


## Next to each other, all as wide.
static func sheets(kit: WornKit, on: ShipKit.Wall, area: Rect2, tint: String, pressed := false) -> void:
	if area.position.y == 0.0 and on.frame.basis.z.y < -0.5 and on.frame.basis.z.y > -0.95 and area.size.y > 0.25:
		area = Rect2(area.position.x, 0.02, area.size.x, area.size.y - 0.02)
	var count := maxi(1, ceili(area.size.x / WIDEST))
	for i in count:
		sheet(kit, on, Rect2(area.position.x + i * area.size.x / count, area.position.y, area.size.x / count, area.size.y), tint, DEPTH, pressed)


## A sloped wall or a ceiling: whole sheets from edge to edge, or ribs, or slats over half of it.
static func slope(kit: WornKit, on: ShipKit.Wall, design: String, tint: String) -> void:
	var foot := 0.02 if on.frame.basis.z.y < -0.5 and on.frame.basis.z.y > -0.95 and on.height > 0.25 else 0.0
	var head := 0.02 if foot > 0.0 else 0.0
	# The dark behind a sloped one goes on past its top, or there's a gap at the ceiling.
	var up := on.height + (0.03 if foot > 0.0 else 0.0)
	kit.plate("soot", Vector2(on.length, up), on.at(on.length / 2.0, up / 2.0, -0.01), 0.008, 0.8)
	var all := Rect2(0, foot, on.length, on.height - foot - head)
	match design:
		"ribbed":
			sheet(kit, on, all, tint)
			for i in 3:
				kit.plate(tint, Vector2(on.length - 0.24, 0.1), on.at(on.length / 2.0, foot + all.size.y * (0.26 + i * 0.24), DEPTH), 0.02)
		"vent":
			var wide := minf(on.length * 0.45, 1.1)
			sheets(kit, on, Rect2(0, foot, on.length - wide, all.size.y), tint)
			kit.vent(tint, Vector2(wide, all.size.y) - Vector2.ONE * GAP, on.at(on.length - wide / 2.0, foot + all.size.y / 2.0))
		_:
			sheets(kit, on, all, tint, true)


## A ceiling in sheets about `size` big, but for the trays of its lamps (WornRoom.ceiling()).
static func ceiling(kit: WornKit, area: Rect2, y: float, trays: Array[Vector2], tints: Array[String], size := Vector2(1.7, 2.0), across := false) -> void:
	var half := (Vector2(WornRoom.TRAY.y, WornRoom.TRAY.x) if across else WornRoom.TRAY) / 2.0
	var rows: Array[Vector2] = []
	for tray in trays:
		var row := Vector2(tray.y - half.y, tray.y + half.y)
		if row not in rows:
			rows.append(row)
	var number := 0
	for free in WornRoom.between(area.position.y, area.end.y, rows.duplicate()):
		var count := Vector2i(maxi(1, roundi(area.size.x / size.x)), maxi(1, roundi((free.y - free.x) / size.y)))
		var cell := Vector2(area.size.x, free.y - free.x) / Vector2(count)
		for j in count.y:
			for i in count.x:
				var on := WornRoom.ceiling_wall(Rect2(area.position.x + i * cell.x, free.x + j * cell.y, cell.x, cell.y), y)
				slope(kit, on, "ribbed" if (i * 2 + j * 3) % 5 == 1 else "plain", tints[number % tints.size()])
				number += 1
	for row in rows:
		var taken: Array[Vector2] = []
		for tray in trays:
			if is_equal_approx(tray.y - half.y, row.x):
				taken.append(Vector2(tray.x - half.x, tray.x + half.x))
		for free in WornRoom.between(area.position.x, area.end.x, taken):
			slope(kit, WornRoom.ceiling_wall(Rect2(free.x, row.x, free.y - free.x, row.y - row.x), y), "blank" if row.y - row.x < 0.6 else "plain", tints[0])


# --- What's in a bay --------------------------------------------------------------------------

## Tall doors side by side, shut.
static func _lockers(kit: WornKit, on: ShipKit.Wall, area: Rect2, paint: Dictionary) -> void:
	var count := maxi(2, roundi(area.size.x / 0.62))
	var wide := area.size.x / count
	for i in count:
		var place := on.at(area.position.x + (i + 0.5) * wide, area.get_center().y)
		var size := Vector2(wide, area.size.y) - Vector2.ONE * GAP
		kit.plate("gun", size, place, 0.03)
		var door := size - Vector2.ONE * 0.06
		var face := place * ShipKit.at(0, 0, 0.03)
		kit.plate(paint.accent if i % 3 == 1 else paint.main, door, face, 0.03)
		for y: float in [0.0, 1.0, 2.0, 3.0]:
			kit.plate("soot", Vector2(door.x * 0.55, 0.018), face * ShipKit.at(0, door.y / 2.0 - 0.16 - y * 0.05, 0.03), 0.004, 0.8)
		kit.plate("gun", Vector2(0.05, 0.2), face * ShipKit.at(door.x / 2.0 - 0.07, -0.05, 0.03), 0.006)
		kit.block("iron", Vector3(0.022, 0.15, 0.02), face * ShipKit.at(door.x / 2.0 - 0.07, -0.05, 0.046), 0.42, 0.45)
		for y: float in [-0.38, 0.38]:
			kit.block("iron", Vector3(0.03, 0.12, 0.02), face * ShipKit.at(-door.x / 2.0 + 0.004, y * door.y, 0.03), 0.42, 0.45)


## Smooth plastic shells, each in one piece with a shallow tray in it. No bolts.
static func _moulded(kit: WornKit, on: ShipKit.Wall, area: Rect2, tint: String) -> void:
	var count := maxi(1, ceili(area.size.x / 1.3))
	var size := Vector2(area.size.x / count, area.size.y) - Vector2.ONE * GAP
	for i in count:
		var place := on.at(area.position.x + (i + 0.5) * area.size.x / count, area.get_center().y)
		if minf(size.x, size.y) < 0.4:
			kit.plate(tint, size, place, 0.05)
			continue
		kit.plate(tint, size, place, 0.03)
		kit._frame(tint, size, size - Vector2.ONE * 0.2, place * ShipKit.at(0, 0, 0.03), 0.025)


## Sewn padding between two metal strips.
static func _padded(kit: WornKit, on: ShipKit.Wall, area: Rect2) -> void:
	const STRIP := 0.07
	kit.plate("deck_dark", area.size - Vector2.ONE * 0.012, on.at(area.get_center().x, area.get_center().y), 0.006, 0.8)
	for way: float in [-1.0, 1.0]:
		kit.plate("alloy", Vector2(area.size.x, STRIP), on.at(area.get_center().x, area.get_center().y + way * (area.size.y - STRIP) / 2.0), 0.05)
	var count := maxi(1, roundi(area.size.x / 0.8))
	var wide := area.size.x / count
	for i in count:
		kit.plate("pad" if i % 3 != 1 else "pad_dark", Vector2(wide - 0.02, area.size.y - 2.0 * STRIP - 0.02), on.at(area.position.x + (i + 0.5) * wide, area.get_center().y), 0.055)


## No panel at all: what runs up behind it, in front of the dark.
static func _pipes(kit: WornKit, on: ShipKit.Wall, area: Rect2) -> void:
	const TINTS: Array[String] = ["petrol", "steel", "oxide", "brass", "ash"]
	const BOX := 0.16  # What they all come out of and go into.
	kit.plate("deck_dark", Vector2(area.size.x - 0.14 - GAP, area.size.y - GAP), on.at(area.get_center().x, area.get_center().y), 0.006, 0.8)
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.07, area.size.y, 0.09), on.at(area.get_center().x + side * (area.size.x / 2.0 - 0.035 - GAP / 2.0), area.get_center().y, 0.045))
	var inner := area.size.x - 0.3
	var count := maxi(3, roundi(inner / 0.24))
	for i in count:
		var x := area.position.x + 0.15 + (i + 0.5) * inner / count
		var radius: float = [0.05, 0.035, 0.05, 0.028, 0.042][i % 5]
		kit.duct([on.at(x, area.position.y + BOX - 0.015, 0.055).origin, on.at(x, area.end.y - BOX + 0.015, 0.055).origin], radius, TINTS[i % TINTS.size()])
	for y: float in [area.position.y + BOX / 2.0, area.end.y - BOX / 2.0]:
		kit.plate("alloy", Vector2(area.size.x - 0.14 - GAP, BOX), on.at(area.get_center().x, y), 0.112)
		kit.bolts(on.at(area.get_center().x, y, 0.112), Vector2(area.size.x - 0.14 - GAP, BOX), 0.035, 0.01)
	for y: float in [0.2, 0.8]:
		kit.plate("iron", Vector2(area.size.x - 0.14 - GAP, 0.05), on.at(area.get_center().x, area.position.y + area.size.y * y, 0.006), 0.02, 0.42, 0.45)


## A steel rail with holes to strap cargo to, all along the bay.
static func _track(kit: WornKit, on: ShipKit.Wall, y: float) -> void:
	kit.plate("alloy", Vector2(on.length - 0.04, 0.17), on.at(on.length / 2.0, y, DEPTH), 0.03)
	var count := roundi((on.length - 0.2) / 0.24)
	for i in count:
		kit.plate("soot", Vector2(0.1, 0.045), on.at(0.1 + (i + 0.5) * (on.length - 0.2) / count, y, DEPTH + 0.03), 0.004, 0.8)


## A box with a door on it, its gauges, and the pipes it feeds.
static func _service(kit: WornKit, on: ShipKit.Wall, area: Rect2, paint: Dictionary) -> void:
	var middle := area.get_center()
	var box := Vector2(minf(0.8, area.size.x * 0.45), area.size.y * 0.62)
	var at := on.at(area.position.x + area.size.x * 0.32, middle.y, DEPTH)
	kit.plate("gun", box + Vector2.ONE * 0.06, at, 0.03)
	kit.plate(paint.accent, box, at * ShipKit.at(0, 0, 0.03), 0.03)
	kit.bolts(at * ShipKit.at(0, 0, 0.06), box, 0.05)
	kit.sticker(Vector2(minf(0.34, box.x * 0.7), 0.1), at * ShipKit.at(0, -box.y * 0.25, 0.06), "paper", "NO USER PARTS")
	var x := area.position.x + area.size.x * 0.78
	for i in 2:
		kit.dial(0.085, on.at(x + (i - 0.5) * 0.24, middle.y + 0.16, DEPTH), 0.3 + i * 0.35)
	kit.sticker(Vector2(0.4, 0.08), on.at(x, middle.y - 0.06, DEPTH), "warning")
	for i in 2:
		kit.tube(["brass", "steel"][i], 0.022, [on.at(x - 0.06 + i * 0.12, area.position.y, DEPTH + 0.026).origin, on.at(x - 0.06 + i * 0.12, middle.y - 0.14, DEPTH + 0.026).origin,
			on.at(x - 0.06 + i * 0.12, middle.y - 0.14, DEPTH - 0.01).origin], Transform3D.IDENTITY, false)  # And into the panel.


## Bundles of cables across the bay, over brackets, with a lip round it.
static func _cables(kit: WornKit, on: ShipKit.Wall, area: Rect2, paint: Dictionary) -> void:
	const RIM := 0.09
	kit.plate("deck_dark", area.size - Vector2.ONE * 0.012, on.at(area.get_center().x, area.get_center().y), 0.006, 0.8)
	for way: float in [-1.0, 1.0]:
		kit.plate(paint.main, Vector2(area.size.x, RIM), on.at(area.get_center().x, area.get_center().y + way * (area.size.y - RIM) / 2.0), 0.07)
		kit.plate(paint.main, Vector2(RIM, area.size.y - 2.0 * RIM), on.at(area.get_center().x + way * (area.size.x - RIM) / 2.0, area.get_center().y), 0.07)
	var rows := clampi(floori((area.size.y - 2.0 * RIM) / 0.19), 1, 3)  # Or their wires share a place.
	for row in rows:
		var y := area.position.y + RIM + (row + 0.6) * (area.size.y - 2.0 * RIM) / rows
		for i in 5:
			var wire: String = WornKit.WIRES[(row * 5 + i * 2) % WornKit.WIRES.size()]
			kit.tube(wire, 0.013 + 0.004 * (i % 2), [on.at(area.position.x + RIM, y + (i - 2) * 0.034, 0.03).origin,
				on.at(area.get_center().x, y + (i - 2) * 0.034 - 0.05 - 0.02 * (i % 3), 0.045).origin, on.at(area.end.x - RIM, y + (i - 2) * 0.034, 0.03).origin], Transform3D.IDENTITY, true, 0.6, 0.0, 6)
	for x: float in [0.33, 0.67]:
		kit.plate("iron", Vector2(0.05, area.size.y - 2.0 * RIM), on.at(area.position.x + area.size.x * x, area.get_center().y, 0.062), 0.012, 0.42, 0.45)
