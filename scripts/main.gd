extends Node
## Root of the running game. It owns the test world, spawns players on the host
## (PlayerSpawner builds them on every peer from the host's spawn data) and
## reads the command-line flags used by tools/run_two.sh, tools/smoke_test.sh
## and tools/session_test.sh.
##
## Flags (after `--`): --host, --join[=ADDRESS], --port=N, --latency=MS,
##                     --bot, --bot-items, --bot-host, --bot-holder,
##                     --log-players, --quit-on-end
## The --bot-* flags pick a scripted sequence for the local player (see the
## end of scripts/player/player.gd). --quit-on-end exits shortly after the
## session ends, once the end-of-session cleanup has been logged.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ITEM_SCENES := {
	"Tank": preload("res://scenes/items/tank.tscn"),
}
const LOG_INTERVAL_S := 1.0
const SESSION_END_CHECK_DELAY_S := 0.5

var _bot := false
var _bot_script := ""
var _log_players := false
var _quit_on_end := false
var _log_timer := 0.0

@onready var _players: Node3D = $Players
@onready var _player_spawner: MultiplayerSpawner = $PlayerSpawner
@onready var _items: Node3D = $Items
@onready var _spawn_points: Array[Node] = $World/SpawnPoints.get_children()
@onready var _item_spawns: Array[Node] = $World/ItemSpawns.get_children()
@onready var _menu_camera: Camera3D = $MenuCamera


func _ready() -> void:
	_player_spawner.spawn_function = _create_player
	Network.player_joined.connect(_spawn_player)
	Network.player_left.connect(_despawn_player)
	Network.session_started.connect(_on_session_started)
	Network.session_ended.connect(_on_session_ended)
	_players.child_entered_tree.connect(_on_player_added)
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
			"--bot-items", "--bot-host", "--bot-holder":
				_bot = true
				_bot_script = parts[0].trim_prefix("--bot-")
			"--log-players":
				_log_players = true
			"--quit-on-end":
				_quit_on_end = true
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
	var spawn: Node3D = _spawn_points[_players.get_child_count() % _spawn_points.size()]
	_player_spawner.spawn([peer_id, spawn.global_position])
	print("[main] spawned player %d" % peer_id)


## PlayerSpawner's spawn function. It runs on every peer, late joiners included,
## with the host's [peer_id, spawn position]. The spawn point has to travel as
## spawn data: a client's player owns its own Synchronizer, so the host has no
## spawn state of its own to send for it.
func _create_player(data: Array) -> Node:
	var player := PLAYER_SCENE.instantiate()
	player.name = str(data[0])
	player.position = data[1]
	player.sync_position = data[1]
	return player


func _on_player_added(player: Node) -> void:
	player.bot = _bot
	player.bot_script = _bot_script


## Host only. Spawns one item per marker under World/ItemSpawns. The marker's
## name minus its trailing digits picks the scene, so "Tank1" is a tank.
func _spawn_items() -> void:
	for marker: Node3D in _item_spawns:
		var kind := marker.name.rstrip("0123456789")
		if not ITEM_SCENES.has(kind):
			push_warning("No item scene for spawn marker %s" % marker.name)
			continue
		var item: Item = ITEM_SCENES[kind].instantiate()
		item.name = marker.name
		item.transform = marker.global_transform
		_items.add_child(item, true)


func _despawn_player(peer_id: int) -> void:
	var player := _players.get_node_or_null(str(peer_id))
	if player:
		player.queue_free()


func _on_session_started() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if multiplayer.is_server():
		_spawn_items()


func _on_session_ended(_reason: String) -> void:
	for node in _players.get_children() + _items.get_children():
		node.queue_free()
	_menu_camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _log_players or _quit_on_end:
		get_tree().create_timer(SESSION_END_CHECK_DELAY_S).timeout.connect(_after_session_end)


## Logs what's left after a session ended (tools/session_test.sh checks that
## nothing is), then quits if --quit-on-end was given.
func _after_session_end() -> void:
	print("[main] after session end: %d players, %d items, menu %s" % [
		_players.get_child_count(), _items.get_child_count(),
		"shown" if $MainMenu.visible else "hidden"])
	if _quit_on_end:
		get_tree().quit()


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
	for item: Item in _items.get_children():
		print("[main] item %s at %s (%s) t=%.3f" % [item.name, item.position.snappedf(0.01),
			item.describe(), Time.get_unix_time_from_system()])
	for peer_id in Network.pings_ms:
		print("[main] ping to %d: %d ms" % [peer_id, Network.pings_ms[peer_id]])
