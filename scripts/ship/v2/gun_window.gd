@tool
extends "res://scripts/ship/v2/v2_side_window.gd"
## The sky in a gun blister of the Jerry-Rig v2: the same stars as in the mess hall's side
## windows, on the glass that V2Room makes solid round the gunner. The node is turned so that
## its -Z looks out of that side of the ship.

## The ends of the glass pieces: how far from the ship's middle, and how wide as a share of
## the opening. V2Room.BLISTER_STEPS after the first one, which is wall.
const GLASS_FROM := 1
## The sky is this far into the glass, so the struts in front of it never touch it.
const INTO := 0.01


func _panes() -> Array[PackedVector3Array]:
	var side := signf(V2Layout.outline((get_parent() as V2Room).room)[0].x)
	var rings := blister_rings(side, -INTO)
	var centre := Vector3(side * 9.0, V2Layout.data.blister.y, V2Layout.data.blister.z)
	var quads: Array[PackedVector3Array] = []
	for step in range(GLASS_FROM, rings.size() - 1):
		for i in rings[step].size():
			var j := (i + 1) % rings[step].size()
			quads.append(PackedVector3Array([rings[step][i], rings[step][j], rings[step + 1][j], rings[step + 1][i]]))
	var cap: PackedVector3Array = rings[-1]
	for i in cap.size():
		var middle := Vector3(cap[0].x, centre.y, centre.z)
		quads.append(PackedVector3Array([middle, cap[i], cap[(i + 1) % cap.size()]]))
	var out: Array[PackedVector3Array] = []
	var back := transform.affine_inverse()
	for quad in quads:
		for n in range(1, quad.size() - 1):
			var corners := PackedVector3Array([quad[0], quad[n], quad[n + 1]])
			# Counterclockwise as seen from inside the blister.
			var faces := (corners[1] - corners[0]).cross(corners[2] - corners[0])
			if faces.length() < 0.00001:
				continue
			if faces.dot(centre - corners[0]) < 0.0:
				corners = PackedVector3Array([quad[0], quad[n + 1], quad[n]])
			out.append(back * corners)
	return out


## The inside of the blister as V2Room builds it: a ring of points at each step, from the wall
## out, `inset` closer to the middle (further, below 0).
static func blister_rings(side: float, inset := 0.0) -> Array[PackedVector3Array]:
	var blister: Dictionary = V2Layout.data.blister
	var radius: float = blister.opening / 2.0
	var middle := Vector2(blister.z, blister.y)
	var opening := opening_points()
	var wall := 9.1 + V2Layout.HALF_WALL
	var out: Array[PackedVector3Array] = []
	for step: Vector2 in V2Room.BLISTER_STEPS:
		var x := lerpf(wall, blister.reaches_x, step.x)
		var ring := PackedVector3Array()
		for point in opening:
			var at := middle + (point - middle) * step.y
			at = at.move_toward(middle, inset)
			ring.append(Vector3(side * x, at.y, at.x))
		out.append(ring)
	return out


## The round opening in the outer wall as (z, y), flattened by the floor and the ceiling.
static func opening_points() -> PackedVector2Array:
	var blister: Dictionary = V2Layout.data.blister
	var radius: float = blister.opening / 2.0
	var middle := Vector2(blister.z, blister.y)
	var low := PackedVector2Array()
	var high := PackedVector2Array()
	for i in 9:
		var point := Vector2.from_angle(PI + i * PI / 8.0) * radius
		low.append(Vector2(middle.x + point.x, maxf(middle.y + point.y, 0.0)))
		high.append(Vector2(middle.x + point.x, minf(middle.y - point.y, V2Layout.data.ceilings.main)))
	var out := low.duplicate()
	for i in range(7, 0, -1):
		out.append(high[i])
	return out
