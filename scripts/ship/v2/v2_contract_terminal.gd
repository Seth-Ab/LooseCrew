extends "res://scripts/ship/contract_terminal.gd"
## The contract terminal in the Jerry-Rig v2's worn look: the same screen, lever and slot in
## the same places, inside the same shapes (contract_terminal.tscn). Only the cabinet and the
## lever are drawn differently.


func _cabinet() -> Node3D:
	var middle := glass.position.y
	var kit := WornKit.new(236)
	kit.handles = false
	kit.tidy()
	var flat := Vector3(-PI / 2.0, 0, 0)
	# The stand.
	kit.block("gun", Vector3(1.16, 0.09, 0.44), ShipKit.at(0, 0.045, 0.22))
	kit.block("petrol", Vector3(1.1, 0.77, 0.39), ShipKit.at(0, 0.475, 0.205))
	for x: float in [-0.54, 0.54]:
		kit.block("gun", Vector3(0.07, 0.77, 0.04), ShipKit.at(x, 0.475, 0.4))
	kit.hatch("petrol", "umber", Vector2(0.46, 0.55), ShipKit.at(-0.25, 0.47, 0.4))
	kit.vent("alloy", Vector2(0.46, 0.55), ShipKit.at(0.25, 0.47, 0.4))
	kit.hazard(Vector2(1.0, 0.045), ShipKit.at(0, 0.11, 0.405))
	# The monitor: a deep body, and a thick cream front round the glass.
	var hole := GLASS - Vector2.ONE * 0.012
	var front := Vector2(1.5, 1.24)
	kit.prism("shell", WornKit.octagon(front - Vector2.ONE * 0.03, 0.09), 0.39, ShipKit.at(0, 1.53, 0.2))
	var on := ShipKit.at(0, middle, 0.447)
	kit.plate("rubber", hole + Vector2.ONE * 0.02, on * ShipKit.at(0, 0, -0.05), 0.085, 0.8)
	# Round the hole, which isn't in the middle of the front.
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
	kit.name_plate("Contracts", ShipKit.at(0, high + 0.2, 0.042), 0.6)  # On the wall.
	# The desk: keys, the slot for the docket and the lever's foot.
	kit.block("gun", Vector3(1.48, 0.05, 0.68), ShipKit.at(0, 0.885, 0.36))
	kit.block("oxide", Vector3(1.5, 0.07, 0.7), ShipKit.at(0, 0.944, 0.36))
	var top := ShipKit.at(0, 0.98, 0.6)
	for x: float in [-0.6, -0.44, -0.28]:
		kit.block("gun", Vector3(0.12, 0.02, 0.11), top * ShipKit.at(x, 0.008, 0))
		kit.block("cream", Vector3(0.09, 0.03, 0.08), top * ShipKit.at(x, 0.024, 0), 0.5)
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
