extends CosmeticModel
## "Hauling Is Honest Work": an old union print. It was folded in eight for years,
## so its panels never lie flat, the ink has worn off along the folds, and the top
## right corner curls off the wall.
##
## Everything is a flat outline first. _print() cuts it along every fold and then
## _lift() bends the pieces, so the ink follows the paper.

const SIZE := Vector2(0.6, 0.85)
## The folds across it, from the middle. There's one down the middle too.
const FOLD_Y := SIZE.y / 4.0
## How far the folds stand off the wall, across and down.
const RIDGE := Vector2(0.014, 0.018)
## The corner bends round a curve this tight, in flat steps.
const CURL_RADIUS := 0.035
const CURL_STEP := 0.0135
const CURL_STEPS := 6
const CURL_TOWARD := Vector2(0.70710678, 0.70710678)
## Each layer of ink is this far in front of the one under it.
const LAYER := 0.0006
const EMBLEM := Vector2(0.0, 0.14)

var _kit := ShipKit.new()
var _curl_start := (SIZE / 2.0).dot(CURL_TOWARD) - CURL_STEP * CURL_STEPS


func _ready() -> void:
	var half := SIZE / 2.0
	# A small tear at the foot.
	var paper := PackedVector2Array([-half, Vector2(0.135, -half.y), Vector2(0.158, -half.y + 0.034),
		Vector2(0.171, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	_print("brick", paper, 0)
	_print("bone", paper, 0, true)
	_emblem()
	_words("HAULING IS", Vector2(0.0, -0.148), Vector2(0.52, 0.084))
	_words("HONEST  WORK", Vector2(0.0, -0.278), Vector2(0.52, 0.084))
	_wear()
	add_child(_kit.build("Print"))


## A cargo hook inside a gear.
func _emblem() -> void:
	const TEETH := 14
	var gear := PackedVector2Array()
	for i in TEETH:
		for corner: Vector2 in [Vector2(-0.3, 0.17), Vector2(-0.19, 0.2), Vector2(0.19, 0.2), Vector2(0.3, 0.17)]:
			gear.append(EMBLEM + Vector2.from_angle((i + corner.x) * TAU / TEETH) * corner.y)
	_print("bone", gear, 1)
	_print("brick", _disc(EMBLEM, 0.152), 2)
	_print("bone", _disc(EMBLEM, 0.138), 3)
	# The hook: an eye, a shank, and a bowl that thins out to its point.
	_print("ink", _disc(EMBLEM + Vector2(0, 0.082), 0.033), 4)
	_print("bone", _disc(EMBLEM + Vector2(0, 0.082), 0.015), 5)
	var bowl := EMBLEM + Vector2(0, -0.04)
	var outside := PackedVector2Array([EMBLEM + Vector2(0.013, 0.06)])
	var inside := PackedVector2Array([EMBLEM + Vector2(-0.013, 0.06)])
	for i in 19:
		var along := i / 18.0
		var width := lerpf(0.014, 0.021, along / 0.5) if along < 0.5 else lerpf(0.021, 0.002, (along - 0.5) / 0.5)
		outside.append(bowl + Vector2.from_angle(deg_to_rad(lerpf(78.0, -200.0, along))) * (0.05 + width))
		inside.append(bowl + Vector2.from_angle(deg_to_rad(lerpf(111.0, -200.0, along))) * (0.05 - width))
	inside.reverse()
	_print("ink", outside + inside, 4)


func _disc(middle: Vector2, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		out.append(middle + Vector2.from_angle(i * TAU / 40.0) * radius)
	return out


## A line of the slogan, stretched to fill `size`.
func _words(text: String, middle: Vector2, size: Vector2) -> void:
	var mesh := TextMesh.new()
	mesh.text = text
	mesh.font = CrewSuit.font()
	mesh.font_size = 64
	mesh.depth = 0.0
	var box := mesh.get_aabb()
	var fit := size / Vector2(box.size.x, box.size.y)
	var from := box.get_center()
	var corners := mesh.get_faces()
	for i in range(0, corners.size(), 3):
		var piece := PackedVector2Array()
		for corner in corners.slice(i, i + 3):
			piece.append(middle + Vector2(corner.x - from.x, corner.y - from.y) * fit)
		_print("bone", piece, 1)


## Along the folds the ink has rubbed off, most of all where two of them cross.
func _wear() -> void:
	var half := SIZE / 2.0
	for y: float in [-FOLD_Y, 0.0, FOLD_Y]:
		_worn_line(Vector2(-half.x, y), Vector2(half.x, y))
		_print("bone", PackedVector2Array([Vector2(-0.013, y), Vector2(0.002, y - 0.009), Vector2(0.011, y),
			Vector2(-0.001, y + 0.012)]), 6)
	_worn_line(Vector2(0, -half.y), Vector2(0, half.y))


func _worn_line(from: Vector2, to: Vector2) -> void:
	# Where each worn stretch starts and ends along the fold, and its widest.
	const STRETCHES: Array[Vector3] = [Vector3(0.0, 0.13, 0.003), Vector3(0.16, 0.36, 0.002),
		Vector3(0.38, 0.62, 0.0035), Vector3(0.67, 0.8, 0.002), Vector3(0.84, 1.0, 0.003)]
	var side := (to - from).orthogonal().normalized()
	_print("bone", PackedVector2Array([from - side * 0.0008, to - side * 0.0008, to + side * 0.0008, from + side * 0.0008]), 6)
	for stretch in STRETCHES:
		var a := from.lerp(to, stretch.x)
		var b := from.lerp(to, stretch.y)
		_print("bone", PackedVector2Array([a, a.lerp(b, 0.4) + side * stretch.z, b, a.lerp(b, 0.6) - side * stretch.z]), 6)


## Adds a flat outline to the sheet, `layer` coats of ink up. `back` is the side
## that faces the wall.
func _print(tint: String, outline: PackedVector2Array, layer: int, back := false) -> void:
	var pieces: Array[PackedVector2Array] = []
	var cut := Geometry2D.triangulate_polygon(outline)
	for i in range(0, cut.size(), 3):
		pieces.append(PackedVector2Array([outline[cut[i]], outline[cut[i + 1]], outline[cut[i + 2]]]))
	pieces = _split(pieces, Vector2.RIGHT, 0.0)
	for y: float in [-FOLD_Y, 0.0, FOLD_Y]:
		pieces = _split(pieces, Vector2.DOWN, y)
	for i in CURL_STEPS:
		pieces = _split(pieces, CURL_TOWARD, _curl_start + i * CURL_STEP)

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for piece in pieces:
		var turn := 0.0
		for i in piece.size():
			turn += piece[i].cross(piece[(i + 1) % piece.size()])
		if absf(turn) < 1e-9:
			continue
		# Counterclockwise from the side that shows.
		if (turn < 0.0) != back:
			piece.reverse()
		var first := vertices.size()
		var normal := Vector3.ZERO
		for i in piece.size():
			vertices.append(_lift(piece[i]) + Vector3(0, 0, layer * LAYER))
			if i >= 2:
				normal += (vertices[first + i - 1] - vertices[first]).cross(vertices[first + i] - vertices[first])
				indices.append_array([first, first + i, first + i - 1])
		for i in piece.size():
			normals.append(normal.normalized())
	_kit.shape(tint, [vertices, normals, indices])


## Cuts every piece that crosses the line where `toward`.p is `at`.
static func _split(pieces: Array[PackedVector2Array], toward: Vector2, at: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for piece in pieces:
		var below := PackedVector2Array()
		var above := PackedVector2Array()
		for i in piece.size():
			var a := piece[i]
			var b := piece[(i + 1) % piece.size()]
			var from := toward.dot(a) - at
			var to := toward.dot(b) - at
			if from <= 0.0:
				below.append(a)
			if from >= 0.0:
				above.append(a)
			if from * to < 0.0:
				var cross := a.lerp(b, from / (from - to))
				below.append(cross)
				above.append(cross)
		for half: PackedVector2Array in [below, above]:
			if half.size() >= 3:
				out.append(half)
	return out


## Where a point of the flat sheet is once it's folded and curled. It's flat between
## the lines _print() cuts along.
func _lift(p: Vector2) -> Vector3:
	var z := RIDGE.x * (1.0 - absf(p.x) / (SIZE.x / 2.0)) + RIDGE.y * (1.0 - absf(absf(p.y) - FOLD_Y) / FOLD_Y)
	var past := p.dot(CURL_TOWARD) - _curl_start
	if past <= 0.0:
		return Vector3(p.x, p.y, z)
	var step := minf(floorf(past / CURL_STEP), CURL_STEPS - 1)
	var bent := _curl(step).lerp(_curl(step + 1.0), past / CURL_STEP - step)
	p += CURL_TOWARD * (bent.x - past)
	return Vector3(p.x, p.y, z + bent.y)


## How far along and off the wall the curl has got after so many steps.
static func _curl(steps: float) -> Vector2:
	var angle := steps * CURL_STEP / CURL_RADIUS
	return Vector2(sin(angle), 1.0 - cos(angle)) * CURL_RADIUS
