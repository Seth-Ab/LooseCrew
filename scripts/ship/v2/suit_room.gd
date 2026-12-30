extends WornRoom
## The main deck's suit room, which is the ship's airlock too (docs/PLAN.md, V2, 4H): where the
## crew suits up to go outside, and where whatever comes in from there lands. One long room with
## its corners cut off, across the ship: the round outer door fills the port end, in front of it
## is a marked place for what's brought in, six bays for suits stand along the wall across from
## the way in, and by the outer door are a bench and the maintenance terminal. The door to the
## fore passage is the airlock's inner one. Compare it with v2_airlock.jpg in
## docs/design/jerry-rig-v2/img/ (tools/ship_shots.sh --world=jerry_rig_v2 --views=suit-door).
##
## What's solid is the layout's shell and slopes and the GrayBlocks in the scene, which this
## draws over. Orange stays for doorways and yellow for grab rails.

const PAINT := {"main": "putty", "lower": "ash", "kick": "alloy", "header": "ash", "accent": "petrol"}
const SLOPE_TINT := "putty"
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
	V2Panels.bay(kit, flat_wall("starboard", starboard, _area.position.y, closet.x, 0.0, _top), "locker", PAINT, "")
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
	kit.sticker(Vector2(0.5, 0.1), place * ShipKit.at(0, -0.74, 0.225), "warning", "SHUT - LOCKED")
	# Red says shut, and the lamp for open is dark.
	var wall := flat_wall("port", wall_at("port"), _area.position.y, _area.end.y, 0.0, _top)
	kit.bulkhead_lamp(wall.at(wall.length / 2.0 + 1.3, 2.35, 0.005), "failed", true, 0.045)
	kit.bulkhead_lamp(wall.at(wall.length / 2.0 - 1.3, 2.35, 0.005), "working", false, 0.045)
	for i in 2:
		kit.dial(0.075, wall.at(wall.length / 2.0 + 1.55 + i * 0.22, 1.72, 0.03), [0.8, 0.05][i])


func _words(kit: WornKit, text: String, place: Transform3D, height: float) -> void:
	var worn_by := kit.wear
	kit.wear = 0.3
	kit.stencil(text, place, height)
	kit.wear = worn_by
