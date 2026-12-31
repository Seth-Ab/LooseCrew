extends SceneTree
## Checks the Jerry-Rig's room scenes and the ship kit. Run by rooms_test.sh.

const ROOMS_DIR := "res://scenes/ship/rooms/"
## Every room, by its scene's file name. The ship has each under Rooms.
const ROOMS: Array[String] = ["bridge", "corridor", "artillery_port", "artillery_starboard", "utility",
	"cargo", "engine_room", "electrical", "crew_deck", "crew_1", "crew_2", "crew_3"]
## The palette may share a value with these: the crew's own color choices.
const OTHER_PALETTES: Array[String] = ["res://scripts/ship/ship_kit.gd", "res://scripts/player/crew_look.gd"]

## Where players look from on the bridge: the door, the middle, both sides, the two seats,
## the desk, the ladder's platform, and in front of each of the desk's wings.
const BRIDGE_EYES: Array[Vector3] = [Vector3(0, 1.6, -7.6), Vector3(0, 1.6, -9), Vector3(-3, 1.6, -9), Vector3(3.2, 1.6, -10.4),
	Vector3(-0.94, 1.3, -11.15), Vector3(0.95, 1.3, -11.15), Vector3(0.4, 1.6, -11.75), Vector3(0, 5.1, -8.0),
	Vector3(-1.67, 1.6, -11.56), Vector3(1.67, 1.6, -11.56)]

## Where the first window's panes ended. What's on the desk must leave the view above
## this clear, all but the status screen.
const WINDOW_FOOT := 1.39

## Every color the outer hull may have. The rails' is the only one with a meaning.
const HULL_TINTS: Array[String] = ["hull_main", "hull_top", "hull_dark", "hull_trim", "hull_accent",
	"steel", "lamp", "beacon", "glass", "grip"]
## The space the rooms take up with their walls, which the outer hull keeps out of: main
## and crew deck, the bridge, and the raised ceiling over the bridge ladder, which is
## only as high as the plane its roof slopes down along.
const CAVITIES: Array[Array] = [
	[AABB(Vector3(-7.2, -0.55, -7.2), Vector3(14.4, 7.6, 19.4)), Plane()],
	[AABB(Vector3(-5.2, -0.55, -14.4), Vector3(10.4, 4.1, 7.4)), Plane()],
	[AABB(Vector3(-3.42, 3.4, -11.41), Vector3(6.84, 3.32, 4.31)), Plane(Vector3(3.42, 6.72, -8.705), Vector3(-3.42, 6.72, -8.705), Vector3(3.42, 3.4, -11.41))],
]

var _failures := 0


var _world := "jerry_rig"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="):
			_world = arg.trim_prefix("--world=")
	if _world == "jerry_rig_v2":
		await _run_v2()
		return
	await _check_rooms()
	await _check_kit()
	await _check_bridge()
	await _check_terminal()
	await _check_halls()
	await _check_cargo()
	await _check_utility()
	await _check_artillery()
	await _check_crew_rooms()
	await _check_engines()
	await _check_stabilizer()
	await _check_electrical()
	await _check_upgrades()
	await _check_hull()
	await _check_lighting()
	_check_palette("res://scripts")
	if _failures == 0:
		print("PASS: %d rooms load and are in the ship, every kit piece builds, the console reads, the lever, the clip and the desk's wings hide nothing, the contract terminal is clear of the ways past it, both halls, the ladder and the spares shelf are clear, the artillery rooms mirror each other, the crew rooms are alike, the engines and the stabilizer show every state, the electrical room is closed off with a clear way in and window, every upgrade takes its mount's place, every room dims in an alarm, one palette" % ROOMS.size())
	quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> bool:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
	return ok


func _check_rooms() -> void:
	for file in DirAccess.get_files_at(ROOMS_DIR):
		if file.ends_with(".tscn"):
			_check(file.get_basename() in ROOMS, "%s isn't listed in ROOMS" % file)
	for room in ROOMS:
		var path := ROOMS_DIR + room + ".tscn"
		if not _check(ResourceLoader.exists(path), "%s is missing" % path):
			continue
		var scene: PackedScene = load(path)
		if not _check(scene != null and scene.can_instantiate(), "%s doesn't load" % path):
			continue
		var node := scene.instantiate()
		root.add_child(node)
		await process_frame
		_check(node.get_child_count() > 0, "%s is empty" % path)
		node.free()

	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	await process_frame
	var found: Array[String] = []
	for node: Node3D in ship.get_node("Rooms").get_children():
		found.append(node.scene_file_path.get_file().get_basename())
		_check(node.global_transform.is_equal_approx(Transform3D.IDENTITY), "%s isn't at the ship's origin" % node.name)
	for room in ROOMS:
		_check(found.count(room) == 1, "the ship has %d of the room %s" % [found.count(room), room])
	print("  %d rooms in the ship" % found.size())
	ship.free()


## The preview uses every piece, so building it builds them all.
func _check_kit() -> void:
	var preview: Node3D = load("res://scenes/ship/kit_preview.tscn").instantiate()
	root.add_child(preview)
	await process_frame
	for part: String in ["Room", "Hall"]:
		var dressing: MeshInstance3D = preview.get_node(part)
		_check(dressing.mesh.get_surface_count() <= 4, "%s has %d surfaces, not one per material" % [
			part, dressing.mesh.get_surface_count()])
	for node: MeshInstance3D in preview.find_children("*", "MeshInstance3D", true, false):
		for surface in node.mesh.get_surface_count():
			var bad := _bad_triangles(node.mesh.surface_get_arrays(surface))
			_check(bad == 0, "%s has %d triangles facing the wrong way" % [node.name, bad])
	var bodies := preview.find_children("*", "StaticBody3D", true, false)
	_check(bodies.size() == 1 and bodies[0].get_child_count() == 3, "only the shelf and two crates should collide")
	var mounts := preview.find_children("Mount*", "Node3D", true, false)
	_check(mounts.map(func(m: Node3D) -> bool: return m.visible) == [true, false], "fit() doesn't hide a mount")

	# The bays make way for a doorway, and spans follow each wall's direction.
	var room := AABB(Vector3(-3, 0, -2), Vector3(6, 3, 4))
	_check(ShipKit.wall(room, "fore").span(-2, 0).is_equal_approx(Vector2(1, 3)), "fore wall span")
	_check(ShipKit.wall(room, "aft").span(-2, 0).is_equal_approx(Vector2(3, 5)), "aft wall span")
	_check(ShipKit.wall(room, "port").span(-1, 0).is_equal_approx(Vector2(2, 3)), "port wall span")
	_check(ShipKit.wall(room, "starboard").span(-1, 0).is_equal_approx(Vector2(1, 2)), "starboard wall span")
	for side: String in ["fore", "aft", "port", "starboard"]:
		var wall := ShipKit.wall(room, side)
		_check(room.grow(0.001).has_point(wall.at(wall.length / 2.0, 1, 0.5).origin), "%s wall faces out of the room" % side)
	preview.free()


## The console's text fits its screen and stays readable, however bad things get,
## the middle pane shows over it, and there's room to stand at every spawn point.
func _check_bridge() -> void:
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	var console: Node3D = ship.get_node("BridgeConsole")
	var screen: Control = console.screen
	var desk: CollisionShape3D = console.get_node("CollisionShape3D")
	var desk_top := desk.global_position.y + (desk.shape as BoxShape3D).size.y / 2.0
	var air: Node = ship.get_node("LifeSupport")
	var recycler: Node = ship.get_node("OxygenRecycler")
	var knocks: Node = ship.get_node("RockKnocks")
	# A stand-in for the systems M4 adds, with names as long as any planned.
	var second: Node3D = load("res://scenes/ship/oxygen_recycler.tscn").instantiate()
	second.system_name = "Gravity stabilizer"
	second.compartment = "Artillery starboard"
	second.position.y = 50.0
	for i in 5:
		await physics_frame

	await _check_console_text(ship, console, desk_top, air, recycler, knocks, second)

	var space := ship.get_world_3d().direct_space_state
	var pane := ship.get_node("Rooms/Bridge/WindowView") as MeshInstance3D
	# Up to its glass, through the invisible stop in the opening.
	var sight := PhysicsRayQueryParameters3D.create(Vector3(0, 1.6, -9), _on_pane(2, 0.5, 0.5) + Vector3(0, 0, 0.1), 1)
	sight.exclude = [ship.get_node("Hull/WindowStop").get_rid()]
	var hit := space.intersect_ray(sight)
	_check(hit.is_empty(), "%s hides the middle pane from (0, 0, -9)" % (hit.collider.name if hit else &""))
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = CapsuleShape3D.new()
	(body.shape as CapsuleShape3D).radius = 0.35
	(body.shape as CapsuleShape3D).height = 1.8
	body.collision_mask = 1
	for spawn: Node3D in ship.get_node("SpawnPoints").get_children():
		body.transform.origin = spawn.global_position + Vector3.UP * 0.9
		_check(space.intersect_shape(body, 1).is_empty(), "%s is inside something" % spawn.name)
	# The status screen stands in front of the foot of the pane, but never of its top.
	for eyes in BRIDGE_EYES:
		var clear := 1.9 if eyes.y > 1.5 else 2.4  # From a seat's height you look up over it.
		for part: MeshInstance3D in console.find_children("*", "MeshInstance3D", false, false) + [console.get_node("Desk")]:
			var model := part.mesh.generate_triangle_mesh()
			var to_part := part.global_transform.affine_inverse()
			for point in _glass_points(2, 13, 17):
				_check(point.y < clear or model.intersect_segment(to_part * eyes, to_part * point).is_empty(),
					"%s hides the middle pane from %s, at %s" % [part.name, eyes, point])
	_check_window(ship, pane)
	_check_sky(pane)
	await _check_clip(ship, console)
	await _check_lever(ship, console)
	await _check_wings(ship, console)
	ship.free()


## Every state the console's screen can be in, each drawn and checked.
func _check_console_text(ship: Node3D, console: Node3D, desk_top: float, air: Node, recycler: Node, knocks: Node, second: Node3D) -> void:
	var screen: Control = console.screen
	for failures in 3:
		if failures == 2:
			ship.add_child(second)
		for system: Node in [recycler, second].slice(0, failures):
			system.fault = "cartridge spent"
			system.working = false
		for level: float in [1.0, 0.5, 0.0]:
			air.cabin_air = level
			air.cabin_rate = 0.0 if level != 0.5 else -0.01
			console._process(0.0)
			var what := "with %d failed, at %d%% air" % [failures, level * 100]
			_check(screen.text().count(" failed") == failures and screen.text().contains("ALARM") == (failures > 0), "the console doesn't show every failure " + what)
			_check(level > 0.0 or screen.text().contains("Empty: use air tanks"), "the console doesn't say the air is out")
			await _check_fits(console, desk_top, what)
			knocks.coming = true
			knocks._left = 20.0
			console._process(0.0)
			_check(screen.text().begins_with("Rocks in 0:20  Secure loose items"), "the console doesn't warn of rocks " + what)
			_check(screen.text().count(" failed") == failures, "the rock warning hides a failure " + what)
			await _check_fits(console, desk_top, what + ", with rocks coming")
			knocks.coming = false
			console._process(0.0)
	var most: int = screen.text().split(" | ").size()
	var ship_state: Node = ship.get_node("ShipState")
	var parked: int = ship_state.phase
	ship_state.phase = 1  # Travelling: an alarm hides the trip.
	ship_state.contract_id = "goats"
	ship_state.route = ship_state.MAP.routes(ship_state.MAP.start, "relay")[0]
	console._process(0.0)
	_check(not screen.text().contains("Old Relay"), "the console shows the trip during an alarm")
	# Every place there is, with the cabin air at its longest. Slow enough to take hours.
	for system: Node in [recycler, second]:
		system.working = true
	air.cabin_air = 0.0
	var seen := {}
	var engines: Node = ship.get_node("EngineSystem")
	var board: Node = ship.get_node("ContractBoard")
	var chart: Node3D = console.get_node("WingPort/StarChart")
	for def: Resource in board.catalog():
		ship_state.contract_id = def.id
		seen[def.place] = true
		ship_state.route = ship_state.MAP.routes(ship_state.MAP.start, def.place)[0]
		ship_state._scale = engines.trip_minutes(ship_state.route) / 600.0
		chart.course = ship_state.route
		# The phase, the speed, the gas, whether the thruster is on, and what it should say.
		for trip: Array in [[1, 0.01, 40.0, true, "600:00 left"], [1, 0.01, 4.0, true, "Won't reach"],
				[1, 0.0, 40.0, false, "Stopped: no thrust"], [1, 0.0, 0.0, true, "Stopped: no gas"],
				[1, 0.0, 0.0, true, "Gas 0  Hold lever for tow"], [2, 0.0, 40.0, true, "Arrived at"],
				[3, 0.0, 40.0, true, "Hand in docket for pay"],
				[0, 0.0, 40.0, true, "range 13.3 pc"], [0, 0.0, 40.0, false, "No thrust"], [0, 0.0, 4.0, true, "Too far"]]:
			ship_state.phase = trip[0]
			ship_state.speed = trip[1]
			engines.state.fuel = trip[2]
			engines.state.bays[0].on = trip[3]
			board.state = {"offers": [def.id], "showing": def.id, "taken": def.id}
			console._process(0.0)
			_check(screen.text().contains(trip[4]) and screen.text().contains(def.place_name()),
				"the console doesn't show \"%s\" for %s: %s" % [trip[4], def.id, screen.text()])
			await _check_fits(console, desk_top, "on the way to %s, with \"%s\"" % [def.place, trip[4]])
		# Parked with gas enough: what the course takes, or that there's none.
		engines.state.fuel = 999.0
		for course: PackedStringArray in [chart.course, PackedStringArray([ship_state.MAP.start])]:
			chart.course = course
			console._process(0.0)
			var says := " min" if course.size() > 1 else "Plot a course"
			_check(screen.text().contains(says), "the console doesn't show \"%s\" for %s: %s" % [says, def.id, screen.text()])
			await _check_fits(console, desk_top, "leaving for %s, with \"%s\"" % [def.place, says])
	_check(seen.size() == load("res://scripts/systems/contract_def.gd").PLACES.size(), "not every place has a contract to check the console with")
	engines.reset()
	board.state = board.NOTHING.duplicate(true)
	ship_state._scale = 1.0
	ship_state.phase = parked
	ship_state.contract_id = ""
	ship_state.route = PackedStringArray()
	ship_state.speed = 0.0
	print("  console: %d lines at most, and a trip to any of %d places, all inside the screen" % [most, seen.size()])


## The console's screen, as it is now, once it's drawn: every text is on its glass, above
## the desk, on one line, clear of the others and big enough to read.
func _check_fits(console: Node3D, desk_top: float, what: String) -> void:
	console._process(0.0)
	var screen: Control = console.screen
	for i in 2:
		await process_frame
	_check(not screen.written.is_empty(), "the console's screen is empty " + what)
	var scale: float = console.GLASS.x / screen.SIZE.x
	for entry: Array in screen.written:
		var filled: Rect2 = entry[1]
		_check(screen.AREA.grow(1.0).encloses(filled), "the console's text overflows its screen %s: %s" % [what, entry])
		_check(_on_console(console, filled.end).y > desk_top, "the desk hides \"%s\" on the console %s" % [entry[0], what])
		_check(filled.size.y * scale > 0.07, "\"%s\" on the console is only %.3f m tall %s" % [entry[0], filled.size.y * scale, what])
		_check(filled.size.y < screen.FONT.get_height(100), "\"%s\" on the console wraps %s" % [entry[0], what])
		for other: Array in screen.written:
			_check(other == entry or not filled.grow(-1.0).intersects(other[1]), "\"%s\" is written over \"%s\" on the console %s" % [entry[0], other[0], what])


## Where a point of the console's picture is in the ship.
func _on_console(console: Node3D, at: Vector2) -> Vector3:
	var from_middle: Vector2 = (at / console.screen.SIZE - Vector2(0.5, 0.5)) * console.GLASS
	return console.glass.global_transform * Vector3(from_middle.x, -from_middle.y, 0)


## A point on pane `i`'s glass, `along` from its port edge and `up` from its foot (0 to 1).
func _on_pane(i: int, along: float, up: float) -> Vector3:
	var corners := Wheelhouse.pane(i)
	return corners[0].lerp(corners[1], along).lerp(corners[5].lerp(corners[2], along), up)


## The points of _on_pane() at least as high as the first window's foot. The desk may
## hide the glass below that.
func _glass_points(i: int, columns: int, rows: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var foot := (WINDOW_FOOT - Wheelhouse.OPENING.position.y) / Wheelhouse.OPENING.size.y
	for column in columns:
		for row in rows:
			out.append(_on_pane(i, column / (columns - 1.0), lerpf(foot, 1.0, row / (rows - 1.0))))
	return out


## The window shows one picture across its five panes, which looks flat from between the
## pilots' heads. The planet shows at a place and nowhere on a trip. Nothing of the hull
## is in front of the glass from inside.
func _check_window(ship: Node3D, pane: MeshInstance3D) -> void:
	_check(pane.mesh.get_surface_count() == 1, "the window isn't one picture")
	var arrays := pane.mesh.surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var places: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var nearness: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	_check(indices.size() == 30, "the window has %d triangles, not two for each of 5 panes" % (indices.size() / 3))
	_check(_bad_triangles(arrays) == 0, "the picture has triangles facing the wrong way")
	var planet: Vector2 = pane.PLANET
	var nearest := {1.0: INF, pane.PLANET_OUT: INF}
	var at_corner := {}
	for t in range(0, indices.size(), 3):
		for a in 11:
			for b in 11 - a:
				# As the graphics card works it out between the corners, and then the shader.
				var weights := Vector3(a, b, 10 - a - b) / 10.0
				var point := Vector3.ZERO
				var place := Vector2.ZERO
				var near := 0.0
				for k in 3:
					point += corners[indices[t + k]] * weights[k]
					place += places[indices[t + k]] * weights[k]
					near += nearness[indices[t + k]].x * weights[k]
				place /= near
				# Where the line from between the pilots through the glass meets the flat picture.
				var seen: Variant = Plane(Vector3.BACK, pane.PICTURE_Z).intersects_ray(pane.EYE, point - pane.EYE)
				var flat := Vector2(seen.x - pane.MIDDLE.x, pane.MIDDLE.y - seen.y)
				_check(place.distance_to(flat) < 0.001, "the picture is bent at %s: it shows %s, not %s" % [point, place, flat])
				for out: float in nearest:
					nearest[out] = minf(nearest[out], place.distance_to(planet * out))
		for i in indices.slice(t, t + 3):
			var corner := corners[i].snapped(Vector3.ONE * 0.001)
			at_corner[corner] = at_corner.get(corner, []) + [places[i] / nearness[i].x]
	_check(at_corner.size() == 12, "the panes don't share their edges")
	for corner: Vector3 in at_corner:
		_check(at_corner[corner].all(func(p: Vector2) -> bool: return p.is_equal_approx(at_corner[corner][0])), "the picture jumps at the frame at %s" % corner)
	_check(nearest[1.0] < pane.PLANET_RADIUS, "the planet doesn't show at a place")
	_check(nearest[pane.PLANET_OUT] > pane.PLANET_RADIUS + 0.02, "the planet still shows on a trip")
	var sky := pane.material_override as ShaderMaterial
	for uniform: Array in [["planet", planet], ["planet_radius", pane.PLANET_RADIUS], ["planet_out", pane.PLANET_OUT]]:
		_check(sky.get_shader_parameter(uniform[0]) == uniform[1], "the picture has another %s" % uniform[0])

	# The hull's glass is the same faces, so stop just short of them.
	var hull: MeshInstance3D = ship.get_node("Exterior/Hull/Mesh")
	var outside := hull.mesh.generate_triangle_mesh()
	var inside := (ship.get_node("Rooms/Bridge/Room/Dressing") as MeshInstance3D).mesh.generate_triangle_mesh()
	var glass := pane.mesh.generate_triangle_mesh()
	var beside: Array[Vector3] = [Vector3(-3.9, 1.6, -13.4), Vector3(0, 1.6, -13.4), Vector3(3.9, 1.6, -13.4), Vector3(-3.9, 2.7, -13.6),
		Vector3(3.9, 2.7, -13.6), Vector3(0, 0.3, -13.4), Vector3(0, 2.8, -13.6)]
	for eyes: Vector3 in BRIDGE_EYES + beside:
		for i in 5:
			for column in range(1, 12):
				for row in range(1, 12):
					var toward := (_on_pane(i, column / 12.1, row / 12.0) - eyes).normalized()
					var on_glass := glass.intersect_ray(eyes, toward)
					if not _check(not on_glass.is_empty(), "there's a hole in the window at %s" % _on_pane(i, column / 12.1, row / 12.0)):
						continue
					var to: Vector3 = on_glass.position - toward * 0.005
					# A frame's own half inside covers its other half where they overlap.
					_check(outside.intersect_segment(eyes, to).is_empty() or not inside.intersect_segment(eyes, to).is_empty(),
						"the hull shows from %s, in front of %s" % [eyes, to])
	print("  window: one flat picture across 5 panes, and none of the hull in front of it")


## The stars in the window go faster the faster the ship does, but never too fast. They
## ease in and out, and are quite still once the ship is.
func _check_sky(pane: MeshInstance3D) -> void:
	# Aboard the v2 the stars are the sky's own node, and the planet another.
	var stars: Node3D = pane.get_node_or_null("Stars")
	var sky := (stars if stars else pane).material_override as ShaderMaterial
	var planet: Node3D = pane.get_node_or_null("Planet")
	var gone := func() -> bool: return not planet.visible if planet else sky.get_shader_parameter("planet_away") == 1.0
	var home := func() -> bool: return planet.visible if planet else sky.get_shader_parameter("planet_away") == 0.0
	var last := 0.0
	# One scrap thruster, two, fitted-out engines, and trips at 100x and 10000x.
	for speed: float in [0.0167, 0.0333, 0.1, 10.0, 1000.0]:
		var before: float = pane.travel
		pane.show_trip(speed, true, 0.1)
		_check(pane.flow - last < 0.1 * (pane.flow_for(speed) - last), "the stars jump to %.4f parsecs/s" % speed)
		for i in 60:
			pane.show_trip(speed, true, 0.1)
		_check(pane.flow > last and pane.flow <= pane.MAX_FLOW, "the stars go at %.4f for %.4f parsecs/s, after %.4f" % [pane.flow, speed, last])
		_check(pane.travel > before and is_equal_approx(sky.get_shader_parameter("travel"), pane.travel), "the picture doesn't move")
		last = pane.flow
	_check(pane.flow_for(0.1) > 2.5 * pane.flow_for(0.0167), "fitted-out engines don't look much faster than a scrap thruster")
	_check(gone.call(), "the planet is in the window during a trip")
	pane.show_trip(0.0, true, 0.1)
	_check(pane.flow > 0.9 * last, "the stars stop at once")
	for i in 60:
		pane.show_trip(0.0, true, 0.1)
	var stopped: float = pane.travel
	pane.show_trip(0.0, true, 0.1)
	_check(pane.flow == 0.0 and pane.travel == stopped, "the stars still move when the ship has stopped")
	_check(pane.planet_away == 1.0, "the planet is back while the ship is stopped on its way")
	for i in 60:
		pane.show_trip(0.0, false, 0.1)
	_check(pane.travel == stopped and home.call(), "the sky isn't still, with its planet, after arriving")
	print("  window: the stars follow the speed, up to a limit, and stop with the ship")


## The clip on the desk, with a docket on it, hides no part of the screen that text can
## fill and none of the window, from anywhere on the bridge a player would look from.
## It's clear of the yoke's mount and the alarm lamp.
func _check_clip(ship: Node3D, console: Node3D) -> void:
	var clip: Node3D = console.get_node("DocketClip")
	var docket: Node3D = load("res://scenes/items/docket.tscn").instantiate()
	docket.contract_id = "recycler"
	docket.net_state = docket.State.SECURED
	docket.net_socket = clip.name
	ship.add_child(docket)
	# The first physics tick puts a new body back where it was added, until its next
	# _process(). A slow frame before this can leave that tick for later.
	for i in 2:
		await physics_frame
	for i in 3:
		await process_frame
	_check(docket.global_transform.is_equal_approx(clip.mount_transform()), "the docket isn't on the clip")
	_check(not docket.get_node("StateLabel").visible, "the clipped docket's label floats over the console")
	var parts := _parts_of([clip, docket])
	_check(parts.size() >= 10, "only %d parts of the clip and docket were found" % parts.size())
	_check_hides_nothing("the clip", parts, _to_see(console))
	var yoke := _parts_of([console.get_node("Desk/MountYoke")])
	_check_hides_nothing("the yoke's mount", yoke, _to_see(console))
	var lamp: MeshInstance3D = console.get_node("AlarmLamp")
	var desk: TriangleMesh = (console.get_node("Desk") as MeshInstance3D).mesh.generate_triangle_mesh()
	var desk_edge := (console.get_node("CollisionShape3D") as CollisionShape3D).global_position.z + 0.95 / 2.0
	for part in parts:
		_check(not yoke.any(func(other: AABB) -> bool: return part.grow(0.03).intersects(other)), "the clip crowds the yoke's mount")
		_check(not part.grow(0.03).intersects(lamp.global_transform * lamp.get_aabb()), "the clip crowds the alarm lamp")
		_check(part.end.z < desk_edge, "the clip hangs off the desk")
		for i in 9:
			for j in 9:
				var at := console.global_transform.affine_inverse() * (part.position + part.size * Vector3(i / 8.0, 0, j / 8.0))
				_check(desk.intersect_segment(Vector3(at.x, 1.045, at.z), Vector3(at.x, 1.3, at.z)).is_empty(), "the clip is on top of something on the desk")
	docket.free()
	print("  clip: with a docket on it, clear of the screen, the window, the yoke's mount and the lamp")


## The lever at the desk's port end, forward and back, hides none of the screen, the
## docket or the window. It's inside its collision shape but for the tips of its travel,
## clear of the yoke's mount, and in reach from between the seats.
func _check_lever(ship: Node3D, console: Node3D) -> void:
	var lever: Node3D = console.get_node("FlightLever")
	var clip: Node3D = console.get_node("DocketClip")
	var see := _to_see(console)
	for x: float in [-0.14, 0.0, 0.14]:
		for y: float in [-0.17, 0.0, 0.17]:
			see.append(["the docket", clip.global_transform * Vector3(x, y, 0.03)])
	var ship_state: Node = ship.get_node("ShipState")
	var shape: CollisionShape3D = lever.get_node("CollisionShape3D")
	var solid := shape.global_transform * AABB(-(shape.shape as BoxShape3D).size / 2.0, (shape.shape as BoxShape3D).size)
	var handle := {}
	ship_state.contract_id = "goats"
	ship_state.route = ship_state.MAP.routes(ship_state.MAP.start, "relay")[0]
	for phase: int in [0, 1]:
		ship_state.phase = phase
		ship_state.changed.emit()
		await create_timer(0.4).timeout
		handle[phase] = lever._lever.global_transform * Vector3(0, 0.21, 0)
		var parts := _parts_of([lever])
		_check(parts.size() >= 3, "only %d parts of the lever were found" % parts.size())
		_check_hides_nothing("the lever", parts, see)
		for part in parts:
			_check(solid.grow(0.03).encloses(part), "the lever sticks out of its shape: %s, %s" % [part, solid])
			_check(part.position.x > console.global_position.x - 1.35, "the lever hangs off the desk")
			_check(part.end.x < console.global_position.x - 0.85, "the lever crowds the yoke's mount")
	_check(handle[1].z < handle[0].z - 0.1, "the lever doesn't go forward to leave")
	var hit := ship.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(Vector3(0, 1.6, -11.8), solid.get_center(), 1))
	_check(not hit.is_empty() and hit.collider == lever and hit.position.distance_to(Vector3(0, 1.6, -11.8)) < 1.8,
		"the lever is out of reach from between the seats")
	ship_state.phase = 0
	ship_state.contract_id = ""
	ship_state.route = PackedStringArray()
	print("  lever: forward and back, clear of the screen, the window, the docket and the yoke's mount, and in reach")


## The desk's wings, with their rails and mounts, hide none of the window's middle pane,
## the screen or the docket. They keep clear of the spawn points, the other rails, the
## ways in, the gravity switch and the contract terminal. There's room to stand all
## along each one, its rail can be held, and nothing can get stuck behind its inner end.
func _check_wings(ship: Node3D, console: Node3D) -> void:
	const MOUNTS := {
		"WingPort": ["MountLaunchKey"],
		"WingStarboard": ["MountSignalScope", "MountBurnGauge", "MountLaunchKey"],
	}
	const RAILS: Array[String] = ["DeskRailPort", "DeskRailStarboard"]
	# From past the wings' outer ends the middle pane shows over their screens.
	const ACROSS: Array[Vector3] = [Vector3(-3.6, 1.6, -11.6), Vector3(3.6, 1.6, -11.6), Vector3(-3.6, 1.6, -12), Vector3(3.6, 1.6, -12)]
	const DOORS: Array[Vector3] = [Vector3(0, 1, -7.15), Vector3(0, 4.5, -7.15)]  # To the corridor and the crew hall.
	var see := _to_see(console).filter(func(point: Array) -> bool: return point[0] != "the window")
	for point in _glass_points(2, 13, 9):
		see.append(["the middle pane", point])
	var clip: Node3D = console.get_node("DocketClip")
	for x: float in [-0.14, 0.0, 0.14]:
		for y: float in [-0.17, 0.0, 0.17]:
			see.append(["the docket", clip.global_transform * Vector3(x, y, 0.03)])
	var space := ship.get_world_3d().direct_space_state
	var stand := PhysicsShapeQueryParameters3D.new()
	stand.shape = CapsuleShape3D.new()
	(stand.shape as CapsuleShape3D).radius = 0.35
	(stand.shape as CapsuleShape3D).height = 1.8
	stand.collision_mask = 1
	var terminal: Node3D = ship.get_node("ContractTerminal")
	var closest := {}
	for i in 2:
		var wing: Node3D = console.get_node(NodePath(MOUNTS.keys()[i]))
		var rail: Node3D = ship.get_node("Rails").get_node(NodePath(RAILS[i]))
		for name: String in MOUNTS[wing.name]:
			var mount := wing.get_node_or_null("Desk/" + name) as Node3D
			if _check(mount != null and mount.is_visible_in_tree(), "%s has no %s" % [wing.name, name]):
				var place := wing.global_transform.affine_inverse() * mount.global_position
				_check(absf(place.x) < 0.9 and absf(place.z) < 0.4 and place.y >= wing.TOP, "%s isn't on %s" % [name, wing.name])
		var meshes := wing.find_children("*", "MeshInstance3D", true, false) + rail.find_children("*", "MeshInstance3D", true, false)
		meshes = meshes.filter(func(mesh: Node) -> bool: return mesh.get_parent().name != &"Projection")  # _check_projection() does it.
		_check(meshes.size() >= 6, "only %d parts of %s were found" % [meshes.size(), wing.name])
		for mesh: MeshInstance3D in meshes:
			var model := mesh.mesh.generate_triangle_mesh()
			var inside := mesh.global_transform.affine_inverse()
			for eyes: Vector3 in BRIDGE_EYES + ACROSS:
				for point: Array in see:
					if eyes in ACROSS and point[0] != "the middle pane":
						continue
					if not _check(model.intersect_segment(inside * eyes, inside * (point[1] as Vector3)).is_empty(),
							"%s hides %s from %s, at %s" % [wing.name, point[0], eyes, point[1]]):
						break

		# How far each of these is from the wing, and how far it has to be.
		var near: Array = [["the gravity switch", ship.get_node("GravitySwitchBridge").global_position, 1.5]]
		for door in DOORS:
			near.append(["a doorway", door, 2.0])
		for spawn: Node3D in ship.get_node("SpawnPoints").get_children():
			near.append(["a spawn point", spawn.global_position + Vector3.UP * 0.9, 1.0])
		for other: Node3D in ship.get_node("Rails").get_children():
			if other.name in RAILS:
				continue
			for j in 41:
				near.append(["a rail", other.global_position + other.axis() * other.length * lerpf(-0.5, 0.5, j / 40.0), 0.5])
		for shape: CollisionShape3D in terminal.find_children("*", "CollisionShape3D", false, false):
			for x: float in [-0.5, 0.0, 0.5]:
				for y: float in [-0.5, 0.0, 0.5]:
					for z: float in [-0.5, 0.0, 0.5]:
						near.append(["the contract terminal", shape.global_transform * (shape.shape.size * Vector3(x, y, z)), 0.9])
		for thing: Array in near:
			var gap := _wing_gap(wing, thing[1])
			closest[thing[0]] = minf(gap, closest.get(thing[0], INF))
			_check(gap > thing[2], "%s is %.2f m from %s, at %s" % [wing.name, gap, thing[0], thing[1]])

		for along: float in [-0.7, -0.35, 0.0, 0.2, 0.4]:
			stand.transform.origin = wing.global_transform * Vector3(-wing.side * along, 0.95, 0.93)
			for hit in space.intersect_shape(stand, 4):
				_check(false, "%s leaves no room to stand at %s" % [hit.collider.get_path(), stand.transform.origin])
		for j in 21:
			var at: Vector3 = rail.global_position + rail.axis() * rail.length * lerpf(-0.48, 0.48, j / 20.0)
			var gap := _wing_gap(wing, at)
			_check(gap > rail.RADIUS + 0.03 and gap < 0.15, "%s is %.2f m from its wing" % [rail.name, gap])
			var eyes := at + (Vector3.UP + wing.global_basis.z).normalized() * 0.75
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at, 1))
			_check(not hit.is_empty() and hit.collider == rail, "%s can't be held at %s" % [rail.name, at])
		var corner := PhysicsPointQueryParameters3D.new()
		corner.collision_mask = 1
		for y: float in [0.1, 0.9]:
			corner.position = Vector3(wing.side * 1.5, y, -12.95)
			_check(not space.intersect_point(corner).is_empty(), "things can get stuck between the desk and %s" % wing.name)
	_check_chart(ship, console.get_node("WingPort"))
	await _check_projection(ship, console, see)
	var gaps: Array = closest.keys().map(func(what: String) -> String: return "%s %.2f m" % [what, closest[what]])
	print("  wings: they hide none of the middle pane, the screen or the docket. Closest: %s" % ", ".join(gaps))


## The star chart has taken its mounts' places. Its controls are on the desk, clear of each
## other and the lever, nothing hides its screen from where its user stands, and the
## code book's hook is clear of everything else on the wall.
func _check_chart(ship: Node3D, wing: Node3D) -> void:
	for name: String in ["MountStarChart", "MountHeadingWheels"]:
		var mount: Node3D = wing.get_node("Desk/" + name)
		_check(not mount.is_visible_in_tree(), "%s still shows" % name)
	var chart: Node3D = wing.get_node("StarChart")
	var lever: Node3D = wing.get_parent().get_node("FlightLever")
	var controls: Array = chart.wheels + [chart._add, chart._undo, chart._zoom]
	var boxes: Array[AABB] = []
	for control: Node3D in controls:
		var place := wing.global_transform.affine_inverse() * control.global_position
		_check(absf(place.x) < 0.9 and absf(place.z) < 0.4 and place.y >= wing.TOP - 0.001, "%s isn't on the desk" % control.name)
		var box := AABB()
		for shape: CollisionShape3D in control.find_children("*", "CollisionShape3D", true, false):
			var part := wing.global_transform.affine_inverse() * shape.global_transform * shape.shape.get_debug_mesh().get_aabb()
			box = box.merge(part) if box.size else part
		_check(box.size.length() > 0.1, "%s has no shape" % control.name)
		for other in boxes:
			_check(not box.grow(-0.002).intersects(other), "%s is in another control's way" % control.name)
		boxes.append(box)
	for shape: CollisionShape3D in lever.find_children("*", "CollisionShape3D", true, false):
		var box := wing.global_transform.affine_inverse() * shape.global_transform * shape.shape.get_debug_mesh().get_aabb()
		_check(not boxes[-1].grow(-0.002).intersects(box) or _wing_gap(wing, shape.global_position) > 0.12, "the zoom dial is in the lever's way")
	var space := ship.get_world_3d().direct_space_state
	var eyes := wing.global_transform * Vector3(0, 1.6, 0.75)
	var glass: MeshInstance3D = chart.get_node("Glass")
	for x: float in [-0.45, 0.0, 0.45]:
		for y: float in [-0.19, 0.0, 0.19]:
			var at := glass.global_transform * Vector3(x, y, 0.03)
			_check(space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at, 1)).is_empty(), "something hides the chart at %s, %s" % [x, y])
	var hook: Node3D = ship.get_node("CodeBookHook")
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = BoxShape3D.new()
	(room.shape as BoxShape3D).size = Vector3(0.36, 0.44, 0.1)
	room.transform = hook.global_transform * Transform3D(Basis(), Vector3(0, 0, 0.11))
	room.exclude = [hook.get_rid()]
	for hit in space.intersect_shape(room, 4):
		_check(false, "%s is in the way of the code book's hook" % hit.collider.get_path())
	print("  chart: its controls clear of each other and the lever, its screen in view, the code book's hook clear")


## The star chart's map, wherever the course ends and at every zoom, hides none of the
## middle pane, the console's screen or the docket from anywhere on the bridge, and none of
## the wheels, the buttons or the chart's glass from the wing and the seats. It's drawn in
## the room, twice as wide as the old one, and has no collision and casts no shadow.
func _check_projection(ship: Node3D, console: Node3D, see: Array) -> void:
	const OLD_WIDTH := 0.51
	var wing: Node3D = console.get_node("WingPort")
	var chart: Node3D = wing.get_node("StarChart")
	var map: Node3D = chart.projection
	var ship_state: Node = ship.get_node("ShipState")
	var place: String = ship_state.place
	_check(map.HALF.x * 2.0 >= OLD_WIDTH * 2.0, "the map is only %.2f m wide" % (map.HALF.x * 2.0))
	_check(map.find_children("*", "CollisionObject3D", true, false).is_empty(), "the map collides")
	# What it might hide, from anywhere on the bridge and from the wing and the seats only.
	var near: Array = []
	for control: Node3D in chart.wheels + [chart._add, chart._undo, chart._zoom]:
		for x: float in [-0.08, 0.0, 0.08]:
			for y: float in [-0.12, 0.0, 0.12]:
				near.append([control.name, control.global_transform * Vector3(x, y, 0.03)])
	for x: float in [-0.5, 0.0, 0.5]:
		for y: float in [-0.5, 0.0, 0.5]:
			near.append(["the chart's glass", chart.get_node("Glass").global_transform * Vector3(x * chart.GLASS.x, y * chart.GLASS.y, 0.0)])
	var at_desk: Array[Vector3] = [Vector3(-0.94, 1.3, -11.15), Vector3(0.95, 1.3, -11.15)]
	for along: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		at_desk.append(wing.global_transform * Vector3(along, 1.6, 0.9))
	# The room, but for the panels on its walls.
	var room: AABB = ship.get_node("Rooms/Bridge/Room").ROOM.grow(-0.09)
	var looks := 0
	for from: String in ship_state.MAP.places():
		ship_state.place = from
		chart.course = PackedStringArray([from])
		for zoom in 4:
			chart._zoom.value = zoom
			chart._process(0.0)
			await process_frame
			_check(map.visible, "there's no map at %s" % from)
			for part: GeometryInstance3D in map.find_children("*", "GeometryInstance3D", true, false):
				_check(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s on the map casts a shadow" % part.name)
			# The names' plates are part of the mesh, so this covers the names too.
			for part: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
				var what := "with the course at %s and zoom %d" % [from, zoom]
				for at: Vector3 in part.global_transform * part.mesh.get_faces():
					if not _check(room.has_point(at), "the map reaches out of the bridge, to %s, %s" % [at, what]):
						break
				var drawn := part.mesh.generate_triangle_mesh()
				var inside := part.global_transform.affine_inverse()
				for eyes: Vector3 in BRIDGE_EYES + at_desk:
					for point: Array in see + (near if eyes in at_desk else []):
						looks += 1
						if not _check(drawn.intersect_segment(inside * eyes, inside * (point[1] as Vector3)).is_empty(),
								"the map hides %s from %s, at %s, %s" % [point[0], eyes, point[1], what]):
							break
	ship_state.place = place
	chart.course = PackedStringArray([place])
	chart._zoom.value = 0
	print("  map: %.2f m wide, hides none of the middle pane, the screen, the docket, the glass or the controls in %d looks" % [map.HALF.x * 2.0, looks])


## How far `at` is from the nearest of a wing's boxes. 0 inside one.
func _wing_gap(wing: Node3D, at: Vector3) -> float:
	var gap := INF
	for shape: CollisionShape3D in wing.find_children("*", "CollisionShape3D", false, false):
		if shape.shape is BoxShape3D:
			var out := (shape.global_transform.affine_inverse() * at).abs() - (shape.shape as BoxShape3D).size / 2.0
			gap = minf(gap, out.max(Vector3.ZERO).length())
	return gap


## The boxes of everything these draw.
func _parts_of(nodes: Array[Node3D]) -> Array[AABB]:
	var parts: Array[AABB] = []
	for node in nodes:
		for part: VisualInstance3D in node.find_children("*", "VisualInstance3D", true, false):
			if part.is_visible_in_tree():
				parts.append(part.global_transform * part.get_aabb())
	return parts


## Points all over the part of the screen that text can fill, and all five panes of the
## window from WINDOW_FOOT up.
func _to_see(console: Node3D) -> Array:
	var seen: Array = []
	for i in 21:
		for j in 9:
			var area: Rect2 = console.screen.AREA
			seen.append(["the console's screen", _on_console(console, area.position + area.size * Vector2(i / 20.0, j / 8.0))])
	for i in 5:
		for point in _glass_points(i, 7, 9):
			seen.append(["the window", point])
	return seen


## Whether every point shows past `parts` from where players look from on the bridge.
func _check_hides_nothing(name: String, parts: Array[AABB], seen: Array) -> void:
	for part in parts:
		for eyes in BRIDGE_EYES:
			for point: Array in seen:
				if not _check(not part.intersects_segment(eyes, point[1]), "%s hides %s from %s, at %s" % [name, point[0], eyes, point[1]]):
					return


## The contract terminal stands where its mount was, with its screen at eye height,
## and blocks no spawn point, doorway, rail or way past it.
func _check_terminal() -> void:
	const MOUNT := Vector3(4.79, 1.55, -10.4)
	const OPEN_BAY := AABB(Vector3(4.7, 1.1, -12.39), Vector3(0.15, 1.4, 1.1))
	const DOORS: Array[Vector3] = [Vector3(0, 1, -7.15), Vector3(0, 4.5, -7.15)]  # To the corridor and the crew hall.
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	for i in 5:
		await physics_frame
	var terminal: Node3D = ship.get_node("ContractTerminal")
	_check(ship.get_node("Rooms/Bridge/Room").find_children("MountContract*", "", true, false).is_empty(), "the terminal's empty mount is still there")
	_check(absf(terminal.glass.global_position.y - 1.6) < 0.1, "the terminal's screen isn't at eye height")
	var solid := AABB(terminal.glass.global_position, Vector3.ZERO)
	for shape: CollisionShape3D in terminal.find_children("*", "CollisionShape3D", false, false):
		solid = solid.merge(shape.global_transform * AABB(-shape.shape.size / 2.0, shape.shape.size))
	for mesh: MeshInstance3D in terminal.find_children("*", "MeshInstance3D", true, false):
		_check(solid.grow(0.03).encloses(mesh.global_transform * mesh.get_aabb()), "%s sticks out of what collides" % mesh.name)
	_check(solid.grow(0.06).has_point(MOUNT), "the terminal isn't in its mount's place")
	_check(not solid.intersects(OPEN_BAY), "the terminal is in front of the open bay")
	for door in DOORS:
		_check(not solid.grow(1.5).has_point(door), "the terminal is in the doorway at %s" % door)
	for spawn: Node3D in ship.get_node("SpawnPoints").get_children():
		_check(not solid.grow(0.8).has_point(Vector3(spawn.global_position.x, 1.0, spawn.global_position.z)), "the terminal crowds %s" % spawn.name)
	for rail: Node3D in ship.get_node("Rails").get_children():
		for i in 21:
			var at: Vector3 = rail.global_position + rail.axis() * rail.length * lerpf(-0.5, 0.5, i / 20.0)
			_check(not solid.grow(0.6).has_point(at), "the terminal crowds %s" % rail.name)
	# Between the seats and the terminal, from in front of the desk's wing or beside it
	# to the aft wall.
	var space := ship.get_world_3d().direct_space_state
	var walk := PhysicsShapeQueryParameters3D.new()
	walk.shape = CapsuleShape3D.new()
	(walk.shape as CapsuleShape3D).radius = 0.35
	(walk.shape as CapsuleShape3D).height = 1.8
	walk.collision_mask = 1
	for from: Array in [[2.0, -11.0], [2.6, -10.75], [3.2, -11.2], [3.7, -13.0]]:
		var x: float = from[0]
		walk.transform.origin = Vector3(x, 0.95, from[1])
		walk.motion = Vector3(0, 0, -7.8 - from[1])
		_check(space.intersect_shape(walk, 1).is_empty() and space.cast_motion(walk)[0] == 1.0, "the way past the terminal is blocked at x %.1f" % x)
	print("  terminal: in its mount's place, clear of the bay, doors, spawns, rails and the way past")
	ship.free()


## Nothing a hall is dressed with is in a doorway or on a hall rail, and every part
## of those rails can be reached from the middle of the hall.
func _check_halls() -> void:
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	for i in 5:
		await physics_frame
	var corridor: Node3D = ship.get_node("Rooms/Corridor/Room")
	var ends: Array = []
	for z: float in corridor.END_DOORS:
		ends.append(["the end door at z %d" % z, z, 2.0, corridor.DOOR_DEPTH])
	_check_hall(ship, corridor, 0.0, ends, ["CorridorRailCeiling", "CorridorRailPort"])

	var crew_deck: Node3D = ship.get_node("Rooms/CrewDeck/Room")
	_check_hall(ship, crew_deck, 3.5, [["Bridge ladder", -7.0, 1.5, 0.44], ["Observation deck", 3.75, 1.7, 0.92]],
		["CrewHallRailCeiling"])
	# Straight up through the hatch, clear of the ladder on its port side.
	for room: Node3D in [crew_deck, ship.get_node("Rooms/Cargo/Room")]:
		var dressing: TriangleMesh = (room.get_node("Dressing") as MeshInstance3D).mesh.generate_triangle_mesh()
		for i in 21:
			for j in 21:
				var at: Vector3 = Vector3(room.HATCH.x, 0, room.HATCH.y) + Vector3(lerpf(-0.95, 0.95, i / 20.0), 0, lerpf(-0.95, 0.95, j / 20.0))
				var hit := dressing.intersect_segment(at + Vector3.UP * 0.1, at + Vector3.UP * 6.0)
				_check(hit.is_empty(), "%s: something is in the hatch at %s" % [room.get_parent().name, hit.get("position")])
	ship.free()


## The ladder's uprights can be gripped all the way up from in front of them, and
## in the cargo room only the hatch is orange.
func _check_cargo() -> void:
	const HANDS := 0.6  # How far a climber's eyes are from the ladder.
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	for i in 5:
		await physics_frame
	var room: Node3D = ship.get_node("Rooms/Cargo/Room")
	var mesh: Mesh = (room.get_node("Dressing") as MeshInstance3D).mesh
	var dressing := mesh.generate_triangle_mesh()
	var space := ship.get_world_3d().direct_space_state
	for rail_name: String in ["LadderLeft", "LadderRight"]:
		var rail: Node3D = ship.get_node("Rails/" + rail_name)
		var front: Vector3 = rail.global_position + Vector3.RIGHT * rail.RADIUS
		for i in 41:
			var at: Vector3 = front + Vector3.UP * rail.length * lerpf(-0.49, 0.49, i / 40.0)
			# From the middle of the ladder, so it's past the ends of the rungs.
			var eyes := Vector3(at.x + HANDS, at.y, room.LADDER.y)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at + (at - eyes) * 0.1, 1))
			_check(hit.get("collider") == rail, "%s can't be gripped at y %.2f" % [rail_name, at.y])
			_check(dressing.intersect_segment(eyes, at).is_empty(), "the dressing hides %s at y %.2f" % [rail_name, at.y])
	var hatch := AABB(Vector3(room.HATCH.x, 3.0, room.HATCH.y), Vector3(0, 0.5, 0)).grow(1.21)
	var orange := ShipKit.color("door")
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			var painted: Color = arrays[Mesh.ARRAY_COLOR][i]
			if absf(painted.r - orange.r) + absf(painted.g - orange.g) + absf(painted.b - orange.b) < 0.01:
				_check(hatch.has_point(arrays[Mesh.ARRAY_VERTEX][i]), "something orange isn't a way through, at %s" % arrays[Mesh.ARRAY_VERTEX][i])
	print("  cargo: both ladder rails in reach, only the hatch is orange")
	ship.free()


## In a crisis everyone runs to the spares shelf: there's a clear walk to it from
## the door, everything that spawns on it lands on it and can be seen from the
## door, and there's room for the spare coil. The rail across from it is clear.
func _check_utility() -> void:
	const SHELF_TOP := 0.9
	const EYES := Vector3(-1.5, 1.6, 1.5)  # In the doorway.
	const SPARES: Array[String] = ["AirTank2", "AirTank3", "Cartridge2", "GrapplingHook1"]
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	for i in 5:
		await physics_frame
	var room: Node3D = ship.get_node("Rooms/Utility/Room")
	var dressing: TriangleMesh = (room.get_node("Dressing") as MeshInstance3D).mesh.generate_triangle_mesh()
	var space := ship.get_world_3d().direct_space_state

	for spare in SPARES:
		var at: Vector3 = (ship.get_node("ItemSpawns/" + spare) as Node3D).global_position
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 0.5, 1))
		_check(not hit.is_empty() and is_equal_approx(hit.position.y, SHELF_TOP), "%s doesn't land on the shelf" % spare)
		_check(dressing.intersect_segment(EYES, at).is_empty(), "the dressing hides %s from the door" % spare)
	var coil := AABB(room.COIL - Vector3(0.13, 0.12, 0.13), Vector3(0.26, 0.4, 0.26))
	for spare in SPARES:
		var at: Vector3 = (ship.get_node("ItemSpawns/" + spare) as Node3D).global_position
		_check(not coil.grow(0.15).has_point(at), "%s is in the spare coil's place" % spare)
	for i in 6:
		for j in 6:
			var at := coil.position + Vector3(coil.size.x * i / 5.0, 0, coil.size.z * j / 5.0)
			_check(dressing.intersect_segment(at, at + Vector3.UP * coil.size.y).is_empty(), "something is in the spare coil's place")

	var walk := PhysicsShapeQueryParameters3D.new()
	walk.shape = CapsuleShape3D.new()
	(walk.shape as CapsuleShape3D).radius = 0.35
	(walk.shape as CapsuleShape3D).height = 1.8
	walk.collision_mask = 1
	for z: float in [0.9, 1.5, 2.1]:
		walk.transform.origin = Vector3(-0.8, 0.95, z)
		walk.motion = Vector3(-4.9, 0, 0)
		_check(space.cast_motion(walk)[0] == 1.0, "something is in the way to the shelf at z %.1f" % z)

	var rail: Node3D = ship.get_node("Rails/UtilityRailAft")
	var along: Vector3 = rail.axis() * rail.length / 2.0
	for i in 41:
		var at: Vector3 = rail.global_position + along * lerpf(-0.99, 0.99, i / 40.0)
		var eyes := Vector3(at.x, 1.6, 1.5)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at, 1))
		_check(hit.get("collider") == rail, "UtilityRailAft can't be reached at %s" % at)
		_check(dressing.intersect_segment(eyes, at).is_empty(), "the dressing hides UtilityRailAft at %s" % at)
	print("  utility: %d spares on the shelf and in sight, the way to them clear" % SPARES.size())
	ship.free()


## What a player uses in one artillery room is where it is in the other, mirrored,
## and hiding the cap leaves the ring open, with nothing in the donor color in it.
func _check_artillery() -> void:
	const MIRROR := Vector3(-1, 1, 1)
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	for i in 5:
		await physics_frame
	var places: Array = []
	for room_name: String in ["ArtilleryPort", "ArtilleryStarboard"]:
		var room: Node3D = ship.get_node("Rooms/%s/Room" % room_name)
		var dressing: MeshInstance3D = room.get_node("Dressing")
		var solids := dressing.get_node("Solids").get_children()
		_check(solids.size() == 1, "%s: only the shell rack should collide" % room_name)
		_check(room.find_children("*", "RigidBody3D", true, false).is_empty(), "%s: a shell is loose" % room_name)
		var rack: CollisionShape3D = solids[0]
		var call_box: Node3D = dressing.get_node("MountCallBox")
		places.append([rack.global_position, (rack.shape as BoxShape3D).size, call_box.global_position, room.cap.global_position])

		_check(room.cap.is_visible_in_tree(), "%s: the ring isn't capped" % room_name)
		room.cap.fit()
		_check(not room.cap.visible and dressing.is_visible_in_tree(), "%s: hiding the cap hides more than the cap" % room_name)
		var donor := ShipKit.color(room.donor)
		var in_ring := 0
		for surface in dressing.mesh.get_surface_count():
			var arrays := dressing.mesh.surface_get_arrays(surface)
			for i in arrays[Mesh.ARRAY_VERTEX].size():
				var away: Vector3 = arrays[Mesh.ARRAY_VERTEX][i] - room.cap.global_position
				if absf(away.x) > 0.3 or Vector2(away.y, away.z).length() > 1.26:
					continue
				in_ring += 1
				var painted: Color = arrays[Mesh.ARRAY_COLOR][i]
				_check(absf(painted.r - donor.r) + absf(painted.g - donor.g) + absf(painted.b - donor.b) > 0.01,
					"%s: part of the cap is left in the ring" % room_name)
		_check(in_ring > 100, "%s: the ring goes with its cap" % room_name)
	for i in places[0].size():
		var mirrored: Vector3 = places[0][i] * (Vector3.ONE if i == 1 else MIRROR)
		_check(mirrored.is_equal_approx(places[1][i]), "the artillery rooms don't mirror: %s and %s" % [places[0][i], places[1][i]])
	print("  artillery: both rooms mirror each other, and the caps come off")
	ship.free()


## All three crew rooms are the same scene with the furniture in the same place,
## mirrored to starboard. The way in and the middle of the room are clear, walking
## and drifting, and the mark on the wall can make way for a cosmetic.
func _check_crew_rooms() -> void:
	const CLEAR_FROM := 1.4  # Aft of the fore wall, past the bunk.
	const NEAR_WALL := 0.2  # What a dressed wall may take off the room.
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	for i in 5:
		await physics_frame
	var space := ship.get_world_3d().direct_space_state
	var furniture: Array = []
	for number in [1, 2, 3]:
		var what := "Crew %d" % number
		var room: Node3D = ship.get_node("Rooms/Crew%d/Room" % number)
		_check(room.scene_file_path == "res://scenes/ship/crew_room.tscn", "%s isn't the shared crew room" % what)
		var dressing: MeshInstance3D = room.get_node("Dressing")
		var places: Array = [room.wall_space.position * Vector3(room.side, 1, 1)]
		for solid: CollisionShape3D in dressing.get_node("Solids").get_children():
			places.append(solid.position * Vector3(room.side, 1, 1))
			places.append((solid.shape as BoxShape3D).size)
		furniture.append(places)
		_check(places.size() == furniture[0].size(), "%s doesn't have the same furniture" % what)
		for i in mini(places.size(), furniture[0].size()):
			_check(places[i].is_equal_approx(furniture[0][i]), "%s isn't laid out like Crew 1: %s" % [what, places[i]])

		# In through the door to the middle, then all over the middle.
		var player := PhysicsShapeQueryParameters3D.new()
		player.shape = CapsuleShape3D.new()
		(player.shape as CapsuleShape3D).radius = 0.35
		(player.shape as CapsuleShape3D).height = 1.8
		player.collision_mask = 1
		var door: float = (room.door.x + room.door.y) / 2.0
		player.transform = room.global_transform * Transform3D(Basis.IDENTITY, Vector3(-room.side * 4.2, 0.95, door))
		player.motion = Vector3(room.side * 4.2, 0, 0)
		_check(space.cast_motion(player)[0] == 1.0, "%s: something is in the way in" % what)
		player.shape = BoxShape3D.new()
		(player.shape as BoxShape3D).size = Vector3(4.6, 2.3, room.length - CLEAR_FROM - 0.3)
		player.transform = room.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.25, (CLEAR_FROM + room.length - 0.3) / 2.0))
		player.motion = Vector3.ZERO
		_check(space.intersect_shape(player, 1).is_empty(), "%s: something is in the middle of the room" % what)
		for surface in dressing.mesh.get_surface_count():
			for at: Vector3 in dressing.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				_check(at.y < 0.02 or at.y > 2.4 or absf(at.x) > room.WIDTH / 2.0 - NEAR_WALL or at.z < CLEAR_FROM
					or at.z > room.length - NEAR_WALL, "%s: the dressing sticks into the room at %s" % [what, at])

		_check(room.wall_space.is_visible_in_tree(), "%s: the wall space isn't marked" % what)
		room.wall_space.fit()
		_check(not room.wall_space.visible and dressing.is_visible_in_tree(), "%s: hiding the mark hides more than the mark" % what)
	print("  crew rooms: all three alike, with the way in and the middle clear")
	ship.free()


## `ends` are the doorways across the hall: a name, z, width and depth.
func _check_hall(ship: Node3D, room: Node3D, floor_y: float, ends: Array, rails: Array[String]) -> void:
	const FEET := 0.03  # Over the floor tiles.
	const HEAD := 2.1   # Under the frames' cut corners.
	const EYES := 1.6
	var hall: String = room.get_parent().name
	var dressing: TriangleMesh = (room.get_node("Dressing") as MeshInstance3D).mesh.generate_triangle_mesh()
	var space := ship.get_world_3d().direct_space_state

	# Straight through each frame, from edge to edge and floor to head.
	var doorways: Array = []
	for door: Array in room.DOORS:
		doorways.append([door[3], Vector3(door[0] * 1.5, floor_y, door[1]), Vector3.BACK, Vector3.RIGHT, door[2], room.DOOR_DEPTH])
	for end: Array in ends:
		doorways.append([end[0], Vector3(0, floor_y, end[1]), Vector3.RIGHT, Vector3.BACK, end[2], end[3]])
	for door: Array in doorways:
		var half: float = door[4] / 2.0 - 0.01
		var within: float = door[5] / 2.0 - 0.02
		for i in 21:
			for j in 21:
				var at: Vector3 = door[1] + door[2] * lerpf(-half, half, i / 20.0) + Vector3.UP * lerpf(FEET, HEAD, j / 20.0)
				var hit := dressing.intersect_segment(at - door[3] * within, at + door[3] * within)
				_check(hit.is_empty(), "%s: something is in the doorway: %s, at %s" % [hall, door[0], hit.get("position")])

	for rail_name in rails:
		var rail: Node3D = ship.get_node("Rails/" + rail_name)
		var along: Vector3 = rail.axis() * rail.length / 2.0
		for side: Vector3 in [Vector3.ZERO, rail.global_basis.x, -rail.global_basis.x, rail.global_basis.z, -rail.global_basis.z]:
			var line: Vector3 = rail.global_position + side * rail.RADIUS
			var hit := dressing.intersect_segment(line - along, line + along)
			_check(hit.is_empty(), "something is on %s at %s" % [rail_name, hit.get("position")])
		for i in 41:
			var at: Vector3 = rail.global_position + along * lerpf(-0.99, 0.99, i / 40.0)
			var eyes := Vector3(0, floor_y + EYES, at.z)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at, 1))
			_check(hit.get("collider") == rail, "%s can't be reached at %s" % [rail_name, at])
			_check(dressing.intersect_segment(eyes, at).is_empty(), "the dressing hides %s at %s" % [rail_name, at])
	print("  %s: %d doorways and %d rails clear" % [hall, doorways.size(), rails.size()])


## Every thruster in every bay, running and not, and the tank at every level: the
## inside and the stern outside agree, and nothing is on the wrong side of the wall.
func _check_engines() -> void:
	const HOSE_IN_ON: Array = [[true, true], [true, false], [false, true], [false, false]]
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	await process_frame
	var view: Node3D = ship.get_node("Rooms/EngineRoom/Engines")
	var nozzles := ship.get_node("Exterior/SternNozzles").get_children()
	_check(view.state == view.PRESETS["day-one"], "the engines don't start in the day-one state")
	var kinds: Dictionary = view.bays[0].KINDS
	var types: Array = kinds.keys() + [""]
	var shown := 0
	for type: String in types:
		for plugged: Array in HOSE_IN_ON:
			for fuel: float in [0.0, 1.0, 60.0, 120.0]:
				var bay := {"type": type, "hose": plugged[0], "on": plugged[1]}
				view.show_state({"cells": 3, "fuel": fuel, "bays": [bay, bay, bay, bay]})
				shown += 1
				var runs: bool = type != "" and plugged[0] and plugged[1] and fuel > 0.0
				var what := "with %s, hose %s, lever %s, %d gas" % [type if type else "empty bays", plugged[0], plugged[1], fuel]
				for i in 4:
					var inside: Node3D = view.bays[i].get_node("Shown")
					var outside: Node3D = nozzles[i].get_node("Shown")
					_check(inside.has_node("Core") == (type != ""), "bay %d is wrong %s" % [i + 1, what])
					_check(_has_tint(inside, "cart") == runs, "bay %d's lamp is wrong %s" % [i + 1, what])
					_check(outside.has_node("Plume") == runs, "nozzle %d's plume is wrong %s" % [i + 1, what])
					if type != "":
						_check(_has_tint(inside, kinds[type].tint), "bay %d isn't a %s thruster" % [i + 1, type])
						_check(_has_tint(outside, kinds[type].glow) == runs, "nozzle %d's glow is wrong %s" % [i + 1, what])
					for body in inside.find_children("*", "VisualInstance3D", true, false):
						_check(body.layers == 1, "bay %d draws outside" % [i + 1])
					for body in [outside] + outside.find_children("*", "VisualInstance3D", true, false):
						_check(body.layers == 2, "nozzle %d draws %s inside" % [i + 1, body.name])
					_check((outside as MeshInstance3D).get_aabb().position.z > -0.05, "nozzle %d reaches into the hull" % [i + 1])
					var stern: AABB = inside.global_transform * (inside as MeshInstance3D).get_aabb()
					_check(stern.end.z < 12.0, "bay %d reaches through the stern wall %s" % [i + 1, what])
				var rack: Node3D = view.rack.get_node("Shown")
				_check(_has_tint(rack, "fuel") == runs, "the hoses are wrong %s" % what)
				_check(_has_tint(rack, "hose") == not runs, "the hoses are wrong %s" % what)
				for tank: Node3D in view.tanks:
					var gas: MeshInstance3D = tank.get_node_or_null("Shown/Gas")
					var height: float = (gas.mesh as CylinderMesh).height if gas else 0.0
					_check(is_equal_approx(height, tank.GAS_HEIGHT * fuel / 120.0), "%s shows %.2f m of gas %s" % [tank.name, height, what])
	for cells: int in [1, 2, 3]:
		view.show_state({"cells": cells, "fuel": 40.0, "bays": view.PRESETS["day-one"].bays})
		for i in 3:
			_check(view.tanks[i].has_node("Shown/Glass") == (i < cells), "cell %d is wrong with %d fitted" % [i + 1, cells])
	for preset: String in view.PRESETS:
		view.show_preset(preset)
		for node: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false) \
				+ ship.get_node("Exterior/SternNozzles").find_children("*", "MeshInstance3D", true, false):
			for surface in node.mesh.get_surface_count():
				_check(_bad_triangles(node.mesh.surface_get_arrays(surface)) == 0, "%s has triangles facing the wrong way (%s)" % [node.name, preset])
	print("  engines: %d states shown, inside and outside" % shown)
	ship.free()


## Each kind of trouble shows in its own way, and only in that way.
func _check_stabilizer() -> void:
	const STEP := 1.0 / 60.0
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	await process_frame
	var view: Node3D = ship.get_node("Rooms/EngineRoom/GravityStabilizer")
	view.set_process(false)
	_check(view.state == view.PRESETS["day-one"], "the stabilizer doesn't start in the day-one state")
	var lilac := ShipKit.color("lilac")
	for preset: String in view.PRESETS:
		view.show_preset(preset)
		var state: Dictionary = view.state
		# Let it settle, then watch it for ten seconds.
		for i in 600:
			view._process(STEP)
		var slowest := INF
		var fastest := 0.0
		var tilt := 0.0
		var darkest := INF
		for i in 600:
			var from: float = view._rings[0].rotation.y
			view._process(STEP)
			var speed := absf(angle_difference(from, view._rings[0].rotation.y)) / STEP
			slowest = minf(slowest, speed)
			fastest = maxf(fastest, speed)
			tilt = maxf(tilt, view._gyro.rotation.length())
			darkest = minf(darkest, view._core_material.albedo_color.b / lilac.b)
		if state.failed:
			_check(fastest == 0.0 and tilt == 0.0 and darkest < 0.2, "a failed stabilizer still moves or glows")
		else:
			_check(is_equal_approx(snappedf(fastest, 0.01), view.RING_SPEEDS.x), "%s: the outer ring turns at %.2f rad/s" % [preset, fastest])
			_check((slowest < fastest * 0.5) == (state.grease < view.LOW), "%s: it slows to %.2f rad/s" % [preset, slowest])
			_check((tilt > 0.02) == (state.align < view.WOBBLE_BELOW), "%s: it tilts by %.3f" % [preset, tilt])
			_check((darkest < 0.7) == (state.coil < view.LOW), "%s: the core dims to %.2f" % [preset, darkest])
		var shown: Node3D = view.get_node("Shown")
		for level: float in [state.grease, state.align, state.coil]:
			_check(_has_tint(shown, view.gauge_tint(level)), "%s: no %s gauge for %d" % [preset, view.gauge_tint(level), level])
		_check(_has_tint(shown, "lilac") == (state.coil > 0.0), "%s: the coil in the stand is wrong" % preset)
		_check(_has_tint(shown, "bone") == state.mk2, "%s: the side tanks are wrong" % preset)
		for node: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
			for surface in node.mesh.get_surface_count():
				_check(_bad_triangles(node.mesh.surface_get_arrays(surface)) == 0, "%s has triangles facing the wrong way (%s)" % [node.name, preset])
	print("  stabilizer: %d states shown" % view.PRESETS.size())
	ship.free()


## The electrical room is closed off but for its doorway: two players fit, one can walk
## in and turn, its rail can be reached, and the engines and the crew on the floor below
## show through the window, which is solid. Nothing in it can be used.
func _check_electrical() -> void:
	const DECK_Y := 3.5
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	for i in 5:
		await physics_frame
	var room: Node3D = ship.get_node("Rooms/Electrical/Room")
	var box: AABB = room.ROOM
	var space := ship.get_world_3d().direct_space_state
	var dressing: MeshInstance3D = room.get_node("Dressing")
	var looks := dressing.mesh.generate_triangle_mesh()
	for surface in dressing.mesh.get_surface_count():
		_check(_bad_triangles(dressing.mesh.surface_get_arrays(surface)) == 0, "the electrical room has triangles facing the wrong way")
	_check(not _has_tint(dressing, "brass"), "the electrical room has brass, like the emergency battery")
	for node: Node in room.find_children("*", "", true, false):
		_check(not node.has_method("interact") and not node is Area3D, "%s in the electrical room offers something to use" % node.name)

	# In through the doorway, carrying something, and room for two.
	var player := PhysicsShapeQueryParameters3D.new()
	player.shape = CapsuleShape3D.new()
	(player.shape as CapsuleShape3D).radius = 0.35
	(player.shape as CapsuleShape3D).height = 1.8
	player.collision_mask = 1
	for z: float in [-0.15, 0.0, 0.15]:
		player.transform.origin = Vector3(3.0, DECK_Y + 0.95, room.DOOR.x + z)
		player.motion = Vector3(2.4, 0, 0)
		_check(space.cast_motion(player)[0] == 1.0, "something is in the electrical room's doorway")
	player.motion = Vector3.ZERO
	for at: Vector2 in [Vector2(4.6, 5.3), Vector2(5.5, 5.3), Vector2(4.6, 5.9), Vector2(5.4, 5.9)]:
		player.transform.origin = Vector3(at.x, DECK_Y + 0.95, at.y)
		_check(space.intersect_shape(player, 1).is_empty(), "there's no room to stand at %s in the electrical room" % at)

	# From the middle, nothing gets out except through the doorway, not even a cartridge.
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.05
	ball.collision_mask = 1
	var from := Vector3(5.2, 5.0, 5.5)
	var out := 0
	for i in 3000:
		var y := 1.0 - 2.0 * (i + 0.5) / 3000.0
		var turn := i * PI * (3.0 - sqrt(5.0))
		ball.transform.origin = from
		ball.motion = Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y)) * 5.0
		var end := from + ball.motion * space.cast_motion(ball)[0]
		if box.grow(0.01).has_point(end):
			continue
		var at_wall := from + (end - from) * inverse_lerp(from.x, end.x, room.DECK_WALL) if end.x < room.DECK_WALL else end
		_check(absf(at_wall.z - room.DOOR.x) < room.DOOR.y / 2.0 + 0.05 and at_wall.y < DECK_Y + ShipKit.DOOR_HEIGHT + 0.05
			and at_wall.x < box.position.x, "there's a way out of the electrical room at %s" % at_wall)
		out += 1
	_check(out > 0, "the electrical room's doorway is shut")
	# And nothing comes up past the deck's edges from below, anywhere at this end.
	for i in 15:
		for j in 12:
			ball.transform.origin = Vector3(lerpf(3.8, 6.78, i / 14.0), 3.0, lerpf(4.22, 6.4, j / 11.0))
			ball.motion = Vector3.UP * 2.0
			if space.intersect_shape(ball, 1).is_empty():  # Not in the stabilizer.
				_check(space.cast_motion(ball)[0] < 0.5, "there's a way up past the deck at %s" % ball.transform.origin)

	# Through the window: every bay on this side, and a head on the floor by the tank.
	var pane: Rect2 = room.WINDOW
	var middle := Vector3(pane.get_center().x, pane.get_center().y, room.AFT_WALL)
	for side: float in [-1.0, 1.0]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(middle + Vector3(0, 0, side * 0.4), middle - Vector3(0, 0, side * 0.4), 1))
		_check(not hit.is_empty() and absf(hit.position.z - room.AFT_WALL) < 0.03, "the window isn't solid")
	var glass: MeshInstance3D = room.get_node("Glass")
	_check((glass.material_override as StandardMaterial3D).albedo_color.a < 0.3, "the window isn't see-through")
	for seen: Array in [["bay 2", Vector3(3.6, 1.7, 11.0)], ["bay 4", Vector3(3.6, 5.3, 11.0)], ["a crewmate below", Vector3(4.6, 1.6, 9.0)]]:
		var eyes := Vector3(5.1, DECK_Y + 1.6, 6.0)
		_check(looks.intersect_segment(eyes, seen[1]).is_empty() and looks.intersect_segment(seen[1], eyes).is_empty(),
			"%s doesn't show through the electrical room's window" % seen[0])

	var rail: Node3D = ship.get_node("Rails/ElectricalRail")
	for i in 21:
		var at: Vector3 = rail.global_position + rail.axis() * rail.length * lerpf(-0.49, 0.49, i / 20.0)
		var eyes := Vector3(5.2, 5.1, 5.4)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at, 1))
		_check(hit.get("collider") == rail and looks.intersect_segment(eyes, at).is_empty(), "ElectricalRail can't be reached at %s" % at)
	print("  electrical room: closed but for its doorway, with the engines and the crew below in its window")
	ship.free()


## Every upgrade has a place in the ship. Its mount or its model shows, never both,
## and the model only collides while it shows. Fitted, no model covers a rail, a
## doorway's way through, an item's or a player's spawn point, or offers anything to use.
func _check_upgrades() -> void:
	const EYES := 0.75  # How far a player's eyes are from a rail they hold.
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	for i in 5:
		await physics_frame
	var upgrades: Node = ship.get_node("ShipUpgrades")
	var mounts := ship.find_children("Mount*", "Node3D", true, false).filter(func(m: Node) -> bool: return "upgrade" in m)
	var empty := mounts.filter(func(m: Node) -> bool: return m.upgrade == "" and m.is_visible_in_tree()).map(func(m: Node) -> String: return String(m.name))
	empty.sort()
	_check(empty == ["MountBurnGauge", "MountFlightComputer", "MountLaunchKey", "MountLaunchKey",
		"MountSignalScope", "MountYoke",
		"MountYourStuffHere", "MountYourStuffHere", "MountYourStuffHere", "MountYourStuffHere"],
		"the mounts without an upgrade are %s" % [empty])
	mounts = mounts.filter(func(m: Node) -> bool: return m.upgrade != "")
	for mount: Node3D in mounts:
		_check(mount.upgrade in upgrades.IDS, "%s is for %s, which isn't an upgrade" % [mount.name, mount.upgrade])
	for id: String in upgrades.IDS:
		var count := mounts.filter(func(m: Node) -> bool: return m.upgrade == id).size()
		var wanted := 2 if id == "call_box" else 0 if id.begins_with("fuel_cell") or id == "stabilizer_mk2" else 1
		_check(count == wanted, "%s has %d mounts, not %d" % [id, count, wanted])

	var stabilizer: Node3D = ship.get_node("Rooms/EngineRoom/GravityStabilizer")
	var space := ship.get_world_3d().direct_space_state
	for fitted: Array in [[], upgrades.IDS, []]:
		upgrades._set_fitted(PackedStringArray(fitted))
		await physics_frame
		await physics_frame
		var all := not fitted.is_empty()
		_check(stabilizer.is_mk2() == all and _has_tint(stabilizer.get_node("Shown"), "bone") == all, "the stabilizer is the wrong model")
		for mount: Node3D in mounts:
			var part: Node3D = mount.part
			_check(mount.is_visible_in_tree() != all and part.is_visible_in_tree() == all, "%s shows wrong with %s fitted" % [mount.name, fitted])
			for shape: CollisionShape3D in part.find_children("*", "CollisionShape3D", true, false):
				var inside := PhysicsPointQueryParameters3D.new()
				inside.position = shape.global_position
				inside.collision_mask = 1
				var hits := space.intersect_point(inside).map(func(hit: Dictionary) -> Node: return hit.collider)
				_check((shape.get_parent() in hits) == all, "%s collides wrong with %s fitted" % [part.name, fitted])
		if not all:
			continue
		for mount: Node3D in mounts:
			var part: MeshInstance3D = mount.part
			for surface in part.mesh.get_surface_count():
				_check(_bad_triangles(part.mesh.surface_get_arrays(surface)) == 0, "%s has triangles facing the wrong way" % part.name)
			for node: Node in [part] + part.find_children("*", "", true, false):
				_check(not node.has_method("interact") and not node is Area3D, "%s offers something to use" % part.name)
			var model: TriangleMesh = part.mesh.generate_triangle_mesh()
			var box := part.global_transform * part.get_aabb()
			for rail: Node3D in ship.get_node("Rails").get_children():
				# All round the rail, as thick as its collision, and from a holder's eyes.
				for i in 41:
					var at: Vector3 = rail.global_position + rail.axis() * rail.length * lerpf(-0.5, 0.5, i / 40.0)
					_check(not box.grow(rail.RADIUS * 2.0).has_point(at), "%s is on %s at %s" % [part.name, rail.name, at])
					for j in 16:
						var out := Vector3.UP.rotated(Vector3.RIGHT, j * TAU / 16.0) if absf(rail.axis().x) > 0.5 \
							else Vector3.UP.rotated(Vector3.BACK, j * TAU / 16.0) if absf(rail.axis().z) > 0.5 \
							else Vector3.BACK.rotated(Vector3.UP, j * TAU / 16.0)
						# Not from right above or below, where nobody holds a rail from.
						_check(absf(out.y) > 0.6 or model.intersect_segment(at + out * EYES, at).is_empty(),
							"%s hides %s at %s" % [part.name, rail.name, at])
			for marker: Node3D in ship.get_node("ItemSpawns").get_children() + ship.get_node("SpawnPoints").get_children():
				_check(not box.grow(0.3).has_point(marker.global_position), "%s is on %s" % [part.name, marker.name])
	print("  upgrades: %d mounts, each with its model, clear of the rails and spawn points" % mounts.size())
	ship.free()


## Whether anything in a kit's mesh is painted with this tint.
func _has_tint(node: MeshInstance3D, tint: String) -> bool:
	var wanted := ShipKit.color(tint)
	for surface in node.mesh.get_surface_count():
		for painted in node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]:
			if absf(painted.r - wanted.r) + absf(painted.g - wanted.g) + absf(painted.b - wanted.b) < 0.01:
				return true
	return false


## Godot draws a triangle from the side its corners go clockwise on. That has to
## be the side its normals point to.
func _bad_triangles(arrays: Array) -> int:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var bad := 0
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var facing := (vertices[indices[i + 2]] - a).cross(vertices[indices[i + 1]] - a)
		var normal := normals[indices[i]] + normals[indices[i + 1]] + normals[indices[i + 2]]
		if not a.is_finite() or not normal.is_finite() or facing.dot(normal) < -1e-9:
			bad += 1
	return bad


## Every room has a warm light and a red one. While a system is down the warm
## ones, the strips and the ambient light dim, and afterwards they come back.
func _check_lighting() -> void:
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	await process_frame
	var alarm_script: GDScript = load("res://scripts/ship/alarm_light.gd")
	var room_lights := get_nodes_in_group("room_lights")
	for room: Node in ship.get_node("Rooms").get_children():
		var lights := room.find_children("*", "OmniLight3D", true, false)
		_check(lights.any(func(l: Node) -> bool: return l in room_lights), "%s has no room light" % room.name)
		_check(lights.any(func(l: Node) -> bool: return l.get_script() == alarm_script), "%s has no alarm light" % room.name)
	var lighting: Node = ship.get_node("Lighting")
	var environment: Environment = lighting.environment.environment
	var lamp: StandardMaterial3D = ShipKit.LAMP
	var levels := func() -> Array:
		return room_lights.map(func(l: Light3D) -> float: return l.light_energy) + [environment.ambient_light_energy, lamp.albedo_color.v]
	var normal: Array = levels.call()
	var broken := GDScript.new()
	broken.source_code = "extends Node\nfunc is_failed() -> bool: return true\n"
	broken.reload()
	var system: Node = broken.new()
	system.add_to_group("ship_systems")
	root.add_child(system)
	lighting._process(1.0)
	var dimmed: Array = levels.call()
	for i in normal.size():
		_check(dimmed[i] > 0.15 * normal[i] and dimmed[i] < 0.4 * normal[i], "light %d goes from %.2f to %.2f in an alarm" % [i, normal[i], dimmed[i]])
	system.free()
	lighting._process(1.0)
	_check(levels.call() == normal, "the lights don't come back after an alarm")
	var steady := range(10).map(func(i: int) -> float: return alarm_script.energy_at(i / 10.0, true))
	_check(steady.min() == steady.max() and steady[0] > 0.0, "the steady alarm light isn't steady")
	_check_unseen_lights(ship, lighting, room_lights)
	print("  lighting: %d room lights dim in an alarm and come back, and go off where they don't show" % room_lights.size())
	ship.free()


## The camera's room decides which room lights are off, because they don't show from it. It must never turn
## off the lights of the room it's in, and every name in the tables must be real.
func _check_unseen_lights(ship: Node3D, lighting: Node, room_lights: Array[Node]) -> void:
	var names := room_lights.map(func(l: Node) -> String: return String(l.name).trim_prefix("Light"))
	for place: String in lighting.PLACES:
		_check(ship.has_node("Rooms/" + place), "%s in PLACES isn't a room" % place)
		_check(lighting.UNSEEN.has(place), "%s isn't in UNSEEN" % place)
		for unseen: String in lighting.UNSEEN[place]:
			_check(unseen in names, "%s in UNSEEN isn't a room light" % unseen)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	var sun: Light3D = ship.get_node("Exterior/Sun")
	for room: Node in ship.get_node("Rooms").get_children():
		for own: Light3D in room.find_children("*", "OmniLight3D", true, false):
			camera.global_position = own.global_position
			lighting._process(0.0)
			_check(lighting.place_of(own.global_position) == String(room.name), "%s isn't in %s" % [own.name, room.name])
			_check(own.shown if own.is_in_group("alarm_lights") else own.visible, "%s is off in its own room" % own.name)
			_check(not sun.visible, "the sun is on in %s" % room.name)
	camera.global_position = ship.get_node("ExteriorView").global_position
	lighting._process(0.0)
	_check(sun.visible, "the sun is off outside")
	for light: Light3D in room_lights:
		var shows: bool = String(light.name).trim_prefix("Light") in lighting.FROM_OUTSIDE
		_check(light.visible == shows, "%s is %s outside" % [light.name, "on" if light.visible else "off"])
	for name: String in lighting.FROM_OUTSIDE:
		_check(name in names, "%s in FROM_OUTSIDE isn't a room light" % name)
	camera.free()


## The outer hull: one mesh drawn with the exterior and one body, the same on every
## launch, that keep out of the rooms. What's bolted on doesn't collide, the bare
## mounts are clear, and each cowl clears its nozzle, whatever is fitted.
func _check_hull() -> void:
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	await process_frame
	var hull: Node3D = ship.get_node("Exterior/Hull")
	var mesh: MeshInstance3D = hull.get_node("Mesh")
	var body: StaticBody3D = hull.get_node("Body")
	_check(hull.find_children("*", "VisualInstance3D", true, false) == [mesh], "the hull isn't all in one mesh")
	_check(mesh.mesh.get_surface_count() <= 4, "the hull has %d surfaces, not one per material" % mesh.mesh.get_surface_count())
	_check(mesh.layers == 2, "the hull isn't on the exterior's visual layer")
	_check(hull.find_children("*", "CollisionObject3D", true, false) == [body], "the hull isn't one body")
	_check(body.collision_layer == 1 and body.collision_mask == 0, "the hull's body isn't on just the ship's layer")
	var solid: PackedVector3Array = (body.get_node("Shape").shape as ConcavePolygonShape3D).get_faces()

	var again: Node3D = hull.get_script().new()
	root.add_child(again)
	var other: Mesh = (again.get_node("Mesh") as MeshInstance3D).mesh
	_check(solid == (again.get_node("Body/Shape").shape as ConcavePolygonShape3D).get_faces(), "the hull's collision changes between launches")
	var drawn := PackedVector3Array()
	for surface in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(surface)
		_check(arrays == other.surface_get_arrays(surface), "the hull changes between launches")
		_check(_bad_triangles(arrays) == 0, "the hull has triangles facing the wrong way")
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			drawn.append(arrays[Mesh.ARRAY_VERTEX][i])
	_check_paint(hull, mesh, again)
	again.free()

	for cavity: Array in CAVITIES:
		for faces: PackedVector3Array in [drawn, solid]:
			var at := _first_inside(faces, cavity[0], cavity[1])
			_check(at == Vector3.INF, "the hull reaches inside at %s" % at)
	var gun: Vector3 = hull.GUN_MOUNT
	for mount: Array in [["dish", hull.DISH_MOUNT, hull.DISH_CLEAR], ["starboard gun", gun, hull.GUN_CLEAR],
			["port gun", gun * Vector3(-1, 1, 1), hull.GUN_CLEAR]]:
		var clear: float = mount[2]
		var over := AABB(mount[1] + Vector3(-clear, 0.01, -clear), Vector3(2.0 * clear, 4.0, 2.0 * clear))
		var under := AABB(mount[1] + Vector3(-clear, -0.05, -clear), Vector3(2.0 * clear, 0.06, 2.0 * clear))
		_check(_first_inside(drawn, over) == Vector3.INF, "something stands on the %s's mount at %s" % [mount[0], _first_inside(drawn, over)])
		_check(_first_inside(drawn, under) != Vector3.INF, "the %s has no mount" % mount[0])
	await _check_hull_solid(ship, hull)
	_check_cowls(ship, hull)
	print("  hull: %d triangles, %d of them solid, outside every room" % [drawn.size() / 3, solid.size() / 3])
	ship.free()


## The worn paint is the same on another copy, no color on it means something but the
## roof rails' yellow, and the name is whole, on the flat part of the wall.
func _check_paint(hull: Node3D, mesh: MeshInstance3D, again: Node3D) -> void:
	var painted := 0
	var tints := {}
	for tint in HULL_TINTS:
		tints[ShipKit.color(tint).to_html(false)] = tint
	var rail: Vector2 = (hull.section(0.0)[hull.WALL_TOP] + hull.section(0.0)[hull.ROOF_EDGE]) / 2.0 + Vector2(0.2, 0.2)
	for surface in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(surface)
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			var hex: String = (arrays[Mesh.ARRAY_COLOR][i] as Color).to_html(false)
			var at: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
			if not _check(tints.has(hex), "the hull has #%s on it at %s" % [hex, at]):
				break
			if tints[hex] == "grip" and not _check(Vector2(absf(at.x), at.y).distance_to(rail) < 0.06,
					"the hull has the rails' yellow at %s" % at):
				break
		var material := mesh.mesh.surface_get_material(surface) as ShaderMaterial
		if material == null:
			continue
		painted += 1
		var other: ShaderMaterial = again.get_node("Mesh").mesh.surface_get_material(surface)
		_check(material.shader == other.shader, "the hull's paint changes between launches")
		for uniform: Dictionary in material.shader.get_shader_uniform_list():
			if uniform.name != "name_mask":
				_check(material.get_shader_parameter(uniform.name) != null, "the hull's paint has no %s" % uniform.name)
				_check(material.get_shader_parameter(uniform.name) == other.get_shader_parameter(uniform.name),
					"the paint's %s changes between launches" % uniform.name)
	_check(painted == 1, "%d of the hull's surfaces are painted" % painted)

	var mask: Image = hull.name_mask()
	_check(mask.get_data() == again.name_mask().get_data(), "the name changes between launches")
	# Its two lines, with clear paint round them and between them.
	mask.clear_mipmaps()
	var rows := PackedInt32Array()
	for y in mask.get_height():
		if mask.get_region(Rect2i(0, y, mask.get_width(), 1)).get_used_rect().has_area():
			rows.append(y)
	var lines := 1 if rows else 0
	for i in range(1, rows.size()):
		lines += 1 if rows[i] > rows[i - 1] + 20 else 0
	_check(lines == 2, "the name has %d lines, not 2" % lines)
	var used := mask.get_used_rect()
	_check(Rect2i(Vector2i.ZERO, mask.get_size()).grow(-5).encloses(used), "the name is cut off: %s" % used)
	for z: float in [hull.NAME_Z - hull.NAME_SIZE.x / 2.0, hull.NAME_Z + hull.NAME_SIZE.x / 2.0]:
		var wall: PackedVector2Array = hull.section(z)
		_check(is_equal_approx(wall[hull.SHOULDER].x, wall[hull.WALL_TOP].x) and wall[hull.SHOULDER].y < hull.NAME_Y - hull.NAME_SIZE.y / 2.0
			and wall[hull.WALL_TOP].y > hull.NAME_Y + hull.NAME_SIZE.y / 2.0, "the name runs off its wall")
	for rib: float in hull.RIBS:
		_check(absf(rib - hull.NAME_Z) > hull.NAME_SIZE.x / 2.0 + 0.17, "the frame at %s covers the name" % rib)


## Rays from outside, and what they hit: the hull itself, straight through what's bolted on.
func _check_hull_solid(ship: Node3D, hull: Node3D) -> void:
	for i in 2:
		await physics_frame
	var half: PackedVector2Array = hull.section(0.0)
	var wall := half[hull.WALL_TOP]
	var roof := half[hull.ROOF_EDGE]
	var hip := half[hull.HIP]
	var shoulder := half[hull.SHOULDER]
	var rail := (wall + roof) / 2.0 + Vector2(0.2, 0.0)
	var rail_y := remap(rail.x, wall.x, roof.x, wall.y, roof.y)
	var pipe_x := (hip.x + shoulder.x) / 2.0 + 0.22
	var pipe_y := remap(pipe_x, hip.x, shoulder.x, hip.y, shoulder.y)
	var space := ship.get_world_3d().direct_space_state
	for side: float in [-1.0, 1.0]:
		# What it goes through or hits, from, to, and where it must stop (or INF for nowhere).
		for ray: Array in [
			["the name", Vector3(side * 20, hull.NAME_Y, hull.NAME_Z), Vector3(0, hull.NAME_Y, hull.NAME_Z), Vector3(side * wall.x, hull.NAME_Y, hull.NAME_Z)],
			["a roof rail", Vector3(side * rail.x, 20, 0), Vector3(side * rail.x, 0, 0), Vector3(side * rail.x, rail_y, 0)],
			["a pipe", Vector3(side * pipe_x, 20, 4), Vector3(side * pipe_x, 3.1, 4), Vector3(side * pipe_x, pipe_y, 4)],
			["a rib", Vector3(side * 4, 20, 7.55), Vector3(side * 4, 0, 7.55), Vector3(side * 4, roof.y, 7.55)],
			["the aerial", Vector3(side * 20, 10.5, -2.8), Vector3(-side * 20, 10.5, -2.8), Vector3.INF],
			["a gun mount", Vector3(side * hull.GUN_MOUNT.x, 20, hull.GUN_MOUNT.z), Vector3(side * hull.GUN_MOUNT.x, 0, hull.GUN_MOUNT.z),
				hull.GUN_MOUNT * Vector3(side, 1, 1)],
			["the window's glass", Vector3(side * 0.4, 1.9, -30), Vector3(side * 0.4, 1.9, 0),
				Vector3(side * 0.4, 1.9, _on_pane(2, 0.5, 0.5).z)],
			["the bow over the window", Vector3(side * 3, 3.0, -30), Vector3(side * 3, 3.0, 0), Vector3(side * 3, 3.0, -14.5)],
			["the bumper", Vector3(side * 3, -0.35, -30), Vector3(side * 3, -0.35, 0), Vector3(side * 3, -0.35, -16.3)],
		]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(ray[1], ray[2], 1))
			var at: Vector3 = hit.position if hit else Vector3.INF
			_check(at == ray[3] or at.distance_to(ray[3]) < 0.01, "a ray at %s stops at %s, not %s" % [ray[0], at, ray[3]])


## Every thruster's nozzle and plume, and the cap, stay inside their cowl.
func _check_cowls(ship: Node3D, hull: Node3D) -> void:
	var inner: float = hull.COWL_INSIDE * cos(PI / 8.0)  # To the middle of a side.
	var types: Array = ship.get_node("Rooms/EngineRoom/Engines").bays[0].KINDS.keys() + [""]
	var nozzles := ship.get_node("Exterior/SternNozzles").get_children()
	_check(nozzles.size() == hull.NOZZLES.size(), "there isn't one cowl per nozzle")
	for i in nozzles.size():
		var nozzle: Node3D = nozzles[i]
		var middle: Vector2 = hull.NOZZLES[i]
		_check(middle.is_equal_approx(Vector2(nozzle.position.x, nozzle.position.y)), "cowl %d isn't round its nozzle" % (i + 1))
		for type: String in types:
			nozzle.show_state(type, type != "")
			var widest := 0.0
			for part: MeshInstance3D in nozzle.find_children("*", "MeshInstance3D", true, false):
				var faces: PackedVector3Array = part.global_transform * part.mesh.get_faces()
				for f in range(0, faces.size(), 3):
					for at in Geometry3D.clip_polygon(faces.slice(f, f + 3), Plane(Vector3.BACK, hull.COWL_END)):
						widest = maxf(widest, Vector2(at.x, at.y).distance_to(middle))
			_check(widest < inner - 0.05, "the %s is %.2f m wide in cowl %d, which has %.2f m" % [
				type + " thruster" if type else "cap", widest, i + 1, inner])


## Where the first triangle that reaches into `box` does, or INF. `under` cuts the box
## down to what's below that plane.
func _first_inside(faces: PackedVector3Array, box: AABB, under := Plane()) -> Vector3:
	var planes: Array[Plane] = [Plane(Vector3.RIGHT, box.end.x), Plane(Vector3.UP, box.end.y), Plane(Vector3.BACK, box.end.z),
		Plane(Vector3.LEFT, -box.position.x), Plane(Vector3.DOWN, -box.position.y), Plane(Vector3.FORWARD, -box.position.z)]
	if under != Plane():
		planes.append(under)
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		if not AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.001).intersects(box):
			continue
		var left := PackedVector3Array([a, b, c])
		for plane in planes:
			left = Geometry3D.clip_polygon(left, plane)
			if left.is_empty():
				break
		if not left.is_empty():
			return left[0]
	return Vector3.INF


func _check_palette(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_check_palette(dir.path_join(sub))
	for file in DirAccess.get_files_at(dir):
		var path := dir.path_join(file)
		if not file.ends_with(".gd") or path in OTHER_PALETTES:
			continue
		var text := FileAccess.get_file_as_string(path).to_lower()
		for tint: String in ShipKit.COLORS:
			var hex: String = "#" + ShipKit.color(tint).to_html(false)
			_check(not text.contains(hex), "%s repeats %s: use ShipKit.color(\"%s\")" % [path, hex, tint])


# --- The Jerry-Rig v2 -------------------------------------------------------------------------
# What the checks above ask of today's ship, asked of the new one. Its rooms, doorways,
# rails, dressing, alarm light, crane, winch and hull are tools/v2_test_rooms.gd's.

const V2_SHIP := "res://scenes/ship/jerry_rig_v2.tscn"
## Where players look at the desk from: the two pilots and between them, down in the pit,
## and up on the deck behind.
const V2_EYES: Array[Vector3] = [Vector3(-1.2, 4.5, -22.3), Vector3(0, 4.5, -22.3), Vector3(1.2, 4.5, -22.3),
	Vector3(0, 5.1, -20.0), Vector3(-2.0, 5.1, -19.5), Vector3(2.0, 5.1, -19.5)]
## Above this the desk doesn't hide the glass.
const V2_GLASS_FOOT := 4.55


func _run_v2() -> void:
	await _check_kit()
	await _check_v2_bridge()
	await _check_v2_terminal()
	await _check_v2_engines()
	await _check_v2_stabilizer()
	await _check_v2_alike()
	_check_palette("res://scripts")
	if _failures == 0:
		print("PASS: aboard the Jerry-Rig v2, every kit piece builds, the console reads, the lever, the clip and the star map hide nothing on the desk or in the glass, the stars follow the speed, the contract terminal is clear of the ways past it, the engines and the stabilizer show every state, the gun rooms mirror each other, the cabins are alike, one palette")
	quit(1 if _failures else 0)


func _v2_ship() -> Node3D:
	var ship: Node3D = load(V2_SHIP).instantiate()
	root.add_child(ship)
	for i in 5:
		await physics_frame
	return ship


## Points all over the part of the screen that text can fill, and the glass of every pane
## of the nose from over the desk up.
func _v2_to_see(console: Node3D, window: Node3D) -> Array:
	var seen: Array = []
	for i in 21:
		for j in 9:
			var area: Rect2 = console.screen.AREA
			seen.append(["the console's screen", _on_console(console, area.position + area.size * Vector2(i / 20.0, j / 8.0))])
	for pane: PackedVector3Array in window._panes():
		for a in 5:
			for b in 5 - a:
				var point := (pane[0] * a + pane[1] * b + pane[2] * (4.0 - a - b)) / 4.0
				if point.y >= V2_GLASS_FOOT:
					seen.append(["the glass", point])
	return seen


func _v2_hides_nothing(name: String, parts: Array[AABB], seen: Array) -> void:
	for part in parts:
		for eyes in V2_EYES:
			for point: Array in seen:
				if not _check(not part.intersects_segment(eyes, point[1]), "%s hides %s from %s, at %s" % [name, point[0], eyes, point[1]]):
					return


func _check_v2_bridge() -> void:
	var ship: Node3D = await _v2_ship()
	var console: Node3D = ship.get_node("BridgeConsole")
	var desk: CollisionShape3D = console.get_node("CollisionShape3D")
	var desk_top := desk.global_position.y + (desk.shape as BoxShape3D).size.y / 2.0
	var second: Node3D = load("res://scenes/ship/oxygen_recycler.tscn").instantiate()
	second.system_name = "Gravity stabilizer"
	second.compartment = "Artillery starboard"
	second.position.y = 50.0
	await _check_console_text(ship, console, desk_top, ship.get_node("LifeSupport"), ship.get_node("OxygenRecycler"),
		ship.get_node("RockKnocks"), second)

	var window := ship.get_node("Rooms/Bridge/WindowView") as MeshInstance3D
	var sky := _check_v2_window(ship, window)
	if sky:
		_check_sky(sky)
	var see := _v2_to_see(console, window)
	_check(see.size() > 189 + 60, "only %d points of the screen and the glass to see" % see.size())
	for part: MeshInstance3D in console.find_children("*", "MeshInstance3D", false, false) + [console.get_node("Desk")]:
		if part == console.glass:
			continue
		var model := part.mesh.generate_triangle_mesh()
		var to_part := part.global_transform.affine_inverse()
		for eyes in V2_EYES:
			for point: Array in see:
				if point[0] == "the glass" and point[1].y < V2_GLASS_FOOT + 0.25:
					continue
				if not _check(model.intersect_segment(to_part * eyes, to_part * (point[1] as Vector3)).is_empty(),
						"%s hides %s from %s, at %s" % [part.name, point[0], eyes, point[1]]):
					break

	# The clip with a docket on it, and the lever forward and back.
	var clip: Node3D = console.get_node("DocketClip")
	var docket: Node3D = load("res://scenes/items/docket.tscn").instantiate()
	docket.contract_id = "recycler"
	docket.net_state = docket.State.SECURED
	docket.net_socket = clip.name
	ship.add_child(docket)
	for i in 2:
		await physics_frame
	for i in 3:
		await process_frame
	_check(docket.global_transform.is_equal_approx(clip.mount_transform()), "the docket isn't on the clip")
	var parts := _parts_of([clip, docket])
	_check(parts.size() >= 3, "only %d parts of the clip and docket were found" % parts.size())
	_v2_hides_nothing("the clip", parts, see)
	var lamp: MeshInstance3D = console.get_node("AlarmLamp")
	for part in parts:
		_check(not part.grow(0.02).intersects(lamp.global_transform * lamp.get_aabb()), "the clip crowds the alarm lamp")
	var lever: Node3D = console.get_node("FlightLever")
	for x: float in [-0.14, 0.0, 0.14]:
		for y: float in [-0.17, 0.0, 0.17]:
			see.append(["the docket", clip.global_transform * Vector3(x, y, 0.03)])
	var ship_state: Node = ship.get_node("ShipState")
	var shape: CollisionShape3D = lever.get_node("CollisionShape3D")
	var solid := shape.global_transform * AABB(-(shape.shape as BoxShape3D).size / 2.0, (shape.shape as BoxShape3D).size)
	var handle := {}
	ship_state.contract_id = "goats"
	ship_state.route = ship_state.MAP.routes(ship_state.MAP.start, "relay")[0]
	for phase: int in [0, 1]:
		ship_state.phase = phase
		ship_state.changed.emit()
		await create_timer(0.4).timeout
		handle[phase] = lever._lever.global_transform * Vector3(0, 0.14, 0)
		var moving := _parts_of([lever])
		_check(moving.size() >= 2, "only %d parts of the lever were found" % moving.size())
		_v2_hides_nothing("the lever", moving, see)
		for part in moving:
			_check(solid.grow(0.06).encloses(part), "the lever sticks out of its shape: %s, %s" % [part, solid])
	_check(handle[1].z < handle[0].z - 0.05, "the lever doesn't go forward to leave")
	var space := ship.get_world_3d().direct_space_state
	var from := Vector3(-0.7, 4.5, -22.9)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, solid.get_center(), 1))
	_check(not hit.is_empty() and hit.collider == lever and hit.position.distance_to(from) < 1.8, "the lever is out of reach from the pit")
	ship_state.phase = 0
	ship_state.contract_id = ""
	ship_state.route = PackedStringArray()
	docket.free()
	print("  desk: the clip and the lever hide none of the screen or the glass, and the lever is in reach")

	await _check_v2_maps(ship, console, see)
	ship.free()


## The nose has clear glass in every pane, and outside it is the ship's one sky, on the outside's
## layer. The planet shows from the pilots' seats, and not where it goes on a trip. Gives the sky.
func _check_v2_window(ship: Node3D, window: MeshInstance3D) -> MeshInstance3D:
	var glass := window.material_override as ShaderMaterial
	_check(glass != null and glass.shader.resource_path.ends_with("v2_glass.gdshader"), "the bridge's window isn't clear glass")
	var model := window.mesh.generate_triangle_mesh()
	var to_glass := window.global_transform.affine_inverse()
	var panes: Array = load("res://scripts/ship/v2/v2_room.gd").nose_panes()
	for pane: Array in panes:
		var corners: PackedVector3Array = pane[0]
		var middle := Vector3.ZERO
		for corner in corners:
			middle += corner / corners.size()
		for corner in corners:
			for share: float in [0.0, 0.5, 0.9]:
				var at := middle.lerp(corner, share)
				var into: Vector3 = pane[1]
				if not _check(not model.intersect_segment(to_glass * (at + into * 0.2), to_glass * (at - into * 0.2)).is_empty(),
						"there's no glass in the nose at %s" % at):
					return null
	var skies := ship.find_children("*", "MeshInstance3D", true, false).filter(
		func(node: Node) -> bool: return node.get_script() and node.get_script().resource_path.ends_with("v2_sky.gd"))
	if not _check(skies.size() == 1, "%d skies round the ship" % skies.size()):
		return null
	var sky: MeshInstance3D = skies[0]
	for part: GeometryInstance3D in [sky] + sky.get_children():
		_check(part.layers == 2 and part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s is on the wrong layer, or casts a shadow" % part.name)
	for eyes: Vector3 in [Vector3(-1.2, 4.5, -22.3), Vector3(1.2, 4.5, -22.3)]:
		_check(not model.intersect_ray(to_glass * eyes, to_glass.basis * sky.HOME.normalized()).is_empty(), "the planet doesn't show from %s" % eyes)
		_check(model.intersect_ray(to_glass * eyes, to_glass.basis * sky.AFT.normalized()).is_empty(), "the planet leaves through the bridge's window")
	print("  window: clear glass in %d panes, and one sky" % panes.size())
	return sky


## The star chart's map, wherever the course ends and at every zoom, hides none of the
## console's screen or the docket, and has no collision and casts no shadow.
func _check_v2_maps(ship: Node3D, console: Node3D, see: Array) -> void:
	var chart: Node3D = console.get_node("WingPort/StarChart")
	var ship_state: Node = ship.get_node("ShipState")
	var place: String = ship_state.place
	var maps := get_nodes_in_group("chart_projections")
	if not chart.projection in maps:
		maps.append(chart.projection)
	_check(maps.size() == 1, "%d star maps aboard, not one" % maps.size())
	var desk: Array = see.filter(func(point: Array) -> bool: return point[0] != "the glass")
	for control: Node3D in chart.wheels + [chart._add, chart._undo, chart._zoom]:
		desk.append([control.name, control.global_transform * Vector3(0, 0, 0.05)])
	var looks := 0
	for from: String in ship_state.MAP.places():
		ship_state.place = from
		chart.course = PackedStringArray([from])
		for zoom in 4:
			chart._zoom.value = zoom
			chart._process(0.0)
			await process_frame
			for map: Node3D in maps:
				_check(map.visible, "there's no map at %s" % from)
				_check(map.find_children("*", "CollisionObject3D", true, false).is_empty(), "a map collides")
				for part: GeometryInstance3D in map.find_children("*", "GeometryInstance3D", true, false):
					_check(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s on a map casts a shadow" % part.name)
				for part: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
					var drawn := part.mesh.generate_triangle_mesh()
					var inside := part.global_transform.affine_inverse()
					# From beside its pedestal the big map is between you and the desk, as a
					# hologram should be. The pilots see past both.
					for eyes in V2_EYES.filter(func(e: Vector3) -> bool: return map == chart.projection or e.z < -22.0 or e.x >= 0.0):
						for point: Array in desk:
							looks += 1
							if not _check(drawn.intersect_segment(inside * eyes, inside * (point[1] as Vector3)).is_empty(),
									"%s hides %s from %s, with the course at %s and zoom %d" % [map.get_parent().name, point[0], eyes, from, zoom]):
								break
	ship_state.place = place
	chart.course = PackedStringArray([place])
	chart._zoom.value = 0
	print("  maps: neither hides the screen, the docket or the chart's controls in %d looks" % looks)


## The contract terminal stands against the wall with its screen at eye height, and crowds
## no doorway, spawn point or way to it.
func _check_v2_terminal() -> void:
	var ship: Node3D = await _v2_ship()
	var terminal: Node3D = ship.get_node("ContractTerminal")
	var floor_y: float = V2Layout.data.floors.crew
	_check(absf(terminal.glass.global_position.y - floor_y - 1.6) < 0.1, "the terminal's screen isn't at eye height")
	var out: Vector3 = terminal.global_basis.z
	var into := terminal.global_transform.affine_inverse()
	var solid := AABB(into * terminal.glass.global_position, Vector3.ZERO)
	for shape: CollisionShape3D in terminal.find_children("*", "CollisionShape3D", false, false):
		solid = solid.merge(into * shape.global_transform * AABB(-shape.shape.size / 2.0, shape.shape.size))
	var cabinet: MeshInstance3D = terminal.get_node("Cabinet")
	var past := 0.0
	for point: Vector3 in into * cabinet.global_transform * cabinet.mesh.get_faces():
		if point.y < 2.2:  # The sign over it hangs flat on the wall.
			past = maxf(past, maxf((solid.position - point)[(solid.position - point).max_axis_index()],
				(point - solid.end)[(point - solid.end).max_axis_index()]))
	_check(past < 0.03, "the terminal's cabinet sticks %.2f m out of what collides" % past)
	var front := terminal.global_position + out * 0.8
	for door: Dictionary in V2Layout.doorways("bridge"):
		_check(Vector2(door.at.x, door.at.y).distance_to(Vector2(front.x, front.z)) > 1.5, "the terminal is in the doorway at %s" % door.at)
	for spawn: Node3D in ship.get_node("SpawnPoints").get_children():
		_check(spawn.global_position.distance_to(terminal.global_position) > 1.4, "the terminal crowds %s" % spawn.name)
	var space := ship.get_world_3d().direct_space_state
	var walk := PhysicsShapeQueryParameters3D.new()
	walk.shape = CapsuleShape3D.new()
	(walk.shape as CapsuleShape3D).radius = 0.35
	(walk.shape as CapsuleShape3D).height = 1.8
	walk.collision_mask = 1
	var stand := terminal.global_position + out * 1.2
	stand.y = floor_y + 0.95
	walk.transform.origin = Vector3(2.0, floor_y + 0.95, -18.2)  # Beside the captain's chair.
	walk.motion = stand - walk.transform.origin
	_check(space.intersect_shape(walk, 1).is_empty() and space.cast_motion(walk)[0] == 1.0, "the way from the bridge's middle to the terminal is blocked")
	print("  terminal: screen at eye height, clear of the doorways, the spawns and the way to it")
	ship.free()


func _v2_has_tint(node: MeshInstance3D, tint: Color) -> bool:
	for surface in node.mesh.get_surface_count():
		for painted in node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]:
			if absf(painted.r - tint.r) + absf(painted.g - tint.g) + absf(painted.b - tint.b) < 0.02:
				return true
	return false


## Whether one of the Jerry-Rig v2's stern nozzles glows inside, in that color.
func _burns(nozzle: Node3D, tint: String) -> bool:
	var paint := (nozzle.get_node("Throat") as MeshInstance3D).material_override as ShaderMaterial
	return paint != null and paint.get_shader_parameter("glow") == ShipKit.color(tint)


func _check_v2_engines() -> void:
	const HOSE_IN_ON: Array = [[true, true], [true, false], [false, true], [false, false]]
	var ship: Node3D = await _v2_ship()
	var view: Node3D = ship.get_node("Rooms/Engine/Engines")
	var nozzles := ship.get_node("Exterior").find_child("SternNozzles", true, false).get_children()
	_check(view.state == view.PRESETS["day-one"], "the engines don't start in the day-one state")
	_check(view.bays.size() == 4 and nozzles.size() == 4 and view.tanks.size() == 3, "the engines have %d bays, %d nozzles and %d cells" % [view.bays.size(), nozzles.size(), view.tanks.size()])
	var kinds: Dictionary = view.bays[0].KINDS
	var drives := {}
	var shown := 0
	for type: String in kinds.keys() + [""]:
		for plugged: Array in HOSE_IN_ON:
			for fuel: float in [0.0, 1.0, 60.0, 120.0]:
				var bay := {"type": type, "hose": plugged[0], "on": plugged[1]}
				view.show_state({"cells": 3, "fuel": fuel, "bays": [bay, bay, bay, bay]})
				shown += 1
				var runs: bool = type != "" and plugged[0] and plugged[1] and fuel > 0.0
				var what := "with %s, hose %s, lever %s, %d gas" % [type if type else "empty bays", plugged[0], plugged[1], fuel]
				for i in 4:
					var inside: Node3D = view.bays[i].get_node("Shown")
					var outside: Node3D = nozzles[i].get_node("Shown")
					var core: MeshInstance3D = inside.get_node_or_null("Core")
					_check((core != null) == (type != ""), "bay %d is wrong %s" % [i + 1, what])
					_check(outside.has_node("Plume") == runs, "nozzle %d's plume is wrong %s" % [i + 1, what])
					if type != "":
						drives[type] = (core.mesh as CylinderMesh).top_radius
						var lit: Color = (core.material_override as StandardMaterial3D).albedo_color
						# The drives inside burn in colors of their own, and dim to embers.
						var hot: Color = view.bays[i]._throat_tint(type).lerp(Color.WHITE, 0.28)
						_check(lit.is_equal_approx(hot) if runs else lit.v < 0.5, "bay %d's core is wrong %s" % [i + 1, what])
						_check(_burns(outside, kinds[type].glow) == runs, "nozzle %d's glow is wrong %s" % [i + 1, what])
					for body in inside.find_children("*", "VisualInstance3D", true, false):
						_check(body.layers == 1, "bay %d draws outside" % [i + 1])
					for body in outside.find_children("*", "VisualInstance3D", true, false):
						_check(body.layers == 2, "nozzle %d draws %s inside" % [i + 1, body.name])
					var box: AABB = (inside as MeshInstance3D).global_transform * (inside as MeshInstance3D).get_aabb()
					_check(box.end.z < 24.35 and box.position.x > -6.95 and box.end.x < 6.95, "bay %d reaches through the engine room's walls %s: %s" % [i + 1, what, box])
				_check(view.rack.has_node("Hoses"), "the rack has no hoses %s" % what)
				for tank: Node3D in view.tanks:
					var gas: MeshInstance3D = tank.get_node_or_null("Shown/Gas")
					var height: float = (gas.mesh as CylinderMesh).height if gas else 0.0
					_check(is_equal_approx(height, (tank.HIGH - tank.LOW) * fuel / 120.0), "%s shows %.2f m of gas %s" % [tank.name, height, what])
	var sizes := {}
	for radius: float in drives.values():
		sizes[radius] = true
	_check(sizes.size() >= 3, "the drives all look the same: %s" % drives)
	for cells: int in [1, 2, 3]:
		view.show_state({"cells": cells, "fuel": 40.0, "bays": view.PRESETS["day-one"].bays})
		for i in 3:
			_check(view.tanks[i].has_node("Shown/Glass") == (i < cells), "cell %d is wrong with %d fitted" % [i + 1, cells])
	for preset: String in view.PRESETS:
		view.show_preset(preset)
		for node: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
			if node.mesh is ArrayMesh:
				for surface in node.mesh.get_surface_count():
					_check(_bad_triangles(node.mesh.surface_get_arrays(surface)) == 0, "%s has triangles facing the wrong way (%s)" % [node.name, preset])
	print("  engines: %d states shown, inside and outside" % shown)
	ship.free()


func _check_v2_stabilizer() -> void:
	const STEP := 1.0 / 60.0
	var ship: Node3D = await _v2_ship()
	var view: Node3D = get_first_node_in_group("gravity_stabilizers")
	view.set_process(false)
	_check(view.state == view.PRESETS["day-one"], "the stabilizer doesn't start in the day-one state")
	var lit := ShipKit.color("lilac").v
	for preset: String in view.PRESETS:
		view.show_preset(preset)
		var state: Dictionary = view.state
		for i in 600:
			view._process(STEP)
		var slowest := INF
		var fastest := 0.0
		var tilt := 0.0
		var darkest := INF
		for i in 600:
			var from: float = view._rings[0].rotation.y
			view._process(STEP)
			var speed := absf(angle_difference(from, view._rings[0].rotation.y)) / STEP
			slowest = minf(slowest, speed)
			fastest = maxf(fastest, speed)
			tilt = maxf(tilt, view._gyro.rotation.length())
			darkest = minf(darkest, view._core_material.albedo_color.v / lit)
		if state.failed:
			_check(fastest == 0.0 and tilt == 0.0 and darkest < 0.2, "a failed stabilizer still moves or glows")
		else:
			_check(is_equal_approx(snappedf(fastest, 0.01), view.RING_SPEEDS.x), "%s: the outer ring turns at %.2f rad/s" % [preset, fastest])
			_check((slowest < fastest * 0.5) == (state.grease < view.LOW), "%s: it slows to %.2f rad/s" % [preset, slowest])
			_check((tilt > 0.02) == (state.align < view.WOBBLE_BELOW), "%s: it tilts by %.3f" % [preset, tilt])
			_check((darkest < 0.7) == (state.coil < view.LOW), "%s: the core dims to %.2f" % [preset, darkest])
		var shown: MeshInstance3D = view.get_node("Shown")
		for level: float in [state.grease, state.align, state.coil]:
			var tint := "failed" if level <= 0.0 else "screen" if level < view.LOW else "working"
			_check(_v2_has_tint(shown, WornKit.color(tint)) or _v2_has_tint(shown, ShipKit.color(tint)), "%s: no %s gauge for %d" % [preset, tint, level])
		for node: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
			if node.mesh is ArrayMesh:
				for surface in node.mesh.get_surface_count():
					_check(_bad_triangles(node.mesh.surface_get_arrays(surface)) == 0, "%s has triangles facing the wrong way (%s)" % [node.name, preset])
	# The better model has its side tanks.
	view.show_preset("day-one")
	var plain: int = (view.get_node("Shown") as MeshInstance3D).mesh.get_faces().size()
	view.fit_mk2(true)
	_check((view.get_node("Shown") as MeshInstance3D).mesh.get_faces().size() > plain + 100, "the better stabilizer looks the same")
	print("  stabilizer: %d states shown" % view.PRESETS.size())
	ship.free()


## The two gun rooms mirror each other, and the six cabins are laid out alike with a clear
## way in.
func _check_v2_alike() -> void:
	var ship: Node3D = await _v2_ship()
	var port: Node3D = ship.get_node("Rooms/GunPort")
	var starboard: Node3D = ship.get_node("Rooms/GunStarboard")
	var blocks := port.find_children("*", "GrayBlock", false, false)
	_check(blocks.size() >= 7 and blocks.size() == starboard.find_children("*", "GrayBlock", false, false).size(), "the gun rooms don't have the same furniture")
	for block: Node3D in blocks:
		var other: Node3D = starboard.get_node_or_null(NodePath(block.name))
		if not _check(other != null, "the starboard gun room has no %s" % block.name):
			continue
		_check((block.global_position * Vector3(-1, 1, 1)).is_equal_approx(other.global_position) and block.size == other.size,
			"%s doesn't mirror: %s and %s" % [block.name, block.global_position, other.global_position])
	for lamp: Node3D in port.find_children("*", "Light3D", false, false):
		var other: Node3D = starboard.get_node_or_null(NodePath(lamp.name))
		_check(other != null and (lamp.global_position * Vector3(-1, 1, 1)).distance_to(other.global_position) < 0.05, "%s doesn't mirror" % lamp.name)
	var reach := func(room: Node3D) -> AABB:
		var mesh: MeshInstance3D = room.get_node("Dressing")
		return mesh.global_transform * mesh.get_aabb()
	var left: AABB = reach.call(port)
	var right: AABB = reach.call(starboard)
	_check(absf(left.position.x + right.end.x) < 0.1 and left.size.distance_to(right.size) < 0.1, "the gun rooms' dressing doesn't mirror: %s and %s" % [left, right])
	for room: Node3D in [port, starboard]:
		_check(room.find_children("*", "RigidBody3D", true, false).is_empty(), "%s: a shell is loose" % room.name)

	var space := ship.get_world_3d().direct_space_state
	var first: Array = []
	for number in range(1, 7):
		var room: Node3D = ship.get_node("Rooms/Cabin%d" % number)
		var door: Dictionary = V2Layout.doorways(room.room)[0]
		var area: Rect2 = room.inner()
		var side := signf(area.get_center().x)
		var end := signf(door.at.y - area.get_center().y)
		# From the gallery wall, up, and toward the door's end.
		var places: Array = []
		for name: String in ["Bunk", "Locker"]:
			var block: Node3D = room.get_node(name)
			places.append(Vector3(absf(block.global_position.x), block.global_position.y, (block.global_position.z - area.get_center().y) * end))
			places.append(block.size)
		if number == 1:
			first = places
		for i in places.size():
			# Each has its locker a little further along the wall.
			var same: Vector3 = Vector3(places[i].x, places[i].y, first[i].z) if i == 2 else places[i]
			_check(same.is_equal_approx(first[i]), "cabin %d isn't laid out like cabin 1: %s, not %s" % [number, places[i], first[i]])
		var player := PhysicsShapeQueryParameters3D.new()
		player.shape = CapsuleShape3D.new()
		(player.shape as CapsuleShape3D).radius = 0.35
		(player.shape as CapsuleShape3D).height = 1.8
		player.collision_mask = 1
		var floor_y: float = V2Layout.data.floors.crew
		# In through the door, around whatever stands beside it, to the middle of the room.
		var at := func(deep: float, along: float) -> Vector3:
			return Vector3(side * (absf(door.at.x) + deep), floor_y + 0.95, area.get_center().y + along * end)
		var b: float = (door.at.y - area.get_center().y) * end
		var in_reach := false
		for veer: float in [0.0, 0.2, 0.35, 0.5]:
			var way: Array[Vector3] = [at.call(0.45, b), at.call(1.0, b - veer), at.call(2.2, b - veer), at.call(2.2, 0.0)]
			var clear := true
			for i in way.size() - 1:
				player.transform.origin = way[i]
				player.motion = way[i + 1] - way[i]
				clear = clear and space.intersect_shape(player, 1).is_empty() and space.cast_motion(player)[0] == 1.0
			in_reach = in_reach or clear
		_check(in_reach, "cabin %d: there's no way in to its middle" % number)
	print("  gun rooms mirror each other; the six cabins are alike, with their way in clear")
	ship.free()
