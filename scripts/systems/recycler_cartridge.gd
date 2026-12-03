class_name RecyclerCartridge
extends Item
## A cartridge for the oxygen recycler. The recycler works only while a fresh
## cartridge sits in its socket. A failure spends the fitted cartridge, so the
## repair is to take the spent one out and fit a spare.
##
## `spent` is host-owned. It is spawn-synced for late joiners and changes go
## out as a reliable RPC.

var spent := false


func detail() -> String:
	return "spent" if spent else "fresh"


## Host only.
func host_set_spent(value: bool) -> void:
	if value != spent:
		_apply_spent.rpc(value)


@rpc("authority", "call_local", "reliable")
func _apply_spent(value: bool) -> void:
	spent = value
	print("[item] %s -> %s" % [name, detail()])
