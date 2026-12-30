extends SceneTree
## The players of tools/start_test.sh, by ROLE. They press the start screen's own buttons.
## They tell each other how far they are with files in FOLDER. It doesn't use class names,
## because a -s script compiles before the autoloads exist.

const LIMIT_S := 40.0

var _role := OS.get_environment("ROLE")
var _folder := OS.get_environment("FOLDER")
var _failures := 0
var _save: GDScript
var _net: Node
var _menu: CanvasLayer
var _hud: CanvasLayer


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while get_first_node_in_group("crew_funds") == null:
		await process_frame
	await process_frame
	_save = load("res://scripts/systems/save_game.gd")
	_net = root.get_node("Network")
	_menu = root.get_node("Main/MainMenu")
	_hud = root.get_node("Main/Hud")
	_check(_menu.visible and _shown("MakeCrew") and _shown("JoinCrew") and _shown("SettingsButton"), "the three choices aren't there")
	await call("_play_" + _role)
	_finish()


func _finish() -> void:
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- Saves --------------------------------------------------------------------------------

func _play_saves() -> void:
	var folder := _folder.path_join("saves")
	var funds: Node = get_first_node_in_group("crew_funds")
	_press("MakeCrew")
	_check(_rows().is_empty() and not _menu.get_node("%SavesScroll").visible, "saves in an empty folder")
	_press("NewCrew")
	_check(_net.is_in_session() and not _menu.visible, "New crew didn't host: %s" % _status())
	funds._apply_funds.rpc(300)
	await _seconds(0.5)
	await _leave()
	_check(_menu.visible and _shown("MakeCrew"), "leaving doesn't end at the start screen")
	var files := DirAccess.get_files_at(folder)
	_check(files.size() == 1 and files[0].begins_with("crew-") and files[0].ends_with(".save"), "a new crew left %s" % [files])
	var first := folder.path_join(files[0])
	var good := FileAccess.get_file_as_bytes(first)
	_check(good.size() > 100, "the new crew's save is empty")

	# What a folder may hold besides.
	_put(folder.path_join("cut.save"), good.slice(0, good.size() / 2))
	_put(folder.path_join("empty.save"), PackedByteArray())
	_put(folder.path_join("newer.save"), '{"version":99}\nwhatever'.to_utf8_buffer())
	_put(folder.path_join("never.save.new"), good.slice(0, 50))  # The first save of all, cut off.
	_put(folder.path_join("halfway.save.new"), good)  # Whole, but not in its place yet.
	_put(folder.path_join("notes.txt"), good)
	_put(folder.path_join("old.save"), FileAccess.get_file_as_bytes("res://tools/saves/docked.save"))
	var senseless := {"a": {}, "b": {"crew": "all", "funds": 5.0, "ship": [], "saved_at": {}, "world": 3.0},
		"c": {"crew": [1.0, null, {"name": 4.0}, {"name": "A\nB" + "x".repeat(5000)}], "funds": {"funds": 1e300}, "ship": {"place": "atlantis"},
			"saved_at": 1e300, "world": "nowhere"},
		"d": {"crew": {}, "funds": {"funds": -1e300}, "ship": {"place": 7.0}, "saved_at": -1e300}}
	for key: String in senseless:
		_save.write(folder.path_join("junk_%s.save" % key), senseless[key])
	_press("MakeCrew")
	var rows := _rows()
	_check(rows.size() == 10, "%d rows: %s" % [rows.size(), rows.keys()])
	var who: PackedStringArray = rows.get(first.get_file(), PackedStringArray())
	_check(who.size() == 2 and who[0] == "Captain Rook" and who[1].begins_with("Jerry-Rig · ") and " · 300 cr · " in who[1]
		and not "unknown" in who[1], "the new crew's row: %s" % [who])
	_check(who.size() == 2 and str(Time.get_date_dict_from_system().year) in who[1], "no date: %s" % [who])
	for file: String in {"cut.save": 1, "empty.save": 1}:
		_check(rows.get(file, [""])[0] == "Broken save", "%s is shown as %s" % [file, rows.get(file)])
		_check(not _has_button(file, "Resume") and _has_button(file, "Delete"), "%s has the wrong buttons" % file)
	_check("newer version" in rows.get("newer.save", [""])[0] and not _has_button("newer.save", "Resume"), "the newer one: %s" % [rows.get("newer.save")])
	_check(rows.get("junk_c.save", [""])[0].begins_with("Captain, ") and "unknown place" in rows["junk_c.save"][1], "junk: %s" % [rows.get("junk_c.save")])
	_check(rows.get("halfway.save", [""])[0] == "Captain Rook", "the interrupted save: %s" % [rows.get("halfway.save")])

	# Another new crew leaves the first one's file alone.
	_press("NewCrew")
	_check(_net.is_in_session() and funds.funds == 0, "a second new crew has %d cr" % funds.funds)
	await _seconds(0.3)
	await _leave()
	_check(FileAccess.get_file_as_bytes(first) == good, "a new crew changed another one's save")
	_check(_save.saves().size() == 11, "the second crew has no save of its own")

	# Every one that offers it can be resumed, and the right one is.
	for file: String in [first.get_file(), "halfway.save", "old.save", "junk_a.save", "junk_b.save", "junk_c.save", "junk_d.save"]:
		_press("MakeCrew")
		_press_in(file, "Resume")
		_check(_net.is_in_session(), "%s wasn't resumed: %s" % [file, _status()])
		if file in [first.get_file(), "halfway.save"]:
			_check(funds.funds == 300, "%s has %d cr" % [file, funds.funds])
		await _seconds(0.3)
		await _leave()
	_check(_save.saves().size() == 11, "resuming made or lost a save")

	# Deleting asks first, and Esc and Keep it don't.
	_press("MakeCrew")
	_press_in("cut.save", "Delete")
	_check(_shown("DeleteYes") and "Broken save" in _menu.get_node("%DeleteAbout").text, "it doesn't ask before deleting")
	_check(root.gui_get_focus_owner() == _menu.get_node("%DeleteNo"), "Enter would delete it")
	_press("DeleteNo")
	_check(_shown("NewCrew") and _rows().has("cut.save"), "Keep it didn't keep it")
	for file: String in ["cut.save", first.get_file()]:
		_press_in(file, "Delete")
		_press("DeleteYes")
		_check(_shown("NewCrew") and not _rows().has(file) and not FileAccess.file_exists(folder.path_join(file)), "%s wasn't deleted" % file)
	_check(_rows().size() == 9 and FileAccess.file_exists(folder.path_join("notes.txt")), "it deleted something else too: %s" % [_rows().keys()])
	_put(_folder.path_join("outside.save"), good)
	for path: String in [folder.path_join("notes.txt"), _folder.path_join("outside.save"), folder.path_join("../outside.save")]:
		_check(_save.remove(path) != OK and FileAccess.file_exists(path), "it deleted %s" % path.get_file())

	# One that's gone by the time it's picked must not start a new crew.
	DirAccess.remove_absolute(folder.path_join("old.save"))
	_press_in("old.save", "Resume")
	_check(not _net.is_in_session() and "isn't there" in _status() and not _rows().has("old.save"), "a save that's gone: %s" % _status())


# --- A crew -------------------------------------------------------------------------------

func _play_captain() -> void:
	_press("MakeCrew")
	_check(_menu.get_node("%OwnAddress").text != "", "it doesn't say where to join")
	_press("NewCrew")
	await _until(func() -> bool: return _hud._captain.text.begins_with("You're the Captain"), "to be the Captain: %s" % _hud._captain.text)
	_tell("made")
	await _until(func() -> bool: return _told("client-saw") and _told("twin-saw"), "both to see who the Captain is")
	_check(_hud._captain.text == "You're the Captain", "with a crew: %s" % _hud._captain.text)
	await _leave()
	_check(_save.saves().size() == 1 and ", ".join(_save.saves()[0].crew) == "Rook, Moss, Bo", "the crew in the list: %s" % [_save.saves()])


func _play_client() -> void:
	await _until(_told.bind("made"), "the crew")
	_press("JoinCrew")
	# Nothing typed, and things that are no address.
	for text: String in ["", "   ", "two words"]:
		_menu.get_node("%Address").text = text
		_press("Join")
		_check(_status() != "" and not _menu._connecting, "'%s' was taken for an address" % text)
	await _join("127.0.0.1")
	await _until(func() -> bool: return _hud._captain.text == "Captain: Rook", "to see the Captain")
	_tell("client-saw")
	await _until(func() -> bool: return _net.is_in_session() == false, "the Captain to leave")
	_check(_menu.visible and _shown("MakeCrew") and _status() == "The host ended the session.", "after the end it says: %s" % _status())


## Comes first with the client's crew id, then as itself.
func _play_twin() -> void:
	await _until(_told.bind("client-saw"), "the client")
	var crew_id: GDScript = load("res://scripts/network/crew_id.gd")
	var own: String = crew_id.mine()
	crew_id._mine = FileAccess.get_file_as_string(_folder.path_join("client.id")).strip_edges()
	_press("JoinCrew")
	_menu.get_node("%Address").text = "127.0.0.1"
	_press("Join")
	await _until(func() -> bool: return not _menu._connecting, "the refusal")
	_check(_menu.visible and _shown("Join") and not _menu.get_node("%Join").disabled, "a refused join isn't back on its page")
	_check(_status() == _net.REFUSALS.taken, "refused, it says: %s" % _status())
	crew_id._mine = own
	await _join("127.0.0.1")
	await _until(func() -> bool: return _hud._captain.text == "Captain: Rook", "to see the Captain")
	await _seconds(0.5)  # The host has the name on its suit by then.
	_tell("twin-saw")
	await _until(func() -> bool: return _net.is_in_session() == false, "the Captain to leave")


## Nobody is at this one's port.
func _play_lost() -> void:
	_press("JoinCrew")
	_menu.get_node("%Address").text = " 127.0.0.1 "
	_press("Join")
	_check(_menu._connecting and "127.0.0.1" in _status() and _menu.get_node("%Join").disabled, "it doesn't show that it's looking: %s" % _status())
	await _seconds(1.0)
	_press("JoinBack")
	_check(_shown("MakeCrew") and not _menu._connecting and _status() == "", "Cancel didn't go back")
	await _seconds(root.get_node("Main").ANSWER_S + 1.0)
	_check(_status() == "", "a join that was cancelled went on: %s" % _status())
	_press("JoinCrew")
	_check(_menu.get_node("%Address").text == "127.0.0.1", "it forgot the address")
	_press("Join")
	var start := Time.get_ticks_msec()
	await _until(func() -> bool: return not _menu._connecting, "it to give up")
	_check(absf((Time.get_ticks_msec() - start) / 1000.0 - root.get_node("Main").ANSWER_S) < 3.0, "it gave up after %d ms" % (Time.get_ticks_msec() - start))
	_check(_shown("Join") and _status().begins_with("Nobody answered at 127.0.0.1"), "nobody there, and it says: %s" % _status())
	var again: Node = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(again)
	_check(again.get_node("%Address").text == "127.0.0.1", "the next start forgot the address")
	again.queue_free()
	_check(root.get_node("Settings").read(_folder.path_join("lost.json")).join_address == "127.0.0.1", "the address isn't saved")


func _join(address: String) -> void:
	_menu.get_node("%Address").text = address
	_press("Join")
	await _until(func() -> bool: return _net.is_in_session() or not _menu._connecting, "an answer")
	_check(_net.is_in_session() and not _menu.visible, "it didn't get aboard: %s" % _status())


# --- Helpers ------------------------------------------------------------------------------

## Presses a button as a player could: only one that shows.
func _press(button_name: String) -> void:
	var button: Button = _menu.get_node("%" + button_name)
	_check(_menu.visible and button.is_visible_in_tree() and not button.disabled, "%s can't be pressed" % button_name)
	button.pressed.emit()


func _shown(control: String) -> bool:
	return (_menu.get_node("%" + control) as Control).is_visible_in_tree()


func _status() -> String:
	return _menu.get_node("%Status").text


## File -> the two lines in the list.
func _rows() -> Dictionary:
	var rows := {}
	for row in _menu.get_node("%Saves").get_children():
		rows[row.name + ".save"] = PackedStringArray(row.get_child(0).get_children().map(func(line: Label) -> String: return line.text))
	return rows


func _row_of(file: String) -> Node:
	return _menu.get_node("%Saves").get_node(file.trim_suffix(".save"))


func _has_button(file: String, button_name: String) -> bool:
	return _row_of(file).has_node(button_name)


func _press_in(file: String, button_name: String) -> void:
	_check(_has_button(file, button_name), "%s has no %s" % [file, button_name])
	(_row_of(file).get_node(button_name) as Button).pressed.emit()


func _leave() -> void:
	_net.leave()
	await process_frame
	await process_frame


func _put(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _tell(word: String) -> void:
	_put(_folder.path_join(word), PackedByteArray())


func _told(word: String) -> bool:
	return FileAccess.file_exists(_folder.path_join(word))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)


func _until(true_when: Callable, what: String) -> void:
	var deadline := Time.get_ticks_msec() + LIMIT_S * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [LIMIT_S, what])
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout
