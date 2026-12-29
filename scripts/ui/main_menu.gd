extends CanvasLayer
## Host/join screen, with a way into the crew locker and the settings. It hides
## while in a session and comes back with a reason when the session ends.

signal host_pressed
signal locker_pressed
signal settings_pressed

@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _address_edit: LineEdit = %AddressEdit
@onready var _status: Label = %Status


func _ready() -> void:
	_host_button.pressed.connect(host_pressed.emit)
	_join_button.pressed.connect(_on_join_pressed)
	_address_edit.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	%LockerButton.pressed.connect(locker_pressed.emit)
	%SettingsButton.pressed.connect(settings_pressed.emit)
	Network.session_started.connect(hide)
	Network.session_ended.connect(_on_session_ended)


func _on_join_pressed() -> void:
	var address := _address_edit.text.strip_edges()
	report(Network.join(address if address != "" else "127.0.0.1"))


func report(err: Error) -> void:
	say("Connecting…" if err == OK else "Couldn't start: %s" % error_string(err))


func say(text: String) -> void:
	_status.text = text


func _on_session_ended(reason: String) -> void:
	show()
	_status.text = reason
