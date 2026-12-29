extends SceneTree
## Makes the crew's work suit and the species' heads in assets/crew/: smooth, padded shapes
## with folds, which would take far too long to work out while the game runs. They're
## committed, so this only has to run again to change them. It takes under a minute:
##     godot --headless --path . -s res://tools/make_crew_meshes.gd [-- suit|moss]
##
## Each shape is a distance field: round limbs and blobs that melt into each other, dented
## by noise and creases, then wrapped in a mesh. Straps, belts and bands are strips laid on
## that same surface, so they follow every fold. Every vertex keeps where it was at rest,
## for the shaders (scripts/player/crew_worn.gdshaderinc):
##   COLOR    its color, and in alpha its KIND
##   CUSTOM0  its place at rest, and how dirty it is
##   CUSTOM1  its normal at rest, and how much light reaches it (-1 none, 1 all)

const DIR := "res://assets/crew/"
const KIND := SuitFigure.KIND

const CLOTH := Color.WHITE  # The suit's own color goes here.
const WEB := Color("#50493a")
const GLOVE := Color("#37312a")
const GLOVE_PAD := Color("#29251f")
const BOOT := Color("#352b22")
const SOLE := Color("#1b1a18")

var _lumps := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _arrays: Array = []
var _shade: Callable


func _initialize() -> void:
	for noise: FastNoiseLite in [_lumps, _fine]:
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.seed = 11
		noise.fractal_octaves = 2
	_lumps.frequency = 7.0
	_fine.frequency = 24.0
	var wanted := OS.get_cmdline_user_args()
	if wanted.is_empty() or "suit" in wanted:
		_make_suit()
	if wanted.is_empty() or "moss" in wanted:
		_make_moss()
	quit()


# --- Distance fields -----------------------------------------------------------------------

static func _limb(p: Vector3, a: Vector3, b: Vector3, from: float, to: float) -> float:
	var way := b - a
	var t := clampf((p - a).dot(way) / way.length_squared(), 0.0, 1.0)
	return p.distance_to(a + way * t) - lerpf(from, to, t)


static func _blob(p: Vector3, at: Vector3, size: Vector3) -> float:
	var q := p - at
	var out := (q / size).length()
	var slope := (q / (size * size)).length()
	return out * (out - 1.0) / slope if slope > 0.00001 else -minf(size.x, minf(size.y, size.z))


static func _block(p: Vector3, at: Vector3, half: Vector3, round_: float) -> float:
	var q := (p - at).abs() - half + Vector3.ONE * round_
	return q.max(Vector3.ZERO).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - round_


static func _ring(p: Vector3, at: Vector3, wide: float, thick: float, flat := 1.0) -> float:
	var q := p - at
	q.z /= flat
	return Vector2(Vector2(q.x, q.z).length() - wide, q.y).length() - thick


## Two shapes melted together over `soft` meters.
static func _join(a: float, b: float, soft: float) -> float:
	var h := maxf(soft - absf(a - b), 0.0) / soft
	return minf(a, b) - h * h * soft * 0.25


static func _bump(x: float, middle: float, wide: float) -> float:
	var t := (x - middle) / wide
	return exp(-t * t)


# --- The suit ------------------------------------------------------------------------------

func _torso(p: Vector3) -> float:
	var q := Vector3(p.x, p.y, p.z / 0.84)
	var out := _blob(p, Vector3(0, 0.965, -0.012), Vector3(0.185, 0.14, 0.152))
	out = _join(out, _limb(q, Vector3(0, 1.05, 0), Vector3(0, 1.29, 0), 0.168, 0.183), 0.05)
	out = _join(out, _blob(p, Vector3(0, 1.335, -0.014), Vector3(0.232, 0.125, 0.15)), 0.06)
	out = _join(out, _limb(p, Vector3(0, 1.4, -0.008), Vector3(0, 1.47, 0), 0.112, 0.105), 0.05)
	# Cloth that hangs over the belt, and the belt that pulls it in.
	out = _join(out, _ring(p, Vector3(0, 1.098, 0), 0.14, 0.047, 0.86), 0.04)
	out += 0.014 * _bump(p.y, 1.035, 0.026)
	return _join(out, _ring(p, Vector3(0, 1.493, -0.002), 0.112, 0.041, 0.98), 0.016)


func _arm(p: Vector3, s: float) -> float:
	var shoulder := SuitRig.on_side(SuitRig.SHOULDER_AT, s)
	var elbow := SuitRig.elbow(s)
	var wrist := SuitRig.wrist(s)
	var out := _limb(p, shoulder, elbow, 0.09, 0.074)
	out = _join(out, _limb(p, elbow, wrist, 0.077, 0.06), 0.03)
	# The sleeve bunches over the glove.
	return _join(out, p.distance_to(elbow.lerp(wrist, 0.72)) - 0.071, 0.03)


func _leg(p: Vector3, s: float) -> float:
	var hip := SuitRig.on_side(SuitRig.HIP_AT, s)
	var knee := SuitRig.on_side(SuitRig.KNEE_AT, s)
	var ankle := SuitRig.on_side(SuitRig.ANKLE_AT, s)
	var hem := knee.lerp(ankle, 0.6)
	var out := _limb(p, hip, knee, 0.123, 0.094)
	out = _join(out, _limb(p, knee, hem, 0.093, 0.088), 0.03)
	out = _join(out, _ring(p, hem + Vector3(0, 0.022, 0), 0.062, 0.036), 0.03)
	# A pocket on the thigh, with sharper edges than the rest.
	return _join(out, _block(p, Vector3(s * 0.212, 0.715, 0.012), Vector3(0.026, 0.082, 0.068), 0.016), 0.012)


## How far cloth stands out here: lumps everywhere, and creases where it bends or bunches.
func _folds(p: Vector3) -> float:
	var s := signf(p.x)
	var warp := _lumps.get_noise_3dv(p * 1.3 + Vector3(4, 0, 9))
	var out := 0.0095 * _lumps.get_noise_3dv(p)
	var along := (p - SuitRig.on_side(SuitRig.SHOULDER_AT, s)).dot(SuitRig.arm_direction(s))
	if absf(p.x) > 0.25 and p.y > 0.8:
		var where := 0.8 * _bump(along, 0.3, 0.075) * (0.45 + 0.55 * smoothstep(-0.05, 0.06, p.z)) \
			+ _bump(along, 0.5, 0.075) + 0.55 * _bump(along, 0.1, 0.06)
		out += 0.0048 * where * _crease(along / 0.05 + warp * 0.9)
	elif p.y < 0.93:
		var where := _bump(p.y, 0.5, 0.085) * (0.4 + 0.6 * smoothstep(0.06, -0.06, p.z)) \
			+ 1.15 * _bump(p.y, 0.31, 0.07) + 0.75 * _bump(p.y, 0.86, 0.06) * smoothstep(-0.04, 0.08, p.z)
		# From the crotch, creases run out and up.
		out += 0.0055 * where * _crease((p.y - absf(p.x) * 0.55 * smoothstep(0.7, 0.85, p.y)) / 0.056 + warp * 0.9)
	else:
		var where := _bump(p.y, 1.105, 0.05) + 0.5 * _bump(p.y, 0.965, 0.04) \
			+ 0.7 * _bump(absf(p.x), 0.2, 0.06) * _bump(p.y, 1.24, 0.09)
		out += 0.0045 * where * _crease((p.y + absf(p.x) * 0.3) / 0.052 + warp * 1.0)
		out += 0.004 * _bump(p.y, 1.493, 0.05) * sin(atan2(p.x, p.z) * 9.0 + warp * 8.0)
	return out


## Round tops and narrow valleys, -1 to 1, that repeat every 1.
static func _crease(x: float) -> float:
	return sqrt(sin(x * PI) * sin(x * PI) + 0.03) * 2.0 - 1.3


func _suit(p: Vector3) -> float:
	var s := 1.0 if p.x > 0.0 else -1.0
	var out := _join(_torso(p), _arm(p, s), 0.055)
	if p.y < 1.15:
		out = _join(out, _join(_leg(p, s), _leg(p, -s), 0.018) if absf(p.x) < 0.06 else _leg(p, s), 0.05)
		# Open where the boots go in.
		out = maxf(out, 0.222 - p.y)
	return out - _folds(p)


func _glove(p: Vector3) -> float:  # The left hand, in its own space.
	var out := _block(p, Vector3(0, -0.053, 0.003), Vector3(0.05, 0.052, 0.027), 0.024)
	out = _join(out, _blob(p, Vector3(0.026, -0.04, 0.018), Vector3(0.026, 0.036, 0.021)), 0.02)
	for i in 3:
		var x := (i - 1) * 0.0345
		var reach := 0.092 if i == 1 else 0.082
		var finger := _limb(p, Vector3(x, -0.09, 0.002), Vector3(x * 1.06, -0.098 - reach, 0.007), 0.0195, 0.0165)
		finger -= 0.0016 * _bump(p.y, -0.149, 0.012) + 0.0016 * _bump(p.y, -0.108, 0.01)
		out = _join(out, finger, 0.008 if p.y > -0.1 else 0.003)
	out = _join(out, _limb(p, SuitRig.THUMB_AT, SuitRig.THUMB_AT + Vector3(0.036, -0.062, 0.022), 0.022, 0.0178), 0.014)
	# The gauntlet, wide enough for the sleeve to go into.
	var cuff := _limb(p, Vector3(0, 0.074, 0), Vector3(0, 0.0, 0), 0.066, 0.046)
	cuff = maxf(cuff, p.y - 0.076)
	cuff = _join(cuff, _ring(p, Vector3(0, 0.069, 0), 0.0625, 0.0072), 0.006)
	out = _join(out, cuff, 0.022)
	return out - 0.0018 * _fine.get_noise_3dv(p * 1.6) - 0.0022 * _bump(p.y, 0.012, 0.02) * _crease(p.y / 0.017)


func _boot(p: Vector3) -> float:  # The left foot, with the ankle over the origin of X and Z.
	var out := _limb(p, Vector3(0, 0.12, -0.012), Vector3(0, 0.262, -0.012), 0.068, 0.078)
	out = maxf(out, p.y - 0.268)
	out = _join(out, _blob(p, Vector3(0, 0.07, -0.03), Vector3(0.066, 0.072, 0.075)), 0.03)
	out = _join(out, _blob(p, Vector3(0.003, 0.062, 0.075), Vector3(0.07, 0.06, 0.112)), 0.05)
	# The cap over the toes.
	out = _join(out, _blob(p, Vector3(0.004, 0.06, 0.118), Vector3(0.0745, 0.0595, 0.082)), 0.006)
	out -= 0.0022 * _bump(p.y, 0.15, 0.035) * _crease((p.y - p.z * 0.4) / 0.022) + 0.0015 * _fine.get_noise_3dv(p)
	var wide := 0.076 + 0.008 * smoothstep(0.0, 0.1, p.z) - 0.006 * _bump(p.z, 0.02, 0.035)
	var outline := _limb(Vector3(p.x - 0.003, 0, p.z), Vector3(0, 0, -0.035), Vector3(0, 0, 0.115), wide, wide)
	var sole := maxf(outline, absf(p.y - 0.017) - 0.017) - 0.001
	# Cleats, and the gap in front of the heel.
	sole = maxf(sole, minf(p.y - 0.01, 0.0095) if fposmod(p.z, 0.034) < 0.009 else -1.0)
	sole = maxf(sole, -_block(p, Vector3(0, 0, 0.008), Vector3(0.2, 0.012, 0.016), 0.004))
	return minf(maxf(out, 0.02 - p.y), sole)


func _make_suit() -> void:
	_begin()
	var everything := func(p: Vector3) -> float:
		var s := 1.0 if p.x > 0.0 else -1.0
		return minf(_suit(p), _boot(p - Vector3(s * SuitRig.ANKLE_AT.x, 0, 0) if s > 0.0 else Vector3(-p.x - SuitRig.ANKLE_AT.x, p.y, p.z)))
	_shade = everything
	var skin := func(p: Vector3) -> Dictionary:
		var s := 1.0 if p.x > 0.0 else -1.0
		return SuitRig.weights(p, smoothstep(-0.03, 0.03, _torso(p) - _arm(p, s)))
	_wrap(_suit, AABB(Vector3(-0.68, 0.19, -0.24), Vector3(1.36, 1.38, 0.48)), 0.0165, func(p: Vector3) -> Array:
		return [CLOTH, KIND.cloth, _dirt(p)], skin)

	for s: float in [-1.0, 1.0]:
		_shade = _glove
		var hand := SuitRig.rest()[SuitRig.bone(SuitRig.HAND, s)]
		_wrap(_glove, AABB(Vector3(-0.09, -0.22, -0.08), Vector3(0.18, 0.32, 0.17)), 0.0082, func(p: Vector3) -> Array:
			var pad := p.z > 0.022 and p.y < 0.0 or p.y > 0.062
			return [GLOVE_PAD if pad else GLOVE, KIND.leather, 0.35],
			_glove_weights.bind(s), hand, s < 0.0)
		_shade = _boot
		_wrap(_boot, AABB(Vector3(-0.1, -0.01, -0.13), Vector3(0.2, 0.29, 0.35)), 0.0112, func(p: Vector3) -> Array:
			return [SOLE, KIND.rubber, 0.9] if p.y < 0.0345 else [BOOT, KIND.leather, 0.5 + 0.4 * smoothstep(0.12, 0.03, p.y)],
			func(p: Vector3) -> Dictionary:
				var up := smoothstep(0.12, 0.22, p.y)
				return {SuitRig.bone(SuitRig.FOOT, s): 1.0 - up, SuitRig.bone(SuitRig.SHIN, s): up},
			Transform3D(Basis.IDENTITY, Vector3(s * SuitRig.ANKLE_AT.x, 0, 0)), s < 0.0)

	# What's strapped on.
	_shade = everything
	var belt := PackedVector3Array()
	for i in 25:
		belt.append(Vector3(sin(TAU * i / 24.0) * 0.2, 1.036, cos(TAU * i / 24.0) * 0.17))
	_strip(_suit, belt, 0.056, 0.007, WEB, KIND.web, skin, 40, true)
	for s: float in [-1.0, 1.0]:
		_strip(_suit, [Vector3(s * 0.112, 1.045, 0.18), Vector3(s * 0.116, 1.2, 0.18), Vector3(s * 0.124, 1.34, 0.15),
			Vector3(s * 0.132, 1.43, 0.06), Vector3(s * 0.134, 1.44, -0.06), Vector3(s * 0.138, 1.35, -0.16),
			Vector3(s * 0.13, 1.2, -0.17), Vector3(s * 0.12, 1.045, -0.17)], 0.038, 0.0065, WEB, KIND.web, skin, 34)
		_band(SuitRig.elbow(s).lerp(SuitRig.wrist(s), 0.55), SuitRig.arm_direction(s), 0.034, skin)
		var knee := SuitRig.on_side(SuitRig.KNEE_AT, s)
		var shin := SuitRig.on_side(SuitRig.ANKLE_AT, s) - knee
		_band(knee + shin * 0.4, shin.normalized(), 0.036, skin)
		for y: float in [-0.052, 0.05]:
			_band(knee + Vector3(0, y, 0), Vector3.UP, 0.02, skin, WEB, KIND.web)
		# Seams down the outside of the arm and the leg, and the flap of the pocket.
		var way := SuitRig.arm_direction(s)
		var out := Vector3(s * -way.y, s * way.x, 0) * 0.1
		_strip(_suit, [SuitRig.on_side(SuitRig.SHOULDER_AT, s) + out + way * 0.03, SuitRig.elbow(s) + out,
			SuitRig.wrist(s) + out - way * 0.06], 0.011, 0.0022, CLOTH, KIND.seam, skin, 22)
		_strip(_suit, [Vector3(s * 0.26, 0.98, 0.0), Vector3(s * 0.26, 0.84, -0.005), Vector3(s * 0.28, 0.7, -0.075),
			Vector3(s * 0.24, 0.5, -0.01), Vector3(s * 0.24, 0.26, -0.01)], 0.011, 0.0022, CLOTH, KIND.seam, skin, 28)
		_strip(_suit, [Vector3(s * 0.29, 0.775, -0.058), Vector3(s * 0.3, 0.775, 0.012), Vector3(s * 0.27, 0.775, 0.085)],
			0.05, 0.008, CLOTH, KIND.seam, skin, 14)
		# Pouches on the belt.
		var pouch := func(p: Vector3) -> float:
			var at := Vector3(s * 0.128, 0.995, 0.158)
			return _join(_block(p, at, Vector3(0.043, 0.055, 0.032), 0.012),
				_block(p, at + Vector3(0, 0.032, 0.006), Vector3(0.046, 0.026, 0.033), 0.008), 0.003) - 0.002 * _fine.get_noise_3dv(p)
		_wrap(pouch, AABB(Vector3(s * 0.128 - 0.06, 0.92, 0.1), Vector3(0.12, 0.15, 0.11)), 0.0125,
			func(_p: Vector3) -> Array: return [WEB, KIND.web, 0.5], skin)
	# The name goes on a patch across the shoulders, over the straps.
	_strip(_suit, [Vector3(-0.175, 1.355, -0.2), Vector3(0, 1.355, -0.2), Vector3(0.175, 1.355, -0.2)],
		SuitFigure.NAME_HIGH, 0.011, CLOTH, KIND.patch, skin, 14)

	_save("suit.res")


static func _dirt(p: Vector3) -> float:
	return clampf(0.15 + 0.75 * smoothstep(0.62, 0.25, p.y) + 0.5 * _bump(p.y, 0.5, 0.08) * smoothstep(0.0, 0.08, p.z)
		+ 0.45 * smoothstep(0.42, 0.56, absf(p.x)) + 0.25 * _bump(p.y, 0.95, 0.07) * smoothstep(0.0, -0.1, p.z), 0.0, 1.0)


static func _glove_weights(p: Vector3, s: float) -> Dictionary:
	var out := {SuitRig.bone(SuitRig.HAND, s): 1.0}
	SuitRig._shift(out, SuitRig.bone(SuitRig.FORE, s), 0.65 * smoothstep(-0.005, 0.06, p.y))
	var thumb := _limb(p, SuitRig.THUMB_AT, SuitRig.THUMB_AT + Vector3(0.036, -0.062, 0.022), 0.022, 0.0178)
	var tip := smoothstep(0.0, 0.03, (p - SuitRig.THUMB_AT).dot(Vector3(0.036, -0.062, 0.022).normalized()))
	if p.x > 0.05 and thumb < 0.006:
		SuitRig._shift(out, SuitRig.bone(SuitRig.THUMB, s), tip)
	else:
		SuitRig._shift(out, SuitRig.bone(SuitRig.FINGERS, s), smoothstep(-0.09, -0.112, p.y))
		SuitRig._shift(out, SuitRig.bone(SuitRig.TIPS, s), smoothstep(-0.139, -0.159, p.y))
	return out


## A band round a limb.
func _band(at: Vector3, way: Vector3, wide: float, skin: Callable, color := CLOTH, kind := KIND.trim) -> void:
	var across := way.cross(Vector3.BACK).normalized()
	var round_ := way.cross(across)
	var points := PackedVector3Array()
	for i in 17:
		points.append(at + (across * cos(TAU * i / 16.0) + round_ * sin(TAU * i / 16.0)) * 0.1)
	_strip(_suit, points, wide, 0.0055, color, kind, skin, 20, true)


# --- Moss ----------------------------------------------------------------------------------

func _moss(p: Vector3) -> float:
	var x := absf(p.x)
	var q := Vector3(x, p.y, p.z)
	var out := _limb(p, Vector3(0, -0.21, -0.02), Vector3(0, -0.03, -0.005), 0.098, 0.104)
	out = _join(out, _blob(p, Vector3(0, 0.0, -0.008), Vector3(0.166, 0.118, 0.172)), 0.03)
	out = _join(out, _blob(p, Vector3(0, -0.03, 0.115), Vector3(0.143, 0.074, 0.11)), 0.045)
	out = _join(out, _blob(p, Vector3(0, -0.088, 0.07), Vector3(0.122, 0.052, 0.112)), 0.02)
	out = _join(out, _blob(q, Vector3(0.12, -0.045, 0.137), Vector3(0.034, 0.034, 0.052)), 0.025)
	# Under the eyestalks, and up them.
	out = _join(out, _blob(q, MossHead.STALK - Vector3(0, 0.025, 0), Vector3(0.056, 0.05, 0.056)), 0.035)
	out = _join(out, _limb(q, MossHead.STALK, MossHead.STALK_BEND, 0.037, 0.0295), 0.02)
	out = _join(out, _limb(q, MossHead.STALK_BEND, MossHead.EYE - Vector3(0, 0.03, 0), 0.0295, 0.033), 0.01)
	var up := smoothstep(0.1, 0.16, p.y)
	# Folds round the neck, rings up the stalks, and the wrinkles of old skin.
	var warp := _lumps.get_noise_3dv(p * 1.4)
	out -= 0.0045 * _bump(p.y, -0.15, 0.035) * _crease(p.y / 0.03 + warp)
	out -= 0.0022 * up * _crease(p.y / 0.0165 + warp * 1.2)
	out -= (1.0 - up) * (0.0042 * _lumps.get_noise_3dv(p * 1.5) + 0.0014 * _crease(_lumps.get_noise_3dv(p * Vector3(1.1, 2.2, 1.1)) * 2.2) * smoothstep(0.16, 0.0, p.z))
	for wart in _warts:
		out = _join(out, Vector3(p.x, p.y, p.z).distance_to(Vector3(wart.x, wart.y, wart.z)) - wart.w, 0.008)
	# The mouth: a long, flat, tired line with a lip under it.
	var line := -0.066 + 0.012 * x / 0.13 - 0.014 * smoothstep(0.1, 0.15, x)
	var mouth := absf(p.y - line)
	out += 0.011 * exp(-pow(mouth / 0.0062, 2.0)) * smoothstep(0.02, 0.06, p.z)
	out -= 0.004 * _bump(p.y, line - 0.016, 0.01) * smoothstep(0.02, 0.06, p.z)
	return out + 0.012 * _nostril(p)


static func _nostril(p: Vector3) -> float:
	return exp(-(Vector2(absf(p.x), p.y) - Vector2(0.031, -0.014)).length_squared() / 0.00009) * smoothstep(0.1, 0.15, p.z)


var _warts: Array[Vector4] = []


func _make_moss() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	for i in 16:
		var turn := random.randf_range(-PI, PI)
		var high := random.randf_range(0.15, 1.35)
		var out := Vector3(sin(turn) * cos(high) * 0.166, sin(high) * 0.118, cos(turn) * cos(high) * 0.172 - 0.008)
		_warts.append(Vector4(out.x, out.y, out.z, random.randf_range(0.006, 0.0125)))
	_begin()
	_shade = _moss
	var tint := func(p: Vector3) -> Array:
		var spots := clampf(0.5 + 1.1 * _lumps.get_noise_3dv(p * 1.7 + Vector3(3, 1, 0)) + 0.35 * _fine.get_noise_3dv(p), 0.0, 1.0)
		var color := MossHead.DARK_SKIN.lerp(MossHead.SKIN, smoothstep(0.25, 0.75, spots))
		# Paler underneath, and darker on top.
		color = color.lerp(MossHead.PALE_SKIN, 0.6 * smoothstep(-0.05, -0.11, p.y) * smoothstep(-0.05, 0.08, p.z))
		color = color.lerp(MossHead.DARK_SKIN, 0.35 * smoothstep(0.04, 0.1, p.y))
		var line := -0.066 + 0.012 * absf(p.x) / 0.13 - 0.014 * smoothstep(0.1, 0.15, absf(p.x))
		var dark := exp(-pow((p.y - line) / 0.0048, 2.0)) * smoothstep(0.02, 0.05, p.z) \
			+ _nostril(p)
		return [color.lerp(MossHead.MOUTH, clampf(dark, 0.0, 1.0)), KIND.skin, 0.2]
	var skin := func(p: Vector3) -> Dictionary:
		var s := 1.0 if p.x > 0.0 else -1.0
		var up := MossHead.EYE - MossHead.STALK
		var along := (Vector3(absf(p.x), p.y, p.z) - MossHead.STALK).dot(up) / up.length_squared()
		var out := {MossHead.HEAD: 1.0}
		if p.y > MossHead.STALK.y - 0.01:
			SuitRig._shift(out, MossHead.bone(MossHead.LOW, s), smoothstep(0.02, 0.4, along))
			SuitRig._shift(out, MossHead.bone(MossHead.HIGH, s), smoothstep(0.4, 0.85, along))
		return out
	_wrap(_moss, AABB(Vector3(-0.2, -0.24, -0.2), Vector3(0.4, 0.6, 0.46)), 0.0092, tint, skin)
	for s: float in [-1.0, 1.0]:
		var eye := SuitRig.on_side(MossHead.EYE, s)
		_shade = Callable()
		_dome(eye, MossHead.EYE_SIZE, -PI / 2.0, PI / 2.0, func(_p: Vector3) -> Array: return [Color.WHITE, KIND.eye, 0.0],
			MossHead.bone(MossHead.BALL, s))
		# Lids like shells round the ball, and skin behind it. The upper one hangs half shut.
		var lid := func(p: Vector3) -> Array:
			var spots := clampf(0.5 + 1.2 * _lumps.get_noise_3dv(p * 2.5), 0.0, 1.0)
			return [MossHead.DARK_SKIN.lerp(MossHead.SKIN, spots * 0.7), KIND.skin, 0.2]
		_dome(eye, MossHead.EYE_SIZE + 0.0055, 0.12, PI / 2.0, lid, MossHead.bone(MossHead.UPPER, s), 0.0035)
		_dome(eye, MossHead.EYE_SIZE + 0.0045, -PI / 2.0, -0.72, lid, MossHead.bone(MossHead.HIGH, s), 0.003)
		_dome(eye, MossHead.EYE_SIZE + 0.003, 0.1, PI / 2.0, lid, MossHead.bone(MossHead.HIGH, s), 0.002, Basis(Vector3.RIGHT, -PI / 2.0))
	_save("moss.res")


## Part of a ball between two heights in radians, with a rolled edge `lip` thick if it isn't
## closed there.
func _dome(at: Vector3, size: float, from: float, to: float, look: Callable, bone: int, lip := 0.0, tip := Basis.IDENTITY) -> void:
	const AROUND := 20
	var rows: Array[Vector3] = []  # Height, size, and how far the normal turns to the edge.
	var steps := 5 if lip > 0.0 else 10
	for i in steps + 1:
		rows.append(Vector3(lerpf(from, to, float(i) / steps), size, 0.0))
	if lip > 0.0:
		var low := absf(from) < absf(to)
		for k: Array in [[lip * 0.35, 0.75], [-lip * 0.2, 1.45], [-lip - 0.003, 1.6]]:
			var edge := Vector3(from if low else to, size + k[0], -k[1] if low else k[1])
			if low:
				rows.push_front(edge)
			else:
				rows.append(edge)
	var first: int = _arrays[0].size()
	for row in rows:
		for j in AROUND + 1:
			var turn := TAU * j / AROUND
			var way := tip * Vector3(sin(turn) * cos(row.x), sin(row.x), cos(turn) * cos(row.x))
			var normal := tip * Vector3(sin(turn) * cos(row.x + row.z), sin(row.x + row.z), cos(turn) * cos(row.x + row.z))
			_vertex(at + way * row.y, normal, look.call(at + way * row.y), {bone: 1.0}, 1.0, way)
	for i in rows.size() - 1:
		for j in AROUND:
			var a := first + i * (AROUND + 1) + j
			var b := a + AROUND + 1
			_arrays[6].append_array([a, b, a + 1, a + 1, b, b + 1])


# --- Meshes --------------------------------------------------------------------------------

func _begin() -> void:
	# Vertices, normals, colors, places, normals at rest, [bones, shares], indices.
	_arrays = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array(), PackedByteArray(),
		[PackedInt32Array(), PackedFloat32Array()], PackedInt32Array()]


## `place` is what the shader takes for its place at rest, if not `at`.
func _vertex(at: Vector3, normal: Vector3, look: Array, weights: Dictionary, light: float, place: Variant = null) -> void:
	_arrays[0].append(at)
	_arrays[1].append(normal)
	var color: Color = look[0]
	color.a = look[1] / 255.0
	_arrays[2].append(color)
	var rest: Vector3 = at if place == null else place
	_arrays[3].append_array([rest.x, rest.y, rest.z, look[2]])
	for value: float in [normal.x, normal.y, normal.z, light * 2.0 - 1.0]:
		_arrays[4].append(roundi(clampf(value, -1.0, 1.0) * 127.0) & 0xff)
	var ids := weights.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return weights[a] > weights[b])
	ids = ids.slice(0, 4)
	var sum := 0.0
	for id: int in ids:
		sum += weights[id]
	for i in 4:
		_arrays[5][0].append(ids[i] if i < ids.size() else 0)
		_arrays[5][1].append(weights[ids[i]] / sum if i < ids.size() else 0.0)


static func _slope(field: Callable, p: Vector3) -> Vector3:
	const E := 0.0016
	return Vector3(field.call(p + Vector3(E, 0, 0)) - field.call(p - Vector3(E, 0, 0)),
		field.call(p + Vector3(0, E, 0)) - field.call(p - Vector3(0, E, 0)),
		field.call(p + Vector3(0, 0, E)) - field.call(p - Vector3(0, 0, E))) / (2.0 * E)


## How much light gets to a point, 0 to 1: less where other parts are close by.
func _light(p: Vector3, normal: Vector3) -> float:
	if not _shade.is_valid():
		return 1.0
	var hidden := 0.0
	for step: Array in [[0.012, 1.0], [0.035, 0.75], [0.08, 0.5]]:
		hidden += step[1] * clampf((step[0] - _shade.call(p + normal * step[0])) / step[0], 0.0, 1.0)
	return clampf(1.0 - hidden * 0.62, 0.0, 1.0)


## Wraps a field in a mesh with cells of `cell` meters. `look` gives each point's color,
## kind and dirt, `skin` its bones. `at` puts it in its place, mirrored first if asked.
func _wrap(field: Callable, box: AABB, cell: float, look: Callable, skin: Callable, at := Transform3D.IDENTITY, mirrored := false) -> void:
	var n := Vector3i((box.size / cell).ceil()) + Vector3i.ONE
	var slices: Array[PackedFloat32Array] = []
	slices.resize(n.z)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(k: int) -> void:
		var slice := PackedFloat32Array()
		slice.resize(n.x * n.y)
		for j in n.y:
			for i in n.x:
				slice[j * n.x + i] = field.call(box.position + Vector3(i, j, k) * cell)
		slices[k] = slice, n.z, 6))
	# One vertex in every cell the surface goes through, and a face for every edge it cuts.
	var ids := {}
	var points := PackedVector3Array()
	for k in n.z - 1:
		for j in n.y - 1:
			for i in n.x - 1:
				var sum := Vector3.ZERO
				var cuts := 0
				var corner := PackedFloat32Array()
				for c in 8:
					corner.append(slices[k + (c >> 2)][(j + (c >> 1 & 1)) * n.x + i + (c & 1)])
				for axis in 3:
					for c in 8:
						if c >> axis & 1:
							continue
						var a := corner[c]
						var b := corner[c | 1 << axis]
						if (a < 0.0) != (b < 0.0):
							var way := Vector3(c & 1, c >> 1 & 1, c >> 2)
							way[axis] = a / (a - b)
							sum += way
							cuts += 1
				if cuts:
					ids[Vector3i(i, j, k)] = points.size()
					points.append(box.position + (Vector3(i, j, k) + sum / cuts) * cell)
	var made := []
	made.resize(points.size())
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		var p := points[i]
		for step in 2:
			var slope := _slope(field, p)
			p -= slope * (field.call(p) / maxf(slope.length_squared(), 0.2)) * 0.8
		var normal := _slope(field, p).normalized()
		var end := Vector3(-p.x, p.y, p.z) if mirrored else p
		var out := Vector3(-normal.x, normal.y, normal.z) if mirrored else normal
		made[i] = [at * end, at.basis * out, look.call(p), skin.call(p), _light(p, normal)], points.size(), 6))
	var first: int = _arrays[0].size()
	for v: Array in made:
		_vertex(v[0], v[1], v[2], v[3], v[4])
	for cell_at: Vector3i in ids:
		for axis in 3:
			var u := (axis + 1) % 3
			var w := (axis + 2) % 3
			if cell_at[u] == 0 or cell_at[w] == 0:
				continue
			var a := slices[cell_at.z][cell_at.y * n.x + cell_at.x]
			var to := cell_at
			to[axis] += 1
			var b := slices[to.z][to.y * n.x + to.x]
			if (a < 0.0) == (b < 0.0):
				continue
			var corners := []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var c := cell_at
				c[u] -= step.x
				c[w] -= step.y
				corners.append(first + ids[c])
			if (a < 0.0) == mirrored:
				corners.reverse()
			_arrays[6].append_array([corners[0], corners[2], corners[1], corners[0], corners[3], corners[2]])


## A strap `wide` and `thick`, along the smooth curve through `points`, laid on a field.
func _strip(field: Callable, points: PackedVector3Array, wide: float, thick: float, color: Color, kind: int, skin: Callable, steps := 40, closed := false) -> void:
	const ACROSS: Array[Array] = [[-1.0, -0.5], [-0.95, 0.8], [-0.7, 1.05], [0.0, 1.1], [0.7, 1.05], [0.95, 0.8], [1.0, -0.5]]
	var middles := PackedVector3Array()
	if closed:
		points.remove_at(points.size() - 1)
	for i in steps + 1:
		middles.append(_onto(field, CrewMesh._curve(points, closed, float(i) / steps), 0.0))
	# Pulled tight, so that it doesn't wander from fold to fold.
	for pass_ in 6:
		var loose := middles.duplicate()
		for i in range(0 if closed else 1, steps + (1 if closed else 0)):
			var before := loose[i - 1] if i > 0 else loose[steps - 1]
			var after := loose[i + 1] if i < steps else loose[1]
			middles[i] = loose[i].lerp((before + after) / 2.0, 0.6)
	var first: int = _arrays[0].size()
	for i in steps + 1:
		var before := middles[i - 1] if i > 0 else middles[steps - 1] if closed else middles[0]
		var after := middles[i + 1] if i < steps else middles[1] if closed else middles[steps]
		var along := (after - before).normalized()
		var out := _slope(field, _onto(field, middles[i], 0.0)).normalized()
		var side := along.cross(out).normalized()
		out = side.cross(along)
		var row := PackedVector3Array()
		for step in ACROSS:
			# Straight out from there: never sideways.
			var at: Vector3 = middles[i] + side * wide / 2.0 * step[0] + out * 0.03
			for look in 8:
				at -= out * (field.call(at) - thick * step[1]) * 0.9
			row.append(at)
		for j in ACROSS.size():
			var over := row[mini(j + 1, row.size() - 1)] - row[maxi(j - 1, 0)]
			var normal := over.cross(along).normalized()
			if normal.dot(out) < -0.2:
				normal = -normal
			var light := _light(row[j], normal) * (0.55 if ACROSS[j][1] < 0.0 else 1.0)
			_vertex(row[j], normal, [color, kind, _dirt(row[j])], skin.call(row[j]), light)
	for i in steps:
		for j in ACROSS.size() - 1:
			var a := first + i * ACROSS.size() + j
			var b := a + ACROSS.size()
			_arrays[6].append_array([a, b, a + 1, a + 1, b, b + 1])


## The nearest point that's `over` a field's surface.
static func _onto(field: Callable, p: Vector3, over: float) -> Vector3:
	for i in 5:
		var slope := _slope(field, p)
		p -= slope * ((field.call(p) - over) / maxf(slope.length_squared(), 0.3))
	return p


func _save(file: String) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _arrays[0]
	arrays[Mesh.ARRAY_NORMAL] = _arrays[1]
	arrays[Mesh.ARRAY_COLOR] = _arrays[2]
	arrays[Mesh.ARRAY_CUSTOM0] = _arrays[3]
	arrays[Mesh.ARRAY_CUSTOM1] = _arrays[4]
	arrays[Mesh.ARRAY_BONES] = _arrays[5][0]
	arrays[Mesh.ARRAY_WEIGHTS] = _arrays[5][1]
	arrays[Mesh.ARRAY_INDEX] = _arrays[6]
	const FORMAT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var made := ImporterMesh.new()
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", FORMAT)
	made.generate_lods(25.0, 60.0, [])
	var mesh := made.get_mesh()
	print("%s: %d vertices, %d triangles, %d lods, %s" % [file, _arrays[0].size(), _arrays[6].size() / 3,
		made.get_surface_lod_count(0), error_string(ResourceSaver.save(mesh, DIR + file, ResourceSaver.FLAG_COMPRESS))])
