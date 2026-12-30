class_name V2Hold
extends WornRoom
## The hold, two decks tall and the middle of the ship (docs/PLAN.md, V2, 4C): big panels
## (V2Panels) under the galleries, a steel beam along the crew deck's edge, crates of other ships
## strapped down in the fore half and, aft, the cargo lift's place. Under the ceiling is an
## overhead crane, from over the crates to over the lift.
## Compare it with v2_hold.jpg in docs/design/jerry-rig-v2/img/
## (tools/ship_shots.sh --world=jerry_rig_v2 --views=hold).
##
## The galleries (gallery.gd) and the crew deck's aft passage (crew_aft.gd) are open to it, so
## their frames stand in line with these. Their railings are V2Room's.

## The frames' places along the ship: clear of the cabins' doors, the side doors and the switch.
const FRAMES: Array[float] = [-5.6, -3.3, -0.32, 2.15, 3.49, 5.9, 8.2]
## What the bays between the frames are, by the wall and the middle of each along it. No two
## beside each other or across from each other are the same.
const BAYS := {
	"port": {-6.1: "blank", -4.5: "track", -2.1: "service", -0.2: "locker", 4.9: "cables", 7.1: "ribbed", 9.2: "patched"},
	"starboard": {-6.1: "blank", -4.5: "pipes", -2.1: "steel", -0.2: "vent", 4.7: "patched", 7.1: "service", 9.2: "ribbed"},
	"fore": {-2.4: "patched", 2.4: "cables"},
	"aft": {-2.5: "service", 2.2: "steel"},
}
const TEXTS := {"port": {7.1: "HOLD"}, "starboard": {9.2: "2 T"}}
## Each side has a color of its own, to tell them apart.
const PAINTS := {
	"port": {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"},
	"starboard": {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "oxide"},
}
const CEILING_TINTS: Array[String] = ["ash", "putty", "ash", "gun"]
const DECK_PLATES := 1.75
## The beam along the crew deck's edge: how high and how deep.
const EDGE := 0.3
const EDGE_DEEP := 0.11
## Flat wall behind an upright rail, and beside a doorway that has them.
const UPRIGHT := 0.3
const LADDER_SIDE := 2.6
const SWITCH := Vector2(3.63, 4.15)
## Lamps in the ceiling (x, z), and those that burn. Each of these has a light in the scene.
const LAMPS: Array[Vector2] = [Vector2(-1.4, -4.45), Vector2(1.4, 0.92), Vector2(-1.4, 4.71), Vector2(1.4, 7.05)]
const LIT: Array[int] = [0, 1, 3]
## Bars instead of plates along the side walls' feet.
const GRATE := 0.4
const LIFT_EDGE := 0.2
## Where a customer's crate goes (x, z): out of the way from the workshop to the side doors.
const CUSTOMER := Rect2(-3.3, -1.45, 1.2, 1.2)
## The crates by their blocks in the scene: paint, and the ship or place they're from.
const CRATES := {
	"Crates1": ["putty", "KETTLE"], "Crates2": ["olive", "DEPOT 4"], "Crates3": ["navy", "MAGPIE"],
	"Crates4": ["oxide", "KETTLE"], "Crates5": ["bone", "LOT 41"], "Crates6": ["olive", "MAGPIE"],
	"CratesTop": ["oxide", "RUSH"],
}
const STRAP := "wire_brown"
## The crane's beams: how wide, how thick their flanges and webs are, and how far off the middle
## the wheels on them run. Its blocks in the scene have their places and lengths.
const BEAM := Vector2(0.2, 0.03)
const WEB := 0.035
const WHEEL_OFF := 0.068
## How much of each end of a beam its stop takes.
const CRANE_STOP := 0.09
## Where the winch upgrade hangs, along the bridge.
const WINCH_X := 1.0

var _area: Rect2
var _whole: Rect2
var _deck_y := 0.0
var _top := 0.0


func _dress() -> void:
	_area = inner()
	_whole = _area.grow(V2Layout.HALF_WALL)
	_deck_y = V2Layout.data.floors.crew
	_top = V2Layout.top_y(room)
	# In two pieces, so that what's behind the camera isn't drawn. The shell throws the shadows.
	var middle := FRAMES[3]
	for i in 2:
		var kit := WornKit.new(222 + i)
		kit.handles = false
		kit.tidy()
		var fore := _area.position.y if i == 0 else middle
		var aft := middle if i == 0 else _area.end.y
		for side: String in ["port", "starboard"]:
			_side(kit, side, fore, aft)
		_end(kit, "fore" if i == 0 else "aft")
		_ceiling(kit, _whole.position.y if i == 0 else middle, middle if i == 0 else _whole.end.y)
		if i == 0:
			_floor_fore(kit, fore, middle)
			_customers(kit)
			_dress_doorways(kit, _deck_y - EDGE)
		else:
			_floor_aft(kit, middle, aft)
		var mesh := kit.build("Dressing%d" % (i + 1))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
	var cargo := WornKit.new(41)
	cargo.handles = false
	cargo.tidy()
	for block: String in CRATES:
		_crates(cargo, get_node(block), CRATES[block][0], CRATES[block][1])
	add_child(cargo.build("Cargo"))
	_crane()
	_alarm_lenses()


# --- Walls -----------------------------------------------------------------------------------

func _side(kit: WornKit, side: String, fore: float, aft: float) -> void:
	var at := wall_at(side)
	var under := _deck_y - EDGE
	var corners: Array[Vector2] = [Vector2(_area.position.y, _area.position.y + UPRIGHT), Vector2(_area.end.y - UPRIGHT, _area.end.y)]
	for corner in corners:
		if corner.x >= fore - 0.01 and corner.y <= aft + 0.01:
			_flat_to_deck(kit, flat_wall(side, at, corner.x, corner.y, 0.0, _deck_y), ["ash"])
	var taken := door_spans(side)
	taken.append_array(corners)
	if side == "port":
		taken.append(SWITCH)
		if SWITCH.x >= fore and SWITCH.y <= aft:
			flat_plates(kit, flat_wall(side, at, SWITCH.x, SWITCH.y, 0.0, under), ["ash"])
	var framed: Array[Vector2] = []
	for z in FRAMES:
		var here := Vector2(z - BANDS[0].x / 2.0, z + BANDS[0].x / 2.0)
		if not door_spans(side).any(func(door: Vector2) -> bool: return here.x < door.y and here.y > door.x):
			framed.append(here)
	for free in between(fore, aft, taken + framed):
		_bay(kit, side, flat_wall(side, at, free.x, free.y, 0.0, under), (free.x + free.y) / 2.0)
	for one in framed:
		if one.x >= fore and one.y <= aft:
			_post(kit, flat_wall(side, at, one.x, one.y, 0.0, under))
	_edge(kit, flat_wall(side, at, maxf(fore, corners[0].y), minf(aft, corners[1].x), under, _deck_y))
	var across := signf(at)
	kit.plate("deck_dark", Vector2(V2Layout.HALF_WALL, aft - fore + V2Layout.HALF_WALL),
		ShipKit.at(at + across * V2Layout.HALF_WALL / 2.0, _deck_y - 0.01, (fore + aft + (V2Layout.HALF_WALL if aft == _area.end.y else -V2Layout.HALF_WALL)) / 2.0, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.5)


func _bay(kit: WornKit, side: String, on: ShipKit.Wall, middle: float) -> void:
	if on.length < 0.65:  # A sliver between a frame and a doorway.
		flat_plates(kit, on, ["ash"])
		return
	V2Panels.bay(kit, on, nearest(BAYS[side], middle), PAINTS.get(side, PAINTS.port), TEXTS.get(side, {}).get(nearest_key(BAYS[side], middle), ""))


## What a table by places along a wall has for the one closest to `at`.
static func nearest(table: Dictionary, at: float) -> String:
	return table[nearest_key(table, at)]


static func nearest_key(table: Dictionary, at: float) -> float:
	var best: float = table.keys()[0]
	for key: float in table:
		if absf(key - at) < absf(best - at):
			best = key
	return best


## The fore or the aft wall. Behind the uprights and the ladder it's flat.
func _end(kit: WornKit, side: String) -> void:
	var at := wall_at(side)
	var under := _deck_y - EDGE
	var door := door_spans(side)[0]
	var from := _area.position.x
	var to := _area.end.x
	var beam_to := to - UPRIGHT
	var flat: Array[Vector2] = [Vector2(from, from + UPRIGHT)]
	if side == "aft":
		beam_to = LADDER_SIDE
		_behind_ladder(kit, flat_wall(side, at, LADDER_SIDE, to, 0.0, _deck_y))
	else:
		flat.append(Vector2(beam_to, to))
	for one in flat:
		_flat_to_deck(kit, flat_wall(side, at, one.x, one.y, 0.0, _deck_y), ["ash"])
	var beside: Array[Vector2] = [Vector2(door.x - UPRIGHT, door.x), Vector2(door.y, door.y + UPRIGHT)]
	for one in beside:
		flat_plates(kit, flat_wall(side, at, one.x, one.y, 0.0, under), ["ash"])
	for free in between(from + UPRIGHT, beam_to, [Vector2(beside[0].x, beside[1].y)] as Array[Vector2]):
		_bay(kit, side, flat_wall(side, at, free.x, free.y, 0.0, under), (free.x + free.y) / 2.0)
	_edge(kit, flat_wall(side, at, from + UPRIGHT, beam_to, under, _deck_y))
	kit.plate("deck_dark", Vector2(_area.size.x, V2Layout.HALF_WALL),
		ShipKit.at(0, _deck_y - 0.01, at + (-1.0 if side == "fore" else 1.0) * V2Layout.HALF_WALL / 2.0, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.5)


## Flat plates reaching up to the crew deck, with dark backing stopped 15 mm below the slab top.
static func _flat_to_deck(kit: WornKit, on: ShipKit.Wall, tints: Array[String], size := 1.2) -> void:
	const DEPTH := 0.015
	backing(kit, _strip(on, 0.0, on.height - 0.015))
	var count := maxi(1, roundi(on.length / size))
	var wide := on.length / count
	for i in count:
		var place := on.at((i + 0.5) * wide, on.height / 2.0)
		var plate := Vector2(wide, on.height) - Vector2.ONE * WornKit.GAP
		kit.plate(tints[i % tints.size()], plate, place, DEPTH)
		kit.bolts(place * ShipKit.at(0, 0, DEPTH), plate, 0.035, 0.009)


## Its uprights stand only 5 cm off the wall.
func _behind_ladder(kit: WornKit, on: ShipKit.Wall) -> void:
	backing(kit, _strip(on, 0.0, on.height - 0.015))
	kit.plate("ash", Vector2(on.length, on.height) - Vector2.ONE * WornKit.GAP, on.at(on.length / 2.0, on.height / 2.0), 0.008)


## Two bands up the wall, in line with the galleries' frames.
func _post(kit: WornKit, on: ShipKit.Wall) -> void:
	backing(kit, on)
	for band in BANDS:
		kit.block("gun", Vector3(band.x, on.height, band.y), on.at(on.length / 2.0, on.height / 2.0, band.y / 2.0))
	for i in 5:
		for way: float in [-1.0, 1.0]:
			kit.bolt(on.at(on.length / 2.0 + way * 0.115, 0.3 + i * (on.height - 0.6) / 4.0, BANDS[0].y), 0.012)


## A steel beam on its side along the edge of the deck over the wall.
func _edge(kit: WornKit, on: ShipKit.Wall) -> void:
	const FLANGE := 0.035
	const WEB := 0.03
	kit.plate("gun", Vector2(on.length, on.height - 2.0 * FLANGE), on.at(on.length / 2.0, on.height / 2.0), WEB)
	for y: float in [FLANGE / 2.0, on.height - FLANGE / 2.0]:
		kit.block("gun", Vector3(on.length, FLANGE, EDGE_DEEP), on.at(on.length / 2.0, y, EDGE_DEEP / 2.0))
	var count := maxi(1, roundi(on.length / 0.9))
	var stiff_d := EDGE_DEEP * 0.9 - WEB
	for i in count + 1:
		kit.block("gun", Vector3(0.02, on.height - 2.0 * FLANGE, stiff_d), on.at(lerpf(0.015, on.length - 0.015, float(i) / count), on.height / 2.0, WEB + stiff_d / 2.0))


# --- Over and under ----------------------------------------------------------------------------

func _ceiling(kit: WornKit, fore: float, aft: float) -> void:
	var trays: Array[Vector2] = []
	for lamp in LAMPS:
		if lamp.y > fore and lamp.y < aft:
			trays.append(lamp)
			lamp_tray(kit, Vector3(lamp.x, _top, lamp.y), LAMPS.find(lamp) in LIT)
	V2Panels.ceiling(kit, Rect2(_whole.position.x, fore, _whole.size.x, aft - fore), _top, trays, CEILING_TINTS, Vector2(2.4, 2.2))
	var trim_a := maxf(fore, _whole.position.y + 0.165)
	var trim_b := minf(aft, _whole.end.y - 0.165)
	if trim_b > trim_a:
		for side: float in [-1.0, 1.0]:  # The other half of this is the gallery's.
			kit.block("gun", Vector3(0.05, 0.06, trim_b - trim_a), ShipKit.at(side * (_whole.end.x - 0.025), _top - 0.03, (trim_a + trim_b) / 2.0))
	for z in FRAMES:
		if z >= fore and z < aft:
			for band in BANDS:
				kit.block("gun", Vector3(_whole.size.x, band.y, band.x), ShipKit.at(0, _top - band.y / 2.0, z))


## The gratings along the side walls, and plates between them.
func _floor_fore(kit: WornKit, fore: float, aft: float) -> void:
	_gratings(kit, fore, aft)
	kit.deck(Rect2(_area.position.x + GRATE, fore, _area.size.x - 2.0 * GRATE, aft - fore), 0.0, DECK_PLATES)


## Round the cargo lift's place. The platform in it and what moves with it are CargoLift's.
func _floor_aft(kit: WornKit, fore: float, aft: float) -> void:
	var lift: Dictionary = V2Layout.data.lift
	var place := Rect2(lift.x0, lift.z0, lift.x1 - lift.x0, lift.z1 - lift.z0)
	var rim := place.grow(LIFT_EDGE)
	var from := _area.position.x + GRATE
	var to := _area.end.x - GRATE
	# The dark under the plates, round the opening.
	for under: Rect2 in [Rect2(from, fore, to - from, place.position.y - fore), Rect2(from, place.end.y, to - from, aft - place.end.y),
			Rect2(from, place.position.y, place.position.x - from, place.size.y), Rect2(place.end.x, place.position.y, to - place.end.x, place.size.y)]:
		if under.size.x > 0.0 and under.size.y > 0.0:
			kit.plate("soot", under.size, ShipKit.at(under.get_center().x, -0.07, under.get_center().y, Vector3(-PI / 2.0, 0, 0)), 0.01, 0.8)
	# The floor's cut sides, down to where the lift's lining starts.
	var cut := V2Room.SLAB - 0.03
	for way: float in [-1.0, 1.0]:
		for side: Array in [[place.size.y - 0.03, Vector3(place.get_center().x + way * place.size.x / 2.0, -0.03 - cut / 2.0, place.get_center().y), -way * PI / 2.0],
				[place.size.x, Vector3(place.get_center().x, -0.03 - cut / 2.0, place.get_center().y + way * place.size.y / 2.0), PI if way > 0.0 else 0.0]]:
			kit.plate("gun", Vector2(side[0], cut), Transform3D(Basis(Vector3.UP, side[2]), side[1]), 0.012, 0.6)
	_gratings(kit, fore, aft)
	kit.deck(Rect2(from, fore, to - from, rim.position.y - fore), 0.0, DECK_PLATES)
	kit.deck(Rect2(from, rim.position.y, rim.position.x - from, rim.size.y), 0.0, DECK_PLATES)
	kit.deck(Rect2(rim.end.x, rim.position.y, to - rim.end.x, rim.size.y), 0.0, DECK_PLATES)
	kit.deck(Rect2(from, rim.end.y, to - from, aft - rim.end.y), 0.0, DECK_PLATES)
	# Its edge, in stripes on steel.
	var middle := rim.get_center()
	for way: float in [-1.0, 1.0]:
		for bar: Array in [
				[Vector2(rim.size.x, LIFT_EDGE), Vector2(0, way * (rim.size.y - LIFT_EDGE) / 2.0), 0.0],
				[Vector2(place.size.y, LIFT_EDGE), Vector2(way * (rim.size.x - LIFT_EDGE) / 2.0, 0), PI / 2.0]]:
			var on := ShipKit.at(middle.x + bar[1].x, -0.03, middle.y + bar[1].y) * Transform3D(Basis(Vector3.UP, bar[2]) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
			kit.plate("gun", bar[0], on, 0.03)
			kit.hazard(bar[0] - Vector2(0.02, 0.05), on * ShipKit.at(0, 0, 0.03))


func _gratings(kit: WornKit, fore: float, aft: float) -> void:
	for x: float in [_area.position.x, _area.end.x - GRATE]:
		grated(kit, Rect2(x, fore, GRATE, aft - fore), 0.0)


## Corners sprayed on the floor, and what goes there.
func _customers(kit: WornKit) -> void:
	const MARK := Vector2(0.3, 0.05)
	var on := ShipKit.at(CUSTOMER.get_center().x, 0.016, CUSTOMER.get_center().y, Vector3(-PI / 2.0, 0, 0))
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var corner := CUSTOMER.size * Vector2(x, y) / 2.0
			kit.plate("letters", MARK, on * ShipKit.at(corner.x - x * MARK.x / 2.0, corner.y - y * MARK.y / 2.0, 0), 0.003)
			kit.plate("letters", Vector2(MARK.y, MARK.x - MARK.y), on * ShipKit.at(corner.x - x * MARK.y / 2.0, corner.y - y * (MARK.x + MARK.y) / 2.0, 0), 0.003)
	var turned := on * ShipKit.at(0, 0, 0, Vector3(0, 0, PI / 2.0))
	kit.stencil("CONSIGNED", turned * ShipKit.at(0, 0.1, 0), 0.12)
	kit.stencil("CARGO", turned * ShipKit.at(0, -0.1, 0), 0.12)


# --- Cargo and the crane --------------------------------------------------------------------------

## In the place of a block, two on top of each other if it's a high one, under two straps.
func _crates(kit: WornKit, block: GrayBlock, tint: String, text: String) -> void:
	block.drawn = false
	var size := block.size
	var count := 2 if size.y > 1.5 else 1
	var high := size.y / count
	for i in count:
		_crate(kit, Vector3(size.x, high, size.z) - Vector3(0, 0.012, 0) * (count - 1),
			block.transform * ShipKit.at(0, (i + 0.5) * high - size.y / 2.0, 0), tint if i == 0 else "putty", text)
	for z: float in [-0.36, 0.36]:
		var on := block.transform * ShipKit.at(0, 0, z * size.z)
		kit.block(STRAP, Vector3(size.x + 0.012, 0.008, 0.06), on * ShipKit.at(0, size.y / 2.0 + 0.003, 0), 0.8)
		for x: float in [-1.0, 1.0]:
			kit.block(STRAP, Vector3(0.008, size.y, 0.06), on * ShipKit.at(x * (size.x / 2.0 + 0.003), 0, 0), 0.8)
			kit.block("iron", Vector3(0.014, 0.1, 0.085), on * ShipKit.at(x * (size.x / 2.0 + 0.004), -size.y * 0.08, 0), 0.42, 0.45)
			if block.position.y - size.y / 2.0 < 0.05:
				kit.plate("iron", Vector2(0.1, 0.108), on * ShipKit.at(x * (size.x / 2.0 + 0.04), -size.y / 2.0, 0, Vector3(-PI / 2.0, 0, 0)), 0.02, 0.42, 0.45)


## A box in a frame, with its name on all four sides.
func _crate(kit: WornKit, size: Vector3, place: Transform3D, tint: String, text: String) -> void:
	const FRAME := 0.075
	const IN := 0.03
	kit.block(tint, size - Vector3.ONE * 2.0 * IN, place)
	for i in 4:
		var a := -1.0 if i < 2 else 1.0
		var b := -1.0 if i % 2 == 0 else 1.0
		kit.block("gun", Vector3(FRAME, size.y, FRAME), place * ShipKit.at(a * (size.x - FRAME) / 2.0, 0, b * (size.z - FRAME) / 2.0))
		kit.block("gun", Vector3(size.x - 2.0 * FRAME, FRAME, FRAME), place * ShipKit.at(0, a * (size.y - FRAME) / 2.0, b * (size.z - FRAME) / 2.0))
		kit.block("gun", Vector3(FRAME, FRAME, size.z - 2.0 * FRAME), place * ShipKit.at(a * (size.x - FRAME) / 2.0, b * (size.y - FRAME) / 2.0, 0))
	for turn in 4:
		var wide := size.x if turn % 2 == 0 else size.z
		var deep := size.z if turn % 2 == 0 else size.x
		var face := place * Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3.ZERO) * ShipKit.at(0, 0, deep / 2.0 - IN)
		var clear := size.y - 2.0 * FRAME
		for y: float in [-0.36, 0.36]:
			kit.plate(tint, Vector2(wide - 2.0 * FRAME, clear * 0.13), face * ShipKit.at(0, y * clear, 0), 0.016)
		kit.stencil(text, face, minf(clear * 0.3, wide * 0.6 / (text.length() * 0.78)), "letters", true)


## An overhead travelling crane: two runways along the hold, a bridge that rolls along them on a
## carriage at each end, and the hoist on its trolley, which goes from side to side under the
## bridge. It's parked over the lift and moves nothing yet. The blocks round it are what's solid.
func _crane() -> void:
	var kit := WornKit.new(7)
	kit.tidy()
	# The beams and the cable throw no shadows: they're as high as the lamps, and the rails beside them and the
	# aft passage would be in the dark.
	var beams := WornKit.new(8)
	beams.tidy()
	var bridge: GrayBlock = get_node("CraneBridge")
	bridge.drawn = false
	for side: String in ["Port", "Starboard"]:
		_runway(beams, get_node("CraneRunway" + side))
		_carriage(kit, get_node("CraneCarriage" + side))
	# Turned, so that its length is along Z like a runway's.
	var size := Vector3(BEAM.x, bridge.size.y - 0.02, bridge.size.x)
	var on := bridge.transform * ShipKit.at(0, 0.01, 0, Vector3(0, PI / 2.0, 0))
	_beam(beams, size, on)
	for end: float in [-1.0, 1.0]:  # Stops, so that the trolley stays on.
		var stop := on * ShipKit.at(0, 0.1 - size.y / 2.0, end * (size.z - CRANE_STOP) / 2.0)
		kit.block("gun", Vector3(BEAM.x + 0.04, 0.16, CRANE_STOP - 0.03), stop)
		kit.block("rubber", Vector3(BEAM.x - 0.02, 0.07, 0.03), stop * ShipKit.at(0, 0, -end * (CRANE_STOP / 2.0 - 0.015)), 0.9)
	var hoist: GrayBlock = get_node("CraneHoist")
	_hoist(kit, hoist, bridge.position.y - bridge.size.y / 2.0 + 0.02)
	# The hoist's cable, in loops along the back of the bridge.
	const LOOPS := 5
	var from := Vector3(hoist.position.x + hoist.size.x / 2.0, bridge.position.y + 0.09, bridge.position.z + BEAM.x / 2.0 + 0.015)
	var to := Vector3(bridge.position.x + bridge.size.x / 2.0 - 0.3, from.y, from.z)
	for i in LOOPS:
		beams.cable(from.lerp(to, float(i) / LOOPS), from.lerp(to, (i + 1.0) / LOOPS), 0.13)
	beams.stencil("2 T", bridge.transform * ShipKit.at(0.0, 0.01, -WEB / 2.0, Vector3(0, PI, 0)), 0.14, "ink")
	add_child(kit.build("Crane"))
	var mesh := beams.build("CraneBeams")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	# Where today's winch goes: on the bridge's fore side, where the trolley still gets past it.
	var place := bridge.transform * ShipKit.at(WINCH_X, 0.01, -BEAM.x / 2.0, Vector3(0, PI, 0))
	var mounts := ShipKit.new()
	mounts.upgrade("winch", mounts.mount("Cargo winch", Vector2(0.7, 0.24), place), _winch(place * ShipKit.at(0, 0.13, 0.26)))
	add_child(mounts.build("Mounts"))


## An I-beam along its transform's Z, with wheel tracks worn bright on its lower flange and
## gussets over them.
func _beam(kit: WornKit, size: Vector3, on: Transform3D) -> void:
	const PAINT := "sand"
	const GUSSET := 0.08
	var half := size.y / 2.0
	for y: float in [BEAM.y / 2.0 - half, half - BEAM.y / 2.0]:
		kit.block(PAINT, Vector3(size.x, BEAM.y, size.z), on * ShipKit.at(0, y, 0))
	kit.block(PAINT, Vector3(WEB, size.y - 2.0 * BEAM.y, size.z), on)
	var count := roundi(size.z)
	for side: float in [-1.0, 1.0]:
		kit.block("bare", Vector3(0.05, 0.004, size.z - 0.1), on * ShipKit.at(side * WHEEL_OFF, BEAM.y - half + 0.001, 0), 0.35, 0.6)
		for i in count + 1:
			kit.block(PAINT, Vector3((size.x - WEB) / 2.0 - 0.01, GUSSET, 0.02),
				on * ShipKit.at(side * (size.x + WEB) / 4.0, half - BEAM.y - GUSSET / 2.0, lerpf(0.02 - size.z / 2.0, size.z / 2.0 - 0.02, float(i) / count)))


## Hung from the frames, with a stop at each end.
func _runway(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var at := block.position
	var long := block.size.z
	var low := at.y - block.size.y / 2.0 + 0.02
	var high := _top - 0.12
	_beam(kit, Vector3(BEAM.x, high - low, long), ShipKit.at(at.x, (low + high) / 2.0, at.z))
	for z in FRAMES:
		kit.block("gun", Vector3(0.26, _top - high, 0.3), ShipKit.at(at.x, (_top + high) / 2.0, z))
	for end: float in [-1.0, 1.0]:
		var stop := ShipKit.at(at.x, low + 0.11, at.z + end * (long - CRANE_STOP) / 2.0)
		kit.block("gun", Vector3(0.28, 0.2, CRANE_STOP - 0.03), stop)
		kit.block("rubber", Vector3(0.2, 0.09, 0.03), stop * ShipKit.at(0, 0, -end * (CRANE_STOP / 2.0 - 0.015)), 0.9)
	for z: float in [-4.0, 3.0]:
		for side: float in [-1.0, 1.0]:
			kit.stencil("2 T", ShipKit.at(at.x + side * WEB / 2.0, (low + high) / 2.0 - 0.02, z, Vector3(0, side * PI / 2.0, 0)), 0.13, "ink")


## Under a runway and on top of the bridge's end: four wheels on the runway's lower flange, each
## on an arm.
func _carriage(kit: WornKit, block: GrayBlock) -> void:
	const WHEEL := 0.08
	const SILL := 0.07
	block.drawn = false
	var under := block.transform * ShipKit.at(0, -block.size.y / 2.0, 0)
	var runway: GrayBlock = get_node(String(block.name).replace("Carriage", "Runway"))
	var track := runway.position.y - runway.size.y / 2.0 + 0.02 + BEAM.y - under.origin.y
	kit.block("oxide", Vector3(0.3, SILL, block.size.z - 0.08), under * ShipKit.at(0, SILL / 2.0, 0))
	for end: float in [-1.0, 1.0]:
		kit.block("rubber", Vector3(0.18, 0.06, 0.04), under * ShipKit.at(0, SILL / 2.0, end * (block.size.z / 2.0 - 0.02)), 0.9)
		for side: float in [-1.0, 1.0]:
			var axle := under * ShipKit.at(0, track + WHEEL, end * (block.size.z / 2.0 - 0.17))
			_wheel(kit, axle * ShipKit.at(side * WHEEL_OFF, 0, 0, Vector3(0, side * PI / 2.0, 0)), WHEEL)
			kit.block("oxide", Vector3(0.022, track + WHEEL + 0.02 - SILL, 0.07), under * ShipKit.at(side * 0.133, (SILL + track + WHEEL + 0.02) / 2.0, axle.origin.z - under.origin.z))
			kit.bolt(axle * ShipKit.at(side * 0.144, 0, 0, Vector3(0, side * PI / 2.0, 0)), 0.024, 0.014)


## A steel wheel round its transform's Z.
func _wheel(kit: WornKit, place: Transform3D, radius: float) -> void:
	const WIDE := 0.05
	kit.turned("bare", PackedVector2Array([Vector2(0, -WIDE / 2.0), Vector2(radius, -WIDE / 2.0), Vector2(radius, WIDE / 2.0), Vector2(0, WIDE / 2.0)]), place, 0.4, 0.6, 16)


## The trolley's wheels on the bridge's lower flange, whose underside is at `flange`, its drum, and
## the hook pulled right up.
func _hoist(kit: WornKit, block: GrayBlock, flange: float) -> void:
	const WHEEL := 0.05
	block.drawn = false
	var top := block.transform * ShipKit.at(0, block.size.y / 2.0, 0)
	var axle := flange + BEAM.y + WHEEL - top.origin.y
	for x: float in [-0.2, 0.2]:
		for z: float in [-1.0, 1.0]:
			_wheel(kit, top * ShipKit.at(x, axle, z * WHEEL_OFF, Vector3(0, 0.0 if z > 0.0 else PI, 0)), WHEEL)
			kit.block("gun", Vector3(0.05, axle + 0.08, 0.02), top * ShipKit.at(x, (axle - 0.04) / 2.0, z * 0.125))
			kit.bolt(top * ShipKit.at(x, axle, z * 0.135, Vector3(0, 0.0 if z > 0.0 else PI, 0)), 0.018, 0.01)
	kit.block("oxide", Vector3(0.55, 0.2, 0.3), top * ShipKit.at(0, -0.14, 0))
	kit.block("gun", Vector3(0.1, 0.16, 0.24), top * ShipKit.at(0.23, -0.15, 0))
	for z: float in [-1.0, 1.0]:
		kit.sticker(Vector2(0.2, 0.06), top * ShipKit.at(-0.06, -0.13, z * 0.15, Vector3(0, 0.0 if z > 0.0 else PI, 0)), "paper", "motor gone")
	for x: float in [-0.05, 0.05]:
		kit.tube("iron", 0.008, [Vector3(x, -0.24, 0), Vector3(x, -0.3, 0)], top, false, 0.42, 0.45, 6)
	kit.block("gun", Vector3(0.2, 0.09, 0.1), top * ShipKit.at(0, -0.34, 0))
	_hook(kit, top * ShipKit.at(0, -0.385, 0), 0.05)


## An open hook that hangs from `place`, `radius` wide.
func _hook(kit: WornKit, place: Transform3D, radius: float) -> void:
	var bend := PackedVector3Array([Vector3.ZERO])
	for i in 9:
		var on := Vector2.from_angle(PI / 2.0 - i / 8.0 * PI * 1.4) * radius
		bend.append(Vector3(on.x, on.y - radius * 1.5, 0))
	kit.tube("iron", radius * 0.28, bend, place, false, 0.42, 0.45, 8)


## Today's winch (CargoRoom) in worn paint, on a shorter cable: it hangs where people drift.
## `on` is the middle of its top.
func _winch(on: Transform3D) -> Node3D:
	const CABLE := 0.45
	const HOUSING := Vector3(0.6, 0.26, 0.4)
	var kit := WornKit.new(9)
	kit.block("petrol", HOUSING, on * ShipKit.at(0, -HOUSING.y / 2.0, 0))
	kit.block("gun", Vector3(0.5, 0.1, 0.07), on * ShipKit.at(0, -0.07, -HOUSING.z / 2.0 - 0.03))  # Over the trolley's wheels.
	kit.tube("brass", 0.1, [Vector3(-0.23, -0.3, 0), Vector3(0.23, -0.3, 0)], on, false, 0.4, 0.45, 16)
	kit.tube("iron", 0.012, [Vector3(0, -0.38, 0), Vector3(0, -0.4 - CABLE, 0)], on, false, 0.42, 0.45, 8)
	_hook(kit, on * ShipKit.at(0, -0.4 - CABLE, 0), 0.08)
	kit.solid(HOUSING, on * ShipKit.at(0, -HOUSING.y / 2.0, 0))
	kit.solid(Vector3(0.46, 0.16, 0.2), on * ShipKit.at(0, -0.33, 0))
	kit.solid(Vector3(0.06, CABLE, 0.06), on * ShipKit.at(0, -0.4 - CABLE / 2.0, 0))
	kit.solid(Vector3(0.21, 0.23, 0.06), on * ShipKit.at(0, -0.4 - CABLE - 0.11, 0))
	return kit.build("Winch")
