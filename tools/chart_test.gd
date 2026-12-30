extends SceneTree
## The players of tools/chart_test.sh, one per ROLE: "host", "client" and "late", and
## "looks", which checks every screen, map and page without a session. The client plots with real
## key events, and with mouse movement through Player._mouse_moved() (a headless mouse can't
## be captured). They wait for each other with the bots' words (Player._bot_tell()), not
## for fixed times.
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 30.0
const STEP_PIXELS := 45.0  # TurnControl.PIXELS_PER_STEP
## Trips go this many times faster: 10 parsecs in 11 minutes are then 16.5 s.
const TRAVEL_SCALE := 40.0

var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _chart: Node3D
var _ship: Node
var _board: Node
var _smallest := INF
## Where to stand, worked out from what's aboard.
var _at_wing: Vector3
var _at_lever: Vector3


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while get_first_node_in_group("star_chart") == null:
		await process_frame
	await process_frame
	_chart = get_first_node_in_group("star_chart")
	_ship = get_first_node_in_group("ship_state")
	_board = get_first_node_in_group("contract_board")
	_at_wing = _by_desk(-1.67, 1.04)
	_at_lever = _by_desk(-0.4, 0.85)
	if _v2():  # Aboard the v2 the chart and the lever are worked from the pilots' pit.
		var layout: Script = load("res://scripts/ship/v2/v2_layout.gd")
		for spot: Vector3 in [_at_wing, _at_lever]:
			_check(layout.in_pit(Vector2(spot.x, spot.z)) and absf(spot.y - layout.data.nose.pit) < 0.1, "%s isn't in the pilots' pit" % spot)
	if _role == "looks":
		await _looks()
		_finish()
		return
	if _role == "host":
		load("res://scripts/ship/ship_state.gd").travel_scale = TRAVEL_SCALE
		root.get_node("Network").host(_port)
	else:
		root.get_node("Network").join("127.0.0.1", _port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	match _role:
		"host":
			await _host()
		"client":
			await _client()
		"late":
			await _late()
	_finish()


func _finish() -> void:
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- Without a session -----------------------------------------------------------------

func _looks() -> void:
	var map: Resource = _ship.MAP
	var engines: Node = get_first_node_in_group("engine_system")
	var screens := 0
	var most := 0
	_board.state = {"offers": ["recycler"], "showing": "recycler", "taken": "recycler"}
	for from: String in map.places():
		# Every heading in the book meets its place, and no two are close.
		var next: Array = _chart.next_places(from)
		_check(not next.is_empty(), "%s has no headings" % from)
		_chart.course = PackedStringArray([from])
		_ship.place = from
		for to: String in next:
			var exact: int = _chart.heading_to(from, to)
			for off in range(-2, 3):
				_set_heading(posmod(exact + off, 360))
				_check(_chart.target().place == to, "heading %d from %s doesn't meet %s" % [exact + off, from, to])
			for off in [-3, 3]:
				_set_heading(posmod(exact + off, 360))
				_check(_chart.target().place != to, "heading %d from %s meets %s" % [exact + off, from, to])
		# The map from there at every zoom, with the line on each place and on none.
		for zoom in 4:
			_chart._zoom.value = zoom
			for to: String in next + [""]:
				_set_heading(_chart.heading_to(from, to) if to else _empty_heading(from))
				var text := await _drawn()
				screens += 1
				var what := "the chart from %s at zoom %d, line on %s" % [from, zoom, to]
				_check_fits(what)
				_check(("Add: %s" % map.place_name(to)) in text if to else "No " in text, "%s says: %s" % [what, text])
				_check_map(what)
				for line_map: Node3D in [_chart.projection] + get_nodes_in_group("chart_projections"):
					_check_line(line_map, what, from, to)
				if zoom == 0:
					_check(_chart.projection.names().size() == map.places().size(), "%s names only %s" % [what, _chart.projection.names()])
		_chart._zoom.value = 0
		# Every course from there, parked, with the engines off, dry, and on the way.
		for to: String in map.places():
			if to == from:
				continue
			for route: PackedStringArray in map.routes(from, to):
				most = maxi(most, route.size() - 1)
				_chart.course = route
				for way: String in ["parked", "off", "dry", "going"]:
					engines.state.bays[0].on = way != "off"
					engines.state.fuel = 0.0 if way == "dry" else 40.0
					if way == "going":
						_ship.contract_id = "recycler"
						_ship.route = route
						_ship.phase = 1
						_ship._covered = map.parsecs(route) * 0.6
					var text := await _drawn()
					screens += 1
					var what := "the course %s, %s" % [">".join(route), way]
					_check_fits(what)
					_check_map(what)
					var wanted: Array = {"parked": ["Whole trip", "%d" % map.parsecs(route)], "off": ["Engines off"],
						"dry": ["Out of gas"], "going": ["What's left", "On the way"]}[way]
					for i in range(1, route.size()):
						wanted.append("%d %s" % [i, map.place_name(route[i])])
					for part: String in wanted:
						_check(part in text, "%s doesn't say '%s': %s" % [what, part, text])
				_ship.phase = 0
				_ship.contract_id = ""
				_ship.route = PackedStringArray()
				_ship._covered = 0.0
	engines.reset()
	# An alarm, with as many failures as fit.
	for failures in [1, 2, 3]:
		var system := FakeSystem.new()
		system.add_to_group("ship_systems")
		root.add_child(system)
		var text := await _drawn()
		_check(text.begins_with("ALARM") and text.count("failed") == failures and not "Heading" in text, "%d alarms show as: %s" % [failures, text])
		_check_fits("%d alarms" % failures)
	for map_: Node3D in [_chart.projection] + get_nodes_in_group("chart_projections"):
		_check(not map_.visible, "the map at %s is still there in an alarm" % map_.global_position)
	_check(_chart.add_problem() == "not during an alarm" and _chart.undo_problem() == "not during an alarm", "the course can change in an alarm")
	await _pages(map)
	if _v2():
		await _check_pit()
	print("CHECK %d screens, courses of up to %d legs" % [screens, most])
	print("  names on the map at least %.1f degrees tall from the wing" % _smallest)


## A heading from here that's far from every place.
func _empty_heading(from: String) -> int:
	for heading in 360:
		if _ship.MAP.places().all(func(id: String) -> bool:
				return id == from or absf(wrapf(heading - _chart.heading_to(from, id), -180.0, 180.0)) > 8.0):
			return heading
	return 0


## The code book's page for every place: the right headings, on the paper, not over each other.
func _pages(map: Resource) -> void:
	var book: Node3D = load("res://scenes/items/code_book.tscn").instantiate()
	root.add_child(book)
	book.freeze = true
	book.set_process(false)
	var paper := Rect2(-book.SIZE.x / 2.0, book.ABOVE - book.SIZE.y, book.SIZE.x, book.SIZE.y).grow(-0.008)
	for from: String in map.places():
		book.open_at(from)
		await process_frame
		var boxes: Array[Rect2] = []
		for line: Label3D in book._lines:
			var box := line.transform * line.get_aabb()
			var at := Rect2(box.position.x, box.position.y, box.size.x, box.size.y)
			_check(at.size.y > 0.005 and paper.encloses(at), "%s's page: '%s' runs off the paper, at %s" % [from, line.text, at])
			for other in boxes:
				_check(not at.grow_individual(0.003, -0.006, 0.003, -0.006).intersects(other), "%s's page: '%s' is over another line" % [from, line.text])
			boxes.append(at)
		_check(map.place_name(from) in book.text(), "%s's page doesn't say so" % from)
		for to: String in _chart.next_places(from):
			_check("%s | %03d" % [map.place_name(to), _chart.heading_to(from, to)] in book.text(), "%s's page doesn't have %s: %s" % [from, to, book.text()])
	book.free()


func _set_heading(to: int) -> void:
	_chart.wheels[0].value = to / 100
	_chart.wheels[1].value = to / 10 % 10
	_chart.wheels[2].value = to % 10
	_check(_chart.heading() == to, "the wheels show %d, not %d" % [_chart.heading(), to])


func _drawn() -> String:
	_chart._process(0.0)
	await process_frame
	await process_frame
	return _chart.screen.text()


## No text is cut off, off the screen, or on top of other text.
func _check_fits(what: String) -> void:
	var screen: Control = _chart.screen
	var glass := Rect2(Vector2.ZERO, screen.SIZE).grow(-15.0)
	_check(not screen.written.is_empty(), "%s: the screen is blank" % what)
	for i in screen.written.size():
		var entry: Array = screen.written[i]
		_check(glass.encloses(entry[1]), "%s: '%s' is off the screen, at %s" % [what, entry[0], entry[1]])
		_check(entry[2].grow(1.5).encloses(entry[1]), "%s: '%s' doesn't fit its place" % [what, entry[0]])
		for other: Array in screen.written.slice(0, i):
			_check(not entry[1].grow(-4.0).intersects(other[1].grow(-4.0)), "%s: '%s' is over '%s'" % [what, entry[0], other[0]])


## Each map as someone beside it sees it, worked out from what's drawn and not from how
## ChartProjection lays it out: no name is over another, a place or the sun, and each is
## tall enough to read. The wing's map is seen from the wing, and aboard the v2 the big one
## over the star projector from where someone stands at its pedestal.
func _check_map(what: String) -> void:
	_check_map_from(_chart.projection, _at_wing + Vector3.UP * 1.6, what)
	for copy: Node3D in get_nodes_in_group("chart_projections"):
		_check_map_from(copy, _at_pedestal(copy) + Vector3.UP * 1.6, what + ", at the pedestal")


func _check_map_from(map: Node3D, eyes: Vector3, what: String) -> void:
	_check(map.visible, "%s: there's no map" % what)
	var view := Transform3D(Basis.looking_at(map.global_position - eyes), eyes).affine_inverse()
	var boxes := {}
	for id: String in map.names():
		var label: Label3D = map._labels[id]
		var box := _seen(view * label.global_transform, label.get_aabb())
		_smallest = minf(_smallest, rad_to_deg(atan(box.size.y)))
		_check(rad_to_deg(atan(box.size.y)) > 1.4, "%s: %s is only %.2f degrees tall" % [what, id, rad_to_deg(atan(box.size.y))])
		for other: String in boxes:
			_check(not box.intersects(boxes[other]), "%s: the name of %s is over that of %s" % [what, id, other])
		boxes[id] = box
	for id: String in map.names():
		var round_: Vector3 = Vector3.ONE * map._radius(id) * 0.8
		var place := _seen(view * map.global_transform, AABB(map._place(id) - round_, round_ * 2.0))
		for other: String in boxes:
			_check(not place.intersects(boxes[other]), "%s: the name of %s is over %s" % [what, other, id])


## Where someone's feet are who stands at the big map's pedestal: as far off as at the wing.
func _at_pedestal(copy: Node3D) -> Vector3:
	var at: Vector3 = copy.get_parent().global_transform * Vector3(0, 0, copy.EYE.z)
	var layout: Script = load("res://scripts/ship/v2/v2_layout.gd")
	return Vector3(at.x, layout.floor_at("bridge", Vector2(at.x, at.z)), at.z)


## Aboard the v2: a player fits where the pedestal's checks look from, and from the pilots'
## pit nothing but the desk itself is between their eyes and its two screens.
func _check_pit() -> void:
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = _chart.get_world_3d().direct_space_state
	for copy: Node3D in get_nodes_in_group("chart_projections"):
		var body := PhysicsShapeQueryParameters3D.new()
		body.shape = CapsuleShape3D.new()
		body.shape.radius = 0.35
		body.shape.height = 1.8
		body.transform.origin = _at_pedestal(copy) + Vector3.UP * 0.93
		body.collision_mask = 1
		var hits := space.intersect_shape(body)
		_check(hits.is_empty(), "nobody can stand at the pedestal, for %s" % [hits.map(func(hit: Dictionary) -> String: return hit.collider.name)])
	var desk: Node3D = root.find_child("BridgeConsole", true, false)
	for pair: Array in [[_by_desk(0.0, 0.85), desk.get_node("Glass")], [_at_wing, _chart.get_node("Glass")]]:
		var glass: MeshInstance3D = pair[1]
		var eyes: Vector3 = pair[0] + Vector3.UP * 1.6
		var at: Vector3 = glass.global_transform * glass.get_aabb().get_center()
		var ray := PhysicsRayQueryParameters3D.create(eyes, at, 1)
		var hit := space.intersect_ray(ray)
		_check(hit.is_empty() or desk == hit.collider or desk.is_ancestor_of(hit.collider),
			"%s is hidden from the pit by %s" % [glass.get_path(), hit.get("collider")])


func _v2() -> bool:
	return root.find_child("CargoLift", true, false) != null


## A spot by the pilot's desk, `right` of its middle and `off` from it, on the floor there.
func _by_desk(right: float, off: float) -> Vector3:
	var at: Vector3 = (root.find_child("BridgeConsole", true, false) as Node3D).global_transform * Vector3(right, 0, off)
	var floor_y := 0.0
	if _v2():
		floor_y = load("res://scripts/ship/v2/v2_layout.gd").floor_at("bridge", Vector2(at.x, at.z))
	return Vector3(at.x, floor_y + 0.05, at.z)


## Where a box is in a view, by the tangents of the angles from its middle.
func _seen(to_view: Transform3D, box: AABB) -> Rect2:
	var seen := Rect2()
	for i in 8:
		var at := to_view * box.get_endpoint(i)
		var spot := Vector2(at.x, at.y) / -at.z
		seen = Rect2(spot, Vector2.ZERO) if i == 0 else seen.expand(spot)
	return seen


## The line on the map runs along the heading, from the foot of the last place, and ends at
## the foot of the one it meets.
func _check_line(map: Node3D, what: String, from: String, to: String) -> void:
	var way: Vector2 = map.line[1] - map.line[0]
	_check(map.line[0].distance_to(map.foot_of(from)) < 0.001, "%s: the line doesn't start at %s" % [what, from])
	# The plane is as much narrower than TubeScreen's map across as along.
	_check(way.length() > 0.02 and absf(angle_difference(Vector2.UP.angle_to(way), deg_to_rad(_chart.heading()))) < deg_to_rad(0.6),
		"%s: the line goes to %.1f, not %d" % [what, rad_to_deg(Vector2.UP.angle_to(way)), _chart.heading()])
	if to:
		_check(map.line[1].distance_to(map.foot_of(to)) < 0.001, "%s: the line doesn't end at %s" % [what, to])


# --- The players ------------------------------------------------------------------------

func _host() -> void:
	_board.host_take("recycler")
	await _until(_player._bot_told.bind("compared"), "\"compared\", which comes after all of the plotting", LIMIT_S * 2.0)
	_check(_course() == "berth>lantern>depot", "the host has the client's course: %s" % _course())
	print("CHECK start the late joiner")
	await _until(func() -> bool: return _player._bot_all_told("same", 2), "both to have the same chart")
	# The chart follows the thrusters.
	var engines: Node = get_first_node_in_group("engine_system")
	_player._bot_teleport(_player._bot_at_thruster())
	await _seconds(0.2)
	engines.request_lever(0, false)
	await _until(func() -> bool: return _player._bot_all_told("off", 2), "both to see the engines off")
	engines.request_lever(0, true)
	await _until(func() -> bool: return _player._bot_all_told("on", 2), "both to see them on")
	# An alarm.
	get_first_node_in_group("ship_systems").host_fail()
	await _shows("ALARM")
	await _until(func() -> bool: return _player._bot_all_told("alarm", 2), "both to see the alarm")
	_check(_course() == "berth>lantern>depot", "a press in an alarm changed the course: %s" % _course())
	_player._bot_named("Cartridge1").host_set_spent(false)
	_tell("fixed")
	await _until(_ship.is_travelling, "the ship to leave")
	_check(">".join(_ship.route) == "berth>lantern>depot", "it flies the course, not the shortest way: %s" % _ship.route)
	await _until(func() -> bool: return _player._bot_all_told("moving", 2), "both to see it move")
	await _arrived()
	await _until(func() -> bool: return _player._bot_all_told("final", 2), "both to finish")
	_final()


## Does everything alone, from the hook to the lever.
func _client() -> void:
	await _until(func() -> bool: return get_nodes_in_group("items").any(func(i: Node) -> bool: return i.name == "CodeBook1"), "the code book")
	var book: Node3D = _player._bot_named("CodeBook1")
	await _until(func() -> bool: return _board.state.taken == "recycler", "the job")
	_check(book.is_visible_in_tree() and book.net_socket == "CodeBookHook", "the code book hangs on its hook")
	await _refused("plot a course on the star chart first")

	# A press with the line on nothing does nothing, and neither does Undo.
	await _press("AddLeg", "Add leg: no place on this heading")
	await _press("UndoLeg", "Undo leg: no course yet")
	_check(_course() == "berth", "there's no course yet: %s" % _course())

	await _aim(_player._bot_in_front(root.find_child("CodeBookHook", true, false), 1.2), book)
	_e(true)
	await _until(func() -> bool: return book.net_holder == _player.peer_id(), "to take the code book")
	_e(false)

	# The short way, and what it takes.
	await _plot(book, "Halfway Depot", "berth>depot")
	await _shows("Whole trip | 6 | 18 | 6")
	await _shows("In reach")
	_check(_chart._shown.legs[0].rocks and _chart._shown.legs[0].fuel, "the short way has rocks, and fuel at its end")
	_check(_ship.leave_problem() == "", "the ship could leave on the short way: %s" % _ship.leave_problem())
	await _press("UndoLeg", "E: take off the leg to Halfway Depot")
	await _until(func() -> bool: return _course() == "berth", "the leg to be off again")

	# The long way. The book turns to the next page by itself.
	await _plot(book, "Lantern Stop", "berth>lantern")
	await _refused("the course doesn't end at Halfway Depot")
	await _plot(book, "Halfway Depot", "berth>lantern>depot")
	await _shows("Whole trip | 10 | 30 | 11")
	_check(not _chart._shown.legs.any(func(leg: Dictionary) -> bool: return leg.rocks), "the long way has no rocks")

	await _turn_to("ChartZoom", 1)
	# Lost, far away. It comes back while the rest goes on.
	_player._bot_teleport(_player._bot_at_recycler())
	await _until(_stands, "the host to see it in the corridor")
	book.request_release(_player.hand_transform(), Vector3.ZERO)
	await _until(func() -> bool: return book.net_state == 0, "the code book to be loose")
	_tell("compared")
	await _until(func() -> bool: return _player._bot_told("same"), "the late joiner")
	_state()
	_tell("same")
	await _watch_engines()

	await _shows("ALARM")
	await _press("UndoLeg", "Undo leg: not during an alarm")
	_check(_course() == "berth>lantern>depot", "Undo works in an alarm: %s" % _course())
	_tell("alarm")
	await _told("fixed")
	await _until(func() -> bool: return get_first_node_in_group("ship_systems").working, "the alarm to end")
	await _until(func() -> bool: return book.net_socket == "CodeBookHook", "the lost code book to come back to its hook")

	await _aim(_at_lever, get_first_node_in_group("flight_lever"))
	_check(_player.hud_state().hint == "Hold E: leave for Halfway Depot", "the lever says: %s" % _player.hud_state().hint)
	_e(true)
	await _until(_ship.is_travelling, "the ship to leave")
	_e(false)
	await _press("UndoLeg", "Undo leg: the course is locked until the ship arrives")
	await _press("AddLeg", "Add leg: the course is locked until the ship arrives")
	_check(_course() == "berth>lantern>depot", "the course changed on the way: %s" % _course())
	await _moving()
	await _arrived()
	await _last()


func _late() -> void:
	await _until(func() -> bool: return _chart.course.size() > 1, "the course")
	_check(_chart.heading() == 197 and _chart._zoom.value == 1, "the late joiner's wheels and zoom: %s" % _chart.describe())
	await _shows("Whole trip | 10 | 30 | 11")
	await _shows("The job goes to Halfway Depot")  # The job can come after the course.
	_state()
	_tell("same")
	await _watch_engines()
	await _shows("ALARM")
	_tell("alarm")
	await _until(_ship.is_travelling, "the ship to leave")
	await _moving()
	await _arrived()
	await _last()


# --- What they do ------------------------------------------------------------------------

## One leg: reads the heading in the book, sets the wheels and presses Add.
func _plot(book: Node3D, to: String, want: String) -> void:
	var from := Time.get_ticks_msec()
	await _until(func() -> bool: return book.page == _chart.next_from() and to in book.text(), "the page with %s" % to)
	var page: PackedStringArray = book.text().split(" | ")
	var digits := page[page.rfind(to) + 1]
	_check(digits.length() == 3 and digits.is_valid_int(), "the book's heading to %s is '%s'" % [to, digits])
	for i in 3:
		await _turn_to(["HeadingHundreds", "HeadingTens", "HeadingOnes"][i], digits[i].to_int())
	_check(_chart.heading() == digits.to_int(), "the wheels are at %d, not %s" % [_chart.heading(), digits])
	await _shows("Add: %s" % to)
	await _press("AddLeg", "E: add the leg to %s" % to)
	await _until(func() -> bool: return _course() == want, "the course to be %s" % want)
	print("CHECK a leg in %.1f s" % ((Time.get_ticks_msec() - from) / 1000.0))


## Holds E on a wheel or the zoom dial and turns it with the mouse, the shorter way round.
func _turn_to(what: String, to: int) -> void:
	var control: Node = _chart.get_node(what)
	var by := to - int(control.value)
	if by == 0:
		return
	if "lean" in control:
		by = wrapi(by, -floori(control.steps / 2.0), ceili(control.steps / 2.0))
	await _aim(_at_wing, control)
	_e(true)
	await _until(func() -> bool: return control.holder == _player.peer_id(), "to hold %s" % what)
	for i in absi(by) * 3:
		_player._mouse_moved(Vector2(STEP_PIXELS / 3.0 * signi(by), 0))
		await process_frame
	_e(false)
	await _until(func() -> bool: return control.holder == 0 and not control._is_waiting(), "to let go of %s" % what)
	_check(control.value == to and control._host_value == to, "%s is at %d, not %d" % [what, control.value, to])


## A tap of E on Add or Undo, once the hint says that, and waits for the host's answer.
func _press(what: String, hint: String) -> void:
	var button: Node = _chart.get_node(what)
	await _aim(_at_wing, button)
	_check(_player.hud_state().hint == hint, "%s says '%s', not '%s'" % [what, _player.hud_state().hint, hint])
	var was: int = button.value
	_e(true)
	await process_frame
	await process_frame
	_e(false)
	await _until(func() -> bool: return not button._is_waiting(), "the host's answer on %s" % what)
	_check(button.value == was + 1, "%s counted the press" % what)


## The lever won't, and the host says why.
func _refused(why: String) -> void:
	var lever: Node = get_first_node_in_group("flight_lever")
	await _aim(_at_lever, lever)
	_check(_player.hud_state().hint == "Can't leave: " + why, "the lever says '%s', not '%s'" % [_player.hud_state().hint, why])
	lever._reason = ""
	_e(true)
	await _until(func() -> bool: return lever._reason == why, "the host to refuse: %s" % why)
	_e(false)
	_check(_ship.phase == 0, "the ship stays")


func _watch_engines() -> void:
	await _shows("Engines off")
	_tell("off")
	await _shows("In reach")
	_tell("on")


## The ship moves along the course on this peer's chart and map, over both legs.
func _moving() -> void:
	await _shows("On the way")
	var last := -1.0
	var steps := 0
	var from: Vector3 = _chart.projection.ship_at
	while _ship.is_travelling() and steps < 20:
		var now: float = _chart._shown.covered
		_check(now >= last - 0.3, "the ship went back on the chart, from %.2f to %.2f" % [last, now])
		steps += 1 if now > last else 0
		last = now
		await process_frame
	_check(steps >= 20, "the ship moved only %d times on the chart" % steps)
	_check(_chart.projection.visible and _chart.projection.ship_at.distance_to(from) > 0.02, "the ship is still at %s on the map" % from)
	await _until(func() -> bool: return _ship.is_travelling() and _chart._shown.legs[0].done, "the first leg to be done")
	await _shows("done")
	_tell("moving")


## A new course starts where the ship is, and the book is open there.
func _arrived() -> void:
	await _until(func() -> bool: return _ship.has_arrived() and _course() == "depot", "to arrive at the depot, with a new course")
	await _shows("No course yet")
	await _until(func() -> bool: return _player._bot_named("CodeBook1").page == "depot", "the book's page for the depot")


func _last() -> void:
	_final()
	_tell("final")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")
	await process_frame
	_check(_course() == "berth" and _chart.heading() == 0, "the chart is reset with the session: %s" % _chart.describe())


func _course() -> String:
	return ">".join(_chart.course)


## Everything on this peer's chart and page, for the script to compare.
func _state() -> void:
	print("STATE %s | %s | %s" % [_chart.screen.text().replace("\n", " "), _chart.projection.describe(), _player._bot_named("CodeBook1").text()])


func _final() -> void:
	print("FINAL %s zoom %d book %s in %s" % [_chart.describe(), _chart._zoom.value, _player._bot_named("CodeBook1").page,
		_player._bot_named("CodeBook1").net_socket])


# --- Helpers --------------------------------------------------------------------------

func _shows(part: String) -> void:
	await _until(func() -> bool: return part in _chart.screen.text(), "the chart to say '%s'" % part)


## Whether the host sees this player where it is.
func _stands() -> bool:
	if not root.get_node("Network").is_in_session():
		return false
	if not _player._bot_arrived():
		_player._bot_ask_host.rpc_id(1, _player.global_position)
	return _player._bot_arrived()


## Now and then something turned or moved the bot after it looked, and it then never aimed
## at the target. So it looks again once a second.
func _aim(from: Vector3, target: Node3D) -> void:
	_player._bot_look_from(from, target)
	var looked := [Time.get_ticks_msec()]
	await _until(func() -> bool:
		if _stands() and _player.interact_target() == target:
			return true
		if Time.get_ticks_msec() - looked[0] > 1000:
			looked[0] = Time.get_ticks_msec()
			print("CHECK looks at %s again: stands %s at %s, aims at %s" % [target.name, _stands(), _player.global_position, _player.interact_target()])
			_player._bot_look_from(from, target)
		return false, "to aim at %s" % target.name)


func _e(down: bool) -> void:
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = down
	Input.parse_input_event(event)


func _tell(word: String) -> void:
	_player._bot_tell(word)


func _told(word: String) -> void:
	await _until(_player._bot_told.bind(word), "\"%s\"" % word)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)


func _until(true_when: Callable, what: String, limit_s := LIMIT_S) -> void:
	if _v2():  # Slow to load.
		limit_s *= 2.0
	var deadline := Time.get_ticks_msec() + limit_s * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [limit_s, what])
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout


class FakeSystem extends Node:
	var system_name := "Gravity stabilizer"
	var compartment := "Artillery starboard"
	var fault := "cartridge spent"

	func is_failed() -> bool:
		return true
