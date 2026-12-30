class_name ShipUpgrades
extends Node
## Which upgrades the ship has. The Shop sells the fuel cells, and a host fits any of
## them with --upgrades. They're only looks so far: a fitted part takes the place of its
## empty mount, and none of them does anything yet, apart from the fuel cells, which
## hold gas (EngineSystem).
##
## Authority: the host owns `fitted` and sends the whole of it as a reliable RPC on
## every change, and to a peer when it connects. Each peer then shows the parts:
## every mount given a part with ShipKit.upgrade() has the id of the upgrade it's
## for, and the gravity stabilizer shows its own better model. The fuel cells are
## part of the engines' state, so EngineSystem sets those on the host.

## The fitted upgrades changed, on every peer.
signal changed

## Every upgrade there is. The contract terminal isn't one: every ship gets it (#72).
const IDS: Array[String] = ["switchboard", "battery", "fuel_pump", "winch", "call_box",
	"camera_screens", "fuel_cell_2", "fuel_cell_3", "stabilizer_mk2"]
const ALL := "all"

## Replicated from the host, in the order of IDS.
var fitted: Array[String] = []

# What sessions this peer hosts start with, from --upgrades.
var _start: Array[String] = []


func _ready() -> void:
	add_to_group("ship_upgrades")
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(func(_reason: String) -> void: _set_fitted([]))


static func find(tree: SceneTree) -> ShipUpgrades:
	return tree.get_first_node_in_group("ship_upgrades") as ShipUpgrades


## The upgrades of sessions this peer hosts: ids, or "all". Call it before hosting.
func set_start(ids: PackedStringArray) -> void:
	_start.clear()
	for id in ids:
		if id == ALL:
			_start.assign(IDS)
		elif _is_known(id) and not id in _start:
			_start.append(id)


func has(id: String) -> bool:
	return id in fitted


## How many fuel cells the ship has, with the one it starts with. They stand in
## order, so either upgrade alone gives it the second.
func fuel_cells() -> int:
	return 1 + int(has("fuel_cell_2")) + int(has("fuel_cell_3"))


## For logs, for example "battery,winch".
func describe() -> String:
	return ",".join(fitted) if fitted else "none"


## For logs: the upgrades this peer shows, worked out from the ship itself, for
## example "battery,call_box cells 1 stabilizer mk1".
func describe_shown() -> String:
	var shown := PackedStringArray()
	for id in IDS:
		var mounts := get_tree().get_nodes_in_group("upgrade_mounts").filter(
			func(mount: ShipKit.Mount) -> bool: return mount.upgrade == id)
		if mounts and mounts.all(func(mount: ShipKit.Mount) -> bool: return mount.part.visible and not mount.visible):
			shown.append(id)
	var engines := get_tree().get_first_node_in_group("engine_view") as EngineView
	var stabilizer := get_tree().get_first_node_in_group("gravity_stabilizers") as GravityStabilizerView
	return "%s cells %d stabilizer %s" % [",".join(shown) if shown else "none", engines.state.cells,
		"none" if stabilizer == null else "mk2" if stabilizer.is_mk2() else "mk1"]


# --- Host --------------------------------------------------------------------------

## Host only: puts in what the session starts with. Call it before the engines start.
func host_start() -> void:
	_send(_start)


## Host only. False if there's no such upgrade, or the ship has it already.
func host_fit(id: String) -> bool:
	if not _is_host() or not _is_known(id) or has(id):
		return false
	_send(fitted + ([id] as Array[String]))
	return true


## Host only. False if the ship doesn't have it.
func host_remove(id: String) -> bool:
	if not _is_host() or not has(id):
		return false
	_send(fitted.filter(func(other: String) -> bool: return other != id))
	return true


## What a save keeps of this. host_restore() takes it back.
func saved_state() -> Dictionary:
	return {"upgrades": fitted.duplicate()}


## Host only. Puts back what saved_state() gave, in place of what's fitted. Do it before
## EngineSystem's, whose gas needs the cells. False, with nothing changed, if it isn't that.
func host_restore(saved: Dictionary) -> bool:
	var ids: Variant = saved.get("upgrades")
	if not _is_host() or not ids is Array or not ids.all(func(id: Variant) -> bool: return id is String and _is_known(id)):
		return false
	var to: Array[String] = []
	to.assign(ids)
	_send(to)
	return true


func _is_host() -> bool:
	return multiplayer.is_server() and Network.is_in_session()


func _is_known(id: String) -> bool:
	if id in IDS:
		return true
	push_warning("Unknown upgrade '%s'. Known: %s" % [id, ", ".join(IDS)])
	return false


func _send(ids: Array[String]) -> void:
	_apply_fitted.rpc(PackedStringArray(IDS.filter(func(id: String) -> bool: return id in ids)))


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_fitted.rpc_id(peer_id, PackedStringArray(fitted))


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_fitted(ids: PackedStringArray) -> void:
	_set_fitted(ids)
	print("[upgrades] %s" % describe())


func _set_fitted(ids: PackedStringArray) -> void:
	fitted.assign(ids)
	for mount: ShipKit.Mount in get_tree().get_nodes_in_group("upgrade_mounts"):
		mount.fit(has(mount.upgrade))
	get_tree().call_group("gravity_stabilizers", "fit_mk2", has("stabilizer_mk2"))
	changed.emit()
