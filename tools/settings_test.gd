extends SceneTree
## The parts of tools/settings_test.sh, one per ROLE. It doesn't use class names,
## because a -s script compiles before the autoloads exist.
##
## values: reading, checking and saving settings, the trial of a new window mode,
##         the UI factor, and every screen's layout at the biggest and smallest
##         UI scale. Needs --settings=FILE.
## client: joins, opens the settings with Esc while walking and while gripping,
##         and checks that its player stays put. Prints CHECK lines.
## host:   prints a SEEN line for each change in what it sees of the client.

const MENUS: Array[String] = ["main_menu", "hud", "crew_locker", "settings_menu"]
const WINDOWS: Array[Vector2] = [Vector2(1280, 720), Vector2(1920, 1080), Vector2(3440, 1440)]
## Also narrow ones, for the HUD round the contract terminal's screen.
const SCREEN_WINDOWS: Array[Vector2] = [Vector2(1280, 720), Vector2(3440, 1440), Vector2(1280, 800), Vector2(1024, 768), Vector2(1600, 1200)]
const CLIENT_TIMEOUT_S := 20.0

var _role := OS.get_environment("ROLE")
var _port := OS.get_environment("PORT").to_int()
var _file := ""
var _failures := 0
var _settings: Node
var _menu: CanvasLayer


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--settings="):
			_file = arg.trim_prefix("--settings=")
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/SettingsMenu") == null:
		await process_frame
	await process_frame
	_settings = root.get_node("Settings")
	_menu = root.get_node("Main/SettingsMenu")
	match _role:
		"values":
			await _values()
		"client":
			await _client()
		"host":
			await _host()
			return
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)


func _write(text: Variant) -> void:
	var file := FileAccess.open(_file, FileAccess.WRITE)
	if text is String:
		file.store_string(text)
	else:
		file.store_buffer(text)


func _seconds(s: float) -> Signal:
	return create_timer(s).timeout


# --- values ---------------------------------------------------------------------

func _values() -> void:
	var defaults: Dictionary = _settings.DEFAULTS
	_check(_settings.values == defaults, "no file starts with the defaults")
	for bad: Variant in ["", "{", "null", "[1, 2]", "\"text\"", "{\"mouse_sensitivity\":",
			PackedByteArray([0, 255, 254, 7, 200])]:
		_write(bad)
		_check(_settings.read(_file) == defaults, "damaged file %s gives the defaults" % [bad])
	for pair: Array in [["mouse_sensitivity", [0, 1000, "fast", null, 50.5, true, 1e999]],
			["invert_look", ["yes", 1, null]], ["field_of_view", [5, 69, 111, 170, []]],
			["ui_scale", [0, 95, 1000, {}]], ["window_mode", ["huge", 2, null]],
			["join_address", ["two words", "caf\u00e9", 5, null, "x".repeat(300)]], ["resolution", ["1x1", "99999x99999", "1280", "axb", " 1280x720", 1280, "-1280x720"]],
			["vsync", [0, "on"]], ["fps_limit", [-1, 1, 61]], ["render_scale", [0, 5, 900]],
			["microphone", ["", 3, null, "x".repeat(300)]], ["mic_level", [-10, 401, "loud"]], ["voice_volume", [-1, 201, null]],
			["voice_mode", ["shout", 1, null]], ["mic_muted", [0, "yes"]]]:
		for bad: Variant in pair[1]:
			var read: Dictionary = _settings.sanitize({pair[0]: bad, "vsync" if pair[0] != "vsync" else "invert_look":
				false if pair[0] != "vsync" else true})
			_check(read[pair[0]] == defaults[pair[0]], "bad %s %s gives its default" % [pair[0], bad])
			_check(read.invert_look == true if pair[0] == "vsync" else read.vsync == false,
				"a bad %s leaves the others alone" % pair[0])

	_write("{\"field_of_view\": 111}")
	_check(_settings.read(_file).field_of_view == 80, "a field of view above 110 in the file becomes the default")

	var new_values := {"mouse_sensitivity": 150, "invert_look": true, "field_of_view": 110,
		"ui_scale": 125, "join_address": "192.168.1.20", "vsync": false, "fps_limit": 60, "render_scale": 75,
		"microphone": "Seth\u2019s Headset (104)", "mic_level": 150, "voice_volume": 50, "voice_mode": "push", "mic_muted": true}
	_settings.change(new_values)
	var window := {"window_mode": "fullscreen", "resolution": "1920x1080"}
	_settings.change(window)
	_check(_settings.values.window_mode == "fullscreen", "a new window mode is used at once")
	_check(_settings.read(_file) == defaults.merged(new_values, true), "it isn't saved before it's kept")
	_settings.keep_window()
	_check(_settings.read(_file) == defaults.merged(new_values, true).merged(window, true),
		"every setting is saved and read back: %s" % _settings.read(_file))
	_check(_settings.mouse_look(Vector2(10, 10)) == Vector2(15, -15), "sensitivity and invert")

	# Through the menu: a window change goes back by itself, and Esc undoes it too.
	root.get_node("Main/MainMenu").settings_pressed.emit()
	_check(_menu.visible and not root.get_node("Main/MainMenu").visible, "opens from the main menu")
	var slider: HSlider = _menu._controls.field_of_view
	for end: Array in [[-1000.0, 70], [1000.0, 110]]:
		slider.value = end[0]
		_check(_settings.values.field_of_view == end[1] and _menu._slider_texts.field_of_view.text == "%d°" % end[1],
			"the field of view slider goes to %d" % end[1])
	_menu._controls.window_mode.item_selected.emit(0)
	_check(_settings.values.window_mode == "windowed" and _menu._confirm.visible, "asks to keep a window mode")
	await _press("ui_cancel")
	_check(_settings.values.window_mode == "fullscreen" and _menu.visible, "Esc goes back to the old window mode")
	_menu._controls.window_mode.item_selected.emit(0)
	await _seconds(_menu.CONFIRM_S - 1.0)
	_check(_menu._confirm.visible, "still asking after 9 s")
	await _seconds(1.5)
	_check(not _menu._confirm.visible and _settings.values.window_mode == "fullscreen"
		and _settings.values.resolution == "1920x1080", "an unconfirmed window mode goes back by itself")
	_menu._on_reset()
	_check(_settings.values.mouse_sensitivity == 100 and _settings.values.render_scale == 75,
		"resetting the user tab leaves the graphics tab alone")
	_menu.get_node("%Tabs").current_tab = 1
	_menu._on_reset()
	_check(_menu._confirm.visible, "resetting the window asks too")
	_menu._on_keep()
	_menu.get_node("%Tabs").current_tab = 2
	await process_frame
	await process_frame
	_check(root.get_node("Voice").is_metering, "the Audio tab shows the microphone")
	_menu._on_reset()
	_check(_settings.read(_file) == defaults.merged({"join_address": "192.168.1.20"}, true),
		"resetting every tab saves the defaults, and keeps where the player last joined")
	await _press("ui_cancel")
	_check(not _menu.visible and root.get_node("Main/MainMenu").visible, "Esc goes back to the main menu")
	_check(not root.get_node("Voice").is_metering, "and the microphone's meter stops")

	_check(root.content_scale_factor == 1.0 and Engine.max_fps == 0, "a headless run ignores display settings")
	_check(is_equal_approx(_settings.ui_factor(Vector2(1920, 1080), 100), 1.5), "100% grows with the window")
	_check(is_equal_approx(_settings.ui_factor(Vector2(960, 540), 100), 1.0), "small windows aren't shrunk")
	_check(is_equal_approx(_settings.draw_scale(window.merged({"render_scale": 50}), Vector2(3840, 2160), true), 0.25),
		"a fullscreen resolution scales the drawing")
	for size in WINDOWS:
		for percent: int in [80, 150]:
			await _layout(size, percent)
	for size in SCREEN_WINDOWS:
		for percent: int in [80, 100, 150]:
			await _at_screen(size, percent)


## Every control has to be on screen, apart from what scrolls.
func _layout(window: Vector2, percent: int) -> void:
	var view := SubViewport.new()
	view.size = window / _settings.ui_factor(window, percent)
	root.add_child(view)
	for menu in MENUS:
		var layer: CanvasLayer = load("res://scenes/ui/%s.tscn" % menu).instantiate()
		view.add_child(layer)
		if layer.has_method("open"):
			layer.open()
		if menu == "hud":
			layer.set_process(false)
			layer.show()
			layer._hint.text = "E: hand Recycler cartridge to a crewmate · LMB: grab"
			layer._status.text = "Gripping surface · WASD pull · hold Space to push\nLine attached 10.0 m · hold RMB to reel in · let go to detach\nHolding Grappling hook · G release (hold to throw)\nWearing Air tank (100%) · E with empty hands to take it off"
			layer._air.text = "NO AIR: HOLDING BREATH 15s\nYour tank is empty: swap it for a full one"
			layer._place_air()
			layer._captain.text = "You're the Captain\nCrewmates on your network join at 192.168.100.200"
			var voice: Node = root.get_node("Voice")
			layer.show_voice(voice.problem_text(voice.Mic.SILENT, true, "macOS"), true)
		var pages: Array = layer.PAGES.keys() if menu == "main_menu" else []
		for tab in layer.get_node("%Tabs").get_tab_count() if menu == "settings_menu" else maxi(pages.size(), 1):
			if menu == "settings_menu":
				layer.get_node("%Tabs").current_tab = tab
			if pages:
				_fill_page(layer, pages[tab])
			for i in 3:
				await process_frame
			var screen := Rect2(Vector2.ZERO, view.size).grow(0.5)
			for node in layer.get_children():
				_check_inside(node, screen, "%s at %s, %d%%" % [menu, window, percent])
		if menu == "hud":
			var status: Rect2 = _text_rect(layer._status)
			_check(not status.intersects(_text_rect(layer._air)), "the HUD's air is clear of its status at %s, %d%%" % [window, percent])
			var voice_box: Rect2 = layer._voice.get_global_rect()
			for other: Label in [layer._captain, layer._hint, layer._air]:
				_check(not voice_box.intersects(_text_rect(other) if other == layer._air else other.get_global_rect()),
					"the HUD's voice line is clear of %s at %s, %d%%" % [other.name, window, percent])
		if layer.has_method("open"):
			layer.close()
		layer.queue_free()
		await process_frame
	view.queue_free()


## At the contract terminal, whose glass fills most of the view (TerminalView), everything the
## HUD still shows is on screen, clear of the glass and of each other.
func _at_screen(window: Vector2, percent: int) -> void:
	var view := SubViewport.new()
	view.size = window / _settings.ui_factor(window, percent)
	root.add_child(view)
	var hud: CanvasLayer = load("res://scenes/ui/hud.tscn").instantiate()
	view.add_child(hud)
	hud.set_process(false)
	hud.show()
	var where := "at the terminal at %s, %d%%" % [window, percent]
	hud._status.text = "Contract terminal · A/D browse · W/S map, list, shop · E step away\nLost the finished job's docket? Hold E to print it again"
	hud._charge.show()
	var glass: Vector2 = load("res://scripts/ship/contract_terminal.gd").GLASS
	var terminal_view: GDScript = load("res://scripts/player/terminal_view.gd")
	var high: float = 2.0 * terminal_view.place(Transform3D.IDENTITY, 80.0, view.size).origin.z * tan(deg_to_rad(40.0))
	var size := glass / high * view.size.y
	var screen := Rect2((Vector2(view.size) - size) / 2.0, size)
	for air: String in ["AIR: CABIN 100%\nTank on back: 100%", "NO AIR: HOLDING BREATH 15s\nYour tank is empty: swap it for a full one"]:
		hud._air.text = air
		var voice: Node = root.get_node("Voice")
		hud.show_voice(voice.problem_text(voice.Mic.MISSING, true, "macOS"), true)
		hud.make_room(true)
		hud._place_air()
		for i in 3:
			await process_frame
		var shown: Array[Rect2] = [_text_rect(hud._status), _text_rect(hud._air), hud._charge.get_global_rect(), hud._voice.get_global_rect()]
		_check(hud._voice.visible and hud._voice.text == hud.SCREEN_PROBLEM, "a microphone problem still shows %s" % where)
		_check(not shown[3].intersects(shown[1]), "the voice is clear of the air %s: %s" % [where, shown])
		var names := ["the status", "the air", "the charge", "the voice"]
		for i in shown.size():
			_check(not shown[i].intersects(screen), "%s is clear of the screen %s: %s in %s" % [names[i], where, shown[i], screen])
			_check(Rect2(Vector2.ZERO, view.size).grow(0.5).encloses(shown[i]), "%s is in the window %s: %s" % [names[i], where, shown[i]])
			_check(i == 0 or not shown[i].intersects(shown[0]), "the HUD's lines are clear of each other %s: %s" % [where, shown])
		for text: String in ["Microphone muted", "Talking", "Hold V to talk"]:
			hud.show_voice(text, false)
			hud.make_room(true)
			await process_frame
			_check(hud._voice.text == text and not hud._voice.get_global_rect().intersects(screen), "'%s' is clear of the screen %s" % [text, where])
	for node: Control in [hud._crosshair, hud._hint, hud._captain]:
		_check(not node.visible, "%s is hidden %s" % [node.name, where])
	var fresh: CanvasLayer = load("res://scenes/ui/hud.tscn").instantiate()
	view.add_child(fresh)
	fresh.set_process(false)
	var long: String = root.get_node("Voice").problem_text(3, true, "macOS")
	for each: CanvasLayer in [hud, fresh]:
		each.show_voice(long, true)
		each.make_room(false)
	for i in 3:
		await process_frame
	_check(hud._voice.text == long and hud._voice.get_global_rect().is_equal_approx(fresh._voice.get_global_rect()),
		"the voice line is back in its corner after the terminal %s" % where)
	_check(hud._crosshair.visible and hud._captain.visible and hud._status.offset_bottom == -hud.EDGE, "the HUD is itself again after the terminal")
	view.queue_free()
	await process_frame


## Shows a page of the start screen with as much on it as there can be.
func _fill_page(layer: CanvasLayer, page: String) -> void:
	layer.open_page(page)
	var save := {"path": "user://saves/crew-2026-12-28-140533.save", "problem": "", "ship": "Jerry-Rig", "place": "Halfway Depot",
		"crew": ["WWWWWWWWWW", "WWWWWWWWWW", "WWWWWWWWWW", "WWWWWWWWWW", "WWWWWWWWWW", "WWWWWWWWWW"], "funds": 1234567, "date": 1798466733}
	if page == "Make":
		layer.get_node("%SavesScroll").show()
		for problem: String in ["", "damaged", "newer", "locked"]:
			layer._saves.add_child(layer._row(save.merged({"problem": problem}, true)))
	if page == "Delete":
		layer.get_node("%DeleteAbout").text = "\n".join(layer.describe(save))
	var texts: Array = root.get_node("Network").REFUSALS.values()
	for text: String in load("res://scripts/systems/save_game.gd").REFUSALS.values():
		texts.append(text.replace("%s", "crew-2026-12-28-140533.save"))
	texts.append("Nobody answered at %s. Check the address, and that the Captain has made the crew." % "a-long-name.example.com")
	texts.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	layer.say(texts[0])  # The longest thing it says.


func _check_inside(node: Node, screen: Rect2, where: String) -> void:
	if not node is Control or not node.visible:
		return
	_check(screen.encloses(node.get_global_rect()), "%s is on screen in %s: %s in %s" % [
		node.name, where, node.get_global_rect(), screen.size])
	if node is ScrollContainer or node is SubViewportContainer:
		return
	for child in node.get_children():
		_check_inside(child, screen, where)


## Where a bottom-aligned label's text is, rather than its box.
func _text_rect(label: Label) -> Rect2:
	var box := label.get_global_rect()
	var size := label.get_minimum_size()
	var x := box.end.x - size.x if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT \
		else box.get_center().x - size.x / 2.0
	return Rect2(x, box.end.y - size.y, size.x, size.y)


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame


# --- client ---------------------------------------------------------------------

func _client() -> void:
	create_timer(CLIENT_TIMEOUT_S).timeout.connect(func() -> void:
		print("FAIL: the client ran out of time")
		quit(1))
	root.get_node("Network").join("127.0.0.1", _port)
	while get_first_node_in_group("local_player") == null:
		await process_frame
	var player: Node3D = get_first_node_in_group("local_player")
	await _seconds(1.0)
	_settings.change({"field_of_view": 110})
	_check(is_equal_approx(player.get_node("Head/Camera3D").fov, 110.0), "the field of view changes at once")

	var start := player.global_position
	Input.action_press("move_forward")
	await _seconds(0.5)
	_check(player.global_position.distance_to(start) > 1.0, "walks before the settings open")
	await _press("ui_cancel")
	_check(_menu.visible and player.input_locked, "Esc opens the settings and locks the input")
	await _press("crew_locker")
	_check(not root.get_node("Main/CrewLocker").visible, "the locker doesn't open on top")
	await _seconds(0.3)
	start = player.global_position
	var yaw := player.rotation.y
	var turn := InputEventMouseMotion.new()
	turn.relative = Vector2(200, 50)
	turn.screen_relative = turn.relative
	Input.parse_input_event(turn)
	await _seconds(1.2)
	_check(player.global_position.distance_to(start) < 0.02, "movement keys do nothing while it's open")
	_check(is_equal_approx(player.rotation.y, yaw), "the mouse doesn't turn the view while it's open")
	print("CHECK walk %s" % player.global_position.snappedf(0.1))
	await _press("ui_cancel")
	_check(not _menu.visible and not player.input_locked, "Esc closes it and unlocks the input")
	start = player.global_position
	await _seconds(0.3)
	_check(player.global_position.distance_to(start) > 0.5, "walks again after it closes")
	Input.action_release("move_forward")

	root.get_node("GameState").request_gravity(false)
	await _seconds(0.8)
	player.global_position = Vector3(17.5, 0.05, 0.0)  # The test room's shaft floor.
	player.reset_look(0.0, deg_to_rad(-80.0))
	player.velocity = Vector3.ZERO
	Input.action_press("grip")
	await _seconds(0.8)
	_check(player.is_gripping(), "grips the floor")
	await _press("ui_cancel")
	Input.action_release("grip")
	Input.action_press("push")
	await _seconds(1.5)
	_check(_menu.visible and player.is_gripping(), "a held grip holds while it's open")
	print("CHECK grip %s" % player.global_position.snappedf(0.1))
	Input.action_release("push")
	await _press("ui_cancel")
	await _seconds(0.3)
	_check(not player.is_gripping(), "and lets go after it closes")


# --- host -----------------------------------------------------------------------

func _host() -> void:
	root.get_node("Network").host(_port)
	var seen := ""
	var joined := false
	create_timer(CLIENT_TIMEOUT_S + 5.0).timeout.connect(quit)
	while true:
		await process_frame
		var other: Node3D = null
		for player: Node3D in root.get_node("Main/Players").get_children():
			if player.name != "1":
				other = player
		if other:
			joined = true
			var now := "SEEN %s %s" % ["grip" if other.sync_gripping else "walk",
				other.sync_position.snappedf(0.1)]
			if now != seen:
				seen = now
				print(seen)
		elif joined:
			quit()
			return
