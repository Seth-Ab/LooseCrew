class_name Crate
extends Item
## A customer's crate, small enough for one person, with a cartridge inside. Holding E on
## its lid breaks the seal, and that can't be undone. Then E on the open top takes the
## cartridge out, or puts it back in.
##
## What's inside is an item of its own, secured in the crate's socket (CrateSocket), which
## is locked while the crate is sealed. So the host only owns `sealed`, besides an item's
## usual state. It's spawn-synced, and breaking the seal goes out as a reliable RPC.

const SIZE := Vector3(0.6, 0.4, 0.4)
const WALL := 0.03

var sealed := true

var _closed: Node3D
var _open: Node3D

@onready var socket: CrateSocket = $CrateSocket


func _ready() -> void:
	super()
	add_collision_exception_with(socket)
	_show_lid()


func detail() -> String:
	if sealed:
		return "sealed"
	return "open" if socket.shown_occupant() else "empty"


func hold_hint() -> String:
	return "E hand it over · G release" + (" · a crewmate can open it, or let go first" if sealed else "")


## Where it's drawn. The host draws a loose one between physics ticks.
func drawn_transform() -> Transform3D:
	return global_transform * _parts_shift


# --- Opening it -----------------------------------------------------------------------

func request_open() -> void:
	if multiplayer.is_server():
		_rpc_open()
	else:
		_rpc_open.rpc_id(1)


@rpc("any_peer", "reliable")
func _rpc_open() -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	var player := Player.find(get_tree(), peer)
	var air := LifeSupport.find(get_tree())  # The v2 gray box has none yet.
	if not sealed or player == null or player.global_position.distance_to(global_position) > HOST_REACH \
			or (air and air.breathing_of(peer)[0] == LifeSupport.Source.BLACKOUT):
		print("[item] %s stays shut for %d" % [name, peer])
		return
	_apply_open.rpc(peer)


func saved_state() -> Dictionary:
	return {"sealed": sealed}


func host_restore(saved: Dictionary) -> void:
	if sealed and saved.get("sealed") is bool and not saved.sealed:
		_apply_open.rpc(0)


@rpc("authority", "call_local", "reliable")
func _apply_open(by: int) -> void:
	sealed = false
	_show_lid()
	print("[item] %s opened by %d" % [name, by])


## Host only. What's inside must not push the crate it's in.
func host_pack(item: Item) -> void:
	add_collision_exception_with(item)


func _update_visuals() -> void:
	super()
	# In your own hand it's in the way of what you aim at.
	socket.collision_layer = 0 if state() == State.HELD and holder() == multiplayer.get_unique_id() else collision_layer


# --- Looks ------------------------------------------------------------------------------

## CrateLooks has what it looks like.
func dress() -> void:
	($Band as MeshInstance3D).mesh = CrateLooks.band()
	_closed = CrateLooks.closed(self)
	_open = CrateLooks.opened(self)
	for part: Node3D in [CrateLooks.box(self), _closed, _open]:
		add_child(part)
	_show_lid()


func _show_lid() -> void:
	_closed.visible = sealed
	_open.visible = not sealed
