class_name RinseCradle
extends ItemSocket
## Where a spent recycler cartridge lies to be rinsed, under the tap on the galley's
## counter. RinsePump beside it does the rinsing. Its origin is on the counter.


func _ready() -> void:
	super()
	var kit := ShipKit.new()
	kit.block("steel", Vector3(0.5, 0.03, 0.34), ShipKit.at(0, 0.015, 0), 0.012)
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.155, 0.155]:
			kit.block("cart", Vector3(0.05, 0.12, 0.02), ShipKit.at(x, 0.08, z), 0.008)
	add_child(kit.build("Cradle"))


func interact_hint() -> String:
	return "A spent recycler cartridge can be rinsed here"


func insert_hint(_item: Item) -> String:
	return "put the cartridge under the tap"
