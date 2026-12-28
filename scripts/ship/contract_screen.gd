class_name ContractScreen
extends Control
## Draws the contract terminal's screen: one offer with a map, every offer in a list,
## or an alarm. It decides nothing: ContractTerminal calls show_state() when something
## changes. The map is a picture, not to scale.
##
## Every color comes from `palette`, so another tube color is another entry in
## PALETTES. Text goes through _write(), which notes where it went in `written`, so
## tools/contract_test.gd can check that all of it fits.

const SIZE := Vector2(1080, 704)
## Nothing is written closer than this to the edge, where the glass curves.
const MARGIN := 26.0
const PALETTES := {
	"green": {
		"bright": Color("#8dffb9"), "mid": Color("#6bdc9e"), "dim": Color("#1f6640"),
		"shade": Color("#0e3a24"), "back": Color("#06150d"), "alarm": Color("#ff6b57"),
	},
}
const FONT := preload("res://assets/fonts/source_code_pro/SourceCodePro-Bold.ttf")
const SMALL := 26
const DETAIL := 25
const LARGE := 34
const HUGE := 50
const TOP := 72.0  # Below the header's line.

## The map: the sun, how flat the rings look, and each ring's half width.
const SUN := Vector2(252, 380)
const TILT := 0.78
const RINGS: Array[float] = [62.0, 104.0, 148.0, 192.0, 232.0]
const MAP_WIDTH := 508.0
const SHIP := Vector2(1, 215)  # Its ring and the angle round it.
const FUEL_STOP := "depot"
## Every place in ContractDef.PLACES: its ring, the angle round it in degrees, its
## size, and "band" or "ring" for the ones that aren't plain.
const SPOTS := {
	"depot": [1, 48.0, 20.0, ""],
	"relay": [2, 152.0, 15.0, ""],
	"beacon": [2, 262.0, 10.0, ""],
	"yard": [3, 338.0, 23.0, "ring"],
	"colony": [3, 98.0, 36.0, "band"],
	"survey": [4, 222.0, 19.0, ""],
}

var palette: Dictionary = PALETTES.green
## What the last drawing wrote: [text, the Rect2 it fills, the Rect2 it had].
var written: Array[Array] = []

var _state := {}


func show_state(to: Dictionary) -> void:
	_state = to
	queue_redraw()


## Everything on the screen as one line, for logs and tests.
func text() -> String:
	return " | ".join(written.map(func(entry: Array) -> String: return entry[0]))


## What a trip check means for this ship.
static func range_text(def: ContractDef, trip: Dictionary) -> String:
	match trip.reach:
		ContractBoard.Reach.IN_RANGE:
			return "In range"
		ContractBoard.Reach.FUEL_STOP:
			return "In range, %d fuel stop%s" % [def.fuel_stops, "" if def.fuel_stops == 1 else "s"]
	return "Too far for this ship"


static func _in_range(trip: Dictionary) -> bool:
	return trip.reach in [ContractBoard.Reach.IN_RANGE, ContractBoard.Reach.FUEL_STOP]


func _draw() -> void:
	written.clear()
	draw_rect(Rect2(Vector2.ZERO, SIZE), palette.back)
	if _state.is_empty():
		return
	if not _state.alarms.is_empty():
		_draw_alarm()
		return
	var at := -1
	for i in _state.offers.size():
		if _state.offers[i].id == _state.showing:
			at = i
	var third := (SIZE.x - MARGIN * 2.0) / 3.0
	_write("Contracts", Vector2(MARGIN, 22), third, SMALL, "bright")
	_write("Gas %d" % floori(_state.fuel), Vector2(MARGIN + third, 22), third, SMALL, "mid", HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(MARGIN, TOP - 6), Vector2(SIZE.x - MARGIN, TOP - 6), palette.dim, 2.0)
	if at < 0:
		_write("Nothing on offer", Vector2(MARGIN, 310), SIZE.x - MARGIN * 2.0, HUGE, "mid", HORIZONTAL_ALIGNMENT_CENTER)
		return
	_write("%d of %d" % [at + 1, _state.offers.size()], Vector2(MARGIN + third * 2.0, 22), third, SMALL, "mid",
		HORIZONTAL_ALIGNMENT_RIGHT)
	if _state.page == "list":
		_draw_list()
	else:
		var def: ContractDef = _state.offers[at]
		_draw_map(def, _state.checks[at])
		_draw_details(def, _state.checks[at])


# --- Text ------------------------------------------------------------------------------

## Writes `text` in lines at most `width` wide, down from `at`, and returns where the
## next thing below it can go.
func _write(text: String, at: Vector2, width: float, font_size: int, tint: String,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var filled := FONT.get_multiline_string_size(text, align, width, font_size)
	var from := at
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		from.x += (width - filled.x) / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		from.x += width - filled.x
	written.append([text, Rect2(from, filled), Rect2(at, Vector2(width, SIZE.y - MARGIN - at.y))])
	draw_multiline_string(FONT, at + Vector2(0, FONT.get_ascent(font_size)), text, align, width, font_size, -1, palette[tint])
	return at.y + filled.y


## Dark text on a filled plate. Returns the plate's right edge.
func _write_plate(text: String, at: Vector2, width: float, font_size := SMALL, tint := "bright") -> float:
	var filled := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_rect(Rect2(at - Vector2(8, 0), filled + Vector2(16, 0)), palette[tint])
	_write(text, at, width, font_size, "back")
	return at.x + filled.x + 8.0


static func _known(value: int) -> String:
	return "?" if value == ContractDef.UNKNOWN else str(value)


## 1100 as "1,100".
static func _money(value: int) -> String:
	if value == ContractDef.UNKNOWN:
		return "?"
	return "%d,%03d" % [value / 1000, value % 1000] if value >= 1000 else str(value)


static func _minutes(trip: Dictionary) -> String:
	return "?" if is_inf(trip.minutes) else str(roundi(trip.minutes))


# --- One offer ---------------------------------------------------------------------------

func _draw_details(def: ContractDef, trip: Dictionary) -> void:
	var x := MAP_WIDTH + 28.0
	var width := SIZE.x - MARGIN - x
	draw_line(Vector2(MAP_WIDTH, TOP - 6), Vector2(MAP_WIDTH, SIZE.y - MARGIN), palette.dim, 2.0)
	var y := _write(def.kind, Vector2(x, TOP), width, SMALL, "mid")
	if _state.taken == def.id:
		_write_plate("TAKEN", Vector2(SIZE.x - MARGIN - 90, TOP), 90)
	y = _write(def.title, Vector2(x, y), width, LARGE, "bright")
	var pay := "%s cr" % _money(def.pay)
	_write(pay, Vector2(x, y - 4), width, HUGE, "bright")
	if def.pay_note != "":
		var after := x + FONT.get_string_size(pay, HORIZONTAL_ALIGNMENT_LEFT, -1, HUGE).x + 18.0
		_write(def.pay_note, Vector2(after, y + 18), SIZE.x - MARGIN - after, 22, "mid")
	y += FONT.get_height(HUGE) - 6.0
	if _in_range(trip):
		y = _write(range_text(def, trip), Vector2(x, y), width, SMALL, "bright")
	else:
		_write_plate(range_text(def, trip), Vector2(x + 8, y), width - 8)
		y += FONT.get_height(SMALL)
	y += 5.0
	var minutes := _minutes(trip)
	var length := ContractDef.UNKNOWN if is_inf(trip.minutes) else clampi(ceili(trip.minutes / 12.0), 1, 5)
	for bar: Array in [["Length", length, minutes + " min"], ["Danger", def.danger, _known(def.danger) + "/5"],
			["Awkward", def.awkwardness, _known(def.awkwardness) + "/5"]]:
		_draw_bar(bar[0], bar[1], bar[2], Vector2(x, y), width)
		y += FONT.get_height(SMALL) - 1.0
	y += 5.0
	var gas := "engines off" if trip.reach == ContractBoard.Reach.NO_THRUST else "needs %d" % ceili(trip.gas)
	for line: Array in [["To", "%s, %d pc" % [def.place_name(), roundi(def.parsecs)]],
			["Gas", "%s, you hold %d" % [gas, floori(_state.fuel)]], ["Cargo", def.cargo], ["Rule", def.rule],
			["Room", def.reward_pool + " piece"]]:
		_write(line[0], Vector2(x, y), 96, DETAIL, "mid")
		y = _write(line[1], Vector2(x + 96, y), width - 96, DETAIL, "bright")
	_write("\"%s\"" % def.client_line, Vector2(x, y + 5), width, DETAIL, "mid")


## Five boxes, filled up to `value`, or hatched when it isn't known.
func _draw_bar(label: String, value: int, reading: String, at: Vector2, width: float) -> void:
	const BOX := Vector2(38, 18)
	_write(label, at, 130, SMALL, "mid")
	for i in 5:
		var box := Rect2(at + Vector2(130 + i * (BOX.x + 6), 8), BOX)
		if value == ContractDef.UNKNOWN:
			for x in range(4, int(BOX.x), 10):
				draw_line(box.position + Vector2(x, BOX.y - 3), box.position + Vector2(x + 5, 3), palette.mid, 2.0)
		elif i < value:
			draw_rect(box, palette.bright)
		draw_rect(box, palette.mid, false, 2.0)
	_write(reading, at + Vector2(364, 0), width - 364, SMALL, "bright")


# --- The map -------------------------------------------------------------------------------

func _spot(ring: int, degrees: float) -> Vector2:
	return SUN + Vector2.from_angle(deg_to_rad(degrees)) * RINGS[ring] * Vector2(1.0, TILT)


func _draw_map(def: ContractDef, trip: Dictionary) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 72
	for i in 90:
		var star := Vector2(random.randf_range(8, MAP_WIDTH - 8), random.randf_range(TOP, SIZE.y - 10))
		draw_circle(star, random.randf_range(0.8, 2.0), palette.mid.lerp(palette.back, random.randf_range(0.1, 0.7)))
	var to: Array = SPOTS[def.place]
	for ring in RINGS.size():
		var line := PackedVector2Array()
		for i in 73:
			line.append(_spot(ring, i * 5.0))
		draw_polyline(line, palette.mid if ring == to[0] else palette.dim, 2.0)
	draw_circle(SUN, 40.0, palette.shade)
	_draw_ball(SUN, 32.0, "bright", "mid")

	var ship := _spot(int(SHIP.x), SHIP.y)
	var goal := _spot(to[0], to[1])
	var stop := _spot(SPOTS[FUEL_STOP][0], SPOTS[FUEL_STOP][1])
	var refuel: bool = trip.reach == ContractBoard.Reach.FUEL_STOP and def.place != FUEL_STOP
	# Far ones first, so near ones cover them.
	var places := SPOTS.keys()
	places.sort_custom(func(a: String, b: String) -> bool:
		return _spot(SPOTS[a][0], SPOTS[a][1]).y < _spot(SPOTS[b][0], SPOTS[b][1]).y)
	for place: String in places:
		_draw_planet(_spot(SPOTS[place][0], SPOTS[place][1]), SPOTS[place][2], SPOTS[place][3])
	var near := _in_range(trip)
	if refuel:
		_draw_route(ship, stop, near)
		_draw_route(stop, goal, near)
	else:
		_draw_route(ship, goal, near)
	draw_arc(goal, to[2] + 9.0, 0.0, TAU, 40, palette.bright, 3.0)
	draw_colored_polygon(PackedVector2Array([ship + Vector2(-13, 10), ship + Vector2(0, -15), ship + Vector2(13, 10),
		ship + Vector2(0, 4)]), palette.bright)
	_label("You", ship, 12.0)
	if refuel:
		_label("Refuel", stop, SPOTS[FUEL_STOP][2])
	_label(def.place_name(), goal, to[2] + 11.0, true)


## A name under its place, moved in from the map's edges.
func _label(text: String, at: Vector2, radius: float, picked := false) -> void:
	var size := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL)
	var from := Vector2(clampf(at.x - size.x / 2.0, MARGIN + 8, MAP_WIDTH - size.x - 14), at.y + radius + 2)
	if from.y + size.y > SIZE.y - MARGIN:
		from.y = at.y - radius - size.y - 2
	if picked:
		_write_plate(text, from, size.x + 1)
	else:
		draw_rect(Rect2(from - Vector2(4, 0), size + Vector2(8, 0)), palette.back)
		_write(text, from, size.x + 1, SMALL, "bright")


## A dashed curve, or a dotted one when the ship can't go that far.
func _draw_route(from: Vector2, to: Vector2, near: bool) -> void:
	var over := Vector2((from.x + to.x) / 2.0, minf(from.y, to.y) - 46.0)
	var dash := 13.0 if near else 4.0
	var gap := 9.0
	var gone := 0.0
	var last := from
	for i in range(1, 401):
		var t := i / 400.0
		var here := from.lerp(over, t).lerp(over.lerp(to, t), t)
		if fmod(gone, dash + gap) < dash:
			draw_line(last, here, palette.bright, 4.0)
		gone += last.distance_to(here)
		last = here


func _draw_planet(at: Vector2, radius: float, kind: String) -> void:
	if kind == "ring":
		_draw_ellipse_line(at, Vector2(1.8, 0.45) * radius, 180.0, 360.0)
	_draw_ball(at, radius, "bright", "shade")
	if kind == "band":
		for y: float in [-0.4, 0.12]:
			var half := sqrt(1.0 - (absf(y) + 0.12) ** 2) * radius
			draw_rect(Rect2(at + Vector2(-half, y * radius), Vector2(half * 2.0, radius * 0.22)), Color(palette.back, 0.4))
	elif kind == "ring":
		_draw_ellipse_line(at, Vector2(1.8, 0.45) * radius, 0.0, 180.0)


func _draw_ellipse_line(at: Vector2, size: Vector2, from: float, to: float) -> void:
	var line := PackedVector2Array()
	for i in 25:
		line.append(at + Vector2.from_angle(deg_to_rad(lerpf(from, to, i / 24.0))) * size)
	draw_polyline(line, palette.mid, 4.0)


## A disc lit from the upper left.
func _draw_ball(at: Vector2, radius: float, lit: String, dark: String) -> void:
	const SIDES := 32
	var light := at + Vector2(-0.35, -0.4) * radius
	for i in SIDES:
		var a := Vector2.from_angle(TAU * i / SIDES)
		var b := Vector2.from_angle(TAU * (i + 1) / SIDES)
		var tints := PackedColorArray([palette[lit]])
		for side: Vector2 in [a, b]:
			var shade := clampf(side.dot(Vector2(0.66, 0.75)) * 0.5 + 0.6, 0.0, 1.0)
			tints.append(palette[lit].lerp(palette[dark], shade))
		draw_primitive(PackedVector2Array([light, at + a * radius, at + b * radius]), tints, PackedVector2Array())


# --- Every offer ------------------------------------------------------------------------------

func _draw_list() -> void:
	const COLUMNS: Array[float] = [690.0, 800.0, 925.0]  # Minutes, danger, pay.
	const ROW := 114.0
	var ends: Array[float] = [COLUMNS[1], COLUMNS[2], SIZE.x - MARGIN - 6.0]
	var names: Array[String] = ["Min", "Danger", "Pay"]
	for i in 3:
		_write(names[i], Vector2(COLUMNS[i], TOP), ends[i] - COLUMNS[i], SMALL, "mid")
	var y := TOP + 38.0
	for i in _state.offers.size():
		var def: ContractDef = _state.offers[i]
		var trip: Dictionary = _state.checks[i]
		var picked: bool = def.id == _state.showing
		var near := _in_range(trip)
		var tint := "back" if picked else ("bright" if near else "mid")
		if picked:
			draw_rect(Rect2(MARGIN - 8, y, SIZE.x - MARGIN * 2.0 + 16, ROW - 4), palette.bright)
		else:
			draw_line(Vector2(MARGIN, y - 2), Vector2(SIZE.x - MARGIN, y - 2), palette.dim, 2.0)
		var x := MARGIN + 6.0
		var taken: bool = _state.taken == def.id
		_write(def.title + (" (TAKEN)" if taken else ""), Vector2(x, y + 8), COLUMNS[0] - x, 32, tint)
		_write("%s. %s" % [def.place_name(), range_text(def, trip)], Vector2(x, y + 58), COLUMNS[0] - x, SMALL, tint)
		var values: Array[String] = [_minutes(trip), _known(def.danger), _money(def.pay)]
		for j in 3:
			_write(values[j], Vector2(COLUMNS[j], y + 8), ends[j] - COLUMNS[j], 32, tint)
		y += ROW


# --- Alarm ------------------------------------------------------------------------------------

## Up to three failures fit. The bridge console has the whole list.
func _draw_alarm() -> void:
	var width := SIZE.x - MARGIN * 2.0
	draw_rect(Rect2(0, 0, SIZE.x, 150), palette.alarm)
	_write("ALARM", Vector2(MARGIN, 22), width, 84, "back", HORIZONTAL_ALIGNMENT_CENTER)
	var y := 176.0
	for alarm: Array in _state.alarms.slice(0, 3):
		y = _write("%s failed" % alarm[0], Vector2(MARGIN, y), width, 44, "alarm", HORIZONTAL_ALIGNMENT_CENTER)
		y = _write("%s: %s" % [alarm[1], alarm[2]], Vector2(MARGIN, y), width, 38, "alarm", HORIZONTAL_ALIGNMENT_CENTER) + 16.0
	_write("No contracts until it's fixed", Vector2(MARGIN, 630), width, 34, "alarm", HORIZONTAL_ALIGNMENT_CENTER)
