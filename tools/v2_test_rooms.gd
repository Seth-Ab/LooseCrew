extends SceneTree
## Checks the Jerry-Rig v2's room scenes against its layout, without a session. Run by
## tools/v2_test.sh in parts at once (after `--`): --gaps for gaps to the outside alone,
## --dressing=I/N for how every Nth finished room from the Ith is dressed, and --no-dressing for
## the rest. --room=NAME,... checks only how those are dressed, --hull only the outside, and --strays
## only for things out of place (also part of the rest). Everything is measured with rays and shapes in the built ship, not read
## back from the scripts that build it.

const ROOMS_DIR := "res://scenes/ship/v2/"
## Scenes beside the rooms that are parts of them, or under the ship.
const NOT_ROOMS: Array[String] = ["loading_bay", "spares_socket", "fire_bracket", "fill_station"]
const SHIP := "res://scenes/ship/jerry_rig_v2.tscn"
const LAYOUT_COPIES: Array[String] = ["res://assets/ship/jerry_rig_v2.json", "res://docs/design/jerry-rig-v2/layout.json"]
## Colors with a meaning, which plain blocks must not have. Brass and brick look orange here.
const TAKEN_TINTS: Array[String] = ["door", "grip", "fuel", "alarm", "brass", "brick"]
const RADIUS := 0.35  # The player's.
const HEIGHT := 1.8
const EYES := 1.6
const TOLERANCE := 0.011
const HEADROOM := 2.4  # Under a rail that people walk under.
const DIRECTIONS := 500
const HALF_WALL := 0.15
const WELL := 1.4  # From the middle of a turret's well, which the hull lines.
const RIB := 0.3  # How far the nose's ribs may come in from its glass.
const STRAY := 0.35  # How far past its outline, floor and ceiling a room may draw.
const DRESSED := 0.12  # How far a finished room's dressing may reach into a player.
const SOFT := 0.65  # How far strings of lamps may hang under a ceiling of 3.5 m.
const COLUMN_ROOM := 1.0  # Between the gas column and the railing of the catwalk round it.

var _layout: Script = load("res://scripts/ship/v2/v2_layout.gd")
var _failures := 0
var _shown := 40  # How many of them are listed.
var _ship: Node3D
var _space: PhysicsDirectSpaceState3D
var _rails: Array[Node] = []
var _rail_rids: Array[RID] = []
var _nose_panes: Array = []
var _room_name := &""  # Whose gaps _check_gaps() looks for.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var part := Vector2i(0, 1)
	var only := PackedStringArray()
	var dressing_alone := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dressing="):
			var split := arg.trim_prefix("--dressing=").split("/")
			part = Vector2i(int(split[0]), int(split[1]))
			dressing_alone = true
		elif arg.begins_with("--room="):
			only = arg.trim_prefix("--room=").split(",")
			_shown = 5000
			dressing_alone = true
	var hull_alone := "--hull" in OS.get_cmdline_user_args()
	var strays_alone := "--strays" in OS.get_cmdline_user_args()
	if "--gaps" not in OS.get_cmdline_user_args() and not dressing_alone and not hull_alone and not strays_alone:
		_check_files()
	_ship = load(SHIP).instantiate()
	root.add_child(_ship)
	# Closed doors have a test of their own: tools/doors_test.sh.
	for door: Node3D in _ship.get_node("Doors").doors:
		door.jump(true)
	for i in 3:
		await physics_frame
	_space = root.world_3d.direct_space_state
	_rails = _ship.get_node("Rails").get_children()
	for rail: CollisionObject3D in _rails:
		_rail_rids.append(rail.get_rid())
	if "--gaps" in OS.get_cmdline_user_args():
		_check_gaps()
		if _failures == 0:
			print("PASS: no gap to the outside from any of %d rooms" % _layout.rooms().size())
	elif strays_alone:
		_check_strays()
		await _check_back_inside()
		if _failures == 0:
			print("PASS: nothing is out of its room, and the ship looks the same after a look from outside")
	elif hull_alone:
		_check_hull()
		if _failures == 0:
			print("PASS: the hull is all round the rooms and in none of them")
	elif dressing_alone:
		var checked := _check_dressing(part, only)
		if _failures == 0:
			print("PASS: the dressing of %d rooms is out of the way" % checked)
	else:
		_check_in_ship()
		_check_doorways()
		_check_sizes()
		_check_slopes()
		_check_nose()
		_check_railings()
		_check_rails()
		_check_blocks()
		_check_starts()
		_check_items()
		_check_hull()
		_check_strays()
		await _check_back_inside()
		if "--no-dressing" not in OS.get_cmdline_user_args():
			_check_dressing(part, only)
		await _check_hold()
		await _check_alarm()
		if _failures == 0:
			print("PASS: %d rooms load and are in the ship, as big as the layout says, with %d doorways open and clear start points" % [
				_layout.rooms().size(), _layout.data.doors.size()])
	quit(1 if _failures else 0)


## A part built without its place lands at the ship's origin, in the middle of the hold. So no room
## draws anything beyond its own walls, and the air round the origin is empty.
func _check_strays() -> void:
	var middle := AABB(Vector3(-0.5, 0.15, -0.5), Vector3(1.0, 1.05, 1.0))
	for room: V2Room in _ship.get_node("Rooms").get_children():
		var around := _bounds(room.room).grow(STRAY)
		var low: float = _layout.floor_y(room.room) - STRAY
		var high: float = _layout.top_y(room.room) + STRAY
		# The bridge's nose with the pit under it, the gun blisters and the engine's stern reach
		# further, and the observation deck has the engine room's catwalks.
		if room.room == "bridge":
			around = around.grow(5.0)
			low -= 2.0
		elif room.room.begins_with("gun_"):
			around = around.grow(2.5)
		elif room.room in ["engine", "observation"]:
			around = around.merge(_bounds("engine")).grow(1.0)
			low = minf(low, _layout.ENGINE_BILGE_Y - STRAY)
		# The galleries stand over the hold and are part of it.
		if room.room == "hold":
			high += STRAY
		for mesh: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
			var worst := Vector3.INF
			var count := 0
			for at in _vertices(mesh):
				if not around.has_point(Vector2(at.x, at.z)) or at.y < low or at.y > high or middle.has_point(at):
					worst = at
					count += 1
			_check(count == 0, "%s draws %s out of place: %d points, one at %s" % [room.room, mesh.name, count, worst.snapped(Vector3.ONE * 0.01)])
	# Nor does anything else aboard: doors, rails, the lift, the ship's systems.
	for mesh: MeshInstance3D in _ship.find_children("*", "MeshInstance3D", true, false):
		if _ship.get_node("Rooms").is_ancestor_of(mesh) or _ship.get_node("Exterior").is_ancestor_of(mesh):
			continue
		for at in _vertices(mesh):
			if middle.has_point(at):
				_check(false, "%s draws in the middle of the hold, at %s" % [_ship.get_path_to(mesh), at.snapped(Vector3.ONE * 0.01)])
				break


func _vertices(mesh: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mesh.mesh == null:
		return out
	for i in mesh.mesh.get_surface_count():
		for at: Vector3 in mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			out.append(mesh.global_transform * at)
	return out


## The menu looks at the ship from outside, which hides what's inside. Back inside, everything is
## as it was before: rooms, doors, rails, lamps and the cargo lift's parts.
func _check_back_inside() -> void:
	var camera := Camera3D.new()
	_ship.add_child(camera)
	camera.make_current()
	for door: Node3D in _ship.get_node("Doors").doors:
		door.jump(false)
	var from: Array[Vector3] = [Vector3(0, 1.65, 0), Vector3(0, 1.65, -10), Vector3(-4.65, 1.65, 4.4), Vector3(0, 5.15, -5)]
	var before: Array[Dictionary] = []
	for at in from:
		before.append(await _shown_from(camera, at))
	for i in from.size():
		await _shown_from(camera, Vector3(60, 20, 60))
		var after := await _shown_from(camera, from[i])
		var wrong: Array = before[i].keys().filter(func(path: String) -> bool: return after[path] != before[i][path])
		_check(wrong.is_empty(), "after a look from outside, seen from %s: %d things are shown or hidden that weren't, such as %s" % [
			from[i], wrong.size(), wrong.slice(0, 3)])
	for door: Node3D in _ship.get_node("Doors").doors:
		door.jump(true)
	camera.free()


func _shown_from(camera: Camera3D, at: Vector3) -> Dictionary:
	camera.global_position = at
	for i in 4:
		await process_frame
	var out := {}
	for node: Node3D in _ship.find_children("*", "Node3D", true, false):
		if not node is CollisionShape3D and not _ship.get_node("Exterior").is_ancestor_of(node):
			out[String(_ship.get_path_to(node))] = node.visible
	return out


func _check(ok: bool, what: String) -> bool:
	if not ok:
		_failures += 1
		if _failures <= _shown:
			print("FAIL: " + what)
	return ok


func _check_files() -> void:
	var texts := LAYOUT_COPIES.map(func(path: String) -> String: return FileAccess.get_file_as_string(path).replace("\r", ""))
	_check(texts[0] != "" and texts[0] == texts[1], "%s and %s differ: run layout.py" % LAYOUT_COPIES)
	var files: Array[String] = []
	for file in DirAccess.get_files_at(ROOMS_DIR):
		if file.ends_with(".tscn"):
			if file.get_basename() in NOT_ROOMS:
				continue
			files.append(file.get_basename())
			_check(file.get_basename() in _layout.rooms(), "%s isn't a room in the layout" % file)
	for room: String in _layout.rooms():
		if not _check(room in files, "%s has no scene" % room):
			continue
		var alone: Node3D = load(ROOMS_DIR + room + ".tscn").instantiate()
		root.add_child(alone)
		_check(alone.room == room, "%s.tscn builds %s" % [room, alone.room])
		_check(alone.has_node("Shell") and alone.get_node("Shell").mesh.get_surface_count() > 0, "%s builds nothing" % room)
		_check(not alone.find_children("*", "OmniLight3D", false).is_empty(), "%s has no light" % room)
		alone.free()


func _check_in_ship() -> void:
	var found: Array[String] = []
	for node: Node3D in _ship.get_node("Rooms").get_children():
		found.append(node.room)
		_check(node.scene_file_path == ROOMS_DIR + node.room + ".tscn", "%s isn't its scene" % node.name)
		_check(node.global_transform.is_equal_approx(Transform3D.IDENTITY), "%s isn't at the ship's origin" % node.name)
	var doors: Array = _layout.data.doors.filter(func(door: Dictionary) -> bool: return door.closes != "never")
	_check(_ship.get_node("Doors").doors.size() == doors.size(), "%d doors for %d framed doorways" % [_ship.get_node("Doors").doors.size(), doors.size()])
	for room: String in _layout.rooms():
		_check(found.count(room) == 1, "the ship has %d of the room %s" % [found.count(room), room])
	print("  %d rooms in the ship" % found.size())


## Each opening's width and height, inside the wall and on both faces of it, and room for a
## player to stand on both sides and in the middle.
func _check_doorways() -> void:
	for door: Dictionary in _layout.data.doors:
		var name := "the doorway %s to %s at %s, %s" % [door.from, door.to, door.x, door.z]
		var floor_y: float = _layout.floor_y(door.from)
		var across := _is_across(door)
		var along := Vector3.RIGHT if across else Vector3.BACK
		var through := Vector3.BACK if across else Vector3.RIGHT
		var middle := Vector3(door.x, floor_y, door.z)
		for into: float in [-0.13, -0.02, 0.02, 0.13]:
			# Slopes run on over the open ones, over everybody's head.
			var sloped: bool = door.height >= 3.0 and _layout.data.slopes.any(func(one: Dictionary) -> bool: return one.room in [door.from, door.to])
			for y: float in [0.1, 1.0, 2.4 if sloped else door.height - 0.1]:
				var from: Vector3 = middle + through * into + Vector3.UP * y
				var width: float = _reach(from, along) + _reach(from, -along)
				_check(absf(width - door.width) < TOLERANCE, "%s is %.3f m wide, not %.2f (%.1f m up)" % [name, width, door.width, y])
				_check(absf(_reach(from, along) - door.width / 2.0) < TOLERANCE, "%s isn't centered" % name)
			for side: float in [-0.45, 0.0, 0.45]:
				var from: Vector3 = middle + through * into + along * side * door.width + Vector3.UP
				var height: float = 1.0 + _reach(from, Vector3.UP, _rail_rids)  # Ceiling rails pass under an open one's top.
				var want: float = _layout.top_y(door.from) - floor_y if door.height >= 3.0 else door.height
				if sloped and height < want:
					want = maxf(height, 2.4)
				_check(absf(height - want) < TOLERANCE, "%s is %.3f m high, not %.2f" % [name, height, want])
				_check(absf(_reach(from, Vector3.DOWN) - 1.0) < TOLERANCE, "%s has a step or a hole in it" % name)
		for into: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
			_check(_fits(middle + through * into), "a player doesn't fit in %s, %.2f m from its middle" % [name, into])


func _is_across(door: Dictionary) -> bool:
	var a: PackedVector2Array = _layout.outline(door.from)
	for i in a.size():
		var b := a[(i + 1) % a.size()]
		if absf(a[i].y - door.z) < 0.01 and absf(b.y - door.z) < 0.01 and minf(a[i].x, b.x) < door.x and maxf(a[i].x, b.x) > door.x:
			return true
	return false


## From points all over each room, straight at each wall, floor and ceiling: they're where
## the layout has them. Blocks may be in the way, so what counts is the shell only.
func _check_sizes() -> void:
	var measured := 0
	for room: String in _layout.rooms():
		var skip := _furniture_rids()
		var outline: PackedVector2Array = _layout.outline(room)
		var floor_y: float = _layout.floor_y(room)
		var middle := Vector2.ZERO
		for point in outline:
			middle += point / outline.size()
		var node: Node3D = _ship.get_node("Rooms").get_children().filter(func(one: Node) -> bool: return one.room == room)[0]
		for i in outline.size():
			if node._is_nose(i):
				continue  # _check_nose() measures it.
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			var into: Vector2 = _layout.inward(a.direction_to(b))
			for part: float in [0.12, 0.31, 0.5, 0.69, 0.88]:
				for y: float in [0.3, 1.7, 1.95, 2.3, 2.8]:
					var at := a.lerp(b, part)
					var lean: float = _layout.lean(room, floor_y + y) if _is_outer(room, at, into, a.direction_to(b)) else 0.0
					var from := at + into * (HALF_WALL + lean + 0.3)
					var ceiling: float = _layout.ceiling_y(room, from.y)
					if not Geometry2D.is_point_in_polygon(from, outline) or floor_y + y > ceiling - 0.1 \
							or _in_opening(room, at, y) or not _is_shell(room, at, into) \
							or not _is_in_air(Vector3(from.x, floor_y + y, from.y), room, skip) \
							or _is_on_slope(room, Vector3(from.x, floor_y + y, from.y), into):
						continue
					if room == _layout.data.nose.room and at.y < _layout.data.nose.z + 0.2:
						continue  # Behind the frame that the nose starts from.
					var hit := _ray(Vector3(from.x, floor_y + y, from.y), Vector3(-into.x, 0, -into.y), 3.0, skip)
					measured += 1
					if hit.is_empty():
						_check(false, "%s has no wall at %s, %.1f m up" % [room, at, y])
					else:
						var got: float = hit.position.distance_to(Vector3(from.x, floor_y + y, from.y))
						_check(absf(got - 0.3) < TOLERANCE, "%s's wall at %s is %.3f m off, %.1f m up" % [room, at, 0.3 - got, y])
		floor_y = _layout.floor_at(room, middle)
		var from := Vector3(middle.x, floor_y + 1.0, middle.y)
		while node.off_slopes(Vector3(from.x, _layout.top_y(room) - 0.02, from.z)) < INF:  # Away from the wall.
			from -= Vector3(signf(from.x) * 0.1, 0, 0) if absf(from.x) > 1.0 else Vector3(0, 0, 0.1)
		var up := _ray(from, Vector3.UP, 20.0, skip)
		var down := _ray(from, Vector3.DOWN, 20.0, skip)
		var top: float = _layout.ceiling_y(room, middle.y)
		_check(not up.is_empty() and absf(up.position.y - top) < TOLERANCE, "%s's ceiling isn't at %.2f" % [room, top])
		_check(not down.is_empty() and absf(down.position.y - floor_y) < TOLERANCE, "%s's floor isn't at %.2f" % [room, floor_y])
	_check(measured > 1500, "only %d places on the walls were measured" % measured)
	print("  %d places on the walls measured" % measured)


## The bridge's nose: every pane where the layout has it, a level pit, and steps down to it.
func _check_nose() -> void:
	var nose: Dictionary = _layout.data.nose
	var bridge: Node3D = _ship.get_node("Rooms/Bridge")
	var skip := _furniture_rids()
	for pane: Array in bridge.nose_panes():
		var middle := Vector3.ZERO
		for corner: Vector3 in pane[0]:
			middle += corner / pane[0].size()
		for corner: Vector3 in pane[0]:
			var at := middle.lerp(corner, 0.5)
			var hit := _ray(at + pane[1] * 0.3, -pane[1], 1.0, skip)
			_check(not hit.is_empty() and absf(hit.position.distance_to(at) - 0.0) < TOLERANCE, "there's no glass at %s" % at.snappedf(0.01))
	for z: float in [nose.z - 0.1, -22.5, nose.rings[1].z + 0.05, nose.rings[1].z - 0.05, -24.0, nose.rings[-1].z + 0.1]:
		for x: float in [-2.0, -1.0, 1.0, 2.0]:
			var down := _reach(Vector3(x, nose.pit + 1.0, z), Vector3.DOWN, skip)
			_check(absf(down - 1.0) < TOLERANCE, "the pit isn't level at %.1f, %.1f" % [x, z])
	for t: float in [0.1, 0.5, 0.9]:
		var z := lerpf(nose.z, nose.steps.z, t)
		var want: float = _layout.floor_at("bridge", Vector2(0, z))
		_check(absf(_reach(Vector3(0, 4.4, z), Vector3.DOWN, skip) - (4.4 - want)) < TOLERANCE, "the steps to the pit aren't at y %.2f at z %.2f" % [want, z])
	print("  %d panes of the nose, and the pit under them" % bridge.nose_panes().size())


## Whether a place is in front of all the panes of the nose, or not in it at all.
func _is_behind_glass(at: Vector3, off := 0.0) -> bool:
	return at.z >= _layout.data.nose.z or _panes().all(func(pane: Array) -> bool: return (at - pane[0][0]).dot(pane[1]) > off)


func _panes() -> Array:
	if _nose_panes.is_empty():
		_nose_panes = _ship.get_node("Rooms/Bridge").nose_panes()
	return _nose_panes


## Whether a slope is between a place in the room and the wall behind it.
func _is_on_slope(room: String, at: Vector3, into: Vector2) -> bool:
	var node: Node3D = _ship.get_node("Rooms").get_children().filter(func(one: Node) -> bool: return one.room == room)[0]
	for step in 8:
		if node.off_slopes(at - Vector3(into.x, 0, into.y) * 0.29 * step / 7.0) < 0.0:
			return true
	return false


## The slopes in the corners are where the layout has them: they stop a ray straight at their
## middle, and people walk under them without bumping their heads.
func _check_slopes() -> void:
	for slope: Dictionary in _layout.data.slopes:
		var node: Node3D = _ship.get_node("Rooms").get_children().filter(func(one: Node) -> bool: return one.room == slope.room)[0]
		var face: RefCounted = node.slope_face(slope, slope.from, slope.to)
		for part: float in [0.3, 0.5, 0.7]:
			for up: float in [0.1, 0.5, 0.9]:
				var on: Transform3D = face.at(face.length * part, face.height * up)
				var off: float = slope.cut * up
				var along: float = on.origin.x if slope.wall in ["fore", "aft"] else on.origin.z
				if along < slope.from + slope.mitre_from * off or along > slope.to - slope.mitre_to * off \
						or not _is_in_air(on.origin + on.basis.z * 0.2, slope.room):
					continue  # Behind the next slope, or something that stands there.
				var hit := _ray(on.origin + on.basis.z * 0.2, -on.basis.z, 1.0, _rail_rids)
				_check(not hit.is_empty() and absf(hit.position.distance_to(on.origin)) < TOLERANCE, "the slope %s %s isn't at %s" % [slope.room, slope.wall, on.origin])
		_check(_layout.top_y(slope.room) - slope.cut - _layout.floor_y(slope.room) > HEIGHT + 0.3, "the slope %s %s comes down to people's heads" % [slope.room, slope.wall])
	print("  %d slopes in the corners" % _layout.data.slopes.size())


## Whether a place on a wall, some height over the floor, is in a doorway, a window or a
## blister, or too close to one or to the end of a railing to measure.
func _in_opening(room: String, at: Vector2, y: float) -> bool:
	for door: Dictionary in _layout.data.doors:
		if room in [door.from, door.to] and at.distance_to(Vector2(door.x, door.z)) < door.width / 2.0 + 0.1 and y < door.height + 0.1:
			return true
	for guard: Dictionary in _layout.data.railing.guards:
		if room == guard.room and absf(at.x - guard.x) < 0.1 and at.y > guard.z0 - 0.5 and at.y < guard.z1 + 0.5:
			return true
	var node := _ship.get_node("Rooms").get_children().filter(func(one: Node) -> bool: return one.room == room)[0] as Node3D
	for window: Dictionary in node.windows:
		if at.distance_to(Vector2(window.x, window.z)) < window.width / 2.0 + 0.1:
			return true
	return room in _layout.data.blister.rooms and absf(at.x) > _gun_wall() - HALF_WALL and absf(at.y - _layout.data.blister.z) < _layout.data.blister.opening / 2.0 + 0.1


## Whether there's a wall there, and not a railing or the other deck's part of a tall room.
func _is_shell(room: String, at: Vector2, into: Vector2) -> bool:
	return _layout.deck(room) == "main" or _layout.room_at("crew", at - into * 0.05) != "" or _layout.tall_at(at - into * 0.05) == ""


func _is_outer(room: String, at: Vector2, into: Vector2, along: Vector2) -> bool:
	return absf(along.y) > 0.1 and _layout.room_at(_layout.deck(room), at - into * 0.05) == ""


## The edges over the hold and the engine room can't be walked through, but for the gap at
## the hold's ladder.
func _check_railings() -> void:
	var height: float = _layout.data.railing.height
	var gap: Dictionary = _layout.data.railing.gap
	var hold := _bounds("hold")
	var deck := _bounds("observation")
	var checked := 0
	for z in _steps(hold.position.y + 0.35, hold.end.y, 0.3):
		checked += _check_railing(Vector2(hold.position.x - 0.45, z), Vector2(1, 0), height)
		checked += _check_railing(Vector2(hold.end.x + 0.45, z), Vector2(-1, 0), height)
	for x in _steps(hold.position.x + 0.25, hold.end.x - 0.25, 0.2):
		checked += _check_railing(Vector2(x, hold.position.y - 0.45), Vector2(0, 1), height)
		if x < gap.x0 - RADIUS or x > gap.x1 + RADIUS:
			checked += _check_railing(Vector2(x, gap.z + 0.45), Vector2(0, -1), height)
	# Round the observation deck and its catwalks, from whichever side people stand on.
	for ends: PackedVector3Array in _ship.get_node("Rooms/Observation").railings:
		var along := Vector2(ends[1].x - ends[0].x, ends[1].z - ends[0].z).normalized()
		for part: float in [0.25, 0.5, 0.75]:
			var on := ends[0].lerp(ends[1], part)
			for side: Vector2 in [along.orthogonal(), -along.orthogonal()]:
				var from := Vector2(on.x, on.z) - side * 0.45
				if (_layout.on_catwalk(from) or deck.has_point(from)) and _fits(Vector3(from.x, 3.5, from.y)):
					checked += _check_railing(from, side, height)
	for guard: Dictionary in _layout.data.railing.guards:
		checked += _check_railing(Vector2(guard.x + 0.5, (guard.z0 + guard.z1) / 2.0), Vector2(-1, 0), height)
	print("  %d places along the railings" % checked)
	_check_column()
	_check(_fits(Vector3(gap.x0 + 0.95 * 0.5, 3.5, gap.z)), "nobody gets past the hold's ladder at the gap in the railing")


## The gas column stands free: people get between it and the railing of the catwalk round it.
func _check_column() -> void:
	var column: Node3D = _ship.get_node("Rooms/Engine/GasColumn")
	var least := INF
	for x: float in _steps(-0.6, 0.6, 0.02):  # The railing's posts are thicker than its bars.
		for y: float in _steps(0.05, 0.95, 0.05):
			var from := Vector3(column.position.x + x, 3.5 + y, column.position.z + column.size.z / 2.0 + 0.8)
			least = minf(least, _reach(from, Vector3.FORWARD) + _reach(from, Vector3.BACK))
	_check(least >= COLUMN_ROOM, "only %.2f m between the gas column and the railing" % least)
	print("  %.2f m between the gas column and the railing" % least)


func _bounds(room: String) -> Rect2:
	var out := Rect2(_layout.outline(room)[0], Vector2.ZERO)
	for point: Vector2 in _layout.outline(room):
		out = out.expand(point)
	return out


func _steps(from: float, to: float, step: float) -> Array[float]:
	var out: Array[float] = []
	for i in int((to - from) / step) + 1:
		out.append(from + i * step)
	return out


## How far from the ship's middle the outer walls of the gun rooms are.
func _gun_wall() -> float:
	return _bounds(_layout.data.blister.rooms[1]).end.x


func _check_railing(from: Vector2, way: Vector2, height: float) -> int:
	var shape := PhysicsShapeQueryParameters3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = RADIUS
	shape.shape.height = HEIGHT
	shape.transform.origin = Vector3(from.x, 3.5 + 0.02 + HEIGHT / 2.0, from.y)
	shape.motion = Vector3(way.x, 0, way.y) * 1.2
	shape.collision_mask = 1
	_check(_space.cast_motion(shape)[0] < 0.5, "nothing stops a player at the railing by %s" % from)
	var over := _ray(Vector3(from.x, 3.5 + height + 0.05, from.y), Vector3(way.x, 0, way.y), 0.5, _rail_rids)
	_check(over.is_empty(), "the railing by %s is higher than %.1f m" % [from, height])
	return 1


## The grab rails (V2Rails). They block no doorway and no start point, they're out of the
## way of whoever walks, none goes through anything, every room has one, and so does every railing.
func _check_rails() -> void:
	for door: Dictionary in _layout.data.doors:
		var height := minf(door.height, HEADROOM)
		var width: float = door.width - 0.02
		var box := BoxShape3D.new()
		# Where passages meet, the rail along their wall ends beside the opening.
		var depth := 0.4 if door.height > HEADROOM + 0.2 else 1.0
		box.size = Vector3(width, height, depth) if _is_across(door) else Vector3(depth, height, width)
		for rail in _rails_in(box, Transform3D(Basis.IDENTITY, Vector3(door.x, _layout.floor_y(door.from) + height / 2.0, door.z))):
			_check(false, "%s is in the doorway %s to %s" % [rail.name, door.from, door.to])
	var person := CapsuleShape3D.new()
	person.radius = RADIUS + 0.25
	person.height = HEIGHT + 0.4
	for point: Node3D in _ship.get_node("SpawnPoints").get_children():
		for rail in _rails_in(person, Transform3D(Basis.IDENTITY, point.global_position + Vector3.UP * person.height / 2.0)):
			_check(false, "%s is at %s" % [rail.name, point.name])
	var rooms_with := {}
	for rail: Node3D in _rails:
		var at := rail.global_position
		var deck := "main" if at.y < _layout.data.floors.crew - 0.3 else "crew"
		var ladder := rail.name.begins_with("Ladder")
		var ring: bool = rail.ring_radius > 0.0
		if not ladder:
			rooms_with[_layout.room_at(deck, Vector2(at.x, at.z))] = true
			if deck == "crew" and _layout.tall_at(Vector2(at.x, at.z)) != "":
				rooms_with[_layout.tall_at(Vector2(at.x, at.z))] = true
		if ladder or ring:
			continue
		var over: float = at.y - _layout.data.floors[deck]
		_check(absf(rail.axis().y) > 0.9 or over < 1.1 or over > HEADROOM, "%s is %.2f m over the floor, in people's way" % [rail.name, over])
		if rail.name.contains("Railing"):
			continue
		var bar := CylinderShape3D.new()
		bar.radius = rail.RADIUS
		bar.height = rail.length
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = bar
		query.transform = rail.global_transform
		query.exclude = _rail_rids
		query.collision_mask = 1
		for hit in _space.intersect_shape(query, 4):
			_check(false, "%s goes through %s" % [rail.name, hit.collider.get_path()])
	for room: String in _layout.rooms():
		_check(rooms_with.has(room), "%s has no rail" % room)
	var railings := 0
	for node: Node in _ship.get_node("Rooms").get_children():
		for ends: PackedVector3Array in node.railings:
			railings += 1
			for part: float in [0.02, 0.5, 0.98]:
				var on := ends[0].lerp(ends[1], part)
				_check(_rails.any(func(rail: Node3D) -> bool: return rail.closest_point(on).distance_to(on) < 0.03), "the railing of %s has no rail on it at %s" % [node.room, on])
	_check(railings > 0, "no railings")
	print("  %d rails, clear of %d doorways" % [_rails.size(), _layout.data.doors.size()])


func _rails_in(shape: Shape3D, place: Transform3D) -> Array[Node]:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = place
	query.collision_mask = 1
	var out: Array[Node] = []
	for hit in _space.intersect_shape(query, 32):
		if hit.collider in _rails:
			out.append(hit.collider)
	return out


func _check_blocks() -> void:
	var blocks := _ship.find_children("*", "StaticBody3D", true, false).filter(func(body: Node) -> bool: return body is GrayBlock)
	for block: GrayBlock in blocks:
		_check(ShipKit.COLORS.has(block.tint) and block.tint not in TAKEN_TINTS, "%s has the color %s" % [block.get_path(), block.tint])
		_check(_is_inside(block.global_position), "%s isn't in the ship" % block.get_path())
	for terminal: Dictionary in _layout.data.terminals:
		var there := blocks.filter(func(block: GrayBlock) -> bool: return block.name.begins_with("Terminal") and block.get_parent().room == terminal.room)
		_check(there.any(func(block: GrayBlock) -> bool: return Vector2(block.position.x, block.position.z).distance_to(Vector2(terminal.x, terminal.z)) < 0.01), "no terminal at %s" % terminal)
	print("  %d blocks" % blocks.size())


# --- Finished rooms -----------------------------------------------------------------------

## The dressing of the finished rooms collides with nothing, so nobody notices if it's in the
## way: no deeper into a player than DRESSED, out of the doorways, off the rails, inside the
## blocks it stands for, and with no hole that shows what's behind it.
## Returns how many rooms it looked at.
func _check_dressing(part: Vector2i, only: PackedStringArray) -> int:
	var rooms := _ship.get_node("Rooms").get_children().filter(func(room: Node3D) -> bool:
		return room.is_dressed() and (only.is_empty() or room.room in only))
	rooms = range(part.x, rooms.size(), part.y).map(func(i: int) -> Node: return rooms[i])
	for room: Node3D in rooms:
		var faces := PackedVector3Array()
		for mesh: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
			if mesh.name in ["Shell", "Rails", "Railings", "Projection"] or mesh.get_parent() is GrayBlock or not mesh.visible or _works(mesh, room):
				continue
			if mesh.name == "Strings":  # Soft, so they may hang lower than the rest, but not into anybody's way.
				var hung: AABB = mesh.global_transform * mesh.get_aabb()
				var under: float = _layout.ceiling_y(room.room, hung.get_center().z) - hung.position.y
				_check(under < SOFT, "%s's strings hang %.2f m under the ceiling" % [room.name, under])
				continue
			if mesh.name == "Hoses":  # Soft, and they lie on the deck: they're the ship's gas, drawn.
				continue
			for vertex in mesh.mesh.get_faces() if mesh.mesh else PackedVector3Array():
				faces.append(mesh.global_transform * vertex)
		_check_reach(room, faces)
		if room.room == "bridge":  # The beams between its panes come with the hull.
			var ribs: MeshInstance3D = _ship.get_node("Exterior/Hull").find_child("NoseRibs", true, false)
			for vertex in ribs.mesh.get_faces():
				faces.append(ribs.global_transform * vertex)
		var tight := TriangleMesh.new()
		_check(tight.create_from_faces(faces), "%s's dressing has no faces" % room.name)
		_check_openings(room, tight)
		_check_rail_room(room, tight)
		_check_holes(room, tight)
		_check(room.find_children("*", "CollisionShape3D", true, false).all(func(shape: Node) -> bool:
			return _works(shape, room) or shape.get_parent().name in ["Shell", "Solids"] or shape.get_parent() is GrayBlock or shape.get_parent().get_parent() == room), "%s's dressing collides" % room.name)
		print("  %s: %d triangles of dressing out of the way" % [room.name, faces.size() / 3])
	_check(not rooms.is_empty(), "no room is finished")
	return rooms.size()


## Whether something is part of what players use, like the rinse pump, which is solid by itself.
func _works(node: Node, room: Node3D) -> bool:
	while node != room:
		if node.has_method("interact") or node.has_method("insert_hint"):
			return true
		node = node.get_parent()
	return false


## How deep each corner is in a player who stands or floats as close to it as the walls let them.
func _check_reach(room: Node3D, faces: PackedVector3Array) -> void:
	var blocks := room.get_children().filter(func(node: Node) -> bool: return node is GrayBlock)
	var low: float = _layout.floor_y(room.room)
	var high: float = _layout.top_y(room.room)
	# What a working part builds round itself is as solid as a block: the drive bays and the rack.
	var solids := room.find_children("*", "CollisionShape3D", true, false).filter(func(shape: CollisionShape3D) -> bool:
		return shape.get_parent().name == "Solids" and shape.get_parent().get_parent().get_parent().get_parent() == room.get_node_or_null("Engines"))
	# Nor does anybody get into the frame round the nose, or its steps.
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	ball.shape.radius = 0.012
	ball.collision_mask = 1
	var near := PhysicsShapeQueryParameters3D.new()
	near.shape = SphereShape3D.new()
	near.shape.radius = DRESSED
	near.collision_mask = 1
	near.exclude = _outside_rids()
	var in_nose := false
	var seen := {}
	for at in faces:
		if seen.has(at.snappedf(0.001)):
			continue
		seen[at.snappedf(0.001)] = true
		low = _layout.floor_at(room.room, Vector2(at.x, at.z))
		if at.y <= low + 0.03 or at.y >= high or not Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), _inner_outline(room)):
			continue
		if blocks.any(func(block: GrayBlock) -> bool:
				var into: Vector3 = (block.global_transform.affine_inverse() * at).abs()
				return into.x < block.size.x / 2.0 + 0.012 and into.y < block.size.y / 2.0 + 0.012 and into.z < block.size.z / 2.0 + 0.012):
			continue
		if solids.any(func(node: CollisionShape3D) -> bool:
				var into: Vector3 = node.global_transform.affine_inverse() * at
				if node.shape is CylinderShape3D:
					return absf(into.y) < node.shape.height / 2.0 + 0.012 and Vector2(into.x, into.z).length() < node.shape.radius + 0.012
				var half: Vector3 = node.shape.size / 2.0 + Vector3.ONE * 0.012
				return into.abs().x < half.x and into.abs().y < half.y and into.abs().z < half.z):
			continue
		var off := INF
		for wall: int in room.wall_count():
			var on: Vector2 = room.to_wall(wall, Vector2(at.x, at.z), at.y)
			if on.x > -0.25 and on.x < room.wall_length(wall) + 0.25:  # Also round a bend, where two lean apart.
				off = minf(off, on.y)
		in_nose = room.room == _layout.data.nose.room and at.z < _layout.data.nose.z + 0.2
		if in_nose:
			ball.transform.origin = at
			ball.shape.radius = 0.03 if absf(at.x) < 0.72 else 0.012
			if not _space.intersect_shape(ball, 1).is_empty():
				continue
			if at.z < _layout.data.nose.z:  # The panes are its walls and ceiling.
				off = _layout.data.nose.z - at.z if at.y < _layout.floor_y(room.room) and absf(at.x) > 0.7 else INF  # The pit's aft wall.
				for pane: Array in _panes():
					off = minf(off, (at - pane[0][0]).dot(pane[1]))
		var corner := Vector2(maxf(0.0, RADIUS - off), maxf(0.0, RADIUS - minf(at.y - low, high - at.y)))
		var deep := minf(RADIUS - corner.length(), room.off_slopes(at))
		if deep >= DRESSED + 0.001:  # Or that near to anything else that's solid: a ramp, a desk, the edge of the pit.
			near.transform.origin = at
			if not _space.intersect_shape(near, 1).is_empty():
				continue
		_check(deep < DRESSED + 0.001, "%s's dressing is %.3f m into a player at %s" % [room.name, deep, at.snappedf(0.01)])


## Where the air of a room starts.
func _inner_outline(room: Node3D) -> PackedVector2Array:
	return Geometry2D.offset_polygon(_layout.outline(room.room), -HALF_WALL - 0.001)[0]


func _check_openings(room: Node3D, tight: TriangleMesh) -> void:
	for door: Dictionary in _layout.doorways(room.room):
		var across := _is_across({"from": room.room, "x": door.at.x, "z": door.at.y})
		var along := Vector3.RIGHT if across else Vector3.BACK
		var through := Vector3.BACK if across else Vector3.RIGHT
		var width: float = door.width - (0.6 if door.open else 0.02)  # The slopes and ribs run on into an open one.
		var height: float = door.height - (0.35 if door.open else 0.02)
		for i in 15:
			for j in 15:
				var at := Vector3(door.at.x, _layout.floor_y(room.room), door.at.y) + along * (i / 14.0 - 0.5) * width + Vector3.UP * lerpf(0.35 if door.open else 0.03, height, j / 14.0)
				var hit := tight.intersect_segment(at - through * 0.6, at + through * 0.6)
				_check(hit.is_empty(), "%s's dressing is in the doorway to %s, at %s" % [room.name, door.to, at.snappedf(0.01)])


## Room for fingers round every rail, all along it.
func _check_rail_room(room: Node3D, tight: TriangleMesh) -> void:
	for rail: Node3D in _rails:
		if rail.ring_radius > 0.0:
			continue
		var axis: Vector3 = rail.axis()
		var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
		var need := 0.04 if absf(axis.y) > 0.9 else 0.075  # A ladder stands 5 cm off its wall.
		for i in range(2, int(rail.length / 0.04) - 1):  # Where an end meets a wall, there's no room for a hand anyway.
			var at: Vector3 = rail.global_position + axis * (i * 0.04 - rail.length / 2.0)
			for turn in 12:
				var hit := tight.intersect_segment(at, at + side.rotated(axis, turn * TAU / 12.0) * need)
				if not _check(hit.is_empty(), "%s's dressing is on the rail %s, at %s" % [room.name, rail.name, at.snappedf(0.01)]):
					return


## The round opening a ball turret's hatch closes, which isn't the room's.
func _is_hatch(at: Vector3) -> bool:
	var blister: Dictionary = _layout.data.blister
	return absf(at.x) > _gun_wall() - HALF_WALL - 0.01 and Vector2(at.z - blister.z, at.y - blister.y).length() < blister.opening / 2.0 + 0.02


## Wherever the bare wall, floor or ceiling is in sight, there's dressing on it.
func _check_holes(room: Node3D, tight: TriangleMesh) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var inner := _inner_outline(room)
	var box := Rect2(inner[0], Vector2.ZERO)
	for point in inner:
		box = box.expand(point)
	var skip := _rail_rids + _furniture_rids()  # A block may be a little bigger than its looks.
	var head := PhysicsShapeQueryParameters3D.new()
	head.shape = SphereShape3D.new()
	head.shape.radius = 0.1  # Nobody's eyes get nearer to anything than that.
	head.collision_mask = 1
	head.exclude = _outside_rids()
	var looks := 0
	while looks < 60000:
		var flat := Vector2(random.randf_range(box.position.x, box.end.x), random.randf_range(box.position.y, box.end.y))
		var eye := Vector3(flat.x, _layout.floor_y(room.room) + random.randf_range(0.3, 2.6), flat.y)
		eye.y += _layout.floor_at(room.room, flat) - _layout.floor_y(room.room)
		head.transform.origin = eye
		var too_near := not _space.intersect_shape(head, 1).is_empty()
		if not _is_behind_glass(eye, 0.15) or not Geometry2D.is_point_in_polygon(flat, inner) or _is_blocked(eye) or eye.y > _layout.ceiling_y(room.room, flat.y):
			looks += 1
			continue
		for i in 50:
			looks += 1
			var way := Vector3(random.randfn(), random.randfn(), random.randfn()).normalized()
			if too_near:
				continue
			var hit := _ray(eye, way, 50.0, skip)
			if hit.is_empty() or not room.is_ancestor_of(hit.collider) or _is_railing(room, hit.position) or _is_grating(hit.position) or _is_hatch(hit.position):
				continue
			var seen := tight.intersect_ray(eye, way)
			if not _check(not seen.is_empty() and (hit.position - seen.position).dot(hit.normal) < 0.12,
					"there's a hole in %s's dressing at %s, seen from %s" % [room.name, hit.position.snappedf(0.01), eye.snappedf(0.01)]):
				return


## The catwalks are gratings, and one sees through them.
func _is_grating(at: Vector3) -> bool:
	return at.y > 3.29 and at.y < 3.51 and _layout.data.catwalks.floors.any(func(corners: Array) -> bool:
		var flat := PackedVector2Array(corners.map(func(corner: Array) -> Vector2: return Vector2(corner[0], corner[1])))
		return not Geometry2D.offset_polygon(flat, 0.02).filter(func(grown: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), grown)).is_empty())


## Railings are thinner than what's solid, and what's between their bars is in sight.
func _is_railing(room: Node3D, at: Vector3) -> bool:
	return room.railings.any(func(ends: PackedVector3Array) -> bool:
		var near := Geometry3D.get_closest_point_to_segment(Vector3(at.x, ends[0].y, at.z), ends[0], ends[1])
		return at.y > _layout.floor_y(room.room) + 0.001 and at.y < ends[0].y + 0.1 and Vector2(near.x - at.x, near.z - at.z).length() < 0.1)


func _is_blocked(at: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	query.collision_mask = 1
	query.exclude = _outside_rids()
	return not _space.intersect_point(query, 1).is_empty()


## What the hold keeps free, and its crane: the ways to the side doors, the customer's place and
## the lift's, no rail near the crane, and the winch upgrade, which only shows and collides
## once it's fitted.
func _check_hold() -> void:
	const HIGH := 2.0
	var hold: Node3D = _ship.get_node("Rooms/Hold")
	var lift: Dictionary = _layout.data.lift
	var free := {
		"the way from the workshop": AABB(Vector3(-1.0, 0.05, -6.6), Vector3(2.0, HIGH, 12.0)),
		"the way between the side doors": AABB(Vector3(-3.35, 0.05, 0.6), Vector3(6.7, HIGH, 2.4)),
		"the cargo lift's place": AABB(Vector3(lift.x0, 0.05, lift.z0), Vector3(lift.x1 - lift.x0, HIGH, lift.z1 - lift.z0)),
		"the customer's place": AABB(Vector3(hold.CUSTOMER.position.x, 0.05, hold.CUSTOMER.position.y), Vector3(hold.CUSTOMER.size.x, HIGH, hold.CUSTOMER.size.y)),
	}
	for place: String in free:
		var box := BoxShape3D.new()
		box.size = free[place].size
		# The lift is there itself, with the button on its platform. v2_test_walk.gd walks over it.
		var lift_itself: Node = _ship.get_node("CargoLift")
		var solids := _solids_in(box, free[place].get_center()).filter(func(hit: Dictionary) -> bool: return not lift_itself.is_ancestor_of(hit.collider))
		_check(solids.is_empty(), "%s in the hold isn't clear" % place)
	for x: float in [lift.x0 + 0.1, 0.0, lift.x1 - 0.1]:
		for z: float in [lift.z0 + 0.1, lift.z1 - 0.1]:
			_check(absf(_reach(Vector3(x, 1.0, z), Vector3.DOWN) - 1.0) < 0.002, "the lift's place isn't level with the floor at %.1f, %.1f" % [x, z])
	var mounts := get_nodes_in_group("upgrade_mounts").filter(func(mount: Node) -> bool: return hold.is_ancestor_of(mount))
	if not _check(mounts.size() == 1 and mounts[0].upgrade == "winch", "the hold has %d mounts, not one for the winch" % mounts.size()):
		return
	var winch: Node3D = mounts[0].part
	var shapes := winch.find_children("*", "CollisionShape3D", true, false)
	var solid := func(on: bool) -> bool: return not shapes.is_empty() and shapes.all(func(shape: CollisionShape3D) -> bool: return shape.disabled != on)
	_check(mounts[0].visible and not winch.visible and solid.call(false), "the winch is there with no upgrades aboard")
	var upgrades: Node = load("res://scripts/ship/ship_upgrades.gd").new()
	_ship.add_child(upgrades)
	upgrades._set_fitted(PackedStringArray(["winch"]))  # What the host's RPC does on every peer.
	await physics_frame
	await physics_frame
	_check(winch.visible and not mounts[0].visible and solid.call(true), "the winch doesn't show and collide once it's fitted")
	var tall := CylinderShape3D.new()
	tall.radius = RADIUS
	tall.height = 1.8
	_check_crane(hold, winch, lift, tall)
	upgrades._set_fitted(PackedStringArray())
	await physics_frame
	_check(mounts[0].visible and not winch.visible and solid.call(false), "the winch stays after it's removed")
	upgrades.free()
	print("  the hold's ways and places are clear, and the winch comes and goes")


## Both runways go from over the crates to past the lift's place, the bridge lies across them, the
## hook gets to all of the lift's place, and nothing of it is near a rail or anyone's head,
## wherever the bridge and the trolley would be.
func _check_crane(hold: Node3D, winch: Node3D, lift: Dictionary, tall: Shape3D) -> void:
	var box := func(title: String) -> AABB:
		var block: Node3D = hold.get_node("Crane" + title)
		return AABB(block.position - block.size / 2.0, block.size)
	var bridge: AABB = box.call("Bridge")
	var hoist: AABB = box.call("Hoist")
	var sides := ["Port", "Starboard"]
	var travel := Vector2(-INF, INF)  # The middle of the bridge, along the ship.
	for side: String in sides:
		var runway: AABB = box.call("Runway" + side)
		var carriage: AABB = box.call("Carriage" + side)
		var way := -1.0 if side == "Port" else 1.0
		_check(runway.position.z < -5.8 and runway.end.z > lift.z1, "the crane's %s runway doesn't run from the crates to past the lift" % side)
		_check(way * runway.get_center().x > lift.x1 and bridge.position.x < runway.get_center().x and bridge.end.x > runway.get_center().x,
			"the crane's bridge doesn't reach the %s runway" % side)
		_check(carriage.intersects(runway) and carriage.intersects(bridge.grow(0.01)) and absf(carriage.get_center().z - bridge.get_center().z) < 0.01,
			"the crane's %s carriage doesn't join its bridge and runway" % side)
		travel = Vector2(maxf(travel.x, runway.position.z + hold.CRANE_STOP + carriage.size.z / 2.0), minf(travel.y, runway.end.z - hold.CRANE_STOP - carriage.size.z / 2.0))
	_check(travel.x < -5.0 and travel.y > lift.z1, "the crane's bridge only gets from z %.2f to %.2f" % [travel.x, travel.y])
	var across: float = bridge.size.x / 2.0 - hold.CRANE_STOP - hoist.size.x / 2.0  # The hook, off the middle.
	_check(-across <= lift.x0 and across >= lift.x1, "the crane's hook only gets %.2f m to each side" % across)
	_check(absf(hoist.get_center().z - bridge.get_center().z) < 0.01 and absf(hoist.end.y - bridge.position.y) < 0.02, "the crane's trolley isn't under its bridge")
	_check(absf(hoist.get_center().x) > 0.4 and absf(hoist.get_center().x) < across, "the crane's trolley isn't parked off the middle")
	_check(bridge.get_center().z > lift.z0 and bridge.get_center().z < lift.z1, "the crane's bridge isn't over the lift's place")
	for body: Node3D in ([winch] + hold.get_children().filter(func(node: Node) -> bool: return String(node.name).begins_with("Crane") and node is StaticBody3D)):
		var shapes := body.find_children("*", "CollisionShape3D", true, false)
		for shape: CollisionShape3D in shapes if body == winch else body.find_children("*", "CollisionShape3D", false, false):
			var half: Vector3 = shape.shape.get_debug_mesh().get_aabb().size / 2.0
			var spots: Array[Vector3] = [shape.global_position]
			if not String(body.name).contains("Runway"):
				for z: float in [travel.x, travel.y]:
					for x: float in [-across, across] if body.name == "CraneHoist" else [shape.global_position.x]:
						spots.append(Vector3(x, shape.global_position.y, shape.global_position.z - bridge.get_center().z + z))
			for spot in spots:
				_check(spot.y - half.y > 4.0, "%s hangs too low" % body.name)
				for rail: Node3D in _rails:
					var near: Vector3 = rail.closest_point(spot) - spot
					_check((near.abs() - half).clamp(Vector3.ZERO, Vector3.INF).length() > 0.7, "%s is in the way on %s, with it at %s" % [body.name, rail.name, spot.snappedf(0.01)])
	var under := bridge.get_center()
	var way := AABB(Vector3(bridge.position.x, hoist.position.y, hoist.position.z), Vector3(bridge.size.x, bridge.end.y - hoist.position.y, hoist.size.z))
	for shape: CollisionShape3D in winch.find_children("*", "CollisionShape3D", true, false):
		var size: Vector3 = shape.shape.get_debug_mesh().get_aabb().size
		_check(not way.grow(-0.02).intersects(AABB(shape.global_position - size / 2.0, size)), "the winch is in the trolley's way")
	for at: Vector2 in [Vector2(-2.2, -1.5), Vector2(2.2, -1.5), Vector2(0, -5.5), Vector2(-2.2, under.z), Vector2(2.2, under.z), Vector2(hoist.get_center().x, under.z), Vector2(hold.WINCH_X, under.z), Vector2(hold.WINCH_X, under.z - 0.3)]:
		_check(_solids_in(tall, Vector3(at.x, 3.0, at.y)).is_empty(), "the crane or the winch hangs too low at %s" % at)
	_check(hold.get_node("CraneBeams").cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the crane's beams put the rails beside them in shadow")
	for lamp: Vector2 in hold.LAMPS:  # Nothing under or over a lamp.
		var size: Vector2 = hold.TRAY
		var tray := AABB(Vector3(lamp.x - size.x / 2.0, 4.0, lamp.y - size.y / 2.0), Vector3(size.x, 3.0, size.y))
		for block: String in ["RunwayPort", "RunwayStarboard", "Bridge", "Hoist"]:
			_check(not tray.intersects(box.call(block)), "the crane's %s is under the lamp at %s" % [block, lamp])


func _solids_in(shape: Shape3D, at: Vector3) -> Array[Dictionary]:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = at
	query.collision_mask = 1
	return _space.intersect_shape(query, 4)


## The red light comes on with any system in the `ship_systems` group that's down, and the
## rest goes dim. This puts one aboard that has nothing to repair.
func _check_alarm() -> void:
	var lamps := _ship.get_node("Rooms").find_children("*", "Light3D").filter(func(light: Node) -> bool: return light.is_in_group("room_lights"))
	var red := _ship.get_node("Rooms").find_children("*", "Light3D").filter(func(light: Node) -> bool: return "shown" in light)
	var before := lamps.map(func(light: Light3D) -> float: return light.light_energy)
	_check(red.size() >= 4 and red.all(func(light: Light3D) -> bool: return not light.visible), "%d alarm lights, or one is on with nothing wrong" % red.size())
	var script := GDScript.new()
	script.source_code = "extends Node\nvar system_name := \"Test\"\nvar compartment := \"\"\nvar fault := \"\"\nfunc is_failed() -> bool:\n\treturn true\n"
	script.reload()
	var system := Node.new()
	system.set_script(script)
	system.add_to_group("ship_systems")
	_ship.add_child(system)
	await create_timer(0.8).timeout
	for i in lamps.size():
		_check(lamps[i].light_energy < before[i] * 0.3, "%s isn't dim in an alarm" % _ship.get_path_to(lamps[i]))
	_check(red.any(func(light: Light3D) -> bool: return light.shown), "no alarm light is shown")
	for light: Light3D in red:
		_check(light.visible == light.shown, "%s isn't on in an alarm" % _ship.get_path_to(light))
	system.free()
	await create_timer(0.8).timeout
	for i in lamps.size():
		_check(is_equal_approx(lamps[i].light_energy, before[i]), "%s didn't come back after the alarm" % _ship.get_path_to(lamps[i]))
	_check(red.all(func(light: Light3D) -> bool: return not light.visible), "an alarm light stayed on")
	print("  %d lamps dim and %d alarm lights come on in an alarm" % [lamps.size(), red.size()])


func _check_starts() -> void:
	var points := _ship.get_node("SpawnPoints").get_children()
	_check(points.size() == 6 and _layout.data.starts.size() == 6, "%d start points, not 6" % points.size())
	for i in points.size():
		var at: Vector3 = points[i].global_position
		_check(Vector2(at.x, at.z).is_equal_approx(Vector2(_layout.data.starts[i][0], _layout.data.starts[i][1])), "%s isn't where the layout has it" % points[i].name)
		_check(_fits(at), "%s isn't clear" % points[i].name)
		_check(absf(_reach(at, Vector3.DOWN) - 0.1) < TOLERANCE, "%s isn't just over the floor" % points[i].name)
		for other in i:
			_check(points[other].global_position.distance_to(at) > 1.0, "%s and %s are too close" % [points[i].name, points[other].name])


## Items land on something in their room, and nothing they'd go through is there, or start in a
## socket that's aboard and takes them. Every crate has a socket with the same name, so none may
## be aboard but the one a contract brings.
func _check_items() -> void:
	var kinds := {}
	for marker: Node3D in _ship.get_node("ItemSpawns").get_children():
		var kind := marker.name.rstrip("0123456789")
		kinds[kind] = kinds.get(kind, 0) + 1
		_check(_layout.holds(marker.global_position), "%s isn't in the ship" % marker.name)
		if marker.has_meta("socket"):
			var sockets := _ship.find_children(marker.get_meta("socket"), "ItemSocket", true, false)
			if _check(sockets.size() == 1, "%d sockets for %s" % [sockets.size(), marker.name]):
				_check(sockets[0].global_position.distance_to(marker.global_position) < 0.5, "%s isn't at its socket" % marker.name)
			continue
		_check(_reach(marker.global_position, Vector3.DOWN) < 0.6, "%s has far to fall" % marker.name)
		var room := PhysicsShapeQueryParameters3D.new()
		room.shape = SphereShape3D.new()
		room.shape.radius = 0.15
		room.transform.origin = marker.global_position
		room.collision_mask = 1
		_check(_space.intersect_shape(room, 1).is_empty(), "%s starts inside something" % marker.name)
	_check(kinds == {"Tank": 3, "GrapplingHook": 1, "AirTank": 6, "Cartridge": 2, "FuelHose": 4, "CodeBook": 1, "FireExtinguisher": 1}, "the wrong items: %s" % kinds)


## Looks in every direction from all over the ship, close to each corner too. A ray may never
## come out of the rooms.
func _check_gaps() -> void:
	var ways := PackedVector3Array()
	for i in DIRECTIONS:
		var y := 1.0 - 2.0 * (i + 0.5) / DIRECTIONS
		ways.append(Vector3(cos(i * 2.39996) * sqrt(1.0 - y * y), y, sin(i * 2.39996) * sqrt(1.0 - y * y)))
	var rays := 0
	for node: Node3D in _ship.get_node("Rooms").get_children():
		var room: String = node.room
		_room_name = node.name
		var outline: PackedVector2Array = _layout.outline(room)
		var middle := Vector2.ZERO
		for point in outline:
			middle += point / outline.size()
		var places := PackedVector2Array([middle])
		for i in outline.size():
			places.append(outline[i] + (middle - outline[i]).limit_length(0.6))
			places.append(outline[i].lerp(outline[(i + 1) % outline.size()], 0.5).lerp(middle, 0.35))
		var out := 0
		var where := ""
		for place in places:
			var floor_y: float = _layout.floor_y(room)
			for y: float in [0.25, 1.6, 2.75, 5.0]:
				var from := Vector3(place.x, floor_y + y, place.y)
				if not _is_in_air(from, room) or range(node.wall_count()).any(func(wall: int) -> bool: return node.to_wall(wall, place, from.y).y < 0.0):
					continue  # Or it's behind a wall that leans in.
				# Turned a bit from place to place, so that no direction is looked in twice.
				var turn := Basis.from_euler(Vector3(place.x + y, place.y, y))
				for way in ways:
					rays += 1
					var escaped := _escapes(from, turn * way)
					if escaped != Vector3.INF:
						out += 1
						where = "%s, seen from %s" % [escaped.snappedf(0.01), from.snappedf(0.01)]
		_check(out == 0, "%d rays get out of the ship from %s, the last at %s" % [out, room, where])
		rays += _check_floor_and_ceiling(room, outline)
	print("  %d rays looked for gaps" % rays)


## Straight down and up every 8 cm: a gap can be as narrow as a wall's half, which the looks
## in every direction can miss.
func _check_floor_and_ceiling(room: String, outline: PackedVector2Array) -> int:
	var bounds := _bounds(room)
	var rays := 0
	var out := 0
	var where := Vector3.ZERO
	var x := bounds.position.x + 0.03
	while x < bounds.end.x:
		var z := bounds.position.y + 0.03
		while z < bounds.end.y:
			var from := Vector3(x, _layout.floor_y(room) + 0.9, z)
			if Geometry2D.is_point_in_polygon(Vector2(x, z), outline) and _is_in_air(from, room):
				for way: Vector3 in [Vector3.DOWN, Vector3.UP]:
					rays += 1
					var hit := _ray(from, way, 20.0, [])
					if hit.is_empty() or not _is_inside(hit.position):
						out += 1
						where = from
			z += 0.08
		x += 0.08
	_check(out == 0, "%d places in %s have no floor or no ceiling, the last at %s" % [out, room, where.snappedf(0.01)])
	return rays


func _is_in_air(at: Vector3, room: String, skip: Array[RID] = []) -> bool:
	if at.y > _layout.ceiling_y(room, at.z) - 0.05 or room == "bridge" and not _is_behind_glass(at):
		return false
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	query.exclude = skip + _outside_rids()
	query.collision_mask = 1
	return _space.intersect_point(query, 1).is_empty()


## Where a ray leaves the rooms, or INF. It may not reach nothing, nor pass between two rooms
## through a gap and hit the next one from outside.
func _escapes(from: Vector3, way: Vector3) -> Vector3:
	var hit := _ray(from, way, 80.0, [])
	if hit.is_empty():
		return from + way * 80.0
	if hit.collider.owner == null and hit.collider.get_parent().get_parent().name == _room_name:
		return Vector3.INF  # This room's own shell, and no room has a corner to look round.
	var length := from.distance_to(hit.position)
	var step := 0.4
	while step < length:
		var at := from + way * step
		if not _is_inside(at):
			return at
		step += 0.4
	return Vector3.INF if _is_inside(hit.position) else hit.position


## A bit of slack, or a place exactly on the line between two rooms is in neither.
func _is_inside(at: Vector3) -> bool:
	return _is_in_rooms(at) or _is_in_rooms(at + Vector3(0.004, 0, 0.003)) or _is_in_rooms(at - Vector3(0.004, 0, 0.003))


func _is_in_rooms(at: Vector3) -> bool:
	var blister: Dictionary = _layout.data.blister
	if absf(at.x) > _gun_wall() - HALF_WALL and absf(at.x) < blister.reaches_x and Vector2(at.z - blister.z, at.y - blister.y).length() < blister.opening / 2.0 + 0.02:
		return true
	var min_y: float = _layout.ENGINE_BILGE_Y - 0.05 if _layout.in_engine_pit(Vector2(at.x, at.z)) else -0.02
	if at.y < min_y or at.y > _layout.data.tall.values().max() + 0.02:
		return false
	var flat := Vector2(at.x, at.z)
	for room: String in _layout.rooms():
		if at.y > _layout.floor_at(room, flat) - 0.52 and at.y < _layout.ceiling_y(room, at.z) + 0.02 and Geometry2D.is_point_in_polygon(flat, _layout.outline(room)):
			return true
	return false


## The outside (v2_hull.gd): nothing of it reaches into a room, a look at the ship from
## outside always meets it first, and the belly doors open and shut.
func _check_hull() -> void:
	var hull: Node3D = _ship.get_node("Exterior/Hull")
	var inside := 0
	var where := Vector3.ZERO
	# The sky goes with the camera.
	var sky: Node = hull.find_child("Sky", true, false)
	var meshes: Array[Node] = hull.find_children("*", "MeshInstance3D", true, false).filter(
		func(mesh: Node) -> bool: return mesh != sky and not sky.is_ancestor_of(mesh))
	for node: MeshInstance3D in meshes:
		var faces := node.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := node.global_transform * faces[i]
			var b := node.global_transform * faces[i + 1]
			var c := node.global_transform * faces[i + 2]
			var steps := ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.3)
			steps = maxi(steps, 1)
			for u in steps + 1:
				for v in steps + 1 - u:
					var at := a + (b - a) * (float(u) / steps) + (c - a) * (float(v) / steps)
					if _is_in_room_air(at) and not (node.name == "NoseRibs" and (at.z > _layout.data.nose.z - 0.05 or not _is_behind_glass(at, RIB))):
						inside += 1
						where = at
	_check(meshes.size() >= 3 and inside == 0, "%d places of the hull are in a room, the last at %s" % [inside, where.snappedf(0.01)])
	# Whether the line to a place in a room's air meets the hull, with all else taken away. The
	# turrets' hatches plug the hull's two mouths.
	var bodies: Array[Node] = _ship.get_node("Exterior").find_children("*", "StaticBody3D", true, false)
	bodies.append_array([_ship.get_node("TurretPort/Hatch"), _ship.get_node("TurretStarboard/Hatch")])
	var rest: Array[RID] = []
	for body: CollisionObject3D in _ship.find_children("*", "CollisionObject3D", true, false):
		if body not in bodies:
			rest.append(body.get_rid())
	var glazed := _ship.get_node("Rooms").get_children().filter(func(one: Node) -> bool: return one.room == _layout.data.nose.room or not one.windows.is_empty())
	glazed.append_array([_ship.get_node("TurretPort"), _ship.get_node("TurretStarboard")])
	var through := 0
	var rays := 0
	var seen_from := Vector3.ZERO
	for node: Node3D in _ship.get_node("Rooms").get_children():
		var room: String = node.room
		var outline: PackedVector2Array = _layout.outline(room)
		var middle := Vector2.ZERO
		for point in outline:
			middle += point / outline.size()
		var places := PackedVector2Array([middle])
		for point in outline:
			places.append(point.lerp(middle, 0.15))
		for place in places:
			for y: float in [0.2, 1.6, 2.9]:
				var to := Vector3(place.x, _layout.floor_y(room) + y, place.y)
				if not _is_in_room_air(to):
					continue
				for i in DIRECTIONS / 2:
					var up := 1.0 - 2.0 * (i + 0.5) / (DIRECTIONS / 2)
					var way := Vector3(cos(i * 2.39996) * sqrt(1.0 - up * up), up, sin(i * 2.39996) * sqrt(1.0 - up * up))
					rays += 1
					# Or a window's glass, which is the room's own.
					var first := _ray(to + way * 70.0, -way, 70.0, [])
					var pane: bool = not first.is_empty() and glazed.any(func(one: Node) -> bool: return one.is_ancestor_of(first.collider))
					if not pane and _ray(to + way * 70.0, -way, 70.0, rest).is_empty():
						through += 1
						seen_from = to + way * 70.0
	_check(through == 0, "%d looks from outside get past the hull, the last to %s" % [through, seen_from.snappedf(0.01)])
	var door: Node3D = hull.get_node("BellyDoorPort")
	hull.show_open(1.0)
	_check(absf(door.rotation.z) > 1.0, "the belly doors open")
	hull.show_open(0.0)
	_check(is_zero_approx(door.rotation.z), "the belly doors shut")
	print("  %d rays looked at the hull from outside" % rays)


## In a room, over its floor: the hull may run through the hidden slab under one, and in front
## of the bridge's glass.
func _is_in_room_air(at: Vector3) -> bool:
	var flat := Vector2(at.x, at.z)
	var min_y: float = _layout.ENGINE_BILGE_Y - 0.05 if _layout.in_engine_pit(flat) else -0.02
	if at.y < min_y:
		return false
	if not _is_in_rooms(at):
		return false
	if absf(at.x) > _gun_wall() - HALF_WALL and absf(at.x) < _layout.data.blister.reaches_x \
			and Vector2(at.z - _layout.data.blister.z, at.y - _layout.data.blister.y).length() < _layout.data.blister.opening / 2.0 + 0.02:
		return Vector2(at.z - _layout.data.blister.z, at.y - _layout.data.blister.y).length() < WELL  # Where the ball turret rides.
	# Not behind a wall that leans in, nor in a slope that cuts off a corner.
	for node: Node3D in _ship.get_node("Rooms").get_children():
		var room: String = node.room
		if at.y > _layout.floor_at(room, flat) - 0.02 and at.y < _layout.ceiling_y(room, at.z) and Geometry2D.is_point_in_polygon(flat, _layout.outline(room)) \
				and (room != "bridge" or _is_behind_glass(at)) \
				and not _is_behind_lean(node, flat, at.y):
			var query := PhysicsPointQueryParameters3D.new()
			query.position = at
			query.collision_mask = 1
			query.exclude = _outside_rids()
			if _space.intersect_point(query, 1).is_empty():
				return true
	return false


func _is_behind_lean(node: Node3D, at: Vector2, y: float) -> bool:
	var outline: PackedVector2Array = _layout.outline(node.room)
	for wall: int in node.wall_count():
		var local: Vector2 = node.to_wall(wall, at, y)
		if local.y < 0.0 and local.y > -1.5 and local.x > 0.0 and local.x < outline[wall].distance_to(outline[(wall + 1) % outline.size()]):
			return true
	return false


# --- Measuring --------------------------------------------------------------------------

## The hull's bodies. It's closed round the ship, so every point query must skip them.
func _outside_rids() -> Array[RID]:
	var out: Array[RID] = []
	for body: CollisionObject3D in _ship.get_node("Exterior").find_children("*", "StaticBody3D", true, false):
		out.append(body.get_rid())
	return out

func _furniture_rids() -> Array[RID]:
	var out: Array[RID] = []
	for body: CollisionObject3D in _ship.find_children("*", "StaticBody3D", true, false):
		if body.name != "Solids" or body.get_parent().name != "Shell":
			out.append(body.get_rid())
	return out


func _ray(from: Vector3, way: Vector3, length: float, skip: Array[RID]) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + way * length, 1, skip)
	query.hit_from_inside = true
	return _space.intersect_ray(query)


func _reach(from: Vector3, way: Vector3, skip: Array[RID] = []) -> float:
	var hit := _ray(from, way, 50.0, skip)
	return INF if hit.is_empty() else from.distance_to(hit.position)


## Whether a player can stand with the feet there, over the floor.
func _fits(feet: Vector3) -> bool:
	var shape := PhysicsShapeQueryParameters3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = RADIUS
	shape.shape.height = HEIGHT
	shape.transform.origin = feet + Vector3.UP * (HEIGHT / 2.0 + 0.02)
	shape.collision_mask = 1
	return _space.intersect_shape(shape, 1).is_empty()
