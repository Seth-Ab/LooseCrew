@tool
extends "res://scripts/ship/window_view.gd"
## The view through the Jerry-Rig v2's glass nose: the same stars and planet as in the current
## ship's (window_view.gd), on the panes V2Room builds from the layout. The struts between them
## are bridge_deck.gd's.
##
## The panes go up over the pilots and back beside them, so the picture is flat from further
## aft: from just inside the door, where all of them are ahead.

const V2_EYE := Vector3(0, 5.1, -16.6)
## The fore pane's own distance, so the stars there are as big as the picture has them.
const V2_PICTURE_Z := -25.56
const V2_MIDDLE := Vector2(0, 5.2)
## The nose sees much more of the picture, so the planet goes further on a trip.
const V2_PLANET_OUT := 3.6
## From the glass into the room, and where that is.
const OFF_GLASS := 0.06
const INSIDE := Vector3(0, 4.7, -23.0)


func _init() -> void:
	eye = V2_EYE
	picture_z = V2_PICTURE_Z
	middle = V2_MIDDLE
	planet_out = V2_PLANET_OUT


func _panes() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for pane: Array in V2Room.nose_panes():
		var corners: PackedVector3Array = pane[0]
		var into: Vector3 = pane[1]
		var turned := (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(into) < 0.0
		for i in range(1, corners.size() - 1):
			var next := [corners[0], corners[i + 1], corners[i]] if turned else [corners[0], corners[i], corners[i + 1]]
			var shown := PackedVector3Array()
			for corner: Vector3 in next:
				# Toward the middle of the nose and not straight off the pane, so that panes still meet.
				shown.append(corner + corner.direction_to(INSIDE) * OFF_GLASS)
			out.append(shown)
	return out
