extends SceneTree
## Checks what the Jerry-Rig v2 draws (V2View), without a session. Run by tools/doors_test.sh,
## once per DOORS: "shut", "open", or a number for a mix of both that's the same each time.
##
## From places all over every room it looks in every direction, with rays in the built ship and
## not with the way V2View works it out. Whatever a ray meets must be drawn. And on what it
## meets, every lamp must be on that has a clear line to it. So nothing in view is ever
## missing or darker than with everything drawn.
##
## With all doors shut it also checks the doors themselves: no gap around them, and on both
## sides a sign that says what's behind.

const SHIP := "res://scenes/ship/jerry_rig_v2.tscn"
const DIRECTIONS := 260
const FAR := 80.0
const LIT_EVERY := 3  # Every so many rays, the lamps are checked where it ends.
const EYES: Array[float] = [0.3, 1.6, 2.7]
const HIGH := 5.6  # Over the floor, in the rooms two decks tall.

var _layout: Script = load("res://scripts/ship/v2/v2_layout.gd")
var _state := OS.get_environment("DOORS")
var _failures := 0
var _ship: Node3D
var _view: Node
var _doors: Node3D
var _space: PhysicsDirectSpaceState3D
## The turrets turn these on and off themselves, for a gunner, a move and a shot.
const OWN_LIGHTS: Array[String] = ["CockpitLight", "BeaconLight", "FlashLight"]

var _lamps: Array[Node] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_ship = load(SHIP).instantiate()
	_ship.get_node("Exterior").free()  # Closed round the rooms: it would answer every point query.
	root.add_child(_ship)
	_view = _ship.get_node("View")
	_view.set_process(false)  # This says where the eyes are.
	_doors = _ship.get_node("Doors")
	# The loading bay's and the lift's own lamps aren't V2View's: CargoLift has them on when they show.
	_lamps = _ship.find_children("*", "Light3D", true, false).filter(func(lamp: Node) -> bool: return not _ship.get_node("CargoLift").is_ancestor_of(lamp) and String(lamp.name) not in OWN_LIGHTS)
	seed(_state.hash())
	for i in _doors.doors.size():
		_doors.doors[i].jump(_state == "open" or _state != "shut" and randf() < 0.5)
	for i in 3:
		await physics_frame
	_space = root.world_3d.direct_space_state
	_look_round()
	_check_whole()
	if _state == "shut":
		_check_shut_doors()
		_check_signs()
	if _failures == 0:
		print("PASS: nothing in view is missing or dark with the doors %s" % ("as %s" % _state if _state.is_valid_int() else _state))
	quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> bool:
	if not ok:
		_failures += 1
		if _failures <= 20:
			print("FAIL: " + what)
	return ok


# --- Looking ------------------------------------------------------------------------------

func _look_round() -> void:
	var ways := PackedVector3Array()
	for i in DIRECTIONS:
		var y := 1.0 - 2.0 * (i + 0.5) / DIRECTIONS
		ways.append(Vector3(cos(i * 2.39996) * sqrt(1.0 - y * y), y, sin(i * 2.39996) * sqrt(1.0 - y * y)))
	var places := 0
	var drawn := 0
	var lit := 0
	var most := 0
	for room: String in _layout.rooms():
		for eye in _places_in(room):
			places += 1
			_view.update(eye)
			var on := _lamps.filter(func(lamp: Node3D) -> bool: return _is_on(lamp) and not "shown" in lamp).size()
			drawn += _rooms_drawn()
			lit += on
			most = maxi(most, _rooms_drawn())
			_check(on > 0, "no lamp is on at %s in %s" % [eye, room])
			var turn := Basis.from_euler(Vector3(eye.x + eye.y, eye.z, eye.y))
			for i in ways.size():
				_look(eye, turn * ways[i], room, i % LIT_EVERY == 0)
			var here: String = _layout.room_of(eye)
			if _state == "shut" and _is_closed_room(here):
				# Out through its own window, there may be another room behind one of the ship's.
				var others := _ship.get_node("Rooms").get_children().filter(func(one: Node3D) -> bool: return one.visible and one.room != here)
				_check(others.all(func(one: Node3D) -> bool: return _has_window(here) and _has_window(one.room)),
					"%d rooms are drawn from inside %s with its doors shut" % [_rooms_drawn(), here])
	_check(places > 300, "only %d places looked from" % places)
	print("  from %d places: %.1f of %d rooms drawn on average, at most %d, and %.1f of %d lamps on" % [
		places, float(drawn) / places, _layout.rooms().size(), most, float(lit) / places, _lamps.size()])


## Whether doors are the only way to look out of a room.
func _is_closed_room(room: String) -> bool:
	return room not in ["", "engine", "observation", "hold"] and _layout.doorways(room).all(func(door: Dictionary) -> bool: return not door.open)


func _has_window(room: String) -> bool:
	return room == _layout.data.nose.room or room in _layout.data.blister.rooms \
		or _ship.get_node("Rooms").get_children().any(func(one: Node3D) -> bool: return one.room == room and not one.windows.is_empty())


func _rooms_drawn() -> int:
	return _ship.get_node("Rooms").get_children().filter(func(room: Node3D) -> bool: return room.visible).size()


## The middle, near every corner, by every doorway and in it, at several heights, where there's air.
func _places_in(room: String) -> PackedVector3Array:
	var outline: PackedVector2Array = _layout.outline(room)
	var middle := Vector2.ZERO
	for point in outline:
		middle += point / outline.size()
	var flat := PackedVector2Array([middle])
	for point in outline:
		flat.append(point + (middle - point).limit_length(0.5))
	for door: Dictionary in _layout.data.doors:
		if door.from == room:
			var place: Transform3D = _layout.door_place(door)
			for into: float in [-0.9, -0.33, -0.05, 0.05, 0.33, 0.9]:
				var at := place * Vector3(door.width * 0.3, 0, into)
				flat.append(Vector2(at.x, at.z))
	var out := PackedVector3Array()
	var heights := EYES + ([HIGH] if _layout.is_tall(room) else [])
	for at in flat:
		for y: float in heights:
			var eye := Vector3(at.x, _layout.floor_y(room) + y, at.y)
			var query := PhysicsPointQueryParameters3D.new()
			query.position = eye
			query.collision_mask = 1
			if eye.y < _layout.ceiling_y(room, at.y) - 0.1 and _space.intersect_point(query, 1).is_empty():
				out.append(eye)
	return out


func _look(eye: Vector3, way: Vector3, room: String, check_lamps: bool) -> void:
	var hit := _ray(eye, eye + way * FAR)
	if hit.is_empty() or not hit.collider.is_inside_tree():
		return
	_check(hit.collider.is_visible_in_tree(), "%s isn't drawn, seen at %s from %s in %s" % [
		_ship.get_path_to(hit.collider), hit.position.snappedf(0.01), eye.snappedf(0.01), room])
	if not check_lamps:
		return
	var at: Vector3 = hit.position + hit.normal * 0.01
	for lamp: OmniLight3D in _lamps:
		if _is_on(lamp) or lamp.global_position.distance_to(at) > lamp.omni_range or hit.normal.dot(lamp.global_position - at) <= 0.0:
			continue
		_check(not _ray(at, lamp.global_position).is_empty(), "%s/%s is off, but it shines on %s, seen from %s in %s" % [
			lamp.get_parent().name, lamp.name, at.snappedf(0.01), eye.snappedf(0.01), room])


## Whether a lamp is drawn, or for an alarm light, would be in an alarm.
func _is_on(lamp: Light3D) -> bool:
	return lamp.shown and lamp.get_parent_node_3d().is_visible_in_tree() if "shown" in lamp else lamp.is_visible_in_tree()


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## From outside the ship its hull is drawn, and every room with a window that faces whoever looks.
## Switched off, everything is.
func _check_whole() -> void:
	var rooms: int = _layout.rooms().size()
	var frames: Script = load("res://scripts/ship/v2/v2_window_frames.gd")
	var faced := {}
	for outside: Vector3 in [Vector3(0, 30, 0), Vector3(0, -5, -12), Vector3(0, -12, 7), Vector3(20, 2, 0), Vector3(-20, 2, 0), Vector3(-14, 6, -30), Vector3(0, 5, -36), Vector3(18, 9, 16)]:
		_view.update(outside)
		_check(_view.seen.has(_view.OUT), "the hull isn't drawn from outside, at %s" % outside)
		_check(_rooms_drawn() < rooms, "every room is drawn from outside, at %s" % outside)
		for room: Node3D in _ship.get_node("Rooms").get_children():
			for window: Dictionary in room.windows:
				var spot: Dictionary = frames.place(room.room, window)
				if (outside - (spot.middle as Vector3)).dot(spot.into) < -0.5:
					faced[room.room] = true
					_check(room.visible, "%s isn't drawn behind its window, from outside at %s" % [room.room, outside])
	_check(faced.size() >= 5, "only %d rooms with a window were looked into" % faced.size())
	_view.update(Vector3(0, 5, -36))
	_check(_ship.get_node("Rooms/Bridge").visible, "the bridge isn't drawn behind its window")
	# In the loading bay, on the lift and beside it.
	for below: Vector3 in [Vector3(0, -5, 7), Vector3(1.2, -0.6, 8.5), Vector3(-5, -5, 3)]:
		_view.update(below)
		_check(_ship.get_node("Rooms/Hold").is_visible_in_tree() and _rooms_drawn() < rooms, "%d rooms are drawn from under the hold, at %s" % [_rooms_drawn(), below])
	_view.update(Vector3(0, 5.1, -12.0))
	_check(_rooms_drawn() < rooms, "every room is drawn from the mess")
	_view.enabled = false
	_view.update(Vector3(0, 5.1, -12.0))
	_check(_rooms_drawn() == rooms and _lamps.all(func(lamp: Node3D) -> bool: return _is_on(lamp)), "switched off, it still hides something")
	_view.enabled = true


# --- The doors ----------------------------------------------------------------------------

func _check_shut_doors() -> void:
	for door: Node3D in _doors.doors:
		for side: float in [-1.0, 1.0]:
			for i in 23:
				for j in 23:
					var at := Vector3((i / 22.0 - 0.5) * (door.width - 0.004), 0.002 + j / 22.0 * (door.height - 0.004), side * 0.13)
					var hit := _ray(door.to_global(at), door.to_global(at * Vector3(1, 1, -1)))
					if hit.is_empty() or hit.collider != door.body:
						_check(false, "there's a gap in %s at %s" % [door.name, at.snappedf(0.01)])


## Over the doorway, on the side of the wall where people come from.
func _check_signs() -> void:
	# Every room (finished and gray) records its door signs in `signs`.
	var signs := _ship.get_node("Rooms").find_children("*", "Label3D", true, false).map(func(label: Label3D) -> Dictionary:
		return {"text": label.text, "at": label.global_position})
	for room: Node3D in _ship.get_node("Rooms").get_children():
		signs.append_array(room.signs)
	for door: Node3D in _doors.doors:
		for way: Array in [[-1.0, door.to], [1.0, door.from]]:
			var found := signs.filter(func(one: Dictionary) -> bool:
				var at := door.to_local(one.at)
				return one.text == _layout.title(way[1]) and at.z * way[0] > 0.1 and absf(at.z) < 0.4 and absf(at.x) < 0.1 and at.y > door.height)
			_check(found.size() == 1, "%d signs say %s over %s" % [found.size(), _layout.title(way[1]), door.name])
	print("  %d doors without a gap, with a sign on both sides" % _doors.doors.size())
