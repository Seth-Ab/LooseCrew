extends Node
## Autoload `Network`. Starts and ends sessions (player-hosted, with the host
## as authority), tracks ping, and owns the simulated-latency setting.
##
## The transport is ENet for local/LAN testing. GodotSteam will replace it for
## internet invites and relay without changing anything above this layer.

## Host only: a player needs spawning. The host's own player is peer 1.
signal player_joined(peer_id: int)
## Host only: a player left and should be removed.
signal player_left(peer_id: int)
signal session_started
signal session_ended(reason: String)

const DEFAULT_PORT := 24555
const MAX_PLAYERS := 4
const DEFAULT_SIMULATED_LATENCY_MS := 120
const DEFAULT_SIMULATED_JITTER_MS := 30
const PING_INTERVAL_S := 1.0

## Round-trip time in ms to each remote peer, including simulated delay.
var pings_ms := {}
var simulated_latency_ms := 0
var simulated_jitter_ms := 0

var _latency_peer: SimulatedLatencyPeer
var _in_session := false
var _ping_timer := 0.0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(func() -> void: _end_session("Couldn't connect to the host."))
	multiplayer.server_disconnected.connect(func() -> void: _end_session("The host ended the session."))


func _exit_tree() -> void:
	# Quitting: close quietly. Don't emit session_ended, because listeners may
	# already be gone.
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	_latency_peer = null


func host(port := DEFAULT_PORT) -> Error:
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		return err
	_use_peer(enet)
	print("[net] hosting on port %d" % port)
	_in_session = true
	session_started.emit()
	player_joined.emit(1)
	return OK


func join(address: String, port := DEFAULT_PORT) -> Error:
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_client(address, port)
	if err != OK:
		return err
	_use_peer(enet)
	print("[net] connecting to %s:%d" % [address, port])
	return OK


func leave() -> void:
	_end_session("")


func is_in_session() -> bool:
	return _in_session


func set_simulated_latency(delay_ms: int, jitter_ms := DEFAULT_SIMULATED_JITTER_MS) -> void:
	simulated_latency_ms = maxi(delay_ms, 0)
	simulated_jitter_ms = jitter_ms if simulated_latency_ms > 0 else 0
	_apply_latency()


func toggle_simulated_latency() -> void:
	set_simulated_latency(0 if simulated_latency_ms > 0 else DEFAULT_SIMULATED_LATENCY_MS)


func _use_peer(transport: MultiplayerPeer) -> void:
	_latency_peer = SimulatedLatencyPeer.new(transport)
	_apply_latency()
	multiplayer.multiplayer_peer = _latency_peer


func _apply_latency() -> void:
	if _latency_peer:
		_latency_peer.delay_ms = simulated_latency_ms
		_latency_peer.jitter_ms = simulated_jitter_ms


func _end_session(reason: String) -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_latency_peer = null
	pings_ms.clear()
	var was_in_session := _in_session
	_in_session = false
	if reason != "":
		print("[net] session ended: %s" % reason)
	if was_in_session or reason != "":
		session_ended.emit(reason)


func _on_connected_to_server() -> void:
	print("[net] connected as peer %d" % multiplayer.get_unique_id())
	_in_session = true
	session_started.emit()


func _on_peer_connected(peer_id: int) -> void:
	print("[net] peer connected: %d" % peer_id)
	if multiplayer.is_server():
		if _latency_peer.inner is ENetMultiplayerPeer:
			_open_throttle((_latency_peer.inner as ENetMultiplayerPeer).get_peer(peer_id))
		player_joined.emit(peer_id)


## Keeps ENet from dropping unreliable packets, in either direction (ENet tells the other
## end). Its throttle closes when round trips get longer, not when a connection is full. So
## a busy computer or uneven Wi-Fi lost position updates for up to a third of a second,
## and a connection that really was too slow was spared nothing (#151).
func _open_throttle(peer: ENetPacketPeer) -> void:
	# The last one is how fast it closes: not at all. The first two are ENet's own.
	peer.throttle_configure(5000, 2, 0)


func _on_peer_disconnected(peer_id: int) -> void:
	print("[net] peer disconnected: %d" % peer_id)
	pings_ms.erase(peer_id)
	if multiplayer.is_server():
		player_left.emit(peer_id)


func _process(delta: float) -> void:
	if not _in_session:
		return
	_ping_timer += delta
	if _ping_timer < PING_INTERVAL_S:
		return
	_ping_timer = 0.0
	var now := Time.get_ticks_msec()
	if multiplayer.is_server():
		for peer_id in multiplayer.get_peers():
			_ping.rpc_id(peer_id, now)
	else:
		_ping.rpc_id(1, now)


@rpc("any_peer", "unreliable")
func _ping(sent_ms: int) -> void:
	_pong.rpc_id(multiplayer.get_remote_sender_id(), sent_ms)


@rpc("any_peer", "unreliable")
func _pong(sent_ms: int) -> void:
	pings_ms[multiplayer.get_remote_sender_id()] = Time.get_ticks_msec() - sent_ms
