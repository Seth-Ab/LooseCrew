extends "res://scripts/ship/contract_terminal.gd"
## The contract terminal in the Jerry-Rig v2's worn crew-desk look: teal metal desk body,
## sloped switch-and-lamp deck, chunky cream CRT housing and dressed back (since it stands
## free on the bridge's upper deck). Screen, lever, docket slot and collision shapes stay
## identical to contract_terminal.tscn.


func _cabinet() -> Node3D:
	var middle := glass.position.y
	var kit := WornKit.new(236)
	kit.handles = false
	kit.tidy()
	var flat := Vector3(-PI / 2.0, 0, 0)
	var back_rot := Vector3(0, PI, 0)
	# Full-width teal metal desk stand (matches CaseShape 1.50 m width, joined seamlessly by
	# ContractDeskWing/ContractDeskForeWing in bridge.tscn to carry the large screen cleanly).
	kit.block("gun", Vector3(1.48, 0.09, 0.44), ShipKit.at(0, 0.045, 0.22))
	kit.block("petrol", Vector3(1.46, 0.77, 0.38), ShipKit.at(0, 0.475, 0.21))
	for x: float in [-0.70, 0.0, 0.70]:
		kit.block("gun", Vector3(0.055, 0.78, 0.05), ShipKit.at(x, 0.475, 0.405))
	kit.hatch("petrol", "umber", Vector2(0.60, 0.55), ShipKit.at(-0.35, 0.47, 0.402))
	kit.vent("alloy", Vector2(0.60, 0.55), ShipKit.at(0.35, 0.47, 0.402))
	kit.hazard(Vector2(1.36, 0.045), ShipKit.at(0, 0.11, 0.406))
	# Back of the stand (seen from the pit and central aisle): vents, service bay, cables.
	kit.vent("umber", Vector2(0.46, 0.54), ShipKit.at(-0.27, 0.48, 0.018, back_rot))
	kit.open_bay("petrol", Vector2(0.46, 0.54), ShipKit.at(0.27, 0.48, 0.018, back_rot))
	for i in 3:
		kit.tube(["rubber", "wire_red", "wire_blue"][i], 0.014,
			[Vector3(-0.48 + i * 0.05, 0.86, 0.03), Vector3(-0.48 + i * 0.05, 0.42, 0.02), Vector3(-0.44 + i * 0.05, 0.05, 0.04)])
	# Boxy cream CRT monitor housing.
	var hole := GLASS - Vector2.ONE * 0.012
	var front := Vector2(1.5, 1.24)
	kit.prism("shell", WornKit.octagon(front - Vector2.ONE * 0.03, 0.09), 0.38, ShipKit.at(0, 1.53, 0.21))
	kit.vent("umber", Vector2(0.86, 0.58), ShipKit.at(0, 1.54, 0.018, back_rot))
	kit.plate("gun", Vector2(1.16, 0.12), ShipKit.at(0, 1.06, 0.018, back_rot), 0.012)
	var on := ShipKit.at(0, middle, 0.447)
	kit.plate("rubber", hole + Vector2.ONE * 0.02, on * ShipKit.at(0, 0, -0.05), 0.085, 0.8)
	var half := hole / 2.0
	var low := 1.53 - front.y / 2.0
	var high := 1.53 + front.y / 2.0
	for part: Array in [
			[-front.x / 2.0, -half.x, low + 0.07, high - 0.07], [half.x, front.x / 2.0, low + 0.07, high - 0.07],
			[-half.x, half.x, low, middle - half.y], [-half.x, half.x, middle + half.y, high]]:
		var size := Vector2(part[1] - part[0], part[3] - part[2])
		kit.block("cream", Vector3(size.x, size.y, 0.094), ShipKit.at((part[0] + part[1]) / 2.0, (part[2] + part[3]) / 2.0, 0.447))
	for side: float in [-1.0, 1.0]:
		for up: float in [-1.0, 1.0]:
			var corner := Vector2(side * front.x / 2.0, 1.53 + up * front.y / 2.0)
			var tri: Array[Vector2] = [Vector2(side * half.x, corner.y), Vector2(side * half.x, corner.y - up * 0.07), Vector2(corner.x, corner.y - up * 0.07), Vector2(corner.x - side * 0.07, corner.y)]
			if side * up < 0.0:
				tri.reverse()
			kit.prism("cream", tri, 0.094, ShipKit.at(0, 0, 0.447))
			kit.bolt(ShipKit.at(side * (front.x / 2.0 - 0.035), 1.53 + up * (front.y / 2.0 - 0.1), 0.494), 0.013, 0.006)
	for i in 9:
		kit.block("soot", Vector3(0.028, 0.045, 0.006), ShipKit.at(0.25 + i * 0.05, high - 0.045, 0.494), 0.8)
	# Crisp plate on the monitor header (no wall needed behind the desk).
	kit.plate("navy", Vector2(0.56, 0.088), ShipKit.at(-0.34, high - 0.068, 0.494), 0.01)
	kit._letters("CONTRACTS", WornKit.STENCIL_FONT, 0.048, 0.48, ShipKit.at(-0.34, high - 0.068, 0.508), "letters")
	# Teal & brushed-alloy crew desk top with sloped switch/lamp panel, docket slot & lever base.
	kit.block("gun", Vector3(1.48, 0.05, 0.68), ShipKit.at(0, 0.885, 0.36))
	kit.block("petrol", Vector3(1.492, 0.055, 0.692), ShipKit.at(0, 0.935, 0.36))
	kit.block("alloy", Vector3(1.5, 0.022, 0.7), ShipKit.at(0, 0.969, 0.36))
	var top := ShipKit.at(0, 0.98, 0.6)
	# Sloped bank of worn switches and lit crew buttons on the left half of the desk.
	var bank := ShipKit.at(-0.42, 0.992, 0.59, Vector3(-PI / 2.0 + 0.16, 0, 0))
	kit.plate("gun", Vector2(0.56, 0.19), bank, 0.01)
	var rng := RandomNumberGenerator.new()
	rng.seed = 238
	for row in 2:
		for col in 7:
			var at := bank * ShipKit.at((col - 3) * 0.072, (row - 0.5) * 0.078, 0.01)
			if rng.randf() < 0.42:
				var tint: String = ["amber", "working", "cool", "failed"][rng.randi() % 4]
				kit.lamp(tint, Vector3(0.032, 0.034, 0.012), at * ShipKit.at(0, 0, 0.006), 0.22)
			elif rng.randf() < 0.5:
				kit.block("cream" if rng.randf() < 0.7 else "vinyl", Vector3(0.036, 0.04, 0.014), at * ShipKit.at(0, 0, 0.007), 0.5)
			else:
				kit.plate("alloy", Vector2(0.026, 0.038), at, 0.004)
				kit.block("bare", Vector3(0.009, 0.009, 0.022), at * ShipKit.at(0, 0, 0.013, Vector3(0.45 if rng.randf() < 0.5 else -0.45, 0, 0)), 0.4, 0.5)
	# Docket slot and lever foot in their exact original places.
	kit.plate("gun", Vector2(0.42, 0.09), top * ShipKit.at(0.12, 0, 0, flat), 0.014)
	kit.plate("soot", Vector2(0.34, 0.022), top * ShipKit.at(0.12, 0.014, 0, flat), 0.003, 0.8)
	kit.block("gun", Vector3(0.13, 0.03, 0.17), top * ShipKit.at(0.58, 0, 0))
	for i in 3:
		kit.lamp(["working", "amber", "failed"][i], Vector3(0.03, 0.008, 0.02), top * ShipKit.at(0.34 + i * 0.05, 0.002, 0), [0.18, 0.15, 0.04][i])
	return kit.build("Cabinet")


func _make_lever() -> Node3D:
	var kit := WornKit.new(237)
	kit.tube("bare", 0.013, [Vector3.ZERO, Vector3(0, 0.13, 0)], Transform3D.IDENTITY, false, 0.4, 0.5, 10)
	kit.tube("grip", 0.026, [Vector3(-0.05, 0.14, 0), Vector3(0.05, 0.14, 0)], Transform3D.IDENTITY, false, 0.45, 0.0, 12)
	for side: float in [-1.0, 1.0]:
		kit._ball("grip", 0.026, Vector3(side * 0.05, 0.14, 0))
	var lever := kit.build("Lever")
	lever.position = Vector3(0.58, 0.98, 0.6)
	return lever
