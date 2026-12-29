class_name LifeSupport
extends Node
## Cabin air and personal breathing aboard the ship. The host owns all of it.
##
## Air model (M2): one cabin pool for the whole ship. It runs down while any
## oxygen recycler is failed and recovers while they all work. The bridge still
## names where the fault is, from the failed system's compartment.
##
## Breathing: a player breathes cabin air while there is any. Once it's gone
## they breathe from the air tank on their back, and with no tank (or an empty
## one) they hold their breath for BREATH_HOLD_S. Then they black out: the
## screen fades, they drop what's in their hand, and they wake at a respawn point
## with a fresh breath. The worn tank stays on. Nothing else is lost.
##
## Replication: the host sends the cabin level, its rate and every player's
## breathing status (source and seconds left) as a reliable RPC whenever the
## rate or anyone's source changes, once a second besides, and to a peer as
## soon as it joins. Clients extrapolate between updates: the cabin level along
## its rate, and seconds left down by the time passed. (Not unreliable: those
## packets can be lost, and a frozen countdown on the bridge would mislead the crew.)
## Blackouts go out as reliable RPCs too. Air tank levels travel with the
## tanks (see AirTank).

enum Source { CABIN, TANK, HOLDING, BLACKOUT }

const SOURCE_NAMES := ["cabin", "tank", "holding breath", "blacked out"]
## Full cabin to empty while a recycler is down.
const CABIN_AIR_DURATION_S := 120.0
## Empty cabin to full while the recyclers work.
const CABIN_RECOVERY_S := 30.0
## How long a player lasts with no air to breathe.
const BREATH_HOLD_S := 15.0
## From the blackout until the player breathes again. The owning peer fades
## out, moves the player to the bridge and fades back in over this time.
const BLACKOUT_S := 3.0
## Seconds between updates when nothing changes.
const RESYNC_INTERVAL_S := 1.0
const MAX_LEAD_S := 2.0

## Host only. Scales every air duration above except BLACKOUT_S, and the air
## tanks' capacity. Set by --air-scale so the headless test can run a whole
## emergency in seconds.
static var time_scale := 1.0

## A node whose Marker3D children are where blacked-out players wake up.
@export var respawn_points: NodePath
## Where that is, for the words on the black screen.
@export var wake_place := "on the bridge"

## Host: authoritative. Clients: the last sample (see cabin_air_now()).
var cabin_air := 1.0
## Change per second, as a fraction. 0 when full or empty.
var cabin_rate := 0.0
## peer id -> [Source, seconds left of that source (-1 if it doesn't run out)]
var breathing := {}

var _sample_ms := 0
# Host only.
var _breath := {}
var _blackout_until_ms := {}
var _resync_timer := 0.0
var _sent_key := ""
var _respawn_index := 0


static func find(tree: SceneTree) -> LifeSupport:
	return tree.get_first_node_in_group("life_support") as LifeSupport


## Every ship system that's down right now, as this peer knows it.
static func failed_systems(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("ship_systems").filter(
		func(system: Node) -> bool: return system.is_failed())


func _ready() -> void:
	add_to_group("life_support")
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.player_left.connect(_on_player_left)
	Network.session_ended.connect(_on_session_ended)


## The cabin level now. Clients extrapolate the host's last sample by its age
## plus the one-way latency.
func cabin_air_now() -> float:
	if multiplayer.is_server():
		return cabin_air
	return clampf(cabin_air + cabin_rate * _lead(), 0.0, 1.0)


## Clients: how far the host's time has moved on since the last update.
func _lead() -> float:
	var lead: float = (Time.get_ticks_msec() - _sample_ms) / 1000.0 + Network.pings_ms.get(1, 0) / 2000.0
	return minf(lead, MAX_LEAD_S)


## Seconds until the cabin air runs out at the current rate, or INF if it
## isn't running down.
func cabin_seconds_left() -> float:
	return INF if cabin_rate >= 0.0 else cabin_air_now() / -cabin_rate


## [Source, seconds left] for a player. Seconds left is -1 when the source
## doesn't run out.
func breathing_of(peer_id: int) -> Array:
	var status: Array = breathing.get(peer_id, [Source.CABIN, -1.0])
	if multiplayer.is_server() or status[1] < 0.0:
		return status
	return [status[0], maxf(status[1] - _lead(), 0.0)]


func describe() -> String:
	var failed := failed_systems(get_tree())
	var text := "cabin %.1f%% rate %+.2f%%/s alarm %s" % [cabin_air_now() * 100.0,
		cabin_rate * 100.0, "on" if not failed.is_empty() else "off"]
	for system: Node in failed:
		text += ", %s failed in %s (%s)" % [system.system_name, system.compartment, system.fault]
	return text


# --- Host simulation ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	var down := failed_systems(get_tree()).any(
		func(system: Node) -> bool: return system is OxygenRecycler)
	var rate := -1.0 / (CABIN_AIR_DURATION_S * time_scale) if down \
		else 1.0 / (CABIN_RECOVERY_S * time_scale)
	var before := cabin_air
	cabin_air = clampf(cabin_air + rate * delta, 0.0, 1.0)
	cabin_rate = 0.0 if (rate > 0.0 and cabin_air >= 1.0) or (rate < 0.0 and cabin_air <= 0.0) \
		else rate
	if before > 0.0 and cabin_air <= 0.0:
		print("[air] cabin air ran out")
	elif before < 1.0 and cabin_air >= 1.0:
		print("[air] cabin air full")
	for player: Player in get_tree().get_nodes_in_group("players"):
		_breathe(player, delta)
	# Send when what clients extrapolate from changes, and once a second.
	var key := "%f %s" % [cabin_rate, breathing.keys().map(
		func(peer: int) -> String: return "%d:%d" % [peer, breathing[peer][0]])]
	_resync_timer += delta
	if key != _sent_key or _resync_timer >= RESYNC_INTERVAL_S:
		_sent_key = key
		_resync_timer = 0.0
		_sync.rpc(cabin_air, cabin_rate, breathing)


func _breathe(player: Player, delta: float) -> void:
	var peer := player.peer_id()
	var hold := BREATH_HOLD_S * time_scale
	if _blackout_until_ms.has(peer):
		if Time.get_ticks_msec() < _blackout_until_ms[peer]:
			breathing[peer] = [Source.BLACKOUT, -1.0]
			return
		_blackout_until_ms.erase(peer)
		_breath[peer] = hold
	if cabin_air > 0.0:
		_breath[peer] = hold
		breathing[peer] = [Source.CABIN, -1.0]
		return
	var tank := player.worn_item() as AirTank
	if tank and not tank.is_empty():
		tank.host_drain(delta / time_scale)
		_breath[peer] = hold
		breathing[peer] = [Source.TANK, tank.air * tank.capacity_s * time_scale]
		return
	var left: float = _breath.get(peer, hold) - delta
	_breath[peer] = left
	breathing[peer] = [Source.HOLDING, maxf(left, 0.0)]
	if left <= 0.0:
		_host_black_out(player)


func _host_black_out(player: Player) -> void:
	var peer := player.peer_id()
	_blackout_until_ms[peer] = Time.get_ticks_msec() + int(BLACKOUT_S * 1000.0)
	breathing[peer] = [Source.BLACKOUT, -1.0]
	var held := player.held_item()
	if held:
		held.host_drop()
	player.grab.host_end_link("blackout")
	_apply_black_out.rpc(peer, _next_respawn())


func _next_respawn() -> Vector3:
	var parent := get_node_or_null(respawn_points)
	if parent == null or parent.get_child_count() == 0:
		return Vector3.ZERO
	var points := parent.get_children()
	_respawn_index = (_respawn_index + 1) % points.size()
	return points[_respawn_index].global_position


# --- Applied on every peer ----------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_black_out(peer_id: int, wake_at: Vector3) -> void:
	print("[air] blackout %d (%s), waking at %s" % [peer_id, Player.peer_label(peer_id),
		wake_at.snappedf(0.01)])
	var player := Player.find(get_tree(), peer_id)
	if player and player.is_multiplayer_authority():
		player.black_out(wake_at)


@rpc("authority", "reliable")
func _sync(air: float, rate: float, status: Dictionary) -> void:
	cabin_air = air
	cabin_rate = rate
	breathing = status
	_sample_ms = Time.get_ticks_msec()


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_sync.rpc_id(peer_id, cabin_air, cabin_rate, breathing)


func _on_player_left(peer_id: int) -> void:
	breathing.erase(peer_id)
	_breath.erase(peer_id)
	_blackout_until_ms.erase(peer_id)


func _on_session_ended(_reason: String) -> void:
	cabin_air = 1.0
	cabin_rate = 0.0
	breathing.clear()
	_breath.clear()
	_blackout_until_ms.clear()
	_sent_key = ""
