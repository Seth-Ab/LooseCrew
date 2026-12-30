extends "res://scripts/ship/bridge_console.gd"
## The pilot's desk of the Jerry-Rig v2: the current ship's console with a worn look (#221).
## Everything that works is where it was, and the collision shapes are the same. Only what's
## drawn differs, so bridge_console.gd and its scene stay as the current ship has them.


func _desk() -> Node3D:
	var kit := WornKit.new(231)
	kit.handles = false
	kit.tidy()
	_body(kit)
	_top(kit)
	_housing(kit)
	_keys(kit)
	_mounts(kit)
	var out := kit.build("Desk")
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## The pedestal under the top, with lids, a vent and the cables that feed it.
func _body(kit: WornKit) -> void:
	kit.block("gun", Vector3(2.3, 0.1, 0.52), ShipKit.at(0, 0.05, -0.08))
	kit.block("oxide", Vector3(2.4, 0.82, 0.6), ShipKit.at(0, 0.51, -0.065))
	const FRONT := 0.235
	for x: float in [-1.19, -0.22, 0.2, 1.19]:  # Posts that divide it.
		kit.block("gun", Vector3(0.06, 0.84, 0.05), ShipKit.at(x, 0.51, FRONT))
	kit.hatch("oxide", "umber", Vector2(0.86, 0.62), ShipKit.at(-0.71, 0.5, FRONT))
	kit.hatch("oxide", "umber", Vector2(0.86, 0.62), ShipKit.at(0.7, 0.5, FRONT))
	kit.vent("alloy", Vector2(0.34, 0.34), ShipKit.at(-0.01, 0.68, FRONT))
	kit.dials("alloy", Vector2(0.34, 0.3), ShipKit.at(-0.01, 0.34, FRONT))
	kit.hazard(Vector2(2.3, 0.045), ShipKit.at(0, 0.075, 0.182))
	# Its back, which whoever drifts behind the desk sees.
	var back := Vector3(0, PI, 0)
	for i in 3:
		var at := ShipKit.at((i - 1) * 0.78, 0.5, -0.367, back)
		if i == 1:
			kit.open_bay("oxide", Vector2(0.66, 0.6), at)
		else:
			kit.vent("umber", Vector2(0.66, 0.6), at)
	for i in 3:
		kit.tube(["rubber", "wire_red", "rubber"][i], 0.016, [Vector3(1.215, 0.9, -0.1 - i * 0.07), Vector3(1.245, 0.5, -0.08 - i * 0.07), Vector3(1.215, 0.08, -0.14 - i * 0.07)])


## A slab with its corners cut, a dark edge under it and a padded roll along the front.
func _top(kit: WornKit) -> void:
	var flat := Vector3(-PI / 2.0, 0, 0)
	var outline: Array[Vector2] = [Vector2(-1.35, -0.36), Vector2(-1.22, -0.455), Vector2(1.22, -0.455), Vector2(1.35, -0.36), Vector2(1.35, 0.4), Vector2(1.24, 0.495), Vector2(-1.24, 0.495), Vector2(-1.35, 0.4)]
	# In the plate's own plane Y is toward the window.
	kit.prism("gun", outline, 0.05, ShipKit.at(0, 0.945, 0.02, flat))
	kit.prism("alloy", outline, 0.07, ShipKit.at(0, 1.005, 0.02, flat))
	kit.tube("pad", 0.03, [Vector3(-1.2, 1.0, 0.452), Vector3(1.2, 1.0, 0.452)], Transform3D.IDENTITY, false, 0.6, 0.0, 10)
	for x: float in [-1.2, -0.4, 0.4, 1.2]:
		kit.block("iron", Vector3(0.05, 0.07, 0.02), ShipKit.at(x, 0.975, 0.468), 0.42, 0.45)


## The status screen's monitor: a thick cream case round the glass, deep behind it.
func _housing(kit: WornKit) -> void:
	var place := ShipKit.at(0, 1.3, -0.18, Vector3(-0.42, 0, 0))
	var outer := Vector2(2.14, 0.9)
	var hole := GLASS - Vector2.ONE * 0.012
	kit.prism("cream", WornKit.octagon(outer, 0.07), 0.15, place * ShipKit.at(0, 0, 0.013), WornKit.octagon(hole, 0.025))
	kit.plate("rubber", hole + Vector2.ONE * 0.02, place * ShipKit.at(0, 0, 0.02), 0.028, 0.8)
	kit.prism("shell", WornKit.octagon(outer - Vector2(0.14, 0.12), 0.1), 0.09, place * ShipKit.at(0, 0, -0.1))
	kit.prism("gun", WornKit.octagon(Vector2(1.3, 0.55), 0.14), 0.07, place * ShipKit.at(0, 0, -0.175))
	kit.vent("alloy", Vector2(0.7, 0.34), place * ShipKit.at(0, 0.02, -0.212, Vector3(0, PI, 0)))
	for i in 4:
		var x := -0.45 + i * 0.3
		kit.tube(WornKit.WIRES[i + 1], 0.016, [place * Vector3(x * 0.6, -0.14, -0.2), place * Vector3(x, -0.34, -0.22), place * Vector3(x, -0.43, -0.12)])
	for x: float in [-1.035, 1.035]:
		for y: float in [-0.3, 0.0, 0.3]:
			kit.bolt(place * ShipKit.at(x, y, 0.088), 0.013, 0.008)
	for i in 3:
		kit.lamp(["working", "amber", "cool"][i], Vector3(0.035, 0.016, 0.004), place * ShipKit.at(0.72 + i * 0.07, 0.412, 0.09), 0.18)


## Rows of switches and lit keys where nothing has to be aimed at.
func _keys(kit: WornKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 14
	for bank: Array in [[Vector2(0.17, 0.3), 5], [Vector2(-0.87, 0.28), 3], [Vector2(-0.14, 0.3), 3]]:
		var at: Vector2 = bank[0]
		var columns: int = bank[1]
		var wide := columns * 0.058 + 0.03
		kit.block("gun", Vector3(wide, 0.014, 0.21), ShipKit.at(at.x, 1.045, at.y))
		for column in columns:
			var x := at.x + (column - (columns - 1) / 2.0) * 0.058
			var tint: String = ["amber", "working", "cool", "failed", "amber"][random.randi() % 5]
			kit.lamp(tint, Vector3(0.022, 0.006, 0.018), ShipKit.at(x, 1.054, at.y - 0.07), 0.22 if random.randf() < 0.7 else 0.05)
			kit.block("cream" if random.randf() < 0.7 else "vinyl", Vector3(0.034, 0.016, 0.04), ShipKit.at(x, 1.058, at.y - 0.012), 0.5)
			kit.block("bare", Vector3(0.01, 0.03, 0.01), ShipKit.at(x, 1.063, at.y + 0.062, Vector3(0.45 if random.randf() < 0.5 else -0.45, 0, 0)), 0.4, 0.5)
	for i in 3:  # Knobs beside the lamp.
		var up := ShipKit.at(0.82 + i * 0.085, 1.04, 0.16 + (i % 2) * 0.02, Vector3(-PI / 2.0, 0, 0))
		kit.turned("rubber", [Vector2(0.028, 0), Vector2(0.022, 0.03), Vector2(0, 0.03)], up, 0.5, 0.0, 14)
		kit.plate("letters", Vector2(0.005, 0.02), up * ShipKit.at(0, 0.01, 0.031), 0.002)
	kit.turned("brass", [Vector2(0.125, 0), Vector2(0.115, 0.018), Vector2(0.095, 0.018), Vector2(0.095, 0)], ShipKit.at(1.17, 1.04, 0.25, Vector3(-PI / 2.0, 0, 0)), 0.42, 0.45, 24)


## What isn't built yet: the yoke and the flight computer, as bare plates with their screws.
func _mounts(kit: WornKit) -> void:
	var yoke := ShipKit.at(-0.5, 1.04, 0.27, Vector3(-PI / 2.0, 0, 0))
	kit.plate("gun", Vector2(0.44, 0.27), yoke, 0.008)
	kit.bolts(yoke * ShipKit.at(0, 0, 0.008), Vector2(0.44, 0.27), 0.03, 0.012)
	kit.plate("soot", Vector2(0.12, 0.09), yoke * ShipKit.at(0, 0.03, 0.008), 0.003, 0.8)
	kit.sticker(Vector2(0.17, 0.055), yoke * ShipKit.at(0, -0.07, 0.009), "paper", "YOKE")
	var computer := ShipKit.at(0.55, 0.5, 0.262)
	kit.plate("gun", Vector2(0.66, 0.46), computer, 0.025)
	kit.plate("soot", Vector2(0.56, 0.36), computer * ShipKit.at(0, 0, 0.025), 0.004, 0.8)
	kit.bolts(computer * ShipKit.at(0, 0, 0.025), Vector2(0.66, 0.46), 0.025, 0.012)
	for i in 3:
		kit.tube(["wire_blue", "wire_red", "wire_brown"][i], 0.01, [Vector3(-0.2 + i * 0.05, -0.17, 0.03), Vector3(-0.1 + i * 0.09, -0.05, 0.06), Vector3(0.0 + i * 0.05, -0.17, 0.03)], computer)
	kit.sticker(Vector2(0.3, 0.075), computer * ShipKit.at(0.03, 0.08, 0.031, Vector3(0, 0, 0.04)), "paper", "COMPUTER: ON ORDER")
