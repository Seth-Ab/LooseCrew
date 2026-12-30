class_name MainMenu
extends CanvasLayer
## The start screen: Make a Crew, Join a Crew and Settings, with a way into the crew locker
## until the lobby has it. It hides while in a session, and comes back with a reason when
## one ends or can't be joined.
##
## It's one panel that shows one of its PAGES. Make a Crew offers a new crew and the saves on
## this computer (SaveGame.saves()). scripts/main.gd does the hosting and joining.
##
## --host and --join don't need it: it only shows how they went wrong.

## With the save to go on with or to start, or "" for the one the flags give.
signal host_pressed(save: String)
signal join_pressed(address: String)
signal locker_pressed
signal settings_pressed

## Page -> its title.
const PAGES := {"Home": "LooseCrew", "Make": "Make a Crew", "Join": "Join a Crew", "Delete": "Delete this save?"}
const MONTHS := "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec"
const PROBLEMS := {
	"damaged": "Broken save",
	"newer": "Save from a newer version of the game",
	"locked": "Save that another program is using",
}

var _page := "Home"
var _deleting := ""  # The save that Delete asks about.
var _connecting := false

@onready var _title: Label = %Title
@onready var _status: Label = %Status
@onready var _saves: VBoxContainer = %Saves
@onready var _address: LineEdit = %Address
@onready var _join: Button = %Join


func _ready() -> void:
	%MakeCrew.pressed.connect(open_page.bind("Make"))
	%JoinCrew.pressed.connect(open_page.bind("Join"))
	%SettingsButton.pressed.connect(settings_pressed.emit)
	%LockerButton.pressed.connect(locker_pressed.emit)
	%NewCrew.pressed.connect(func() -> void: host_pressed.emit(SaveGame.new_path()))
	_join.pressed.connect(_on_join)
	_address.text_submitted.connect(func(_text: String) -> void: _on_join())
	%DeleteYes.pressed.connect(_on_delete)
	%DeleteNo.pressed.connect(back)
	%MakeBack.pressed.connect(back)
	%JoinBack.pressed.connect(back)
	_address.text = Settings.values.join_address
	var own := Network.own_address()
	%OwnAddress.text = "Crewmates on your network join you at %s" % own if own != "" \
		else "This computer isn't on a network, so nobody else can join you."
	_show_page("Home")
	Network.session_started.connect(_on_session_started)
	Network.session_ended.connect(_on_session_ended)


func open_page(page: String) -> void:
	_show_page(page)
	# Never on what deletes something.
	var first: Control = {"Home": %MakeCrew, "Make": %NewCrew, "Join": _address, "Delete": %DeleteNo}[page]
	first.grab_focus()
	if page == "Join":
		_address.caret_column = _address.text.length()


## The page before this one. It also gives up on joining.
func back() -> void:
	if _connecting:
		_set_connecting(false)
		Network.leave()
	open_page("Make" if _page == "Delete" else "Home")


func say(text: String) -> void:
	_status.text = text
	_status.visible = text != ""


## How starting to join went. Whether anyone answers comes later, when the session starts
## or ends.
func connecting(err: Error) -> void:
	_set_connecting(err == OK)
	say("Looking for the crew at %s…" % _address.text if err == OK else \
		"There's no computer called %s. Check the address." % _address.text)


func _show_page(page: String) -> void:
	_page = page
	_title.text = PAGES[page]
	for each: String in PAGES:
		get_node("%" + each + "Page").visible = each == page
	say("")
	if page == "Make":
		_list_saves()


func _set_connecting(on: bool) -> void:
	_connecting = on
	_join.disabled = on
	_address.editable = not on
	%JoinBack.text = "Cancel" if on else "Back"


func _on_join() -> void:
	if _connecting:
		return
	var address := _address.text.strip_edges()
	_address.text = address
	if address == "" or not Settings.is_address(address):
		say("Type the Captain's address first." if address == "" else "That isn't an address. It looks like 192.168.1.20.")
		return
	Settings.change({"join_address": address})
	join_pressed.emit(address)


func _on_session_started() -> void:
	_set_connecting(false)
	hide()
	_show_page("Home")


## A join that failed stays on its page, to try again.
func _on_session_ended(reason: String) -> void:
	show()
	_set_connecting(false)
	say(reason)


func _unhandled_input(event: InputEvent) -> void:
	if visible and _page != "Home" and event.is_action_pressed("ui_cancel"):
		back()
		get_viewport().set_input_as_handled()


# --- Saves ------------------------------------------------------------------------------

func _list_saves() -> void:
	for row in _saves.get_children():
		_saves.remove_child(row)
		row.queue_free()
	var found := SaveGame.saves()
	%OldCrews.text = "Or go on with an old crew:" if found else "Your crews are listed here once they've been out."
	%SavesScroll.visible = not found.is_empty()
	for save in found:
		_saves.add_child(_row(save))


func _row(save: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.name = save.path.get_file().get_basename()
	row.add_theme_constant_override("separation", 8)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var lines := describe(save)
	for i in lines.size():
		var line := Label.new()
		line.text = lines[i]
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.tooltip_text = lines[i]
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		if i > 0:
			line.modulate.a = 0.7
			line.add_theme_font_size_override("font_size", 13)
		texts.add_child(line)
	if save.problem == "":
		row.add_child(_button("Resume", _on_resume.bind(save.path)))
	row.add_child(_button("Delete", _ask_delete.bind(save.path, "\n".join(lines))))
	return row


func _button(text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.name = text
	button.text = text
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(pressed)
	return button


## A save in two lines: who, and then the ship, the place, the funds and the date.
static func describe(save: Dictionary) -> PackedStringArray:
	var date := date_text(save.date)
	if save.problem != "":
		return [PROBLEMS[save.problem], "%s · %s" % [save.path.get_file(), date]]
	var names := PackedStringArray()
	for crew_name: String in save.crew:
		if names.is_empty():
			names.append(("Captain %s" % crew_name).strip_edges())
		else:
			names.append(crew_name if crew_name != "" else "unnamed")
	return [", ".join(names) if names else "Nobody we know",
		" · ".join([save.ship, save.place if save.place != "" else "unknown place", "%d cr" % save.funds, date])]


## "28 Dec 2026, 14:05", in this computer's time.
static func date_text(unix: int) -> String:
	var at := Time.get_datetime_dict_from_unix_time(unix + Time.get_time_zone_from_system().bias * 60)
	return "%d %s %d, %02d:%02d" % [at.day, MONTHS.get_slice(" ", at.month - 1), at.year, at.hour, at.minute]


func _on_resume(path: String) -> void:
	if SaveGame.is_there(path):
		host_pressed.emit(path)
	else:
		_list_saves()
		say("That save isn't there any more.")


func _ask_delete(path: String, about: String) -> void:
	_deleting = path
	%DeleteAbout.text = about
	open_page("Delete")


func _on_delete() -> void:
	var err := SaveGame.remove(_deleting)
	open_page("Make")
	if err != OK:
		say("Couldn't delete it: %s" % error_string(err))
