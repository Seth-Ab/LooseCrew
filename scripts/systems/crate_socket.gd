class_name CrateSocket
extends ItemSocket
## The top of a customer's crate (Crate), with their cartridge under it. Holding E breaks
## the seal. Once it's open, it takes only that cartridge back, and only by hand.

## How long E is held. Nobody should break the seal by accident.
const HOLD_MS := 1500

@onready var _crate: Crate = get_parent()


func _ready() -> void:
	super()
	set_physics_process(false)  # No catching.


## Where the cartridge is drawn, with the crate and not a tick behind it.
func mount_transform() -> Transform3D:
	return _crate.drawn_transform() * transform * _mount.transform


func accepts(item: Item) -> bool:
	return item is RecyclerCartridge and item.customers and not _crate.sealed


func is_locked() -> bool:
	return _crate.sealed


func interact_hint() -> String:
	return "The customer's crate, %s" % _crate.detail()


func insert_hint(_item: Item) -> String:
	return "put the customer's cartridge back"


func take_hint(_item: Item) -> String:
	return "Hold E: break the seal on the customer's crate" if _crate.sealed else "take the customer's cartridge out"


## E went down on it, with an empty hand (Player).
func interact(player: Node) -> void:
	if _crate.sealed:
		player.hold_interact(self)


## E was down for HOLD_MS (Player).
func held() -> void:
	_crate.request_open()
