extends WornRoom
## Starboard and crew-deck breaker closets, sisters to breaker_closet.gd (breakers_port):
## locked breaker banks, cold green overhead light, overhead conduit runs and readable
## un-mirrored labels.
## - breakers_starboard: mirrored to starboard with an inspection niche holding a forgotten
##   lunch sandwich & mug, and a taped-over breaker switch on the fore bank.
## - breakers_crew: taller crew-deck electrical room with the outer hull leaning in above y 6.1,
##   power meters, twin breaker cabinets, and a warm amber-lit bird's nest of jumper cables.

const MIX := {"ash": 4, "putty": 3, "gun": 2, "umber": 2}
const LAMP_LONG := 0.9


func _dress() -> void:
	var is_crew := room == "breakers_crew"
	var bounds := inner()
	var low := V2Layout.floor_y(room)
	var top := V2Layout.top_y(room)
	var lean_y := V2Layout.leans_from(room) if is_crew else top
	var lean_in := (top - lean_y) if is_crew else 0.0

	var kit := WornKit.new(531 if is_crew else 519)
	kit.handles = false
	kit.wear = 0.72

	var outer_cab: GrayBlock = get_node("OuterShelf")
	var side_cab: GrayBlock = get_node("SideShelf")
	outer_cab.drawn = false
	side_cab.drawn = false

	if is_crew:
		_crew_outer_cabinet(kit, outer_cab)
		_crew_side_cabinet(kit, side_cab)
	else:
		_starboard_outer_cabinet(kit, outer_cab)
		_cabinet(kit, side_cab, PI, 8, 47)

	var over := low + outer_cab.size.y
	var star_x := bounds.end.x
	var port_x := bounds.position.x
	var fore_z := bounds.position.y
	var aft_z := bounds.end.y
	var side_start := side_cab.position.x - side_cab.size.x / 2.0
	var outer_front := outer_cab.position.x - outer_cab.size.x / 2.0

	# Starboard outer wall (upright up to lean_y, then leaning 45 deg in for breakers_crew).
	if is_crew:
		var up_w := flat_wall("starboard", star_x, fore_z + 0.044, aft_z - 0.044, over, lean_y)
		var wide_w := flat_wall("starboard", star_x, fore_z - 0.14, aft_z + 0.14, low - 0.14, top + 0.14)
		kit.plate("soot", Vector2(wide_w.length, wide_w.height), wide_w.at(wide_w.length / 2.0, wide_w.height / 2.0, -0.011), 0.008, 0.8)
		kit.plate("ash", Vector2(up_w.length, up_w.height), up_w.at(up_w.length / 2.0, up_w.height / 2.0), 0.015)
		# Vertical gun corner posts at fore-starboard and aft-starboard above OuterShelf to seal grazing rays.
		for cz: float in [fore_z + 0.021, aft_z - 0.021]:
			kit.block("gun", Vector3(0.042, lean_y - over, 0.042), ShipKit.at(star_x - 0.021, (over + lean_y) / 2.0, cz))
	else:
		kit.plates(flat_wall("starboard", star_x, fore_z, aft_z, over, lean_y), 0.3, MIX)
		var cab_seam := flat_wall("starboard", star_x, fore_z, aft_z, over - 0.04, over + 0.04)
		kit.plate("soot", Vector2(cab_seam.length, cab_seam.height), cab_seam.at(cab_seam.length / 2.0, cab_seam.height / 2.0, -0.015), 0.004, 0.8)
	if is_crew:
		_leaning_starboard(kit, star_x, fore_z, aft_z, lean_y, top, over)
	else:
		# Conduits and cable loom above the starboard cabinet.
		kit.loom(Vector3(star_x - 0.06, over + 0.5, fore_z + 0.04), Vector3(star_x - 0.06, over + 0.4, aft_z - 0.95), 7, 0.03, 0.12)
		for i in 4:
			var cz := aft_z - 0.95 + i * 0.24
			kit.duct([Vector3(star_x - 0.05, over, cz), Vector3(star_x - 0.05, top, cz)], 0.032, "oxide" if i % 2 else "ash")

	# Aft wall behind/above SideShelf (inset 4.4 cm from corner posts, with deep corner backing).
	var aft_star := star_x - 0.044 if is_crew else star_x
	kit.plates(flat_wall("aft", aft_z, port_x + 0.044, aft_star, over, lean_y), 0.3, MIX)
	kit.plates(flat_wall("aft", aft_z, port_x + 0.044, side_start, low, over), 0.3, MIX)
	backing(kit, flat_wall("aft", aft_z, side_start, star_x, low, over))
	var aft_c := flat_wall("aft", aft_z, port_x, port_x + 0.06, low, top)
	kit.plate("soot", Vector2(aft_c.length, aft_c.height), aft_c.at(aft_c.length / 2.0, aft_c.height / 2.0, -0.015), 0.004, 0.8)
	if is_crew:
		var aft_sc := flat_wall("aft", aft_z, star_x - 0.06, star_x, over, lean_y)
		kit.plate("soot", Vector2(aft_sc.length, aft_sc.height), aft_sc.at(aft_sc.length / 2.0, aft_sc.height / 2.0, -0.015), 0.004, 0.8)
		_upper_trapezoid(kit, "aft", aft_z, port_x + 0.044, star_x, lean_y, top, lean_in)

	# Fore wall (facing +Z, seen right through the doorway!).
	backing(kit, flat_wall("fore", fore_z, port_x, star_x, low, lean_y))
	if is_crew:
		_crew_fore_wall(kit, fore_z, port_x + 0.044, outer_front, aft_star, low, over, lean_y)
		_upper_trapezoid(kit, "fore", fore_z, port_x + 0.044, star_x, lean_y, top, lean_in)
	else:
		_starboard_fore_wall(kit, fore_z, port_x + 0.044, outer_front, star_x, low, over, top)

	# Port wall: doorway + flat strips beside it for the upright grab rail, plus vertical gun corner posts (proud of wall plates).
	var door := V2Layout.doorways(room)[0]
	var door_a: float = door.at.y - door.width / 2.0 - DOOR_SIDE
	var door_b: float = door.at.y + door.width / 2.0 + DOOR_SIDE
	for beside: Vector2 in [Vector2(fore_z + 0.044, door_a), Vector2(door_b, aft_z - 0.044)]:
		if beside.y - beside.x > 0.02:
			flat_plates(kit, flat_wall("port", port_x, beside.x, beside.y, low, low + 1.3), ["putty"], 0.8)
			flat_plates(kit, flat_wall("port", port_x, beside.x, beside.y, low + 1.3, top), ["ash"], 0.8)
	for cz: float in [fore_z + 0.021, aft_z - 0.021]:
		kit.block("gun", Vector3(0.042, top - low, 0.042), ShipKit.at(port_x + 0.021, (low + top) / 2.0, cz))
	for band: Vector2 in [Vector2(fore_z, fore_z + 0.06), Vector2(aft_z - 0.06, aft_z)]:
		var bw := flat_wall("port", port_x, band.x, band.y, low, top)
		kit.plate("soot", Vector2(bw.length, bw.height), bw.at(bw.length / 2.0, bw.height / 2.0, -0.015), 0.004, 0.8)

	_dress_doorways(kit, top - low)

	# Floor and ceiling (ceiling stops at star_x - lean_in in breakers_crew).
	kit.deck(bounds, low, 0.8)
	var ceil_rect := Rect2(port_x, fore_z, bounds.size.x - lean_in, bounds.size.y)
	kit.plates(ceiling_wall(ceil_rect, top), 0.0, {"gun": 3, "ash": 1})
	var lamp: Light3D = get_node("Light")
	kit.tube_lamp(ShipKit.at(lamp.position.x, top + 0.02, lamp.position.z, Vector3(PI / 2.0, PI / 2.0, 0)), LAMP_LONG, "cool")

	var mesh := kit.build("Dressing")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	_alarm_lenses()


# --- Cabinets --------------------------------------------------------------------------------

## Standard full-height breaker cabinet facing along `turn`.
func _cabinet(kit: WornKit, block: GrayBlock, turn: float, tripped: int, seed: int) -> void:
	var on := Transform3D(Basis(Vector3.UP, turn), block.position)
	var size := (on.basis.inverse() * block.size).abs()
	var deep := size.z - V2Fittings.GRILLE_REACH - 0.02
	kit.block("gun", Vector3(size.x, size.y, deep), on * ShipKit.at(0, 0, (deep - size.z) / 2.0))
	V2Fittings.breakers(kit, on * ShipKit.at(0, 0, deep - size.z / 2.0), Vector2(size.x, size.y), tripped, seed)


## Starboard OuterShelf: upper breaker bank, lower louvered doors, and a waist-high recessed
## inspection niche holding somebody's half-eaten lunch sandwich on wax paper and a mug.
func _starboard_outer_cabinet(kit: WornKit, block: GrayBlock) -> void:
	var on := Transform3D(Basis(Vector3.UP, -PI / 2.0), block.position)
	var size := (on.basis.inverse() * block.size).abs()  # x = 2.4, y = 2.0, z = 0.5
	var foot := on * ShipKit.at(0, -size.y / 2.0, 0)
	var deep := size.z - V2Fittings.GRILLE_REACH - 0.02
	var front_z := deep - size.z / 2.0
	# Lower section (y = 0..0.90): steel cabinet with three bolted access doors.
	kit.block("gun", Vector3(size.x, 0.90, size.z - 0.03), foot * ShipKit.at(0, 0.45, -0.015))
	for i in 3:
		var dx := (i - 1) * (size.x / 3.0)
		var dw := size.x / 3.0 - 0.06
		var face := foot * ShipKit.at(dx, 0.45, size.z / 2.0 - 0.03)
		kit.plate("umber" if i == 1 else "putty", Vector2(dw, 0.78), face, 0.022)
		kit.bolts(face * ShipKit.at(0, 0, 0.022), Vector2(dw, 0.78), 0.04, 0.009)
		for s in 3:
			kit.plate("soot", Vector2(dw * 0.55, 0.016), face * ShipKit.at(0, 0.24 - s * 0.045, 0.022), 0.004, 0.8)
	# Waist-high recessed inspection niche (y = 0.90..1.28): steel counter shelf inside the 0.5 m block.
	kit.block("gun", Vector3(size.x, 0.38, 0.14), foot * ShipKit.at(0, 1.09, -size.z / 2.0 + 0.07))
	kit.block("alloy", Vector3(size.x - 0.12, 0.03, size.z - 0.04), foot * ShipKit.at(0, 0.915, -0.02))
	for side_x: float in [-size.x / 2.0 + 0.03, size.x / 2.0 - 0.03]:
		kit.block("gun", Vector3(0.06, 0.38, size.z - 0.04), foot * ShipKit.at(side_x, 1.09, -0.02))
	kit.name_plate("STBD FEED", foot * ShipKit.at(0.46, 1.13, -size.z / 2.0 + 0.145), 0.56, "olive")
	# Under-cabinet glowing amber strip lighting the forgotten lunch.
	kit.lamp("amber", Vector3(0.72, 0.018, 0.035), foot * ShipKit.at(-0.20, 1.268, 0.02), 0.48)
	# Somebody's lunch right in sight from the doorway: wax paper, two chunky sandwich halves, and a petrol mug!
	_lunch_sandwich(kit, foot * ShipKit.at(-0.28, 0.934, 0.06))
	# Upper section (y = 1.28..2.00): locked breaker bank.
	kit.block("gun", Vector3(size.x, 0.72, deep), foot * ShipKit.at(0, 1.64, (deep - size.z) / 2.0))
	V2Fittings.breakers(kit, foot * ShipKit.at(0, 1.64, front_z), Vector2(size.x, 0.72), 12, 41)


## Wrapped lunch sandwich + chipped petrol mug on the starboard breaker shelf.
func _lunch_sandwich(kit: WornKit, at: Transform3D) -> void:
	# Folded wax paper napkin.
	kit.plate("paper", Vector2(0.36, 0.28), at * ShipKit.at(0, 0.002, 0, Vector3(-PI / 2.0, 0.08, 0)), 0.004, 0.85)
	# Two diagonal triangular halves of a chunky double-decker sandwich (distinct scales & heights so no faces coplanarize).
	var tri := PackedVector2Array([Vector2(-0.095, -0.075), Vector2(0.095, -0.075), Vector2(-0.095, 0.075)])
	var tri_lettuce := PackedVector2Array([Vector2(-0.100, -0.079), Vector2(0.100, -0.079), Vector2(-0.100, 0.079)])
	var tri_tomato := PackedVector2Array([Vector2(-0.086, -0.068), Vector2(0.086, -0.068), Vector2(-0.086, 0.068)])
	var tri_cheese := PackedVector2Array([Vector2(-0.090, -0.071), Vector2(0.090, -0.071), Vector2(-0.090, 0.071)])
	var halves: Array = [
		[Vector3(-0.045, 0.008, 0.015), 0.14],
		[Vector3(0.06, 0.008, -0.02), PI + 0.35],
	]
	for h: Array in halves:
		var hp := at * ShipKit.at(h[0].x, h[0].y, h[0].z, Vector3(-PI / 2.0, h[1], 0))
		kit.prism("wool", tri, 0.016, hp * ShipKit.at(0, 0, 0.008), PackedVector2Array(), 0.9)
		kit.prism("leaf", tri_lettuce, 0.006, hp * ShipKit.at(0, 0, 0.020), PackedVector2Array(), 0.85)
		kit.prism("oxide", tri_tomato, 0.007, hp * ShipKit.at(0, 0, 0.027), PackedVector2Array(), 0.7)
		kit.prism("cream", tri_cheese, 0.005, hp * ShipKit.at(0, 0, 0.034), PackedVector2Array(), 0.65)
		kit.prism("wool", tri, 0.016, hp * ShipKit.at(0, 0, 0.046), PackedVector2Array(), 0.9)
	# Chipped petrol mug + small steel thermos beside the sandwich.
	var mp := at * ShipKit.at(0.28, 0.0, -0.01, Vector3(-PI / 2.0, 0, 0))
	kit.turned("petrol", [Vector2(0.042, 0), Vector2(0.046, 0.015), Vector2(0.046, 0.125), Vector2(0.038, 0.125), Vector2(0.036, 0.02), Vector2(0, 0.02)], mp, 0.48, 0.0, 14)
	kit.tube("petrol", 0.009, [Vector3(0.042, 0.0, 0.096), Vector3(0.078, 0.0, 0.088), Vector3(0.078, 0.0, 0.034), Vector3(0.042, 0.0, 0.028)], mp, true, 0.48, 0.0, 6)
	kit.turned("umber", [Vector2(0.036, 0.090), Vector2(0.036, 0.094), Vector2(0, 0.094)], mp, 0.2, 0.0, 12)
	var tp := at * ShipKit.at(-0.27, 0.0, -0.04, Vector3(-PI / 2.0, 0, 0))
	kit.turned("oxide", [Vector2(0.042, 0), Vector2(0.044, 0.19), Vector2(0.032, 0.22), Vector2(0.032, 0.25), Vector2(0, 0.25)], tp, 0.45, 0.2, 14)
	kit.turned("alloy", [Vector2(0.036, 0.22), Vector2(0.036, 0.265), Vector2(0, 0.265)], tp, 0.35, 0.5, 14)


## Crew OuterShelf: heavy power-distribution cabinet with large analog meters, rotary disconnect
## and a compact top breaker strip.
func _crew_outer_cabinet(kit: WornKit, block: GrayBlock) -> void:
	var on := Transform3D(Basis(Vector3.UP, -PI / 2.0), block.position)
	var size := (on.basis.inverse() * block.size).abs()  # x = 1.9, y = 2.0, z = 0.5
	var foot := on * ShipKit.at(0, -size.y / 2.0, 0)
	var deep := size.z - V2Fittings.GRILLE_REACH - 0.02
	var front_z := deep - size.z / 2.0
	kit.block("gun", Vector3(size.x, size.y, deep), on * ShipKit.at(0, 0, (deep - size.z) / 2.0))
	# Lower transformer louvers (y = 0..0.72).
	var low_face := foot * ShipKit.at(0, 0.36, front_z)
	kit.plate("umber", Vector2(size.x - 0.08, 0.64), low_face, 0.024)
	kit.vent("gun", Vector2(size.x - 0.26, 0.44), low_face * ShipKit.at(0, 0, 0.024))
	# Middle meter & disconnect panel (y = 0.72..1.38).
	var mid_face := foot * ShipKit.at(0, 1.05, front_z)
	kit.plate("ash", Vector2(size.x - 0.08, 0.60), mid_face, 0.024)
	for i in 3:
		kit.dial(0.11, mid_face * ShipKit.at(-0.56 + i * 0.34, 0.06, 0.026), 0.25 + i * 0.28)
	# Heavy rotary main-disconnect handle on the right.
	var sw := mid_face * ShipKit.at(0.56, 0.02, 0.026)
	kit.plate("oxide", Vector2(0.32, 0.38), sw, 0.022)
	kit.block("iron", Vector3(0.035, 0.20, 0.045), sw * ShipKit.at(0, 0, 0.040, Vector3(0, 0, -0.45)), 0.42, 0.45)
	kit.lamp("working", Vector3(0.032, 0.022, 0.012), sw * ShipKit.at(0, 0.14, 0.028), 0.18)
	kit.sticker(Vector2(0.24, 0.06), sw * ShipKit.at(0, -0.14, 0.024), "paper", "MAIN BUS")
	# Upper breaker strip (y = 1.38..2.00).
	V2Fittings.breakers(kit, foot * ShipKit.at(0, 1.69, front_z), Vector2(size.x, 0.62), 9, 61)


## Crew SideShelf: twin breaker banks flanking a central vertical copper/brass busbar chase,
## inset 12 cm on its port end so it stays strictly clear of the 0.6 m doorway clearance box.
func _crew_side_cabinet(kit: WornKit, block: GrayBlock) -> void:
	const INSET := 0.12
	var on := Transform3D(Basis(Vector3.UP, PI), block.position + Vector3(INSET / 2.0, 0.0, 0.0))
	var size := (on.basis.inverse() * block.size).abs() - Vector3(INSET, 0.0, 0.0)
	var deep := size.z - V2Fittings.GRILLE_REACH - 0.02
	var front_z := deep - size.z / 2.0
	kit.block("gun", Vector3(size.x, size.y, deep), on * ShipKit.at(0, 0, (deep - size.z) / 2.0))
	var bank_w := 1.06
	V2Fittings.breakers(kit, on * ShipKit.at(-0.79, 0, front_z), Vector2(bank_w, size.y), 10, 67)
	V2Fittings.breakers(kit, on * ShipKit.at(0.79, 0, front_z), Vector2(bank_w, size.y), 11, 71)
	var mid := on * ShipKit.at(0, 0, front_z)
	kit.plate("soot", Vector2(0.46, size.y - 0.08), mid, 0.012, 0.85)
	for i in 3:
		var bx := (i - 1) * 0.11
		kit.duct([Vector3(bx, -size.y / 2.0 + 0.08, 0.042), Vector3(bx, size.y / 2.0 - 0.08, 0.042)], 0.022, ["brass", "oxide", "alloy"][i])
	kit.name_plate("CREW BUS", mid * ShipKit.at(0, 0.72, 0.068), 0.42, "navy")


# --- Fore walls (visible from doorway) and crew leaning wall ---------------------------------

## Starboard fore wall: breaker bank with a taped-over breaker switch ("DO NOT FLIP").
func _starboard_fore_wall(kit: WornKit, fore_z: float, port_x: float, outer_front: float, star_x: float, low: float, over: float, top: float) -> void:
	const PANEL := Vector2(1.9, 1.9)
	var panel_x := port_x + 0.2 + PANEL.x / 2.0
	var panel_y := low + 1.2
	V2Fittings.breakers(kit, ShipKit.at(panel_x, panel_y, fore_z), PANEL, 11, 53)
	flat_plates(kit, flat_wall("fore", fore_z, port_x, panel_x + PANEL.x / 2.0, panel_y + PANEL.y / 2.0, low + 2.55), ["ash", "putty"], 0.8, false)
	kit.plates(flat_wall("fore", fore_z, port_x, panel_x + PANEL.x / 2.0, low + 2.55, top), 0.2, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	kit.plates(flat_wall("fore", fore_z, port_x, panel_x + PANEL.x / 2.0, low, panel_y - PANEL.y / 2.0), 0.0, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	kit.plates(flat_wall("fore", fore_z, panel_x + PANEL.x / 2.0, outer_front, low, top), 0.3, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	kit.plates(flat_wall("fore", fore_z, outer_front, star_x, over, top), 0.0, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	kit.plates(flat_wall("fore", fore_z, port_x, panel_x - PANEL.x / 2.0, panel_y - PANEL.y / 2.0, panel_y + PANEL.y / 2.0), 0.0, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	# Taped-over switch story right at eye level on the fore breaker bank (<= 0.105 m off wall).
	var tap_at := ShipKit.at(panel_x + 0.24, panel_y + 0.18, fore_z + 0.088)
	kit.block("sand", Vector3(0.16, 0.032, 0.008), tap_at * ShipKit.at(0, 0, 0, Vector3(0, 0, 0.58)), 0.75)
	kit.block("sand", Vector3(0.16, 0.032, 0.008), tap_at * ShipKit.at(0, 0, 0.008, Vector3(0, 0, -0.52)), 0.75)
	kit.sticker(Vector2(0.24, 0.075), tap_at * ShipKit.at(0.02, -0.095, 0.002, Vector3(0, 0, -0.06)), "paper", "DO NOT FLIP")
	kit.name_plate("BREAKERS STBD", ShipKit.at(panel_x, low + 2.34, fore_z + 0.020), 1.05, "oxide")


## Crew fore wall: breaker bank on the left + warm amber-lit open bird's nest of cables on the right!
func _crew_fore_wall(kit: WornKit, fore_z: float, port_x: float, outer_front: float, star_x: float, low: float, over: float, lean_y: float) -> void:
	const PANEL := Vector2(1.56, 1.90)
	var panel_x := port_x + 0.18 + PANEL.x / 2.0
	var panel_y := low + 1.22
	V2Fittings.breakers(kit, ShipKit.at(panel_x, panel_y, fore_z), PANEL, 14, 73)
	flat_plates(kit, flat_wall("fore", fore_z, port_x, panel_x + PANEL.x / 2.0, panel_y + PANEL.y / 2.0, lean_y), ["ash", "putty"], 0.8, false)
	kit.plates(flat_wall("fore", fore_z, port_x, panel_x + PANEL.x / 2.0, low, panel_y - PANEL.y / 2.0), 0.0, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	kit.plates(flat_wall("fore", fore_z, port_x, panel_x - PANEL.x / 2.0, panel_y - PANEL.y / 2.0, panel_y + PANEL.y / 2.0), 0.0, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	# Flat steel wall behind the open bird's-nest junction cabinet on the right half (x = 7.54..8.95).
	V2Panels.calm(kit, flat_wall("fore", fore_z, panel_x + PANEL.x / 2.0, outer_front, low, lean_y), "steel")
	kit.plates(flat_wall("fore", fore_z, outer_front, star_x, over, lean_y), 0.0, MIX, Rect2(), WornKit.PLATE_SIZES, false)
	_cable_birds_nest(kit, ShipKit.at((panel_x + PANEL.x / 2.0 + outer_front) / 2.0, low + 1.30, fore_z + V2Panels.DEPTH + 0.004))
	kit.name_plate("CREW BREAKERS", ShipKit.at(panel_x, low + 2.38, fore_z + 0.020), 1.05, "navy")


## Open junction box stuffed with a warm amber-lit tangled bird's nest of jumper cables (<= 0.115 m off wall).
func _cable_birds_nest(kit: WornKit, at: Transform3D) -> void:
	var box := Vector2(0.88, 1.10)
	kit.plate("gun", box + Vector2.ONE * 0.06, at, 0.024)
	kit.plate("soot", box - Vector2.ONE * 0.04, at * ShipKit.at(0, 0, 0.024), 0.006, 0.85)
	for col in 4:
		var cx := -0.28 + col * 0.185
		kit.plate("alloy", Vector2(0.055, box.y - 0.14), at * ShipKit.at(cx, 0, 0.030), 0.012)
		for row in 6:
			kit.bolt(at * ShipKit.at(cx, -0.38 + row * 0.15, 0.042), 0.009, 0.008)
	# Recessed into the steel panel so total reach stays <= 0.11 m off wall.
	kit.bulkhead_lamp(at * ShipKit.at(0.0, box.y / 2.0 + 0.10, -0.024), "amber", true, 0.028)
	kit.lamp("screen", Vector3(0.04, 0.025, 0.014), at * ShipKit.at(-0.28, 0.44, 0.040), 0.24)
	kit.lamp("failed", Vector3(0.04, 0.025, 0.014), at * ShipKit.at(0.28, 0.44, 0.040), 0.22)
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	var colors: Array[String] = ["wire_red", "wire_blue", "wire_brown", "rubber", "sand", "oxide", "petrol"]
	for i in 26:
		var x0 := rng.randf_range(-0.35, 0.35)
		var y0 := rng.randf_range(-0.44, 0.44)
		var x1 := rng.randf_range(-0.35, 0.35)
		var y1 := rng.randf_range(-0.44, 0.44)
		var mx := (x0 + x1) * 0.5 + rng.randf_range(-0.16, 0.16)
		var my := (y0 + y1) * 0.5 - rng.randf_range(0.04, 0.20)
		var bulge := rng.randf_range(0.048, 0.070)
		var r := rng.randf_range(0.008, 0.013)
		kit.tube(colors[i % colors.size()], r, [Vector3(x0, y0, 0.036), Vector3(mx, my, bulge), Vector3(x1, y1, 0.036)], at, true, 0.62, 0.0, 5)
		if i % 3 == 0:
			kit.block("paper" if i % 6 == 0 else "sand", Vector3(0.034, 0.020, 0.020), at * ShipKit.at(mx, my, bulge))
	kit.sticker(Vector2(0.38, 0.08), at * ShipKit.at(0.0, -box.y / 2.0 - 0.08, 0.012), "paper", "TEMP JUMPER - LEAVE")
	kit.hazard(Vector2(0.86, 0.05), at * ShipKit.at(0.0, -box.y / 2.0 - 0.16, 0.004))


## Leaning outer starboard hull wall (y = 6.1..7.0) and bent overhead conduits in breakers_crew.
func _leaning_starboard(kit: WornKit, star_x: float, fore_z: float, aft_z: float, lean_y: float, top: float, over: float) -> void:
	var cut := top - lean_y
	var on := ShipKit.Wall.new()
	var up := (Vector3.UP + Vector3.LEFT).normalized()
	var into := (Vector3.LEFT - Vector3.UP).normalized()
	on.frame = Transform3D(Basis(Vector3.BACK, up, into), Vector3(star_x, lean_y, fore_z))
	on.length = aft_z - fore_z
	on.height = cut * sqrt(2.0)
	kit.plate("soot", Vector2(on.length, on.height + 0.03), on.at(on.length / 2.0, (on.height + 0.03) / 2.0, -0.01), 0.008, 0.8)
	V2Panels.sheet(kit, on, Rect2(0, 0.02, on.length, on.height - 0.04), "umber", 0.020, false)
	kit.tube("gun", 0.024, [Vector3(star_x - 0.01, lean_y, fore_z), Vector3(star_x - 0.01, lean_y, aft_z)], Transform3D.IDENTITY, false, 0.55, 0.0, 8)
	# Four conduits rising from OuterShelf and hugging the 45 deg leaning hull (clear of 0.020 sheet, <= 0.105 m horizontal off wall).
	for i in 4:
		var cz := fore_z + 0.28 + i * 0.44
		var bend := on.at(cz - fore_z, 0.03, 0.050).origin
		var head := on.at(cz - fore_z, on.height - 0.02, 0.050).origin
		kit.duct([
			Vector3(star_x - 0.042, over, cz),
			Vector3(star_x - 0.042, lean_y - 0.04, cz),
			bend,
			head,
		], 0.018, ["oxide", "ash", "brass", "putty"][i])


## Trapezoidal upper wall patch on fore/aft walls above y = lean_y where the starboard wall leans in,
## with recessed soot backing across the y = lean_y seam so no 7 mm gap exposes the bare wall.
func _upper_trapezoid(kit: WornKit, side: String, at_z: float, port_x: float, star_x: float, lean_y: float, top: float, lean_in: float) -> void:
	var out := Vector3.BACK if side == "fore" else Vector3.FORWARD
	var corners := PackedVector3Array([
		Vector3(port_x, lean_y, at_z),
		Vector3(star_x, lean_y, at_z),
		Vector3(star_x - lean_in, top, at_z),
		Vector3(port_x, top, at_z),
	])
	if side == "aft":
		corners.reverse()
	var back_z := at_z - out.z * 0.014
	var back_corners := PackedVector3Array([
		Vector3(port_x - 0.044, lean_y - 0.02, back_z),
		Vector3(star_x, lean_y - 0.02, back_z),
		Vector3(star_x - lean_in, top, back_z),
		Vector3(port_x - 0.044, top, back_z),
	])
	if side == "aft":
		back_corners.reverse()
	piece(kit, "soot", back_corners, out, 0.004, 0.0)
	piece(kit, "ash", corners, out, 0.03)
