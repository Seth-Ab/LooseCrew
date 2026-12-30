@tool
extends "res://scripts/ship/window_view.gd"
## The view through the Jerry-Rig v2's bridge windows: the same stars and planet as in the
## current ship's (window_view.gd), on the glass its V2Room puts into the walls. The frames of
## the glass nose are round it (bridge_deck.gd).
##
## The side windows are beside the pilots, so the picture is flat from further aft: from
## between the star map and the doorway, where all five are ahead.

const V2_EYE := Vector3(0, 5.1, -17.9)
## The fore windows' own distance, so the stars there are as big as the picture has them.
const V2_PICTURE_Z := -23.76
const V2_MIDDLE := Vector2(0, 5.4)
## From the wall's line into the room: just in front of the glass.
const OFF_GLASS := 0.04


func _init() -> void:
	eye = V2_EYE
	picture_z = V2_PICTURE_Z
	middle = V2_MIDDLE


func _panes() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var room := get_parent() as V2Room
	var outline := V2Layout.outline(room.room)
	var floor_y := V2Layout.floor_y(room.room)
	for window: Dictionary in room.windows:
		var at := Vector2(window.x, window.z)
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) > 0.02:
				continue
			var into := V2Layout.inward(a.direction_to(b))
			var on := Vector3(at.x + into.x * OFF_GLASS, 0, at.y + into.y * OFF_GLASS)
			# To the right of someone who looks out.
			var side: Vector3 = Vector3(-into.x, 0, -into.y).cross(Vector3.UP) * (window.width / 2.0)
			var low: Vector3 = Vector3.UP * (floor_y + window.sill)
			var high: Vector3 = Vector3.UP * (floor_y + window.top)
			out.append(PackedVector3Array([on - side + low, on + side + low, on + side + high,
				on - side + low, on + side + high, on - side + high]))
			break
	return out
