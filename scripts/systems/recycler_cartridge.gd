class_name RecyclerCartridge
extends Item
## A cartridge for the oxygen recycler. The recycler works only while a fresh
## cartridge sits in its socket. A failure spends the fitted cartridge, so the
## repair is to take the spent one out and fit a spare. With no fresh spare, a spent
## one can be made fresh by hand at the rinse pump in the galley (RinsePump), which takes
## RINSES good strokes and so a good deal longer than a swap.
##
## `spent` and `rinsed` are host-owned. They are spawn-synced for late joiners and changes
## go out as a reliable RPC. So is `customers`, for the one that a contract delivers.

const RINSES := 10

var spent := false
## How many good strokes of the pump a spent one has had.
var rinsed := 0
## Whether it belongs to a customer. It comes in a Crate.
var customers := false

var _shell: MeshInstance3D
var _handle: MeshInstance3D
var _filter: MeshInstance3D
# What's drawn now, so that nothing is built again while it stays the same.
var _drawn_customers := false


func _ready() -> void:
	super()
	_show_owner()


## CartridgeLooks has what it looks like, by the state above.
func dress() -> void:
	_shell = _add_part("Looks")
	_handle = _add_part("Handle")
	_filter = _add_part("Filter")
	_dress_shell()
	_dress_filter()


func _add_part(part_name: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	add_child(part)
	return part


func _dress_shell() -> void:
	_drawn_customers = customers
	_shell.mesh = CartridgeLooks.shell(self, customers)
	_handle.mesh = CartridgeLooks.handle(self, customers)


func _dress_filter() -> void:
	var mesh := CartridgeLooks.filter(rinsed if spent else CartridgeLooks.FRESH)
	if _filter.mesh != mesh:
		_filter.mesh = mesh


func detail() -> String:
	if not spent:
		return "fresh"
	return "spent" if rinsed == 0 else "spent, rinsed %d of %d" % [rinsed, RINSES]


func hold_hint() -> String:
	return super() + (" · spent: rinse it at the utility room's pump" if spent else "")


## Host only.
func host_set_spent(value: bool) -> void:
	if value != spent or rinsed != 0:
		_apply_spent.rpc(value, 0)


## Host only. One good stroke of the pump.
func host_rinse() -> void:
	if spent:
		_apply_spent.rpc(rinsed + 1 < RINSES, (rinsed + 1) % RINSES)


## Host only. The customer's cartridge is the crew's from now on.
func host_make_ours() -> void:
	_apply_ours.rpc()


func saved_state() -> Dictionary:
	return {"spent": spent, "rinsed": rinsed, "customers": customers}


## Whose it is comes from the contract, which puts a customer's aboard.
func host_restore(saved: Dictionary) -> void:
	if saved.get("spent") is bool and saved.get("rinsed") is float:
		_apply_spent.rpc(saved.spent, clampi(int(saved.rinsed), 0, RINSES - 1) if saved.spent else 0)


@rpc("authority", "call_local", "reliable")
func _apply_spent(value: bool, p_rinsed: int) -> void:
	spent = value
	rinsed = p_rinsed
	print("[item] %s -> %s" % [name, detail()])


@rpc("authority", "call_local", "reliable")
func _apply_ours() -> void:
	customers = false
	_show_owner()
	print("[item] %s is ours" % name)


func _show_owner() -> void:
	display_name = "Customer's cartridge" if customers else "Cartridge"


func _update_visuals() -> void:
	super()
	_dress_filter()
	if customers != _drawn_customers:
		_dress_shell()
	# In its crate the crate's label says it all, and a sealed crate hides it.
	var crate := ItemSocket.find(get_tree(), socket_name()) as CrateSocket if state() == State.SECURED else null
	if crate:
		_label.visible = false
		visible = not crate.is_locked()
	# Under the tap it would cover the pump's gauge. The pump and its hose say how far it is.
	elif state() == State.SECURED and socket_name() == RinsePump.CRADLE:
		_label.visible = false
