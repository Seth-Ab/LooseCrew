extends SceneTree
## Walks the Jerry-Rig v2 with the host's player and real key input, gravity on. Run by
## tools/v2_test.sh, once per PART: "main" and "crew" go through every doorway
## of a deck and back, and so into every room, and "ways" goes round both loops both ways,
## up and down the three ladders, and across the lift's place. It opens each door with E on
## the way in and closes it on the way out, if it hasn't closed by itself, and opens any other door on its way.
##
## Where to walk is worked out from the ship itself: a grid of places where the player's
## shape fits over a floor. So a moved wall or table needs no change here, and one that
## closes a room off is found. The whole way, the player must stay inside the ship.
##
## It doesn't use class names of anything with an autoload in it, because a -s script
## compiles before those exist.

const STEP := 0.2
const OFF_LINES := Vector2(0.013, 0.017)  # A place right on the line between two rooms is in neither.
const RADIUS := 0.35
const HEIGHT := 1.8
const CLEARANCE := 0.03
const LIFT := 0.12  # So that a slope under the feet isn't in the way.
const LOOPS := {
	"main": ["fore", "port", "aft", "starboard", "fore"],
	"crew": ["landing", "gallery_port", "crew_aft", "gallery_starboard", "landing"],
}
const STUCK_S := 1.5
const OPEN_FROM := 0.9  # From where the way goes through a door.
const CLIMB_LIMIT_S := 6.0
const DEFAULT_PORT := 24880

var _layout: Script = load("res://scripts/ship/v2/v2_layout.gd")
var _part := OS.get_environment("PART")
var _player: CharacterBody3D
var _space: PhysicsDirectSpaceState3D
var _grid := {}  # Per deck: AStar3D of the places to stand, as feet positions.
var _failed := false
var _walked := 0.0
var _watching := false
var _been := {}


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/World/Rooms") == null:
		await process_frame
	var port := OS.get_environment("PORT").to_int()
	if root.get_node("Network").host(port if port > 0 else DEFAULT_PORT) != OK:
		_fail("couldn't host")
	for i in 3:
		await physics_frame
	_player = root.get_node("Main/Players/1")
	_space = _player.get_world_3d().direct_space_state
	_check_start()
	for deck: String in ["main", "crew"]:
		_grid[deck] = _make_grid(deck)
	_watching = true
	match _part:
		"main", "crew":
			await _tour(_part)
		"ways":
			await _loops()
			await _pit_and_catwalks()
			await _lift()
			await _ladders()
		_:
			_fail("no part '%s'" % _part)
	if not _failed:
		print("PASS: %s, %.0f m walked" % [_part, _walked])
		quit(0)


func _physics_process(_delta: float) -> bool:
	if _watching and not _failed:
		var feet := _player.global_position
		if not _layout.holds(feet):
			_fail("the player got out of the ship at %s" % feet.snappedf(0.01))
	return false


func _fail(what: String) -> void:
	if not _failed:
		print("FAIL: %s" % what)
		quit(1)
	_failed = true


# --- The parts ----------------------------------------------------------------------------

func _check_start() -> void:
	if not is_equal_approx(_player.global_position.x, _layout.data.starts[0][0]) or _layout.room_at("crew", _flat(_player.global_position)) != "mess":
		_fail("the player starts at %s" % _player.global_position)


## Every doorway of a deck, the nearest one first, each through and back.
func _tour(deck: String) -> void:
	var left: Array = _layout.data.doors.filter(func(door: Dictionary) -> bool: return _layout.deck(door.from) == deck)
	var doors := left.size()
	_teleport_near(deck, _place_in(deck, "fore" if deck == "main" else "mess"))
	while not left.is_empty() and not _failed:
		var here := _flat(_player.global_position)
		left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return here.distance_to(Vector2(a.x, a.z)) < here.distance_to(Vector2(b.x, b.z)))
		var door: Dictionary = left.pop_front()
		var name := "the doorway %s to %s" % [door.from, door.to]
		var sides := _sides_of(door)
		var only: Array[String] = [door.from, door.to]
		await _walk(deck, sides[0], name)
		await _use_door(_door_in(door), true)
		await _walk(deck, sides[1], name, only)
		await _walk(deck, sides[0], name + ", back", only)
		await _use_door(_door_in(door), false)
	var rooms: Array = _layout.rooms().filter(func(room: String) -> bool: return _layout.deck(room) == deck)
	for room: String in rooms:
		if not _been.has(room) and not _failed:
			_fail("never got into %s" % room)
	print("  %d rooms of the %s deck, through %d doorways and back" % [rooms.size(), deck, doors])


## The door in a doorway, or null.
func _door_in(door: Dictionary) -> Node3D:
	for there: Node3D in root.get_node("Main/World/Doors").doors:
		if there.position.is_equal_approx(_layout.door_place(door).origin):
			return there
	return null


## A tap of E on a door: on its leaf to open it, and on the frame to close it.
func _use_door(there: Node3D, open: bool) -> void:
	if there == null or _failed:
		return
	var what := "%s %s" % ["open" if open else "close", there.name]
	if there.open and open:
		return  # Still open from the way here.
	if not there.open and not open:
		return  # Closed by itself already.
	if there.open == open:
		_fail("there was nothing to %s" % what)
	var face := signf(there.to_local(_player.global_position).z) * 0.18  # This side of the frame.
	var post: float = there.width / 2.0 + 0.07
	for x: float in [0.1] if open else [post, -post]:  # Something can stand before one of the posts.
		_face(_flat(_player.global_position).direction_to(_flat(there.to_global(Vector3(x, 0, face)))))
		await _ticks(2)
		if _player.interact_target() == there.body:
			break
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)
		await _ticks(2)
	await _wait(func() -> bool: return there.openness == (1.0 if open else 0.0), 1.0, "to %s" % what)


## Without the hold and the workshop, which are a way across too.
func _loops() -> void:
	for deck: String in LOOPS:
		var loop: Array = LOOPS[deck]
		for way: Array in [loop, _reversed(loop)]:
			_teleport_near(deck, _place_in(deck, way[0]))
			for i in range(1, way.size()):
				# Only the two rooms it's between, or it would take the shorter way round.
				var pair: Array[String] = [way[i - 1], way[i]]
				await _walk(deck, _place_in(deck, way[i]), "the %s deck's loop to %s" % [deck, way[i]], pair)
			if not _failed:
				print("  round the %s deck: %s" % [deck, ", ".join(way)])


## Down the steps to the pilots' desk and back up, and from the observation deck round the gas
## column both ways and onto both platforms.
func _pit_and_catwalks() -> void:
	_teleport_near("crew", _place_in("crew", "mess"))
	for desk: Vector2 in [Vector2(-1.2, -22.95), Vector2(1.2, -22.95)]:
		await _walk("crew", desk, "the pilots' pit")
		if not _failed and absf(_player.global_position.y - _layout.data.nose.pit) > 0.05:
			_fail("not down in the pit at %s" % _player.global_position)
		await _walk("crew", Vector2(1.6, -19.0), "back up out of the pit")
	_teleport_near("crew", Vector2(0, 14.2))
	for stop: Vector2 in [Vector2(-2.5, 17.6), Vector2(-5.7, 16.5), Vector2(-5.7, 20.8), Vector2(-2.5, 17.6), Vector2(0, 20.1), Vector2(2.5, 17.6),
			Vector2(5.7, 20.8), Vector2(5.7, 14.5), Vector2(2.5, 17.6), Vector2(0, 14.2)]:
		await _walk("crew", stop, "the catwalks")
		if not _failed and absf(_player.global_position.y - 3.5) > 0.05:
			_fail("fell off the catwalks at %s" % _player.global_position)
	if not _failed:
		print("  down to the pilots' desk and back, and all over the catwalks")


func _ladders() -> void:
	var toward := {"fore": Vector2(-1, 0), "stern": Vector2(-1, 0), "hold": Vector2(0, 1)}  # The wall it's on.
	var off := {"fore": Vector2(0, 1), "stern": Vector2(0, 1), "hold": Vector2(0, 1)}  # To the deck, at the top.
	for name: String in _layout.data.ladders:
		var ladder: Dictionary = _layout.data.ladders[name]
		var at := Vector2(ladder.x, ladder.z)
		var wall: Vector2 = toward[name]
		var what := "the %s ladder" % name
		# Up, from wherever the floor in front of it starts.
		await _walk_or_go("main", at - wall * (1.45 if name == "stern" else 0.85), what)
		await _climb(what, wall, off[name])
		if _failed:
			return
		var top := _player.global_position
		await _walk("crew", _place_in("crew", ladder.to), "from the top of %s" % what)
		# Down: off the edge beside it, and hold on. The hold's has a gap in the railing.
		var step_off := at - wall * 0.75
		var edge: Vector2 = step_off + off[name] * 1.3
		if name == "hold":
			edge = Vector2(_layout.data.railing.gap.x0 + 0.45, at.y + 0.95)
			step_off = edge - wall * 1.75
		await _walk("crew", edge, "to the top of %s" % what)
		await _descend(what, edge.direction_to(step_off), at)
		if _failed:
			return
		print("  %s: up onto the deck at %s, and back down to %s" % [what, top.snappedf(0.01), _player.global_position.snappedf(0.01)])


## Holds on to the ladder ahead and climbs it, then turns to the deck and walks off it.
func _climb(what: String, wall: Vector2, off: Vector2) -> void:
	_face(wall)
	Input.action_press("grip")
	if not await _wait(_player.is_gripping, 1.0, "to reach %s from the floor" % what):
		return
	Input.action_press("move_forward")
	if not await _wait(func() -> bool: return _player.global_position.y > 3.35, CLIMB_LIMIT_S, "to climb %s" % what):
		return
	_face(off)
	if not await _wait(func() -> bool: return _player._mantle != null, 1.5, "to climb off %s" % what):
		return
	await _wait(func() -> bool: return _player._mantle == null, 1.5, "to get onto the deck from %s" % what)
	Input.action_release("grip")
	Input.action_release("move_forward")
	await _wait(func() -> bool: return _player.is_on_floor() and absf(_player.global_position.y - 3.5) < 0.1, 1.0, "to stand at the top of %s" % what)


func _descend(what: String, way: Vector2, ladder: Vector2) -> void:
	_face(way)
	Input.action_press("move_forward")
	if not await _wait(func() -> bool: return _player.global_position.y < 3.45, 2.0, "to step off to %s" % what):
		return
	Input.action_release("move_forward")
	_face(_flat(_player.global_position).direction_to(ladder))
	Input.action_press("grip")
	if not await _wait(_player.is_gripping, 0.6, "to catch %s on the way down" % what):
		return
	if _player.global_position.y < 1.5:
		_fail("fell to y %.2f before catching %s" % [_player.global_position.y, what])
	Input.action_press("move_back")
	var lowest := [INF, 0]
	await _wait(func() -> bool:
		lowest[1] = lowest[1] + 1 if _player.global_position.y > lowest[0] - 0.005 else 0
		lowest[0] = minf(lowest[0], _player.global_position.y)
		return lowest[1] > 20, CLIMB_LIMIT_S, "to get to the foot of %s" % what)
	Input.action_release("move_back")
	Input.action_release("grip")
	await _wait(func() -> bool: return _player.is_on_floor() and _player.global_position.y < 1.0, 1.5, "to stand at the foot of %s" % what)
	await _walk_or_go("main", _flat(_player.global_position) + (_flat(_player.global_position) - ladder).normalized() * 0.8, "from the foot of %s" % what)


## Across the cargo lift's place in the hold from all round. It's flush with the floor, so nobody
## trips over it or sinks in.
func _lift() -> void:
	const SIDE := 2.2  # From its middle: off it, and still clear of the walls.
	const LEVEL := 0.02
	var lift: Dictionary = _layout.data.lift
	var middle := Vector2(lift.x0 + lift.x1, lift.z0 + lift.z1) / 2.0
	for i in 16:
		if i % 8 == 0:
			continue  # Straight across, the lift's two button posts are in the way (CargoLift).
		var way := Vector2.from_angle(i * TAU / 16.0)
		_teleport(Vector3(middle.x + way.x * SIDE, 0.02, middle.y + way.y * SIDE))
		await _ticks(15)
		_face(-way)
		Input.action_press("move_forward")
		var across := false
		for tick in 120:
			await physics_frame
			var y := _player.global_position.y
			if absf(y) > LEVEL:
				_fail("%.2f m up on the lift's place, at %s" % [y, _player.global_position.snappedf(0.01)])
			across = (_flat(_player.global_position) - middle).dot(-way) > SIDE - 0.1
			if across or _failed:
				break
		Input.action_release("move_forward")
		if not across:
			_fail("didn't get across the lift's place from %s" % (middle + way * SIDE))
		if _failed:
			return
	print("  14 times across the lift's place, level all the way")


# --- Walking --------------------------------------------------------------------------------

## Follows the grid to the free place nearest to `to`, in only these rooms if any are given.
func _walk(deck: String, to: Vector2, what: String, only: Array[String] = []) -> void:
	if _failed:
		return
	var grid: AStar3D = _grid[deck]
	var closed: Array[int] = []
	if not only.is_empty():
		for id in grid.get_point_ids():
			if _layout.room_at(deck, _flat(grid.get_point_position(id))) not in only:
				grid.set_point_disabled(id)
				closed.append(id)
	var start := _nearest(grid, _flat(_player.global_position))
	var goal := _nearest(grid, to)
	var path := grid.get_point_path(start, goal)
	for id in closed:
		grid.set_point_disabled(id, false)
	if _flat(grid.get_point_position(goal)).distance_to(to) > 0.6:
		_fail("there's nowhere to stand near %s (%s)" % [to, what])
		return
	if path.is_empty():
		_fail("no way from %s to %s (%s)" % [_player.global_position.snappedf(0.1), to.snappedf(0.1), what])
		return
	var i := 0
	var since := 0
	var shut := _doors_on(path)
	Input.action_press("move_forward")
	while i < path.size() and not _failed:
		var here := _flat(_player.global_position)
		# On to the next place once this one is near. Two steps ahead keeps it from weaving.
		while i < path.size() and here.distance_to(_flat(path[i])) < (0.3 if i < path.size() - 1 else 0.15):
			i += 1
			since = 0
		if i == path.size():
			break
		if not shut.is_empty() and here.distance_to(shut[0][1]) < OPEN_FROM:
			var ahead: Node3D = shut.pop_front()[0]
			if not ahead.open:
				Input.action_release("move_forward")
				await _use_door(ahead, true)
				Input.action_press("move_forward")
		_face(here.direction_to(_flat(path[i])))
		var before := _player.global_position
		await physics_frame
		_walked += before.distance_to(_player.global_position)
		var room: String = _layout.room_at(deck, _flat(_player.global_position))
		_been[room] = true
		since += 1
		if since > STUCK_S * 60:
			_fail("stuck at %s (%s)" % [_player.global_position.snappedf(0.01), what])
	Input.action_release("move_forward")
	for tick in 8:
		await physics_frame


## The doors that a way goes through, in order, each with where.
func _doors_on(path: PackedVector3Array) -> Array[Array]:
	var out: Array[Array] = []
	for i in range(1, path.size()):
		for door: Node3D in root.get_node("Main/World/Doors").doors:
			var a := door.to_local(path[i - 1])
			var b := door.to_local(path[i])
			if (a.z < 0.0) != (b.z < 0.0) and absf(a.y) < 1.0 and absf(a.x) < door.width / 2.0:
				out.append([door, _flat(path[i])])
	return out


## _walk(), or straight there when that's on a slope where the grid has no places.
func _walk_or_go(deck: String, to: Vector2, what: String) -> void:
	if _flat(_player.global_position).distance_to(to) > 2.0 or absf(_player.global_position.y - _layout.data.floors[deck]) > 1.0:
		if _player.global_position.y > 3.0 and deck == "main":
			_teleport_near(deck, to)  # The ladders come one after another.
		await _walk(deck, to, what)
	_face(_flat(_player.global_position).direction_to(to))
	Input.action_press("move_forward")
	for tick in 60:
		if _flat(_player.global_position).distance_to(to) < 0.1:
			break
		await physics_frame
	Input.action_release("move_forward")
	await _ticks(6)


func _nearest(grid: AStar3D, to: Vector2) -> int:
	var best := -1
	var near := INF
	for id in grid.get_point_ids():
		if not grid.is_point_disabled(id):
			var far := _flat(grid.get_point_position(id)).distance_squared_to(to)
			if far < near:
				near = far
				best = id
	return best


## Every place on a deck where the player can stand, joined to those beside it.
func _make_grid(deck: String) -> AStar3D:
	var doors: Array[RID] = []  # They open.
	for door: Node3D in root.get_node("Main/World/Doors").doors:
		doors.append(door.body.get_rid())
	var grid := AStar3D.new()
	var ids := {}
	var floor_y: float = _layout.data.floors[deck]
	var shape := PhysicsShapeQueryParameters3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = RADIUS + CLEARANCE
	shape.shape.height = HEIGHT - LIFT
	shape.collision_mask = 1
	shape.exclude = doors
	var ship := Rect2()
	for room: String in _layout.rooms():
		ship = ship.merge(_bounds(room))
	for column in range(floori(ship.position.x / STEP), ceili(ship.end.x / STEP)):
		for row in range(floori(ship.position.y / STEP), ceili(ship.end.y / STEP)):
			var at := Vector2(column, row) * STEP + OFF_LINES
			if _layout.room_at(deck, at) == "" and not (deck == "crew" and _layout.on_catwalk(at)):
				continue
			var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, floor_y + 1.0, at.y), Vector3(at.x, floor_y - 1.0, at.y), 1, doors)
			var hit := _space.intersect_ray(ray)
			if hit.is_empty() or hit.position.y > floor_y + 0.05 or hit.normal.y < 0.75:
				continue
			shape.transform.origin = hit.position + Vector3.UP * (LIFT + (HEIGHT - LIFT) / 2.0)
			if not _space.intersect_shape(shape, 1).is_empty():
				continue
			var id := ids.size()
			ids[Vector2i(column, row)] = id
			grid.add_point(id, hit.position)
	for cell: Vector2i in ids:
		for way: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			if not ids.has(cell + way) or not ids.has(cell + Vector2i(way.x, 0)) or not ids.has(cell + Vector2i(0, way.y)):
				continue
			if absf(grid.get_point_position(ids[cell]).y - grid.get_point_position(ids[cell + way]).y) < 0.3:
				grid.connect_points(ids[cell], ids[cell + way])
	print("  %d places to stand on the %s deck" % [ids.size(), deck])
	return grid


func _bounds(room: String) -> Rect2:
	var out := Rect2(_layout.outline(room)[0], Vector2.ZERO)
	for point: Vector2 in _layout.outline(room):
		out = out.expand(point)
	return out


## The middle of a room.
func _place_in(deck: String, room: String) -> Vector2:
	var middle := Vector2.ZERO
	var outline: PackedVector2Array = _layout.outline(room)
	for point in outline:
		middle += point / outline.size()
	return middle


## 0.7 m in front of a doorway and behind it: in its first room, then in the other.
func _sides_of(door: Dictionary) -> Array[Vector2]:
	var at := Vector2(door.x, door.z)
	for way: Vector2 in [Vector2(0.7, 0), Vector2(0, 0.7)]:
		for turn: float in [1.0, -1.0]:
			if _layout.room_at(_layout.deck(door.from), at + way * turn) == door.from \
					and _layout.room_at(_layout.deck(door.to), at - way * turn) == door.to:
				return [at + way * turn, at - way * turn]
	_fail("can't tell the sides of the doorway %s to %s" % [door.from, door.to])
	return [at, at]


func _reversed(list: Array) -> Array:
	var out := list.duplicate()
	out.reverse()
	return out


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func _face(way: Vector2) -> void:
	_player.reset_look(atan2(-way.x, -way.y), 0.0)


func _teleport(to: Vector3) -> void:
	_player.global_position = to
	_player.velocity = Vector3.ZERO


## To the free place nearest to `to`.
func _teleport_near(deck: String, to: Vector2) -> void:
	_teleport(_grid[deck].get_point_position(_nearest(_grid[deck], to)) + Vector3.UP * 0.02)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _wait(true_when: Callable, limit_s: float, what: String) -> bool:
	for i in roundi(limit_s * 60):
		if _failed:
			return false
		if true_when.call():
			return true
		await physics_frame
	_fail("didn't manage %s (at %s)" % [what, _player.global_position.snappedf(0.01)])
	return false
