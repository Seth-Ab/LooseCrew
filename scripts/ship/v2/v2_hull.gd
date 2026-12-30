extends Node3D
## The outside of the Jerry-Rig v2 (docs/SHIP_V2.md, The hull), in the ship's own meters
## (bow -Z, port -X). Built here in code from the layout's `hull` stations and its nose, the same
## on every launch and every peer.
##
## The skin is one closed shell round the rooms and nothing here may reach into them
## (tools/v2_test_rooms.gd checks). Fore of the nose's z everything over its sill is the same
## flat panes as inside. Each gun's blister is a bulge of the skin. It's one mesh on the
## exterior's visual layer, one body on the ship's collision layer, and the two belly doors.
##
## The shape knows no colors: they're `paint`, by what they're for, so that others can be sold.

const EXTERIOR_LAYER := 2
const SHIP_LAYER := 1
const PAINT_SHADER := preload("res://scripts/ship/v2/v2_hull_paint.gdshader")
const CurrentHull := preload("res://scripts/ship/jerry_rig_hull.gd")  # For its name mask.
## Bone and oxide, the paint the ship starts with.
static var BONE_AND_OXIDE := {
	"skin": Color("#ada28a"), "patch": Color("#8d9396"), "odd": Color("#3f6f70"),
	"low": Color("#3a4046"), "accent": Color("#98391f"), "trim": Color("#4b4a47"), "dark": Color("#1c1d1f"),
	"ring": Color("#b98526"), "rail": ShipKit.COLORS["grip"], "mark": Color("#b08a2a"),
	"name": Color("#d8ccae"), "bare": Color("#66615a"),
}
## What glows looks the same in any paint.
const GLOW := {"warm": Color("#ffd9a4"), "cool": Color("#cdeee6"), "rose": Color("#ffb99a"), "red": Color("#ff3a28"), "green": Color("#4dff86"), "white": Color("#fff6e2")}
const WEAR := 0.55

## The glass's outer face stands this far off the panes inside (V2Room.GLASS_THICK).
const GLASS := 0.128  # A hair past the glass inside, so that a look meets this first.
## The stripe along the waterline, and where the pods, doors and marks are.
## The engine room's floor reaches a little past the layout's shape at its two stern corners,
## so the skin stands out there: this far from the middle, up to this z.
const HEEL_X := 5.86
const HEEL_Z: Array[float] = [20.6, 24.45]
const STRIPE := 2.6
const STRIPE_HIGH := 0.4
const BANDS: Array[Vector2] = [Vector2(-20.8, -20.0), Vector2(-19.55, -19.15)]
const BULGE_X := 11.35  # The skin stands out to here round each gun's blister, past its glass inside.
const BULGE_R := 1.7
const BULGE_FADE := 2.6
## The pod over it: the middle of its round section (x), its radius and the face with the ring.
const POD_X := 10.6
const POD_R := 2.2
const POD_FACE := 12.75
const BELLY_HALF := 1.6  # The cargo lift's doors (the layout's `lift`).
## Their hinges are further out than the opening, so that open they're clear of the platform.
const HINGE := BELLY_HALF + 0.08
const AIRLOCK := Vector2(1.45, -18.5)  # Height and z of the round outer door, on the port side.
const RIBS: Array[float] = [-15.6, -7.7, 15.2, 21.6]
## Nozzles stand at the drive bays.
const NOZZLES: Array[Vector2] = [Vector2(-3.4, 1.9), Vector2(3.4, 1.9), Vector2(-3.4, 5.9), Vector2(3.4, 5.9)]
const COWL_INSIDE := 1.78
const COWL_OUTSIDE := 1.96
## The bare mounts for the guns (starboard; port is its mirror) and the dish, and how far
## round each nothing else may stand.
const GUN_MOUNT := Vector3(POD_FACE, 1.55, -3.8)
const DISH_Z := -7.2
const GUN_CLEAR := 1.4
const DISH_CLEAR := 1.3

const NAME_Y := 1.05
const NAME_Z := 7.8
const NAME_SIZE := Vector2(12.0, 2.578)

## The paint, by what it's for. Set it before the hull is in the tree, or call repaint().
var paint: Dictionary = BONE_AND_OXIDE
var _open := 0.0

var _data: Dictionary
var _faces := {}  # "paint", "glow" or "glass" -> [places, normals, colors, uv, uv2].
var _solid := PackedVector3Array()
var _random := RandomNumberGenerator.new()
var _doors: Array[Node3D] = []


func _ready() -> void:
	add_to_group("v2_hulls")
	_data = V2Layout.data
	_build()
	# The rooms' lamps don't reach out here.
	var world := get_parent().get_parent()
	if world and world.has_node("Rooms"):
		for light: Light3D in world.get_node("Rooms").find_children("*", "Light3D", true, false):
			light.light_cull_mask &= ~EXTERIOR_LAYER
			light.shadow_caster_mask &= ~EXTERIOR_LAYER


## Paints it in BONE_AND_OXIDE but for the colors in `colors`.
func repaint(colors: Dictionary) -> void:
	var to: Dictionary = BONE_AND_OXIDE.merged(colors, true)
	if to == paint:
		return
	paint = to
	for child in get_children():
		child.free()
	_doors.clear()
	_build()
	show_open(_open)


## Draws the belly doors from shut (0) to open (1), and their collision with them.
func show_open(amount: float) -> void:
	_open = amount
	for i in _doors.size():
		_doors[i].rotation.z = (-1.0 if i == 0 else 1.0) * clampf(amount, 0.0, 1.0) * PI * 0.55


func _build() -> void:
	_random.seed = 230
	_faces = {}
	_solid = PackedVector3Array()
	_skin()
	_nose()
	_stern()
	_belly()
	_pods()
	_gun_rings()
	_airlock()
	_windows()
	_ribs()
	_roof()
	_sides()
	_scatter()
	add_child(_mesh("Mesh", _faces))
	_add_body()


# --- The shape -----------------------------------------------------------------------------

## Half beam, bottom, top and roundness at `z`.
func station(z: float) -> Array[float]:
	var hull: Array = _data.hull
	var i := 0
	while i < hull.size() - 2 and z > hull[i + 1][0]:
		i += 1
	var t := clampf(inverse_lerp(hull[i][0], hull[i + 1][0], z), 0.0, 1.0)
	var out: Array[float] = []
	for k in range(1, 5):
		out.append(lerpf(hull[i][k], hull[i + 1][k], t))
	return out


## How far the skin is from the middle at a height, without the gun's bulge.
func _round_x(z: float, y: float) -> float:
	var at := station(z)
	var v := clampf(absf(y - (at[1] + at[2]) / 2.0) / ((at[2] - at[1]) / 2.0), 0.0, 1.0)
	return at[0] * pow(maxf(0.0, 1.0 - pow(v, at[3])), 1.0 / at[3])


func skin_x(z: float, y: float) -> float:
	var x := _round_x(z, y)
	if z >= HEEL_Z[0] and z <= HEEL_Z[1] and y < 1.0:
		x = maxf(x, HEEL_X)
	var off := Vector2(z - GUN_MOUNT.z, y - GUN_MOUNT.y).length()
	if off >= BULGE_FADE:
		return x
	return lerpf(x, maxf(x, BULGE_X), 1.0 - smoothstep(BULGE_R, BULGE_FADE, off))


## The roof's height (or the belly's) `x` from the middle.
func _skin_y(z: float, x: float, up := true) -> float:
	var at := station(z)
	var u := clampf(absf(x) / at[0], 0.0, 1.0)
	var h := (at[2] - at[1]) / 2.0 * pow(maxf(0.0, 1.0 - pow(u, at[3])), 1.0 / at[3])
	return (at[1] + at[2]) / 2.0 + (h if up else -h)


## A place on a side of the skin, with Z out of it and X along the ship (to the right, seen from outside).
func _on_side(side: float, z: float, y: float, off := 0.0) -> Transform3D:
	var dy := (skin_x(z, y + 0.05) - skin_x(z, y - 0.05)) / 0.1
	var dz := (skin_x(z + 0.05, y) - skin_x(z - 0.05, y)) / 0.1
	var out := Vector3(side, -dy, -dz).normalized()
	var along := (Vector3.UP.cross(out)).normalized()
	return Transform3D(Basis(along, out.cross(along), out), Vector3(side * skin_x(z, y), y, z) + out * off)


## A place on the roof, with Z up out of it, X across and Y toward the bow.
func _on_roof(x: float, z: float, off := 0.0) -> Transform3D:
	var dx := (_skin_y(z, x + 0.05) - _skin_y(z, x - 0.05)) / 0.1
	var dz := (_skin_y(z + 0.05, x) - _skin_y(z - 0.05, x)) / 0.1
	var out := Vector3(-dx, 1.0, -dz).normalized()
	var across := out.cross(Vector3.FORWARD).normalized() * -1.0
	return Transform3D(Basis(across, out.cross(across), out), Vector3(x, _skin_y(z, x), z) + out * off)


## Half the width of the glass's outer face on the sill at `z`, fore of the nose's z.
func _sill_x(z: float) -> float:
	var rings: Array = _data.nose.rings
	var fore: float = rings[2].z
	if z < fore - 0.01:
		return 0.0
	var line: Array[Vector2] = [Vector2(fore, rings[2].points[0][0]), Vector2(rings[1].z, rings[1].points[0][0]),
		Vector2(rings[0].z, rings[0].points[0][0])]
	var i := 0 if z < line[1].x else 1
	return lerpf(line[i].y, line[i + 1].y, clampf(inverse_lerp(line[i].x, line[i + 1].x, z), 0.0, 1.0))


## Half a cross-section from the middle of the belly to the middle of the roof, the same count
## everywhere. Fore of the nose's z it's cut off at the sill and ends at the glass.
func _section(z: float, nose: bool) -> PackedVector2Array:
	var at := station(z)
	var belly := minf(BELLY_HALF, at[0] * 0.6)
	var low := _skin_y(z, belly, false)
	var stripe := clampf(STRIPE, low + 0.2, at[2] - 0.9)
	var top := minf(stripe + STRIPE_HIGH, at[2] - 0.5)
	var heights: Array[float] = []
	for f: float in [0.05, 0.12, 0.22, 0.34, 0.47, 0.6, 0.72, 0.84, 0.93, 1.0]:
		heights.append(lerpf(low, stripe, f))
	for f: float in [0.0, 0.07, 0.15, 0.24, 0.34, 0.45, 0.56, 0.67, 0.77, 0.85, 0.915, 0.96, 0.99]:
		heights.append(lerpf(top, at[2], f))
	var out := PackedVector2Array([Vector2(0, at[1]), Vector2(belly, low)])
	var sill: float = _data.nose.sill
	for y in heights:
		var cut := minf(y, sill) if nose else y
		out.append(Vector2(skin_x(z, cut), cut))
	out.append(Vector2(minf(_sill_x(z), skin_x(z, minf(sill, at[2]))), minf(sill, at[2])) if nose else Vector2(0, at[2]))
	return out


## Where the skin is cut across, from bow to stern.
func _stations() -> Array[float]:
	var all: Array[float] = []
	for each: Array in _data.hull:
		all.append(each[0])
	all.append_array(HEEL_Z)
	all.append_array([_data.nose.z, _data.nose.rings[1].z, _data.nose.rings[2].z, _data.nose.rings[2].z - 0.15, _data.lift.z0, _data.lift.z1])
	for band in BANDS:
		all.append_array([band.x, band.y])
	for i in 16:
		all.append(GUN_MOUNT.z - 3.0 + i * 0.4)
	all.sort()
	var out: Array[float] = [all[0]]
	for z in all:
		if z - out[-1] < 0.04:
			if z == _data.nose.z or z == _data.lift.z0 or z == _data.lift.z1:
				out[-1] = z
			continue
		var steps := ceili((z - out[-1]) / 1.3)
		var from := out[-1]
		for i in range(1, steps + 1):
			out.append(lerpf(from, z, float(i) / steps))
	return out


func _skin() -> void:
	var stations := _stations()
	var lift: Dictionary = _data.lift
	var nose_z: float = _data.nose.z
	# Round the hull the plating is measured on the middle's section, so that seams run straight.
	var round_at := PackedFloat32Array([0.0])
	var whole := _section(0.0, false)
	for k in whole.size() - 1:
		round_at.append(round_at[-1] + whole[k].distance_to(whole[k + 1]))
	for i in stations.size() - 1:
		var z0 := stations[i]
		var z1 := stations[i + 1]
		var mid := (z0 + z1) / 2.0
		var nose := mid < nose_z
		var a := _section(z0, nose)
		var b := _section(z1, nose)
		var axis := station(mid)
		for side: float in [-1.0, 1.0]:
			for k in a.size() - 1:
				if k == 0 and mid > lift.z0 and mid < lift.z1:
					continue
				var middle := (a[k] + a[k + 1] + b[k] + b[k + 1]) / 4.0
				var role := "low" if k < 11 else "accent" if k == 11 else "skin"
				if k > 11 and BANDS.any(func(band: Vector2) -> bool: return mid > band.x and mid < band.y):
					role = "accent"
				var out := Vector3(side * middle.x, middle.y - (axis[1] + axis[2]) / 2.0, 0)
				if nose and k == a.size() - 2:  # The chin's deck, under the glass.
					role = "trim"
					out = Vector3.UP
				var corners := PackedVector3Array([Vector3(side * a[k].x, a[k].y, z0), Vector3(side * a[k + 1].x, a[k + 1].y, z0),
					Vector3(side * b[k + 1].x, b[k + 1].y, z1), Vector3(side * b[k].x, b[k].y, z1)])
				var plating := PackedVector2Array([Vector2(z0, round_at[k]), Vector2(z0, round_at[k + 1]), Vector2(z1, round_at[k + 1]), Vector2(z1, round_at[k])])
				_quad(corners, out, role, plating, true)
	# The nose's tip and the stern.
	for end: Array in [[stations[0], Vector3.FORWARD, true, "skin"], [stations[-1], Vector3.BACK, false, "low"]]:
		var z: float = end[0]
		var half := _section(z, end[2])
		var middle := Vector3(0, (half[0].y + half[-1].y) / 2.0, z)
		for side: float in [-1.0, 1.0]:
			for k in half.size() - 1:
				_triangle(middle, Vector3(side * half[k].x, half[k].y, z), Vector3(side * half[k + 1].x, half[k + 1].y, z), end[1], end[3], true)


## The frame's face where the whole hull goes on over the glass, the panes and their struts.
func _nose() -> void:
	var nose: Dictionary = _data.nose
	var z: float = nose.z
	var sill: float = nose.sill
	var glass := PackedVector2Array()
	for point: Array in nose.rings[0].points:
		glass.append(Vector2(point[0] + GLASS, point[1] + (GLASS if point[1] > sill else 0.0)))
	var outline := PackedVector2Array([Vector2(skin_x(z, sill), sill)])
	for p in _section(z, false):
		if p.y > sill + 0.05:
			outline.append(p)
	var shape := outline.duplicate()
	for i in range(outline.size() - 2, -1, -1):
		shape.append(Vector2(-outline[i].x, outline[i].y))
	for i in glass.size():
		shape.append(Vector2(-glass[i].x, glass[i].y))
	for i in range(glass.size() - 1, -1, -1):
		shape.append(glass[i])
	var cut := Geometry2D.triangulate_polygon(shape)
	for i in range(0, cut.size(), 3):
		var corners: Array[Vector3] = []
		for k in 3:
			corners.append(Vector3(shape[cut[i + k]].x, shape[cut[i + k]].y, z))
		_triangle(corners[0], corners[1], corners[2], Vector3.FORWARD, "accent", true)
	# The frame's inner lip, from the panes inside to the cap's edge, so that no slit is left.
	var lip := PackedVector2Array()
	var rim := PackedVector2Array()
	for i in glass.size():
		lip.append(Vector2(nose.rings[0].points[i][0], nose.rings[0].points[i][1]))
		rim.append(glass[i])
	for i in range(glass.size() - 1, -1, -1):
		lip.append(Vector2(-lip[i].x, lip[i].y))
		rim.append(Vector2(-glass[i].x, glass[i].y))
	for i in lip.size() - 1:
		_quad(PackedVector3Array([Vector3(lip[i].x, lip[i].y, z), Vector3(lip[i + 1].x, lip[i + 1].y, z), Vector3(rim[i + 1].x, rim[i + 1].y, z), Vector3(rim[i].x, rim[i].y, z)]),
			Vector3.FORWARD, "trim", PackedVector2Array(), true)
	# The deck's middle in front of the glass.
	var tip: float = nose.rings[2].z
	var across: float = nose.rings[2].points[0][0]
	_quad(PackedVector3Array([Vector3(-across, sill, tip - 0.16), Vector3(across, sill, tip - 0.16), Vector3(across, sill, tip), Vector3(-across, sill, tip)]),
		Vector3.UP, "trim", PackedVector2Array(), true)
	var inside := Vector3(0, 4.6, nose.rings[1].z + 0.6)
	for pane: Array in V2Room.nose_panes():
		var corners: PackedVector3Array = pane[0]
		for i in range(1, corners.size() - 1):
			var moved: Array[Vector3] = []
			for corner: Vector3 in [corners[0], corners[i], corners[i + 1]]:
				moved.append(corner - (pane[1] as Vector3) * GLASS)
			_triangle(moved[0], moved[1], moved[2], -(pane[1] as Vector3), "glass", true, "glass")
			# Moved apart, the panes leave slits: what's solid is closed by the panes inside too.
			var p0: Vector3 = corners[0]
			var out_of: Vector3 = -(pane[1] as Vector3)
			var clockwise := (corners[i + 1] - p0).cross(corners[i] - p0).dot(out_of) > 0.0
			_solid.append_array([p0, corners[i], corners[i + 1]] if clockwise else [p0, corners[i + 1], corners[i]])
	for edge: Array in V2Room.nose_edges():
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		_bar(a + (a - inside).normalized() * 0.15, b + (b - inside).normalized() * 0.15, 0.13, "trim")
	# The heavy frame, and the brow over it.
	var round: Array[Vector3] = []
	for p in glass:
		round.append(Vector3(p.x + 0.12, p.y + 0.08, z - 0.12))
	for i in range(glass.size() - 1, -1, -1):
		round.append(Vector3(-glass[i].x - 0.12, glass[i].y + 0.08, z - 0.12))
	for i in round.size() - 1:
		_bar(round[i], round[i + 1], 0.42, "trim")
		for t: float in [0.2, 0.5, 0.8]:
			_box("dark", Vector3(0.11, 0.11, 0.05), Transform3D(Basis.IDENTITY, round[i].lerp(round[i + 1], t) + Vector3(0, 0, -0.23)))
	for i in range(1, round.size() - 2):
		var a := round[i] + Vector3(0, 0.34, 0)
		var b := round[i + 1] + Vector3(0, 0.34, 0)
		_bar(a + Vector3(0, 0, 0.05), b + Vector3(0, 0, 0.05), 0.3, "accent")
	# A hood over the glass's top.
	for i in range(1, round.size() - 2):
		var back := Vector3(0, 0.5, 0.1)
		var front := Vector3(0, 0.22, -0.85)
		var corners := PackedVector3Array([round[i] + back, round[i + 1] + back, round[i + 1] + front, round[i] + front])
		if i > 1 and i < round.size() - 3:
			_quad(corners, Vector3.UP, "accent", PackedVector2Array(), true)
			_quad(corners, Vector3.DOWN, "dark", PackedVector2Array(), true)
			_bar(round[i] + front, round[i + 1] + front, 0.14, "trim")
	# Lamps on the chin.
	for side: float in [-1.0, 1.0]:
		for k in 2:
			var place := _on_side(side, -25.7 + k * 0.55, 2.9, 0.02)
			_tube("trim", 0.21, 0.25, 8, place * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.05)))
			_disc("white", 0.15, 8, place * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.21)), "glow")


## A cowl round each nozzle and plates between them.
func _stern() -> void:
	var z: float = _data.hull[-1][0]
	for i in NOZZLES.size():
		var at := Vector3(NOZZLES[i].x, NOZZLES[i].y, z)
		var tint: String = ["low", "accent", "accent", "low"][i]
		var rings: Array = [[COWL_OUTSIDE + 0.05, -0.5], [COWL_OUTSIDE, 0.75], [COWL_INSIDE + 0.06, 0.9], [COWL_INSIDE, 0.75], [COWL_INSIDE, 0.02]]
		for r in rings.size() - 1:
			for k in 16:
				var from := Vector2.from_angle((k + 0.5) * TAU / 16.0)
				var to := Vector2.from_angle((k + 1.5) * TAU / 16.0)
				var corners := PackedVector3Array()
				for pair: Array in [[from, rings[r]], [to, rings[r]], [to, rings[r + 1]], [from, rings[r + 1]]]:
					var way: Vector2 = pair[0]
					corners.append(at + Vector3(way.x * pair[1][0], way.y * pair[1][0], pair[1][1]))
				var mid := (from + to) / 2.0
				var out := Vector3(mid.x, mid.y, 0) * (1.0 if r == 0 else -1.0 if r == 3 else 0.0) + Vector3(0, 0, 1.0 if r in [1, 2] else 0.0)
				_quad(corners, out, "trim" if r in [1, 3] else tint, PackedVector2Array(), true)
		_disc("dark", COWL_INSIDE, 16, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 0.02)))
	for part: Array in [[Vector3(1.0, 6.4, 0.16), Vector3(0, 3.9, 0.08)], [Vector3(2.6, 0.5, 0.22), Vector3(0, 3.9, 0.11)], [Vector3(2.0, 0.8, 0.14), Vector3(0, 6.4, 0.07)]]:
		_box("low", part[0], Transform3D(Basis.IDENTITY, Vector3(0, 0, z) + part[1]), true)
	# Pipes, hatches and a tail lamp on each side of the nozzles.
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var x := side * (0.7 + k * 0.22)
			_bar(Vector3(x, 0.1, z + 0.14), Vector3(x, 3.4, z + 0.14), 0.12, ["trim", "bare", "accent"][k])
			_bar(Vector3(x, 4.4, z + 0.14), Vector3(x, 7.5, z + 0.14), 0.12, ["trim", "bare", "accent"][k])
		for h: float in [1.9, 5.9]:
			_box("skin", Vector3(1.1, 1.5, 0.08), Transform3D(Basis.IDENTITY, Vector3(side * 6.45, h, z + 0.04)))
			_box("dark", Vector3(0.6, 0.1, 0.08), Transform3D(Basis.IDENTITY, Vector3(side * 6.45, h + 0.4, z + 0.1)))
		_box("low", Vector3(3.4, 0.3, 0.14), Transform3D(Basis.IDENTITY, Vector3(side * 3.4, 3.9, z + 0.14)))
		_box("red", Vector3(0.3, 0.14, 0.06), Transform3D(Basis.IDENTITY, Vector3(side * 6.45, 3.9, z + 0.12)), false, "glow")
	for side: float in [-1.0, 1.0]:
		_box("dark", Vector3(0.4, 2.4, 0.1), Transform3D(Basis.IDENTITY, Vector3(side * 6.2, 3.6, z + 0.05)))
		for k in 7:
			_box("trim", Vector3(0.5, 0.09, 0.12), Transform3D(Basis.IDENTITY, Vector3(side * 6.2, 2.6 + k * 0.33, z + 0.07)))


## The two leaves under the cargo lift, and a frame round them. The shaft behind them is the
## lift's (CargoLift).
func _belly() -> void:
	var lift: Dictionary = _data.lift
	var z0: float = lift.z0
	var z1: float = lift.z1
	var mid := (z0 + z1) / 2.0
	var y := _skin_y(mid, BELLY_HALF, false)
	var c := [Vector3(-BELLY_HALF, y, z0), Vector3(BELLY_HALF, y, z0), Vector3(BELLY_HALF, y, z1), Vector3(-BELLY_HALF, y, z1)]
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var inward := Vector3(0, 0, mid) - (a + b) / 2.0
		inward.y = 0.0
		_box("mark", Vector3(absf(b.x - a.x) + 0.3, 0.05, absf(b.z - a.z) + 0.3), Transform3D(Basis.IDENTITY, (a + b) / 2.0 + Vector3(0, -0.02, 0) - inward.normalized() * 0.16))
	# A skirt past each end of the doors: from below, nothing gets by them.
	for end: float in [z0 - 0.03, z1 + 0.03]:
		_box("low", Vector3(2.0 * HINGE, 0.12, 0.014), Transform3D(Basis.IDENTITY, Vector3(0, y - 0.05, end)), true)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var door := Node3D.new()
		door.name = "BellyDoorPort" if i == 0 else "BellyDoorStarboard"
		door.position = Vector3(side * HINGE, y - 0.06, mid)
		var own := {}
		var kept := _faces
		_faces = own
		var long := z1 - z0 + 0.04  # Over the opening's ends: no slit.
		var middle := Vector3(-side * HINGE / 2.0, 0, 0)
		_box("low", Vector3(HINGE - 0.005, 0.09, long), Transform3D(Basis.IDENTITY, middle))
		for k in 4:
			_box("trim", Vector3(HINGE - 0.21, 0.04, 0.14), Transform3D(Basis.IDENTITY, middle + Vector3(0, -0.06, (k - 1.5) * long / 4.2)))
		_box("accent", Vector3(0.16, 0.05, long - 0.1), Transform3D(Basis.IDENTITY, Vector3(-side * (HINGE - 0.21), -0.062, 0)))
		if i == 0:  # A lip over the seam between the two.
			_box("low", Vector3(0.09, 0.012, long), Transform3D(Basis.IDENTITY, Vector3(HINGE, 0.052, 0)))
		_faces = kept
		door.add_child(_mesh("Leaf", own))
		var body := StaticBody3D.new()
		body.name = "Body"
		body.collision_layer = SHIP_LAYER
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(HINGE - 0.005, 0.09, long)
		shape.position = middle
		body.add_child(shape)
		if i == 0:
			var lip := CollisionShape3D.new()
			lip.shape = BoxShape3D.new()
			lip.shape.size = Vector3(0.09, 0.012, long)
			lip.position = Vector3(HINGE, 0.052, 0)
			body.add_child(lip)
		door.add_child(body)
		add_child(door)
		_doors.append(door)


## A long rounded pod on each side for the gun's workings. Only its outer half, clear of the
## blister that's inside it.
func _pods() -> void:
	var z := GUN_MOUNT.z
	const STEPS: Array[Vector2] = [Vector2(-5.4, 0.25), Vector2(-4.7, 1.05), Vector2(-3.6, 1.75), Vector2(-2.3, POD_R), Vector2(2.3, POD_R),
		Vector2(3.1, 1.85), Vector2(3.9, 1.1), Vector2(4.3, 0.35)]
	const SIDES := 14
	for side: float in [-1.0, 1.0]:
		var rings: Array[PackedVector3Array] = []
		for step in STEPS:
			var ring := PackedVector3Array()
			for k in SIDES + 1:
				var turn := lerpf(-1.75, 1.75, float(k) / SIDES)
				ring.append(Vector3(side * (POD_X + cos(turn) * step.y), GUN_MOUNT.y + sin(turn) * step.y, z + step.x))
			rings.append(ring)
		for i in rings.size() - 1:
			for k in SIDES:
				var turn := lerpf(-1.75, 1.75, (k + 0.5) / SIDES)
				var lean: float = (STEPS[i].y - STEPS[i + 1].y) / (STEPS[i + 1].x - STEPS[i].x)
				var tint := "trim" if i == 2 or i == 4 else "low"
				_quad(PackedVector3Array([rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]),
					Vector3(side * cos(turn), sin(turn), lean), tint, PackedVector2Array(), true)
		for seam: float in [-2.3, 2.3]:
			for k in SIDES + 1:
				var turn := lerpf(-1.45, 1.45, float(k) / SIDES)
				_box("bare", Vector3.ONE * 0.09, Transform3D(Basis.IDENTITY, Vector3(side * (POD_X + cos(turn) * (POD_R + 0.02)), GUN_MOUNT.y + sin(turn) * (POD_R + 0.02), z + seam)))
		var out := Basis(Vector3(0, 0, -side), Vector3.UP, Vector3(side, 0, 0))
		_tube("low", 1.78, POD_FACE - 11.9 - 0.02, 24, Transform3D(out, Vector3(side * 11.9, GUN_MOUNT.y, z)))


## A ring on the face of each pod, shut with a plate until there's a gun.
func _gun_rings() -> void:
	for side: float in [-1.0, 1.0]:
		var out := Basis(Vector3(0, 0, -side), Vector3.UP, Vector3(side, 0, 0))
		var at := Transform3D(out, Vector3(side * GUN_MOUNT.x, GUN_MOUNT.y, GUN_MOUNT.z))
		_ring("accent", 1.3, 1.72, 0.3, 24, at)
		_disc("dark", 1.3, 24, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.05)))
		_ring("trim", 0.55, 0.8, 0.12, 16, at)
		for i in 8:
			var turn := i * TAU / 8.0
			_box("trim", Vector3(0.5, 0.09, 0.08), at * Transform3D(Basis(Vector3.BACK, turn), Vector3(cos(turn), sin(turn), 0) * 1.05 + Vector3(0, 0, 0.09)))
		for i in 16:
			var turn := (i + 0.5) * TAU / 16.0
			_box("dark", Vector3(0.12, 0.12, 0.08), at * Transform3D(Basis.IDENTITY, Vector3(cos(turn) * 1.51, sin(turn) * 1.51, 0.32)))


func _airlock() -> void:
	var at := _on_side(-1.0, AIRLOCK.y, AIRLOCK.x, 0.0)
	at = at * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.12))
	_ring("ring", 0.95, 1.38, 0.42, 24, at)
	_disc("low", 0.95, 24, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.24)))
	_ring("trim", 0.3, 0.42, 0.34, 16, at)
	_disc("white", 0.3, 16, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.29)), "glow")
	for i in 6:
		var turn := i * TAU / 6.0
		_box("trim", Vector3(0.55, 0.1, 0.07), at * Transform3D(Basis(Vector3.BACK, turn), Vector3(cos(turn), sin(turn), 0) * 0.67 + Vector3(0, 0, 0.27)))
	for i in 18:
		var turn := i * TAU / 18.0
		_box("dark", Vector3(0.11, 0.11, 0.08), at * Transform3D(Basis.IDENTITY, Vector3(cos(turn) * 1.17, sin(turn) * 1.17, 0.44)))


## Lit panes where the rooms have windows.
func _windows() -> void:
	var world := get_parent().get_parent()
	if world == null or not world.has_node("Rooms"):
		return
	const TINTS: Array[String] = ["warm", "warm", "warm", "rose", "cool", "warm"]
	var count := 0
	for room: Node in world.get_node("Rooms").get_children():
		for window: Dictionary in room.windows:
			var side := signf(window.x)
			var y: float = V2Layout.floor_y(room.room) + (window.sill + window.top) / 2.0
			var at := _on_side(side, window.z, y)
			var size := Vector2(window.width, window.top - window.sill + 0.1)
			var glow: String = TINTS[count % TINTS.size()]
			count += 1
			_plate("trim", _octagon(size + Vector2.ONE * 0.36, 0.34), 0.2, at)
			_plate("dark", _octagon(size + Vector2.ONE * 0.1, 0.27), 0.23, at)
			_plate(glow, _octagon(size - Vector2.ONE * 0.04, 0.22), 0.245, at, "glow")
			_box("trim", Vector3(0.09, size.y, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.27)))
			for x: float in [-1.0, 1.0]:
				for h: float in [-1.0, 1.0]:
					_box("dark", Vector3(0.09, 0.09, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(x * size.x * 0.47, h * size.y * 0.55, 0.2)))


## Frames that stand out of the skin, with rows of bolts.
func _ribs() -> void:
	for z in RIBS:
		var half := _section(z, false)
		var at := station(z)
		var axis := Vector2(0, (at[1] + at[2]) / 2.0)
		for side: float in [-1.0, 1.0]:
			for k in half.size() - 1:
				var a := Vector2(side * half[k].x, half[k].y)
				var b := Vector2(side * half[k + 1].x, half[k + 1].y)
				if a.distance_to(b) < 0.02:
					continue
				var a_out := a + (a - axis).normalized() * 0.1
				var b_out := b + (b - axis).normalized() * 0.1
				var mid := (a + b) / 2.0 - axis
				var out := Vector3(mid.x, mid.y, 0)
				_quad(PackedVector3Array([Vector3(a_out.x, a_out.y, z - 0.2), Vector3(b_out.x, b_out.y, z - 0.2), Vector3(b_out.x, b_out.y, z + 0.2), Vector3(a_out.x, a_out.y, z + 0.2)]), out, "trim")
				for way: float in [-1.0, 1.0]:
					var edge := z + way * 0.2
					_quad(PackedVector3Array([Vector3(a.x, a.y, edge), Vector3(b.x, b.y, edge), Vector3(b_out.x, b_out.y, edge), Vector3(a_out.x, a_out.y, edge)]), Vector3(0, 0, way), "trim")
				var long := a.distance_to(b)
				for n in maxi(1, roundi(long / 0.5)):
					var spot := a_out.lerp(b_out, (n + 0.5) / maxi(1, roundi(long / 0.5)))
					var normal := Vector3(b_out.y - a_out.y, a_out.x - b_out.x, 0).normalized()
					if normal.dot(out) < 0.0:
						normal = -normal
					_box("bare", Vector3(0.09, 0.09, 0.07), Transform3D(_facing(normal), Vector3(spot.x, spot.y, z) + normal * 0.02))


# --- Bolted on top ----------------------------------------------------------------------------

## A long hump with sloped ends on the roof.
func _hump(tint: String, z0: float, z1: float, half: float, high: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for step: Array in [[z0, 0.05], [z0 + 0.9, 1.0], [z1 - 0.5, 1.0], [z1, 0.25]]:
		var z: float = step[0]
		var top: float = _skin_y(z, 0) + high * step[1]
		var foot := _skin_y(z, half) - 0.06
		rings.append(PackedVector3Array([Vector3(-half, foot, z), Vector3(-half * 0.72, top, z), Vector3(half * 0.72, top, z), Vector3(half, foot, z)]))
	for i in rings.size() - 1:
		for k in 3:
			_quad(PackedVector3Array([rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]), Vector3(k - 1, 1, 0), tint, PackedVector2Array(), true)
	for end: Array in [[0, Vector3.FORWARD], [rings.size() - 1, Vector3.BACK]]:
		var ring := rings[end[0]]
		_quad(ring, end[1], tint, PackedVector2Array(), true)


func _roof() -> void:
	# The dish's hump and its bare mount.
	_hump("skin", -11.4, -5.0, 1.6, 1.15)
	_tube("trim", 0.7, 0.16, 16, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, _skin_y(DISH_Z, 0) + 1.12, DISH_Z)))
	_disc("dark", 0.45, 16, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, _skin_y(DISH_Z, 0) + 1.3, DISH_Z)))
	# Two long hatches with slats and a striped edge.
	for side: float in [-1.0, 1.0]:
		var x := side * 1.75
		for k in 7:
			var z := -1.6 + k * 1.2
			_box("skin" if k % 3 else "patch", Vector3(2.9, 0.12, 1.14), Transform3D(Basis.IDENTITY, Vector3(x, _skin_y(z, x) + 0.06, z)))
			_box("trim", Vector3(2.5, 0.1, 0.14), Transform3D(Basis.IDENTITY, Vector3(x, _skin_y(z, x) + 0.15, z + 0.3)))
		for k in 26:
			var z := -2.0 + k * 0.32
			_box("mark" if k % 2 else "dark", Vector3(0.16, 0.14, 0.32), Transform3D(Basis.IDENTITY, Vector3(side * 3.32, _skin_y(z, side * 3.32) + 0.05, z)))
	# The aft hump, its grille and two aerials.
	_hump("low", 11.4, 18.2, 1.5, 1.1)
	for k in 6:
		_box("dark", Vector3(1.7, 0.08, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, _skin_y(13.0 + k * 0.55, 0) + 1.12, 13.0 + k * 0.55)))
	for aerial: Array in [[Vector3(-0.6, 0, 16.4), 2.7], [Vector3(0.55, 0, 17.1), 2.0]]:
		var foot: Vector3 = aerial[0] + Vector3(0, _skin_y(aerial[0].z, 0) + 0.9, 0)
		var tip := foot + Vector3(0, aerial[1], 0)
		_bar(foot, tip, 0.07, "bare")
		for h: float in [0.6, 0.8]:
			_bar(foot.lerp(tip, h) + Vector3(-0.3, 0, 0), foot.lerp(tip, h) + Vector3(0.3, 0, 0), 0.035, "bare")
		_box("red", Vector3.ONE * 0.16, Transform3D(Basis.IDENTITY, tip + Vector3(0, 0.08, 0)), false, "glow")
	# Rails along both edges of the roof.
	for side: float in [-1.0, 1.0]:
		var last := Vector3.INF
		for k in 21:
			var z := -13.0 + k * 1.2
			var x := side * station(z)[0] * 0.66
			var at := _on_roof(x, z, 0.28).origin
			if last != Vector3.INF:
				_bar(last, at, 0.09, "rail")
			last = at
			_bar(_on_roof(x, z).origin, at, 0.07, "trim")
	# Fins at the stern, out and up, with a light on each.
	for side: float in [-1.0, 1.0]:
		var foot0 := _on_roof(side * station(17.0)[0] * 0.82, 17.0, -0.1).origin
		var foot1 := _on_roof(side * station(23.0)[0] * 0.82, 23.0, -0.1).origin
		var way := Vector3(side * 0.7, 0.72, 0).normalized()
		var tip0 := foot0 + way * 4.2 + Vector3(0, 0, 4.0)
		var tip1 := foot1 + way * 4.2 + Vector3(0, 0, 1.6)
		var thick := Vector3(-side * 0.72, 0.7, 0).normalized() * 0.11
		var faces := [foot0, foot1, tip1, tip0]
		for off: float in [-1.0, 1.0]:
			_quad(PackedVector3Array([faces[0] + thick * off, faces[1] + thick * off, faces[2] + thick * off, faces[3] + thick * off]), thick * off, "skin", PackedVector2Array(), true)
			for k in 6:
				var t := 0.16 + k * 0.13
				var from: Vector3 = foot0.lerp(tip0, t) + Vector3(0, 0, 0.35) + thick * off * 1.3
				var to: Vector3 = foot1.lerp(tip1, t) - Vector3(0, 0, 0.35) + thick * off * 1.3
				_bar(from, to, 0.07, "trim")
		for i in 4:
			_bar(faces[i], faces[(i + 1) % 4], 0.24, "accent" if i == 2 else "trim")
		_box("red" if side < 0.0 else "green", Vector3.ONE * 0.2, Transform3D(Basis.IDENTITY, tip1 + way * 0.2), false, "glow")


## Along the sides: a fairing with vents aft, a run of pipes, small hatches.
func _sides() -> void:
	for side: float in [-1.0, 1.0]:
		var rows: Array[PackedVector3Array] = []
		for step: Array in [[11.4, 0.05, 0.5], [12.4, 0.55, 1.0], [18.6, 0.55, 1.0], [21.6, 0.08, 0.35]]:
			var z: float = step[0]
			var half: float = 0.95 * step[2]
			var ring := PackedVector3Array()
			for part: Vector2 in [Vector2(-half, -0.05), Vector2(-half * 0.75, step[1]), Vector2(half * 0.75, step[1]), Vector2(half, -0.05)]:
				ring.append(Vector3(side * (skin_x(z, 4.7 + part.x) + part.y), 4.7 + part.x, z))
			rows.append(ring)
		for i in rows.size() - 1:
			for k in 3:
				_quad(PackedVector3Array([rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]), Vector3(side, k - 1, 0), "low", PackedVector2Array(), true)
		for group in 4:
			for k in 5:
				_box("dark", Vector3(0.95, 0.09, 0.05), _on_side(side, 13.3 + group * 1.25, 4.35 + k * 0.17, 0.57))
		for i in 3:
			var y := 3.25 + i * 0.22
			var z := 0.9
			while z < 21.0:
				var next := minf(z + 1.6, 21.0)
				_bar(_on_side(side, z, y, 0.14).origin, _on_side(side, next, y, 0.14).origin, 0.15, ["trim", "bare", "accent"][i])
				z = next
		for k in 11:
			_box("dark", Vector3(0.16, 0.82, 0.2), _on_side(side, 1.4 + k * 2.0, 3.47, 0.1))


## Hatches, vents and plates from somewhere else, all over.
func _scatter() -> void:
	for i in 240:
		var z := _random.randf_range(-19.0, 25.0)
		var roof := i % 2 == 0
		var side := -1.0 if _random.randf() < 0.5 else 1.0
		var at: Transform3D
		var kind := _random.randi() % 6
		var size := Vector2(_random.randf_range(0.6, 1.3), _random.randf_range(0.4, 0.9))
		if roof:
			var x := side * _random.randf_range(0.5, station(z)[0] * 0.62)
			if absf(x) < 3.8 and z > -12.0 and z < 18.5:
				continue  # The humps and the hatches.
			at = _on_roof(x, z)
		else:
			var y := _random.randf_range(-0.2, 7.0)
			var busy := absf(z - GUN_MOUNT.z) < 6.0 and absf(y - GUN_MOUNT.y) < 2.6 or y > 3.9 and y < 6.0 and z > -16.0 and z < 9.5 \
					or y > 2.6 and y < 4.0 and z > 0.0 or y < 2.4 and y > -0.4 and z > 1.6 and z < 14.0 or y > 3.4 and y < 6.0 and z > 11.0 \
					or Vector2(z - AIRLOCK.y, y - AIRLOCK.x).length() < 2.2 or y > station(z)[2] - 1.0
			if busy:
				continue
			at = _on_side(side, z, y)
		if RIBS.any(func(rib: float) -> bool: return absf(z - rib) < 0.9):
			continue
		match kind:
			0:  # A vent.
				_box("trim", Vector3(size.x, size.y, 0.05), at)
				for k in 4:
					_box("dark", Vector3(size.x - 0.12, size.y * 0.11, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0, (k - 1.5) * size.y * 0.21, 0.04)))
			1:  # A hatch with a handle.
				_box("skin" if at.origin.y > STRIPE else "low", Vector3(size.x, size.y, 0.07), at)
				_box("dark", Vector3(size.x * 0.4, 0.07, 0.07), at * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.22, 0.05)))
			2:  # Two round caps.
				for x: float in [-0.2, 0.2]:
					_tube("dark", 0.13, 0.09, 8, at * Transform3D(Basis.IDENTITY, Vector3(x, 0, -0.01)))
			3:  # A plate from another ship.
				var tint: String = ["patch", "odd", "patch", "trim"][_random.randi() % 4]
				_box(tint, Vector3(size.x * 1.3, size.y, 0.035), at)
				for x: float in [-1.0, 1.0]:
					for y: float in [-1.0, 1.0]:
						_box("dark", Vector3(0.07, 0.07, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(x * (size.x * 0.65 - 0.1), y * (size.y / 2.0 - 0.09), 0.02)))


# --- Drawing --------------------------------------------------------------------------------

static func _facing(out: Vector3) -> Basis:
	var x := (Vector3.UP if absf(out.y) < 0.95 else Vector3.BACK).cross(out).normalized()
	return Basis(x, out.cross(x), out)


static func _octagon(size: Vector2, cut: float) -> PackedVector2Array:
	var w := size.x / 2.0
	var h := size.y / 2.0
	var c := minf(cut, minf(w, h) * 0.9)
	return PackedVector2Array([Vector2(-w + c, -h), Vector2(w - c, -h), Vector2(w, -h + c), Vector2(w, h - c), Vector2(w - c, h), Vector2(-w + c, h), Vector2(-w, h - c), Vector2(-w, -h + c)])


## One triangle that faces `out`. `plating` are its places for the paint's plates.
func _triangle(a: Vector3, b: Vector3, c: Vector3, out: Vector3, role: String, solid := false, surface := "paint", plating := PackedVector2Array()) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 1e-9:
		return
	var corners: Array[Vector3] = [a, b, c]
	var order: Array[int] = [0, 1, 2]
	if normal.dot(out) < 0.0:  # Godot's front faces go clockwise.
		order = [0, 2, 1]
		normal = -normal
	normal = normal.normalized()
	if not _faces.has(surface):
		_faces[surface] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]
	var to: Array = _faces[surface]
	var color: Color = GLOW[role] if surface == "glow" else Color(0.55, 0.75, 0.85, 0.16) if surface == "glass" else paint[role]
	for i in order:
		to[0].append(corners[i])
		to[1].append(normal)
		to[2].append(color)
		to[3].append(plating[i] if plating else Vector2.ZERO)
		to[4].append(Vector2(1.0 if plating else 0.0, 0.0))
		if solid:
			_solid.append(corners[i])


func _quad(c: PackedVector3Array, out: Vector3, role: String, plating := PackedVector2Array(), solid := false, surface := "paint") -> void:
	var first := PackedVector2Array([plating[0], plating[1], plating[2]]) if plating else plating
	var second := PackedVector2Array([plating[0], plating[2], plating[3]]) if plating else plating
	_triangle(c[0], c[1], c[2], out, role, solid, surface, first)
	_triangle(c[0], c[2], c[3], out, role, solid, surface, second)


func _box(role: String, size: Vector3, place: Transform3D, solid := false, surface := "paint") -> void:
	var half := size / 2.0
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var corners := PackedVector3Array()
			for pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var at := Vector3.ZERO
				at[axis] = way * half[axis]
				at[u] = pair.x * half[u]
				at[v] = pair.y * half[v]
				corners.append(place * at)
			var out := Vector3.ZERO
			out[axis] = way
			_quad(corners, place.basis * out, role, PackedVector2Array(), solid, surface)


## A square bar from one place to another.
func _bar(a: Vector3, b: Vector3, thick: float, role: String) -> void:
	var z := a.direction_to(b)
	_box(role, Vector3(thick, thick, a.distance_to(b) + thick * 0.5), Transform3D(_facing(z), (a + b) / 2.0))


## A flat shape on a place's X and Y, standing `high` out along its Z.
func _plate(role: String, shape: PackedVector2Array, high: float, place: Transform3D, surface := "paint") -> void:
	var count := shape.size()
	for i in count:
		var a := shape[i]
		var b := shape[(i + 1) % count]
		var mid := (a + b) / 2.0
		_triangle(place * Vector3(0, 0, high), place * Vector3(a.x, a.y, high), place * Vector3(b.x, b.y, high), place.basis.z, role, false, surface)
		_quad(PackedVector3Array([place * Vector3(a.x, a.y, -0.1), place * Vector3(b.x, b.y, -0.1), place * Vector3(b.x, b.y, high), place * Vector3(a.x, a.y, high)]),
			place.basis * Vector3(mid.x, mid.y, 0), role, PackedVector2Array(), false, surface)


func _circle(radius: float, sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		out.append(Vector2.from_angle((i + 0.5) * TAU / sides) * radius)
	return out


func _tube(role: String, radius: float, high: float, sides: int, place: Transform3D) -> void:
	_plate(role, _circle(radius, sides), high, place)


func _disc(role: String, radius: float, sides: int, place: Transform3D, surface := "paint") -> void:
	var ring := _circle(radius, sides)
	for i in sides:
		_triangle(place.origin, place * Vector3(ring[i].x, ring[i].y, 0), place * Vector3(ring[(i + 1) % sides].x, ring[(i + 1) % sides].y, 0), place.basis.z, role, true, surface)


## A round frame on a place's X and Y, `high` out along its Z.
func _ring(role: String, inner: float, outer: float, high: float, sides: int, place: Transform3D) -> void:
	var a := _circle(inner, sides)
	var b := _circle(outer, sides)
	for i in sides:
		var j := (i + 1) % sides
		var mid := (a[i] + a[j]) / 2.0
		var front := Vector3(0, 0, high)
		_quad(PackedVector3Array([place * (Vector3(a[i].x, a[i].y, 0) + front), place * (Vector3(b[i].x, b[i].y, 0) + front), place * (Vector3(b[j].x, b[j].y, 0) + front), place * (Vector3(a[j].x, a[j].y, 0) + front)]),
			place.basis.z, role, PackedVector2Array(), true)
		for edge: Array in [[b, 1.0], [a, -1.0]]:
			var ring: PackedVector2Array = edge[0]
			_quad(PackedVector3Array([place * Vector3(ring[i].x, ring[i].y, -0.1), place * Vector3(ring[j].x, ring[j].y, -0.1), place * (Vector3(ring[j].x, ring[j].y, 0) + front), place * (Vector3(ring[i].x, ring[i].y, 0) + front)]),
				place.basis * Vector3(mid.x, mid.y, 0) * edge[1], role, PackedVector2Array(), true)


# --- The mesh and the body --------------------------------------------------------------------

func _mesh(title: String, faces: Dictionary) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for surface: String in faces:
		var from: Array = faces[surface]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = from[0]
		arrays[Mesh.ARRAY_NORMAL] = from[1]
		arrays[Mesh.ARRAY_COLOR] = from[2]
		arrays[Mesh.ARRAY_TEX_UV] = from[3]
		arrays[Mesh.ARRAY_TEX_UV2] = from[4]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _material(surface))
	var out := MeshInstance3D.new()
	out.name = title
	out.mesh = mesh
	out.layers = EXTERIOR_LAYER
	return out


func _material(surface: String) -> Material:
	if surface == "paint":
		var out := ShaderMaterial.new()
		out.shader = PAINT_SHADER
		out.set_shader_parameter("wear", WEAR)
		out.set_shader_parameter("accent", paint.accent)
		out.set_shader_parameter("bare", paint.bare)
		out.set_shader_parameter("name_paint", paint.name)
		out.set_shader_parameter("name_mask", ImageTexture.create_from_image(CurrentHull.name_mask()))
		out.set_shader_parameter("name_at", Vector3(skin_x(NAME_Z, NAME_Y), NAME_Y, NAME_Z))
		out.set_shader_parameter("name_size", NAME_SIZE)
		out.set_shader_parameter("name_deep", 0.7)
		out.set_shader_parameter("seam_width", 0.035)
		out.set_shader_parameter("soot_from", 17.0)
		out.set_shader_parameter("soot_to", 28.0)
		return out
	var out := StandardMaterial3D.new()
	out.vertex_color_use_as_albedo = true
	if surface == "glow":
		out.albedo_color = Color(1.7, 1.7, 1.7)  # Over the glow's threshold.
	out.vertex_color_is_srgb = true
	out.disable_fog = true
	if surface == "glow":
		out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		out.roughness = 0.08
		out.metallic_specular = 0.8
	return out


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
