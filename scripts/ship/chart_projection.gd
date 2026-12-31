class_name ChartProjection
extends Node3D
## The star chart's map, a see-through holographic projection of additive light that floats
## over the projector or the port wing. Planets appear as glowing see-through 3D globes with
## bright Fresnel rims and fine scan lines, orbits and lanes as thin cyan lines of light, the
## ship as a miniature 3D hologram of the real Jerry-Rig hull, and the plotted course in warm
## glowing yellow. No dark plate sits behind it. It decides nothing: StarChart calls
## show_state() when something changes, on each peer. No collision, casts no shadow.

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

## Holographic light palette (hologram-1.png & hologram-2.png): pale cyan Fresnel globes/hull,
## thin cyan orbits & lanes, warm yellow plotted course, crisp readable outlined names.
const HOLO := {
	"rim": Color(0.44, 0.96, 1.0, 0.82),
	"orbit": Color(0.28, 0.90, 1.0, 0.58),
	"lane": Color(0.22, 0.78, 0.96, 0.38),
	"stalk": Color(0.28, 0.86, 0.98, 0.44),
	"globe": Color(0.56, 0.96, 1.0, 0.92),
	"globe_band": Color(0.32, 0.78, 0.92, 0.72),
	"sun": Color(0.92, 0.98, 0.76, 0.94),
	"rock": Color(0.48, 0.88, 0.96, 0.72),
	"hull": Color(0.68, 0.98, 1.0, 0.95),
	"hull_accent": Color(1.0, 0.90, 0.50, 0.95),
	"course": Color(1.0, 0.84, 0.28, 1.0),
	"course_done": Color(1.0, 0.74, 0.24, 0.55),
	"node": Color(1.0, 0.90, 0.45, 0.95),
	"heading": Color(1.0, 0.88, 0.36, 0.95),
	"halo": Color(0.35, 0.94, 1.0, 0.32),
	"spark": Color(0.68, 0.98, 1.0, 0.75),
	"label": Color(0.86, 1.0, 0.98, 1.0),
	"outline": Color(0.01, 0.08, 0.11, 0.88),
}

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
# [verts, normals, uvs, colors]
var _solid := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray()]
var _glow := [PackedVector3Array(), PackedColorArray()]
var _labels := {}

# The view from EYE, in this node's coordinates.
var _eye: Vector3
var _ahead: Vector3
var _right: Vector3
var _up: Vector3
var _far: float

# Unit shapes with smooth normals.
var _prism := PackedVector3Array()
var _prism_norms := PackedVector3Array()
var _ball := PackedVector3Array()
var _ball_norms := PackedVector3Array()
var _ball_colors := {}
var _hull_verts := PackedVector3Array()
var _hull_norms := PackedVector3Array()
var _hull_colors := PackedColorArray()

var _map := MeshInstance3D.new()
var _course := MeshInstance3D.new()
var _solid_look := ShaderMaterial.new()
var _glow_look := StandardMaterial3D.new()


func _ready() -> void:
	transform = Transform3D(Basis(Vector3.RIGHT, TILT), MIDDLE)
	_eye = transform.affine_inverse() * EYE
	_far = _eye.length()
	_ahead = -_eye / _far
	_right = _ahead.cross(Vector3.UP).normalized()
	_up = _right.cross(_ahead)
	_solid_look.shader = preload("res://scripts/ship/chart_projection.gdshader")
	_glow_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_look.vertex_color_use_as_albedo = true
	_glow_look.vertex_color_is_srgb = true
	_glow_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_look.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_glow_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow_look.render_priority = -1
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
		label.outline_size = 11
		label.outline_modulate = HOLO.outline
		label.modulate = HOLO.label
		label.render_priority = 2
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
	_draw_ambient_stars()
	var sun := _on_plane(TubeScreen.SUN)
	if _is_on(sun):
		var sun_at := _off_plane(sun, SUN_HEIGHT)
		var sun_r := 0.048 * sqrt(_scale)
		_add_3d(_ball, _ball_norms, Transform3D(Basis.from_scale(Vector3.ONE * sun_r), sun_at), _ball_colors.sun)
		_glow_disc(sun_at, sun_r * 2.0, Color(0.85, 0.98, 0.80, 0.28))
		_ring(_off_plane(sun), Vector3.RIGHT, Vector3.BACK, sun_r * 1.45, 0.003, HOLO.orbit)
	for lane in ShipState.MAP.lanes:
		var from := _place(lane.between[0])
		var to := _place(lane.between[1])
		_dashes(from, to, 0.0018, HOLO.lane, 0.024)
		if lane.rocks:
			_draw_rocks(from, to)
	for id: String in _labels:
		_labels[id].visible = _is_on(foot_of(id))
		if _labels[id].visible:
			_draw_place(id)
	_draw_names()
	_finish(_map)


## Thin glowing cyan orbit rings and outer ellipse boundary in open air (no dark plate).
func _draw_plane() -> void:
	const SIDES := 72
	var rim: Array[Vector2] = []
	for i in SIDES + 1:
		rim.append(Vector2.from_angle(TAU * i / SIDES) * HALF)
	for i in SIDES:
		_ribbon(rim[i], rim[i + 1], 0.0048, HOLO.rim)
		_ribbon(rim[i] * 0.976, rim[i + 1] * 0.976, 0.0020, HOLO.orbit)
	for k in 12:
		var dir := Vector2.from_angle(TAU * k / 12.0)
		var outer := dir * HALF
		var inner := dir * HALF * (0.945 if k % 3 == 0 else 0.968)
		_ribbon(inner, outer, 0.0032, HOLO.rim)
	for ring in TubeScreen.RINGS.size():
		var last := _on_plane(TubeScreen._spot(ring, 0.0))
		for i in SIDES:
			var next := _on_plane(TubeScreen._spot(ring, 360.0 * (i + 1) / SIDES))
			if _is_on(last) and _is_on(next):
				_ribbon(last, next, 0.0032, HOLO.orbit)
			last = next


## Small bright cyan specks/stars scattered lightly inside the hologram volume.
func _draw_ambient_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 407
	for i in 22:
		var angle := rng.randf() * TAU
		var dist := sqrt(rng.randf()) * 0.92
		var p := Vector2(cos(angle), sin(angle)) * HALF * dist
		if not _is_on(p):
			continue
		var h := rng.randf_range(0.015, 0.19)
		var at := _off_plane(p, h)
		var r := rng.randf_range(0.004, 0.009)
		_glow_disc(at, r * 2.4, Color(0.45, 0.98, 1.0, rng.randf_range(0.18, 0.34)))
		_glow_disc(at, r, HOLO.spark)


## Each place is a glowing see-through 3D globe with Fresnel rim glow and scan lines.
func _draw_place(id: String) -> void:
	var at := _place(id)
	var radius := _radius(id)
	_line(_off_plane(foot_of(id)), at, 0.0015, HOLO.stalk)
	_ring(_off_plane(foot_of(id)), Vector3.RIGHT, Vector3.BACK, 0.013, 0.003, HOLO.rim)
	var kind: String = TubeScreen.SPOTS[id][3]
	_add_3d(_ball, _ball_norms, Transform3D(Basis.from_scale(Vector3.ONE * radius), at), _ball_colors["band" if kind == "band" else "place"])
	_glow_disc(at, radius * 1.65, HOLO.halo)
	if kind == "ring":
		_ring(at, _right, (_up * 0.3 - _ahead).normalized(), radius * 1.80, radius * 0.22, HOLO.rim)
		_ring(at, _right, (_up * 0.3 - _ahead).normalized(), radius * 1.48, radius * 0.09, HOLO.orbit)


func _draw_rocks(from: Vector3, to: Vector3) -> void:
	var side := (to - from).cross(Vector3.UP).normalized()
	for i in 7:
		var off: float = [0.022, -0.024, 0.006][i % 3] * sqrt(_scale)
		var at: Vector3 = from.lerp(to, 0.26 + i * 0.08) + side * off + Vector3.UP * [0.0, 0.012, -0.012, 0.006][i % 4]
		if _is_on(Vector2(at.x, at.z)):
			var turned := Basis.from_euler(Vector3(i, i * 2.0, 0)).scaled(Vector3(1.0, 0.75, 0.9) * (0.008 + i % 3 * 0.002))
			_add_3d(_ball, _ball_norms, Transform3D(turned, at), _ball_colors.rock)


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
	const GAP := 0.015
	const RINGS := 0.042
	var taken: Array[Rect2] = [Rect2(_seen(_off_plane(_on_plane(TubeScreen.SUN), SUN_HEIGHT)), Vector2.ZERO).grow(0.05 * sqrt(_scale))]
	if not _state.travelling:
		taken.append(Rect2(_seen(_above(_state.route[0])), Vector2.ZERO).grow(0.06))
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


## A name, and its drop of fuel, floating cleanly in open air with no dark plate behind it.
func _put_name(id: String, box: Rect2, drop: float) -> void:
	var depth := (_place(id) - _eye).dot(_ahead) * NEARER
	var k := depth / _far
	var facing := Basis(_right, _up, -_ahead)
	var spot := func(at: Vector2, nearer := 0.0) -> Vector3:
		return _eye + (_ahead * _far + _right * at.x + _up * at.y) * (k - nearer)
	var label: Label3D = _labels[id]
	label.pixel_size = NAME / FONT_SIZE * k
	label.transform = Transform3D(facing, spot.call(box.get_center() + Vector2(drop / 2.0, 0), 0.002))
	if drop:
		var middle: Vector2 = Vector2(box.position.x + 0.026, box.get_center().y)
		_draw_drop(Transform3D(facing.scaled(Vector3.ONE * k), spot.call(middle, 0.002)))


## A glowing gold drop beside the name of a place that fills the tank.
func _draw_drop(at: Transform3D) -> void:
	var rim: Array[Vector3] = [Vector3(0, 0.02, 0)]
	for i in 9:
		var angle := deg_to_rad(20.0 - i * 27.5)
		rim.append(Vector3(cos(angle), sin(angle), 0) * 0.0115 - Vector3(0, 0.005, 0))
	for i in range(1, rim.size() - 1):
		for corner: Vector3 in [rim[0], rim[i], rim[i + 1]]:
			_append_line_vert(at * corner, HOLO.course)


# --- The course & 3D ship hull hologram ------------------------------------------------

## Plotted course in warm glowing yellow as a line with bright Fresnel waypoint globes/rings.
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
			_line(from.lerp(to, part.x), from.lerp(to, here), 0.0032, HOLO.course_done)
		if here < part.y:
			_line(from.lerp(to, here), from.lerp(to, part.y), 0.0068, HOLO.course)
		gone -= _parsecs(i)
	if _state.route.size() > 1:
		for stop_id: String in _state.route:
			if _is_on(foot_of(stop_id)):
				var at := _place(stop_id)
				var r := _radius(stop_id) * 1.18
				_ring(at, _right, _up, r + 0.008, 0.005, HOLO.course)
				_glow_disc(at, r * 2.2, Color(1.0, 0.84, 0.30, 0.45))
	line = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	if _state.travelling:
		var leg := _leg_now()
		var from := _place(_state.route[leg])
		var to := _place(_state.route[leg + 1])
		var whole := foot_of(_state.route[leg]).distance_to(foot_of(_state.route[leg + 1]))
		var at := from.lerp(to, foot_of(_state.route[leg]).distance_to(_on_plane(ship)) / whole)
		_draw_ship(at + Vector3.UP * 0.036, to - from)
	else:
		_draw_heading()
		_draw_ship(_above(_state.route[0]), Vector3.FORWARD)
	if _state.job != "" and _is_on(foot_of(_state.job)):
		_ring(_place(_state.job), _right, _up, _radius(_state.job) + 0.028, 0.007, HOLO.course)
		_glow_disc(_place(_state.job), _radius(_state.job) * 2.4, Color(1.0, 0.84, 0.30, 0.38))
	_finish(_course)


## Where the ship floats while it's at a place.
func _above(id: String) -> Vector3:
	return _place(id) + Vector3.UP * (_radius(id) + 0.065)


## The line the wheels swing. Warm yellow, solid to the place it meets.
func _draw_heading() -> void:
	var last: String = _state.route[-1]
	var from := foot_of(last)
	_line(_off_plane(from), _place(last), 0.0049, HOLO.heading)
	if _is_on(from):
		_glow_disc(_place(last), 0.026, Color(1.0, 0.86, 0.36, 0.42))
	if _state.meets != "":
		line = PackedVector2Array([from, foot_of(_state.meets)])
		var part := _over_plane(_off_plane(line[0]), _off_plane(line[1]))
		_line(_off_plane(line[0].lerp(line[1], part.x)), _off_plane(line[0].lerp(line[1], part.y)), 0.0048, HOLO.heading)
		if _is_on(line[1]):
			_line(_off_plane(line[1]), _place(_state.meets), 0.0049, HOLO.heading)
			_ring(_place(_state.meets), _right, _up, _radius(_state.meets) + 0.015, 0.0055, HOLO.heading)
		return
	var out := Vector2.UP.rotated(deg_to_rad(_state.heading))
	var way := _off_plane(out * HALF.x * 3.0)
	line = PackedVector2Array([from, from + out * HALF.x * 3.0 * _over_plane(_off_plane(from), _off_plane(from) + way).y])
	_dashes(_off_plane(line[0]), _off_plane(line[1]), 0.0036, HOLO.heading, 0.035)


## Miniature 3D hologram of the real Jerry-Rig v2 hull (bow, blisters, four rear drive bells).
func _draw_ship(at: Vector3, way: Vector3) -> void:
	const SCALE := 0.122
	ship_at = at
	if not _is_on(Vector2(at.x, at.z) * 0.96):
		return
	var dir := way.normalized() if way.length_squared() > 0.0001 else Vector3.FORWARD
	var up_hint := -_ahead if absf(dir.dot(-_ahead)) < 0.95 else Vector3.UP
	var turned := Basis.looking_at(dir, up_hint)
	var place := Transform3D(turned.scaled(Vector3.ONE * SCALE), at)
	_add_3d(_hull_verts, _hull_norms, place, _hull_colors)
	_glow_disc(at, 0.048, Color(0.55, 0.98, 1.0, 0.34))


# --- Shapes ------------------------------------------------------------------------------

func _start() -> void:
	for i in 4:
		_solid[i] = PackedVector3Array() if i < 2 else (PackedVector2Array() if i == 2 else PackedColorArray())
	_glow[0] = PackedVector3Array()
	_glow[1] = PackedColorArray()


func _finish(on: MeshInstance3D) -> void:
	var mesh := ArrayMesh.new()
	if not _solid[0].is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _solid[0]
		arrays[Mesh.ARRAY_NORMAL] = _solid[1]
		arrays[Mesh.ARRAY_TEX_UV] = _solid[2]
		arrays[Mesh.ARRAY_COLOR] = _solid[3]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _solid_look)
	if not _glow[0].is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _glow[0]
		arrays[Mesh.ARRAY_COLOR] = _glow[1]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _glow_look)
	on.mesh = mesh


func _append_line_vert(v: Vector3, tint: Color) -> void:
	_solid[0].append(v)
	_solid[1].append(Vector3.UP)
	_solid[2].append(Vector2(0.0, 0.0))
	_solid[3].append(tint)


## Adds a 3D holographic shape (Fresnel rim + scan lines: UV.x = 1.0) with rotated normals.
func _add_3d(shape: PackedVector3Array, norms: PackedVector3Array, place: Transform3D, colors: PackedColorArray) -> void:
	var n_basis := place.basis.orthonormalized()
	var count := shape.size()
	var uvs := PackedVector2Array()
	uvs.resize(count)
	uvs.fill(Vector2(1.0, 0.0))
	_solid[0].append_array(place * shape)
	for n in norms:
		_solid[1].append(n_basis * n)
	_solid[2].append_array(uvs)
	_solid[3].append_array(colors)


## Soft additive halo disc facing EYE, fading smoothly to zero at its rim.
func _glow_disc(at: Vector3, radius: float, tint: Color) -> void:
	const SIDES := 12
	var edge := Color(tint.r, tint.g, tint.b, 0.0)
	for i in SIDES:
		var a0 := TAU * i / SIDES
		var a1 := TAU * (i + 1) / SIDES
		var p0 := at + (_right * cos(a0) + _up * sin(a0)) * radius
		var p1 := at + (_right * cos(a1) + _up * sin(a1)) * radius
		_glow[0].append_array([at, p0, p1])
		_glow[1].append_array([tint, edge, edge])


func _line(from: Vector3, to: Vector3, radius: float, tint: Color) -> void:
	var way := to - from
	if way.length() < 0.0005:
		return
	var side := way.cross(Vector3.UP if absf(way.normalized().y) < 0.9 else Vector3.RIGHT).normalized() * radius
	var place := Transform3D(Basis(side, way, side.cross(way.normalized())), from)
	var count := _prism.size()
	var uvs := PackedVector2Array()
	uvs.resize(count)
	uvs.fill(Vector2(0.0, 0.0))
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(tint)
	_solid[0].append_array(place * _prism)
	_solid[1].append_array(_prism_norms)
	_solid[2].append_array(uvs)
	_solid[3].append_array(colors)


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
		_append_line_vert(_off_plane(at), tint)


## A flat ring round a point, in the plane of x and y.
func _ring(at: Vector3, x: Vector3, y: Vector3, radius: float, width: float, tint: Color) -> void:
	const SIDES := 28
	for i in SIDES:
		var a := x * cos(TAU * i / SIDES) + y * sin(TAU * i / SIDES)
		var b := x * cos(TAU * (i + 1) / SIDES) + y * sin(TAU * (i + 1) / SIDES)
		var inner := radius - width / 2.0
		var outer := radius + width / 2.0
		for corner: Vector3 in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
			_append_line_vert(at + corner, tint)


func _make_shapes() -> void:
	const ROWS := 12
	const SIDES := 22
	for i in PRISM_SIDES:
		var a := Vector2.from_angle(TAU * i / PRISM_SIDES)
		var b := Vector2.from_angle(TAU * (i + 1) / PRISM_SIDES)
		var na := Vector3(a.x, 0, a.y)
		var nb := Vector3(b.x, 0, b.y)
		_prism.append_array([Vector3(a.x, 0, a.y), Vector3(a.x, 1, a.y), Vector3(b.x, 1, b.y),
				Vector3(a.x, 0, a.y), Vector3(b.x, 1, b.y), Vector3(b.x, 0, b.y)])
		_prism_norms.append_array([na, na, nb, na, nb, nb])
	for j in ROWS:
		for i in SIDES:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var down := PI * (j + step.y) / ROWS
				var round_ := TAU * (i + step.x) / SIDES
				var pt := Vector3(sin(down) * cos(round_), cos(down), sin(down) * sin(round_))
				_ball.append(pt)
				_ball_norms.append(pt)
	for kind: String in ["place", "band", "sun", "rock"]:
		var colors := PackedColorArray()
		for i in _ball.size():
			var base: Color = HOLO.sun if kind == "sun" else (HOLO.rock if kind == "rock" else HOLO.globe)
			var row := floori(i / 6.0 / SIDES)
			if kind == "band" and row in [4, 7]:
				base = HOLO.globe_band
			colors.append(base)
		_ball_colors[kind] = colors
	_make_ship_hull()


## Builds a miniature 3D model of the real Jerry-Rig v2 hull (normalized to ~1.0 unit long,
## bow along -Z, +Y up): lofted superellipse fuselage, twin gun blisters, and 4 stern thrusters.
func _make_ship_hull() -> void:
	# [z, half_w, low_y, high_y] derived directly from layout.py HULL_SHAPE, normalized ~1 unit long.
	var stations: Array = [
		[-0.56, 0.03, -0.02, 0.04],
		[-0.52, 0.10, -0.06, 0.09],
		[-0.44, 0.17, -0.10, 0.14],
		[-0.32, 0.23, -0.13, 0.18],
		[-0.14, 0.27, -0.15, 0.20],
		[0.18, 0.27, -0.15, 0.20],
		[0.34, 0.24, -0.13, 0.19],
		[0.48, 0.19, -0.10, 0.16],
		[0.54, 0.15, -0.08, 0.13],
	]
	const RING := 14
	var rings: Array = []
	for s: Array in stations:
		var z: float = s[0]
		var hw: float = s[1]
		var mid_y: float = (s[2] + s[3]) * 0.5
		var hy: float = (s[3] - s[2]) * 0.5
		var pts := PackedVector3Array()
		for i in RING:
			var a := TAU * i / RING
			var ca := cos(a)
			var sa := sin(a)
			# Rounded box-like superellipse section (n ≈ 3).
			var sx := signf(ca) * pow(absf(ca), 0.72) * hw
			var sy := mid_y + signf(sa) * pow(absf(sa), 0.72) * hy
			pts.append(Vector3(sx, sy, z))
		rings.append(pts)
	var add_tri := func(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-10:
			return
		n = n.normalized()
		_hull_verts.append_array([a, b, c])
		_hull_norms.append_array([n, n, n])
		_hull_colors.append_array([tint, tint, tint])
	# Loft body between consecutive stations.
	for k in rings.size() - 1:
		var r0: PackedVector3Array = rings[k]
		var r1: PackedVector3Array = rings[k + 1]
		for i in RING:
			var j := (i + 1) % RING
			add_tri.call(r0[i], r1[i], r1[j], HOLO.hull)
			add_tri.call(r0[i], r1[j], r0[j], HOLO.hull)
	# Cap bow and stern.
	var bow_mid := Vector3(0, 0.01, -0.58)
	var stern_mid := Vector3(0, 0.025, 0.54)
	for i in RING:
		var j := (i + 1) % RING
		add_tri.call(bow_mid, rings[0][i], rings[0][j], HOLO.hull)
		add_tri.call(stern_mid, rings[-1][j], rings[-1][i], HOLO.hull)
	# Twin side gun blisters mid-hull + 4 stern drive bells (2x2 cluster).
	var add_pod := func(pos: Vector3, rad: Vector3, tint: Color) -> void:
		var tf := Transform3D(Basis.from_scale(rad), pos)
		for idx in _ball.size():
			_hull_verts.append(tf * _ball[idx])
			_hull_norms.append(_ball_norms[idx])
			_hull_colors.append(tint)
	for sx: float in [-1.0, 1.0]:
		add_pod.call(Vector3(sx * 0.28, -0.02, -0.06), Vector3(0.065, 0.065, 0.085), HOLO.hull)
		for sy: float in [-0.045, 0.075]:
			add_pod.call(Vector3(sx * 0.09, sy, 0.55), Vector3(0.048, 0.048, 0.075), HOLO.hull_accent)
