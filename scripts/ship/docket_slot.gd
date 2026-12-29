class_name DocketSlot
extends ItemSocket
## The paper slot of the contract terminal. The lever prints a docket into it, and once the
## ship has docked it takes the finished job's docket back, which pays the crew (Docket
## tells CrewFunds). The terminal's own body covers it, so ContractTerminal offers that.
##
## It takes a docket only by hand, like the clip on the pilot's desk.


func _ready() -> void:
	super()
	set_physics_process(false)  # No catching.


## Only the docket of the job the ship has docked with, and not during an alarm.
func accepts(item: Item) -> bool:
	var ship := ShipState.find(get_tree())
	return item is Docket and ship != null and ship.phase == ShipState.Phase.DOCKED \
		and item.contract_id == ship.contract_id and LifeSupport.failed_systems(get_tree()).is_empty()


## A docket for a job that's no longer on offer stays in: it has just been paid for.
func is_locked() -> bool:
	var docket := shown_occupant() as Docket
	return docket != null and not docket.contract_id in ContractBoard.find(get_tree()).state.offers


func insert_hint(_item: Item) -> String:
	return "hand in the docket to get paid"
