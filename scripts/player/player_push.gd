class_name PlayerPush
extends RefCounted
## Gently parts overlapping players without solid player-player collision. Each peer
## pushes only its own player, away from where it sees every other player, so two
## overlapping players part evenly with no new network state.
##
## With gravity on, the push is a horizontal velocity well below walking speed, so two
## players can always squeeze past each other in narrow passages and doorways and nobody
## can hold a door shut. It stops short of drop-offs (ladder holes, railing
## gaps) so nobody is pushed into one. With gravity off, it is a softer 3D nudge that
## drifts overlapping players apart without breaking grips or holds.
##
## Exempt players stay put (only the other moves): anyone gripping, mantling, blacked
## out, at the contract terminal, at a control, or following a crewmate in a CrewGrab.
## Two players linked by CrewGrab never push each other.

## Center-to-center distance below which players part (two capsules touch at 0.70 m).
const DISTANCE := 0.75
## Length of the player capsule's straight vertical centerline (height 1.8 - 2 * 0.35).
const CAPSULE_SEGMENT := 1.1
## Top horizontal push speed with gravity on (m/s), well below Player.WALK_SPEED (5.0).
const GROUND_SPEED := 1.6
## Top drift speed added with gravity off (m/s) and acceleration toward it (m/s²).
const ZERO_G_SPEED := 0.45
const ZERO_G_ACCEL := 1.5
## How far ahead to check for flat floor before pushing with gravity on, and how much
## drop or slope stops the push (keeps players out of ladder holes and railing gaps).
const EDGE_PROBE := 0.45
const EDGE_DROP := 0.15
const FLAT_NORMAL := 0.95


## Gravity on: horizontal push velocity to add to the walking target, or Vector3.ZERO.
static func ground(player: Player) -> Vector3:
	if not player.is_on_floor() or _exempt(player):
		return Vector3.ZERO
	var raw := _raw_push(player, true)
	if raw.length_squared() < 0.0001:
		return Vector3.ZERO
	return _safe_ground(player, raw.limit_length(1.0) * GROUND_SPEED)


## Gravity off: velocity with a soft 3D nudge away from overlapping crewmates.
static func drift(player: Player, velocity: Vector3, delta: float) -> Vector3:
	if _exempt(player):
		return velocity
	var raw := _raw_push(player, false)
	var amount := raw.length()
	if amount < 0.0001:
		return velocity
	var strength := minf(amount, 1.0)
	var dir := raw / amount
	var room := ZERO_G_SPEED * strength - velocity.dot(dir)
	if room <= 0.0:
		return velocity
	return velocity + dir * minf(room, ZERO_G_ACCEL * strength * delta)


## Players who stay put while the other moves away. Mantling returns before this runs.
static func _exempt(player: Player) -> bool:
	return player.is_gripping() or player.is_blacked_out() or player.using_terminal() != null \
		or player.holding_control() or player.following != null or BallTurret.of(player) != null


## Sum of unit-normalized overlap vectors away from every non-partner crewmate.
static func _raw_push(player: Player, flat: bool) -> Vector3:
	var partner := player.grab.partner()
	var total := Vector3.ZERO
	for other: Player in player.get_tree().get_nodes_in_group("players"):
		if other == player or other == partner or BallTurret.of(other):
			continue
		var away := gap(player.global_position - other.global_position)
		if absf(away.y) >= DISTANCE:
			continue
		if flat:
			away.y = 0.0
		var dist := away.length()
		if dist >= DISTANCE:
			continue
		var dir := away / dist if dist >= 0.001 else _tie_dir(player, other)
		total += dir * ((DISTANCE - dist) / DISTANCE)
	return total


## The shortest way between the middle lines of two players' capsules, whose feet are `diff`
## apart.
static func gap(diff: Vector3) -> Vector3:
	return Vector3(diff.x, signf(diff.y) * maxf(absf(diff.y) - CAPSULE_SEGMENT, 0.0), diff.z)


## Deterministic opposite directions when two players stand on the exact same spot.
static func _tie_dir(player: Player, other: Player) -> Vector3:
	return Vector3.RIGHT if player.peer_id() < other.peer_id() else Vector3.LEFT


## Drops any part of `push` that would carry the player over a drop-off or ramp.
static func _safe_ground(player: Player, push: Vector3) -> Vector3:
	if _has_floor(player, push.normalized()):
		return push
	var safe := Vector3.ZERO
	if absf(push.x) > 0.01 and _has_floor(player, Vector3(signf(push.x), 0.0, 0.0)):
		safe.x = push.x
	if absf(push.z) > 0.01 and _has_floor(player, Vector3(0.0, 0.0, signf(push.z))):
		safe.z = push.z
	return safe


## Whether moving horizontally along `dir` stays on flat floor (or meets a solid wall).
static func _has_floor(player: Player, dir: Vector3) -> bool:
	var space := player.get_world_3d().direct_space_state
	var knee := player.global_position + Vector3.UP * 0.3
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
		knee, knee + dir * EDGE_PROBE, Player.LAYER_WORLD, [player.get_rid()]))
	var reach := EDGE_PROBE
	if not hit.is_empty() and not hit.collider is GripRail:
		reach = knee.distance_to(hit.position) - 0.05
		if reach <= 0.32:
			return true
	for dist: float in [minf(0.25, reach), reach]:
		var from := knee + dir * dist
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			from, from + Vector3.DOWN * (0.3 + EDGE_DROP), Player.LAYER_WORLD, [player.get_rid()]))
		if down.is_empty() or down.collider is GripRail or down.normal.y < FLAT_NORMAL:
			return false
	return true
