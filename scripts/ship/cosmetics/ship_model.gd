extends CosmeticModel
## A 1:100 model of the first Jerry-Rig, side on, on a small stand.
##
## It's a copy of how the ship looked at commit 4dbdb84, on day one, and not a view
## of the real one: it has its own shapes and numbers, and must never load
## jerry_rig_exterior.tscn, jerry_rig_hull.gd or anything else that draws the ship.
## Those will change as the ship does, and this mustn't.
##
## Everything on the ship is written in the ship's own meters (bow -Z, port -X), and
## _ship shrinks it and turns its port side to the room. What nobody can see at this
## size is left out: bolts, gaps between plates, brackets. The thinnest rods are a
## little thicker than true, or they'd flicker. The strip over the window and the
## roof rails are brick and brass, because the real ones' colors carry a meaning.

const SCALE := 0.01
## The bottom of the hull is this far above the shelf.
const LIFT := 0.042
const BELLY := -1.3
const LYING := Vector3(PI / 2.0, 0, 0)  # Turns what stands along Y to run along Z.

## The body from the stern, and where it starts and ends.
const BODY: Array[Vector2] = [Vector2(-6.8, BELLY), Vector2(6.8, BELLY), Vector2(8.6, 0), Vector2(8.6, 3),
	Vector2(7.7, 3.9), Vector2(7.7, 6.9), Vector2(6.7, 7.9), Vector2(-6.7, 7.9), Vector2(-7.7, 6.9),
	Vector2(-7.7, 3.9), Vector2(-8.6, 3), Vector2(-8.6, 0)]
const BODY_AFT := 12.45
const BODY_FORE := -7.45
const ENGINE_BLOCK: Array[Vector2] = [Vector2(-6.2, -0.9), Vector2(6.2, -0.9), Vector2(7.6, 0.3), Vector2(7.6, 6.6),
	Vector2(6.4, 7.5), Vector2(-6.4, 7.5), Vector2(-7.6, 6.6), Vector2(-7.6, 0.3)]
const SPINE: Array[Vector2] = [Vector2(-2.2, 7.8), Vector2(2.2, 7.8), Vector2(2.2, 8.4), Vector2(1.6, 9),
	Vector2(-1.6, 9), Vector2(-2.2, 8.4)]

## What each letter in the patchwork below stands for.
const PLATES := {"1": "hull", "2": "hull2", "3": "hull3", ".": "frame", "t": "teal", "b": "bone", "o": "olive",
	"n": "navy", "p": "plum"}
## The plates on each side of BODY, from its second (the first is the belly), stern
## to bow. A side with more than one row starts at its first corner.
const BODY_PLATES: Array[Array] = [["1213213o1"], ["211b3112", "1231b231"], ["3n12t1213"],
	["231p231b", "1o211231"], ["2b1213213"], ["t23311t2", "11p22311", "........", "122311n2", "111b2311"],
	["3p12o1213"], ["2311231n", "1b211231"], ["213213p12"], ["o231b211", "11231b23"], ["213n12t12"]]
## The bow's, as seen from in front of each side: left to right, the lowest row first.
const BOW_PORT: Array = ["1231", "31o2"]
const BOW_STARBOARD: Array = ["1231", "1123"]
const BOW_FRONT: Array = ["b1111", "1...2", "222t1"]
const ROOF_SLOPE: Array = ["3322", "2op1", "1113"]

const NAME := "JERRY-RIG"
const LETTER_STEP := 1.42
const LETTER_TINTS: Array[String] = ["bone", "teal", "bone", "navy", "brass", "tape", "plum", "bone", "olive"]
const LETTER_LEANS: Array[float] = [0.04, -0.05, 0.02, 0.07, -0.03, 0.0, -0.06, 0.05, -0.02]
const LETTER_RISES: Array[float] = [0.0, 0.12, -0.06, 0.1, -0.1, 0.0, 0.08, -0.05, 0.1]
const SERIF := preload("res://assets/fonts/stix_two/STIXTwoText.ttf")
const MONO := preload("res://assets/fonts/source_code_pro/SourceCodePro-Bold.ttf")

var _kit := ShipKit.new()
## From the ship's meters to the model's.
var _ship := Transform3D(Basis(Vector3.UP, PI / 2.0).scaled(Vector3.ONE * SCALE), Vector3(0, LIFT - BELLY * SCALE, 0))


func _ready() -> void:
	_stand()
	_body()
	_bow()
	_spine()
	_stern()
	for side: float in [-1.0, 1.0]:
		_name(side)
		_sponson(side)
		_pod(side)
		_roof_rail(side)
	add_child(_kit.build("Model"))


func _stand() -> void:
	_kit.block("dark", Vector3(0.17, 0.018, 0.09), ShipKit.at(0, 0.009, 0), 0.004)
	# Two posts, from inside the base to just inside the hull.
	for x: float in [-0.05, 0.05]:
		_kit.shape("dark", CrewMesh.box(Vector3(0.012, LIFT - 0.014, 0.05)), ShipKit.at(x, LIFT / 2.0 + 0.009, 0))
	_kit.shape("brass", CrewMesh.box(Vector3(0.05, 0.01, 0.002)), ShipKit.at(0, 0.009, 0.0455))


# --- The hull ----------------------------------------------------------------------

func _body() -> void:
	_ends("frame", BODY, BODY_FORE, BODY_AFT)
	var aft := Vector3(0, 0, BODY_AFT)
	var length := Vector3(0, 0, BODY_FORE - BODY_AFT)
	for i in BODY.size():
		var from := BODY[i]
		var across := BODY[(i + 1) % BODY.size()] - from
		_plates(["."] if i == 0 else BODY_PLATES[i - 1], aft + Vector3(from.x, from.y, 0), length,
			Vector3(across.x, across.y, 0))


func _bow() -> void:
	const AFT := Vector2(7.6, -7.25)
	const FORE := Vector2(5.7, -14.5)
	var up := Vector3(0, 4.9, 0)
	var port_aft := Vector3(-AFT.x, -1, AFT.y)
	var port_fore := Vector3(-FORE.x, -1, FORE.y)
	var aft := Vector3(AFT.x, -1, AFT.y)
	var fore := Vector3(FORE.x, -1, FORE.y)
	_plates(BOW_PORT, port_fore, port_aft - port_fore, up)
	_plates(BOW_STARBOARD, aft, fore - aft, up)
	_plates(BOW_FRONT, fore, port_fore - fore, up)
	_face("frame", [port_aft + up, aft + up, fore + up, port_fore + up])
	_face("frame", [port_aft, port_fore, fore, aft])

	# The sloped roof behind the window.
	const HALF := 4.6
	_plates(ROOF_SLOPE, Vector3(HALF, 3.85, -12.8), Vector3(-2.0 * HALF, 0, 0), Vector3(0, 4, 5.5))
	_face("hull2", [Vector3(HALF, 3.85, -7.3), Vector3(HALF, 3.85, -12.8), Vector3(HALF, 7.85, -7.3)])
	_face("hull2", [Vector3(-HALF, 3.85, -12.8), Vector3(-HALF, 3.85, -7.3), Vector3(-HALF, 7.85, -7.3)])

	# Five warm panes, which don't glow.
	_box("dark", Vector3(7.1, 1.75, 0.22), ShipKit.at(0, 1.9, -14.52))
	for x: float in [-2.45, -1.22, 0.0, 1.22, 2.45]:
		var pane: Array[Vector3] = []
		for corner: Vector2 in [Vector2(0.31, -0.51), Vector2(0.55, -0.27), Vector2(0.55, 0.27), Vector2(0.31, 0.51),
				Vector2(-0.31, 0.51), Vector2(-0.55, 0.27), Vector2(-0.55, -0.27), Vector2(-0.31, -0.51)]:
			pane.append(Vector3(x - corner.x, 1.9 + corner.y, -14.67))
		_face("window", pane)
	_box("brick", Vector3(7.3, 0.16, 0.44), ShipKit.at(0, 2.85, -14.63))


func _spine() -> void:
	const FORE := -5.0
	const AFT := 10.5
	_ends("tug", SPINE, FORE, AFT)
	for i in SPINE.size():
		var from := SPINE[i]
		var to := SPINE[(i + 1) % SPINE.size()]
		_face("tug", [Vector3(from.x, from.y, AFT), Vector3(from.x, from.y, FORE), Vector3(to.x, to.y, FORE), Vector3(to.x, to.y, AFT)])
	for i in 6:
		_box("dark", Vector3(2.6, 0.14, 0.5), ShipKit.at(0, 9.05, 3.4 + i * 0.9))
	for z: float in [-0.2, 1.6]:
		_box("steel", Vector3(1.6, 0.12, 0.5), ShipKit.at(0, 9.05, z))
	# The aerial.
	_rod("steel", 0.08, 3.4, ShipKit.at(-1, 10.6, -2.6))
	_rod("steel", 0.05, 2.2, ShipKit.at(-0.3, 10, -2.3, Vector3(0, 0, -0.12)))
	for i in 4:
		_rod("steel", 0.05, 1.3 - 0.22 * i, ShipKit.at(-1, 10.6 + i * 0.45, -2.6, Vector3(0, 0, PI / 2.0)))
	_kit.ball("beacon", 0.16, _ship * ShipKit.at(-1, 12.35, -2.6), ShipKit.MATTE)


## One scrap nozzle, on the lower port bay, and three taped caps.
func _stern() -> void:
	_ends("dark", ENGINE_BLOCK, 12.3, 13.6)
	for i in ENGINE_BLOCK.size():
		var from := ENGINE_BLOCK[i]
		var to := ENGINE_BLOCK[(i + 1) % ENGINE_BLOCK.size()]
		_face("dark", [Vector3(from.x, from.y, 13.6), Vector3(from.x, from.y, 12.3), Vector3(to.x, to.y, 12.3), Vector3(to.x, to.y, 13.6)])
	for bay: Vector2 in [Vector2(3.6, 1.7), Vector2(-3.6, 5.3), Vector2(3.6, 5.3)]:
		var cap := ShipKit.at(bay.x, bay.y, 13.55)
		_disc("frame", 1.18, 0.22, cap * ShipKit.at(0, 0, 0.11, LYING))
		_disc("bone", 1.0, 0.1, cap * ShipKit.at(0, 0, 0.25, LYING))
		for lean: float in [0.78, -0.78]:
			_box("tape", Vector3(1.9, 0.12, 0.06), cap * ShipKit.at(0, 0, 0.32, Vector3(0, 0, lean)))
	var nozzle := ShipKit.at(-3.6, 1.7, 13.55)
	_disc("frame", 1.25, 0.16, nozzle * ShipKit.at(0, 0, 0.07, LYING))
	_disc("ink", 0.6, 0.1, nozzle * ShipKit.at(0, 0, 0.15, LYING))
	_tube("brass", [Vector2(0.58, 0), Vector2(0.76, 0), Vector2(1.02, 1.12), Vector2(0.88, 1.12)], nozzle)
	_tube("steel", [Vector2(0.88, 1.12), Vector2(1.03, 1.12), Vector2(1.03, 1.26), Vector2(0.88, 1.26)], nozzle)


# --- On its sides ---------------------------------------------------------------------

## Reads from left to right on either side of the ship.
func _name(side: float) -> void:
	var serif := FontVariation.new()
	serif.base_font = SERIF
	serif.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	var faces: Array = [[CrewSuit.font(900), Vector2(0.92, 1.25)], [serif, Vector2(0.95, 1.2)], [MONO, Vector2(0.74, 1.4)]]
	for i in NAME.length():
		var along := (i - (NAME.length() - 1) / 2.0) * LETTER_STEP
		var place := ShipKit.at(side * 7.77, 5.35 + LETTER_RISES[i], 2.0 - side * along,
			Vector3(0, side * PI / 2.0, LETTER_LEANS[i]))
		var tint := LETTER_TINTS[i]
		if NAME[i] == "-":
			_box(tint, Vector3(1.0, 0.28, 0.1), place * ShipKit.at(0, 0, 0.02))
			continue
		_box(tint, Vector3(1.28, 1.75, 0.18), place)
		var face: Array = faces[i % faces.size()]
		var size: Vector2 = face[1]
		if NAME[i] == "I":
			size.x *= 0.6
		_letter("ink" if tint in ["bone", "brass"] else "pale", NAME[i], face[0], size, place * ShipKit.at(0, 0, 0.13))


## One flat letter, stretched to fill `size`.
func _letter(tint: String, text: String, font: Font, size: Vector2, place: Transform3D) -> void:
	var mesh := TextMesh.new()
	mesh.text = text
	mesh.font = font
	mesh.font_size = 64
	mesh.depth = 0.0
	mesh.curve_step = 4.0
	var box := mesh.get_aabb()
	var arrays := mesh.get_mesh_arrays()
	var fit := Vector3(size.x / box.size.x, size.y / box.size.y, 1.0)
	_kit.shape(tint, [arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_INDEX]],
		_ship * place * Transform3D(Basis.from_scale(fit), -box.get_center() * fit))


## A gun mount with no gun, capped and taped.
func _sponson(side: float) -> void:
	const Z := -4.5
	var across := Vector3(0, PI / 2.0, 0)
	_kit.drum("olive" if side < 0.0 else "navy", 1.9, 2.8, _ship * ShipKit.at(side * 9.0, 1.5, Z, across))
	for x: float in [8.7, 10.2]:
		_kit.drum("frame", 2.02, 0.32, _ship * ShipKit.at(side * x, 1.5, Z, across))
	_disc("dark", 0.9, 0.6, ShipKit.at(side * 9.6, 3.4, Z))
	_disc("tape", 0.84, 0.1, ShipKit.at(side * 9.6, 3.74, Z))
	_disc("bone", 0.8, 0.13, ShipKit.at(side * 9.6, 3.84, Z), 0.62)


## The teal pod to port, patched, and the olive one to starboard.
func _pod(side: float) -> void:
	var port := side < 0.0
	var middle := ShipKit.at(side * 9.6, 1.2, 0)
	_kit.drum("teal" if port else "olive", 1.3, 10.0, _ship * middle * ShipKit.at(0, 0, 8.5))
	_kit.drum("bone", 1.3, 0.9, _ship * middle * ShipKit.at(0, 0, 3.1, Vector3(0, PI, 0)), 0.8)
	var bands: Array[float] = [4.6, 8.4, 12.4]
	if not port:
		bands = [5.6, 7.0, 10.2, 12.6]
		_kit.drum("bone", 1.32, 0.8, _ship * middle * ShipKit.at(0, 0, 3.9))
	for z in bands:
		_kit.drum("frame" if port else "bone", 1.4, 0.3, _ship * middle * ShipKit.at(0, 0, z))
	_tube("steel", [Vector2(0.55, 0), Vector2(0.75, 0), Vector2(1.05, 1.2), Vector2(0.85, 1.2)], middle * ShipKit.at(0, 0, 13.45))
	_disc("ink", 0.7, 0.1, middle * ShipKit.at(0, 0, 13.55, LYING))
	if port:
		var patch := middle * ShipKit.at(-1.24, 0, 6.4)
		_box("bone", Vector3(0.1, 1, 1.5), patch)
		_box("tape", Vector3(0.12, 0.09, 1.9), patch * ShipKit.at(-0.03, 0.3, 0, Vector3(0.25, 0, 0)))
		_box("tape", Vector3(0.12, 0.09, 1.9), patch * ShipKit.at(-0.03, -0.3, 0, Vector3(-0.2, 0, 0)))


func _roof_rail(side: float) -> void:
	_rod("brass", 0.08, 12.0, ShipKit.at(side * 7.95, 7.25, 2.5, LYING))
	# Without its posts the rail would hang in the air.
	for i in 5:
		_box("dark", Vector3(0.1, 0.5, 0.1), ShipKit.at(side * 7.8, 7.15, -3 + i * 2.75, Vector3(0, 0, side * 0.9)))


# --- Shapes, in the ship's meters ---------------------------------------------------------

## A flat face, given counterclockwise as seen from its front. Its first corner must
## see all the others.
func _face(tint: String, corners: Array[Vector3]) -> void:
	var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
	var normals := PackedVector3Array()
	normals.resize(corners.size())
	normals.fill(normal)
	var indices := PackedInt32Array()
	for i in range(2, corners.size()):
		indices.append_array([0, i, i - 1])
	_kit.shape(tint, [PackedVector3Array(corners), normals, indices], _ship)


## Covers the flat face from `corner` along `u` and `v` (u x v points out) with plates,
## edge to edge. `rows` has a letter from PLATES for each, along `u`.
func _plates(rows: Array, corner: Vector3, u: Vector3, v: Vector3) -> void:
	var up := v / rows.size()
	for j in rows.size():
		var row: String = rows[j]
		var along := u / row.length()
		for i in row.length():
			var from := corner + along * i + up * j
			_face(PLATES[row[i]], [from, from + along, from + along + up, from + up])


## The two flat ends of an outline (counterclockwise from the stern) pushed along Z.
func _ends(tint: String, outline: Array[Vector2], fore: float, aft: float) -> void:
	var front: Array[Vector3] = []
	var back: Array[Vector3] = []
	for i in outline.size():
		var other := outline[-i]  # The same first corner, the other way round.
		back.append(Vector3(outline[i].x, outline[i].y, aft))
		front.append(Vector3(other.x, other.y, fore))
	_face(tint, back)
	_face(tint, front)


func _box(tint: String, size: Vector3, place: Transform3D) -> void:
	_kit.shape(tint, CrewMesh.box(size), _ship * place)


func _rod(tint: String, radius: float, length: float, place: Transform3D) -> void:
	_kit.cylinder(tint, radius, length, _ship * place, -1.0, ShipKit.MATTE, 6)


func _disc(tint: String, radius: float, height: float, place: Transform3D, top := -1.0) -> void:
	_kit.cylinder(tint, radius, height, _ship * place, top, ShipKit.MATTE, 16)


## An outline (distance from the middle, height) turned round, opening toward the stern.
func _tube(tint: String, outline: PackedVector2Array, place: Transform3D) -> void:
	_kit.lathe(tint, outline, _ship * place * ShipKit.at(0, 0, 0, LYING), ShipKit.MATTE)
