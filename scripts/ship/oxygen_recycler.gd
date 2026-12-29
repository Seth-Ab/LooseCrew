class_name OxygenRecycler
extends StaticBody3D
## The oxygen recycler, a ship system. It keeps the cabin air topped up while a
## fresh cartridge sits in its socket (child "RecyclerSocket", a typed
## ItemSocket). A failure spends the fitted cartridge. The repair is to take
## the spent one out and fit a fresh spare. Pulling a fresh cartridge out stops
## the recycler too.
##
## Authority: the host works out the status from what its socket holds, and
## sends every change to every peer as a reliable RPC. A peer that joins later
## gets the current status when it connects. LifeSupport reads `working` to run
## the cabin air down or back up, and the bridge console and alarm lights read
## it through the "ship_systems" group.

@export var system_name := "Oxygen recycler"
## The compartment the bridge names when this system fails.
@export var compartment := "Engine room"

## Replicated from the host.
var working := true
## Why it's down: "cartridge spent" or "no cartridge". Empty while working.
var fault := ""

var _lamp_material := StandardMaterial3D.new()

@onready var _socket: ItemSocket = $RecyclerSocket
@onready var _lamp: MeshInstance3D = $Lamp
@onready var _label: Label3D = $StatusLabel


func _ready() -> void:
	add_to_group("ship_systems")
	_lamp_material.emission_enabled = true
	_lamp.material_override = _lamp_material
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(_on_session_ended)


func is_failed() -> bool:
	return not working


## Host only. Fail the recycler by spending the fitted cartridge. Used by a
## contract's script (ContractScript) and the debug trigger (F6, --fail-recycler).
func host_fail() -> void:
	if not multiplayer.is_server():
		return
	var cartridge := _socket.host_occupant() as RecyclerCartridge
	if cartridge:
		cartridge.host_set_spent(true)
	_host_update()


func _physics_process(_delta: float) -> void:
	if multiplayer.is_server() and Network.is_in_session():
		_host_update()


func _host_update() -> void:
	var cartridge := _socket.host_occupant() as RecyclerCartridge
	var now := ""
	if cartridge == null:
		now = "no cartridge"
	elif cartridge.spent:
		now = "cartridge spent"
	if now != fault:
		_apply_status.rpc(now)


@rpc("authority", "call_local", "reliable")
func _apply_status(p_fault: String) -> void:
	fault = p_fault
	working = p_fault == ""
	print("[recycler] %s" % ("working" if working else "failed: %s" % fault))


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_status.rpc_id(peer_id, fault)


func _on_session_ended(_reason: String) -> void:
	fault = ""
	working = true


func _process(_delta: float) -> void:
	var color := Color(0.2, 0.95, 0.35)
	var text := "OXYGEN RECYCLER\nWORKING"
	if not working:
		var flash := fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5
		color = Color(1.0, 0.15, 0.1) if flash else Color(0.45, 0.05, 0.05)
		text = "OXYGEN RECYCLER\nFAILED: %s\n%s" % [fault.to_upper(),
			"FIT A FRESH CARTRIDGE" if fault == "no cartridge" else "REPLACE THE CARTRIDGE"]
	_lamp_material.albedo_color = color
	_lamp_material.emission = color
	_label.text = text
	_label.modulate = color if working else Color(1.0, 0.3, 0.25)
