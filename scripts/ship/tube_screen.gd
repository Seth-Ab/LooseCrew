class_name TubeScreen
extends Control
## What the ship's green tube screens share: the look, the places on the map, and text
## that can be checked. ContractScreen is the contract terminal's, ChartScreen the star
## chart's and ConsoleScreen the bridge console's. A screen decides nothing: whoever owns it calls show_state() when something
## changes, and it draws that.
##
## Every color comes from `palette`, so another tube color is another entry in
## PALETTES. Text goes through _write(), which notes where it went in `written`, so
## tests can check that all of it fits.

## Nothing is written closer than this to the edge, where the glass curves.
const MARGIN := 26.0
const PALETTES := {
	"green": {
		"bright": Color("#8dffb9"), "mid": Color("#6bdc9e"), "dim": Color("#1f6640"),
		"shade": Color("#0e3a24"), "back": Color("#06150d"), "alarm": Color("#ff6b57"), "warn": Color("#ffc94d"),
	},
}
const FONT := preload("res://assets/fonts/source_code_pro/SourceCodePro-Bold.ttf")

## The map: the sun, how flat the rings look, and each ring's half width.
const SUN := Vector2(252, 380)
const TILT := 0.78
const RINGS: Array[float] = [62.0, 104.0, 148.0, 192.0, 232.0]
## Every place on the star map (StarMap): its ring, the angle round it in degrees, its
## size, and "band" or "ring" for the ones that aren't plain.
const SPOTS := {
	"berth": [1, 215.0, 9.0, ""],
	"lantern": [4, 305.0, 9.0, ""],
	"depot": [1, 48.0, 20.0, ""],
	"relay": [2, 152.0, 15.0, ""],
	"beacon": [2, 280.0, 10.0, ""],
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


## How big the picture is. Each screen has its own.
func _size() -> Vector2:
	return Vector2.ZERO


## A tube's face: flat round the edge, and bulging in the middle by `bulge`.
static func make_glass(size: Vector2, bulge: float) -> Mesh:
	const STEPS := Vector2i(20, 14)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in STEPS.y + 1:
		for i in STEPS.x + 1:
			var uv := Vector2(i, j) / Vector2(STEPS)
			var from_middle := uv * 2.0 - Vector2.ONE
			var out := (1.0 - from_middle.x ** 2) * (1.0 - from_middle.y ** 2)
			tool.set_uv(uv)
			tool.add_vertex(Vector3(from_middle.x * size.x / 2.0, -from_middle.y * size.y / 2.0, sqrt(out) * bulge))
	var row := STEPS.x + 1
	for j in STEPS.y:
		for i in STEPS.x:
			var a := j * row + i
			for index: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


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
	written.append([text, Rect2(from, filled), Rect2(at, Vector2(width, _size().y - MARGIN - at.y))])
	draw_multiline_string(FONT, at + Vector2(0, FONT.get_ascent(font_size)), text, align, width, font_size, -1, palette[tint])
	return at.y + filled.y


## Dark text on a filled plate. Returns the plate's right edge.
func _write_plate(text: String, at: Vector2, width: float, font_size := 26, tint := "bright") -> float:
	var filled := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_rect(Rect2(at - Vector2(8, 0), filled + Vector2(16, 0)), palette[tint])
	_write(text, at, width, font_size, "back")
	return at.x + filled.x + 8.0


# --- The map -------------------------------------------------------------------------------

## Where a place is on the map.
static func spot_of(place: String) -> Vector2:
	return _spot(SPOTS[place][0], SPOTS[place][1])


static func _spot(ring: int, degrees: float) -> Vector2:
	return SUN + Vector2.from_angle(deg_to_rad(degrees)) * RINGS[ring] * Vector2(1.0, TILT)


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


# --- Alarm ------------------------------------------------------------------------------------

## Up to three failures fit. The bridge console has the whole list. `footer` says what
## can't be done meanwhile. It's laid out for the terminal's screen, and shrinks to a lower one.
func _draw_alarm(footer: String) -> void:
	var width := _size().x - MARGIN * 2.0
	var k := _size().y / 704.0
	draw_rect(Rect2(0, 0, _size().x, 150 * k), palette.alarm)
	_write("ALARM", Vector2(MARGIN, maxf(22 * k, 16.0)), width, roundi(84 * k), "back", HORIZONTAL_ALIGNMENT_CENTER)
	var y := 176.0 * k
	for alarm: Array in _state.alarms.slice(0, 3):
		y = _write("%s failed" % alarm[0], Vector2(MARGIN, y), width, roundi(44 * k), "alarm", HORIZONTAL_ALIGNMENT_CENTER)
		y = _write("%s: %s" % [alarm[1], alarm[2]], Vector2(MARGIN, y), width, roundi(38 * k), "alarm", HORIZONTAL_ALIGNMENT_CENTER) + 16.0 * k
	var foot := minf(630 * k, _size().y - MARGIN - FONT.get_height(roundi(34 * k)))
	_write(footer, Vector2(MARGIN, foot), width, roundi(34 * k), "alarm", HORIZONTAL_ALIGNMENT_CENTER)
