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
## The route, how far along it the recycler fails, and what the job then pays.
const PLAYS := {
	"raced": [["depot"], 3.0, 400],
	"repaired": [["lantern", "depot"], 5.0, 400],
	"used": [["lantern", "depot"], 5.0, 200],
}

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


# --- Checks on every peer ------------------------------------------------------------------

## The crate is aboard, sealed, with the customer's cartridge in it.
func _check_cargo() -> void:
	_check(_crates().size() == 1 and _customers() != null, "the cargo isn't aboard")
	var crate: Node = _crates()[0]
	_check(crate.sealed and crate.global_position.distance_to(root.get_node("Main/World/CargoSpot").global_position) < 0.6, "the crate: %s at %s" % [crate.describe(), crate.global_position])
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


func _aim(from: Vector3, target: Node3D) -> void:
	_player._bot_look_from(from, target)
	await _until(func() -> bool: return _stands() and _player.interact_target() == target, "to aim at %s" % target.name)


## Aims at a socket or what's in it.
func _aim_in(from: Vector3, socket: Node3D, item_name: String) -> void:
	_player._bot_look_from(from, socket)
	await _until(func() -> bool: return _stands() and _player.interact_target() in [socket, _named(item_name)], "to aim at %s" % item_name)


func _aim_docket(from: Vector3) -> void:
	_player._bot_look_from(from, _docket().get_node("Band"))
	await _until(func() -> bool: return _stands() and _player._bot_aims_at_docket(), "to aim at the docket")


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
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout
