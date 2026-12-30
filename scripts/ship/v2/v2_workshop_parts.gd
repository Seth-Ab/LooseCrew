extends Node3D
## What works in the Jerry-Rig v2's workshop, in the current ship's looks: the spares shelves
## and the counter with the tap, as in its utility room (UtilityRoom). They stand where the
## room's own blocks ShelfPort, ShelfStarboard and RinseCounter are, which are solid and keep
## the rails away, but aren't drawn. The cradle, the pump and the hose on the counter are nodes
## in workshop.tscn. The room's own ticket (#224) gives all of it its new looks.


func _ready() -> void:
	var kit := ShipKit.new()
	for title: String in ["ShelfPort", "ShelfStarboard"]:
		var shelf: GrayBlock = get_node("../" + title)
		UtilityRoom.spares(kit, ShipKit.at(shelf.position.x, 0, shelf.position.z), Vector2(shelf.size.x, shelf.size.z), shelf.size.z / 2.0)
	UtilityRoom.counter(kit, (get_node("../Rinse") as Node3D).transform)
	add_child(kit.build("Parts"))
