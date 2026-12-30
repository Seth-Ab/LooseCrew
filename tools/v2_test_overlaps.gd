extends SceneTree
## Checks the Jerry-Rig v2 for coplanar overlapping triangles that cause Z-fighting:
##   1. Around every doorway of the ship (shut, half-open and open), across all drawn meshes
##      (both rooms' dressing, shells, V2Door leaves and posts, signs, deck plates, sills).
##   2. Across every finished room (every room whose is_dressed() is true).
## tools/v2_test.sh runs it in parts at once: `--no-rooms` for the doorways, and `--part=I/N` for
## every Nth finished room from the Ith, without the doorways. `--room=NAME,...` checks only those
## rooms and the doorways into them, for whoever builds one. With none of these it checks everything.
##
## A pair of drawn triangles is reported when they face the same way (dot > 0.995), lie within
## PLANE_TOL (2 mm) of the same plane, overlap by more than AREA_MIN (1 cm^2), and at least one
## point in the overlap is visible from playable air without another drawn surface blocking it.

const SHIP := "res://scenes/ship/jerry_rig_v2.tscn"
const PLANE_TOL := 0.002  # 2 mm
const AREA_MIN := 0.0001  # 1 cm^2
const NORMAL_DOT := 0.995
const NORMAL_QUANT := 40.0
const PLANE_BIN := 0.004
const GRID_CELL := 2.0

var _layout: Script = load("res://scripts/ship/v2/v2_layout.gd")
var _ship: Node3D
var _space: PhysicsDirectSpaceState3D
var _non_shell_rids: Array[RID] = []
var _failures := 0
var _report_all := false
## Only triangles in one of these are looked at, or all of them if it's empty. The whole ship
## takes several GB and the parts of this check run at the same time, so finished rooms are
## gathered one at a time.
var _near: Array[AABB] = []


class Tri:
	var a: Vector3
	var b: Vector3
	var c: Vector3
	var center: Vector3
	var n: Vector3
	var d: float
	var lo: Vector3
	var hi: Vector3
	var aabb: AABB
	var mesh_name: String
	var surface: int
	var color: String


class OccCache:
	var tris: Array[Tri]
	var mesh: TriangleMesh
	var built := false

	func _init(source: Array[Tri]) -> void:
		tris = source

	func get_mesh() -> TriangleMesh:
		if not built:
			built = true
			mesh = TriangleMesh.new()
			if not tris.is_empty():
				var faces := PackedVector3Array()
				faces.resize(tris.size() * 3)
				for i in tris.size():
					var t := tris[i]
					faces[i * 3] = t.a
					faces[i * 3 + 1] = t.b
					faces[i * 3 + 2] = t.c
				mesh.create_from_faces(faces)
		return mesh


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_report_all = "--all" in args
	var skip_rooms := "--no-rooms" in args
	var part := Vector2i(0, 1)
	var skip_doors := false
	var only := PackedStringArray()
	for arg in args:
		if arg.begins_with("--room="):
			only = arg.trim_prefix("--room=").split(",")
			_report_all = true
		if arg.begins_with("--part="):
			var split := arg.trim_prefix("--part=").split("/")
			part = Vector2i(int(split[0]), int(split[1]))
			skip_doors = true
	var start_ms := Time.get_ticks_msec()
	_ship = load(SHIP).instantiate()
	# Only the inside is looked at, and the closed hull would answer every point query.
	_ship.get_node("Exterior").free()
	root.add_child(_ship)
	for i in 3:
		await physics_frame
	_space = root.world_3d.direct_space_state
	for body: CollisionObject3D in _ship.find_children("*", "StaticBody3D", true, false):
		if not (body.name == "Solids" and body.get_parent() != null and body.get_parent().name == "Shell"):
			_non_shell_rids.append(body.get_rid())

	var doors_node: Node3D = _ship.get_node("Doors")
	var static_tris: Array[Tri] = []
	var door_leaf_nodes := {}
	for door: Node3D in doors_node.doors:
		for leaf: Node3D in door._leaves:
			door_leaf_nodes[leaf] = true
	var doors: Array = [] if skip_doors else _layout.data.doors.filter(func(door: Dictionary) -> bool:
		return only.is_empty() or door.from in only or door.to in only)
	if skip_rooms or not only.is_empty():
		for door: Dictionary in doors:
			var reach: float = door.width + 1.1
			_near.append(AABB(Vector3(door.x - reach, _layout.floor_y(door.from) - 1.0, door.z - reach), Vector3(2.0 * reach, 6.0, 2.0 * reach)))
	if not doors.is_empty():
		_collect_tris(_ship, static_tris, door_leaf_nodes)
	var grid := _build_grid(static_tris)

	# Precompute per-doorway static triangles and lazy occluders once across all 3 door states.
	var door_data: Array[Dictionary] = []
	var empty_occ := OccCache.new([])
	var static_hits := 0
	for door: Dictionary in doors:
		var floor_y: float = _layout.floor_y(door.from)
		var ceil_y: float = minf(_layout.ceiling_y(door.from, door.z), _layout.ceiling_y(door.to, door.z))
		var top_y: float = minf(floor_y + door.height + 0.65, ceil_y - 0.02)
		var across := _is_across(door)
		var has_door: bool = door.closes != "never"
		# Frame/opening zone: covers opening, frame, collar, lining, soot, sign, posts, sill.
		var frame_w: float = door.width / 2.0 + (0.28 if has_door else 0.04)
		var frame_d := 0.26
		var frame_top: float = top_y if has_door else minf(floor_y + 2.4, top_y)
		var frame_box := AABB(
			Vector3(door.x - (frame_w if across else frame_d), floor_y - 0.04, door.z - (frame_d if across else frame_w)),
			Vector3(2.0 * (frame_w if across else frame_d), frame_top - (floor_y - 0.04), 2.0 * (frame_d if across else frame_w))
		)
		var boxes: Array[AABB] = [frame_box]
		var query_box := frame_box
		if has_door:
			# Wall pocket zone: covers sliding leaves inside the wall when half-open or open.
			var pocket_w: float = door.width + 0.08
			var pocket_d := 0.155
			var pocket_top: float = minf(floor_y + door.height + 0.06, ceil_y - 0.02)
			var pocket_box := AABB(
				Vector3(door.x - (pocket_w if across else pocket_d), floor_y - 0.04, door.z - (pocket_d if across else pocket_w)),
				Vector3(2.0 * (pocket_w if across else pocket_d), pocket_top - (floor_y - 0.04), 2.0 * (pocket_d if across else pocket_w))
			)
			boxes.append(pocket_box)
			query_box = query_box.merge(pocket_box)
		var occ_box := query_box.grow(0.9)
		var occ_tris: Array[Tri] = []
		_query_grid(static_tris, grid, occ_box, occ_tris)
		var local: Array[Tri] = []
		for t in occ_tris:
			for b in boxes:
				if b.intersects(t.aabb):
					local.append(t)
					break
		var occ := OccCache.new(occ_tris)
		door_data.append({
			"door": door,
			"boxes": boxes,
			"query_box": query_box,
			"local": local,
			"occ": occ,
		})
		# Static-vs-static geometry doesn't move across door states; check once without leaf occlusion.
		var title := "%s>%s (static) at (%.2f,%.2f)" % [door.from, door.to, door.x, door.z]
		static_hits += _find_overlaps(local, occ, empty_occ, boxes, title)

	print("  indexed %d static triangles for %d doorways (%.1f s)" % [static_tris.size(), door_data.size(), (Time.get_ticks_msec() - start_ms) / 1000.0])
	print("  doorways (static): %d overlapping triangle groups (%.1f s)" % [static_hits, (Time.get_ticks_msec() - start_ms) / 1000.0])

	for state_name: String in ([] if skip_doors else ["shut", "half", "open"]):
		var openness := 0.0 if state_name == "shut" else (0.5 if state_name == "half" else 1.0)
		for door: Node3D in doors_node.doors:
			door.open = openness > 0.0
			door.openness = openness
			door._was = openness
			door._place_solids()
			door._draw(openness)
		await physics_frame
		var leaf_tris: Array[Tri] = []
		for door: Node3D in doors_node.doors:
			for leaf: Node3D in door._leaves:
				_collect_tris(leaf, leaf_tris, {})
		var leaf_grid := _build_grid(leaf_tris)
		var state_hits := 0
		for entry in door_data:
			var local_leaves: Array[Tri] = []
			_query_grid(leaf_tris, leaf_grid, entry.query_box, local_leaves)
			if local_leaves.is_empty():
				continue
			var door: Dictionary = entry.door
			var local_static: Array[Tri] = entry.local
			var combined: Array[Tri] = local_static + local_leaves
			var leaf_occ := OccCache.new(local_leaves)
			var title := "%s>%s (%s) at (%.2f,%.2f)" % [door.from, door.to, state_name, door.x, door.z]
			state_hits += _find_overlaps(combined, entry.occ, leaf_occ, entry.boxes, title, local_static.size())
		print("  doorways (%s): %d overlapping triangle groups (%.1f s)" % [state_name, state_hits, (Time.get_ticks_msec() - start_ms) / 1000.0])

	var checked_doors := door_data.size()
	door_data.clear()
	static_tris.clear()
	grid.clear()
	var checked_rooms := 0
	var dressed := 0
	if not skip_rooms:
		for door: Node3D in doors_node.doors:
			door.jump(false)
		await physics_frame
		for node: Node3D in _ship.get_node("Rooms").get_children():
			if not node.is_dressed() or not (only.is_empty() or node.room in only):
				continue
			dressed += 1
			if (dressed - 1) % part.y != part.x:
				continue
			checked_rooms += 1
			_near = [_room_box(node).grow(0.8)]
			var room_tris: Array[Tri] = []
			_collect_tris(_ship, room_tris, door_leaf_nodes)
			var leaf_tris: Array[Tri] = []
			for door: Node3D in doors_node.doors:
				for leaf: Node3D in door._leaves:
					_collect_tris(leaf, leaf_tris, {})
			var hits := _check_room(node, room_tris, _build_grid(room_tris), leaf_tris, _build_grid(leaf_tris))
			print("  room %s: %d overlapping triangle groups (%.1f s)" % [node.room, hits, (Time.get_ticks_msec() - start_ms) / 1000.0])

	var elapsed := (Time.get_ticks_msec() - start_ms) / 1000.0
	if _failures == 0:
		print("PASS: no visible coplanar triangle overlaps in %d doorways (shut/half/open) and %d finished rooms (%.1f s)" % [checked_doors, checked_rooms, elapsed])
	else:
		print("FAIL: %d coplanar overlap issues found (%.1f s)" % [_failures, elapsed])
	quit(1 if _failures else 0)


func _collect_tris(node: Node, out: Array[Tri], skip_nodes: Dictionary) -> void:
	if skip_nodes.has(node):
		return
	if node is Node3D and not node.visible:
		return
	if node is MeshInstance3D and node.mesh != null:
		if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			var label := String(_ship.get_path_to(node))
			var xform: Transform3D = node.global_transform
			var whole: AABB = (xform * node.get_aabb()).grow(0.01)
			var near := _near.filter(func(box: AABB) -> bool: return box.intersects(whole))
			if near.is_empty() and not _near.is_empty():
				return _collect_children(node, out, skip_nodes)
			for s in node.mesh.get_surface_count():
				var mat: Material = node.mesh.surface_get_material(s)
				if mat is StandardMaterial3D and (mat as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					continue
				var arrays: Array = node.mesh.surface_get_arrays(s)
				if arrays.is_empty():
					continue
				var verts: PackedVector3Array = xform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
				var indices: Variant = arrays[Mesh.ARRAY_INDEX]
				var colors: Variant = arrays[Mesh.ARRAY_COLOR]
				var has_colors: bool = colors is PackedColorArray and (colors as PackedColorArray).size() == verts.size()
				var col_arr: PackedColorArray = colors if has_colors else PackedColorArray()
				if indices is PackedInt32Array and not indices.is_empty():
					var idx_arr: PackedInt32Array = indices
					for i in range(0, idx_arr.size(), 3):
						var i0 := idx_arr[i]
						_add_tri(out, verts[i0], verts[idx_arr[i + 1]], verts[idx_arr[i + 2]],
							label, s, col_arr[i0] if has_colors else Color.WHITE, near)
				else:
					for i in range(0, verts.size(), 3):
						_add_tri(out, verts[i], verts[i + 1], verts[i + 2],
							label, s, col_arr[i] if has_colors else Color.WHITE, near)
	_collect_children(node, out, skip_nodes)


func _collect_children(node: Node, out: Array[Tri], skip_nodes: Dictionary) -> void:
	for child in node.get_children():
		_collect_tris(child, out, skip_nodes)


func _add_tri(out: Array[Tri], a: Vector3, b: Vector3, c: Vector3, label: String, s: int, col: Color, near: Array) -> void:
	var cross := (c - a).cross(b - a)
	var area2 := cross.length()
	if area2 < 2.0 * AREA_MIN * 0.1:
		return
	if not near.is_empty():
		var bounds := AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.001)
		var is_near := false
		for box: AABB in near:
			if box.intersects(bounds):
				is_near = true
				break
		if not is_near:
			return
	var t := Tri.new()
	t.a = a
	t.b = b
	t.c = c
	t.center = (a + b + c) / 3.0
	t.n = cross / area2
	t.d = t.n.dot(a)
	t.lo = Vector3(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)), minf(a.z, minf(b.z, c.z)))
	t.hi = Vector3(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)), maxf(a.z, maxf(b.z, c.z)))
	t.aabb = AABB(t.lo, t.hi - t.lo)
	t.mesh_name = label
	t.surface = s
	t.color = col.to_html(false)
	out.append(t)


func _build_grid(tris: Array[Tri]) -> Dictionary:
	var grid := {}
	for i in tris.size():
		var t := tris[i]
		var x0 := floori(t.lo.x / GRID_CELL)
		var x1 := floori(t.hi.x / GRID_CELL)
		var z0 := floori(t.lo.z / GRID_CELL)
		var z1 := floori(t.hi.z / GRID_CELL)
		for gx in range(x0, x1 + 1):
			for gz in range(z0, z1 + 1):
				var key := Vector2i(gx, gz)
				if not grid.has(key):
					grid[key] = []
				grid[key].append(i)
	return grid


func _query_grid(tris: Array[Tri], grid: Dictionary, box: AABB, out: Array[Tri]) -> void:
	var seen := {}
	var x0 := floori(box.position.x / GRID_CELL)
	var x1 := floori(box.end.x / GRID_CELL)
	var z0 := floori(box.position.z / GRID_CELL)
	var z1 := floori(box.end.z / GRID_CELL)
	for gx in range(x0, x1 + 1):
		for gz in range(z0, z1 + 1):
			var key := Vector2i(gx, gz)
			if not grid.has(key):
				continue
			for idx: int in grid[key]:
				if seen.has(idx):
					continue
				seen[idx] = true
				var t := tris[idx]
				if box.intersects(t.aabb):
					out.append(t)


func _room_box(room_node: Node3D) -> AABB:
	var outline: PackedVector2Array = _layout.outline(room_node.room)
	var r := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		r = r.expand(p)
	var low: float = _layout.floor_y(room_node.room)
	var high: float = _layout.top_y(room_node.room)
	return AABB(Vector3(r.position.x - 0.16, low - 0.08, r.position.y - 0.16),
		Vector3(r.size.x + 0.32, high - low + 0.16, r.size.y + 0.32))


func _check_room(room_node: Node3D, static_tris: Array[Tri], grid: Dictionary, leaf_tris: Array[Tri], leaf_grid: Dictionary) -> int:
	var box := _room_box(room_node)
	var occ_box := box.grow(0.8)
	var occ_static: Array[Tri] = []
	_query_grid(static_tris, grid, occ_box, occ_static)
	var occ_leaves: Array[Tri] = []
	_query_grid(leaf_tris, leaf_grid, occ_box, occ_leaves)
	var local: Array[Tri] = []
	for t in occ_static:
		if box.intersects(t.aabb):
			local.append(t)
	for t in occ_leaves:
		if box.intersects(t.aabb):
			local.append(t)
	return _find_overlaps(local, OccCache.new(occ_static), OccCache.new(occ_leaves), [box], "room " + room_node.room)


func _find_overlaps(tris: Array[Tri], static_occ: OccCache, leaf_occ: OccCache, boxes: Array, context: String, min_pair_hi := 0) -> int:
	var buckets := {}
	for i in tris.size():
		var t := tris[i]
		var nk := Vector3i(roundi(t.n.x * NORMAL_QUANT), roundi(t.n.y * NORMAL_QUANT), roundi(t.n.z * NORMAL_QUANT))
		var db := floori(t.d / PLANE_BIN)
		var key := Vector4i(nk.x, nk.y, nk.z, db)
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(i)

	var axes := {}
	for key: Vector4i in buckets:
		var list: Array = buckets[key]
		var ax := absf(key.x)
		var ay := absf(key.y)
		var az := absf(key.z)
		var axis := 0 if ax <= ay and ax <= az else (1 if ay <= az else 2)
		axes[key] = axis
		if list.size() > 1:
			if axis == 0:
				list.sort_custom(func(ia: int, ib: int) -> bool: return tris[ia].lo.x < tris[ib].lo.x)
			elif axis == 1:
				list.sort_custom(func(ia: int, ib: int) -> bool: return tris[ia].lo.y < tris[ib].lo.y)
			else:
				list.sort_custom(func(ia: int, ib: int) -> bool: return tris[ia].lo.z < tris[ib].lo.z)

	const AABB_TOL := PLANE_TOL + 0.0005
	const PLANE_COARSE := PLANE_TOL + 0.003
	var reported := {}
	var count := 0
	for key: Vector4i in buckets:
		var list_a: Array = buckets[key]
		var axis: int = axes[key]
		for off: int in [0, 1]:
			var key_b := Vector4i(key.x, key.y, key.z, key.w + off)
			if not buckets.has(key_b):
				continue
			var list_b: Array = buckets[key_b]
			var b_start := 0
			for ia in list_a.size():
				var idx_a: int = list_a[ia]
				var ta := tris[idx_a]
				var a_lo := ta.lo
				var a_hi := ta.hi
				var a_min := a_lo[axis] - PLANE_TOL - 0.001
				var a_max := a_hi[axis] + PLANE_TOL + 0.001
				if off == 1:
					while b_start < list_b.size() and tris[list_b[b_start]].hi[axis] < a_min:
						b_start += 1
				var start_b := ia + 1 if off == 0 else b_start
				for ib in range(start_b, list_b.size()):
					var idx_b: int = list_b[ib]
					if min_pair_hi > 0 and idx_a < min_pair_hi and idx_b < min_pair_hi:
						continue
					var tb := tris[idx_b]
					var b_lo := tb.lo
					if b_lo[axis] > a_max:
						break
					var b_hi := tb.hi
					if a_hi.x + AABB_TOL < b_lo.x or b_hi.x + AABB_TOL < a_lo.x:
						continue
					if a_hi.y + AABB_TOL < b_lo.y or b_hi.y + AABB_TOL < a_lo.y:
						continue
					if a_hi.z + AABB_TOL < b_lo.z or b_hi.z + AABB_TOL < a_lo.z:
						continue
					if ta.n.dot(tb.n) < NORMAL_DOT:
						continue
					if absf(ta.n.dot(tb.center) - ta.d) > PLANE_COARSE:
						continue
					var res := _overlap_2d(ta, tb)
					if res.area < AREA_MIN or res.dist > PLANE_TOL:
						continue
					var in_box := false
					for b: AABB in boxes:
						if b.has_point(res.center):
							in_box = true
							break
					if not in_box:
						continue
					var ma := "%s[s%d:%s]" % [ta.mesh_name, ta.surface, ta.color]
					var mb := "%s[s%d:%s]" % [tb.mesh_name, tb.surface, tb.color]
					if ma > mb:
						var tmp := ma
						ma = mb
						mb = tmp
					var group_key := "%s | %s | n=%s d=%.2f" % [ma, mb, ta.n.snappedf(0.1), snappedf(ta.d, 0.02)]
					if reported.has(group_key):
						reported[group_key].area += res.area
						reported[group_key].pairs += 1
						continue
					# In a wall, that is. A finished room's own isn't drawn, and plates on a slope may
					# sit just behind its face, but what's one color there doesn't flicker.
					var harmless: bool = ta.color == tb.color or res.dist > 0.0018 or ta.mesh_name.ends_with("Shell")
					if not _is_visible(res.samples, ta.n, static_occ, leaf_occ, not harmless):
						continue
					reported[group_key] = {
						"ma": ma, "mb": mb, "area": res.area, "dist": res.dist,
						"at": res.center, "n": ta.n, "pairs": 1,
					}
					count += 1
	for gk in reported:
		var info: Dictionary = reported[gk]
		_failures += 1
		if _failures <= 150 or _report_all:
			print("FAIL: [%s] %s <-> %s | dist=%.2fmm area=%.1fcm2 (%d tris) at %s n=%s" % [
				context, info.ma, info.mb, info.dist * 1000.0, info.area * 10000.0, info.pairs,
				info.at.snappedf(0.005), info.n.snappedf(0.01)])
	return count


func _overlap_2d(ta: Tri, tb: Tri) -> Dictionary:
	var n := ta.n
	var u := (Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).cross(n).normalized()
	var v := n.cross(u)
	var origin := ta.a
	var rb := ta.b - origin
	var rc := ta.c - origin
	var a1 := Vector2(rb.dot(u), rb.dot(v))
	var a2 := Vector2(rc.dot(u), rc.dot(v))
	var ra0 := tb.a - origin
	var ra1 := tb.b - origin
	var ra2 := tb.c - origin
	var b0 := Vector2(ra0.dot(u), ra0.dot(v))
	var b1 := Vector2(ra1.dot(u), ra1.dot(v))
	var b2 := Vector2(ra2.dot(u), ra2.dot(v))
	# Fast 2D bounding-box reject before polygon clipping.
	if maxf(0.0, maxf(a1.x, a2.x)) < minf(b0.x, minf(b1.x, b2.x)) or maxf(b0.x, maxf(b1.x, b2.x)) < minf(0.0, minf(a1.x, a2.x)):
		return {"area": 0.0, "dist": INF, "center": Vector3.ZERO, "samples": []}
	if maxf(0.0, maxf(a1.y, a2.y)) < minf(b0.y, minf(b1.y, b2.y)) or maxf(b0.y, maxf(b1.y, b2.y)) < minf(0.0, minf(a1.y, a2.y)):
		return {"area": 0.0, "dist": INF, "center": Vector3.ZERO, "samples": []}
	var poly_a := PackedVector2Array([Vector2.ZERO, a1, a2])
	if _poly_signed_area(poly_a) < 0.0:
		poly_a.reverse()
	var poly_b := PackedVector2Array([b0, b1, b2])
	if _poly_signed_area(poly_b) < 0.0:
		poly_b.reverse()
	var clipped := _clip_convex(poly_b, poly_a)
	if clipped.size() < 3:
		return {"area": 0.0, "dist": INF, "center": Vector3.ZERO, "samples": []}
	var area := absf(_poly_signed_area(clipped))
	if area < AREA_MIN:
		return {"area": 0.0, "dist": INF, "center": Vector3.ZERO, "samples": []}
	var c2 := Vector2.ZERO
	for p in clipped:
		c2 += p / clipped.size()
	var center_a := origin + u * c2.x + v * c2.y
	var denom := tb.n.dot(n)
	var t_val := (tb.d - tb.n.dot(center_a)) / denom
	var dist := absf(t_val)
	var front_shift := maxf(0.0, t_val)
	var samples: Array[Vector3] = [center_a + n * front_shift]
	for i in mini(clipped.size(), 4):
		var sp2 := c2.lerp(clipped[i], 0.6)
		var sp := origin + u * sp2.x + v * sp2.y
		var st := (tb.d - tb.n.dot(sp)) / denom
		samples.append(sp + n * maxf(0.0, st))
	return {"area": area, "dist": dist, "center": center_a, "samples": samples}


static func _poly_signed_area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return a * 0.5


static func _clip_convex(subject: PackedVector2Array, clip: PackedVector2Array) -> PackedVector2Array:
	var out := subject
	for i in clip.size():
		if out.size() < 3:
			return PackedVector2Array()
		var ca := clip[i]
		var cb := clip[(i + 1) % clip.size()]
		var edge := cb - ca
		var next := PackedVector2Array()
		for j in out.size():
			var s := out[j]
			var e := out[(j + 1) % out.size()]
			var ds := edge.cross(s - ca)
			var de := edge.cross(e - ca)
			if ds >= 0.0:
				if de >= 0.0:
					next.append(e)
				else:
					next.append(s.lerp(e, ds / (ds - de)))
			elif de >= 0.0:
				next.append(s.lerp(e, ds / (ds - de)))
				next.append(e)
		out = next
	return out


func _is_visible(samples: Array[Vector3], n: Vector3, static_occ: OccCache, leaf_occ: OccCache, in_walls: bool) -> bool:
	var s_mesh := static_occ.get_mesh()
	var l_mesh := leaf_occ.get_mesh()
	var u := (Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).cross(n).normalized()
	var v := n.cross(u)
	var dirs: Array[Vector3] = [
		n,
		(n + u * 0.55).normalized(),
		(n - u * 0.55).normalized(),
		(n + v * 0.55).normalized(),
		(n - v * 0.55).normalized(),
	]
	for q in samples:
		var target := q + n * 0.004
		if not in_walls and _is_in_shell(target):
			continue
		for d in dirs:
			for dist: float in [0.18, 0.55]:
				var eye := q + d * dist
				if not _is_playable_air(eye):
					continue
				var hit := s_mesh.intersect_segment(eye, target)
				if not hit.is_empty() and hit.position.distance_to(target) >= 0.004:
					continue
				var lhit := l_mesh.intersect_segment(eye, target)
				if not lhit.is_empty() and lhit.position.distance_to(target) >= 0.004:
					continue
				return true
	return false


func _is_in_shell(at: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	query.collision_mask = 1
	query.exclude = _non_shell_rids
	return not _space.intersect_point(query, 1).is_empty()


func _is_playable_air(at: Vector3) -> bool:
	var room: String = _layout.room_of(at)
	if room == "":
		return false
	if at.y < _layout.floor_y(room) + 0.05 or at.y > _layout.ceiling_y(room, at.z) - 0.05:
		return false
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	query.collision_mask = 1
	return _space.intersect_point(query, 1).is_empty()


func _is_across(door: Dictionary) -> bool:
	var a: PackedVector2Array = _layout.outline(door.from)
	for i in a.size():
		var b := a[(i + 1) % a.size()]
		if absf(a[i].y - door.z) < 0.01 and absf(b.y - door.z) < 0.01 and minf(a[i].x, b.x) < door.x and maxf(a[i].x, b.x) > door.x:
			return true
	return false
