class_name ContractScreen
extends TubeScreen
## Draws the contract terminal's screen: one offer with a map, every offer in a list,
## what's for sale, a payout or an alarm. It decides nothing: ContractTerminal calls show_state() when something
## changes. The map is a picture, not to scale. tools/contract_test.gd checks that all of
## the text fits.

const SIZE := Vector2(1080, 704)
const SMALL := 26
const DETAIL := 25
const LARGE := 34
const HUGE := 50
const TOP := 72.0  # Below the header's line.

## How wide the map is.
const MAP_WIDTH := 508.0


func _size() -> Vector2:
	return SIZE


## What a trip check means for this ship.
static func range_text(trip: Dictionary) -> String:
	match trip.reach:
		ContractBoard.Reach.IN_RANGE:
			return "In range"
		ContractBoard.Reach.FUEL_STOP:
			return "In range, %d fuel stop%s" % [trip.stops.size(), "" if trip.stops.size() == 1 else "s"]
		ContractBoard.Reach.HERE:
			return "The ship is there"
	return "Too far for this ship"


static func _in_range(trip: Dictionary) -> bool:
	return trip.reach in [ContractBoard.Reach.IN_RANGE, ContractBoard.Reach.FUEL_STOP, ContractBoard.Reach.HERE]


func _draw() -> void:
	written.clear()
	draw_rect(Rect2(Vector2.ZERO, SIZE), palette.back)
	if _state.is_empty():
		return
	if not _state.alarms.is_empty():
		_draw_alarm("Nothing for sale until it's fixed" if _state.shop else "No contracts until it's fixed")
		return
	var at := -1
	for i in _state.offers.size():
		if _state.offers[i].id == _state.showing:
			at = i
	var third := (SIZE.x - MARGIN * 2.0) / 3.0
	_write("Shop" if _state.shop else "Contracts", Vector2(MARGIN, 22), third, SMALL, "bright")
	_write("Gas %d   Funds %s cr" % [floori(_state.fuel), ContractDef.money(_state.funds)], Vector2(MARGIN + third, 22), third, SMALL, "mid", HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(MARGIN, TOP - 6), Vector2(SIZE.x - MARGIN, TOP - 6), palette.dim, 2.0)
	if _state.paid:
		_draw_paid()
		return
	if _state.shop:
		_draw_shop(third)
		return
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

static func _known(value: int) -> String:
	return "?" if value == ContractDef.UNKNOWN else str(value)


static func _minutes(trip: Dictionary) -> String:
	return "?" if is_inf(trip.minutes) else str(roundi(trip.minutes))


# --- A payout ----------------------------------------------------------------------------

func _draw_paid() -> void:
	var width := SIZE.x - MARGIN * 2.0
	var y := _write("Job done", Vector2(MARGIN, 130), width, HUGE, "mid", HORIZONTAL_ALIGNMENT_CENTER)
	y = _write(_state.paid.title, Vector2(MARGIN, y), width, LARGE, "bright", HORIZONTAL_ALIGNMENT_CENTER)
	var plate := Rect2(MARGIN + 120, y + 30, width - 240, 170)
	draw_rect(plate, palette.bright)
	_write("Paid %s cr" % ContractDef.money(_state.paid.amount), plate.position + Vector2(0, 22), plate.size.x, 96, "back",
		HORIZONTAL_ALIGNMENT_CENTER)
	y = plate.end.y + 36
	if _state.paid.line:
		y = _write("\"%s\"" % _state.paid.line, Vector2(MARGIN, y), width, LARGE, "bright", HORIZONTAL_ALIGNMENT_CENTER) + 8
	_write("New jobs are in", Vector2(MARGIN, y), width, LARGE, "mid", HORIZONTAL_ALIGNMENT_CENTER)


# --- For sale ------------------------------------------------------------------------------

## Up to six rows fit, with more about the one that's picked below them. More than that show
## as the six round the picked one, with a count of the whole list at the top.
func _draw_shop(third: float) -> void:
	const ROW := 58.0
	const PRICE := 840.0
	const ROWS := 6
	var width := SIZE.x - MARGIN * 2.0
	_write(_state.shop.place, Vector2(MARGIN + third * 2.0, 22), third, SMALL, "mid", HORIZONTAL_ALIGNMENT_RIGHT)
	if _state.shop.rows.is_empty():
		_write("Nothing is sold here", Vector2(MARGIN, 310), width, HUGE, "mid", HORIZONTAL_ALIGNMENT_CENTER)
		return
	var y := TOP + 12.0
	var rows: Array = _state.shop.rows
	var picked := 0
	for i in rows.size():
		if rows[i].picked:
			picked = i
	var first := clampi(picked - 2, 0, maxi(0, rows.size() - ROWS))
	if rows.size() > ROWS:
		_write("%d of %d" % [picked + 1, rows.size()], Vector2(MARGIN + third * 0.45, 22), third * 0.5, SMALL, "mid", HORIZONTAL_ALIGNMENT_CENTER)
	for row: Dictionary in rows.slice(first, first + ROWS):
		var tint := "back" if row.picked else ("bright" if row.problem == "" else "mid")
		if row.picked:
			draw_rect(Rect2(MARGIN - 8, y, width + 16, ROW - 4), palette.bright)
		else:
			draw_line(Vector2(MARGIN, y - 2), Vector2(SIZE.x - MARGIN, y - 2), palette.dim, 2.0)
		_write(row.title, Vector2(MARGIN + 6, y + 6), PRICE - MARGIN - 6, 32, tint)
		var price: String = "%s cr" % ContractDef.money(row.price) if row.price > 0 else ("Free" if row.problem == "" else "0 cr")
		_write("On" if row.on else price, Vector2(PRICE, y + 6),
			SIZE.x - MARGIN - 6 - PRICE, 32, tint, HORIZONTAL_ALIGNMENT_RIGHT)
		y += ROW
	draw_line(Vector2(MARGIN, y - 2), Vector2(SIZE.x - MARGIN, y - 2), palette.dim, 2.0)
	for row: Dictionary in _state.shop.rows:
		if not row.picked:
			continue
		y = _write(row.line, Vector2(MARGIN, y + 14), width, LARGE - 4, "bright") + 4
		if row.goes:
			y = _write(row.goes, Vector2(MARGIN, y), width, SMALL, "bright") + 4
		if row.problem:
			_write_plate("No sale: %s" % row.problem, Vector2(MARGIN + 8, y + 6), width - 8)
		else:
			_write(row.verb, Vector2(MARGIN, y + 6), width, SMALL, "mid")
	_write("Every fuel stop fills the tank, at %d cr a gas" % Shop.item("gas").price, Vector2(MARGIN, 636), width, 24, "mid")


# --- One offer ---------------------------------------------------------------------------

func _draw_details(def: ContractDef, trip: Dictionary) -> void:
	var x := MAP_WIDTH + 28.0
	var width := SIZE.x - MARGIN - x
	draw_line(Vector2(MAP_WIDTH, TOP - 6), Vector2(MAP_WIDTH, SIZE.y - MARGIN), palette.dim, 2.0)
	var y := _write(def.kind, Vector2(x, TOP), width, SMALL, "mid")
	if _state.taken == def.id:
		_write_plate("TAKEN", Vector2(SIZE.x - MARGIN - 90, TOP), 90)
	y = _write(def.title, Vector2(x, y), width, LARGE, "bright")
	var pay := "%s cr" % ContractDef.money(def.pay)
	_write(pay, Vector2(x, y - 4), width, HUGE, "bright")
	if def.pay_note != "":
		var after := x + FONT.get_string_size(pay, HORIZONTAL_ALIGNMENT_LEFT, -1, HUGE).x + 18.0
		_write(def.pay_note, Vector2(after, y + 18), SIZE.x - MARGIN - after, 22, "mid")
	y += FONT.get_height(HUGE) - 6.0
	if _in_range(trip):
		y = _write(range_text(trip), Vector2(x, y), width, SMALL, "bright")
	else:
		_write_plate(range_text(trip), Vector2(x + 8, y), width - 8)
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
	for line: Array in [["To", "%s, %d pc" % [def.place_name(), roundi(trip.parsecs)]],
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

	var ship := spot_of(trip.route[0])
	var goal := spot_of(def.place)
	# Far ones first, so near ones cover them.
	var places := SPOTS.keys()
	places.sort_custom(func(a: String, b: String) -> bool:
		return spot_of(a).y < spot_of(b).y)
	for place: String in places:
		_draw_planet(spot_of(place), SPOTS[place][2], SPOTS[place][3])
	var near := _in_range(trip)
	var last := ship
	for place: String in trip.stops:
		_draw_route(last, spot_of(place), near)
		last = spot_of(place)
	if last != goal:
		_draw_route(last, goal, near)
	draw_arc(goal, to[2] + 9.0, 0.0, TAU, 40, palette.bright, 3.0)
	draw_colored_polygon(PackedVector2Array([ship + Vector2(-13, 10), ship + Vector2(0, -15), ship + Vector2(13, 10),
		ship + Vector2(0, 4)]), palette.bright)
	if ship != goal:
		_label("You", ship, maxf(12.0, SPOTS[trip.route[0]][2]))
	for place: String in trip.stops:
		_label("Refuel", spot_of(place), SPOTS[place][2])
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
		_write("%s. %s" % [def.place_name(), range_text(trip)], Vector2(x, y + 58), COLUMNS[0] - x, SMALL, tint)
		var values: Array[String] = [_minutes(trip), _known(def.danger), ContractDef.money(def.pay)]
		for j in 3:
			_write(values[j], Vector2(COLUMNS[j], y + 8), ends[j] - COLUMNS[j], 32, tint)
		y += ROW
