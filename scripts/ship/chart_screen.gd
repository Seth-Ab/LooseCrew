class_name ChartScreen
extends TubeScreen
## Draws the star chart's screen: the map with every lane, the course and the line the
## heading wheels swing, and beside it what each leg takes. In an alarm, that instead. It
## decides nothing: StarChart calls show_state() when something changes. Lanes are drawn
## straight, so the line runs along one when the heading is right.
##
## tools/chart_test.gd checks that all of the text fits, from every place.

const SIZE := Vector2(1000, 442)
const TOP := 50.0  # Below the header's line.
const TEXT := 22
const LABEL := 20
const ROW := 28.0
## The map, and where its symbols are explained.
const MAP := Rect2(0, TOP, 540, SIZE.y - TOP)
const LEGEND := Rect2(20, SIZE.y - 26 - 78, 100, 78)
## How much each step of the zoom dial enlarges it, and how big a place is drawn.
const ZOOMS: Array[float] = [0.94, 1.4, 2.1, 2.8]
const PLACE_SIZE := 0.55
## Half of what the map shows at the first step, so zooming in never looks past it.
const REACH := Vector2(287, 209)
## The table: where each column starts, after the leg's name.
const LEFT := MAP.size.x + 24.0
const COLUMNS := {"notes": LEFT + 213.0, "parsecs": LEFT + 256.0, "gas": LEFT + 300.0, "minutes": LEFT + 357.0}
const RIGHT := SIZE.x - MARGIN

var _scale := 1.0
var _focus := SUN


func _size() -> Vector2:
	return SIZE


func _draw() -> void:
	written.clear()
	draw_rect(Rect2(Vector2.ZERO, SIZE), palette.back)
	if _state.is_empty():
		return
	if not _state.alarms.is_empty():
		_draw_alarm("No plotting until it's fixed")
		return
	_draw_map()
	# Covers what the map drew past its edges.
	draw_rect(Rect2(0, 0, SIZE.x, TOP), palette.back)
	draw_rect(Rect2(MAP.end.x, 0, SIZE.x - MAP.end.x, SIZE.y), palette.back)
	var third := (SIZE.x - MARGIN * 2.0) / 3.0
	_write("Star chart", Vector2(MARGIN, 16), third, TEXT, "bright")
	_write("Gas %d" % _state.fuel, Vector2(MARGIN + third, 16), third, TEXT, "mid", HORIZONTAL_ALIGNMENT_CENTER)
	_write("On the way" if _state.travelling else "Heading %03d" % _state.heading, Vector2(MARGIN + third * 2.0, 16),
		third, TEXT, "bright", HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(MARGIN, TOP - 3), Vector2(RIGHT, TOP - 3), palette.dim, 2.0)
	draw_line(Vector2(MAP.end.x, TOP - 3), Vector2(MAP.end.x, SIZE.y - MARGIN), palette.dim, 2.0)
	_draw_legs()
	_draw_status()


# --- The course --------------------------------------------------------------------------

func _draw_legs() -> void:
	var y := TOP + 6.0
	if _state.legs.is_empty():
		_write("No course yet. Look up a heading in the code book, set it on the wheels and press Add.",
			Vector2(LEFT, y), RIGHT - LEFT, TEXT, "mid")
		return
	_write("Leg to", Vector2(LEFT, y), 200, TEXT, "mid")
	_draw_numbers({"parsecs": "pc", "gas": "gas", "minutes": "min"}, y, "mid")
	for i in _state.legs.size():
		var leg: Dictionary = _state.legs[i]
		var tint := "mid" if leg.done else "bright"
		y += ROW
		_write("%d %s" % [i + 1, ShipState.MAP.place_name(leg.to)], Vector2(LEFT, y), COLUMNS.notes - LEFT, TEXT, tint)
		if leg.done:
			_write("done", Vector2(COLUMNS.parsecs, y), RIGHT - COLUMNS.parsecs, TEXT, tint, HORIZONTAL_ALIGNMENT_RIGHT)
			continue
		if leg.fuel:
			_draw_drop(Vector2(COLUMNS.notes + 6, y + 14))
		if leg.rocks:
			_draw_rock(Vector2(COLUMNS.notes + 22, y + 12), 5.0)
			_draw_rock(Vector2(COLUMNS.notes + 31, y + 17), 5.0)
		_draw_numbers(leg, y, tint)
	y += ROW + 3.0
	draw_line(Vector2(LEFT, y), Vector2(RIGHT, y), palette.dim, 2.0)
	_write("What's left" if _state.travelling else "Whole trip", Vector2(LEFT, y + 2), 200, TEXT, "bright")
	_draw_numbers(_state.total, y + 2, "bright")


## The three numbers of a row, or their names. -1 is one that can't be told.
func _draw_numbers(row: Dictionary, y: float, tint: String) -> void:
	var ends := {"parsecs": COLUMNS.gas, "gas": COLUMNS.minutes, "minutes": RIGHT}
	for column: String in ends:
		var text := "-" if row[column] is int and row[column] < 0 else str(row[column])
		_write(text, Vector2(COLUMNS[column], y), ends[column] - COLUMNS[column], TEXT, tint, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_status() -> void:
	var width := RIGHT - LEFT
	if not _state.legs.is_empty():
		var reach := _reach_text()
		if _state.reached:
			_write(reach, Vector2(LEFT, 318), width, TEXT, "bright")
		else:
			_write_plate(reach, Vector2(LEFT + 8, 318), width - 8, TEXT)
	var job := "No job on the clip"
	if _state.job != "":
		job = "The job goes to %s" % ShipState.MAP.place_name(_state.job)
	_write(job, Vector2(LEFT, 346), width, TEXT, "mid")
	if _state.travelling:
		return
	if _state.meets == "":
		_write(_state.why.left(1).to_upper() + _state.why.substr(1), Vector2(LEFT, 380), width, TEXT, "mid")
	else:
		_write_plate("Add: %s" % ShipState.MAP.place_name(_state.meets), Vector2(LEFT + 8, 380), width - 8, 26)


func _reach_text() -> String:
	if not _state.runs:
		return "Out of gas" if _state.fuel <= 0 else "Engines off"
	if not _state.reached:
		return "The gas won't reach"
	if _state.stops:
		return "In reach, %d fuel stop%s" % [_state.stops, "" if _state.stops == 1 else "s"]
	return "In reach"


# --- The map -------------------------------------------------------------------------------

func _on_map(at: Vector2) -> Vector2:
	return MAP.get_center() + (at - _focus) * _scale


func _place(id: String) -> Vector2:
	return _on_map(spot_of(id))


func _radius(id: String) -> float:
	return maxf(SPOTS[id][2] * PLACE_SIZE, 7.0) * sqrt(_scale)


func _draw_map() -> void:
	var ship := _ship_spot()
	_scale = ZOOMS[_state.zoom]
	var slack := REACH - REACH * ZOOMS[0] / _scale
	_focus = (ship if _state.travelling else spot_of(_state.route[-1])).clamp(SUN - slack, SUN + slack)
	for ring in RINGS.size():
		var line := PackedVector2Array()
		for i in 73:
			line.append(_on_map(_spot(ring, i * 5.0)))
		draw_polyline(line, palette.shade, 2.0)
	_draw_ball(_on_map(SUN), 18.0 * sqrt(_scale), "mid", "dim")

	for lane in ShipState.MAP.lanes:
		draw_dashed_line(_place(lane.between[0]), _place(lane.between[1]), palette.dim.lerp(palette.mid, 0.3), 2.0, 7.0)
		if lane.rocks:
			_draw_rocks(_place(lane.between[0]), _place(lane.between[1]))
	var gone: float = _state.covered
	for i in _state.legs.size():
		var from := _place(_state.route[i])
		var to := _place(_state.route[i + 1])
		var length: float = ShipState.MAP.lane(_state.route[i], _state.route[i + 1]).parsecs
		var behind := from.lerp(to, clampf(gone / length, 0.0, 1.0))
		draw_line(from, behind, palette.mid, 2.0)
		draw_line(behind, to, palette.bright, 5.0)
		gone -= length
	for id: String in SPOTS:
		_draw_planet(_place(id), _radius(id), SPOTS[id][3])
	if not _state.travelling:
		_draw_heading()
	if _state.job != "":
		draw_arc(_place(_state.job), _radius(_state.job) + 7.0, 0.0, TAU, 40, palette.bright, 3.0)
	var course := 0.0
	if _state.travelling:
		var leg := _leg_now()
		course = (_place(_state.route[leg + 1]) - _place(_state.route[leg])).angle() + PI / 2.0
	_draw_ship(_on_map(ship), course)
	_draw_labels(_on_map(ship))
	_draw_legend()


## The leg the ship is on, from 0.
func _leg_now() -> int:
	for i in _state.legs.size():
		if not _state.legs[i].done:
			return i
	return _state.legs.size() - 1


## Where the ship is on the unzoomed map.
func _ship_spot() -> Vector2:
	var gone: float = _state.covered
	for i in _state.legs.size():
		var length: float = ShipState.MAP.lane(_state.route[i], _state.route[i + 1]).parsecs
		if gone < length:
			return spot_of(_state.route[i]).lerp(spot_of(_state.route[i + 1]), gone / length)
		gone -= length
	return spot_of(_state.route[-1 if _state.travelling else 0])


## The line the wheels swing. It's solid and stops at the place it meets.
func _draw_heading() -> void:
	var from := _place(_state.route[-1])
	if _state.meets != "":
		draw_line(from, _place(_state.meets), palette.bright, 3.0)
		draw_arc(_place(_state.meets), _radius(_state.meets) + 4.0, 0.0, TAU, 40, palette.bright, 2.0)
		return
	var out := Vector2.UP.rotated(deg_to_rad(_state.heading))
	draw_dashed_line(from, from + out * 900.0, palette.bright, 2.0, 12.0)


func _draw_rocks(from: Vector2, to: Vector2) -> void:
	var side := (to - from).normalized().orthogonal()
	for i in 7:
		var off: float = [7.0, -8.0, 2.0][i % 3] * sqrt(_scale)
		_draw_rock(from.lerp(to, 0.26 + i * 0.08) + side * off, 4.0 + i % 3)


func _draw_rock(at: Vector2, radius: float) -> void:
	var corners := PackedVector2Array()
	for i in 6:
		var out: float = radius * [1.0, 0.75, 0.95][i % 3]
		corners.append(at + Vector2.from_angle(TAU * i / 6.0 + radius) * out)
	draw_colored_polygon(corners, palette.mid)


func _draw_ship(at: Vector2, turned: float, radius := 14.0) -> void:
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2(-0.8, 0.75), Vector2(0, -1), Vector2(0.8, 0.75), Vector2(0, 0.35)]:
		corners.append(at + corner.rotated(turned) * radius)
	draw_colored_polygon(corners, palette.bright)
	corners.append(corners[0])
	draw_polyline(corners, palette.back, 2.0)


## A drop, beside the name of a place that fills the tank.
func _draw_drop(at: Vector2) -> void:
	draw_circle(at + Vector2(0, 3), 5.0, palette.bright)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-4.6, 1), at + Vector2(0, -9), at + Vector2(4.6, 1)]), palette.bright)


## A name beside every place in view: below it, or wherever there's room.
func _draw_labels(ship: Vector2) -> void:
	const DROP := 16.0
	var view := Rect2(22, TOP + 4, MAP.end.x - 30, SIZE.y - TOP - MARGIN - 6)
	var taken: Array[Rect2] = [LEGEND, Rect2(ship - Vector2.ONE * 14.0, Vector2.ONE * 28.0)]
	taken.append(Rect2(_on_map(SUN), Vector2.ZERO).grow(14.0 * sqrt(_scale)))
	for id: String in SPOTS:
		taken.append(Rect2(_place(id), Vector2.ZERO).grow(_radius(id)))
	for id: String in SPOTS:
		var at := _place(id)
		if not view.grow(-6.0).has_point(at) or LEGEND.has_point(at):
			continue
		var text := ShipState.MAP.place_name(id)
		var drop := DROP if ShipState.MAP.has_fuel(id) else 0.0
		var size := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL) + Vector2(drop, 0)
		var out := _radius(id) + 5.0
		var best := Rect2()
		var least := INF
		for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var spot := Rect2(at + way * (Vector2(out, out) + size / 2.0) - size / 2.0, size)
			spot.position = spot.position.clamp(view.position, view.end - size)
			var over := 0.0
			for other in taken:
				over += spot.intersection(other).get_area()
			if over < least:
				least = over
				best = spot
		taken.append(best)
		draw_rect(best, Color(palette.back, 0.75))
		if drop:
			_draw_drop(best.position + Vector2(6, size.y / 2.0))
		_write(text, best.position + Vector2(drop, 0), size.x - drop + 1.0, LABEL, "bright")


func _draw_legend() -> void:
	draw_rect(LEGEND, palette.back)
	var at := LEGEND.position + Vector2(12, 0)
	_draw_ship(at + Vector2(0, 14), 0.0, 9.0)
	_draw_drop(at + Vector2(0, 39))
	for offset: Vector2 in [Vector2(-5, 61), Vector2(4, 65)]:
		_draw_rock(at + offset, 5.0)
	for i in 3:
		_write(["You", "Fuel", "Rocks"][i], at + Vector2(16, i * 25.0), 76, LABEL, "mid")
