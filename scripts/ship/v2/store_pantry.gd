extends "res://scripts/ship/v2/store_base.gd"
## Pantry (crew deck, port fore, off the mess hall): warmer and friendlier than the industrial
## main-deck stores, with a leaning outer hull wall (above y = 6.1), a retro rounded-corner
## cold box on the starboard wall, warm 4-tier open shelves overflowing with tins, jars, plump
## woven grain sacks, and hanging rope nets of weird alien fruit nobody knows.

const STAR_SLOPE := 0.50


func _setup_solids() -> void:
	# Retro rounded-corner cold box tucked against the starboard wall (clear of doorway & SideShelf).
	_add_solid("ColdBox", Vector3(0.62, 1.86, 1.04), Vector3(-6.11, 4.43, -8.10))
	# High hanging fruit net & suspension ropes slung over OuterShelf (2.14 m above crew deck floor).
	_add_solid("FruitNetBox", Vector3(0.56, 1.16, 0.86), Vector3(-8.72, 6.22, -8.05))
	# Matching 45-degree ceiling slope along the starboard wall opposite the leaning port hull.
	_add_slope_solid("SlopeStarboard", "starboard", -5.80, -9.10, -7.00, 7.0, STAR_SLOPE)


func _dress() -> void:
	var area := inner()
	var low := V2Layout.floor_y(room)
	var top := V2Layout.top_y(room)
	var bend := V2Layout.leans_from(room)
	var kit := WornKit.new(351)
	kit.handles = false
	# Warmer, cleaner, more lived-in look than the industrial main-deck stores!
	kit.wear = 0.45
	kit.rust = 0.18
	kit.dust = 0.25
	kit.grime = 0.45

	# Leaning outer port hull wall (3.5..6.1 upright, 6.1..7.0 leaning 0.9 m inward).
	_dress_crew_outer_wall(kit, area, low, bend, top, WARM_PAINT, "sand")
	# Fore doorway wall (inset 6 cm from corners so moulded rims never intersect side walls!).
	_dress_door_wall(kit, "fore", area.position.x + 0.06, area.end.x - 0.06, low, bend,
		[Vector2(-8.28, -7.95), Vector2(-6.45, -6.18)], "moulded", WARM_PAINT)
	backing(kit, flat_wall("fore", area.position.y, area.position.x, area.position.x + 0.06, low, bend))
	backing(kit, flat_wall("fore", area.position.y, area.end.x - 0.06, area.end.x, low, bend))
	_dress_crew_end_wall_upper(kit, "fore", area, bend, top, "bone")
	# Aft wall behind SideShelf (inset 6 cm from corners) + upper trapezoidal slice.
	_dress_plain_wall(kit, "aft", area.position.x, area.end.x, low, bend, 0.0, 2,
		["plain", "moulded"], [], WARM_PAINT, 71, [], 0.06)
	_dress_crew_end_wall_upper(kit, "aft", area, bend, top, "bone")
	# Starboard wall behind the ColdBox + matching 0.50 m ceiling slope.
	_dress_plain_wall(kit, "starboard", area.position.y, area.end.y, low, top, STAR_SLOPE, 1,
		["moulded"], ["vent"], WARM_PAINT, 73)
	# Vertical bulkhead corner post sealing the aft-starboard corner seam cleanly.
	_corner_post(kit, area.end.x, -1.0, area.end.y, -1.0, low, top - STAR_SLOPE - 0.006)

	# Flat 24 mm ceiling sheets between leaning port wall and starboard slope.
	var lean := top - bend
	var ceil_rect := Rect2(area.position.x + lean, area.position.y, area.size.x - lean - STAR_SLOPE, area.size.y)
	_flat_ceiling(kit, ceil_rect, top, ["bone", "putty", "sand", "bone"], Vector2(1.2, 1.1))
	# Structural ceiling ribs & warm pipe run along the high ceiling.
	for z_beam: float in [-8.60, -7.52]:
		_ceiling_beam(kit, Vector3(area.position.x + lean, top, z_beam), Vector3(area.end.x - STAR_SLOPE, top, z_beam), 0.075, 0.14)
	StoreParts.ceiling_pipes(kit, Vector3(-8.22, top - 0.052, area.position.y + 0.04), Vector3(-8.22, top - 0.052, area.end.y - 0.04),
		Vector3.RIGHT, ["olive", "brass", "sand"], 0.030)
	var lamp: Light3D = get_node("Light")
	StoreParts.ceiling_lamp(kit, Vector3(lamp.position.x + 0.18, top, lamp.position.z), 0.95, "amber", false, true)
	kit.deck(area, low, 0.9)
	_dress_doorways(kit, bend - V2Layout.floor_y(room))
	_sign_boards(kit, "mess")
	_dress_sills(kit)
	_add_still(kit, "Dressing")

	# Furniture & cozy pantry stock: tins, jars, grain sacks, alien fruit nets, rounded cold box!
	var things := WornKit.new(352)
	things.handles = false
	things.wear = 0.42
	things.rust = 0.15
	things.grime = 0.40
	_dress_aft_pantry_shelf(things, get_node("SideShelf"))
	_dress_port_pantry_shelf(things, get_node("OuterShelf"))
	StoreParts.cold_box(things, get_node("ColdBox"), -PI * 0.5)
	# Overhead hanging rope net of alien fruit suspended cleanly from the leaning hull wall!
	var net_box: GrayBlock = get_node("FruitNetBox")
	StoreParts.fruit_net(things, ShipKit.at(net_box.position.x, 5.98, net_box.position.z, Vector3(0, PI * 0.5, 0)), 0.80, 0.32, 0.30, 7, 0.82)
	# Friendly pantry wall signs cleanly proud of V2Panels sheets (0.055 m off raw wall).
	things.name_plate("PANTRY", ShipKit.at(-7.55, 5.76, -7.056, Vector3(0, PI, 0)), 0.86, "olive")
	things.name_plate("DRY GOODS", ShipKit.at(-9.394, 5.76, -8.05, Vector3(0, PI * 0.5, 0)), 0.92, "oxide")
	_add_still(things, "Furniture")
	_alarm_lenses()


## Aft wall SideShelf (facing the mess doorway directly): tins, jars, sacks, and a fruit net at eye level!
func _dress_aft_pantry_shelf(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, PI, [0.07, 0.54, 1.00, 1.50], "oxide", "sand", 2, false)
	var jar_tints: Array[String] = ["olive", "oxide", "sand", "leaf", "vinyl", "petrol", "cream"]
	var tin_tints: Array[String] = ["oxide", "sand", "olive", "bone", "petrol", "cream", "putty"]
	for cell in cells:
		var p: Transform3D = cell.place
		var lvl: int = cell.level
		var bay: int = cell.bay
		if lvl == 0:
			# Bottom tier: plump woven flour, rice & root sacks leaning slightly against each other!
			for k in 3:
				var sx := lerpf(-0.40, 0.40, float(k) / 2.0)
				var s_tint: String = ["wool", "husk", "sand"][(k + bay) % 3]
				StoreParts.sack(kit, p * ShipKit.at(sx, 0, (k % 2 - 0.5) * 0.03, Vector3(0, 0.14 * (k - 1), 0)),
					Vector3(0.32, 0.36 + 0.04 * (k % 2), 0.28), s_tint)
		elif lvl == 1:
			# Second tier: clusters of jars and rolled-rim pantry tins + spice box.
			var x: float = -cell.width * 0.45
			var idx := bay * 7
			while x < cell.width * 0.45 - 0.10:
				if idx % 3 == 0:
					var r := 0.056 + 0.008 * (idx % 2)
					StoreParts.jar(kit, p * ShipKit.at(x + r, 0, (idx % 3 - 1) * 0.025, Vector3(0, 0.2 * (idx % 3 - 1), 0)),
						r, 0.17 + 0.04 * (idx % 3), jar_tints[idx % jar_tints.size()], "sand" if idx % 2 else "brass")
					x += r * 2.35
				elif idx % 3 == 1:
					var r := 0.058 + 0.01 * (idx % 2)
					StoreParts.tin(kit, p * ShipKit.at(x + r, 0, (idx % 2 - 0.5) * 0.03),
						r, 0.15 + 0.05 * (idx % 3), tin_tints[idx % tin_tints.size()], "alloy")
					x += r * 2.25
				else:
					StoreParts.box(kit, p * ShipKit.at(x + 0.12, 0, 0.0, Vector3(0, 0.05, 0)),
						Vector3(0.22, 0.16, 0.24), "cream" if bay == 0 else "olive", 0, "TEA" if bay == 0 else "SPICES")
					x += 0.26
				idx += 1
		elif lvl == 2:
			# Third tier (eye level!): bay 0 has a hanging alien fruit net + jars; bay 1 has warm lantern & breadbox!
			if bay == 0:
				StoreParts.fruit_net(kit, p * ShipKit.at(-0.08, cell.height - 0.02, 0.02), 0.72, 0.27, 0.26, 3)
				StoreParts.jar(kit, p * ShipKit.at(0.42, 0, 0.0), 0.062, 0.20, "leaf", "sand")
			else:
				StoreParts.lantern(kit, p * ShipKit.at(-0.42, 0, 0.02, Vector3(0, 0.18, 0)), 0.26, "amber")
				StoreParts.box(kit, p * ShipKit.at(-0.06, 0, 0.0), Vector3(0.36, 0.22, 0.28), "cream", 0, "BREAD")
				for k in 3:
					StoreParts.jar(kit, p * ShipKit.at(0.24 + k * 0.14, 0, (k % 2 - 0.5) * 0.03),
						0.054, 0.16 + 0.03 * k, jar_tints[(k + 2) % jar_tints.size()], "brass")
		else:
			# Top tier: stacked ration tins, broth canisters & spare sacks.
			StoreParts.sack(kit, p * ShipKit.at(-0.36, 0, 0.0, Vector3(0, 0.12, 0)), Vector3(0.30, 0.32, 0.26), "wool")
			StoreParts.box(kit, p * ShipKit.at(0.02, 0, 0.0), Vector3(0.34, 0.24, 0.28), "olive" if bay == 0 else "sand", 0, "RATIONS")
			for k in 2:
				StoreParts.tin(kit, p * ShipKit.at(0.30 + k * 0.15, 0, (k - 0.5) * 0.02), 0.062, 0.21 - 0.03 * k, tin_tints[(k + bay) % tin_tints.size()])


## Port outer wall OuterShelf: more grain sacks, big oil/broth jugs, canned goods, and spice jars.
func _dress_port_pantry_shelf(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, PI * 0.5, [0.07, 0.54, 1.00, 1.50], "umber", "sand", 2, false)
	for cell in cells:
		var p: Transform3D = cell.place
		if cell.level == 0:
			for k in 2:
				StoreParts.sack(kit, p * ShipKit.at(-0.20 + k * 0.40, 0, (k - 0.5) * 0.02, Vector3(0, 0.1 * (k - 0.5), 0)),
					Vector3(0.34, 0.36, 0.28), "husk" if (k + cell.bay) % 2 else "wool")
		elif cell.level == 1:
			for k in 4:
				var tx := lerpf(-0.32, 0.32, float(k) / 3.0)
				StoreParts.tin(kit, p * ShipKit.at(tx, 0, (k % 2 - 0.5) * 0.03), 0.066, 0.22 + 0.04 * (k % 2),
					["sand", "olive", "oxide", "cream"][(k + cell.bay) % 4], "brass")
		elif cell.level == 2:
			for k in 5:
				var jx := lerpf(-0.34, 0.34, float(k) / 4.0)
				StoreParts.jar(kit, p * ShipKit.at(jx, 0, (k % 2 - 0.5) * 0.025), 0.054, 0.18 + 0.03 * (k % 3),
					["oxide", "leaf", "sand", "olive", "vinyl"][(k + cell.bay) % 5], "sand")
		else:
			StoreParts.box(kit, p * ShipKit.at(-0.18, 0, 0.0), Vector3(0.36, 0.22, 0.28), "bone", 0, "BEANS" if cell.bay == 0 else "FLOUR")
			StoreParts.tin(kit, p * ShipKit.at(0.18, 0, 0.01), 0.068, 0.24, "petrol" if cell.bay == 0 else "oxide")
			StoreParts.tin(kit, p * ShipKit.at(0.34, 0, -0.02), 0.056, 0.18, "sand")
