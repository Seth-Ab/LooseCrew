extends "res://scripts/ship/v2/store_base.gd"
## Filter store (main deck, port aft): rows of clean recycler cartridges standing in steel
## cradles behind locked bars and a central wire cage (several glowing softly), a scrubber
## conditioning manifold above the back wall, clean filter supplies on the fore rack, and a
## quarantine rack on the aft wall with a crooked stack of dirty, rusted spent cartridges and
## a sad label ("RINSE ME :(" / "SPENT - DO NOT BREATHE").

const SLOPE_CUT := 0.44


func _setup_solids() -> void:
	# Opposite aft quarantine rack (leaves 2.60 m clear aisle, completely clear of doorway!).
	_add_solid("AftShelf", Vector3(2.2, 2.0, 0.5), Vector3(-7.35, 1.0, 10.15))
	# Deep scrubber conditioning hood mounted over OuterShelf on the outer port back wall.
	_add_solid("ScrubberHood", Vector3(0.36, 0.62, 1.35), Vector3(-8.77, 2.40, 8.60))
	# Flanking 45-degree ceiling slopes on fore and aft walls (store.jpg eight-sided profile).
	_add_slope_solid("SlopeFore", "fore", 6.80, -8.95, -5.80, 3.0, SLOPE_CUT)
	_add_slope_solid("SlopeAft", "aft", 10.40, -8.95, -5.80, 3.0, SLOPE_CUT)


func _dress() -> void:
	var area := inner()
	var top := V2Layout.top_y(room)
	var kit := WornKit.new(331)
	kit.handles = false
	kit.wear = 0.72
	kit.rust = 0.36
	kit.grime = 0.80

	_dress_door_wall(kit, "starboard", area.position.y, area.end.y, 0.0, top,
		[Vector2(7.50, 7.80), Vector2(9.40, 9.65)], "steel", DEFAULT_PAINT)
	var ribs: Array[float] = [-8.32, -6.58]
	_dress_plain_wall(kit, "fore", area.position.x, area.end.x, 0.0, top, SLOPE_CUT, 2,
		["ribbed", "steel"], ["vent", "gauges"], DEFAULT_PAINT, 41, ribs, 0.055)
	_dress_plain_wall(kit, "aft", area.position.x, area.end.x, 0.0, top, SLOPE_CUT, 2,
		["patched", "steel"], ["gauges", "vent"], DEFAULT_PAINT, 47, ribs, 0.055)
	# Outer port back wall behind OuterShelf & ScrubberHood.
	var outer := flat_wall("port", area.position.x, area.position.y, area.end.y, 0.0, top)
	V2Panels.bay(kit, _strip(outer, 0.0, 2.02), "steel", DEFAULT_PAINT)
	backing(kit, _strip(outer, 2.02, top))
	V2Panels.sheets(kit, outer, Rect2(0, 2.02, outer.length, top - 2.02), "ash")

	var fore_w := flat_wall("fore", area.position.y, area.position.x, area.end.x, 0.0, top)
	var aft_w := flat_wall("aft", area.end.y, area.position.x, area.end.x, 0.0, top)
	for x_rib in ribs:
		frame(kit, fore_w, x_rib - area.position.x, area.size.y * 0.5, SLOPE_CUT, 2.02)
		frame(kit, aft_w, area.end.x - x_rib, area.size.y * 0.5, SLOPE_CUT, 2.02)

	var ceil_rect := Rect2(area.position.x, area.position.y + SLOPE_CUT, area.size.x, area.size.y - SLOPE_CUT * 2.0)
	_flat_ceiling(kit, ceil_rect, top, CEILING_TINTS, Vector2(1.5, 1.4))
	StoreParts.ceiling_pipes(kit, Vector3(area.end.x - 0.04, top - 0.055, 8.20), Vector3(area.position.x + 0.04, top - 0.055, 8.20),
		Vector3.BACK, ["olive", "putty", "petrol"], 0.033)
	var lamp: Light3D = get_node("Light")
	StoreParts.ceiling_lamp(kit, Vector3(lamp.position.x, top, lamp.position.z + 0.10), 1.05, "cool", true, true)
	kit.deck(area, 0.0, 0.9)
	_dress_doorways(kit, top)
	_dress_sills(kit)
	_add_still(kit, "Dressing")

	var things := WornKit.new(332)
	things.handles = false
	things.wear = 0.68
	things.rust = 0.34
	things.grime = 0.72
	_dress_scrubber_hood(things, get_node("ScrubberHood"))
	_dress_cartridge_wall(things, get_node("OuterShelf"))
	_dress_clean_shelf(things, get_node("SideShelf"))
	_dress_dirty_shelf(things, get_node("AftShelf"))
	_add_still(things, "Furniture")
	_alarm_lenses()


## Circular scrubber blower & filter conditioning hood over the back-wall cartridge rack.
func _dress_scrubber_hood(kit: WornKit, block: GrayBlock) -> void:
	var on := block.transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var w := block.size.z
	var h := block.size.y
	var d := block.size.x
	# Keep body, blower drum, dials and sign strictly inside the solid ScrubberHood GrayBlock!
	kit.block("gun", Vector3(w - 0.04, h - 0.04, d - 0.09), on * ShipKit.at(0, 0, -0.04))
	kit.plate("umber", Vector2(w - 0.10, h - 0.10), on * ShipKit.at(0, 0, d * 0.5 - 0.082), 0.020)
	var face_z := d * 0.5 - 0.056
	kit.turned("alloy", [Vector2(0.165, 0), Vector2(0.165, 0.038), Vector2(0.135, 0.046), Vector2(0.135, 0.01), Vector2(0, 0.01)],
		on * ShipKit.at(0, 0.11, face_z - 0.004), 0.45, 0.35, 18)
	for i in 5:
		var sy := lerpf(-0.088, 0.088, float(i) / 4.0)
		kit.block("gun", Vector3(0.24, 0.016, 0.010), on * ShipKit.at(0, 0.11 + sy, face_z + 0.036))
	# Flanking gauges & glowing status LEDs (strictly within d*0.5!).
	for sx: float in [-1.0, 1.0]:
		kit.dial(0.064, on * ShipKit.at(sx * 0.42, 0.10, face_z), 0.65 if sx < 0 else 0.38)
		kit.lamp("working" if sx < 0 else "cool", Vector3(0.055, 0.020, 0.010), on * ShipKit.at(sx * 0.42, -0.06, face_z + 0.002), 0.24)
	kit.name_plate("FILTER STORE", on * ShipKit.at(0, -0.195, face_z), 0.88, "olive")
	# Exhaust ducts hugging the outer back wall (<= 0.10 m off wall!) up into the ceiling.
	var duct_z := -d * 0.5 + 0.064
	for sz: float in [-0.36, 0.36]:
		kit.duct([on * Vector3(sz, h * 0.5 - 0.02, duct_z), on * Vector3(sz, h * 0.5 + 0.28, duct_z)], 0.035, "olive")


## OuterShelf (3.6 m wide back wall): 3 bays of recycler cartridges standing in cradles, some
## glowing softly, behind retaining bars & a padlocked central wire cage!
func _dress_cartridge_wall(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, PI * 0.5, [0.07, 0.55, 1.03, 1.51], "umber", "alloy", 3, false)
	for cell in cells:
		var p: Transform3D = cell.place
		var n := maxi(3, floori(cell.width / 0.29))
		for k in n:
			var cx := lerpf(-cell.width * 0.38, cell.width * 0.38, float(k) / maxf(1, n - 1))
			# Steel cradle seat beneath each cartridge.
			kit.block("gun", Vector3(0.24, 0.024, 0.25), p * ShipKit.at(cx, 0.012, 0.0))
			var bay: int = cell.bay
			var lvl: int = cell.level
			var glowing: bool = (bay == 1 and lvl == 2 and k != 1) or (bay == 1 and lvl == 1 and k == 1) or ((k * 3 + lvl * 2 + bay) % 7 == 0)
			var glow_tint: String = "amber" if (k + lvl) % 5 == 0 else "cool"
			var tint: String = "olive" if (k + bay) % 2 == 0 else "petrol"
			StoreParts.cartridge(kit, p * ShipKit.at(cx, 0.024, 0.0, Vector3(0, 0.07 * (k % 3 - 1), 0)),
				Vector3(0.20, 0.34, 0.20), tint, glowing, false, glow_tint)
		if cell.bay != 1:
			StoreParts.retaining_bar(kit, cell, 0.20, "iron")
			StoreParts.strap_band(kit, cell, 0.30, 2, "pad_dark")
	# Padlocked wire security cage across the center bay's middle two tiers (crossbar & lock clear of shelf boards/lips!).
	var center_tf := block.transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	StoreParts.wire_cage(kit, center_tf * ShipKit.at(0.0, 0.06, block.size.x * 0.5 - 0.028), Vector2(1.12, 0.86), 0.14, true)


## Fore wall SideShelf: fresh filter spares, pleated packs, desiccant tins, glowing lantern.
func _dress_clean_shelf(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, 0.0, [0.07, 0.55, 1.03, 1.51], "oxide", "umber", 2, false)
	for cell in cells:
		var p: Transform3D = cell.place
		if cell.level in [1, 2] and cell.bay == 0:
			for k in 3:
				var cx := lerpf(-0.32, 0.32, float(k) / 2.0)
				StoreParts.cartridge(kit, p * ShipKit.at(cx, 0.0, 0.0, Vector3(0, 0.06 * (k - 1), 0)),
					Vector3(0.20, 0.34, 0.20), "olive", k == 1, false)
			StoreParts.retaining_bar(kit, cell, 0.21, "iron")
		else:
			StoreParts.populate_general_cell(kit, cell, 355 + cell.level * 17 + cell.bay * 11, 0.35)


## Aft wall quarantine rack: crooked stack of dirty, rusted spent cartridges with a sad label!
func _dress_dirty_shelf(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, PI, [0.07, 0.55, 1.03, 1.51], "umber", "umber", 2, false)
	for cell in cells:
		var p: Transform3D = cell.place
		if cell.level == 0:
			# Dark drip tray holding heavily grimy spent cartridges at messy crooked angles!
			kit.block("soot", Vector3(cell.width - 0.04, 0.024, cell.depth - 0.04), p * ShipKit.at(0, 0.012, 0), 0.9)
			for k in 3:
				var cx := lerpf(-0.30, 0.30, float(k) / 2.0) + (0.03 if k == 1 else 0.0)
				var yaw: float = [0.24, -0.32, 0.16][k]
				StoreParts.cartridge(kit, p * ShipKit.at(cx, 0.024, (k % 2 - 0.5) * 0.03, Vector3(0, yaw, 0)),
					Vector3(0.21, 0.35, 0.21), "umber", false, true)
		elif cell.level == 1:
			if cell.bay == 0:
				# Crooked stacked pair of spent cartridges + sad warning sign right in front!
				StoreParts.cartridge(kit, p * ShipKit.at(-0.26, 0, 0.02, Vector3(0, 0.18, 0)), Vector3(0.20, 0.33, 0.20), "umber", false, true)
				StoreParts.cartridge(kit, p * ShipKit.at(0.02, 0, -0.02, Vector3(0, -0.26, 0)), Vector3(0.20, 0.33, 0.20), "umber", false, true)
				# One lying sideways on top of a drip cloth!
				StoreParts.cartridge(kit, p * ShipKit.at(0.30, 0.11, 0.0, Vector3(0, 0.12, PI * 0.5)), Vector3(0.19, 0.31, 0.19), "umber", false, true)
				kit.sticker(Vector2(0.36, 0.10), p * ShipKit.at(-0.08, 0.06, cell.lip_z + StoreParts.LIP_D * 0.5 + 0.002), "paper", "RINSE ME :(")
			else:
				# More spent dirty ones + sad hazard label!
				for k in 3:
					var cx := lerpf(-0.28, 0.28, float(k) / 2.0)
					StoreParts.cartridge(kit, p * ShipKit.at(cx, 0, 0.01 * (k - 1), Vector3(0, 0.22 * (k - 1), 0)),
						Vector3(0.20, 0.34, 0.20), "umber", false, true)
				kit.sticker(Vector2(0.42, 0.09), p * ShipKit.at(0.0, 0.06, cell.lip_z + StoreParts.LIP_D * 0.5 + 0.002), "warning", "USED - NEEDS RINSE")
			StoreParts.retaining_bar(kit, cell, 0.22, "iron")
		elif cell.level == 2:
			if cell.bay == 0:
				# Crooked eye-level pile of dirty spent cartridges + prominent sad label!
				StoreParts.cartridge(kit, p * ShipKit.at(-0.28, 0, 0.01, Vector3(0, 0.22, 0)), Vector3(0.20, 0.33, 0.20), "umber", false, true)
				StoreParts.cartridge(kit, p * ShipKit.at(0.02, 0, -0.02, Vector3(0, -0.18, 0)), Vector3(0.20, 0.33, 0.20), "umber", false, true)
				StoreParts.cartridge(kit, p * ShipKit.at(0.32, 0.11, 0.02, Vector3(0, -0.25, PI * 0.5)), Vector3(0.19, 0.30, 0.19), "umber", false, true)
				kit.sticker(Vector2(0.42, 0.08), p * ShipKit.at(0.0, 0.02, cell.lip_z + StoreParts.LIP_D * 0.5 + 0.002), "paper", "SPENT - DO NOT BREATHE")
			else:
				# Rinse jugs, scrub tins, and dirty rags.
				for k in 4:
					var tx := lerpf(-0.36, 0.36, float(k) / 3.0)
					StoreParts.tin(kit, p * ShipKit.at(tx, 0, (k % 2 - 0.5) * 0.03), 0.062, 0.22 + 0.04 * (k % 2),
						["putty", "oxide", "olive", "sand"][k])
		else:
			StoreParts.populate_general_cell(kit, cell, 377 + cell.bay * 13, 0.2)
	# Clear unobstructed SPENT FILTERS enamel plate mounted on the aft wall above AftShelf!
	kit.name_plate("SPENT FILTERS", ShipKit.at(-7.35, 2.22, 10.345, Vector3(0, PI, 0)), 1.05, "oxide")
