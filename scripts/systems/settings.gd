extends Node
## This computer's settings (autoload `Settings`): mouse, view, UI scale, window
## and drawing. The settings screen (scripts/ui/settings_menu.gd) changes them
## with change(), which applies them at once and saves them. The Audio ones are used by
## Voice (scripts/network/voice_chat.gd).
##
## They're kept in user://settings.json, apart from the crew look, and never go
## over the network. Everything read from the file goes through sanitize(), so a
## missing, damaged or out-of-range value becomes its default.
##
## --settings=PATH (after `--`) uses that file instead. An empty PATH uses the
## defaults and saves nothing. A headless run (the tests) has no file unless
## it's given one, and never applies the display settings.
##
## Window options for the engine (--resolution, --position, --fullscreen) win
## over the saved window mode and resolution. The engine doesn't pass them on, so
## _window_from_command_line() works out whether there were any.

signal changed

const PATH := "user://settings.json"
const VERSION := 1
const MAX_FILE_BYTES := 65536

## Percentages are whole numbers. A resolution is "WIDTHxHEIGHT". join_address is where this
## player last joined a crew: the start screen fills it in, and it isn't on the settings screen.
## microphone is a device's name, or "Default" for the one the system uses.
const DEFAULTS := {
	"mouse_sensitivity": 100,
	"invert_look": false,
	"field_of_view": 80,
	"ui_scale": 100,
	"window_mode": "windowed",
	"resolution": "1280x720",
	"vsync": true,
	"fps_limit": 0,
	"render_scale": 100,
	"join_address": "",
	"microphone": "Default",
	"mic_level": 100,
	"voice_mode": "open",
	"mic_muted": false,
	"voice_volume": 100,
}
## Settings with a lowest and highest value.
const RANGES := {
	"mouse_sensitivity": [10, 400],
	"field_of_view": [70, 110],
	"mic_level": [0, 400],
	"voice_volume": [0, 200],
}
## Settings with a fixed list of values. An fps_limit of 0 is no limit.
const CHOICES := {
	"ui_scale": [80, 90, 100, 110, 125, 150],
	"window_mode": ["windowed", "borderless", "fullscreen"],
	"fps_limit": [0, 30, 60, 72, 90, 120, 144, 165, 240],
	"render_scale": [50, 67, 75, 85, 100, 125, 150],
	"voice_mode": ["open", "push"],
}
const MAX_ADDRESS := 253
const MAX_DEVICE_NAME := 200
const MIN_RESOLUTION := Vector2i(960, 540)
const MAX_RESOLUTION := Vector2i(7680, 4320)
## Offered in the menu if they fit the screen, along with the screen's own size.
const RESOLUTIONS: Array[String] = ["1280x720", "1366x768", "1600x900", "1920x1080",
	"2560x1080", "2560x1440", "3440x1440", "3840x1600", "3840x2160", "5120x1440"]

## The window the UI is drawn 1:1 for at 100%. Bigger windows scale it up.
const UI_BASE := Vector2(1280, 720)
## The least room the menus need. UI scale never leaves them less than this.
const UI_MIN := Vector2(853, 480)
const _RESIZE_CHECK_S := 1.0

var values := DEFAULTS.duplicate()

var _path := ""
var _shows := DisplayServer.get_name() != "headless"
## The window is where the command line or the editor put it, so leave it there.
var _keep_window := false
# The window settings to go back to unless the new ones are kept, or empty.
var _before := {}
var _window_change := 0


func _ready() -> void:
	_path = PATH if _shows else ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--settings="):
			_path = arg.trim_prefix("--settings=")
	values = read(_path)
	if _shows:
		_keep_window = Engine.is_embedded_in_editor() or _window_from_command_line()
		get_window().size_changed.connect(_apply_scales)
		if not _keep_window and (values.window_mode != DEFAULTS.window_mode
				or values.resolution != DEFAULTS.resolution):
			_apply_window()
		_apply_drawing()


# --- Values ---------------------------------------------------------------------

## The file's settings, or defaults for whatever is missing or wrong in it.
static func read(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return DEFAULTS.duplicate()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_FILE_BYTES:
		return DEFAULTS.duplicate()
	var bytes := file.get_buffer(file.get_length())
	# We only write plain ASCII. Decoding anything else logs engine errors.
	for byte in bytes:
		if byte == 0 or byte > 127:
			return DEFAULTS.duplicate()
	var json := JSON.new()
	if json.parse(bytes.get_string_from_ascii()) != OK:
		return DEFAULTS.duplicate()
	return sanitize(json.data)


static func sanitize(raw: Variant) -> Dictionary:
	var out := DEFAULTS.duplicate()
	if raw is Dictionary:
		for key: String in DEFAULTS:
			if raw.has(key) and _is_valid(key, raw[key]):
				# JSON has only floats.
				out[key] = int(raw[key]) if raw[key] is float else raw[key]
	return out


static func _is_valid(key: String, value: Variant) -> bool:
	if DEFAULTS[key] is bool:
		return value is bool
	if DEFAULTS[key] is int:
		if not (value is int or value is float) or not is_finite(value) or value != floorf(value):
			return false
		if RANGES.has(key):
			return value >= RANGES[key][0] and value <= RANGES[key][1]
		return CHOICES[key].any(func(choice: int) -> bool: return choice == value)
	if not value is String:
		return false
	if key == "join_address":
		return is_address(value)
	if key == "microphone":
		return value != "" and value.length() <= MAX_DEVICE_NAME
	if key == "resolution":
		var size := size_of(value)
		return value == text_of(size) and size == size.clamp(MIN_RESOLUTION, MAX_RESOLUTION)
	return CHOICES[key].has(value)


## Whether the text could be an address: plain letters, digits and signs, with no spaces.
static func is_address(text: String) -> bool:
	for i in text.length():
		if text.unicode_at(i) < 33 or text.unicode_at(i) > 126:
			return false
	return text.length() <= MAX_ADDRESS


static func size_of(resolution: String) -> Vector2i:
	var parts := resolution.split("x")
	return Vector2i(parts[0].to_int(), parts[1].to_int()) if parts.size() == 2 else Vector2i.ZERO


static func text_of(size: Vector2i) -> String:
	return "%dx%d" % [size.x, size.y]


## Applies and saves new values. A new window mode or resolution isn't saved
## until keep_window(), and go_back() undoes it.
func change(new_values: Dictionary) -> void:
	var wanted := values.duplicate()
	wanted.merge(new_values, true)
	wanted = sanitize(wanted)
	var window_changes := new_values.has("window_mode") or new_values.has("resolution")
	if window_changes and _before.is_empty():
		_before = {"window_mode": values.window_mode, "resolution": values.resolution,
			"keep_window": _keep_window}
		if _shows:
			_before.rect = Rect2i(get_window().position, get_window().size)
	values = wanted
	_save()
	if _shows:
		if window_changes:
			_keep_window = false
			_apply_window()
		_apply_drawing()
	changed.emit()


## A new window mode or resolution is on trial.
func is_window_on_trial() -> bool:
	return not _before.is_empty()


func keep_window() -> void:
	_before = {}
	_save()


func go_back() -> void:
	if _before.is_empty():
		return
	var before := _before
	_before = {}
	values.window_mode = before.window_mode
	values.resolution = before.resolution
	_keep_window = before.keep_window
	_save()
	if _shows:
		_apply_window(before.rect if _keep_window else Rect2i())
		_apply_drawing()
	changed.emit()


func _save() -> void:
	if _path == "":
		return
	var out := values.duplicate()
	for key: String in ["window_mode", "resolution"]:
		if _before.has(key):
			out[key] = _before[key]
	out.version = VERSION
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the settings: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(_plain(JSON.stringify(out, "  ", false)))


## JSON with only plain ASCII, which is all read() takes. A microphone may be called anything.
static func _plain(json: String) -> String:
	var out := ""
	for i in json.length():
		var c := json.unicode_at(i)
		if c > 0xffff:
			out += "\\u%04x\\u%04x" % [0xd800 + (c - 0x10000 >> 10), 0xdc00 + (c - 0x10000 & 0x3ff)]
		else:
			out += json[i] if c < 128 else "\\u%04x" % c
	return out


# --- Use ------------------------------------------------------------------------

## Mouse movement (InputEventMouseMotion.screen_relative, which the UI scale
## doesn't change) with the player's sensitivity and inversion.
func mouse_look(moved: Vector2) -> Vector2:
	var look: Vector2 = moved * values.mouse_sensitivity / 100.0
	return Vector2(look.x, -look.y) if values.invert_look else look


## How much bigger than 1:1 the UI is drawn in a window this size. It grows with
## the window, so 100% covers the same share of any 16:9 one.
static func ui_factor(window_size: Vector2, percent: int) -> float:
	var fit := window_size / UI_BASE
	var room := window_size / UI_MIN
	var factor := maxf(1.0, minf(fit.x, fit.y)) * percent / 100.0
	return maxf(minf(factor, minf(room.x, room.y)), 0.25)


## The share of the window's own resolution to draw the ship at. Covering the
## whole screen, the picked resolution is drawn and then stretched: the desktop
## keeps its own, and the UI stays sharp.
static func draw_scale(settings: Dictionary, window_size: Vector2, covers_screen: bool) -> float:
	var scale: float = settings.render_scale / 100.0
	if covers_screen:
		var part := Vector2(size_of(settings.resolution)) / window_size
		scale *= minf(1.0, minf(part.x, part.y))
	return clampf(scale, 0.1, 2.0)


func screen_size() -> Vector2i:
	return DisplayServer.screen_get_size(get_window().current_screen) if _shows else Vector2i(UI_BASE)


## The resolutions to offer: those that fit the screen, its own and the current one.
func resolutions() -> Array[String]:
	var screen := screen_size()
	var out: Array[String] = []
	for resolution in RESOLUTIONS:
		var size := size_of(resolution)
		if size.x <= screen.x and size.y <= screen.y:
			out.append(resolution)
	for resolution: String in [text_of(screen), values.resolution]:
		if not out.has(resolution) and _is_valid("resolution", resolution):
			out.append(resolution)
	out.sort_custom(func(a: String, b: String) -> bool:
		var one := size_of(a)
		var other := size_of(b)
		return one.x < other.x or (one.x == other.x and one.y < other.y))
	return out


## The microphones to offer: what's here, and the picked one if it's unplugged.
func microphones() -> Array[String]:
	var out: Array[String] = ["Default"]
	for device in AudioServer.get_input_device_list():
		if not out.has(device) and _is_valid("microphone", device):
			out.append(device)
	if microphone_here(values.microphone, PackedStringArray(out)) == "Default" and values.microphone != "Default":
		out.append(values.microphone)
	return out


## The name `wanted` goes by among these devices now, or "Default" if it isn't one of them.
## macOS puts a number after each name, which changes when it's plugged in again.
static func microphone_here(wanted: String, devices: PackedStringArray) -> String:
	if devices.has(wanted):
		return wanted
	for device in devices:
		if _without_number(device) == _without_number(wanted):
			return device
	return "Default"


static func _without_number(device: String) -> String:
	var at := device.rfind(" (")
	return device.left(at) if at > 0 and device.ends_with(")") and device.substr(at + 2).trim_suffix(")").is_valid_int() else device


# --- Display --------------------------------------------------------------------

func _apply_drawing() -> void:
	Engine.max_fps = values.fps_limit
	var vsync := DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)
	_apply_scales()


func _apply_scales() -> void:
	var window := get_window()
	if window.size.x <= 0 or window.size.y <= 0:
		return  # Minimized.
	var factor := ui_factor(window.size, values.ui_scale)
	if not is_equal_approx(window.content_scale_factor, factor):
		window.content_scale_factor = factor
	window.scaling_3d_scale = draw_scale(values, window.size,
		not _keep_window and values.window_mode != "windowed")


## Shows the window as the settings say, or windowed in `rect` if it has a size.
func _apply_window(rect := Rect2i()) -> void:
	_window_change += 1
	var this_change := _window_change
	var window := get_window()
	if not rect.has_area() and values.window_mode != "windowed":
		window.mode = Window.MODE_FULLSCREEN if values.window_mode == "borderless" \
			else Window.MODE_EXCLUSIVE_FULLSCREEN
		return
	if window.mode != Window.MODE_WINDOWED:
		window.mode = Window.MODE_WINDOWED
	_place_window(rect)
	# Leaving fullscreen can take a moment (macOS animates it) and lose the size.
	await get_tree().create_timer(_RESIZE_CHECK_S, true, false, true).timeout
	if this_change == _window_change and window.mode == Window.MODE_WINDOWED:
		_place_window(rect)


func _place_window(rect: Rect2i) -> void:
	var window := get_window()
	if rect.has_area():
		window.size = rect.size
		window.position = rect.position
		return
	# Keep all of it on the screen, title bar included.
	var free := DisplayServer.screen_get_usable_rect(window.current_screen)
	var frame := window.get_size_with_decorations() - window.size
	window.size = size_of(values.resolution).min(free.size - frame)
	var inner := window.position - window.get_position_with_decorations()
	window.position = free.position + (free.size - window.size - frame) / 2 + inner


func _window_from_command_line() -> bool:
	var window := get_window()
	if window.mode != Window.MODE_WINDOWED:
		return true
	var size := Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	if window.size != size:
		return true
	var args := PackedStringArray()
	match OS.get_name():
		"macOS":
			var output := []
			OS.execute("ps", ["-ww", "-o", "args=", "-p", str(OS.get_process_id())], output)
			args = "".join(output).split(" ", false)
		"Linux":
			# get_file_as_bytes() would read nothing: /proc files have no length.
			var file := FileAccess.open("/proc/self/cmdline", FileAccess.READ)
			if file:
				var bytes := file.get_buffer(MAX_FILE_BYTES)
				for i in bytes.size():
					if bytes[i] == 0:  # Between arguments.
						bytes[i] = 32
				args = bytes.get_string_from_utf8().split(" ", false)
		_:
			# No cheap way to read them on Windows. A window that isn't in the
			# middle of the main screen had a --position.
			var free := DisplayServer.screen_get_usable_rect(DisplayServer.get_primary_screen())
			var off := (window.position - free.position - (free.size - size) / 2).abs()
			return off.x > 40 or off.y > 40
	return args.has("--resolution") or args.has("--position")
