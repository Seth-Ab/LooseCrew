class_name HandControl
extends StaticBody3D
## A control on a panel that players work by hand: PushButton, ToggleSwitch, TurnKey,
## HandDial and NumberWheel. Its value is a whole number. A new kind extends this
## (or TurnControl, if the mouse turns it) and draws itself.
##
## A tap of E presses a button or flips a switch. The rest are held: E takes hold
## through Player.hold_interact(), one player at a time, and letting go of E ends it.
## The player also loses hold when keeps_hold() turns false.
##
## Authority: the host owns the value and who holds the control, and checks every
## request. It sends both as a reliable RPC on every change, and to a peer when it
## connects. The player's own hand doesn't wait for that: `value` changes at once on
## their peer. The host answers each request, and `value` follows the host again once
## it has answered them all. So late answers never pull the control back while it's
## moving, and a refused request undoes itself.
##
## Whatever a control does should be decided on the host, from `changed` or `value`
## there: the host never shows a value it hasn't agreed to.
##
## Its origin is on the panel, with +Z out of it. Nodes need the same name on every peer.

## The value shown on this peer changed.
signal changed

enum { TAKE, SET, LET_GO }

## How far the holder's eyes may get from it. The host allows more, because it sees
## players a little late.
const HOLD_REACH := 2.1
const HOST_REACH := 2.9
const EYE_HEIGHT := 1.6
## How far off the panel a hand that works it is.
const HAND_OFF := 0.045
## How fast the moving part goes to where it belongs (1/s).
const EASE := 18.0

## What the hint and the plate call it.
@export var title := "Control"
@export var start_value := 0

## What this peer shows. On the host it's always the real value.
var value := 0
## Replicated from the host: the peer holding it, or 0.
var holder := 0

var _host_value := 0
# This peer's requests, and the last one the host answered.
var _asked := 0
var _answered := 0
# Whether this peer's player has their hand on it.
var _mine := false
# Where the moving part is drawn, in steps of the value.
var _at := 0.0


func _ready() -> void:
	value = start_value
	_host_value = start_value
	collision_layer = 1
	collision_mask = 0
	add_to_group("hand_controls")
	_build()
	_at = _goal()
	_pose()
	set_process(false)
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(_on_session_ended)


## Whose hand is on it, as this peer sees it: a peer id, or 0. The player's own shows at once.
func hand() -> int:
	return multiplayer.get_unique_id() if _mine else holder


## The control a player's hand is on, as this peer sees it, or null.
static func held_by(tree: SceneTree, peer: int) -> HandControl:
	for control: HandControl in tree.get_nodes_in_group("hand_controls"):
		if control.hand() == peer:
			return control
	return null


## Where a crewmate's hand goes to work it, in the world.
func hand_place() -> Vector3:
	return to_global(Vector3(0, 0, HAND_OFF))


## How that hand holds it: see CrewGrip.
func hand_hold() -> Dictionary:
	return {"facing": -global_basis.z, "round": true}


## For logs, for example "value 3 holder 1".
func describe() -> String:
	return "value %d holder %d" % [value, holder]


# --- Each kind's own ---------------------------------------------------------------

## Builds its looks and its collision (_solid()).
func _build() -> void:
	pass


## Draws the moving part at _at.
func _pose() -> void:
	pass


## Where the moving part belongs.
func _goal() -> float:
	return value


## The host's word is about to replace what this peer has.
func _on_state(_p_value: int, _p_holder: int) -> void:
	pass


## Whether it takes holding E.
func _is_held_kind() -> bool:
	return false


## Host: the value a request for `to` gives, or -1 to refuse it.
func _result(to: int) -> int:
	return to if to in [0, 1] else -1


## What E does, for the hint.
func _action_hint() -> String:
	return "E: %s" % title


# --- For the player ----------------------------------------------------------------

## All the HUD says while it's aimed at.
func hold_hint() -> String:
	if _is_held_kind() and not _is_free():
		return "%s is using the %s" % [Player.crew_name(holder), title.to_lower()]
	return _action_hint()


func interact(player: Node) -> void:
	if _is_held_kind() and _is_free():
		_mine = true
		_ask(TAKE)
		player.hold_interact(self)
		_wake()


## The player let go of it, or lost hold.
func let_go() -> void:
	_mine = false
	_ask(LET_GO)
	_wake()


## Whether the player, whose hand is on it, still has hold. The host may have given it
## to someone else, or taken it away. Until it has answered, the player keeps it.
func keeps_hold(player: Player) -> bool:
	return (holder == player.peer_id() or _is_waiting()) and _in_reach(player, HOLD_REACH)


func _is_free() -> bool:
	return holder == 0 or holder == multiplayer.get_unique_id()


func _is_waiting() -> bool:
	return _answered < _asked


func _in_reach(player: Player, reach: float) -> bool:
	return (player.global_position + Vector3.UP * EYE_HEIGHT).distance_to(global_position) <= reach


## Shows `to` at once and asks the host for it. The host itself just does it.
func _set_value(to: int) -> void:
	if not multiplayer.is_server():
		_show_value(to)
	_ask(SET, to)


func _ask(what: int, to := 0) -> void:
	if not Network.is_in_session():
		return
	_asked += 1
	if multiplayer.is_server():
		_rpc_ask(what, to, _asked)
	else:
		_rpc_ask.rpc_id(1, what, to, _asked)


# --- Host --------------------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_ask(what: int, to: int, ask: int) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	var ok := false
	match what:
		TAKE:
			ok = _is_held_kind() and holder in [0, peer] and _may_use(peer)
			if ok:
				holder = peer
		SET:
			var result := _result(to)
			ok = result >= 0 and _may_use(peer) and (holder == peer or not _is_held_kind())
			if ok:
				_host_value = result
		LET_GO:
			ok = holder == peer
			if ok:
				holder = 0
	if ok:
		_apply_state.rpc(_host_value, holder, peer, ask)
		return
	if what != LET_GO:  # Whoever lost hold still lets go.
		print("[control] %s denied %d" % [name, peer])
	if sender == 0:
		_apply_state(_host_value, holder, peer, ask)
	else:
		_apply_state.rpc_id(peer, _host_value, holder, peer, ask)


func _may_use(peer: int) -> bool:
	var player := Player.find(get_tree(), peer)
	if player == null or not _in_reach(player, HOST_REACH):
		return false
	var air := LifeSupport.find(get_tree())
	return air == null or air.breathing_of(peer)[0] != LifeSupport.Source.BLACKOUT


## Ends the hold of someone who left, blacked out or was moved away.
func _physics_process(_delta: float) -> void:
	if holder != 0 and multiplayer.is_server() and Network.is_in_session() and not _may_use(holder):
		_apply_state.rpc(_host_value, 0, 0, 0)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, _host_value, holder, 0, 0)


# --- Every peer ----------------------------------------------------------------------

## `by` and `ask` say whose request this answers, or are 0.
@rpc("authority", "call_local", "reliable")
func _apply_state(p_value: int, p_holder: int, by: int, ask: int) -> void:
	_on_state(p_value, p_holder)
	_host_value = p_value
	holder = p_holder
	if by == multiplayer.get_unique_id():
		_answered = ask
	print("[control] %s value %d holder %d" % [name, p_value, p_holder])
	if not _is_waiting():
		_show_value(p_value)
	_wake()


func _show_value(to: int) -> void:
	if to == value:
		return
	value = to
	_wake()
	changed.emit()


func _on_session_ended(_reason: String) -> void:
	holder = 0
	_mine = false
	_asked = 0
	_answered = 0
	_host_value = start_value
	_show_value(start_value)
	_wake()


# --- Looks -----------------------------------------------------------------------------

## Only runs while the moving part is on its way: a resting mesh isn't touched.
func _process(delta: float) -> void:
	var goal := _goal()
	_at = lerpf(_at, goal, 1.0 - exp(-EASE * delta))
	if absf(_at - goal) < 0.002:
		_at = goal
		set_process(false)
	_pose()


func _wake() -> void:
	set_process(true)


## For a part that keeps moving: a shadow would be drawn again every frame.
func _no_shadow(part: Node3D) -> void:
	for mesh: GeometryInstance3D in [part] + part.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What E aims at and hands grip.
func _solid(size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.z = size.z / 2.0
	add_child(shape)


func _plate(kit: ShipKit, size: Vector2) -> void:
	kit.block("dark", Vector3(size.x, size.y, 0.03), ShipKit.at(0, 0, 0.015), 0.01)


## The title, `below` the middle.
func _title(below: float, z := 0.0315) -> void:
	add_child(ShipKit.lettering(title, ShipKit.at(0, -below, z), Vector2(0.17, 0.03), "pale", 800))
