class_name CrewSuit
extends Control
## The torso of a crew member's suit: its shape, and the texture with the cut,
## number and name patch. The Control draws that texture once, in a SubViewport
## (see CrewBody). The front of the suit is the middle of the texture and the
## back is where its two edges meet.

const SIZE := Vector2i(1024, 768)
const _RUBIK := preload("res://assets/fonts/rubik/Rubik.ttf")
const _SEGMENTS := 48
const _ROWS := 40
## The torso's outline, [radius, height] from the hips to the collar.
const _OUTLINE := [[0.001, 0.53], [0.11, 0.54], [0.18, 0.6], [0.208, 0.72], [0.212, 0.85],
	[0.2, 1.0], [0.186, 1.1], [0.15, 1.19], [0.095, 1.245], [0.07, 1.27]]
const _SHADE := Color(0, 0, 0, 0.18)
const _LEGS := Color("#3f434c")

static var _outline_cache := PackedVector2Array()
static var _fonts := {}

var _look: Dictionary


func _init(look: Dictionary) -> void:
	_look = look
	size = SIZE


## What the texture depends on, so equal suits can share one.
static func key(look: Dictionary) -> String:
	return "%s/%s/%s/%d/%s" % [look.suit, look.suit_color, look.trim_color, look.number, look.name]


## Rubik, the lettering on suits and in the locker, from 300 (light) to 900
## (black).
static func font(weight := 900) -> Font:
	if not _fonts.has(weight):
		var cut := FontVariation.new()
		cut.base_font = _RUBIK
		cut.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = cut
	return _fonts[weight]


## Dark or white, whichever reads on `color`.
static func ink_on(color: Color) -> Color:
	return Color("#1d1f25") if color.r * 0.3 + color.g * 0.59 + color.b * 0.11 > 0.549 \
		else Color.WHITE


## The outline as evenly spaced points, bottom to top.
static func _outline() -> PackedVector2Array:
	if _outline_cache.is_empty():
		var points := PackedVector3Array()
		for p: Array in _OUTLINE:
			points.append(Vector3(p[0], p[1], 0.0))
		var fine := PackedVector2Array()
		for i in 401:
			var p := CrewMesh._curve(points, false, i / 400.0)
			fine.append(Vector2(p.x, p.y))
		var total := 0.0
		for i in 400:
			total += fine[i].distance_to(fine[i + 1])
		var walked := 0.0
		var at := 0
		for i in _ROWS + 1:
			var goal := total * i / _ROWS
			while at < 399 and walked + fine[at].distance_to(fine[at + 1]) < goal:
				walked += fine[at].distance_to(fine[at + 1])
				at += 1
			var step := fine[at].distance_to(fine[at + 1])
			_outline_cache.append(fine[at].lerp(fine[at + 1], clampf((goal - walked) / step, 0.0, 1.0)))
	return _outline_cache


## The torso as a mesh with UVs for the suit texture.
static func torso() -> ArrayMesh:
	var outline := _outline()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in _SEGMENTS + 1:
		var angle := PI + TAU * i / _SEGMENTS
		var out := Vector3(sin(angle), 0.0, cos(angle))
		for j in _ROWS + 1:
			var along := outline[mini(j + 1, _ROWS)] - outline[maxi(j - 1, 0)]
			vertices.append(out * outline[j].x + Vector3.UP * outline[j].y)
			normals.append((out * along.y - Vector3.UP * along.x).normalized())
			uvs.append(Vector2(float(i) / _SEGMENTS, 1.0 - float(j) / _ROWS))
			if i < _SEGMENTS and j < _ROWS:
				var a := i * (_ROWS + 1) + j
				var b := a + _ROWS + 1
				indices.append_array([a, a + 1, b, b, a + 1, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Drawing. Heights are meters up the body, across is in pixels. ---------------

static func _y(height: float) -> float:
	var outline := _outline()
	for i in _ROWS + 1:
		if outline[i].y >= height:
			var below := outline[maxi(i - 1, 0)].y
			var part := 0.0 if i == 0 else (height - below) / (outline[i].y - below)
			return SIZE.y * (1.0 - (maxi(i - 1, 0) + part) / _ROWS)
	return 0.0


func _band(color: Color, left: float, top: float, right: float, bottom: float) -> void:
	draw_rect(Rect2(left, _y(top), right - left, _y(bottom) - _y(top)), color)


func _patch(color: Color, left: float, top: float, width: float, bottom: float, radius := 14) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	draw_style_box(box, Rect2(left, _y(top), width, _y(bottom) - _y(top)))


func _text(text: String, x: float, height: float, pixels: int, color: Color) -> void:
	draw_string(font(), Vector2(x - 400.0, _y(height) + pixels * 0.36), text,
		HORIZONTAL_ALIGNMENT_CENTER, 800.0, pixels, color)


func _draw() -> void:
	var suit := CrewLook.color("suit_color", _look.suit_color)
	var trim := CrewLook.color("trim_color", _look.trim_color)
	var number := str(_look.number)
	var name_text: String = _look.name.to_upper()
	var wide := float(SIZE.x)
	var front := wide / 2.0
	_band(suit, 0, 2.0, wide, 0)
	match _look.suit:
		"coverall":
			_band(trim, 0, 1.3, wide, 1.17)
			_band(_SHADE, front - 3, 1.17, front + 3, 0.56)
			_band(_SHADE, 0, 0.76, wide, 0.72)
			_patch(trim, front + 55, 1.1, 105, 0.98)
			_text(number, front + 107, 1.036, 82, ink_on(trim))
		"vest":
			_band(trim, 0, 1.3, wide, 0.78)
			draw_colored_polygon(PackedVector2Array([Vector2(front - 26, _y(0.78)),
				Vector2(front - 95, _y(1.27)), Vector2(front + 95, _y(1.27)),
				Vector2(front + 26, _y(0.78))]), suit)
			for height: float in [0.88, 1.02]:
				for side: Array in [[0.0, front - 60], [front + 60, wide]]:
					_band(Color("#d9dde2"), side[0], height + 0.035, side[1], height)
					_band(Color(0, 0, 0, 0.12), side[0], height, side[1], height - 0.004)
			_patch(suit, front + 110, 1.16, 100, 1.065)
			_text(number, front + 160, 1.108, 66, ink_on(suit))
		"dungarees":
			_band(trim, 0, 1.3, wide, 0.5)
			_band(suit, 0, 0.9, wide, 0)
			_patch(suit, front - 125, 1.1, 250, 0.86, 18)
			for s: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(front + s * 70, _y(1.08)),
					Vector2(front + s * 110, _y(1.08)), Vector2(front + s * 150, _y(1.3)),
					Vector2(front + s * 105, _y(1.3))]), suit)
				draw_circle(Vector2(front + s * 92, _y(1.065)), 11, Color("#f0d9a0"), true, -1.0, true)
			for edge: float in [0.0, wide]:
				for s: float in [-1.0, 1.0]:
					draw_line(Vector2(edge + s * 60, _y(0.88)), Vector2(edge + s * 140, _y(1.3)), suit, 40, true)
			_patch(Color(0, 0, 0, 0.13), front - 60, 1.0, 120, 0.89)
			_text(number, front, 0.944, 78, ink_on(suit))
		"jacket":
			_band(_LEGS, 0, 0.74, wide, 0)
			_band(trim, 0, 0.8, wide, 0.74)
			_band(trim, 0, 1.3, wide, 1.2)
			_band(trim, front - 5, 1.2, front + 5, 0.8)
			for s: float in [-1.0, 1.0]:
				draw_set_transform(Vector2(front + s * 110, _y(0.93)), s * 0.25)
				draw_rect(Rect2(-7, -34, 14, 68), _SHADE)
			draw_set_transform(Vector2.ZERO)
			_text(number, front + 92, 1.08, 82, ink_on(suit))
	var plain: bool = _look.suit == "coverall" or _look.suit == "jacket"
	for edge: float in [0.0, wide]:
		match _look.suit:
			"vest":
				_patch(suit, edge - 105, 1.0, 210, 0.8, 16)
				_text(number, edge, 0.9, 120, ink_on(suit))
			"dungarees":
				_text(number, edge, 0.96, 110, ink_on(trim))
			_:
				_text(number, edge, 0.96, 180, ink_on(suit))
		_text(name_text, edge, 1.12 if _look.suit == "vest" else 1.1, 40, ink_on(suit if plain else trim))
