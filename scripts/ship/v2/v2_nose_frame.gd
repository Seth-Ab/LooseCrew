extends RefCounted
## The heavy ribs of the glass nose: one beam along every edge between panes, the same from
## inside and out. Its inner part is on the rooms' layer and lit as the bridge is, its outer
## part is the hull's and in its paint, and they meet just past the glass. Gaskets along the
## beams hold the panes, and a bolted boss covers every place where beams meet.

## Where the inner part ends and the outer one starts, out from the glass.
const MEET := 0.055
## How far into the room and out from the glass the beam reaches, and how wide it is.
const IN := 0.095
const OUT := 0.14
const WIDE := 0.21
## The outer part is narrower, so that the inner one hides it from the pilots.
const OUTER_WIDE := 0.15
const BOSS := 0.27
## The middle of the nose, which the beams face.
const INSIDE := Vector3(0, 4.6, -23.0)


## The beams, as {"place", "long", "step"}: Y along the beam and Z out of the nose, its middle
## at the glass, and a little more width each, so that no two faces end up in one plane.
static func beams() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for edge: Array in V2Room.nose_edges():
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		var y := a.direction_to(b)
		var way := (a + b) / 2.0 - INSIDE
		way = (way - y * way.dot(y)).normalized()
		out.append({"place": Transform3D(Basis(y.cross(way), y, way), (a + b) / 2.0), "long": a.distance_to(b), "step": 0.003 * (out.size() % 5)})
	return out


## Where beams meet, with the way out of the nose there.
static func joints() -> Array[Transform3D]:
	var seen := {}
	var out: Array[Transform3D] = []
	for edge: Array in V2Room.nose_edges():
		for at: Vector3 in edge:
			if seen.has(at.snappedf(0.01)):
				continue
			seen[at.snappedf(0.01)] = true
			var way := (at - INSIDE).normalized()
			out.append(Transform3D(Basis(Quaternion(Vector3.BACK, way)), at))
	return out


## The part on the bridge's side, with the gaskets.
static func inner() -> MeshInstance3D:
	var kit := WornKit.new(227)
	kit.wear = 0.9
	kit.handles = false
	for beam: Dictionary in beams():
		var place: Transform3D = beam.place
		var long: float = beam.long
		var step: float = beam.step
		kit.block("gun", Vector3(WIDE + step, long, IN + MEET + step), place * ShipKit.at(0, 0, (MEET - IN - step) / 2.0), 0.55, 0.35)
		kit.block("rubber", Vector3(WIDE + 0.07 + step, long - 0.02, 0.026 + step), place * ShipKit.at(0, 0, 0.004), 0.8)
		kit.block("iron", Vector3(0.055, long - 0.26, 0.012), place * ShipKit.at(0, 0, -IN - step - 0.004), 0.5, 0.4)
		var count := int((long - 0.3) / 0.36)
		for i in count:
			var along := (i + 0.5) / count - 0.5
			kit.bolt(place * ShipKit.at(0.066, along * (long - 0.3), -IN - step, Vector3(PI, 0, 0)), 0.014, 0.01)
	for joint in joints():
		kit.prism("gun", WornKit.octagon(Vector2(BOSS, BOSS), 0.08), 0.075, joint * ShipKit.at(0, 0, -IN - 0.0125))
		for k in 4:
			var turn := k * PI / 2.0 + PI / 4.0
			kit.bolt(joint * ShipKit.at(cos(turn) * 0.082, sin(turn) * 0.082, -IN - 0.05, Vector3(PI, 0, 0)), 0.016, 0.011)
	var out := kit.build("NoseRibs")
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
