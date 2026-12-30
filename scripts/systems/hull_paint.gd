class_name HullPaint
extends Node
## The paint on the outside of a ship that can be repainted, the Jerry-Rig v2: which paints
## the crew has bought and which one is on. A paint is a ShopItem of kind "paint". The one
## without a price is what the ship starts with and always the crew's. A ship without this
## node is sold no paint.
##
## Authority: the host owns both, and sends them in one reliable RPC on every change and to
## a peer when it connects. Only its code may call the host_ functions. Every peer then paints
## its own copy of the hull.

signal changed

## Replicated from the host: the ids of the paints that were bought, in the catalog's order.
var owned: Array[String] = []
## Replicated from the host: the id of the paint on the ship.
var on := ""


func _ready() -> void:
	add_to_group("hull_paint")
	on = start_id()
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(func(_reason: String) -> void: _set_paint([], start_id()))


static func find(tree: SceneTree) -> HullPaint:
	return tree.get_first_node_in_group("hull_paint") as HullPaint


## The paint the ship starts with.
static func start_id() -> String:
	for each in Shop.catalog():
		if each.kind == "paint" and each.price == 0:
			return each.id
	return ""


## Whether the crew has this paint.
func has(id: String) -> bool:
	return id in owned or id == start_id()


## For logs, for example "paint_olive of paint_olive,paint_slate".
func describe() -> String:
	return "%s of %s" % [on, ",".join(owned) if owned else "none"]


# --- Host --------------------------------------------------------------------------

## Host only: the crew gets this paint, and it goes on. False if it isn't a paint, or the
## crew has it already.
func host_add(id: String) -> bool:
	if not _is_host() or not _is_paint(id) or has(id):
		return false
	_send(owned + ([id] as Array[String]), id)
	return true


## Host only: puts on a paint the crew has. False if it doesn't, or it's on already.
func host_paint(id: String) -> bool:
	if not _is_host() or not has(id) or on == id:
		return false
	_send(owned, id)
	return true


## What a save keeps of this. host_restore() takes it back.
func saved_state() -> Dictionary:
	return {"owned": owned.duplicate(), "on": on}


## Host only. Puts back what saved_state() gave. Whatever it can't use is left out: a save
## from before there was paint is the ship as it started.
func host_restore(saved: Dictionary) -> void:
	if not _is_host():
		return
	var ids: Variant = saved.get("owned")
	var to: Array[String] = []
	for id: Variant in ids if ids is Array else []:
		if id is String and _is_paint(id) and id != start_id():
			to.append(id)
	var wanted: Variant = saved.get("on")
	_send(to, wanted if wanted is String and (wanted in to or wanted == start_id()) else start_id())


func _is_host() -> bool:
	return multiplayer.is_server() and Network.is_in_session()


static func _is_paint(id: String) -> bool:
	var it := Shop.item(id)
	return it != null and it.kind == "paint"


func _send(ids: Array[String], id: String) -> void:
	var ordered := Shop.catalog().filter(func(each: ShopItem) -> bool: return each.id in ids) \
		.map(func(each: ShopItem) -> String: return each.id)
	_apply_paint.rpc(PackedStringArray(ordered), id)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_paint.rpc_id(peer_id, PackedStringArray(owned), on)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_paint(ids: PackedStringArray, id: String) -> void:
	_set_paint(ids, id)
	print("[paint] %s" % describe())


func _set_paint(ids: PackedStringArray, id: String) -> void:
	owned.assign(ids)
	on = id
	var it := Shop.item(on)
	get_tree().call_group("v2_hulls", "repaint", it.colors if it else {})
	changed.emit()
