class_name HoseRackV2
extends HoseRack
## The hose rack of the Jerry-Rig v2: the same reels, box and hoses in worn paint. The hoses are
## a mesh of their own, "Hoses", which is soft: nobody bumps into them.

var _soft: MeshInstance3D


func show_hoses(hoses: Array[Dictionary]) -> void:
	if _shown:
		_shown.free()
	if _soft:
		_soft.free()
	var kit := WornKit.new(81)
	kit.tidy()
	for x: float in [-0.9, 0.9]:
		kit.block("gun", Vector3(0.1, 0.98, 0.22), ShipKit.at(x, 0.49, 0))
		kit.block("gun", Vector3(0.22, 0.03, 0.32), ShipKit.at(x, 0.015, 0))
	kit.block("petrol", Vector3(1.7, 0.6, 0.2), ShipKit.at(0, 0.66, 0))
	kit.block("gun", Vector3(1.95, 0.05, 0.3), ShipKit.at(0, 0.985, 0))
	kit.block("gun", Vector3(1.7, 0.05, 0.14), ShipKit.at(0, 0.2, 0))
	kit.solid(Vector3(2.05, 1.06, 0.34), ShipKit.at(0, 0.53, 0))
	kit.name_plate("HOSES", ShipKit.at(0, 0.47, 0.101), 0.6)
	var soft := WornKit.new(82)
	soft.tidy()
	for i in REELS:
		var from := reel(i)
		var hose := hoses[i]
		kit.turned("bare", [Vector2(0.15, -0.07), Vector2(0.15, -0.055), Vector2(0.06, -0.05), Vector2(0.06, -0.02), Vector2(0, -0.02)],
			ShipKit.at(from.x, from.y, from.z), 0.45, 0.4, 24)
		kit.stencil(str(i + 1), ShipKit.at(from.x, 0.93, 0.101), 0.07)
		if not hose.in:
			if hose.coiled:
				for ring: Array in [[0.13, -0.02], [0.08, -0.005]]:
					var loop := PackedVector3Array()
					for k in 17:
						var at := Vector2.from_angle(k * TAU / 16.0) * float(ring[0])
						loop.append(from + Vector3(at.x, at.y, ring[1]))
					soft.tube("rubber", 0.028, loop)
			continue
		soft.tube("vinyl" if hose.live else "rubber", HOSE_RADIUS, _v2_path(from + Vector3(0, 0, -0.02), hose.to + Vector3(0, 0, -0.12)))
		for end: Vector3 in [from + Vector3(0, 0, -0.01), hose.to + Vector3(0, 0, -0.07)]:
			soft.turned("bare", [Vector2(0.066, -0.06), Vector2(0.078, -0.05), Vector2(0.078, 0.05), Vector2(0.066, 0.06)],
				ShipKit.at(end.x, end.y, end.z), 0.45, 0.4, 16)
	_shown = kit.build("Shown")
	add_child(_shown)
	_soft = soft.build("Hoses")
	_soft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_soft)


## Follows the multi-level stern floor: stays low on the y = 0 hose deck for the lower drives,
## and rises cleanly up the central ramp onto the +0.24 m stern drive platform for the upper ports.
static func _v2_path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var to_upper := b.z > 2.2
	if to_upper:
		var deck_h := V2Layout.ENGINE_STERN_Y + 0.065
		return [a, a + Vector3(0, -0.14, 0.24),
			Vector3(lerpf(a.x, b.x, 0.30), 0.065, maxf(a.z, 0.38) + 0.50),
			Vector3(lerpf(a.x, b.x, 0.62), deck_h, 1.85),
			Vector3(lerpf(a.x, b.x, 0.85), deck_h + 0.05, lerpf(a.z, b.z, 0.85)),
			b + Vector3(0, -0.24, -0.22), b]
	return _path(a, b)
