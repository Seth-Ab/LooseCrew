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
	_build()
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

func _show_lid() -> void:
	_closed.visible = sealed
	_open.visible = not sealed


func _build() -> void:
	var kit := ShipKit.new()
	var side := SIZE.y - WALL  # The lid is the rest.
	var middle := -WALL / 2.0
	kit.block("bone", Vector3(SIZE.x, WALL, SIZE.z), ShipKit.at(0, (WALL - SIZE.y) / 2.0, 0), 0.008)
	for way: float in [-1.0, 1.0]:
		kit.block("bone", Vector3(SIZE.x, side, WALL), ShipKit.at(0, middle, way * (SIZE.z - WALL) / 2.0), 0.008)
		kit.block("bone", Vector3(WALL, side, SIZE.z), ShipKit.at(way * (SIZE.x - WALL) / 2.0, middle, 0), 0.008)
		for x: float in [-1.0, 1.0]:
			kit.block("dark", Vector3(0.05, side, 0.012), ShipKit.at(x * 0.24, middle, way * SIZE.z / 2.0), 0.004)
	add_child(kit.build("Box"))
	for way: float in [1.0, -1.0]:
		var face := ShipKit.at(0, 0, way * (SIZE.z / 2.0 + 0.001), Vector3(0, 0.0 if way > 0.0 else PI, 0))
		add_child(ShipKit.lettering("Halfway Depot", face * ShipKit.at(0, 0.115, 0), Vector2(0.38, 0.06)))
		add_child(ShipKit.lettering("Recycler cartridge\nIf used: half pay", face * ShipKit.at(0, -0.12, 0), Vector2(0.38, 0.042), "ink", 700))

	var top := (SIZE.y - WALL) / 2.0
	kit = ShipKit.new()
	kit.block("bone", Vector3(SIZE.x, WALL, SIZE.z), ShipKit.at(0, top, 0), 0.008)
	kit.block("tape", Vector3(SIZE.x + 0.006, 0.004, 0.07), ShipKit.at(0, SIZE.y / 2.0, 0), 0.001)
	kit.block("alarm", Vector3(0.12, 0.006, 0.09), ShipKit.at(0, SIZE.y / 2.0, 0), 0.002)
	_closed = kit.build("LidClosed")
	add_child(_closed)
	# Hanging down behind it.
	kit = ShipKit.new()
	kit.block("bone", Vector3(SIZE.x, SIZE.z * 0.9, WALL), ShipKit.at(0, top - SIZE.z * 0.45, -(SIZE.z + WALL) / 2.0 - 0.004), 0.008)
	_open = kit.build("LidOpen")
	add_child(_open)
