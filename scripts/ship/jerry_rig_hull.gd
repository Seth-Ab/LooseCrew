extends Node3D
## The outside of the Jerry-Rig: the Tug hull from docs/design/jerry-rig-exterior/
## (build() in hull.js), in the ship's own meters (bow -Z, port -X).
##
## Everything is built here, in code, from the numbers below, and it's the same on
## every launch and every peer. SECTIONS is the one place that holds the skin's shape:
## what sits on the skin asks section() where it is, so never repeat an outline.
##
## Big shapes go through _loft(), which draws them and makes them solid. Everything
## added with `_kit` directly is decoration, and doesn't collide. It's all one mesh, on
## the exterior's visual layer, and one body, on the ship's collision layer.
##
## The skin is a closed shell round the rooms, and nothing here may reach into them:
## tools/rooms_test.gd has the space they take up (CAVITIES). The window is open, and
## its glass closes the shell (wheelhouse.gd has its shape).
##
## The worn paint is hull_paint.gdshader, and so is the name, which is a mask made here
## from its two fonts. Neither is a shape of its own, so there's nothing to bump into.

const EXTERIOR_LAYER := 2
const SHIP_LAYER := 1
const ALONG_Z := Vector3(PI / 2.0, 0, 0)  # Lays something that stands along Y down along Z.

## The skin's cross-sections from bow to stern: each one's z, and its starboard half
## from the belly to the roof: belly edge, hip bottom, hip top, shoulder, top of the
## upper wall, roof edge.
const SECTIONS: Array[Array] = [
	[-14.5, [Vector2(5.2, -1.4), Vector2(6.7, -0.2), Vector2(6.7, 2.6), Vector2(6, 3.7), Vector2(5.8, 4.1), Vector2(5.2, 4.5)]],
	[-11.9, [Vector2(5.9, -1.4), Vector2(7.5, 0), Vector2(7.5, 2.7), Vector2(6.3, 3.9), Vector2(6, 5), Vector2(5.1, 6)]],
	[-10.4, [Vector2(6.2, -1.4), Vector2(8.1, 0.1), Vector2(8.1, 2.8), Vector2(6.9, 4), Vector2(6.7, 6.2), Vector2(5.2, 7.9)]],
	[-7.4, [Vector2(6.8, -1.5), Vector2(9, 0.2), Vector2(9, 2.9), Vector2(7.9, 4), Vector2(7.9, 6.6), Vector2(6.4, 8.2)]],
	[12.6, [Vector2(6.8, -1.5), Vector2(9, 0.2), Vector2(9, 2.9), Vector2(7.9, 4), Vector2(7.9, 6.6), Vector2(6.4, 8.2)]],
]
## Places in a section.
const HIP := 2
const SHOULDER := 3
const WALL_TOP := 4
const ROOF_EDGE := 5
## The color of each side of the skin, from the belly edge up, then the roof.
const SKIN_ZONES: Array[String] = ["hull_dark", "hull_main", "hull_top", "hull_main", "hull_top", "hull_top"]

## The blunt chin under the window, the same way.
const CHIN: Array[Array] = [
	[-14.5, [Vector2(5, -1.35), Vector2(6.2, -0.7), Vector2(6.1, 0.1), Vector2(5.6, 0.5)]],
	[-15.7, [Vector2(4.9, -1.25), Vector2(5.9, -0.75), Vector2(5.8, 0), Vector2(5.4, 0.3)]],
]
const CHIN_ZONES: Array[String] = ["hull_dark", "hull_main", "hull_top", "hull_top"]

const STERN: Array[Array] = [
	[12.6, [Vector2(5.9, -1), Vector2(7.5, 0.3), Vector2(7.5, 2.9), Vector2(7, 4), Vector2(7, 6.3), Vector2(5.7, 7.5)]],
	[13.6, [Vector2(5.6, -0.8), Vector2(7.1, 0.4), Vector2(7.1, 2.9), Vector2(6.7, 4), Vector2(6.7, 6.2), Vector2(5.4, 7.3)]],
]

const SPINE: Array[Array] = [
	[-6.6, [Vector2(2.1, 7.9), Vector2(1.9, 8.1), Vector2(1.4, 8.2)]],
	[-4.6, [Vector2(2.6, 7.9), Vector2(2.6, 8.75), Vector2(1.9, 9.25)]],
	[10.6, [Vector2(2.6, 7.9), Vector2(2.6, 8.75), Vector2(1.9, 9.25)]],
	[12.4, [Vector2(2.3, 7.6), Vector2(2.3, 8.2), Vector2(1.7, 8.5)]],
]

## Where the frames stand out of the skin.
const RIBS: Array[float] = [-10.4, -7.4, -4.0, 7.55, 11.4]
const RIB_MIDDLE := 3.3  # A rib grows out of the skin from this height.

## Where the stern nozzles are (SternNozzles in the exterior scene), for the cowls.
const NOZZLES: Array[Vector2] = [Vector2(-3.6, 1.7), Vector2(3.6, 1.7), Vector2(-3.6, 5.3), Vector2(3.6, 5.3)]
## To the corners. The page has 1.6, which a heavy thruster's nozzle touches.
const COWL_INSIDE := 1.74
const COWL_END := 14.7

## The bare mounts for the guns (starboard; port is its mirror) and the sensor dish:
## the middle of each one's top, and how far round it nothing else may stand.
const GUN_MOUNT := Vector3(9.35, 3.66, -4.5)
const DISH_MOUNT := Vector3(0, 9.31, 0.7)
const GUN_CLEAR := 0.9
const DISH_CLEAR := 1.3

const POD_Y := 1.3
const POD_OUT := 1.05  # The pods' middle, out from the hip.

## How worn the paint is, from 0 (new) to 1.
const WEAR := 0.5
const PAINT_SHADER := preload("res://scripts/ship/hull_paint.gdshader")
const PLATING := 16.9  # Between the sides' places on the plating, as in the shader.
## These have plates. The ones with the white band round them are the first two.
const PLATED: Array[String] = ["hull_main", "hull_top", "hull_dark"]

## The name: its middle on the walls, its size in meters and as a picture, and each
## line's words, font, letter size, extra space between letters and middle, in pixels.
const NAME_Y := 5.12
const NAME_Z := 1.9
const NAME_SIZE := Vector2(10.4, 2.234)
const NAME_PIXELS := Vector2i(2048, 440)
const NAME_LINES: Array[Array] = [
	["JERRY-RIG", preload("res://assets/fonts/saira_stencil_one/SairaStencilOne-Regular.ttf"), 306, 12, 128],
	["LC-01   LOOSECREW FREIGHT", preload("res://assets/fonts/barlow_condensed/BarlowCondensed-SemiBold.ttf"), 62, 8, 377],
]

var _kit := ShipKit.new()
var _solid := PackedVector3Array()
var _paint := ShaderMaterial.new()


func _ready() -> void:
	_mix_paint()
	_loft(_rings(SECTIONS), _both_sides(SKIN_ZONES), "", "hull_dark")
	_chin()
	_window()
	_stern()
	_spine()
	for z in RIBS:
		_rib(z)
	for side: float in [-1.0, 1.0]:
		_blister(side)
		_pod(side)
		_shoulder(side)
		_roof_rail(side)
	var mesh := _kit.build("Mesh")
	(mesh as VisualInstance3D).layers = EXTERIOR_LAYER
	add_child(mesh)
	_add_body()


## The skin's starboard half at `z`, in the order of SECTIONS.
static func section(z: float) -> PackedVector2Array:
	var i := 0
	while i < SECTIONS.size() - 2 and z > SECTIONS[i + 1][0]:
		i += 1
	var weight: float = inverse_lerp(SECTIONS[i][0], SECTIONS[i + 1][0], z)
	var out := PackedVector2Array()
	for k in (SECTIONS[i][1] as Array).size():
		out.append((SECTIONS[i][1][k] as Vector2).lerp(SECTIONS[i + 1][1][k], weight))
	return out


# --- The hull -----------------------------------------------------------------------

func _chin() -> void:
	_loft(_rings(CHIN), _both_sides(CHIN_ZONES), "", "hull_dark")
	var front: float = CHIN[-1][0]
	var half: Array = CHIN[-1][1]
	for side: float in [-1.0, 1.0]:
		# Higher than on the page, where the bumper hides them.
		var x: float = side * half[1].x * 0.62
		_block("hull_trim", Vector3(0.62, 0.3, 0.16), ShipKit.at(x, 0.12, front - 0.05))
		_kit.block("lamp", Vector3(0.46, 0.17, 0.08), ShipKit.at(x, 0.12, front - 0.12), 0.02, ShipKit.GLOW)
	_solid_block("hull_accent", Vector3(11.4, 0.55, 0.5), Vector3(0, -0.35, front - 0.35), 0.11)
	for x: float in [-4.4, -1.6, 1.6, 4.4]:
		_block("hull_trim", Vector3(0.4, 0.5, 0.6), ShipKit.at(x, -0.35, front - 0.1), 0.08)


## The dark block at the stern, and a cowl round each nozzle.
func _stern() -> void:
	_loft(_rings(STERN), ["hull_dark"], "hull_dark", "hull_dark")
	for at in NOZZLES:
		var middle := Vector3(at.x, at.y, 0)
		_loft([_octagon(middle, 1.95, 13.4), _octagon(middle, 1.9, COWL_END), _octagon(middle, COWL_INSIDE, COWL_END),
			_octagon(middle, COWL_INSIDE, 13.5)], ["hull_trim"])


func _spine() -> void:
	_loft(_rings(SPINE), ["hull_top"], "hull_dark", "hull_dark")
	for i in 6:
		_block("hull_trim", Vector3(2.7, 0.16, 0.42), ShipKit.at(0, 9.28, 4.6 + i * 0.8, Vector3(0.35, 0, 0)), 0.035)
	# On the page these two stand where the dish goes, so they're further aft here.
	_block("hull_top", Vector3(1.8, 0.5, 1.6), ShipKit.at(0.5, 9.4, 3.1), 0.11)
	_block("hull_trim", Vector3(0.9, 0.34, 1.1), ShipKit.at(-1.1, 9.35, 3.0), 0.075)
	for z: float in [-0.9, 0.9]:
		_block("steel", Vector3(1.6, 0.12, 0.5), ShipKit.at(DISH_MOUNT.x, DISH_MOUNT.y - 0.06, DISH_MOUNT.z + z), 0.03)
	# The aerial.
	_kit.cylinder("steel", 0.07, 2.6, ShipKit.at(-1, 10.5, -2.8), 0.05)
	_kit.cylinder("steel", 0.04, 1.7, ShipKit.at(-0.5, 10.1, -2.5, Vector3(0, 0, -0.08)), 0.03)
	_kit.cylinder("beacon", 0.1, 0.12, ShipKit.at(-1, 11.86, -2.8), -1.0, ShipKit.GLOW)


## A frame standing a little out of the skin, all the way round.
func _rib(z: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(1.0, -0.17), Vector2(1.022, -0.13), Vector2(1.022, 0.13), Vector2(1.0, 0.17)]:
		var half: Array[Vector2] = []
		for p in section(z):
			half.append(Vector2(p.x * step.x, RIB_MIDDLE + (p.y - RIB_MIDDLE) * (step.x + 0.008)))
		rings.append(_ring(z + step.y, half))
	_loft(rings, ["hull_trim"], "", "", false)


## A bulge for the gun's workings, faired into the hip, with a bare mount on top.
func _blister(side: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(7.4, 0), Vector2(9.5, 0.2), Vector2(10.5, 1)]:
		var x := side * step.x
		var g := step.y
		rings.append(PackedVector3Array([
			Vector3(x, 0.75 - g, -7.6 + g * 0.4), Vector3(x, -0.35 + g * 0.3, -6.3 + g * 0.2),
			Vector3(x, -0.35 + g * 0.3, -2.7 - g * 0.2), Vector3(x, 0.75, -0.9 - g * 1.2),
			Vector3(x, 2.35, -0.9 - g * 1.2), Vector3(x, 3.1, -2.7 - g * 0.2),
			Vector3(x, 3.1, -6.3 + g * 0.2), Vector3(x, 2.35, -7.6 + g * 0.4)]))
	_loft(rings, ["hull_dark", "hull_dark", "hull_dark", "hull_main", "hull_top", "hull_top", "hull_top", "hull_main"],
		"", "hull_main")
	for part: Array in [["hull_trim", 1.15, 1.0, 3.0, 3.4], ["steel", 0.85, 0.7, 3.38, GUN_MOUNT.y]]:
		var disc: Array[PackedVector3Array] = []
		for end in 2:
			var ring := PackedVector3Array()
			for i in 16:
				var out := Vector2.from_angle(i * TAU / 16.0) * (part[1 + end] as float)
				ring.append(Vector3(side * GUN_MOUNT.x + out.x, part[3 + end], GUN_MOUNT.z + out.y))
			disc.append(ring)
		_loft(disc, [part[0]], "", part[0])


## An eight-sided engine pod under the shoulder: a sunk intake, two bands, a nozzle.
func _pod(side: float) -> void:
	var middle := Vector3(side * (section(0)[HIP].x + POD_OUT), POD_Y, 0)
	_loft([_octagon(middle, 0.72, 2.95), _octagon(middle, 1.02, 2.5), _octagon(middle, 1.3, 3.8),
		_octagon(middle, 1.45, 5.4), _octagon(middle, 1.45, 11.4), _octagon(middle, 1.12, 13.4)],
		["hull_main", "hull_top", "hull_top", "hull_main", "hull_dark", "hull_dark", "hull_dark", "hull_main"], "hull_trim")
	for z: float in [5.4, 11.2]:
		_loft([_octagon(middle, 1.5, z), _octagon(middle, 1.56, z + 0.12), _octagon(middle, 1.56, z + 0.4),
			_octagon(middle, 1.5, z + 0.52)], ["hull_trim"], "hull_trim", "hull_trim")
	_loft([_octagon(middle, 1.1, 13.3), _octagon(middle, 0.95, 13.4), _octagon(middle, 1.12, 14.5),
		_octagon(middle, 0.98, 14.5), _octagon(middle, 0.7, 13.45)], ["steel"], "", "hull_trim")


# --- Bolted on ------------------------------------------------------------------------

## A pipe and two boxes in the angle between the hip and the upper wall.
func _shoulder(side: float) -> void:
	var half := section(0)
	var x := (half[HIP].x + half[SHOULDER].x) / 2.0
	for box: Vector2 in [Vector2(1.2, 1.5), Vector2(6.6, 2.2)]:
		_block("hull_trim", Vector3(0.55, 0.5, box.y), ShipKit.at(side * (x + 0.12), 3.55, box.x, Vector3(0, 0, -side * 0.55)), 0.11)
	_kit.cylinder("steel", 0.1, 12.5, ShipKit.at(side * (x + 0.22), 3.62, 4.6, ALONG_Z))


func _roof_rail(side: float) -> void:
	var half := section(0)
	var on := (half[WALL_TOP] + half[ROOF_EDGE]) / 2.0 + Vector2(0.2, 0.2)
	_kit.cylinder("grip", 0.05, 13.0, ShipKit.at(side * on.x, on.y, 2, ALONG_Z))
	for i in 6:
		_kit.cylinder("hull_trim", 0.04, 0.4, ShipKit.at(side * (on.x - 0.1), on.y - 0.13, -4.2 + i * 2.5, Vector3(0, 0, -side * 0.75)))


## The bow's front face, open for the Wheelhouse, which bulges out of it, and the brow
## over that with its two lamps. The bridge shows through the glass.
func _window() -> void:
	var opening := Wheelhouse.OPENING
	var bow: float = SECTIONS[0][0]
	# The starboard half round the opening, and its mirror.
	var half := PackedVector2Array([Vector2(0, SECTIONS[0][1][0].y)])
	for p: Vector2 in SECTIONS[0][1]:
		half.append(p)
	half.append_array([Vector2(0, SECTIONS[0][1][ROOF_EDGE].y), Vector2(0, opening.end.y), opening.end,
		Vector2(opening.end.x, opening.position.y), Vector2(0, opening.position.y)])
	var pieces := Geometry2D.triangulate_polygon(half)
	for side: float in [-1.0, 1.0]:
		for i in range(0, pieces.size(), 3):
			var corners := PackedVector3Array()
			for k in 3:
				corners.append(Vector3(side * half[pieces[i + k]].x, half[pieces[i + k]].y, bow))
			# Godot's front faces go clockwise, for collision too.
			if (corners[2] - corners[0]).cross(corners[1] - corners[0]).z > 0.0:
				corners.reverse()
			var plating := PackedVector2Array()
			for corner in corners:
				plating.append(Vector2(corner.x, corner.y))
			_add_skin("hull_top", corners, plating)
			_solid.append_array(corners)

	# The last side is the opening, so it's left out.
	_loft([Wheelhouse.low(), Wheelhouse.high()], ["glass", "glass", "glass", "glass", "glass", ""], "hull_trim", "hull_trim")
	Wheelhouse.frames(_kit, "hull_trim", 1.0, _paint)
	var middle := opening.get_center()
	for side: float in [-1.0, 1.0]:
		_block("hull_trim", Vector3(0.2, opening.size.y + 0.4, 0.2), ShipKit.at(side * (opening.end.x + 0.1), middle.y, bow - 0.04), 0.03)
		_block("hull_trim", Vector3(opening.size.x, 0.2, 0.2), ShipKit.at(0, middle.y + side * (opening.size.y / 2.0 + 0.1), bow - 0.04), 0.03)

	const TIP := Vector3(0.1, 0, 0)
	var width: float = SECTIONS[0][1][WALL_TOP].x * 1.62
	_solid_block("hull_accent", Vector3(width, 0.2, 1.1), Vector3(0, 3.32, bow - 0.5), 0.05, TIP.x)
	for side: float in [-1.0, 1.0]:
		_block("hull_trim", Vector3(0.3, 0.34, 0.8), ShipKit.at(side * width * 0.43, 3.5, bow - 0.35, TIP), 0.06)
		_kit.block("lamp", Vector3(0.5, 0.22, 0.12), ShipKit.at(side * width * 0.27, 3.52, bow - 0.72), 0.03, ShipKit.GLOW)


# --- Paint ------------------------------------------------------------------------------

func _mix_paint() -> void:
	_paint.shader = PAINT_SHADER
	_paint.set_shader_parameter("wear", WEAR)
	_paint.set_shader_parameter("accent", ShipKit.color("hull_accent"))
	_paint.set_shader_parameter("bare", ShipKit.color("hull_bare"))
	_paint.set_shader_parameter("name_paint", ShipKit.color("hull_name"))
	_paint.set_shader_parameter("name_mask", ImageTexture.create_from_image(name_mask()))
	_paint.set_shader_parameter("name_at", Vector3(section(NAME_Z)[WALL_TOP].x, NAME_Y, NAME_Z))
	_paint.set_shader_parameter("name_size", NAME_SIZE)
	_paint.set_shader_parameter("name_deep", 0.01)
	_paint.set_shader_parameter("soot_from", 9.0)
	_paint.set_shader_parameter("soot_to", 14.5)
	_paint.set_shader_parameter("seam_width", 0.02)


## The name as a picture, painted where its alpha is. The shader turns it to read from
## left to right on either side of the ship.
static func name_mask() -> Image:
	var text_server := TextServerManager.get_primary_interface()
	var out := Image.create_empty(NAME_PIXELS.x, NAME_PIXELS.y, false, Image.FORMAT_LA8)
	for each in NAME_LINES:
		var line := TextLine.new()
		line.add_string(each[0], each[1], each[2])
		var glyphs := text_server.shaped_text_get_glyphs(line.get_rid())
		var spacing: int = each[3]
		var pen := Vector2((NAME_PIXELS.x - line.get_line_width() - spacing * glyphs.size()) / 2.0,
			each[4] + (line.get_line_ascent() - line.get_line_descent()) / 2.0)
		for glyph: Dictionary in glyphs:
			var font: RID = glyph.font_rid
			var size := Vector2i(glyph.font_size, 0)
			text_server.font_render_glyph(font, size, glyph.index)
			var from := text_server.font_get_glyph_uv_rect(font, size, glyph.index)
			var texture := text_server.font_get_glyph_texture_idx(font, size, glyph.index)
			if from.has_area() and texture >= 0:
				var atlas := text_server.font_get_texture_image(font, size, texture)
				atlas.convert(Image.FORMAT_LA8)
				var to: Vector2 = pen + glyph.offset + text_server.font_get_glyph_offset(font, size, glyph.index)
				out.blend_rect(atlas, Rect2i(from), Vector2i(to.round()))
			pen.x += glyph.advance + spacing
	out.generate_mipmaps()
	return out


func _block(tint: String, size: Vector3, place: Transform3D, radius := 0.045) -> void:
	_kit.block(tint, size, place, radius, _paint)


# --- Geometry ---------------------------------------------------------------------------

func _rings(sections: Array[Array]) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for each in sections:
		out.append(_ring(each[0], each[1]))
	return out


## The whole outline at `z` from its starboard half: up the starboard side, over the
## roof and down the port side. The last side is the belly.
func _ring(z: float, half: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Vector2 in half:
		out.append(Vector3(p.x, p.y, z))
	for i in range(half.size() - 1, -1, -1):
		out.append(Vector3(-half[i].x, half[i].y, z))
	return out


## The colors of a _ring()'s sides from its starboard half's and the roof's. The
## belly takes the first.
func _both_sides(zones: Array[String]) -> Array[String]:
	var out := zones.duplicate()
	for i in range(zones.size() - 2, -1, -1):
		out.append(zones[i])
	out.append(zones[0])
	return out


## Eight sides round `middle`, with a flat one on top.
func _octagon(middle: Vector3, radius: float, z: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 8:
		var turn := Vector2.from_angle((i + 0.5) * TAU / 8.0) * radius
		out.append(Vector3(middle.x + turn.x, middle.y + turn.y, z))
	return out


## A block with its edges along X cut off, that collides. `tip` turns it round X.
func _solid_block(tint: String, size: Vector3, middle: Vector3, cut: float, tip := 0.0) -> void:
	var rings: Array[PackedVector3Array] = []
	for x: float in [-0.5, 0.5]:
		var ring := PackedVector3Array()
		var y := size.y / 2.0
		var z := size.z / 2.0
		for p: Vector2 in [Vector2(y - cut, -z), Vector2(y, cut - z), Vector2(y, z - cut), Vector2(y - cut, z),
				Vector2(cut - y, z), Vector2(-y, z - cut), Vector2(-y, cut - z), Vector2(cut - y, -z)]:
			ring.append(middle + Vector3(x * size.x, p.x, p.y).rotated(Vector3.RIGHT, tip))
		rings.append(ring)
	_loft(rings, [tint], tint, tint)


## Joins closed outlines with the same number of corners, flat shaded. `tints` has one
## color per side, or one for all of them, and "" leaves a side out. `first` and `last` are the lids' colors, or
## "" for none. It works out which way is out, so the outlines may go either way round,
## and may fold back inside the shape (a cowl). The plating runs along the first
## corners and round each side.
func _loft(rings: Array[PackedVector3Array], tints: Array, first := "", last := "", collides := true) -> void:
	var faces := {}
	var volume := 0.0
	var count := rings[0].size()
	var along := 0.0
	for r in rings.size() - 1:
		var next := along + rings[r][0].distance_to(rings[r + 1][0])
		for i in count:
			var j := (i + 1) % count
			var tint: String = tints[i % tints.size()]
			var a := Vector2(along, i * PLATING)
			var b := a + Vector2(0, rings[r][i].distance_to(rings[r][j]))
			var d := Vector2(next, i * PLATING)
			var c := d + Vector2(0, rings[r + 1][i].distance_to(rings[r + 1][j]))
			volume += _face(faces, tint, [rings[r][i], rings[r][j], rings[r + 1][j]], [a, b, c])
			volume += _face(faces, tint, [rings[r][i], rings[r + 1][j], rings[r + 1][i]], [a, c, d])
		along = next
	# The lids count for the volume even when they're left out.
	for lid: Array in [[rings[0], first, true], [rings[-1], last, false]]:
		var ring: PackedVector3Array = lid[0]
		var middle := Vector3.ZERO
		for p in ring:
			middle += p / count
		for i in count:
			var from := ring[(i + 1) % count] if lid[2] else ring[i]
			var to := ring[i] if lid[2] else ring[(i + 1) % count]
			volume += _face(faces, lid[1], [middle, from, to],
				[Vector2(middle.x, middle.y), Vector2(from.x, from.y), Vector2(to.x, to.y)])
	for tint: String in faces:
		if tint == "":
			continue
		# Godot's front faces go clockwise.
		var corners: PackedVector3Array = faces[tint][0]
		var plating: PackedVector2Array = faces[tint][1]
		if volume > 0.0:
			corners.reverse()
			plating.reverse()
		_add_skin(tint, corners, plating)
		if collides:
			_solid.append_array(corners)


## Adds a triangle to `faces` under its color, with its places on the plating, and
## returns its part of the volume.
func _face(faces: Dictionary, tint: String, corners: PackedVector3Array, plating: PackedVector2Array) -> float:
	if not faces.has(tint):
		faces[tint] = [PackedVector3Array(), PackedVector2Array()]
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).length_squared() > 1e-10:
		faces[tint][0].append_array(corners)
		faces[tint][1].append_array(plating)
	return corners[0].dot(corners[1].cross(corners[2]))


## Draws flat triangles, painted, or as glass.
func _add_skin(tint: String, corners: PackedVector3Array, plating: PackedVector2Array) -> void:
	var normals := PackedVector3Array()
	for i in range(0, corners.size(), 3):
		var normal := (corners[i + 2] - corners[i]).cross(corners[i + 1] - corners[i]).normalized()
		normals.append_array([normal, normal, normal])
	var shape := [corners, normals, PackedInt32Array(range(corners.size()))]
	if tint == "glass":
		_kit.shape(tint, shape, Transform3D.IDENTITY, ShipKit.GLASS)
		return
	var marks := PackedVector2Array()
	marks.resize(corners.size())
	marks.fill(Vector2(1.0 if tint in PLATED else 0.0, 1.0 if tint in PLATED.slice(0, 2) else 0.0))
	_kit.shape(tint, shape + [plating, marks], Transform3D.IDENTITY, _paint)


func _add_body() -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(_solid)
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	collision.shape = shape
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = SHIP_LAYER
	body.collision_mask = 0
	body.add_child(collision)
	add_child(body)
