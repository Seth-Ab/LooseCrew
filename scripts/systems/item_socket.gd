class_name ItemSocket
extends StaticBody3D
## A typed receptacle (recycler cartridge, crate rack, gun canister). The host
## owns what's in it: a held item goes in when its holder interacts with the
## socket, and a loose item of the right type that drifts slowly into the
## capture zone snaps in by itself.

const CAPTURE_RADIUS := 0.55
const CAPTURE_MAX_SPEED := 4.0

@export var accepted_type: StringName = &"tank"

var _lamp_material := StandardMaterial3D.new()

@onready var _mount: Marker3D = $Mount
@onready var _lamp: MeshInstance3D = $Lamp
@onready var _label: Label3D = $Label


static func find(tree: SceneTree, socket_name: String) -> ItemSocket:
	if socket_name == "":
		return null
	for socket: ItemSocket in tree.get_nodes_in_group("sockets"):
		if socket.name == socket_name:
			return socket
	return null


func _ready() -> void:
	add_to_group("sockets")
	_lamp_material.emission_enabled = true
	_lamp.material_override = _lamp_material


func mount_transform() -> Transform3D:
	return _mount.global_transform


## From how near a loose item snaps in.
func capture_radius() -> float:
	return CAPTURE_RADIUS


func accepts(item: Item) -> bool:
	return item.item_type == accepted_type


## Whether what's in it is locked in. The host refuses to let it be taken then, and
## the HUD gives the take hint as a reason and not as something E does.
func is_locked() -> bool:
	return false


## Host only: the item the host has secured here, if any.
func host_occupant() -> Item:
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item.net_state == Item.State.SECURED and item.net_socket == name:
			return item
	return null


## The item shown in this socket on this peer, including local predictions.
func shown_occupant() -> Item:
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item.state() == Item.State.SECURED and item.socket_name() == name:
			return item
	return null


func interact_hint() -> String:
	return "%s socket (%s)" % [String(accepted_type).capitalize(),
		"full" if shown_occupant() else "empty"]


## What the HUD offers, after "E: ", for putting `item` in or taking it out.
func insert_hint(item: Item) -> String:
	return "put %s in socket" % item.display_name


func take_hint(item: Item) -> String:
	return "take %s out" % item.display_name


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or not Network.is_in_session() or host_occupant():
		return
	var mount := _mount.global_position
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item.net_state == Item.State.LOOSE and accepts(item) \
				and item.global_position.distance_to(mount) <= capture_radius() \
				and item.linear_velocity.length() <= CAPTURE_MAX_SPEED:
			item.host_secure(self)
			return


func _process(_delta: float) -> void:
	var full := shown_occupant() != null
	var color := Color(0.2, 0.95, 0.35) if full else Color(1.0, 0.6, 0.1)
	_lamp_material.albedo_color = color
	_lamp_material.emission = color
	_label.text = "%s SOCKET\n%s" % [String(accepted_type).capitalize().to_upper(),
		"SECURED" if full else "EMPTY"]
	_label.modulate = color
