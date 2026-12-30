extends WornRoom
## The breaker closet off the port passage, finished with it (docs/PLAN.md, V2, 3C): breakers
## behind locked grilles on three walls, in the cold light of pass.jpg. Its two cabinets fill
## the layout's blocks, OuterShelf and SideShelf. Only looks: breakers work from stage 5.

const MIX := {"ash": 4, "putty": 3, "gun": 2}
const LAMP_LONG := 0.9


func _dress() -> void:
	var outline := V2Layout.outline(room)
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	bounds = bounds.grow(-V2Layout.HALF_WALL)
	var top := V2Layout.top_y(room)
	var kit := WornKit.new(31)
	kit.handles = false
	kit.wear = 0.7
	var cabinets: Array[GrayBlock] = [get_node("OuterShelf"), get_node("SideShelf")]
	for block in cabinets:
		block.drawn = false
	_cabinet(kit, cabinets[0], PI / 2.0, 4)
	_cabinet(kit, cabinets[1], PI, 9)
	var over: float = cabinets[0].size.y
	kit.plates(flat_wall("port", bounds.position.x, bounds.position.y, bounds.end.y, over, top), 0.3, MIX)
	kit.plates(flat_wall("aft", bounds.end.y, bounds.position.x, bounds.end.x, over, top), 0.3, MIX)
	var side_end := cabinets[1].position.x + cabinets[1].size.x / 2.0
	kit.plates(flat_wall("aft", bounds.end.y, side_end, bounds.end.x, 0.0, over), 0.3, MIX)
	backing(kit, flat_wall("aft", bounds.end.y, bounds.position.x, side_end, 0.0, over))  # A slit shows between the cabinets.
	# The wall that shows from the passage has the third panel, flat on it.
	var front := cabinets[0].position.x + cabinets[0].size.x / 2.0
	const PANEL := Vector2(1.9, 1.9)
	var panel_x := bounds.end.x - 0.2 - PANEL.x / 2.0
	var fore := bounds.position.y
	backing(kit, flat_wall("fore", fore, bounds.position.x, bounds.end.x, 0.0, top))
	V2Fittings.breakers(kit, ShipKit.at(panel_x, 1.2, fore), PANEL, 5, 2)
	kit.plates(flat_wall("fore", fore, panel_x - PANEL.x / 2.0, bounds.end.x, 1.2 + PANEL.y / 2.0, top), 0.3, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	kit.plates(flat_wall("fore", fore, panel_x - PANEL.x / 2.0, bounds.end.x, 0.0, 1.2 - PANEL.y / 2.0), 0.0, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	kit.plates(flat_wall("fore", fore, front, panel_x - PANEL.x / 2.0, 0.0, top), 0.3, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	kit.plates(flat_wall("fore", fore, bounds.position.x, front, over, top), 0.0, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	kit.plates(flat_wall("fore", fore, panel_x + PANEL.x / 2.0, bounds.end.x, 1.2 - PANEL.y / 2.0, 1.2 + PANEL.y / 2.0), 0.0, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	# Beside the doorway there's a rail.
	var door := V2Layout.doorways(room)[0]
	for beside: Vector2 in [Vector2(bounds.position.y, door.at.y - door.width / 2.0 - DOOR_SIDE), Vector2(door.at.y + door.width / 2.0 + DOOR_SIDE, bounds.end.y)]:
		flat_plates(kit, flat_wall("starboard", bounds.end.x, beside.x, beside.y, 0.0, 1.3), ["putty"], 0.8)
		flat_plates(kit, flat_wall("starboard", bounds.end.x, beside.x, beside.y, 1.3, top), ["ash"], 0.8)
	_dress_doorways(kit, top)
	kit.deck(bounds, 0.0, 0.8)
	var lamp: Light3D = get_node("Light")
	kit.plates(ceiling_wall(bounds, top), 0.2, {"gun": 3, "ash": 1})
	kit.tube_lamp(ShipKit.at(lamp.position.x, top + 0.02, lamp.position.z, Vector3(PI / 2.0, PI / 2.0, 0)), LAMP_LONG, "cool")
	# Close to the wall over the cabinet, because people float up there.
	var outer := bounds.position.x
	kit.loom(Vector3(outer + 0.06, over + 0.5, bounds.position.y + 0.02), Vector3(outer + 0.06, over + 0.4, bounds.end.y - 0.95), 7, 0.03, 0.12)
	for i in 4:
		var z := bounds.end.y - 0.95 + i * 0.24
		kit.duct([Vector3(outer + 0.05, over, z), Vector3(outer + 0.05, top, z)], 0.032, "ash" if i % 2 else "putty")
	add_child(kit.build())


## A block as a steel cabinet, with breakers set into its front, which faces along `turn`.
func _cabinet(kit: WornKit, block: GrayBlock, turn: float, seed: int) -> void:
	var on := Transform3D(Basis(Vector3.UP, turn), block.position)
	var size := (on.basis.inverse() * block.size).abs()
	var deep := size.z - V2Fittings.GRILLE_REACH - 0.02
	kit.block("gun", Vector3(size.x, size.y, deep), on * ShipKit.at(0, 0, (deep - size.z) / 2.0))
	V2Fittings.breakers(kit, on * ShipKit.at(0, 0, deep - size.z / 2.0), Vector2(size.x, size.y), 6, seed)
