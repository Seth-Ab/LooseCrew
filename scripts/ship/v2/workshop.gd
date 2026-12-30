extends WornRoom
## The main deck's workshop, between the bow and the hold (docs/PLAN.md, V2, 4D): a bench in the
## middle under a low lamp, the spares on both sides of the way to the bow, each place with its
## name, a wall of tools, and in the aft port corner the counter with the tap, where spent
## cartridges get rinsed. The cradle, the pump and the hose on it are nodes in workshop.tscn.
## There's no picture of this room: its shelves are store.jpg's (docs/design/jerry-rig-v2/img/).
##
## What's solid is the layout's shell and the GrayBlocks in the scene, which this draws over.

const PAINT := {"main": "bone", "lower": "putty", "kick": "alloy", "header": "ash", "accent": "petrol"}
const CEILING_TINTS: Array[String] = ["ash", "putty", "gun"]
## Lamps in the ceiling (x, z). Each has a light in the scene.
const LAMPS: Array[Vector2] = [Vector2(0, -12.55), Vector2(0, -8.25)]
## Ribs flanking the side doorways (z), clear of both ceiling lamp trays.
const RIBS: Array[float] = [-11.69, -9.31]
## What's over the rail beside the side doors, fore and aft of them.
const SIDES := {"port": ["patched", "moulded"], "starboard": ["steel", "bone"]}
const SHELF_NAMES := {"ShelfPort": {-2.7: "AIR TANKS"}, "ShelfStarboard": {1.7: "CARTRIDGES", 2.8: "HOOK"}}
const WORKTOP := 0.05

var _area: Rect2
var _top := 0.0


func _dress() -> void:
	_area = inner()
	_top = V2Layout.top_y(room)
	var kit := WornKit.new(224)
	kit.handles = false
	kit.tidy()
	for side: String in SIDES:
		_side(kit, side)
	_fore(kit)
	_aft(kit)
	_ceiling(kit)
	kit.deck(Rect2(_area.position, _area.size), 0.0, 1.5)
	_dress_doorways(kit, _top)
	var walls := kit.build("Dressing")
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(walls)
	var things := WornKit.new(225)
	things.handles = false
	things.tidy()
	_bench(things)
	for shelf: String in SHELF_NAMES:
		_shelf(things, get_node(shelf))
	_counter(things)
	_lamp(things)
	add_child(things.build("Furniture"))
	_alarm_lenses()


# --- Walls -----------------------------------------------------------------------------------

## Flat behind the rail. Panels end cleanly at the ribs on both sides; pipes and the starboard
## slope meet the ribs beside the doorway and the fore/aft walls, with nothing ending in midair.
func _side(kit: WornKit, side: String) -> void:
	var whole := flat_wall(side, wall_at(side), _area.position.y, _area.end.y, 0.0, _top)
	var rib_spans: Array[Vector2] = []
	for z in RIBS:
		rib_spans.append(Vector2(z - BANDS[0].x / 2.0, z + BANDS[0].x / 2.0))
	var free := between(_area.position.y, _area.end.y, door_spans(side) + rib_spans)
	for i in free.size():
		var wall_high := _top - SLOPE - (0.02 if side == "starboard" else 0.0)
		if side == "starboard":
			backing(kit, flat_wall(side, wall_at(side), free[i].x, free[i].y, wall_high, _top - SLOPE))
		V2Panels.railed(kit, flat_wall(side, wall_at(side), free[i].x, free[i].y, 0.0, wall_high), SIDES[side][i], PAINT)
		var over := flat_wall(side, wall_at(side), free[i].x, free[i].y, 0.0, _top)
		if side == "starboard":
			V2Panels.slope(kit, slope_wall(over), "plain", "putty")
		else:
			var p_from := free[i].x + (V2Panels.DEPTH if i == 0 else 0.0)
			var p_to := free[i].y - (V2Panels.DEPTH if i == free.size() - 1 else 0.0)
			backing(kit, flat_wall(side, wall_at(side), free[i].x, free[i].y, _top - SLOPE, _top))
			for k in PIPES.size():
				var y := _top - PIPES[k].y
				var po := flat_wall(side, wall_at(side), p_from, p_to, 0.0, _top)
				kit.duct([po.at(0, y, PIPES[k].x).origin, po.at(po.length, y, PIPES[k].x).origin], PIPE, PIPE_TINTS[k])
	for z in RIBS:
		var band_wall := flat_wall(side, wall_at(side), z - BANDS[0].x / 2.0, z + BANDS[0].x / 2.0, 0.0, _top)
		flat_plates(kit, band_wall, ["ash"])
		var x := z - _area.position.y if side == "starboard" else _area.end.y - z
		var into := whole.frame.basis.z
		var place := Transform3D(Basis(into, Vector3.UP, into.cross(Vector3.UP)), whole.at(x, 0).origin)
		# Lower leg from the floor up to the grab rail band, then upper frame from over the rail across the ceiling.
		var d0 := BANDS[0].y
		var d1 := BANDS[1].y
		kit.prism("gun", [Vector2(0, 0), Vector2(d0, 0), Vector2(d0, V2Panels.HAND.x), Vector2(0, V2Panels.HAND.x)], BANDS[0].x, place)
		kit.prism("gun", [Vector2(d0, 0), Vector2(d1, 0), Vector2(d1, V2Panels.HAND.x), Vector2(d0, V2Panels.HAND.x)], BANDS[1].x, place)
		for side_b: float in [-1.0, 1.0]:
			kit.bolt(whole.at(x + side_b * 0.115, 0.35, d0), 0.012)
			kit.bolt(whole.at(x + side_b * 0.115, 0.72, d0), 0.012)
		frame(kit, whole, x, _area.size.x / 2.0, SLOPE, V2Panels.HAND.y)


## Behind the shelves: plain, so that the names are the clearest thing there.
func _fore(kit: WornKit) -> void:
	for free in between(_area.position.x, _area.end.x, door_spans("fore")):
		var on := flat_wall("fore", wall_at("fore"), free.x, free.y, 0.0, _top)
		backing(kit, on)
		V2Panels.sheet(kit, on, Rect2(0, 0, on.length, 0.88), "ash", 0.024)
		V2Panels.sheets(kit, on, Rect2(0, 0.88, on.length, 1.32), "bone")
		V2Panels.sheets(kit, on, Rect2(0, 2.2, on.length, _top - 2.2), "ash")
		kit.name_plate("Spares", on.at(on.length / 2.0, 2.55, V2Panels.DEPTH), 0.86)
		for shelf: String in SHELF_NAMES:
			for x: float in SHELF_NAMES[shelf]:
				if x > free.x and x < free.y:
					var place := on.at(x - free.x, 2.02, V2Panels.DEPTH)
					kit.name_plate(SHELF_NAMES[shelf][x], place, 0.92, "petrol")
					# Clips for what stands there.
					for way: float in [-0.3, 0.3]:
						kit.block("alloy", Vector3(0.05, 0.16, 0.05), on.at(x - free.x + way, 1.36, V2Panels.DEPTH + 0.025))


func _aft(kit: WornKit) -> void:
	for free in between(_area.position.x, _area.end.x, door_spans("aft")):
		var on := flat_wall("aft", wall_at("aft"), free.x, free.y, 0.0, _top)
		if free.x > 0.0:
			_tools(kit, on)
			continue
		# A moulded splash behind the tap.
		backing(kit, on)
		V2Panels.sheet(kit, on, Rect2(0, 0, on.length, 0.97), "ash")
		V2Panels._moulded(kit, on, Rect2(0, 0.97, on.length, 1.03), "husk")
		V2Panels.sheets(kit, on, Rect2(0, 2.0, on.length, _top - 2.0), "ash")
		kit.name_plate("Rinse cartridges", on.at(on.length / 2.0, 2.24, V2Panels.DEPTH), 1.56, "petrol")


## A board with a tool on every peg, and a strap over them.
func _tools(kit: WornKit, on: ShipKit.Wall) -> void:
	V2Panels.sheet(kit, on, Rect2(0, 0, on.length, V2Panels.KICK), "alloy", 0.045)
	backing(kit, on)
	V2Panels._lockers(kit, on, Rect2(0, V2Panels.KICK, on.length, 0.75), {"main": "putty", "accent": "oxide"})
	var board := Rect2(0, 1.05, on.length, 1.25)
	V2Panels.sheet(kit, on, board, "shell", 0.03)
	V2Panels.sheets(kit, on, Rect2(0, 2.3, on.length, _top - 2.3), "ash")
	kit.name_plate("Tools", on.at(on.length / 2.0, 2.62, V2Panels.DEPTH), 0.86)
	var count := 7
	for i in count:
		var hung := on.at((i + 0.5) * on.length / count, 2.18, 0.03) * Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3.ZERO)
		kit.bolt(hung * ShipKit.at(0, 0.015, 0), 0.014, 0.05)
		match i % 4:
			0:
				_spanner(kit, hung, 0.5 - 0.03 * i)
			1:
				_hammer(kit, hung)
			2:
				_driver(kit, hung, ["oxide", "petrol"][i / 4 % 2])
			3:
				_coil(kit, hung)
	for i in 5:  # Smaller spanners in a row under them.
		_spanner(kit, on.at(0.25 + i * 0.17, 1.44, 0.03), 0.34 - 0.03 * i)
	for i in 4:
		_driver(kit, on.at(1.2 + i * 0.17, 1.46, 0.03), ["olive", "sand", "navy", "oxide"][i], 0.95)


func _spanner(kit: WornKit, hung: Transform3D, long: float) -> void:
	kit.plate("steel", Vector2(long * 0.09, long * 0.8), hung * ShipKit.at(0, -long / 2.0, 0.008), 0.012)
	for end: float in [0.0, 1.0]:
		var at := hung * ShipKit.at(0, -long * (0.06 + 0.88 * end), 0.006)
		kit.turned("steel", [Vector2(long * 0.1, 0), Vector2(long * 0.1, 0.019), Vector2(long * 0.055, 0.019), Vector2(long * 0.055, 0)], at, 0.42, 0.45, 10)


func _hammer(kit: WornKit, hung: Transform3D) -> void:
	kit.block("alloy", Vector3(0.17, 0.055, 0.045), hung * ShipKit.at(0, -0.03, 0.03))
	kit.block("sand", Vector3(0.028, 0.3, 0.022), hung * ShipKit.at(0, -0.2, 0.028))
	kit.block("rubber", Vector3(0.036, 0.12, 0.03), hung * ShipKit.at(0, -0.33, 0.028))


func _driver(kit: WornKit, hung: Transform3D, tint: String, size := 1.0) -> void:
	kit.tube(tint, 0.02 * size, [Vector3(0, 0, 0.026), Vector3(0, -0.13 * size, 0.026)], hung, false)
	kit.tube("steel", 0.007 * size, [Vector3(0, -0.13 * size, 0.026), Vector3(0, -0.36 * size, 0.026)], hung, false, 0.42, 0.45, 6)


func _coil(kit: WornKit, hung: Transform3D) -> void:
	for k in 3:
		var ring := PackedVector3Array()
		for n in 21:
			var way := Vector2.from_angle(n * TAU / 20.0) * (0.11 - 0.012 * k)
			ring.append(Vector3(way.x, way.y - 0.13, 0.016 + 0.014 * k))
		kit.tube(["wire_red", "rubber", "wire_blue"][k], 0.012, ring, hung, false, 0.6, 0.0, 6)


func _ceiling(kit: WornKit) -> void:
	for at in LAMPS:
		lamp_tray(kit, Vector3(at.x, _top, at.y), true)
	V2Panels.ceiling(kit, _area, _top, LAMPS, CEILING_TINTS, Vector2(1.75, 1.6))


# --- What stands in it ---------------------------------------------------------------------------

## A steel top on a frame, with drawers to one end and bins under the rest.
func _bench(kit: WornKit) -> void:
	var block: GrayBlock = get_node("Bench")
	block.drawn = false
	var size := block.size
	var top := block.transform * ShipKit.at(0, size.y / 2.0, 0)
	kit.block("steel", Vector3(size.x, WORKTOP, size.z), top * ShipKit.at(0, -WORKTOP / 2.0, 0))
	kit.block("gun", Vector3(size.x - 0.1, 0.07, size.z - 0.1), top * ShipKit.at(0, -WORKTOP - 0.035, 0))
	kit.block("gun", Vector3(size.x - 0.14, 0.1, size.z - 0.2), block.transform * ShipKit.at(0, 0.05 - size.y / 2.0, 0))
	# A rubber mat to work on.
	kit.plate("rubber", Vector2(1.5, 0.8), top * ShipKit.at(0.1, 0, 0, Vector3(-PI / 2.0, 0, 0)), 0.006)
	kit.block("gun", Vector3(size.x - 0.16, size.y - 0.2, 0.03), block.transform)  # Between its two sides.
	for turn: float in [0.0, PI]:
		var on := V2Fittings.side_of(block, turn, 0.07)
		var high := size.y - WORKTOP - 0.17
		V2Fittings.bins(kit, on, Rect2(0.08, 0.1, 2.2, high), size.z / 2.0 - 0.09, 4, 2, 3 if turn else 0)
		for i in 3:
			var part := Rect2(2.28, 0.1 + i * high / 3.0, on.length - 2.36, high / 3.0)
			V2Panels.sheet(kit, on, part, "petrol" if i == 1 else "putty", 0.03)
			kit.block("iron", Vector3(0.34, 0.022, 0.025), on.at(part.get_center().x, part.get_center().y + 0.03, 0.042), 0.42, 0.45)
		for x: float in [0.045, on.length - 0.045]:
			kit.block("gun", Vector3(0.07, size.y - WORKTOP, 0.07), on.at(x, (size.y - WORKTOP) / 2.0, 0.02))
	for side: float in [-1.0, 1.0]:
		kit.block("ash", Vector3(0.03, size.y - 0.2, size.z - 0.2), block.transform * ShipKit.at(side * (size.x / 2.0 - 0.09), 0, 0))
	kit.hazard(Vector2(size.x - 0.3, 0.045), V2Fittings.side_of(block, 0.0).at(size.x / 2.0, size.y - WORKTOP / 2.0, 0.0))


## Bins behind a frame, and places on top. No doors: in a crisis everyone runs here.
func _shelf(kit: WornKit, block: GrayBlock) -> void:
	var size := block.size
	kit.block("steel", Vector3(size.x, WORKTOP, size.z), block.transform * ShipKit.at(0, (size.y - WORKTOP) / 2.0, 0))
	var on := V2Fittings.side_of(block, 0.0, 0.01)
	V2Fittings.bins(kit, on, Rect2(0, 0.06, on.length, size.y - WORKTOP - 0.06), size.z - 0.03, 4, 2, 1 if block.position.x > 0.0 else 6)
	kit.block("gun", Vector3(size.x - 0.02, 0.06, size.z - 0.06), block.transform * ShipKit.at(0, 0.03 - size.y / 2.0, 0))
	for x: float in SHELF_NAMES[block.name]:  # A mat for each kind.
		kit.plate("rubber", Vector2(0.86, 0.34), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(x, size.y, block.position.z)), 0.006)


## All that's left of a kitchen: a worktop with a drain, cupboards and the tap over the cradle.
func _counter(kit: WornKit) -> void:
	var block: GrayBlock = get_node("RinseCounter")
	var size := block.size
	kit.block("steel", Vector3(size.x, WORKTOP, size.z), block.transform * ShipKit.at(0, (size.y - WORKTOP) / 2.0, 0))
	kit.block("gun", Vector3(size.x - 0.06, size.y - WORKTOP, size.z - 0.09), block.transform * ShipKit.at(0, -WORKTOP / 2.0, 0.045))
	var on := V2Fittings.side_of(block, PI, 0.09)
	V2Panels.sheet(kit, on, Rect2(0.03, 0, on.length - 0.06, 0.12), "gun", 0.02)
	V2Panels._lockers(kit, on, Rect2(0.03, 0.12, on.length - 0.06, size.y - WORKTOP - 0.13), {"main": "bone", "accent": "petrol"})
	var place: Transform3D = (get_node("Rinse") as Node3D).transform
	for i in 6:  # The drain, on the free half.
		kit.plate("soot", Vector2(0.5, 0.018), place * ShipKit.at(-0.45, size.y, (i - 2.5) * 0.06, Vector3(-PI / 2.0, 0, 0)), 0.003, 0.8)
	# The tap, inside its block.
	kit.tube("steel", 0.02, [Vector3(0.5, size.y, -0.25), Vector3(0.5, 1.5, -0.25), Vector3(0.5, 1.56, -0.18), Vector3(0.5, 1.56, -0.04), Vector3(0.5, 1.48, 0.02)], place, false, 0.42, 0.45, 12)
	kit.turned("alloy", [Vector2(0.045, 0), Vector2(0.045, 0.02), Vector2(0.02, 0.03)], place * ShipKit.at(0.5, size.y, -0.25, Vector3(-PI / 2.0, 0, 0)))


## Low over the bench, on two rods.
func _lamp(kit: WornKit) -> void:
	var block: GrayBlock = get_node("BenchLamp")
	var size := block.size
	kit.block("petrol", Vector3(size.x, 0.05, size.z), block.transform * ShipKit.at(0, size.y / 2.0 - 0.025, 0))
	for way: float in [-1.0, 1.0]:
		kit.block("petrol", Vector3(size.x, size.y - 0.05, 0.02), block.transform * ShipKit.at(0, -0.025, way * (size.z / 2.0 - 0.01)))
		kit.block("petrol", Vector3(0.02, size.y - 0.05, size.z - 0.04), block.transform * ShipKit.at(way * (size.x / 2.0 - 0.01), -0.025, 0))
	kit.lamp("amber", Vector3(size.x - 0.2, 0.03, 0.09), block.transform * ShipKit.at(0, -0.02, 0), 0.8)
	for name: String in ["LampRod1", "LampRod2"]:
		var rod: GrayBlock = get_node(name)
		kit.block("gun", rod.size, rod.transform)  # Painted: bare metal this thin shimmers.
