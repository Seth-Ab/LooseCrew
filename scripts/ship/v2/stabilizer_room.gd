extends WornRoom
## The gravity stabilizer's room (docs/SHIP_V2.md, "The stabilizer room"): eight-sided, with the
## machine toward the outer wall and a way round it, and a marked place for its later controls.

const INNER := 5.8
const OUTER := 8.95
const FORE := 6.35
const AFT := 10.4
## Where the slopes start, and how high the upright walls get.
const EAVES := 2.45
const TOP := 3.0
## Kept bare at each end of the fore and aft walls, where the side walls' plates end.
const CORNER := 0.055
## Heavy frames across the room, fore and aft of the door.
const FRAMES: Array[float] = [7.55, 10.08]


func _dress() -> void:
	var kit := WornKit.new(232)
	kit.handles = false
	var area := Rect2(INNER, FORE, OUTER - INNER, AFT - FORE)
	kit.deck(area, 0.0, 1.0)
	# The door's wall, calm beside the door and flat behind its rail.
	for part in between(FORE, AFT, door_spans("port")):
		V2Panels.railed(kit, flat_wall("port", INNER, part.x, part.y, 0.0, EAVES + 0.02), "patched")
	V2Panels.bay(kit, flat_wall("starboard", OUTER, FORE, AFT, 0.0, EAVES + 0.02), "cables")
	for end: Array in [["fore", FORE, "steel"], ["aft", AFT, "patched"]]:
		V2Panels.railed(kit, flat_wall(end[0], end[1], INNER + CORNER, OUTER - CORNER, 0.0, EAVES + 0.02), end[2])
		for x: float in [INNER, OUTER - CORNER]:
			backing(kit, flat_wall(end[0], end[1], x, x + CORNER, 0.0, EAVES + 0.02))
	# Dark in the corners, where two walls' plates don't quite meet.
	# They reach past the corner, or a finger-wide gap stays open there.
	for z: float in [FORE - 0.02, AFT - CORNER]:
		_dark(kit, flat_wall("port", INNER, z, z + CORNER + 0.02, 0.0, EAVES))
		_dark(kit, flat_wall("starboard", OUTER, z, z + CORNER + 0.02, 0.0, EAVES))
	_keep_off(kit)
	_controls(kit)
	_trunk(kit)
	var trays: Array[Vector2] = [Vector2(7.2, 6.95), Vector2(7.2, 9.3)]
	V2Panels.ceiling(kit, area.grow(-0.55), TOP, trays, ["umber", "gun"], Vector2(1.0, 0.9), true)
	for tray in trays:
		lamp_tray(kit, Vector3(tray.x, TOP, tray.y), true, true)
	var port := flat_wall("port", INNER, FORE, AFT, 0.0, TOP)
	var starboard := flat_wall("starboard", OUTER, FORE, AFT, 0.0, TOP)
	for z: float in FRAMES:
		frame(kit, port, AFT - z, 0.93, 0.55)
		frame(kit, starboard, z - FORE, 0.93, 0.55)
	for slope: Dictionary in slopes():
		V2Panels.slope(kit, slope_face(slope, slope.from, slope.to), "plain", "gun" if slope.wall in ["fore", "aft"] else "umber")
	slope_seams(kit)
	_dress_doorways(kit, EAVES)
	add_child(kit.build())
	_alarm_lenses()


## Dark a little further back than the dark behind the plates.
func _dark(kit: WornKit, on: ShipKit.Wall) -> void:
	kit.plate("soot", Vector2(on.length, on.height), on.at(on.length / 2.0, on.height / 2.0, -0.022), 0.008, 0.8)


## Stripes on the deck round the machine, but for the side against the wall.
func _keep_off(kit: WornKit) -> void:
	var middle: Vector3 = get_node("Machine").position
	for i in range(1, 8):
		var out := Basis(Vector3.UP, i * PI / 4.0 + PI / 2.0)
		if out.z.x > 0.5:
			continue
		var at := Vector3(middle.x, 0.009, middle.z) + out.z * 1.11
		kit.hazard(Vector2(0.86, 0.09), Transform3D(out, at) * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0)))


## The marked place for the grease pump, the hand wheel and the coil, on the fore wall over the
## rail. Nothing works yet.
func _controls(kit: WornKit) -> void:
	var on := ShipKit.at(7.2, 1.52, FORE + 0.05)
	kit.plate("gun", Vector2(1.56, 0.66), on, 0.025)
	kit.bolts(on * ShipKit.at(0, 0, 0.025), Vector2(1.56, 0.66), 0.04, 0.016)
	for y: float in [-0.36, 0.36]:
		kit.hazard(Vector2(1.56, 0.04), on * ShipKit.at(0, y, 0.026))
	var names := ["GREASE", "ALIGN", "COIL"]
	for i in 3:
		var at := on * ShipKit.at((i - 1) * 0.48, -0.03, 0.025)
		# A capped flange where the part goes.
		kit.turned("iron", [Vector2(0.15, 0.0), Vector2(0.15, 0.02), Vector2(0.11, 0.035), Vector2(0.0, 0.035)], at, 0.42, 0.45, 8)
		kit.turned("soot", [Vector2(0.07, 0.035), Vector2(0.07, 0.04), Vector2(0.0, 0.04)], at, 0.8, 0.0, 12)
		for turn in 4:
			var way := Vector2.from_angle(PI / 4.0 + turn * PI / 2.0) * 0.115
			kit.bolt(at * ShipKit.at(way.x, way.y, 0.034), 0.014, 0.012)
		kit.sticker(Vector2(0.24, 0.06), at * ShipKit.at(0, -0.215, 0.004), "paper", names[i])
	kit.name_plate("SERVICE: NOT FITTED", on * ShipKit.at(0, 0.24, 0.03), 0.86, "olive")


## The trunk on the wall behind the machine.
func _trunk(kit: WornKit) -> void:
	var wall := flat_wall("starboard", OUTER, FORE, AFT, 0.0, TOP)
	for y: float in [0.5, 2.15]:
		var from := wall.at(0.45, y, 0.072).origin
		var to := wall.at(wall.length - 0.45, y, 0.072).origin
		kit.duct([from, to], 0.035, "oxide" if y > 1.0 else "sand")
		for x: float in [0.45, wall.length - 0.45]:
			kit.block("gun", Vector3(0.16, 0.16, 0.09), wall.at(x, y, 0.045))
