class_name CrewGrip
extends RefCounted
## How a crewmate's working hand holds what it's on (CrewBody.holds), worked out on each
## peer from what's there, so nothing is sent for it:
##   {"along": way}    its fist closes round something that runs that way
##   {"facing": way}   its palm lies on something in that direction, and with "round" its
##                     fingers close over the edge

const LAYERS := GripRail.LAYER_WORLD | GripRail.LAYER_HANDHOLD


## A grip on the ship at `point`, by a player whose eyes are at `eyes`.
static func on_ship(world: World3D, eyes: Vector3, point: Vector3) -> Dictionary:
	var space := world.direct_space_state
	var near := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.03
	near.shape = ball
	near.transform.origin = point
	near.collision_mask = LAYERS
	for hit in space.intersect_shape(near, 8):
		var rail := hit.collider as GripRail
		if rail and rail.closest_point(point).distance_to(point) < 0.03:
			return {"along": rail.axis(point)}
	var way := eyes.direction_to(point)
	var ray := PhysicsRayQueryParameters3D.create(point - way * 0.3, point + way * 0.2, LAYERS)
	var wall := space.intersect_ray(ray)
	return {"facing": -wall.normal if wall and wall.normal != Vector3.ZERO else way}


## An item whose palm_offset() is beside it is held by that side, and one whose is below it
## by its foot.
static func on_item(item: Item, hand: Transform3D) -> Dictionary:
	var offset := item.palm_offset()
	if absf(offset.y) > Vector2(offset.x, offset.z).length():
		return {"along": hand.basis.y}
	return {"facing": -(hand.basis * offset), "round": true}
