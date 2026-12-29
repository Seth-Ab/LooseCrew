extends Node3D
## The electrical room: a small room closed off at the starboard end of the
## observation deck, which is its floor (observation_deck.gd). A doorway opens
## onto the deck, and a window in the aft wall looks down into the engine room.
## The boards and racks are only looks: nothing here can be used yet. Its rail is
## ElectricalRail, under Rails in jerry_rig.tscn.
##
## The ceiling and the outer walls behind the dressing are the engine room's
## (engine_room.gd). This builds the two inner walls, which are solid up to the ceiling.

## Inside the walls.
const ROOM := AABB(Vector3(4.06, 3.5, 4.15), Vector3(2.79, 3.0, 2.25))
const WALL := 0.12
## Middle of the wall toward the deck (x), and of the one toward the engine room (z).
const DECK_WALL := 4.0
const AFT_WALL := 6.46
## The doorway's middle (z) and width.
const DOOR := Vector2(5.3, 1.1)
## The window's opening in the aft wall: x and height from the ship's floor.
const WINDOW := Rect2(4.55, 4.4, 1.1, 1.05)
const GLASS_DEPTH := 0.03
const TO_PORT := Vector3(0, -PI / 2.0, 0)
const FLOOR := 3.5
const TOP := 6.5
## The racks stand against the starboard wall, the switchboard against the fore wall.
const RACK := Vector3(0.6, 2.0, 0.58)
const BOARD := Rect2(4.3, 4.1, 1.7, 1.75)  # x and height.
const BOARD_DEPTH := 0.2


func _ready() -> void:
	var kit := ShipKit.new()
	_deck_wall(kit)
	_aft_wall(kit)
	_switchboard(kit)
	for i in 2:
		_rack(kit, Vector3(ROOM.end.x - 0.04 - RACK.x / 2.0, FLOOR, 4.56 + i * 0.62), i)
	_cables(kit)
	add_child(kit.build("Dressing"))
	add_child(_glass())


func _deck_wall(kit: ShipKit) -> void:
	var fore := ROOM.position.z
	var aft := AFT_WALL + WALL / 2.0
	var opening := DOOR.y + 0.04
	var from := DOOR.x - opening / 2.0
	var to := DOOR.x + opening / 2.0
	var lintel := FLOOR + ShipKit.DOOR_HEIGHT + 0.02
	_wall_piece(kit, Vector3(DECK_WALL, FLOOR, fore), Vector3(DECK_WALL, TOP, from))
	_wall_piece(kit, Vector3(DECK_WALL, FLOOR, to), Vector3(DECK_WALL, TOP, aft))
	_wall_piece(kit, Vector3(DECK_WALL, lintel, from), Vector3(DECK_WALL, TOP, to))
	var door := ShipKit.at(DECK_WALL, FLOOR, DOOR.x, TO_PORT)
	kit.doorway(door, DOOR.y, WALL + 0.12)
	kit.panel("floor", Vector2(DOOR.y, WALL + 0.1), door * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0)), 0.004, 0.002)
	kit.sign_plate("Electrical", ShipKit.at(DECK_WALL - WALL / 2.0, FLOOR + 2.76, DOOR.x, TO_PORT), Vector2(1.1, 0.24))


func _aft_wall(kit: ShipKit) -> void:
	var port := DECK_WALL + WALL / 2.0
	var starboard := ROOM.end.x
	_wall_piece(kit, Vector3(port, FLOOR, AFT_WALL), Vector3(WINDOW.position.x, TOP, AFT_WALL))
	_wall_piece(kit, Vector3(WINDOW.end.x, FLOOR, AFT_WALL), Vector3(starboard, TOP, AFT_WALL))
	_wall_piece(kit, Vector3(WINDOW.position.x, FLOOR, AFT_WALL), Vector3(WINDOW.end.x, WINDOW.position.y, AFT_WALL))
	_wall_piece(kit, Vector3(WINDOW.position.x, WINDOW.end.y, AFT_WALL), Vector3(WINDOW.end.x, TOP, AFT_WALL))
	var middle := WINDOW.get_center()
	kit.solid(Vector3(WINDOW.size.x, WINDOW.size.y, GLASS_DEPTH), ShipKit.at(middle.x, middle.y, AFT_WALL))
	# Its frame, through the wall and proud of it on both sides.
	for side: float in [-1.0, 1.0]:
		kit.block("frame", Vector3(0.09, WINDOW.size.y + 0.16, WALL + 0.08),
			ShipKit.at(middle.x + side * (WINDOW.size.x / 2.0 + 0.025), middle.y, AFT_WALL), 0.02)
		kit.block("frame", Vector3(WINDOW.size.x + 0.14, 0.09, WALL + 0.08),
			ShipKit.at(middle.x, middle.y + side * (WINDOW.size.y / 2.0 + 0.025), AFT_WALL), 0.02)
	# Panels on the engine room's side, so it isn't a bare box from below.
	var right := (WINDOW.end.x + starboard) / 2.0
	for y: Vector2 in [Vector2(4.05, 0.75), Vector2(5.4, 1.75)]:
		kit.panel("tug" if y.x < 5.0 else "panel", Vector2(starboard - WINDOW.end.x - 0.3, y.y),
			ShipKit.at(right + 0.02, y.x, AFT_WALL + WALL / 2.0))


## A box of wall between two corners, as thick as WALL across the way it's flat.
func _wall_piece(kit: ShipKit, from: Vector3, to: Vector3) -> void:
	var size := (to - from).abs()
	size[size.min_axis_index()] = WALL
	var middle := (from + to) / 2.0
	var place := ShipKit.at(middle.x, middle.y, middle.z)
	kit.block("wall", size, place, 0.004)
	kit.solid(size, place)


func _glass() -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(WINDOW.size.x, WINDOW.size.y, GLASS_DEPTH)
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = ShipKit.color("tape")
	clear.albedo_color.a = 0.1
	clear.roughness = 0.08
	var out := MeshInstance3D.new()
	out.name = "Glass"
	out.mesh = mesh
	out.material_override = clear
	# The engine room's lamp shines in through it.
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position = Vector3(WINDOW.get_center().x, WINDOW.get_center().y, AFT_WALL)
	return out


## Three joined cabinets of breakers with a row of meters on top. Pale, not dark
## with brass like the emergency battery.
func _switchboard(kit: ShipKit) -> void:
	var fore := ROOM.position.z
	var middle := BOARD.get_center()
	var size := Vector3(BOARD.size.x, BOARD.size.y, BOARD_DEPTH)
	kit.solid(size, ShipKit.at(middle.x, middle.y, fore + BOARD_DEPTH / 2.0))
	kit.block("frame", size, ShipKit.at(middle.x, middle.y, fore + BOARD_DEPTH / 2.0), 0.02)
	var tints: Array[String] = ["teal", "bone", "teal"]
	var width := BOARD.size.x / 3.0
	for i in 3:
		var x := BOARD.position.x + (i + 0.5) * width
		var face := ShipKit.at(x, middle.y, fore + BOARD_DEPTH)
		kit.panel(tints[i], Vector2(width - 0.05, BOARD.size.y - 0.08), face, 0.03, 0.03)
		var front := face * ShipKit.at(0, 0, 0.03)
		# A round meter, then breakers in two columns. One is out, and taped over.
		kit.cylinder("pale", 0.1, 0.03, front * ShipKit.at(0, 0.62, 0.01, Vector3(PI / 2.0, 0, 0)))
		kit.block("ink", Vector3(0.012, 0.085, 0.01), front * ShipKit.at(0.015, 0.645, 0.028, Vector3(0, 0, -0.5 + i * 0.35)), 0.003)
		kit.panel("ink", Vector2(width - 0.16, 0.92), front * ShipKit.at(0, -0.02, 0), 0.012, 0.02)
		for row in 6:
			for column in 2:
				var out := i == 1 and row == 4 and column == 0
				var at := front * ShipKit.at((column - 0.5) * 0.19, 0.35 - row * 0.15, 0.012)
				kit.block("steel", Vector3(0.15, 0.1, 0.025), at, 0.008)
				kit.block("brick" if out else "pale", Vector3(0.05, 0.035, 0.04),
					at * ShipKit.at(-0.035 if out else 0.035, 0, 0.02), 0.008)
		kit.panel("pale", Vector2(width - 0.24, 0.09), front * ShipKit.at(0, -0.64, 0), 0.008, 0.01)
	kit.panel("tape", Vector2(0.26, 0.05), ShipKit.at(middle.x - 0.08, middle.y - 0.25, fore + BOARD_DEPTH + 0.085, Vector3(0, 0, 0.14)), 0.006, 0.004)


## A server rack facing port, on the deck.
func _rack(kit: ShipKit, foot: Vector3, index: int) -> void:
	var place := ShipKit.at(foot.x, foot.y, foot.z, TO_PORT)
	# In the rack's own terms X is its width, along the wall, and +Z its front.
	var size := Vector3(RACK.z, RACK.y, RACK.x)
	kit.solid(size, place * ShipKit.at(0, RACK.y / 2.0, 0))
	kit.block("tug" if index == 0 else "plum", size, place * ShipKit.at(0, RACK.y / 2.0, 0), 0.03)
	var front := place * ShipKit.at(0, 0, RACK.x / 2.0)
	kit.panel("ink", Vector2(size.x - 0.08, RACK.y - 0.16), front * ShipKit.at(0, RACK.y / 2.0, 0), 0.01, 0.02)
	for i in 9:
		if i == (6 if index == 0 else 3):
			continue  # An empty slot.
		var unit := front * ShipKit.at(0, 0.22 + i * 0.195, 0.01)
		kit.panel("steel" if (i + index) % 3 else "frame", Vector2(size.x - 0.13, 0.165), unit, 0.025, 0.015)
		for j in 3:
			kit.block("ink", Vector3(0.05, 0.09, 0.008), unit * ShipKit.at(-0.15 + j * 0.075, 0, 0.026), 0.003)
		for j in 2:
			var working := (i * 3 + j + index) % 5 != 0
			kit.block("cart" if working else "unlit", Vector3(0.022, 0.022, 0.012),
				unit * ShipKit.at(0.12 + j * 0.05, 0.03, 0.028), 0.004, ShipKit.GLOW if working else ShipKit.MATTE)


## From the switchboard up to a tray under the ceiling, and along it to the racks.
func _cables(kit: ShipKit) -> void:
	const TRAY_Y := 5.98
	const TRAY_Z := 4.42
	var board_top := BOARD.end.y
	var tray_end := 6.62
	kit.block("steel", Vector3(tray_end - BOARD.position.x, 0.03, 0.26),
		ShipKit.at((BOARD.position.x + tray_end) / 2.0, TRAY_Y, TRAY_Z), 0.008)
	var tints: Array[String] = ["dark", "plum", "bone", "dark", "teal"]
	for i in tints.size():
		var x := BOARD.position.x + 0.2 + i * 0.32
		var z := TRAY_Z - 0.09 + i * 0.045
		var radius := 0.018 + 0.006 * (i % 2)
		var rack_z := 4.45 + (i % 2) * 0.62 + i * 0.04
		kit.tube(tints[i], radius, [Vector3(x, board_top - 0.02, 4.28), Vector3(x, board_top + 0.08, 4.29),
			Vector3(x + 0.12, TRAY_Y + 0.05, z), Vector3(6.05, TRAY_Y + 0.05, z),
			Vector3(6.4, TRAY_Y + 0.02, lerpf(z, rack_z, 0.6)), Vector3(6.5, FLOOR + RACK.y + 0.12, rack_z),
			Vector3(6.5, FLOOR + RACK.y - 0.03, rack_z)], Transform3D.IDENTITY, ShipKit.MATTE)
