extends CanvasLayer
## Debug readout, toggled with F3. F4 toggles simulated latency on packets this
## instance receives.

@onready var _label: Label = $Label


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		visible = not visible
	elif event.is_action_pressed("toggle_latency"):
		Network.toggle_simulated_latency()


func _process(_delta: float) -> void:
	if not visible:
		return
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
	lines.append("Held item: none")
	_label.text = "\n".join(lines)


func _role() -> String:
	if not Network.is_in_session():
		return "offline"
	var kind := "host" if multiplayer.is_server() else "client"
	return "%s (peer %d)" % [kind, multiplayer.get_unique_id()]
