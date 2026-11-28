class_name SimulatedLatencyPeer
extends MultiplayerPeerExtension
## Wraps a real MultiplayerPeer (ENet now, Steam later) and holds incoming
## packets back for a while to simulate network delay. Outgoing packets pass
## straight through.
##
## Only incoming packets are delayed, so enabling it on one instance adds
## `delay_ms` to that instance's round trip. Enable it on both instances to add
## it twice.

var inner: MultiplayerPeer
var delay_ms := 0
var jitter_ms := 0

# FIFO of {peer, channel, mode, data, release_ms}. Packets are never
# reordered, because reliable channels depend on arrival order.
var _queue: Array[Dictionary] = []
var _last_release_ms := 0


func _init(p_inner: MultiplayerPeer) -> void:
	inner = p_inner
	# Use method callables, not lambdas. A lambda would capture `self` and form
	# a reference cycle with `inner`, which leaks both peers.
	inner.peer_connected.connect(_on_inner_peer_connected)
	inner.peer_disconnected.connect(_on_inner_peer_disconnected)


func _on_inner_peer_connected(id: int) -> void:
	peer_connected.emit(id)


func _on_inner_peer_disconnected(id: int) -> void:
	# Drop held packets from a peer that's gone so they aren't delivered late.
	_queue = _queue.filter(func(p: Dictionary) -> bool: return p.peer != id)
	peer_disconnected.emit(id)


func _poll() -> void:
	inner.poll()
	var now := Time.get_ticks_msec()
	while inner.get_available_packet_count() > 0:
		# Read the metadata before get_packet(), which advances to the next packet.
		var packet := {
			"peer": inner.get_packet_peer(),
			"channel": inner.get_packet_channel(),
			"mode": inner.get_packet_mode(),
		}
		packet.data = inner.get_packet()
		var jitter := randi_range(-jitter_ms, jitter_ms) if jitter_ms > 0 else 0
		var release := maxi(now + delay_ms + jitter, _last_release_ms)
		_last_release_ms = release
		packet.release_ms = release
		_queue.append(packet)


func _get_available_packet_count() -> int:
	var now := Time.get_ticks_msec()
	var count := 0
	for packet in _queue:
		if packet.release_ms > now:
			break
		count += 1
	return count


func _get_packet_script() -> PackedByteArray:
	return _queue.pop_front().data if not _queue.is_empty() else PackedByteArray()


func _get_packet_peer() -> int:
	return _queue[0].peer if not _queue.is_empty() else 0


func _get_packet_channel() -> int:
	return _queue[0].channel if not _queue.is_empty() else 0


func _get_packet_mode() -> TransferMode:
	return _queue[0].mode if not _queue.is_empty() else TRANSFER_MODE_RELIABLE


func _put_packet_script(buffer: PackedByteArray) -> Error:
	return inner.put_packet(buffer)


func _get_max_packet_size() -> int:
	return 1 << 24


func _set_transfer_channel(channel: int) -> void:
	inner.transfer_channel = channel


func _get_transfer_channel() -> int:
	return inner.transfer_channel


func _set_transfer_mode(mode: TransferMode) -> void:
	inner.transfer_mode = mode


func _get_transfer_mode() -> TransferMode:
	return inner.transfer_mode


func _set_target_peer(peer: int) -> void:
	inner.set_target_peer(peer)


func _is_server() -> bool:
	return inner.get_unique_id() == 1


func _close() -> void:
	inner.close()
	_queue.clear()


func _disconnect_peer(peer: int, force: bool) -> void:
	inner.disconnect_peer(peer, force)


func _get_unique_id() -> int:
	return inner.get_unique_id()


func _get_connection_status() -> ConnectionStatus:
	return inner.get_connection_status()


func _is_server_relay_supported() -> bool:
	return inner.is_server_relay_supported()


func _set_refuse_new_connections(enable: bool) -> void:
	inner.refuse_new_connections = enable


func _is_refusing_new_connections() -> bool:
	return inner.refuse_new_connections
