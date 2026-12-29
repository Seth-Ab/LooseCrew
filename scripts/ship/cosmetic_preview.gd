extends Node3D
## Every room item on its own surface, with a 1.8 m crewmate beside the one in
## view. Open scenes/ship/cosmetic_preview.tscn and run it (F6), or:
##     godot --path . scenes/ship/cosmetic_preview.tscn
##
## Left and Right go to the previous and next item, Up and Down move closer and
## back. G switches gravity, O switches the items on, and L raises the alarm.

const GAP := 1.3
const HEIGHT := 3.0
const DEPTH := 4.0
## Where the middle of a wall item hangs.
const WALL_Y := 1.5
const SHELF := Vector2(0.9, 0.55)  # Its height and depth.
const BUNK := Vector3(2.05, 0.5, 0.95)
const NEAREST := 0.8
const FURTHEST := 5.0

var state := {"gravity": true, "on": false, "alarm": false}
var defs: Array[CosmeticDef] = []
## One for each of `defs`.
var models: Array[CosmeticModel] = []
var chosen := 0
var distance := 3.0

var _kit := ShipKit.new()
var _crew := CrewBody.new()

@onready var _camera: Camera3D = $Camera3D
@onready var _text: Label = $Overlay/Text
@onready var _lamp: OmniLight3D = $RoomLight
@onready var _red: OmniLight3D = $AlarmLight


func _ready() -> void:
	var catalog := CosmeticDef.load_catalog()
	for surface in CosmeticDef.SURFACES:
		defs.append_array(catalog.filter(func(def: CosmeticDef) -> bool: return def.surface == surface))
	var x := 0.0
	for def in defs:
		x += GAP + def.size.x / 2.0
		_place(def, x)
		x += def.size.x / 2.0
	var length := x + 2.0 * GAP
	_kit.block("floor", Vector3(length, 0.1, DEPTH), ShipKit.at(length / 2.0 - GAP, -0.05, DEPTH / 2.0), 0.01)
	_kit.block("panel", Vector3(length, HEIGHT, 0.1), ShipKit.at(length / 2.0 - GAP, HEIGHT / 2.0, -0.05), 0.01)
	_kit.block("wall", Vector3(length, 0.1, DEPTH), ShipKit.at(length / 2.0 - GAP, HEIGHT + 0.05, DEPTH / 2.0), 0.01)
	add_child(_kit.build("Room"))
	_crew.set_look(CrewLook.sanitize({}))
	add_child(_crew)
	_choose(0)
	_show_state()


## Puts an item on its surface at `x`, and builds the surface if it isn't the room's.
func _place(def: CosmeticDef, x: float) -> void:
	var at := Vector3(x, 0.0, maxf(1.0, def.size.z / 2.0))
	match def.surface:
		"wall":
			at = Vector3(x, WALL_Y, 0.0)
		"ceiling":
			at.y = HEIGHT
		"furniture":
			at.z = def.size.z / 2.0 + 0.05
		"top":
			at = Vector3(x, SHELF.x, SHELF.y / 2.0)
			_kit.shelf(Vector2(def.size.x + 0.5, SHELF.y), Transform3D(Basis.IDENTITY, Vector3(x, 0, at.z)))
		"bedding":
			at = Vector3(x, BUNK.y, BUNK.z / 2.0)
			_kit.block("frame", BUNK, ShipKit.at(x, BUNK.y / 2.0, at.z))
	var model: CosmeticModel = def.model.instantiate()
	model.position = at
	add_child(model)
	models.append(model)


func _choose(index: int) -> void:
	if defs.is_empty():
		return
	chosen = wrapi(index, 0, defs.size())
	_crew.position = Vector3(models[chosen].position.x - defs[chosen].size.x / 2.0 - 0.8, 0.0, 0.5)
	_crew.settle()
	_aim()


func _aim() -> void:
	var model := models[chosen]
	var middle := model.position + defs[chosen].bounds().get_center()
	# From far off, the crewmate is in the picture too.
	var back := inverse_lerp(NEAREST, 3.0, minf(distance, 3.0))
	_camera.position = Vector3(middle.x - 0.4 * back, lerpf(middle.y, 1.5, back), model.position.z + distance)
	_camera.look_at(Vector3(_camera.position.x, lerpf(middle.y, 1.2, back), model.position.z))
	# The lights stay in the room, however close the camera gets.
	_lamp.position.x = middle.x + 1.1
	_red.position.x = middle.x - 1.1


func _show_state() -> void:
	for model in models:
		model.show_state(state)
	_lamp.light_energy = 0.35 if state.alarm else 1.4
	_red.visible = state.alarm
	_write()


func _write() -> void:
	if defs.is_empty():
		_text.text = "No room items in %s" % CosmeticDef.CATALOG_DIR
		return
	var def := defs[chosen]
	_text.text = "%s\n%s\n%s, %s, %.2f x %.2f x %.2f m, seen from %.1f m\n\nLeft/Right: item %d of %d   Up/Down: closer, back\nG: gravity %s   O: %s   L: alarm %s" % [
		def.name, def.note, def.surface, def.pool, def.size.x, def.size.y, def.size.z, distance, chosen + 1, defs.size(),
		"on" if state.gravity else "off", "on" if state.on else "off", "on" if state.alarm else "off"]


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or defs.is_empty():
		return
	match (event as InputEventKey).keycode:
		KEY_LEFT:
			_choose(chosen - 1)
		KEY_RIGHT:
			_choose(chosen + 1)
		KEY_UP, KEY_DOWN:
			var step := -0.1 if event.keycode == KEY_UP else 0.1
			distance = clampf(distance + step, NEAREST, FURTHEST)
			_aim()
		KEY_G, KEY_O, KEY_L:
			if event.is_echo():
				return
			var key: String = {KEY_G: "gravity", KEY_O: "on", KEY_L: "alarm"}[event.keycode]
			state[key] = not state[key]
			_show_state()
	_write()


func _process(delta: float) -> void:
	_crew.tick(delta, "stand" if state.gravity else "drift")
