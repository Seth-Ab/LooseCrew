extends Node3D
## The outside of the Jerry-Rig on top of its hull: salvaged plates, the ship's
## name, and what's bolted on. The hull shapes under it, in
## jerry_rig_exterior.tscn, are what collides. This is only looks, all in one mesh
## on the exterior's visual layer, and it's the same on every launch.

const EXTERIOR_LAYER := 2
const PLATE_DEPTH := 0.06
const GAP := 0.09

## The Body polygon in the exterior scene, and where it starts and ends.
const BODY: Array[Vector2] = [Vector2(-6.8, -1.3), Vector2(6.8, -1.3), Vector2(8.6, 0), Vector2(8.6, 3),
	Vector2(7.7, 3.9), Vector2(7.7, 6.9), Vector2(6.7, 7.9), Vector2(-6.7, 7.9), Vector2(-7.7, 6.9),
	Vector2(-7.7, 3.9), Vector2(-8.6, 3), Vector2(-8.6, 0)]
const BODY_AFT := 12.45
const BODY_LENGTH := 19.9
const ROOF := 6  # The roof's place in BODY.

const DONORS: Array[String] = ["teal", "bone", "olive", "navy", "bone", "plum"]
## Percent of the plates in each color. The rest are "hull".
const DONOR_SHARE := 13
const HULL2_SHARE := 29
const HULL3_SHARE := 18

const NAME := "JERRY-RIG"
const LETTER_STEP := 1.42
const LETTER_PLATE := Vector2(1.28, 1.75)
## Where the middle of the name is, on the side of the hull.
const NAME_AT := Vector3(7.77, 5.35, 2)
## Each letter's plate, how far it leans and how far off the line it is.
const LETTER_TINTS: Array[String] = ["bone", "teal", "bone", "navy", "brass", "tape", "plum", "bone", "olive"]
const LETTER_LEANS: Array[float] = [0.04, -0.05, 0.02, 0.07, -0.03, 0.0, -0.06, 0.05, -0.02]
const LETTER_RISES: Array[float] = [0.0, 0.12, -0.06, 0.1, -0.1, 0.0, 0.08, -0.05, 0.1]

const WindowView := preload("res://scripts/ship/window_view.gd")
const SERIF := preload("res://assets/fonts/stix_two/STIXTwoText.ttf")
const MONO := preload("res://assets/fonts/source_code_pro/SourceCodePro-Bold.ttf")

const POD := Vector3(9.6, 1.2, 0)
const SPONSON := Vector3(9, 1.5, -4.5)
const ALONG_Y := Vector3(PI / 2.0, 0, 0)  # Lays something that stands along Y down along Z.

var _plates := 0


func _ready() -> void:
	var kit := ShipKit.new()
	_hull(kit)
	_window(kit)
	for side: float in [-1.0, 1.0]:
		_name(kit, side)
		_sponson(kit, side)
		_roof_rail(kit, side)
	_port_pod(kit)
	_starboard_pod(kit)
	_spine(kit)
	var mesh := kit.build("Mesh")
	(mesh as VisualInstance3D).layers = EXTERIOR_LAYER
	add_child(mesh)


# --- Plates ----------------------------------------------------------------------

func _hull(kit: ShipKit) -> void:
	# The belly is left bare.
	for i in range(1, BODY.size()):
		var from := BODY[i]
		var across := BODY[(i + 1) % BODY.size()] - from
		var rows := 5 if i == ROOF else (2 if across.length() > 2.5 else 1)
		_facet(kit, Vector3(from.x, from.y, BODY_AFT), Vector3(0, 0, -BODY_LENGTH), Vector3(across.x, across.y, 0),
			9 if i % 2 else 8, rows, Rect2(0, 0.35, 1, 0.3) if i == ROOF else Rect2())
	for side: float in [-1.0, 1.0]:
		var aft := Vector3(side * 7.6, -1, -7.25)
		var fore := Vector3(side * 5.7, -1, -14.5)
		var from := aft if side > 0.0 else fore
		_facet(kit, from, (fore if side > 0.0 else aft) - from, Vector3(0, 4.9, 0), 4, 2)
	_facet(kit, Vector3(5.7, -1, -14.5), Vector3(-11.4, 0, 0), Vector3(0, 4.9, 0), 5, 3, Rect2(0.2, 0.4, 0.6, 0.3))
	_facet(kit, Vector3(4.6, 3.85, -12.8), Vector3(-9.2, 0, 0), Vector3(0, 4, 5.5), 4, 3)


## Covers the flat face from `corner` along `u` and `v` (u x v points out) with
## plates. `bare` is the part to leave out, as fractions of the face.
func _facet(kit: ShipKit, corner: Vector3, u: Vector3, v: Vector3, columns: int, rows: int, bare := Rect2()) -> void:
	var size := Vector2(u.length() / columns - GAP, v.length() / rows - GAP)
	var turn := Basis(u.normalized(), v.normalized(), u.cross(v).normalized())
	for i in columns:
		for j in rows:
			var tint := _next_tint()
			var middle := Vector2((i + 0.5) / columns, (j + 0.5) / rows)
			if not bare.has_point(middle):
				kit.panel(tint, size, Transform3D(turn, corner + u * middle.x + v * middle.y), PLATE_DEPTH, 0.1)


## Scatters the colors by the plate's number, so every launch has the same ship.
func _next_tint() -> String:
	_plates += 1
	var roll := ((_plates * 2654435761) & 0xFFFFFFFF) % 100
	if roll < DONOR_SHARE:
		return DONORS[(_plates * 7) % DONORS.size()]
	if roll < DONOR_SHARE + HULL2_SHARE:
		return "hull2"
	return "hull3" if roll < DONOR_SHARE + HULL2_SHARE + HULL3_SHARE else "hull"


# --- The name ----------------------------------------------------------------------

## Reads from left to right on either side of the ship.
func _name(kit: ShipKit, side: float) -> void:
	var serif := FontVariation.new()
	serif.base_font = SERIF
	serif.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	var faces: Array = [[CrewSuit.font(900), Vector2(0.92, 1.25)], [serif, Vector2(0.95, 1.2)], [MONO, Vector2(0.74, 1.4)]]
	for i in NAME.length():
		var along := (i - (NAME.length() - 1) / 2.0) * LETTER_STEP
		var place := ShipKit.at(side * NAME_AT.x, NAME_AT.y + LETTER_RISES[i], NAME_AT.z - side * along,
			Vector3(0, side * PI / 2.0, LETTER_LEANS[i]))
		var tint := LETTER_TINTS[i]
		if NAME[i] == "-":
			kit.block(tint, Vector3(1.0, 0.28, 0.1), place * ShipKit.at(0, 0, 0.02), 0.03)
			continue
		kit.panel(tint, LETTER_PLATE, place, 0.09, 0.08)
		var face: Array = faces[i % faces.size()]
		var size: Vector2 = face[1]
		if NAME[i] == "I":
			size.x *= 0.6
		kit.big_letters("ink" if tint in ["bone", "brass"] else "pale", NAME[i], face[0], size, place * ShipKit.at(0, 0, 0.092))
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				kit.cylinder("steel", 0.05, 0.05, place * ShipKit.at(x * 0.54, y * 0.77, 0.1, ALONG_Y), -1.0, ShipKit.GLOSS, 8)


# --- Bolted on ------------------------------------------------------------------------

## Five warm panes, the same size and in line with the ones on the bridge.
func _window(kit: ShipKit) -> void:
	kit.block("dark", Vector3(7.1, 1.75, 0.22), ShipKit.at(0, 1.9, -14.52), 0.12)
	var half: Vector2 = WindowView.PANE / 2.0
	var cut: Vector2 = half - Vector2.ONE * WindowView.CORNER
	var pane := PackedVector2Array([Vector2(cut.x, -half.y), Vector2(half.x, -cut.y), Vector2(half.x, cut.y),
		Vector2(cut.x, half.y), Vector2(-cut.x, half.y), Vector2(-half.x, cut.y), Vector2(-half.x, -cut.y), Vector2(-cut.x, -half.y)])
	for x: float in WindowView.PANES:
		kit.cutout("window", pane, 0.03, ShipKit.at(x, 1.9, -14.632), ShipKit.GLOW)
	kit.block("door", Vector3(7.3, 0.16, 0.44), ShipKit.at(0, 2.85, -14.63), 0.05)


## A gun mount with no gun, capped and taped.
func _sponson(kit: ShipKit, side: float) -> void:
	for x: float in [8.7, 10.2]:
		kit.drum("frame", 2.02, 0.32, ShipKit.at(side * x, SPONSON.y, SPONSON.z, Vector3(0, PI / 2.0, 0)))
	kit.cylinder("bone", 0.8, 0.22, ShipKit.at(side * POD.x, 3.8, SPONSON.z), 0.62, ShipKit.MATTE)
	kit.torus("tape", 0.8, 0.045, ShipKit.at(side * POD.x, 3.76, SPONSON.z), ShipKit.MATTE)


func _port_pod(kit: ShipKit) -> void:
	_pod(kit, -1.0, 3.1, [4.6, 8.4, 12.4], "frame")
	var patch := ShipKit.at(-POD.x - 1.24, POD.y, 6.4)
	kit.block("bone", Vector3(0.1, 1, 1.5), patch, 0.03)
	kit.block("tape", Vector3(0.12, 0.09, 1.9), patch * ShipKit.at(-0.03, 0.3, 0, Vector3(0.25, 0, 0)), 0.02)
	kit.block("tape", Vector3(0.12, 0.09, 1.9), patch * ShipKit.at(-0.03, -0.3, 0, Vector3(-0.2, 0, 0)), 0.02)


## The olive one is 9.2 m. A bone collar makes up the rest of the hull's 10 m.
func _starboard_pod(kit: ShipKit) -> void:
	_pod(kit, 1.0, 3.1, [5.6, 7.0, 10.2, 12.6], "bone")
	kit.drum("bone", 1.32, 0.8, ShipKit.at(POD.x, POD.y, 3.9))


func _pod(kit: ShipKit, side: float, nose: float, bands: Array[float], band_tint: String) -> void:
	kit.drum("bone", 1.3, 0.9, ShipKit.at(side * POD.x, POD.y, nose, Vector3(0, PI, 0)), 0.8)
	for z in bands:
		kit.drum(band_tint, 1.4, 0.3, ShipKit.at(side * POD.x, POD.y, z))
	kit.torus("frame", 0.98, 0.06, ShipKit.at(side * POD.x, POD.y, 14.6, ALONG_Y), ShipKit.MATTE)
	kit.cylinder("ink", 0.7, 0.1, ShipKit.at(side * POD.x, POD.y, 13.55, ALONG_Y), -1.0, ShipKit.MATTE)
	for z: float in [5.5, 11.4]:
		kit.block("dark", Vector3(1.6, 0.5, 0.7), ShipKit.at(side * 8.7, 1.4, z), 0.1)


func _roof_rail(kit: ShipKit, side: float) -> void:
	kit.cylinder("grip", 0.05, 12.0, ShipKit.at(side * 7.95, 7.25, 2.5, ALONG_Y))
	for i in 5:
		kit.cylinder("dark", 0.04, 0.4, ShipKit.at(side * 7.8, 7.15, -3 + i * 2.75, Vector3(0, 0, side * 0.9)))


func _spine(kit: ShipKit) -> void:
	kit.cylinder("steel", 0.05, 3.4, ShipKit.at(-1, 10.6, -2.6))
	kit.cylinder("steel", 0.03, 2.2, ShipKit.at(-0.3, 10, -2.3, Vector3(0, 0, -0.12)))
	for i in 4:
		kit.cylinder("steel", 0.025, 1.3 - 0.22 * i, ShipKit.at(-1, 10.6 + i * 0.45, -2.6, Vector3(0, 0, PI / 2.0)))
	kit.ball("beacon", 0.1, ShipKit.at(-1, 12.35, -2.6), ShipKit.GLOW)
	for i in 6:
		kit.block("dark", Vector3(2.6, 0.14, 0.5), ShipKit.at(0, 9.05, 3.4 + i * 0.9), 0.04)
	# Where a sensor dish would go.
	for z: float in [-0.2, 1.6]:
		kit.block("steel", Vector3(1.6, 0.12, 0.5), ShipKit.at(0, 9.05, z), 0.03)
