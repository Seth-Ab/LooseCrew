class_name V2Doors
extends Node3D
## The doors of the Jerry-Rig v2 (docs/SHIP_V2.md, Doors): one V2Door in every framed doorway of
## the layout, built when the ship loads, in the layout's order. Two kinds:
##   - By itself: opens while someone is near on either side, and closes behind them.
##   - By hand: a tap of E opens or closes it, also with something in hand, and it stays so.
##
## Authority: the host owns which doors are open, and sends all of them in one reliable RPC on
## every change, and to a peer when it connects. Nothing closes while a player, a loose item, a
## hose, a hook's line or two linked crewmates are in the doorway. If something gets in while
## the leaves are moving, the host opens the door again.
##
## A player's own peer doesn't wait for the host: a door opens at once for its own player who
## comes near, and for a tap of E, until the host has answered.

## How near someone has to be, from the wall and to the side of the opening. At 5 m/s the door
## is open before they get there.
const NEAR := 2.2
const NEAR_ASIDE := 0.8
const NEAR_BELOW := 1.0
## How long after the last one has gone it closes.
const LINGER_S := 0.6
## How far from the player's eyes the host lets a door be worked. It sees players a little late.
const HOST_REACH := 2.9
const EYE_HEIGHT := 1.6

var doors: Array[V2Door] = []

## Replicated from the host: a bit per door, 1 for open.
var _state := 0
# Host: how long nobody has been near each door (s).
var _alone: Array[float] = []
# This peer's requests that the host hasn't answered: door number -> [open, number of the request].
var _mine := {}
var _asked := 0


static func find(tree: SceneTree) -> V2Doors:
	return tree.get_first_node_in_group("v2_doors")


func _ready() -> void:
	add_to_group("v2_doors")
	for data: Dictionary in V2Layout.data.doors:
		if data.opens == "always":
			continue
		var door := V2Door.new()
		door.setup(data)
		door.worn = [data.from, data.to].any(_is_dressed)
		door.name = "%sTo%s%d" % [data.from.to_pascal_case(), data.to.to_pascal_case(), doors.size() + 1]
		add_child(door)
		if door.by_hand:
			door.body.used.connect(_use.bind(doors.size()))
		doors.append(door)
		_alone.append(0.0)
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(_on_session_ended)


func _is_dressed(room: String) -> bool:
	return get_node("../Rooms").get_children().any(func(one: V2Room) -> bool: return one.room == room and one.is_dressed())


## Whether the host has it open. The door itself (V2Door.open) can be ahead of that here.
func is_open(number: int) -> bool:
	return _state & (1 << number) != 0


## The number of the door between two rooms, the `which`-th if there are several, or -1.
func number_of(a: String, b: String, which := 0) -> int:
	for i in doors.size():
		if (doors[i].from == a and doors[i].to == b) or (doors[i].from == b and doors[i].to == a):
			if which == 0:
				return i
			which -= 1
	return -1


## For logs and tests: which are open as this peer shows them.
func describe() -> String:
	var open := doors.filter(func(door: V2Door) -> bool: return door.open)
	return "open: %s%s" % [", ".join(open.map(func(door: V2Door) -> String: return door.name)),
		"" if is_settled() else " (moving)"]


func is_settled() -> bool:
	return _mine.is_empty() and not doors.any(func(door: V2Door) -> bool: return door.is_moving())


# --- Host -----------------------------------------------------------------------------------

## Host only. Says whether it's now so: a door with something in it can't be closed.
func host_set(number: int, open: bool) -> bool:
	if not multiplayer.is_server():
		return false
	if open == is_open(number):
		return true
	if not open and not doors[number].is_clear(V2Door.HOST_CLEARANCE):
		return false
	_apply_state.rpc(_state ^ (1 << number))
	return true


## Host only. For tests: those that open by themselves close again in a session.
func host_set_all(open: bool) -> void:
	for i in doors.size():
		host_set(i, open)


func _host_tick(delta: float) -> void:
	var people := get_tree().get_nodes_in_group("players")
	for i in doors.size():
		var door := doors[i]
		if not is_open(i):
			# On its way, and something got in.
			if not door.is_shut() and not door.is_clear(V2Door.HOST_CLEARANCE) \
					or not door.by_hand and people.any(_is_near.bind(door)):
				host_set(i, true)
		elif not door.by_hand:
			_alone[i] = 0.0 if people.any(_is_near.bind(door)) else _alone[i] + delta
			if _alone[i] > LINGER_S:
				host_set(i, false)


## Whoever holds on to a leaf, by hand or by the hook's line, holds nothing once it moves away.
func _host_let_lines_go() -> void:
	for item: Item in get_tree().get_nodes_in_group("items"):
		var hook := item as GrapplingHook
		if hook and hook.line_attached and doors.any(func(door: V2Door) -> bool: return not door.is_shut() and door.holds(hook.line_anchor)):
			hook.host_detach()


@rpc("any_peer", "reliable")
func _rpc_ask(number: int, open: bool, ask: int) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	var player := Player.find(get_tree(), peer)
	if number < 0 or number >= doors.size() or not doors[number].by_hand or player == null or player.is_blacked_out() \
			or doors[number].distance_to(player.global_position + Vector3.UP * EYE_HEIGHT) > HOST_REACH \
			or not host_set(number, open):
		print("[door] denied %d door %d" % [peer, number])
	if sender != 0:
		_rpc_answer.rpc_id(sender, ask)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, _state, true)


# --- Every peer ------------------------------------------------------------------------------

## A tap of E on a door for hands. It moves at once here, and goes back if the host says no.
func _use(number: int) -> void:
	if not Network.is_in_session():
		return
	var open := not doors[number].open
	if multiplayer.is_server():
		_rpc_ask(number, open, 0)
		return
	_asked += 1
	_mine[number] = [open, _asked]
	_rpc_ask.rpc_id(1, number, open, _asked)


## It comes after the state that the request led to.
@rpc("authority", "reliable")
func _rpc_answer(ask: int) -> void:
	for number: int in _mine.keys():
		if _mine[number][1] <= ask:
			_mine.erase(number)


## `at_once` is for a peer that has just joined.
@rpc("authority", "call_local", "reliable")
func _apply_state(state: int, at_once := false) -> void:
	for i in doors.size():
		if (state ^ _state) & (1 << i):
			print("[door] %s %s" % [doors[i].name, "opens" if state & (1 << i) else "closes"])
	_state = state
	if at_once:
		for i in doors.size():
			doors[i].jump(is_open(i))
	_move_doors()


func _on_session_ended(_reason: String) -> void:
	_mine.clear()
	_state = 0
	for door in doors:
		door.jump(false)


func _physics_process(delta: float) -> void:
	if not Network.is_in_session():
		return
	if multiplayer.is_server():
		_host_tick(delta)
		_host_let_lines_go()
	_move_doors()
	var me: Player = get_tree().get_first_node_in_group("local_player")
	if me and me.is_gripping() and doors.any(func(door: V2Door) -> bool: return door.takes_away(me.sync_grip_point)):
		me.lose_grip()


func _move_doors() -> void:
	var me: Player = get_tree().get_first_node_in_group("local_player")
	for i in doors.size():
		var open := is_open(i)
		if _mine.has(i):
			open = _mine[i][0]
		elif not doors[i].by_hand and not open:
			open = me != null and _is_near(me, doors[i])
		doors[i].open = open


## Whether someone stands or drifts close enough for a door to open by itself: in one of its
## two rooms, and not on the other deck.
func _is_near(player: Player, door: V2Door) -> bool:
	var feet := door.to_local(player.global_position)
	if absf(feet.z) > NEAR or absf(feet.x) > door.width / 2.0 + NEAR_ASIDE or feet.y < -NEAR_BELOW or feet.y > door.height:
		return false
	var at := Vector2(player.global_position.x, player.global_position.z)
	return Geometry2D.is_point_in_polygon(at, V2Layout.outline(door.from)) or Geometry2D.is_point_in_polygon(at, V2Layout.outline(door.to))
