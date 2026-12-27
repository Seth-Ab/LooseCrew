class_name CrewLocker
extends CanvasLayer
## The crew locker: where you change how you look (docs/CHARACTER.md). Open it
## from the main menu, or with C during a session. The character fills the view
## and the parts sit in one panel.
##
## Every edit is saved as this player's look (CrewLook.mine). In a session it's
## also sent to the host, so crewmates see it change live, and the crew line-up
## shows them as they are. Suit colors a crewmate wears are struck out. If two
## players pick one at once, the host moves the second, and the locker follows.
##
## Pose, lighting and distance only change this preview.

const TABS := {
	"Body": ["build", "skin"],
	"Face": ["eyes", "brows", "mouth", "beard"],
	"Hair": ["hair", "hair_color", "hat"],
	"Suit": ["suit", "suit_color", "trim_color", "tag"],
}
const LABELS := {"build": "Build", "skin": "Skin", "eyes": "Eyes", "brows": "Brows", "mouth": "Mouth",
	"beard": "Facial hair", "hair": "Hair", "hair_color": "Hair color", "hat": "Headgear", "suit": "Suit",
	"suit_color": "Suit color", "trim_color": "Trim color"}
const POSES := {"stand": "Stand", "wave": "Wave", "grip": "Grip rail", "drift": "Drift", "catch": "Catch",
	"carry": "Carry tank", "out": "Blacked out"}
const FULL_DISTANCE := 3.2
const CREW_DISTANCE := 3.6
const MAX_UNDO := 60
## Typing counts as one edit to undo until it pauses this long.
const TYPING_PAUSE_MS := 900
const TURN_PER_PIXEL := 0.011
const _GLASS := Color("#15171c", 0.8)
const _INK := Color("#15171c")

var _colors := {}
var _tab := "Body"
var _crew_view := true
var _past: Array[Dictionary] = []
var _typed_ms := -TYPING_PAUSE_MS
var _player: Player
var _watched: Array[Player] = []
var _stage: CrewLockerStage
var _thumbs: CrewThumbnails
# Buttons to restyle when the look changes: slot -> {id: Button}.
var _choices := {}
var _tab_buttons := {}
var _pose_buttons := {}
var _light_buttons := {}
var _name_edit: LineEdit
var _number_edit: SpinBox
var _syncing := false

@onready var _root: Control = %Root
@onready var _view: SubViewportContainer = %View
@onready var _title: Label = %Title
@onready var _who: HBoxContainer = %Who
@onready var _lights: HFlowContainer = %Lights
@onready var _poses: HFlowContainer = %Poses
@onready var _panel: PanelContainer = %Panel
@onready var _tabs: HBoxContainer = %Tabs
@onready var _options: VBoxContainer = %Options
@onready var _scroll: ScrollContainer = %Scroll
@onready var _randomize: Button = %Randomize
@onready var _undo: Button = %Undo
@onready var _done: Button = %Done


func _ready() -> void:
	hide()
	set_process(false)
	_view.gui_input.connect(_on_view_input)
	_randomize.pressed.connect(_on_randomize)
	_undo.pressed.connect(_on_undo)
	_done.pressed.connect(close)
	_root.resized.connect(_fit_panel)
	_view.get_parent().resized.connect(_fit_view)
	get_window().size_changed.connect(_fit_view)
	Network.session_ended.connect(func(_reason: String) -> void: close())
	Network.session_started.connect(close)


func open() -> void:
	if visible:
		return
	_player = get_tree().get_first_node_in_group("local_player") as Player
	if _player:
		_player.input_locked = true
		CrewLook.mine = _player.look.duplicate()
	if _stage == null:
		_build()
	_past.clear()
	_crew_view = true
	_stage.distance = CREW_DISTANCE
	_stage.yaw = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# The game behind the locker is covered, so don't draw it.
	get_viewport().disable_3d = true
	show()
	set_process(true)
	_fit_panel()
	_fit_view()
	_show_tab(_tab)
	_stage.settle()


func close() -> void:
	if not visible:
		return
	hide()
	set_process(false)
	get_viewport().disable_3d = false
	get_viewport().gui_release_focus()
	_thumbs.clear()
	if is_instance_valid(_player):
		_player.input_locked = false
		if Network.is_in_session():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_player = null


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("crew_locker"):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# Crewmates come, go and change while the locker is open.
	var crew := _crewmates()
	if crew != _watched:
		_watched = crew
		for player in crew + ([_player] if _player else []):
			if not player.look_changed.is_connected(_on_look_changed):
				player.look_changed.connect(_on_look_changed)
		_refresh()


func _crewmates() -> Array[Player]:
	var out: Array[Player] = []
	if _player:
		for player: Player in get_tree().get_nodes_in_group("players"):
			if player != _player and not player.is_queued_for_deletion():
				out.append(player)
	return out


func _taken_suits() -> Array:
	return _player.taken_suits() if _player else []


## The host answered, for us or a crewmate.
func _on_look_changed() -> void:
	if not visible:
		return
	# Only the suit color can come back different. The rest may be older than
	# what's been picked since.
	if _player and _taken_suits().has(CrewLook.mine.suit_color):
		CrewLook.mine.suit_color = _player.look.suit_color
	_refresh()


# --- Editing ------------------------------------------------------------------

func _edit(new_look: Dictionary, undoable := true) -> void:
	if undoable:
		_past.append(CrewLook.mine)
		if _past.size() > MAX_UNDO:
			_past.pop_front()
	CrewLook.mine = CrewLook.sanitize(new_look)
	CrewLook.save_mine()
	if _player:
		_player.request_look(CrewLook.mine)
	_refresh()


func _pick(slot: String, id: String) -> void:
	if CrewLook.mine[slot] == id:
		return
	_crew_view = false
	var new_look := CrewLook.mine.duplicate()
	new_look[slot] = id
	_edit(new_look)


func _on_randomize() -> void:
	_crew_view = false
	_edit(CrewLook.random(CrewLook.mine, _taken_suits()))


func _on_undo() -> void:
	if not _past.is_empty():
		_edit(CrewLook.with_free_suit(_past.pop_back(), _taken_suits()), false)


func _on_typed(slot: String, value: Variant) -> void:
	if _syncing or CrewLook.mine[slot] == value:
		return
	var now := Time.get_ticks_msec()
	var new_edit := now - _typed_ms > TYPING_PAUSE_MS
	_typed_ms = now
	_crew_view = false
	_stage.yaw = PI  # The name and the big number are on the back.
	var new_look := CrewLook.mine.duplicate()
	new_look[slot] = value
	_edit(new_look, new_edit)


# --- View ----------------------------------------------------------------------

func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_stage.yaw += event.relative.x * TURN_PER_PIXEL
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_distance(_stage.distance * 0.92)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_distance(_stage.distance / 0.92)
	elif event is InputEventPanGesture:
		_set_distance(_stage.distance * exp(event.delta.y * 0.03))
	elif event is InputEventMagnifyGesture:
		_set_distance(_stage.distance / event.factor)


func _set_distance(meters: float) -> void:
	_stage.distance = clampf(meters, CrewLockerStage.MIN_DISTANCE, CrewLockerStage.MAX_DISTANCE)
	_sync_distance()


func _sync_distance() -> void:
	%Distance.set_value_no_signal(_stage.distance)
	%DistanceText.text = "%.1f m" % _stage.distance


func _show_tab(tab: String) -> void:
	_tab = tab
	if tab == "Face" or tab == "Hair":
		_crew_view = false
		_stage.yaw = 0.0
		_stage.distance = 1.5
	elif _stage.distance < CrewLockerStage.FACE_DISTANCE:
		_stage.distance = FULL_DISTANCE
	_choices.clear()
	_name_edit = null
	_number_edit = null
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	for section: String in TABS[tab]:
		if section == "tag":
			_add_tag()
		else:
			_add_section(section)
	_scroll.scroll_vertical = 0
	_refresh()


func _set_crew_view(on: bool) -> void:
	_crew_view = on
	_stage.yaw = 0.0
	_stage.distance = CREW_DISTANCE if on else FULL_DISTANCE
	_refresh()


func _refresh() -> void:
	var look := CrewLook.mine
	var looks := [look]
	if _crew_view:
		for player in _watched:
			if is_instance_valid(player):
				looks.append(player.look)
	_stage.show_crew(looks.slice(0, 4))
	_sync_distance()

	var accent := CrewLook.color("suit_color", look.suit_color)
	var taken := _taken_suits()
	for slot: String in _choices:
		for id: String in _choices[slot]:
			var button: Button = _choices[slot][id]
			var on: bool = look[slot] == id
			if CrewLook.COLORS.has(slot):
				button.disabled = slot == "suit_color" and taken.has(id) and not on
				button.tooltip_text = "Worn by a crewmate" if button.disabled else id.capitalize()
				_style_swatch(button, CrewLook.color(slot, id), on)
			else:
				_style(button, accent if on else _colors.soft)
	for tab: String in _tab_buttons:
		_style(_tab_buttons[tab], accent if tab == _tab else _colors.soft)
	for id: String in _pose_buttons:
		_style(_pose_buttons[id], Color.WHITE if id == _stage.pose else _GLASS)
	for id: String in _light_buttons:
		_style(_light_buttons[id], Color.WHITE if id == _stage.light else _GLASS)
	_style(_randomize, accent)
	_undo.disabled = _past.is_empty()
	_title.add_theme_color_override("font_color", _INK if _stage.light == "shape" else Color.WHITE)
	_title.add_theme_constant_override("shadow_offset_y", 0 if _stage.light == "shape" else 2)
	_refresh_who()

	_syncing = true
	if _name_edit and not _name_edit.has_focus():
		_name_edit.text = look.name
	if _number_edit and not _number_edit.get_line_edit().has_focus():
		_number_edit.value = look.number
	_syncing = false
	for slot: String in _choices:
		if CrewLook.PARTS.has(slot):
			for id: String in _choices[slot]:
				_thumbs.request(_choices[slot][id].get_meta("picture"), look, slot, id)


## With crewmates aboard, picks between the line-up and just yourself.
func _refresh_who() -> void:
	for child in _who.get_children():
		_who.remove_child(child)
		child.queue_free()
	if _watched.is_empty():
		return
	for just_me: bool in [true, false]:
		var button := Button.new()
		button.text = (CrewLook.mine.name if CrewLook.mine.name != "" else "You") if just_me else "Crew"
		button.pressed.connect(_set_crew_view.bind(not just_me))
		_style(button, Color.WHITE if _crew_view != just_me else _GLASS)
		_who.add_child(button)


# --- Building -------------------------------------------------------------------

func _build() -> void:
	var dark := not DisplayServer.is_dark_mode_supported() or DisplayServer.is_dark_mode()
	_colors = {
		"panel": Color("#1c1d22") if dark else Color.WHITE,
		"ink": Color("#f3f2ef") if dark else Color("#1b1d23"),
		"soft": Color("#2b2d34") if dark else Color("#eceef1"),
		"mute": Color("#b4b8c1") if dark else Color("#555b66"),
		"line": Color("#40434c") if dark else Color("#cfd3da"),
	}
	var theme := Theme.new()
	theme.default_font = CrewSuit.font(500)
	theme.default_font_size = 15
	theme.set_color("font_color", "Label", _colors.ink)
	theme.set_stylebox("focus", "Button", _box(Color.TRANSPARENT, 10, _colors.ink, 3))
	for type: String in ["LineEdit"]:
		theme.set_stylebox("normal", type, _box(_colors.panel, 10, _colors.line, 1, 12))
		theme.set_stylebox("focus", type, _box(Color.TRANSPARENT, 10, _colors.ink, 3, 12))
		theme.set_color("font_color", type, _colors.ink)
		theme.set_color("caret_color", type, _colors.ink)
	_root.theme = theme
	_title.add_theme_font_override("font", CrewSuit.font(900))
	_title.add_theme_font_size_override("font_size", 30)
	_panel.add_theme_stylebox_override("panel", _box(_colors.panel, 0))
	%DistanceBox.add_theme_stylebox_override("panel", _box(_GLASS, 10, Color.TRANSPARENT, 0, 12))
	for label: Label in [%DistanceLabel, %DistanceText]:
		label.add_theme_color_override("font_color", Color.WHITE)
	_style(_undo, _colors.soft)
	_style(_done, _colors.soft)

	_stage = CrewLockerStage.new()
	_view.add_child(_stage)
	_thumbs = CrewThumbnails.new()
	add_child(_thumbs)
	%Distance.min_value = CrewLockerStage.MIN_DISTANCE
	%Distance.max_value = CrewLockerStage.MAX_DISTANCE
	%Distance.value_changed.connect(_set_distance)
	for tab: String in TABS:
		_tab_buttons[tab] = _add_button(_tabs, tab, _show_tab.bind(tab))
		_tab_buttons[tab].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id: String in POSES:
		_pose_buttons[id] = _add_button(_poses, POSES[id], func() -> void:
			_stage.pose = id
			if _stage.distance < CrewLockerStage.FACE_DISTANCE:
				_stage.distance = FULL_DISTANCE
			_refresh())
	for id: String in CrewLockerStage.LIGHTS:
		_light_buttons[id] = _add_button(_lights, CrewLockerStage.LIGHTS[id], func() -> void:
			_stage.light = id
			_refresh())
		_lights.move_child(_light_buttons[id], _light_buttons.size() - 1)


func _add_button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _add_heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", CrewSuit.font(700))
	label.add_theme_font_size_override("font_size", 16)
	_options.add_child(label)


func _add_section(slot: String) -> void:
	_add_heading(LABELS[slot])
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_options.add_child(grid)
	_choices[slot] = {}
	var is_color := CrewLook.COLORS.has(slot)
	for id: String in (CrewLook.COLORS if is_color else CrewLook.PARTS)[slot]:
		var button := Button.new()
		button.pressed.connect(_pick.bind(slot, id))
		grid.add_child(button)
		_choices[slot][id] = button
		if is_color:
			button.custom_minimum_size = Vector2(44, 44)
			button.draw.connect(_strike_out.bind(button))
			continue
		button.custom_minimum_size = Vector2(84, 100)
		button.text = CrewLook.PARTS[slot][id]
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_font_size_override("font_size", 13)
		var picture := TextureRect.new()
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.position = Vector2(6, 4)
		picture.size = Vector2(72, 72)
		button.add_child(picture)
		button.set_meta("picture", picture)
	if slot == "suit_color" and _player:
		var hint := Label.new()
		hint.text = "Struck-out colors are worn by a crewmate. No two suits match."
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_color_override("font_color", _colors.mute)
		hint.add_theme_font_override("font", CrewSuit.font(400))
		hint.add_theme_font_size_override("font_size", 14)
		_options.add_child(hint)


## The line through a suit color a crewmate wears.
func _strike_out(button: Button) -> void:
	if button.disabled:
		var middle := button.size / 2.0
		var half := Vector2(button.size.x / 2.0 - 4.0, 0.0).rotated(deg_to_rad(-35.0))
		button.draw_line(middle - half, middle + half, _colors.ink, 3.0, true)


func _add_tag() -> void:
	_add_heading("Name patch and number")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_options.add_child(row)
	_name_edit = LineEdit.new()
	_name_edit.max_length = CrewLook.NAME_LENGTH
	_name_edit.placeholder_text = "Name"
	_name_edit.custom_minimum_size.y = 44
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_changed.connect(func(text: String) -> void: _on_typed("name", text))
	_name_edit.text_submitted.connect(func(_text: String) -> void: _name_edit.release_focus())
	row.add_child(_name_edit)
	_number_edit = SpinBox.new()
	_number_edit.max_value = CrewLook.MAX_NUMBER
	_number_edit.update_on_text_changed = true
	_number_edit.custom_minimum_size = Vector2(96, 44)
	_number_edit.value_changed.connect(func(value: float) -> void: _on_typed("number", int(value)))
	row.add_child(_number_edit)


func _fit_panel() -> void:
	_panel.custom_minimum_size.x = clampf(_root.size.x * 0.34, 300.0, 420.0)


## Draws the character at the window's own pixels, whatever the UI scale.
func _fit_view() -> void:
	var factor := get_window().content_scale_factor
	_view.scale = Vector2.ONE / factor
	_view.size = (_view.get_parent() as Control).size * factor


static func _box(color: Color, radius: int, border := Color.TRANSPARENT, width := 0, margin := 13) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.border_color = border
	box.set_border_width_all(width)
	box.content_margin_left = margin
	box.content_margin_right = margin
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _style(button: Button, color: Color) -> void:
	var solid := Color(color, 1.0)
	var ink := CrewSuit.ink_on(solid)
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 44.0)
	button.add_theme_stylebox_override("normal", _box(color, 10))
	button.add_theme_stylebox_override("hover", _box(color.lerp(Color(ink, color.a), 0.1), 10))
	button.add_theme_stylebox_override("pressed", _box(color.lerp(Color(ink, color.a), 0.2), 10))
	button.add_theme_stylebox_override("disabled", _box(color, 10))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", Color(ink, 0.4))
	# Under a picture, the label sits at the bottom.
	if button.has_meta("picture"):
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var box: StyleBoxFlat = button.get_theme_stylebox(state)
			box.content_margin_top = 74
			box.content_margin_left = 4
			box.content_margin_right = 4


func _style_swatch(button: Button, color: Color, on: bool) -> void:
	var box := _box(Color(color, 0.6) if button.disabled else color, 10, _colors.line, 1)
	if on:
		box.set_border_width_all(3)
		box.border_color = _colors.panel
		box.shadow_color = _colors.ink
		box.shadow_size = 3
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, box)
	button.queue_redraw()
