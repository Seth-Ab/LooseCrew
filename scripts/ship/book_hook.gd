class_name BookHook
extends ItemSocket
## Where the code book (CodeBook) hangs, on the bridge's port wall. +Z is out of the wall.


func _ready() -> void:
	super()
	var kit := ShipKit.new()
	kit.block("dark", Vector3(0.3, 0.38, 0.016), ShipKit.at(0, 0, 0.008), 0.007)
	kit.block("steel", Vector3(0.12, 0.03, 0.05), ShipKit.at(0, 0.165, 0.03), 0.008)
	add_child(kit.build("Board"))
	# The book covers this.
	add_child(ShipKit.lettering("Code book", ShipKit.at(0, -0.02, 0.0175), Vector2(0.24, 0.05), "pale", 700))


func interact_hint() -> String:
	return "The code book hangs here"


func insert_hint(_item: Item) -> String:
	return "hang the code book up"


func take_hint(_item: Item) -> String:
	return "take the code book"
