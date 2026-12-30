extends "res://scripts/ship/v2/store_base.gd"
## Gas hose store (main deck, starboard aft, 7.5 m long — the longest store room): hoses coiled
## on big drums along a 5-bay starboard rack and a twin floor windlass on the fore wall, a
## matching port store rack creating a store.jpg aisle, and a locked steel cage on the aft back
## wall holding three spare gas cells glowing in the ship's dulled pink behind warning plates.

const SLOPE_CUT := 0.44
const RIBS: Array[float] = [3.94, 6.14, 8.24]


func _setup_solids() -> void:
	# Port-side inner rack aft of doorway & grab rail (leaves 2.15 m clear aisle!).
	_add_solid("InnerRack", Vector3(0.50, 2.0, 3.50), Vector3(6.05, 1.0, 8.12))
	# Twin floor-bolted hose windlass drums on the fore wall (1.3 m clear of doorway!).
	_add_solid("ForeDrums", Vector3(2.00, 1.65, 0.54), Vector3(7.42, 0.825, 3.17))
	# Stenciled floor crate tucked cleanly in the fore-port corner clear of doorway.
	_add_solid("FloorCrate", Vector3(0.46, 0.42, 0.44), Vector3(6.08, 0.21, 3.18))
	# Solid 45-degree ceiling slopes flanking the long aisle (extending across the flanking ribs).
	_add_slope_solid("SlopeStarboard", "starboard", 8.95, 2.90, 10.40, 3.0, SLOPE_CUT)
	_add_slope_solid("SlopePortFore", "port", 5.80, 2.90, 4.08, 3.0, SLOPE_CUT)
	_add_slope_solid("SlopePortAft", "port", 5.80, 6.00, 10.40, 3.0, SLOPE_CUT)


func _dress() -> void:
	var area := inner()
	var top := V2Layout.top_y(room)
	var kit := WornKit.new(341)
	kit.handles = false
	kit.wear = 0.72
	kit.rust = 0.36
	kit.grime = 0.80

	# Starboard outer wall (7.5 m long, split cleanly around the 3 rib arches so zero overlap!).
	_dress_plain_wall(kit, "starboard", area.position.y, area.end.y, 0.0, top, SLOPE_CUT, 4,
		["steel", "ribbed", "pipes", "steel"], ["gauges", "vent", "ribbed", "gauges"], DEFAULT_PAINT, 51, RIBS, 0.0)
	# Port doorway wall: flat plates beside doorway & grab rail (strictly outside doorway frame 3.95..5.85!).
	var port_x := area.position.x
	var hr := BANDS[0].x * 0.5
	_dress_door_wall(kit, "port", 3.94 + hr, 6.14 - hr, 0.0, top, [Vector2(5.85, 6.14 - hr)], "steel", DEFAULT_PAINT)
	# Fore & aft segments of port wall with slopes split cleanly around RIBS!
	_dress_plain_wall(kit, "port", area.position.y, 3.94 - hr, 0.0, top, SLOPE_CUT, 1, ["steel"], ["vent"], DEFAULT_PAINT, 53)
	_dress_plain_wall(kit, "port", 6.14 + hr, area.end.y, 0.0, top, SLOPE_CUT, 2, ["ribbed", "steel"], ["gauges", "vent"], DEFAULT_PAINT, 57, [8.24], 0.0)
	for r: float in [3.94, 6.14]:
		backing(kit, flat_wall("port", port_x, r - hr, r + hr, 0.0, top))
	# Fore and aft end walls (inset 5.5 cm from side walls so kick plates never overlap!).
	_dress_plain_wall(kit, "fore", area.position.x, area.end.x, 0.0, top, 0.0, 2, ["steel", "ribbed"], [], DEFAULT_PAINT, 61, [], 0.055)
	_dress_plain_wall(kit, "aft", area.position.x, area.end.x, 0.0, top, 0.0, 2, ["steel", "service"], [], DEFAULT_PAINT, 67, [], 0.055)

	# Heavy gun-gray structural rib arches dividing the 7.5 m tunnel (starting over the 2 m racks!).
	var star_w := flat_wall("starboard", area.end.x, area.position.y, area.end.y, 0.0, top)
	var port_w := flat_wall("port", port_x, area.position.y, area.end.y, 0.0, top)
	for z_rib in RIBS:
		frame(kit, star_w, z_rib - area.position.y, area.size.x * 0.5 - 0.008, SLOPE_CUT, 2.02)
		frame(kit, port_w, area.end.y - z_rib, area.size.x * 0.5 - 0.008, SLOPE_CUT, 2.02 if z_rib > 6.2 else 0.0)

	# Flat 24 mm ceiling sheets, 3 caged lamps along the 7.5 m length, and overhead fuel pipes!
	var ceil_rect := Rect2(area.position.x + SLOPE_CUT, area.position.y, area.size.x - SLOPE_CUT * 2.0, area.size.y)
	_flat_ceiling(kit, ceil_rect, top, CEILING_TINTS, Vector2(1.4, 1.8))
	# Cover the port ceiling strip over the doorway bay (where there's no port slope).
	_flat_ceiling(kit, Rect2(area.position.x, 3.94 + hr, SLOPE_CUT, (6.14 - hr) - (3.94 + hr)), top, CEILING_TINTS, Vector2(0.5, 1.1))
	StoreParts.ceiling_pipes(kit, Vector3(7.92, top - 0.055, area.position.y + 0.04), Vector3(7.92, top - 0.055, area.end.y - 0.04),
		Vector3.RIGHT, ["oxide", "brass", "rubber"], 0.034)
	for lz: float in [4.75, 7.15, 9.25]:
		StoreParts.ceiling_lamp(kit, Vector3(7.375, top, lz), 0.90, "amber", false, true)
	kit.deck(area, 0.0, 1.0)
	_dress_doorways(kit, top)
	_dress_sills(kit)
	_add_still(kit, "Dressing")

	# Furniture, hose drums, coiled hoses, and the glowing dulled-pink spare gas cell cage!
	var things := WornKit.new(342)
	things.handles = false
	things.wear = 0.68
	things.rust = 0.32
	things.grime = 0.72
	_dress_gas_cage(things, get_node("SideShelf"))
	_dress_starboard_hose_rack(things, get_node("OuterShelf"))
	_dress_port_rack(things, get_node("InnerRack"))
	var fore_drums: GrayBlock = get_node("ForeDrums")
	StoreParts.hose_windlass(things, fore_drums.transform * ShipKit.at(0, -fore_drums.size.y * 0.5, 0), 1.94, 1.62, 0.50)
	things.name_plate("HOSE REELS", ShipKit.at(7.42, 2.02, 2.956), 1.05, "oxide")
	var fc: GrayBlock = get_node("FloorCrate")
	StoreParts.crate(things, fc.transform * ShipKit.at(0, -fc.size.y * 0.5, 0, Vector3(0, 0.08, 0)), Vector3(0.44, 0.40, 0.42), "oxide", "09")
	_add_still(things, "Furniture")
	_alarm_lenses()


## Aft wall SideShelf: locked steel cage housing 3 tall spare fuel cells glowing in dulled pink!
func _dress_gas_cage(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var on := block.transform * Transform3D(Basis(Vector3.UP, PI), Vector3.DOWN * block.size.y * 0.5)
	var w := block.size.x
	var h := block.size.y
	var d := block.size.z
	# Heavy floor base, top header, side panels (strictly inset from base & header) & dark back sheet.
	kit.block("gun", Vector3(w - 0.01, 0.10, d - 0.01), on * ShipKit.at(0, 0.05, 0))
	kit.block("gun", Vector3(w - 0.01, 0.14, d - 0.01), on * ShipKit.at(0, h - 0.07, 0))
	for sx: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.052, h - 0.248, d - 0.056), on * ShipKit.at(sx * (w * 0.5 - 0.036), h * 0.5, -0.012))
	kit.block("soot", Vector3(w - 0.16, h - 0.26, 0.014), on * ShipKit.at(0, h * 0.5, -d * 0.5 + 0.022), 0.88)
	# Warning stripes & plates on header and base.
	kit.hazard(Vector2(w - 0.16, 0.055), on * ShipKit.at(0, h - 0.07, d * 0.5 - 0.002))
	kit.hazard(Vector2(w - 0.16, 0.055), on * ShipKit.at(0, 0.05, d * 0.5 - 0.002))
	kit.name_plate("SPARE GAS CELLS", on * ShipKit.at(0, 2.28, -d * 0.5 + 0.056), 1.38, "oxide")
	kit.sticker(Vector2(0.54, 0.10), on * ShipKit.at(-0.54, 2.08, -d * 0.5 + 0.056), "warning", "NO OPEN FLAME")
	kit.sticker(Vector2(0.54, 0.10), on * ShipKit.at(0.54, 2.08, -d * 0.5 + 0.056), "warning", "PRESSURIZED FUEL")
	# Three dulled-pink glowing spare fuel gas cells inside the cage!
	var fills: Array[float] = [0.86, 0.74, 0.90]
	for i in 3:
		var cx := lerpf(-0.62, 0.62, float(i) / 2.0)
		StoreParts.gas_cell(kit, self, on * ShipKit.at(cx, 0.10, -0.02), 0.15, 1.56, fills[i])
		# Top manifold coupling & pressure gauge above each cell.
		kit.duct([on * Vector3(cx, 1.66, -0.02), on * Vector3(cx, 1.88, -0.02)], 0.026, "brass")
		kit.dial(0.052, on * ShipKit.at(cx, 1.76, -d * 0.5 + 0.042), fills[i])
	# Full-front padlocked steel cage bars strictly between header & base, proud of side panels!
	StoreParts.wire_cage(kit, on * ShipKit.at(0, h * 0.5 - 0.02, d * 0.5 - 0.024), Vector2(w - 0.13, h - 0.256), 0.145, true)
	# Overhead riser pipes hugging the aft wall (<= 0.10 m off wall!) and flanking SPARE GAS CELLS cleanly!
	var riser_z := -d * 0.5 + 0.064
	for rx: float in [-0.84, 0.84]:
		kit.duct([on * Vector3(rx, h - 0.02, riser_z), on * Vector3(rx, 2.96, riser_z)], 0.035, "oxide" if rx < 0 else "brass")


## 7.5 m starboard rack: big hose drums, stacked hose coils, strapped flasks, warning plates, lanterns.
func _dress_starboard_hose_rack(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, -PI * 0.5, [0.07, 0.56, 1.04, 1.52], "oxide", "umber", 5, false)
	for cell in cells:
		var p: Transform3D = cell.place
		var bay: int = cell.bay
		var lvl: int = cell.level
		if lvl == 0:
			# Bottom tier: heavy upright hose drums & fat stacked floor coils!
			if bay % 2 == 0:
				for k in 2:
					var dx := -0.34 + k * 0.68
					StoreParts.cable_drum(kit, p * ShipKit.at(dx, 0, 0.0, Vector3(0, 0.08 * (k - 0.5), 0)),
						0.19, 0.28, "vinyl" if (bay + k) % 2 else "rubber", "gun", true)
			else:
				for k in 3:
					var dx := lerpf(-0.42, 0.42, float(k) / 2.0)
					StoreParts.hose_coil(kit, p * ShipKit.at(dx, 0, 0.0), 0.14, 5, 0.026,
						["rubber", "vinyl", "wire_red", "rubber", "vinyl"])
		elif lvl == 1:
			# Level 1: mix of hose coils, valve/coupling cases, and horizontal drums.
			if bay in [0, 2, 4]:
				StoreParts.cable_drum(kit, p * ShipKit.at(-0.32, 0, 0.0), 0.17, 0.24, "wire_red", "umber", true)
				StoreParts.hose_coil(kit, p * ShipKit.at(0.10, 0, 0.01), 0.13, 4, 0.024, ["rubber", "vinyl", "rubber"])
				StoreParts.box(kit, p * ShipKit.at(0.42, 0, 0.0), Vector3(0.24, 0.22, 0.30), "sand", 0, "COUPLINGS")
			else:
				StoreParts.populate_general_cell(kit, cell, 410 + bay * 23, 0.45)
			if bay == 2:
				kit.sticker(Vector2(0.42, 0.075), p * ShipKit.at(0, 0.03, cell.lip_z + StoreParts.LIP_D * 0.5 + 0.002), "warning", "MAX 40 BAR")
		elif lvl == 2:
			# Level 2: strapped reserve canisters, coils, and glowing amber lanterns!
			if bay in [1, 3]:
				for k in 4:
					var bx := lerpf(-0.46, 0.46, float(k) / 3.0)
					StoreParts.bottle_air(kit, p * ShipKit.at(bx, 0, 0.0), 0.068, 0.36, "oxide" if k % 2 else "gun", k == 1)
				StoreParts.retaining_bar(kit, cell, 0.22, "iron")
			else:
				StoreParts.hose_coil(kit, p * ShipKit.at(-0.32, 0, 0.0), 0.12, 4, 0.022, ["vinyl", "rubber", "wire_red"])
				if bay == 2:
					StoreParts.lantern(kit, p * ShipKit.at(0.06, 0, 0.02, Vector3(0, -0.2, 0)), 0.26, "amber")
				else:
					StoreParts.box(kit, p * ShipKit.at(0.06, 0, 0.0), Vector3(0.26, 0.22, 0.28), "olive", 1, "NOZZLES")
				StoreParts.tin(kit, p * ShipKit.at(0.38, 0, 0.01), 0.065, 0.22, "putty")
		else:
			# Top tier: varied boxes, coils & spare valve wheels.
			StoreParts.populate_general_cell(kit, cell, 450 + bay * 19, 0.25)


## Port-side 3.5 m InnerRack creating the store.jpg corridor toward the glowing gas cage.
func _dress_port_rack(kit: WornKit, block: GrayBlock) -> void:
	var cells := StoreParts.open_rack(kit, block, PI * 0.5, [0.07, 0.55, 1.03, 1.51], "oxide", "umber", 3, false)
	for i in cells.size():
		var cell := cells[i]
		if cell.level == 0:
			StoreParts.cable_drum(kit, cell.place * ShipKit.at(-0.24, 0, 0.0), 0.17, 0.24, "rubber", "umber", true)
			StoreParts.hose_coil(kit, cell.place * ShipKit.at(0.22, 0, 0.0), 0.12, 4, 0.022, ["wire_red", "rubber", "vinyl"])
		elif cell.level == 1 and cell.bay == 1:
			StoreParts.lantern(kit, cell.place * ShipKit.at(-0.22, 0, 0.02), 0.26, "amber")
			StoreParts.hose_coil(kit, cell.place * ShipKit.at(0.16, 0, 0.0), 0.12, 3, 0.022, ["vinyl", "rubber", "wire_red"])
		else:
			StoreParts.populate_general_cell(kit, cell, 490 + i * 23, 0.18)
