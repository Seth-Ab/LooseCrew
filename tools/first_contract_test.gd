extends SceneTree
## The players of tools/first_contract_test.sh, one per ROLE ("host", "client" and "late"),
## for one ENDING of the first contract ("raced", "repaired" or "used"). They work the ship
## with real key events, and wait for each other with the bots' words (Player._bot_tell()).
## The host prints the docket and plots the course, which other tests cover.
##
## The places to stand are worked out from where things are aboard, so it runs aboard either
## ship (--world, which the script passes).
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 60.0
## Trips go this many times faster until the failure, and from when the players are done.
const FAST := 60.0
## And in between, so that they have all the time they need.
const SLOW := 0.5
const TRAVELLING := 1
const DOCKED := 3
const LOOSE := 0
const HELD := 1
const SECURED := 2
## How the crate gets up from the loading bay, aboard the ship that has one.
const LOADS := {"raced": "carry", "repaired": "ride", "used": "drift"}
## The route, how far along it the recycler fails, and what the job then pays.
const PLAYS := {
	"raced": [["depot"], 3.0, 400],
	"repaired": [["lantern", "depot"], 5.0, 400],
	"used": [["lantern", "depot"], 5.0, 200],
}

var _loading: GDScript = load("res://tools/crate_loading.gd")
var _role := OS.get_environment("ROLE")
var _ending := OS.get_environment("ENDING")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _ship: Node
var _board: Node
var _funds: Node
var _terminal: Node
var _clip: Node
var _recycler: Node
var _pump: Node
var _state: GDScript


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while get_first_node_in_group("crew_funds") == null:
		await process_frame
	await process_frame
	_ship = get_first_node_in_group("ship_state")
	_board = get_first_node_in_group("contract_board")
	_funds = get_first_node_in_group("crew_funds")
	_terminal = get_first_node_in_group("contract_terminal")
	_recycler = get_first_node_in_group("ship_systems")
	_clip = root.find_child("DocketClip", true, false)
	_pump = root.find_child("RinsePump", true, false)
	_state = load("res://scripts/ship/ship_state.gd")
	if _role == "host":
		_state.travel_scale = FAST
		# No knocks: they'd throw the crate about.
		load("res://scripts/ship/rock_knocks.gd").fixed_times = PackedFloat64Array([9999.0, 20.0, 9999.0])
		root.get_node("Network").host(_port)
	else:
		root.get_node("Network").join("127.0.0.1", _port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	if _ending == "bay":
		await call("_bay_%s" % _role)
		_finish()
		return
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


# --- Where to stand -----------------------------------------------------------------------

## At a place beside something, in its own directions: +Z is towards whoever uses it.
func _by(what: Node3D, right: float, off: float, floor_y: float) -> Vector3:
	var at := what.global_transform * Vector3(right, 0, off)
	return Vector3(at.x, floor_y + 0.05, at.z)


func _at_desk(right := 0.4) -> Vector3:
	var console: Node3D = root.get_node("Main/World/BridgeConsole")
	return _by(console, right, 0.85, console.global_position.y)


func _at_lever() -> Vector3:
	return _at_desk(-0.4)


func _at_terminal() -> Vector3:
	return _by(_terminal, 0.0, 1.65, _terminal.global_position.y)


func _at_recycler(off := 1.8) -> Vector3:
	return _by(_recycler, 0.0, off, _recycler.global_position.y)


func _at_cradle(off := 0.75) -> Vector3:
	return _by(root.find_child("RinseCradle", true, false), -0.1, off, 0.0)


## Where both the pump's handle and the hose over the cradle are in reach.
func _at_pump() -> Vector3:
	return _by(_pump, -0.4, 0.8, 0.0)


# --- The players ------------------------------------------------------------------------

func _host() -> void:
	_check(_crates().is_empty(), "there's a crate before the job is taken")
	_terminal.printing.emit("recycler", _terminal.slot)
	if _ending == "raced":
		# Given up, everything it put aboard is gone, and taken again it's back.
		await _told("gave up")
		_check(_crates().is_empty() and _customers() == null, "the cargo stays aboard after giving up")
		_tell("go on")
	await _told("clipped")
	await _check_cargo()
	for place: String in PLAYS[_ending][0]:
		_check(get_first_node_in_group("star_chart").host_add(place), "a leg to %s" % place)
	_tell("plotted")
	await _told("loaded")
	await _until(_recycler.is_failed, "the recycler to fail")
	_state.travel_scale = SLOW
	_check(absf(_ship.covered_now() - PLAYS[_ending][1]) < 0.15, "it failed after %.2f parsecs" % _ship.covered_now())
	_check(_ship.phase == TRAVELLING, "it failed while %s" % _ship.describe())
	print("CHECK failed")
	_tell("failed")
	match _ending:
		"raced":
			await _told("has crate")
			_check(_crates()[0].net_state == HELD, "the late joiner doesn't hold the crate")
			_tell("leave")
			await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the late joiner to leave")
			await _until(func() -> bool: return _crates()[0].net_state == LOOSE, "the crate to fall when they leave")
		"repaired", "used":
			# Take the spent one out for the others.
			var socket: Node = root.find_child("RecyclerSocket", true, false)
			await _aim_in(_at_recycler(), socket, "Cartridge1")
			await _tap()
			await _until(func() -> bool: return _named("Cartridge1").net_state == HELD, "the spent cartridge in hand")
			_player._bot_teleport(_at_recycler(2.8))
			await _seconds(0.3)
			_named("Cartridge1").request_release(_player.hand_transform(), Vector3.ZERO)
			_tell("socket free")
			await _until(func() -> bool: return not _recycler.is_failed(), "the recycler to work")
			_check(_ship.is_travelling(), "it was fixed too late: %s" % _ship.describe())
			await _until(func() -> bool: return _player._bot_all_told("fixed", 2), "both to see it fixed")
	_state.travel_scale = FAST
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	await _until(func() -> bool: return not _recycler.is_failed(), "air at the dock")
	for name: String in ["Cartridge1", "Cartridge2"]:
		_check(not _named(name).spent, "the depot left %s spent" % name)
	await _paid()
	_check(not _board.state.offers.is_empty() and _board.state.taken == "", "no new jobs: %s" % _board.describe())
	await _until(func() -> bool: return _player._bot_all_told("done", get_nodes_in_group("players").size() - 1), "the others to finish")


func _client() -> void:
	await _until(func() -> bool: return _docket() != null, "the docket")
	await _aim_docket(_at_terminal())
	await _tap()
	await _holds()
	await _clip_it()
	if _ending == "raced":
		var before: String = _crates()[0].name
		await _aim_docket(_at_desk())
		await _tap()
		await _holds()
		await _until(func() -> bool: return _crates().is_empty() and _customers() == null, "the cargo to go")
		_tell("gave up")
		await _told("go on")
		await _clip_it()
		_check(_crates()[0].name != before, "it's the same crate again")
	await _check_cargo()
	_tell("clipped")
	await _told("plotted")
	if _loading.has_bay(self):
		await _refused()
		await _loading.load_it(self, _player, _crates()[0], LOADS[_ending])
	_tell("loaded")
	await _leave()
	await _until(_recycler.is_failed, "the recycler to fail")
	await _until(func() -> bool: return _named("Cartridge2").spent, "the spare to be used")
	var crate: Node = _crates()[0]
	_check(crate.sealed, "the crate opened by itself")
	crate.request_open()  # From the bridge.
	match _ending:
		"raced":
			pass
		"repaired":
			await _repair(crate)
		"used":
			await _use(crate)
	if _ending != "raced":
		await _until(func() -> bool: return not _recycler.is_failed(), "the recycler to work")
		_tell("fixed")
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	if _ending == "raced":
		_check(crate.sealed, "the crate was opened from the bridge")
	await _until(func() -> bool: return not _recycler.is_failed(), "air at the dock")
	await _aim_docket(_at_desk())
	await _tap()
	await _holds()
	await _aim(_at_terminal(), _terminal)
	await _until(func() -> bool: return _player.hud_state().hint == "E: hand in the docket to get paid", "the terminal to take the docket")
	await _tap()
	await _paid()
	_tell("done")
	await _session_over()


## Opens the crate, looks, and puts what's in it back. Then rinses the spare with the late
## joiner and fits it.
func _repair(crate: Node) -> void:
	await _open(crate)
	await _until(func() -> bool: return _player.held_item() == null and crate.detail() == "open", "an open crate")
	await _tap()
	await _until(func() -> bool: return _customers().net_holder == _player.peer_id(), "the customer's cartridge in hand")
	_check(crate.detail() == "empty", "the crate is %s" % crate.detail())
	await _aim(_player._bot_by_item(crate), crate.socket)
	_check(_player.hud_state().hint == "E: put the customer's cartridge back", "the crate says: %s" % _player.hud_state().hint)
	await _tap()
	await _until(func() -> bool: return _customers().net_socket == "CrateSocket" and crate.detail() == "open", "it back in the crate")

	# The pump does nothing without a spent cartridge.
	await _aim(_at_pump(), _pump)
	_check(_player.hud_state().hint.begins_with("Rinse pump: put a spent"), "the pump says: %s" % _player.hud_state().hint)
	_pump._rpc_push.rpc_id(1, 800, true, 0)
	var spare: Node = _named("Cartridge2")
	await _aim(_player._bot_by_item(spare), spare)
	await _tap()
	await _until(func() -> bool: return spare.net_holder == _player.peer_id(), "the spare in hand")
	var cradle: Node = root.find_child("RinseCradle", true, false)
	await _aim(_at_cradle(), cradle)
	await _tap()
	await _until(func() -> bool: return spare.net_socket == "RinseCradle", "the spare in the cradle")
	var from := Time.get_ticks_msec()
	await _pump_strokes(4, spare)
	_check(spare.rinsed == 4 and spare.spent, "after 4 strokes it's %s" % spare.detail())
	print("CHECK rinsed 4")
	_player._bot_teleport(_at_cradle(2.2))
	_tell("your turn")
	await _until(func() -> bool: return not spare.spent, "a clean spare")
	var took := (Time.get_ticks_msec() - from) / 1000.0
	# 10 good strokes, each with the handle's way back up but the last.
	_check(took > 16.0, "rinsing took only %.1f s" % took)
	await _told("rinsed")
	await _aim_in(_at_cradle(), cradle, "Cartridge2")
	await _tap()
	await _until(func() -> bool: return spare.net_holder == _player.peer_id(), "the clean spare in hand")
	await _fit()


## Opens the crate and fits the customer's cartridge.
func _use(crate: Node) -> void:
	await _open(crate)
	await _tap()
	await _until(func() -> bool: return _customers().net_holder == _player.peer_id(), "the customer's cartridge in hand")
	print("CHECK took it")
	await _told("looked")
	await _fit()


func _late() -> void:
	await _until(func() -> bool: return _crates().size() == 1 and _customers() != null, "the cargo")
	var crate: Node = _crates()[0]
	# The cargo may be here a moment before the rest of the ship's state.
	await _until(func() -> bool: return _recycler.is_failed() and _named("Cartridge1").spent, "the recycler, which has failed")
	match _ending:
		"raced":
			_check(_named("Cartridge2").spent and _named("Cartridge2").rinsed == 0, "the spare is %s" % _named("Cartridge2").detail())
			_check(crate.sealed and crate.detail() == "sealed", "the crate is %s" % crate.detail())
			await _until(func() -> bool: return not _customers().visible, "the crate to hide what's in it")
			_player._bot_look_from(_player._bot_by_item(crate), crate.get_node("Band"))
			await _until(func() -> bool: return _stands() and _player.interact_target() != null, "to aim at the crate")
			crate.request_pickup()
			await _until(func() -> bool: return crate.net_holder == _player.peer_id(), "the crate in hand")
			_check(_customers().global_position.distance_to(crate.global_position) < 0.3, "the cartridge isn't in the crate")
			_tell("has crate")
			await _told("leave")
			return
		"repaired":
			var spare: Node = _named("Cartridge2")
			_check(crate.detail() == "open" and _customers().visible, "the crate is %s" % crate.detail())
			_check(spare.rinsed == 4 and spare.net_socket == "RinseCradle", "the spare is %s" % spare.describe())
			await _told("your turn")
			await _pump_strokes(6, spare)
			_check(not spare.spent and spare.detail() == "fresh", "after 10 strokes it's %s" % spare.detail())
			_check(_player.hud_state().hint == "The cartridge is clean", "the pump says: %s" % _player.hud_state().hint)
			_player._bot_teleport(_at_cradle(2.2))
			_tell("rinsed")
		"used":
			_check(crate.detail() == "empty" and _customers().net_state == HELD, "the crate is %s" % crate.detail())
			_check(_customers().display_name == "Customer's cartridge", "it's called %s" % _customers().display_name)
			_tell("looked")
	await _until(func() -> bool: return not _recycler.is_failed(), "the recycler to work")
	_tell("fixed")
	await _paid()
	_tell("done")
	await _session_over()


# --- The crate in the bay, whatever the crew does with it ------------------------------------

func _bay_host() -> void:
	var lift: Node3D = get_first_node_in_group("cargo_lift")
	var button: Node3D = lift.find_child("LiftButtonHold", true, false)
	var beside := Vector3(2.7, 0.05, 7.4)
	_terminal.printing.emit("recycler", _terminal.slot)
	_docket().host_secure(_clip)
	_check(get_first_node_in_group("star_chart").host_add("depot"), "a leg to depot")
	await _check_cargo()
	print("CHECK in the bay")
	await _until(func() -> bool: return _player._bot_all_told("sees", 2), "both to see it in the bay")

	# Given up and taken again, it's a new one in the same place, wherever the last one was.
	var before: String = _crates()[0].name
	_crates()[0].host_place(Transform3D(Basis.IDENTITY, Vector3(4.0, -6.1, 6.0)))
	_docket().host_drop()
	_check(_crates().is_empty() and _customers() == null, "the cargo stays after giving up")
	_docket().host_secure(_clip)
	_check(_crates()[0].name != before, "it's the same crate again")
	await _check_cargo()
	_tell("again")

	# The client stands under the lift with it. Nothing moves while someone's there.
	await _told("in the pit")
	await _aim(beside, button)
	_check(_player.hud_state().hint == "Lift: something is in its way", "with someone under it, the lift says: %s" % _player.hud_state().hint)
	_check(_ship.leave_problem().contains("loading bay"), "the ship leaves without the client: %s" % _ship.leave_problem())
	await _tap()
	await _seconds(0.3)
	_check(lift.mode == 0, "the lift came down on the client: %s" % lift.describe())
	# They let go of it and step aside: it's theirs to move.
	_tell("let go")
	await _told("aside")
	await _until(func() -> bool: return lift.is_blocked(), "the crate to be in the way")
	await _tap()
	await _seconds(0.3)
	_check(lift.mode == 0 and _under(_crates()[0]), "the crate was moved with someone there: %s" % _crates()[0].global_position)
	# They pick it up again and quit. Now the lift takes the host down to it.
	_tell("quit")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 1, "the others to leave")
	await _until(func() -> bool: return _crates()[0].net_state == LOOSE, "the crate to fall when they leave")
	await _seconds(1.0)
	_check(_under(_crates()[0]), "the crate fell at %s" % _crates()[0].global_position)
	_check(_ship.leave_problem() in _loading.REASON, "the ship leaves without the crate: %s" % _ship.leave_problem())
	await _aim(beside, button)
	_check(_player.hud_state().hint.begins_with("E: send the lift down"), "with a crate under it and nobody there, the lift says: %s" % _player.hud_state().hint)
	await _tap()
	await _until(func() -> bool: return lift.mode != 0, "the lift to move")
	await _until(func() -> bool: return not lift.is_moving(), "the lift to stop")
	_check(lift.mode == 1, "the lift didn't get down: %s" % lift.describe())
	_check_aside("left under the lift")

	# Across the platform's edge, with everybody upstairs.
	_crates()[0].host_place(Transform3D(Basis.IDENTITY, Vector3(1.6, -6.13, 6.6)))
	await _seconds(0.5)
	await _press_moves(lift, "left across its edge")
	_check_aside("left across its edge")
	# Without gravity: afloat in the shaft, where it's not aboard yet, and through a wall.
	root.get_node("GameState").request_gravity(false)
	for at: Vector3 in [Vector3(0.2, -0.55, 7.4), Vector3(-9.0, -4.0, 7.4)]:
		lift._apply_state.rpc(0, 0.0, 0.0, 0.0)
		_crates()[0].host_place(Transform3D(Basis.IDENTITY, at))
		await _seconds(0.3)
		_check(_ship.leave_problem() in _loading.REASON, "with the crate at %s: %s" % [at, _ship.leave_problem()])
		await _press_moves(lift, "at %s" % at)
		_check_aside("at %s" % at)
	# Other things too: many at once each get a place.
	lift._apply_state.rpc(0, 0.0, 0.0, 0.0)
	_player._bot_unrack()  # Every tank starts in a rack.
	var tanks := get_nodes_in_group("items").filter(func(item: Node) -> bool: return "Tank" in item.name and item.net_state == LOOSE)
	for i in tanks.size():
		tanks[i].host_place(Transform3D(Basis.IDENTITY, Vector3(-1.2 + 0.4 * i, -5.0, 7.4)))
	await _seconds(0.3)
	_check(tanks.size() >= 5, "only %d tanks" % tanks.size())
	await _press_moves(lift, "over %d tanks" % tanks.size())
	for tank: Node3D in tanks:
		_check(not _under(tank) and tank.linear_velocity.length() < 0.1, "%s is at %s" % [tank.name, tank.global_position])

	# Aboard, the ship leaves, and what gets out of it on the way comes back aboard.
	root.get_node("GameState").request_gravity(true)
	lift._apply_state.rpc(0, 0.0, 0.0, 0.0)
	var aboard: Vector3 = root.get_node("Main/World/CargoSpot").global_position
	_crates()[0].host_place(Transform3D(Basis.IDENTITY, Vector3(-2.8, 0.4, 4.2)))
	_state.travel_scale = 1.0
	await _leave()
	_crates()[0]._apply_open.rpc(1)
	for item: Node3D in [_customers(), _crates()[0]]:
		item.host_place(Transform3D(Basis.IDENTITY, Vector3(0, 200, 0)))
		await _until(func() -> bool: return item.global_position.distance_to(aboard) < 0.7, "%s back at its spot aboard, not %s" % [item.name, item.global_position])


func _bay_client() -> void:
	await _bay_look()
	await _told("again")
	await _until(func() -> bool: return _crates().size() == 1 and _customers() != null, "the new cargo")
	await _check_cargo()
	var crate: Node = _crates()[0]
	await _loading.pick_up(self, _player, crate, Vector3(crate.global_position.x + 1.1, -6.3, crate.global_position.z))
	_player._bot_teleport(Vector3(0.3, -6.5, 7.4))
	await _until(_stands, "to stand in the pit")
	_tell("in the pit")
	await _told("let go")
	crate.request_release(_player.hand_transform(), Vector3.ZERO)
	await _until(func() -> bool: return crate.net_state == LOOSE, "the crate on the floor")
	_player._bot_teleport(Vector3(3.2, -6.3, 9.8))
	await _until(_stands, "to stand aside")
	_tell("aside")
	await _told("quit")
	_player._bot_teleport(Vector3(0.3, -6.5, 7.4))
	await _until(_stands, "to stand in the pit")
	crate.request_pickup()
	await _until(func() -> bool: return crate.net_holder == _player.peer_id(), "the crate in hand again")
	await _seconds(0.5)


func _bay_late() -> void:
	await _until(func() -> bool: return _crates().size() == 1 and _customers() != null and _docket() != null, "the cargo")
	await _bay_look()
	await _told("quit")


## What a client sees of it.
func _bay_look() -> void:
	await _until(func() -> bool: return _board.state.taken == "recycler" and _crates().size() == 1 and _customers() != null, "the job")
	await _check_cargo()
	await _refused()
	_tell("sees")


## A press by the host sends the lift to its other end and nothing turns it back. It's hurried.
func _press_moves(lift: Node, what: String) -> void:
	var from: int = lift.mode
	_check(not lift.is_blocked(), "the lift says it's blocked with something %s" % what)
	lift.host_press()
	_check(lift.is_moving(), "the lift doesn't move with something %s: %s" % [what, lift.describe()])
	await _seconds(1.0)
	_check(lift.mode == (2 if from == 0 else 3), "the lift turned back with something %s: %s" % [what, lift.describe()])


func _under(item: Node3D) -> bool:
	return item.global_position.y < -0.3 and absf(item.global_position.x) < 1.7 and absf(item.global_position.z - 7.4) < 1.7


## The crate stands in the bay, off the pit, in sight of whoever comes down.
func _check_aside(what: String) -> void:
	var at: Vector3 = _crates()[0].global_position
	_check(not _under(_crates()[0]) and at.y < -5.5 and at.y > -6.4 and absf(at.x) < 2.0 and at.z > 2.0 and at.z < 5.5, "%s, the crate is at %s" % [what, at])


# --- Checks on every peer ------------------------------------------------------------------

## The crate is where it should be, sealed, with the customer's cartridge in it.
func _check_cargo() -> void:
	_check(_crates().size() == 1 and _customers() != null, "the cargo isn't aboard")
	var crate: Node = _crates()[0]
	_check(crate.sealed and crate.global_position.distance_to(_loading.spot(self)) < 0.6, "the crate: %s at %s" % [crate.describe(), crate.global_position])
	await _until(func() -> bool: return not _customers().visible, "the crate to hide what's in it")
	_check(_customers().net_socket == "CrateSocket" and not _customers().spent, "in it: %s" % _customers().describe())


## The payout and what's left aboard.
func _paid() -> void:
	var pay: int = PLAYS[_ending][2]
	await _until(func() -> bool: return _funds.funds > 0, "the payout")
	_check(_funds.funds == pay, "%s paid %d" % [_ending, _funds.funds])
	await _shows("Paid %d cr" % pay)
	var line: String = load("res://scripts/systems/contract_scripts/recycler.gd").USED_LINE
	_check((line in _terminal.screen.text()) == (_ending == "used"), "the customer says: %s" % _terminal.screen.text())
	await _until(func() -> bool: return _crates().is_empty() and _customers() == null, "the crate to go")
	await _until(func() -> bool: return _docket() == null, "the terminal to keep the docket")
	_check(not _recycler.is_failed(), "the recycler is down at the end")
	var left: Array = get_nodes_in_group("items").filter(func(item: Node) -> bool: return item.item_type == &"recycler_cartridge")
	left = left.map(func(item: Node) -> String: return "%s %s %s" % [item.name, item.display_name, item.detail()])
	left.sort()
	_check(left.size() == (3 if _ending == "used" else 2), "left aboard: %s" % [left])
	print("FINAL %d cr, %s, %s" % [_funds.funds, _ship.describe(), ", ".join(left)])


func _session_over() -> void:
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")


# --- What they do ------------------------------------------------------------------------

func _crates() -> Array:
	return get_nodes_in_group("items").filter(func(item: Node) -> bool: return item.item_type == &"crate")


## The cartridge that belongs to the customer, or null.
func _customers() -> Node:
	for item in get_nodes_in_group("items"):
		if item.item_type == &"recycler_cartridge" and item.customers:
			return item
	return null


func _named(item_name: String) -> Node:
	return _player._bot_named(item_name)


func _clip_it() -> void:
	await _aim(_at_desk(), _clip)
	await _tap()
	await _until(func() -> bool: return _board.state.taken == "recycler" and _crates().size() == 1 and _customers() != null, "the job and its cargo")


## A tap does nothing to a sealed crate. Holding E opens it.
func _open(crate: Node) -> void:
	await _aim(_player._bot_by_item(crate), crate.socket)
	_check(_player.hud_state().hint == "Hold E: break the seal on the customer's crate", "the crate says: %s" % _player.hud_state().hint)
	await _tap()
	await _seconds(0.5)
	_check(crate.sealed and _customers().net_state == SECURED, "a tap opened it")
	_e(true)
	await _until(func() -> bool: return not crate.sealed, "an open crate")
	_e(false)
	await _until(func() -> bool: return _player.hud_state().hint == "E: take the customer's cartridge out", "a crate to take it from")


## Takes the handle and pushes in the green until the cartridge has had `count` good strokes
## more. tools/rinse_test.sh covers the timing itself. A push that came late, on a busy
## computer, is wasted and made again.
func _pump_strokes(count: int, cartridge: Node) -> void:
	await _aim(_at_pump(), _pump)
	var goal: int = cartridge.rinsed + count
	await _until(func() -> bool: return _pump.holder == 0, "a free pump")
	_check(_player.hud_state().hint == "E: take the pump's handle (rinsed %d of 10)" % cartridge.rinsed, "the pump says: %s" % _player.hud_state().hint)
	await _tap()
	while cartridge.spent and cartridge.rinsed < goal:
		await _until(func() -> bool: return not _pump.is_recovering() and _pump.is_green(_pump.needle(), false), "the needle in the green")
		await _tap()
		await _until(func() -> bool: return _pump._heard == _pump._pushes, "the host's answer to a push")
	_player._bot_teleport(_at_cradle(2.2))
	await _until(func() -> bool: return _pump.holder == 0, "to let go of the pump")
	await _aim(_at_pump(), _pump)


## Fits what's in the hand into the recycler.
func _fit() -> void:
	await _until(func() -> bool: return _named("Cartridge1").net_state != SECURED, "a free socket")
	await _aim(_at_recycler(), root.find_child("RecyclerSocket", true, false))
	await _tap()


func _docket() -> Node:
	return _player._bot_docket()


func _holds() -> void:
	await _until(func() -> bool: return _docket() != null and _docket().net_holder == _player.peer_id(), "the docket in hand")


## Aims at something, or at a part of `what`.
func _aim(from: Vector3, target: Node3D, what: Node3D = null) -> void:
	if what == null:
		what = target
	_player._bot_look_from(from, target)
	await _until(func() -> bool: return _stands() and _player.interact_target() == what, "to aim at %s" % what.name)


## Aims at a socket or what's in it.
func _aim_in(from: Vector3, socket: Node3D, item_name: String) -> void:
	_player._bot_look_from(from, socket)
	await _until(func() -> bool: return _stands() and _player.interact_target() in [socket, _named(item_name)], "to aim at %s" % item_name)


func _aim_docket(from: Vector3) -> void:
	_player._bot_look_from(from, _docket().get_node("Band"))
	await _until(func() -> bool: return _stands() and _player._bot_aims_at_docket(), "to aim at the docket")


## The lever says why the ship won't go with its cargo in the bay, and it doesn't.
func _refused() -> void:
	await _aim(_at_lever(), get_first_node_in_group("flight_lever"))
	await _until(func() -> bool: return _player.hud_state().hint == _loading.REASON, "the lever's reason, not: %s" % _player.hud_state().hint)
	_e(true)
	await _seconds(1.2)
	_e(false)
	_check(not _ship.is_travelling(), "the ship left without its cargo")


## Holds E on the flight lever until the ship leaves.
func _leave() -> void:
	await _aim(_at_lever(), get_first_node_in_group("flight_lever"))
	await _until(func() -> bool: return _player.hud_state().hint.begins_with("Hold E: leave for"), "a lever that leaves")
	_e(true)
	await _until(_ship.is_travelling, "the ship to leave")
	_e(false)


# --- Helpers --------------------------------------------------------------------------

func _shows(part: String) -> void:
	await _until(func() -> bool: return part in _terminal.screen.text(), "the terminal to say '%s'" % part)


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


func _tell(word: String) -> void:
	_player._bot_tell(word)


func _told(word: String) -> void:
	await _until(_player._bot_told.bind(word), "\"%s\"" % word)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)


func _until(true_when: Callable, what: String) -> void:
	var deadline := Time.get_ticks_msec() + LIMIT_S * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [LIMIT_S, what])
			if is_instance_valid(_player):
				var aimed: Node = _player.interact_target()
				print("  at %s, where the host has it: %s, aiming at %s: %s" % [_player.global_position.snappedf(0.01), _player._bot_arrived(), aimed.name if aimed else &"nothing", _player.hud_state().hint])
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout
