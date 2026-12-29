class_name ContractEvents
extends Node
## Runs the script of the contract the crew is on (ContractScript), if it has one. The host
## starts it when the contract is taken, tells it when the ship docks, and drops it when
## the job is given up or paid for. Clients have none of it.

## Host only: put an item aboard. scripts/main.gd makes one of ITEM_SCENES[kind], calls
## `setup` with it and then spawns it on every peer.
signal loading(kind: String, item_name: String, at: Transform3D, setup: Callable)

## Host only. False leaves contracts without their scripts. Set by --no-contract-scripts,
## for tests of something else.
static var enabled := true

## Host only: the script running now, or null.
var running: ContractScript


## Here and not in _ready(), so that nodes before this one find it in theirs.
func _enter_tree() -> void:
	add_to_group("contract_events")


func _ready() -> void:
	ContractBoard.find(get_tree()).taken_changed.connect(_on_taken_changed)
	ShipState.find(get_tree()).changed.connect(_on_ship_changed)
	Network.session_ended.connect(func(_reason: String) -> void: running = null)


static func find(tree: SceneTree) -> ContractEvents:
	return tree.get_first_node_in_group("contract_events") as ContractEvents


## Host only: takes an item away again, wherever it is.
func host_unload(item: Item) -> void:
	if is_instance_valid(item) and item.is_inside_tree():
		item.get_parent().remove_child(item)
		item.queue_free()


## What a save keeps of the script that's running. host_restore() takes it back. The cargo is
## saved with the other items.
func saved_state() -> Dictionary:
	return running.saved_state() if running else {}


## Host only, once the board has its job back, which started the script anew.
func host_restore(saved: Dictionary) -> void:
	if running and _is_host():
		running.restore(saved)
		_on_ship_changed()  # Docked, but the save doesn't say how the job ended.


func _is_host() -> bool:
	return multiplayer.is_server() and Network.is_in_session()


func _on_taken_changed(id: String) -> void:
	if not _is_host():
		return
	if running:
		var over := running
		running = null
		if over.ending != "":
			over.on_paid()
		else:
			over.on_given_up()
	var def := ContractBoard.find(get_tree()).contract(id)
	if def and def.events and enabled:
		running = def.events.new()
		running.events = self
		running.on_taken()


func _on_ship_changed() -> void:
	if running and _is_host() and running.ending == "" \
			and ShipState.find(get_tree()).phase == ShipState.Phase.DOCKED:
		running.on_docked()
		print("[events] ending %s" % running.ending)


func _physics_process(_delta: float) -> void:
	if running and _is_host():
		running.on_tick()
