extends CanvasLayer
## Debug readout, toggled with F3. It makes way for the contract terminal's screen while the
## view is there. F4 toggles simulated latency on packets this
## instance receives. F6 (handled in scripts/main.gd) fails the oxygen recycler
## on the host.

@onready var _label: Label = $Label


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		visible = not visible
	elif event.is_action_pressed("toggle_latency"):
		Network.toggle_simulated_latency()


func _process(_delta: float) -> void:
	if not visible:
		return
	var player := get_tree().get_first_node_in_group("local_player") as Player
	_label.visible = player == null or not player.view_is_away()
	var lines := PackedStringArray()
	lines.append("FPS %d" % Engine.get_frames_per_second())
	lines.append("Role: %s" % _role())
	if Network.is_in_session():
		lines.append("Players: %d" % (multiplayer.get_peers().size() + 1))
	for peer_id in Network.pings_ms:
		lines.append("Ping to %d: %d ms" % [peer_id, Network.pings_ms[peer_id]])
	if Network.simulated_latency_ms > 0:
		lines.append("Sim latency (F4): +%d ms ±%d on incoming" % [
			Network.simulated_latency_ms, Network.simulated_jitter_ms])
	else:
		lines.append("Sim latency (F4): off")
	lines.append("Gravity: %s" % ("on" if GameState.gravity_on else "off"))
	var air := LifeSupport.find(get_tree())
	if air and Network.is_in_session():
		lines.append("Air: %s" % air.describe())
		lines.append("F6: fail the recycler (host only)")
	var items := get_tree().get_nodes_in_group("items")
	if items.is_empty():
		lines.append("Items: none")
	for item: Item in items:
		lines.append("%s (authority: peer %d)" % [item.describe(), item.get_multiplayer_authority()])
	_label.text = "\n".join(lines)


func _role() -> String:
	if not Network.is_in_session():
		return "offline"
	var kind := "host" if multiplayer.is_server() else "client"
	return "%s (peer %d)" % [kind, multiplayer.get_unique_id()]
