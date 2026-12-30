class_name ChartProjection
extends Node3D
## The star chart's map, a see-through projection that floats over the glass on the port
## wing. It decides nothing: StarChart calls show_state() when something changes, on each
## peer, and it draws that. It has no collision and casts no shadow.
##
## The map is a plane, tilted towards whoever stands at the wing. This node's origin is its
## middle, X goes right, Z towards its near edge and Y out of it. Every place floats on a
## stalk over the spot on the plane where it really is. The heights are only looks: a
## heading is measured on the plane, so the line the wheels swing lies there, and it meets
## a place at the foot of its stalk.
##
## The names are laid out for EYE, so that from there none is over another or over a place.
## tools/chart_test.gd checks that, and tools/rooms_test.gd that the projection hides
## nothing the pilots need.

## Where the middle of the map is on the wing, and how far the plane tilts.
const MIDDLE := Vector3(0, 1.88, -0.68)
const TILT := 0.87
## The eyes of someone standing at the wheels, on the wing.
const EYE := Vector3(0, 1.6, 0.9)
## Half of the plane, an ellipse, in meters, and in the units of TubeScreen's map.
const HALF := Vector2(0.75, 0.585)
const REACH := Vector2(250, 195)
## How much each step of the zoom dial enlarges it.
const ZOOMS: Array[float] = [1.0, 1.5, 2.2, 3.0]
## How high each place floats, in meters: the far ones low, to stay in front of the plane.
const HEIGHTS := {
	"berth": 0.13, "lantern": 0.06, "depot": 0.19, "relay": 0.16,
	"beacon": 0.1, "yard": 0.12, "colony": 0.09, "survey": 0.07,
}
const SUN_HEIGHT := 0.08
## The size of a place, against its size in TubeScreen.SPOTS, and of the smallest ones.
const PLACE_SIZE := 0.55
const SMALLEST := 7.0
## The names' height at the middle of the map, in meters, and in pixels.
const NAME := 0.054
const FONT_SIZE := 40
## Names are this much nearer to the eye than their places, so that fewer lines cross them.
const NEARER := 0.93
const PRISM_SIDES := 4

## Others that show the same map somewhere else: StarChart tells every one in this group.
const COPIES := &"chart_projections"

var palette: Dictionary = TubeScreen.PALETTES.green
## The line the wheels swing, on the plane, from the foot of the course's last place. Both
## ends are the same while there is none.
var line := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
## Where the ship is drawn.
var ship_at := Vector3.ZERO

var _state := {}
var _drawn := []  # What the map, but for the course, was last drawn for.
var _scale := 1.0
var _focus := TubeScreen.SUN
var _solid := [PackedVector3Array(), PackedColorArray()]
var _clear := [PackedVector3Array(), PackedColorArray()]
var _labels := {}

# The view from EYE, in this node's coordinates.
var _eye: Vector3
var _ahead: Vector3
var _right: Vector3
var _up: Vector3
var _far: float

# Shapes one unit in size, which _add() puts in place.
var _prism := PackedVector3Array()
var _ball := PackedVector3Array()
var _ball_colors := {}

var _map := MeshInstance3D.new()
var _course := MeshInstance3D.new()
var _solid_look := ShaderMaterial.new()
var _clear_look := StandardMaterial3D.new()


func _ready() -> void:
	transform = Transform3D(Basis(Vector3.RIGHT, TILT), MIDDLE)
	_eye = transform.affine_inverse() * EYE
	_far = _eye.length()
	_ahead = -_eye / _far
	_right = _ahead.cross(Vector3.UP).normalized()
	_up = _right.cross(_ahead)
	_solid_look.shader = preload("res://scripts/ship/chart_projection.gdshader")
	_clear_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_clear_look.vertex_color_use_as_albedo = true
	_clear_look.vertex_color_is_srgb = true
	_clear_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_clear_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	_clear_look.render_priority = -1  # Behind the names.
	_make_shapes()
	_map.name = "Map"
	_course.name = "Course"
	for part: MeshInstance3D in [_map, _course]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	for id: String in TubeScreen.SPOTS:
		var label := Label3D.new()
		label.name = id.capitalize()
		label.text = ShipState.MAP.place_name(id)
		label.font = TubeScreen.FONT
		label.font_size = FONT_SIZE
		label.outline_size = 0
		label.modulate = palette.bright
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(label)
		_labels[id] = label
	hide()


## Draws what StarChart knows. In an alarm the projection goes out.
func show_state(to: Dictionary) -> void:
	visible = not to.is_empty() and to.alarms.is_empty()
	if not visible:
		return
	_state = to
	var ship := _ship_spot()
	_scale = ZOOMS[_state.zoom]
	_focus = _focus_for(ship if _state.travelling else TubeScreen.spot_of(_state.route[-1]))
	var now := [_scale, _focus, "" if _state.travelling else _state.route[0]]
	if now != _drawn:
		_drawn = now
		_draw_map()
	_draw_course(ship)


## Everything it shows as one line, for logs and tests.
func describe() -> String:
	if not visible:
		return "out"
	return "x%.1f round %.0f, %.0f | %s | course %s, job %s | line %.2f, %.2f to %.2f, %.2f | ship %.2f, %.2f" % [
		_scale, _focus.x, _focus.y, ", ".join(names()), ">".join(_state.route), _state.job,
		line[0].x, line[0].y, line[1].x, line[1].y, ship_at.x, ship_at.z]


## The places it names now, which are the ones on the plane.
func names() -> Array:
	return _labels.keys().filter(func(id: String) -> bool: return _labels[id].visible)


## The foot of a place's stalk, on the plane. X goes right, Y towards the near edge.
func foot_of(id: String) -> Vector2:
	return _on_plane(TubeScreen.spot_of(id))


# --- Where things are ----------------------------------------------------------------

func _on_plane(spot: Vector2) -> Vector2:
	return (spot - _focus) * _scale * HALF / REACH


static func _off_plane(at: Vector2, height := 0.0) -> Vector3:
	return Vector3(at.x, height, at.y)


func _place(id: String) -> Vector3:
	return _off_plane(foot_of(id), HEIGHTS[id])


func _radius(id: String) -> float:
	return maxf(TubeScreen.SPOTS[id][2] * PLACE_SIZE, SMALLEST) * sqrt(_scale) * HALF.x / REACH.x


static func _is_on(at: Vector2) -> bool:
	return (at / HALF).length() <= 1.0


## Zoomed in, the plane never shows more than it does at the first step.
func _focus_for(spot: Vector2) -> Vector2:
	var off := (spot - TubeScreen.SUN) / REACH
	return TubeScreen.SUN + off.limit_length(1.0 - 1.0 / _scale) * REACH


## The leg the ship is on, from 0.
func _leg_now() -> int:
	for i in _state.legs.size():
		if not _state.legs[i].done:
			return i
	return _state.legs.size() - 1


## Where the ship is on TubeScreen's map.
func _ship_spot() -> Vector2:
	var gone: float = _state.covered
	for i in _state.legs.size():
		var length := _parsecs(i)
		if gone < length:
			return TubeScreen.spot_of(_state.route[i]).lerp(TubeScreen.spot_of(_state.route[i + 1]), gone / length)
		gone -= length
	return TubeScreen.spot_of(_state.route[-1 if _state.travelling else 0])


func _parsecs(leg: int) -> float:
	return ShipState.MAP.lane(_state.route[leg], _state.route[leg + 1]).parsecs


## From where to where a line from a to b is over the plane, as parts of it. Zero if it isn't.
static func _over_plane(a: Vector3, b: Vector3) -> Vector2:
	var from := Vector2(a.x, a.z) / HALF
	var way := Vector2(b.x, b.z) / HALF - from
	var square := way.length_squared()
	if square < 0.000001:
		return Vector2.ZERO
	var middle := -from.dot(way) / square
	var inside := middle * middle - (from.length_squared() - 1.0) / square
	if inside <= 0.0:
		return Vector2.ZERO
	return Vector2(clampf(middle - sqrt(inside), 0.0, 1.0), clampf(middle + sqrt(inside), 0.0, 1.0))


# --- The map ---------------------------------------------------------------------------

func _draw_map() -> void:
	_start()
	_draw_plane()
	var sun := _on_plane(TubeScreen.SUN)
	if _is_on(sun):
		_add(_solid, _ball, Transform3D(Basis.from_scale(Vector3.ONE * 0.05 * sqrt(_scale)), _off_plane(sun, SUN_HEIGHT)), _ball_colors.sun)
	for lane in ShipState.MAP.lanes:
		var from := _place(lane.between[0])
		var to := _place(lane.between[1])
		_dashes(from, to, 0.0022, palette.dim.lerp(palette.mid, 0.55), 0.022)
		if lane.rocks:
			_draw_rocks(from, to)
	for id: String in _labels:
		_labels[id].visible = _is_on(foot_of(id))
		if _labels[id].visible:
			_draw_place(id)
	_draw_names()
	_finish(_map)


## Dark glass, so the lines read in front of the bridge's pale walls, and the orbits on it.
func _draw_plane() -> void:
	const SIDES := 64
	var rim: Array[Vector2] = []
	for i in SIDES + 1:
		rim.append(Vector2.from_angle(TAU * i / SIDES) * HALF)
	for i in SIDES:
		for at: Vector2 in [Vector2.ZERO, rim[i], rim[i + 1]]:
			_clear[0].append(_off_plane(at, -0.004))
			_clear[1].append(Color(palette.back, 0.94))
		_ribbon(rim[i], rim[i + 1], 0.006, palette.mid)
	for ring in TubeScreen.RINGS.size():
		var last := _on_plane(TubeScreen._spot(ring, 0.0))
		for i in SIDES:
			var next := _on_plane(TubeScreen._spot(ring, 360.0 * (i + 1) / SIDES))
			if _is_on(last) and _is_on(next):
				_ribbon(last, next, 0.004, palette.dim)
			last = next


func _draw_place(id: String) -> void:
	var at := _place(id)
	var radius := _radius(id)
	_line(_off_plane(foot_of(id)), at, 0.0018, palette.dim.lerp(palette.mid, 0.4))
	_ring(_off_plane(foot_of(id)), Vector3.RIGHT, Vector3.BACK, 0.012, 0.004, palette.mid)
	var kind: String = TubeScreen.SPOTS[id][3]
	_add(_solid, _ball, Transform3D(Basis.from_scale(Vector3.ONE * radius), at), _ball_colors["band" if kind == "band" else "place"])
	if kind == "ring":
		_ring(at, _right, (_up * 0.3 - _ahead).normalized(), radius * 1.75, radius * 0.3, palette.mid)


func _draw_rocks(from: Vector3, to: Vector3) -> void:
	var side := (to - from).cross(Vector3.UP).normalized()
	for i in 7:
		var off: float = [0.022, -0.024, 0.006][i % 3] * sqrt(_scale)
		var at: Vector3 = from.lerp(to, 0.26 + i * 0.08) + side * off + Vector3.UP * [0.0, 0.012, -0.012, 0.006][i % 4]
		if _is_on(Vector2(at.x, at.z)):
			var turned := Basis.from_euler(Vector3(i, i * 2.0, 0)).scaled(Vector3(1.0, 0.75, 0.9) * (0.009 + i % 3 * 0.002))
			_add(_solid, _ball, Transform3D(turned, at), _ball_colors.rock)


# --- The names -----------------------------------------------------------------------

## Where something is as seen from EYE, in meters at the map's middle.
func _seen(at: Vector3) -> Vector2:
	var way := at - _eye
	return Vector2(way.dot(_right), way.dot(_up)) * _far / way.dot(_ahead)


## How big something at a place looks from EYE, against one at the map's middle.
func _looks(id: String) -> float:
	return _far / (_place(id) - _eye).dot(_ahead)


## A name beside every place on the plane: wherever there's most room.
func _draw_names() -> void:
	const DROP := 0.04
	const GAP := 0.012
	const RINGS := 0.042  # Room for what _draw_heading() and the job draw round a place.
	var taken: Array[Rect2] = [Rect2(_seen(_off_plane(_on_plane(TubeScreen.SUN), SUN_HEIGHT)), Vector2.ZERO).grow(0.045 * sqrt(_scale))]
	if not _state.travelling:
		taken.append(Rect2(_seen(_above(_state.route[0])), Vector2.ZERO).grow(0.055))
	var lines: Array[PackedVector2Array] = []
	for id: String in names():
		var high := _radius(id) * _looks(id)
		var wide := high * (1.8 if TubeScreen.SPOTS[id][3] == "ring" else 1.0)
		taken.append(Rect2(_seen(_place(id)), Vector2.ZERO).grow_individual(wide, high, wide, high))
		lines.append(PackedVector2Array([_seen(_place(id)), _seen(_off_plane(foot_of(id)))]))
	for lane in ShipState.MAP.lanes:
		var from := _place(lane.between[0])
		var to := _place(lane.between[1])
		var part := _over_plane(from, to)
		if part.y > part.x:
			lines.append(PackedVector2Array([_seen(from.lerp(to, part.x)), _seen(from.lerp(to, part.y))]))
	for id: String in names():
		var at := _seen(_place(id))
		var drop := DROP if ShipState.MAP.has_fuel(id) else 0.0
		var size := TubeScreen.FONT.get_string_size(_labels[id].text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE) * NAME / FONT_SIZE
		size += Vector2(drop + 0.016, -0.008)
		var out := Vector2.ONE * (_radius(id) + RINGS) * _looks(id)
		if TubeScreen.SPOTS[id][3] == "ring":
			out.x += _radius(id) * _looks(id) * 0.8
		var best := Rect2()
		var least := INF
		for way: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0.7, -1), Vector2(-0.7, -1), Vector2(0.7, 1), Vector2(-0.7, 1)]:
			var spot := Rect2(at + way * (out + size / 2.0) - size / 2.0, size)
			var over := 0.0
			for other in taken:
				over += spot.grow(GAP / 2.0).intersection(other).get_area() * 1000.0
			for other in lines:
				over += 0.3 if _crosses(spot, other) else 0.0
			if over < least:
				least = over
				best = spot
		taken.append(best)
		_put_name(id, best, drop)


static func _crosses(box: Rect2, way: PackedVector2Array) -> bool:
	if box.has_point(way[0]) or box.has_point(way[1]):
		return true
	var ends := [box.position, box.end, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y)]
	return Geometry2D.segment_intersects_segment(way[0], way[1], ends[0], ends[1]) != null \
		or Geometry2D.segment_intersects_segment(way[0], way[1], ends[2], ends[3]) != null


## A name, and its drop of fuel, in this box as seen from EYE.
func _put_name(id: String, box: Rect2, drop: float) -> void:
	var depth := (_place(id) - _eye).dot(_ahead) * NEARER
	var k := depth / _far
	var facing := Basis(_right, _up, -_ahead)
	var spot := func(at: Vector2, nearer := 0.0) -> Vector3:
		return _eye + (_ahead * _far + _right * at.x + _up * at.y) * (k - nearer)
	var corners: Array[Vector3] = []
	for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2(0, 1)]:
		_clear[0].append(spot.call(box.position + box.size * corner))
		_clear[1].append(Color(palette.back, 0.94))
	var label: Label3D = _labels[id]
	label.pixel_size = NAME / FONT_SIZE * k
	label.transform = Transform3D(facing, spot.call(box.get_center() + Vector2(drop / 2.0, 0), 0.002))
	if drop:
		var middle: Vector2 = Vector2(box.position.x + 0.026, box.get_center().y)
		_draw_drop(Transform3D(facing.scaled(Vector3.ONE * k), spot.call(middle, 0.002)))


## A drop, beside the name of a place that fills the tank.
func _draw_drop(at: Transform3D) -> void:
	var rim: Array[Vector3] = [Vector3(0, 0.02, 0)]
	for i in 9:
		var angle := deg_to_rad(20.0 - i * 27.5)
		rim.append(Vector3(cos(angle), sin(angle), 0) * 0.0115 - Vector3(0, 0.005, 0))
	for i in range(1, rim.size() - 1):
		for corner: Vector3 in [rim[0], rim[i], rim[i + 1]]:
			_solid[0].append(at * corner)
			_solid[1].append(palette.bright)


# --- The course ------------------------------------------------------------------------

func _draw_course(ship: Vector2) -> void:
	_start()
	var gone: float = _state.covered
	for i in _state.legs.size():
		var from := _place(_state.route[i])
		var to := _place(_state.route[i + 1])
		var behind := clampf(gone / _parsecs(i), 0.0, 1.0)
		var part := _over_plane(from, to)
		var here := clampf(behind, part.x, part.y)
		if here > part.x:
			_line(from.lerp(to, part.x), from.lerp(to, here), 0.003, palette.mid)
		if here < part.y:
			_line(from.lerp(to, here), from.lerp(to, part.y), 0.0065, palette.bright)
		gone -= _parsecs(i)
	line = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	if _state.travelling:
		var leg := _leg_now()
		var from := _place(_state.route[leg])
		var to := _place(_state.route[leg + 1])
		var whole := foot_of(_state.route[leg]).distance_to(foot_of(_state.route[leg + 1]))
		var at := from.lerp(to, foot_of(_state.route[leg]).distance_to(_on_plane(ship)) / whole)
		_draw_ship(at + Vector3.UP * 0.03, to - from)
	else:
		_draw_heading()
		_draw_ship(_above(_state.route[0]), Vector3.FORWARD)
	if _state.job != "" and _is_on(foot_of(_state.job)):
		_ring(_place(_state.job), _right, _up, _radius(_state.job) + 0.026, 0.007, palette.bright)
	_finish(_course)


## Where the ship floats while it's at a place.
func _above(id: String) -> Vector3:
	return _place(id) + Vector3.UP * (_radius(id) + 0.06)


## The line the wheels swing. It's solid and stops at the place it meets.
func _draw_heading() -> void:
	var last: String = _state.route[-1]
	var from := foot_of(last)
	# Over the place's own thin stalk (_draw_place()), so thick enough not to flicker with it.
	_line(_off_plane(from), _place(last), 0.0049, palette.bright)
	if _state.meets != "":
		line = PackedVector2Array([from, foot_of(_state.meets)])
		var part := _over_plane(_off_plane(line[0]), _off_plane(line[1]))
		_line(_off_plane(line[0].lerp(line[1], part.x)), _off_plane(line[0].lerp(line[1], part.y)), 0.0045, palette.bright)
		if _is_on(line[1]):
			_line(_off_plane(line[1]), _place(_state.meets), 0.0049, palette.bright)
			_ring(_place(_state.meets), _right, _up, _radius(_state.meets) + 0.014, 0.005, palette.bright)
		return
	var out := Vector2.UP.rotated(deg_to_rad(_state.heading))
	var way := _off_plane(out * HALF.x * 3.0)
	line = PackedVector2Array([from, from + out * HALF.x * 3.0 * _over_plane(_off_plane(from), _off_plane(from) + way).y])
	_dashes(_off_plane(line[0]), _off_plane(line[1]), 0.0035, palette.bright, 0.035)


func _draw_ship(at: Vector3, way: Vector3) -> void:
	const SIZE := 0.05
	ship_at = at
	if not _is_on(Vector2(at.x, at.z) * 0.98):
		return
	var turned := Basis.looking_at(way, -_ahead)  # Its top to the eye, so that it reads as an arrow.
	var nose := Vector3(0, 0, -1.2)
	var top := Vector3(0, 0.45, 0.35)
	var tail := Vector3(0, 0, 0.4)
	for side: float in [-1.0, 1.0]:
		var wing := Vector3(side * 0.85, 0, 0.85)
		for face: Array in [[nose, wing, top, "bright"], [top, wing, tail, "mid"], [nose, tail, wing, "mid"]]:
			for i in 3:
				_solid[0].append(at + turned * (face[i] as Vector3) * SIZE)
				_solid[1].append(palette[face[3]])


# --- Shapes ------------------------------------------------------------------------------

func _start() -> void:
	for part: Array in [_solid, _clear]:
		part[0] = PackedVector3Array()
		part[1] = PackedColorArray()


func _finish(on: MeshInstance3D) -> void:
	var mesh := ArrayMesh.new()
	for part: Array in [_solid, _clear]:
		if part[0].is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = part[0]
		arrays[Mesh.ARRAY_COLOR] = part[1]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _solid_look if is_same(part, _solid) else _clear_look)
	on.mesh = mesh


## Puts a ready shape in place. The engine moves the points, so this is quick.
func _add(to: Array, shape: PackedVector3Array, place: Transform3D, colors: PackedColorArray) -> void:
	to[0].append_array(place * shape)
	to[1].append_array(colors)


func _line(from: Vector3, to: Vector3, radius: float, tint: Color) -> void:
	var way := to - from
	if way.length() < 0.0005:
		return
	var side := way.cross(Vector3.UP if absf(way.normalized().y) < 0.9 else Vector3.RIGHT).normalized() * radius
	var colors := PackedColorArray()
	colors.resize(_prism.size())
	colors.fill(tint)
	_add(_solid, _prism, Transform3D(Basis(side, way, side.cross(way.normalized())), from), colors)


## A dashed line, as far as it's over the plane.
func _dashes(from: Vector3, to: Vector3, radius: float, tint: Color, dash: float) -> void:
	var part := _over_plane(from, to)
	var length := from.distance_to(to)
	var along := part.x * length
	while along < part.y * length:
		_line(from.lerp(to, along / length), from.lerp(to, minf(along + dash * 0.55, part.y * length) / length), radius, tint)
		along += dash


## A flat strip on the plane.
func _ribbon(from: Vector2, to: Vector2, width: float, tint: Color) -> void:
	var side := (to - from).normalized().orthogonal() * width / 2.0
	for at: Vector2 in [from - side, from + side, to + side, from - side, to + side, to - side]:
		_solid[0].append(_off_plane(at))
		_solid[1].append(tint)


## A flat ring round a point, in the plane of x and y.
func _ring(at: Vector3, x: Vector3, y: Vector3, radius: float, width: float, tint: Color) -> void:
	const SIDES := 28
	for i in SIDES:
		var a := x * cos(TAU * i / SIDES) + y * sin(TAU * i / SIDES)
		var b := x * cos(TAU * (i + 1) / SIDES) + y * sin(TAU * (i + 1) / SIDES)
		var inner := radius - width / 2.0
		var outer := radius + width / 2.0
		for corner: Vector3 in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
			_solid[0].append(at + corner)
			_solid[1].append(tint)


func _make_shapes() -> void:
	const ROWS := 10
	const SIDES := 18
	for i in PRISM_SIDES:
		var a := Vector2.from_angle(TAU * i / PRISM_SIDES)
		var b := Vector2.from_angle(TAU * (i + 1) / PRISM_SIDES)
		for corner: Vector3 in [Vector3(a.x, 0, a.y), Vector3(a.x, 1, a.y), Vector3(b.x, 1, b.y),
				Vector3(a.x, 0, a.y), Vector3(b.x, 1, b.y), Vector3(b.x, 0, b.y)]:
			_prism.append(corner)
	for j in ROWS:
		for i in SIDES:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var down := PI * (j + step.y) / ROWS
				var round_ := TAU * (i + step.x) / SIDES
				_ball.append(Vector3(sin(down) * cos(round_), cos(down), sin(down) * sin(round_)))
	# Lit from the upper left, as TubeScreen's planets are.
	var away := (_right * 0.6 - _up * 0.65 + _ahead * 0.45).normalized()
	for kind: Array in [["place", "bright", "shade"], ["band", "bright", "shade"], ["sun", "mid", "dim"], ["rock", "mid", "dim"]]:
		var colors := PackedColorArray()
		for i in _ball.size():
			var tint: Color = palette[kind[1]].lerp(palette[kind[2]], clampf(_ball[i].dot(away) * 0.55 + 0.35, 0.0, 1.0))
			var row := floori(i / 6.0 / SIDES)
			if kind[0] == "band" and row in [3, 6]:
				tint = tint.lerp(palette.back, 0.45)
			colors.append(tint)
		_ball_colors[kind[0]] = colors
