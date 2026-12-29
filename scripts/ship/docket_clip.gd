class_name DocketClip
extends ItemSocket
## The clipboard on the pilot's desk. While a contract's docket is on it, the crew is
## on that contract (Docket tells the ContractBoard). +Z is up out of the desk and +Y
## points at the window.
##
## A docket only goes on by hand. Other sockets catch what drifts close, but that would
## take a job nobody meant to take, or take one back as soon as it's given up.
##
## It's locked from when the ship leaves until it has docked (ShipState), so a trip always
## has its job. Then the docket comes off to be paid for (DocketSlot).

const BOARD := Vector2(0.28, 0.34)
const LOCKED := "The docket is locked until the ship has docked"


func _ready() -> void:
	super()
	set_physics_process(false)  # No catching.
	var kit := ShipKit.new()
	kit.block("dark", Vector3(BOARD.x, BOARD.y, 0.016), Transform3D.IDENTITY, 0.007)
	kit.block("dark", Vector3(BOARD.x * 0.8, 0.03, 0.02), ShipKit.at(0, BOARD.y / 2.0 - 0.03, -0.012), 0.005)
	kit.block("steel", Vector3(0.1, 0.026, 0.016), ShipKit.at(0, BOARD.y / 2.0 - 0.016, 0.014), 0.005)
	add_child(kit.build("Clipboard"))
	# The paper covers this.
	add_child(ShipKit.lettering("Clip docket\nhere", ShipKit.at(0, -0.01, 0.0095), Vector2(0.2, 0.034), "pale", 700))


## Only for a contract that's still on offer, while the ship is parked.
func accepts(item: Item) -> bool:
	var board := ContractBoard.find(get_tree())
	return item is Docket and board != null and item.contract_id in board.state.offers \
		and ShipState.find(get_tree()).phase == ShipState.Phase.PARKED


func is_locked() -> bool:
	var ship := ShipState.find(get_tree())
	return ship != null and ship.phase in [ShipState.Phase.TRAVELLING, ShipState.Phase.ARRIVED]


func interact_hint() -> String:
	return LOCKED if is_locked() else "A contract's docket goes here"


func insert_hint(_item: Item) -> String:
	return "clip the docket to take the job"


func take_hint(_item: Item) -> String:
	if is_locked():
		return LOCKED
	return "take the docket off to get paid for it" if ShipState.find(get_tree()).phase == ShipState.Phase.DOCKED \
		else "take the docket off to give up the job"
