extends SceneTree
## The parts of tools/v2_job_test.sh, one per ROLE, aboard the Jerry-Rig v2.
##
## "host", "client" and "late" fly the scripted first contract. The client does all the work
## with real key events: prints the docket, clips it, reads the headings in the code book and
## plots with the wheels, leaves, rinses the spare after the recycler has failed, fits it, and
## hands the docket in. The late joiner comes on the way, with the recycler down. It must see
## what the client sees, and holds the hose for the pump.
##
## "reach" stands and floats all over the ship and looks at every control, socket and lever.
##
## "save" hosts as a player with a display would, aboard this ship, then the first one and
## this one again: it's the same save whichever ship.
##
## The places to stand are worked out from where the systems are, so moving one needs no change
## here. It doesn't use class names, because a -s script compiles before the autoloads exist.

## How long anything may take. The host waits longer, so that whoever is stuck says so first.
const LIMIT_S := 40.0
const HOST_LIMIT_S := 90.0
## Trips go this many times faster until the failure, and from when it's repaired.
const FAST := 60.0
const SLOW := 0.5
const TRAVELLING := 1
const DOCKED := 3
const HELD := 1
const SECURED := 2
const EYES := 1.6
const RADIUS := 0.35
const HEIGHT := 1.8
const REACH := 1.8  # The player's.
const STEP_PIXELS := 45.0  # TurnControl.PIXELS_PER_STEP
## The way by Lantern Stop, and halfway along it.
const COURSE: Array[String] = ["lantern", "depot"]
const FAILS_AT := 5.0
const SAVE := "user://saves/crew.save"

var _loading: GDScript = load("res://tools/crate_loading.gd")
var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _world: Node3D
var _ship: Node
var _board: Node
var _funds: Node
var _air: Node
var _terminal: Node3D
var _clip: Node3D
var _chart: Node3D
var _recycler: Node3D
var _pump: Node3D


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while get_first_node_in_group("crew_funds") == null:
		await process_frame
	await process_frame
	if _role == "save":
		await _saves()
		_finish()
		return
	_world = root.get_node("Main/World")
	_ship = get_first_node_in_group("ship_state")
	_board = get_first_node_in_group("contract_board")
	_funds = get_first_node_in_group("crew_funds")
	_air = get_first_node_in_group("life_support")
	_terminal = get_first_node_in_group("contract_terminal")
	_chart = get_first_node_in_group("star_chart")
	_recycler = get_first_node_in_group("ship_systems")
	_clip = root.find_child("DocketClip", true, false)
	_pump = root.find_child("RinsePump", true, false)
	if _role in ["host", "reach"]:
		load("res://scripts/ship/ship_state.gd").travel_scale = FAST
		# No knocks: they'd throw the crate about.
		load("res://scripts/ship/rock_knocks.gd").fixed_times = PackedFloat64Array([9999.0, 20.0, 9999.0])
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
		"reach":
			await _reach_all()
	_finish()


func _finish() -> void:
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- Where to stand -----------------------------------------------------------------------

## At a place beside something, in its own directions: +Z is towards whoever uses it.
func _by(what: Node3D, right: float, off: float, floor_y: float) -> Vector3:
	var at := what.global_transform * Vector3(right, 0, off)
	return Vector3(at.x, floor_y + 0.05, at.z)


func _at_desk(right: float) -> Vector3:
	return _by(_world.get_node("BridgeConsole"), right, 0.85, _pit())


func _at_wing() -> Vector3:
	return _by(_world.get_node("BridgeConsole"), -1.67, 1.04, _pit())


## The floor by the pilots' desk.
func _pit() -> float:
	return load("res://scripts/ship/v2/v2_layout.gd").data.nose.pit


func _at_terminal() -> Vector3:
	return _by(_terminal, 0.0, 1.65, 3.5)


func _at_recycler() -> Vector3:
	return _by(_recycler, 0.0, 1.8, 0.0)


func _at_cradle() -> Vector3:
	return _by(root.find_child("RinseCradle", true, false), -0.1, 0.75, 0.0)


# --- The players -----------------------------------------------------------------------------

func _host() -> void:
	_check(_funds.funds == 0 and _crates().is_empty(), "money or a crate before the first job")
	_check(root.get_node("Network").places == 6, "the ship takes six: %d" % root.get_node("Network").places)
	await _until(_ship.is_travelling, "the ship to leave")
	await _until(_recycler.is_failed, "the recycler to fail")
	load("res://scripts/ship/ship_state.gd").travel_scale = SLOW
	_check(absf(_ship.covered_now() - FAILS_AT) < 0.15, "it failed after %.2f parsecs" % _ship.covered_now())
	print("CHECK start the late joiner")
	await _until(func() -> bool: return not _recycler.is_failed(), "the recycler to work")
	_check(_ship.is_travelling(), "it was repaired too late: %s" % _ship.describe())
	await _until(func() -> bool: return _player._bot_all_told("repaired", 2), "both to see it repaired")
	load("res://scripts/ship/ship_state.gd").travel_scale = FAST
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	_check(_funds.funds == 0, "paid before the docket was handed in")
	await _paid()
	await _until(func() -> bool: return _player._bot_all_told("done", 2), "the others to finish")


func _client() -> void:
	# The job, at the terminal.
	await _aim(_at_terminal(), _terminal)
	await _until(_terminal.can_interact, "a free terminal")
	await _tap()
	await _until(func() -> bool: return _player.using_terminal() != null, "its turn at the terminal")
	_e(true)
	await _until(func() -> bool: return _docket() != null and _docket().net_socket == "DocketSlot", "a docket in the slot")
	_e(false)
	await _seconds(0.1)
	await _tap()
	await _until(func() -> bool: return _terminal.user == 0, "to step away")
	await _aim_docket(_at_terminal())
	await _tap()
	await _holds()
	await _aim(_at_desk(0.4), _clip)
	await _tap()
	await _until(func() -> bool: return _board.state.taken == "recycler" and _crates().size() == 1, "the job and its cargo")
	var spot: Vector3 = _loading.spot(self)
	_check(_crates()[0].global_position.distance_to(spot) < 0.3, "the crate is at %s" % _crates()[0].global_position)

	# The course, by the code book.
	var book := _named("CodeBook1")
	await _aim(_by(_world.get_node("CodeBookHook"), 0.0, 1.2, 3.5), book)
	await _tap()
	await _until(func() -> bool: return book.net_holder == _player.peer_id(), "the code book in hand")
	for place in COURSE:
		await _plot(book, place)
	_check(",".join(_chart.course) == "berth,lantern,depot" or ",".join(_chart.course).ends_with("lantern,depot"), "the course: %s" % [_chart.course])
	book.request_release(_player.hand_transform(), Vector3.ZERO)

	var lever := get_first_node_in_group("flight_lever") as Node3D
	await _aim(_at_desk(-0.4), lever)
	_check(_player.hud_state().hint == _loading.REASON, "the lever says: %s" % _player.hud_state().hint)
	await _loading.load_it(self, _player, _crates()[0], "ride")
	await _aim(_at_desk(-0.4), lever)
	await _until(func() -> bool: return _player.hud_state().hint.begins_with("Hold E: leave for"), "a lever that leaves")
	_e(true)
	await _until(_ship.is_travelling, "the ship to leave")
	_e(false)
	await _until(_recycler.is_failed, "the recycler to fail")
	await _until(func() -> bool: return _named("Cartridge2").spent, "the spare to be used")
	var window: Node = _world.find_child("WindowView", true, false)
	_check(window.flow > 0.0 and window.planet_away == 1.0, "the window on the way: %s" % window.describe())

	# The spare, rinsed at the pump. The late joiner holds the hose.
	var spare := _named("Cartridge2")
	await _aim(Vector3(spare.global_position.x, 0.05, spare.global_position.z + 1.0), spare)
	await _tap()
	await _until(func() -> bool: return spare.net_holder == _player.peer_id(), "the spare in hand")
	var cradle := root.find_child("RinseCradle", true, false) as Node3D
	await _aim(_at_cradle(), cradle)
	await _tap()
	await _until(func() -> bool: return spare.net_socket == "RinseCradle", "the spare in the cradle")
	await _told("hose")
	await _aim(_by(_pump, -0.45, 0.8, 0.0), _pump)
	await _tap()
	await _until(func() -> bool: return _pump.holder == _player.peer_id(), "the pump's handle")
	while spare.spent:
		await _until(func() -> bool: return not _pump.is_recovering() and _pump.is_green(_pump.needle(), false), "the needle in the green")
		await _tap()
		await _until(func() -> bool: return _pump._heard == _pump._pushes, "the host's answer to a push")
	_tell("rinsed")
	await _until(func() -> bool: return _pump.holder == 0, "the pump to be free")
	await _aim_in(_at_cradle(), cradle, "Cartridge2")
	await _tap()
	await _until(func() -> bool: return spare.net_holder == _player.peer_id(), "the clean spare in hand")
	await _until(func() -> bool: return _named("Cartridge1").net_state != SECURED, "the spent cartridge to be out")
	await _aim(_at_recycler(), _recycler.get_node("RecyclerSocket"))
	await _tap()
	await _until(func() -> bool: return not _recycler.is_failed(), "the recycler to work")
	_check(_crates()[0].sealed, "the customer's crate was opened")
	_tell("repaired")

	# The pay.
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	await _until(func() -> bool: return window.flow == 0.0 and window.planet_away == 0.0, "still stars and the depot's planet in the window")
	await _aim_docket(_at_desk(0.4))
	await _tap()
	await _holds()
	await _aim(_at_terminal(), _terminal)
	await _until(func() -> bool: return _player.hud_state().hint == "E: hand in the docket to get paid", "the terminal to take the docket")
	await _tap()
	await _paid()
	_tell("done")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")


## Joins with the ship on its way and the recycler down.
func _late() -> void:
	await _until(func() -> bool: return get_nodes_in_group("items").size() == 21 and _docket() != null, "every item, the cargo and the docket")
	_check(_ship.phase == TRAVELLING and _ship.contract_id == "recycler" and ",".join(_ship.route).ends_with("lantern,depot"), "the trip: %s" % _ship.describe())
	_check(absf(_ship.covered_now() - FAILS_AT) < 1.0, "it's %.2f parsecs along" % _ship.covered_now())
	_check(_board.state.taken == "recycler" and _docket().net_socket == "DocketClip", "the job: %s, the docket %s" % [_board.describe(), _docket().describe()])
	_check(",".join(_chart.course).ends_with("lantern,depot"), "the course: %s" % [_chart.course])
	_check(_funds.funds == 0, "the funds: %d" % _funds.funds)
	_check(_recycler.is_failed() and _named("Cartridge1").spent and _named("Cartridge2").spent, "the recycler or its cartridges")
	_check(_crates().size() == 1 and _crates()[0].sealed, "the customer's crate")
	await _until(func() -> bool: return _air.cabin_rate < 0.0 and _air.cabin_air_now() < 1.0, "the cabin air to run down")
	_check(get_nodes_in_group("players").size() == 3, "three players aboard")
	for i in 4:
		_check(_named("FuelHose%d" % (i + 1)).net_state == SECURED, "hose %d: %s" % [i + 1, _named("FuelHose%d" % (i + 1)).describe()])

	# Takes the spent cartridge out, then holds the hose.
	await _aim_in(_at_recycler(), _recycler.get_node("RecyclerSocket"), "Cartridge1")
	await _tap()
	await _until(func() -> bool: return _named("Cartridge1").net_holder == _player.peer_id(), "the spent cartridge in hand")
	_player._bot_teleport(Vector3(2.5, 0.05, 14.5))
	await _until(_stands, "to stand aside")
	_named("Cartridge1").request_release(_player.hand_transform(), Vector3.ZERO)
	var hose := root.find_child("RinseHose", true, false) as Node3D
	await _aim(_by(hose, -1.0, 0.8, 0.0), hose)
	_e(true)
	await _until(func() -> bool: return hose.holder == _player.peer_id(), "the hose in hand")
	_tell("hose")
	await _told("rinsed")
	_e(false)
	await _until(func() -> bool: return not _recycler.is_failed(), "the recycler to work")
	_tell("repaired")
	await _paid()
	_tell("done")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")


## Everybody ends with this, which the script compares.
func _paid() -> void:
	await _until(func() -> bool: return _funds.funds == 400, "400 in the funds")
	await _until(func() -> bool: return _ship.phase == 0 and _ship.place == "depot", "the ship to be parked at the depot")
	await _until(func() -> bool: return _crates().is_empty() and _docket() == null, "the cargo and the docket to go")
	await _until(func() -> bool: return _air.cabin_rate >= 0.0, "air in the cabin")
	var left := get_nodes_in_group("items").map(func(item: Node) -> String: return "%s %s" % [item.name, item.detail()])
	left.sort()
	var engines := get_first_node_in_group("engine_system")
	print("FINAL %d cr, %s, gas %d, %s, %s" % [_funds.funds, _ship.describe(), roundi(engines.state.fuel), ",".join(_board.state.offers), ", ".join(left)])


# --- Everything in reach ----------------------------------------------------------------------

## With every thruster fitted, so that each port, lever and hose is there. A place counts if a
## player's body fits there and E would act on the thing, from an aim at its middle.
func _reach_all() -> void:
	var things: Array[Node3D] = []
	for body: Node3D in _world.find_children("*", "CollisionObject3D", true, false):
		var shut: bool = body.get_parent().name == "Doors" or body.get_parent().get_parent().name == "Doors"
		if (body.has_method("interact") or body.is_class("StaticBody3D") and "accepted_type" in body) and not shut and _shape_of(body):
			things.append(body)
	var names := things.map(func(thing: Node3D) -> String: return thing.name)
	for want: String in ["ContractTerminal", "CodeBookHook", "DocketClip", "FlightLever", "HeadingHundreds", "HeadingTens", "HeadingOnes",
			"AddLeg", "UndoLeg", "ChartZoom", "RecyclerSocket", "RinseCradle", "RinsePump", "RinseHose", "Lever1", "Lever2", "Lever3", "Lever4",
			"ThrusterPort1", "ThrusterPort2", "ThrusterPort3", "ThrusterPort4", "HoseReel1", "HoseReel2", "HoseReel3", "HoseReel4",
			"GravitySwitchBridge", "GravitySwitchHold"]:
		_check(want in names, "there's no %s aboard" % want)
	# Whatever is in a socket or lies about is not what this is about.
	for item: Node3D in get_nodes_in_group("items"):
		item.collision_layer = 0
	var rails := _world.get_node("Rails").get_children()
	for gravity: bool in [true, false]:
		root.get_node("GameState").request_gravity(gravity)
		await physics_frame
		for thing in things:
			var from := _place_for(thing, gravity, rails)
			_check(from != Vector3.INF, "nobody reaches %s %s" % [_world.get_path_to(thing), "on foot" if gravity else "in zero-g with a rail in reach"])
	# And everything loose that a job needs, from where it starts.
	root.get_node("GameState").request_gravity(true)
	for item: Node3D in get_nodes_in_group("items"):
		item.collision_layer = 4
	await _seconds(1.0)
	for item: Node3D in get_nodes_in_group("items"):
		_check(_place_for(item, true, rails) != Vector3.INF, "nobody reaches %s at %s" % [item.name, item.global_position.snappedf(0.01)])
	var places := await _reach_in_bay(rails)
	# Out of air, someone wakes at one of the six start points.
	_air._host_black_out(_player)
	await _until(func() -> bool: return not _player.is_blacked_out(), "to wake up")
	var room: String = load("res://scripts/ship/v2/v2_layout.gd").room_of(_player.global_position)
	_check(room == "mess" and _air.wake_place == "in the mess", "woke up in: %s" % room)
	print("  the crate in reach at all %d places it fits in the loading bay" % places)
	print("  %d controls and sockets in reach on foot and in zero-g, and %d items on foot" % [things.size(), get_nodes_in_group("items").size()])


## The customer's crate can be picked up on foot from everywhere it fits in the loading bay:
## on the floor, also behind the other crates, and on top of them. Returns how many places.
func _reach_in_bay(rails: Array) -> int:
	var made: Array[Node3D] = []
	root.get_node("Main")._load_item("Crate", "BayCrate", Transform3D(Basis.IDENTITY, _loading.spot(self)), func(crate: Node3D) -> void: made.append(crate))
	var crate := made[0]
	var space := _player.get_world_3d().direct_space_state
	var box := PhysicsShapeQueryParameters3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(0.6, 0.38, 0.4)
	box.collision_mask = 1
	var places := 0
	for x in 29:
		for z in 29:
			var over := Vector3(-5.6 + x * 0.4, -3.0, 1.8 + z * 0.4)
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 4.0, 1))
			box.transform.origin = down.position + Vector3.UP * 0.21 if down else Vector3.INF
			if down.is_empty() or not space.intersect_shape(box, 1).is_empty():
				continue
			crate.host_place(Transform3D(Basis.IDENTITY, box.transform.origin))
			await physics_frame
			await physics_frame
			places += 1
			_check(_place_for(crate, true, rails, 0.2) != Vector3.INF, "nobody reaches the crate at %s in the bay" % box.transform.origin.snappedf(0.01))
	_check(places > 300, "it fits only %d places in the bay" % places)
	crate.host_place(Transform3D(Basis.IDENTITY, _loading.spot(self)))
	return places


func _shape_of(body: Node3D) -> CollisionShape3D:
	for shape in body.find_children("*", "CollisionShape3D", false, false):
		if not shape.disabled:
			return shape
	return null


## Where someone's feet can be so that E works on it, or INF. The aim is at its middle, or
## `nearer` than that by so much.
func _place_for(thing: Node3D, on_foot: bool, rails: Array, nearer := 0.0) -> Vector3:
	var layout: Script = load("res://scripts/ship/v2/v2_layout.gd")
	var target: Vector3 = _shape_of(thing).global_position
	var space := _player.get_world_3d().direct_space_state
	var room: String = layout.room_of(target)
	# The cargo lift's button in the loading bay under the ship, which is no room of it and
	# has no rails. In zero-g people hold on to its walls, floor and posts there.
	var in_bay: bool = target.y < -1.0
	var floor_y: float = layout.data.floors.crew if target.y > layout.data.floors.crew and room not in ["engine", "hold"] else 0.0
	for ring: float in [1.1, 0.8, 1.4, 1.6]:
		for turn in 24:
			for up: float in ([0.02] if on_foot else [0.4, 0.02, 0.8, -0.2]):
				var feet := Vector3(target.x, 0.0, target.z) + Vector3(ring, 0, 0).rotated(Vector3.UP, turn * TAU / 24.0)
				feet.y = up + (layout.floor_at(room, Vector2(feet.x, feet.z)) if room in ["bridge", "engine"] else floor_y)
				if in_bay:
					feet.y = up - load("res://scripts/ship/v2/cargo_lift.gd").DEPTH
					var lift: Dictionary = layout.data.lift
					var pit := Rect2(lift.x0, lift.z0, lift.x1 - lift.x0, lift.z1 - lift.z0).grow(-RADIUS)
					if pit.has_point(Vector2(feet.x, feet.z)):  # The lift is up.
						feet.y -= load("res://scripts/ship/v2/loading_bay.gd").PIT
				var eyes := feet + Vector3.UP * EYES
				if eyes.distance_to(target) > REACH or not (in_bay or layout.holds(feet + Vector3.UP * 0.1)) or not _fits(space, feet):
					continue
				if not on_foot and not in_bay and not rails.any(func(rail: Node3D) -> bool: return rail.closest_point(eyes).distance_to(eyes) < REACH):
					continue
				_player.global_position = feet
				_player.reset_look(0.0, 0.0)
				var aim := target + (feet - target).slide(Vector3.UP).limit_length(nearer)
				var to: Vector3 = aim - _player._camera.global_position
				_player.reset_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
				if _player.interact_target() == thing:
					return feet
	return Vector3.INF


func _fits(space: PhysicsDirectSpaceState3D, feet: Vector3) -> bool:
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = CapsuleShape3D.new()
	body.shape.radius = RADIUS
	body.shape.height = HEIGHT
	body.transform.origin = feet + Vector3.UP * (HEIGHT / 2.0 + 0.02)
	body.collision_mask = 1
	return space.intersect_shape(body, 1).is_empty()


# --- The crew's own save ------------------------------------------------------------------------

## The script gives this part a user folder of its own, for the save.
func _saves() -> void:
	var folder := OS.get_user_data_dir().replace("\\", "/")
	if not folder.contains(OS.get_environment("OWN_FOLDER")) or OS.get_environment("OWN_FOLDER") == "":
		_check(false, "this isn't a folder of its own: %s" % folder)
		return
	var main := root.get_node("Main")
	load("res://scripts/systems/save_game.gd").has_own_save = true
	_check(not FileAccess.file_exists(SAVE), "there's a save already")
	# The new ship keeps one, the first ship goes on from it, and so does this one again.
	var had := 0
	for world: String in ["jerry_rig_v2", "jerry_rig", "jerry_rig_v2"]:
		_check(main.load_world(world), "the %s" % world)
		await process_frame
		await _play_a_bit(main, had)
		had += 123
		_check(_files() == PackedStringArray(["crew.save"]), "%s left %s" % [world, _files()])
	print("  one save went from the new ship to the first one and back, with %d cr" % had)


## Hosts, finds the money the last session left, earns some more, and leaves.
func _play_a_bit(main: Node, had: int) -> void:
	_check(main.host(_port) == OK, "hosting")
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	var funds: Node = root.get_node("Main/World/CrewFunds")
	_check(funds.funds == had, "it starts with %d cr, not %d" % [funds.funds, had])
	funds.host_restore({"funds": had + 123.0})
	main.get_node("SaveGame")._save_soon("arrival")
	await _seconds(0.3)
	root.get_node("Network").leave()
	await _until(func() -> bool: return not root.get_node("Network").is_in_session() and get_nodes_in_group("players").is_empty(), "the session to end")
	await _seconds(0.3)


func _files() -> PackedStringArray:
	return DirAccess.get_files_at(SAVE.get_base_dir())


# --- What they do ---------------------------------------------------------------------------------

func _crates() -> Array:
	return get_nodes_in_group("items").filter(func(item: Node) -> bool: return item.item_type == &"crate")


func _named(item_name: String) -> Node3D:
	return _player._bot_named(item_name)


func _docket() -> Node3D:
	return _player._bot_docket()


func _holds() -> void:
	await _until(func() -> bool: return _docket() != null and _docket().net_holder == _player.peer_id(), "the docket in hand")


## One leg: reads the heading in the book, sets the wheels and presses Add.
func _plot(book: Node3D, to: String) -> void:
	var title: String = _ship.MAP.place_name(to)
	await _until(func() -> bool: return book.page == _chart.next_from() and title in book.text(), "the page with %s" % title)
	var page: PackedStringArray = book.text().split(" | ")
	var digits := page[page.rfind(title) + 1]
	for i in 3:
		await _turn_to(["HeadingHundreds", "HeadingTens", "HeadingOnes"][i], digits[i].to_int())
	var button := _chart.get_node("AddLeg") as Node3D
	await _aim(_at_wing(), button)
	_check(_player.hud_state().hint == "E: add the leg to %s" % title, "Add says: %s" % _player.hud_state().hint)
	await _tap()
	await _until(func() -> bool: return _chart.course.size() > 0 and _chart.course[-1] == to, "the leg to %s" % title)


## Holds E on a wheel and turns it with the mouse, the shorter way round.
func _turn_to(what: String, to: int) -> void:
	var control := _chart.get_node(what) as Node3D
	var by := wrapi(to - int(control.value), -5, 5)
	if by == 0:
		return
	await _aim(_at_wing(), control)
	_e(true)
	await _until(func() -> bool: return control.holder == _player.peer_id(), "to hold %s" % what)
	for i in absi(by) * 3:
		_player._mouse_moved(Vector2(STEP_PIXELS / 3.0 * signi(by), 0))
		await process_frame
	_e(false)
	await _until(func() -> bool: return control.holder == 0 and not control._is_waiting(), "to let go of %s" % what)
	_check(control.value == to, "%s is at %d, not %d" % [what, control.value, to])


## The pump is aimed at by its gauge, because what's in the cradle hides its foot.
## With `what`, `target` is a part of it.
func _aim(from: Vector3, target: Node3D, what: Node3D = null) -> void:
	if what == null:
		what = target
	_player._bot_look_from(from, _pump._needle if target == _pump else target)
	await _until(func() -> bool: return _stands() and _player.interact_target() == what, "to aim at %s" % what.name)


## Aims at a socket or what's in it.
func _aim_in(from: Vector3, socket: Node3D, item_name: String) -> void:
	_player._bot_look_from(from, socket)
	await _until(func() -> bool: return _stands() and _player.interact_target() in [socket, _named(item_name)], "to aim at %s" % item_name)


func _aim_docket(from: Vector3) -> void:
	_player._bot_look_from(from, _docket().get_node("Band"))
	await _until(func() -> bool: return _stands() and _player._bot_aims_at_docket(), "to aim at the docket")


# --- Helpers --------------------------------------------------------------------------------------

## Whether the host sees this player where it is.
func _stands() -> bool:
	if not root.get_node("Network").is_in_session():
		return false
	if not _player._bot_arrived():
		_player._bot_ask_host.rpc_id(1, _player.global_position)
	return _player._bot_arrived()


func _tap() -> void:
	_e(true)
	await process_frame
	await process_frame
	_e(false)
	await process_frame


func _e(down: bool) -> void:
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = down
	Input.parse_input_event(event)


## At most ten letters, and only the last word counts: it goes in the name of the look.
func _tell(word: String) -> void:
	_player._bot_tell(word)


func _told(word: String) -> void:
	await _until(_player._bot_told.bind(word), "\"%s\"" % word)


func _check(ok: bool, what: String) -> bool:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)
	return ok


func _until(true_when: Callable, what: String) -> void:
	var limit := HOST_LIMIT_S if _role == "host" else LIMIT_S
	var deadline := Time.get_ticks_msec() + limit * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [limit, what])
			if is_instance_valid(_player):
				var aimed: Node = _player.interact_target()
				print("  at %s, where the host has it: %s, aiming at %s: %s" % [_player.global_position.snappedf(0.01), _player._bot_arrived(), aimed.name if aimed else &"nothing", _player.hud_state().hint])
				_print_view()
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


## Where the view points, what its ray hits and what's in hand, for an aim that failed.
func _print_view() -> void:
	var camera: Camera3D = _player._camera
	var from := camera.global_position
	var ahead := -camera.global_basis.z
	var hit: Dictionary = _player._ray(from, from + ahead * REACH, 1 | 2 | 4)
	var held: Node = _player.held_item()
	print("  the eyes at %s (%s over the feet) look along %s, pitch %.1f, yaw %.1f, and hit %s; in hand: %s" % [
		from.snappedf(0.001), (from - _player.global_position).snappedf(0.001), ahead.snappedf(0.001),
		rad_to_deg(asin(ahead.y)), rad_to_deg(atan2(-ahead.x, -ahead.z)),
		"%s at %s, %.2f m away" % [_world.get_path_to(hit.collider), hit.position.snappedf(0.001), from.distance_to(hit.position)] if hit else "nothing",
		held.name if held else &"nothing"])


func _seconds(s: float) -> void:
	await create_timer(s).timeout
