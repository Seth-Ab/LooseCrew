extends SceneTree
## The players of tools/save_test.sh: PLAY is "voyage", "used", "raced", "paint", "bay", "old" or
## "files", SESSION counts the times its host has started, and ROLE is "host", "client" or "late". The game
## hosts by itself, from its flags, because only that opens a save. What other tests cover is
## done by the host's code, without keys.
##
## Places come from the ship, so every play runs aboard either one (--world). "old" loads a
## save that was made with the first Jerry-Rig, ORIGINAL, from tools/saves/.
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 40.0
const PARKED := 0
const TRAVELLING := 1
const ARRIVED := 2
const DOCKED := 3
const HELD := 1
const SECURED := 2
## Files: how many saves with something wrong in them.
const BAD_STATES := 150

var _role := OS.get_environment("ROLE")
var _play := OS.get_environment("PLAY")
var _session := OS.get_environment("SESSION").to_int()
var _port := OS.get_environment("PORT").to_int()
var _path := OS.get_environment("SAVE")
var _failures := 0
var _saves: GDScript
var _player: Node3D
var _ship: Node
var _board: Node
var _funds: Node
var _terminal: Node
var _shop: Node
var _engines: Node
var _upgrades: Node
var _chart: Node
var _events: Node


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while get_first_node_in_group("crew_funds") == null:
		await process_frame
	await process_frame
	_saves = load("res://scripts/systems/save_game.gd")
	_ship = get_first_node_in_group("ship_state")
	_board = get_first_node_in_group("contract_board")
	_funds = get_first_node_in_group("crew_funds")
	_terminal = get_first_node_in_group("contract_terminal")
	_shop = get_first_node_in_group("shop")
	_engines = get_first_node_in_group("engine_system")
	_upgrades = get_first_node_in_group("ship_upgrades")
	_chart = get_first_node_in_group("star_chart")
	_events = get_first_node_in_group("contract_events")
	if _play == "files":
		await _files()
		_finish()
		return
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	if _role != "host":
		await _guest()
	else:
		await call("_%s_%d" % [_play.get_slice("-", 0), _session])
	_finish()


func _finish() -> void:
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


## A client or a late joiner: says what it sees once the host does, and stays to the end.
func _guest() -> void:
	await _told("look")
	await _seconds(0.7)
	if _play == "paint":
		_check_hull("paint_olive")
	if _play == "bay":
		_check(_in_bay(_crate()) and _in_bay(_customers()), "the cargo is at %s and %s" % [_crate().global_position, _customers().global_position])
	_say("SEES")
	_tell("looked")
	await _until(func() -> bool: return not root.get_node("Network").is_in_session(), "the host to quit")


# --- Paint, aboard the Jerry-Rig v2 ---------------------------------------------------------

func _paint_1() -> void:
	var paint := get_first_node_in_group("hull_paint")
	_ship._send(PARKED, "", 0.0, 0.0, "yard", [])
	_check(_funds.host_restore({"funds": 400}), "can't have 400 cr")
	_check(_shop.host_buy("paint_olive") and _funds.funds == 200, "no olive: %s" % paint.describe())
	_check(not _shop.host_buy("paint_navy") and _shop.problem("paint_navy") == "it costs 300 cr and the crew has 200", "navy: %s" % _shop.problem("paint_navy"))
	_check(_shop.host_buy("paint_slate") and _funds.funds == 0, "no slate: %s" % paint.describe())
	_check(_shop.host_buy("paint_bone") and _shop.host_buy("paint_olive") and _funds.funds == 0, "switching isn't free: %d cr" % _funds.funds)
	_check_hull("paint_olive")
	await _seconds(0.2)
	_check(_on_file().paint == {"owned": ["paint_olive", "paint_slate"], "on": "paint_olive"}, "saved %s" % [_on_file().paint])
	_say("SAVED")


func _paint_2() -> void:
	var paint := get_first_node_in_group("hull_paint")
	_say("RESUMED")
	_check(paint.owned == ["paint_olive", "paint_slate"] and paint.on == "paint_olive", "resumed %s" % paint.describe())
	_check_hull("paint_olive")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the client")
	_say("SEES")
	_tell("look")
	await _told("looked")
	# A file may hold anything, or nothing about paint.
	paint.host_restore({"owned": ["nonsense", 5, "paint_olive", "gas"], "on": "paint_teal"})
	_check(paint.owned == ["paint_olive"] and paint.on == "paint_bone", "restored %s" % paint.describe())
	paint.host_restore({"owned": "all", "on": 2.0})
	_check(paint.owned.is_empty() and paint.on == "paint_bone", "restored %s" % paint.describe())
	_check(_shop.host_buy("paint_olive") == false, "paint for no money")
	paint.host_restore({"owned": ["paint_olive", "paint_slate"], "on": "paint_olive"})


func _check_hull(id: String) -> void:
	var hull: Node = get_first_node_in_group("v2_hulls")
	_check(hull.paint.skin == load("res://assets/shop/%s.tres" % id).colors.skin, "the hull isn't in %s" % id)


# --- A voyage, an upgrade and quitting on the way ------------------------------------------

func _voyage_1() -> void:
	_check(_ship.place == "berth" and _funds.funds == 0, "a new crew starts with %s" % _state())
	await _fly("recycler", ["lantern", "depot"])
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	_check(_on_file().ship.phase == "arrived" and _on_file().funds.funds == 0, "saved on arriving: %s" % [_on_file().ship])
	_docket().host_secure(_terminal.slot)
	await _until(func() -> bool: return _docket() == null, "the terminal to keep the docket")
	_check(_on_file().ship.phase == "parked" and _on_file().funds.funds == 400.0, "saved with the pay: %s" % [_on_file().funds])
	# Things to find again: secured in other places than usual, half used, and out of place.
	_named("FuelHose1").host_secure(_socket("HoseReel1"))
	_named("FuelHose3").host_secure(_socket("ThrusterPort1"))
	_named("Cartridge1").host_secure(_socket("RinseCradle"))
	_named("Cartridge1").host_set_spent(true)
	for i in 3:
		_named("Cartridge1").host_rinse()
	_named("Cartridge2").host_secure(_socket("RecyclerSocket"))
	_named("AirTank2").host_drain(45.0)
	_player._bot_teleport(_player._bot_by_item(_named("AirTank3")))
	await _seconds(0.3)
	_named("AirTank3").request_pickup()
	_named("AirTank3").request_wear()
	_named("GrapplingHook1").host_place(Transform3D(Basis.IDENTITY, Vector3(0, 1, 0)))
	_check(_shop.host_buy("fuel_cell_2"), "no fuel cell")
	await _seconds(0.2)
	_check(_on_file().upgrades.upgrades == ["fuel_cell_2"] and _on_file().funds.funds == 0.0, "saved with the purchase: %s" % [_on_file().upgrades])
	_say("SAVED")
	var before := FileAccess.get_sha256(_path)
	await _fly("soup", ["berth", "relay"], false)
	await _until(func() -> bool: return _ship.covered_now() > 2.0, "2 parsecs")
	_check(_engines.state.fuel < 40.0 and FileAccess.get_sha256(_path) == before, "something was saved on the way")


## Everybody finds the ship as it was at the last stop, and flies the next job.
func _voyage_2() -> void:
	_say("RESUMED")
	_check(_ship.phase == PARKED and _ship.place == "depot" and _board.state.taken == "", "resumed: %s" % _state())
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the client")
	print("CHECK start the late joiner")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 3, "the late joiner")
	await _seconds(0.5)
	for name: String in ["GrapplingHook1", "AirTank3"]:
		_check(_at_start(_named(name)), "%s is at %s, not where it starts" % [name, _named(name).global_position])
	_say("SEES")
	_tell("look")
	await _until(func() -> bool: return _player._bot_all_told("looked", 2), "both to look")
	_check(_shop.host_buy("gas"), "no gas: %s" % _shop.problem("gas"))
	await _fly("soup", ["berth", "relay"])
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	_say("SAVED")


## It was docked. The docket is still on the clip, and pays once.
func _voyage_3() -> void:
	_say("RESUMED")
	_check(_ship.phase == DOCKED and _docket() != null and _docket().is_clipped(), "resumed: %s" % _state())
	_docket().host_secure(_terminal.slot)
	_check(_funds.funds == 250 and _ship.phase == PARKED and _board.state.taken == "", "the pay: %s" % _state())
	# A docket that isn't clipped yet, and a course.
	await _until(func() -> bool: return _docket() == null, "the terminal to keep the docket")
	_terminal.printing.emit(_board.state.offers[0], _terminal.slot)
	_check(_chart.host_add("berth"), "no course")
	_say("SAVED")


## The printed docket is in the slot again. Clipped, it takes the job.
func _voyage_4() -> void:
	_say("RESUMED")
	_check(_docket() != null and _docket().net_socket == "DocketSlot" and _board.state.taken == "", "resumed: %s" % _state())
	_docket().host_secure(_socket("DocketClip"))
	_check(_board.state.taken == _docket().contract_id, "the docket takes no job")
	_say("SAVED")


func _voyage_5() -> void:
	_say("RESUMED")
	_check(_docket() != null and _docket().is_clipped() and _board.state.taken == _docket().contract_id, "resumed: %s" % _state())
	_docket().host_drop()
	_check(_board.state.taken == "", "the job can't be given up")


# --- The first contract, with its script -----------------------------------------------------

func _used_1() -> void:
	await _fly_to_failure()
	_crate()._apply_open.rpc(1)
	_named("Cartridge1").host_place(_out_of_the_way())
	_customers().host_secure(_socket("RecyclerSocket"))
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	_check(_events.running.ending == "used", "it ended %s" % _events.running.ending)
	_check(_customers().net_socket == "RecyclerSocket", "the customer's cartridge is %s" % _customers().describe())


func _used_2() -> void:
	_check(_ship.phase == DOCKED and _events.running.ending == "used", "resumed: %s" % _state())
	_check(_crate().detail() == "empty" and _customers().net_socket == "RecyclerSocket", "the cargo: %s, %s" % [_crate().describe(), _customers().describe()])
	await _seconds(0.7)
	_check(_shelf().size() == 2, "on the shelf: %s" % [_shelf()])
	_docket().host_secure(_terminal.slot)
	_check(_funds.funds == 200 and _crate() == null and _customers() == null, "the pay: %s" % _state())
	await _seconds(0.2)
	_check(_cartridges().size() == 3, "%d cartridges" % _cartridges().size())


## The cartridge they paid for stays aboard, session after session.
func _used_3() -> void:
	_check(_cartridges().size() == 3 and _customers() == null and _crate() == null, "resumed: %s" % _state())
	_check(not _recycler().is_failed(), "the recycler is down")
	var fitted: Node = _socket("RecyclerSocket").host_occupant()
	fitted.host_place(_out_of_the_way())
	_named("Cartridge1").host_secure(_socket("RecyclerSocket"))
	await _guests_look()


func _used_4() -> void:
	await _seconds(0.7)
	_check(_cartridges().size() == 3 and _shelf().size() == 2, "on the shelf: %s of %d" % [_shelf(), _cartridges().size()])


## The game dies as soon as the ship has arrived.
func _raced_1() -> void:
	await _fly_to_failure()
	await _until(func() -> bool: return _ship.phase == ARRIVED, "the ship to arrive")
	await _seconds(0.1)
	print("PASS: dies")
	OS.kill(OS.get_process_id())
	await _seconds(10.0)


## It docks after all, the depot does its service, and the crew gets its full pay.
func _raced_2() -> void:
	_check(_ship.phase == ARRIVED and _recycler() != null, "resumed: %s" % _state())
	await physics_frame
	await physics_frame
	_check(_recycler().is_failed() and _crate().sealed and _customers().net_socket == "CrateSocket", "the alarm and the cargo: %s, %s" % [_crate().describe(), _customers().describe()])
	await _until(func() -> bool: return _ship.phase == DOCKED, "the ship to dock")
	_check(_events.running.ending == "raced", "it ended %s" % _events.running.ending)
	await _until(func() -> bool: return not _recycler().is_failed(), "air at the dock")
	await _guests_look()
	_docket().host_secure(_terminal.slot)
	_check(_funds.funds == 400 and _crate() == null, "the pay: %s" % _state())
	_check(_events.running == null, "its script still runs")


# --- The crate in the loading bay, aboard the Jerry-Rig v2 -----------------------------------

func _bay_1() -> void:
	_terminal.printing.emit("recycler", _terminal.slot)
	_docket().host_secure(_socket("DocketClip"))
	_check(_chart.host_add("depot"), "no course")
	_check(_in_bay(_crate()), "the crate starts at %s" % _crate().global_position)
	_crate().host_place(Transform3D(Basis.IDENTITY, Vector3(4.0, -6.1, 6.0)))
	await _seconds(0.3)
	_say("SAVED")


## Still in the bay, for a client too, and the ship waits for it. Then it's brought aboard.
func _bay_2() -> void:
	_say("RESUMED")
	_check(_on_file().events.get("in_bay") == true, "saved %s" % [_on_file().events])
	_check(_in_bay(_crate()) and _crate().global_position.distance_to(get_first_node_in_group("cargo_bay_spot").global_position) < 0.5, "resumed at %s" % _crate().global_position)
	_check(_customers().net_socket == "CrateSocket" and _crate().sealed, "the cargo: %s, %s" % [_crate().describe(), _customers().describe()])
	_check("cargo" in _ship.leave_problem(), "the ship leaves without it: %s" % _ship.leave_problem())
	await _guests_look()
	_crate().host_place(Transform3D(Basis.IDENTITY, Vector3(-2.8, 0.4, 4.2)))
	await _seconds(0.3)
	_say("SAVED")


## Aboard, so nothing keeps the ship. Then somebody opens it and throws it back down, empty.
func _bay_3() -> void:
	_say("RESUMED")
	_check(not _on_file().events.has("in_bay"), "saved %s" % [_on_file().events])
	_check(_crate().global_position.distance_to(_main().get_node("World/CargoSpot").global_position) < 0.6, "resumed at %s" % _crate().global_position)
	_check(_ship.leave_problem() == "", "the ship doesn't leave: %s" % _ship.leave_problem())
	_crate()._apply_open.rpc(1)
	_customers().host_place(_out_of_the_way())
	_crate().host_place(Transform3D(Basis.IDENTITY, Vector3(4.0, -6.1, 6.0)))
	await _seconds(0.3)


## What was loose is back in its crate, down there. It can be given up and taken again.
func _bay_4() -> void:
	_check(_in_bay(_crate()) and _crate().detail() == "open" and _customers().net_socket == "CrateSocket", "the cargo: %s, %s" % [_crate().describe(), _customers().describe()])
	_docket().host_drop()
	_check(_crate() == null and _customers() == null and _ship.leave_problem() == "no docket on the clip", "given up: %s" % _ship.leave_problem())
	_docket().host_secure(_socket("DocketClip"))
	_check(_in_bay(_crate()) and _crate().sealed, "taken again: %s" % _crate().describe())


func _in_bay(item: Node) -> bool:
	return item.global_position.y < -5.5 and item.global_position.y > -6.4


func _fly_to_failure() -> void:
	await _fly("recycler", ["depot"], false)
	await _until(func() -> bool: return _recycler().is_failed(), "the recycler to fail")


## With a client that has joined, which must see what the host does.
func _guests_look() -> void:
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the client")
	await _seconds(0.5)
	_say("SEES")
	_tell("look")
	await _until(func() -> bool: return _player._bot_all_told("looked", 1), "the client to look")


# --- Saves made with the first Jerry-Rig ------------------------------------------------------

## The host has resumed it. Everything in the file is aboard, a client and a late joiner see
## the same, and what's saved now is the new version with the same in it.
func _old_1() -> void:
	var was: Dictionary = _saves.read(OS.get_environment("ORIGINAL")).state
	_check(not was.is_empty(), "no original")
	for part: Array in [["funds", _funds], ["ship", _ship], ["upgrades", _upgrades], ["engines", _engines],
			["board", _board], ["events", _events], ["chart", _chart]]:
		var now: Variant = _as_filed(part[1].saved_state())
		_check(now == was[part[0]], "%s is %s, was %s" % [part[0], now, was[part[0]]])
	_check(_as_filed(_engines.saved_levers()) == was.levers, "levers %s, were %s" % [_engines.saved_levers(), was.levers])
	var docket := _docket()
	_check((docket == null) == (was.docket == "") or was.board.taken != "", "the docket: %s" % [docket])
	if was.board.taken != "":
		_check(docket != null and docket.contract_id == was.board.taken and docket.is_clipped(), "the job's docket: %s" % [docket])
	elif was.docket != "":
		_check(docket != null and docket.contract_id == was.docket and docket.net_socket == "DocketSlot", "the printed docket: %s" % [docket])
	await _seconds(1.0)  # Whatever is loose settles.
	var items := get_nodes_in_group("items").filter(func(item: Node) -> bool: return item.item_type != &"docket")
	for saved: Dictionary in was.items:
		var item: Node = null
		for each: Node in items:
			if String(each.name) == saved.name or each.item_type == &"crate" and saved.type == "crate" \
					or each.item_type == &"recycler_cartridge" and each.customers and saved.get("customers", false):
				item = each
		if item == null and saved.type == "recycler_cartridge":
			# One that was paid for has a new name. It's whichever is left over.
			var names: Array = was.items.map(func(one: Dictionary) -> String: return one.name)
			for each: Node in items:
				if each.item_type == &"recycler_cartridge" and not each.customers and not String(each.name) in names:
					item = each
		_check(item != null, "%s is gone" % saved.name)
		if item == null:
			continue
		var more: Dictionary = saved.duplicate()
		for key: String in ["name", "type", "socket"]:
			more.erase(key)
		_check(_as_filed(item.saved_state()) == more, "%s is %s, was %s" % [saved.name, item.saved_state(), more])
		if saved.has("socket"):
			_check(item.net_state == SECURED and item.net_socket == saved.socket, "%s is %s, was in %s" % [saved.name, item.describe(), saved.socket])
		else:
			var home: bool = _at_start(item) or _in_a_rack(item) or _on_a_spot(item) or item.item_type == &"crate" \
					and item.global_position.distance_to(root.get_node("Main/World/CargoSpot").global_position) < 0.6
			_check(home, "%s was loose and is at %s" % [saved.name, item.global_position])
	for item: Node in items:
		_check(item.net_state == SECURED or _is_aboard(item), "%s is outside the ship, at %s" % [item.name, item.global_position])
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 2, "the client")
	print("CHECK start the late joiner")
	await _until(func() -> bool: return get_nodes_in_group("players").size() == 3, "the late joiner")
	await _seconds(0.7)
	_say("SEES")
	_tell("look")
	await _until(func() -> bool: return _player._bot_all_told("looked", 2), "both to look")
	root.get_node("Network").leave()
	await process_frame
	var file := FileAccess.get_file_as_string(_path)
	_check('"version":2' in file.get_slice("\n", 0), "saved as %s" % file.get_slice("\n", 0))
	var after := _on_file()
	_check(after.funds == was.funds and after.upgrades == was.upgrades and after.engines == was.engines \
			and after.ship.place == was.ship.place, "saved again as %s, %s, %s" % [after.funds, after.upgrades, after.engines])


## A state as it comes out of a file: numbers are floats.
func _as_filed(state: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(state, "", true, true))


func _is_aboard(item: Node) -> bool:
	if get_first_node_in_group("hull_paint") == null:
		return item.global_position.y > -0.3 and item.global_position.y < 7.0
	var layout: GDScript = load("res://scripts/ship/v2/v2_layout.gd")
	return layout.room_of(item.global_position) != ""


# --- Files -------------------------------------------------------------------------------------

func _files() -> void:
	var net: Node = root.get_node("Network")
	# This run's flags give it a file, but a test that hosts by itself gets nothing.
	net.host(_port)
	_check(not _main().get_node("SaveGame").active, "Network.host() uses a save")
	net.leave()
	await process_frame
	_check(not FileAccess.file_exists(_path), "Network.host() saved something")

	# A new crew. Nothing is saved before there's something to save, and then on leaving.
	_host_again()
	_check(net.is_in_session() and not FileAccess.file_exists(_path), "a new crew has a file")
	_funds._apply_funds.rpc(300)
	net.leave()
	await process_frame
	_check(_on_file().funds.funds == 300.0 and _on_file().crew.size() == 1, "leaving didn't save")
	_check(_on_file().crew[0].owned == [] and _on_file().crew[0].placed == [], "the crew's lists aren't there")
	_check(_funds.funds == 0, "the session didn't end")

	# A tow counts as an arrival.
	_host_again()
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	_check(_funds.funds == 300, "in the same game: %s" % _state())
	_ship._send(PARKED, "", 0.0, 0.0, "relay", [])
	_engines.host_burn(1000.0)
	_player._bot_teleport(_at_lever())
	_ship.request_tow()
	_check(_ship.place == "berth", "no tow: %s" % _state())
	await process_frame
	await process_frame
	_check(_on_file().ship.place == "berth" and _on_file().funds.funds == float(_funds.funds) and _funds.funds < 300, "the tow wasn't saved")
	net.leave()
	await process_frame

	# Files that aren't a whole save.
	var good := FileAccess.get_file_as_bytes(_path)
	var line := good.find(10)
	var bad: Array[PackedByteArray] = [PackedByteArray(), good.slice(0, good.size() - 1), "{}\n{}".to_utf8_buffer(), "\n".to_utf8_buffer(),
		"hello".to_utf8_buffer(), PackedByteArray([255, 0, 200, 10, 1]), good + PackedByteArray([32]), good.slice(line + 1)]
	for i in 12:
		bad.append(good.slice(0, good.size() * i / 12))
		var changed := good.duplicate()
		var at := line + 1 + (good.size() - line - 2) * i / 12
		changed[at] = changed[at] ^ 1
		bad.append(changed)
	bad.append(good.slice(1))
	for bytes in bad:
		await _refused(bytes, "damaged")
	var text := good.get_string_from_utf8()
	_check('"version":2' in text, "no version in the file")
	await _refused(text.replace('"version":2', '"version":3').to_utf8_buffer(), "newer version")
	await _refused('{"version":7,"other":true}\nwhatever'.to_utf8_buffer(), "newer version")

	# The game stopped while saving: before the new one was whole, and before it took the
	# old one's place.
	_put(_path, good)
	_put(_path + ".new", good.slice(0, 50))
	_check(_saves.read(_path).problem == "", "a cut-off new file spoils the old one")
	_host_again()
	_check(_funds.funds == int(_on_file().funds.funds), "it didn't resume the old one")
	net.leave()
	await process_frame
	good = FileAccess.get_file_as_bytes(_path)
	DirAccess.rename_absolute(_path, _path + ".new")
	_host_again()
	_check(_saves.read(_path).problem == "" and _funds.funds > 0, "it didn't finish the last save: %s" % _state())
	net.leave()
	await process_frame
	DirAccess.remove_absolute(_path)
	_put(_path + ".new", good.slice(0, 50))
	_host_again()
	_check(net.is_in_session() and _funds.funds == 0, "the first save of all was cut off, and now nothing starts")
	net.leave()
	await process_frame

	# Where it can't write, the game goes on.
	DirAccess.make_dir_absolute(_path + "2.new")
	_check(_saves.write(_path + "2", {}) != OK, "it saved over a folder")

	await _unknown_things(good)


## A file from another version of the game, or with anything at all in it, but whole.
func _unknown_things(good: PackedByteArray) -> void:
	var net: Node = root.get_node("Network")
	_put(_path, good)
	var state: Dictionary = _on_file()
	state.ship.place = "atlantis"
	state.upgrades.upgrades = ["winch", "warp_drive", 3]
	state.engines.thrusters = ["scrap", "warp", "standard", ""]
	state.engines.fuel = 20.5
	state.board = {"offers": ["goats", "no_such_job"], "showing": "no_such_job", "taken": "no_such_job"}
	state.items.append({"name": "Cannon1", "type": "cannon", "socket": "CannonSocket"})
	state.items[0].socket = "NoSuchSocket"
	_saves.write(_path, state)
	_host_again()
	_check(_ship.place == "berth" and _upgrades.describe() == "winch" and _engines.state.fuel == 20.5 \
		and _engines.state.bays[1].type == "" and _engines.state.bays[2].type == "standard", "unknown things: %s" % _state())
	_check(_board.state.offers.size() == 2 and _board.state.offers[0] == "goats" and _board.contract(_board.state.offers[1]) != null \
		and _board.state.taken == "" and _board.showing() != null, "unknown contracts: %s" % _board.describe())
	net.leave()
	await process_frame

	# One thing wrong at a time, anywhere, in a save with a job and its cargo in it.
	_host_again()
	_board._send({"offers": ["recycler", "goats"], "showing": "recycler", "taken": "recycler"})
	_ship._send(ARRIVED, "recycler", 6.0, 0.0, "depot", ["berth", "depot"])
	_terminal.printing.emit("recycler", _socket("DocketClip"))
	_crate()._apply_open.rpc(1)
	net.leave()
	await process_frame
	state = _on_file()
	_check(state.events.has("part_used"), "the job's script isn't saved: %s" % [state.events])
	seed(156)
	var spots := _spots(state, [])
	var worked := 0
	for i in BAD_STATES:
		var broken: Dictionary = state.duplicate(true)
		var spot: Array = spots.pick_random()
		var inside: Variant = broken
		for key: Variant in spot.slice(0, -1):
			inside = inside[key]
		var junk: Variant = [null, "", "x", "berth", -1.0, 3.5, 1e300, true, [], [1.0, "x", null], {}, {"id": 4.0}].pick_random()
		inside[spot[-1]] = junk
		_saves.write(_path, broken)
		_host_again()
		if net.is_in_session() and _ship.place in _ship.MAP.places() and _board.showing() != null and _funds.funds >= 0 \
				and _engines.state.fuel <= _engines.capacity() and _engines.state.bays.any(func(bay: Dictionary) -> bool: return bay.type != "") \
				and get_nodes_in_group("items").size() >= 12 and (_board.state.taken == "" or _docket() != null and _docket().is_clipped()):
			worked += 1
		else:
			_check(false, "with %s at %s: %s" % [junk, spot, _state()])
		await process_frame
		net.leave()
		await process_frame
	print("CHECK %d broken saves of %d resumed" % [worked, BAD_STATES])


## Every place in a state where something can be wrong, as a list of keys.
func _spots(value: Variant, at: Array) -> Array:
	var found := [] if at.is_empty() else [at]
	if value is Dictionary or value is Array:
		for key: Variant in value if value is Dictionary else range(value.size()):
			found += _spots(value[key], at + [key])
	return found


## This file isn't resumed, the menu says why, and it's still the same afterwards.
func _refused(bytes: PackedByteArray, why: String) -> void:
	_put(_path, bytes)
	_host_again()
	var status: Label = _main().get_node("MainMenu").get_node("%Status")
	_check(not root.get_node("Network").is_in_session(), "it resumed %s" % [bytes.slice(0, 80).hex_encode()])
	_check(why in status.text, "the menu says '%s', not %s" % [status.text, why])
	await process_frame
	await process_frame
	_check(status.get_line_count() <= 2, "the menu needs %d lines for '%s'" % [status.get_line_count(), status.text])
	root.get_node("Network").leave()
	_check(FileAccess.get_file_as_bytes(_path) == bytes, "it overwrote a file it refused")


func _host_again() -> void:
	_main().host(_port)


func _put(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


# --- What there is ----------------------------------------------------------------------------

func _on_file() -> Dictionary:
	var got: Dictionary = _saves.read(_path)
	_check(got.problem == "", "the file is %s" % got.problem)
	return got.state


## Everything a save is for, in one line that's the same on every peer.
## `saving` says of an item outside any socket where the next session puts it: where it starts.
func _state(saving := false) -> String:
	var items := get_nodes_in_group("items").filter(func(item: Node) -> bool: return item.item_type != &"docket")
	items = items.map(func(item: Node) -> String:
		return "%s %s %s" % [item.name, item.socket_name() if item.state() == SECURED else _start_socket(item) if saving else "-", item.detail()])
	items.sort()
	return "%d cr; %s; %s; %s; offers %s taken %s; course %s; docket %s; %s" % [_funds.funds, _ship.describe(), _upgrades.describe(),
		_engines.describe(), ",".join(_board.state.offers), _board.state.taken, ">".join(_chart.course),
		"%s in %s" % [_docket().contract_id, _docket().socket_name()] if _docket() else "none", ", ".join(items)] \
		+ ("; paint %s" % get_first_node_in_group("hull_paint").describe() if get_first_node_in_group("hull_paint") else "")


func _start_socket(item: Node) -> String:
	var marker: Node = root.get_node_or_null("Main/World/ItemSpawns/%s" % item.name)
	return marker.get_meta("socket") if marker and marker.has_meta("socket") else "-"


func _say(word: String) -> void:
	print("%s %s" % [word, _state(word == "SAVED")])


func _main() -> Node:
	return root.get_node("Main")


func _named(item_name: String) -> Node:
	return _player._bot_named(item_name)


func _socket(socket_name: String) -> Node:
	for socket in get_nodes_in_group("sockets"):
		if socket.name == socket_name:
			return socket
	return null


func _docket() -> Node:
	return _first(func(item: Node) -> bool: return item.item_type == &"docket" and not item.is_queued_for_deletion())


func _crate() -> Node:
	return _first(func(item: Node) -> bool: return item.item_type == &"crate")


func _customers() -> Node:
	return _first(func(item: Node) -> bool: return item.item_type == &"recycler_cartridge" and item.customers)


func _first(fits: Callable) -> Node:
	var found := get_nodes_in_group("items").filter(fits)
	return found[0] if found else null


func _cartridges() -> Array:
	return get_nodes_in_group("items").filter(func(item: Node) -> bool: return item.item_type == &"recycler_cartridge")


## The names of the cartridges on the spares shelves: in a rack, or loose on a spare spot.
func _shelf() -> Array:
	return _cartridges().filter(func(item: Node) -> bool:
		return _in_a_rack(item) if item.net_state == SECURED else _on_a_spot(item)) \
		.map(func(item: Node) -> String: return "%s at %s" % [item.name, item.global_position])


func _in_a_rack(item: Node) -> bool:
	var socket := _socket(item.net_socket)
	return socket != null and socket.get_script().get_global_name() == &"SparesSocket"


func _on_a_spot(item: Node) -> bool:
	return root.get_node("Main/World/SpareSpots").get_children().any(
		func(spot: Node3D) -> bool: return item.global_position.distance_to(spot.global_position) < 0.5)


## Where a session puts an item when nothing has moved it: its marker, or its rack.
func _at_start(item: Node) -> bool:
	var marker: Node3D = root.get_node_or_null("Main/World/ItemSpawns/%s" % item.name)
	if marker == null:
		return false
	if marker.has_meta("socket"):
		return item.net_state == SECURED and item.net_socket == marker.get_meta("socket")
	return item.global_position.distance_to(marker.global_position) < 0.5


## Beside the flight lever, at the desk.
func _at_lever() -> Vector3:
	var console: Node3D = root.get_node("Main/World/BridgeConsole")
	var at := console.global_transform * Vector3(-0.4, 0.0, 0.85)
	return Vector3(at.x, console.global_position.y + 0.05, at.z)


## Somewhere with a floor that's nobody's place.
func _out_of_the_way() -> Transform3D:
	var spot: Node3D = root.get_node("Main/World/CargoSpot")
	return Transform3D(Basis.IDENTITY, spot.global_position + Vector3(-1.2, 1.0, 0))


func _recycler() -> Node:
	return get_first_node_in_group("ship_systems")


# --- Helpers --------------------------------------------------------------------------------

## Takes a job, plots a course and leaves. With `arrive`, waits for the end of the trip.
func _fly(job: String, places: Array, arrive := true) -> void:
	_terminal.printing.emit(job, _socket("DocketClip"))
	_docket().host_drop()
	_docket().host_secure(_socket("DocketClip"))
	for place: String in places:
		_check(_chart.host_add(place), "no leg to %s" % place)
	_player._bot_teleport(_at_lever())
	if _crate() and _in_bay(_crate()):  # tools/first_contract_test.sh loads it by hand.
		_ship.request_leave()
		_check(not _ship.is_travelling(), "the ship left without its cargo")
		_crate().host_place(root.get_node("Main/World/CargoSpot").global_transform)
	_ship.request_leave()
	_check(_ship.is_travelling(), "couldn't leave for %s: %s" % [job, _ship.leave_problem()])
	if arrive:
		await _until(func() -> bool: return _ship.has_arrived(), "the ship to arrive")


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
