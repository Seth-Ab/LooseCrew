extends Node3D
## The outside of the Jerry-Rig v2 (docs/SHIP_V2.md, The hull), in the ship's own meters
## (bow -Z, port -X). Built here in code from the layout's `hull` stations, its nose, and the
## rooms' windows, the same on every launch and every peer.
##
## The closed skin is the collision body and dark seam backing under individual 3D armor plates
## that follow skin_x()/_skin_y(). Every part takes its color from `paint`, so all six shop
## paints work. Everything here lives on EXTERIOR_LAYER (2), including the space backdrop.

## How far from every room a camera must be to count as outside: more than the deck between two
## rooms is thick.
const BESIDE := 0.7
const EXTERIOR_LAYER := 2
const SHIP_LAYER := 1
const PAINT_SHADER := preload("res://scripts/ship/v2/v2_hull_paint.gdshader")
const CurrentHull := preload("res://scripts/ship/jerry_rig_hull.gd")  # For its name mask.
const Frames := preload("res://scripts/ship/v2/v2_window_frames.gd")
const NoseFrame := preload("res://scripts/ship/v2/v2_nose_frame.gd")
const SkyScript := preload("res://scripts/ship/v2/v2_sky.gd")

## Bone and oxide, the paint the ship starts with.
static var BONE_AND_OXIDE := {
	"skin": Color("#ada28a"), "patch": Color("#8d9396"), "odd": Color("#3f6f70"),
	"low": Color("#3a4046"), "accent": Color("#98391f"), "trim": Color("#4b4a47"), "dark": Color("#1c1d1f"),
	"ring": Color("#b98526"), "rail": ShipKit.COLORS["grip"], "mark": Color("#b08a2a"),
	"name": Color("#d8ccae"), "bare": Color("#66615a"),
}
## What glows looks the same in any paint. Window tints are warm and controlled so panes & bars read.
const GLOW := {
	"warm": Color("#f2be6a"), "cool": Color("#9ed8d4"), "rose": Color("#e49b6c"),
	"red": Color("#ff3a28"), "green": Color("#4dff86"), "white": Color("#fff6e2"),
	"amber": Color("#ffaa44"),
}
const WEAR := 0.55

const GLASS := 0.128  # A hair past the glass inside, so that a look meets this first.
const HEEL_X := 5.86
const HEEL_Z: Array[float] = [20.6, 24.45]
const STRIPE := 2.6
const STRIPE_HIGH := 0.42
const POD_X := 9.9
const POD_R := 2.2
const POD_FACE := 12.75
## The opening in the skin and the pod that a ball turret rides out of.
const MOUTH := 1.5
const BELLY_HALF := 1.6
const HINGE := BELLY_HALF + 0.08
const AIRLOCK := Vector2(1.45, -18.5)  # (y, z) on port side.
## The first one is the frame the nose runs on from.
const RIBS: Array[float] = [-20.86, -16.5, -7.7, 15.2, 21.6]
const NOZZLES: Array[Vector2] = [Vector2(-3.4, 1.9), Vector2(3.4, 1.9), Vector2(-3.4, 5.9), Vector2(3.4, 5.9)]
const COWL_INSIDE := 1.78
const COWL_OUTSIDE := 1.98
const GUN_MOUNT := Vector3(POD_FACE, 1.55, -3.8)
const DISH_Z := -6.65
const GUN_CLEAR := 1.4
const DISH_CLEAR := 1.3

## The side strakes of plates: which band of the side (belly to waterline, the stripe, up to the
## roof), from how far up it to how far, and the paint.
const STRAKES: Array = [
	[0, 0.00, 0.34, "low"],
	[0, 0.34, 0.68, "low"],
	[0, 0.68, 1.00, "low"],
	[1, 0.00, 1.00, "accent"],
	[2, 0.00, 0.26, "skin"],
	[2, 0.26, 0.54, "skin"],
	[2, 0.54, 0.80, "skin"],
	[2, 0.80, 1.00, "skin"],
]
## Past this far from a window, a warm pane stands in for the room behind it: V2View doesn't
## draw rooms further off (V2View.OUT_REACH).
const FAR_PANE := 55.0

## The nose: how far below the sill the skin turns in toward the glass, how far the glass's
## feet are out and up from the sill there, and how far forward the brow reaches over its top
## and its sides.
const COAMING := 0.36
const FOOT := Vector2(0.2, 0.07)
const BROW_Z := -22.15
const SIDE_Z := -21.3

const NAME_Y := 1.05
const NAME_Z := 7.8
const NAME_SIZE := Vector2(12.0, 2.578)

static var _win_shader: Shader
static var _name_tex: ImageTexture

## The paint, by what it's for. Set it before the hull is in the tree, or call repaint().
var paint: Dictionary = BONE_AND_OXIDE
var _open := 0.0

var _data: Dictionary
var _faces := {}  # "paint", "glow", "glass" -> [verts, normals, colors, uv, uv2].
var _solid := PackedVector3Array()
var _random := RandomNumberGenerator.new()
var _doors: Array[Node3D] = []
var _windows_at: Array[Dictionary] = []  # Frames.place() of each, with "exit" and "hole".
var _exterior_culling := false


func _world() -> Node:
	var p := get_parent()
	return p.get_parent() if p else null


func _ready() -> void:
	add_to_group("v2_hulls")
	process_priority = 200  # After V2View (100) and CargoLift (0).
	_data = V2Layout.data
	_build()
	_add_backdrop()
	# The rooms' lamps don't reach out here.
	var world := _world()
	if world and world.has_node("Rooms"):
		for light: Light3D in world.get_node("Rooms").find_children("*", "Light3D", true, false):
			light.light_cull_mask &= ~EXTERIOR_LAYER
			light.shadow_caster_mask &= ~EXTERIOR_LAYER


## While the camera is outside the ship (menu, turrets, outside shots), the cargo lift's bay and
## guides are hidden when the belly doors are shut. Which rooms show through the windows is
## V2View's.
func _process(_delta: float) -> void:
	var world := _world()
	if world == null or not world.has_node("Rooms"):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var view := world.get_node_or_null("View")
	var v2_enabled: bool = view == null or view.enabled
	var pos := cam.global_position
	var outside := v2_enabled and is_outside(pos)
	if outside:
		_apply_outside_cull(world)
		_exterior_culling = true
	elif _exterior_culling:
		_restore_inside(world)
		_exterior_culling = false


## Whether a camera at `at` is out in space. A place in a doorway, a hatch or the skin is in no
## room either, but has one right beside it.
static func is_outside(at: Vector3) -> bool:
	if LoadingBay.holds(at) or V2View.space_at(at) != "":
		return false
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		if V2View.space_at(at + way * BESIDE) != "":
			return false
	return true


func _apply_outside_cull(world: Node) -> void:
	var lift := world.get_node_or_null("CargoLift")
	var lift_up: bool = lift == null or lift.mode == CargoLift.Mode.TOP
	if lift and lift_up:
		for sub_name: String in ["LoadingBay", "Guides"]:
			var sub := lift.get_node_or_null(sub_name) as Node3D
			if sub and sub.visible:
				sub.visible = false
		var hold_post := lift.get_node_or_null("HoldPost")
		if hold_post:
			for child: Node in hold_post.get_children():
				var n3d := child as Node3D
				if n3d == null:
					continue
				if n3d.name.contains("Bay") or n3d.position.y < -1.0:
					if n3d.visible:
						n3d.visible = false
				elif child is MeshInstance3D:
					var aabb: AABB = n3d.global_transform * (child as MeshInstance3D).get_aabb()
					if aabb.position.y < -1.0 and n3d.visible:
						n3d.visible = false


func _restore_inside(world: Node) -> void:
	var lift := world.get_node_or_null("CargoLift")
	if lift:
		var guides := lift.get_node_or_null("Guides") as Node3D
		if guides:
			guides.visible = true
		var hold_post := lift.get_node_or_null("HoldPost")
		if hold_post:
			for child: Node in hold_post.get_children():
				var n3d := child as Node3D
				if n3d:
					n3d.visible = true


## Paints it in BONE_AND_OXIDE but for the colors in `colors`.
func repaint(colors: Dictionary) -> void:
	var to: Dictionary = BONE_AND_OXIDE.merged(colors, true)
	if to == paint:
		return
	paint = to
	for child in get_children():
		if child.name == "SpaceBackdrop":
			continue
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
	_windows_at.clear()
	_collect_windows()
	_skin()
	_plates()
	_nose()
	_stern()
	_belly()
	_pods()
	_pod_seams()
	_guns()
	_airlock()
	_windows()
	_ribs()
	_roof()
	_sides()
	_fittings()
	add_child(_mesh("Mesh", _faces))
	add_child(Frames.build(_windows_at))  # On the rooms' layer, and lit as they are.
	add_child(NoseFrame.inner())  # The same.
	_add_body()


# --- The shape -----------------------------------------------------------------------------

## Half beam, bottom, top and roundness at `z`.
static func station(z: float) -> Array[float]:
	var hull: Array = V2Layout.data.hull
	var i := 0
	while i < hull.size() - 2 and z > hull[i + 1][0]:
		i += 1
	var t := clampf(inverse_lerp(hull[i][0], hull[i + 1][0], z), 0.0, 1.0)
	var out: Array[float] = []
	for k in range(1, 5):
		out.append(lerpf(hull[i][k], hull[i + 1][k], t))
	return out


## How far the skin is from the middle at a height, without the gun's bulge.
static func _round_x(z: float, y: float) -> float:
	var at := station(z)
	var v := clampf(absf(y - (at[1] + at[2]) / 2.0) / ((at[2] - at[1]) / 2.0), 0.0, 1.0)
	return at[0] * pow(maxf(0.0, 1.0 - pow(v, at[3])), 1.0 / at[3])


func skin_x(z: float, y: float) -> float:
	var x := _round_x(z, y)
	if z >= HEEL_Z[0] and z <= HEEL_Z[1] and y < 1.0:
		x = maxf(x, HEEL_X)
	return x


## The roof's height (or the belly's) `x` from the middle.
func _skin_y(z: float, x: float, up := true) -> float:
	var at := station(z)
	var u := clampf(absf(x) / maxf(at[0], 0.001), 0.0, 1.0)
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


func _side_normal(side: float, z: float, y: float) -> Vector3:
	var dy := (skin_x(z, y + 0.06) - skin_x(z, y - 0.06)) / 0.12
	var dz := (skin_x(z + 0.06, y) - skin_x(z - 0.06, y)) / 0.12
	return Vector3(side, -dy, -dz).normalized()


func _roof_normal(x: float, z: float, up := true) -> Vector3:
	var dx := (_skin_y(z, x + 0.06, up) - _skin_y(z, x - 0.06, up)) / 0.12
	var dz := (_skin_y(z + 0.06, x, up) - _skin_y(z - 0.06, x, up)) / 0.12
	var n := Vector3(-dx, 1.0, -dz) if up else Vector3(dx, -1.0, dz)
	return n.normalized()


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


## Half a cross-section from the middle of the belly to the middle of the roof.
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
	var turn := minf(sill - COAMING, at[2] - 0.15)
	for y in heights:
		var cut := minf(y, turn) if nose else y
		out.append(Vector2(skin_x(z, cut), cut))
	if not nose:
		out.append(Vector2(0, at[2]))
		return out
	var glass := _sill_x(z)
	out.append(Vector2(glass + FOOT.x, sill + FOOT.y) if glass > 0.0 else Vector2(0, minf(sill + FOOT.y, at[2])))
	return out


func _stations() -> Array[float]:
	var all: Array[float] = []
	for each: Array in _data.hull:
		all.append(each[0])
	all.append_array(HEEL_Z)
	all.append_array([_data.nose.z, _data.nose.rings[1].z, _data.nose.rings[2].z, _data.nose.rings[2].z - 0.15, _data.lift.z0, _data.lift.z1])
	for z_rib in RIBS:
		all.append(z_rib)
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


## Sealed inner backing hull (dark seam undercoat + collision body).
func _skin() -> void:
	var stations := _stations()
	var lift: Dictionary = _data.lift
	var nose_z: float = _data.nose.z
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
				var out := Vector3(side * middle.x, middle.y - (axis[1] + axis[2]) / 2.0, 0)
				# Dark seam backing everywhere plates cover; nose chin uses proper colors.
				var col: Color = paint.dark
				var allow_name := false
				if nose:
					col = paint.skin if k == a.size() - 2 else (paint.low if k < 11 else paint.accent if k == 11 else paint.skin)
					if k == a.size() - 2:
						out = Vector3.UP
				elif k == 0:
					col = paint.low.darkened(0.32)
				else:
					col = paint.dark.lerp(paint.low if k < 11 else paint.trim, 0.24)
				var corners := PackedVector3Array([
					Vector3(side * a[k].x, a[k].y, z0),
					Vector3(side * a[k + 1].x, a[k + 1].y, z0),
					Vector3(side * b[k + 1].x, b[k + 1].y, z1),
					Vector3(side * b[k].x, b[k].y, z1),
				])
				if _in_mouth(corners):  # Open where a ball turret rides out.
					_open_quad(corners, out, col)
				else:
					_backing(corners, side, out, col, allow_name)
	# Bow prow cap and stern bulkhead.
	for end: Array in [[stations[0], Vector3.FORWARD, true, "skin"], [stations[-1], Vector3.BACK, false, "low"]]:
		var z: float = end[0]
		var half := _section(z, end[2])
		var middle := Vector3(0, (half[0].y + half[-1].y) / 2.0, z)
		for side: float in [-1.0, 1.0]:
			for k in half.size() - 1:
				_triangle_col(middle, Vector3(side * half[k].x, half[k].y, z), Vector3(side * half[k + 1].x, half[k + 1].y, z), end[1], paint[end[3]], true)


## One piece of the sealed skin. It's solid all over, but what's drawn of it has the windows'
## openings cut out.
func _backing(corners: PackedVector3Array, side: float, out: Vector3, color: Color, allow_name: bool) -> void:
	var holes: Array[PackedVector2Array] = []
	var box := Rect2(corners[0].z, corners[0].y, 0, 0)
	for corner in corners:
		box = box.expand(Vector2(corner.z, corner.y))
	for spot in _windows_at:
		if spot.side == side and box.intersects(spot.bounds):
			holes.append(spot.hole)
	if holes.is_empty():
		_quad_col(corners, out, color, true, "paint", allow_name, false)
		return
	for order: Array in [[0, 1, 2], [0, 2, 3]]:
		var tri: Array[Vector3] = [corners[order[0]], corners[order[1]], corners[order[2]]]
		var at := PackedVector2Array([Vector2(tri[0].z, tri[0].y), Vector2(tri[1].z, tri[1].y), Vector2(tri[2].z, tri[2].y)])
		var area := (at[1] - at[0]).cross(at[2] - at[0])
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]).length_squared() < 1e-9:
			continue
		_solid.append_array(tri)
		var pieces: Array = [at]
		for hole in holes:
			pieces = _without(pieces, hole)
		for piece: PackedVector2Array in pieces:
			var cut_up := Geometry2D.triangulate_polygon(piece)
			for i in range(0, cut_up.size(), 3):
				var three: Array[Vector3] = []
				for k in 3:
					var p := piece[cut_up[i + k]]
					if absf(area) < 1e-7:
						three.append(Vector3(tri[0].x, p.y, p.x))
						continue
					var b := (p - at[0]).cross(at[2] - at[0]) / area
					var c := (at[1] - at[0]).cross(p - at[0]) / area
					three.append(Vector3(tri[0].x + (tri[1].x - tri[0].x) * b + (tri[2].x - tri[0].x) * c, p.y, p.x))
				_triangle_col(three[0], three[1], three[2], out, color, false, "paint", allow_name, false)


## The `pieces` with a convex `hole` taken out. Each is cut into quarters round the hole's middle
## first, so that none can end up round it.
static func _without(pieces: Array, hole: PackedVector2Array) -> Array:
	var middle := Vector2.ZERO
	for point in hole:
		middle += point / hole.size()
	var out := []
	const WIDE := 100.0
	for piece: PackedVector2Array in pieces:
		for quarter: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var far := middle + quarter * WIDE
			var square := PackedVector2Array([middle, Vector2(far.x, middle.y), far, Vector2(middle.x, far.y)])
			for part in Geometry2D.intersect_polygons(piece, square):
				for left in Geometry2D.clip_polygons(part, hole):
					out.append(left)
	return out


# --- 3D Hull Plates ------------------------------------------------------------------------

func _collect_windows() -> void:
	var world := _world()
	if world == null or not world.has_node("Rooms"):
		return
	for room: Node in world.get_node("Rooms").get_children():
		if not ("windows" in room):
			continue
		for window: Dictionary in room.windows:
			var spot := Frames.place(room.room, window)
			var lining := Frames.ring(spot, spot.size + Vector2.ONE * 0.012, spot.cut, Frames.GLASS_AT)
			spot.exit = Frames.out_to_skin(spot, lining)
			var hole := PackedVector2Array()
			for point: Vector3 in spot.exit:
				hole.append(Vector2(point.z, point.y))
			spot.hole = Geometry2D.offset_polygon(hole, 0.008)[0]
			var bounds := Rect2(hole[0], Vector2.ZERO)
			for point in hole:
				bounds = bounds.expand(point)
			spot.bounds = bounds.grow(0.02)
			spot.collar = Frames.out_to_skin(spot, Frames.ring(spot, spot.size + Vector2.ONE * 0.38, spot.cut + 0.1, Frames.GLASS_AT))
			# The plate round the collar, which takes the whole of every row of plates it touches.
			var box := Rect2(spot.collar[0].z, spot.collar[0].y, 0, 0)
			for point: Vector3 in spot.collar:
				box = box.expand(Vector2(point.z, point.y))
			box = box.grow(0.1)
			var middle := box.get_center().x
			var rows: Array[int] = []
			for i in STRAKES.size():
				var strake: Array = STRAKES[i]
				if _strake_y(middle, strake[0], strake[1]) < box.end.y and _strake_y(middle, strake[0], strake[2]) > box.position.y:
					rows.append(i)
			spot.box = box
			spot.rows = rows
			_windows_at.append(spot)


## Subtracts a list of blocked [z0, z1] intervals from [a, b], returning remaining free spans.
static func _subtract_spans(a: float, b: float, blocked: Array[Vector2]) -> Array[Vector2]:
	var spans: Array[Vector2] = [Vector2(a, b)]
	for blk in blocked:
		if blk.y <= a or blk.x >= b:
			continue
		var next: Array[Vector2] = []
		for sp in spans:
			if blk.y <= sp.x or blk.x >= sp.y:
				next.append(sp)
			else:
				if blk.x > sp.x + 0.28:
					next.append(Vector2(sp.x, blk.x))
				if blk.y < sp.y - 0.28:
					next.append(Vector2(blk.y, sp.y))
		spans = next
	return spans


func _side_blocked_z(side: float, y0: float, y1: float, row: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	# Gun pod body (strictly aft of rib 2 at z=-7.7 so no dark slit opens fore of the rib!).
	if y0 < 3.25 and y1 > -0.15:
		out.append(Vector2(GUN_MOUNT.z - 3.62, GUN_MOUNT.z + 3.05))
	# Port airlock round door (tight behind the yellow collar!).
	if side < 0.0 and y0 < AIRLOCK.x + 1.02 and y1 > AIRLOCK.x - 1.02:
		out.append(Vector2(AIRLOCK.y - 1.02, AIRLOCK.y + 1.02))
	# Dark aft side housing.
	if y1 > 3.95 and y0 < 5.45:
		out.append(Vector2(11.85, 20.65))
	# Room windows (read dynamically from Rooms!).
	for spot in _windows_at:
		if spot.side == side and row in spot.rows:
			out.append(Vector2(spot.box.position.x, spot.box.end.x))
	return out


func _roof_blocked_z(x0: float, x1: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if x0 < 1.38:
		out.append(Vector2(-11.1, -5.15))   # Fore dish hump.
		out.append(Vector2(11.55, 18.0))    # Aft antenna hump.
	if x0 < 3.24:
		out.append(Vector2(-2.08, 6.55))    # Middle roof radiator bays.
	return out


## Exact Z samples across [z0, z1], including any convex hull station knee inside the span
## so curved 3D plates never chord below the backing skin!
func _plate_z_samples(z0: float, z1: float) -> Array[float]:
	var out: Array[float] = [z0, (z0 + z1) * 0.5, z1]
	for each: Array in _data.hull:
		var hz: float = each[0]
		if hz > z0 + 0.04 and hz < z1 - 0.04:
			out.append(hz)
	out.sort()
	# Deduplicate points within 4 cm.
	var clean: Array[float] = [out[0]]
	for z in out:
		if z - clean[-1] > 0.04:
			clean.append(z)
	if clean[-1] < z1 - 0.01:
		clean.append(z1)
	else:
		clean[-1] = z1
	return clean


## Separate beveled 3D hull plates following skin_x() and _skin_y(), in staggered rows
## 1.0-2.5 m long, with crisp dark gaps, varied heights (1.5-3.8 cm), varied tones, and
## tight cutouts around windows, frames, pods, airlock, humps, radiators, and belly doors.
func _plates() -> void:
	var nose_z: float = _data.nose.z
	var stern_z: float = _data.hull[-1][0] - 0.06
	var bay_edges: Array[float] = [nose_z + 0.06]
	for rib in RIBS:
		bay_edges.append(rib - 0.22)
		bay_edges.append(rib + 0.22)
	bay_edges.append(stern_z)

	# 1) SIDE STRAKES (belly edge -> waterline -> upper side -> shoulder).
	for side: float in [-1.0, 1.0]:
		for s_idx in STRAKES.size():
			var st: Array = STRAKES[s_idx]
			for b in range(0, bay_edges.size(), 2):
				var bz0 := bay_edges[b]
				var bz1 := bay_edges[b + 1]
				if bz1 - bz0 < 0.35:
					continue
				var bm := (bz0 + bz1) * 0.5
				var blk := _side_blocked_z(side, _strake_y(bm, st[0], st[1]), _strake_y(bm, st[0], st[2]), s_idx)
				for free_span in _subtract_spans(bz0, bz1, blk):
					var cuts := _staggered_cuts(free_span.x, free_span.y, s_idx * 17 + (0 if side < 0.0 else 31) + b * 7)
					for c in cuts.size() - 1:
						var gap_z := _random.randf_range(0.008, 0.019)
						var pz0 := cuts[c] + gap_z
						var pz1 := cuts[c + 1] - gap_z
						if pz1 - pz0 < 0.16:
							continue
						var z_mid := (pz0 + pz1) * 0.5
						var y_mid := (_strake_y(z_mid, st[0], st[1]) + _strake_y(z_mid, st[0], st[2])) * 0.5
						var role := _pick_plate_role(st[3], side, z_mid, y_mid, s_idx, c)
						var col := _varied_color(role, 0.065)
						var h := _random.randf_range(0.014, 0.035)
						var p_weight := _random.randf_range(0.38, 1.0)
						var allow_name: bool = st[0] == 0 and z_mid > 0.5 and z_mid < 15.2
						_build_side_plate(side, pz0, pz1, st[0], st[1], st[2], h, col, allow_name, p_weight)

	# 2) ROOF STRAKES (parallel rows from spine x=0 out to the shoulder, split at 0.145
	#    for the humps and 0.305 for the radiator bay so ZERO dark gap flanks either!).
	var roof_bands: Array[Vector2] = [
		Vector2(0.010, 0.145),
		Vector2(0.145, 0.305),
		Vector2(0.305, 0.50),
		Vector2(0.50, 0.67),
		Vector2(0.67, 0.80),
		Vector2(0.80, 0.915),
	]
	for side: float in [-1.0, 1.0]:
		for r_idx in roof_bands.size():
			var band := roof_bands[r_idx]
			for b in range(0, bay_edges.size(), 2):
				var bz0 := bay_edges[b]
				var bz1 := bay_edges[b + 1]
				if bz1 - bz0 < 0.35:
					continue
				var bm := (bz0 + bz1) * 0.5
				var bw_m := station(bm)[0]
				var blk := _roof_blocked_z(bw_m * band.x, bw_m * band.y)
				for free_span in _subtract_spans(bz0, bz1, blk):
					var cuts := _staggered_cuts(free_span.x, free_span.y, 101 + r_idx * 23 + (0 if side < 0.0 else 47) + b * 11)
					for c in cuts.size() - 1:
						var gap_z := _random.randf_range(0.008, 0.019)
						var pz0 := cuts[c] + gap_z
						var pz1 := cuts[c + 1] - gap_z
						if pz1 - pz0 < 0.16:
							continue
						var z_mid := (pz0 + pz1) * 0.5
						var at_mid := station(z_mid)
						var role := _pick_plate_role("skin", side, z_mid, at_mid[2], 10 + r_idx, c)
						var col := _varied_color(role, 0.065)
						var h := _random.randf_range(0.014, 0.035)
						var p_weight := _random.randf_range(0.38, 1.0)
						_build_roof_plate(side, pz0, pz1, band.x, band.y, h, col, p_weight)

	# 3) FULL BELLY PLATES (covering the entire underside out to the lower side strake,
	#    cleanly cut around the cargo lift hatch!).
	var lift: Dictionary = _data.lift
	var belly_bands: Array[Vector2] = [
		Vector2(0.012, 0.18),
		Vector2(0.18, 0.36),
		Vector2(0.36, 0.56),
		Vector2(0.56, 0.76),
	]
	for side: float in [-1.0, 1.0]:
		for r_idx in belly_bands.size():
			var band := belly_bands[r_idx]
			for b in range(0, bay_edges.size(), 2):
				var bz0 := bay_edges[b]
				var bz1 := bay_edges[b + 1]
				if bz1 - bz0 < 0.45:
					continue
				var bm := (bz0 + bz1) * 0.5
				var bw_m := station(bm)[0]
				var blk: Array[Vector2] = []
				if bw_m * band.x < BELLY_HALF + 0.25:
					blk.append(Vector2(lift.z0 - 0.22, lift.z1 + 0.22))
				for free_span in _subtract_spans(bz0, bz1, blk):
					var cuts := _staggered_cuts(free_span.x, free_span.y, 211 + r_idx * 29 + (0 if side < 0.0 else 53) + b * 13)
					for c in cuts.size() - 1:
						var gap_z := _random.randf_range(0.010, 0.020)
						var pz0 := cuts[c] + gap_z
						var pz1 := cuts[c + 1] - gap_z
						if pz1 - pz0 < 0.20:
							continue
						var col := _varied_color("low", 0.06).darkened(0.16)
						var h := _random.randf_range(0.014, 0.030)
						_build_belly_plate(side, pz0, pz1, band.x, band.y, h, col)

	# 4) NOSE CHIN PLATES (ahead of nose.z, aligned seamlessly with the side waterline stripe!).
	var nose_cuts: Array[float] = [-26.75, -25.4, -23.7, -22.2, nose_z - 0.05]
	for side: float in [-1.0, 1.0]:
		for c in nose_cuts.size() - 1:
			var pz0 := nose_cuts[c] + 0.018
			var pz1 := nose_cuts[c + 1] - 0.018
			var sill: float = _data.nose.sill
			for row: Array in [[0, "low"], [1, "accent"], [2, "skin"]]:
				var h := _random.randf_range(0.020, 0.032)
				var col := _varied_color(row[1], 0.05)
				_build_nose_chin_plate(side, pz0, pz1, row[0], sill - COAMING - 0.04, h, col)


func _build_belly_plate(side: float, z0: float, z1: float, bf0: float, bf1: float, h: float, col: Color) -> void:
	const Z_SUB := 2
	const X_SUB := 2
	var top_pts: Array[Array] = []
	var bot_pts: Array[Array] = []
	var norms: Array[Array] = []
	for iz in Z_SUB + 1:
		var z := lerpf(z0, z1, float(iz) / Z_SUB)
		var bw := station(z)[0]
		var xa := maxf(0.03, bw * bf0 + 0.014)
		var xb := maxf(xa + 0.04, bw * bf1 - 0.014)
		var row_t: Array[Vector3] = []
		var row_b: Array[Vector3] = []
		var row_n: Array[Vector3] = []
		for ix in X_SUB + 1:
			var x := side * lerpf(xa, xb, float(ix) / X_SUB)
			var y := _skin_y(z, x, false)
			var n := _roof_normal(x, z, false)
			row_t.append(Vector3(x, y, z) + n * h)
			row_b.append(Vector3(x, y, z) - n * 0.008)
			row_n.append(n)
		top_pts.append(row_t)
		bot_pts.append(row_b)
		norms.append(row_n)
	_emit_curved_plate(top_pts, bot_pts, norms, Z_SUB, X_SUB, col, false, 0.65)


func _staggered_cuts(z0: float, z1: float, salt: int) -> Array[float]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + salt * 7919
	var out: Array[float] = [z0]
	var z := z0
	# First plate length varies more to stagger rows organically.
	var first := rng.randf_range(0.95, 2.25)
	if z + first < z1 - 0.75:
		z += first
		out.append(z)
	while z < z1 - 2.45:
		z += rng.randf_range(1.25, 2.45)
		if z1 - z < 0.85:
			break
		out.append(z)
	out.append(z1)
	return out


func _strake_y(z: float, kind: int, f: float) -> float:
	var at := station(z)
	var belly := minf(BELLY_HALF, at[0] * 0.6)
	var low := _skin_y(z, belly, false)
	var stripe := clampf(STRIPE, low + 0.2, at[2] - 0.9)
	var top_stripe := minf(stripe + STRIPE_HIGH, at[2] - 0.5)
	var shoulder := _skin_y(z, at[0] * 0.915, true)
	if kind == 0:
		return lerpf(low + 0.04, stripe - 0.02, f)
	elif kind == 1:
		return lerpf(stripe + 0.015, top_stripe - 0.015, f)
	else:
		return lerpf(top_stripe + 0.02, shoulder - 0.02, f)


func _pick_plate_role(base: String, side: float, z: float, y: float, row: int, _col: int) -> String:
	if base == "accent":
		return "accent"
	# Clean, straight lower hull band with just 1 deliberate stern teal repair plate (v2stern.jpg)
	# and 1 small trim replacement pair fore of the gun pod.
	if base == "low":
		if z > 22.0 and z < 25.4 and y > 0.2 and y < 2.5:
			return "odd"
		if side < 0.0 and row == 1 and z > -13.8 and z < -11.0:
			return "trim"
		return "low"
	# Upper hull & roof: mostly uniform bone (`skin`), with deliberate small repair groups of gray (`patch`)
	# and 3 iconic teal (`odd`) plates matching v2hero.jpg & v2top.jpg (never a random chessboard!).
	if base == "skin":
		# 3 deliberate teal plates (fore-port roof, mid-starboard roof, aft-starboard roof).
		if row == 11 and side > 0.0 and z > 18.2 and z < 20.8:
			return "odd"
		if row == 12 and side < 0.0 and z > -13.8 and z < -11.6:
			return "odd"
		if row == 13 and side > 0.0 and z > 4.6 and z < 6.8:
			return "odd"
		# Deliberate small repair groups of gray (`patch`) plates.
		if (row == 5 or row == 6) and side < 0.0 and z > -5.6 and z < -2.4:
			return "patch"
		if row == 5 and side < 0.0 and z > 2.2 and z < 4.8:
			return "patch"
		if row == 12 and side < 0.0 and z > 5.0 and z < 9.2:
			return "patch"
		if row == 11 and side > 0.0 and z > 15.6 and z < 18.0:
			return "patch"
		if row == 13 and side < 0.0 and z > -1.8 and z < 0.6:
			return "patch"
		if row == 6 and side > 0.0 and z > -2.5 and z < 1.2:
			return "patch"
	return base


func _varied_color(role: String, amount: float) -> Color:
	var c: Color = paint[role]
	var k := 1.0 + _random.randf_range(-amount, amount)
	var warm := _random.randf_range(-0.015, 0.015)
	return Color(clampf(c.r * k + warm, 0.0, 1.0), clampf(c.g * k, 0.0, 1.0), clampf(c.b * k - warm, 0.0, 1.0), 1.0)


func _build_side_plate(side: float, z0: float, z1: float, kind: int, f0: float, f1: float, h: float, col: Color, allow_name: bool, p_weight := 0.75) -> void:
	const Y_SUB := 2
	var zs := _plate_z_samples(z0, z1)
	var z_sub := zs.size() - 1
	var top_pts: Array[Array] = []
	var bot_pts: Array[Array] = []
	var norms: Array[Array] = []
	var inset_f := (f1 - f0) * _random.randf_range(0.016, 0.032)
	var fa := f0 + inset_f
	var fb := f1 - inset_f
	var lift_h := h + 0.008  # Guarantees clearance over curved hull station bends.
	for z in zs:
		var row_t: Array[Vector3] = []
		var row_b: Array[Vector3] = []
		var row_n: Array[Vector3] = []
		for iy in Y_SUB + 1:
			var f := lerpf(fa, fb, float(iy) / Y_SUB)
			var y := _strake_y(z, kind, f)
			var x := side * skin_x(z, y)
			var n := _side_normal(side, z, y)
			row_t.append(Vector3(x, y, z) + n * lift_h)
			row_b.append(Vector3(x, y, z) - n * 0.008)
			row_n.append(n)
		top_pts.append(row_t)
		bot_pts.append(row_b)
		norms.append(row_n)
	_emit_curved_plate(top_pts, bot_pts, norms, z_sub, Y_SUB, col, allow_name, p_weight)


func _build_roof_plate(side: float, z0: float, z1: float, xf0: float, xf1: float, h: float, col: Color, p_weight := 0.75) -> void:
	const X_SUB := 2
	var zs := _plate_z_samples(z0, z1)
	var z_sub := zs.size() - 1
	var top_pts: Array[Array] = []
	var bot_pts: Array[Array] = []
	var norms: Array[Array] = []
	var gap := _random.randf_range(0.010, 0.020)
	var lift_h := h + 0.008
	for z in zs:
		var bw := station(z)[0]
		var xa := maxf(0.035, bw * xf0 + gap)
		var xb := maxf(xa + 0.05, bw * xf1 - gap)
		var row_t: Array[Vector3] = []
		var row_b: Array[Vector3] = []
		var row_n: Array[Vector3] = []
		for ix in X_SUB + 1:
			var x := side * lerpf(xa, xb, float(ix) / X_SUB)
			var y := _skin_y(z, x, true)
			var n := _roof_normal(x, z, true)
			row_t.append(Vector3(x, y, z) + n * lift_h)
			row_b.append(Vector3(x, y, z) - n * 0.008)
			row_n.append(n)
		top_pts.append(row_t)
		bot_pts.append(row_b)
		norms.append(row_n)
	_emit_curved_plate(top_pts, bot_pts, norms, z_sub, X_SUB, col, false, p_weight)


func _build_nose_chin_plate(side: float, z0: float, z1: float, band_kind: int, max_y: float, h: float, col: Color) -> void:
	var zs := _plate_z_samples(z0, z1)
	var z_sub := zs.size() - 1
	var top_pts: Array[Array] = []
	var bot_pts: Array[Array] = []
	var norms: Array[Array] = []
	for z in zs:
		var at := station(z)
		var low := _skin_y(z, minf(BELLY_HALF, at[0] * 0.6), false) + 0.04
		var stripe_lo := clampf(STRIPE, low + 0.15, max_y - 0.50)
		var stripe_hi := minf(stripe_lo + STRIPE_HIGH, max_y - 0.25)
		var y0 := low if band_kind == 0 else (stripe_lo + 0.015 if band_kind == 1 else stripe_hi + 0.015)
		var y1 := stripe_lo - 0.015 if band_kind == 0 else (stripe_hi - 0.015 if band_kind == 1 else max_y)
		if y1 <= y0 + 0.04:
			y1 = y0 + 0.04
		var row_t: Array[Vector3] = []
		var row_b: Array[Vector3] = []
		var row_n: Array[Vector3] = []
		for iy in 3:
			var y := lerpf(y0, y1, float(iy) / 2.0)
			var x := side * skin_x(z, y)
			var n := _side_normal(side, z, y)
			row_t.append(Vector3(x, y, z) + n * h)
			row_b.append(Vector3(x, y, z) - n * 0.008)
			row_n.append(n)
		top_pts.append(row_t)
		bot_pts.append(row_b)
		norms.append(row_n)
	_emit_curved_plate(top_pts, bot_pts, norms, z_sub, 2, col, false, 0.70)


func _emit_curved_plate(top_pts: Array[Array], bot_pts: Array[Array], norms: Array[Array], nu: int, nv: int, col: Color, allow_name: bool, p_weight := 0.75) -> void:
	# Smoothly shaded top surface with per-plate local UVs in 0..1 and varied seam weight in UV2.y.
	for iu in nu:
		var u0 := float(iu) / nu
		var u1 := float(iu + 1) / nu
		for iv in nv:
			var v0 := float(iv) / nv
			var v1 := float(iv + 1) / nv
			var p00: Vector3 = top_pts[iu][iv]
			var p10: Vector3 = top_pts[iu + 1][iv]
			var p11: Vector3 = top_pts[iu + 1][iv + 1]
			var p01: Vector3 = top_pts[iu][iv + 1]
			var n00: Vector3 = norms[iu][iv]
			var n10: Vector3 = norms[iu + 1][iv]
			var n11: Vector3 = norms[iu + 1][iv + 1]
			var n01: Vector3 = norms[iu][iv + 1]
			var avg_n := (n00 + n10 + n11 + n01).normalized()
			_tri_smooth(p00, p10, p11, n00, n10, n11, avg_n, col, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), allow_name, p_weight)
			_tri_smooth(p00, p11, p01, n00, n11, n01, avg_n, col, Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1), allow_name, p_weight)
	# Crisp bevelled side skirts all around the plate perimeter (catch directional sunlight!).
	var edge_col := col.darkened(0.14)
	for iu in nu:
		_skirt_quad(bot_pts[iu][0], bot_pts[iu + 1][0], top_pts[iu + 1][0], top_pts[iu][0], top_pts[iu][0] - top_pts[iu][1], edge_col)
		_skirt_quad(top_pts[iu][nv], top_pts[iu + 1][nv], bot_pts[iu + 1][nv], bot_pts[iu][nv], top_pts[iu][nv] - top_pts[iu][nv - 1], edge_col)
	for iv in nv:
		_skirt_quad(top_pts[0][iv], top_pts[0][iv + 1], bot_pts[0][iv + 1], bot_pts[0][iv], top_pts[0][iv] - top_pts[1][iv], edge_col)
		_skirt_quad(bot_pts[nu][iv], bot_pts[nu][iv + 1], top_pts[nu][iv + 1], top_pts[nu][iv], top_pts[nu][iv] - top_pts[nu - 1][iv], edge_col)


func _skirt_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color) -> void:
	_quad_col(PackedVector3Array([a, b, c, d]), out, col, false, "paint", false, false)


# --- The nose ------------------------------------------------------------------------------

## The nose as one shape: the hull's skin carries on forward over the glass as its brow, down
## its sides to the sill, where a sloped coaming turns it into the chin. The ribs between the
## panes are v2_nose_frame.gd's, and their outer part is drawn here.
func _nose() -> void:
	var nose: Dictionary = _data.nose
	var z: float = nose.z
	var sill: float = nose.sill
	_seal_nose()

	# The outer part of every rib, and a boss where they meet.
	for beam: Dictionary in NoseFrame.beams():
		var place: Transform3D = beam.place
		var step: float = beam.step
		var deep: float = NoseFrame.OUT - NoseFrame.MEET + step
		_box("trim", Vector3(NoseFrame.OUTER_WIDE + step, beam.long, deep), place * Transform3D(Basis.IDENTITY, Vector3(0, 0, NoseFrame.MEET + deep / 2.0)))
		var count := int((beam.long - 0.3) / 0.36)
		for i in count:
			var along: float = ((i + 0.5) / count - 0.5) * (beam.long - 0.3)
			_box("bare", Vector3(0.035, 0.035, 0.02), place * Transform3D(Basis.IDENTITY, Vector3(-0.045, along, NoseFrame.OUT + step + 0.008)))
	for joint in NoseFrame.joints():
		_plate("trim", _octagon(Vector2.ONE * (NoseFrame.BOSS - 0.07), 0.06), 0.075, joint * Transform3D(Basis.IDENTITY, Vector3(0, 0, NoseFrame.OUT - 0.04)))

	# The brow: from the hull's section at the frame, forward to a lip round the glass. It
	# reaches far over the top, and hardly at all down the sides, where the pilots look out.
	const COUNT := 16
	var back := PackedVector3Array()
	var lip := PackedVector3Array()
	var under := PackedVector3Array()
	var hull_half := PackedVector2Array()
	for p in _section(z, false):
		if p.y > sill - COAMING - 0.001:
			hull_half.append(p)
	hull_half.insert(0, Vector2(skin_x(z, sill - COAMING), sill - COAMING))
	var outer := _spread(hull_half, COUNT)
	var rim: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]  # The lip, and what's tucked under it.
	var reach := PackedFloat32Array()
	for k in COUNT + 1:
		var at_z := lerpf(SIDE_Z, BROW_Z, smoothstep(0.35, 0.85, float(k) / COUNT))
		reach.append(at_z)
		var t := inverse_lerp(z, nose.rings[1].z, at_z)
		var glass := PackedVector2Array()
		for i in 3:
			var a := Vector2(nose.rings[0].points[i][0], nose.rings[0].points[i][1])
			var b := Vector2(nose.rings[1].points[i][0], nose.rings[1].points[i][1])
			glass.append(a.lerp(b, t))
		var crown: float = glass[2].y
		rim[0].append(_spread(PackedVector2Array([glass[0] + FOOT, glass[1] + Vector2(0.27, 0.06), glass[2] + Vector2(0.2, 0.27), Vector2(0, crown + 0.33)]), COUNT)[k])
		rim[1].append(_spread(PackedVector2Array([glass[0] + Vector2(0.17, 0.05), glass[1] + Vector2(0.17, 0.02), glass[2] + Vector2(0.12, 0.16), Vector2(0, crown + 0.18)]), COUNT)[k])
	for i in range(-COUNT, COUNT + 1):
		var k := COUNT - absi(i)  # From the sill (0) up to the crown (COUNT).
		var side := 1.0 if i < 0 else -1.0
		back.append(Vector3(side * outer[k].x, outer[k].y, z))
		lip.append(Vector3(side * rim[0][k].x, rim[0][k].y, reach[k]))
		under.append(Vector3(side * rim[1][k].x, rim[1][k].y, reach[k] + 0.04))
	var axis := Vector3(0, sill, z)
	for i in COUNT * 2:
		var k := COUNT - absi(i - COUNT)
		var out := (back[i] + back[i + 1]) / 2.0 - axis
		out.z = -1.0
		var high := k >= 7
		# Smoothly shaded, as one curved plate with a red band along its lip.
		var mid: Array[Vector3] = []
		var normals: Array[Vector3] = []
		for end in [i, i + 1]:
			var bulged := back[end].lerp(lip[end], 0.55) + (back[end] - axis).normalized() * 0.05
			mid.append(bulged)
			var round_at := back[mini(end + 1, COUNT * 2)] - back[maxi(end - 1, 0)]
			var normal := round_at.cross(lip[end] - back[end]).normalized()
			normals.append(normal if normal.dot(back[end] - axis) > 0.0 else -normal)
		var none := Vector2(0.5, 0.5)
		for band: Array in [[back[i], back[i + 1], mid[1], mid[0], paint.skin], [mid[0], mid[1], lip[i + 1], lip[i], paint.accent if high else paint.skin]]:
			_tri_smooth(band[0], band[1], band[2], normals[0], normals[1], normals[1], out, band[4], none, none, none)
			_tri_smooth(band[0], band[2], band[3], normals[0], normals[1], normals[0], out, band[4], none, none, none)
		# The lip's rolled edge, and the return under it to just off the ribs.
		var proud_a := lip[i] + Vector3(0, 0, -0.08)
		var proud_b := lip[i + 1] + Vector3(0, 0, -0.08)
		_quad(PackedVector3Array([lip[i], lip[i + 1], proud_b, proud_a]), out + Vector3(0, 0, 1), "trim")
		# Dark down the sides, where the pane opposite shows its inner face in the sun.
		_quad(PackedVector3Array([proud_a, proud_b, under[i + 1], under[i]]), Vector3.FORWARD, "trim" if high else "dark")
		_quad(PackedVector3Array([under[i], under[i + 1], under[i + 1] + Vector3(0, 0, 0.06), under[i] + Vector3(0, 0, 0.06)]), axis - (under[i] + under[i + 1]) / 2.0, "dark")
		if i % 2 == 0:
			_box("bare", Vector3(0.05, 0.05, 0.04), Transform3D(Basis.IDENTITY, proud_a.lerp(under[i], 0.4) + Vector3(0, 0, -0.022)))
	# The sill's rail of plate along the glass's feet, from the brow round the chin.
	var feet: Array[Vector3] = []
	for ring in 3:
		var p: Array = nose.rings[ring].points[0]
		feet.append(Vector3(p[0] + FOOT.x, sill + FOOT.y, nose.rings[ring].z - (0.14 if ring == 2 else 0.0)))
	for side: float in [-1.0, 1.0]:
		var line: Array[Vector3] = []
		for foot in feet:
			line.append(Vector3(side * foot.x, foot.y, foot.z))
		line.append(Vector3(0, feet[2].y, feet[2].z))
		for i in line.size() - 1:
			var y := line[i].direction_to(line[i + 1])
			var x := y.cross(Vector3.UP).normalized()
			_box("trim", Vector3(0.17, line[i].distance_to(line[i + 1]) + 0.08, 0.13 + 0.004 * i), Transform3D(Basis(x, y, x.cross(y)), (line[i] + line[i + 1]) / 2.0 - Vector3(0, 0.02, 0)))

	# Lamp cluster right at the nose prow tip (v2hero.jpg).
	var prow_z: float = _data.hull[0][0]
	var prow_y := 3.22
	var prow := Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(0, prow_y, prow_z - 0.02))
	_box("dark", Vector3(0.72, 0.44, 0.14), prow)
	_box("trim", Vector3(0.78, 0.50, 0.06), prow * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.04)))
	for lx: float in [-0.20, 0.20]:
		for ly: float in [-0.09, 0.09]:
			_tube("trim", 0.095, 0.06, 12, prow * Transform3D(Basis.IDENTITY, Vector3(lx, ly, 0.04)))
			_disc("white", 0.072, 12, prow * Transform3D(Basis.IDENTITY, Vector3(lx, ly, 0.105)), "glow")

	# Pairs of smooth round headlamps on both bow cheeks + dark manoeuvring thruster pod below.
	for side: float in [-1.0, 1.0]:
		for k in 2:
			var place := _on_side(side, -25.75 + k * 0.58, 2.86, 0.02)
			_tube("dark", 0.24, 0.18, 16, place * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.04)))
			_ring("trim", 0.17, 0.23, 0.20, 16, place * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0)))
			_disc("white", 0.165, 16, place * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.18)), "glow")
		# Bow manoeuvring thruster pod under the headlamps (v2hero.jpg).
		var rcs := _on_side(side, -23.3, 1.52, 0.03)
		_plate("low", _octagon(Vector2(0.86, 0.42), 0.14), 0.22, rcs)
		for k: float in [-0.20, 0.20]:
			_tube("trim", 0.15, 0.26, 14, rcs * Transform3D(Basis.IDENTITY, Vector3(k, 0, 0.0)))
			_disc("dark", 0.11, 14, rcs * Transform3D(Basis.IDENTITY, Vector3(k, 0, 0.265)))


## `count` + 1 points along a line, evenly far apart.
static func _spread(line: PackedVector2Array, count: int) -> PackedVector2Array:
	var long := 0.0
	for i in line.size() - 1:
		long += line[i].distance_to(line[i + 1])
	var out := PackedVector2Array()
	for n in count + 1:
		var left := long * n / count
		var i := 0
		while i < line.size() - 2 and left > line[i].distance_to(line[i + 1]):
			left -= line[i].distance_to(line[i + 1])
			i += 1
		out.append(line[i].lerp(line[i + 1], clampf(left / maxf(line[i].distance_to(line[i + 1]), 0.001), 0.0, 1.0)))
	return out


## What keeps the nose shut to the rays that come from outside, none of it drawn: the panes, and
## the wall round them at the frame.
func _seal_nose() -> void:
	var nose: Dictionary = _data.nose
	var z: float = nose.z
	var sill: float = nose.sill
	var glass := PackedVector2Array()
	for point: Array in nose.rings[0].points:
		glass.append(Vector2(point[0] + GLASS, point[1] + (GLASS if point[1] > sill else 0.0)))
	# From where the coaming under the glass starts, or there's a gap over its slope.
	var outline := PackedVector2Array([Vector2(skin_x(z, sill - COAMING), sill - COAMING), Vector2(skin_x(z, sill), sill)])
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
	for i in cut.size():
		_solid.append(Vector3(shape[cut[i]].x, shape[cut[i]].y, z))
	for pane: Array in V2Room.nose_panes():
		var corners: PackedVector3Array = pane[0]
		for i in range(1, corners.size() - 1):
			var three: Array[Vector3] = []
			for corner: Vector3 in [corners[0], corners[i], corners[i + 1]]:
				three.append(corner - (pane[1] as Vector3) * GLASS)
			if (three[2] - three[0]).cross(three[1] - three[0]).dot(pane[1]) > 0.0:
				three = [three[0], three[2], three[1]]
			_solid.append_array(three)


# --- Stern cowls & bulkhead ----------------------------------------------------------------

## Smooth 36-sided cowls round each nozzle, armored stern bulkhead, pipes, and tail lamps.
func _stern() -> void:
	var z: float = _data.hull[-1][0]
	const COWL_SIDES := 36
	for i in NOZZLES.size():
		var at := Vector3(NOZZLES[i].x, NOZZLES[i].y, z)
		var tint: String = ["low", "accent", "accent", "low"][i]
		# Smooth curved outer cowl shroud -> beveled rim -> dark inner sleeve.
		var profile: Array = [
			[COWL_OUTSIDE + 0.08, -0.65, tint],
			[COWL_OUTSIDE + 0.04, 0.20, tint],
			[COWL_OUTSIDE - 0.02, 0.78, tint],
			[COWL_INSIDE + 0.09, 0.94, "trim"],
			[COWL_INSIDE + 0.01, 0.88, "trim"],
			[COWL_INSIDE, 0.02, "dark"],
		]
		for r in profile.size() - 1:
			var r0: float = profile[r][0]
			var z0: float = profile[r][1]
			var r1: float = profile[r + 1][0]
			var z1: float = profile[r + 1][1]
			var role: String = profile[r][2]
			var col: Color = paint[role]
			var is_inner := r >= 4
			var is_lip := r == 2 or r == 3
			for k in COWL_SIDES:
				var a0 := k * TAU / COWL_SIDES
				var a1 := (k + 1) * TAU / COWL_SIDES
				var c0 := cos(a0); var s0 := sin(a0)
				var c1 := cos(a1); var s1 := sin(a1)
				var p00 := at + Vector3(c0 * r0, s0 * r0, z0)
				var p10 := at + Vector3(c1 * r0, s1 * r0, z0)
				var p11 := at + Vector3(c1 * r1, s1 * r1, z1)
				var p01 := at + Vector3(c0 * r1, s0 * r1, z1)
				var n0: Vector3
				var n1: Vector3
				if is_lip:
					n0 = Vector3(c0 * 0.3, s0 * 0.3, 1.0).normalized()
					n1 = Vector3(c1 * 0.3, s1 * 0.3, 1.0).normalized()
				elif is_inner:
					n0 = Vector3(-c0, -s0, 0.0)
					n1 = Vector3(-c1, -s1, 0.0)
				else:
					n0 = Vector3(c0, s0, 0.08).normalized()
					n1 = Vector3(c1, s1, 0.08).normalized()
				var avg := (n0 + n1).normalized()
				_tri_smooth(p00, p10, p11, n0, n1, n1, avg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, true)
				_tri_smooth(p00, p11, p01, n0, n1, n0, avg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, true)
		_disc("dark", COWL_INSIDE, COWL_SIDES, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 0.03)))
		# Cowl rim bolts.
		for k in 12:
			var a := (k + 0.5) * TAU / 12.0
			_box("bare", Vector3(0.08, 0.08, 0.06), Transform3D(Basis(Vector3.BACK, a), at + Vector3(cos(a) * (COWL_OUTSIDE + 0.02), sin(a) * (COWL_OUTSIDE + 0.02), 0.35)))

	# Central stern armored spine & cross-brace.
	for part: Array in [
		[Vector3(1.1, 6.6, 0.22), Vector3(0, 3.9, 0.10)],
		[Vector3(2.8, 0.52, 0.26), Vector3(0, 3.9, 0.12)],
		[Vector3(2.2, 0.85, 0.18), Vector3(0, 6.5, 0.09)],
		[Vector3(2.2, 0.70, 0.18), Vector3(0, 1.1, 0.09)],
	]:
		_box("low", part[0], Transform3D(Basis.IDENTITY, Vector3(0, 0, z) + part[1]), true)
	# Vertical stern coolant pipes, bolted access hatches, vents, and tail lamps.
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var x := side * (0.72 + k * 0.22)
			_rod(Vector3(x, 0.15, z + 0.18), Vector3(x, 3.45, z + 0.18), 0.062, ["trim", "bare", "accent"][k], 10)
			_rod(Vector3(x, 4.35, z + 0.18), Vector3(x, 7.45, z + 0.18), 0.062, ["trim", "bare", "accent"][k], 10)
		for h: float in [1.9, 5.9]:
			_box("skin", Vector3(1.05, 1.45, 0.09), Transform3D(Basis.IDENTITY, Vector3(side * 6.35, h, z + 0.05)))
			_box("dark", Vector3(0.55, 0.09, 0.08), Transform3D(Basis.IDENTITY, Vector3(side * 6.35, h + 0.38, z + 0.11)))
		_box("low", Vector3(3.4, 0.32, 0.16), Transform3D(Basis.IDENTITY, Vector3(side * 3.4, 3.9, z + 0.15)))
		_box("red", Vector3(0.32, 0.14, 0.06), Transform3D(Basis.IDENTITY, Vector3(side * 6.35, 3.9, z + 0.13)), false, "glow")
		_box("dark", Vector3(0.42, 2.4, 0.10), Transform3D(Basis.IDENTITY, Vector3(side * 6.15, 3.6, z + 0.06)))
		for k in 7:
			_box("trim", Vector3(0.52, 0.08, 0.12), Transform3D(Basis.IDENTITY, Vector3(side * 6.15, 2.6 + k * 0.33, z + 0.08)))


# --- Belly doors ---------------------------------------------------------------------------

## The two leaves under the cargo lift, and a striped frame round them.
func _belly() -> void:
	var lift: Dictionary = _data.lift
	var z0: float = lift.z0
	var z1: float = lift.z1
	var mid := (z0 + z1) / 2.0
	var y := _skin_y(mid, BELLY_HALF, false)
	var c := [Vector3(-BELLY_HALF, y, z0), Vector3(BELLY_HALF, y, z0), Vector3(BELLY_HALF, y, z1), Vector3(-BELLY_HALF, y, z1)]
	# Armored cargo lift hatch surround, hinges, and twin structural keel / landing skids!
	var lift_frame_y := y - 0.04
	for side: float in [-1.0, 1.0]:
		# Heavy hinge housings flanking the belly doors.
		for hz: float in [z0 + 0.55, mid, z1 - 0.55]:
			_box("trim", Vector3(0.32, 0.16, 0.42), Transform3D(Basis.IDENTITY, Vector3(side * (HINGE + 0.14), lift_frame_y - 0.05, hz)))
			_box("bare", Vector3(0.14, 0.10, 0.50), Transform3D(Basis.IDENTITY, Vector3(side * (HINGE + 0.06), lift_frame_y - 0.07, hz)))
		# Twin heavy landing skids / keel beams running along the underside clear of the lift doors!
		var sx := side * 2.45
		for seg: Array in [[-14.5, -8.5], [-6.8, 4.6], [10.4, 18.8]]:
			var sz0: float = seg[0]
			var sz1: float = seg[1]
			var sm := (sz0 + sz1) * 0.5
			var sl := sz1 - sz0
			var sy := _skin_y(sm, sx, false)
			_box("trim", Vector3(0.38, 0.24, sl), Transform3D(Basis.IDENTITY, Vector3(sx, sy - 0.11, sm)))
			_box("low", Vector3(0.50, 0.08, sl + 0.35), Transform3D(Basis.IDENTITY, Vector3(sx, sy - 0.23, sm)))
			# Bolted skid foot pads at ends.
			for ez: float in [sz0 + 0.4, sz1 - 0.4]:
				_box("bare", Vector3(0.56, 0.07, 0.65), Transform3D(Basis.IDENTITY, Vector3(sx, sy - 0.26, ez)))
		# Outer belly spine / chine rails flanking the underside.
		var ox := side * 4.6
		var oy := _skin_y(-1.0, ox, false)
		_box("trim", Vector3(0.24, 0.14, 14.5), Transform3D(Basis.IDENTITY, Vector3(ox, oy - 0.06, -1.0)))
	# Centerline ventral keel spine fore and aft of the lift bay.
	for kseg: Array in [[-19.5, 4.8], [9.8, 21.0]]:
		var kz0: float = kseg[0]
		var kz1: float = kseg[1]
		var km := (kz0 + kz1) * 0.5
		var ky := _skin_y(km, 0.0, false)
		_box("trim", Vector3(0.36, 0.18, kz1 - kz0), Transform3D(Basis.IDENTITY, Vector3(0.0, ky - 0.08, km)))
		_box("dark", Vector3(0.16, 0.06, kz1 - kz0 - 0.4), Transform3D(Basis.IDENTITY, Vector3(0.0, ky - 0.18, km)))
	# Segmented yellow-and-black hazard frame around the cargo lift hatch!
	for side: float in [-1.0, 1.0]:
		for k in 10:
			var hz := lerpf(z0 + 0.16, z1 - 0.16, float(k) / 9.0)
			_box("mark" if k % 2 == 0 else "dark", Vector3(0.22, 0.04, 0.30), Transform3D(Basis.IDENTITY, Vector3(side * (BELLY_HALF + 0.34), y - 0.03, hz)))
	for end_z: float in [z0 - 0.22, z1 + 0.22]:
		for k in 10:
			var hx := lerpf(-BELLY_HALF, BELLY_HALF, float(k) / 9.0)
			_box("mark" if k % 2 == 0 else "dark", Vector3(0.30, 0.04, 0.22), Transform3D(Basis.IDENTITY, Vector3(hx, y - 0.03, end_z)))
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
		var long := z1 - z0 + 0.04
		var middle := Vector3(-side * HINGE / 2.0, 0, 0)
		_box("low", Vector3(HINGE - 0.005, 0.09, long), Transform3D(Basis.IDENTITY, middle))
		for k in 4:
			_box("trim", Vector3(HINGE - 0.21, 0.04, 0.14), Transform3D(Basis.IDENTITY, middle + Vector3(0, -0.06, (k - 1.5) * long / 4.2)))
		_box("accent", Vector3(0.16, 0.05, long - 0.1), Transform3D(Basis.IDENTITY, Vector3(-side * (HINGE - 0.21), -0.062, 0)))
		if i == 0:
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


## How far round from straight out a pod with this radius goes up (`way` 1) or down (-1) until it's
## just under the skin. Any further and it would come out in the cabins over it.
func _pod_meets(z: float, radius: float, way: float) -> float:
	var low := 0.0
	var high := 1.72
	for n in 12:
		var turn := (low + high) / 2.0
		if POD_X + cos(turn) * radius > skin_x(z, GUN_MOUNT.y + way * sin(turn) * radius) - 0.07:
			low = turn
		else:
			high = turn
	return low


# --- Gun pods & caged twin-barrel blisters -------------------------------------------------

## Smooth, rounded 32-sided fairing pods on both sides, each open in the middle: the ball
## turret (BallTurret) rides out of the gun room through it.
func _pods() -> void:
	var z := GUN_MOUNT.z
	const STEPS: Array[Vector2] = [
		Vector2(-5.45, 0.04), Vector2(-5.30, 0.52), Vector2(-4.95, 1.05), Vector2(-4.35, 1.58),
		Vector2(-3.55, 1.98), Vector2(-2.60, POD_R), Vector2(-1.40, POD_R), Vector2(-0.70, POD_R),
		Vector2(0.0, POD_R), Vector2(0.70, POD_R), Vector2(1.40, POD_R), Vector2(2.40, POD_R),
		Vector2(3.10, 1.94), Vector2(3.75, 1.48), Vector2(4.20, 0.92), Vector2(4.45, 0.36), Vector2(4.55, 0.04),
	]
	const SIDES := 32
	for side: float in [-1.0, 1.0]:
		var rings: Array[PackedVector3Array] = []
		var ring_ns: Array[PackedVector3Array] = []
		for si in STEPS.size():
			var step := STEPS[si]
			var dz_prev: float = STEPS[maxi(0, si - 1)].x
			var dr_prev: float = STEPS[maxi(0, si - 1)].y
			var dz_next: float = STEPS[mini(STEPS.size() - 1, si + 1)].x
			var dr_next: float = STEPS[mini(STEPS.size() - 1, si + 1)].y
			var slope := -(dr_next - dr_prev) / maxf(0.01, dz_next - dz_prev)
			var ring := PackedVector3Array()
			var rns := PackedVector3Array()
			for k in SIDES + 1:
				var turn := lerpf(-_pod_meets(z + step.x, step.y, -1.0), _pod_meets(z + step.x, step.y, 1.0), float(k) / SIDES)
				var ct := cos(turn)
				var st := sin(turn)
				ring.append(Vector3(side * (POD_X + ct * step.y), GUN_MOUNT.y + st * step.y, z + step.x))
				rns.append(Vector3(side * ct, st, slope).normalized())
			rings.append(ring)
			ring_ns.append(rns)
		for i in rings.size() - 1:
			var end := STEPS[i].x < -4.0 or STEPS[i].x > 3.0
			var col: Color = paint.low if end else paint.low.lightened(0.04)
			for k in SIDES:
				var at := [rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]
				var normals := [ring_ns[i][k], ring_ns[i][k + 1], ring_ns[i + 1][k + 1], ring_ns[i + 1][k]]
				for half: Array in [[0, 1, 2], [0, 2, 3]]:
					for part: Array in _outside_mouth(at[half[0]], at[half[1]], at[half[2]], MOUTH + 0.1):
						var n: Array[Vector3] = []
						for point: Vector3 in part:
							n.append(_blend_normal(point, at, normals, half))
						_tri_smooth(part[0], part[1], part[2], n[0], n[1], n[2], (n[0] + n[1] + n[2]).normalized(), col,
							Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, true)
		# Seam rivet bands fore and aft of the opening.
		for seam: float in [-2.45, 2.35]:
			for k in 17:
				var turn := lerpf(-1.35, 1.35, float(k) / 16.0)
				_box("bare", Vector3.ONE * 0.08, Transform3D(Basis.IDENTITY,
					Vector3(side * (POD_X + cos(turn) * (POD_R + 0.02)), GUN_MOUNT.y + sin(turn) * (POD_R + 0.02), z + seam)))


## The pod's normal at a point of one of its triangles.
func _blend_normal(point: Vector3, at: Array, normals: Array, half: Array) -> Vector3:
	var weights := Geometry3D.get_triangle_barycentric_coords(point, at[half[0]], at[half[1]], at[half[2]])
	return (normals[half[0]] * weights.x + normals[half[1]] * weights.y + normals[half[2]] * weights.z).normalized()


## Whether a piece of the side's skin reaches into a turret's opening.
func _in_mouth(corners: PackedVector3Array) -> bool:
	var middle := Vector2(GUN_MOUNT.z, GUN_MOUNT.y)
	var box := Rect2(Vector2(corners[0].z, corners[0].y), Vector2.ZERO)
	for corner in corners:
		box = box.expand(Vector2(corner.z, corner.y))
	return middle.distance_to(middle.clamp(box.position, box.end)) < MOUTH


func _open_quad(corners: PackedVector3Array, out: Vector3, col: Color) -> void:
	for half: Array in [[0, 1, 2], [0, 2, 3]]:
		for part: Array in _outside_mouth(corners[half[0]], corners[half[1]], corners[half[2]], MOUTH):
			_triangle_col(part[0], part[1], part[2], out, col, true)


## What's left of a triangle of a side, as triangles, without what's within `radius` of the
## line the turret rides out on.
func _outside_mouth(a: Vector3, b: Vector3, c: Vector3, radius: float) -> Array:
	var flat := PackedVector2Array([Vector2(a.z, a.y), Vector2(b.z, b.y), Vector2(c.z, c.y)])
	var middle := Vector2(GUN_MOUNT.z, GUN_MOUNT.y)
	var circle := PackedVector2Array()
	for i in 32:
		circle.append(middle + Vector2.from_angle(TAU * i / 32.0) * radius)
	var area := absf((flat[1] - flat[0]).cross(flat[2] - flat[0]))
	if area < 0.0001:  # Edge on to the opening: keep it or leave it whole.
		var centre := (flat[0] + flat[1] + flat[2]) / 3.0
		return [] if centre.distance_to(middle) < radius else [[a, b, c]]
	var out := []
	for shape in Geometry2D.clip_polygons(flat, circle):
		var indices := Geometry2D.triangulate_polygon(shape)
		for i in range(0, indices.size(), 3):
			var part: Array[Vector3] = []
			for n in 3:
				var point := shape[indices[i + n]]
				# The same place on the triangle in space.
				var u := (point - flat[0]).cross(flat[2] - flat[0]) / (flat[1] - flat[0]).cross(flat[2] - flat[0])
				var v := (flat[1] - flat[0]).cross(point - flat[0]) / (flat[1] - flat[0]).cross(flat[2] - flat[0])
				part.append(a + (b - a) * u + (c - a) * v)
			out.append(part)
	return out


## A flashing strip where each gun pod meets the side, which would else be a jagged edge
## between their facets.
func _pod_seams() -> void:
	# The pod's radius along the ship, as `_pods` has it.
	const PROFILE: Array[Vector2] = [
		Vector2(-5.30, 0.52), Vector2(-4.95, 1.05), Vector2(-4.35, 1.58), Vector2(-3.55, 1.98),
		Vector2(-2.60, POD_R), Vector2(2.40, POD_R), Vector2(3.10, 1.94), Vector2(3.75, 1.48), Vector2(4.20, 0.92),
	]
	for side: float in [-1.0, 1.0]:
		for way: float in [-1.0, 1.0]:  # Under the pod and over it.
			var last := Vector3.INF
			for i in PROFILE.size() - 1:
				var pieces := ceili((PROFILE[i + 1].x - PROFILE[i].x) / 0.25)
				for k in pieces + 1:
					var step := PROFILE[i].lerp(PROFILE[i + 1], float(k) / pieces)
					var z := GUN_MOUNT.z + step.x
					var y := GUN_MOUNT.y + way * sin(_pod_meets(z, step.y, way)) * step.y
					var at := Vector3(side * (skin_x(z, y) + 0.03), y, z)
					if last != Vector3.INF and last.distance_to(at) > 0.01:
						_bar(last, at, 0.17, "trim")
					last = at


## The bolted ring round each turret's opening, and the dark well behind it, from the gun
## room's wall out to the pod's face. The ring, the rails and the iris are BallTurret's.
func _guns() -> void:
	const FROM := 9.26
	for side: float in [-1.0, 1.0]:
		var out := Basis(Vector3(0, 0, -side), Vector3.UP, Vector3(side, 0, 0))
		# Where the pod's skin is, round the opening.
		var face := PackedFloat32Array()
		for i in 48:
			var y := sin(TAU * i / 48.0) * (MOUTH + 0.1)
			face.append(POD_X + sqrt(maxf(POD_R * POD_R - y * y, 0.0)))
		for i in 48:
			var a := Vector2.from_angle(TAU * i / 48.0)
			var b := Vector2.from_angle(TAU * (i + 1) / 48.0)
			var x0 := face[i]
			var x1 := face[(i + 1) % 48]
			# The well's lining, then the ring's inner edge, face and outer edge.
			var steps := [[MOUTH, FROM, FROM, "dark"], [MOUTH, x0 + 0.08, x1 + 0.08, "trim"], [MOUTH + 0.13, x0 + 0.08, x1 + 0.08, "accent"],
				[MOUTH + 0.13, x0 - 0.06, x1 - 0.06, "accent"]]
			for n in steps.size() - 1:
				var from: Array = steps[n]
				var to: Array = steps[n + 1]
				var quad := PackedVector3Array([
					Vector3(side * from[1], GUN_MOUNT.y + a.y * from[0], GUN_MOUNT.z + a.x * from[0]),
					Vector3(side * from[2], GUN_MOUNT.y + b.y * from[0], GUN_MOUNT.z + b.x * from[0]),
					Vector3(side * to[2], GUN_MOUNT.y + b.y * to[0], GUN_MOUNT.z + b.x * to[0]),
					Vector3(side * to[1], GUN_MOUNT.y + a.y * to[0], GUN_MOUNT.z + a.x * to[0])])
				var mid := a.lerp(b, 0.5)
				var inward := Vector3(0, -mid.y, -mid.x)
				var facing: Vector3 = [inward, Vector3(side, 0, 0), -inward][n]
				var tint: Color = paint[from[3]]
				if n == 0:  # Bare worn plate inside, in staves, so it reads as metal all round.
					tint = paint.trim.darkened(0.32 if i % 4 < 2 else 0.42)
				_quad_col(quad, facing, tint, n == 0)
			# Two hoops that stiffen the well.
			for x: float in [9.75, 10.4]:
				_quad_col(PackedVector3Array([
					Vector3(side * x, GUN_MOUNT.y + a.y * (MOUTH - 0.035), GUN_MOUNT.z + a.x * (MOUTH - 0.035)),
					Vector3(side * x, GUN_MOUNT.y + b.y * (MOUTH - 0.035), GUN_MOUNT.z + b.x * (MOUTH - 0.035)),
					Vector3(side * (x + 0.09), GUN_MOUNT.y + b.y * (MOUTH - 0.035), GUN_MOUNT.z + b.x * (MOUTH - 0.035)),
					Vector3(side * (x + 0.09), GUN_MOUNT.y + a.y * (MOUTH - 0.035), GUN_MOUNT.z + a.x * (MOUTH - 0.035))]),
					Vector3(0, -(a.y + b.y), -(a.x + b.x)), paint.trim, false)
		for i in 20:
			var turn := (i + 0.5) * TAU / 20.0
			var y := sin(turn) * (MOUTH + 0.065)
			_box("dark", Vector3(0.09, 0.09, 0.07), Transform3D(out, Vector3(side * (POD_X + sqrt(POD_R * POD_R - y * y) + 0.1),
				GUN_MOUNT.y + y, GUN_MOUNT.z + cos(turn) * (MOUTH + 0.065))))


# --- Airlock & Windows ---------------------------------------------------------------------

func _airlock() -> void:
	var at := _on_side(-1.0, AIRLOCK.y, AIRLOCK.x, 0.0)
	at = at * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.10))
	_smooth_ring("ring", 0.96, 1.42, 0.44, 32, at, true)
	_disc("low", 0.96, 32, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.24)))
	_smooth_ring("trim", 0.31, 0.44, 0.36, 20, at, false)
	_disc("white", 0.31, 20, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.30)), "glow")
	for i in 6:
		var turn := i * TAU / 6.0
		_box("trim", Vector3(0.54, 0.09, 0.07), at * Transform3D(Basis(Vector3.BACK, turn), Vector3(cos(turn), sin(turn), 0) * 0.67 + Vector3(0, 0, 0.28)))
	for i in 18:
		var turn := i * TAU / 18.0
		_box("dark", Vector3(0.10, 0.10, 0.08), at * Transform3D(Basis(Vector3.BACK, turn), Vector3(cos(turn) * 1.19, sin(turn) * 1.19, 0.45)))
	# Short yellow grab handles flanking the airlock door.
	for sx: float in [-1.62, 1.62]:
		var p0 := at * Vector3(sx, -0.35, 0.18)
		var p1 := at * Vector3(sx, 0.35, 0.18)
		_rod(p0, p1, 0.032, "trim", 8)


## The collar of each side window on the skin, round where the frame through the hull comes out,
## the plate it sits on, and a warm pane for when the room behind is too far to be drawn.
func _windows() -> void:
	const HIGH := 0.085
	const TINTS: Array[String] = ["rose", "cool", "warm"]
	var cabins := 0
	for spot in _windows_at:
		var side: float = spot.side
		var exit: PackedVector3Array = spot.exit
		var collar: PackedVector3Array = spot.collar
		var count := exit.size()
		var middle := Vector3.ZERO
		for point in exit:
			middle += point / count
		var out_way := _side_normal(side, middle.z, middle.y)
		var box: Rect2 = spot.box
		var plate := _varied_color("skin", 0.04)
		# Where each point of the collar goes on the plate's edge: the corners of the eight
		# sides go to the corners of the plate, and what's between along its edge.
		var corners := PackedVector2Array()
		for i in range(0, count, Frames.STEPS):
			var point := collar[i]
			# Along the ship, and at the bottom (0) or the top (1) of the rows of plates it fills.
			corners.append(Vector2(box.end.x if point.z > middle.z else box.position.x, 1.0 if point.y > middle.y else 0.0))
		var lip: Array[Vector3] = []
		var face: Array[Vector3] = []
		var brim: Array[Vector3] = []
		var foot: Array[Vector3] = []
		var far: Array[Vector3] = []
		for i in count:
			var normal := _side_normal(side, collar[i].z, collar[i].y)
			lip.append(exit[i] + _side_normal(side, exit[i].z, exit[i].y) * HIGH)
			brim.append(collar[i] + normal * (HIGH - 0.03))
			face.append(lip[i].lerp(brim[i], 0.82) + normal * 0.024)
			foot.append(collar[i] - normal * 0.008)
			var k := i / Frames.STEPS
			var to := corners[k].lerp(corners[(k + 1) % corners.size()], float(i % Frames.STEPS) / Frames.STEPS)
			var first: Array = STRAKES[spot.rows[0]]
			var last: Array = STRAKES[spot.rows[-1]]
			var y := lerpf(_strake_y(to.x, first[0], first[1]), _strake_y(to.x, last[0], last[2]), to.y)
			far.append(Vector3(side * skin_x(to.x, y), y, to.x))
		for i in count:
			var j := (i + 1) % count
			var radial := (exit[i] + exit[j]) / 2.0 - middle
			radial -= out_way * radial.dot(out_way)
			radial = radial.normalized()
			_quad(PackedVector3Array([exit[i] - out_way * 0.01, exit[j] - out_way * 0.01, lip[j], lip[i]]), -radial, "dark")
			_quad(PackedVector3Array([lip[i], lip[j], face[j], face[i]]), out_way, "trim")
			_quad(PackedVector3Array([face[i], face[j], brim[j], brim[i]]), out_way + radial, "trim")
			_quad(PackedVector3Array([brim[i], brim[j], foot[j], foot[i]]), radial + out_way * 0.2, "trim")
			# The plate round it, in bands so that it follows the skin's curve.
			const BANDS := 4
			for band in BANDS:
				var at: Array[Vector3] = []
				var normals: Array[Vector3] = []
				for end: Array in [[i, band], [j, band], [j, band + 1], [i, band + 1]]:
					var p := collar[end[0]].lerp(far[end[0]], float(end[1]) / BANDS)
					var normal := _side_normal(side, p.z, p.y)
					at.append(Vector3(side * skin_x(p.z, p.y), p.y, p.z) + normal * 0.022)
					normals.append(normal)
				_tri_smooth(at[0], at[1], at[2], normals[0], normals[1], normals[2], out_way, plate, Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5))
				_tri_smooth(at[0], at[2], at[3], normals[0], normals[2], normals[3], out_way, plate, Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5))
		for i in range(0, count, 2):
			var at := face[i].lerp(lip[i], 0.45)
			_box("bare", Vector3(0.042, 0.042, 0.03), Transform3D(_facing(out_way), at + out_way * 0.012))
		var tint := "warm" if spot.room == "mess" else TINTS[cabins % TINTS.size()]
		if spot.room != "mess":
			cabins += 1
		for i in count:
			_triangle(middle - out_way * 0.01, exit[i] - out_way * 0.01, exit[(i + 1) % count] - out_way * 0.01, out_way, tint, false, "win_glow")


# --- Thick bolted structural frames --------------------------------------------------------

## Four heavy stepped frames wrapping the hull, studded with double rows of rivets.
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
				var dir_a := (a - axis).normalized()
				var dir_b := (b - axis).normalized()
				var a1 := a + dir_a * 0.10
				var b1 := b + dir_b * 0.10
				var a2 := a + dir_a * 0.145
				var b2 := b + dir_b * 0.145
				var mid := (a + b) / 2.0 - axis
				var out := Vector3(mid.x, mid.y, 0).normalized()
				# Wide base flange (0.44 m wide, 0.10 m tall).
				_quad(PackedVector3Array([Vector3(a1.x, a1.y, z - 0.22), Vector3(b1.x, b1.y, z - 0.22), Vector3(b1.x, b1.y, z + 0.22), Vector3(a1.x, a1.y, z + 0.22)]), out, "trim")
				for way: float in [-1.0, 1.0]:
					var edge := z + way * 0.22
					_quad(PackedVector3Array([Vector3(a.x, a.y, edge), Vector3(b.x, b.y, edge), Vector3(b1.x, b1.y, edge), Vector3(a1.x, a1.y, edge)]), Vector3(0, 0, way), "dark")
				# Raised center spine cap (0.24 m wide, 0.145 m tall).
				_quad(PackedVector3Array([Vector3(a2.x, a2.y, z - 0.12), Vector3(b2.x, b2.y, z - 0.12), Vector3(b2.x, b2.y, z + 0.12), Vector3(a2.x, a2.y, z + 0.12)]), out, "low")
				for way: float in [-1.0, 1.0]:
					var edge := z + way * 0.12
					_quad(PackedVector3Array([Vector3(a1.x, a1.y, edge), Vector3(b1.x, b1.y, edge), Vector3(b2.x, b2.y, edge), Vector3(a2.x, a2.y, edge)]), Vector3(0, 0, way), "trim")
				# Dense rivet pairs along the frame.
				var long := a.distance_to(b)
				var n_bolts := maxi(1, roundi(long / 0.36))
				for n in n_bolts:
					var spot := a2.lerp(b2, (n + 0.5) / n_bolts)
					var normal := Vector3(b2.y - a2.y, a2.x - b2.x, 0).normalized()
					if normal.dot(out) < 0.0:
						normal = -normal
					_box("bare", Vector3(0.065, 0.065, 0.045), Transform3D(_facing(normal), Vector3(spot.x, spot.y, z - 0.05) + normal * 0.015))
					_box("bare", Vector3(0.065, 0.065, 0.045), Transform3D(_facing(normal), Vector3(spot.x, spot.y, z + 0.05) + normal * 0.015))


# --- Roof structures: humps, dish, radiators, antennas, rails, fins ------------------------

## A smooth chamfered roof hump with sloped bow/stern ends.
func _hump(tint: String, z0: float, z1: float, half: float, high: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for step: Array in [[z0, 0.04, 0.85], [z0 + 1.05, 1.0, 1.0], [z1 - 0.65, 1.0, 1.0], [z1, 0.18, 0.88]]:
		var z: float = step[0]
		var top: float = _skin_y(z, 0) + high * step[1]
		var hw: float = half * step[2]
		var foot := _skin_y(z, hw) - 0.08
		var sh_y := lerpf(foot, top, 0.82)
		rings.append(PackedVector3Array([
			Vector3(-hw, foot, z), Vector3(-hw * 0.82, sh_y, z), Vector3(-hw * 0.66, top, z),
			Vector3(hw * 0.66, top, z), Vector3(hw * 0.82, sh_y, z), Vector3(hw, foot, z)
		]))
	for i in rings.size() - 1:
		for k in 5:
			var out := Vector3([-1.0, -0.7, 0.0, 0.7, 1.0][k], [0.3, 0.7, 1.0, 0.7, 0.3][k], 0).normalized()
			_quad(PackedVector3Array([rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]), out, tint, PackedVector2Array(), true)
	for end: Array in [[0, Vector3.FORWARD], [rings.size() - 1, Vector3.BACK]]:
		var ring := rings[end[0]]
		var mid := Vector3(0, (ring[0].y + ring[2].y) * 0.5, ring[0].z)
		for k in ring.size() - 1:
			_triangle(mid, ring[k], ring[k + 1], end[1], tint, true)
		_triangle(mid, ring[-1], ring[0], end[1], tint, true)


func _roof() -> void:
	# 1) FORE HUMP + PARABOLIC RADAR DISH WITH TRIPOD AND FEED HORN (v2hero.jpg, v2top.jpg).
	_hump("skin", -11.4, -5.0, 1.55, 1.08)
	var dish_base := Vector3(0.0, _skin_y(DISH_Z, 0) + 1.06, DISH_Z)
	_smooth_cylinder("trim", 0.58, 0.48, 0.30, 24, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), dish_base - Vector3(0, 0.05, 0)), true)
	_smooth_cylinder("dark", 0.28, 0.24, 0.55, 20, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), dish_base + Vector3(0, 0.18, 0)), false)
	# Aim concave dish face (+Z) forward-port-up toward the bow hero camera & Sun!
	var dish_dir := Vector3(-0.68, 0.46, -0.57).normalized()
	var dish_at := Transform3D(_facing(dish_dir), dish_base + Vector3(0.0, 0.92, -0.10))
	_build_dish(dish_at, 1.56, 0.40)

	# 2) MIDDLE LOUVRED ROOF RADIATOR BAYS WITH HAZARD STRIP EDGES (v2top.jpg, v2hero.jpg).
	for side: float in [-1.0, 1.0]:
		var x_in := side * 0.22
		var x_out := side * 3.14
		var x_mid := (x_in + x_out) * 0.5
		var bay_w := absf(x_out - x_in)
		# Dark recessed bed following roof curvature.
		for k in 8:
			var z0 := -2.05 + k * 1.07
			var z1 := z0 + 1.05
			var y_in := _skin_y((z0 + z1) * 0.5, x_in) + 0.02
			var y_out := _skin_y((z0 + z1) * 0.5, x_out) + 0.02
			_quad(PackedVector3Array([
				Vector3(x_in, y_in, z0), Vector3(x_out, y_out, z0),
				Vector3(x_out, y_out, z1), Vector3(x_in, y_in, z1)
			]), Vector3.UP, "dark")
		# 7 raised armor radiator cover panels & heavy dark cross-louvre fins (matching v2top.jpg)!
		for k in 7:
			var z := -1.52 + k * 1.24
			var place := _on_roof(x_mid, z, 0.045)
			_box("skin", Vector3(bay_w - 0.14, 1.04, 0.09), place)
			_box("trim", Vector3(bay_w - 0.06, 0.16, 0.16), _on_roof(x_mid, z + 0.62, 0.08))
			_box("dark", Vector3(bay_w - 0.30, 0.06, 0.04), _on_roof(x_mid, z + 0.62, 0.17))
		# Crisp yellow & black hazard strip along the outer rim of each radiator bay.
		for k in 28:
			var z := -2.0 + k * 0.31
			var hx := side * 3.24
			_box("mark" if k % 2 == 0 else "dark", Vector3(0.20, 0.30, 0.10), _on_roof(hx, z, 0.05))
		_box("dark", Vector3(0.22, 8.65, 0.10), _on_roof(0.0, 2.25, 0.04))

	# 3) AFT DARK HUMP, SLATTED GRILLE & TWIN CROSS-PIECE ANTENNAS WITH RED LAMPS.
	_hump("low", 11.4, 18.2, 1.52, 1.12)
	# Recessed slatted exhaust radiator on top of the aft hump.
	var aft_top_y := _skin_y(14.6, 0) + 1.14
	_box("dark", Vector3(1.88, 0.06, 3.65), Transform3D(Basis.IDENTITY, Vector3(0, aft_top_y - 0.01, 14.6)))
	for k in 9:
		_box("trim", Vector3(1.76, 0.09, 0.16), Transform3D(Basis.IDENTITY, Vector3(0, aft_top_y + 0.03, 13.0 + k * 0.40)))
	# Two slender tapered antenna masts with 3 cross pieces each & glowing red beacon spheres!
	for aerial: Array in [[Vector3(-0.62, 0, 16.35), 3.45], [Vector3(0.58, 0, 17.15), 2.55]]:
		var foot: Vector3 = aerial[0] + Vector3(0, _skin_y(aerial[0].z, 0) + 1.02, 0)
		var height: float = aerial[1]
		var tip := foot + Vector3(0, height, 0)
		_smooth_cylinder("trim", 0.13, 0.08, 0.38, 12, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), foot - Vector3(0, 0.08, 0)), false)
		_smooth_cylinder("bare", 0.048, 0.020, height, 10, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), foot), false)
		for idx in 3:
			var frac: float = [0.46, 0.66, 0.84][idx]
			var span: float = [0.42, 0.32, 0.22][idx]
			var cy := foot.lerp(tip, frac)
			_rod(cy + Vector3(-span, 0, 0), cy + Vector3(span, 0, 0), 0.018, "bare", 6)
			_rod(cy + Vector3(0, 0, -span * 0.7), cy + Vector3(0, 0, span * 0.7), 0.018, "bare", 6)
		_sphere("red", 0.115, 10, 6, Transform3D(Basis.IDENTITY, tip + Vector3(0, 0.08, 0)), "glow")

	# 4) YELLOW EVA ROOF GRAB RAILS ALONG BOTH EDGES.
	for side: float in [-1.0, 1.0]:
		var last := Vector3.INF
		for k in 21:
			var z := -13.0 + k * 1.2
			var x := side * station(z)[0] * 0.66
			var at := _on_roof(x, z, 0.30).origin
			if last != Vector3.INF:
				_rod(last, at, 0.046, "rail", 8)
			last = at
			_rod(_on_roof(x, z, -0.02).origin, at, 0.036, "trim", 8)

	# 5) SWEPT STERN FINS WITH RIBS, ACCENT LEADING/TIP EDGE, AND TIP NAVIGATION LAMPS.
	for side: float in [-1.0, 1.0]:
		var foot0 := _on_roof(side * station(16.8)[0] * 0.80, 16.8, -0.14).origin
		var foot1 := _on_roof(side * station(23.1)[0] * 0.80, 23.1, -0.14).origin
		var way := Vector3(side * 0.70, 0.72, 0).normalized()
		var tip0 := foot0 + way * 4.5 + Vector3(0, 0, 4.1)
		var tip1 := foot1 + way * 4.5 + Vector3(0, 0, 1.5)
		var thick := Vector3(-side * 0.72, 0.70, 0).normalized() * 0.13
		var tip_thick := thick * 0.55
		var f_top: Array[Vector3] = [foot0 + thick, foot1 + thick, tip1 + tip_thick, tip0 + tip_thick]
		var f_bot: Array[Vector3] = [foot0 - thick, foot1 - thick, tip1 - tip_thick, tip0 - tip_thick]
		_quad(PackedVector3Array(f_top), thick, "skin", PackedVector2Array(), true)
		_quad(PackedVector3Array(f_bot), -thick, "skin", PackedVector2Array(), true)
		# Crisp side edges: leading edge & outer tip edge painted in `accent`!
		for i in 4:
			var j := (i + 1) % 4
			var edge_role := "accent" if (i == 2 or i == 3) else "trim"
			var e_out: Vector3 = ((f_top[i] + f_top[j]) * 0.5 - (foot0 + foot1 + tip0 + tip1) * 0.25).normalized()
			_quad(PackedVector3Array([f_bot[i], f_bot[j], f_top[j], f_top[i]]), e_out, edge_role, PackedVector2Array(), true)
		# Bold accent trim strip along the outer tip & leading edge.
		_rod(tip0, tip1, 0.11, "accent", 10)
		_rod(foot0, tip0, 0.10, "trim", 10)
		# 7 crisp longitudinal stiffening ribs on both faces of the fin!
		for off: float in [-1.0, 1.0]:
			var fn := thick * off
			var tn := tip_thick * off
			for k in 7:
				var t := 0.12 + k * 0.125
				var from: Vector3 = foot0.lerp(tip0, t) + fn.lerp(tn, t) * 1.15 + Vector3(0, 0, 0.30)
				var to: Vector3 = foot1.lerp(tip1, t) + fn.lerp(tn, t) * 1.15 - Vector3(0, 0, 0.26)
				_rod(from, to, 0.036, "trim", 6)
		# Glowing spherical navigation beacon (port red, starboard green).
		_sphere("red" if side < 0.0 else "green", 0.16, 10, 6, Transform3D(Basis.IDENTITY, tip1 + way * 0.18), "glow")


## Smooth 32-sided parabolic radar dish with ribbed back, 3-leg tripod, and focal feed horn.
func _build_dish(at: Transform3D, radius: float, depth: float) -> void:
	const D_SIDES := 32
	const D_RINGS := 6
	var face_col: Color = paint.skin.lightened(0.06)
	var back_col: Color = paint.trim
	for r in D_RINGS:
		var u0 := float(r) / D_RINGS
		var u1 := float(r + 1) / D_RINGS
		var r0 := u0 * radius
		var r1 := u1 * radius
		var z0 := u0 * u0 * depth
		var z1 := u1 * u1 * depth
		var t_slope0 := 2.0 * u0 * depth / radius
		var t_slope1 := 2.0 * u1 * depth / radius
		for k in D_SIDES:
			var a0 := k * TAU / D_SIDES
			var a1 := (k + 1) * TAU / D_SIDES
			var c0 := cos(a0); var s0 := sin(a0)
			var c1 := cos(a1); var s1 := sin(a1)
			# Concave inner face (+Z local).
			var p00 := at * Vector3(c0 * r0, s0 * r0, z0)
			var p10 := at * Vector3(c1 * r0, s1 * r0, z0)
			var p11 := at * Vector3(c1 * r1, s1 * r1, z1)
			var p01 := at * Vector3(c0 * r1, s0 * r1, z1)
			var n00 := (at.basis * Vector3(-c0 * t_slope0, -s0 * t_slope0, 1.0)).normalized()
			var n10 := (at.basis * Vector3(-c1 * t_slope0, -s1 * t_slope0, 1.0)).normalized()
			var n11 := (at.basis * Vector3(-c1 * t_slope1, -s1 * t_slope1, 1.0)).normalized()
			var n01 := (at.basis * Vector3(-c0 * t_slope1, -s0 * t_slope1, 1.0)).normalized()
			var avg := (n00 + n10 + n11 + n01).normalized()
			_tri_smooth(p00, p10, p11, n00, n10, n11, avg, face_col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0)
			_tri_smooth(p00, p11, p01, n00, n11, n01, avg, face_col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0)
			# Convex outer back shell (-Z local, 5 cm thick).
			var b00 := at * Vector3(c0 * r0, s0 * r0, z0 - 0.055)
			var b10 := at * Vector3(c1 * r0, s1 * r0, z0 - 0.055)
			var b11 := at * Vector3(c1 * r1, s1 * r1, z1 - 0.055)
			var b01 := at * Vector3(c0 * r1, s0 * r1, z1 - 0.055)
			_tri_smooth(b00, b11, b10, -n00, -n11, -n10, -avg, back_col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0)
			_tri_smooth(b00, b01, b11, -n00, -n01, -n11, -avg, back_col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0)
	# Rolled outer rim hoop + back hub.
	for k in D_SIDES:
		var a0 := k * TAU / D_SIDES
		var a1 := (k + 1) * TAU / D_SIDES
		_rod(at * Vector3(cos(a0) * radius, sin(a0) * radius, depth - 0.025),
			at * Vector3(cos(a1) * radius, sin(a1) * radius, depth - 0.025), 0.042, "trim", 6)
	_smooth_cylinder("trim", 0.36, 0.24, 0.22, 16, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.26)), false)
	# Central dish hub + bold 3-leg tripod supporting the focal feed horn!
	_smooth_cylinder("dark", 0.18, 0.12, 0.12, 14, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0)), false)
	var focus := at * Vector3(0, 0, depth + 0.78)
	for i in 3:
		var a := i * TAU / 3.0 + 0.45
		var leg_base := at * Vector3(cos(a) * radius * 0.78, sin(a) * radius * 0.78, 0.78 * 0.78 * depth)
		_rod(leg_base, focus, 0.036, "dark", 8)
	_smooth_cylinder("dark", 0.11, 0.17, 0.24, 16, Transform3D(at.basis, focus - at.basis.z * 0.08), false)
	_sphere("bare", 0.095, 10, 6, Transform3D(Basis.IDENTITY, focus + at.basis.z * 0.16))


# --- Side housings & pipe runs -------------------------------------------------------------

## Rounded-end dark aft side housings with 4 louvred vent banks + smooth 3-pipe runs in brackets.
func _sides() -> void:
	for side: float in [-1.0, 1.0]:
		# Dark side housing with smoothly beveled fore & aft tapers (z = 11.4..21.5, y = 4.68).
		var rows: Array[PackedVector3Array] = []
		var steps: Array = [
			[11.35, 0.04, 0.45],
			[12.10, 0.56, 0.92],
			[12.70, 0.62, 1.00],
			[18.80, 0.62, 1.00],
			[19.70, 0.54, 0.90],
			[21.45, 0.06, 0.36],
		]
		for step: Array in steps:
			var z: float = step[0]
			var out_d: float = step[1]
			var half: float = 0.94 * step[2]
			var ring := PackedVector3Array()
			for part: Vector2 in [
				Vector2(-half, -0.05),
				Vector2(-half * 0.86, out_d * 0.65),
				Vector2(-half * 0.68, out_d),
				Vector2(half * 0.68, out_d),
				Vector2(half * 0.86, out_d * 0.65),
				Vector2(half, -0.05),
			]:
				ring.append(Vector3(side * (skin_x(z, 4.68 + part.x) + part.y), 4.68 + part.x, z))
			rows.append(ring)
		for i in rows.size() - 1:
			for k in 5:
				var ny: float = [-0.85, -0.5, 0.0, 0.5, 0.85][k]
				var out := Vector3(side, ny, 0.0).normalized()
				_quad(PackedVector3Array([rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]), out, "low", PackedVector2Array(), true)
		# 4 recessed louvre vent banks along the outer face of the dark side housing.
		for group in 4:
			var vz := 13.45 + group * 1.32
			var v_at := _on_side(side, vz, 4.68, 0.63)
			_box("dark", Vector3(1.06, 1.02, 0.04), v_at)
			for k in 6:
				_box("trim", Vector3(0.96, 0.075, 0.07), v_at * Transform3D(Basis.IDENTITY, Vector3(0, -0.40 + k * 0.16, 0.03)))
		# Small fore recessed inspection handle/step on the housing.
		_box("dark", Vector3(0.45, 0.55, 0.05), _on_side(side, 12.45, 4.35, 0.62))
		_box("trim", Vector3(0.36, 0.07, 0.08), _on_side(side, 12.45, 4.18, 0.65))
		# Small accent service port ring right beneath the aft housing (like v2hero/v2side/v2stern).
		var port_at := _on_side(side, 18.9, 3.52, 0.06)
		_smooth_ring("accent", 0.24, 0.42, 0.16, 16, port_at, false)
		_disc("dark", 0.24, 16, port_at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.10)))
		_box("bare", Vector3(0.14, 0.06, 0.06), port_at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.12)))

		# Three smooth round exterior pipes in dark clamp brackets above JERRY-RIG!
		var pipe_roles: Array[String] = ["trim", "bare", "low"]
		for i in 3:
			var y := 3.16 + i * 0.22
			var z := 0.85
			while z < 21.1:
				var next := minf(z + 1.8, 21.1)
				_rod(_on_side(side, z, y, 0.125).origin, _on_side(side, next, y, 0.125).origin, 0.064, pipe_roles[i], 10)
				z = next
			for ez: float in [0.85, 21.1]:
				_box("dark", Vector3(0.16, 0.20, 0.20), _on_side(side, ez, y, 0.09))
		for k in 11:
			var bz := 1.45 + k * 1.92
			_box("dark", Vector3(0.15, 0.82, 0.22), _on_side(side, bz, 3.38, 0.085))
			_box("trim", Vector3(0.20, 0.09, 0.23), _on_side(side, bz, 3.76, 0.085))
			_box("trim", Vector3(0.20, 0.09, 0.23), _on_side(side, bz, 3.00, 0.085))


# --- Organized fittings all over (vents, hatches, round port pairs, hazard strips, lamps) --

func _fittings() -> void:
	# 1) Iconic curved shoulder vents fore of rib 1 (v2hero.jpg & v2side.jpg).
	for side: float in [-1.0, 1.0]:
		for vz: float in [-17.6, -16.8]:
			_slatted_vent(_on_side(side, vz, 6.25, 0.03), Vector2(1.18, 0.56), 5)
		# Shoulder vents just aft of rib 1 (over mess windows).
		_slatted_vent(_on_side(side, -14.2, 6.45, 0.03), Vector2(1.25, 0.52), 4)
		# Vents above/below cabin and aft windows.
		for vz: float in [-1.8, 3.9, 9.6, 11.8]:
			_slatted_vent(_on_side(side, vz, 6.35, 0.03), Vector2(1.12, 0.46), 4)
		# Short yellow-and-black hazard strips under the ribs & beside the gun pod (v2hero, v2side).
		for hz: float in [-14.7, -10.8]:
			_hazard_strip(_on_side(side, hz, 0.72, 0.04), 1.35, 0.22, 7)
		_hazard_strip(_on_side(side, 16.0, 5.88, 0.04), 1.10, 0.20, 6)
		# Pairs of small round recessed ports along upper flanks (v2hero, v2side).
		for pz: float in [-11.8, -9.2, -5.8, -0.6, 4.9, 10.6, 13.8, 17.6, 22.8]:
			_port_pair(_on_side(side, pz, 6.65, 0.035), 0.36, 0.12)
		# Lower flank bolted inspection hatches & small ports (clear of JERRY-RIG at z=1.8..13.8).
		for hz: float in [-14.2, -11.6, 16.8, 19.6, 23.4]:
			_bolted_hatch(_on_side(side, hz, 1.35, 0.035), Vector2(1.15, 0.72), "low")
		# Upper flank bolted hatches with recessed grab handles.
		for hz: float in [-10.4, -6.2, 0.4, 5.8, 7.5, 23.4]:
			_bolted_hatch(_on_side(side, hz, 5.45, 0.035), Vector2(1.05, 0.64), "skin")
		# Small aft lower thruster pod (twin nozzles) like v2stern/v2side.
		var aft_rcs := _on_side(side, 19.8, 0.95, 0.04)
		_plate("low", _octagon(Vector2(0.88, 0.44), 0.14), 0.22, aft_rcs)
		for k: float in [-0.21, 0.21]:
			_tube("trim", 0.14, 0.25, 14, aft_rcs * Transform3D(Basis.IDENTITY, Vector3(k, 0, 0.0)))
			_disc("dark", 0.10, 14, aft_rcs * Transform3D(Basis.IDENTITY, Vector3(k, 0, 0.255)))
		# Small side grab bars & navigation marker lamps.
		for gz: float in [-13.1, -6.8, 10.8]:
			var gp := _on_side(side, gz, 2.25, 0.08)
			_rod(gp * Vector3(-0.34, 0, 0), gp * Vector3(0.34, 0, 0), 0.028, "trim", 6)
		for lz: float in [-16.2, 22.4]:
			var lp := _on_side(side, lz, 3.10, 0.05)
			_box("trim", Vector3(0.24, 0.14, 0.06), lp)
			_box("amber" if lz < 0.0 else "red", Vector3(0.16, 0.08, 0.05), lp * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.04)), false, "glow")

	# 2) ORGANIZED ROOF FITTINGS (rows of vents, bolted hatches, round port pairs like v2top.jpg).
	for side: float in [-1.0, 1.0]:
		# Fore roof flanking the dish hump (z = -14.4..-5.6).
		for row: Array in [
			[-14.2, 0.46, 0], [-12.6, 0.52, 1], [-10.4, 0.56, 2], [-8.8, 0.48, 0], [-6.4, 0.54, 1],
			[-11.8, 0.30, 0], [-9.4, 0.34, 1], [-6.8, 0.36, 2],
		]:
			var rz: float = row[0]
			var rx: float = side * station(rz)[0] * row[1]
			var at := _on_roof(rx, rz, 0.035)
			match row[2]:
				0: _slatted_vent(at, Vector2(1.05, 0.72), 4)
				1: _bolted_hatch(at, Vector2(1.18, 0.80), "skin")
				2: _port_pair(at, 0.42, 0.135)
		# Mid-ship roof flanking the radiator bays (z = -3.8..10.4, x outside 3.6 m).
		for row: Array in [
			[-4.2, 0.46, 1], [-3.8, 0.24, 2], [-1.2, 0.48, 2], [0.8, 0.50, 1], [3.2, 0.48, 0],
			[5.4, 0.50, 2], [7.8, 0.46, 1], [9.6, 0.34, 2], [10.0, 0.54, 0],
			[1.8, 0.74, 2], [6.2, 0.74, 1], [-2.4, 0.74, 0], [8.6, 0.74, 2],
		]:
			var rz: float = row[0]
			var rx: float = side * station(rz)[0] * row[1]
			if absf(rx) < 3.65 and rz > -2.3 and rz < 6.8:
				continue
			var at := _on_roof(rx, rz, 0.035)
			match row[2]:
				0: _slatted_vent(at, Vector2(1.15, 0.72), 4)
				1: _bolted_hatch(at, Vector2(1.25, 0.85), "skin")
				2: _port_pair(at, 0.44, 0.14)
		# Aft roof flanking the aft hump & behind rib 4 (z = 12.6..24.4).
		for row: Array in [
			[13.4, 0.44, 1], [16.8, 0.46, 0], [18.8, 0.32, 2], [20.2, 0.50, 1],
			[22.8, 0.30, 2], [23.6, 0.52, 0], [24.6, 0.36, 1],
		]:
			var rz: float = row[0]
			var rx: float = side * station(rz)[0] * row[1]
			var at := _on_roof(rx, rz, 0.035)
			match row[2]:
				0: _slatted_vent(at, Vector2(1.05, 0.70), 4)
				1: _bolted_hatch(at, Vector2(1.12, 0.78), "skin")
				2: _port_pair(at, 0.40, 0.13)


func _slatted_vent(at: Transform3D, size: Vector2, slats: int) -> void:
	_box("trim", Vector3(size.x, size.y, 0.055), at)
	_box("dark", Vector3(size.x - 0.10, size.y - 0.10, 0.045), at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.02)))
	for k in slats:
		var sy := lerpf(-size.y * 0.36, size.y * 0.36, float(k) / maxf(1.0, slats - 1))
		_box("trim", Vector3(size.x - 0.14, size.y * 0.09, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0, sy, 0.045)))


func _bolted_hatch(at: Transform3D, size: Vector2, role: String) -> void:
	_box("dark", Vector3(size.x + 0.06, size.y + 0.06, 0.03), at)
	_box(role, Vector3(size.x, size.y, 0.07), at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.03)))
	# Recessed dark latch handle + 4 corner bolts.
	_box("dark", Vector3(size.x * 0.34, 0.08, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.22, 0.065)))
	_box("bare", Vector3(size.x * 0.26, 0.035, 0.04), at * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.22, 0.085)))
	for bx: float in [-1.0, 1.0]:
		for by: float in [-1.0, 1.0]:
			_box("dark", Vector3(0.055, 0.055, 0.04), at * Transform3D(Basis.IDENTITY, Vector3(bx * (size.x * 0.42), by * (size.y * 0.38), 0.065)))


func _port_pair(at: Transform3D, spacing: float, radius: float) -> void:
	for sx: float in [-spacing * 0.5, spacing * 0.5]:
		var p := at * Transform3D(Basis.IDENTITY, Vector3(sx, 0, 0))
		_smooth_ring("trim", radius * 0.68, radius, 0.075, 14, p, false)
		_disc("dark", radius * 0.72, 14, p * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.045)))


func _hazard_strip(at: Transform3D, length: float, height: float, stripes: int) -> void:
	var step := length / stripes
	for k in stripes:
		var sx := -length * 0.5 + (k + 0.5) * step
		_box("mark" if k % 2 == 0 else "dark", Vector3(step - 0.005, height, 0.035), at * Transform3D(Basis.IDENTITY, Vector3(sx, 0, 0)))


# --- Space backdrop (layer 2 only, never seen from inside) ---------------------------------

## The sky round the ship, and a few rocks by the bow of the place it's at.
func _add_backdrop() -> void:
	var backdrop := Node3D.new()
	backdrop.name = "SpaceBackdrop"
	add_child(backdrop)
	var sky := SkyScript.new()
	sky.name = "Sky"
	backdrop.add_child(sky)


# --- Geometry primitives -------------------------------------------------------------------

static func _facing(out: Vector3) -> Basis:
	var x := (Vector3.UP if absf(out.y) < 0.95 else Vector3.BACK).cross(out).normalized()
	return Basis(x, out.cross(x), out)


static func _octagon(size: Vector2, cut: float) -> PackedVector2Array:
	var w := size.x / 2.0
	var h := size.y / 2.0
	var c := minf(cut, minf(w, h) * 0.9)
	return PackedVector2Array([
		Vector2(-w + c, -h), Vector2(w - c, -h), Vector2(w, -h + c), Vector2(w, h - c),
		Vector2(w - c, h), Vector2(-w + c, h), Vector2(-w, h - c), Vector2(-w, -h + c)
	])


func _ensure_surface(surface: String) -> Array:
	if not _faces.has(surface):
		_faces[surface] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]
	return _faces[surface]


func _triangle(a: Vector3, b: Vector3, c: Vector3, out: Vector3, role: String, solid := false, surface := "paint", plating := PackedVector2Array()) -> void:
	var color: Color = GLOW[role] if (surface == "glow" or surface == "win_glow") else Color(0.22, 0.36, 0.42, 0.042) if surface == "glass" else paint[role]
	_triangle_col(a, b, c, out, color, solid, surface, plating.size() > 0, false)


func _triangle_col(a: Vector3, b: Vector3, c: Vector3, out: Vector3, color: Color, solid := false, surface := "paint", allow_name := false, is_plate := false) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 1e-9:
		return
	var corners: Array[Vector3] = [a, b, c]
	var order: Array[int] = [0, 1, 2]
	if normal.dot(out) < 0.0:
		order = [0, 2, 1]
		normal = -normal
	normal = normal.normalized()
	var to := _ensure_surface(surface)
	var uv2 := Vector2(1.0 if allow_name else 0.0, 1.0 if is_plate else 0.0)
	for i in order:
		to[0].append(corners[i])
		to[1].append(normal)
		to[2].append(color)
		to[3].append(Vector2.ZERO)
		to[4].append(uv2)
		if solid:
			_solid.append(corners[i])


func _tri_smooth(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, out: Vector3, color: Color, uva: Vector2, uvb: Vector2, uvc: Vector2, allow_name := false, plate_weight := 0.0, solid := false, surface := "paint") -> void:
	var gnorm := (c - a).cross(b - a)
	if gnorm.length_squared() < 1e-10:
		return
	var pts: Array[Vector3] = [a, b, c]
	var nms: Array[Vector3] = [na, nb, nc]
	var uvs: Array[Vector2] = [uva, uvb, uvc]
	var order: Array[int] = [0, 1, 2]
	if gnorm.dot(out) < 0.0:
		order = [0, 2, 1]
	var to := _ensure_surface(surface)
	var uv2 := Vector2(1.0 if allow_name else 0.0, plate_weight)
	for i in order:
		to[0].append(pts[i])
		to[1].append(nms[i])
		to[2].append(color)
		to[3].append(uvs[i])
		to[4].append(uv2)
		if solid:
			_solid.append(pts[i])


func _quad(c: PackedVector3Array, out: Vector3, role: String, plating := PackedVector2Array(), solid := false, surface := "paint") -> void:
	_triangle(c[0], c[1], c[2], out, role, solid, surface, plating)
	_triangle(c[0], c[2], c[3], out, role, solid, surface, plating)


func _quad_col(c: PackedVector3Array, out: Vector3, color: Color, solid := false, surface := "paint", allow_name := false, is_plate := false) -> void:
	_triangle_col(c[0], c[1], c[2], out, color, solid, surface, allow_name, is_plate)
	_triangle_col(c[0], c[2], c[3], out, color, solid, surface, allow_name, is_plate)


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


func _bar(a: Vector3, b: Vector3, thick: float, role: String) -> void:
	var z := a.direction_to(b)
	_box(role, Vector3(thick, thick, a.distance_to(b) + thick * 0.5), Transform3D(_facing(z), (a + b) / 2.0))


## Smooth cylindrical rod from `a` to `b` with radius `r`.
func _rod(a: Vector3, b: Vector3, r: float, role: String, sides := 8) -> void:
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var z := (b - a) / length
	var place := Transform3D(_facing(z), a)
	_smooth_cylinder(role, r, r, length + r * 0.6, sides, place * Transform3D(Basis.IDENTITY, Vector3(0, 0, -r * 0.3)), false)


## Smooth-normal cylinder along +Z of `place`, from z=0 (r0) to z=high (r1).
func _smooth_cylinder(role: String, r0: float, r1: float, high: float, sides: int, place: Transform3D, solid := false, surface := "paint") -> void:
	var col: Color = GLOW[role] if surface == "glow" else paint[role]
	var slope := (r0 - r1) / maxf(0.001, high)
	for i in sides:
		var a0 := i * TAU / sides
		var a1 := (i + 1) * TAU / sides
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		var p00 := place * Vector3(c0 * r0, s0 * r0, 0)
		var p10 := place * Vector3(c1 * r0, s1 * r0, 0)
		var p11 := place * Vector3(c1 * r1, s1 * r1, high)
		var p01 := place * Vector3(c0 * r1, s0 * r1, high)
		var n0 := (place.basis * Vector3(c0, s0, slope)).normalized()
		var n1 := (place.basis * Vector3(c1, s1, slope)).normalized()
		var avg := (n0 + n1).normalized()
		_tri_smooth(p00, p10, p11, n0, n1, n1, avg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, solid, surface)
		_tri_smooth(p00, p11, p01, n0, n1, n0, avg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, solid, surface)


func _sphere(role: String, radius: float, segs: int, rings: int, place: Transform3D, surface := "paint") -> void:
	var col: Color = GLOW[role] if surface == "glow" else paint[role]
	for r in rings:
		var t0 := lerpf(-PI * 0.5, PI * 0.5, float(r) / rings)
		var t1 := lerpf(-PI * 0.5, PI * 0.5, float(r + 1) / rings)
		var y0 := sin(t0) * radius; var r0 := cos(t0) * radius
		var y1 := sin(t1) * radius; var r1 := cos(t1) * radius
		for s in segs:
			var a0 := s * TAU / segs
			var a1 := (s + 1) * TAU / segs
			var p00 := place * Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p10 := place * Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p11 := place * Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var p01 := place * Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var n00 := (p00 - place.origin).normalized()
			var n10 := (p10 - place.origin).normalized()
			var n11 := (p11 - place.origin).normalized()
			var n01 := (p01 - place.origin).normalized()
			var avg := (n00 + n10 + n11 + n01).normalized()
			if r > 0:
				_tri_smooth(p00, p10, p11, n00, n10, n11, avg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, false, surface)
			if r < rings - 1:
				_tri_smooth(p00, p11, p01, n00, n11, n01, avg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, false, surface)


func _plate(role: String, shape: PackedVector2Array, high: float, place: Transform3D, surface := "paint") -> void:
	var count := shape.size()
	for i in count:
		var a := shape[i]
		var b := shape[(i + 1) % count]
		var mid := (a + b) / 2.0
		_triangle(place * Vector3(0, 0, high), place * Vector3(a.x, a.y, high), place * Vector3(b.x, b.y, high), place.basis.z, role, false, surface)
		_quad(PackedVector3Array([
			place * Vector3(a.x, a.y, -0.08), place * Vector3(b.x, b.y, -0.08),
			place * Vector3(b.x, b.y, high), place * Vector3(a.x, a.y, high)
		]), place.basis * Vector3(mid.x, mid.y, 0), role, PackedVector2Array(), false, surface)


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


func _ring(role: String, inner: float, outer: float, high: float, sides: int, place: Transform3D) -> void:
	_smooth_ring(role, inner, outer, high, sides, place, true)


## Smooth-normal round collar ring along +Z of `place`.
func _smooth_ring(role: String, inner: float, outer: float, high: float, sides: int, place: Transform3D, solid := true) -> void:
	var col: Color = paint[role]
	for i in sides:
		var a0 := i * TAU / sides
		var a1 := (i + 1) * TAU / sides
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		var ai0 := place * Vector3(c0 * inner, s0 * inner, high)
		var ai1 := place * Vector3(c1 * inner, s1 * inner, high)
		var ao0 := place * Vector3(c0 * outer, s0 * outer, high)
		var ao1 := place * Vector3(c1 * outer, s1 * outer, high)
		# Front face.
		_quad_col(PackedVector3Array([ai0, ao0, ao1, ai1]), place.basis.z, col, solid)
		# Outer smooth rim.
		var bo0 := place * Vector3(c0 * outer, s0 * outer, -0.08)
		var bo1 := place * Vector3(c1 * outer, s1 * outer, -0.08)
		var no0 := (place.basis * Vector3(c0, s0, 0)).normalized()
		var no1 := (place.basis * Vector3(c1, s1, 0)).normalized()
		var navg := (no0 + no1).normalized()
		_tri_smooth(bo0, bo1, ao1, no0, no1, no1, navg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, solid)
		_tri_smooth(bo0, ao1, ao0, no0, no1, no0, navg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, solid)
		# Inner smooth bore.
		var bi0 := place * Vector3(c0 * inner, s0 * inner, -0.08)
		var bi1 := place * Vector3(c1 * inner, s1 * inner, -0.08)
		_tri_smooth(bi0, ai1, bi1, -no0, -no1, -no1, -navg, col.darkened(0.15), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, solid)
		_tri_smooth(bi0, ai0, ai1, -no0, -no0, -no1, -navg, col.darkened(0.15), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, solid)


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
		if _name_tex == null:
			_name_tex = ImageTexture.create_from_image(CurrentHull.name_mask())
		var out := ShaderMaterial.new()
		out.shader = PAINT_SHADER
		out.set_shader_parameter("wear", WEAR)
		out.set_shader_parameter("accent", paint.accent)
		out.set_shader_parameter("bare", paint.bare)
		out.set_shader_parameter("name_paint", paint.name)
		out.set_shader_parameter("name_mask", _name_tex)
		out.set_shader_parameter("name_at", Vector3(skin_x(NAME_Z, NAME_Y), NAME_Y, NAME_Z))
		out.set_shader_parameter("name_size", NAME_SIZE)
		out.set_shader_parameter("name_deep", 0.85)
		out.set_shader_parameter("seam_width", 0.035)
		out.set_shader_parameter("soot_from", 17.5)
		out.set_shader_parameter("soot_to", 27.5)
		return out
	if surface == "win_glow":
		if _win_shader == null:
			_win_shader = Shader.new()
			_win_shader.code = ("""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
varying vec3 lit_col;
varying vec3 pos_at;
void vertex() {
	pos_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lit_col = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}
void fragment() {
	// Cozy interior depth: subtly warmer & brighter toward the sill, softer toward the lintel!
	float v = clamp((pos_at.y - 4.4) / 1.3, 0.0, 1.0);
	float depth = mix(1.06, 0.72, v);
	ALBEDO = lit_col * depth;
	// Nothing near: the room itself is there to be seen through the glass.
	ALPHA = smoothstep(%.1f - 12.0, %.1f - 2.0, distance(CAMERA_POSITION_WORLD, pos_at));
	if (ALPHA <= 0.0) {
		discard;
	}
}
""") % [FAR_PANE, FAR_PANE]
		var wm := ShaderMaterial.new()
		wm.shader = _win_shader
		return wm
	var out := StandardMaterial3D.new()
	out.vertex_color_use_as_albedo = true
	if surface == "glow":
		out.albedo_color = Color(1.45, 1.45, 1.45)
	out.vertex_color_is_srgb = true
	out.disable_fog = true
	if surface == "glow":
		out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		out.roughness = 0.06
		out.metallic_specular = 0.75
		out.cull_mode = BaseMaterial3D.CULL_BACK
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
