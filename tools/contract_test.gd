extends SceneTree
## Checks the contract catalog, the star map, the random offers, the trip numbers and what the
## contract terminal's screen says aboard the ship in --world (the Jerry-Rig v2 without it),
## without a session. Run by contract_test.sh.

const PICKS := 500
const REACH := ["in range", "fuel stop", "too far", "no thrust", "here"]
## How far each place is from where a session starts.
const DISTANCES := {"depot": 6.0, "relay": 9.0, "beacon": 12.0, "yard": 20.0, "colony": 36.0, "survey": 60.0}
## Worked out by hand: engines, gas (-1 for full), thrusters shut off, then for each
## contract its reach, gas and minutes.
## Day one is a scrap thruster (3 gas per parsec, thrust 1) and 40 gas. Fitted is two
## heavy and two efficient ones (14.4 and 13) and 120 gas.
const TRIPS := [
	["day-one", -1.0, [], {"recycler": ["in range", 18.0, 12.0], "goats": ["in range", 27.0, 17.0],
		"beacon": ["in range", 36.0, 22.0], "inspector": ["fuel stop", 60.0, 35.0],
		"seeds": ["too far", 108.0, 44.0], "listening": ["too far", 180.0, 76.0]}],
	# By the depot, 22 parsecs. The 3 from there to Lantern Stop take the least, 4 minutes.
	["day-one", 18.0, [], {"recycler": ["in range", 18.0, 12.0], "goats": ["too far", 27.0, 17.0],
		"inspector": ["fuel stop", 66.0, 38.0]}],
	["day-one", -1.0, [0], {"recycler": ["no thrust", 0.0, INF], "inspector": ["no thrust", 0.0, INF]}],
	["day-one", 0.0, [], {"recycler": ["no thrust", 0.0, INF]}],
	["fitted", -1.0, [], {"recycler": ["in range", 86.4, 10.0], "goats": ["too far", 129.6, 12.0],
		"beacon": ["too far", 172.8, 14.0], "inspector": ["too far", 288.0, 23.0]}],
	["fitted", -1.0, [0, 1], {"recycler": ["in range", 14.4, 10.0], "seeds": ["in range", 86.4, 21.6667],
		"listening": ["fuel stop", 144.0, 37.6667]}],
]
## The same from other places: place, engines, gas, then for each contract its reach,
## parsecs, gas, minutes and where it must refuel.
const TRIPS_FROM := [
	["yard", "day-one", -1.0, {"inspector": ["here", 0.0, 0.0, 15.0, ""], "recycler": ["fuel stop", 16.0, 48.0, 23.0, "lantern"],
		"goats": ["fuel stop", 29.0, 87.0, 37.0, "lantern berth"], "seeds": ["too far", 16.0, 48.0, 24.0, ""],
		"listening": ["too far", 40.0, 120.0, 56.0, ""]}],
	["depot", "day-one", -1.0, {"recycler": ["here", 0.0, 0.0, 6.0, ""], "goats": ["fuel stop", 15.0, 45.0, 23.0, "berth"],
		"inspector": ["fuel stop", 16.0, 48.0, 32.0, "lantern"]}],
	["relay", "day-one", -1.0, {"beacon": ["in range", 5.0, 15.0, 15.0, ""], "recycler": ["fuel stop", 15.0, 45.0, 21.0, "berth"]}],
	# The rocky 6 parsecs to the depot are out of reach, and so is everything else.
	["berth", "day-one", 15.0, {"recycler": ["too far", 6.0, 18.0, 12.0, ""]}],
]
## On the way: engines, gas, route, parsecs covered, then what's left to fly in minutes,
## whether the gas gets there, and where a tow would go.
const ON_THE_WAY := [
	["day-one", 20.0, "berth relay", 3.0, 6.0, true, "berth"],
	["day-one", 14.0, "berth relay", 4.0, 5.0, false, "berth"],
	["day-one", 0.0, "berth beacon", 9.0, INF, false, "berth"],  # Beacon 12 has no fuel.
	["day-one", 4.0, "berth lantern yard", 6.0, 14.0, true, "lantern"],
	["day-one", 2.0, "berth lantern yard", 6.0, 14.0, false, "lantern"],
	["day-one", 0.0, "berth lantern yard", 3.0, INF, false, "berth"],
	["day-one", 0.0, "berth lantern yard", 14.0, INF, false, "yard"],
	["day-one", 0.0, "relay beacon", 2.0, INF, false, "berth"],
	["fitted", 60.0, "berth lantern yard", 3.5, 6.0, false, "berth"],  # Half of 4 minutes, and 4.
]
## Parked: engines, gas, place, offers, and whether the ship needs a tow.
const PARKED := [
	["day-one", 4.0, "beacon", ["recycler", "goats"], true],
	["day-one", 0.0, "relay", ["recycler"], true],
	["day-one", 16.0, "beacon", ["goats"], true],  # It reaches Old Relay, but no fuel.
	["day-one", 36.0, "beacon", ["recycler"], false],
	["day-one", 36.0, "beacon", ["beacon", "listening"], true],  # It reaches fuel, but no job.
	["day-one", 4.0, "berth", ["goats"], false],
	["fitted", 20.0, "beacon", ["recycler"], false],  # On one efficient thruster, not on all four.
	["fitted", 20.0, "survey", ["recycler"], true],
]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := "jerry_rig_v2"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="):
			world = arg.trim_prefix("--world=")
	var ship: Node3D = load("res://scenes/ship/%s.tscn" % world).instantiate()
	root.add_child(ship)
	await process_frame
	var board: Node = ship.get_node("ContractBoard")
	var engines: Node = ship.get_node("EngineSystem")
	_check_catalog(board)
	var ship_state: Node = ship.get_node("ShipState")
	_check_map(ship_state, board)
	_check_trips(board, engines)
	_check_trips_from(ship_state, board, engines)
	_check_on_the_way(ship_state, engines)
	_check_parked(ship_state, board, engines)
	_check_picks(board, engines)
	_check_here(ship_state, board, engines, ship.get_node("ContractTerminal"))
	await _check_screen(ship, board, engines)
	await _check_shop(ship, engines)
	await _check_dockets(ship, board)
	if _failures == 0:
		print("PASS: %d contracts load, %d trips match, %d picks each hold a gentle one in range, the map holds together, all their text fits the terminal's screen and their dockets" % [
			board.catalog().size(), TRIPS.reduce(func(sum: int, t: Array) -> int: return sum + t[3].size(), 0), PICKS])
	quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)


func _check_catalog(board: Node) -> void:
	var defs: Array = board.catalog()
	_check(defs.size() >= 10, "the catalog has %d contracts" % defs.size())
	var ids := {}
	for def in defs:
		for problem: String in def.problems():
			_check(false, "%s: %s" % [def.resource_path.get_file(), problem])
		_check(not ids.has(def.id), "two contracts have the id %s" % def.id)
		_check(def.resource_path.get_file() == def.id + ".tres", "%s has the id %s" % [def.resource_path, def.id])
		ids[def.id] = true
	# The check itself: a blank contract and each bad value are caught.
	var blank: Resource = defs[0].get_script().new()
	_check(blank.problems().size() == 13, "a blank contract has only these problems: %s" % ", ".join(blank.problems()))
	for bad: Array in [["id", " "], ["place", "nowhere"], ["pay", -2], ["actual_pay", 5], ["danger", 6],
			["awkwardness", 0], ["handling_minutes", 0.0]]:
		var def: Resource = board.contract("recycler").duplicate()
		def.set(bad[0], bad[1])
		_check(def.problems().size() == 1, "%s = %s isn't caught" % bad)


## The map is whole, every place is as far from the start as it should be, and there are
## two different ways to the depot. A broken map of each kind is caught.
func _check_map(ship_state: Node, board: Node) -> void:
	var map: Resource = ship_state.MAP
	for problem: String in map.problems():
		_check(false, "star_map.tres: " + problem)
	_check(ship_state.place == map.start and ship_state.route.is_empty(), "the ship isn't at the start")
	_check(DISTANCES.size() == board.contract("recycler").PLACES.size(), "not every place has a distance to check")
	for place: String in DISTANCES:
		var length: float = map.parsecs(map.routes(map.start, place)[0])
		_check(length == DISTANCES[place], "%s is %s parsecs from the start" % [place, length])
	for def in board.catalog():
		_check(board.check(def).parsecs == DISTANCES[def.place], "%s is %s parsecs off" % [def.id, board.check(def).parsecs])
	_check(not map.others.is_empty(), "there's no waypoint")
	var ways: Array = map.routes(map.start, "depot")
	_check(ways.size() >= 2 and map.parsecs(ways[0]) < map.parsecs(ways[1]) and map.has_rocks(ways[0]) and not map.has_rocks(ways[1]),
		"the ways to the depot aren't a short rocky one and a longer clear one: %s" % [ways])
	for bad: Array in [["start", "nowhere"], ["fuel", ["nowhere"]], ["fuel", []], ["others", {}],
			["lanes", map.lanes.slice(1) + [{"between": ["berth", "nowhere"], "parsecs": 1.0, "rocks": false}]],
			["lanes", map.lanes + [{"between": ["depot", "berth"], "parsecs": 1.0, "rocks": false}]],
			["lanes", map.lanes + [{"between": ["depot", "yard"], "parsecs": 0.0, "rocks": false}]],
			["lanes", map.lanes + [{"between": ["depot", "yard"], "parsecs": 1.0}]],
			["lanes", map.lanes.filter(func(lane: Dictionary) -> bool: return not "survey" in lane.between)]]:
		var broken: Resource = map.get_script().new()
		broken.start = bad[1] if bad[0] == "start" else map.start
		for field: String in ["others", "fuel", "lanes"]:
			broken.get(field).assign(bad[1] if bad[0] == field else map.get(field))
		_check(not broken.problems().is_empty(), "%s = %s isn't caught" % bad)


## Trips from other places than the start.
func _check_trips_from(ship_state: Node, board: Node, engines: Node) -> void:
	for from: Array in TRIPS_FROM:
		ship_state.place = from[0]
		engines.set_start(from[1], from[2])
		for id: String in from[3]:
			var want: Array = from[3][id]
			var got: Dictionary = board.check(board.contract(id))
			_check([REACH[got.reach], got.parsecs, " ".join(got.stops)] == [want[0], want[1], want[4]]
					and absf(got.gas - want[2]) < 0.001 and absf(got.minutes - want[3]) < 0.001,
				"%s from %s with %s, %s gas: %s, not %s" % [id, from[0], from[1], from[2], got, want])
	ship_state.place = ship_state.MAP.start


## What's left of a trip, whether the gas is enough for it, and where a tow would go.
func _check_on_the_way(ship_state: Node, engines: Node) -> void:
	ship_state.phase = 1
	for trip: Array in ON_THE_WAY:
		engines.set_start(trip[0], trip[1])
		ship_state.route = PackedStringArray(trip[2].split(" "))
		ship_state.place = ""
		ship_state._covered = trip[3]
		var got := [engines.trip_minutes(ship_state.route, trip[3]), ship_state.will_reach(), ship_state.tow_place()]
		_check((got[0] == trip[4] or absf(got[0] - trip[4]) < 0.001) and got.slice(1) == trip.slice(5), "%s: %s" % [trip, got])
		_check(ship_state.needs_tow() == (trip[1] == 0.0), "%s: needs a tow: %s" % [trip, ship_state.needs_tow()])
	# Thriftier thrusters make a trip that was out of reach possible, and gas is burned
	# for what runs. It never goes below nothing.
	engines.set_start("fitted", 30.0)
	ship_state.route = PackedStringArray(["berth", "beacon"])
	ship_state._covered = 2.0
	_check(not ship_state.will_reach(), "30 gas is enough for 10 parsecs on all four")
	_check(engines.host_burn(1.0) == 1.0 and absf(engines.state.fuel - 15.6) < 0.001, "a parsec on all four leaves %s of 30 gas" % engines.state.fuel)
	engines.set_start("fitted", 30.0)
	for bay in 2:
		engines.state.bays[bay].on = false
	_check(ship_state.will_reach(), "30 gas isn't enough for 10 parsecs on the efficient ones")
	_check(absf(engines.host_burn(20.0) - 12.5) < 0.001 and engines.state.fuel == 0.0, "30 gas doesn't last 12.5 parsecs")
	ship_state.phase = 0
	ship_state.route = PackedStringArray()
	ship_state._covered = 0.0
	ship_state.place = ship_state.MAP.start


func _check_parked(ship_state: Node, board: Node, engines: Node) -> void:
	for case: Array in PARKED:
		engines.set_start(case[0], case[1])
		ship_state.place = case[2]
		board.state = {"offers": case[3], "showing": case[3][0], "taken": ""}
		_check(ship_state.needs_tow() == case[4] and ship_state.offers_tow() == case[4], "%s: needs a tow: %s" % [case, ship_state.needs_tow()])
	ship_state.place = ship_state.MAP.start
	board.state = board.NOTHING.duplicate(true)


func _check_trips(board: Node, engines: Node) -> void:
	for trip: Array in TRIPS:
		engines.set_start(trip[0], trip[1])
		for bay: int in trip[2]:
			engines.state.bays[bay].on = false
		for id: String in trip[3]:
			var want: Array = trip[3][id]
			var got: Dictionary = board.check(board.contract(id))
			_check(REACH[got.reach] == want[0] and absf(got.gas - want[1]) < 0.001
					and (got.minutes == want[2] or absf(got.minutes - want[2]) < 0.001),
				"%s with %s, %s gas, %s off: %s %s, not %s" % [id, trip[0], trip[1], trip[2], REACH[got.reach], got, want])


func _check_picks(board: Node, engines: Node) -> void:
	engines.set_start("day-one", -1.0)
	var sizes := {}
	var seen := {}
	var firsts := {}
	for i in PICKS:
		var ids: Array = board.pick_offers()
		var unique := {}
		var gentle := false
		for id: String in ids:
			var def: Resource = board.contract(id)
			unique[id] = true
			seen[id] = true
			gentle = gentle or (def.danger in [1, 2] and board.check(def).reach == 0)
		sizes[ids.size()] = true
		firsts[ids[0]] = true
		_check(unique.size() == ids.size(), "offered twice: %s" % [ids])
		_check(gentle, "nothing gentle in range: %s" % [ids])
	var counts := sizes.keys()
	counts.sort()
	_check(counts == [4, 5], "picks of %s contracts" % [counts])
	_check(seen.size() == board.catalog().size(), "only %s were ever offered" % [seen.keys()])
	_check(firsts.size() == board.catalog().size(), "only %s ever came first" % [firsts.keys()])
	# Out of gas, nothing is in range: there's still a gentle one, the nearest.
	engines.set_start("day-one", 0.0)
	for i in 20:
		_check("recycler" in board.pick_offers(), "no gentle contract is offered without gas")


## From every place, the offers hold four or five jobs elsewhere, one of them gentle. A tow
## swaps the offers for where it ends, and keeps the one that's taken. The lever and the
## terminal refuse such a job, should there be one.
func _check_here(ship_state: Node, board: Node, engines: Node, terminal: Node) -> void:
	engines.set_start("day-one", -1.0)
	for place: String in ship_state.MAP.places():
		ship_state.place = place
		for i in 50:
			var defs: Array = board.pick_offers().map(board.contract)
			_check(defs.size() in [4, 5] and defs.all(func(def: Resource) -> bool: return def.place != place),
				"offers at %s: %s" % [place, defs.map(func(def: Resource) -> String: return def.id)])
			_check(defs.any(func(def: Resource) -> bool: return def.is_gentle()), "nothing gentle is offered at %s" % place)
	ship_state.place = "depot"
	var before := {"offers": ["recycler", "goats", "drums", "beacon"], "showing": "drums", "taken": "recycler"}
	for i in 20:
		var after: Dictionary = board._without_here(before)
		_check(after.offers.size() == 4 and after.offers[0] == "recycler" and after.offers[1] == "goats" and after.offers[3] == "beacon"
			and after.showing == after.offers[2] and after.offers.count(after.showing) == 1
			and board.contract(after.showing).is_gentle() and board.contract(after.showing).place != "depot", "swapped after a tow: %s" % after)
	board.state = {"offers": ["recycler"], "showing": "recycler", "taken": ""}
	_check(terminal.docket_problem("recycler") == "the ship is already there", "the terminal prints a job for here")
	board.state.taken = "recycler"
	_check(ship_state.leave_problem() == "the ship is already there", "the lever leaves for here")
	ship_state.place = ship_state.MAP.start
	board.state = board.NOTHING.duplicate(true)


## Every contract's text fits the screen on both pages, whatever the engines do, and
## says the right things. The screen changes when the engines do.
func _check_screen(ship: Node, board: Node, engines: Node) -> void:
	const RANGES := ["In range", "In range, %d fuel stop", "Too far for this ship", "Too far for this ship", "The ship is there"]
	var ship_state: Node = ship.get_node("ShipState")
	var map: Resource = ship_state.MAP
	var terminal: Node = ship.get_node("ContractTerminal")
	var screen: Control = terminal.screen
	for place: String in map.places():
		_check(screen.SPOTS.has(place), "%s isn't on the terminal's map" % place)
	var pages := 0
	var starts := [["day-one", 0.0, map.start], ["fitted", -1.0, map.start]]
	for place: String in map.places():
		starts.append(["day-one", -1.0, place])
	for start: Array in starts:
		engines.set_start(start[0], start[1])
		ship_state.place = start[2]
		for def in board.catalog():
			var others: Array = board.catalog().filter(func(d) -> bool: return d != def)
			var ids: Array = [def.id] + others.slice(0, 4).map(func(d) -> String: return d.id)
			var trip: Dictionary = board.check(def)
			for taken: String in ["", def.id]:
				board.state = {"offers": ids, "showing": def.id, "taken": taken}
				for page: String in ["map", "list"]:
					terminal.page = page
					var text := await _drawn(screen)
					pages += 1
					var what := "%s's %s with %s, %s gas, from %s" % [def.id, page, start[0], start[1], start[2]]
					_check_fits(screen, what)
					var wanted: Array[String] = [def.title, def.place_name(),
						RANGES[trip.reach] % trip.stops.size() if trip.reach == 1 else RANGES[trip.reach]]
					if page == "map":
						wanted.append_array([def.kind, def.cargo, def.rule, def.reward_pool, def.client_line, def.pay_note])
						_check(text.count("Refuel") == trip.stops.size(), "%s: the fuel stops are wrong" % what)
						_check(text.contains("%d pc" % trip.parsecs), "%s doesn't say how far it is" % what)
						_check(text.contains("| You |") == (trip.reach != 4), "%s: the ship's place is wrong" % what)
					for part in wanted:
						_check(part == "" or text.contains(part), "%s doesn't say '%s': %s" % [what, part, text])
					_check(text.contains("TAKEN") == (taken != ""), "%s doesn't show whether it's taken" % what)
					if def.pay == -1:
						_check(text.count("?") >= (3 if page == "map" else 2), "%s doesn't show what's unknown: %s" % [what, text])

	ship_state.place = map.start
	engines.set_start("day-one", -1.0)
	board.state = {"offers": ["recycler"], "showing": "recycler", "taken": ""}
	terminal.page = "map"
	_check((await _drawn(screen)).contains("In range"), "a near contract isn't in range")
	engines.state.bays[0].on = false
	var stopped := await _drawn(screen)
	_check(stopped.contains("Too far for this ship") and stopped.contains("engines off") and stopped.contains("? min"),
		"the screen doesn't follow the engines: %s" % stopped)

	# A payout, of any size there is, over whatever the crew has.
	var money: Node = ship.get_node("CrewFunds")
	for def in board.catalog():
		_check(money.payout_for(def) > 0 and (def.pay <= 0 or money.payout_for(def) == def.pay), "%s pays %d" % [def.id, money.payout_for(def)])
		money.funds = 123456
		terminal._on_paid(def.id, money.payout_for(def))
		var text := await _drawn(screen)
		_check(text.contains("Paid %s cr" % def.money(money.payout_for(def))) and text.contains(def.title) and text.contains("Funds 123,456 cr"),
			"%s's payout shows as: %s" % [def.id, text])
		_check_fits(screen, "%s's payout" % def.id)
		# With a line from the customer (the first contract's).
		var line: String = load("res://scripts/systems/contract_scripts/recycler.gd").USED_LINE
		terminal._on_paid(def.id, money.payout_for(def), line)
		_check((await _drawn(screen)).contains(line), "%s's payout doesn't show the customer's line" % def.id)
		_check_fits(screen, "%s's payout with a line" % def.id)
	terminal._paid_ms = -100000
	_check(not (await _drawn(screen)).contains("Paid"), "the payout stays on the screen")
	money.funds = 0

	# An alarm hides the offers, and up to three fit.
	var recycler: Node = ship.get_node("OxygenRecycler")
	for failures in [1, 2, 3]:
		if failures > 1:
			var more: Node = load("res://scenes/ship/oxygen_recycler.tscn").instantiate()
			more.system_name = "Gravity stabilizer"
			more.compartment = "Artillery starboard"
			ship.add_child(more)
			more.working = false
			more.fault = "cartridge spent"
		recycler.working = false
		recycler.fault = "cartridge spent"
		var text := await _drawn(screen)
		_check(text.begins_with("ALARM") and text.count("failed") == failures and not text.contains("recycler |"),
			"%d alarms show as: %s" % [failures, text])
		_check_fits(screen, "%d alarms" % failures)
	print("  terminal: %d pages and 3 alarms, all their text on the screen" % pages)


## Everything for sale is complete, thrusters go in the right bay, and the shop's page fits
## at every place, whatever is picked, fitted and in the funds.
func _check_shop(ship: Node, engines: Node) -> void:
	var recycler: Node = ship.get_node("OxygenRecycler")
	recycler.working = true
	for system: Node in get_nodes_in_group("ship_systems"):
		system.working = true
	var shop: Node = ship.get_node("Shop")
	var terminal: Node = ship.get_node("ContractTerminal")
	var ship_state: Node = ship.get_node("ShipState")
	var money: Node = ship.get_node("CrewFunds")
	# The v2 can be repainted. What's sold without that is checked first, as aboard any ship.
	var own_paint: Node = ship.get_node_or_null("HullPaint")
	if own_paint:
		ship.remove_child(own_paint)
	var kinds := {}
	for item: Resource in shop.catalog():
		for problem: String in item.problems():
			_check(false, "%s: %s" % [item.resource_path.get_file(), problem])
		_check(item.resource_path.get_file() == item.id + ".tres", "%s has the id %s" % [item.resource_path, item.id])
		kinds[item.kind] = kinds.get(item.kind, 0) + 1
	_check(kinds == {"gas": 1, "tow": 1, "upgrade": 2, "thruster": 3, "paint": 6}, "the shop sells %s" % kinds)
	var sold := func(place: String) -> Array:
		ship_state.place = place
		return shop.goods().map(func(item: Resource) -> String: return item.id)
	_check(sold.call("depot") == ["gas", "fuel_cell_2", "standard"], "the depot sells %s" % [sold.call("depot")])
	_check(sold.call("yard") == ["gas", "fuel_cell_2", "fuel_cell_3", "standard", "efficient", "heavy"], "the yard sells %s" % [sold.call("yard")])
	_check(sold.call("berth") == ["gas"] and sold.call("relay") == [] and sold.call("") == [], "something is sold where it shouldn't be")
	# What's in the four bays, then the bay each kind goes in, from 1. 0 is none.
	engines.set_start("day-one", -1.0)
	for case: Array in [[["scrap", "", "", ""], 2, 2, 2], [["scrap", "standard", "", "heavy"], 3, 3, 3],
			[["standard", "scrap", "standard", "standard"], 2, 2, 2], [["standard", "standard", "standard", "standard"], 0, 1, 1],
			[["heavy", "scrap", "heavy", "heavy"], 2, 2, 0], [["heavy", "efficient", "heavy", "heavy"], 0, 0, 0],
			[["heavy", "efficient", "standard", "efficient"], 0, 3, 3]]:
		for bay in 4:
			engines.state.bays[bay].type = case[0][bay]
		var got: Array = ["standard", "efficient", "heavy"].map(func(type: String) -> int: return engines.bay_for(type) + 1)
		_check(got == case.slice(1), "in %s, standard, efficient and heavy go in %s, not %s" % [case[0], got, case.slice(1)])

	var pages := 0
	terminal.page = "shop"
	for start: Array in [["day-one", 0.0], ["day-one", -1.0], ["fitted", 7.0]]:
		engines.set_start(start[0], start[1])
		for full in [false, true]:
			if full:  # No bay is empty.
				for bay: Dictionary in engines.state.bays:
					bay.type = "standard" if bay.type == "" else bay.type
			for funds: int in [0, 399, 123456]:
				money.funds = funds
				for place: String in ship_state.MAP.places() + [""]:
					ship_state.place = place
					ship_state.phase = 0 if place else 1
					ship_state.route = PackedStringArray([] if place else ["berth", "depot"])
					ship_state.contract_id = "" if place else "recycler"
					var goods: Array = shop.goods()
					for item: Resource in goods if goods else [null]:
						terminal.picked = item.id if item else "heavy"
						var text := await _drawn(terminal.screen)
						var what := "the shop at '%s' with %s, %d cr, %s picked" % [place, start, funds, terminal.picked]
						pages += 1
						_check_fits(terminal.screen, what)
						if item == null:
							_check(text.contains("Nothing is sold here"), "%s: %s" % [what, text])
							continue
						var problem: String = shop.problem(item.id)
						_check(text.contains(item.line) and text.contains(problem if problem else "Hold E to buy") \
							and goods.all(func(each: Resource) -> bool: return text.contains(each.title)), "%s: %s" % [what, text])
	# A ship that can be repainted has more goods than fit at once.
	var paint: Node = own_paint if own_paint else load("res://scripts/systems/hull_paint.gd").new()
	ship.add_child(paint)
	if own_paint:  # As it comes, at every place.
		for place: String in ship_state.MAP.places():
			ship_state.place = place
			for item: Resource in shop.goods():
				terminal.picked = item.id
				var text := await _drawn(terminal.screen)
				var what := "the shop aboard this ship at %s, %s picked" % [place, item.id]
				pages += 1
				_check_fits(terminal.screen, what)
				var problem: String = shop.problem(item.id)
				_check(text.contains(item.title) and text.contains(item.line) and text.contains(problem if problem else "Hold E to"), "%s: %s" % [what, text])
	paint.owned.assign(["paint_teal"])
	paint.on = "paint_teal"
	engines.set_start("day-one", -1.0)
	ship_state.place = "yard"
	ship_state.phase = 0
	ship_state.contract_id = ""
	for funds: int in [0, 123456]:
		money.funds = funds
		for item: Resource in shop.goods():
			terminal.picked = item.id
			var text := await _drawn(terminal.screen)
			var what := "the shop with paint, %d cr, %s picked" % [funds, item.id]
			pages += 1
			_check_fits(terminal.screen, what)
			var problem: String = shop.problem(item.id)
			_check(text.contains(item.title) and text.contains(item.line) and text.contains(problem if problem else "Hold E to"), "%s: %s" % [what, text])
	_check(shop.goods().size() == 12, "the yard sells %d things to a ship with paint" % shop.goods().size())
	ship.remove_child(paint)
	paint.free()
	# Every reason there is.
	ship_state.route = PackedStringArray()
	ship_state.contract_id = "recycler"
	money.funds = 100
	ship_state.place = "yard"
	engines.set_start("day-one", 10.0)
	for want: Array in [[0, "fuel_cell_2", "it costs 400 cr and the crew has 100"], [0, "fuel_cell_3", "the second fuel cell comes first"],
			[0, "tow", "it isn't sold here"], [0, "nonsense", "it isn't sold here"], [0, "gas", ""], [1, "gas", "the ship is on its way"],
			[2, "gas", "the ship is docking"], [3, "gas", "hand in the docket first"]]:
		ship_state.phase = want[0]
		_check(shop.problem(want[1]) == want[2], "%s: '%s'" % [want, shop.problem(want[1])])
	_check(shop.price_of(shop.item("gas")) == 60, "30 gas cost %d" % shop.price_of(shop.item("gas")))
	money.funds = 59
	_check(shop.price_of(shop.item("gas")) == 59, "30 gas cost a crew with 59 cr %d" % shop.price_of(shop.item("gas")))
	engines.set_start("fitted", -1.0)
	ship_state.phase = 0
	for want: Array in [["gas", "the tank is full"], ["fuel_cell_3", "already fitted"], ["standard", "every bay has one as good"]]:
		_check(shop.problem(want[0]) == want[1], "%s: '%s'" % [want, shop.problem(want[0])])
	engines.set_start("day-one", -1.0)
	ship_state.contract_id = ""
	ship_state.place = ship_state.MAP.start
	money.funds = 0
	terminal.page = "map"
	print("  shop: %d pages, all their text on the screen" % pages)


## Every contract's docket says what it's for, inside the paper's edges.
func _check_dockets(ship: Node, board: Node) -> void:
	for def in board.catalog():
		var docket: Node3D = load("res://scenes/items/docket.tscn").instantiate()
		docket.contract_id = def.id
		ship.add_child(docket)
		docket.freeze = true  # Falling, it would be drawn between two ticks, a little off its place.
		for i in 3:
			await process_frame
		_check(docket.detail() == def.title, "%s's docket is called %s" % [def.id, docket.detail()])
		var paper := Rect2(-docket.SIZE.x / 2.0, docket.ABOVE - docket.SIZE.y, docket.SIZE.x, docket.SIZE.y).grow(-0.008)
		var below := INF
		var said := ""
		for part: String in ["Kind", "Title", "Place", "Pay", "Rule", "Foot"]:
			var label: Label3D = docket.get_node(part)
			said += label.text + "\n"
			var box := label.transform * label.get_aabb()
			var at := Rect2(box.position.x, box.position.y, box.size.x, box.size.y)
			_check(box.size.y > 0.01 and paper.encloses(at), "%s's docket: '%s' runs off the paper, at %s" % [def.id, label.text, at])
			_check(at.end.y <= below + 0.004, "%s's docket: '%s' is over the line above" % [def.id, label.text])
			below = at.position.y
		for want: String in [def.kind, def.title, def.place_name(), def.rule, def.pay_note.substr(1)]:
			_check(want == "" or said.contains(want), "%s's docket doesn't say '%s'" % [def.id, want])
		_check(def.pay <= 0 or said.contains(def.money(def.pay) + " cr"), "%s's docket doesn't say what it pays" % def.id)
		docket.free()


## The screen's text once it has caught up.
func _drawn(screen: Control) -> String:
	for i in 3:
		await process_frame
	return screen.text()


## No text is cut off, off the screen, or on top of other text.
func _check_fits(screen: Control, what: String) -> void:
	var glass := Rect2(Vector2.ZERO, screen.SIZE).grow(-20.0)
	_check(not screen.written.is_empty(), "%s: the screen is blank" % what)
	for i in screen.written.size():
		var entry: Array = screen.written[i]
		_check(glass.encloses(entry[1]), "%s: '%s' is off the screen, at %s" % [what, entry[0], entry[1]])
		_check(entry[2].grow(1.5).encloses(entry[1]), "%s: '%s' doesn't fit its place" % [what, entry[0]])
		for other: Array in screen.written.slice(0, i):
			_check(not entry[1].grow(-5.0).intersects(other[1].grow(-5.0)), "%s: '%s' is over '%s'" % [what, entry[0], other[0]])
