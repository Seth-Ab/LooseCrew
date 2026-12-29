class_name StarMap
extends Resource
## Where everything is: the places, the lanes between them, and which places have
## fuel. There's one, assets/star_map.tres (ShipState.MAP), the same on every peer.
## Names and numbers are placeholders.
##
## A place is an id. The ones contracts go to are in ContractDef.PLACES, and `others`
## has the rest: where a session starts, and waypoints. A route is the ids of the
## places along it, from the first to the last. It never visits a place twice.

## Where the ship is when a session starts.
@export var start := ""
## The places no contract goes to: id to name.
@export var others: Dictionary[String, String] = {}
## The places that fill the ship's tank.
@export var fuel: Array[String] = []
## Each lane: {"between": [id, id], "parsecs": float, "rocks": bool}. They go both ways.
@export var lanes: Array[Dictionary] = []

# Every routes() answer so far, because the terminal asks every frame.
var _routes := {}


func places() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(ContractDef.PLACES.keys() + others.keys())
	return ids


func place_name(id: String) -> String:
	return ContractDef.PLACES.get(id, others.get(id, id))


func has_fuel(id: String) -> bool:
	return id in fuel


## The lane between two places, or {} if there's none.
func lane(a: String, b: String) -> Dictionary:
	for each in lanes:
		if each.between == [a, b] or each.between == [b, a]:
			return each
	return {}


## Every route between two places, the shortest first. Empty if there's none.
func routes(from: String, to: String) -> Array[PackedStringArray]:
	var key := [from, to]
	if not _routes.has(key):
		var found: Array[PackedStringArray] = []
		_follow(PackedStringArray([from]), to, found)
		found.sort_custom(func(a: PackedStringArray, b: PackedStringArray) -> bool:
			return [parsecs(a), ">".join(a)] < [parsecs(b), ">".join(b)])
		_routes[key] = found
	return _routes[key]


func _follow(so_far: PackedStringArray, to: String, found: Array[PackedStringArray]) -> void:
	var here := so_far[-1]
	if here == to:
		found.append(so_far)
		return
	for each in lanes:
		if not here in each.between:
			continue
		var next: String = each.between[1] if each.between[0] == here else each.between[0]
		if not next in so_far:
			_follow(so_far + PackedStringArray([next]), to, found)


## The lanes a route flies, in order.
func legs(route: PackedStringArray) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in range(1, route.size()):
		found.append(lane(route[i - 1], route[i]))
	return found


## A route's whole length.
func parsecs(route: PackedStringArray) -> float:
	return legs(route).reduce(func(sum: float, leg: Dictionary) -> float: return sum + leg.parsecs, 0.0)


## The part of each of a route's lanes that's left after `covered` parsecs of it, 0 for
## the ones that are behind.
func left(route: PackedStringArray, covered := 0.0) -> Array[float]:
	var found: Array[float] = []
	var end := 0.0
	for leg in legs(route):
		end += leg.parsecs
		found.append(clampf(end - covered, 0.0, leg.parsecs))
	return found


## The place with fuel that's the fewest parsecs from here: {"place": id, "parsecs": float}.
func nearest_fuel(from: String) -> Dictionary:
	var best := {"place": "", "parsecs": INF}
	for id in fuel:
		var length := parsecs(routes(from, id)[0])
		if length < best.parsecs:
			best = {"place": id, "parsecs": length}
	return best


func has_rocks(route: PackedStringArray) -> bool:
	return legs(route).any(func(leg: Dictionary) -> bool: return leg.rocks)


## Whether the ship gets to the end of a route: {"reached": bool, "stops": the places
## it has to refuel at, as few as will do}. It can go `far` parsecs on the gas aboard,
## and `full` on a full tank. It has already flown `covered` parsecs of the route.
func plan(route: PackedStringArray, far: float, full: float, covered := 0.0) -> Dictionary:
	var stops := PackedStringArray()
	var pump := ""  # The last fuel it passed without needing it, and how far back.
	var since := 0.0
	var ahead := left(route, covered)
	for i in range(1, route.size()):
		var length := ahead[i - 1]
		if length <= 0.0:
			continue
		if not _covers(far, length) and pump != "":
			stops.append(pump)
			far = full - since
			pump = ""
		if not _covers(far, length):
			return {"reached": false, "stops": PackedStringArray()}
		far -= length
		since += length
		if has_fuel(route[i]):
			pump = route[i]
			since = 0.0
	return {"reached": true, "stops": stops}


## A leg that uses the very last of the gas still counts.
static func _covers(far: float, length: float) -> bool:
	return far > length or is_equal_approx(far, length)


## What's wrong with the map. Empty when it's fine.
func problems() -> PackedStringArray:
	var found := PackedStringArray()
	var known := places()
	if not start in known:
		found.append("unknown start '%s'" % start)
	for id in others:
		if ContractDef.PLACES.has(id):
			found.append("%s is a contract's place too" % id)
		if others[id].strip_edges() == "":
			found.append("%s has no name" % id)
	if fuel.is_empty():
		found.append("no place has fuel")
	for id in fuel:
		if not id in known:
			found.append("fuel at unknown place '%s'" % id)
	var seen := {}
	for each in lanes:
		var ends: Array = each.get("between", []).duplicate()
		ends.sort()
		if ends.size() != 2 or ends[0] == ends[1] or not ends.all(func(id: String) -> bool: return id in known):
			found.append("a lane between %s" % [ends])
			continue
		if seen.has(ends):
			found.append("two lanes between %s" % [ends])
		seen[ends] = true
		if not each.get("parsecs") is float or each.parsecs <= 0.0:
			found.append("the lane between %s is %s parsecs" % [ends, each.get("parsecs")])
		if not each.get("rocks") is bool:
			found.append("the lane between %s doesn't say if it has rocks" % [ends])
	if found.is_empty():
		for id in known:
			if routes(start, id).is_empty():
				found.append("no way to %s" % id)
	return found
