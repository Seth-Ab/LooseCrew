class_name WornKit
extends RefCounted
## The kit of parts the new Jerry-Rig is dressed with: patched plates with vents, hatches
## and open bays, ribs, eight-sided doorways, decks, beams, rails, ducts, cables, lamps and
## lettering, all in old, chipped paint. docs/SHIP_V2.md has the look and its limits, and
## scenes/ship/worn_preview.tscn shows every part. The ship in the game today is dressed
## with ShipKit instead, which stays as it is.
##
## Make a kit, add parts to it, then add what build() returns to the room:
##
##     var kit := WornKit.new(7)
##     var hall := WornKit.Hall.new(2.5, 2.7, 0.55)
##     kit.plates(hall.wall("port", -1.2, 1.0))
##     kit.wear = 1.1
##     kit.hall_rib(hall, 1.0)
##     add_child(kit.build())
##
## Everything goes into one mesh with at most three surfaces: the paint, what's sprayed or
## stuck on it, and what shines. A lamp is only a model, so a room puts its own lights
## under the few that should light it.
##
## `wear`, `rust`, `dust` and `grime` are how worn the parts added next are, from 0 to 2.
## Whatever is picked at random comes from the kit's seed, and what each part's paint
## looks like from the order the parts are added in. So a kit with the same seed and the
## same calls is the same on every peer and at every start.
##
## Only what sticks out and people would bump into collides: beams, railings and ribs
## deeper than SOLID_FROM. Plates, decks, doorways, ducts, cables, lamps, lettering and
## the look of a grab rail don't, so dressing a room doesn't change where people walk,
## drift or grip.
##
## Lengths are meters and positions are the ship's: bow -Z, port -X. Walls are
## ShipKit.Wall: X along them, Y up and Z into the room. Flat parts lie in their
## transform's XY plane and face its +Z.

## The new ship's colors, and the only place they're written down.
const COLORS := {
	# Plates, from the most common to the least.
	"bone": Color("#777062"), "putty": Color("#676156"), "ash": Color("#5f6568"),
	"gun": Color("#3b3e40"),  # Ribs, frames and posts.
	"petrol": Color("#27575a"), "oxide": Color("#7a3522"), "olive": Color("#595b3c"),
	"sand": Color("#9c7f4c"), "navy": Color("#2b3a4c"),
	"deck": Color("#5e5b55"), "deck_dark": Color("#514f4b"),
	"soot": Color("#1c1c1d"),  # Behind and between the plates.
	# Bare metal: "steel" is bright and brushed, for worktops and what hands keep shiny. Walls are
	# "umber", an old brown sheet, and "alloy" is a dark gray one.
	"iron": Color("#6b6966"), "bare": Color("#8f8d88"), "brass": Color("#a87c40"),
	"steel": Color("#94948f"), "umber": Color("#4a413a"), "alloy": Color("#55514c"),
	# Moulded plastic, seats, padding and woven cloth.
	"cream": Color("#b3a78a"), "husk": Color("#7f725c"), "shell": Color("#5f605c"), "vinyl": Color("#7d3a27"), "pad": Color("#54483a"), "pad_dark": Color("#3a4346"),
	"rug": Color("#6a2c1d"), "rug_dark": Color("#33201a"), "wool": Color("#a08a62"), "wool_blue": Color("#33505a"), "leaf": Color("#5c7a3c"), "leaf_dark": Color("#40592f"),
	"rubber": Color("#141415"), "wire_red": Color("#5a1f16"), "wire_blue": Color("#23384c"),
	"wire_brown": Color("#5f4a22"),
	"letters": Color("#cfc4a4"), "sheet": Color("#efe8d4"),  # A page with print on it to read.
	"paper": Color("#b9a47a"), "ink": Color("#161616"),
	"warning": Color("#8a2a1c"), "hazard": Color("#a8822f"),
	# These carry meaning. Never use them as decoration.
	"door": Color("#b5611f"),  # A way through.
	"grip": Color("#d79a12"),  # Something to hold.
	"air": Color("#2f7ab8"),  # A tank to breathe from. Scenery bottles are petrol and navy.
	"filter": Color("#3f9a74"),  # A recycler cartridge's filter. A fresh one shines ("working").
	# What shines.
	"amber": Color("#ffc88a"), "screen": Color("#ff9a2e"), "cool": Color("#9fe8d0"), "working": Color("#3fea8c"), "failed": Color("#ff3a20"),
	# What the paint wears down to.
	"chip_dark": Color("#2a2724"), "chip_light": Color("#5d5852"), "rim": Color("#5d2a12"),
	"rust_dark": Color("#3d1a0b"), "rust_light": Color("#8a4218"),
	"grime": Color("#17120d"), "dust": Color("#6f6350"),
}
## What isn't painted steel, by its color. The paint's shader draws each of them its own way.
enum Stuff { PAINTED, METAL, PLASTIC, RUBBER, CLOTH, HAMMERED, WOVEN, ROLLED }
const STUFF := {
	"iron": Stuff.METAL, "bare": Stuff.METAL, "brass": Stuff.METAL, "steel": Stuff.METAL, "umber": Stuff.ROLLED, "alloy": Stuff.METAL,
	"deck": Stuff.METAL, "deck_dark": Stuff.METAL,
	"cream": Stuff.PLASTIC, "husk": Stuff.PLASTIC, "shell": Stuff.PLASTIC, "vinyl": Stuff.PLASTIC,
	"rubber": Stuff.RUBBER, "wire_red": Stuff.RUBBER, "wire_blue": Stuff.RUBBER, "wire_brown": Stuff.RUBBER,
	"pad": Stuff.CLOTH, "pad_dark": Stuff.CLOTH,
	# Paint that dried in dimples, as on old machines.
	"bone": Stuff.HAMMERED, "petrol": Stuff.HAMMERED, "oxide": Stuff.HAMMERED, "olive": Stuff.HAMMERED, "sand": Stuff.HAMMERED, "navy": Stuff.HAMMERED,
	"rug": Stuff.WOVEN, "rug_dark": Stuff.WOVEN, "wool": Stuff.WOVEN, "wool_blue": Stuff.WOVEN, "leaf": Stuff.WOVEN, "leaf_dark": Stuff.WOVEN,
}
## What plates are painted in, and how often.
const PLATE_MIX := {"bone": 7, "putty": 7, "ash": 3, "umber": 4, "husk": 1}
const WIRES: Array[String] = ["rubber", "rubber", "rubber", "wire_red", "wire_blue", "wire_brown"]

const PAINT_SHADER := preload("res://scripts/ship/worn_paint.gdshader")
const DECAL_SHADER := preload("res://scripts/ship/worn_decal.gdshader")
const LAMP_SHADER := preload("res://scripts/ship/worn_lamp.gdshader")
const NOISE := preload("res://assets/worn/worn_paint.png")
const DENTS := preload("res://assets/worn/worn_dents.png")
const STENCIL_FONT := Haul.SIGN
const LABEL_FONT := Haul.SIGN

## Nothing on a plate reaches further off its wall than this.
const PLATE_REACH := 0.12
## Plates are cut until they're about this size.
const PLATE_SIZES := Vector2(0.45, 1.1)
## Shorter and narrower than this, a plate stays plain.
const EXTRA_FROM := 0.28
const GAP := 0.014
## A rib that sticks out further than this collides.
const SOLID_FROM := 0.1
const RAILING_POSTS := 1.1
const CLAMPS := 0.9
## Decals float this far over the paint.
const LIFT := 0.003
const NO_CREASE := 9.0
## How bright the brightest lamp is. V2Lighting turns it down in an alarm.
const LAMP_BRIGHTNESS := 7.0
const PATTERN_GRATE := 1
const PATTERN_HAZARD := 2

enum { PAINT, DECAL, LAMP }

static var _materials: Array[ShaderMaterial] = []
static var _shapes := {}

var wear := 0.8
var rust := 0.5
var dust := 0.5
var grime := 1.0
## Off where nothing can be opened: hatches are then lids that are bolted shut.
var handles := true

var _random := RandomNumberGenerator.new()
var _surfaces: Array[Surface] = [Surface.new(), Surface.new(), Surface.new()]
var _body: StaticBody3D
var _count := 0
## The wall that parts are being put on, for the dirt in its corners.
var _on: ShipKit.Wall
## How deep inside something the next shapes are: 0 is not at all, 1 is black.
var _gloom := 0.0


class Surface:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var amounts := PackedInt32Array()  # Four bytes each.
	var finishes := PackedInt32Array()
	var creases := PackedFloat32Array()
	var indices := PackedInt32Array()


## Faces with what the paint needs to know about them. See worn_paint.gdshaderinc.
class Shape:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()

	## Four corners, counterclockwise from its lower left as seen from its front. `uvs` are
	## their places on it and `half` its half size.
	func quad(corners: PackedVector3Array, places: PackedVector2Array, half: Vector2) -> void:
		var normal := (corners[1] - corners[0]).cross(corners[3] - corners[0]).normalized()
		var first := vertices.size()
		vertices.append_array(corners)
		normals.append_array([normal, normal, normal, normal])
		uvs.append_array(places)
		uv2s.append_array([half, half, half, half])
		indices.append_array([first, first + 2, first + 1, first, first + 3, first + 2])

	## A flat rectangle: `right` and `up` are half its sides.
	func rect(middle: Vector3, right: Vector3, up: Vector3) -> void:
		var half := Vector2(right.length(), up.length())
		quad([middle - right - up, middle + right - up, middle + right + up, middle - right + up],
			[-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)], half)


## The inside of an eight-sided passage that runs along Z, with its floor's middle at `at`.
## `cut` is what the four slopes take off its corners.
class Hall:
	const SIDES: Array[String] = ["starboard", "starboard_high", "ceiling", "port_high", "port",
		"port_low", "floor", "starboard_low"]
	var width: float
	var height: float
	var cut: float
	var at: Vector3

	func _init(wide: float, high: float, slope: float, middle := Vector3.ZERO) -> void:
		width = wide
		height = high
		cut = slope
		at = middle

	## Its eight corners, counterclockwise as seen from aft, `inset` closer to the middle
	## (or further, below 0). A side of SIDES runs from its corner to the next.
	func outline(inset := 0.0) -> PackedVector2Array:
		# Moving every side in shortens the slopes by this much.
		var c := cut - inset * (2.0 - sqrt(2.0))
		return WornKit.octagon(Vector2(width, height) - Vector2.ONE * 2.0 * inset, c, Vector2(0, height / 2.0))

	## One of SIDES from `fore` to `aft` (z), as a wall to put parts on. Its Y runs up, or
	## to starboard on the floor and the ceiling.
	func wall(side: String, fore: float, aft: float) -> ShipKit.Wall:
		var corners := outline()
		var i := SIDES.find(side)
		var from := corners[i]
		var to := corners[(i + 1) % 8]
		if to.y < from.y - 0.001 or absf(to.y - from.y) < 0.001 and to.x < from.x:
			var swap := from
			from = to
			to = swap
		var up := (to - from).normalized()
		var into := up.orthogonal()
		if into.dot(Vector2(0, height / 2.0) - from) < 0.0:
			into = -into
		var out := ShipKit.Wall.new()
		var y := Vector3(up.x, up.y, 0)
		var z := Vector3(into.x, into.y, 0)
		var x := y.cross(z)
		out.frame = Transform3D(Basis(x, y, z), at + Vector3(from.x, from.y, fore if x.z > 0.0 else aft))
		out.length = aft - fore
		out.height = from.distance_to(to)
		return out


## For big rooms: old paint, but looked after. Heavier wear is patchy on a big panel.
func tidy() -> void:
	wear = 0.5
	rust = 0.2
	dust = 0.3
	grime = 0.55


func _init(seed := 1) -> void:
	_random.seed = seed
	_count = seed * 1009


## Everything added so far, as one node.
func build(name := "Dressing") -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	const FORMAT := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	for i in _surfaces.size():
		var surface := _surfaces[i]
		if surface.vertices.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = surface.vertices
		arrays[Mesh.ARRAY_NORMAL] = surface.normals
		arrays[Mesh.ARRAY_COLOR] = surface.colors
		arrays[Mesh.ARRAY_INDEX] = surface.indices
		if i != LAMP:
			arrays[Mesh.ARRAY_TEX_UV] = surface.uvs
			arrays[Mesh.ARRAY_TEX_UV2] = surface.uv2s
			arrays[Mesh.ARRAY_CUSTOM0] = surface.amounts.to_byte_array()
			arrays[Mesh.ARRAY_CUSTOM1] = surface.finishes.to_byte_array()
			arrays[Mesh.ARRAY_CUSTOM2] = surface.creases
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, FORMAT if i != LAMP else 0)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(i))
	var out := MeshInstance3D.new()
	out.name = name
	out.mesh = mesh
	# Plates are open at the back, and light from behind a wall mustn't come through.
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if _body:
		out.add_child(_body)
	return out


static func color(name: String) -> Color:
	return COLORS[name]


## The materials all kits share: PAINT, DECAL and LAMP. Dimming LAMP's `brightness` dims every
## lamp aboard.
static func material(surface: int) -> ShaderMaterial:
	if _materials.is_empty():
		for shader: Shader in [PAINT_SHADER, DECAL_SHADER, LAMP_SHADER]:
			_materials.append(ShaderMaterial.new())
			_materials[-1].shader = shader
		_materials[LAMP].set_shader_parameter("brightness", LAMP_BRIGHTNESS)
		for with: ShaderMaterial in [_materials[PAINT], _materials[DECAL]]:
			with.set_shader_parameter("worn", NOISE)
			with.set_shader_parameter("dents", DENTS)
			for uniform: String in ["chip_dark", "chip_light", "rust_dark", "rust_light"]:
				with.set_shader_parameter(uniform, COLORS[uniform])
			with.set_shader_parameter("rim_tint", COLORS.rim)
			with.set_shader_parameter("grime_tint", COLORS.grime)
			with.set_shader_parameter("dust_tint", COLORS.dust)
			with.set_shader_parameter("stripe_tint", COLORS.ink)
			with.set_shader_parameter("lamp_tint", COLORS.amber)
	return _materials[surface]


# --- Basic shapes --------------------------------------------------------------------------

## A box, centered. `metal` and `rough` are its surface under the wear.
func block(tint: String, size: Vector3, place: Transform3D, rough := 0.55, metal := 0.0) -> void:
	_add(PAINT, _box(size, true), place, tint, rough, metal)


## A plate standing on its transform's XY plane, open at the back.
func plate(tint: String, size: Vector2, place: Transform3D, depth := 0.03, rough := 0.55, metal := 0.0) -> void:
	_add(PAINT, _box(Vector3(size.x, size.y, depth), false), place * ShipKit.at(0, 0, depth / 2.0), tint, rough, metal)


## A flat piece of any convex `outline`, or a ring if there's a `hole` with as many
## corners, both counterclockwise. It's centered on its transform's XY plane.
func prism(tint: String, outline: PackedVector2Array, depth: float, place: Transform3D,
		hole := PackedVector2Array(), rough := 0.55) -> void:
	_add(PAINT, _prism(outline, depth, hole), place, tint, rough, 0.0)


## Something round along its transform's Z. `profile` is (distance from Z, height) from the
## back over the outside to the front, which is one curve if it's `smooth`. The wear starts
## again on each piece of it, unless it's `whole`: then a patch runs on over a dome.
func turned(tint: String, profile: PackedVector2Array, place: Transform3D, rough := 0.42, metal := 0.45, sides := 20, smooth := false, whole := false) -> void:
	_add(PAINT, _lathe(profile, sides, smooth, whole), place, tint, rough, metal)


## A pipe or cable through `points`, along a smooth curve or straight from one to the next.
func tube(tint: String, radius: float, points: PackedVector3Array, place := Transform3D.IDENTITY,
		curved := true, rough := 0.55, metal := 0.0, sides := 8) -> void:
	_add(PAINT, _tube(points, radius, curved, sides), place, tint, rough, metal)


## The head of a bolt, on its transform's XY plane.
func bolt(place: Transform3D, radius := 0.013, height := 0.01) -> void:
	var key := "bolt %s %s" % [radius, height]
	if not _shapes.has(key):
		_shapes[key] = _lathe([Vector2(radius, 0), Vector2(radius, height * 0.7), Vector2(radius * 0.72, height), Vector2(0, height)], 6)
	_add(PAINT, _shapes[key], place, "iron", 0.42, 0.45)


## Four bolts, `inset` from the corners of a plate of this `size`.
func bolts(place: Transform3D, size: Vector2, inset := 0.04, radius := 0.013) -> void:
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			bolt(place * ShipKit.at(x * (size.x / 2.0 - inset), y * (size.y / 2.0 - inset), 0.0,
				Vector3(0, 0, _random.randf() * PI)), radius, radius * 0.77)


## A box that shines. `power` is how bright it is beside the brightest lamps.
func lamp(tint: String, size: Vector3, place: Transform3D, power := 0.5) -> void:
	_add(LAMP, _box(size, true), place, tint, 0.0, 0.0, power)


## An invisible box that players and items bump into.
func solid(size: Vector3, place: Transform3D) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_collide(box, place)


func _collide(with: Shape3D, place: Transform3D) -> void:
	if _body == null:
		_body = StaticBody3D.new()
		_body.name = "Solids"
		_body.collision_layer = 1
		_body.collision_mask = 0
	var node := CollisionShape3D.new()
	node.shape = with
	node.transform = place
	_body.add_child(node)


# --- Walls ---------------------------------------------------------------------------------

## Covers a wall with mismatched plates, none like another. `extras` is how many of them are
## vents, hatches, open bays or dials, and `mix` what they're painted in, as in PLATE_MIX.
## An `opening` (from the wall's lower start) is left free, for a doorway.
func plates(on: ShipKit.Wall, extras := 0.35, mix := PLATE_MIX, opening := Rect2(), sizes := PLATE_SIZES, backed := true) -> void:
	var areas: Array[Rect2] = [Rect2(0, 0, on.length, on.height)]
	if opening.has_area():
		# Beside it from floor to ceiling, then over and under it.
		areas = [Rect2(0, 0, opening.position.x, on.height),
			Rect2(opening.end.x, 0, on.length - opening.end.x, on.height),
			Rect2(opening.position.x, opening.end.y, opening.size.x, on.height - opening.end.y),
			Rect2(opening.position.x, 0, opening.size.x, opening.position.y)]
	_on = on
	for area in areas:
		if area.size.x < 0.04 or area.size.y < 0.04:
			continue
		if backed:
			_gloom = 0.6
			plate("soot", area.size, on.at(area.get_center().x, area.get_center().y, -0.01), 0.008, 0.8)
			_gloom = 0.0
		for cell in _cells(area, sizes):
			_plate_or_extra(on, cell, extras, _pick(mix), mix)
	_on = null


func _plate_or_extra(on: ShipKit.Wall, cell: Rect2, extras: float, tint: String, mix: Dictionary) -> void:
	var size := cell.size - Vector2.ONE * GAP
	var at := cell.get_center()
	var pick := _random.randf()
	if pick >= extras or minf(size.x, size.y) < EXTRA_FROM:
		var depth := _random.randf_range(0.02, 0.045)
		# Never quite straight, but never into the next one either.
		var lean := _random.randf_range(-1.0, 1.0) * GAP * 0.4 / maxf(size.x, size.y)
		var place := on.at(at.x, at.y, 0.0, Vector3(0, 0, lean))
		plate(tint, size, place, depth)
		if size.x > 0.5 and size.y > 0.4 and _random.randf() < 0.3:
			plate(tint, size - Vector2(0.22, 0.2), place * ShipKit.at(0, 0, depth), 0.012)
		bolts(place * ShipKit.at(0, 0, depth), size)
		return
	var place := on.at(at.x, at.y)
	if pick < extras * 0.32:
		vent(tint, size, place)
	elif pick < extras * 0.55:
		hatch(tint, _pick(mix), size, place)
	elif pick < extras * 0.9:
		open_bay(tint, size, place)
	else:
		dials(tint, size, place)


## A plate with slats, for air.
func vent(tint: String, size: Vector2, place: Transform3D) -> void:
	const DEPTH := 0.035
	const SLAT := 0.05
	var count := maxi(3, floori(size.y * 0.62 / SLAT))
	var hole_y := minf(count * SLAT + 0.02, size.y * 0.82)
	var step := (hole_y - 0.02) / count
	var hole := Vector2(size.x * 0.72, hole_y)
	_frame(tint, size, hole, place, DEPTH)
	_gloom = 0.85
	plate("soot", hole, place * ShipKit.at(0, 0, 0.002), 0.004, 0.8)
	_gloom = 0.0
	for i in count:
		block("alloy", Vector3(hole.x, minf(0.034, step * 0.68), 0.007), place * ShipKit.at(0, (i - (count - 1) / 2.0) * step, DEPTH - 0.012, Vector3(0.7, 0, 0)))
	bolts(place * ShipKit.at(0, 0, DEPTH), size)


## A lid on hinges with a handle, over a plate.
func hatch(tint: String, lid: String, size: Vector2, place: Transform3D) -> void:
	plate(tint, size, place, 0.022)
	bolts(place * ShipKit.at(0, 0, 0.022), size, 0.03)
	var inner := size - Vector2.ONE * 0.12
	plate(lid, inner, place * ShipKit.at(0, 0, 0.022), 0.026)
	if not handles:
		bolts(place * ShipKit.at(0, 0, 0.048), inner, 0.05)
		return
	for y: float in [-1.0, 1.0]:
		block("iron", Vector3(0.05, 0.1, 0.03), place * ShipKit.at(0.07 - size.x / 2.0, y * minf(size.y * 0.28, size.y / 2.0 - 0.115), 0.05), 0.42, 0.45)
	var handle := place * ShipKit.at(size.x / 2.0 - 0.13, 0, 0.048)
	block("iron", Vector3(0.028, 0.16, 0.016), handle * ShipKit.at(0, 0, 0.036), 0.42, 0.45)
	for y: float in [-1.0, 1.0]:
		block("iron", Vector3(0.024, 0.02, 0.036), handle * ShipKit.at(0, y * 0.065, 0.014), 0.42, 0.45)


## A frame whose plate is missing, with the cables behind it showing.
func open_bay(tint: String, size: Vector2, place: Transform3D) -> void:
	const RIM := 0.04
	const DEPTH := 0.06
	_gloom = 0.75
	plate("soot", size - Vector2.ONE * 0.012, place, 0.004, 0.8)
	var inner := size - Vector2.ONE * 2.0 * RIM
	var count := floori(inner.x / 0.062)
	for i in count:
		_gloom = _random.randf_range(0.0, 0.5)
		var x := (i + 0.5) * inner.x / count - inner.x / 2.0
		var radius := _random.randf_range(0.009, 0.019)
		var slack := inner.x / 2.0 - radius
		tube(_wire(), radius, [Vector3(x, -inner.y / 2.0, 0.02),
			Vector3(clampf(x + _random.randf_range(-0.05, 0.05), -slack, slack), _random.randf_range(-0.2, 0.2) * inner.y, 0.04),
			Vector3(clampf(x + _random.randf_range(-0.03, 0.03), -slack, slack), inner.y / 2.0, 0.02)], place, true, 0.6, 0.0, 6)
	_gloom = 0.0
	_frame(tint, size, inner, place, DEPTH)


## A plate with a few gauges and a label.
func dials(tint: String, size: Vector2, place: Transform3D) -> void:
	const DEPTH := 0.03
	plate(tint, size, place, DEPTH)
	bolts(place * ShipKit.at(0, 0, DEPTH), size)
	var count := clampi(floori((size.x - 0.1) / 0.19), 1, 3)
	for i in count:
		dial(0.065, place * ShipKit.at(0.13 - size.x / 2.0 + i * 0.19, size.y * 0.18, DEPTH), _random.randf())
	sticker(Vector2(size.x * 0.6, 0.09), place * ShipKit.at(0, -size.y * 0.2, DEPTH), "paper" if _random.randf() < 0.6 else "warning")


## A round gauge. `level` goes from 0 to 1. Without its hand, add one that turns with
## dial_hand().
func dial(radius: float, place: Transform3D, level: float, hand := true) -> void:
	turned("iron", [Vector2(radius * 1.18, 0), Vector2(radius * 1.18, 0.022), Vector2(radius, 0.03), Vector2(radius * 0.96, 0.016)], place)
	var worn_by := wear
	wear = 0.0
	turned("paper", [Vector2(radius * 0.97, 0.016), Vector2(0, 0.016)], place, 0.5, 0.0)
	for i in 9:
		var mark := place * ShipKit.at(0, 0, 0.019, Vector3(0, 0, deg_to_rad(220.0 - i * 32.5))) * ShipKit.at(radius * 0.76, 0, 0)
		_add(DECAL, _flat(Vector2(radius * 0.2, radius * 0.06)), mark, "ink", 0.6)
	wear = worn_by
	if hand:
		dial_hand(radius, place * ShipKit.at(0, 0, 0, Vector3(0, 0, dial_turn(level))))


## The hand of a dial(). Built on its own, it's turned round Z to dial_turn().
func dial_hand(radius: float, place := Transform3D.IDENTITY) -> void:
	var worn_by := wear
	wear = 0.0
	_add(DECAL, _flat(Vector2(radius * 0.8, radius * 0.07)), place * ShipKit.at(radius * 0.3, 0, 0.022), "warning", 0.6)
	wear = worn_by


static func dial_turn(level: float) -> float:
	return deg_to_rad(220.0 - level * 260.0)


## A plate with a rectangular hole, in four pieces.
func _frame(tint: String, size: Vector2, hole: Vector2, place: Transform3D, depth: float) -> void:
	var side := (size - hole) / 2.0
	for way: float in [-1.0, 1.0]:
		plate(tint, Vector2(size.x, side.y), place * ShipKit.at(0, way * (hole.y + side.y) / 2.0, 0), depth)
		plate(tint, Vector2(side.x, hole.y), place * ShipKit.at(way * (hole.x + side.x) / 2.0, 0, 0), depth)


## Cuts `area` up at random until every piece is small enough.
func _cells(area: Rect2, sizes: Vector2) -> Array[Rect2]:
	var most := _random.randf_range(sizes.x, sizes.y)
	if maxf(area.size.x, area.size.y) <= most or area.size.x < sizes.x * 1.4 and area.size.y < sizes.y:
		return [area]
	const CUTS: Array[float] = [0.33, 0.5, 0.5, 0.66]
	var cut := CUTS[_random.randi() % CUTS.size()]
	var a := area
	var b := area
	if area.size.x / area.size.y > _random.randf_range(0.75, 1.5) and area.size.x > sizes.x * 1.2:
		a.size.x *= cut
		b.position.x += a.size.x
		b.size.x -= a.size.x
	elif area.size.y > sizes.x * 1.2:
		a.size.y *= cut
		b.position.y += a.size.y
		b.size.y -= a.size.y
	else:
		return [area]
	return _cells(a, sizes) + _cells(b, sizes)


# --- Ribs, doorways and beams ------------------------------------------------------------------

## The heavy frame that goes round a hall at `z`, `size` wide (along the hall) and deep. It
## lies on the floor as a strip SILL high, so there's nothing to trip over.
func hall_rib(hall: Hall, z: float, size := Vector2(0.2, 0.2)) -> void:
	const SILL := 0.03
	var place := Transform3D(Basis.IDENTITY, hall.at + Vector3(0, 0, z))
	var outer := hall.outline(-0.06)
	var inner := hall.outline(size.y)
	var lip := hall.outline(size.y + 0.03)
	var flush := hall.outline(size.y - 0.02)
	for ring: PackedVector2Array in [inner, lip, flush]:
		var sill := SILL + (0.012 if ring == lip else 0.0)
		ring[6].y = sill
		ring[7].y = sill
	var rusty_by := rust
	rust *= 1.5  # Everybody steps on them and bumps into them.
	prism("gun", outer, size.x, place, inner)
	# A flat strip on the inside, a little wider.
	prism("gun", flush, size.x + 0.08, place, lip)
	rust = rusty_by
	if size.y < SOLID_FROM + 0.001:
		return
	for i in 8:
		if Hall.SIDES[i] == "floor":
			continue
		var j := (i + 1) % 8
		var corners := PackedVector3Array()
		for across: float in [-size.x / 2.0, size.x / 2.0]:
			for point: Vector2 in [outer[i], outer[j], lip[j], lip[i]]:
				corners.append(Vector3(point.x, point.y, across))
		var shape := ConvexPolygonShape3D.new()
		shape.points = corners
		_collide(shape, place)


## An upright on a flat wall, from its foot up to `height`.
func rib(on: ShipKit.Wall, x: float, height: float, size := Vector2(0.2, 0.1)) -> void:
	var place := on.at(x, height / 2.0)
	plate("gun", Vector2(size.x, height), place, size.y * 0.7)
	plate("gun", Vector2(size.x * 0.6, height), place * ShipKit.at(0, 0, size.y * 0.7), size.y * 0.3)
	for i in maxi(2, roundi(height / 0.6)):
		for side: float in [-1.0, 1.0]:
			bolt(on.at(x + side * size.x * 0.4, 0.15 + i * (height - 0.3) / maxf(1.0, roundf(height / 0.6) - 1.0), size.y * 0.7), 0.014)
	if size.y > SOLID_FROM + 0.001:
		solid(Vector3(size.x, height, size.y), place * ShipKit.at(0, 0, size.y / 2.0))


## The eight-sided frame that lines a way through, and nothing else is orange. It stands on
## its transform's origin and faces along Z. `clear` is the opening, `cut` its corners,
## `depth` the whole wall, and `sill` how high its foot is.
func doorway(clear: Vector2, place: Transform3D, depth := 0.32, cut := 0.24, sill := 0.03, wide := 0.13) -> void:
	var middle := Vector2(0, sill + clear.y / 2.0)
	var hole := octagon(clear, cut, middle)
	var frame := clear + Vector2.ONE * 2.0 * wide
	var slope := cut + wide * (2.0 - sqrt(2.0))
	var worn_by := wear
	wear *= 1.15
	prism("door", octagon(frame, slope, middle), depth, place, hole)
	wear = worn_by
	# A gun-gray collar round it, which the plates end at.
	prism("gun", octagon(frame + Vector2.ONE * 0.16, slope + 0.05, middle), depth * 0.6, place,
		octagon(frame - Vector2.ONE * 0.05, slope - 0.015, middle))
	for face: float in [-1.0, 1.0]:
		for i in 8:
			var a := octagon(clear + Vector2.ONE * wide, cut + wide * 0.29, middle)[i]
			bolt(place * Transform3D(Basis.IDENTITY if face > 0.0 else Basis(Vector3.UP, PI), Vector3(a.x, a.y, face * depth / 2.0)), 0.016)


## The frame of a doorway with a sliding door, on the wall it's in: `place` is on the floor in
## the middle of the opening, on the wall's face, with Z into the room. Its outside has cut
## corners like doorway()'s, but the opening keeps its square ones, because the leaves fill it.
## `lining` is how deep the opening's own sides are painted, into the wall.
func door_frame(clear: Vector2, place: Transform3D, lining := 0.15, wide := 0.15, depth := 0.035) -> void:
	const COLLAR := 0.08
	var worn_by := wear
	wear *= 1.15
	# The collar wraps strictly outside the orange frame so no miter or face overlaps.
	_door_collar("gun", clear, wide, COLLAR, depth * 0.6, place)
	_door_ring("door", clear, wide, depth, place)
	var middle := -lining / 2.0
	for side: float in [-1.0, 1.0]:
		plate("door", Vector2(lining, clear.y), place * Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * (clear.x / 2.0 + 0.01), clear.y / 2.0, middle)), 0.01)
		for y: float in [0.25, clear.y - 0.25]:
			bolt(place * ShipKit.at(side * (clear.x + wide) / 2.0, y, depth), 0.014)
	plate("door", Vector2(clear.x, lining), place * ShipKit.at(0, clear.y + 0.01, middle, Vector3(PI / 2.0, 0, 0)), 0.01)
	wear = worn_by


## Two posts and a lintel round an opening, in one piece each, `off` from its edge.
func _door_ring(tint: String, clear: Vector2, wide: float, depth: float, place: Transform3D, off := 0.0) -> void:
	var cut := wide * 1.05
	clear += Vector2(2.0 * off, off)
	wide -= off
	var on := place * ShipKit.at(0, 0, depth / 2.0)
	var x := clear.x / 2.0
	var post := PackedVector2Array([Vector2(x, 0), Vector2(x + wide, 0), Vector2(x + wide, clear.y + wide - cut),
		Vector2(x + wide - cut / 2.0, clear.y + wide - cut / 2.0), Vector2(x, clear.y)])
	prism(tint, post, depth, on)
	var mirrored := PackedVector2Array()
	for point in post:
		mirrored.append(Vector2(-point.x, point.y))
	mirrored.reverse()
	prism(tint, mirrored, depth, on)
	prism(tint, [Vector2(-x, clear.y), Vector2(x, clear.y), post[3], Vector2(x + wide - cut, clear.y + wide),
		Vector2(cut - wide - x, clear.y + wide), mirrored[1]], depth, on)


## Outer steel band wrapping strictly outside _door_ring()'s octagonal edge, as one piece.
func _door_collar(tint: String, clear: Vector2, wide: float, collar: float, depth: float, place: Transform3D) -> void:
	var cut := wide * 1.05
	var w2 := wide + collar
	var cut2 := cut + collar * (2.0 - sqrt(2.0))
	var x := clear.x / 2.0
	var y := clear.y
	var inner := PackedVector2Array([
		Vector2(x + wide, 0),
		Vector2(x + wide, y + wide - cut),
		Vector2(x + wide - cut, y + wide),
		Vector2(cut - wide - x, y + wide),
		Vector2(-x - wide, y + wide - cut),
		Vector2(-x - wide, 0),
	])
	var outer := PackedVector2Array([
		Vector2(x + w2, 0),
		Vector2(x + w2, y + w2 - cut2),
		Vector2(x + w2 - cut2, y + w2),
		Vector2(cut2 - w2 - x, y + w2),
		Vector2(-x - w2, y + w2 - cut2),
		Vector2(-x - w2, 0),
	])
	var shape := Shape.new()
	var z := Vector3(0, 0, depth / 2.0)
	for i in 5:
		_side(shape, outer[i], outer[i + 1], z)
		_side(shape, inner[i + 1], inner[i], z)
		if i == 0:
			_side(shape, inner[0], outer[0], z)
		elif i == 4:
			_side(shape, outer[5], inner[5], z)
		var edge := (outer[i + 1] - outer[i]).normalized()
		var span := absf((inner[i] - outer[i]).dot(edge.orthogonal()))
		for front: bool in [true, false]:
			var face := z if front else -z
			var normal := Vector3.BACK if front else Vector3.FORWARD
			var pts: Array[Vector2] = [inner[i], outer[i], outer[i + 1], inner[i + 1]]
			if not front:
				pts.reverse()
			var first := shape.vertices.size()
			for p in pts:
				shape.vertices.append(Vector3(p.x, p.y, 0) + face)
				shape.normals.append(normal)
				shape.uvs.append(Vector2(p.x if front else -p.x, p.y))
				var d_out := absf((p - outer[i]).dot(edge.orthogonal()))
				var d_in := absf(span - d_out)
				shape.uv2s.append(Vector2(minf(d_out, d_in), -1.0))
			shape.indices.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
	_add(PAINT, shape, place * ShipKit.at(0, 0, depth / 2.0), tint, 0.55, 0.0)


## An I-beam from one point to another, `size` wide and high. It collides.
func beam(from: Vector3, to: Vector3, size := Vector2(0.2, 0.28), tint := "gun") -> void:
	const FLANGE := 0.03
	var length := from.distance_to(to)
	var place := _along(from, to)
	for side: float in [-1.0, 1.0]:
		block(tint, Vector3(size.x, FLANGE, length), place * ShipKit.at(0, side * (size.y - FLANGE) / 2.0, 0))
	block(tint, Vector3(FLANGE, size.y - 2.0 * FLANGE, length), place)
	for i in maxi(1, floori(length / 0.8)):
		block(tint, Vector3(size.x * 0.88, size.y - 2.0 * FLANGE, 0.016),
			place * ShipKit.at(0, 0, 0.4 + i * 0.8 - length / 2.0 if length > 0.8 else 0.0))
	solid(Vector3(size.x, size.y, length), place)


# --- Decks ----------------------------------------------------------------------------------------

## Deck plates over `area` (x and z) at height `y`: every other one has raised treads. `size`
## is about how big one is. Big ones are for big rooms, with coarser treads that don't shimmer
## from far away.
func deck(area: Rect2, y := 0.0, size := 1.1) -> void:
	var floor_wall := _floor_wall(area, y)
	_on = floor_wall
	_gloom = 0.6
	plate("soot", area.size, floor_wall.at(area.size.x / 2.0, area.size.y / 2.0, -0.05), 0.01, 0.8)
	_gloom = 0.0
	var count := Vector2i(maxi(1, roundi(area.size.x / size)), maxi(1, roundi(area.size.y / size)))
	var cell := area.size / Vector2(count)
	for i in count.x:
		for j in count.y:
			var tint := "deck" if _random.randf() < 0.5 else "deck_dark"
			var place := floor_wall.at((i + 0.5) * cell.x, (j + 0.5) * cell.y)
			plate(tint, cell - Vector2.ONE * 0.016, place * ShipKit.at(0, 0, -0.03), 0.03, 0.5)
			if (i + j) % 2 == 0:
				var step := 0.075 if size < 1.4 else 0.16
				var treads := floori((cell.y - 0.2) / step)
				for k in treads:
					block(tint, Vector3(cell.x - 0.2, step * 0.35, 0.012), place * ShipKit.at(0, (k - (treads - 1) / 2.0) * step, 0.003), 0.45)
			bolts(place, cell, 0.06, 0.017)
	_on = null


## A deck of bars with the dark under it, in frames about `size` long. The bars are drawn, so
## they don't flicker in the distance, and nothing shows through them.
func grating(area: Rect2, y := 0.0, size := 1.2) -> void:
	const RIM := 0.05
	var floor_wall := _floor_wall(area, y)
	_on = floor_wall
	var count := Vector2i(maxi(1, roundi(area.size.x / size)), maxi(1, roundi(area.size.y / size)))
	var cell := area.size / Vector2(count)
	for i in count.x:
		for j in count.y:
			var place := floor_wall.at((i + 0.5) * cell.x, (j + 0.5) * cell.y)
			var outer := cell - Vector2.ONE * 0.01
			_frame("gun", outer, outer - Vector2.ONE * 2.0 * RIM, place * ShipKit.at(0, 0, -0.03), 0.03)
			_add(PAINT, _flat(outer - Vector2.ONE * 2.0 * RIM), place * ShipKit.at(0, 0, -0.008), "iron", 0.5, 0.45, 1.0, PATTERN_GRATE)
			bolts(place, outer, RIM / 2.0, 0.01)
	_on = null


## A floor as a wall: X to starboard, Y to the bow and Z up.
func _floor_wall(area: Rect2, y: float) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	out.frame = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(area.position.x, y, area.end.y))
	out.length = area.size.x
	out.height = area.size.y
	return out


# --- Rails, pipes and cables ------------------------------------------------------------------------

## The look of something to hold, through `points`: yellow, with an iron knob on each end. Put it
## round a GripRail, which is what hands and bodies meet, and which has caps of its own.
func grab_rail(points: PackedVector3Array, radius := 0.024, knobs := true, place := Transform3D.IDENTITY) -> void:
	var worn_by := wear
	wear *= 0.5  # It has to stay yellow.
	tube("grip", radius, points, place, false, 0.7, 0.0, 12)
	wear = worn_by
	for end in [points[0], points[-1]] if knobs else []:
		_ball("iron", radius * 1.7, place * end)


## A railing from one point on the floor to another, with a rail to hold on top. It collides.
func railing(from: Vector3, to: Vector3, height := 1.0) -> void:
	var up := Vector3.UP * height
	var posts := maxi(1, roundi(from.distance_to(to) / RAILING_POSTS))
	for i in posts + 1:
		var foot := from.lerp(to, float(i) / posts)
		tube("gun", 0.02, [foot, foot + up], Transform3D.IDENTITY, false)
		turned("gun", [Vector2(0.045, 0), Vector2(0.045, 0.012), Vector2(0.02, 0.016)], Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), foot), 0.55, 0.0, 10)
	tube("gun", 0.014, [from + up * 0.5, to + up * 0.5], Transform3D.IDENTITY, false)
	grab_rail([from + up, to + up], 0.026)
	solid(Vector3(0.06, height, from.distance_to(to)), _along(from, to).translated(up / 2.0))


## A pipe that goes straight from point to point, with a clamp every so often and a flange on
## both ends.
func duct(points: PackedVector3Array, radius := 0.065, tint := "putty") -> void:
	var pipe := points.duplicate()
	if pipe[0].distance_to(pipe[1]) > 0.012:
		pipe[0] = pipe[0].move_toward(pipe[1], 0.004)
	if pipe[-1].distance_to(pipe[-2]) > 0.012:
		pipe[-1] = pipe[-1].move_toward(pipe[-2], 0.004)
	tube(tint, radius, pipe, Transform3D.IDENTITY, false, 0.62, 0.0, 14)
	for end: Array in [[points[0], points[1]], [points[-1], points[-2]]]:
		var out := Transform3D(_along(end[1], end[0]).basis, end[0])
		turned("alloy", [Vector2(radius * 0.98, -0.035), Vector2(radius * 1.2, -0.035), Vector2(radius * 1.2, 0.0), Vector2(0, 0.0)], out)
	for i in points.size() - 1:
		var length := points[i].distance_to(points[i + 1])
		var place := _along(points[i], points[i + 1])
		if i > 0:
			_ball(tint, radius * 1.03, points[i])
		var clamps := maxi(1, floori(length / CLAMPS))
		for k in clamps:
			turned("iron", [Vector2(radius * 0.98, -0.03), Vector2(radius * 1.14, -0.03), Vector2(radius * 1.14, 0.03), Vector2(radius * 0.98, 0.03)],
				place * ShipKit.at(0, 0, ((k + 0.5) / clamps - 0.5) * length))


## A cable that hangs `sag` below the straight line between two points.
func cable(from: Vector3, to: Vector3, sag := 0.3, radius := 0.014, tint := "rubber") -> void:
	var points := PackedVector3Array()
	for i in 6:
		var t := i / 5.0
		var at := from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		if i > 0 and i < 5:
			at += Vector3(_random.randf_range(-1, 1), _random.randf_range(-1, 1), _random.randf_range(-1, 1)) * 0.02
		points.append(at)
	tube(tint, radius, points, Transform3D.IDENTITY, true, 0.6, 0.0, 6)


## A bundle of `count` cables, `spread` out round the line between two points.
func loom(from: Vector3, to: Vector3, count := 7, spread := 0.07, sag := 0.25) -> void:
	for i in count:
		var beside := Vector3(_random.randf_range(-1, 1), _random.randf_range(-1, 1), _random.randf_range(-1, 1)) * spread
		cable(from + beside, to + beside * 0.8, sag * _random.randf_range(0.7, 1.4), _random.randf_range(0.009, 0.022), _wire())


# --- Lamps --------------------------------------------------------------------------------------------

## A caged tube along its transform's X that shines along Z. An unlit one is gray.
func tube_lamp(place: Transform3D, length := 1.2, tint := "amber", lit := true) -> void:
	plate("gun", Vector2(length + 0.16, 0.2), place, 0.03)
	for side: float in [-1.0, 1.0]:
		block("gun", Vector3(0.07, 0.13, 0.09), place * ShipKit.at(side * (length / 2.0 + 0.03), 0, 0.065))
		block("iron", Vector3(length, 0.008, 0.05), place * ShipKit.at(0, side * 0.08, 0.105), 0.42, 0.45)
	for i in floori(length / 0.16):
		block("iron", Vector3(0.01, 0.17, 0.008), place * ShipKit.at(0.1 + i * 0.16 - length / 2.0, 0, 0.13), 0.42, 0.45)
	var bulb := _tube([Vector3(-length / 2.0, 0, 0.075), Vector3(length / 2.0, 0, 0.075)], 0.03, false, 10)
	if lit:
		_add(LAMP, bulb, place, tint)
	else:
		_add(PAINT, bulb, place, "ash", 0.3)


## A round lamp behind a guard, facing its transform's Z.
func bulkhead_lamp(place: Transform3D, tint := "amber", lit := true, radius := 0.075) -> void:
	turned("gun", [Vector2(radius * 1.5, 0), Vector2(radius * 1.5, 0.03), Vector2(radius * 1.2, 0.05), Vector2(0, 0.05)], place, 0.55, 0.0)
	var dome := PackedVector2Array()
	for i in 6:
		dome.append(Vector2.from_angle(i * PI / 10.0) * radius + Vector2(0, 0.05))
	if lit:
		_add(LAMP, _lathe(dome, 16, true), place, tint, 0.0, 0.0, 0.85)
	else:
		_add(PAINT, _lathe(dome, 16, true), place, "ash", 0.3)
	for turn: float in [0.0, PI / 2.0]:
		var guard := PackedVector3Array()
		for i in 7:
			var way := Vector2.from_angle(i * PI / 6.0) * radius * 1.22
			guard.append(Vector3(way.x, 0, 0.05 + way.y))
		tube("iron", 0.006, guard, place * ShipKit.at(0, 0, 0, Vector3(0, 0, turn)), true, 0.42, 0.45, 5)


# --- Lettering, stripes and stickers ------------------------------------------------------------------

## Letters sprayed on through a stencil, centered, their capitals `height` high. They wear off
## with the wall. In the `yard`'s script it's a mark, like a maker's on a crate.
func stencil(text: String, place: Transform3D, height := 0.2, tint := "letters", yard := false) -> void:
	_letters(text, Haul.YARD if yard else STENCIL_FONT, height, INF, place * ShipKit.at(0, 0, LIFT), tint)


## Black and ochre stripes, for edges to fall over and things to stay out of. It's duller
## than what's there to hold.
func hazard(size: Vector2, place: Transform3D) -> void:
	_add(DECAL, _flat(size), place * ShipKit.at(0, 0, LIFT), "hazard", 0.55, 0.0, 1.0, PATTERN_HAZARD)


## A label, never quite straight. Its text shrinks to fit. The crew writes on theirs by hand,
## and a "warning" is printed.
func sticker(size: Vector2, place: Transform3D, tint := "paper", text := "") -> void:
	var worn_by := wear
	wear *= 0.45
	var on := place * ShipKit.at(0, 0, LIFT, Vector3(0, 0, _random.randf_range(-0.03, 0.03)))
	_add(DECAL, _flat(size), on, tint, 0.6)
	if text:
		_letters(text, LABEL_FONT if tint == "warning" else Haul.HAND, size.y * 0.55, size.x * 0.86, on * ShipKit.at(0, 0, LIFT), "ink")
	wear = worn_by


## A door sign is this high, and stands on its brackets this far off the wall, in a box this
## deep with a rim this proud of its face: SIGN_OFF + SIGN_BOX + SIGN_RIM is all it reaches.
const SIGN_HIGH := 0.28
const SIGN_OFF := 0.044
const SIGN_BOX := 0.036
const SIGN_RIM := 0.01
const SIGN_EDGE := 0.026  # How wide the rim is.
## How high a door sign's capitals are, and how bright, beside the brightest lamp: enough to
## read across a room, not so much that they glare.
const SIGN_LETTERS := 0.1
## The same in the yard's script over it, smaller and dimmer.
const SIGN_YARD := 0.052
const SIGN_GLOW := 0.22
## A name plate is this high, and a floor plate this deep.
const NAME_PLATE_HIGH := 0.2
const FLOOR_PLATE := 0.34


## A lit sign over a doorway, like an old ship's or cinema's exit sign: a dark steel box with
## cut corners on two brackets, a raised rim with bolts in it, and the name in letters that
## shine dimly on its dull face, over a thin orange line for the way through. `place` is the
## middle of its back on the wall, facing out. Pass a smaller `off` where it hangs from a slope,
## which leaves less room. The letters are a lamp, so they dim in an alarm.
func door_sign(text: String, place: Transform3D, width := 1.2, high := SIGN_HIGH, off := SIGN_OFF) -> void:
	var cut := minf(0.055, high * 0.22)
	var front := off + SIGN_BOX
	var outline := octagon(Vector2(width, high), cut)
	var inner := octagon(Vector2(width, high) - Vector2.ONE * 2.0 * SIGN_EDGE, cut - SIGN_EDGE * (2.0 - sqrt(2.0)))
	for side: float in [-1.0, 1.0]:
		var x := side * maxf(width / 2.0 - 0.15, width * 0.26)
		plate("iron", Vector2(0.07, high * 0.78), place * ShipKit.at(x, 0, 0), 0.005, 0.42, 0.45)
		if off > 0.005:
			block("gun", Vector3(0.035, high * 0.54, off), place * ShipKit.at(x, 0, off / 2.0 + 0.0025))
	prism("gun", outline, SIGN_BOX, place * ShipKit.at(0, 0, off + SIGN_BOX / 2.0))
	prism("gun", outline, SIGN_RIM, place * ShipKit.at(0, 0, front + SIGN_RIM / 2.0), inner)
	var spots: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0)]
	if width >= 0.7:
		spots = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
	for spot in spots:
		var at := Vector2(width / 2.0 - SIGN_EDGE / 2.0, 0.0) if spot.y == 0.0 else Vector2(width / 2.0 - cut - 0.035, high / 2.0 - SIGN_EDGE / 2.0)
		bolt(place * ShipKit.at(spot.x * at.x, spot.y * at.y, front + SIGN_RIM, Vector3(0, 0, _random.randf() * PI)), 0.008, 0.005)
	# People have to read the face, so it's kept cleaner than the box.
	var worn_by := wear
	var rusty_by := rust
	wear = minf(wear, 0.25)
	rust = minf(rust, 0.08)
	prism("soot", inner, 0.004, place * ShipKit.at(0, 0, front + 0.002), PackedVector2Array(), 0.95)
	var face := high - 2.0 * SIGN_EDGE
	var strip := _flat(Vector2(width - 2.0 * SIGN_EDGE - 0.12, 0.009))
	strip.uv2s.fill(Vector2(NO_CREASE, -1.0))
	_add(DECAL, strip, place * ShipKit.at(0, -face * 0.36, front + 0.004 + LIFT), "door", 0.6)
	_letters(text.to_upper(), LABEL_FONT, minf(SIGN_LETTERS, face * 0.44), width - 2.0 * SIGN_EDGE - 0.08,
		place * ShipKit.at(0, face * -0.1, front + 0.004 + LIFT), "amber", LAMP, SIGN_GLOW)
	_letters(text, Haul.YARD, minf(SIGN_YARD, face * 0.25), width - 2.0 * SIGN_EDGE - 0.1,
		place * ShipKit.at(0, face * 0.29, front + 0.004 + LIFT), "amber", LAMP, SIGN_GLOW * 0.6)
	wear = worn_by
	rust = rusty_by


## How wide a door sign is for `text`, with its letters as big as they get.
static func sign_width(text: String) -> float:
	var box := _text_box(_text_shape(text.to_upper(), LABEL_FONT))
	return box.size.x / box.size.y * SIGN_LETTERS + 2.0 * SIGN_EDGE + 0.16


## A small enamel plate with a name, for a shelf or a place to work: its rim rolled over, a
## thin line round it and stencilled letters, standing a little off the wall on a screw at each
## end. It isn't lit. `place` is the middle of its back on the wall.
func name_plate(text: String, place: Transform3D, width := 0.9, tint := "navy") -> void:
	const OFF := 0.008
	const SHEET := 0.004
	const ROLL := 0.006
	const ROUND := 0.022
	var high := NAME_PLATE_HIGH
	var face := OFF + SHEET
	var screw := width / 2.0 - 0.045
	for side: float in [-1.0, 1.0]:
		turned("iron", [Vector2(0.012, 0), Vector2(0.012, OFF), Vector2(0, OFF)], place * ShipKit.at(side * screw, 0, 0), 0.42, 0.45, 8)
	var worn_by := wear
	var rusty_by := rust
	wear *= 0.35
	rust *= 0.25
	prism(tint, octagon(Vector2(width, high) - Vector2.ONE * ROLL, ROUND * 0.6), SHEET, place * ShipKit.at(0, 0, OFF + SHEET / 2.0), PackedVector2Array(), 0.3)
	var ring := PackedVector3Array()
	var half := Vector2(width, high) / 2.0 - Vector2.ONE * (ROLL + ROUND)
	for corner in 4:
		var middle := Vector2(half.x if corner in [0, 3] else -half.x, half.y if corner < 2 else -half.y)
		for step in 4:
			var way := Vector2.from_angle((corner + step / 3.0) * PI / 2.0) * ROUND
			ring.append(Vector3(middle.x + way.x, middle.y + way.y, 0))
	ring.append(ring[0])
	tube(tint, ROLL, ring, place * ShipKit.at(0, 0, face), false, 0.3, 0.0, 6)
	var line := Vector2(width, high) - Vector2.ONE * 0.05
	var horiz := _flat(Vector2(line.x, 0.005))
	var vert := _flat(Vector2(0.005, line.y - 0.005))
	horiz.uv2s.fill(Vector2(NO_CREASE, -1.0))
	vert.uv2s.fill(Vector2(NO_CREASE, -1.0))
	for side: float in [-1.0, 1.0]:
		_add(DECAL, horiz, place * ShipKit.at(0, side * line.y / 2.0, face + LIFT), "letters", 0.4)
		_add(DECAL, vert, place * ShipKit.at(side * (line.x - 0.005) / 2.0, 0, face + LIFT), "letters", 0.4)
	for side: float in [-1.0, 1.0]:
		bolt(place * ShipKit.at(side * screw, 0, face, Vector3(0, 0, _random.randf() * PI)), 0.009, 0.004)
	_letters(text.to_upper(), LABEL_FONT, high * 0.38, width - 0.17, place * ShipKit.at(0, -0.026, face + LIFT), "letters")
	_letters(text, Haul.YARD, high * 0.19, width - 0.17, place * ShipKit.at(0, 0.042, face + LIFT), "letters")
	wear = worn_by
	rust = rusty_by


## A name on the floor, for a doorway with no door: a plate let into the deck, with a border of
## bare steel and a bolt at each end of it, too flat to trip on. `place` is on the floor and
## faces up, and the letters' tops point along its Y.
func floor_plate(text: String, place: Transform3D, width := 1.4) -> void:
	const BORDER := 0.03
	const THICK := 0.006
	const CUT := 0.03
	var size := Vector2(width, FLOOR_PLATE)
	var inner := octagon(size - Vector2.ONE * 2.0 * BORDER, CUT - BORDER * (2.0 - sqrt(2.0)))
	prism("steel", octagon(size, CUT), THICK, place * ShipKit.at(0, 0, THICK / 2.0), inner, 0.45)
	prism("gun", inner, THICK - 0.002, place * ShipKit.at(0, 0, (THICK - 0.002) / 2.0), PackedVector2Array(), 0.8)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			bolt(place * ShipKit.at(x * (width / 2.0 - 0.07), y * (size.y / 2.0 - BORDER / 2.0), THICK, Vector3(0, 0, _random.randf() * PI)), 0.009, 0.002)
	var worn_by := wear
	wear = minf(wear, 0.5)
	_letters(text.to_upper(), STENCIL_FONT, minf(0.13, size.y * 0.4), width - 0.16, place * ShipKit.at(0, -0.035, THICK - 0.002 + LIFT), "letters")
	_letters(text, Haul.YARD, 0.045, width - 0.16, place * ShipKit.at(0, 0.09, THICK - 0.002 + LIFT), "letters")
	wear = worn_by


## Letters in `font`, centered, `height` high but no wider than `width`. On LAMP they shine,
## `power` times as bright as the brightest lamp.
func _letters(text: String, font: Font, height: float, width: float, place: Transform3D, tint: String, surface := DECAL, power := 1.0) -> void:
	var letters := _text_shape(text, font)
	var box := _text_box(letters)
	var scale := minf(height / box.size.y, width / box.size.x)
	var out := Shape.new()
	out.vertices = Transform3D(Basis.from_scale(Vector3.ONE * scale), -box.get_center() * scale) * letters.vertices
	out.normals = letters.normals
	out.indices = letters.indices
	for vertex in out.vertices:
		out.uvs.append(Vector2(vertex.x, vertex.y))
	out.uv2s.resize(out.uvs.size())
	out.uv2s.fill(Vector2(NO_CREASE, -1.0))
	_add(surface, out, place, tint, 0.75, 0.0, power)


## The flat faces of some text, made once.
static func _text_shape(text: String, font: Font) -> Shape:
	var key := "text %s %s" % [text, font.resource_path]
	if not _shapes.has(key):
		var mesh := TextMesh.new()
		mesh.text = text
		mesh.font = font
		mesh.font_size = 64
		mesh.depth = 0.0
		var arrays := mesh.get_mesh_arrays()
		var made := Shape.new()
		made.vertices = arrays[Mesh.ARRAY_VERTEX]
		made.normals = arrays[Mesh.ARRAY_NORMAL]
		var raw: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, raw.size(), 3):
			var a := made.vertices[raw[i]]
			var b := made.vertices[raw[i + 1]]
			var c := made.vertices[raw[i + 2]]
			if (c - a).cross(b - a).z > 1e-7:
				made.indices.append_array([raw[i], raw[i + 1], raw[i + 2]])
		_shapes[key] = made
	return _shapes[key]


static func _text_box(letters: Shape) -> AABB:
	var box := AABB(letters.vertices[0], Vector3.ZERO)
	for vertex in letters.vertices:
		box = box.expand(vertex)
	return box


# --- Geometry ------------------------------------------------------------------------------------------

## An octagon round `middle` with flat sides on all four ends, counterclockwise from the lower
## end of its right side. `cut` is what its slopes take off each corner.
static func octagon(size: Vector2, cut: float, middle := Vector2.ZERO) -> PackedVector2Array:
	var x := size.x / 2.0
	var y := size.y / 2.0
	var out := PackedVector2Array([Vector2(x, cut - y), Vector2(x, y - cut), Vector2(x - cut, y), Vector2(cut - x, y),
		Vector2(-x, y - cut), Vector2(-x, cut - y), Vector2(cut - x, -y), Vector2(x - cut, -y)])
	for i in 8:
		out[i] += middle
	return out


func _add(surface: int, shape: Shape, place: Transform3D, tint: String, rough := 0.55, metal := 0.0,
		power := 1.0, pattern := 0) -> void:
	var to := _surfaces[surface]
	var count := shape.vertices.size()
	var first := to.vertices.size()
	var placed := place * shape.vertices
	to.vertices.append_array(placed)
	to.normals.append_array(Transform3D(place.basis, Vector3.ZERO) * shape.normals)
	var tinted: Color = COLORS[tint]
	# Which part this is, in steps of a byte that don't repeat for 256 parts.
	tinted.a = power if surface == LAMP else (_count * 97 % 256) / 255.0
	_count += 1
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(tinted)
	to.colors.append_array(colors)
	var start := to.indices.size()
	to.indices.append_array(shape.indices)
	for i in range(start, to.indices.size()):
		to.indices[i] += first
	if surface == LAMP:
		return
	to.uvs.append_array(shape.uvs)
	to.uv2s.append_array(shape.uv2s)
	var bytes := PackedInt32Array()
	bytes.resize(count)
	bytes.fill(_bytes(wear / 2.0, rust / 2.0, dust / 2.0, grime / 2.0))
	to.amounts.append_array(bytes)
	bytes.fill(_bytes(metal, rough, _gloom, (pattern + 16 * STUFF.get(tint, Stuff.PAINTED)) / 255.0))
	to.finishes.append_array(bytes)
	var creases := PackedFloat32Array()
	creases.resize(count * 4)
	creases.fill(NO_CREASE)
	if _on:
		var on_wall := _on.frame.affine_inverse() * placed
		for i in count:
			var at := on_wall[i]
			creases[i * 4] = at.x
			creases[i * 4 + 1] = _on.length - at.x
			creases[i * 4 + 2] = at.y
			creases[i * 4 + 3] = _on.height - at.y
	to.creases.append_array(creases)


static func _bytes(a: float, b: float, c: float, d: float) -> int:
	var out := 0
	for value: float in [d, c, b, a]:
		out = out << 8 | clampi(roundi(value * 255.0), 0, 255)
	return out


func _pick(mix: Dictionary) -> String:
	var total := 0
	for tint: String in mix:
		total += mix[tint]
	var at := _random.randi() % total
	for tint: String in mix:
		at -= mix[tint]
		if at < 0:
			return tint
	return mix.keys()[0]


func _wire() -> String:
	return WIRES[_random.randi() % WIRES.size()]


func _ball(tint: String, radius: float, at: Vector3) -> void:
	var half := PackedVector2Array()
	for i in 9:
		half.append(Vector2.from_angle((i - 4) * PI / 8.0) * radius)
	turned(tint, half, Transform3D(Basis.IDENTITY, at), 0.42, 0.45, 12, true)


## The middle between two points, with Z from one to the other and Y as far up as it goes.
static func _along(from: Vector3, to: Vector3) -> Transform3D:
	var z := from.direction_to(to)
	var x := (Vector3.UP if absf(z.y) < 0.99 else Vector3.BACK).cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), (from + to) / 2.0)


static func _flat(size: Vector2) -> Shape:
	var out := Shape.new()
	out.rect(Vector3.ZERO, Vector3(size.x / 2.0, 0, 0), Vector3(0, size.y / 2.0, 0))
	return out


static func _box(size: Vector3, back: bool) -> Shape:
	var out := Shape.new()
	var x := Vector3(size.x / 2.0, 0, 0)
	var y := Vector3(0, size.y / 2.0, 0)
	var z := Vector3(0, 0, size.z / 2.0)
	out.rect(z, x, y)
	out.rect(x, -z, y)
	out.rect(-x, z, y)
	out.rect(y, x, -z)
	out.rect(-y, x, z)
	if back:
		out.rect(-z, -x, y)
	return out


static func _prism(outline: PackedVector2Array, depth: float, hole: PackedVector2Array) -> Shape:
	var out := Shape.new()
	var count := outline.size()
	var z := Vector3(0, 0, depth / 2.0)
	var middle := Vector2.ZERO
	for point in outline:
		middle += point / count
	if hole.is_empty():
		# Unified planar UVs eliminate diagonal texture seams; per-edge linear distance gives exact edge wear/bevels.
		for i in count:
			var j := (i + 1) % count
			_side(out, outline[i], outline[j], z)
			var edge := (outline[j] - outline[i]).normalized()
			var d_mid := absf((middle - outline[i]).dot(edge.orthogonal()))
			for front: bool in [true, false]:
				var face := z if front else -z
				var normal := Vector3.BACK if front else Vector3.FORWARD
				var first := out.vertices.size()
				var pts: Array[Vector2] = [outline[i], outline[j], middle]
				var dists: Array[float] = [0.0, 0.0, d_mid]
				for k in 3:
					var p := pts[k]
					out.vertices.append(Vector3(p.x, p.y, 0) + face)
					out.normals.append(normal)
					out.uvs.append(Vector2(p.x if front else -p.x, p.y))
					out.uv2s.append(Vector2(dists[k], -1.0))
				out.indices.append_array([first, first + 2, first + 1] if front else [first, first + 1, first + 2])
		return out
	for i in count:
		var j := (i + 1) % count
		var edge := (outline[j] - outline[i]).normalized()
		_side(out, outline[i], outline[j], z)
		var inner: Array[Vector2] = [hole[i], hole[j]]
		_side(out, hole[j], hole[i], z)
		var wide := (inner[0] - outline[i]).dot(edge.orthogonal())
		for front: bool in [true, false]:
			var face := z if front else -z
			var corners := PackedVector3Array()
			var places := PackedVector2Array()
			for point: Vector2 in [outline[i], outline[j], inner[1], inner[0]]:
				corners.append(Vector3(point.x, point.y, 0) + face)
				places.append(Vector2((point - outline[i]).dot(edge), absf((point - outline[i]).dot(edge.orthogonal()))))
			if not front:
				corners.reverse()
				places.reverse()
			var first := out.vertices.size()
			out.vertices.append_array(corners)
			for k in 4:
				out.normals.append(Vector3.BACK if front else Vector3.FORWARD)
				out.uvs.append(places[k] - Vector2(0, absf(wide) / 2.0))
				out.uv2s.append(Vector2(NO_CREASE, absf(wide) / 2.0))
			out.indices.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
	return out


## The strip between two corners of an outline that goes counterclockwise.
static func _side(out: Shape, a: Vector2, b: Vector2, z: Vector3) -> void:
	var from := Vector3(a.x, a.y, 0)
	var to := Vector3(b.x, b.y, 0)
	out.rect((from + to) / 2.0, z, (from - to) / 2.0)


static func _lathe(profile: PackedVector2Array, sides: int, smooth := false, whole := false) -> Shape:
	var out := Shape.new()
	var widest := 0.0
	for point in profile:
		widest = maxf(widest, point.x)
	var along := 0.0
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var long := a.distance_to(b)
		if long < 0.0001:
			continue
		var way := Vector2(b.y - a.y, a.x - b.x) / long  # Out and forward.
		var first := out.vertices.size()
		var reach := maxf(a.x, b.x)
		for side in sides + 1:
			var turn := Vector2.from_angle(TAU * side / sides)
			for point: Vector2 in [a, b]:
				out.vertices.append(Vector3(point.x * turn.x, point.x * turn.y, point.y))
				var bent := way
				if smooth:  # Halfway to the next piece's way, if there is one.
					var k := i - 1 if point == a else i + 1
					if k >= 0 and k < profile.size() - 1:
						bent += Vector2(profile[k + 1].y - profile[k].y, profile[k].x - profile[k + 1].x).normalized()
					bent = bent.normalized()
				out.normals.append(Vector3(bent.x * turn.x, bent.x * turn.y, bent.y))
				out.uvs.append(Vector2(TAU * (widest if whole else reach) * side / sides, (0.0 if point == a else long) + (along if whole else -long / 2.0)))
				out.uv2s.append(Vector2(NO_CREASE, -1.0) if smooth or whole else Vector2(NO_CREASE, long / 2.0))
			if side < sides:
				var at := first + side * 2
				out.indices.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])
		along += long
	return out


static func _tube(points: PackedVector3Array, radius: float, curved: bool, sides: int) -> Shape:
	var line := points
	if curved and points.size() > 2:
		line = PackedVector3Array()
		var steps := (points.size() - 1) * 3
		for i in steps + 1:
			line.append(CrewMesh._curve(points, false, float(i) / steps))
	var out := Shape.new()
	var length := 0.0
	for i in line.size() - 1:
		length += line[i].distance_to(line[i + 1])
	var way := line[0].direction_to(line[1])
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := way.cross(side)
	var done := 0.0
	for i in line.size():
		var next := line[i].direction_to(line[i + 1]) if i < line.size() - 1 else way
		if i > 0:
			done += line[i - 1].distance_to(line[i])
		# At a bend the ring stands halfway between the two ways, where both pipes meet.
		var across := (way + next).normalized()
		var side_shift := way * side.dot(across) / way.dot(across)
		var up_shift := way * up.dot(across) / way.dot(across)
		var next_side := (side - side_shift).slide(next)
		var next_up := (up - up_shift).slide(next)
		for j in sides + 1:
			var angle := TAU * j / sides
			out.vertices.append(line[i] + ((side - side_shift) * cos(angle) + (up - up_shift) * sin(angle)) * radius)
			out.normals.append(((side + next_side) * cos(angle) + (up + next_up) * sin(angle)).normalized())
			out.uvs.append(Vector2(angle * radius, done))
			out.uv2s.append(Vector2(minf(done, length - done), -1.0))
			if i < line.size() - 1 and j < sides:
				var a := i * (sides + 1) + j
				var b := a + sides + 1
				out.indices.append_array([a, b, a + 1, b, b + 1, a + 1])
		way = next
		side = next_side
		up = next_up
	if sides >= 8:  # Closed at both ends. Cables are too thin to see into.
		var rings := out.vertices.size() / (sides + 1)
		for end: int in [0, rings - 1]:
			var first := out.vertices.size()
			var facing := line[1].direction_to(line[0]) if end == 0 else line[-2].direction_to(line[-1])
			for j in sides:
				var turn := Vector2.from_angle(TAU * j / sides) * radius
				out.vertices.append(out.vertices[end * (sides + 1) + j])
				out.normals.append(facing)
				out.uvs.append(turn)
				out.uv2s.append(Vector2(0.0, -1.0))
			for j in range(1, sides - 1):
				out.indices.append_array([first, first + j, first + j + 1] if end == 0 else [first, first + j + 1, first + j])
	return out
