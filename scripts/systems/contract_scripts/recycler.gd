extends ContractScript
## The first contract: a replacement oxygen recycler cartridge for the depot. Halfway
## there the ship's own recycler fails, and the spare on the shelf turns out to be used. The
## crew can
##   - race on the air in their tanks ("raced", full pay),
##   - rinse a spent cartridge at the galley's pump and fit it ("repaired", full pay), or
##   - open the customer's crate and fit what's in it ("used", half pay).
## Fitting the customer's cartridge counts as using it, even if it goes back in its crate.
## Where the crate and the cartridge are at the end doesn't matter, so losing them can't
## leave the crew stuck.
##
## It happens once each time the job is taken, at the same distance on every route.

const FAILS_AT := 0.5
const USED_SHARE := 0.5
const USED_LINE := "Yours broke, so ours is used. Half pay."
const RECYCLER_SOCKET := "RecyclerSocket"

var _crate: Crate
var _part: RecyclerCartridge
var _part_used := false
var _failed := false


func on_taken() -> void:
	var spot: Marker3D = events.get_tree().get_first_node_in_group("cargo_spot")
	events.loading.emit("Crate", "Crate", spot.global_transform, func(crate: Crate) -> void: _crate = crate)
	events.loading.emit("Cartridge", "CustomerCartridge", _crate.socket.mount_transform(), func(part: RecyclerCartridge) -> void:
		part.customers = true
		part.net_state = Item.State.SECURED
		part.net_socket = _crate.socket.name
		_part = part)
	_crate.host_pack(_part)


func saved_state() -> Dictionary:
	return super().merged({"part_used": _part_used, "failed": _failed})


func restore(saved: Dictionary) -> void:
	super(saved)
	_part_used = saved.get("part_used") is bool and saved.part_used
	_failed = saved.get("failed") is bool and saved.failed


func on_tick() -> void:
	if _part.net_state == Item.State.SECURED and _part.net_socket == RECYCLER_SOCKET:
		_part_used = true
	var ship := ShipState.find(events.get_tree())
	if not _failed and ship.is_travelling() and ship.progress() >= FAILS_AT:
		_failed = true
		print("[events] the recycler fails at %.2f of %.1f parsecs" % [ship.covered_now(), ship.trip_parsecs()])
		# No spare is any good, wherever the crew has put it. Only now, so that nobody
		# can rinse one before leaving.
		for cartridge in _cartridges():
			if not cartridge.customers:
				cartridge.host_set_spent(true)
		_recycler().host_fail()


func on_docked() -> void:
	if _part_used:
		ending = "used"
		pay_share = USED_SHARE
		pay_line = USED_LINE
	else:
		ending = "raced" if _recycler().is_failed() else "repaired"
	_service()


func on_paid() -> void:
	events.host_unload(_crate)
	if _part_used:
		_part.host_make_ours()  # They paid for it.
	else:
		events.host_unload(_part)


func on_given_up() -> void:
	events.host_unload(_part)
	events.host_unload(_crate)


## The depot makes the ship's cartridges fresh again, and fits one if there's none. A crew
## that raced would otherwise have no air at the dock, and the contract terminal pays
## nobody during an alarm.
func _service() -> void:
	var socket := ItemSocket.find(events.get_tree(), RECYCLER_SOCKET)
	var ours: Array[RecyclerCartridge] = []
	for cartridge in _cartridges():
		cartridge.host_set_spent(false)
		if not cartridge.customers:
			ours.append(cartridge)
	if socket.host_occupant() == null and ours:
		# Rather not one out of somebody's hand.
		ours.sort_custom(func(a: RecyclerCartridge, b: RecyclerCartridge) -> bool:
			return a.net_state != Item.State.HELD and b.net_state == Item.State.HELD)
		ours[0].host_secure(socket)


func _cartridges() -> Array[RecyclerCartridge]:
	var found: Array[RecyclerCartridge] = []
	for item in events.get_tree().get_nodes_in_group("items"):
		if item is RecyclerCartridge:
			found.append(item)
	return found


func _recycler() -> OxygenRecycler:
	for system in events.get_tree().get_nodes_in_group("ship_systems"):
		if system is OxygenRecycler:
			return system
	return null
