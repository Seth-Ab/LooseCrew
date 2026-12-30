extends Node3D
## Every part of the worn kit (WornKit) under the new ship's own light, and a short piece
## of passage put together from them. Open scenes/ship/worn_preview.tscn and run it (F6), or:
##     godot --path . scenes/ship/worn_preview.tscn
##
## Left and Right go from view to view, W, A, S and D move, and the mouse looks round
## while its right button is held.
##
## The passage is as big as the one in the concept picture (docs/design/jerry-rig-v2/img/
## pass.jpg), and its first view is the picture's own, to compare the two. The real
## passages are narrower and higher. The closet's breakers and the box on the starboard
## wall only stand in for what #209 leaves to 3C.

## Name: [where the camera stands, what it looks at, its field of view up and down].
const VIEWS := {
	"passage": [Vector3(0.98, 1.6, 0.9), Vector3(-0.62, 1.2, -2.75), 66.3],
	"passage-far": [Vector3(0.0, 1.6, -4.4), Vector3(0.1, 1.3, -10), 68.0],
	"passage-back": [Vector3(-0.5, 1.6, -9.0), Vector3(0.3, 1.2, -2), 68.0],
	"passage-close": [Vector3(0.1, 1.5, -1.2), Vector3(1.2, 1.2, -2.4), 55.0],
	"plates": [Vector3(8.0, 1.5, 3.4), Vector3(8.0, 1.35, 0), 60.0],
	"frames": [Vector3(13.2, 1.6, 3.8), Vector3(13.2, 1.3, 0), 60.0],
	"decks": [Vector3(18.6, 1.75, 3.6), Vector3(18.6, 0.7, 0), 60.0],
	"pipes": [Vector3(24.0, 1.6, 3.6), Vector3(24.0, 1.4, 0), 60.0],
}
const SPEED := 2.0
## The passage's ribs, and the doorway between the second and the third.
const RIBS: Array[float] = [1.2, -1.05, -3.15, -5.6, -8.4, -11.2]
const FORE := -14.0
const AFT := 2.4
const DOOR_Z := -2.1

var view := "passage"

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	add_child(build_passage())
	add_child(build_parts())
	show_view(view)


func show_view(to: String) -> void:
	view = to
	_camera.fov = VIEWS[to][2]
	_camera.look_at_from_position(VIEWS[to][0], VIEWS[to][1])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var names := VIEWS.keys()
		show_view(names[posmod(names.find(view) + (1 if event.is_action_pressed("ui_right") else -1), names.size())])
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_camera.rotation.y -= event.screen_relative.x * 0.003
		_camera.rotation.x = clampf(_camera.rotation.x - event.screen_relative.y * 0.003, -1.5, 1.5)


func _process(delta: float) -> void:
	var way := Vector3(Input.get_axis("move_left", "move_right"), 0, Input.get_axis("move_forward", "move_back"))
	_camera.position += Basis(Vector3.UP, _camera.rotation.y) * way * SPEED * delta


# --- The passage --------------------------------------------------------------------------------

const CALM_MIX := {"putty": 5, "ash": 2, "bone": 1}
const DARK_MIX := {"gun": 4, "ash": 2, "putty": 1}

static func build_passage() -> Node3D:
	var kit := WornKit.new(14)
	var hall := WornKit.Hall.new(2.5, 2.7, 0.55)
	var ends: Array[float] = [AFT]
	ends.append_array(RIBS)
	ends.append(FORE)
	for i in ends.size() - 1:
		var aft := ends[i]
		var fore := ends[i + 1]
		for side in WornKit.Hall.SIDES:
			if side == "floor" or i == 2 and side in ["port", "port_low"]:
				continue
			if i:  # Plain behind the shut doors and the lettering.
				kit.plates(hall.wall(side, fore, aft), 0.0 if side == "port" and i in [3, 4, 5] else 0.35)
			else:  # Next to the camera: calmer, and darker to starboard.
				kit.plates(hall.wall(side, fore, aft), 0.25, DARK_MIX if side.begins_with("star") else CALM_MIX,
					Rect2(), Vector2(0.75, 1.2))
	for z in RIBS:
		kit.hall_rib(hall, z)
	kit.deck(Rect2(-0.95, FORE, 1.9, AFT - FORE), 0.0, 0.85)
	_closet(kit, hall)
	_far_end(kit, hall)
	_board(kit)

	# Two more doorways to port, shut, and one to starboard.
	for z: float in [-7.0, -9.8]:
		kit.doorway(Vector2(1.0, 1.95), _facing(-1.22, z, PI / 2.0), 0.14, 0.24, 0.1, 0.1)
		kit.plate("ash", Vector2(1.0, 1.95), _facing(-1.2, z, PI / 2.0) * ShipKit.at(0, 1.07, 0), 0.03)
		kit.hazard(Vector2(0.8, 0.1), _facing(-1.17, z, PI / 2.0) * ShipKit.at(0, 0.75, 0))
	kit.stencil("BREAKERS 2", _facing(-1.17, -3.85, PI / 2.0) * ShipKit.at(0, 2.0, 0.02), 0.13)

	for x: float in [-0.55, 0.55]:
		kit.grab_rail([Vector3(x, 2.5, 2.2), Vector3(x, 2.5, -13.5)], 0.02)
	kit.grab_rail([Vector3(-1.08, 1.05, -3.4), Vector3(-1.08, 1.05, -5.2)])
	kit.grab_rail([Vector3(1.08, 1.05, -6.0), Vector3(1.08, 1.05, -8.0)])
	var pipes: Array[String] = ["putty", "oxide", "petrol"]
	for i in 3:
		kit.duct([Vector3(0.95, 2.42 - 0.17 * i, AFT), Vector3(0.95, 2.42 - 0.17 * i, FORE)], 0.065, pipes[i])
	for z: float in [-0.4, -4.4, -7.6, -10.8]:
		kit.tube_lamp(ShipKit.at(0, 2.66, z, Vector3(PI / 2.0, PI / 2.0, 0)), 1.1)
	return kit.build("Passage")


## Standing on the floor at (x, z), turned round Y.
static func _facing(x: float, z: float, turn: float) -> Transform3D:
	return ShipKit.at(x, 0, z, Vector3(0, turn, 0))


## The closet behind the open doorway: a wall of breakers in cold light.
static func _closet(kit: WornKit, hall: WornKit.Hall) -> void:
	const OUT := -3.5
	const HIGH := 2.55
	var x := -hall.width / 2.0
	kit.doorway(Vector2(1.3, 1.98), _facing(x - 0.02, DOOR_Z, PI / 2.0), 0.32, 0.22, 0.11)
	# Plates between the frame and the ribs beside it, over the slope's end.
	var beside := hall.wall("port", -3.05, -1.15)
	kit.plates(beside, 0.0, WornKit.PLATE_MIX, Rect2(0.17, 0, 1.56, beside.height))
	for z: Vector2 in [Vector2(-3.05, -2.88), Vector2(-1.32, -1.15)]:
		kit.plates(hall.wall("port_low", z.x, z.y), 0.0)
		kit.prism("putty", [Vector2.ZERO, Vector2(hall.cut, 0), Vector2(0, hall.cut)], 0.03,
			ShipKit.at(x, 0, z.y - 0.015 if z.x < DOOR_Z else z.x + 0.015))
	var room := AABB(Vector3(OUT, 0, DOOR_Z - 1.25), Vector3(x - 0.15 - OUT, HIGH, 2.5))
	var mix := {"ash": 3, "gun": 2, "putty": 1}
	for side: String in ["port", "fore", "aft"]:
		kit.plates(ShipKit.wall(room, side), 0.1, mix, Rect2(), Vector2(0.8, 1.4))
	kit.plate("gun", Vector2(room.size.x, room.size.z), ShipKit.at(room.get_center().x, HIGH, DOOR_Z, Vector3(PI / 2.0, 0, 0)))
	kit.deck(Rect2(OUT, room.position.z, x + 0.4 - OUT, room.size.z), 0.0, 0.9)
	_breakers(kit, ShipKit.at(OUT + 0.06, 1.25, DOOR_Z, Vector3(0, PI / 2.0, 0)), Vector2i(16, 9))
	_breakers(kit, ShipKit.at(-2.35, 1.25, room.position.z + 0.06), Vector2i(12, 9))
	kit.hazard(Vector2(1.9, 0.06), ShipKit.at(-2.35, 0.2, room.position.z + 0.16))
	kit.loom(Vector3(OUT + 0.2, 2.4, DOOR_Z + 1.1), Vector3(OUT + 0.2, 2.4, DOOR_Z - 1.1), 10, 0.1, 0.12)
	kit.tube_lamp(ShipKit.at(-2.2, HIGH - 0.04, DOOR_Z, Vector3(PI / 2.0, 0, 0)), 0.9, "cool")


static func _breakers(kit: WornKit, place: Transform3D, count: Vector2i) -> void:
	const STEP := Vector2(0.12, 0.2)
	var size := Vector2(count) * STEP + Vector2(0.2, 0.25)
	kit.plate("ash", size, place, 0.08)
	kit.plate("soot", size - Vector2(0.1, 0.1), place * ShipKit.at(0, 0, 0.08), 0.01)
	for i in count.x:
		for j in count.y:
			var at := place * ShipKit.at((i - (count.x - 1) / 2.0) * STEP.x, (j - (count.y - 1) / 2.0) * STEP.y, 0.09)
			var on := (i * 7 + j * 5) % 23 != 3
			kit.plate("ash", Vector2(0.08, 0.13), at, 0.04)
			kit.block("rubber" if on else "warning", Vector3(0.034, 0.03, 0.05), at * ShipKit.at(0, 0.03 if on else -0.03, 0.055))
			kit.lamp("working" if on else "failed", Vector3(0.036, 0.024, 0.014), at * ShipKit.at(0, 0.084, 0.01), 0.1)


static func _far_end(kit: WornKit, hall: WornKit.Hall) -> void:
	var end := ShipKit.Wall.new()
	end.frame = Transform3D(Basis.IDENTITY, Vector3(-hall.width / 2.0, 0, FORE))
	end.length = hall.width
	end.height = hall.height
	var aft := ShipKit.Wall.new()
	aft.frame = Transform3D(Basis(Vector3.UP, PI), Vector3(hall.width / 2.0, 0, AFT))
	aft.length = hall.width
	aft.height = hall.height
	kit.plates(aft)
	kit.plates(end, 0.2, WornKit.PLATE_MIX, Rect2(0.36, 0, 1.78, 2.5))
	kit.doorway(Vector2(1.5, 2.2), ShipKit.at(0, 0, FORE + 0.1), 0.3, 0.4)
	kit.plate("gun", Vector2(1.5, 2.2), ShipKit.at(0, 1.13, FORE), 0.04)


## Stands in for a maintenance terminal: a slanted box of switches under a rail.
static func _board(kit: WornKit) -> void:
	var place := ShipKit.at(1.0, 0, -1.75, Vector3(0, -PI / 2.0, 0))
	kit.prism("ash", WornKit.octagon(Vector2(0.62, 0.42), 0.08), 0.86, place * ShipKit.at(0, 0.43, 0, Vector3(-PI / 2.0, 0, 0)))
	var top := place * ShipKit.at(0, 0.89, 0.1, Vector3(-1.2, 0, 0))
	kit.block("oxide", Vector3(0.64, 0.34, 0.06), top)
	kit.plate("gun", Vector2(0.54, 0.24), top * ShipKit.at(0, 0, 0.03), 0.012)
	for i in 7:
		for j in 3:
			var at := top * ShipKit.at((i - 3) * 0.07, (j - 1) * 0.07, 0.045)
			if (i * 5 + j * 3) % 7 < 3:
				kit.lamp(["amber", "working", "amber", "failed"][(i + j) % 4], Vector3(0.036, 0.026, 0.02), at, 0.16)
			else:
				kit.block("bare", Vector3(0.012, 0.012, 0.04), at * ShipKit.at(0, 0, 0, Vector3(0.4, 0, 0)), 0.35, 0.45)
	kit.grab_rail([place * Vector3(-0.36, 0.74, 0.32), place * Vector3(0.36, 0.74, 0.32)], 0.018)


# --- Every part by itself ------------------------------------------------------------------------

static func build_parts() -> Node3D:
	var kit := WornKit.new(3)
	const HIGH := 2.8
	for x: float in [8.0, 13.2, 18.6, 24.0]:
		kit.deck(Rect2(x - 2.4, 0, 4.8, 3.0))
	# Plates: a patched wall, then each kind on its own, then the paint from new to ruined.
	var wall := ShipKit.wall(AABB(Vector3(5.6, 0, 0), Vector3(1.9, HIGH, 3)), "fore")
	kit.plates(wall)
	_backing(kit, 7.5, 10.4, HIGH)
	kit.plate("bone", Vector2(0.6, 0.6), ShipKit.at(7.95, 2.3, 0))
	kit.bolts(ShipKit.at(7.95, 2.3, 0.03), Vector2(0.6, 0.6))
	kit.vent("putty", Vector2(0.6, 0.6), ShipKit.at(8.65, 2.3, 0))
	kit.hatch("ash", "bone", Vector2(0.6, 0.6), ShipKit.at(9.35, 2.3, 0))
	kit.open_bay("putty", Vector2(0.6, 1.1), ShipKit.at(10.05, 2.05, 0))
	kit.dials("bone", Vector2(0.68, 0.5), ShipKit.at(10.02, 1.2, 0))
	for i in 5:
		kit.wear = i * 0.4
		kit.rust = i * 0.4
		kit.dust = i * 0.4
		kit.grime = i * 0.4
		var tint: String = ["bone", "petrol", "oxide", "olive", "navy"][i]
		kit.plate("putty", Vector2(0.38, 0.6), ShipKit.at(7.78 + i * 0.42, 1.62, 0))
		kit.plate(tint, Vector2(0.38, 0.6), ShipKit.at(7.78 + i * 0.42, 0.98, 0))
		kit.block(tint, Vector3(0.3, 0.3, 0.3), ShipKit.at(7.78 + i * 0.42, 0.18, 0.5, Vector3(0, 0.5, 0)))
	kit.wear = 0.8
	kit.rust = 0.5
	kit.dust = 0.5
	kit.grime = 1.0

	# Frames: a doorway, uprights and a beam, and the frame of a hall.
	_backing(kit, 10.9, 12.0, HIGH)
	_backing(kit, 13.6, 15.5, HIGH)
	kit.rib(ShipKit.wall(AABB(Vector3(10.9, 0, 0), Vector3(1.1, HIGH, 3)), "fore"), 0.3, HIGH)
	kit.doorway(Vector2(1.2, 2.1), ShipKit.at(12.8, 0, 0.1))
	kit.door_frame(Vector2(0.36, 1.6), ShipKit.at(11.6, 0, 0.0))
	kit.beam(Vector3(10.9, 2.6, 0.6), Vector3(15.5, 2.6, 0.6))
	kit.hall_rib(WornKit.Hall.new(1.5, 2.2, 0.4, Vector3(14.55, 0, 0.3)), 0.0, Vector2(0.18, 0.14))

	# Decks, a railing, and what's painted and stuck on.
	_backing(kit, 16.2, 21.0, HIGH)
	kit.grating(Rect2(16.2, 0.9, 2.2, 2.0), 0.02)
	kit.railing(Vector3(18.7, 0, 1.0), Vector3(20.8, 0, 1.0))
	kit.stencil("ENGINE", ShipKit.at(17.6, 2.35, 0.03), 0.3)
	kit.stencil("04", ShipKit.at(19.0, 2.35, 0.03), 0.3, "warning")
	kit.hazard(Vector2(2.4, 0.14), ShipKit.at(17.6, 1.9, 0.03))
	kit.sticker(Vector2(0.5, 0.2), ShipKit.at(19.2, 1.75, 0.03), "paper", "CHECK ME")
	kit.sticker(Vector2(0.34, 0.16), ShipKit.at(19.8, 1.75, 0.03), "warning", "HOT")
	kit.dial(0.12, ShipKit.at(19.8, 2.35, 0.03), 0.7, false)
	kit.dial_hand(0.12, ShipKit.at(19.8, 2.35, 0.03, Vector3(0, 0, WornKit.dial_turn(0.7))))
	kit.grab_rail([Vector3(16.7, 1.5, 0.12), Vector3(18.4, 1.5, 0.12)])
	kit.door_sign("HOLD", ShipKit.at(19.6, 1.35, 0.0), 1.1)
	kit.name_plate("SPARES", ShipKit.at(17.55, 1.1, 0.0), 0.9)
	kit.floor_plate("PORT PASSAGE", ShipKit.at(17.3, 0.02, 0.5, Vector3(-PI / 2.0, 0, 0)), 1.3)

	# Pipes, cables and lamps.
	_backing(kit, 21.6, 26.4, HIGH)
	kit.duct([Vector3(21.7, 2.5, 0.2), Vector3(23.4, 2.5, 0.2), Vector3(23.4, 0.2, 0.2)], 0.09, "petrol")
	kit.duct([Vector3(21.7, 2.2, 0.16), Vector3(23.1, 2.2, 0.16), Vector3(23.1, 0.2, 0.16)], 0.05, "oxide")
	kit.cable(Vector3(23.8, 2.3, 0.1), Vector3(25.0, 2.3, 0.1), 0.5)
	kit.loom(Vector3(25.0, 2.4, 0.15), Vector3(26.2, 2.2, 0.15), 9)
	kit.tube_lamp(ShipKit.at(24.4, 1.4, 0.03))
	kit.tube_lamp(ShipKit.at(24.4, 1.05, 0.03), 0.8, "amber", false)
	kit.bulkhead_lamp(ShipKit.at(25.5, 1.4, 0.03))
	kit.bulkhead_lamp(ShipKit.at(25.9, 1.4, 0.03), "failed")
	kit.bulkhead_lamp(ShipKit.at(25.5, 1.05, 0.03), "amber", false)
	kit.lamp("working", Vector3(0.08, 0.04, 0.03), ShipKit.at(25.9, 1.05, 0.04))
	return kit.build("Parts")


static func _backing(kit: WornKit, from: float, to: float, high: float) -> void:
	kit.plate("putty", Vector2(to - from, high), ShipKit.at((from + to) / 2.0, high / 2.0, -0.03))
