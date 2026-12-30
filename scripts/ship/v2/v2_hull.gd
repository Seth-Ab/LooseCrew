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
const BULGE_X := 11.35  # Past the gun room's blister glass inside (reaches_x = 11.25).
const BULGE_R := 1.7
const BULGE_FADE := 2.6
const POD_X := 10.6
const POD_R := 2.2
const POD_FACE := 12.75
const BELLY_HALF := 1.6
const HINGE := BELLY_HALF + 0.08
const AIRLOCK := Vector2(1.45, -18.5)  # (y, z) on port side.
const RIBS: Array[float] = [-15.6, -7.7, 15.2, 21.6]
const NOZZLES: Array[Vector2] = [Vector2(-3.4, 1.9), Vector2(3.4, 1.9), Vector2(-3.4, 5.9), Vector2(3.4, 5.9)]
const COWL_INSIDE := 1.78
const COWL_OUTSIDE := 1.98
const GUN_MOUNT := Vector3(POD_FACE, 1.55, -3.8)
const DISH_Z := -6.65
const GUN_CLEAR := 1.4
const DISH_CLEAR := 1.3

const NAME_Y := 1.05
const NAME_Z := 7.8
const NAME_SIZE := Vector2(12.0, 2.578)

static var _stars_shader: Shader
static var _planet_shader: Shader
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
var _window_boxes: Array[Dictionary] = []  # {side, z0, z1, y0, y1} for cutting plates.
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


## While the camera is outside the ship (menu, EVA, outside shots), hide enclosed rooms
## (keeping Bridge visible through the glass nose) and the cargo lift's below-hull bay/guides
## when the belly doors are shut. Cuts ~2.7M hidden interior triangles and hides room pokes.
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
		_restore_inside(world, view)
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
	for room: Node3D in world.get_node("Rooms").get_children():
		var keep := room.name == "Bridge" or (not lift_up and room.name == "Hold")
		if room.visible != keep:
			room.visible = keep
	for group_name: String in ["Doors", "Rails"]:
		var grp := world.get_node_or_null(group_name)
		if grp:
			for child: Node3D in grp.get_children():
				if child.visible:
					child.visible = false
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


func _restore_inside(world: Node, view: Node) -> void:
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
	if view:
		view._seen_from = Vector3.INF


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
	_window_boxes.clear()
	_collect_windows()
	_skin()
	_plates()
	_nose()
	_stern()
	_belly()
	_pods()
	_guns()
	_airlock()
	_windows()
	_ribs()
	_roof()
	_sides()
	_fittings()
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
	for y in heights:
		var cut := minf(y, sill) if nose else y
		out.append(Vector2(skin_x(z, cut), cut))
	out.append(Vector2(minf(_sill_x(z), skin_x(z, minf(sill, at[2]))), minf(sill, at[2])) if nose else Vector2(0, at[2]))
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
					col = paint.trim if k == a.size() - 2 else (paint.low if k < 11 else paint.accent if k == 11 else paint.skin)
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
				_quad_col(corners, out, col, true, "paint", allow_name, false)
	# Bow prow cap and stern bulkhead.
	for end: Array in [[stations[0], Vector3.FORWARD, true, "skin"], [stations[-1], Vector3.BACK, false, "low"]]:
		var z: float = end[0]
		var half := _section(z, end[2])
		var middle := Vector3(0, (half[0].y + half[-1].y) / 2.0, z)
		for side: float in [-1.0, 1.0]:
			for k in half.size() - 1:
				_triangle_col(middle, Vector3(side * half[k].x, half[k].y, z), Vector3(side * half[k + 1].x, half[k + 1].y, z), end[1], paint[end[3]], true)


# --- 3D Hull Plates ------------------------------------------------------------------------

func _collect_windows() -> void:
	var world := _world()
	if world == null or not world.has_node("Rooms"):
		return
	for room: Node in world.get_node("Rooms").get_children():
		if not ("windows" in room):
			continue
		for window: Dictionary in room.windows:
			var side := signf(window.x)
			var y: float = V2Layout.floor_y(room.room) + (window.sill + window.top) / 2.0
			# Tight glass cutout: plates tuck cleanly right behind the heavy octagon frame!
			var hw: float = window.width * 0.5 + 0.04
			var hh: float = (window.top - window.sill + 0.1) * 0.5 + 0.04
			_window_boxes.append({"side": side, "z0": window.z - hw, "z1": window.z + hw, "y0": y - hh, "y1": y + hh})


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


func _side_blocked_z(side: float, y0: float, y1: float) -> Array[Vector2]:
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
	for w in _window_boxes:
		if signf(w.side) == side and y1 > w.y0 and y0 < w.y1:
			out.append(Vector2(w.z0, w.z1))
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
	var side_strakes: Array = [
		[0, 0.00, 0.34, "low"],
		[0, 0.34, 0.68, "low"],
		[0, 0.68, 1.00, "low"],
		[1, 0.00, 1.00, "accent"],
		[2, 0.00, 0.26, "skin"],
		[2, 0.26, 0.54, "skin"],
		[2, 0.54, 0.80, "skin"],
		[2, 0.80, 1.00, "skin"],
	]
	for side: float in [-1.0, 1.0]:
		for s_idx in side_strakes.size():
			var st: Array = side_strakes[s_idx]
			for b in range(0, bay_edges.size(), 2):
				var bz0 := bay_edges[b]
				var bz1 := bay_edges[b + 1]
				if bz1 - bz0 < 0.35:
					continue
				var bm := (bz0 + bz1) * 0.5
				var blk := _side_blocked_z(side, _strake_y(bm, st[0], st[1]), _strake_y(bm, st[0], st[2]))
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
				_build_nose_chin_plate(side, pz0, pz1, row[0], sill - 0.03, h, col)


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

## Glass nose with minimal haze, thin smooth round struts, red curved hood with lip,
## prow lamp cluster, twin chin headlamps, and bow manoeuvring thrusters.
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
	# Inner lip closing any slit between interior panes and exterior collar.
	var lip := PackedVector2Array()
	var rim := PackedVector2Array()
	for i in glass.size():
		lip.append(Vector2(nose.rings[0].points[i][0], nose.rings[0].points[i][1]))
		rim.append(glass[i])
	for i in range(glass.size() - 1, -1, -1):
		lip.append(Vector2(-lip[i].x, lip[i].y))
		rim.append(Vector2(-glass[i].x, glass[i].y))
	for i in lip.size() - 1:
		_quad(PackedVector3Array([
			Vector3(lip[i].x, lip[i].y, z), Vector3(lip[i + 1].x, lip[i + 1].y, z),
			Vector3(rim[i + 1].x, rim[i + 1].y, z), Vector3(rim[i].x, rim[i].y, z)
		]), Vector3.FORWARD, "trim", PackedVector2Array(), true)
	# Chin deck in front of the glass.
	var tip: float = nose.rings[2].z
	var across: float = nose.rings[2].points[0][0]
	_quad(PackedVector3Array([
		Vector3(-across, sill, tip - 0.16), Vector3(across, sill, tip - 0.16),
		Vector3(across, sill, tip), Vector3(-across, sill, tip)
	]), Vector3.UP, "trim", PackedVector2Array(), true)

	# Flat cockpit glass panes (transparent, low haze).
	var inside := Vector3(0, 4.6, nose.rings[1].z + 0.6)
	for pane: Array in V2Room.nose_panes():
		var corners: PackedVector3Array = pane[0]
		for i in range(1, corners.size() - 1):
			var moved: Array[Vector3] = []
			for corner: Vector3 in [corners[0], corners[i], corners[i + 1]]:
				moved.append(corner - (pane[1] as Vector3) * GLASS)
			_triangle(moved[0], moved[1], moved[2], -(pane[1] as Vector3), "glass", true, "glass")
			var p0: Vector3 = corners[0]
			var out_of: Vector3 = -(pane[1] as Vector3)
			var clockwise := (corners[i + 1] - p0).cross(corners[i] - p0).dot(out_of) > 0.0
			_solid.append_array([p0, corners[i], corners[i + 1]] if clockwise else [p0, corners[i + 1], corners[i]])

	# Thin smooth cylindrical struts along every glass seam + fine cross mullions.
	for edge: Array in V2Room.nose_edges():
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		var oa := a + (a - inside).normalized() * 0.135
		var ob := b + (b - inside).normalized() * 0.135
		_rod(oa, ob, 0.052, "trim", 10)
	# Extra subtle center-line canopy rib and mid-height cross bars like v2hero.jpg.
	var r0_top := Vector3(0, nose.rings[0].points[2][1] + GLASS, nose.rings[0].z)
	var r1_top := Vector3(0, nose.rings[1].points[2][1] + GLASS, nose.rings[1].z)
	var r2_top := Vector3(0, nose.rings[2].points[2][1] + GLASS, nose.rings[2].z)
	var r2_sill := Vector3(0, sill + 0.02, nose.rings[2].z - 0.12)
	_rod(r0_top + Vector3(0, 0.06, 0), r1_top + Vector3(0, 0.06, 0), 0.042, "trim", 10)
	_rod(r1_top + Vector3(0, 0.06, 0), r2_top + Vector3(0, 0.05, -0.05), 0.042, "trim", 10)
	_rod(r2_top + Vector3(0, 0.05, -0.05), r2_sill, 0.042, "trim", 10)
	for side: float in [-1.0, 1.0]:
		var p0 := Vector3(side * (nose.rings[0].points[1][0] + GLASS), nose.rings[0].points[1][1], nose.rings[0].z)
		var p1 := Vector3(side * (nose.rings[1].points[1][0] + GLASS), nose.rings[1].points[1][1], nose.rings[1].z)
		var p2 := Vector3(side * (nose.rings[2].points[1][0] + GLASS), nose.rings[2].points[1][1], nose.rings[2].z)
		var p0m := p0.lerp(Vector3(side * (nose.rings[0].points[0][0] + GLASS), sill, nose.rings[0].z), 0.5)
		var p1m := p1.lerp(Vector3(side * (nose.rings[1].points[0][0] + GLASS), sill, nose.rings[1].z), 0.5)
		var p2m := p2.lerp(Vector3(side * (nose.rings[2].points[0][0] + GLASS), sill, nose.rings[2].z), 0.5)
		_rod(p0m + Vector3(side * 0.04, 0, 0), p1m + Vector3(side * 0.04, 0, 0), 0.032, "trim", 8)
		_rod(p1m + Vector3(side * 0.04, 0, 0), p2m + Vector3(side * 0.04, 0, -0.03), 0.032, "trim", 8)

	# Heavy bolted cockpit collar frame.
	var ring_pts: Array[Vector3] = []
	for p in glass:
		ring_pts.append(Vector3(p.x + 0.12, p.y + 0.08, z - 0.12))
	for i in range(glass.size() - 1, -1, -1):
		ring_pts.append(Vector3(-glass[i].x - 0.12, glass[i].y + 0.08, z - 0.12))
	for i in ring_pts.size() - 1:
		_bar(ring_pts[i], ring_pts[i + 1], 0.36, "trim")
		for t: float in [0.18, 0.5, 0.82]:
			_box("bare", Vector3(0.09, 0.09, 0.05), Transform3D(Basis.IDENTITY, ring_pts[i].lerp(ring_pts[i + 1], t) + Vector3(0, 0, -0.20)))

	# Curved red (accent) visor hood hugging the top of the canopy seamlessly with a dark front lip!
	var top_w: float = glass[2].x
	var top_y: float = glass[2].y
	var mid_w: float = glass[1].x
	var mid_y: float = glass[1].y
	var hood_back: Array[Vector3] = []
	var hood_mid: Array[Vector3] = []
	var hood_front: Array[Vector3] = []
	var hood_under: Array[Vector3] = []
	const HOOD_SEG := 10
	for i in HOOD_SEG + 1:
		var u := lerpf(-1.0, 1.0, float(i) / HOOD_SEG)
		var au := absf(u)
		# Follow exact canopy arch from starboard corner (mid_w, mid_y) across top crown (top_w, top_y) to port corner.
		var fx: float
		var fy: float
		if au <= 0.65:
			var t := au / 0.65
			fx = signf(u) * lerpf(0.0, top_w + 0.18, t)
			fy = lerpf(top_y + 0.28, top_y + 0.12, t * t)
		else:
			var t := (au - 0.65) / 0.35
			fx = signf(u) * lerpf(top_w + 0.18, mid_w + 0.18, t)
			fy = lerpf(top_y + 0.12, mid_y + 0.30, t)
		var reach := lerpf(0.95, 0.22, au * au)
		var bx := fx * 1.03
		var by := _skin_y(z + 0.65, minf(absf(bx), station(z + 0.65)[0] * 0.98), true) + 0.04
		hood_back.append(Vector3(bx, maxf(by, fy + 0.05), z + 0.65))
		hood_mid.append(Vector3(fx, fy + 0.16, z - 0.15))
		hood_front.append(Vector3(fx * 0.97, fy - 0.06, z - 0.15 - reach))
		hood_under.append(Vector3(fx * 0.94, fy - 0.20, z - 0.10 - reach * 0.85))
	for i in HOOD_SEG:
		var u_mid := lerpf(-1.0, 1.0, (i + 0.5) / HOOD_SEG)
		var n_up := Vector3(u_mid * 0.5, 0.88, -0.22).normalized()
		_quad(PackedVector3Array([hood_back[i], hood_back[i + 1], hood_mid[i + 1], hood_mid[i]]), n_up, "accent", PackedVector2Array(), true)
		_quad(PackedVector3Array([hood_mid[i], hood_mid[i + 1], hood_front[i + 1], hood_front[i]]), n_up, "accent", PackedVector2Array(), true)
		_quad(PackedVector3Array([hood_front[i], hood_front[i + 1], hood_under[i + 1], hood_under[i]]), Vector3.FORWARD, "trim", PackedVector2Array(), true)
		_quad(PackedVector3Array([hood_under[i], hood_under[i + 1], hood_mid[i + 1] - Vector3(0, 0.24, 0), hood_mid[i] - Vector3(0, 0.24, 0)]), Vector3.DOWN, "dark", PackedVector2Array(), false)
		_rod(hood_front[i], hood_front[i + 1], 0.065, "trim", 8)
	for end_i: int in [0, HOOD_SEG]:
		var out_x := Vector3(-1 if end_i == 0 else 1, 0, 0)
		_quad(PackedVector3Array([hood_back[end_i], hood_mid[end_i], hood_front[end_i], hood_under[end_i]]), out_x, "accent", PackedVector2Array(), false)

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


# --- Gun pods & caged twin-barrel blisters -------------------------------------------------

## Smooth, rounded 32-sided aerodynamic fairing pods on both sides (clear of interior gun rooms).
func _pods() -> void:
	var z := GUN_MOUNT.z
	const STEPS: Array[Vector2] = [
		Vector2(-5.45, 0.04), Vector2(-5.30, 0.52), Vector2(-4.95, 1.05), Vector2(-4.35, 1.58),
		Vector2(-3.55, 1.98), Vector2(-2.60, POD_R), Vector2(-1.40, POD_R), Vector2(0.0, POD_R),
		Vector2(1.40, POD_R), Vector2(2.40, POD_R), Vector2(3.10, 1.94), Vector2(3.75, 1.48),
		Vector2(4.20, 0.92), Vector2(4.45, 0.36), Vector2(4.55, 0.04),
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
				var turn := lerpf(-1.72, 1.72, float(k) / SIDES)
				var ct := cos(turn)
				var st := sin(turn)
				ring.append(Vector3(side * (POD_X + ct * step.y), GUN_MOUNT.y + st * step.y, z + step.x))
				rns.append(Vector3(side * ct, st, slope).normalized())
			rings.append(ring)
			ring_ns.append(rns)
		for i in rings.size() - 1:
			var col: Color = paint.low if (i < 4 or i > 9) else (paint.trim if i == 4 or i == 9 else paint.low.lightened(0.04))
			for k in SIDES:
				var p00 := rings[i][k]
				var p10 := rings[i][k + 1]
				var p11 := rings[i + 1][k + 1]
				var p01 := rings[i + 1][k]
				var n00 := ring_ns[i][k]
				var n10 := ring_ns[i][k + 1]
				var n11 := ring_ns[i + 1][k + 1]
				var n01 := ring_ns[i + 1][k]
				var avg := (n00 + n10 + n11 + n01).normalized()
				_tri_smooth(p00, p10, p11, n00, n10, n11, avg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, true)
				_tri_smooth(p00, p11, p01, n00, n11, n01, avg, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, true)
		# Seam rivet bands fore and aft of the turret collar.
		for seam: float in [-2.45, 2.35]:
			for k in 17:
				var turn := lerpf(-1.35, 1.35, float(k) / 16.0)
				_box("bare", Vector3.ONE * 0.08, Transform3D(Basis.IDENTITY,
					Vector3(side * (POD_X + cos(turn) * (POD_R + 0.02)), GUN_MOUNT.y + sin(turn) * (POD_R + 0.02), z + seam)))
		# Smooth cylindrical collar neck out to POD_FACE.
		var out := Basis(Vector3(0, 0, -side), Vector3.UP, Vector3(side, 0, 0))
		_smooth_cylinder("low", 1.76, 1.72, POD_FACE - 11.88, 32, Transform3D(out, Vector3(side * 11.88, GUN_MOUNT.y, z)), true)


## Orange bolted turret ring, caged domed glass blister, internal turret housing, and twin barrels.
func _guns() -> void:
	for side: float in [-1.0, 1.0]:
		var out := Basis(Vector3(0, 0, -side), Vector3.UP, Vector3(side, 0, 0))
		var at := Transform3D(out, Vector3(side * GUN_MOUNT.x, GUN_MOUNT.y, GUN_MOUNT.z))
		# Heavy bolted orange (accent) ring (32-sided smooth).
		_smooth_ring("accent", 1.30, 1.76, 0.34, 32, at, true)
		_smooth_ring("trim", 1.24, 1.33, 0.38, 32, at, false)
		for i in 18:
			var turn := (i + 0.5) * TAU / 18.0
			_box("dark", Vector3(0.10, 0.10, 0.08), at * Transform3D(Basis(Vector3.BACK, turn), Vector3(cos(turn) * 1.54, sin(turn) * 1.54, 0.35)))

		# Recessed dark turret interior backing (strictly outside x=12.1, clear of gun rooms' 11.25).
		_disc("dark", 1.28, 28, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.18)))
		# Turret breech cradle visible inside the glass blister.
		_smooth_cylinder("trim", 0.72, 0.62, 0.45, 20, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.12)), false)
		_box("low", Vector3(0.92, 0.52, 0.55), at * Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0.22)))
		_smooth_cylinder("bare", 0.36, 0.30, 0.35, 16, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.42)), false)

		# Smooth domed glass blister hemisphere (24 x 7).
		const B_RAD := 1.24
		const B_DEPTH := 0.88
		const B_SIDES := 24
		const B_RINGS := 7
		for r in B_RINGS:
			var t0 := float(r) / B_RINGS * (PI * 0.48)
			var t1 := float(r + 1) / B_RINGS * (PI * 0.48)
			var r0 := cos(t0) * B_RAD; var z0 := sin(t0) * B_DEPTH + 0.20
			var r1 := cos(t1) * B_RAD; var z1 := sin(t1) * B_DEPTH + 0.20
			for k in B_SIDES:
				var a0 := k * TAU / B_SIDES
				var a1 := (k + 1) * TAU / B_SIDES
				var p00 := at * Vector3(cos(a0) * r0, sin(a0) * r0, z0)
				var p10 := at * Vector3(cos(a1) * r0, sin(a1) * r0, z0)
				var p11 := at * Vector3(cos(a1) * r1, sin(a1) * r1, z1)
				var p01 := at * Vector3(cos(a0) * r1, sin(a0) * r1, z1)
				var n00 := (at.basis * Vector3(cos(a0) * cos(t0), sin(a0) * cos(t0), sin(t0))).normalized()
				var n10 := (at.basis * Vector3(cos(a1) * cos(t0), sin(a1) * cos(t0), sin(t0))).normalized()
				var n11 := (at.basis * Vector3(cos(a1) * cos(t1), sin(a1) * cos(t1), sin(t1))).normalized()
				var n01 := (at.basis * Vector3(cos(a0) * cos(t1), sin(a0) * cos(t1), sin(t1))).normalized()
				var avg := (n00 + n10 + n11 + n01).normalized()
				_tri_smooth(p00, p10, p11, n00, n10, n11, avg, Color(0.28, 0.38, 0.44, 0.14), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, false, "glass")
				_tri_smooth(p00, p11, p01, n00, n11, n01, avg, Color(0.28, 0.38, 0.44, 0.14), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false, 0.0, false, "glass")

		# External metal cage over the glass blister: 8 meridian arches + 2 latitude hoops + hub!
		const C_RAD := 1.28
		const C_DEPTH := 0.92
		for m in 8:
			var a := m * TAU / 8.0
			var prev := at * Vector3(cos(a) * C_RAD, sin(a) * C_RAD, 0.20)
			for s in range(1, 6):
				var th := float(s) / 5.0 * (PI * 0.40)
				var cur := at * Vector3(cos(a) * cos(th) * C_RAD, sin(a) * cos(th) * C_RAD, sin(th) * C_DEPTH + 0.20)
				_rod(prev, cur, 0.036, "trim", 8)
				prev = cur
		for th_frac: float in [0.18, 0.36]:
			var th := th_frac * PI
			var hr := cos(th) * C_RAD
			var hz := sin(th) * C_DEPTH + 0.20
			for s in 24:
				var a0 := s * TAU / 24.0
				var a1 := (s + 1) * TAU / 24.0
				_rod(at * Vector3(cos(a0) * hr, sin(a0) * hr, hz), at * Vector3(cos(a1) * hr, sin(a1) * hr, hz), 0.034, "trim", 8)
		# Central turret gun mount collar.
		_smooth_ring("trim", 0.34, 0.46, 0.16, 20, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.98)), false)

		# Twin long gun barrels protruding from the blister!
		var gun_aim := at * Transform3D(Basis(Vector3.RIGHT, 0.08) * Basis(Vector3.UP, -0.06 * side), Vector3(0, 0, 0.55))
		for bx: float in [-0.23, 0.23]:
			var bp := gun_aim * Transform3D(Basis.IDENTITY, Vector3(bx, 0.0, 0.0))
			# Heavy breech sleeve.
			_smooth_cylinder("trim", 0.145, 0.135, 0.95, 16, bp, false)
			# Main barrel tube.
			_smooth_cylinder("dark", 0.095, 0.082, 2.35, 16, bp * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.92)), false)
			# Cooling jacket rings along barrel.
			for k in 5:
				_smooth_cylinder("bare", 0.125, 0.125, 0.075, 16, bp * Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.05 + k * 0.22)), false)
			# Flared muzzle brake & dark bore.
			_smooth_cylinder("trim", 0.085, 0.125, 0.24, 16, bp * Transform3D(Basis.IDENTITY, Vector3(0, 0, 3.22)), false)
			_disc("dark", 0.075, 14, bp * Transform3D(Basis.IDENTITY, Vector3(0, 0, 3.465)))
		# Twin-barrel bridge clamp.
		_box("trim", Vector3(0.56, 0.16, 0.14), gun_aim * Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.38)))
		_box("trim", Vector3(0.52, 0.12, 0.10), gun_aim * Transform3D(Basis.IDENTITY, Vector3(0, 0, 2.45)))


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


## Heavy eight-sided window frames with recessed glowing panes and cross bars,
## always read dynamically from the rooms' `windows` arrays.
func _windows() -> void:
	var world := _world()
	if world == null or not world.has_node("Rooms"):
		return
	const CABIN_TINTS: Array[String] = ["rose", "cool", "warm"]
	var cabin_i := 0
	for room: Node in world.get_node("Rooms").get_children():
		if not ("windows" in room):
			continue
		var is_mess: bool = room.room == "mess"
		for window: Dictionary in room.windows:
			var side := signf(window.x)
			var y: float = V2Layout.floor_y(room.room) + (window.sill + window.top) / 2.0
			var at := _on_side(side, window.z, y)
			var size := Vector2(window.width, window.top - window.sill + 0.12)
			var glow := "warm" if is_mess else CABIN_TINTS[cabin_i % CABIN_TINTS.size()]
			if not is_mess:
				cabin_i += 1
			# Heavy chamfered outer octagon housing.
			_beveled_octagon_frame("trim", size + Vector2.ONE * 0.40, size + Vector2.ONE * 0.04, 0.34, 0.24, 0.18, at)
			# Dark recessed inner liner.
			_plate("dark", _octagon(size + Vector2.ONE * 0.06, 0.25), 0.13, at)
			# Lit pane recessed inside the frame (warm amber / teal, controlled brightness so bars read!).
			_plate(glow, _octagon(size - Vector2.ONE * 0.04, 0.22), 0.155, at, "win_glow")
			# Cross-bar mullions: sleek vertical divider on mess windows, horizontal bar on cabins (like v2hero.jpg).
			if is_mess:
				_box("trim", Vector3(0.065, size.y - 0.02, 0.055), at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.185)))
			else:
				_box("trim", Vector3(size.x - 0.02, 0.085, 0.065), at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.19)))
			# Perimeter bolts on the frame corners.
			for bx: float in [-1.0, 1.0]:
				for by: float in [-1.0, 1.0]:
					_box("dark", Vector3(0.075, 0.075, 0.045), at * Transform3D(Basis.IDENTITY, Vector3(bx * (size.x * 0.44), by * (size.y * 0.56), 0.19)))
					_box("dark", Vector3(0.075, 0.075, 0.045), at * Transform3D(Basis.IDENTITY, Vector3(bx * (size.x * 0.56), by * (size.y * 0.36), 0.19)))


## Hollow 8-sided beveled frame standing `high` proud of `place` (so the glass recesses inside!).
func _beveled_octagon_frame(role: String, outer_sz: Vector2, inner_sz: Vector2, outer_cut: float, inner_cut: float, high: float, place: Transform3D) -> void:
	var outer := _octagon(outer_sz, outer_cut)
	var mid := _octagon(outer_sz - Vector2.ONE * 0.08, outer_cut - 0.03)
	var inner := _octagon(inner_sz, inner_cut)
	var count := outer.size()
	for i in count:
		var j := (i + 1) % count
		var edge_n := Vector3(outer[i].x + outer[j].x, outer[i].y + outer[j].y, 0).normalized()
		# Outer skirt from hull up to bevel shoulder.
		_quad(PackedVector3Array([
			place * Vector3(outer[i].x, outer[i].y, -0.06), place * Vector3(outer[j].x, outer[j].y, -0.06),
			place * Vector3(outer[j].x, outer[j].y, high * 0.72), place * Vector3(outer[i].x, outer[i].y, high * 0.72)
		]), place.basis * edge_n, role)
		# Outer chamfered bevel up to front face.
		_quad(PackedVector3Array([
			place * Vector3(outer[i].x, outer[i].y, high * 0.72), place * Vector3(outer[j].x, outer[j].y, high * 0.72),
			place * Vector3(mid[j].x, mid[j].y, high), place * Vector3(mid[i].x, mid[i].y, high)
		]), place.basis * (edge_n + Vector3.BACK).normalized(), role)
		# Front face ring.
		_quad(PackedVector3Array([
			place * Vector3(mid[i].x, mid[i].y, high), place * Vector3(mid[j].x, mid[j].y, high),
			place * Vector3(inner[j].x, inner[j].y, high), place * Vector3(inner[i].x, inner[i].y, high)
		]), place.basis.z, role)
		# Recessed inner bevel going down to the dark liner.
		_quad(PackedVector3Array([
			place * Vector3(inner[i].x, inner[i].y, high), place * Vector3(inner[j].x, inner[j].y, high),
			place * Vector3(inner[j].x, inner[j].y, 0.11), place * Vector3(inner[i].x, inner[i].y, 0.11)
		]), place.basis * (-edge_n), "dark")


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
		for hz: float in [-10.4, -6.2, 0.4, 5.8, 10.2, 23.4]:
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

func _add_backdrop() -> void:
	var backdrop := Node3D.new()
	backdrop.name = "SpaceBackdrop"
	add_child(backdrop)

	# 1) Full-sky starfield sphere (layer 2, fog_disabled, varied sizes & temperatures).
	var star_sphere := SphereMesh.new()
	star_sphere.radius = 480.0
	star_sphere.height = 960.0
	star_sphere.radial_segments = 32
	star_sphere.rings = 16
	var star_mat := ShaderMaterial.new()
	star_mat.shader = _get_stars_shader()
	var stars := MeshInstance3D.new()
	stars.name = "Stars"
	stars.mesh = star_sphere
	stars.material_override = star_mat
	stars.layers = EXTERIOR_LAYER
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backdrop.add_child(stars)

	# 2) Giant banded gas giant: asymmetrically framing bow-left in out-hero & ExteriorView
	#    (like v2hero.jpg) with dark moody bands and night side so the ship pops cleanly!
	var planet_sphere := SphereMesh.new()
	planet_sphere.radius = 98.0
	planet_sphere.height = 196.0
	planet_sphere.radial_segments = 64
	planet_sphere.rings = 32
	var planet_mat := ShaderMaterial.new()
	planet_mat.shader = _get_planet_shader()
	var planet := MeshInstance3D.new()
	planet.name = "GasGiant"
	planet.mesh = planet_sphere
	planet.material_override = planet_mat
	planet.position = Vector3(198.0, -8.0, 128.0)
	planet.rotation_degrees = Vector3(16.0, 22.0, -26.0)
	planet.layers = EXTERIOR_LAYER
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backdrop.add_child(planet)

	# 3) A few small drifting asteroid rocks near the bow-left silhouette (only visible near bow in out-hero).
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#3a3026")
	rock_mat.roughness = 0.94
	rock_mat.disable_fog = true
	var rock_specs: Array = [
		[Vector3(10.0, 7.2, -31.5), Vector3(0.45, 0.34, 0.38), Vector3(0.3, 0.7, 0.2)],
		[Vector3(18.0, 11.4, -38.0), Vector3(0.60, 0.44, 0.50), Vector3(0.8, 0.2, 0.5)],
	]
	for idx in rock_specs.size():
		var spec: Array = rock_specs[idx]
		var rock := MeshInstance3D.new()
		rock.name = "Rock%d" % idx
		rock.mesh = _rock_mesh(idx * 37 + 11)
		rock.material_override = rock_mat
		rock.position = spec[0]
		rock.scale = spec[1]
		rock.rotation = spec[2]
		rock.layers = EXTERIOR_LAYER
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		backdrop.add_child(rock)


static func _rock_mesh(seed_val: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 6
	var arrays := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v := verts[i]
		var n := 0.78 + 0.38 * sin(v.x * 3.1 + seed_val) * cos(v.y * 2.7 - seed_val) + 0.18 * sin(v.z * 5.3)
		verts[i] = v * n
	arrays[Mesh.ARRAY_VERTEX] = verts
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in idx:
		st.add_vertex(verts[i])
	st.generate_normals()
	return st.commit()


static func _get_stars_shader() -> Shader:
	if _stars_shader == null:
		_stars_shader = Shader.new()
		_stars_shader.code = """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;

varying vec3 dir;

float hash3(vec3 p) {
	p = fract(p * vec3(443.8975, 397.2973, 491.1871));
	p += dot(p, p.yxz + 19.19);
	return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p) {
	p = fract(p * vec3(443.8975, 397.2973, 491.1871));
	p += dot(p, p.yxz + 19.19);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float star_layer(vec3 d, float scale, float density, float size_scale, out vec3 tint) {
	vec3 p = d * scale;
	vec3 id = floor(p);
	vec3 f = fract(p) - 0.5;
	float h = hash3(id);
	tint = vec3(1.0);
	if (h < density) {
		return 0.0;
	}
	vec3 rnd = hash33(id + 7.3);
	vec3 off = (rnd - 0.5) * 0.65;
	float dist = length(f - off);
	float bright = smoothstep(density, 1.0, h);
	float radius = mix(0.035, 0.105, bright) * size_scale;
	float core = smoothstep(radius, radius * 0.15, dist);
	float halo = smoothstep(radius * 2.4, 0.0, dist) * 0.25 * bright;
	tint = mix(vec3(0.76, 0.86, 1.0), vec3(1.0, 0.90, 0.72), rnd.x);
	return (core + halo) * mix(0.45, 1.65, bright);
}

void vertex() {
	dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(dir);
	vec3 t1, t2, t3;
	float s1 = star_layer(d, 58.0, 0.982, 1.05, t1);
	float s2 = star_layer(d + 1.37, 115.0, 0.984, 0.95, t2);
	float s3 = star_layer(d - 2.19, 210.0, 0.986, 0.85, t3);
	vec3 col = t1 * s1 + t2 * s2 * 0.72 + t3 * s3 * 0.45;
	// Very faint deep space backdrop so pure black never clips cleanly.
	ALBEDO = col + vec3(0.002, 0.003, 0.005);
}
"""
	return _stars_shader


static func _get_planet_shader() -> Shader:
	if _planet_shader == null:
		_planet_shader = Shader.new()
		_planet_shader.code = """
shader_type spatial;
render_mode unshaded, fog_disabled;

varying vec3 obj_n;
varying vec3 world_n;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i + vec3(0,0,0)), hash(i + vec3(1,0,0)), f.x),
		    mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x),
		    mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.05 + vec3(13.1, 7.7, 5.3);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	obj_n = normalize(NORMAL);
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(obj_n);
	vec3 wn = normalize(world_n);
	// Bold, moody, high-contrast swirling gas giant bands matching v2hero.jpg (linear RGB!).
	float swirl1 = fbm(vec3(n.x * 2.4, n.y * 7.5, n.z * 2.4));
	float swirl2 = fbm(vec3(n.x * 5.6 + 3.1, n.y * 14.0, n.z * 5.6));
	float lat = n.y * 8.5 + (swirl1 - 0.5) * 2.2 + (swirl2 - 0.5) * 0.65;
	float z1 = 0.5 + 0.5 * sin(lat * 2.6);
	float z2 = 0.5 + 0.5 * cos(lat * 5.4 + swirl1 * 3.0);
	float z3 = smoothstep(0.38, 0.72, 0.5 + 0.5 * sin(lat * 1.4 - 0.8));

	// Darker moody linear-space palette so the ship pops cleanly in front of the planet!
	vec3 dark_belt = vec3(0.008, 0.010, 0.009);
	vec3 olive_band = vec3(0.025, 0.030, 0.022);
	vec3 warm_ochre = vec3(0.095, 0.062, 0.028);
	vec3 pale_cream = vec3(0.155, 0.115, 0.062);

	vec3 band = mix(dark_belt, olive_band, z1);
	band = mix(band, warm_ochre, z2 * (0.45 + 0.55 * z3));
	band = mix(band, pale_cream, smoothstep(0.60, 0.92, z1 * z2) * 0.72);
	band = mix(band, vec3(0.014, 0.024, 0.026), smoothstep(0.05, 0.75, -n.y) * 0.58);

	// Dramatic crescent lighting with a deep dark night side across the aft/lower limb!
	vec3 sun_dir = normalize(vec3(-0.74, 0.56, -0.37));
	float ndl = dot(wn, sun_dir);
	float lit = smoothstep(0.08, 0.76, ndl);
	float rim = pow(clamp(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 0.0, 1.0), 3.0);
	vec3 atmo = vec3(0.055, 0.062, 0.048) * rim * (0.06 + 0.94 * lit);
	ALBEDO = band * (0.006 + 0.994 * lit) + atmo * 0.45;
}
"""
	return _planet_shader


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
			_win_shader.code = """
shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec3 lit_col;
varying vec3 pos_at;
void vertex() {
	pos_at = VERTEX;
	lit_col = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}
void fragment() {
	// Cozy interior depth: subtly warmer & brighter toward the sill, softer toward the lintel!
	float v = clamp((pos_at.y - 4.4) / 1.3, 0.0, 1.0);
	float depth = mix(1.06, 0.72, v);
	ALBEDO = lit_col * depth;
}
"""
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
