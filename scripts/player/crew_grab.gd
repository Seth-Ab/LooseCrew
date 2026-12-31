class_name CrewGrab
extends Node
## A player's hold on a drifting crewmate (the "Grab" node of a Player). With gravity
## off and an empty hand, holding Grip on a crewmate in reach grabs them, and letting go
## releases them. The two are then linked and move as one.
##
## Who holds whom: the host decides. `target` lives on the grabber's node, changes by
## reliable RPC on every peer, and goes to a peer that joins later. The grabber asks
## (ask()) and waits for the answer. Letting go shows at once on the grabber's own peer.
## A player holds one crewmate at most, is held by one at most, and never both, so there
## are no chains. The host ends the link when either player leaves or blacks out, and
## when gravity comes on.
##
## Who moves: each peer still simulates only its own player. One of the two leads, and
## the other's peer follows it with a spring (follow()). The leader never reacts to the
## follower's position (except in hold_back()), so latency can't make the pair swing
## back and forth. Everyone works out who leads from both players' rank(), which is
## replicated as Player.sync_tow_rank:
##   - Whoever holds on to the ship (a grip, or the contract terminal) leads.
##   - Otherwise whoever last did something that moves the pair does: the grab itself, a
##     grip, a pulse, the jetpack or the grappling hook. That's a counter, `claim`.
## So after one of them pushes off, they lead the drift, and nothing is handed over.
##
## Drawing: the follower replicates where it is relative to the leader as its own peer
## sees them (Player.sync_tow, sync_tow_offset). Other peers draw it there, from the
## leader as they see it. So the two stay together on every screen, whatever the latency
## (Player._place_remote()).

## Added to the rank of a player who holds on to the ship.
const ANCHORED := 1 << 20
## Where the grabber holds a crewmate's chest, from the grabber's eyes: at arm's length,
## to the right, so they don't fill the view. And both heights above the feet.
const HOLD := Vector3(0.7, -0.2, -0.7)
const EYES := 1.6
const CHEST := 1.25
## Distance between the two players' feet that the spring keeps.
const ARM := 1.0
## From this distance the held player is pulled at the grabber, rather than to the
## grabber's side, and from the second one only at the grabber. That gets them round a
## door frame.
const TRAIL_FROM := 1.25
const TRAIL_FULL := 1.6
## The leader can't get further away than this from a follower who's stuck.
const STRETCH := 1.8
## How long a new follower gets to come closer than that.
const STRETCH_GRACE_S := 1.5
## Spring speed per meter (1/s), its top speed (m/s) and how fast it takes over the
## velocity (1/s). At 4 * PULL it's critically damped: it doesn't overshoot.
const PULL := 5.0
const PULL_SPEED := 3.0
const RESPONSE := 20.0
## The held player goes round the grabber in steps of at most this, not through them.
const SWING := deg_to_rad(40.0)

## The crewmate this player holds (a peer id), or 0. Host-owned.
var target := 0
## Owning peer: when this player last took the lead (see rank()).
var claim := 0

# Owning peer: waiting for the host's answer, and let go before the host said so.
var _asking := false
var _letting_go := false
# Seconds this player has led a follower who's still too far away.
var _far_s := 0.0

@onready var _player: Player = get_parent()


func _ready() -> void:
	if multiplayer.is_server():
		multiplayer.peer_connected.connect(_on_peer_connected)
		Network.player_left.connect(_on_player_left)
		GameState.gravity_changed.connect(_on_gravity_changed)


# --- Who holds whom, as this peer sees it --------------------------------------

## The crewmate this player holds, or null.
func held() -> Player:
	return null if target == 0 or _letting_go else Player.find(get_tree(), target)


## The crewmate who holds this player, or null.
func holder() -> Player:
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player != _player and player.grab.held() == _player:
			return player
	return null


## The crewmate at the other end of the link, or null.
func partner() -> Player:
	var mate := held()
	return mate if mate else holder()


## Whether a crewmate has this player's hand, or is about to.
func is_busy() -> bool:
	return _asking or (target != 0 and not _letting_go)


# --- Asking (owning peer) --------------------------------------------------------

func ask(peer: int) -> void:
	if _asking or target != 0:
		return
	_asking = true
	if multiplayer.is_server():
		_host_grab(peer)
	else:
		_rpc_ask.rpc_id(1, peer)


## Lets go of the crewmate, or of one the host hasn't answered about yet.
func let_go() -> void:
	if not is_busy() or (_asking and _letting_go):
		return
	_part()
	_letting_go = true
	if multiplayer.is_server():
		host_end("let go")
	else:
		_rpc_let_go.rpc_id(1)


# --- Host --------------------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_ask(peer: int) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == _player.peer_id():
		_host_grab(peer)


@rpc("any_peer", "reliable")
func _rpc_let_go() -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == _player.peer_id():
		host_end("let go")


func _host_grab(peer: int) -> void:
	var mate := Player.find(get_tree(), peer)
	var problem := _problem(mate)
	if problem != "":
		print("[grab] %s denied %s: %s" % [_player.name, peer, problem])
		if _player.is_multiplayer_authority():
			_denied()
		else:
			_rpc_denied.rpc_id(_player.peer_id())
		return
	# They share their momentum. Someone holding on to the ship stops both.
	var shared := (_player.current_velocity() + mate.current_velocity()) / 2.0
	_apply_link.rpc(peer, Vector3.ZERO if mate.grab.is_anchored() else shared)


## Why this player can't grab `mate`, or "".
func _problem(mate: Player) -> String:
	if mate == null or mate == _player:
		return "no such crewmate"
	if GameState.gravity_on:
		return "gravity is on"
	if target != 0 or _player.held_item():
		return "hand is full"
	if holder():
		return "is held"
	if mate.grab.target != 0:
		return "they hold someone"
	if mate.grab.holder():
		return "they are held"
	if _is_out(_player) or _is_out(mate):
		return "blacked out"
	if BallTurret.of(_player) or BallTurret.of(mate):
		return "in a ball turret"
	if _player.global_position.distance_to(mate.global_position) > Item.HOST_REACH:
		return "out of reach"
	return ""


func _is_out(player: Player) -> bool:
	var air := LifeSupport.find(get_tree())
	return air != null and air.breathing_of(player.peer_id())[0] == LifeSupport.Source.BLACKOUT


## Host only. Ends this player's hold on a crewmate, if any.
func host_end(reason: String) -> void:
	if multiplayer.is_server() and target != 0:
		_apply_end.rpc(reason)


## Host only. Ends the link this player is in, whichever end it's at.
func host_end_link(reason: String) -> void:
	host_end(reason)
	var by := holder()
	if by:
		by.grab.host_end(reason)


func _on_gravity_changed(on: bool) -> void:
	if on and Network.is_in_session():
		host_end("gravity came on")


func _on_player_left(peer: int) -> void:
	if peer == target or peer == _player.peer_id():
		host_end("%s left" % peer)


func _on_peer_connected(peer: int) -> void:
	if target != 0:
		_apply_link.rpc_id(peer, target, Vector3.ZERO)


# --- Applied on every peer -----------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func _apply_link(peer: int, shared: Vector3) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	target = peer
	_asking = false
	print("[grab] %s holds %d" % [_player.name, peer])
	for player: Player in [_player, Player.find(get_tree(), peer)]:
		if player and player.is_multiplayer_authority() and not player.grab.is_anchored():
			player.velocity = shared
	if _player.is_multiplayer_authority():
		take_lead(true)


@rpc("any_peer", "call_local", "reliable")
func _apply_end(reason: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_part()
	print("[grab] %s let go of %d: %s" % [_player.name, target, reason])
	target = 0
	_letting_go = false


@rpc("any_peer", "reliable")
func _rpc_denied() -> void:
	if multiplayer.get_remote_sender_id() == 1:
		_denied()


func _denied() -> void:
	_asking = false
	_letting_go = false


## Leaves whichever of the two is following, if it's this peer's player, with the
## velocity they shared, without what the spring added.
func _part() -> void:
	var mate := held()
	for player: Player in [_player, mate]:
		if player and player.is_multiplayer_authority() and player.following:
			player.velocity = player.following.current_velocity()
			player.following = null


# --- Who leads -------------------------------------------------------------------------

## Whether this player holds on to the ship.
func is_anchored() -> bool:
	return rank() >= ANCHORED


func rank() -> int:
	if not _player.is_multiplayer_authority():
		return _player.sync_tow_rank
	return claim + (ANCHORED if _player.holds_on() else 0)


## Owning peer. Who this player has to follow right now, or null. On a tie the held
## player leads: until it hears that the grabber took the lead, it drifts on with the
## velocity they share.
func leader() -> Player:
	var mate := partner()
	if mate == null or is_anchored():
		return null
	var ahead := mate.grab.rank() - rank()
	return mate if ahead > 0 or (ahead == 0 and mate == held()) else null


## Owning peer. Makes this player the leader. False if the crewmate is holding on to the
## ship, so nothing this player does moves them, unless `anyway`.
func take_lead(anyway := false) -> bool:
	var mate := partner()
	if mate == null:
		return true
	if mate.grab.is_anchored() and not anyway:
		return false
	if leader() or anyway:
		claim = maxi(claim, mate.grab.rank() % ANCHORED) + 1
	return true


# --- Moving together (owning peer) -------------------------------------------------------

## The follower's next velocity: the leader's, plus a spring. A held player goes to the
## grabber's side. A grabber only keeps the distance, so looking around doesn't move
## them.
func follow(mate: Player, velocity: Vector3, delta: float) -> Vector3:
	var away := _player.global_position - mate.global_position
	var distance := away.length()
	var to := Vector3.ZERO
	if mate.grab.held() == _player:
		var hold := mate.hold_offset()
		var side := _swing_toward(away, hold) - away
		to = side.lerp(-away, smoothstep(TRAIL_FROM, TRAIL_FULL, distance))
	elif distance > ARM or (distance < ARM * 0.6 and distance > 0.001):
		to = away / distance * ((ARM if distance > ARM else ARM * 0.6) - distance)
	var wanted := mate.current_velocity() + (to * PULL).limit_length(PULL_SPEED)
	return velocity.lerp(wanted, 1.0 - exp(-RESPONSE * delta))


## `hold`, or a point on the way there round the grabber if it's on their other side.
func _swing_toward(away: Vector3, hold: Vector3) -> Vector3:
	if away.length() < 0.1 or away.angle_to(hold) <= SWING:
		return hold
	var axis := away.cross(hold)
	if axis.length() < 0.01:
		axis = Vector3.UP if absf(away.normalized().y) < 0.9 else Vector3.RIGHT
	return away.normalized().rotated(axis.normalized(), SWING) * hold.length()


## The leader's velocity, without the part that would leave behind a follower who's
## stuck (at a door frame, say).
func hold_back(velocity: Vector3, delta: float) -> Vector3:
	var mate := partner()
	if mate == null or mate.sync_tow != _player.peer_id():
		_far_s = 0.0
		return velocity
	if mate.sync_tow_offset.length() < STRETCH:
		_far_s = STRETCH_GRACE_S
		return velocity
	_far_s += delta
	if _far_s < STRETCH_GRACE_S:
		return velocity
	var out := -mate.sync_tow_offset.normalized()
	return velocity - out * maxf(velocity.dot(out), 0.0)
