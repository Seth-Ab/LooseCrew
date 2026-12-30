extends DocketClip
## The docket's clipboard in the Jerry-Rig v2's worn look. It works as DocketClip does.


func _ready() -> void:
	super()
	get_node("Clipboard").free()
	var kit := WornKit.new(235)
	kit.prism("umber", WornKit.octagon(BOARD, 0.025), 0.016, Transform3D.IDENTITY)
	kit.block("gun", Vector3(BOARD.x * 0.8, 0.03, 0.02), ShipKit.at(0, BOARD.y / 2.0 - 0.03, -0.012))
	kit.block("bare", Vector3(0.11, 0.028, 0.018), ShipKit.at(0, BOARD.y / 2.0 - 0.016, 0.014), 0.4, 0.5)
	for side: float in [-1.0, 1.0]:
		kit.bolt(ShipKit.at(side * 0.035, BOARD.y / 2.0 - 0.016, 0.023), 0.007, 0.005)
	add_child(kit.build("Clipboard"))
