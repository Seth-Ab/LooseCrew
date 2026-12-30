extends WornRoom
## The main deck's suit room, which is the ship's airlock too (docs/PLAN.md, V2, 4H): where the
## crew suits up to go outside, and where whatever comes in from there lands. One long room with
## its corners cut off, across the ship: the round outer door fills the port end, in front of it
## is a marked place for what's brought in, six bays for suits stand along the wall across from
## the way in, by the outer door are a bench and the maintenance terminal, and at the other end is
## the corner to get ready in. The door to the
## fore passage is the airlock's inner one. Compare it with v2_airlock.jpg in
## docs/design/jerry-rig-v2/img/ (tools/ship_shots.sh --world=jerry_rig_v2 --views=suit-door).
##
## What's solid is the layout's shell and slopes and the GrayBlocks in the scene, which this
## draws over. Orange stays for doorways and yellow for grab rails.

const PAINT := {"main": "putty", "lower": "ash", "kick": "alloy", "header": "ash", "accent": "petrol"}
const SLOPE_TINT := "putty"
const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")
const CEILING_TINTS: Array[String] = ["ash", "ash", "gun"]
## A suit's bay, and what each is painted in at the back.
const BAY := 0.92
const BAY_TINTS: Array[String] = ["petrol", "oxide", "olive", "navy", "sand", "ash"]
const FIN := 0.05
## Lamps along the ceiling's middle (x).
const LAMPS: Array[float] = [-1.55, 1.6]
## Ribs over the slopes and the ceiling, beside the doorway and toward both ends (x).
const RIBS: Array[float] = [-2.62, -1.2, 1.2, 2.65]
## Where the aft slope ends, for the closet's doorway (x).
const SLOPE_END := 2.8
## The place in front of the outer door, up to here (x), and how far beside its middle.
const LANDING_X := -1.55
const LANDING_HALF := 1.15
const EDGE := 0.14
## The grating down the middle of the floor is this much narrower than the ceiling's flat part.
const GRATED := 1.3
## The outer door: its collar, its leaf's middle and its window.
const COLLAR := 1.3
const DEEP := 0.3
const WHEEL := 0.52
const PORTHOLE := 0.3
## How far out the plates of the wall in the get-ready corner stand.
const PLATED := 0.016

var _area: Rect2
var _top := 0.0
var _axis := 0.0  # The room's middle (z).


func _dress() -> void:
	_area = inner()
	_top = V2Layout.top_y(room)
	_axis = _area.get_center().y
	var kit := WornKit.new(228)
	kit.handles = false
	kit.tidy()
	_walls(kit)
	slope_seams(kit)
	_slopes(kit)
	_ceiling(kit)
	_deck(kit)
	_dress_doorways(kit, _top)
	_bays(kit)
	_bench(kit)
	_cabinet(kit)
	_terminal(kit)
	_cargo(kit)
	_ready_corner(kit)
	_outer_door(kit)
	add_child(kit.build("Dressing"))
	_alarm_lenses()


# --- Walls -----------------------------------------------------------------------------------

func _walls(kit: WornKit) -> void:
	var cut := _cut("aft")
	var fore := wall_at("fore")
	var aft := wall_at("aft")
	var port := wall_at("port")
	var starboard := wall_at("starboard")
	# Behind the bays there's only what shows beside them.
	V2Panels.bay(kit, flat_wall("fore", fore, _area.position.x, _bays_from(), 0.0, _top - cut), "service", PAINT)
	V2Panels.bay(kit, flat_wall("fore", fore, _bays_from() + 6 * BAY, _area.end.x, 0.0, _top - cut), "blank", PAINT)
	backing(kit, flat_wall("fore", fore, _bays_from(), _bays_from() + 6 * BAY, 0.0, _top - cut))
	# Beside the way in: flat for the hand on the rail.
	var door := door_spans("aft")[0]
	V2Panels.bay(kit, flat_wall("aft", aft, _area.position.x, -2.05, 0.0, _top - cut), "moulded", PAINT)
	V2Panels.bay(kit, flat_wall("aft", aft, -2.05, -1.35, 0.0, _top - cut), "blank", PAINT)
	flat_plates(kit, flat_wall("aft", aft, -1.35, door.x, 0.0, _top), ["ash"])
	flat_plates(kit, flat_wall("aft", aft, door.y, 1.3, 0.0, _top), ["ash"])
	V2Panels.bay(kit, flat_wall("aft", aft, 1.3, SLOPE_END, 0.0, _top - cut), "pipes", PAINT)
	V2Panels.bay(kit, flat_wall("aft", aft, SLOPE_END, _area.end.x, 0.0, _top), "blank", PAINT)
	# The ends go up to the ceiling behind the slopes.
	var closet := door_spans("starboard")[0]
	# Thin here, behind what hangs on it.
	flat_plates(kit, flat_wall("starboard", starboard, _area.position.y, closet.x, 0.0, _top), ["ash", "putty", "ash"], 1.05)
	flat_plates(kit, flat_wall("starboard", starboard, closet.y, _area.end.y, 0.0, _top), ["ash"])
	var whole := flat_wall("port", port, _area.position.y, _area.end.y, 0.0, _top)
	backing(kit, whole)
	for i in 4:
		for j in 2:
			V2Panels.sheet(kit, whole, Rect2(i * whole.length / 4.0, j * _top / 2.0, whole.length / 4.0, _top / 2.0), "ash" if (i + j) % 2 else "gun", 0.03)


func _cut(wall: String) -> float:
	for slope: Dictionary in slopes():
		if slope.wall == wall:
			return slope.cut
	return 0.0


## Under the ceiling along both long walls, but not over the doorways.
func _slopes(kit: WornKit) -> void:
	var number := 0
	for slope: Dictionary in slopes():
		var ribs: Array[Vector2] = []
		for x in RIBS:
			ribs.append(Vector2(x - BANDS[0].x / 2.0, x + BANDS[0].x / 2.0))  # A panel ends beside a frame, not under it.
		for free in between(slope.from, slope.to, ribs):
			V2Panels.slope(kit, slope_face(slope, free.x, free.y), ["plain", "vent", "ribbed"][number % 3], SLOPE_TINT)
			number += 1
		# Its open ends beside the doorways.
		var foot := flat_wall(slope.wall, wall_at(slope.wall), slope.from, slope.to, _top - slope.cut, _top)
		for x: float in [slope.from, slope.to]:
			if x > _area.position.x + 0.1 and x < _area.end.x - 0.1:
				var shift := -0.015 if is_equal_approx(x, slope.from) else 0.015
				kit.prism("gun", [Vector2(0, 0), Vector2(slope.cut, slope.cut), Vector2(0, slope.cut)], 0.03,
					Transform3D(Basis(foot.frame.basis.z, Vector3.UP, foot.frame.basis.z.cross(Vector3.UP)), Vector3(x + shift, _top - slope.cut, wall_at(slope.wall))))
	# Three pipes along the fore slope, from the outer door to the other end.
	var over: Dictionary = slopes().filter(func(one: Dictionary) -> bool: return one.wall == "fore")[0]
	var face := slope_face(over, over.from, over.to)
	for i in 2:
		kit.duct([face.at(0.05, face.height * (0.8 + 0.13 * i), 0.075).origin, face.at(face.length - 0.05, face.height * (0.8 + 0.13 * i), 0.075).origin], 0.04, ["oxide", "petrol"][i])
	for x in RIBS:
		for wall: String in ["fore", "aft"]:
			var on := flat_wall(wall, wall_at(wall), _area.position.x, _area.end.x, 0.0, _top)
			frame(kit, on, x - _area.position.x if wall == "fore" else _area.end.x - x, _area.size.y / 2.0, over.cut, _top - over.cut)


func _ceiling(kit: WornKit) -> void:
	var cut := _cut("fore")
	var trays: Array[Vector2] = []
	for x in LAMPS:
		trays.append(Vector2(x, _axis))
		lamp_tray(kit, Vector3(x, _top, _axis), true, true)
	V2Panels.ceiling(kit, Rect2(_area.position.x, _area.position.y + cut, _area.size.x, _area.size.y - 2.0 * cut), _top, trays, CEILING_TINTS, Vector2(2.3, 1.5), true)
	for part: Vector2 in [Vector2(-1.05, 1.05), Vector2(SLOPE_END, _area.end.x)]:
		V2Panels.slope(kit, ceiling_wall(Rect2(part.x, _area.end.y - cut, part.y - part.x, cut), _top), "blank", "ash")


# --- Floor -----------------------------------------------------------------------------------

## Deck plates with a grating down the middle, and flat plates with a striped edge where things
## from outside land.
func _deck(kit: WornKit) -> void:
	var land := Rect2(_area.position.x, _axis - LANDING_HALF, LANDING_X - _area.position.x, 2.0 * LANDING_HALF)
	var before := land.position.y - _area.position.y
	kit.deck(Rect2(_area.position.x, _area.position.y, land.size.x, before), 0.0, 1.5)
	kit.deck(Rect2(_area.position.x, land.end.y, land.size.x, _area.end.y - land.end.y), 0.0, 1.5)
	flat_deck(kit, land, 0.0, 2)
	var rest := _area.end.x - LANDING_X
	kit.deck(Rect2(LANDING_X, _area.position.y, rest, _area.size.y / 2.0 - GRATED), 0.0, 1.5)
	kit.deck(Rect2(LANDING_X, _axis + GRATED, rest, _area.size.y / 2.0 - GRATED), 0.0, 1.5)
	grated(kit, Rect2(LANDING_X, _axis - GRATED, rest, 2.0 * GRATED), 0.0)
	var flat := Vector3(-PI / 2.0, 0, 0)
	for side: float in [-1.0, 1.0]:
		kit.hazard(Vector2(land.size.x - DEEP, EDGE), ShipKit.at(land.get_center().x + DEEP / 2.0, 0.001, _axis + side * (LANDING_HALF - EDGE / 2.0), flat))
	kit.hazard(Vector2(2.0 * (LANDING_HALF - EDGE), EDGE), ShipKit.at(LANDING_X - EDGE / 2.0, 0.001, _axis, Vector3(-PI / 2.0, PI / 2.0, 0)))
	# To be read from the way in, looking to port.
	var words := ShipKit.at(land.get_center().x + 0.1, 0.0, _axis, Vector3(-PI / 2.0, PI / 2.0, 0))
	kit.stencil("CARGO IN", words * ShipKit.at(0, 0.12, 0), 0.24)
	kit.stencil("KEEP CLEAR", words * ShipKit.at(0, -0.2, 0), 0.13)


# --- What stands in it ---------------------------------------------------------------------------

func _bays_from() -> float:
	return (get_node("Bay1") as Node3D).position.x - BAY / 2.0


## Six alcoves with a hook each, all empty, under one long header with a lamp in it.
func _bays(kit: WornKit) -> void:
	var header: GrayBlock = get_node("BayHeader")
	header.drawn = false
	var wall := wall_at("fore")
	for i in 6:
		var block: GrayBlock = get_node("Bay%d" % (i + 1))
		block.drawn = false
		var size := block.size
		var place := ShipKit.at(block.position.x, 0, wall)
		kit.plate(BAY_TINTS[i], Vector2(BAY - FIN, size.y), place * ShipKit.at(0, size.y / 2.0, 0), 0.03)
		# Padded where a suit hangs.
		kit.plate("pad_dark", Vector2(BAY - 0.24, size.y - 0.75), place * ShipKit.at(0, size.y / 2.0 + 0.06, 0.03), 0.02)
		# The floor of it, to stand on.
		kit.block("gun", Vector3(BAY - FIN, 0.1, size.z - 0.01), place * ShipKit.at(0, 0.05, size.z / 2.0))
		for bar in 5:
			kit.block("iron", Vector3(BAY - FIN - 0.12, 0.014, 0.03), place * ShipKit.at(0, 0.106, 0.09 + bar * 0.065), 0.42, 0.45)
		# The hook, and a bar for its shoulders.
		kit.plate("iron", Vector2(0.12, 0.16), place * ShipKit.at(0, 1.94, 0.05), 0.012, 0.42, 0.45)
		kit.tube("iron", 0.018, [Vector3(0, 1.94, 0.062), Vector3(0, 1.94, 0.25), Vector3(0, 1.8, 0.25)], place, false, 0.42, 0.45, 10)
		kit.tube("iron", 0.015, [Vector3(-0.24, 1.76, 0.25), Vector3(0, 1.82, 0.25), Vector3(0.24, 1.76, 0.25)], place, false, 0.42, 0.45, 8)
		# Air for it: a gauge, and a hose in a coil.
		kit.dial(0.06, place * ShipKit.at(0.28, 1.42, 0.05), 0.2 + i * 0.12)
		var coil := PackedVector3Array()
		for k in 25:
			var around := Vector2.from_angle(k * TAU / 12.0) * (0.1 + 0.0006 * k)
			coil.append(Vector3(0.28 + around.x, 1.12 + around.y, 0.05 + 0.0015 * k))
		kit.tube("rubber", 0.013, coil, place, false, 0.6, 0.0, 6)
	for i in 7:
		var x := _bays_from() + i * BAY
		var deep := header.size.z - 0.01
		kit.block("gun", Vector3(FIN, header.position.y - header.size.y / 2.0, deep), ShipKit.at(x, (header.position.y - header.size.y / 2.0) / 2.0, wall + deep / 2.0))
	# The header: a number over each bay and a strip of light under its edge.
	var at := header.position
	kit.block("gun", header.size - Vector3(0, 0, 0.02), ShipKit.at(at.x, at.y, at.z - 0.01))
	for i in 6:
		var front := ShipKit.at(_bays_from() + (i + 0.5) * BAY, at.y, at.z + header.size.z / 2.0 - 0.02)
		kit.plate("ash", Vector2(BAY - 0.03, header.size.y - 0.03), front, 0.016)
		_words(kit, "0%d" % (i + 1), front * ShipKit.at(0, 0.02, 0.016), 0.17)
		kit.lamp("amber", Vector3(BAY - 0.24, 0.012, 0.03), ShipKit.at(front.origin.x, at.y - header.size.y / 2.0 - 0.004, at.z + 0.1), 0.4)


func _bench(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Bench")
	block.drawn = false
	var size := block.size
	var at := block.position
	kit.block("pad", Vector3(size.x - 0.01, 0.07, size.z - 0.01), ShipKit.at(at.x, size.y - 0.036, at.z))
	kit.block("gun", Vector3(size.x - 0.08, size.y - 0.07, 0.05), ShipKit.at(at.x, (size.y - 0.07) / 2.0, at.z + size.z / 2.0 - 0.06))
	for side: float in [-0.42, 0.0, 0.42]:
		kit.block("gun", Vector3(0.07, size.y - 0.07, size.z - 0.04), ShipKit.at(at.x + side * size.x, (size.y - 0.07) / 2.0, at.z))


## Shut cupboards beside the way in.
func _cabinet(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Cabinet")
	block.drawn = false
	var size := block.size
	kit.block("gun", size - Vector3(0.01, 0.0, 0.09), Transform3D(Basis.IDENTITY, block.position + Vector3(0, 0, 0.045)))
	var front := block.position.z - size.z / 2.0 + 0.09
	var on := flat_wall("aft", front, block.position.x - size.x / 2.0 + 0.01, block.position.x + size.x / 2.0 - 0.01, 0.0, size.y)
	V2Panels.sheet(kit, on, Rect2(0, 0, on.length, 0.12), "gun", 0.03)
	V2Panels._lockers(kit, on, Rect2(0, 0.12, on.length, on.height - 0.12), {"main": "bone", "accent": "oxide"})


func _terminal(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Terminal")
	block.drawn = false
	var place := Transform3D(Basis(Vector3.UP, PI), Vector3(block.position.x, 0.0, wall_at("aft")))
	V2Fittings.terminal(kit, place)
	kit.bulkhead_lamp(place * ShipKit.at(0.16, 1.7, 0.015), "amber", true, 0.035)


## One crate that came in last.
func _cargo(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Crate")
	block.drawn = false
	var size := block.size
	kit.block("olive", size - Vector3.ONE * 0.05, block.transform)
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			kit.block("gun", Vector3(0.07, size.y, 0.07), block.transform * ShipKit.at(a * (size.x - 0.07) / 2.0, 0, b * (size.z - 0.07) / 2.0))
			kit.block("gun", Vector3(size.x - 0.14, 0.07, 0.07), block.transform * ShipKit.at(0, a * (size.y - 0.07) / 2.0, b * (size.z - 0.07) / 2.0))
			kit.block("gun", Vector3(0.07, 0.07, size.z - 0.14), block.transform * ShipKit.at(a * (size.x - 0.07) / 2.0, b * (size.y - 0.07) / 2.0, 0))
	for turn in 4:
		kit.stencil("DEPOT 4", block.transform * Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3.ZERO) * ShipKit.at(0, 0, size.x / 2.0 - 0.025), 0.1)


# --- Getting ready ------------------------------------------------------------------------------

## Along the starboard wall, fore of the radio room's door: a padded bench with boots under it and
## helmets over it, a suit being mended on a stand, a mirror, the check board and two air hose
## reels. The bench, the rack and the stand have GrayBlocks. Everything else is flat on the wall.
## In `on`, X runs aft along the wall (the ship's z), Y is up and Z comes out from the wall.
func _ready_corner(kit: WornKit) -> void:
	var on := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(wall_at("starboard"), 0, 0))
	for title: String in ["ReadyBench", "HelmetRack", "SuitStand"]:
		(get_node(title) as GrayBlock).drawn = false
	var bench: GrayBlock = get_node("ReadyBench")
	var stand: GrayBlock = get_node("SuitStand")
	var door := door_spans("starboard")[0].x
	var by_door := (stand.position.z + stand.size.z / 2.0 + door) / 2.0
	_ready_bench(kit, on, bench.position.z, bench.size.z)
	_helmet_rack(kit, on, bench.position.z, bench.size.z)
	_mended_suit(kit, on * ShipKit.at(stand.position.z, 0, 0))
	_hung_up(kit, on, bench.position.z)
	_mirror(kit, on * ShipKit.at(by_door, 1.5, PLATED))
	_check_board(kit, on * ShipKit.at(by_door, 0.78, PLATED))
	for z: float in [stand.position.z, by_door]:
		_hose_reel(kit, on * ShipKit.at(z, 2.42, PLATED))
	kit.name_plate("AIR HOSE", on * ShipKit.at((stand.position.z + by_door) / 2.0, 2.8, 0.035), 0.72, "navy")


## A coil of safety line and two pairs of gloves on pegs, between the back pads and the helmets.
func _hung_up(kit: WornKit, on: Transform3D, middle: float) -> void:
	for x: float in [-0.46, 0.08, 0.46]:
		kit.tube("iron", 0.012, [Vector3(x, 1.34, PLATED), Vector3(x, 1.34, 0.085), Vector3(x, 1.375, 0.095)], on * ShipKit.at(middle, 0, 0), false, 0.42, 0.45, 8)
	var hung := on * ShipKit.at(middle - 0.46, 1.21, 0.048)
	for i in 4:
		var coil := PackedVector3Array()
		for k in 25:
			var around := Vector2.from_angle(k * TAU / 24.0)
			coil.append(Vector3(around.x * (0.085 + 0.007 * i), around.y * (0.125 - 0.004 * i), (i - 1.5) * 0.008))
		kit.tube("sand", 0.009, coil, hung, false, 0.85, 0.0, 6)
	for at: Array in [[0.08, "umber"], [0.46, "pad_dark"]]:
		for side: float in [-1.0, 1.0]:
			var glove := on * ShipKit.at(middle + at[0] + side * 0.043, 1.22, 0.05 + 0.006 * side, Vector3(0, 0, side * 0.12))
			SoftParts.rounded_box(kit, at[1], Vector3(0.075, 0.15, 0.045), 0.02, glove, 0.75)
			kit.block("sand", Vector3(0.082, 0.028, 0.052), glove * ShipKit.at(0, 0.072, 0))


## Two seat cushions and a long back pad on a steel frame, and boots under it.
func _ready_bench(kit: WornKit, on: Transform3D, middle: float, long: float) -> void:
	for end: float in [-1.0, 0.0, 1.0]:
		kit.block("gun", Vector3(0.05, 0.34, 0.36), on * ShipKit.at(middle + end * (long / 2.0 - 0.03), 0.17, 0.2))
	kit.block("gun", Vector3(long - 0.01, 0.035, 0.43), on * ShipKit.at(middle, 0.352, 0.225))
	for side: float in [-1.0, 1.0]:
		SoftParts.cushion(kit, "vinyl", Vector3(long / 2.0 - 0.03, 0.1, 0.43), on * ShipKit.at(middle + side * long / 4.0, 0.421, 0.228), true, 0.01, 2)
		SoftParts.rounded_box(kit, "vinyl", Vector3(long / 2.0 - 0.04, 0.34, 0.08), 0.035, on * ShipKit.at(middle + side * long / 4.0, 0.84, 0.048), 0.62)
	# Two pairs, one of them kicked off.
	var boots: Array = [[-0.53, "umber", 0.05], [-0.36, "umber", -0.04], [0.17, "pad_dark", 0.22], [0.42, "pad_dark", -0.3]]
	for boot: Array in boots:
		var at := on * ShipKit.at(middle + boot[0], 0, 0.265, Vector3(0, boot[2], 0))
		var tint: String = boot[1]
		kit.block("rubber", Vector3(0.14, 0.035, 0.29), at * ShipKit.at(0, 0.019, 0.04))
		SoftParts.rounded_box(kit, tint, Vector3(0.132, 0.1, 0.27), 0.045, at * ShipKit.at(0, 0.086, 0.04), 0.7)
		var up := at * ShipKit.at(0, 0.11, -0.025, Vector3(-PI / 2.0, 0, 0))
		kit.turned(tint, [Vector2(0.06, 0.0), Vector2(0.064, 0.1), Vector2(0.072, 0.17), Vector2(0.055, 0.17), Vector2(0.05, 0.12)], up, 0.7, 0.0, 14, true)
		kit.turned("sand", [Vector2(0.074, 0.14), Vector2(0.076, 0.158), Vector2(0.07, 0.166)], up, 0.6, 0.0, 14, true)


## An open rack of two bars, with a helmet for each of three and a warm strip under it.
func _helmet_rack(kit: WornKit, on: Transform3D, middle: float, long: float) -> void:
	const AT := 1.63
	for out: float in [0.07, 0.3]:
		kit.tube("iron", 0.016, [Vector3(middle - long / 2.0 + 0.02, AT, out), Vector3(middle + long / 2.0 - 0.02, AT, out)], on, false, 0.42, 0.45, 10)
	for end: float in [-1.0, 0.0, 1.0]:
		var x := middle + end * (long / 2.0 - 0.02)
		kit.block("gun", Vector3(0.028, 0.03, 0.31), on * ShipKit.at(x, AT - 0.028, 0.16))
		kit.tube("gun", 0.013, [Vector3(x, AT - 0.24, 0.012), Vector3(x, AT - 0.04, 0.26)], on, false, 0.5, 0.3, 8)
		kit.block("gun", Vector3(0.05, 0.34, 0.012), on * ShipKit.at(x, AT - 0.13, 0.008))
	kit.lamp("amber", Vector3(long - 0.2, 0.012, 0.025), on * ShipKit.at(middle, AT - 0.05, 0.3), 0.35)
	var tints: Array[String] = ["sand", "bone", "oxide"]
	for i in 3:
		var at := on * ShipKit.at(middle + (i - 1) * 0.45, AT + 0.016, 0.18, Vector3(0, [0.16, -0.05, -0.2][i], 0))
		var up := at * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0))
		kit.turned("rubber", [Vector2(0.09, 0.0), Vector2(0.125, 0.012), Vector2(0.12, 0.04), Vector2(0.1, 0.045)], up, 0.7, 0.0, 24, true)
		kit.turned(tints[i], [Vector2(0.1, 0.035), Vector2(0.145, 0.08), Vector2(0.162, 0.16), Vector2(0.148, 0.24), Vector2(0.11, 0.3),
			Vector2(0.06, 0.33), Vector2(0.0, 0.338)], up, 0.45, 0.1, 24, true)
		# The window in front, in its collar.
		var face := at * ShipKit.at(0, 0.17, 0.136)
		kit.turned("gun", [Vector2(0.108, 0.0), Vector2(0.108, 0.026), Vector2(0.092, 0.038), Vector2(0.086, 0.03)], face, 0.4, 0.4, 24)
		kit.turned("navy", [Vector2(0.088, 0.024), Vector2(0.066, 0.04), Vector2(0.034, 0.047), Vector2(0.0, 0.049)], face, 0.12, 0.6, 24, true)
		kit.block("iron", Vector3(0.05, 0.035, 0.05), at * ShipKit.at(0.0, 0.335, 0.05))
		kit.lamp("cool", Vector3(0.028, 0.018, 0.006), at * ShipKit.at(0.0, 0.337, 0.078), 0.2)
	kit.name_plate("HELMETS", on * ShipKit.at(middle, 2.33, 0.035), 0.7, "navy")


## A suit on its stand with a patch half sewn on, its right glove off and the thread still in it.
## `on` is the foot of the wall behind it.
func _mended_suit(kit: WornKit, on: Transform3D) -> void:
	const OUT := 0.2
	for turn: float in [0.6, -0.6]:
		kit.block("gun", Vector3(0.42, 0.035, 0.06), on * ShipKit.at(0, 0.02 + (0.004 if turn > 0.0 else 0.0), OUT, Vector3(0, turn, 0)))
	kit.tube("iron", 0.022, [Vector3(0, 0.03, OUT - 0.1), Vector3(0, 1.45, OUT - 0.1), Vector3(0, 1.45, OUT)], on, false, 0.42, 0.45, 10)
	kit.tube("iron", 0.018, [Vector3(-0.18, 1.43, OUT), Vector3(0.18, 1.43, OUT)], on, false, 0.42, 0.45, 8)
	# Body, hips and collar.
	SoftParts.rounded_box(kit, "olive", Vector3(0.36, 0.52, 0.2), 0.09, on * ShipKit.at(0, 1.2, OUT), 0.8, 0.0, 3, Vector3(0.012, 0.0, 0.016))
	SoftParts.rounded_box(kit, "olive", Vector3(0.32, 0.2, 0.19), 0.08, on * ShipKit.at(0, 0.89, OUT), 0.8)
	kit.tube("umber", 0.022, _ring(Vector3(0, 0.97, OUT), 0.165, 0.105), on, false, 0.7, 0.0, 8)
	var neck := on * ShipKit.at(0, 1.45, OUT, Vector3(-PI / 2.0, 0, 0))
	kit.turned("brass", [Vector2(0.115, 0.0), Vector2(0.12, 0.035), Vector2(0.1, 0.055), Vector2(0.082, 0.045), Vector2(0.082, 0.01)], neck, 0.45, 0.4, 24)
	for side: float in [-1.0, 1.0]:
		var arm: Array[Vector3] = [Vector3(side * 0.15, 1.36, OUT), Vector3(side * 0.205, 1.24, OUT), Vector3(side * 0.215, 1.02, OUT + 0.02), Vector3(side * 0.2, 0.82, OUT + 0.04)]
		kit.tube("olive", 0.055, arm, on, false, 0.8, 0.0, 12)
		kit.tube("cream", 0.061, [Vector3(side * 0.203, 0.875, OUT + 0.034), Vector3(side * 0.201, 0.845, OUT + 0.038)], on, false, 0.7, 0.0, 12)
		kit.tube("olive", 0.072, [Vector3(side * 0.085, 0.86, OUT), Vector3(side * 0.095, 0.5, OUT), Vector3(side * 0.1, 0.12, OUT)], on, false, 0.8, 0.0, 12)
		kit.tube("cream", 0.078, [Vector3(side * 0.1, 0.17, OUT), Vector3(side * 0.1, 0.13, OUT)], on, false, 0.7, 0.0, 12)
		kit.tube("rubber", 0.016, [Vector3(side * 0.06, 1.3, OUT + 0.11), Vector3(side * 0.13, 1.16, OUT + 0.15), Vector3(side * 0.1, 1.0, OUT + 0.11)], on, false, 0.6, 0.0, 8)
	# The left glove is on. The right one lies on the tray.
	SoftParts.rounded_box(kit, "umber", Vector3(0.085, 0.14, 0.07), 0.03, on * ShipKit.at(-0.198, 0.755, OUT + 0.048), 0.7)
	kit.block("soot", Vector3(0.07, 0.012, 0.07), on * ShipKit.at(0.2, 0.814, OUT + 0.042))
	SoftParts.rounded_box(kit, "sand", Vector3(0.18, 0.16, 0.06), 0.022, on * ShipKit.at(-0.01, 1.22, OUT + 0.118), 0.6)
	for i in 3:
		kit.dial(0.022, on * ShipKit.at(-0.06 + i * 0.05, 1.235, OUT + 0.151), 0.2 + i * 0.3)
	# The patch on a knee, with stitches down two of its sides.
	var patch := on * ShipKit.at(-0.095, 0.52, OUT + 0.07)
	kit.plate("oxide", Vector2(0.09, 0.11), patch, 0.012, 0.85)
	for k in 5:
		kit.block("paper", Vector3(0.016, 0.005, 0.003), patch * ShipKit.at(-0.038, -0.04 + k * 0.02, 0.0135))
		if k < 3:
			kit.block("paper", Vector3(0.005, 0.016, 0.003), patch * ShipKit.at(-0.022 + k * 0.022, -0.048, 0.0135))
	# A tray on an arm from the pole, with the glove, a reel of thread and the needle.
	kit.tube("iron", 0.012, [Vector3(0, 0.66, OUT - 0.1), Vector3(0.17, 0.66, OUT + 0.14)], on, false, 0.42, 0.45, 8)
	kit.block("umber", Vector3(0.2, 0.018, 0.15), on * ShipKit.at(0.165, 0.68, OUT + 0.14))
	SoftParts.rounded_box(kit, "umber", Vector3(0.14, 0.055, 0.08), 0.025, on * ShipKit.at(0.19, 0.718, OUT + 0.15, Vector3(0, 0.4, 0)), 0.7)
	var reel := on * ShipKit.at(0.095, 0.69, OUT + 0.17, Vector3(-PI / 2.0, 0, 0))
	kit.turned("paper", [Vector2(0.026, 0.0), Vector2(0.026, 0.008), Vector2(0.015, 0.012), Vector2(0.015, 0.038), Vector2(0.026, 0.042), Vector2(0.026, 0.05), Vector2(0.0, 0.05)], reel, 0.6, 0.0, 12)
	kit.tube("paper", 0.003, [Vector3(0.095, 0.73, OUT + 0.17), Vector3(0.02, 0.6, OUT + 0.16), Vector3(-0.075, 0.475, OUT + 0.084)], on, false, 0.8, 0.0, 5)
	kit.tube("steel", 0.0035, [Vector3(-0.095, 0.462, OUT + 0.086), Vector3(-0.055, 0.485, OUT + 0.084)], on, false, 0.3, 0.6, 5)


func _ring(at: Vector3, wide: float, deep: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 25:
		var around := Vector2.from_angle(i * TAU / 24.0)
		out.append(at + Vector3(around.x * wide, 0, around.y * deep))
	return out


## To see that the collar's shut, in a rounded frame. `on` is its middle on the wall.
func _mirror(kit: WornKit, on: Transform3D) -> void:
	SoftParts.rounded_box(kit, "gun", Vector3(0.38, 0.74, 0.04), 0.018, on * ShipKit.at(0, 0, 0.021), 0.5, 0.3)
	var worn_by := kit.wear
	kit.wear = 0.15
	kit.plate("bare", Vector2(0.31, 0.66), on * ShipKit.at(0, 0, 0.042), 0.004, 0.24, 0.8)
	# Two streaks of the lamps in it.
	for streak: Array in [[-0.055, 0.1, 0.028], [0.005, 0.07, 0.012]]:
		kit.block("letters", Vector3(streak[2], 0.3, 0.002), on * ShipKit.at(streak[0], streak[1], 0.05, Vector3(0, 0, -0.5)), 0.1, 0.3)
	kit.wear = worn_by
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.bolt(on * ShipKit.at(x * 0.172, y * 0.35, 0.042), 0.01, 0.008)


## What to look at before going out, with three of the four ticked.
func _check_board(kit: WornKit, on: Transform3D) -> void:
	SoftParts.rounded_box(kit, "umber", Vector3(0.38, 0.52, 0.025), 0.012, on * ShipKit.at(0, 0, 0.0135), 0.7)
	kit.plate("paper", Vector2(0.32, 0.46), on * ShipKit.at(0, -0.008, 0.027), 0.003, 0.9)
	_words(kit, "SUIT CHECK", on * ShipKit.at(0, 0.165, 0.031), 0.05, "ink")
	var lines: Array[String] = ["SEALS", "AIR", "LAMP", "LINE"]
	for i in lines.size():
		var y := 0.075 - i * 0.075
		_words(kit, lines[i], on * ShipKit.at(0.035, y, 0.031), 0.042, "ink")
		kit.block("ink", Vector3(0.034, 0.034, 0.003), on * ShipKit.at(-0.115, y, 0.0318))
		if i < 3:
			kit.block("working", Vector3(0.02, 0.02, 0.003), on * ShipKit.at(-0.115, y, 0.0355))
	kit.block("iron", Vector3(0.12, 0.03, 0.016), on * ShipKit.at(0, 0.235, 0.034))


## A reel with its hose wound on it and the end hung down to a coupling. `on` is its hub on the
## wall, and nothing comes out further than 10 cm.
func _hose_reel(kit: WornKit, on: Transform3D) -> void:
	const RADIUS := 0.19
	kit.turned("gun", [Vector2(RADIUS, 0.0), Vector2(RADIUS, 0.016), Vector2(0.06, 0.022), Vector2(0.06, 0.09), Vector2(0.0, 0.09)], on, 0.5, 0.3, 28)
	for i in 6:
		var coil := PackedVector3Array()
		var wide := 0.155 - 0.033 * (i / 2)
		for k in 33:
			var around := Vector2.from_angle(k * TAU / 32.0) * wide
			coil.append(Vector3(around.x, around.y, 0.038 + 0.034 * (i % 2)))
		kit.tube("rubber", 0.0165, coil, on, false, 0.6, 0.0, 8)
	for i in 3:
		kit.block("oxide", Vector3(2.0 * RADIUS - 0.02, 0.028, 0.006), on * ShipKit.at(0, 0, 0.088 + i * 0.0032, Vector3(0, 0, i * PI / 3.0 + 0.2)))
	kit.turned("brass", [Vector2(0.045, 0.09), Vector2(0.04, 0.1), Vector2(0.0, 0.102)], on, 0.45, 0.4, 16)
	kit.tube("rubber", 0.0165, [Vector3(-0.155, 0, 0.055), Vector3(-0.17, -0.14, 0.05), Vector3(-0.11, -0.27, 0.045), Vector3(-0.11, -0.36, 0.045)], on, false, 0.6, 0.0, 8)
	var end := on * ShipKit.at(-0.11, -0.36, 0.045, Vector3(PI / 2.0, 0, 0))
	kit.turned("brass", [Vector2(0.022, 0.0), Vector2(0.03, 0.008), Vector2(0.03, 0.04), Vector2(0.022, 0.046), Vector2(0.022, 0.07), Vector2(0.012, 0.072), Vector2(0.0, 0.072)], end, 0.45, 0.4, 16)
	kit.block("gun", Vector3(0.075, 0.022, 0.07), on * ShipKit.at(-0.11, -0.385, 0.037))


# --- The round outer door ------------------------------------------------------------------------

## Shut until going outside is decided (#13, #184). Its block is what's solid.
func _outer_door(kit: WornKit) -> void:
	var block: GrayBlock = get_node("OuterDoor")
	block.drawn = false
	var at := block.position
	var place := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(wall_at("port"), at.y, at.z))
	# A wide collar with clamps round it, in the dull ochre of the picture.
	kit.turned("sand", [Vector2(COLLAR, 0.0), Vector2(COLLAR, DEEP - 0.09), Vector2(COLLAR - 0.07, DEEP - 0.01), Vector2(COLLAR - 0.24, DEEP - 0.01),
		Vector2(COLLAR - 0.28, DEEP - 0.05), Vector2(COLLAR - 0.28, 0.1)], place, 0.55, 0.0, 56)
	for i in 20:
		var clamp := place * ShipKit.at(0, 0, 0, Vector3(0, 0, (i + 0.5) * TAU / 20.0)) * ShipKit.at(COLLAR - 0.155, 0, DEEP - 0.012)
		kit.block("gun", Vector3(0.1, 0.05, 0.022), clamp)
	# The leaf, set back in it, with ribs from the window to the edge.
	kit.turned("ash", [Vector2(COLLAR - 0.27, 0.1), Vector2(COLLAR - 0.27, 0.15), Vector2(COLLAR - 0.36, 0.17), Vector2(PORTHOLE + 0.1, 0.2), Vector2(0, 0.2)], place, 0.55, 0.0, 48)
	for i in 8:
		kit.block("gun", Vector3(COLLAR - 0.42 - PORTHOLE, 0.09, 0.05), place * ShipKit.at(0, 0, 0, Vector3(0, 0, (i + 0.5) * TAU / 8.0)) * ShipKit.at((COLLAR - 0.22 + PORTHOLE) / 2.0, 0, 0.195))
	kit.turned("gun", [Vector2(PORTHOLE + 0.13, 0.19), Vector2(PORTHOLE + 0.13, 0.235), Vector2(PORTHOLE + 0.03, 0.26), Vector2(PORTHOLE, 0.215)], place, 0.5, 0.3, 36)
	var shine := WornKit.Shape.new()
	for i in 24:  # A round pane, as fans of four.
		var a := Vector2.from_angle(i * TAU / 24.0) * (PORTHOLE + 0.01)
		var b := Vector2.from_angle((i + 1) * TAU / 24.0) * (PORTHOLE + 0.01)
		shine.quad([Vector3.ZERO, Vector3(a.x, a.y, 0), Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, 0), Vector3(b.x, b.y, 0)], [a, a, b, b], Vector2.ONE)
	kit._add(WornKit.LAMP, shine, place * ShipKit.at(0, 0, 0.216), "cool", 0.0, 0.0, 0.3)
	# The wheel that opens it, and a bar through its spokes.
	var wheel := PackedVector3Array()
	for i in 33:
		var on := Vector2.from_angle(i * TAU / 32.0) * WHEEL
		wheel.append(Vector3(on.x, on.y, 0.272))
	kit.tube("oxide", 0.02, wheel, place, false, 0.5, 0.0, 8)
	for i in 4:
		var on := Vector2.from_angle((i + 0.5) * TAU / 4.0)
		kit.tube("iron", 0.015, [Vector3(on.x * (PORTHOLE + 0.1), on.y * (PORTHOLE + 0.1), 0.23), Vector3(on.x * WHEEL, on.y * WHEEL, 0.272)], place, false, 0.42, 0.45, 8)
	kit.sticker(Vector2(0.5, 0.1), place * ShipKit.at(0, -0.74, 0.225), "warning", "LOCKED")
	# Red says shut, and the lamp for open is dark.
	var wall := flat_wall("port", wall_at("port"), _area.position.y, _area.end.y, 0.0, _top)
	kit.bulkhead_lamp(wall.at(wall.length / 2.0 + 1.3, 2.35, 0.005), "failed", true, 0.045)
	kit.bulkhead_lamp(wall.at(wall.length / 2.0 - 1.3, 2.35, 0.005), "working", false, 0.045)
	for i in 2:
		kit.dial(0.075, wall.at(wall.length / 2.0 + 1.55 + i * 0.22, 1.72, 0.03), [0.8, 0.05][i])


func _words(kit: WornKit, text: String, place: Transform3D, height: float, tint := "letters") -> void:
	var worn_by := kit.wear
	kit.wear = 0.3
	kit.stencil(text, place, height, tint)
	kit.wear = worn_by
