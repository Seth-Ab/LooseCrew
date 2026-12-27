extends CanvasLayer
## Host/join screen, with a way into the crew locker and the settings. It hides
## while in a session and comes back with a reason when the session ends.

signal locker_pressed
signal settings_pressed

@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _address_edit: LineEdit = %AddressEdit
@onready var _status: Label = %Status


func _ready() -> void:
	_host_button.pressed.connect(func() -> void: _report(Network.host()))
	_join_button.pressed.connect(_on_join_pressed)
	_address_edit.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	%LockerButton.pressed.connect(locker_pressed.emit)
	%SettingsButton.pressed.connect(settings_pressed.emit)
	Network.session_started.connect(hide)
	Network.session_ended.connect(_on_session_ended)


func _on_join_pressed() -> void:
	var address := _address_edit.text.strip_edges()
	_report(Network.join(address if address != "" else "127.0.0.1"))


func _report(err: Error) -> void:
	_status.text = "Connecting…" if err == OK else "Couldn't start: %s" % error_string(err)


func _on_session_ended(reason: String) -> void:
	show()
	_status.text = reason
