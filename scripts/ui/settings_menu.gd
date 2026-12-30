class_name SettingsMenu
extends CanvasLayer
## The settings screen: open it from the main menu, or with Esc during a
## session. The ship keeps running behind it, and the player's input is locked
## as it is for the crew locker.
##
## Settings (scripts/systems/settings.gd) holds the values. Every change applies
## and is saved at once, except a new window mode or resolution: that goes back
## by itself after CONFIRM_S unless it's kept.
##
## To add a tab, add it to TABS and its settings to Settings. The Audio tab also has a meter
## for the microphone, which is open while that tab is on screen (Voice.is_metering).

signal closed

const CONFIRM_S := 10.0
## Tab -> its settings, in order.
const TABS := {
	"User": ["mouse_sensitivity", "invert_look", "field_of_view", "ui_scale"],
	"Graphics": ["window_mode", "resolution", "vsync", "fps_limit", "render_scale"],
	"Audio": ["microphone", "mic_level", "voice_mode", "mic_muted", "voice_volume"],
}
const LABELS := {
	"mouse_sensitivity": "Mouse sensitivity",
	"invert_look": "Invert vertical look",
	"field_of_view": "Field of view",
	"ui_scale": "UI scale",
	"window_mode": "Window mode",
	"resolution": "Resolution",
	"vsync": "V-Sync",
	"fps_limit": "Frame rate limit",
	"render_scale": "3D render scale",
	"microphone": "Microphone",
	"mic_level": "Microphone level",
	"voice_mode": "Talk with",
	"mic_muted": "Mute my microphone",
	"voice_volume": "Crewmates' voices",
}
const UNITS := {"mouse_sensitivity": "%d%%", "field_of_view": "%d°", "ui_scale": "%d%%",
	"fps_limit": "%d fps", "render_scale": "%d%%",
	"mic_level": "%d%%", "voice_volume": "%d%%"}
const SLIDER_STEPS := {"mouse_sensitivity": 5, "field_of_view": 1, "mic_level": 10, "voice_volume": 5}
const WINDOW_MODES := {"windowed": "Windowed", "borderless": "Borderless", "fullscreen": "Fullscreen"}
const VOICE_MODES := {"open": "Open microphone", "push": "Push to talk (V)"}
const MIC_HINT := "The bar is green when you're loud enough to be heard. Headphones keep your crewmates from hearing themselves."
const WINDOW_HINT := "Windowed, the resolution is the window's size. Otherwise it's how sharp the ship is drawn: your desktop keeps its own resolution."

var _player: Player
var _confirm_until_ms := 0
var _syncing := false
# Setting -> the control that shows it, and a slider's text.
var _controls := {}
var _slider_texts := {}
var _meter: ProgressBar
var _mic_problem: Label

@onready var _tabs: TabContainer = %Tabs
@onready var _confirm: Control = %Confirm


func _ready() -> void:
	hide()
	set_process(false)
	for tab: String in TABS:
		_build_tab(tab)
	%Reset.pressed.connect(_on_reset)
	%Done.pressed.connect(close)
	%Keep.pressed.connect(_on_keep)
	%GoBack.pressed.connect(_on_go_back)
	Settings.changed.connect(_refresh)
	Network.session_started.connect(close)
	Network.session_ended.connect(func(_reason: String) -> void: close())


func open() -> void:
	if visible:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	set_process(true)
	_lock_player()
	_refresh()
	%Done.grab_focus()


## A window change that hasn't been kept by now goes back.
func close() -> void:
	if not visible:
		return
	if Settings.is_window_on_trial():
		_on_go_back()
	hide()
	set_process(false)
	Voice.is_metering = false
	get_viewport().gui_release_focus()
	if is_instance_valid(_player):
		_player.input_locked = false
	_player = null
	if Network.is_in_session():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if _confirm.visible:
			_on_go_back()
		else:
			close()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	# The locker would open on top.
	if visible and event.is_action_pressed("crew_locker"):
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_lock_player()
	_show_meter()
	if _confirm.visible:
		var left := _confirm_until_ms - Time.get_ticks_msec()
		%ConfirmText.text = "Keep this window mode and resolution?\nGoing back in %d s." % ceili(maxf(left, 0.0) / 1000.0)
		if left <= 0:
			_on_go_back()


## A client's player can appear after the settings are opened.
func _lock_player() -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("local_player") as Player
		if _player:
			_player.input_locked = true


# --- Changes --------------------------------------------------------------------

func _set_value(key: String, value: Variant) -> void:
	if _syncing:
		return
	if key != "window_mode" and key != "resolution":
		Settings.change({key: value})
		return
	var new_values := {key: value}
	if key == "window_mode" and value != Settings.values.window_mode:
		# Covering the screen starts out sharp, and a window starts out smaller
		# than the screen.
		if value == "windowed":
			new_values.resolution = Settings.DEFAULTS.resolution
		elif Settings.values.window_mode == "windowed":
			new_values.resolution = Settings.text_of(Settings.screen_size())
	_try_window(new_values)


func _try_window(new_values: Dictionary) -> void:
	Settings.change(new_values)
	_confirm_until_ms = Time.get_ticks_msec() + int(CONFIRM_S * 1000.0)
	_confirm.show()
	# Not on Keep, so that a stray key can't keep a bad choice.
	%GoBack.grab_focus()


func _on_keep() -> void:
	Settings.keep_window()
	_close_confirm()


func _on_go_back() -> void:
	_close_confirm()
	Settings.go_back()


func _close_confirm() -> void:
	_confirm.hide()
	%Done.grab_focus()


func _on_reset() -> void:
	var window := {}
	var others := {}
	for key: String in TABS.values()[_tabs.current_tab]:
		if key == "window_mode" or key == "resolution":
			window[key] = Settings.DEFAULTS[key]
		else:
			others[key] = Settings.DEFAULTS[key]
	Settings.change(others)
	for key: String in window:
		if Settings.values[key] != window[key]:
			_try_window(window)
			break


# --- Building ---------------------------------------------------------------------

func _build_tab(tab: String) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = tab
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_tabs.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		pad.add_theme_constant_override(side, 12)
	scroll.add_child(pad)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	pad.add_child(rows)
	for key: String in TABS[tab]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		rows.add_child(row)
		var label := Label.new()
		label.text = LABELS[key]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		_add_control(row, key)
		if key == "resolution":
			var hint := Label.new()
			hint.text = WINDOW_HINT
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.modulate.a = 0.7
			hint.add_theme_font_size_override("font_size", 14)
			rows.add_child(hint)
	if tab == "Audio":
		_build_meter(rows)


func _build_meter(rows: VBoxContainer) -> void:
	_meter = ProgressBar.new()
	_meter.max_value = 1.0
	_meter.step = 0.0
	_meter.show_percentage = false
	_meter.custom_minimum_size.y = 12
	for part: Array in [["background", Color(1, 1, 1, 0.16)], ["fill", Color.WHITE]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		_meter.add_theme_stylebox_override(part[0], box)
	rows.add_child(_meter)
	_mic_problem = Label.new()
	_mic_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mic_problem.add_theme_font_size_override("font_size", 14)
	rows.add_child(_mic_problem)


func _show_meter() -> void:
	Voice.is_metering = _tabs.get_current_tab_control().name == "Audio"
	# In decibels, so that a quiet voice shows too.
	_meter.value = clampf(1.0 + linear_to_db(maxf(Voice.level, 0.0001)) / 60.0, 0.0, 1.0)
	_meter.modulate = Color(0.45, 1.0, 0.5) if Voice.is_loud else Color(0.7, 0.75, 0.8)
	var why := Voice.problem()
	_mic_problem.text = why if why != "" else MIC_HINT
	_mic_problem.modulate = Color(1.0, 0.75, 0.2) if why != "" else Color(1, 1, 1, 0.7)


func _add_control(row: HBoxContainer, key: String) -> void:
	var control: Control
	if Settings.DEFAULTS[key] is bool:
		var check := CheckButton.new()
		check.toggled.connect(func(on: bool) -> void: _set_value(key, on))
		control = check
	elif Settings.RANGES.has(key):
		var slider := HSlider.new()
		slider.min_value = Settings.RANGES[key][0]
		slider.max_value = Settings.RANGES[key][1]
		slider.step = SLIDER_STEPS[key]
		slider.custom_minimum_size.x = 220
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(func(value: float) -> void: _set_value(key, int(value)))
		control = slider
	else:
		var list := OptionButton.new()
		list.custom_minimum_size.x = 220
		# Picking the current resolution again puts a resized window back.
		list.allow_reselect = key == "resolution"
		if key == "microphone":
			# Its name can be long.
			list.fit_to_longest_item = false
			list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			list.custom_minimum_size.x = 300
			list.get_popup().about_to_popup.connect(func() -> void: _fill_list(list, key, Settings.values[key]))
		list.item_selected.connect(func(index: int) -> void: _set_value(key, list.get_item_metadata(index)))
		control = list
	control.name = key
	row.add_child(control)
	_controls[key] = control
	if control is HSlider:
		var text := Label.new()
		text.custom_minimum_size.x = 56
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(text)
		_slider_texts[key] = text


func _refresh() -> void:
	if not visible:
		return
	_syncing = true
	for key: String in _controls:
		var control: Control = _controls[key]
		var value: Variant = Settings.values[key]
		if control is CheckButton:
			control.button_pressed = value
		elif control is HSlider:
			control.value = value
			_slider_texts[key].text = UNITS[key] % value
		else:
			_fill_list(control, key, value)
	_syncing = false


func _fill_list(list: OptionButton, key: String, value: Variant) -> void:
	list.clear()
	var choices: Array
	match key:
		"resolution":
			choices = Settings.resolutions()
		"microphone":
			choices = Settings.microphones()
			value = Settings.microphone_here(value, PackedStringArray(choices))
		_:
			choices = Settings.CHOICES[key]
	for choice: Variant in choices:
		list.add_item(_choice_text(key, choice))
		list.set_item_metadata(list.item_count - 1, choice)
		if choice == value:
			list.select(list.item_count - 1)


func _choice_text(key: String, choice: Variant) -> String:
	if key == "window_mode":
		return WINDOW_MODES[choice]
	if key == "voice_mode":
		return VOICE_MODES[choice]
	if key == "microphone":
		return "The system's own" if choice == "Default" else choice
	if key == "resolution":
		var text: String = choice.replace("x", " × ")
		return text + " (this screen)" if choice == Settings.text_of(Settings.screen_size()) else text
	return "No limit" if key == "fps_limit" and choice == 0 else UNITS[key] % choice
