class_name ChartScreen
extends TubeScreen
## Draws the words on the star chart's glass: what each leg takes, whether the gas reaches,
## the heading and what Add would do. The map itself is ChartProjection, over the glass. In
## an alarm it shows that instead. It decides nothing: StarChart calls show_state() when
## something changes.
##
## tools/chart_test.gd checks that all of the text fits, from every place.

const SIZE := Vector2(1000, 442)
const TOP := 52.0  # Below the header's line.
const TEXT := 26
const SMALL := 22
const ROW := 32.0
## The table: where each column starts, after the leg's name.
const LEFT := MARGIN
const MIDDLE := 610.0  # The line between it and the rest.
const COLUMNS := {"notes": LEFT + 268.0, "parsecs": LEFT + 312.0, "gas": LEFT + 372.0, "minutes": LEFT + 466.0}
const TABLE_END := MIDDLE - 18.0
## What's beside the table.
const ASIDE := MIDDLE + 20.0
const RIGHT := SIZE.x - MARGIN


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
	var third := (SIZE.x - MARGIN * 2.0) / 3.0
	_write("Star chart", Vector2(MARGIN, 16), third, TEXT, "bright")
	_write("Gas %d" % _state.fuel, Vector2(MARGIN + third, 16), third, TEXT, "mid", HORIZONTAL_ALIGNMENT_CENTER)
	_write("On the way" if _state.travelling else "Heading %03d" % _state.heading, Vector2(MARGIN + third * 2.0, 16),
		third, TEXT, "bright", HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(MARGIN, TOP - 3), Vector2(RIGHT, TOP - 3), palette.dim, 2.0)
	draw_line(Vector2(MIDDLE, TOP - 3), Vector2(MIDDLE, SIZE.y - MARGIN), palette.dim, 2.0)
	_draw_legs()
	_draw_status()
	_draw_legend()


# --- The course --------------------------------------------------------------------------

func _draw_legs() -> void:
	var y := TOP + 6.0
	if _state.legs.is_empty():
		_write("No course yet. Look up a heading in the code book, set it on the wheels and press Add.",
			Vector2(LEFT, y), TABLE_END - LEFT, TEXT, "mid")
		return
	_write("Leg to", Vector2(LEFT, y), 200, TEXT, "mid")
	_draw_numbers({"parsecs": "pc", "gas": "gas", "minutes": "min"}, y, "mid")
	for i in _state.legs.size():
		var leg: Dictionary = _state.legs[i]
		var tint := "mid" if leg.done else "bright"
		y += ROW
		_write("%d %s" % [i + 1, ShipState.MAP.place_name(leg.to)], Vector2(LEFT, y), COLUMNS.notes - LEFT, TEXT, tint)
		if leg.done:
			_write("done", Vector2(COLUMNS.parsecs, y), TABLE_END - COLUMNS.parsecs, TEXT, tint, HORIZONTAL_ALIGNMENT_RIGHT)
			continue
		if leg.fuel:
			_draw_drop(Vector2(COLUMNS.notes + 6, y + 17))
		if leg.rocks:
			_draw_rock(Vector2(COLUMNS.notes + 22, y + 14), 5.0)
			_draw_rock(Vector2(COLUMNS.notes + 31, y + 20), 5.0)
		_draw_numbers(leg, y, tint)
	y += ROW + 3.0
	draw_line(Vector2(LEFT, y), Vector2(TABLE_END, y), palette.dim, 2.0)
	_write("What's left" if _state.travelling else "Whole trip", Vector2(LEFT, y + 2), 200, TEXT, "bright")
	_draw_numbers(_state.total, y + 2, "bright")


## The three numbers of a row, or their names. -1 is one that can't be told.
func _draw_numbers(row: Dictionary, y: float, tint: String) -> void:
	var ends := {"parsecs": COLUMNS.gas, "gas": COLUMNS.minutes, "minutes": TABLE_END}
	for column: String in ends:
		var text := "-" if row[column] is int and row[column] < 0 else str(row[column])
		_write(text, Vector2(COLUMNS[column], y), ends[column] - COLUMNS[column], TEXT, tint, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_status() -> void:
	var width := RIGHT - ASIDE
	var y := TOP + 6.0
	if not _state.legs.is_empty():
		var reach := _reach_text()
		if _state.reached:
			_write(reach, Vector2(ASIDE, y), width, TEXT, "bright")
		else:
			_write_plate(reach, Vector2(ASIDE + 8, y), width - 8, TEXT)
	var job := "No job on the clip"
	if _state.job != "":
		job = "The job goes to %s" % ShipState.MAP.place_name(_state.job)
	_write(job, Vector2(ASIDE, y + ROW * 2.0), width, TEXT, "mid")
	if _state.travelling:
		return
	y += ROW * 5.0
	if _state.meets == "":
		_write(_state.why.left(1).to_upper() + _state.why.substr(1), Vector2(ASIDE, y), width, TEXT, "mid")
	else:
		_write_plate("Add: %s" % ShipState.MAP.place_name(_state.meets), Vector2(ASIDE + 8, y), width - 8, 28)


func _reach_text() -> String:
	if not _state.runs:
		return "Out of gas" if _state.fuel <= 0 else "Engines off"
	if not _state.reached:
		return "The gas won't reach"
	if _state.stops:
		return "In reach, %d fuel stop%s" % [_state.stops, "" if _state.stops == 1 else "s"]
	return "In reach"


# --- What the map's symbols mean ------------------------------------------------------------

func _draw_legend() -> void:
	var at := Vector2(LEFT + 12.0, SIZE.y - MARGIN - 28.0)
	for i in 3:
		match i:
			0: _draw_ship(at + Vector2(0, 15), 0.0, 10.0)
			1: _draw_drop(at + Vector2(0, 14))
			2:
				_draw_rock(at + Vector2(-5, 11), 5.0)
				_draw_rock(at + Vector2(4, 18), 5.0)
		_write(["You", "Fuel", "Rocks"][i], at + Vector2(18, 1), 90, SMALL, "mid")
		at.x += 130.0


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


## A drop, for a place that fills the tank.
func _draw_drop(at: Vector2) -> void:
	draw_circle(at + Vector2(0, 3), 5.0, palette.bright)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-4.6, 1), at + Vector2(0, -9), at + Vector2(4.6, 1)]), palette.bright)
