class_name CargoLift
extends Node3D
## The cargo lift in the Jerry-Rig v2's hold (docs/SHIP_V2.md, The cargo lift): a platform
## that's part of the hold's floor when it's up, and goes down through the belly to the loading
## bay (LoadingBay). Buttons on the platform, beside it and in the bay send it to the other end.
## While it isn't up a barrier stands round the hole, and the belly doors are open.
##
## Its place comes from the layout's `lift`. Heights are meters below the hold's floor.
##
## Authority: the host owns the mode (up, down, moving, stopped), where it came from and
## since when, and sends them in one reliable RPC on every change, and to a peer when it
## connects. Every peer works out the height from that and its own clock.
##
## It never crushes: while it moves, the host looks for a player or a loose item in its way
## (_blocker()), and sends it back, once. Something in the way again stops it where it is.
## The buttons then say that something is in the way. A thing down there that nobody is near
## enough to move is set aside at the next press, so that nothing can keep the crew from
## the bay.

## The mode changed, on every peer.
signal changed

enum Mode { TOP, BOTTOM, DOWN, UP, STOPPED }

const MODE_NAMES := ["up", "down", "going down", "going up", "stopped"]
## The bay's floor under the hold's.
const DEPTH := 6.35
const SPEED := 1.0  # At most: it eases at both ends.
const THICK := 0.2
const BARRIER_HIGH := 1.1
const BARRIER_THICK := 0.08
## Whoever is this close outside the platform's edge is in the barrier's way.
const EDGE := 0.09
const PLAYER_RADIUS := 0.35
const PLAYER_HEIGHT := 1.8
## How much of a player or thing may reach over the edge and still ride.
const SLACK := 0.07
## Under this, someone or something is in the loading bay or the shaft.
const BELOW_Y := -0.3
## Whoever is on a level with a thing down there, to this many meters, can move it.
const SAME_LEVEL := 2.5
## Where things are set aside in the bay: rows of places fore of the pit, this far apart.
const ASIDE := Vector3(-1.4, 0.3, -0.9)  # The first, from the middle of the pit's fore edge.
const ASIDE_STEP := 0.7
const ASIDE_ROW := 5
## How far down the belly doors are all the way open.
const DOORS_OPEN_AT := 0.9
const SHAFT_BOTTOM := -1.35  # The loading bay's ceiling.
const TRUNK_HALF := 1.7  # Wider than the opening below the hold's floor, for the doors.


## A button that sends the lift to its other end. It says why when it won't.
class LiftButton extends PushButton:
	var lift: CargoLift

	func _action_hint() -> String:
		var why := lift.problem()
		if why != "":
			return "Lift: %s" % why
		if lift.is_blocked():
			return "Lift: something is in its way"
		match lift.mode:
			Mode.TOP: return "E: send the lift down to the loading bay"
			Mode.BOTTOM: return "E: bring the lift up"
			Mode.STOPPED: return "E: send the lift %s" % ("up" if lift.to < lift.from else "down")
		return "The lift is %s" % MODE_NAMES[lift.mode]


## Replicated from the host.
var mode := Mode.TOP
## Where this run started and where it goes (m below the floor). Stopped: both where it is.
var from := 0.0
var to := 0.0

var _since_ms := 0
var _rides := {}  # Item -> how high it lies over the platform, on this run.
# Host: whether this run has turned back once already.
var _returned := false
# Heights this and the last physics tick, to draw the platform in between.
var _now := 0.0
var _was := 0.0
var _area: Rect2
var _platform: AnimatableBody3D
var _look: Node3D
var _barrier: StaticBody3D
var _barrier_look: Node3D
var _barrier_shapes: Array[CollisionShape3D] = []
var _chains: Array[Node3D] = []
var _beacons: Array[Node3D] = []
var _bay: Node3D
var _hull: Node3D


func _enter_tree() -> void:
	add_to_group("cargo_lift")


static func find(tree: SceneTree) -> CargoLift:
	return tree.get_first_node_in_group("cargo_lift") as CargoLift


func _ready() -> void:
	var lift: Dictionary = V2Layout.data.lift
	_area = Rect2(lift.x0, lift.z0, lift.x1 - lift.x0, lift.z1 - lift.z0)
	process_physics_priority = -100  # The platform moves before whoever stands on it.
	_hull = get_node_or_null("../Exterior/Hull")
	# Not preload(): the player and the bay both name this class, so it would load in a circle.
	_bay = load("res://scenes/ship/v2/loading_bay.tscn").instantiate()
	add_child(_bay)
	_build_platform()
	_build_barrier()
	_build_shaft()
	_build_buttons()
	_place(0.0)
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(_on_session_ended)


# --- For everyone, on every peer ---------------------------------------------------

## How far down it is now.
func height() -> float:
	return height_at(Time.get_ticks_msec())


## How far down it was, or will be, at a time of this peer's clock, on this run.
func height_at(ms: int) -> float:
	if mode != Mode.DOWN and mode != Mode.UP:
		return to
	var t := clampf((ms - _since_ms) / 1000.0 / _duration(), 0.0, 1.0)
	return lerpf(from, to, smoothstep(0.0, 1.0, t))


## Where the platform's top is, as this peer has it this physics tick.
func platform_y() -> float:
	return -_now


func is_moving() -> bool:
	return mode == Mode.DOWN or mode == Mode.UP


## Whether someone with their feet there rides it: over the platform and near its height.
func carries(feet: Vector3) -> bool:
	return mode != Mode.TOP and _area.grow(SLACK).has_point(Vector2(feet.x, feet.z)) \
		and feet.y - platform_y() > -0.3 and feet.y - platform_y() < 1.6


## Why the buttons won't, or "". Every peer works it out from replicated state.
func problem() -> String:
	var ship := ShipState.find(get_tree())
	match ship.phase if ship else ShipState.Phase.PARKED:
		ShipState.Phase.TRAVELLING:
			return "the ship is on its way"
		ShipState.Phase.ARRIVED:
			return "the ship is still docking"
	return ""


## Whether a press would do nothing because of what's in the way. On every peer.
func is_blocked() -> bool:
	if is_moving():
		return false
	var down := _goal() > height()
	return _player_in_way(height(), down) != "" or _items_in_way(height(), down).any(
		func(item: Item) -> bool: return not _is_forsaken(item))


## Whether a place is under the hold's floor, in the bay or the shaft.
static func is_below(at: Vector3) -> bool:
	return at.y < BELOW_Y


## Why the ship can't leave, or "".
func leave_problem() -> String:
	if mode != Mode.TOP:
		return "the cargo lift isn't up"
	for player: Player in get_tree().get_nodes_in_group("players"):
		if is_below(player.sync_position):
			return "%s is still in the loading bay" % Player.crew_name(player.peer_id())
	for item: Item in get_tree().get_nodes_in_group("items"):
		if is_below(item.global_position) and item.state() == Item.State.LOOSE:
			if item is Docket:
				return "the docket is still in the loading bay"
			if item is Crate or item is RecyclerCartridge and item.customers:
				return "the customer's cargo is still in the loading bay"
	return ""


## Where to draw a loose item that was last known at `pos` at `sampled_ms` of this peer's
## clock, if it rides the platform: as high over it as it was when this peer first saw it on
## this run. Else INF. Going by each sample would show how late each one came.
func ride_y(item: Item, pos: Vector3, sampled_ms: int) -> float:
	if not is_moving() or not GameState.gravity_on or not _area.has_point(Vector2(pos.x, pos.z)):
		_rides.erase(item)
		return INF
	if not _rides.has(item):
		var over := pos.y + height_at(sampled_ms)
		if over < -0.15 or over > 1.3:
			return INF
		_rides[item] = over
	return platform_y() + _rides[item]


## For logs, for example "going down 2.31".
func describe() -> String:
	return "%s %.2f" % [MODE_NAMES[mode], height()]


# --- Host --------------------------------------------------------------------------

## Host only. A press of a button.
func host_press() -> void:
	if not multiplayer.is_server() or not Network.is_in_session() or is_moving():
		return
	if problem() != "":
		print("[lift] refused: %s" % problem())
		return
	var goal := _goal()
	_returned = false
	var down := goal > height()
	for item in _items_in_way(height(), down):
		if _is_forsaken(item):
			_set_aside(item)
	for item: Item in get_tree().get_nodes_in_group("items"):
		var at := item.global_position
		if item.state() == Item.State.LOOSE and is_below(at) and not LoadingBay.holds(at):
			_set_aside(item)  # It got through a wall. Without gravity it'd stay there.
	if _blocker(height(), down) != "":
		print("[lift] something is in the way: %s" % _blocker(height(), down))
		return
	_send(Mode.DOWN if down else Mode.UP, height(), goal)


## Where a press sends it.
func _goal() -> float:
	if mode == Mode.STOPPED:
		return 0.0 if to < from else DEPTH  # The way it was going.
	return DEPTH if mode == Mode.TOP else 0.0


func _physics_process(_delta: float) -> void:
	var h := height()
	_was = _now
	_place(h)
	if not multiplayer.is_server() or not Network.is_in_session() or not is_moving():
		return
	var blocker := _blocker(h, mode == Mode.DOWN)
	if blocker != "":
		print("[lift] something is in the way: %s" % blocker)
		if _returned:
			_send(Mode.STOPPED, h, to)
		else:
			_returned = true
			var back := 0.0 if mode == Mode.DOWN else DEPTH
			_send(Mode.UP if mode == Mode.DOWN else Mode.DOWN, h, back)
	elif h == to:
		_send(Mode.TOP if to == 0.0 else Mode.BOTTOM, to, to)


## The name of what's in the way of the platform `h` below the floor, going down or up, or "".
## Under it, going down, anything at all; and going either way, anyone or anything across the
## platform's edge near it, which would be caught by the rim or the barrier.
func _blocker(h: float, down: bool) -> String:
	var player := _player_in_way(h, down)
	if player != "":
		return player
	var items := _items_in_way(h, down)
	return str(items[0].name) if items else ""


func _player_in_way(h: float, down: bool) -> String:
	for player: Player in get_tree().get_nodes_in_group("players"):
		var feet := player.sync_position  # The newest word, not where they are drawn.
		if _is_in_way(Vector2(feet.x, feet.z), PLAYER_RADIUS, feet.y, feet.y + PLAYER_HEIGHT, -h, down):
			return str(player.name)
	return ""


func _items_in_way(h: float, down: bool) -> Array[Item]:
	var found: Array[Item] = []
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item.state() != Item.State.LOOSE:
			continue
		var half := extent(item)
		var at := item.global_position
		if _is_in_way(Vector2(at.x, at.z), half.x, at.y - half.y, at.y + half.y, -h, down):
			found.append(item)
	return found


## Whether a thing in the way lies down there with nobody near enough to move it: whoever
## left it has quit, say, or blacked out and woken up aboard.
func _is_forsaken(item: Item) -> bool:
	return is_below(item.global_position) and not get_tree().get_nodes_in_group("players").any(
		func(player: Player) -> bool: return is_below(player.sync_position) \
			and absf(player.sync_position.y - item.global_position.y) < SAME_LEVEL)


## Host. Puts a loose thing beside the pit, in sight of whoever comes down.
func _set_aside(item: Item) -> void:
	var first := Vector3(_area.get_center().x, -DEPTH, _area.position.y) + ASIDE
	var place := first
	for i in 4 * ASIDE_ROW:
		place = first + Vector3(i % ASIDE_ROW, 0, -floori(i / float(ASIDE_ROW))) * ASIDE_STEP
		if not get_tree().get_nodes_in_group("items").any(func(other: Item) -> bool:
				return other != item and other.global_position.distance_to(place) < ASIDE_STEP - 0.1):
			break
	print("[lift] %s is set aside" % item.name)
	item.host_place(Transform3D(Basis.IDENTITY, place))


func _is_in_way(at: Vector2, radius: float, low: float, high: float, top: float, down: bool) -> bool:
	var near := at.distance_to(at.clamp(_area.position, _area.end))
	var inside := _area.grow(SLACK - radius).has_point(at)
	# Under the platform, anywhere over the bay's floor.
	if down and low < top - 0.25 and high > -DEPTH - 0.3 and near < radius - 0.05:
		return true
	if inside:
		return false
	# Across the edge, where the platform is and above it, as far as a standing player's head.
	if near < radius - 0.05 and high > top - THICK and low < top + 2.2 and low > top - 0.25:
		return true
	# Where the barrier comes up.
	return top > -BARRIER_HIGH and low < BARRIER_HIGH and high > 0.05 and near < radius + EDGE - 0.01 \
		and not _area.grow(-radius).has_point(at) and low > -0.2


## Half the width and half the height of an item, from its shapes.
static func extent(item: Item) -> Vector2:
	var half := Vector2(0.1, 0.1)
	for child: Node in item.get_children():
		var shape := child as CollisionShape3D
		if shape == null:
			continue
		var box := shape.shape.get_debug_mesh().get_aabb()
		box = item.global_transform * (shape.transform * box)
		half = half.max(Vector2(minf(box.size.x, box.size.z) / 2.0, box.size.y / 2.0))
	return half


func _send(to_mode: Mode, start: float, goal: float) -> void:
	_apply_state.rpc(to_mode, start, goal, 0.0)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, mode, from, to, (Time.get_ticks_msec() - _since_ms) / 1000.0)


# --- Every peer ----------------------------------------------------------------------

func _duration() -> float:
	return maxf(0.1, absf(to - from) * 1.5 / SPEED)


@rpc("authority", "call_local", "reliable")
func _apply_state(to_mode: Mode, start: float, goal: float, age: float) -> void:
	mode = to_mode
	_rides.clear()
	from = start
	to = goal
	if to_mode == Mode.STOPPED:  # `to` is where it is, and `from` says which way it was going.
		to = start
		from = start - signf(goal - start)
	var late: float = 0.0 if multiplayer.is_server() else Network.pings_ms.get(1, 0) / 2000.0
	_since_ms = Time.get_ticks_msec() - roundi((age + late) * 1000.0)
	print("[lift] %s from %.2f to %.2f" % [MODE_NAMES[mode], from, to])
	changed.emit()


func _on_session_ended(_reason: String) -> void:
	mode = Mode.TOP
	from = 0.0
	to = 0.0
	_returned = false
	_was = 0.0
	_place(0.0)


## Puts the platform, the barrier and all that goes with them where `h` below the floor says.
func _place(h: float) -> void:
	_now = h
	var middle := _area.get_center()
	_platform.position = Vector3(middle.x, -h, middle.y)
	var high := minf(h, BARRIER_HIGH)
	for shape in _barrier_shapes:
		shape.disabled = high < 0.02
		if not shape.disabled:
			(shape.shape as BoxShape3D).size.y = high
			shape.position.y = high / 2.0
	_barrier_look.visible = high >= 0.02
	_barrier_look.scale.y = maxf(high / BARRIER_HIGH, 0.01)
	for chain in _chains:
		chain.visible = h > 0.1
		chain.scale.y = maxf(0.01, h - 0.03)  # Down to just above the platform.
	if _hull:
		_hull.show_open(h / DOORS_OPEN_AT)
	# Hands don't stay on what moves.
	if is_moving():
		_let_go()


## Zero-g hands and the hook's line don't stay on a platform or barrier that moves.
func _let_go() -> void:
	var me: Player = get_tree().get_first_node_in_group("local_player")
	if me and me.is_gripping() and _is_on_it(me.sync_grip_point):
		me.lose_grip()
	if multiplayer.is_server() and Network.is_in_session():
		for item: Item in get_tree().get_nodes_in_group("items"):
			var hook := item as GrapplingHook
			if hook and hook.line_attached and _is_on_it(hook.line_anchor):
				hook.host_detach()


func _is_on_it(at: Vector3) -> bool:
	return _area.grow(BARRIER_THICK + 0.1).has_point(Vector2(at.x, at.z)) \
		and (at.y < BARRIER_HIGH + 0.1 and at.y > -0.05 or absf(at.y - platform_y()) < 1.4 and at.y < -0.05)


func _process(delta: float) -> void:
	# Between the last two ticks, so that it's as smooth as the screen.
	_look.position.y = -(lerpf(_was, _now, Engine.get_physics_interpolation_fraction()) - _now)
	for beacon in _beacons:
		beacon.visible = is_moving()
		if is_moving():
			beacon.rotate_y(delta * 5.0)
	# The bay is only drawn, and only lit, when it can be seen.
	var camera := get_viewport().get_camera_3d()
	_bay.visible = mode != Mode.TOP or camera != null and LoadingBay.holds(camera.global_position)


# --- Building ------------------------------------------------------------------------

func _box_shape(body: Node3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	return shape


func _build_platform() -> void:
	_platform = AnimatableBody3D.new()
	_platform.name = "Platform"
	_platform.collision_layer = 1
	_platform.collision_mask = 0
	_platform.sync_to_physics = false
	add_child(_platform)
	var w := _area.size.x
	var d := _area.size.y
	_box_shape(_platform, Vector3(w, THICK, d), Vector3(0, -THICK / 2.0, 0))
	_look = Node3D.new()
	_look.name = "Look"
	_platform.add_child(_look)
	var kit := WornKit.new(2330)
	var deck := Rect2(-w / 2.0 + 0.02, -d / 2.0 + 0.02, w - 0.04, d - 0.04)
	kit.deck(deck, 0.0, 1.05)
	kit.block("soot", Vector3(w - 0.04, THICK - 0.05, d - 0.04), ShipKit.at(0, -0.035 - (THICK - 0.05) / 2.0, 0))
	for way: float in [-1.0, 1.0]:  # A frame round its sides, striped.
		for side: Array in [[Vector2(w - 0.04, THICK - 0.02), Vector3(0, -THICK / 2.0, way * (d / 2.0 - 0.02)), 0.0 if way > 0.0 else PI],
				[Vector2(d - 0.04, THICK - 0.02), Vector3(way * (w / 2.0 - 0.02), -THICK / 2.0, 0), way * PI / 2.0]]:
			var on := Transform3D(Basis(Vector3.UP, side[2]), side[1])
			kit.plate("gun", side[0], on, 0.012)
			kit.hazard(Vector2(side[0].x - 0.1, THICK - 0.09), on * ShipKit.at(0, 0, 0.012))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var corner := Vector2(x, z) * (Vector2(w, d) / 2.0 - Vector2(0.17, 0.17))
			kit.plate("gun", Vector2(0.24, 0.24), ShipKit.at(corner.x, 0.004, corner.y, Vector3(-PI / 2.0, 0, 0)), 0.008)
			kit.bolts(ShipKit.at(corner.x, 0.012, corner.y, Vector3(-PI / 2.0, 0, 0)), Vector2(0.24, 0.24), 0.05, 0.014)
	kit.stencil("LIFT", ShipKit.at(0, 0.001, 0, Vector3(-PI / 2.0, PI, 0)), 0.26)
	_look.add_child(kit.build("Deck"))


## Four low walls round the hole that rise as the platform goes down.
func _build_barrier() -> void:
	_barrier = StaticBody3D.new()
	_barrier.name = "Barrier"
	_barrier.collision_layer = 1
	_barrier.collision_mask = 0
	add_child(_barrier)
	var middle := _area.get_center()
	var w := _area.size.x
	var d := _area.size.y
	var kit := WornKit.new(2331)
	for way: float in [-1.0, 1.0]:
		for wall: Array in [[Vector3(w + 2.0 * BARRIER_THICK, BARRIER_HIGH, BARRIER_THICK), Vector3(middle.x, 0, middle.y + way * (d + BARRIER_THICK) / 2.0)],
				[Vector3(BARRIER_THICK, BARRIER_HIGH, d), Vector3(middle.x + way * (w + BARRIER_THICK) / 2.0, 0, middle.y)]]:
			var size: Vector3 = wall[0]
			var at: Vector3 = wall[1]
			_barrier_shapes.append(_box_shape(_barrier, size, at + Vector3(0, BARRIER_HIGH / 2.0, 0)))
			var along := Vector3(size.x, 0.0, 0.0) if size.x > size.z else Vector3(0.0, 0.0, size.z)
			var long := along.length()
			var turn := 0.0 if size.x > size.z else PI / 2.0
			var place := Transform3D(Basis(Vector3.UP, turn), at)
			for y: float in [0.3, 0.68]:
				kit.block("gun", Vector3(long, 0.07, 0.05), place * ShipKit.at(0, y, 0))
			kit.block("alloy", Vector3(long, 0.1, BARRIER_THICK - 0.01), place * ShipKit.at(0, BARRIER_HIGH - 0.05, 0))
			for face: float in [-1.0, 1.0]:
				kit.hazard(Vector2(long - 0.06, 0.08), place * Transform3D(Basis(Vector3.UP, 0.0 if face > 0.0 else PI), Vector3(0, BARRIER_HIGH - 0.05, face * (BARRIER_THICK / 2.0 - 0.004))))
			var posts := ceili(long / 0.8)
			for i in posts + 1:
				kit.block("gun", Vector3(0.07, BARRIER_HIGH, BARRIER_THICK), place * ShipKit.at(clampf(long * i / posts - long / 2.0, -long / 2.0 + 0.035, long / 2.0 - 0.035), BARRIER_HIGH / 2.0, 0))
	_barrier_look = Node3D.new()
	_barrier_look.name = "BarrierLook"
	_barrier.add_child(_barrier_look)
	_barrier_look.add_child(kit.build("Walls"))


## The lining between the hold's floor and the bay, the chains the platform hangs from, and
## the turning lamps.
func _build_shaft() -> void:
	var middle := _area.get_center()
	var shaft := StaticBody3D.new()
	shaft.name = "Shaft"
	shaft.collision_layer = 1
	shaft.collision_mask = 0
	add_child(shaft)
	var kit := WornKit.new(2332)
	var w := _area.size.x
	var d := _area.size.y
	for way: float in [-1.0, 1.0]:
		# Under the hold's floor the sides stand further out than the opening, for the doors.
		# (The floor's own cut sides are the hold's to draw.)
		var high := -V2Room.SLAB - SHAFT_BOTTOM
		var y := (SHAFT_BOTTOM - V2Room.SLAB) / 2.0
		for wall: Array in [[Vector3(0.1, high, d), Vector3(middle.x + way * (TRUNK_HALF + 0.05), y, middle.y)],
				[Vector3(2.0 * TRUNK_HALF, high, 0.1), Vector3(middle.x, y, middle.y + way * (d / 2.0 + 0.05))]]:
			_box_shape(shaft, wall[0], wall[1])
			kit.block("gun", wall[0], Transform3D(Basis.IDENTITY, wall[1]))
	add_child(kit.build("Lining"))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var chain := Node3D.new()
			chain.position = Vector3(middle.x + x * (w / 2.0 - 0.03), 0.0, middle.y + z * (d / 2.0 - 0.03))
			chain.rotation.x = PI  # So that scaling Y grows it downward.
			var link := WornKit.new(2333)
			# A meter of it, which stretches with the drop.
			for k in 12:
				var turned := PI / 2.0 if k % 2 == 1 else 0.0
				for side: float in [-1.0, 1.0]:
					link.block("steel", Vector3(0.016, 0.05, 0.016), ShipKit.at(0, (k + 0.5) / 12.0, 0, Vector3(0, turned, 0)) * ShipKit.at(side * 0.028, 0, 0))
				for end: float in [-1.0, 1.0]:
					link.block("steel", Vector3(0.072, 0.012, 0.017), ShipKit.at(0, (k + 0.5) / 12.0 + end * 0.03, 0, Vector3(0, turned, 0)))
			var built := link.build("Chain")
			built.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chain.add_child(built)
			add_child(chain)
			_chains.append(chain)
	_build_guides()


## The rails the platform runs beside, down in the bay, at its four corners.
func _build_guides() -> void:
	var middle := _area.get_center()
	var guides := _post_body("Guides")
	var kit := WornKit.new(2336)
	var high := SHAFT_BOTTOM + DEPTH
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := Vector3(middle.x + x * (_area.size.x / 2.0 + 0.11), -DEPTH + high / 2.0, middle.y + z * (_area.size.y / 2.0 + 0.11))
			_box_shape(guides, Vector3(0.16, high, 0.16), at)
			kit.block("gun", Vector3(0.05, high, 0.14), Transform3D(Basis.IDENTITY, at))
			for face: float in [-1.0, 1.0]:
				kit.block("iron", Vector3(0.16, high, 0.035), Transform3D(Basis.IDENTITY, at + Vector3(0, 0, face * 0.0625)))
			kit.block("alloy", Vector3(0.26, 0.04, 0.26), Transform3D(Basis.IDENTITY, at + Vector3(0, -high / 2.0 + 0.02, 0)))
			for k in 3:
				kit.block("hazard" if k % 2 == 0 else "soot", Vector3(0.175, 0.14, 0.175), Transform3D(Basis.IDENTITY, at + Vector3(0, -high / 2.0 + 0.2 + k * 0.14, 0)))
	guides.add_child(kit.build("Rails"))


func _add_beacon(at: Vector3, under: Node3D) -> void:
	var lamp := Node3D.new()
	lamp.position = at
	var kit := WornKit.new(2337)
	kit.block("gun", Vector3(0.15, 0.06, 0.15), Transform3D(Basis.IDENTITY, at + Vector3(0, -0.07, 0)))
	kit.block("iron", Vector3(0.05, 0.22, 0.05), Transform3D(Basis.IDENTITY, at + Vector3(0, -0.2, 0)))
	under.add_child(kit.build("LampFoot"))
	var dome := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.14
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.16, 0.08)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.16, 0.08)
	glow.emission_energy_multiplier = 3.0
	mesh.material = glow
	dome.mesh = mesh
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(dome)
	for turn: float in [0.0, PI]:
		var beam := SpotLight3D.new()
		beam.light_color = Color(1.0, 0.16, 0.08)
		beam.light_energy = 6.0
		beam.spot_range = 5.0
		beam.spot_angle = 32.0
		beam.rotation = Vector3(-0.25, turn, 0)
		lamp.add_child(beam)
	under.add_child(lamp)
	_beacons.append(lamp)


func _build_buttons() -> void:
	var middle := _area.get_center()
	# On the platform, at the middle of its port side.
	_add_post(_platform, Vector3(-_area.size.x / 2.0 + 0.1, 0, 0), PI / 2.0, "LiftButtonPlatform")
	# In the hold, on the starboard side, outside the barrier.
	var hold := _post_body("HoldPost")
	_add_post(hold, Vector3(middle.x + _area.size.x / 2.0 + 0.3, 0, middle.y), PI / 2.0, "LiftButtonHold")
	_add_post(hold, Vector3(middle.x + _area.size.x / 2.0 + 0.6, -DEPTH, middle.y), PI / 2.0, "LiftButtonBay")


func _post_body(title: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = title
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	return body


## A thin post with the button on it, facing `turn` round from +Z.
func _add_post(body: Node3D, foot: Vector3, turn: float, title: String) -> void:
	_box_shape(body, Vector3(0.09, 1.05, 0.09), foot + Vector3(0, 0.525, 0))
	var kit := WornKit.new(2334)
	kit.block("gun", Vector3(0.08, 1.05, 0.08), Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.525, 0)))
	kit.block("alloy", Vector3(0.16, 0.014, 0.16), Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.007, 0)))
	var built := kit.build(title + "Post")
	(_look if body == _platform else body).add_child(built)
	if body != _platform:  # A lamp on its post, which turns while the lift moves.
		_add_beacon(foot + Vector3(0, 1.36, 0), body)
	var button := LiftButton.new()
	button.lift = self
	button.name = title
	button.title = "Lift"
	button.transform = Transform3D(Basis(Vector3.UP, turn), foot + Vector3(0, 1.17, 0) + Basis(Vector3.UP, turn).z * 0.03)
	body.add_child(button)
	button.changed.connect(_on_button.bind(button))


func _on_button(button: LiftButton) -> void:
	if button.value > 0 and Network.is_in_session() and multiplayer.is_server():
		host_press()
