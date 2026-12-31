extends Node3D
## Every item in each of its states beside a crewmate: loose, secured, in a hand and, if it
## can be worn, on a back. Open scenes/items/item_preview.tscn and run it (F6), or:
##     godot --path . scenes/items/item_preview.tscn [-- --view=AirTank]
##
## Left and Right go from item to item, Up and Down closer and back, and dragging with the
## right mouse button turns everything. O swaps the crewmates' bodies, and L raises the alarm.
## The items are ITEM_SCENES in scripts/main.gd, so a new one shows up here by itself. One
## that looks different by its own state has a view for each in VARIANTS (--view=Crate-open).
## tools/crew_shots.sh --scene=items takes pictures of it.
##
## The items are real ones that stand still: no session places or changes them here.

const Main := preload("res://scripts/main.gd")
const FROM := Vector3(0, 1.45, 4.6)
const AT := Vector3(0, 1.02, 0)
const FOV := 34.0
## Where each state is shown.
const PLACES := {Item.State.LOOSE: -1.5, Item.State.SECURED: -0.62, Item.State.HELD: 0.4, Item.State.WORN: 1.5}
const SHELF := 0.75
## What an item's own state can be, besides how its scene starts: the values to set for it.
const VARIANTS := {
	"Cartridge": {"spent": {"spent": true}, "rinsed": {"spent": true, "rinsed": 5}, "customers": {"customers": true}},
	"GrapplingHook": {"out": {"line_attached": true, "line_anchor": Vector3(1.6, 1.9, 1.2)}},
	"FireExtinguisher": {"empty": {"charge": 0.0}},
	"Crate": {"open": {"sealed": false}, "empty": {"sealed": false}},
}
const SUITS := {Item.State.HELD: "teal", Item.State.WORN: "brick"}

## Name: [where the camera is, what it looks at, its field of view up and down].
var VIEWS := {}
var view := ""
var today := false
## The items in view, by state.
var shown: Dictionary[Item.State, Item] = {}

var _stand := Node3D.new()
var _crew: Array[CrewBody] = []
var _yaw := 0.0
var _back := 0.0

@onready var _camera: Camera3D = $Camera3D
@onready var _lamps: Node3D = $Lamps
@onready var _red: OmniLight3D = $AlarmLight
@onready var _text: Label = $Overlay/Text


func _init() -> void:
	for kind: String in Main.ITEM_SCENES:
		VIEWS[kind] = [FROM, AT, FOV]
		for variant: String in VARIANTS.get(kind, {}):
			VIEWS["%s-%s" % [kind, variant]] = [FROM, AT, FOV]


func _ready() -> void:
	var kit := WornKit.new(104)
	var wall := ShipKit.Wall.new()
	wall.frame = Transform3D(Basis.IDENTITY, Vector3(-7, 0, -1.6))
	wall.length = 14.0
	wall.height = 3.8
	kit.plates(wall, 0.15, {"bone": 8, "putty": 8, "gun": 3}, Rect2(), Vector2(0.8, 1.7))
	kit.deck(Rect2(-7, -1.6, 14, 9), 0.0)
	add_child(kit.build("Stage"))
	add_child(_stand)
	var first: String = VIEWS.keys()[0]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="):
			first = arg.trim_prefix("--view=")
	if not VIEWS.has(first):
		printerr("Unknown view '%s'. Known: %s" % [first, ", ".join(VIEWS.keys())])
		first = VIEWS.keys()[0]
	show_view(first)


func show_view(to: String) -> void:
	view = to
	for old in _stand.get_children():
		_stand.remove_child(old)
		old.queue_free()
	_crew.clear()
	shown.clear()
	_stand.rotation.y = _yaw
	var kind := to.get_slice("-", 0)
	var values: Dictionary = VARIANTS[kind][to.get_slice("-", 1)] if to.contains("-") else {}
	for state: Item.State in PLACES:
		var item: Item = Main.ITEM_SCENES[kind].instantiate()
		if state == Item.State.WORN and not item.wearable:
			item.free()
			continue
		item.name = "%s%d" % [kind, state + 1]
		for value: String in values:
			item.set(value, values[value])
		_stand.add_child(item)
		item.process_mode = Node.PROCESS_MODE_DISABLED
		item.freeze = true
		shown[state] = item
		_place(item, state)
		if to == "Crate-open":
			_fill(item)
	_place_camera()
	_text.text = "%s\nLeft/Right: item   Up/Down: closer, back   right mouse: turn   O: body   L: alarm" % to


## Puts an item where its state has it, with its band and label as in the game.
func _place(item: Item, state: Item.State) -> void:
	var at := Transform3D(Basis.IDENTITY, Vector3(PLACES[state], 0, 0))
	var suit: String = SUITS.get(state, "")
	match state:
		Item.State.LOOSE:
			at *= Transform3D(Basis.from_euler(Vector3(0.25, 0.3, -0.5)), Vector3(0, 1.25, 0))
		Item.State.SECURED:
			var box := _bounds(item)
			var kit := WornKit.new(6)
			kit.block("umber", Vector3(0.62, SHELF, 0.5), at * ShipKit.at(0, SHELF / 2.0, 0))
			_stand.add_child(kit.build("Shelf"))
			at = at.translated_local(Vector3(0, SHELF - box.position.y, 0))
		_:
			var body := _add_crewmate(at, suit, state == Item.State.WORN)
			# As Player has them: at its Hand and Back markers, which face the other way.
			var from := Vector3(-0.28, 1.28, 0.55) if state == Item.State.HELD else Vector3(0, 1.2, -0.42)
			at = body.transform * Transform3D(Basis(Vector3.UP, PI), from)
			if state == Item.State.HELD:
				body.reach[&"hand_r"] = _stand.global_transform * at * item.palm_offset()
				body.holds[&"hand_r"] = CrewGrip.on_item(item, _stand.global_transform * at)
	item.transform = at
	item.net_state = state
	item._process(0.0)  # One frame of its own, which also puts a hose's band in place.
	item.visible = true
	var label: Label3D = item.get_node("StateLabel")
	if suit:  # Nobody is in a session here to have a color.
		var color := CrewLook.color("suit_color", suit)
		item.show_band(color)
		label.modulate = color
	label.text = Item.STATE_NAMES[state].to_upper()
	label.visible = true


## Puts the customer's cartridge in an open crate.
func _fill(crate: Crate) -> void:
	var part: RecyclerCartridge = Main.ITEM_SCENES["Cartridge"].instantiate()
	part.customers = true
	_stand.add_child(part)
	part.process_mode = Node.PROCESS_MODE_DISABLED
	part.freeze = true
	part.net_state = Item.State.SECURED
	part.transform = crate.transform * crate.socket.transform * (crate.socket.get_node("Mount") as Node3D).transform
	part._process(0.0)
	part.visible = true
	part.get_node("StateLabel").visible = false


func _add_crewmate(at: Transform3D, suit: String, wears: bool) -> CrewBody:
	var body := CrewBody.new()
	var look := {"number": 7, "name": "Moss", "suit_color": suit, "trim_color": "white"}
	if not today:
		look.species = "moss"
	body.set_look(CrewLook.sanitize(look))
	body.pivot = Vector3(0, 1.6, 0)
	body.floats = false
	body.transform = at * Transform3D(Basis(Vector3.UP, 2.75 if wears else 0.45), Vector3.ZERO)
	_stand.add_child(body)
	body.set_gear(wears, false)
	_crew.append(body)
	return body


## What an item collides with, from its origin.
func _bounds(item: Item) -> AABB:
	var shape: CollisionShape3D = item.get_node("CollisionShape3D")
	return shape.transform * shape.shape.get_debug_mesh().get_aabb()


func _place_camera() -> void:
	_camera.fov = FOV
	_camera.look_at_from_position(FROM + (AT - FROM) * clampf(_back, -1.0, 0.8), AT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var names := VIEWS.keys()
		show_view(names[posmod(names.find(view) + (1 if event.is_action_pressed("ui_right") else -1), names.size())])
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_down", true):
		_back = clampf(_back + (0.05 if event.is_action_pressed("ui_up", true) else -0.05), -1.0, 0.8)
		_place_camera()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_yaw += event.screen_relative.x * 0.01
		show_view(view)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_O:
				today = not today
				show_view(view)
			KEY_L:
				_red.visible = not _red.visible
				_lamps.visible = not _red.visible


func _process(delta: float) -> void:
	for body in _crew:
		body.look_basis = body.global_basis
		body.tick(delta, "stand")
