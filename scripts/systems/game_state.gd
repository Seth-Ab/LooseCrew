extends Node
## Autoload `GameState`. Ship-wide state that the host owns and clients mirror.
##
## Gravity: anyone can ask to change it (the gravity switch does), but only
## the host decides, then tells every peer with a reliable RPC. Peers that join
## later get the current value when they connect.

signal gravity_changed(on: bool)

var gravity_on := true


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(func(_reason: String) -> void: _set_gravity_local(true))


## Ask the host to set gravity. Safe to call on any peer.
func request_gravity(on: bool) -> void:
	if multiplayer.is_server():
		_host_set_gravity(on)
	else:
		_request_gravity.rpc_id(1, on)


func request_toggle_gravity() -> void:
	request_gravity(not gravity_on)


@rpc("any_peer", "reliable")
func _request_gravity(on: bool) -> void:
	if multiplayer.is_server():
		_host_set_gravity(on)


func _host_set_gravity(on: bool) -> void:
	if on != gravity_on:
		_apply_gravity.rpc(on)


@rpc("authority", "call_local", "reliable")
func _apply_gravity(on: bool) -> void:
	_set_gravity_local(on)


func _set_gravity_local(on: bool) -> void:
	if on == gravity_on:
		return
	gravity_on = on
	print("[game] gravity %s" % ("on" if on else "off"))
	gravity_changed.emit(on)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_gravity.rpc_id(peer_id, gravity_on)
