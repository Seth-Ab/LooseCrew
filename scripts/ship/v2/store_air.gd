extends "res://scripts/ship/v2/store_base.gd"
## Air store (main deck, port): rows of pressurized blue air bottles behind buckled straps and
## retaining bars along the fore wall, a compressor & air filling station with brass gauges on
## the aft wall, and the low ready-tank shelf on the outer port wall where four real game
## AirTanks (AirTank3..6) sit on rubber pads under numbered bay plates and a manifold pipe.
## Floor area around (-7.6, 5.6) stays clear for Tank2.

const TANK_ZS: Array[float] = [3.5, 4.3, 5.1, 5.9]
const SLOPE_CUT := 0.44


func _setup_solids() -> void:
	# Solid block for the aft-wall air filling station & compressor (clear of Tank2 at z=5.6).
	_add_solid("FillStation", Vector3(2.12, 2.02, 0.48), Vector3(-7.39, 1.01, 6.26))
	# Solid 45-degree ceiling slopes flanking the aisle on fore and aft walls (store.jpg silhouette).
	_add_slope_solid("SlopeFore", "fore", 2.90, -8.95, -5.80, 3.0, SLOPE_CUT)
	_add_slope_solid("SlopeAft", "aft", 6.50, -8.95, -5.80, 3.0, SLOPE_CUT)


func _dress() -> void:
	var area := inner()
	var top := V2Layout.top_y(room)
	var kit := WornKit.new(321)
	kit.handles = false
	kit.wear = 0.65
	kit.rust = 0.30
	kit.grime = 0.70

	# Starboard doorway wall: flat plates beside doorway (rail at z = 3.90), calm panels outside.
	_dress_door_wall(kit, "starboard", area.position.y, area.end.y, 0.0, top,
		[Vector2(3.60, 3.90), Vector2(5.50, 5.75)], "steel", DEFAULT_PAINT)
	# Fore & aft walls with 45-degree ceiling slopes cleanly split around ribs and inset from side corners.
	var ribs: Array[float] = [-8.32, -6.58]
	_dress_plain_wall(kit, "fore", area.position.x, area.end.x, 0.0, top, SLOPE_CUT, 2,
		["steel", "ribbed"], ["gauges", "vent"], DEFAULT_PAINT, 31, ribs, 0.055)
	_dress_plain_wall(kit, "aft", area.position.x, area.end.x, 0.0, top, SLOPE_CUT, 2,
		["service", "steel"], ["vent", "gauges"], DEFAULT_PAINT, 37, ribs, 0.055)
	# Outer port back wall (behind the 4 real game AirTanks on OuterShelf).
	var outer := flat_wall("port", area.position.x, area.position.y, area.end.y, 0.0, top)
	backing(kit, outer)
	V2Panels.sheet(kit, outer, Rect2(0, 0, outer.length, 0.90), "alloy", 0.024)
	V2Panels.sheets(kit, outer, Rect2(0, 0.90, outer.length, 1.40), "bone")
	V2Panels.sheets(kit, outer, Rect2(0, 2.30, outer.length, top - 2.30), "ash")
	_outer_air_manifold(kit, area, top)

	# Heavy gun-gray structural ribs starting over the 2 m racks across slopes and ceiling.
	var fore_w := flat_wall("fore", area.position.y, area.position.x, area.end.x, 0.0, top)
	var aft_w := flat_wall("aft", area.end.y, area.position.x, area.end.x, 0.0, top)
	for x_rib in ribs:
		frame(kit, fore_w, x_rib - area.position.x, area.size.y * 0.5, SLOPE_CUT, 2.02)
		frame(kit, aft_w, area.end.x - x_rib, area.size.y * 0.5, SLOPE_CUT, 2.04)

	# Flat 24 mm ceiling sheets & overhead high-pressure air pipes (cleanly separated from 50 mm ribs!).
	var ceil_rect := Rect2(area.position.x, area.position.y + SLOPE_CUT, area.size.x, area.size.y - SLOPE_CUT * 2.0)
	_flat_ceiling(kit, ceil_rect, top, CEILING_TINTS, Vector2(1.5, 1.4))
	StoreParts.ceiling_pipes(kit, Vector3(area.end.x - 0.04, top - 0.055, 3.74), Vector3(area.position.x + 0.04, top - 0.055, 3.74),
		Vector3.BACK, ["petrol", "navy", "brass"], 0.033)
	var lamp: Light3D = get_node("Light")
	StoreParts.ceiling_lamp(kit, Vector3(lamp.position.x, top, lamp.position.z + 0.12), 1.05, "cool", true, true)
	kit.deck(area, 0.0, 0.9)
	_dress_doorways(kit, top)
	_dress_sills(kit)
	_add_still(kit, "Dressing")

	# Furniture & air store props.
	var things := WornKit.new(322)
	things.handles = false
	things.wear = 0.60
	things.rust = 0.25
	things.grime = 0.65
	_dress_ready_shelf(things, get_node("OuterShelf"))
	_dress_bottle_rack(things, get_node("SideShelf"))
	_dress_fill_station(things, get_node("FillStation"))
	_add_still(things, "Furniture")
	_alarm_lenses()


## Wall manifold above OuterShelf's 4 real game AirTanks (<= 0.09 m off outer port wall).
func _outer_air_manifold(kit: WornKit, area: Rect2, top: float) -> void:
	var x := area.position.x
	# Main horizontal steel feed pipe at y = 2.24 feeding all 4 tank bays (cleanly above AirTank labels!).
	kit.duct([Vector3(x + 0.06, 2.24, area.position.y + 0.20), Vector3(x + 0.06, 2.24, area.end.y - 0.20)], 0.034, "petrol")
	kit.name_plate("READY AIR TANKS", ShipKit.at(x + 0.055, 2.66, 4.70, Vector3(0, PI * 0.5, 0)), 1.35, "petrol")
	for i in TANK_ZS.size():
		var z := TANK_ZS[i]
		# Numbered enamel bay plate + gauge + drop feed hose cleanly above each real tank.
		var bay_tf := ShipKit.at(x + 0.055, 1.98, z, Vector3(0, PI * 0.5, 0))
		kit.name_plate("AIR 0%d" % (i + 1), bay_tf, 0.52, "navy")
		kit.dial(0.052, ShipKit.at(x + 0.055, 2.24, z + 0.20, Vector3(0, PI * 0.5, 0)), 0.72 + 0.05 * i)
		# Rubber back-bumper pads behind each tank at y = 1.24.
		kit.block("rubber", Vector3(0.025, 0.14, 0.34), ShipKit.at(x + 0.052, 1.24, z), 0.88)
		kit.tube("brass", 0.014, [Vector3(x + 0.06, 2.24, z), Vector3(x + 0.06, 1.66, z)], Transform3D.IDENTITY, false, 0.4, 0.5, 8)
	# Vertical riser connecting the ceiling pipes into the manifold cleanly beside READY AIR TANKS.
	kit.duct([Vector3(x + 0.06, 2.24, 3.74), Vector3(x + 0.06, top - 0.055, 3.74)], 0.033, "petrol")
	kit.block("gun", Vector3(0.11, 0.10, 0.12), ShipKit.at(x + 0.06, 2.24, 3.74))


## OuterShelf (top at y = 0.90): flat steel worktop with 4 rubber mats for the real AirTanks,
## and 2 lower open shelves filled with reserve blue bottles behind iron retaining bars.
func _dress_ready_shelf(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, PI * 0.5, [0.07, 0.48], "oxide", "umber", 3, false, false)
	# Brushed steel top worktop sitting cleanly above the open rack posts (no top_cap overlap!).
	kit.block("steel", Vector3(block.size.x - 0.012, 0.022, block.size.z - 0.012),
		block.transform * ShipKit.at(0, block.size.y * 0.5 - 0.011, 0), 0.40, 0.48)
	for z in TANK_ZS:
		kit.plate("rubber", Vector2(0.38, 0.38), ShipKit.at(block.position.x, 0.90, z, Vector3(-PI * 0.5, 0, 0)), 0.005, 0.88)
	# Fill lower 2 tiers with strapped reserve blue air bottles (standing on level 0, stacked/boxes on level 1).
	for cell in cells:
		var p: Transform3D = cell.place
		if cell.level == 0:
			var n := maxi(3, floori(cell.width / 0.19))
			for k in n:
				var bx := lerpf(-cell.width * 0.40, cell.width * 0.40, float(k) / maxf(1, n - 1))
				StoreParts.bottle_air(kit, p * ShipKit.at(bx, 0, 0.0, Vector3(0, 0.12 * (k % 3 - 1), 0)),
					0.068, 0.33, "navy" if k % 2 else "petrol", true)
			StoreParts.retaining_bar(kit, cell, 0.22, "iron")
		else:
			if cell.bay == 1:
				StoreParts.box(kit, p * ShipKit.at(-0.22, 0, 0.01), Vector3(0.34, 0.22, 0.30), "navy", 0, "VALVES")
				StoreParts.box(kit, p * ShipKit.at(0.20, 0, -0.01), Vector3(0.32, 0.24, 0.30), "petrol", 1, "O-RINGS")
			else:
				var n := maxi(3, floori(cell.width / 0.19))
				for k in n:
					var bx := lerpf(-cell.width * 0.40, cell.width * 0.40, float(k) / maxf(1, n - 1))
					StoreParts.bottle_air(kit, p * ShipKit.at(bx, 0, 0.0), 0.066, 0.33, "petrol" if k % 2 else "navy", false)
				StoreParts.strap_band(kit, cell, 0.19, 2, "pad_dark")


## SideShelf on the fore wall: 4 tiers of rows of blue air bottles behind straps & guard bars!
func _dress_bottle_rack(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, 0.0, [0.07, 0.55, 1.03, 1.51], "oxide", "umber", 2, false)
	for cell in cells:
		var p: Transform3D = cell.place
		if cell.level == 3 and cell.bay == 1:
			# Top bay mixes regulator boxes, gauge tins & a glowing cool lantern.
			StoreParts.lantern(kit, p * ShipKit.at(-0.34, 0, 0.02, Vector3(0, 0.2, 0)), 0.26, "cool")
			StoreParts.box(kit, p * ShipKit.at(0.02, 0, 0.0), Vector3(0.32, 0.24, 0.30), "putty", 0, "REGULATORS")
			StoreParts.tin(kit, p * ShipKit.at(0.32, 0, 0.02), 0.065, 0.20, "navy")
			continue
		var n := maxi(4, floori(cell.width / 0.19))
		var lvl: int = cell.level
		var bay: int = cell.bay
		for k in n:
			var bx := lerpf(-cell.width * 0.42, cell.width * 0.42, float(k) / maxf(1, n - 1))
			var bh: float = 0.37 + 0.025 * ((k + lvl) % 3 - 1)
			var r: float = 0.068 + 0.005 * ((k + bay) % 2)
			var tint: String = "petrol" if (k + lvl) % 3 != 0 else "navy"
			StoreParts.bottle_air(kit, p * ShipKit.at(bx, 0, (k % 2 - 0.5) * 0.02, Vector3(0, 0.15 * ((k + lvl) % 3 - 1), 0)),
				r, bh, tint, (k + lvl) % 2 == 0)
		StoreParts.strap_band(kit, cell, 0.21, 2, "pad_dark")
		StoreParts.retaining_bar(kit, cell, 0.31, "iron")


## Aft-wall Air Compressor & Filling Station strictly inside FillStation GrayBlock.
func _dress_fill_station(kit: WornKit, block: GrayBlock) -> void:
	var on := block.transform * Transform3D(Basis(Vector3.UP, PI), Vector3.DOWN * block.size.y * 0.5)
	var w := block.size.x
	var h := block.size.y
	var d := block.size.z
	# Heavy lower frame & twin horizontal steel buffer tanks (side panels strictly between base & header!).
	kit.block("gun", Vector3(w - 0.02, 0.07, d - 0.02), on * ShipKit.at(0, 0.035, 0))
	for sx: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.055, h - 0.148, d - 0.052), on * ShipKit.at(sx * (w * 0.5 - 0.044), h * 0.5, 0))
	# Twin horizontal buffer cylinders on left half (y = 0.28 and 0.64).
	for ty: float in [0.28, 0.64]:
		var cyl_tf := on * ShipKit.at(-w * 0.42, ty, 0.0, Vector3(0, PI * 0.5, 0))
		kit.turned("navy" if ty < 0.5 else "petrol", [
			Vector2(0, 0), Vector2(0.11, 0.02), Vector2(0.14, 0.08), Vector2(0.14, 0.96),
			Vector2(0.11, 1.02), Vector2(0, 1.04),
		], cyl_tf, 0.48, 0.0, 16, true)
		for cx: float in [-0.62, -0.14]:
			kit.block("iron", Vector3(0.035, 0.30, 0.05), on * ShipKit.at(cx, ty, 0.13), 0.42, 0.45)
	# Ribbed compressor motor block on lower right half.
	kit.block("gun", Vector3(0.66, 0.54, 0.34), on * ShipKit.at(0.46, 0.38, -0.02))
	for f in 6:
		kit.block("alloy", Vector3(0.58, 0.025, 0.36), on * ShipKit.at(0.46, 0.18 + f * 0.075, -0.02))
	# Brushed steel filling counter ledge strictly behind oxide front lip (taller lip, zero coplanar faces!).
	kit.block("steel", Vector3(w - 0.15, 0.042, d - 0.046), on * ShipKit.at(0, 0.94, -0.014), 0.38, 0.50)
	kit.block("oxide", Vector3(w - 0.014, 0.058, 0.020), on * ShipKit.at(0, 0.936, d * 0.5 - 0.014))
	for bx: float in [-0.52, 0.52]:
		kit.turned("rubber", [Vector2(0.10, 0), Vector2(0.10, 0.02), Vector2(0.08, 0.02), Vector2(0.08, 0)],
			on * ShipKit.at(bx, 0.962, 0.04, Vector3(-PI * 0.5, 0, 0)), 0.88, 0.0, 14)
	# Upper recessed manifold board (y = 0.98..1.98) with 4 gauges, valves, hoses & name plate!
	var board_z := -d * 0.5 + 0.08
	var face_z := board_z + 0.036
	kit.block("umber", Vector3(w - 0.14, 0.96, 0.06), on * ShipKit.at(0, 1.48, board_z))
	kit.block("gun", Vector3(w - 0.02, 0.07, d - 0.04), on * ShipKit.at(0, h - 0.04, 0))
	kit.name_plate("AIR FILL STATION", on * ShipKit.at(0, 1.84, face_z), 1.32, "petrol")
	for i in 4:
		var gx := lerpf(-0.66, 0.66, float(i) / 3.0)
		kit.dial(0.072, on * ShipKit.at(gx, 1.56, face_z), 0.35 + 0.16 * i)
		# Oxide regulator valve wheel beneath each gauge.
		var v_tf := on * ShipKit.at(gx, 1.28, face_z)
		kit.turned("brass", [Vector2(0.022, 0), Vector2(0.022, 0.055), Vector2(0, 0.055)], v_tf, 0.4, 0.5, 10)
		kit.turned("oxide", [Vector2(0.055, 0.048), Vector2(0.055, 0.066), Vector2(0.035, 0.066), Vector2(0.035, 0.048)], v_tf, 0.5, 0.0, 12)
		kit.lamp("working" if i != 2 else "amber", Vector3(0.024, 0.014, 0.010), on * ShipKit.at(gx, 1.41, face_z + 0.002), 0.28)
	# Curved braided fill hoses hanging neatly from the manifold toward the cradles.
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector3Array([
			Vector3(sx * 0.22, 1.18, face_z + 0.012),
			Vector3(sx * 0.38, 1.04, 0.08),
			Vector3(sx * 0.52, 1.14, face_z + 0.012),
		])
		kit.tube("rubber", 0.014, pts, on, true, 0.72, 0.0, 6)
	kit.hazard(Vector2(w - 0.24, 0.05), on * ShipKit.at(0, 1.04, face_z))
	# Thick riser pipes rising close to the aft wall (<= 0.10 m off wall!) and curving into bolted wall collars.
	var pipe_z := -d * 0.5 + 0.062
	for px: float in [-0.35, 0.35]:
		var p_tint := "petrol" if px < 0 else "brass"
		kit.duct([on * Vector3(px, h - 0.02, pipe_z), on * Vector3(px, 2.34, pipe_z), on * Vector3(px, 2.34, -d * 0.5 - 0.02)], 0.034, p_tint)
		kit.block("gun", Vector3(0.11, 0.11, 0.06), on * ShipKit.at(px, 2.34, -d * 0.5 + 0.02))
