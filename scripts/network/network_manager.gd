extends Node
## Autoload `Network`. Starts and ends sessions (player-hosted, with the host
## as authority), tracks ping, and owns the simulated-latency setting.
##
## The transport is ENet for local/LAN testing. GodotSteam will replace it for
## internet invites and relay without changing anything above this layer.
##
## A joining player first sends the host its crew id (CrewId) and its world's name, and only
## counts as connected once the host lets it in. Until then nobody gets peer_connected for
## it, so no other script sends it anything. A refused one is told why and never gets that far.

## Host only: a player needs spawning. The host's own player is peer 1.
signal player_joined(peer_id: int)
## Host only: a player left and should be removed.
signal player_left(peer_id: int)
signal session_started
## The session is about to end, and everything is still there. Not when the game quits.
signal session_ending
signal session_ended(reason: String)

const DEFAULT_PORT := 24555
## The biggest crew, the host included. A ship can have room for fewer: see `places`.
const MAX_PLAYERS := 6
## How many more can be connected than fit aboard, so that whoever comes when the ship is
## full can be told so. Past that they only see that the connection failed.
const WAITING_ROOM := 4
const DEFAULT_SIMULATED_LATENCY_MS := 120
const DEFAULT_SIMULATED_JITTER_MS := 30
const PING_INTERVAL_S := 1.0
## The ping is the median of this many answers. Two that waited out a stall, on either end,
## change nothing, and a lasting change shows after the third.
const PING_ANSWERS := 5
## How long a joining player may take to be let in. It's longer than the engine's 3 s, for
## a slow connection or a computer that's still loading.
const JOIN_TIMEOUT_S := 10.0
## Why the host doesn't let someone in: what it sends, and what the player is told. Two
## lines of the menu at most, or it doesn't fit the smallest screen.
const REFUSALS := {
	"taken": "You're already aboard: someone here has your crew id. Lost the connection? Try again soon.",
	"no-id": "The host couldn't tell who you are. Do you both have the same version of the game?",
	"full": "The ship is full: every place aboard is taken. Try again when someone has left.",
	"ship": "The host is aboard another ship. Start the game with the same --world as the host.",
}

## Host only: how many players fit aboard, the host included. scripts/main.gd sets it to
## the world's start points, up to MAX_PLAYERS.
var places := MAX_PLAYERS
## The name of the world this peer has loaded (WORLDS in scripts/main.gd), which everyone in
## a session must share. scripts/main.gd sets it.
var world := ""
## Round-trip time in ms to each remote peer, including simulated delay: the median of the
## last PING_ANSWERS answers, so one late answer doesn't show. It's there from the first.
var pings_ms := {}
## Those answers, by peer (ms), the newest last. For tests: anything else goes by pings_ms.
var ping_answers := {}
var simulated_latency_ms := 0
var simulated_jitter_ms := 0

var _latency_peer: SimulatedLatencyPeer
var _in_session := false
var _ping_timer := 0.0
# Host only: the crew id of each player, by peer id.
var _crew_ids := {}
# While joining: where, when to give up on an answer (0 for never), and whether one came.
var _joining := ""
var _give_up_ms := 0
var _answered := false


func _ready() -> void:
	CrewId.mine()  # Makes one on the first start.
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = _on_auth_received
	api.auth_timeout = JOIN_TIMEOUT_S
	api.peer_authenticating.connect(_on_peer_authenticating)
	api.peer_authentication_failed.connect(_on_peer_authentication_failed)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(func() -> void: _end_session(_no_connection()))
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
	var err := enet.create_server(port, MAX_PLAYERS - 1 + WAITING_ROOM)
	if err != OK:
		return err
	_use_peer(enet)
	print("[net] hosting on port %d" % port)
	_crew_ids = {1: CrewId.mine()}
	print("[net] peer 1 is crew member %s" % CrewId.tag(_crew_ids[1]))
	_in_session = true
	session_started.emit()
	player_joined.emit(1)
	return OK


## Without an answer, it ends after `give_up_s`, or when the engine gives up (about half a
## minute) if that's 0.
func join(address: String, port := DEFAULT_PORT, give_up_s := 0.0) -> Error:
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_client(address, port)
	if err != OK:
		return err
	_use_peer(enet)
	_joining = address
	_answered = false
	_give_up_ms = Time.get_ticks_msec() + roundi(give_up_s * 1000.0) if give_up_s > 0.0 else 0
	print("[net] connecting to %s:%d" % [address, port])
	return OK


## This computer's address on its own network, for crewmates there to join at, or "".
static func own_address() -> String:
	var found := IP.get_local_addresses()
	for start: String in ["192.168.", "10.", "172."]:
		for address in found:
			# 172.16 to 172.31 are private, and the rest of 172 isn't.
			if address.begins_with(start) and (start != "172." or address.get_slice(".", 1).to_int() in range(16, 32)):
				return address
	return ""


## Also gives up on joining.
func leave() -> void:
	_end_session("")


func is_in_session() -> bool:
	return _in_session


## Host only: who a player is, the same in every session, or "" if they aren't in this one.
## It still answers while player_left is emitted. It's a secret: see CrewId.
func crew_id_of(peer_id: int) -> String:
	return _crew_ids.get(peer_id, "")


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
	if _in_session:
		session_ending.emit()
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_latency_peer = null
	pings_ms.clear()
	ping_answers.clear()
	_crew_ids.clear()
	_give_up_ms = 0
	var was_in_session := _in_session
	_in_session = false
	if reason != "":
		print("[net] session ended: %s" % reason)
	if was_in_session or reason != "":
		session_ended.emit(reason)


func _no_connection() -> String:
	return "Lost the connection to the Captain's computer. Try again." if _answered else \
		"Nobody answered at %s. Check the address, and that the Captain has made the crew." % _joining


## Both ends: the transport is connected, but the player isn't let in yet.
func _on_peer_authenticating(peer_id: int) -> void:
	if peer_id != 1:
		return
	_answered = true
	_give_up_ms = 0
	var api := multiplayer as SceneMultiplayer
	api.send_auth(1, ("%s %s" % [CrewId.mine(), world]).to_ascii_buffer())
	api.complete_auth(1)


## On the host, a joining player's crew id and world. On a client, why the host refused it.
func _on_auth_received(peer_id: int, data: PackedByteArray) -> void:
	if peer_id == 1:
		# Not now: the engine is still reading this peer's packets.
		_end_session.call_deferred(REFUSALS.get(data.get_string_from_ascii(),
			"The host didn't let you in."))
		return
	var space := data.find(32)
	var id := CrewId.from_bytes(data.slice(0, space) if space >= 0 else data)
	var refusal := ""
	if id == "":
		refusal = "no-id"
	elif space < 0 or data.slice(space + 1) != world.to_ascii_buffer():
		refusal = "ship"
	elif _crew_ids.values().has(id):
		refusal = "taken"
	elif _crew_ids.size() >= places:  # Those on their way in have an id here too.
		refusal = "full"
	var api := multiplayer as SceneMultiplayer
	if refusal != "":
		# The player leaves when it reads this. If it doesn't, JOIN_TIMEOUT_S ends it.
		print("[net] refused peer %d: %s" % [peer_id, refusal])
		api.send_auth(peer_id, refusal.to_ascii_buffer())
		return
	_crew_ids[peer_id] = id
	print("[net] peer %d is crew member %s" % [peer_id, CrewId.tag(id)])
	api.complete_auth(peer_id)


## Lost, or out of time, before it was let in.
func _on_peer_authentication_failed(peer_id: int) -> void:
	if peer_id == 1:
		_end_session.call_deferred(_no_connection())
	else:
		_crew_ids.erase(peer_id)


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
	ping_answers.erase(peer_id)
	if multiplayer.is_server():
		player_left.emit(peer_id)
		_crew_ids.erase(peer_id)


func _process(delta: float) -> void:
	if _give_up_ms > 0 and Time.get_ticks_msec() > _give_up_ms:
		_end_session(_no_connection())
	if not _in_session:
		return
	_ping_timer += delta
	if _ping_timer < PING_INTERVAL_S:
		return
	send_pings()


## Asks every remote peer for an answer now. It happens by itself every PING_INTERVAL_S.
func send_pings() -> void:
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
	var peer_id := multiplayer.get_remote_sender_id()
	var answers: Array = ping_answers.get_or_add(peer_id, [])
	answers.append(Time.get_ticks_msec() - sent_ms)
	if answers.size() > PING_ANSWERS:
		answers.pop_front()
	var sorted := answers.duplicate()
	sorted.sort()
	# The lower one of an even number, so that a late second answer doesn't show either.
	pings_ms[peer_id] = sorted[(sorted.size() - 1) / 2]
