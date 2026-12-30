class_name V2Door
extends Node3D
## A door in one of the Jerry-Rig v2's framed doorways, built in code by V2Doors, in worn
## paint beside a finished room and in plain shapes elsewhere. Its two leaves slide into the
## walls beside it, so nothing swings into a room. Closed, they stop players and items like
## the wall does.
##
## V2Doors says whether it should be `open`, and this only moves there. It never closes on
## anyone or anything: while something is in the doorway as this peer sees it, the leaves go
## back. The host then opens the door for everybody (V2Doors).
##
## It's worked with E on a leaf, or on either side's frame when it's open.
##
## Its origin is on the floor in the middle of the wall, X along the wall and Z through it.

const OPEN_S := 0.3
const CLOSE_S := 0.45
## Nearly as thick as the wall, so whatever leans on a closed door is on one side of it.
const DEPTH := 0.2
## How far a closed leaf goes into the frame, the lintel and the floor.
const OVERLAP := 0.03
## An open leaf's edge is this far behind the frame.
const TUCK := 0.005
## The part of the frame that E works, from the opening out.
const POST := 0.15
const POST_DEPTH := 0.03
const PLATE_Y := 1.15
## With less than this between a doorway and the ceiling, the sign over it is hard to see from
## below, so the name is on the door as well.
const SIGN_ROOM := 0.6
## Something this far from the leaves counts as in the doorway. The host's is wider, or a
## client could go on seeing something in the way of a door the host has closed.
const CLEARANCE := 0.1
const HOST_CLEARANCE := 0.15
## A hand or a line this close to the leaves' middle is between them.
const HAND_ROOM := 0.05

## Where people and loose items are (Player.LAYER_PLAYERS, LAYER_ITEMS).
const IN_THE_WAY := 2 | 4


## What E finds on a door.
class Handle extends StaticBody3D:
	signal used
	var door: V2Door

	func interact(_player: Node) -> void:
		if can_interact():
			used.emit()

	func can_interact() -> bool:
		return not door.open or door.is_clear(HOST_CLEARANCE)

	func interact_hint() -> String:
		if not can_interact():
			return "Something is in the doorway"
		return "%s the door to %s" % ["Close" if door.open else "Open", door.title_for_eyes()]


## The rooms on both sides, as ids: Z points into the second one.
var from := ""
var to := ""
var width := 1.0
var height := 2.2
## Whether it closes by itself once nobody is near, or stays as it was left.
var closes_itself := false
## Whether it opens for whoever comes near, too. None does: the crew found that annoying in the
## passages. It's here for an upgrade, which sets it on every peer alike.
var opens_itself := false
## Whether a room beside it is finished, so that it's built with WornKit. Set it before the
## door is in the tree.
var worn := false
## Where it's going, on this peer.
var open := false:
	set(value):
		if value != open:
			open = value
			set_physics_process(true)
			set_process(true)
## How far it is: 0 closed, 1 open.
var openness := 0.0
var body: Handle

var _was := 0.0  # openness a physics tick ago.
var _drawn := -1.0
var _leaves: Array[Node3D] = []
var _solids: Array[CollisionShape3D] = []


func setup(door: Dictionary) -> void:
	from = door.from
	to = door.to
	width = door.width
	height = door.height
	closes_itself = door.closes == "itself"
	transform = V2Layout.door_place(door)


func _ready() -> void:
	body = Handle.new()
	body.door = self
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for side: float in [-1.0, 1.0]:
		_build_leaf(side)
	_build_posts()
	jump(open)


## Fully open or closed at once: for a peer that joins, and for tests.
func jump(to_open: bool) -> void:
	open = to_open
	openness = 1.0 if to_open else 0.0
	_was = openness
	_place_solids()
	_draw(openness)


func is_shut() -> bool:
	return openness == 0.0


func is_moving() -> bool:
	return openness != (1.0 if open else 0.0)


## Whether nothing is in the way of its leaves on this peer.
func is_clear(clearance := CLEARANCE) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, DEPTH + 2.0 * clearance)
	query.shape = box
	query.transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0, height / 2.0, 0))
	query.collision_mask = IN_THE_WAY
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 32):
		# What's in a hand or on a back goes where its holder does.
		if not hit.collider is Item or hit.collider.state() == Item.State.LOOSE:
			return false
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_gripping() and holds(player.sync_grip_point, HAND_ROOM):
			return false
		var mate := player.grab.held()
		var up := Vector3.UP * Player.HARNESS
		if mate and _is_crossed(player.global_position + up, mate.global_position + up):
			return false
	for item: Item in get_tree().get_nodes_in_group("items"):
		var hook := item as GrapplingHook
		if hook and hook.is_attached() and _is_crossed(hook.global_position, hook.anchor()):
			return false
		var hose := item as FuelHose
		if hose and hose.state() == Item.State.HELD and hose.reel() and _is_between(hose.reel().global_position, hose.global_position):
			return false
	return true


## Whether a place is where the closed leaves are, or in the space between them.
func holds(at: Vector3, more := 0.0) -> bool:
	var here := to_local(at)
	return absf(here.x) < width / 2.0 + more - 0.01 and here.y > 0.03 and here.y < height + more - 0.01 \
		and absf(here.z) < DEPTH / 2.0 + 0.08 + more


## Whether a hand there is on a leaf that's sliding away. Not one on the frame round it.
func takes_away(hand: Vector3) -> bool:
	return open and is_moving() and holds(hand, -0.04)


## How far a place is from the opening.
func distance_to(at: Vector3) -> float:
	var here := to_local(at)
	return here.distance_to(here.clamp(Vector3(-width / 2.0 - POST, 0, -DEPTH / 2.0), Vector3(width / 2.0 + POST, height, DEPTH / 2.0)))


## The room behind the door for whoever this peer's camera belongs to.
func title_for_eyes() -> String:
	var camera := get_viewport().get_camera_3d()
	return V2Layout.title(to if camera == null or to_local(camera.global_position).z < 0.0 else from)


func _is_crossed(a: Vector3, b: Vector3) -> bool:
	if holds(a, HAND_ROOM) or holds(b, HAND_ROOM):
		return true
	var from_here := to_local(a)
	var to_here := to_local(b)
	if from_here.z * to_here.z >= 0.0:
		return false
	return holds(to_global(from_here.lerp(to_here, from_here.z / (from_here.z - to_here.z))), HAND_ROOM)


## Whether one of two places is in each of its rooms. A hose bends round corners, so which of
## the doorways between two rooms it goes through can't be told: it keeps them all open.
func _is_between(a: Vector3, b: Vector3) -> bool:
	return _is_crossed(a, b) or V2Layout.room_of(a) == from and V2Layout.room_of(b) == to \
		or V2Layout.room_of(a) == to and V2Layout.room_of(b) == from


# --- Moving -------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var goal := 1.0 if open else 0.0
	if goal < openness and not is_clear():
		goal = 1.0
	_was = openness
	openness = move_toward(openness, goal, delta / (OPEN_S if goal > openness else CLOSE_S))
	if openness != _was:
		_place_solids()
		set_process(true)
	elif not is_moving():
		set_physics_process(false)


## Between the last two ticks, so that it's as smooth as the screen. A leaf at rest isn't
## touched: every shadow near a mesh that moves is drawn again.
func _process(_delta: float) -> void:
	_draw(lerpf(_was, openness, Engine.get_physics_interpolation_fraction()))
	if not is_physics_processing():
		_draw(openness)
		set_process(false)


func _draw(at: float) -> void:
	if at == _drawn:
		return
	_drawn = at
	for i in 2:
		_leaves[i].position.x = _leaf_x(i, at)


func _place_solids() -> void:
	for i in 2:
		_solids[i].position.x = _leaf_x(i, openness)
		# In the wall there's nothing left to bump into.
		_solids[i].disabled = openness == 1.0


func _leaf_x(leaf: int, at: float) -> float:
	return (-1.0 if leaf == 0 else 1.0) * (width / 4.0 + OVERLAP / 2.0 + at * (width / 2.0 + TUCK))


# --- Looks ----------------------------------------------------------------------------------

func _build_leaf(side: float) -> void:
	var size := Vector3(width / 2.0 + OVERLAP, height + 2.0 * OVERLAP, DEPTH)
	var title := "LeafPort" if side < 0.0 else "LeafStarboard"
	var leaf := _worn_leaf(side, size, title) if worn else _plain_leaf(side, size, title)
	leaf.position.y = height / 2.0
	add_child(leaf)
	_leaves.append(leaf)
	var box := BoxShape3D.new()
	box.size = size
	var solid := CollisionShape3D.new()
	solid.shape = box
	solid.position.y = height / 2.0
	body.add_child(solid)
	_solids.append(solid)


func _plain_leaf(side: float, size: Vector3, title: String) -> Node3D:
	var kit := ShipKit.new()
	kit.block("slate" if closes_itself else "bone", size, Transform3D.IDENTITY, 0.008)
	# A handle, and a dark edge on the ones that close by themselves.
	for face: float in [-1.0, 1.0]:
		var handle := Vector3(-side * (size.x / 2.0 - (0.16 if closes_itself else 0.09)), PLATE_Y - height / 2.0, face * DEPTH / 2.0)
		kit.block("bone" if closes_itself else "dark", Vector3(0.05, 0.34, 0.03), Transform3D(Basis.IDENTITY, handle), 0.004)
		if closes_itself:
			var edge := Vector3(-side * (size.x / 2.0 - 0.05), 0.0, face * DEPTH / 2.0)
			kit.block("dark", Vector3(0.06, height, 0.012), Transform3D(Basis.IDENTITY, edge), 0.004)
	return kit.build(title)


## Bone, or bare gray with a striped edge if it closes by itself, with a handle. What's on it
## stays within the wall's thickness, or it would show through the wall when the door opens.
func _worn_leaf(side: float, size: Vector3, title: String) -> Node3D:
	const PROUD := 0.016
	var kit := WornKit.new((from + to).hash() % 1000 + (1 if side < 0.0 else 2))
	kit.tidy()
	kit.wear = 0.65
	kit.block("gun", size, Transform3D.IDENTITY)
	for face: float in [-1.0, 1.0]:
		var on := Transform3D(Basis(Vector3.UP, 0.0 if face > 0.0 else PI), Vector3(0, 0, face * DEPTH / 2.0))
		var inner := -side * face  # Where the two leaves meet, along `on`'s X.
		var plate := Vector2(size.x - OVERLAP - 0.08, 0.0)
		var middle := -inner * OVERLAP / 2.0
		var low := 0.62
		var high := height - low - 0.12
		for part: Array in [[low, -height / 2.0 + 0.04 + low / 2.0, "ash"], [high, height / 2.0 - 0.04 - high / 2.0, "ash" if closes_itself else "bone"]]:
			plate.y = part[0]
			var at := on * ShipKit.at(middle, part[1], 0)
			kit.plate(part[2], plate, at, PROUD)
			kit.bolts(at * ShipKit.at(0, 0, PROUD), plate, 0.05, 0.011)
		var handle := on * ShipKit.at(inner * (size.x / 2.0 - OVERLAP - (0.19 if closes_itself else 0.09)), PLATE_Y - height / 2.0, PROUD)
		kit.plate("gun", Vector2(0.08, 0.4), handle, 0.004)
		kit.block("iron", Vector3(0.034, 0.3, 0.016), handle * ShipKit.at(0, 0, 0.012), 0.42, 0.45)
		if closes_itself:
			var here := to if face > 0.0 else from
			if inner > 0.0 and V2Layout.top_y(here) - V2Layout.floor_y(here) - height < SIGN_ROOM:
				var name := V2Layout.title(from if face > 0.0 else to)
				kit.floor_plate(name, on * ShipKit.at(middle - inner * 0.12, 1.75 - height / 2.0, PROUD), plate.x - 0.4)
			kit.hazard(Vector2(0.07, high - 0.1), on * ShipKit.at(inner * (size.x / 2.0 - OVERLAP - 0.09), height / 2.0 - 0.04 - high / 2.0, PROUD))
	var built := kit.build(title)
	built.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return built


## The frame's sides, which V2Room draws, with a dark plate to show where E works.
## A post stops at the inner corner of the room it stands in: a door close to one would
## otherwise reach past it, into the way into the next passage.
func _post_wide(side: float, face: float) -> float:
	var near := transform * Vector3(0, 0, face * (V2Layout.HALF_WALL + 0.1))
	var room := V2Layout.room_at(V2Layout.deck(from), Vector2(near.x, near.z))
	if room == "":
		return POST
	var ends := 0.0
	for point in V2Layout.outline(room):
		ends = maxf(ends, side * (transform.affine_inverse() * Vector3(point.x, position.y, point.y)).x)
	return minf(POST, ends - V2Layout.HALF_WALL - width / 2.0)


func _build_posts() -> void:
	var kit := ShipKit.new()
	var worn_kit := WornKit.new((from + to).hash() % 1000)
	for side: float in [-1.0, 1.0]:
		for face: float in [-1.0, 1.0]:
			var z := face * (V2Layout.HALF_WALL + POST_DEPTH / 2.0)
			var box := BoxShape3D.new()
			var wide := _post_wide(side, face)
			box.size = Vector3(wide, height, POST_DEPTH)
			var solid := CollisionShape3D.new()
			solid.shape = box
			solid.position = Vector3(side * (width + wide) / 2.0, height / 2.0, z)
			body.add_child(solid)
			var plate := Vector3(side * (width / 2.0 + 0.06), PLATE_Y, face * (V2Layout.HALF_WALL + POST_DEPTH))
			if worn:
				# Embedded past both gray (0.030) and worn (0.035) frame faces so it never floats.
				var on := Transform3D(Basis(Vector3.UP, 0.0 if face > 0.0 else PI), Vector3(plate.x, PLATE_Y, face * (V2Layout.HALF_WALL + 0.028)))
				worn_kit.plate("gun", Vector2(0.09, 0.2), on, 0.016)
				worn_kit.plate("cream", Vector2(0.045, 0.09), on * ShipKit.at(0, 0, 0.016), 0.008)
				continue
			kit.block("dark", Vector3(0.09, 0.2, 0.02), Transform3D(Basis.IDENTITY, plate), 0.004)
			kit.block("pale", Vector3(0.045, 0.07, 0.03), Transform3D(Basis.IDENTITY, plate), 0.004)
	var plates: Node3D = worn_kit.build("Plates") if worn else kit.build("Plates")
	if plates is GeometryInstance3D:
		(plates as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plates)
