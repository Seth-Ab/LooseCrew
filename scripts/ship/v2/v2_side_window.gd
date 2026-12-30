@tool
extends "res://scripts/ship/v2/v2_window.gd"
## The glass in the windows of one long side of the Jerry-Rig v2. The node is turned so that its
## -Z looks out of that side, and has every window of its room on that side. The frame through
## the hull's thickness behind each pane is the hull's (v2_window_frames.gd).

const Frames := preload("res://scripts/ship/v2/v2_window_frames.gd")


func _panes() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var room := get_parent() as V2Room
	var back := transform.affine_inverse()
	for window: Dictionary in room.windows:
		var spot := Frames.place(room.room, window)
		if (back.basis * (spot.into as Vector3)).z < 0.5:
			continue  # On the other side of the ship.
		var ring := Frames.ring(spot, spot.size + Vector2.ONE * 0.012, spot.cut, Frames.GLASS_AT)
		var pane := PackedVector3Array()
		for i in range(1, ring.size() - 1):
			pane.append_array([ring[0], ring[i], ring[i + 1]])
		out.append(back * pane)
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
