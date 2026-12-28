extends CosmeticModel
## "World's Okayest Pilot": a chunky mug from home, chipped, with a drip down its
## side. When gravity fails it lifts off, bobs and slowly turns. When gravity comes
## back it settles where it stood.
##
## Only the `Mug` child moves, so this node stays where the item was placed. Each
## peer draws the movement for itself in _process(), which is off while the mug
## stands. A mug first shown without gravity is already afloat.

## How far up it floats, and how long it takes to get there and back.
const LIFT := 0.12
const LIFT_TIME := 1.0
const SETTLE_TIME := 0.5
## How far it bobs up and down, drifts sideways and leans. It stays inside a circle
## 0.35 m across, handle and all.
const BOB := 0.012
const DRIFT := 0.01
const LEAN := 0.12
const TURN_TIME := 24.0

const HEIGHT := 0.14
const RADIUS := 0.06
const WALL := 0.008
const COFFEE_Y := 0.122
## The handle sticks out to one side, so the cup stands this far to the other.
const CUP_X := -0.024
const SIDES := 96
## How deep the chip is at each side of the rim, from CHIP_SIDE on. Side 0 is
## toward the handle, and they go round toward the front.
const CHIP: Array[float] = [0.003, 0.0075, 0.006, 0.009, 0.008, 0.0095, 0.004]
const CHIP_SIDE := 30
const LABEL := Vector2(0.104, 0.082)
const LABEL_Y := 0.064

var _mug: Node3D
var _shown := false
var _afloat := false
## Seconds since gravity last changed.
var _time := 0.0
## Where the mug is and how it's turned, now and when gravity last changed.
var _offset := Vector3.ZERO
var _turn := Vector3.ZERO
var _from_offset := Vector3.ZERO
var _from_turn := Vector3.ZERO

var _kit := ShipKit.new()


func _ready() -> void:
	set_process(false)
	var cup := ShipKit.at(CUP_X, 0, 0)
	_cup(cup)
	_kit.cylinder("coffee", RADIUS - WALL + 0.001, 0.002, cup * ShipKit.at(0, COFFEE_Y - 0.001, 0), -1.0, ShipKit.GLOSS, SIDES)
	_kit.tube("bone", 0.009, PackedVector3Array([Vector3(0.054, 0.112, 0), Vector3(0.083, 0.111, 0),
		Vector3(0.102, 0.092, 0), Vector3(0.102, 0.06, 0), Vector3(0.083, 0.038, 0), Vector3(0.054, 0.035, 0)]), cup)
	_label(cup)
	_drip(cup)
	_mug = _kit.build("Mug")
	# It moves, so it casts no shadow (docs/ROOM_ITEMS.md).
	(_mug as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mug)


func show_state(state: Dictionary) -> void:
	var afloat: bool = not state.gravity
	if _shown and afloat == _afloat:
		return
	_afloat = afloat
	_time = 0.0
	_from_offset = _offset
	# Back the short way round.
	_from_turn = Vector3(_turn.x, wrapf(_turn.y, -PI, PI), _turn.z)
	if not _shown:
		_shown = true
		_time = LIFT_TIME if afloat else SETTLE_TIME
	_move()


func _process(delta: float) -> void:
	_time += delta
	_move()


func _move() -> void:
	if _afloat:
		var up := smoothstep(0.0, LIFT_TIME, _time)
		_offset = _from_offset.lerp(Vector3(DRIFT * sin(_time * 0.7), LIFT + BOB * sin(_time * 1.5), DRIFT * sin(_time * 0.45)), up)
		_turn = Vector3(lerpf(_from_turn.x, LEAN * sin(_time * 0.6), up),
			_from_turn.y + TAU / TURN_TIME * _time * up, lerpf(_from_turn.z, LEAN * sin(_time * 0.85), up))
	else:
		# It falls, so it's fastest as it lands.
		var along := minf(_time / SETTLE_TIME, 1.0)
		var left := smoothstep(1.0, 0.0, along)
		_offset = Vector3(_from_offset.x * left, _from_offset.y * (1.0 - along * along), _from_offset.z * left)
		_turn = _from_turn * left
	var middle := Vector3(0, HEIGHT / 2.0, 0)
	var turned := Basis.from_euler(_turn)
	_mug.transform = Transform3D(turned, _offset + middle - turned * middle)
	set_process(_afloat or _time < SETTLE_TIME)


# --- Its looks -------------------------------------------------------------------

## The cup, turned round Y like ShipKit.lathe(), but with a chip out of its rim.
func _cup(place: Transform3D) -> void:
	const INSIDE := RADIUS - WALL
	# (distance from the middle, height), up the outside and down to the coffee.
	var outline: Array[Vector2] = [Vector2(0, 0.002), Vector2(RADIUS - 0.012, 0.002), Vector2(RADIUS - 0.01, 0),
		Vector2(RADIUS - 0.006, 0), Vector2(RADIUS - 0.0018, 0.0025), Vector2(RADIUS, 0.008), Vector2(RADIUS, HEIGHT - 0.004),
		Vector2(RADIUS - 0.0012, HEIGHT - 0.0012), Vector2(RADIUS - 0.004, HEIGHT), Vector2(INSIDE + 0.0012, HEIGHT - 0.0012),
		Vector2(INSIDE, HEIGHT - 0.004), Vector2(INSIDE, COFFEE_Y - 0.002)]
	var glaze: Array = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
	var clay: Array = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
	for i in outline.size() - 1:
		var out := Vector2(outline[i + 1].y - outline[i].y, outline[i].x - outline[i + 1].x).normalized()
		for side in SIDES:
			var corners := PackedVector3Array()
			var normals := PackedVector3Array()
			var chipped := false
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var p := outline[i + corner.x]
				var top := HEIGHT - _chip(side + corner.y)
				# The bare clay is the top of the wall, from its outside to its inside.
				chipped = chipped or (_chip(side + corner.y) > 0.0 and i >= 6 and i <= 9)
				var toward := Vector2.from_angle(TAU * (side + corner.y) / SIDES)
				corners.append(Vector3(p.x * toward.x, minf(p.y, top), p.x * toward.y))
				normals.append(Vector3(out.x * toward.x, out.y, out.x * toward.y))
			if chipped:
				var flat := (corners[1] - corners[0]).cross(corners[2] - corners[0]) \
					+ (corners[3] - corners[1]).cross(corners[2] - corners[1])
				flat = -flat.normalized() if flat.y < 0.0 else flat.normalized()
				normals.fill(flat)
			var to := clay if chipped else glaze
			var first: int = to[0].size()
			to[0].append_array(corners)
			to[1].append_array(normals)
			to[2].append_array([first, first + 2, first + 1, first + 1, first + 2, first + 3])
	_kit.shape("bone", glaze, place, ShipKit.GLOSS)
	_kit.shape("brick", clay, place)


static func _chip(side: int) -> float:
	var at := side - CHIP_SIDE
	return CHIP[at] if at >= 0 and at < CHIP.size() else 0.0


## A plum label round the front, with the words on it.
func _label(place: Transform3D) -> void:
	const STEPS := 24
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in STEPS + 1:
		for y: float in [-0.5, 0.5]:
			var x := (float(i) / STEPS - 0.5) * LABEL.x
			vertices.append(_around(Vector2(x, LABEL_Y + y * LABEL.y), 0.0006))
			normals.append(_facing(x))
		if i < STEPS:
			var first := i * 2
			indices.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])
	_kit.shape("plum", [vertices, normals, indices], place)
	_words("WORLD'S", LABEL_Y + 0.0255, Vector2(0.084, 0.018), place)
	_words("OKAYEST", LABEL_Y, Vector2(0.09, 0.021), place)
	_words("PILOT", LABEL_Y - 0.0255, Vector2(0.07, 0.018), place)


## A line of the label, stretched to fill `size` and bent round the cup.
func _words(text: String, y: float, size: Vector2, place: Transform3D) -> void:
	var mesh := TextMesh.new()
	mesh.text = text
	mesh.font = CrewSuit.font()
	mesh.font_size = 64
	mesh.depth = 0.0
	var box := mesh.get_aabb()
	var fit := size / Vector2(box.size.x, box.size.y)
	var arrays := mesh.get_mesh_arrays()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for corner: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var from := corner - box.get_center()
		vertices.append(_around(Vector2(from.x * fit.x, y + from.y * fit.y), 0.0014))
		normals.append(_facing(from.x * fit.x))
	_kit.shape("pale", [vertices, normals, arrays[Mesh.ARRAY_INDEX]], place)


## Coffee that ran over the rim and dried on the way down, between the label and
## the handle.
func _drip(place: Transform3D) -> void:
	const X := 0.063
	_kit.tube("coffee", 0.0022, PackedVector3Array([_around(Vector2(X, HEIGHT - 0.001), -WALL * 0.6),
		_around(Vector2(X, HEIGHT - 0.003), -0.0005), _around(Vector2(X, HEIGHT - 0.02), -0.0008),
		_around(Vector2(X + 0.001, HEIGHT - 0.05), -0.0008)]), place)
	_kit.ball("coffee", 0.0036, place * Transform3D(Basis.IDENTITY, _around(Vector2(X + 0.001, HEIGHT - 0.05), -0.0014)))


## Where a point of a flat strip is once it's wrapped round the front of the cup,
## `out` from its side.
static func _around(p: Vector2, out: float) -> Vector3:
	return _facing(p.x) * (RADIUS + out) + Vector3(0, p.y, 0)


static func _facing(x: float) -> Vector3:
	return Vector3(sin(x / RADIUS), 0, cos(x / RADIUS))
