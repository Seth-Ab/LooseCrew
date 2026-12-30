class_name CrewGrip
extends RefCounted
## How a crewmate's working hand holds what it's on (CrewBody.holds), worked out on each
## peer from what's there, so nothing is sent for it:
##   {"along": way}    its fist closes round something that runs that way, and with "loose"
##                     (0 to 1) its fingers are that far open
##   {"facing": way}   its palm lies on something in that direction, and with "round" its
##                     fingers close over the edge

const LAYERS := GripRail.LAYER_WORLD | GripRail.LAYER_HANDHOLD


## A grip on the ship at `point`, by a player whose eyes are at `eyes`. With the `rail`, if
## it's on one, and the `ladder` that belongs to: the upright that has its rungs.
static func on_ship(world: World3D, eyes: Vector3, point: Vector3) -> Dictionary:
	var space := world.direct_space_state
	var near := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.03
	near.shape = ball
	near.transform.origin = point
	near.collision_mask = LAYERS
	var found: GripRail = null
	for hit in space.intersect_shape(near, 8):
		var rail := hit.collider as GripRail
		# A ladder's upright may have a hidden rail round it, for hands to catch. The one that
		# has the rungs is the ladder.
		if rail and rail.closest_point(point).distance_to(point) < 0.03 and (found == null or rail.rungs > found.rungs):
			found = rail
	if found:
		return {"along": found.axis(point), "rail": found, "ladder": _ladder_at(space, found, point)}
	var way := eyes.direction_to(point)
	var ray := PhysicsRayQueryParameters3D.create(point - way * 0.3, point + way * 0.2, LAYERS)
	var wall := space.intersect_ray(ray)
	return {"facing": -wall.normal if wall and wall.normal != Vector3.ZERO else way}


## The upright with the rungs of the ladder that `rail` is part of, or null. A ladder may have
## a hidden rail down its middle, for hands that reach between two rungs.
static func _ladder_at(space: PhysicsDirectSpaceState3D, rail: GripRail, point: Vector3) -> GripRail:
	if rail.rungs > 0 or rail.visible:
		return rail if rail.rungs > 0 else null
	var around := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.6
	around.shape = ball
	around.transform.origin = point
	around.collision_mask = LAYERS
	for hit in space.intersect_shape(around, 32):
		var upright := hit.collider as GripRail
		if upright and upright.rungs > 0:
			var middle := upright.global_position + upright.global_basis.z * upright.rung_reach
			if (point - middle).slide(upright.axis()).length() < 0.05:
				return upright
	return null


## An item whose palm_offset() is beside it is held by that side, and one whose is below it
## by its foot.
static func on_item(item: Item, hand: Transform3D) -> Dictionary:
	var offset := item.palm_offset()
	if absf(offset.y) > Vector2(offset.x, offset.z).length():
		return {"along": hand.basis.y}
	return {"facing": -(hand.basis * offset), "round": true}
