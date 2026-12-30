extends "res://scripts/ship/v2/store_base.gd"
## Cable store (crew deck, port aft, off crew_aft): drums and spools of cable in many sizes on
## a 4-tier aft rack, giant floor drums beneath an eye-level wired patch panel on the outer
## back wall, multi-colored cable looms hanging from heavy iron J-hooks along the fore wall
## above a slim spool-and-tester ledge, and thick vertical cable ladders climbing the leaning
## outer hull wall into ceiling cable trays.

const STAR_SLOPE := 0.45


func _setup_solids() -> void:
	# Slim fore-wall spool & cable-tester ledge (height 1.04 encloses tabletop tester & bobbins cleanly!).
	_add_solid("ForeLedge", Vector3(2.20, 1.04, 0.26), Vector3(-7.78, 4.02, 10.83))
	# Matching 45-degree ceiling slope above the starboard doorway (y = 6.55..7.0, clear of door sign).
	_add_slope_solid("SlopeStarboard", "starboard", -5.80, 10.70, 12.60, 7.0, STAR_SLOPE)


func _dress() -> void:
	var area := inner()
	var low := V2Layout.floor_y(room)
	var top := V2Layout.top_y(room)
	var bend := V2Layout.leans_from(room)
	var kit := WornKit.new(361)
	kit.handles = false
	kit.wear = 0.68
	kit.rust = 0.30
	kit.grime = 0.72

	# Leaning outer port hull wall (3.5..6.1 upright, 6.1..7.0 leaning 0.9 m inward).
	_dress_crew_outer_wall(kit, area, low, bend, top, DEFAULT_PAINT, "putty")
	# Vertical cable ladder climbing from above OuterShelf up the leaning port wall!
	_cable_ladder(kit, area, bend, top)
	# Starboard doorway wall (flat beside doorway & grab rail at z = 10.90), plus high ceiling slope.
	_dress_door_wall(kit, "starboard", area.position.y, area.end.y, low, top - STAR_SLOPE,
		[Vector2(10.70, 11.16), Vector2(12.14, 12.60)], "steel", DEFAULT_PAINT)
	StoreParts.slope_bay(kit, flat_wall("starboard", area.end.x, area.position.y, area.end.y, low, top),
		STAR_SLOPE, "putty", "vent", 83)
	# Fore wall: hanging cable looms on heavy hooks above ForeLedge (flat_plates runs flush to starboard corner!).
	var fore_lower := flat_wall("fore", area.position.y, area.position.x, area.end.x, low, bend)
	backing(kit, _strip_x(fore_lower, 0.0, 0.06))
	V2Panels.bay(kit, _strip_x(fore_lower, 0.06, 2.75), "steel", DEFAULT_PAINT)
	flat_plates(kit, _strip_x(fore_lower, 2.75, fore_lower.length), ["putty", "ash"], 0.6)  # Clear near starboard rail!
	_dress_crew_end_wall_upper(kit, "fore", area, bend, top, "ash")
	_hanging_looms_wall(kit, fore_lower)
	# Aft wall behind SideShelf (inset 6 cm from corners) + upper trapezoidal slice.
	_dress_plain_wall(kit, "aft", area.position.x, area.end.x, low, bend, 0.0, 2,
		["ribbed", "steel"], [], DEFAULT_PAINT, 89, [], 0.06)
	_dress_crew_end_wall_upper(kit, "aft", area, bend, top, "ash")
	# Vertical bulkhead corner post sealing the aft-starboard corner seam cleanly.
	_corner_post(kit, area.end.x, -1.0, area.end.y, -1.0, low, top - STAR_SLOPE - 0.006)

	# Flat 24 mm ceiling sheets between leaning port wall and starboard slope.
	var lean := top - bend
	var ceil_rect := Rect2(area.position.x + lean, area.position.y, area.size.x - lean - STAR_SLOPE, area.size.y)
	_flat_ceiling(kit, ceil_rect, top, CEILING_TINTS, Vector2(1.2, 1.0))
	for x_beam: float in [-8.20, -6.75]:
		_ceiling_beam(kit, Vector3(x_beam, top, area.position.y + 0.02), Vector3(x_beam, top, area.end.y - 0.02), 0.075, 0.14)
	# Overhead cable trunk running across the ceiling from the leaning port ladder to the starboard wall!
	StoreParts.ceiling_pipes(kit, Vector3(area.position.x + lean + 0.02, top - 0.052, 11.42),
		Vector3(area.end.x - STAR_SLOPE - 0.02, top - 0.052, 11.42), Vector3.BACK, ["wire_blue", "wire_red", "rubber", "wire_brown"], 0.028)
	var lamp: Light3D = get_node("Light")
	StoreParts.ceiling_lamp(kit, Vector3(lamp.position.x + 0.15, top, lamp.position.z + 0.15), 0.95, "amber", true, true)
	kit.deck(area, low, 0.85)
	_dress_doorways(kit, top - STAR_SLOPE)
	_dress_sills(kit)
	_add_still(kit, "Dressing")

	# Furniture: OuterShelf (giant drums + eye-level wired patch panel!), SideShelf (multi-size drums), ForeLedge!
	var things := WornKit.new(362)
	things.handles = false
	things.wear = 0.62
	things.rust = 0.28
	things.grime = 0.65
	_dress_patch_and_drums(things, get_node("OuterShelf"))
	_dress_drum_rack(things, get_node("SideShelf"))
	_dress_fore_ledge(things, get_node("ForeLedge"))
	_add_still(things, "Furniture")
	_alarm_lenses()


func _strip_x(on: ShipKit.Wall, x0: float, x1: float) -> ShipKit.Wall:
	var out := ShipKit.Wall.new()
	out.frame = on.at(x0, 0.0)
	out.length = maxf(0.02, x1 - x0)
	out.height = on.height
	return out


## Vertical cable ladder climbing from above OuterShelf up the leaning hull wall to the ceiling.
func _cable_ladder(kit: WornKit, area: Rect2, bend: float, top: float) -> void:
	var px := area.position.x
	var lean := top - bend
	var z_mid := 11.42
	var rail_tints: Array[String] = ["wire_red", "wire_blue", "rubber", "wire_brown", "petrol"]
	for sz: float in [-0.26, 0.26]:
		kit.tube("gun", 0.018, [Vector3(px + 0.05, 5.45, z_mid + sz), Vector3(px + 0.05, bend, z_mid + sz),
			Vector3(px + lean + 0.05, top - 0.04, z_mid + sz)], Transform3D.IDENTITY, false, 0.55, 0.0, 6)
	for i in rail_tints.size():
		var z := lerpf(z_mid - 0.18, z_mid + 0.18, float(i) / (rail_tints.size() - 1))
		kit.tube(rail_tints[i], 0.018, [Vector3(px + 0.07, 5.42, z), Vector3(px + 0.07, bend, z),
			Vector3(px + lean + 0.07, top - 0.06, z)], Transform3D.IDENTITY, false, 0.65, 0.0, 6)


## Hanging multi-wire cable looms draped naturally from heavy iron J-hooks on the fore wall (<= 0.10 m off wall).
func _hanging_looms_wall(kit: WornKit, on: ShipKit.Wall) -> void:
	var bar_y := 1.98
	kit.plate("gun", Vector2(2.35, 0.08), on.at(1.38, bar_y, 0.036), 0.016)
	kit.name_plate("CABLE LOOMS", on.at(1.38, 2.32, 0.055), 1.05, "petrol")
	var hook_xs: Array[float] = [0.62, 0.96, 1.30, 1.64, 1.98, 2.32]
	var loom_colors := [
		["wire_red", "rubber", "wire_brown", "wire_red"],
		["wire_blue", "rubber", "wire_blue"],
		["rubber", "wire_red", "wire_blue", "rubber"],
		["wire_brown", "sand", "rubber"],
		["wire_blue", "wire_red", "rubber", "wire_blue"],
		["rubber", "wire_brown", "wire_blue"],
	]
	for i in hook_xs.size():
		var hx: float = hook_xs[i]
		var hook := on.at(hx, bar_y, 0.050)
		var drop: float = 0.54 + 0.14 * (i % 3)
		var belly: float = 0.095 + 0.018 * (i % 2)
		var tints: Array[String] = []
		for t: String in loom_colors[i]:
			tints.append(t)
		StoreParts.hanging_loom(kit, hook, drop, belly, tints, i % 2 == 0)


## OuterShelf (facing doorway): giant floor cable drums below + eye-level wired patch panel above!
func _dress_patch_and_drums(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, PI * 0.5, [0.07, 0.72, 1.88], "umber", "alloy", 1, false, true)
	# Bottom cell: 3 big flanged cable drums standing upright on rim (diameter <= 0.44 m inside 0.50 m shelf!).
	var bot := cells[0]
	StoreParts.cable_drum(kit, bot.place * ShipKit.at(-0.56, 0, -0.01, Vector3(0, 0.08, 0)), 0.21, 0.30, "wire_blue", "umber", true)
	StoreParts.cable_drum(kit, bot.place * ShipKit.at(0.0, 0, -0.01, Vector3(0, -0.04, 0)), 0.22, 0.34, "wire_red", "gun", true)
	StoreParts.cable_drum(kit, bot.place * ShipKit.at(0.56, 0, -0.01, Vector3(0, -0.10, 0)), 0.20, 0.28, "rubber", "umber", true)
	# Upper cell (eye level y = 4.22..5.38!): recessed Industrial Patch Panel!
	var mid := cells[1]
	var panel_wall := ShipKit.Wall.new()
	panel_wall.frame = mid.place * ShipKit.at(-mid.width * 0.5, 0.04, -mid.depth * 0.5 + 0.06)
	panel_wall.length = mid.width
	panel_wall.height = mid.height - 0.14
	StoreParts.patch_panel(kit, panel_wall, Rect2(0.02, 0.02, panel_wall.length - 0.04, panel_wall.height - 0.04))
	kit.name_plate("PATCH BAY", mid.place * ShipKit.at(0, mid.height - 0.04, -mid.depth * 0.5 + 0.09), 0.88, "petrol")
	# Bench ledge in front of patch panel with a coiled test lead & glowing cool inspection lantern!
	StoreParts.lantern(kit, mid.place * ShipKit.at(-0.62, 0, 0.06, Vector3(0, 0.2, 0)), 0.24, "cool")
	StoreParts.hose_coil(kit, mid.place * ShipKit.at(0.56, 0, 0.05), 0.10, 3, 0.014, ["wire_red", "wire_blue", "wire_brown"])


## Aft wall SideShelf (2.8 m wide): 4 tiers of cable drums & spools from giant down to tiny bobbins!
func _dress_drum_rack(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var cells := StoreParts.open_rack(kit, block, PI, [0.07, 0.58, 1.08, 1.54], "oxide", "umber", 2, false)
	var wire_tints: Array[String] = ["wire_blue", "wire_red", "rubber", "wire_brown", "petrol", "sand"]
	for cell in cells:
		var p: Transform3D = cell.place
		var lvl: int = cell.level
		var bay: int = cell.bay
		if lvl == 0:
			# Giant floor-tier cable drums (r = 0.20 m) upright on rims!
			for k in 3:
				var dx := lerpf(-0.40, 0.40, float(k) / 2.0)
				StoreParts.cable_drum(kit, p * ShipKit.at(dx, 0, 0.0, Vector3(0, 0.08 * (k - 1), 0)),
					0.195, 0.26, wire_tints[(k + bay * 2) % wire_tints.size()], "umber" if k % 2 else "gun", true)
		elif lvl == 1:
			# Medium cable drums mounted on a continuous horizontal iron axle rod!
			var rod_y := 0.20
			kit.tube("iron", 0.014, [Vector3(-cell.width * 0.5, rod_y, 0), Vector3(cell.width * 0.5, rod_y, 0)], p, false, 0.42, 0.45, 8)
			for k in 4:
				var dx := lerpf(-0.42, 0.42, float(k) / 3.0)
				StoreParts.cable_drum(kit, p * ShipKit.at(dx, rod_y - 0.145, 0.0),
					0.145, 0.20, wire_tints[(k + bay + 1) % wire_tints.size()], "alloy" if k % 2 else "umber", true)
		elif lvl == 2:
			# Small wire bobbins in varied sizes + flat stacked spools + warm lantern.
			if bay == 1:
				StoreParts.lantern(kit, p * ShipKit.at(-0.46, 0, 0.02), 0.24, "amber")
			var start_k := 1 if bay == 1 else 0
			for k in range(start_k, 6):
				var dx := lerpf(-0.46, 0.46, float(k) / 5.0)
				var upright := (k % 3 != 1)
				StoreParts.cable_drum(kit, p * ShipKit.at(dx, 0, (k % 2 - 0.5) * 0.02),
					0.095 if upright else 0.085, 0.12 if upright else 0.16,
					wire_tints[(k + bay * 3) % wire_tints.size()], "sand" if k % 2 else "gun", upright)
		else:
			# Top shelf: connector boxes, heat-shrink tins, tape coils & spare harnesses.
			StoreParts.populate_general_cell(kit, cell, 520 + bay * 19, 0.25)


## Slim fore-wall spool caddy & continuity tester bench (ForeLedge, depth 0.28 m).
func _dress_fore_ledge(kit: WornKit, block: GrayBlock) -> void:
	var cells := StoreParts.open_rack(kit, block, 0.0, [0.06, 0.46, 0.84], "umber", "alloy", 2, false, false)
	for cell in cells:
		var p: Transform3D = cell.place
		if cell.level == 0:
			for k in 4:
				var dx := lerpf(-0.38, 0.38, float(k) / 3.0)
				StoreParts.cable_drum(kit, p * ShipKit.at(dx, 0, 0.0), 0.11, 0.15,
					["wire_red", "wire_blue", "rubber", "wire_brown"][(k + cell.bay) % 4], "gun", true)
		elif cell.level == 1:
			StoreParts.box(kit, p * ShipKit.at(-0.24, 0, 0.0), Vector3(0.32, 0.18, 0.20), "petrol" if cell.bay == 0 else "oxide", 1, "CRIMPS")
			StoreParts.hose_coil(kit, p * ShipKit.at(0.20, 0, 0.0), 0.085, 3, 0.015, ["wire_blue", "wire_red", "rubber"])
		else:
			# Top ledge at y = 4.34 (waist height!): compact cable continuity tester & small bobbins!
			if cell.bay == 0:
				kit.block("gun", Vector3(0.36, 0.14, 0.20), p * ShipKit.at(-0.18, 0.07, 0.0))
				kit.dial(0.044, p * ShipKit.at(-0.24, 0.08, 0.102), 0.68)
				kit.lamp("working", Vector3(0.05, 0.018, 0.008), p * ShipKit.at(-0.10, 0.10, 0.102), 0.30)
				StoreParts.cable_drum(kit, p * ShipKit.at(0.22, 0, 0.0), 0.08, 0.12, "wire_brown", "sand", false)
			else:
				for k in 3:
					StoreParts.tin(kit, p * ShipKit.at(-0.26 + k * 0.18, 0, 0.0), 0.052, 0.14 + 0.03 * k, ["putty", "sand", "olive"][k])
