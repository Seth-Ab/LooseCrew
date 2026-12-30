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
## From the wall's line into the room: just in front of the glass.
const OFF_WALL := 0.04


func _ready() -> void:
	eye = transform.affine_inverse() * FROM
	picture_z = eye.z - OUT
	middle = Vector2((transform.affine_inverse() * (FROM + Vector3.FORWARD * TO_BOW)).x, FROM.y)
	super()


func show_trip(to_speed: float, on_the_way: bool, delta: float) -> void:
	super(to_speed, on_the_way, delta * PACE)


## On the glass that the room's V2Room puts into its walls, on this side of the ship.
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
			var on := Vector3(at.x + into.x * OFF_WALL, 0, at.y + into.y * OFF_WALL)
			# To the right of someone who looks out.
			var side: Vector3 = Vector3(-into.x, 0, -into.y).cross(Vector3.UP) * (window.width / 2.0)
			var low: Vector3 = Vector3.UP * (floor_y + window.sill)
			var high: Vector3 = Vector3.UP * (floor_y + window.top)
			out.append(PackedVector3Array([on - side + low, on + side + low, on + side + high,
				on - side + low, on + side + high, on - side + high]))
			break
	var here: Array[PackedVector3Array] = []
	for pane in out:
		var turned := transform.affine_inverse() * pane
		if turned[0].z < eye.z:
			here.append(turned)
	return here
