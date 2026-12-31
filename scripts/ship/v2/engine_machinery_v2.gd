extends RefCounted
## Industrial machinery assemblies, scrubber/manifold wall panels, step-over ducts and
## valve handwheels for the Jerry-Rig v2's engine room (engine_room_v2.gd).
## Every machine stays strictly inside its solid GrayBlock; wall reliefs stay within 0.11 m.


## A raised bolted steel machine bed plinth inside the lower `bed_h` of `block`,
## seated 20 mm into the floor so zero black slit can ever show under its edges.
static func _bed(kit: WornKit, block: GrayBlock, bed_h: float, hazard_side := 0) -> Transform3D:
	var s := block.size
	var base := block.transform * ShipKit.at(0, -s.y / 2.0, 0)
	var foot := Vector3(s.x - 0.014, bed_h - 0.02, s.z - 0.014)
	kit.block("gun", foot, base * ShipKit.at(0, foot.y / 2.0 - 0.016, 0))
	# Perimeter steel skirt closing the seam cleanly onto the deck plates.
	kit.block("iron", Vector3(s.x - 0.006, 0.032, s.z - 0.006), base * ShipKit.at(0, 0.006, 0), 0.45, 0.32)
	kit.block("alloy", Vector3(s.x - 0.008, 0.04, s.z - 0.008), base * ShipKit.at(0, bed_h - 0.02, 0), 0.42, 0.35)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.bolt(base * ShipKit.at(sx * (s.x / 2.0 - 0.08), bed_h, sz * (s.z / 2.0 - 0.08), Vector3(-PI / 2.0, 0, 0)), 0.02, 0.012)
	if hazard_side == 1 or hazard_side == -1:
		var turn := PI / 2.0 if hazard_side > 0 else -PI / 2.0
		kit.hazard(Vector2(s.z - 0.14, minf(0.085, bed_h * 0.34)),
			base * ShipKit.at(hazard_side * (s.x / 2.0 - 0.005), bed_h * 0.5, 0, Vector3(0, turn, 0)))
	elif hazard_side == 2 or hazard_side == -2:
		var turn := 0.0 if hazard_side > 0 else PI
		kit.hazard(Vector2(s.x - 0.14, minf(0.085, bed_h * 0.34)),
			base * ShipKit.at(0, bed_h * 0.5, signf(hazard_side) * (s.z / 2.0 - 0.005), Vector3(0, turn, 0)))
	return base * ShipKit.at(0, bed_h, 0)


## A spoked industrial handwheel facing +Z of `place`.
static func valve_wheel(kit: WornKit, tint: String, radius: float, place: Transform3D) -> void:
	var rim := PackedVector3Array()
	for i in 17:
		var a := i * TAU / 16.0
		rim.append(Vector3(cos(a) * radius, sin(a) * radius, 0))
	kit.tube(tint, radius * 0.13, rim, place, false, 0.5, 0.15, 6)
	for i in 2:  # Each goes right across.
		var a := i * PI / 2.0 + 0.3
		kit.tube("iron", radius * 0.085, [Vector3(-cos(a) * radius * 0.92, -sin(a) * radius * 0.92, 0),
			Vector3(cos(a) * radius * 0.92, sin(a) * radius * 0.92, 0)], place, false, 0.45, 0.35, 6)
	kit.turned("brass", [Vector2(radius * 0.24, -0.04), Vector2(radius * 0.24, 0.025), Vector2(0, 0.032)], place, 0.42, 0.45, 10)


## Twin vertical air/fuel compressors with finned cylinders, receiver drum and gauges.
static func compressors(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.34, 1)
	var up := Vector3(-PI / 2.0, 0, 0)
	var h := block.size.y - 0.34
	# Two ribbed vertical compressor barrels.
	for sz: float in [-0.36, 0.36]:
		var cyl := top * ShipKit.at(-0.22, 0, sz, up)
		kit.turned("umber", [Vector2(0.28, 0), Vector2(0.28, 0.14), Vector2(0.24, 0.18), Vector2(0.24, 1.18),
			Vector2(0.30, 1.24), Vector2(0.30, 1.38), Vector2(0.22, 1.44), Vector2(0, 1.44)], cyl, 0.52, 0.18, 20)
		for fin in 7:
			var fy := 0.30 + fin * 0.125
			kit.turned("gun", [Vector2(0.24, fy - 0.018), Vector2(0.305, fy - 0.014), Vector2(0.305, fy + 0.014), Vector2(0.24, fy + 0.018)], cyl, 0.48, 0.3, 20)
		for b in 6:
			var a := b * TAU / 6.0
			kit.bolt(top * ShipKit.at(-0.22 + cos(a) * 0.24, 1.44, sz + sin(a) * 0.24, up), 0.016, 0.012)
		# Vertical riser pipe up to the top of the block.
		kit.tube("brass" if sz < 0 else "oxide", 0.052, [Vector3(-0.22, 1.42, sz), Vector3(-0.22, h - 0.08, sz)], top, false, 0.45, 0.35, 10)
		kit.turned("gun", [Vector2(0.085, 0), Vector2(0.085, 0.045), Vector2(0.05, 0.05)], top * ShipKit.at(-0.22, 1.44, sz, up), 0.5, 0.25, 12)
	# Horizontal pressure receiver tank on the walkway side (+X).
	var tank := top * ShipKit.at(0.34, 0.52, 0, Vector3(0, 0, 0))
	kit.turned("petrol", [Vector2(0, -0.68), Vector2(0.18, -0.64), Vector2(0.26, -0.52), Vector2(0.26, 0.52),
		Vector2(0.18, 0.64), Vector2(0, 0.68)], tank, 0.5, 0.12, 20)
	for sz: float in [-0.42, 0.42]:
		kit.block("gun", Vector3(0.46, 0.34, 0.09), top * ShipKit.at(0.34, 0.17, sz))
		kit.turned("gun", [Vector2(0.258, sz - 0.03), Vector2(0.278, sz - 0.025), Vector2(0.278, sz + 0.025), Vector2(0.258, sz + 0.03)], tank, 0.5, 0.3, 20)
	# Crossover intercooler pipe & pressure dials facing the walkway (+X).
	kit.tube("sand", 0.04, [Vector3(-0.22, 1.05, -0.36), Vector3(0.08, 1.18, -0.18), Vector3(0.34, 0.78, -0.18)], top, true, 0.5, 0.2, 8)
	kit.tube("sand", 0.04, [Vector3(-0.22, 1.05, 0.36), Vector3(0.08, 1.18, 0.18), Vector3(0.34, 0.78, 0.18)], top, true, 0.5, 0.2, 8)
	for sz: float in [-0.14, 0.14]:
		kit.dial(0.075, top * ShipKit.at(0.60, 0.58, sz, Vector3(0, PI / 2.0, 0)), 0.35 + sz * 1.4)
	valve_wheel(kit, "oxide", 0.14, top * ShipKit.at(0.54, 1.08, 0.0, Vector3(0, PI / 2.0, 0)))
	kit.tube("gun", 0.035, [Vector3(0.34, 0.76, 0), Vector3(0.34, 1.08, 0), Vector3(0.53, 1.08, 0)], top, false, 0.5, 0.25, 8)
	kit.name_plate("COMPRESSORS", top * ShipKit.at(0.60, 0.30, 0, Vector3(0, PI / 2.0, 0)), 0.72, "oxide")


## Port valve manifold bank: four flanged risers, spoked valve wheels, dials and steam relief nozzle.
static func valve_bank(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.28, 1)
	var up := Vector3(-PI / 2.0, 0, 0)
	var h := 1.82  # Leave the upper 0.54 m of ValveBank's block clear for the live rising steam plume.
	# Back frame panel and heavy horizontal manifold header.
	kit.block("gun", Vector3(0.14, h - 0.06, block.size.z - 0.12), top * ShipKit.at(-0.26, (h - 0.06) / 2.0, 0))
	kit.turned("umber", [Vector2(0, -0.58), Vector2(0.14, -0.56), Vector2(0.14, 0.56), Vector2(0, 0.58)],
		top * ShipKit.at(0.04, 0.42, 0), 0.5, 0.25, 16)
	for sz: float in [-0.46, 0.46]:
		kit.block("gun", Vector3(0.36, 0.36, 0.1), top * ShipKit.at(0.02, 0.18, sz))
	var tints: Array[String] = ["oxide", "petrol", "sand", "brass"]
	var wheel_tints: Array[String] = ["oxide", "oxide", "brass", "gun"]
	for i in 4:
		var z := lerpf(-0.46, 0.46, i / 3.0)
		kit.tube(tints[i], 0.055, [Vector3(0.04, 0.42, z), Vector3(0.04, h - 0.06, z)], top, false, 0.48, 0.28, 10)
		# Closed flanged cap on top of each riser pipe.
		kit.turned("gun", [Vector2(0.088, h - 0.08), Vector2(0.088, h - 0.04), Vector2(0, h - 0.04)],
			top * ShipKit.at(0.04, 0, z, up), 0.5, 0.28, 12)
		for fy: float in [0.66, 1.48]:
			kit.turned("gun", [Vector2(0.088, fy - 0.022), Vector2(0.088, fy + 0.022), Vector2(0.05, fy + 0.025)],
				top * ShipKit.at(0.04, 0, z, up), 0.5, 0.28, 12)
		var wy := 0.94 + (i % 2) * 0.24
		kit.tube("brass", 0.03, [Vector3(0.04, wy, z), Vector3(0.24, wy, z)], top, false, 0.42, 0.45, 8)
		valve_wheel(kit, wheel_tints[i], 0.135, top * ShipKit.at(0.26, wy, z, Vector3(0, PI / 2.0, 0)))
		kit.dial(0.062, top * ShipKit.at(0.14, 1.58, z, Vector3(0, PI / 2.0, 0)), 0.2 + i * 0.22)
	# Steam relief elbow nozzle on riser 2 (where the live steam plume vents!).
	kit.tube("brass", 0.034, [Vector3(0.04, 1.38, -0.15), Vector3(0.22, 1.42, -0.15), Vector3(0.25, 1.58, -0.15)], top, true, 0.4, 0.45, 8)
	kit.name_plate("STEAM MANIFOLD", top * ShipKit.at(0.21, 0.42, 0, Vector3(0, PI / 2.0, 0)), 0.86, "oxide")


## Compact octagonal oil/gas separator drum sitting on a pit-curb corner.
static func separator_drum(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.26, -1)
	var up := Vector3(-PI / 2.0, 0, 0)
	var h := block.size.y - 0.26
	var r := minf(block.size.x, block.size.z) * 0.38
	kit.turned("sand", [Vector2(r * 0.82, 0), Vector2(r, 0.08), Vector2(r, h - 0.22),
		Vector2(r * 0.82, h - 0.08), Vector2(r * 0.42, h - 0.03), Vector2(0, h - 0.03)], top * ShipKit.at(0, 0, 0, up), 0.52, 0.16, 20)
	for fy: float in [0.22, 0.62, 0.98]:
		kit.turned("gun", [Vector2(r - 0.005, fy - 0.025), Vector2(r + 0.025, fy - 0.02), Vector2(r + 0.025, fy + 0.02), Vector2(r - 0.005, fy + 0.025)],
			top * ShipKit.at(0, 0, 0, up), 0.48, 0.3, 20)
	# Sight glass & valve on the walkway side (-X).
	kit.block("gun", Vector3(0.06, 0.48, 0.12), top * ShipKit.at(-r - 0.01, 0.62, 0))
	kit.lamp("amber", Vector3(0.025, 0.34, 0.045), top * ShipKit.at(-r - 0.035, 0.62, 0), 0.28)
	valve_wheel(kit, "oxide", 0.11, top * ShipKit.at(0, 0.56, -r - 0.06, Vector3(0, PI, 0)))
	kit.dial(0.065, top * ShipKit.at(0, 0.88, -r - 0.03, Vector3(0, PI, 0)), 0.62)


## Aft-port fuel transfer pump skid (its slow-turning pulley rotor is animated separately).
static func pump_skid(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.34, 1)
	var up := Vector3(-PI / 2.0, 0, 0)
	# Cast volute pump housing & motor block.
	kit.block("petrol", Vector3(0.54, 0.48, 0.66), top * ShipKit.at(-0.08, 0.24, 0.22))
	for fin in 5:
		kit.block("gun", Vector3(0.58, 0.028, 0.62), top * ShipKit.at(-0.08, 0.08 + fin * 0.09, 0.22))
	kit.turned("umber", [Vector2(0.24, 0), Vector2(0.28, 0.06), Vector2(0.28, 0.42), Vector2(0.22, 0.48), Vector2(0, 0.48)],
		top * ShipKit.at(0.06, 0, -0.34, up), 0.5, 0.25, 18)
	# Protective guard bars around the turning vertical shaft at (0.06, 0.48..1.25, -0.34).
	for i in 4:
		var a := i * PI / 2.0 + PI / 4.0
		var ox := 0.06 + cos(a) * 0.26
		var oz := -0.34 + sin(a) * 0.26
		kit.tube("iron", 0.016, [Vector3(ox, 0.45, oz), Vector3(ox, 1.24, oz)], top, false, 0.42, 0.45, 6)
	kit.turned("gun", [Vector2(0.27, 1.22), Vector2(0.27, 1.28), Vector2(0.1, 1.28), Vector2(0, 1.28)], top * ShipKit.at(0.06, 0, -0.34, up), 0.5, 0.3, 16)
	# Suction and discharge pipes with flanges.
	kit.tube("oxide", 0.065, [Vector3(-0.08, 0.48, 0.22), Vector3(-0.08, 1.15, 0.22), Vector3(-0.38, 1.15, 0.22)], top, true, 0.5, 0.2, 10)
	kit.tube("brass", 0.055, [Vector3(0.18, 0.28, 0.22), Vector3(0.32, 0.28, 0.22), Vector3(0.32, 0.02, 0.22)], top, true, 0.42, 0.45, 10)
	kit.dial(0.072, top * ShipKit.at(0.20, 0.34, 0.22, Vector3(0, PI / 2.0, 0)), 0.72)
	kit.name_plate("FUEL PUMP", top * ShipKit.at(0.21, 0.14, 0.22, Vector3(0, PI / 2.0, 0)), 0.56, "petrol")


## Fore-starboard condenser & finned heat exchanger bank feeding the recycler's intake wall.
static func condenser_bank(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.34, -1)
	# Horizontal finned heat-exchanger drum along Z.
	var drum := top * ShipKit.at(0.06, 0.58, 0)
	kit.turned("umber", [Vector2(0, -0.58), Vector2(0.26, -0.53), Vector2(0.34, -0.44), Vector2(0.34, 0.44),
		Vector2(0.26, 0.53), Vector2(0, 0.58)], drum, 0.52, 0.2, 22)
	for i in 9:
		var z := lerpf(-0.38, 0.38, i / 8.0)
		kit.turned("brass" if i % 2 == 0 else "gun", [Vector2(0.335, z - 0.015), Vector2(0.39, z - 0.01), Vector2(0.39, z + 0.01), Vector2(0.335, z + 0.015)], drum, 0.45, 0.4, 22)
	for sz: float in [-0.32, 0.32]:
		kit.block("gun", Vector3(0.54, 0.36, 0.1), top * ShipKit.at(0.06, 0.18, sz))
	# Upper twin expansion header drums & risers up into the starboard scrubber ducts.
	for sx: float in [-0.16, 0.22]:
		kit.turned("olive", [Vector2(0, -0.48), Vector2(0.14, -0.44), Vector2(0.14, 0.44), Vector2(0, 0.48)],
			top * ShipKit.at(sx, 1.24, 0), 0.5, 0.15, 16)
		kit.tube("sand", 0.048, [Vector3(sx, 0.92, -0.26), Vector3(sx, 1.24, -0.26)], top, false, 0.5, 0.2, 8)
		kit.tube("sand", 0.048, [Vector3(sx, 0.92, 0.26), Vector3(sx, 1.24, 0.26)], top, false, 0.5, 0.2, 8)
		kit.tube("petrol", 0.055, [Vector3(sx, 1.36, 0.2), Vector3(sx, 1.72, 0.2), Vector3(0.46, 1.72, 0.2)], top, true, 0.5, 0.2, 10)
	kit.dial(0.078, top * ShipKit.at(-0.34, 0.62, -0.18, Vector3(0, -PI / 2.0, 0)), 0.48)
	kit.dial(0.078, top * ShipKit.at(-0.34, 0.62, 0.18, Vector3(0, -PI / 2.0, 0)), 0.78)
	valve_wheel(kit, "oxide", 0.13, top * ShipKit.at(-0.34, 1.18, 0.0, Vector3(0, -PI / 2.0, 0)))
	kit.name_plate("CONDENSER", top * ShipKit.at(-0.32, 0.28, 0, Vector3(0, -PI / 2.0, 0)), 0.66, "petrol")


## Floor-to-bridge pit-curb pipe header / valve tree stanchion: catches the overhead pipe bridge
## in a bolted upper manifold box so zero pipes end in mid-air.
static func pipe_stanchion(kit: WornKit, block: GrayBlock, title: String, face_x: float) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.24, int(signf(face_x)))
	var h := block.size.y - 0.24
	var up := Vector3(-PI / 2.0, 0, 0)
	var turn := PI / 2.0 if face_x > 0.0 else -PI / 2.0
	# Bolted top collector box receiving the overhead pipe bridge cleanly at y ~ 2.48.
	kit.block("gun", Vector3(block.size.x - 0.06, 0.42, block.size.z - 0.08), top * ShipKit.at(0, h - 0.22, 0))
	kit.block("umber", Vector3(block.size.x - 0.14, 0.12, block.size.z - 0.14), top * ShipKit.at(0, 1.24, 0))
	for sz: float in [-0.18, 0.18]:
		var tint := "petrol" if sz < 0 else "oxide"
		kit.tube(tint, 0.072, [Vector3(0, 0, sz), Vector3(0, h - 0.36, sz)], top, false, 0.48, 0.25, 12)
		for fy: float in [0.28, 0.78, 1.48, 1.94]:
			kit.turned("gun", [Vector2(0.105, fy - 0.022), Vector2(0.105, fy + 0.022), Vector2(0.068, fy + 0.025)],
				top * ShipKit.at(0, 0, sz, up), 0.5, 0.28, 12)
		valve_wheel(kit, "brass" if sz < 0 else "oxide", 0.12, top * ShipKit.at(face_x * 0.18, 0.58 + sz * 0.4, sz, Vector3(0, turn, 0)))
	kit.dial(0.072, top * ShipKit.at(face_x * 0.22, 1.24, 0, Vector3(0, turn, 0)), 0.55)
	kit.name_plate(title, top * ShipKit.at(face_x * (block.size.x / 2.0 - 0.04), 0.14, 0, Vector3(0, turn, 0)), 0.48, "gun")


## Aft-starboard main generator / alternator skid (its slow-turning flywheel is animated separately).
static func generator_skid(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.36, -1)
	# Ribbed cylindrical alternator stator body along Z (centered aft of the flywheel cage).
	var drum := top * ShipKit.at(0.04, 0.58, 0.22)
	kit.turned("oxide", [Vector2(0, -0.58), Vector2(0.32, -0.54), Vector2(0.42, -0.44), Vector2(0.42, 0.44),
		Vector2(0.32, 0.54), Vector2(0, 0.58)], drum, 0.52, 0.18, 24)
	for i in 6:
		var z := lerpf(-0.34, 0.34, i / 5.0)
		kit.turned("gun", [Vector2(0.415, z - 0.024), Vector2(0.46, z - 0.02), Vector2(0.46, z + 0.02), Vector2(0.415, z + 0.024)], drum, 0.48, 0.32, 24)
	# Recessed brass field-winding window on the walkway side (-X).
	kit.block("soot", Vector3(0.06, 0.24, 0.54), top * ShipKit.at(-0.38, 0.58, 0.22), 0.8)
	for k in 5:
		kit.block("brass", Vector3(0.05, 0.18, 0.05), top * ShipKit.at(-0.39, 0.58, -0.02 + k * 0.12), 0.4, 0.48)
	# Heavy stator saddles & top junction box with armored power cables.
	for sz: float in [-0.14, 0.58]:
		kit.block("gun", Vector3(0.76, 0.32, 0.14), top * ShipKit.at(0.04, 0.16, sz))
	kit.block("gun", Vector3(0.44, 0.28, 0.46), top * ShipKit.at(0.08, 1.12, 0.26))
	kit.lamp("working", Vector3(0.04, 0.04, 0.02), top * ShipKit.at(-0.15, 1.18, 0.14, Vector3(0, -PI / 2.0, 0)), 0.45)
	kit.lamp("amber", Vector3(0.04, 0.04, 0.02), top * ShipKit.at(-0.15, 1.18, 0.26, Vector3(0, -PI / 2.0, 0)), 0.45)
	for i in 3:
		var z := 0.12 + i * 0.13
		kit.tube("rubber", 0.028, [Vector3(0.28, 1.12, z), Vector3(0.46, 0.96, z), Vector3(0.48, 0.04, z)], top, true, 0.7, 0.0, 6)
	# Open bolted safety hoop frame around the fore flywheel end (z = -0.36..-0.78).
	kit.block("gun", Vector3(0.26, 0.58, 0.12), top * ShipKit.at(0.04, 0.29, -0.78))
	for sx: float in [-0.42, 0.42]:
		kit.tube("iron", 0.02, [Vector3(0.04 + sx, 0.04, -0.78), Vector3(0.04 + sx, 0.98, -0.78),
			Vector3(0.04 + sx, 0.98, -0.32)], top, false, 0.42, 0.45, 6)
	kit.tube("iron", 0.02, [Vector3(-0.38, 0.98, -0.78), Vector3(0.46, 0.98, -0.78)], top, false, 0.42, 0.45, 6)
	kit.dial(0.08, top * ShipKit.at(-0.16, 1.12, 0.38, Vector3(0, -PI / 2.0, 0)), 0.65)
	kit.name_plate("GENERATOR", top * ShipKit.at(-0.38, 0.24, 0.36, Vector3(0, -PI / 2.0, 0)), 0.72, "oxide")


## Replaces the weird lockers on the starboard wall behind/beside the Oxygen Recycler:
## vertical scrubber ribs, pleated filter bays, air-pipe manifold header and gauges (<= 0.11 m deep).
static func scrubber_wall(kit: WornKit, on: ShipKit.Wall, with_label := true) -> void:
	WornRoom.backing(kit, on)
	V2Panels.sheet(kit, on, Rect2(0, 0, on.length, V2Panels.KICK), "gun", 0.042)
	var top_h := on.height
	var body := Rect2(0, V2Panels.KICK, on.length, top_h - V2Panels.KICK)
	V2Panels.sheets(kit, on, body, "umber")
	# Vertical dark scrubber heat-sink ribs across the middle band.
	var rib_count := maxi(5, roundi((on.length - 0.26) / 0.19))
	for i in rib_count:
		var x := 0.13 + (i + 0.5) * (on.length - 0.26) / rib_count
		var rib_h := body.size.y - 0.58
		kit.plate("gun" if i % 2 == 0 else "alloy", Vector2(0.075, rib_h), on.at(x, body.position.y + 0.26 + rib_h / 2.0, 0.036), 0.06)
	# Horizontal upper & lower air-manifold collector headers with bolts and flanged ducts.
	for hy: float in [body.position.y + 0.13, body.end.y - 0.16]:
		kit.plate("petrol", Vector2(on.length - 0.08, 0.18), on.at(on.length / 2.0, hy, 0.036), 0.064)
		kit.bolts(on.at(on.length / 2.0, hy, 0.10), Vector2(on.length - 0.14, 0.16), 0.035, 0.01)
	# Two vertical flanged air-feed ducts on the edges feeding the manifold.
	for side: float in [0.18, on.length - 0.18]:
		kit.duct([on.at(side, body.position.y + 0.12, 0.068).origin, on.at(side, body.end.y - 0.12, 0.068).origin], 0.042, "sand")
	# Recessed filter intake grille & pressure dials in the center-upper span.
	if on.length > 1.4:
		kit.vent("ash", Vector2(minf(1.1, on.length * 0.45), 0.42), on.at(on.length * 0.5, body.end.y - 0.52, 0.038))
		for k in 2:
			kit.dial(0.068, on.at(on.length * (0.28 if k == 0 else 0.72), body.end.y - 0.52, 0.042), 0.4 + k * 0.35)
	if with_label:
		kit.name_plate("AIR SCRUBBER", on.at(on.length * 0.5, body.position.y + 0.13, 0.101), minf(1.0, on.length * 0.55), "petrol")


## Low waist-high coolant valve chest on the fore-starboard pit curb: narrows the floor lane
## beside CondenserBank while leaving the sightline from the main door to the Oxygen Recycler wide open!
static func low_coolant_header(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.24, 1)
	var up := Vector3(-PI / 2.0, 0, 0)
	kit.block("gun", Vector3(block.size.x - 0.08, 0.22, block.size.z - 0.08), top * ShipKit.at(0, 0.54, 0))
	for sz: float in [-0.19, 0.19]:
		kit.tube("petrol" if sz < 0 else "oxide", 0.072, [Vector3(0, 0, sz), Vector3(0, 0.54, sz)], top, false, 0.48, 0.25, 12)
		kit.turned("gun", [Vector2(0.105, 0.22), Vector2(0.105, 0.26), Vector2(0.068, 0.27)], top * ShipKit.at(0, 0, sz, up), 0.5, 0.28, 12)
		valve_wheel(kit, "brass" if sz < 0 else "oxide", 0.125, top * ShipKit.at(0.20, 0.36, sz, Vector3(0, PI / 2.0, 0)))
		# Top pressure cap + dial facing up/sideways.
		kit.turned("brass", [Vector2(0.08, 0.64), Vector2(0.08, 0.72), Vector2(0.04, 0.76), Vector2(0, 0.76)], top * ShipKit.at(0, 0, sz, up), 0.42, 0.45, 12)
	kit.dial(0.07, top * ShipKit.at(0.25, 0.54, 0, Vector3(0, PI / 2.0, 0)), 0.55)
	kit.name_plate("COOLANT", top * ShipKit.at(0.25, 0.12, 0, Vector3(0, PI / 2.0, 0)), 0.52, "petrol")


## Mid-stern fuel pressure injector pedestal between Bay 1 and the central aisle.
static func stern_injector(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.28, -2)
	var up := Vector3(-PI / 2.0, 0, 0)
	var h := block.size.y - 0.28
	kit.turned("petrol", [Vector2(0.28, 0), Vector2(0.30, 0.08), Vector2(0.28, 0.88),
		Vector2(0.32, 0.94), Vector2(0.32, 1.06), Vector2(0.22, 1.14), Vector2(0, 1.14)], top * ShipKit.at(0, 0, 0, up), 0.5, 0.2, 20)
	for fy: float in [0.26, 0.56, 0.82]:
		kit.turned("gun", [Vector2(0.275, fy - 0.022), Vector2(0.315, fy - 0.018), Vector2(0.315, fy + 0.018), Vector2(0.275, fy + 0.022)],
			top * ShipKit.at(0, 0, 0, up), 0.46, 0.34, 20)
	for sx: float in [-0.24, 0.24]:
		kit.tube("brass", 0.036, [Vector3(sx, 0.06, -0.18), Vector3(sx, 0.96, -0.18), Vector3(sx * 0.5, 1.08, -0.05)], top, true, 0.42, 0.45, 8)
	valve_wheel(kit, "oxide", 0.14, top * ShipKit.at(0, 0.62, -0.32, Vector3(0, PI, 0)))
	kit.dial(0.075, top * ShipKit.at(0.30, 0.72, 0, Vector3(0, PI / 2.0, 0)), 0.68)
	kit.lamp("amber", Vector3(0.05, 0.05, 0.02), top * ShipKit.at(0, 0.96, -0.305, Vector3(0, PI, 0)), 0.4)
	kit.name_plate("INJECTOR", top * ShipKit.at(0, -0.14, -block.size.z / 2.0 - 0.004, Vector3(0, PI, 0)), 0.56, "oxide")
	if h > 1.16:
		kit.turned("brass", [Vector2(0.08, 1.12), Vector2(0.08, 1.18), Vector2(0, 1.19)], top * ShipKit.at(0, 0, 0, up), 0.42, 0.45, 12)


## Mid-stern oil/gas aftercooler drum between Bay 2 and the central aisle.
static func stern_cooler(kit: WornKit, block: GrayBlock) -> void:
	block.drawn = false
	var top := _bed(kit, block, 0.28, -2)
	var up := Vector3(-PI / 2.0, 0, 0)
	# Twin side-by-side finned vertical heat-exchanger cylinders + cross header.
	for sx: float in [-0.16, 0.16]:
		var cyl := top * ShipKit.at(sx, 0, 0.04, up)
		kit.turned("umber", [Vector2(0.14, 0), Vector2(0.15, 0.06), Vector2(0.15, 0.94),
			Vector2(0.11, 1.04), Vector2(0, 1.06)], cyl, 0.52, 0.2, 16)
		for fin in 6:
			var fy := 0.18 + fin * 0.13
			kit.turned("brass" if fin % 2 == 0 else "gun", [Vector2(0.145, fy - 0.014), Vector2(0.175, fy - 0.01),
				Vector2(0.175, fy + 0.01), Vector2(0.145, fy + 0.014)], cyl, 0.44, 0.4, 16)
	kit.block("gun", Vector3(0.58, 0.14, 0.28), top * ShipKit.at(0, 0.98, 0.04))
	valve_wheel(kit, "brass", 0.13, top * ShipKit.at(-0.33, 0.58, 0.04, Vector3(0, -PI / 2.0, 0)))
	kit.dial(0.072, top * ShipKit.at(0, 0.72, -0.24, Vector3(0, PI, 0)), 0.42)
	kit.name_plate("AFTERCOOLER", top * ShipKit.at(0, -0.14, -block.size.z / 2.0 - 0.004, Vector3(0, PI, 0)), 0.62, "petrol")


## Fat overhead pipe slung low across a walkway (bottom y ~ 1.98 m — just over eye height so
## you visibly duck under it while walking cleanly through without snagging). If `turn_up_side`
## is +1 or -1, that end elbows cleanly up to the top of `block` into the catwalk/deck underside.
static func low_duck_pipe(kit: WornKit, block: GrayBlock, tint := "oxide", turn_up_side := 0) -> void:
	block.drawn = false
	var s := block.size
	var hx := s.x / 2.0 - 0.02
	var on := block.transform
	var pipe_y := -s.y / 2.0 + 0.12 if turn_up_side != 0 else 0.0
	var top_y := s.y / 2.0 - 0.02
	# Bolted wall flange box on the straight end (or both ends when horizontal).
	for sx: float in [-1.0, 1.0]:
		if int(sx) == turn_up_side:
			kit.block("gun", Vector3(0.24, 0.10, s.z - 0.04), on * ShipKit.at(sx * (hx - 0.14), top_y - 0.04, 0))
		else:
			kit.block("gun", Vector3(0.12, 0.22, s.z - 0.04), on * ShipKit.at(sx * (hx - 0.05), pipe_y, 0))
	var x0 := -hx + (0.14 if turn_up_side == -1 else 0.04)
	var x1 := hx - (0.14 if turn_up_side == 1 else 0.04)
	var pts := PackedVector3Array()
	var bpts := PackedVector3Array()
	if turn_up_side == 1:
		pts = PackedVector3Array([Vector3(x0, pipe_y, 0.0), Vector3(x1 - 0.36, pipe_y, 0.0), Vector3(x1 - 0.10, pipe_y + 0.04, 0.0), Vector3(x1, pipe_y + 0.28, 0.0), Vector3(x1, top_y, 0.0)])
		bpts = PackedVector3Array([Vector3(x0, pipe_y + 0.06, -0.11), Vector3(x1 - 0.36, pipe_y + 0.06, -0.11), Vector3(x1 - 0.10, pipe_y + 0.10, -0.11), Vector3(x1, pipe_y + 0.34, -0.11), Vector3(x1, top_y, -0.11)])
	elif turn_up_side == -1:
		pts = PackedVector3Array([Vector3(x0, top_y, 0.0), Vector3(x0, pipe_y + 0.28, 0.0), Vector3(x0 + 0.10, pipe_y + 0.04, 0.0), Vector3(x0 + 0.36, pipe_y, 0.0), Vector3(x1, pipe_y, 0.0)])
		bpts = PackedVector3Array([Vector3(x0, top_y, -0.11), Vector3(x0, pipe_y + 0.34, -0.11), Vector3(x0 + 0.10, pipe_y + 0.10, -0.11), Vector3(x0 + 0.36, pipe_y + 0.06, -0.11), Vector3(x1, pipe_y + 0.06, -0.11)])
	else:
		pts = PackedVector3Array([Vector3(x0, pipe_y, 0.0), Vector3(x1, pipe_y, 0.0)])
		bpts = PackedVector3Array([Vector3(x0, pipe_y + 0.06, -0.11), Vector3(x1, pipe_y + 0.06, -0.11)])
	kit.tube(tint, 0.088, pts, on, false, 0.48, 0.28, 16)
	kit.tube("brass", 0.036, bpts, on, false, 0.42, 0.45, 10)
	for fx: float in [lerpf(x0, x1, 0.22), lerpf(x0, x1, 0.5), lerpf(x0, x1, 0.72)]:
		kit.tube("gun", 0.112, [Vector3(fx - 0.026, pipe_y, 0), Vector3(fx + 0.026, pipe_y, 0)], on, false, 0.52, 0.22, 16)
	kit.hazard(Vector2(minf(1.3, s.x * 0.42), 0.065), on * ShipKit.at(lerpf(x0, x1, 0.48), pipe_y - 0.02, -0.095, Vector3(0, PI, 0)))
	kit.hazard(Vector2(minf(1.3, s.x * 0.42), 0.065), on * ShipKit.at(lerpf(x0, x1, 0.48), pipe_y - 0.02, 0.095))


## Chunky beveled floor pipe crossing (0.072 m tall — player steps right over without jumping).
static func step_over_duct(kit: WornKit, a: Vector3, b: Vector3) -> void:
	var long := a.distance_to(b)
	var mid := (a + b) / 2.0
	var dir := a.direction_to(b)
	var side := Vector3.UP.cross(dir).normalized()
	var place := Transform3D(Basis(side, Vector3.UP, dir), mid)
	for sx: float in [-0.07, 0.07]:
		kit.tube("brass" if sx < 0 else "oxide", 0.036, [Vector3(sx, 0.036, -long / 2.0), Vector3(sx, 0.036, long / 2.0)], place, false, 0.45, 0.35, 10)
	var hood := PackedVector2Array([Vector2(-0.22, -0.01), Vector2(-0.11, 0.072), Vector2(0.11, 0.072), Vector2(0.22, -0.01)])
	kit.prism("gun", hood, long - 0.06, place)
	kit.hazard(Vector2(long - 0.14, 0.055), place * ShipKit.at(0, 0.073, 0, Vector3(-PI / 2.0, PI / 2.0, 0)))
