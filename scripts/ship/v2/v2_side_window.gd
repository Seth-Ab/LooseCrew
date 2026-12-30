@tool
extends "res://scripts/ship/v2/v2_window.gd"
## The bridge's sky in the windows of one long side of the Jerry-Rig v2. The node is turned so
## that its -Z looks out of that side, and has every window there. The picture's middle, where
## the stars come from, is far toward the bow, so on the way they drift aft past the glass, and
## the planet at a place is never in it.

## Where the picture looks flat from, how far out it is, and its middle: this far to the bow.
const FROM := Vector3(0, 5.1, -12.6)
const OUT := 16.0
const TO_BOW := 11.0
## Things go by faster beside the ship than ahead of it, so the picture runs at this part of
## the bridge's speed, for comfort.
const PACE := 0.5


func _ready() -> void:
	eye = transform.affine_inverse() * FROM
	picture_z = eye.z - OUT
	middle = Vector2((transform.affine_inverse() * (FROM + Vector3.FORWARD * TO_BOW)).x, FROM.y)
	super()


func show_trip(to_speed: float, on_the_way: bool, delta: float) -> void:
	super(to_speed, on_the_way, delta * PACE)


func _panes() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for pane in super():
		var here := transform.affine_inverse() * pane
		if here[0].z < eye.z:
			out.append(here)
	return out
