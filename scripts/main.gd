extends Node
## Root of the running game. It owns the test world, spawns players on the host
## (MultiplayerSpawner replicates them to clients) and reads the command-line
## flags used by tools/run_two.sh and tools/smoke_test.sh.
##
## Flags (after `--`): --host, --join[=ADDRESS], --port=N, --latency=MS,
##                     --bot, --log-players

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const LOG_INTERVAL_S := 1.0

var _bot := false
var _log_players := false
var _log_timer := 0.0

@onready var _players: Node3D = $Players
@onready var _spawn_points: Array[Node] = $World/SpawnPoints.get_children()
@onready var _menu_camera: Camera3D = $MenuCamera


func _ready() -> void:
	Network.player_joined.connect(_spawn_player)
	Network.player_left.connect(_despawn_player)
	Network.session_started.connect(_on_session_started)
	Network.session_ended.connect(_on_session_ended)
	_players.child_entered_tree.connect(func(player: Node) -> void: player.bot = _bot)
	_apply_command_line()


func _apply_command_line() -> void:
	var port := Network.DEFAULT_PORT
	var should_host := false
	var join_address := ""
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		var value := parts[1] if parts.size() > 1 else ""
		match parts[0]:
			"--host":
				should_host = true
			"--join":
				join_address = value if value != "" else "127.0.0.1"
			"--port":
				port = value.to_int()
			"--latency":
				Network.set_simulated_latency(value.to_int())
			"--bot":
				_bot = true
			"--log-players":
				_log_players = true
			_:
				push_warning("Unknown argument: %s" % arg)
	var err := OK
	if should_host:
		err = Network.host(port)
	elif join_address != "":
		err = Network.join(join_address, port)
	if err != OK:
		push_error("Couldn't start session: %s" % error_string(err))


func _spawn_player(peer_id: int) -> void:
	var player := PLAYER_SCENE.instantiate()
	player.name = str(peer_id)
	var spawn: Node3D = _spawn_points[_players.get_child_count() % _spawn_points.size()]
	player.position = spawn.global_position
	_players.add_child(player, true)
	print("[main] spawned player %d" % peer_id)


func _despawn_player(peer_id: int) -> void:
	var player := _players.get_node_or_null(str(peer_id))
	if player:
		player.queue_free()


func _on_session_started() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_session_ended(_reason: String) -> void:
	for player in _players.get_children():
		player.queue_free()
	_menu_camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if not Network.is_in_session():
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _log_players:
		return
	_log_timer += delta
	if _log_timer < LOG_INTERVAL_S:
		return
	_log_timer = 0.0
	for player: Node3D in _players.get_children():
		print("[main] player %s at %s" % [player.name, player.position.snappedf(0.01)])
	for peer_id in Network.pings_ms:
		print("[main] ping to %d: %d ms" % [peer_id, Network.pings_ms[peer_id]])
