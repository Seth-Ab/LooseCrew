class_name CrewHead
extends Node3D
## A crew member's head: face, facial hair, hair and headgear, built from a look
## (see CrewLook). The origin is the middle of the head and it faces +Z.
##
## Hair, beards and hats are shells around the head. A cap, beanie or hard hat
## flattens the hair above the hat line, so every hair works with every hat.

const _DARK := Color("#1d1a20")
const _WHITE := Color("#fbf8f2")
const _GEAR := Color("#33363d")
## Skins dark enough that mouth lines have to lighten instead of darken.
const _DEEP_SKINS: Array[String] = ["chestnut", "cocoa", "espresso"]
## Hats that cover the crown.
const _COVERS: Array[String] = ["cap", "beanie", "hardhat"]

var _open_face: Node3D
var _closed_face: Node3D
var _breather: Node3D
var _eyes: Array[Node3D] = []
var _mouth: Node3D
var _talking: Node3D  # The open mouth that takes its place.


func _init(look: Dictionary) -> void:
	var skin := CrewLook.color("skin", look.skin)
	var hair := CrewLook.color("hair_color", look.hair_color)
	_open_face = Node3D.new()
	_closed_face = Node3D.new()
	_closed_face.visible = false
	add_child(_open_face)
	add_child(_closed_face)
	_build_face(look, skin, hair)
	var fixed := CrewMesh.Builder.new()
	_build_head(fixed, look, skin, hair)
	_build_beard(fixed, look, skin, hair)
	_build_hair(fixed, look, hair)
	_build_hat(fixed, look)
	add_child(fixed.instance())
	_build_breather(look)


## Shuts the eyes and slackens the mouth (blacked out).
func set_closed(closed: bool) -> void:
	_open_face.visible = not closed
	_closed_face.visible = closed


## 1 is wide open. A blink dips close to 0.
func set_eye_openness(amount: float) -> void:
	for eye in _eyes:
		eye.scale = Vector3(1.0, amount, 1.0)


## How wide the mouth is open, 0 to 1. Any of the mouths opens into the same round one.
func set_talk(amount: float) -> void:
	var open := amount > 0.06
	_mouth.visible = not open
	_talking.visible = open
	_talking.scale = Vector3(lerpf(0.8, 1.0, amount), lerpf(0.15, 1.0, amount), 1.0)


## The mask worn along with an air tank.
func set_breather(on: bool) -> void:
	_breather.visible = on


static func _covered(look: Dictionary) -> bool:
	return look.hat in _COVERS


static func _v(points: Array) -> PackedVector3Array:
	return PackedVector3Array(points)


# --- Face ---------------------------------------------------------------------

func _build_head(b: CrewMesh.Builder, look: Dictionary, skin: Color, hair: Color) -> void:
	var skin_material := CrewMesh.material(skin)
	b.add(skin_material, CrewMesh.cached("head", func() -> Array:
		return CrewMesh.shell(func(_ax: float, _ay: float) -> float: return 0.0)))
	b.add(CrewMesh.material(CrewMesh.blend(skin, Color("#c8443a"), 0.22)), CrewMesh.ball(),
		CrewMesh.place(Vector3(0.0, -0.012, 0.232), Vector3(0.034, 0.029, 0.028)))
	var brow := CrewMesh.material(Color(hair.r * 0.88, hair.g * 0.88, hair.b * 0.88))
	for s: float in [-1.0, 1.0]:
		b.add(skin_material, CrewMesh.ball(),
			CrewMesh.place(Vector3(s * 0.24, -0.005, -0.012), Vector3(0.028, 0.052, 0.042)))
		if look.brows == "none":
			continue
		var tilt: float = {"flat": 0.0, "worried": 0.055, "stern": -0.055}[look.brows]
		var height := 0.4 if look.hat == "none" else 0.35
		var points := PackedVector3Array()
		for i in 3:
			points.append(CrewMesh.head_point(s * (0.37 + (i - 1) * 0.13),
				height - (i - 1) * tilt * 1.3 + (0.025 if i == 1 else 0.0), 0.022))
		b.add(brow, CrewMesh.tube(points, 0.0125, false, 10))


func _build_face(look: Dictionary, skin: Color, _hair: Color) -> void:
	var deep: bool = look.skin in _DEEP_SKINS
	var lip := CrewMesh.material(CrewMesh.blend(skin, Color("#d98a80"), 0.55) if deep \
		else CrewMesh.blend(skin, Color("#5a1f1c"), 0.62))
	var dark := CrewMesh.material(_DARK, 0.45)
	var white := CrewMesh.material(_WHITE, 0.5)
	var lid := CrewMesh.material(CrewMesh.blend(skin, Color("#c8443a"), 0.22))
	var shut := CrewMesh.Builder.new()
	for s: float in [-1.0, 1.0]:
		var at := CrewMesh.on_face(s * 0.37, 0.07)
		shut.add(dark, CrewMesh.tube(_v([Vector3(-0.036, 0.004, 0.006), Vector3(0, -0.012, 0.012),
			Vector3(0.036, 0.004, 0.006)]), 0.0065, false, 10), at)
		var eye := CrewMesh.Builder.new()
		match look.eyes:
			"happy":
				eye.add(white if deep else dark, CrewMesh.tube(_v([Vector3(-0.034, -0.012, 0.006),
					Vector3(0, 0.02, 0.012), Vector3(0.034, -0.012, 0.006)]), 0.008, false, 12))
			"dots":
				eye.add(dark, CrewMesh.ball(), CrewMesh.place(Vector3.ZERO, Vector3(0.021, 0.031, 0.014)))
				eye.add(white, CrewMesh.ball(), CrewMesh.place(Vector3(-0.006, 0.011, 0.012),
					Vector3(0.0065, 0.0065, 0.004)))
			_:
				var wide: bool = look.eyes == "wide"
				var sleepy: bool = look.eyes == "sleepy"
				var r := 0.056 if wide else 0.045
				eye.add(white, CrewMesh.ball(),
					CrewMesh.place(Vector3.ZERO, Vector3(r * 0.92, r * 1.08, 0.018)))
				eye.add(dark, CrewMesh.ball(), CrewMesh.place(
					Vector3(-s * 0.006, -0.012 if sleepy else 0.0, 0.012),
					Vector3(0.016, 0.018, 0.0095) if wide else Vector3(0.021, 0.026, 0.0095)))
				if sleepy:
					eye.add(lid, CrewMesh.dome(),
						CrewMesh.place(Vector3(0, 0.002, 0), Vector3(r * 1.02, r * 1.17, 0.025)))
		var pivot := Node3D.new()
		pivot.transform = at
		var ball := eye.instance()
		pivot.add_child(ball)
		_open_face.add_child(pivot)
		_eyes.append(ball)
	shut.add(lip, _mouth_line(0.13, [0.0, 0.0, 0.0, 0.0, 0.0]))
	_closed_face.add_child(shut.instance())

	var mouth := CrewMesh.Builder.new()
	match look.mouth:
		"smile":
			mouth.add(lip, _mouth_line(0.27, [0.05, -0.025, -0.05, -0.025, 0.05]))
		"smirk":
			mouth.add(lip, _mouth_line(0.21, [-0.04, -0.03375, -0.015, 0.01625, 0.06]))
		"wobble":
			mouth.add(lip, _mouth_line(0.25, [0.03, -0.05, 0.04, -0.05, 0.03]))
		"oh":
			var at := CrewMesh.on_face(0.0, -0.36)
			mouth.add(lip, CrewMesh.ball(), at * CrewMesh.place(Vector3.ZERO, Vector3(0.034, 0.043, 0.012)))
			mouth.add(CrewMesh.material(Color("#3a1216")), CrewMesh.ball(),
				at * CrewMesh.place(Vector3(0, 0, 0.005), Vector3(0.025, 0.034, 0.01)))
		"grin":
			var at := CrewMesh.on_face(0.0, -0.31)
			mouth.add(CrewMesh.material(Color("#4a151a")), CrewMesh.extrude(_grin(0.07, 0.014, 0.045, -0.064), 0.0, 0.01), at)
			mouth.add(white, CrewMesh.extrude(_grin(0.058, 0.009, 0.05, -0.022), 0.0, 0.012), at)
		_:
			mouth.add(lip, _mouth_line(0.2, [0.0, 0.0, 0.0, 0.0, 0.0]))
	_mouth = mouth.instance()
	_open_face.add_child(_mouth)

	var open := CrewMesh.Builder.new()
	open.add(lip, CrewMesh.ball(), CrewMesh.place(Vector3.ZERO, Vector3(0.056, 0.056, 0.012)))
	open.add(CrewMesh.material(Color("#3a1216")), CrewMesh.ball(),
		CrewMesh.place(Vector3(0, 0, 0.005), Vector3(0.046, 0.046, 0.01)))
	_talking = Node3D.new()
	_talking.transform = CrewMesh.on_face(0.0, -0.36)
	_talking.visible = false
	_talking.add_child(open.instance())
	_open_face.add_child(_talking)


## A mouth drawn as one line, `half` wide each way, through five heights.
static func _mouth_line(half: float, heights: Array) -> Array:
	var points := PackedVector3Array()
	for i in 5:
		points.append(CrewMesh.head_point((i * 0.5 - 1.0) * half, -0.36 + heights[i], 0.012))
	return CrewMesh.tube(points, 0.0075, false, 16)


## The outline of an open mouth: a shallow curve on top and a deep one below.
static func _grin(half: float, top: float, bend: float, bottom: float) -> PackedVector2Array:
	var curves := [
		[Vector2(-half, top), Vector2(-bend, bottom + 0.004), Vector2(0, bottom)],
		[Vector2(0, bottom), Vector2(bend, bottom + 0.004), Vector2(half, top)],
		[Vector2(half, top), Vector2(0, -top * 0.3), Vector2(-half, top)],
	]
	var out := PackedVector2Array()
	for curve: Array in curves:
		for i in 10:
			var u := i / 10.0
			out.append(curve[0].lerp(curve[1], u).lerp(curve[1].lerp(curve[2], u), u))
	return out


# --- Hair -----------------------------------------------------------------------

func _build_beard(b: CrewMesh.Builder, look: Dictionary, skin: Color, hair: Color) -> void:
	match look.beard:
		"stubble", "beard":
			var full: bool = look.beard == "beard"
			b.add(CrewMesh.material(hair, 0.95) if full else CrewMesh.material(CrewMesh.blend(skin, hair, 0.45)),
				CrewMesh.cached("beard %s" % full, func() -> Array:
					return CrewMesh.shell(_beard_thickness.bind(full))))
		"moustache":
			for s: float in [-1.0, 1.0]:
				b.add(CrewMesh.material(hair, 0.95), CrewMesh.tube(_v([CrewMesh.head_point(0, -0.19, 0.05),
					CrewMesh.head_point(s * 0.14, -0.21, 0.06),
					CrewMesh.head_point(s * 0.3, -0.3, 0.04)]), 0.019))


static func _beard_thickness(ax: float, ay: float, full: bool) -> float:
	var a := absf(ax)
	var top := lerpf(-0.2, -0.02, smoothstep(0.4, 1.35, a))
	var on := smoothstep(-0.05, 0.05, top - ay) * smoothstep(1.62, 1.5, a)
	var mouth := smoothstep(1.0, 0.8, Vector2(ax / 0.33, (ay + 0.36) / 0.13).length())
	return -0.06 + on * (1.0 - mouth) * ((0.13 + 0.09 * smoothstep(-0.4, -1.0, ay)) if full else 0.069)


## How far down the hair reaches around the head: high on the forehead, `low`
## at the back.
static func _hairline(ax: float, low: float) -> float:
	var a := absf(ax)
	return lerpf(lerpf(0.6, -0.08, smoothstep(0.85, 1.2, a)), low, smoothstep(1.45, 1.75, a))


static func _hair_thickness(ax: float, ay: float, hair: String, cover: bool) -> float:
	var a := absf(ax)
	var on: float
	if hair == "bob":
		var line := lerpf(lerpf(0.52, -0.95, smoothstep(0.8, 1.0, a)), -0.95, smoothstep(1.0, 1.3, a))
		on = smoothstep(-0.04, 0.05, ay - line)
	else:
		var low: float = {"braids": -0.5, "curls": -0.5}.get(hair, -0.42)
		on = smoothstep(-0.04, 0.05, ay - _hairline(ax, low))
	if on <= 0.0:
		return -0.07
	var x := absf(CrewMesh.head_point(ax, ay).normalized().x)
	var t := 0.07
	match hair:
		"buzz":
			t = 0.035
		"crop":
			t = 0.085 + 0.1 * smoothstep(1.1, 0.2, a) * smoothstep(0.5, 1.0, ay)
		"bob":
			t = 0.13 + 0.03 * smoothstep(0.0, -0.6, ay)
		"curls":
			t = 0.09
		"mohawk":
			t = 0.03 if cover else 0.018 + 0.3 * smoothstep(0.24, 0.14, x) \
				* smoothstep(-0.35, 0.25, ay + smoothstep(1.0, 2.0, a) * 0.3)
		"braids":
			t = 0.07 - 0.018 * smoothstep(0.09, 0.02, x)
	if cover:
		t = lerpf(t, minf(t, 0.05), smoothstep(0.1, 0.35, ay))
	return lerpf(-0.07, t, on)


static func _curls(cover: bool) -> Array:
	var b := CrewMesh.Builder.new()
	var count := 0
	for i in 150:
		var ay := asin(1.0 - 2.0 * (i + 0.5) / 150.0)
		var ax := fmod(i * 2.39996, TAU) - PI
		if ay < _hairline(ax, -0.45) + 0.06 or (cover and ay > 0.2):
			continue
		var r := 0.046 + 0.012 * (count * 7 % 5) / 5.0
		count += 1
		b.add(null, CrewMesh.ball(12, 6), CrewMesh.place(CrewMesh.head_point(ax, ay, 0.13), Vector3.ONE * r))
	return b.shape()


func _build_hair(b: CrewMesh.Builder, look: Dictionary, color: Color) -> void:
	var hair: String = look.hair
	if hair == "none":
		return
	var cover := _covered(look)
	var strand := CrewMesh.material(color, 0.95)
	var trim := CrewMesh.material(CrewLook.color("trim_color", look.trim_color))
	b.add(strand, CrewMesh.cached("hair %s %s" % [hair, cover], func() -> Array:
		return CrewMesh.shell(_hair_thickness.bind(hair, cover))))
	match hair:
		"curls":
			b.add(strand, CrewMesh.cached("curls %s" % cover, _curls.bind(cover)))
		"bun":
			b.add(strand, CrewMesh.ball(), CrewMesh.place(CrewMesh.head_point(PI, -0.1, 0.3) if cover \
				else CrewMesh.head_point(PI, 1.12, 0.36), Vector3(0.095, 0.085, 0.095)))
		"ponytail":
			var tie := CrewMesh.head_point(PI, 0.05 if cover else 0.45, 0.05)
			b.add(trim, CrewMesh.torus(0.04, 0.014),
				CrewMesh.place(tie + Vector3(0, 0, -0.025), Vector3.ONE, Vector3(PI / 2.0, 0, 0)))
			b.add(strand, CrewMesh.tube(_v([tie, tie + Vector3(0, 0.02, -0.11),
				tie + Vector3(0.01, -0.14, -0.15), tie + Vector3(0, -0.3, -0.1)]), 0.052, false, 16, 12))
		"braids":
			for s: float in [-1.0, 1.0]:
				for i in 6:
					b.add(trim if i == 5 else strand, CrewMesh.ball(14, 7), CrewMesh.place(
						Vector3(s * (0.225 + 0.012 * sin(i)), -0.1 - i * 0.052, -0.06 + i * 0.018),
						Vector3(0.04 - i * 0.003, 0.036, 0.04 - i * 0.003)))


# --- Headgear --------------------------------------------------------------------

static func _brim(ax: float) -> float:
	return 0.36 - 0.1 * smoothstep(1.0, 2.6, absf(ax))


static func _crown_thickness(ax: float, ay: float, hat: String) -> float:
	var t: float = {"cap": 0.11, "beanie": 0.13, "hardhat": 0.17}[hat]
	if hat == "hardhat":
		t += 0.035 * smoothstep(0.13, 0.09, absf(CrewMesh.head_point(ax, ay).normalized().x))
	return lerpf(-0.07, t, smoothstep(-0.03, 0.03, ay - _brim(ax)))


## A band around the head at height.call(ax).
static func _ring(height: Callable, t: float, radius: float) -> Array:
	var points := PackedVector3Array()
	for i in 40:
		var ax := i / 40.0 * TAU - PI
		points.append(CrewMesh.head_point(ax, height.call(ax), t))
	return CrewMesh.tube(points, radius, true, 60)


func _build_hat(b: CrewMesh.Builder, look: Dictionary) -> void:
	var hat: String = look.hat
	var color := CrewLook.color("trim_color", look.trim_color)
	var trim := CrewMesh.material(color)
	var gear := CrewMesh.material(_GEAR)
	if _covered(look):
		b.add(CrewMesh.material(color, 0.4) if hat == "hardhat" else trim,
			CrewMesh.cached("crown %s" % hat, func() -> Array:
				return CrewMesh.shell(_crown_thickness.bind(hat))))
	match hat:
		"cap":
			b.add(trim, CrewMesh.ball(28, 8), CrewMesh.place(Vector3(0, CrewMesh.head_point(0, 0.4).y + 0.006, 0.25),
				Vector3(0.155, 0.014, 0.135), Vector3(0.12, 0, 0)))
			b.add(trim, CrewMesh.ball(), CrewMesh.place(Vector3(0, CrewMesh.HEAD.y * 1.115, 0),
				Vector3(0.018, 0.01, 0.018)))
		"beanie":
			b.add(CrewMesh.material(color.darkened(0.09)),
				_ring(func(ax: float) -> float: return _brim(ax) + 0.07, 0.13, 0.034))
			b.add(trim, CrewMesh.ball(), CrewMesh.place(Vector3(0, CrewMesh.HEAD.y * 1.2, 0), Vector3.ONE * 0.045))
		"hardhat":
			b.add(trim, _ring(_brim, 0.2, 0.016))
			b.add(trim, CrewMesh.ball(28, 8), CrewMesh.place(Vector3(0, CrewMesh.head_point(0, 0.37).y, 0.235),
				Vector3(0.17, 0.015, 0.1), Vector3(0.15, 0, 0)))
		"headset":
			var over: float = {"curls": 0.32, "bob": 0.2, "mohawk": 0.05}.get(look.hair, 0.13)
			var arch := PackedVector3Array()
			for i in 17:
				var angle := i / 16.0 * PI
				arch.append(Vector3(cos(angle) * (CrewMesh.HEAD.x + 0.028),
					sin(angle) * CrewMesh.HEAD.y * (1.0 + over), -0.01))
			b.add(gear, CrewMesh.tube(arch, 0.014, false, 28))
			for s: float in [-1.0, 1.0]:
				b.add(trim, CrewMesh.cylinder(0.062, 0.062, 0.05), CrewMesh.place(
					Vector3(s * 0.262, -0.005, -0.01), Vector3.ONE, Vector3(0, 0, PI / 2.0)))
			b.add(gear, CrewMesh.tube(_v([Vector3(-0.27, -0.03, 0.02), Vector3(-0.24, -0.12, 0.13),
				Vector3(-0.1, -0.125, 0.225)]), 0.008))
			b.add(gear, CrewMesh.ball(), CrewMesh.place(Vector3(-0.1, -0.125, 0.23), Vector3.ONE * 0.018))
		"goggles":
			var t: float = {"curls": 0.2, "bob": 0.16, "crop": 0.16}.get(look.hair, 0.09)
			b.add(gear, _ring(func(ax: float) -> float:
				return 0.62 - 0.42 * smoothstep(0.6, 2.0, absf(ax)), t, 0.016))
			for s: float in [-1.0, 1.0]:
				var at := CrewMesh.on_face(s * 0.3, 0.64, t + 0.03)
				b.add(trim, CrewMesh.cylinder(0.058, 0.064, 0.05),
					at * CrewMesh.place(Vector3.ZERO, Vector3.ONE, Vector3(PI / 2.0, 0, 0)))
				b.add(CrewMesh.material(Color("#6fb6c9"), 0.12, 0.3), CrewMesh.ball(),
					at * CrewMesh.place(Vector3(0, 0, 0.018), Vector3(0.047, 0.047, 0.02)))
		"cone":
			var orange := CrewMesh.material(Color("#e8702a"))
			var tilt := CrewMesh.place(Vector3.ZERO, Vector3.ONE, Vector3(0, 0, -0.14))
			var y := CrewMesh.HEAD.y * (0.86 if look.hair == "none" else 0.95)
			b.add(orange, CrewMesh.box(Vector3(0.25, 0.024, 0.25)), tilt * CrewMesh.place(Vector3(0, y, 0)))
			b.add(orange, CrewMesh.cylinder(0.024, 0.092, 0.27), tilt * CrewMesh.place(Vector3(0, y + 0.14, 0)))
			b.add(CrewMesh.material(_WHITE, 0.5), CrewMesh.cylinder(0.049, 0.069, 0.075),
				tilt * CrewMesh.place(Vector3(0, y + 0.14, 0)))


func _build_breather(look: Dictionary) -> void:
	var b := CrewMesh.Builder.new()
	var gear := CrewMesh.material(_GEAR)
	var at := CrewMesh.on_face(0.0, -0.4, 0.02)
	var facing := Vector3(PI / 2.0, 0, 0)
	b.add(gear, CrewMesh.cylinder(0.058, 0.078, 0.07), at * CrewMesh.place(Vector3.ZERO, Vector3.ONE, facing))
	b.add(CrewMesh.material(ShipKit.color("air")), CrewMesh.cylinder(0.04, 0.04, 0.03),
		at * CrewMesh.place(Vector3(0, 0, 0.045), Vector3.ONE, facing))
	for s: float in [-1.0, 1.0]:
		b.add(gear, CrewMesh.tube(_v([CrewMesh.head_point(s * 0.2, -0.38, 0.06),
			CrewMesh.head_point(s * 0.9, -0.2, 0.045), CrewMesh.head_point(s * 1.45, -0.22, 0.05),
			CrewMesh.head_point(s * 2.3, -0.1, 0.1 if _covered(look) else 0.12)]), 0.01))
	b.add(gear, CrewMesh.tube(_v([Vector3(-0.05, -0.13, 0.25), Vector3(-0.2, -0.2, 0.2),
		Vector3(-0.24, -0.25, -0.02), Vector3(-0.14, -0.12, -0.36)]), 0.018))
	_breather = b.instance()
	_breather.visible = false
	add_child(_breather)
