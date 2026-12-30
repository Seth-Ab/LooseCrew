extends SceneTree
## The players of tools/payout_test.sh, one per ROLE: "host", "client", "leaver" and
## "late". They work the ship with real key events, and wait for each other with the bots'
## words (Player._bot_tell()), not for fixed times. The host prints the first docket itself
## and plots the courses, which other tests cover.
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 40.0
## Trips go this many times faster: 6 and 15 parsecs in 6 and 16 minutes are 6 and 16 s.
const TRAVEL_SCALE := 60.0
const PARKED := 0
const ARRIVED := 2
const DOCKED := 3

var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _ship: Node
var _board: Node
var _funds: Node
var _terminal: Node
var _clip: Node
## Where to stand, worked out from the desk and the terminal aboard.
var _at_desk: Vector3
var _at_lever: Vector3
var _at_terminal: Vector3
## For a second player there: two in the same spot push each other away (PlayerPush).
var _beside_desk: Vector3
var _beside_terminal: Vector3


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
	_clip = root.find_child("DocketClip", true, false)
	_ship.changed.connect(func() -> void: print("SEES %s %s" % [_ship.PHASE_NAMES[_ship.phase], _ship.contract_id]))
	if _role == "host":
		load("res://scripts/ship/ship_state.gd").travel_scale = TRAVEL_SCALE
		root.get_node("Network").host(_port)
	else:
		root.get_node("Network").join("127.0.0.1", _port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	_at_desk = _player._bot_at_desk(0.4)
	_at_lever = _player._bot_at_desk(-0.4)
	_beside_desk = _player._bot_at_desk(1.2)
	_at_terminal = _player._bot_at_terminal()
	_beside_terminal = _player._bot_at_terminal(0.8)
	if _player.get_tree().get_first_node_in_group("flight_lever") and root.find_child("CargoLift", true, false):
		# Aboard the v2 the docket and the lever are worked from the pilots' pit.
		var layout: Script = load("res://scripts/ship/v2/v2_layout.gd")
		for spot: Vector3 in [_at_desk, _at_lever, _beside_desk]:
			_check(layout.in_pit(Vector2(spot.x, spot.z)) and absf(spot.y - layout.data.nose.pit) < 0.1, "%s isn't in the pilots' pit" % spot)
	match _role:
		"host":
			await _host()
		"client":
			await _client()
		"leaver":
			await _leaver()
		"late":
			await _late()
	_finish()


func _finish() -> void:
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- The players ------------------------------------------------------------------------

func _host() -> void:
	_check(_funds.funds == 0, "the crew starts with %d" % _funds.funds)
	_check(not _funds.host_spend(1), "spent what it doesn't have")
	_terminal.printing.emit("recycler", _terminal.slot)
	await _told("clipped")
	_check(_board.state.taken == "recycler", "recycler is taken")
	_check(not _funds.host_pay_out("recycler") and not _ship.host_dock(), "paid or docked before leaving")
	_check(_player._bot_told("clipped") and _chart_add("depot"), "a course to the depot")
	_tell("plotted")
	await _until(_ship.is_travelling, "the ship to leave")
	_check(not _funds.host_pay_out("recycler") and not _ship.host_dock(), "paid or docked on the way")
	await _until(func() -> bool: return _ship.phase == ARRIVED, "the ship to arrive")
	var from := Time.get_ticks_msec()
	_check(not _funds.host_pay_out("recycler"), "paid before docking")
	_check(_terminal.docket_problem("goats") == "the ship is docking", "the lever prints while docking")
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	var took := (Time.get_ticks_msec() - from) / 1000.0
	_check(took > 4.5 and took < 7.0, "docking took %.1f s" % took)
	_check(not _funds.host_pay_out("goats"), "paid for another job")
	_check(_terminal.docket_problem("goats") == "take the docket off the pilot's desk first", "the lever prints with the docket on the desk")
	# The one with the docket leaves the game.
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 3 and _docket().net_state == 1, "the leaver to take the docket")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 2 and _docket().net_state == 0, "the docket to fall when they leave")
	_check(_funds.funds == 0 and _board.state.taken == "recycler" and _ship.phase == DOCKED, "someone leaving changed the job")
	_tell("dropped")

	# The client hands it in, asks for more, and the host tries too.
	await _until(func() -> bool: return _funds.funds > 0, "the payout")
	_check(not _funds.host_pay_out("recycler"), "paid again")
	_check(_funds.funds == 400 and _ship.phase == PARKED and _ship.place == "depot", "after the payout: %d, %s" % [_funds.funds, _ship.describe()])
	_check(_board.state.taken == "" and _board.state.offers == ["soup", "goats"], "the new offers: %s" % _board.describe())
	await _told("asked")
	await _until(func() -> bool: return _docket() == null, "the terminal to keep the docket")
	_check(_funds.funds == 400, "it paid twice: %d" % _funds.funds)
	# Spending, and what a save does.
	_check(not _funds.host_spend(401) and not _funds.host_spend(-1) and _funds.funds == 400, "spent too much, or less than nothing")
	var saved: Dictionary = _funds.saved_state()
	_check(_funds.host_spend(400) and _funds.funds == 0, "can't spend all of it")
	_check(_funds.host_restore(JSON.parse_string(JSON.stringify(saved))) and _funds.funds == 400, "a saved 400 comes back as %d" % _funds.funds)
	for bad: Variant in [{}, {"funds": -1}, {"funds": "9"}, {"funds": 1.5}]:
		_check(not _funds.host_restore(bad) and _funds.funds == 400, "restored %s" % bad)
	_check(_funds.host_spend(100) and _funds.funds == 300, "can't spend 100 of 400")
	_check(_chart_add("berth") and _chart_add("relay"), "a course to Old Relay")
	_tell("spent")

	await _until(_ship.is_travelling, "the ship to leave again")
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock again")
	print("CHECK start the late joiner")
	# In an alarm the terminal takes nothing.
	await _told("lost it")
	var recycler: Node = get_first_node_in_group("ship_systems")
	recycler.host_fail()
	await _told("refused")
	_check(_funds.funds == 264, "paid in an alarm")
	_player._bot_named("Cartridge1").host_set_spent(false)
	_tell("fixed")
	await _until(func() -> bool: return _funds.funds == 514, "the second payout, of soup's 250")
	_check(_board.state.offers.size() >= 1 and _board.state.offers.all(func(id: String) -> bool: return _board.contract(id).place != "relay"),
		"new offers at Old Relay: %s" % _board.describe())
	await _until(func() -> bool: return _player._bot_all_told("done", 2), "both to finish")
	_final()


## Flies both jobs.
func _client() -> void:
	await _until(func() -> bool: return _docket() != null, "the first docket")
	await _aim_docket(_at_terminal)
	await _tap()
	await _holds()
	await _aim(_at_desk, _clip)
	await _tap()
	await _until(func() -> bool: return _board.state.taken == "recycler", "recycler taken")
	_tell("clipped")
	await _told("plotted")
	await _leave()
	await _until(func() -> bool: return _ship.phase == ARRIVED, "the ship to arrive")
	await _aim_docket(_at_desk)
	_check(_player.hud_state().hint == "The docket is locked until the ship has docked", "while docking the clip says: %s" % _player.hud_state().hint)
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	print("CHECK docked")
	_check(_player.hud_state().hint == "E: take the docket off to get paid for it", "once docked the clip says: %s" % _player.hud_state().hint)
	_check(not _funds.host_pay_out("recycler") and not _funds.host_spend(0) and not _funds.host_restore({"funds": 9}), "a client can change the funds")

	await _told("dropped")
	_docket().request_pickup()
	# It's on the floor or still falling. Stand by it if it's too far.
	await _until(func() -> bool:
		if _docket().state() == 0:
			_player._bot_teleport(_player._bot_by_item(_docket()))
			if _stands():
				_docket().request_pickup()
		return _docket().net_holder == _player.peer_id(), "the docket that was dropped")
	await _aim(_at_desk, _clip)
	_check(_player.hud_state().hint == "A contract's docket goes here", "the clip takes a finished job's docket: %s" % _player.hud_state().hint)
	await _aim(_at_terminal, _terminal)
	_check(_player.hud_state().hint == "E: hand in the docket to get paid", "the terminal says: %s" % _player.hud_state().hint)
	var docket: Node = _docket()
	await _tap()
	for i in 2:
		docket._rpc_insert.rpc_id(1, "DocketSlot")  # As a second player would, at the same time.
	docket._rpc_pickup.rpc_id(1, false)
	await _until(func() -> bool: return _funds.funds == 400, "400 in the funds")
	await _shows("Paid 400 cr")
	await _until(func() -> bool: return _ship.phase == PARKED, "the ship to be parked")
	_check(_ship.place == "depot" and _board.state.taken == "", "after the payout: %s, %s" % [_ship.describe(), _board.describe()])
	_tell("asked")
	await _told("spent")
	await _until(func() -> bool: return _funds.funds == 300, "300 left")
	await _shows("Funds 300 cr")

	# The next job, from the terminal: soup, which doesn't say what it pays.
	await _until(func() -> bool: return _docket() == null and _board.state.showing == "soup", "soup on the terminal")
	await _shows("pays in meals")
	await _print()
	await _aim_docket(_at_terminal)
	await _tap()
	await _holds()
	await _aim(_at_desk, _clip)
	await _tap()
	await _until(func() -> bool: return _board.state.taken == "soup", "soup taken")
	await _leave()
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock again")
	await _aim_docket(_at_desk)
	await _tap()
	await _holds()
	# Say it got lost: the lever prints it again, and takes the one before away.
	var was: String = _docket().name
	_docket().request_release(_player.hand_transform(), Vector3.ZERO)
	await _until(func() -> bool: return _docket().net_state == 0, "to let go of the docket")
	await _aim(_at_terminal, _terminal)
	await _print("Lost the finished job's docket? Hold E to print it again")
	_check(_docket().name != was and _docket().contract_id == "soup" and _funds.funds == 264, "the new docket: %s for %s" % [_docket().name, _docket().contract_id])
	await _told("ready")
	_tell("lost it")
	await _until(func() -> bool: return _funds.funds == 514, "514 in the funds")
	await _shows("Paid 250 cr")
	await _last()


## Takes the docket off the desk and leaves the game with it.
func _leaver() -> void:
	await _until(func() -> bool: return _ship.phase == DOCKED and _docket() != null, "the ship docked, and the docket")
	await _aim_docket(_beside_desk)
	await _tap()
	await _holds()
	await _seconds(0.3)


## Joins with the ship docked, and hands the docket in.
func _late() -> void:
	await _until(func() -> bool: return _ship.phase == DOCKED and _ship.contract_id == "soup", "the ship docked with soup")
	await _until(func() -> bool: return _funds.funds == 264, "the crew's 264")
	await _shows("Funds 264 cr")
	_check(not "Paid" in _terminal.screen.text(), "a late joiner sees the last payout")
	_tell("ready")
	await _until(func() -> bool: return _docket() != null and _docket().net_state == 2 and _docket().net_socket == "DocketSlot" \
		and _player._bot_told("lost it"), "the docket in the slot")
	await _shows("ALARM")
	await _aim_docket(_beside_terminal)
	await _tap()
	await _holds()
	await _aim(_beside_terminal, _terminal)
	_check(_player.hud_state().hint == "Contract terminal: no contracts during an alarm", "in an alarm it says: %s" % _player.hud_state().hint)
	_docket()._rpc_insert.rpc_id(1, "DocketSlot")  # Anyway.
	await _seconds(0.6)
	_check(_docket().net_holder == _player.peer_id() and _funds.funds == 264, "the terminal took it in an alarm")
	_tell("refused")
	await _told("fixed")
	await _until(func() -> bool: return _player.hud_state().hint == "E: hand in the docket to get paid", "the alarm to end")
	await _tap()
	await _until(func() -> bool: return _funds.funds == 514, "514 in the funds")
	await _shows("Paid 250 cr")
	await _last()


# --- What they do ------------------------------------------------------------------------

func _chart_add(place: String) -> bool:
	return get_first_node_in_group("star_chart").host_add(place)


func _docket() -> Node:
	return _player._bot_docket()


func _holds() -> void:
	await _until(func() -> bool: return _docket() != null and _docket().net_holder == _player.peer_id(), "the docket in hand")


## The terminal is aimed at by its glass: its own place is on the floor under it, and from
## the side the cabinet is just out of reach that way.
func _aim(from: Vector3, target: Node3D) -> void:
	_player._bot_look_from(from, _terminal.glass if target == _terminal else target)
	await _until(func() -> bool: return _stands() and _player.interact_target() == target, "to aim at %s" % target.name)


func _aim_docket(from: Vector3) -> void:
	_player._bot_look_from(from, _docket().get_node("Band"))
	await _until(func() -> bool: return _stands() and _player._bot_aims_at_docket(), "to aim at the docket")


## Holds E on the flight lever until the ship leaves.
func _leave() -> void:
	await _aim(_at_lever, get_first_node_in_group("flight_lever"))
	await _until(func() -> bool: return _player.hud_state().hint.begins_with("Hold E: leave for"), "a lever that leaves")
	_e(true)
	await _until(_ship.is_travelling, "the ship to leave")
	_e(false)


## Steps up to the terminal, pulls its lever and steps away.
func _print(says := "Hold E to print this job's docket") -> void:
	var before: String = _docket().name if _docket() else &""  # Printing frees that one.
	await _aim(_at_terminal, _terminal)
	await _until(_terminal.can_interact, "a free terminal")
	await _tap()
	await _until(func() -> bool: return _player.using_terminal() != null, "its turn at the terminal")
	_check(says in _player.hud_state().status, "the lever says: %s" % _player.hud_state().status)
	_e(true)
	await _until(func() -> bool: return _docket() != null and _docket().name != before and _docket().net_socket == "DocketSlot", "a new docket in the slot")
	_e(false)
	await _seconds(0.1)
	await _tap()
	await _until(func() -> bool: return _terminal.user == 0, "to step away")


func _last() -> void:
	await _until(func() -> bool: return _ship.phase == PARKED, "the ship to be parked again")
	_check(_board.state.taken == "" and _ship.phase == PARKED and _ship.place == "relay", "at the end: %s, %s" % [_ship.describe(), _board.describe()])
	await _until(func() -> bool: return _docket() == null, "the terminal to keep the docket")
	_final()
	_tell("done")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit", true)
	await process_frame
	_check(_funds.funds == 0, "the funds after the session: %d" % _funds.funds)


func _final() -> void:
	print("FINAL %d cr, %s, offers %s" % [_funds.funds, _ship.describe(), ",".join(_board.state.offers)])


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


## Waits, and says for what if it takes too long or the session ends first. `at_end` is for
## waiting for that end.
func _until(true_when: Callable, what: String, at_end := false) -> void:
	var limit := LIMIT_S * (2.0 if root.find_child("CargoLift", true, false) else 1.0)  # Slow to load.
	var deadline := Time.get_ticks_msec() + limit * 1000.0
	var network := root.get_node("Network")
	var playing: bool = network.is_in_session()
	while true:
		if playing and not at_end and not network.is_in_session():
			_check(false, "the session ended while waiting for %s" % what)
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		if true_when.call():
			return
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [limit, what])
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout
