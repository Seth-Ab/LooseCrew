class_name ConsoleScreen
extends TubeScreen
## Draws the bridge console's screen: a header, then the ship's status, the trip, the gas
## and the cabin air, each in a row with its label on the left. In an alarm it's every
## failure and the air instead, in the look of the other screens' alarm. A rock warning
## takes the top line of both. It decides nothing: the console (bridge_console.gd) puts
## the words together and calls show_state() when something changes.
##
## The state has "rocks" (the warning's two parts, or nothing), "warning" (whether the rows
## are yellow), "rows" ([label, value, note] each) and "alarms" ([system, place, fault] each).
## The last row is the cabin air, and the only one an alarm keeps.
##
## tools/rooms_test.gd checks that all of the text fits above the desk.

const SIZE := Vector2(1372, 525)
## What can be written on. The desk hides the screen's foot, and the flight lever its edge.
const AREA := Rect2(36, 20, SIZE.x - 72.0, 436)
const HEADER := 40
const TEXT := 48
## Where the rows start, how far apart they are at most, and where their values start.
const TOP := 84.0
const PITCH := 104.0
const VALUES := 344.0
## The alarm's text, big enough to read from the ladder's platform: "ALARM", the system,
## the place, the fault and the air. With more than one failure the place and the fault
## share a line. When it all doesn't fit, everything shrinks alike.
const ONE := {"alarm": 80, "system": 68, "place": 70, "fault": 44, "air": 72}
const MORE := {"alarm": 66, "system": 50, "place": 50, "air": 62}


func _size() -> Vector2:
	return SIZE


## What the screen says, one part per line, as soon as it's been told: drawing it waits
## for the end of the frame.
func text() -> String:
	if _state.is_empty():
		return ""
	var lines := PackedStringArray()
	if _state.rocks:
		lines.append("  ".join(_state.rocks))
	if _state.alarms:
		for line in _alarm_lines():
			lines.append(line[0])
	else:
		if not _state.rocks:
			lines.append("Ship status")
		for row: Array in _state.rows:
			lines.append(_joined(row))
	return " | ".join(lines)


## A row as one line, for example "To Morrow Yard  5:59 left".
static func _joined(row: Array) -> String:
	return ("%s %s  %s" % row).strip_edges()


func _draw() -> void:
	written.clear()
	draw_rect(Rect2(Vector2.ZERO, SIZE), palette.back)
	if _state.is_empty():
		return
	if _state.alarms:
		_draw_failures()
	else:
		_draw_status()


# --- Nothing failed --------------------------------------------------------------------

func _draw_status() -> void:
	if _state.rocks:
		_draw_rocks()
	else:
		_write("Ship status", AREA.position, AREA.size.x, HEADER, "bright")
		draw_line(Vector2(AREA.position.x, TOP - 10), Vector2(AREA.end.x, TOP - 10), palette.dim, 3.0)
	var pitch: float = minf(PITCH, (AREA.end.y - TOP) / _state.rows.size())
	var tint := "warn" if _state.warning else "bright"
	for i in _state.rows.size():
		var row: Array = _state.rows[i]
		var y: float = TOP + pitch * i
		var from := AREA.position.x
		if row[0]:
			_write(row[0], Vector2(from, y), VALUES - from, TEXT, "warn" if _state.warning else "mid")
			from = VALUES
		_write(row[1], Vector2(from, y), AREA.end.x - from, TEXT, tint)
		if row[2]:
			_write(row[2], Vector2(from, y), AREA.end.x - from, TEXT, tint, HORIZONTAL_ALIGNMENT_RIGHT)


## The countdown, on a yellow band across the top. Returns where the band ends.
func _draw_rocks() -> float:
	var end := AREA.position.y + FONT.get_height(HEADER) + 4.0
	draw_rect(Rect2(0, 0, SIZE.x, end), palette.warn)
	_write(_state.rocks[0], AREA.position, AREA.size.x, HEADER, "back")
	_write(_state.rocks[1], AREA.position, AREA.size.x, HEADER, "back", HORIZONTAL_ALIGNMENT_RIGHT)
	return end


# --- An alarm --------------------------------------------------------------------------

## Every line under the rock warning, and its size.
func _alarm_lines() -> Array[Array]:
	var sizes := ONE if _state.alarms.size() == 1 else MORE
	var lines: Array[Array] = [["ALARM", sizes.alarm]]
	for alarm: Array in _state.alarms:
		lines.append(["%s failed" % alarm[0], sizes.system])
		if sizes == ONE:
			lines.append([alarm[1], sizes.place])
			lines.append([alarm[2].left(1).to_upper() + alarm[2].substr(1), sizes.fault])
		else:
			lines.append(["%s: %s" % [alarm[1], alarm[2]], sizes.place])
	lines.append([_joined(_state.rows[-1]), sizes.air])
	return lines


func _draw_failures() -> void:
	var y: float = _draw_rocks() if _state.rocks else 0.0
	var band := y
	y = maxf(y, AREA.position.y)
	var lines := _alarm_lines()
	var needs := 0.0
	for line in lines:
		needs += FONT.get_height(line[1])
	var k := minf(1.0, (AREA.end.y - y) / needs)
	var gap := (AREA.end.y - y - needs * k) / lines.size()
	for i in lines.size():
		var line: String = lines[i][0]
		var wide := FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
		var row := FONT.get_height(lines[i][1]) * k
		var font_size := floori(minf(lines[i][1] * k, AREA.size.x / wide))
		if i == 0:
			draw_rect(Rect2(0, band, SIZE.x, y + row - band), palette.alarm)
		# A line that's too long for its size is smaller, in the middle of its row.
		_write(line, Vector2(AREA.position.x, y + (row - FONT.get_height(font_size)) / 2.0), AREA.size.x + 1.0,
			font_size, "back" if i == 0 else "alarm", HORIZONTAL_ALIGNMENT_CENTER)
		y += row + gap
