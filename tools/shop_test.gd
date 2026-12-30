extends SceneTree
## The players of tools/shop_test.sh, one per ROLE: "host", "client" and "late";
## "paint-host", "paint-client" and "paint-late", who buy paint aboard the Jerry-Rig v2; and
## "soak", which plays many random voyages alone. The players work the terminal with real
## key events, and wait for each other with the bots' words (Player._bot_tell()), not for
## fixed times. The host takes the jobs and hands them in itself, which other tests cover.
## Where they stand comes from the ship, so it runs aboard either one (--world).
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 40.0
const TRAVEL_SCALE := 60.0
const PARKED := 0
const TRAVELLING := 1
const ARRIVED := 2
const DOCKED := 3
## Soak: how many jobs, with a new ship after so many.
const VOYAGES := 400
const VOYAGES_A_SHIP := 20

var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _player: Node3D
var _ship: Node
var _board: Node
var _funds: Node
var _terminal: Node
var _shop: Node
var _engines: Node
var _upgrades: Node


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
	_shop = get_first_node_in_group("shop")
	_engines = get_first_node_in_group("engine_system")
	_upgrades = get_first_node_in_group("ship_upgrades")
	_ship.changed.connect(func() -> void: print("SEES %s %s" % [_ship.PHASE_NAMES[_ship.phase], _ship.contract_id]))
	if _role in ["host", "soak", "paint-host"]:
		load("res://scripts/ship/ship_state.gd").travel_scale = TRAVEL_SCALE if _role == "host" else 100000.0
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
		"soak":
			await _soak()
		"paint-host":
			await _paint_host()
		"paint-client":
			await _paint_client()
		"paint-late":
			await _paint_late()
	_finish()


func _finish() -> void:
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- Where to stand ---------------------------------------------------------------------

## At a place beside something, in its own directions: +Z is towards whoever uses it.
func _by(what: Node3D, right: float, off: float) -> Vector3:
	var at := what.global_transform * Vector3(right, 0, off)
	return Vector3(at.x, what.global_position.y + 0.05, at.z)


func _at_lever() -> Vector3:
	return _by(root.get_node("Main/World/BridgeConsole"), -0.4, 0.85)


## Inside thruster 2, on the deck under its bay, once there's one.
func _in_bay_2() -> Vector3:
	var at: Vector3 = _bay_2().global_transform * Vector3(0, 0, -0.95)
	return Vector3(at.x, 0.05, at.z)


func _bay_2() -> Node3D:
	return get_first_node_in_group("engine_view").get_node("Bay2")


# --- The players ------------------------------------------------------------------------

func _host() -> void:
	# Nothing is sold that wouldn't show aboard: with no mounts, only fuel cells.
	if get_nodes_in_group("upgrade_mounts").is_empty():
		for it: Resource in _shop.catalog():
			_check(it.kind != "upgrade" or it.part in _shop.CELLS, "%s would show nowhere" % it.id)
	await _told("saw berth")
	_check(not _shop.host_buy("fuel_cell_2") and not _shop.host_buy("gas"), "bought what isn't sold, or gas for a full tank")
	await _fly("recycler", ["depot"], func() -> void:
		_check(not _shop.host_buy("gas") and not _shop.host_buy("standard"), "bought something on the way")
		await _told("refused"))
	_check(_ship.phase == DOCKED and not _shop.host_buy("fuel_cell_2"), "bought something before the pay")
	_check(_engines.state.fuel == 40.0 and _funds.funds == 0, "a broke crew arrived with %s gas and %d cr" % [_engines.state.fuel, _funds.funds])
	await _told("saw docked")
	_check(_funds.host_pay_out("recycler") and _funds.funds == 400, "the pay: %d" % _funds.funds)
	_tell("paid")

	# The client buys the second fuel cell several times over, and so does the host.
	await _until(func() -> bool: return _upgrades.has("fuel_cell_2"), "the client to buy the fuel cell")
	_check(not _shop.host_buy("fuel_cell_2") and _funds.funds == 0, "the fuel cell was sold twice: %d cr" % _funds.funds)
	await _told("filled")
	_check(_engines.state.fuel == 80.0 and _funds.funds == 0, "after filling up: %s gas, %d cr" % [_engines.state.fuel, _funds.funds])
	# Two buyers with the money for one.
	_give(999)
	_check(_shop.host_buy("standard") and not _shop.host_buy("standard") and _funds.funds == 499, "two bought with the money for one: %d cr" % _funds.funds)
	_check(_engines.state.bays[1].type == "standard" and _engines.state.bays[2].type == "", "the thruster went elsewhere: %s" % _engines.describe())
	_check(not _engines.is_running(1), "a new thruster runs without a hose")
	_player._bot_named("FuelHose2").host_secure(root.find_child("ThrusterPort2", true, false))
	await _until(func() -> bool: return _engines.thrust() == 3.0, "both thrusters to run")
	print("CHECK start the late joiner")
	await _until(func() -> bool: return _player._bot_all_told("saw both", 2), "both to see two thrusters")

	# Someone in the way of a new thruster gets out.
	var saved: Array = _save()
	_check(_engines.host_restore({"thrusters": ["scrap", "", "", ""], "fuel": 80}), "can't take the thruster out")
	await _until(func() -> bool: return _player._bot_named("FuelHose2").socket_name() == "HoseReel2", "the hose to wind back")
	_player._bot_aim(_in_bay_2(), _bay_2().global_rotation.y)  # Facing out of it.
	await _seconds(0.3)
	_give(500)
	_check(_shop.host_buy("standard"), "couldn't buy a thruster with someone in the bay")
	await _until(func() -> bool: return _bay_2().to_local(_player.global_position).z < -2.0 and absf(_player.global_position.y) < 0.3, "to be stepped clear of the new thruster")
	_player.bot_script = "walk"
	await _seconds(0.3)
	Input.action_press("move_forward")
	await _until(func() -> bool: return _bay_2().to_local(_player.global_position).z < -3.35 and absf(_player.global_position.y) < 0.3, "to walk out of the thruster")
	Input.action_release("move_forward")
	print("CHECK out of bay 2 at %s" % _player.global_position)

	# What a save keeps comes back, and nothing else is taken.
	_check(_upgrades.host_remove("fuel_cell_2") and _funds.host_spend(_funds.funds), "can't lose it all")
	_restore(saved)
	_check(_save() == saved and _funds.funds == 499 and _engines.capacity() == 80.0, "restored %s, not %s" % [_save(), saved])
	for bad: Variant in [{}, {"thrusters": ["scrap"], "fuel": 1}, {"thrusters": ["", "", "", ""], "fuel": 1}, {"thrusters": ["warp", "", "", ""], "fuel": 1},
			{"thrusters": ["scrap", "", "", ""], "fuel": -1}, {"thrusters": ["scrap", "", "", ""]}, {"thrusters": [1, "", "", ""], "fuel": 1}]:
		_check(not _engines.host_restore(bad), "the engines restored %s" % bad)
	for bad: Variant in [{}, {"upgrades": "winch"}, {"upgrades": ["warp"]}, {"upgrades": [3]}]:
		_check(not _upgrades.host_restore(bad), "the upgrades restored %s" % bad)
	_check(_save() == saved, "a bad save changed something")

	# Gas on the way costs money: the 6 parsecs back to Berth 9 at 3 gas each.
	_player._bot_named("FuelHose2").host_secure(_player._bot_named("FuelHose2").reel())
	await _until(func() -> bool: return _engines.thrust() == 1.0, "only the scrap thruster to run")
	await _fly("soup", ["berth", "relay"], func() -> void: pass)
	_check(_funds.funds == 499 - 36, "gas for 18 cost the crew %d" % (499 - _funds.funds))
	_check(_funds.host_pay_out("soup") and _funds.funds == 463 + 250, "the second pay: %d" % _funds.funds)
	# A tow and 80 gas, for a crew with more than enough and then for one with 30 cr.
	for money: int in [713, 30]:
		_give(money)
		_engines.host_burn(1000.0)
		_engines.host_send_fuel()
		_check(_ship.place == "relay" and _shop.goods().is_empty() and _ship.offers_tow(), "no tow from Old Relay")
		_check(_ship.tow_price() == mini(money, 260), "a tow for %d cr" % _ship.tow_price())
		var lever: Node3D = get_first_node_in_group("flight_lever")
		_check(lever.hold_hint() == "Hold E: call a tow to Berth 9 for %d cr, with gas" % mini(money, 260), "the lever says: %s" % lever.hold_hint())
		_player._bot_teleport(_at_lever())
		_ship.request_tow()
		_check(_ship.place == "berth" and _engines.state.fuel == 80.0 and _funds.funds == money - mini(money, 260), "towed to %s, %s gas, %d cr" % [_ship.place, _engines.state.fuel, _funds.funds])
		if money == 713:
			_ship._send(PARKED, "", 0.0, 0.0, "relay", [])
	_tell("over")
	await _until(func() -> bool: return _player._bot_all_told("done", 2), "both to finish")
	_final()


## Browses and buys at the terminal.
func _client() -> void:
	await _step_up()
	_key("move_back")
	await _until(func() -> bool: return _terminal.page == "list", "the list")
	_key("move_back")
	await _shows("Berth 9")
	await _shows("No sale: the tank is full")
	_key("move_back")  # There's no page after it.
	_terminal.request_buy("fuel_cell_2")
	await _seconds(0.5)
	_check(_terminal.page == "shop" and _upgrades.fitted.is_empty(), "at Berth 9: %s, %s" % [_terminal.describe(), _upgrades.describe()])
	_check(_player.hud_state().status.contains("Fill the tank: the tank is full"), "the lever says: %s" % _player.hud_state().status)
	_tell("saw berth")
	await _until(_ship.is_travelling, "the ship to leave")
	await _shows("Nothing is sold here")
	_terminal.request_buy("gas")
	_terminal.request_buy("standard")
	_check(not _shop.host_buy("gas"), "a client can sell")
	await _seconds(0.3)
	_tell("refused")
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	await _shows("No sale: hand in the docket first")
	_tell("saw docked")
	await _told("paid")
	await _until(func() -> bool: return _ship.phase == PARKED and _funds.funds == 400, "the pay")
	await _shows("Halfway Depot")
	await _pick("standard", "move_left")  # Round the end, past the paint if there is any.
	await _shows("No sale: it costs 500 cr and the crew has 400")
	await _hold()
	await _seconds(0.7)
	_check(_funds.funds == 400, "bought what's too dear")
	_key("move_left")
	await _until(func() -> bool: return _terminal.goods_showing().id == "fuel_cell_2", "the fuel cell")
	await _shows("Hold E to buy")
	_check(_player.hud_state().status.contains("Hold E: buy the second fuel cell for 400 cr"), "the lever says: %s" % _player.hud_state().status)
	await _hold()
	await _until(func() -> bool: return _upgrades.has("fuel_cell_2"), "the fuel cell")
	for i in 3:
		_terminal.request_buy("fuel_cell_2")
	await _shows("No sale: already fitted")
	# The engines' bigger tank comes in a message of its own, after the upgrade's.
	await _until(func() -> bool: return _engines.state.cells == 2, "the engines to have two cells")
	_check(_funds.funds == 0 and _engines.state.cells == 2 and _engines.state.fuel == 40.0, "with the fuel cell: %d cr, %s" % [_funds.funds, _engines.describe()])
	_key("move_left")
	await _until(func() -> bool: return _terminal.goods_showing().id == "gas", "the gas")
	await _shows("Free")
	await _hold()
	await _until(func() -> bool: return _engines.state.fuel == 80.0, "a full tank")
	_tell("filled")
	await _seen()
	await _last()


## Joins with everything bought, and isn't at the terminal.
func _late() -> void:
	await _seen()
	# The terminal's page is the last of these that a new peer is sent.
	await _until(func() -> bool: return _terminal.page == "shop", "the terminal's page")
	_check(_terminal.page == "shop" and _terminal.goods_showing().id == "gas", "the terminal: %s" % _terminal.describe())
	_terminal.request_buy("gas")
	await _last()


func _seen() -> void:
	await _until(func() -> bool: return _engines.thrust() == 3.0 and _engines.state.cells == 2 and _funds.funds == 499, "two thrusters, two cells and 499 cr")
	await _until(func() -> bool: return "cells 2" in _upgrades.describe_shown() and "running 1,2" in _engines.describe_shown(), "to see them in the engine room")
	_tell("saw both")


func _last() -> void:
	await _told("over")
	await _until(func() -> bool: return _ship.place == "berth" and _funds.funds == 0 and _engines.state.fuel == 80.0, "the last tow")
	_final()
	_tell("done")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")
	await process_frame
	_check(_funds.funds == 0 and _terminal.page == "map" and _engines.state.cells == 1 and _engines.state.bays[1].type == "", "after the session: %s, %s" % [_terminal.describe(), _engines.describe()])


func _final() -> void:
	print("FINAL %d cr, %s, %s, %s, %s" % [_funds.funds, _ship.describe(), _upgrades.describe(), _engines.describe(), _terminal.describe()])


# --- Paint ------------------------------------------------------------------------------

func _paint_host() -> void:
	var paint := get_first_node_in_group("hull_paint")
	_check(paint.on == "paint_bone" and paint.owned.is_empty(), "the ship starts in %s" % paint.describe())
	_check(_shop.goods().all(func(it: Resource) -> bool: return it.kind != "paint"), "paint for sale at Berth 9")
	_ship._send(PARKED, "", 0.0, 0.0, "yard", [])
	_give(150)
	_check(not _shop.host_buy("paint_olive") and _funds.funds == 150 and paint.on == "paint_bone", "olive for 150 cr: %d, %s" % [_funds.funds, paint.describe()])
	_tell("poor")
	await _told("refused")
	_check(_funds.funds == 150 and paint.owned.is_empty(), "the client bought what's too dear: %s" % paint.describe())
	_give(500)
	_tell("rich")
	await _told("painted")
	_check(_funds.funds == 300 and paint.on == "paint_bone" and paint.owned == ["paint_olive"], "after olive and back: %d cr, %s" % [_funds.funds, paint.describe()])
	_check(_shop.host_buy("paint_teal") and not _shop.host_buy("paint_teal") and _funds.funds == 50, "teal: %d cr, %s" % [_funds.funds, paint.describe()])
	print("CHECK start the late joiner")
	await _until(func() -> bool: return _player._bot_all_told("done", 2), "both to finish")
	_painted("paint_teal")


func _paint_client() -> void:
	var paint := get_first_node_in_group("hull_paint")
	await _told("poor")
	await _step_up()
	_key("move_back")
	await _until(func() -> bool: return _terminal.page == "list", "the list")
	_key("move_back")
	await _pick("paint_olive")
	await _shows("Paint: Olive and bone")
	await _shows("No sale: it costs 200 cr and the crew has 150")
	await _hold()
	await _seconds(0.7)
	_tell("refused")
	await _told("rich")
	await _until(func() -> bool: return _funds.funds == 500, "the money")
	await _shows("Hold E to buy")
	await _hold()
	await _until(func() -> bool: return paint.on == "paint_olive", "olive on the ship")
	await _shows("No sale: it's on the ship")
	_painted("paint_olive")
	await _pick("paint_bone")
	await _shows("Hold E to paint the ship")
	await _hold()
	await _until(func() -> bool: return paint.on == "paint_bone", "the first paint back")
	_painted("paint_bone")
	_tell("painted")
	await _until(func() -> bool: return paint.on == "paint_teal" and _funds.funds == 50, "the host's teal")
	_painted("paint_teal")
	_tell("done")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")


func _paint_late() -> void:
	var paint := get_first_node_in_group("hull_paint")
	await _until(func() -> bool: return paint.on == "paint_teal", "the paint")
	_check(paint.owned == ["paint_olive", "paint_teal"], "a late joiner has %s" % paint.describe())
	_painted("paint_teal")
	_tell("done")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")


## Turns the terminal's pages of goods until this one is picked.
func _pick(id: String, way := "move_right") -> void:
	for i in 20:
		if _terminal.goods_showing() and _terminal.goods_showing().id == id:
			return
		var before: String = _terminal.picked
		_key(way)
		# The next press would go past it if this one is still on its way.
		await _until(func() -> bool: return _terminal.picked != before, "the next thing in the shop")
		await _seconds(0.1)
	_check(false, "%s isn't in the shop" % id)


## The hull is in this paint.
func _painted(id: String) -> void:
	var hull: Node = get_first_node_in_group("v2_hulls")
	var want: Color = load("res://assets/shop/%s.tres" % id).colors.get("skin", hull.BONE_AND_OXIDE.skin)
	_check(hull.paint.skin == want and hull.get_node("Mesh").mesh.get_surface_count() > 0, "the hull isn't in %s" % id)


# --- Many voyages -----------------------------------------------------------------------

## Whatever a crew buys, however little it has, and wherever it goes, it can always go on:
## there's a job it can fly on its thriftiest thruster, or a tow. A crew with nothing left
## always has a gentle job on offer.
func _soak() -> void:
	seed(154)
	var tows := 0
	var bought := {}
	var been := {}
	var lowest := 999999
	_player._bot_teleport(_at_lever())
	await _seconds(0.2)
	for i in 4:
		_player._bot_named("FuelHose%d" % (i + 1)).host_secure(_player._bot_named("FuelHose%d" % (i + 1)).reel())
	for voyage in VOYAGES:
		if voyage % VOYAGES_A_SHIP == 0:
			_upgrades.host_restore({"upgrades": []})
			_engines.host_restore({"thrusters": ["scrap", "", "", ""], "fuel": 40.0})
			_ship._send(PARKED, "", 0.0, 0.0, "berth", [])
			_board.host_start()
			_give(0)
		# Anything there's money for, in any order, and sometimes the rest is gone too.
		for i in randi() % 5:
			var goods: Array = _shop.goods().filter(func(it: Resource) -> bool: return it.kind != "paint")
			if goods:
				var id: String = goods.pick_random().id
				var before: int = _funds.funds
				var why: String = _shop.problem(id)
				_check(_shop.host_buy(id) == (why == ""), "buying %s: %s" % [id, why])
				if _funds.funds != before or why == "":
					bought[id] = bought.get(id, 0) + 1
		# Paint, where the ship can be painted, takes money too.
		var paints: Array = _shop.goods().filter(func(it: Resource) -> bool: return it.kind == "paint")
		if paints and randi() % 16 == 0:
			_shop.host_buy(paints.pick_random().id)
		if randi() % 3 == 0:
			_give(randi() % 60)
		been[_ship.place] = true
		if _funds.funds < 60:
			_check(_board.offers().any(func(def: Resource) -> bool: return def.is_gentle()), "no gentle job for a broke crew: %s" % _board.describe())
		# A crew that isn't towed can take a job on its thriftiest thruster.
		await _run_bays([_thriftiest()])
		if _ship.needs_tow():
			tows += _tow()
			await _run_bays([_thriftiest()])
		_check(not _ship.needs_tow(), "it still needs a tow: %s" % _state())
		var can: Array = _board.offers().filter(func(def: Resource) -> bool: return _board.check(def).reach in [0, 1])
		if can.is_empty():
			_check(false, "stuck: %s" % _state())
			return
		if _funds.funds < 60 and _ship.MAP.has_fuel(_ship.place):
			_check(can.any(func(def: Resource) -> bool: return def.is_gentle()), "no gentle job a broke crew can fly: %s" % _state())
		var def: Resource = can.pick_random()
		# A tow back to where a trip began keeps the course, so start a new one.
		get_first_node_in_group("star_chart")._send(PackedStringArray([_ship.place]))
		_board.host_take(def.id)
		var from: String = _ship.place
		for place: String in _board.check(def).route.slice(1):
			_chart_add(place)
		# On the thriftiest, or on whatever, which may run dry on the way.
		if randi() % 2:
			await _run_bays(range(4).filter(func(bay: int) -> bool: return _engines.has_thruster(bay)))
		if _ship.leave_problem() != "":
			await _run_bays([_thriftiest()])
		_ship.request_leave()
		_check(_ship.is_travelling(), "couldn't leave for %s: %s, %s" % [def.id, _ship.leave_problem(), _state()])
		if randi() % 4 == 0:  # Something leaks.
			_engines.state.fuel *= randf()
			await _run_bays(range(4).filter(func(bay: int) -> bool: return _engines.has_thruster(bay)))
		while _ship.is_travelling() and not _ship.needs_tow():
			await physics_frame
		if _ship.is_travelling():
			tows += _tow()
			if _ship.phase == PARKED:
				_check(_board.state.taken == def.id, "the tow lost the job")
				_board.host_give_up()
				continue
		_check(_ship.host_dock() and _funds.host_pay_out(def.id), "no pay for %s from %s: %s" % [def.id, from, _state()])
		lowest = mini(lowest, _funds.funds)
		_check(_funds.funds >= 0, "%d cr" % _funds.funds)
	_check(tows > 10 and bought.size() == 6 and been.size() >= 7, "too little happened: %d tows, bought %s, been to %s" % [tows, bought, been.keys()])
	print("CHECK %d voyages, %d tows, bought %s, been to %s" % [VOYAGES, tows, bought, ", ".join(been.keys())])


func _state() -> String:
	return "%d cr, %s, %s, %s" % [_funds.funds, _ship.describe(), _engines.describe(), _board.describe()]


func _tow() -> int:
	var price: int = _ship.tow_price()
	var before: int = _funds.funds
	_ship.request_tow()
	_check(_ship.MAP.has_fuel(_ship.place) and _engines.state.fuel == _engines.capacity() and _funds.funds == before - price, "after a tow for %d cr: %s" % [price, _state()])
	return 1


func _thriftiest() -> int:
	var best := -1
	for bay in 4:
		if _engines.has_thruster(bay) and (best < 0 or _engines._gas_for([bay]) < _engines._gas_for([best])):
			best = bay
	return best


## Plugs hoses in so that only these bays run.
func _run_bays(bays: Array) -> void:
	for i in 4:
		var hose: Node = _player._bot_named("FuelHose%d" % (i + 1))
		var port: Node = root.find_child("ThrusterPort%d" % (i + 1), true, false)
		if i in bays and port.host_occupant() == null:
			hose.host_secure(port)
		elif not i in bays and port.host_occupant() != null:
			hose.host_secure(hose.reel())
	var right := func() -> bool: return range(4).all(func(bay: int) -> bool: return _engines.state.bays[bay].on == (bay in bays))
	await _until(right, "only %s to run" % [bays])


# --- What they do ------------------------------------------------------------------------

func _chart_add(place: String) -> bool:
	return get_first_node_in_group("star_chart").host_add(place)


func _give(funds: int) -> void:
	_check(_funds.host_restore({"funds": funds}), "can't have %d cr" % funds)


## Everything the crew bought, as it would be in a file, and back.
func _save() -> Array:
	return JSON.parse_string(JSON.stringify([_funds.saved_state(), _upgrades.saved_state(), _engines.saved_state()]))


func _restore(saved: Array) -> void:
	_check(_funds.host_restore(saved[0]) and _upgrades.host_restore(saved[1]) and _engines.host_restore(saved[2]), "can't restore %s" % [saved])


## Host: takes a job and flies it, until the ship has docked.
func _fly(id: String, way: Array, on_the_way: Callable) -> void:
	_check(_board.host_take(id), "can't take %s: %s" % [id, _board.describe()])
	for place: String in way:
		_check(_chart_add(place), "no course to %s" % place)
	_player._bot_teleport(_at_lever())
	await _seconds(0.2)
	_ship.request_leave()
	_check(_ship.is_travelling(), "the ship won't leave: %s" % _ship.leave_problem())
	await on_the_way.call()
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")


func _step_up() -> void:
	await _aim(_by(_terminal, 0.0, 1.65), _terminal)
	await _until(_terminal.can_interact, "a free terminal")
	await _tap()
	await _until(func() -> bool: return _player.using_terminal() != null, "its turn at the terminal")


## Holds E for long enough to pull the terminal's lever.
func _hold() -> void:
	_e(true)
	await _seconds(0.6)
	_e(false)


func _key(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


func _aim(from: Vector3, target: Node3D) -> void:
	_player._bot_look_from(from, target)
	await _until(func() -> bool: return _stands() and _player.interact_target() == target, "to aim at %s" % target.name)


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
