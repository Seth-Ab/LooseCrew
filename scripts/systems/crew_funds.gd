class_name CrewFunds
extends Node
## The crew's shared money. A finished contract pays into it, once: the ship docks at the
## job's place (ShipState), and someone puts the docket into the contract terminal's slot
## (DocketSlot). It starts at nothing. The Shop, gas and tows spend it.
##
## Authority: the host owns the funds. It sends them as a reliable RPC on every change and
## to a peer when it connects. A payout goes out as its own RPC, so that every peer can
## show it, and a peer that joins later only gets the funds.

## The funds changed, on every peer.
signal changed
## The crew was paid this much for a contract, on every peer. `line` is what the customer
## has to say about it, or "".
signal paid(contract_id: String, amount: int, line: String)

## Replicated from the host. In credits, never below 0.
var funds := 0


## Here and not in _ready(), so that nodes before this one find it in theirs.
func _enter_tree() -> void:
	add_to_group("crew_funds")


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(func(_reason: String) -> void: _set_funds(0))


static func find(tree: SceneTree) -> CrewFunds:
	return tree.get_first_node_in_group("crew_funds") as CrewFunds


## What a finished contract pays. Everything that lowers or raises a payout goes here and
## nowhere else. Only the host knows how the job went (ContractEvents), so ask it there.
func payout_for(def: ContractDef) -> int:
	var script := _script_of(def.id)
	return maxi(roundi(def.full_pay() * (script.pay_share if script else 1.0)), 0)


## Host only: the script of the job the crew is on, if it's this one and has one.
func _script_of(contract_id: String) -> ContractScript:
	var events := ContractEvents.find(get_tree())
	return events.running if events and contract_id == ContractBoard.find(get_tree()).state.taken else null


# --- Host --------------------------------------------------------------------------

## Host only. Pays for the contract the ship has docked with, and ends it: the board then
## puts up new offers, which parks the ship. False if there's nothing to pay for it, so a
## job never pays twice.
func host_pay_out(contract_id: String) -> bool:
	var board := ContractBoard.find(get_tree())
	var ship := ShipState.find(get_tree())
	if not _is_host() or ship.phase != ShipState.Phase.DOCKED or contract_id != ship.contract_id \
			or contract_id != board.state.taken:
		return false
	var amount := payout_for(board.contract(contract_id))
	var script := _script_of(contract_id)
	_apply_payout.rpc(contract_id, amount, funds + amount, script.pay_line if script else "")
	board.host_finish()
	return true


## Host only. Spends this much. False, with nothing spent, if the crew doesn't have it.
func host_spend(amount: int) -> bool:
	if not _is_host() or amount < 0 or amount > funds:
		return false
	_apply_funds.rpc(funds - amount)
	return true


## What the crew would pay of this much: all of it, or whatever it has.
func can_pay(amount: int) -> int:
	return clampi(amount, 0, funds)


## Host only. For gas and tows, which a crew always gets: takes this much, or whatever the
## crew has if that's less.
func host_charge(amount: int) -> void:
	if can_pay(amount) > 0:
		host_spend(can_pay(amount))


## What a save keeps of this. host_restore() takes it back.
func saved_state() -> Dictionary:
	return {"funds": funds}


## Host only. Puts back what saved_state() gave. False if it isn't that: a save comes from
## a file, where a whole number may have become a float.
func host_restore(saved: Dictionary) -> bool:
	var value: Variant = saved.get("funds")
	if not _is_host() or not (value is int or value is float) or value < 0 or value != floorf(value):
		return false
	_apply_funds.rpc(int(value))
	return true


func _is_host() -> bool:
	return multiplayer.is_server() and Network.is_in_session()


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_funds.rpc_id(peer_id, funds)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_funds(to: int) -> void:
	_set_funds(to)
	print("[funds] %d cr" % funds)


@rpc("authority", "call_local", "reliable")
func _apply_payout(contract_id: String, amount: int, to: int, line: String) -> void:
	_set_funds(to)
	print("[funds] paid %d cr for %s, %d cr in all" % [amount, contract_id, funds])
	paid.emit(contract_id, amount, line)


func _set_funds(to: int) -> void:
	funds = to
	changed.emit()
