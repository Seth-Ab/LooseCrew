extends SceneTree
## Checks the contract catalog, the random offers and the trip numbers aboard the
## Jerry-Rig, without a session. Run by contract_test.sh.

const PICKS := 500
const REACH := ["in range", "fuel stop", "too far", "no thrust"]
## Worked out by hand: engines, gas (-1 for full), thrusters shut off, then for each
## contract its reach, gas and minutes.
## Day one is a scrap thruster (3 gas per parsec, thrust 1) and 40 gas. Fitted is two
## heavy and two efficient ones (14.4 and 13) and 120 gas.
const TRIPS := [
	["day-one", -1.0, [], {"recycler": ["in range", 18.0, 18.0], "goats": ["in range", 27.0, 26.0],
		"beacon": ["in range", 36.0, 34.0], "inspector": ["fuel stop", 60.0, 55.0],
		"seeds": ["too far", 108.0, 80.0], "listening": ["too far", 180.0, 136.0]}],
	["day-one", 18.0, [], {"recycler": ["in range", 18.0, 18.0], "goats": ["too far", 27.0, 26.0],
		"inspector": ["too far", 60.0, 55.0]}],
	["day-one", -1.0, [0], {"recycler": ["no thrust", 0.0, INF], "inspector": ["no thrust", 0.0, INF]}],
	["day-one", 0.0, [], {"recycler": ["no thrust", 0.0, INF]}],
	["fitted", -1.0, [], {"recycler": ["in range", 86.4, 7.0], "goats": ["too far", 129.6, 9.3846],
		"inspector": ["too far", 288.0, 18.0769]}],
	["fitted", -1.0, [0, 1], {"recycler": ["in range", 14.4, 10.0], "seeds": ["in range", 86.4, 32.0],
		"listening": ["fuel stop", 144.0, 56.0]}],
]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ship: Node3D = load("res://scenes/ship/jerry_rig.tscn").instantiate()
	root.add_child(ship)
	await process_frame
	var board: Node = ship.get_node("ContractBoard")
	var engines: Node = ship.get_node("EngineSystem")
	_check_catalog(board)
	_check_trips(board, engines)
	_check_picks(board, engines)
	if _failures == 0:
		print("PASS: %d contracts load, %d trips match, %d picks each hold a gentle one in range" % [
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
	var distances := {}
	for def in defs:
		for problem: String in def.problems():
			_check(false, "%s: %s" % [def.resource_path.get_file(), problem])
		_check(not ids.has(def.id), "two contracts have the id %s" % def.id)
		_check(def.resource_path.get_file() == def.id + ".tres", "%s has the id %s" % [def.resource_path, def.id])
		ids[def.id] = true
		_check(distances.get(def.place, def.parsecs) == def.parsecs, "%s is at two distances" % def.place)
		distances[def.place] = def.parsecs
	# The check itself: a blank contract and each bad value are caught.
	var blank: Resource = defs[0].get_script().new()
	_check(blank.problems().size() == 13, "a blank contract has only these problems: %s" % ", ".join(blank.problems()))
	for bad: Array in [["id", " "], ["place", "nowhere"], ["parsecs", -1.0], ["pay", -2], ["danger", 6],
			["awkwardness", 0], ["handling_minutes", 0.0], ["fuel_stops", -1]]:
		var def: Resource = board.contract("recycler").duplicate()
		def.set(bad[0], bad[1])
		_check(def.problems().size() == 1, "%s = %s isn't caught" % bad)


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
