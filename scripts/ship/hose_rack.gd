class_name HoseRack
extends Node3D
## The rack on the stern side of the gas tank, with a reel for each thruster's
## hose. A hose that's plugged in runs along the floor to its port: pink while
## gas flows, dull when it doesn't. EngineView tells it what to show, and FuelHose
## draws the end of a hose and the line to one in someone's hand. Hoses don't
## collide.

const REELS := 4
const HOSE_RADIUS := 0.052

var _shown: Node3D


## Where reel `i` (from 0) lets its hose out.
static func reel(i: int) -> Vector3:
	return Vector3(-0.63 + i * 0.42, 0.72, 0.17)


## One per reel: {"in": false, "coiled": on the reel} or {"in": true, "to": the port,
## in this node's space, "live": gas is flowing}.
func show_hoses(hoses: Array[Dictionary]) -> void:
	if _shown:
		_shown.free()
	var kit := ShipKit.new()
	kit.block("dark", Vector3(1.95, 0.62, 0.24), ShipKit.at(0, 0.66, 0))
	kit.block("grip", Vector3(2.05, 0.08, 0.34), ShipKit.at(0, 1.02, 0), 0.02)
	kit.solid(Vector3(2.05, 1.06, 0.34), ShipKit.at(0, 0.53, 0))
	for i in REELS:
		var from := reel(i)
		var hose := hoses[i]
		kit.cylinder("steel", 0.1, 0.14, _facing(from + Vector3(0, 0, -0.02)))
		if not hose.in:
			if hose.coiled:
				kit.torus("hose", 0.13, 0.036, _facing(from + Vector3(0, 0, 0.08)), ShipKit.MATTE)
				kit.torus("hose", 0.075, 0.03, _facing(from + Vector3(0, 0, 0.1)), ShipKit.MATTE)
			continue
		kit.tube("fuel" if hose.live else "hose", HOSE_RADIUS, _path(from + Vector3(0, 0, 0.05), hose.to + Vector3(0, 0, -0.12)),
			Transform3D.IDENTITY, ShipKit.MATTE)
		for end: Vector3 in [from + Vector3(0, 0, 0.06), hose.to + Vector3(0, 0, -0.07)]:
			kit.cylinder("steel", 0.085, 0.13, _facing(end))
	_shown = kit.build("Shown")
	_shown.add_child(ShipKit.lettering("Hoses", ShipKit.at(0, 0.46, 0.126), Vector2(0.8, 0.17), "pale"))
	add_child(_shown)


static func _facing(at: Vector3) -> Transform3D:
	return ShipKit.at(at.x, at.y, at.z, Vector3(PI / 2.0, 0, 0))


## Down from the reel, along the floor and up into the port from the bow side.
static func _path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var to_lower := b.z < 0.95
	return [a, a + Vector3(0, -0.12, 0.22),
		Vector3(lerpf(a.x, b.x, 0.25), 0.07, maxf(a.z, 0.35) + 0.25),
		Vector3((a.x + b.x) / 2.0, 0.07, (a.z + b.z) / 2.0),
		Vector3(lerpf(a.x, b.x, 0.78), 0.12, lerpf(a.z, b.z, 0.8) - (0.25 if to_lower else 0.1)),
		b + Vector3(0, -0.25, -0.22), b]
