extends Node
## Root of the running game. It owns the world (the Jerry-Rig v2, the first Jerry-Rig, or
## the M1 test room), spawns players on the host (PlayerSpawner builds them on every peer
## from the host's spawn data) and reads the command-line flags used by
## tools/run_two.sh and the headless tests in tools/.
##
## Flags (after `--`): --host, --join[=ADDRESS], --port=N, --latency=MS,
##                     --world=NAME, --bot, --bot-NAME, --log-players,
##                     --quit-on-end, --fail-recycler[=SECONDS], --air-scale=X,
##                     --jetpack, --look=SLOT:ID,..., --locker,
##                     --engine-preset=NAME, --fuel=N, --stabilizer-preset=NAME,
##                     --contracts=ID,..., --upgrades=ID,...|all,
##                     --settings=PATH, --travel-scale=X,
##                     --knocks=FIRST,WARNING,GAP, --no-contract-scripts,
##                     --crew-id-file=PATH, --save=PATH, --voice-tone=HZ
## --world picks a scene from WORLDS (default jerry_rig_v2). Every peer in a
## session must use the same one, or the host refuses them. The --bot-* flags pick a scripted sequence
## for the local player (see the end of scripts/player/player.gd).
## --quit-on-end exits shortly after the session ends, once the end-of-session
## cleanup has been logged. --fail-recycler (host) fails the oxygen recycler
## SECONDS after the session starts (default 0), like the F6 debug key.
## --air-scale (host) scales LifeSupport's air durations, for tests.
## --travel-scale (host) makes trips X times faster (ShipState), for tests.
## --knocks (host) sets when rocks knock the ship (RockKnocks), for tests: seconds from
## entering a rocky lane to the first warning, from a warning to its knock, and from a
## knock to the next warning.
## --no-contract-scripts (host) leaves contracts without their scripted incidents and cargo
## (ContractEvents), for tests of something else.
## --jetpack (host) gives every player a jetpack, until the shipyard sells it.
## --look plays with that look instead of the saved one (see CrewLook), for
## example --look=name:Moss,suit_color:teal. --locker opens the crew locker.
## --engine-preset (host) starts the session with the engines from
## EngineView.PRESETS (day-one or fitted), and --fuel (host) with that much gas.
## --stabilizer-preset shows the gravity stabilizer in a state from
## GravityStabilizerView.PRESETS (day-one, dry, crooked, flicker, failed or
## better), on this peer only, until wear exists. --contracts (host) offers these
## contracts, by id from assets/contracts/, instead of a random four or five.
## --upgrades (host) starts the session with these upgrades fitted, by id from
## ShipUpgrades.IDS, or all of them. Thrusters aren't among them: see --engine-preset.
## --settings uses that settings file instead of the saved one (read by the
## Settings autoload, scripts/systems/settings.gd).
## --crew-id-file keeps this player's crew id in that file instead of the usual one, so
## that two windows on one computer can be two crew members (see CrewId).
## --save (host) keeps the ship in that file instead of the usual one, and nowhere if it's
## empty (see SaveGame). What's saved wins over the flags for how a session starts.
## --voice-tone talks with a steady tone instead of the microphone, for tests (see Voice).

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
## Item scenes by spawn-marker name minus its trailing digits. Each one must
## also be listed in ItemSpawner's spawnable scenes in scenes/main.tscn.
const ITEM_SCENES := {
	"Tank": preload("res://scenes/items/tank.tscn"),
	"AirTank": preload("res://scenes/items/air_tank.tscn"),
	"Cartridge": preload("res://scenes/items/recycler_cartridge.tscn"),
	"GrapplingHook": preload("res://scenes/items/grappling_hook.tscn"),
	"FuelHose": preload("res://scenes/items/fuel_hose.tscn"),
	"Docket": preload("res://scenes/items/docket.tscn"),  # Printed, not placed by a marker.
	"Crate": preload("res://scenes/items/crate.tscn"),  # Put aboard by a contract's script.
	"CodeBook": preload("res://scenes/items/code_book.tscn"),
	"FireExtinguisher": preload("res://scenes/items/fire_extinguisher.tscn"),
}
const WORLDS := {
	"jerry_rig": "res://scenes/ship/jerry_rig.tscn",
	"jerry_rig_v2": "res://scenes/ship/jerry_rig_v2.tscn",
	"test_room": "res://scenes/ship/test_room.tscn",
}
const DEFAULT_WORLD := "jerry_rig_v2"
const LOG_INTERVAL_S := 1.0
const TOW_LOG_INTERVAL_S := 0.1
const SESSION_END_CHECK_DELAY_S := 0.5
## How long the start screen waits for the host's computer to answer.
const ANSWER_S := 10.0
## A start point is clear if nobody is this close to it.
const START_ROOM_M := 1.0

var _bot := false
var _bot_script := ""
var _log_players := false
var _quit_on_end := false
var _log_timer := 0.0
var _tow_log_timer := 0.0
var _logged := {}  # What _log_changes() printed last, by kind.
var _fail_recycler_after := -1.0
var _jetpack := false
## "" until the first one is loaded: scenes/main.tscn holds no world, so that only the
## one asked for is ever built.
var _world_name := ""
var _port := Network.DEFAULT_PORT
# Host only: the start point each player aboard was given, by peer id.
var _starts := {}
# How many dockets this host has printed. Each gets its own name.
var _dockets := 0
# How many items contracts have put aboard, for the same reason.
var _loaded := 0

@onready var _players: Node3D = $Players
@onready var _player_spawner: MultiplayerSpawner = $PlayerSpawner
@onready var _items: Node3D = $Items
@onready var _menu_camera: Camera3D = $MenuCamera


func _ready() -> void:
	_player_spawner.spawn_function = _create_player
	Network.player_joined.connect(_spawn_player)
	Network.player_left.connect(_despawn_player)
	Network.session_started.connect(_on_session_started)
	Network.session_ended.connect(_on_session_ended)
	_players.child_entered_tree.connect(_on_player_added)
	$MainMenu.host_pressed.connect(func(save: String) -> void: host(_port, save))
	$MainMenu.join_pressed.connect(func(address: String) -> void:
		$MainMenu.connecting(Network.join(address, _port, ANSWER_S)))
	$MainMenu.locker_pressed.connect($CrewLocker.open)
	$MainMenu.settings_pressed.connect(_open_settings)
	$SettingsMenu.closed.connect(func() -> void: $MainMenu.visible = not Network.is_in_session())
	if not Array(OS.get_cmdline_user_args()).any(
			func(arg: String) -> bool: return arg.begins_with("--look=")):
		CrewLook.load_mine()
	_apply_command_line()


func _apply_command_line() -> void:
	var should_host := false
	var join_address := ""
	var world := DEFAULT_WORLD
	var engine_preset := "day-one"
	var fuel := -1.0
	var stabilizer_preset := ""
	var contracts := ""
	var upgrades := ""
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		var value := parts[1] if parts.size() > 1 else ""
		match parts[0]:
			"--host":
				should_host = true
			"--join":
				join_address = value if value != "" else "127.0.0.1"
			"--port":
				_port = value.to_int()
			"--latency":
				Network.set_simulated_latency(value.to_int())
			"--world":
				world = value
			"--bot":
				_bot = true
			"--log-players":
				_log_players = true
			"--quit-on-end":
				_quit_on_end = true
			"--fail-recycler":
				_fail_recycler_after = maxf(value.to_float(), 0.0)
			"--air-scale":
				LifeSupport.time_scale = maxf(value.to_float(), 0.01)
			"--travel-scale":
				ShipState.travel_scale = maxf(value.to_float(), 0.01)
			"--knocks":
				var times := value.split_floats(",")
				if times.size() == 3:
					RockKnocks.fixed_times = times
				else:
					push_warning("--knocks needs FIRST,WARNING,GAP, not '%s'" % value)
			"--no-contract-scripts":
				ContractEvents.enabled = false
			"--jetpack":
				_jetpack = true
			"--look":
				CrewLook.use_flag(value)
			"--engine-preset":
				engine_preset = value
			"--fuel":
				fuel = maxf(value.to_float(), 0.0)
			"--stabilizer-preset":
				stabilizer_preset = value
			"--contracts":
				contracts = value
			"--upgrades":
				upgrades = value
			"--locker":
				$CrewLocker.open.call_deferred()
			"--settings":
				pass  # Settings has read it already.
			"--crew-id-file":
				pass  # CrewId has read it already.
			"--save":
				pass  # SaveGame reads it.
			"--voice-tone":
				pass  # Voice has read it already.
			_:
				if parts[0].begins_with("--bot-"):
					_bot = true
					_bot_script = parts[0].trim_prefix("--bot-")
				else:
					push_warning("Unknown argument: %s" % arg)
	if not load_world(world):
		load_world(DEFAULT_WORLD)
		return
	var ship_upgrades := ShipUpgrades.find(get_tree())
	if ship_upgrades:
		ship_upgrades.set_start(upgrades.split(",", false))
	var engines := EngineSystem.find(get_tree())
	if engines:
		engines.set_start(engine_preset, fuel)
	var board := ContractBoard.find(get_tree())
	if board:
		board.set_start(contracts.split(",", false))
	if stabilizer_preset != "":
		get_tree().call_group("gravity_stabilizers", "show_preset", stabilizer_preset)
	var err := OK
	if should_host:
		err = host(_port)
	elif join_address != "":
		err = Network.join(join_address, _port)
	if err != OK:
		push_error("Couldn't start session: %s" % error_string(err))


## Hosts, with the ship as it was saved in that file, or without one in the file from the
## flags (SaveGame). If the save can't be resumed, the menu says why and nothing starts.
func host(port := Network.DEFAULT_PORT, save := "") -> Error:
	var why: String = $SaveGame.open(save)
	if why != "":
		$MainMenu.say(why)
		return OK
	var err := Network.host(port)
	if err != OK:
		$MainMenu.say("Couldn't make the crew. Is another game on this computer hosting one already?")
	return err


## Loads WORLDS[name] as the world, in place of any other. Call it before hosting or joining:
## every peer has to have the same world loaded before it connects.
func load_world(name: String) -> bool:
	if not WORLDS.has(name):
		push_error("Unknown world '%s'. Known: %s" % [name, ", ".join(WORLDS.keys())])
		return false
	if name == _world_name:
		return true
	var old := get_node_or_null("World")
	var world: Node = load(WORLDS[name]).instantiate()
	if old:
		remove_child(old)
		old.queue_free()
	world.name = "World"
	add_child(world)
	move_child(world, 0)
	# At quit, children leave in the reverse of the order they were added in, and SaveGame
	# has to leave before the world, or it has no ship to save.
	var saves := $SaveGame
	remove_child(saves)
	add_child(saves)
	_world_name = name
	_use_menu_view()
	_count_places()
	print("[main] world %s" % name)
	return true


## Points the menu camera through the world's ExteriorView marker (the ship
## seen from outside), or else its MenuView marker, if it has either.
func _use_menu_view() -> void:
	var view := get_node_or_null("World/ExteriorView") as Node3D
	if view == null:
		view = get_node_or_null("World/MenuView") as Node3D
	if view:
		_menu_camera.global_transform = view.global_transform


## Tells Network what's aboard the world: it takes as many players as it has start points,
## up to Network.MAX_PLAYERS, and a player who has another world loaded is refused.
func _count_places() -> void:
	Network.world = _world_name
	Network.places = clampi($World/SpawnPoints.get_child_count(), 1, Network.MAX_PLAYERS)


## Where the next player starts: a point that no one aboard was given and no one stands on.
## If there's none, one that was given to somebody who has walked away from it, or else the
## one with the most room.
func _free_start() -> Node3D:
	var points := $World/SpawnPoints.get_children()
	var given := points.filter(func(point: Node3D) -> bool: return _starts.values().has(point))
	var best: Node3D
	var best_room := -1.0
	for point: Node3D in points.filter(func(p: Node3D) -> bool: return not given.has(p)) + given:
		var room := START_ROOM_M
		for player: Player in _players.get_children():
			room = minf(room, player.global_position.distance_to(point.global_position))
		if room > best_room:
			best = point
			best_room = room
	return best


func _spawn_player(peer_id: int) -> void:
	var spawn := _free_start()
	_starts[peer_id] = spawn
	var taken := _players.get_children().map(
		func(player: Player) -> String: return player.look.suit_color)
	var look := CrewLook.with_free_suit(CrewLook.DEFAULT, taken)
	_player_spawner.spawn([peer_id, spawn.global_position, _jetpack, look])
	print("[main] spawned player %d" % peer_id)


## PlayerSpawner's spawn function. It runs on every peer, late joiners included,
## with the host's [peer_id, spawn position, has a jetpack, look]. The look is a
## default one until the player's own reaches the host. These have to travel as spawn data: a client's player owns its own Synchronizer, so the
## host has no spawn state of its own to send for it.
func _create_player(data: Array) -> Node:
	var player := PLAYER_SCENE.instantiate()
	player.name = str(data[0])
	player.position = data[1]
	player.sync_position = data[1]
	player.has_jetpack = data[2]
	player.look = CrewLook.sanitize(data[3])
	return player


func _on_player_added(player: Node) -> void:
	player.bot = _bot
	player.bot_script = _bot_script


## Host only. Spawns one item per marker under World/ItemSpawns. The marker's
## name minus its trailing digits picks the scene, so "Tank1" is a tank. A
## marker with a "socket" metadata entry starts its item secured in the socket
## of that name (the recycler's fitted cartridge).
func _spawn_items() -> void:
	for marker: Node3D in $World/ItemSpawns.get_children():
		var kind := marker.name.rstrip("0123456789")
		if not ITEM_SCENES.has(kind):
			push_warning("No item scene for spawn marker %s" % marker.name)
			continue
		var item: Item = ITEM_SCENES[kind].instantiate()
		item.name = marker.name
		item.transform = marker.global_transform
		_items.add_child(item, true)
		if marker.has_meta("socket"):
			var socket := ItemSocket.find(get_tree(), marker.get_meta("socket"))
			if socket:
				item.host_secure(socket)
			else:
				push_warning("No socket %s for spawn marker %s" % [marker.get_meta("socket"), marker.name])


## Host only. Puts the docket for a contract in the terminal's slot, and removes the
## one printed before, wherever it is. Its state is set before it's spawned, so it
## reaches every peer with the docket.
func _print_docket(contract_id: String, slot: ItemSocket) -> void:
	for old in _items.get_children():
		if old is Docket:
			_items.remove_child(old)
			old.queue_free()
	_dockets += 1
	var docket: Docket = ITEM_SCENES["Docket"].instantiate()
	docket.name = "Docket%d" % _dockets
	docket.contract_id = contract_id
	docket.net_state = Item.State.SECURED
	docket.net_socket = slot.name
	docket.transform = slot.mount_transform()
	_items.add_child(docket, true)


## Host only. Puts an item aboard for a contract's script, which sets it up before it's
## spawned, like a docket.
func _load_item(kind: String, item_name: String, at: Transform3D, setup: Callable) -> void:
	_loaded += 1
	var item: Item = ITEM_SCENES[kind].instantiate()
	item.name = "%s%d" % [item_name, _loaded]
	item.transform = at
	setup.call(item)
	_items.add_child(item, true)


func _despawn_player(peer_id: int) -> void:
	_starts.erase(peer_id)
	var player := _players.get_node_or_null(str(peer_id))
	if player:
		player.queue_free()


func _on_session_started() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if multiplayer.is_server():
		_spawn_items()
		var upgrades := ShipUpgrades.find(get_tree())
		if upgrades:
			upgrades.host_start()
		var engines := EngineSystem.find(get_tree())
		if engines:
			engines.host_start()
		var board := ContractBoard.find(get_tree())
		if board:
			board.host_start()
		var terminal := ContractTerminal.find(get_tree())
		if terminal and not terminal.printing.is_connected(_print_docket):
			terminal.printing.connect(_print_docket)
		var events := ContractEvents.find(get_tree())
		if events and not events.loading.is_connected(_load_item):
			events.loading.connect(_load_item)
		$SaveGame.host_start()
		if _fail_recycler_after >= 0.0:
			get_tree().create_timer(_fail_recycler_after).timeout.connect(_fail_recyclers)


## Host only: the M2 debug trigger for a recycler failure (F6 or
## --fail-recycler). In play, a contract's script fails it (ContractEvents).
func _fail_recyclers() -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	for system in get_tree().get_nodes_in_group("ship_systems"):
		if system is OxygenRecycler:
			print("[main] debug: failing %s" % system.system_name)
			system.host_fail()


func _on_session_ended(_reason: String) -> void:
	_starts.clear()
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
	var ship := ShipState.find(get_tree())
	if ship:
		print("[main] trip after session end: %s" % ship.describe())
	if _quit_on_end:
		get_tree().quit()


## The main menu hides meanwhile, so keys can't reach its buttons.
func _open_settings() -> void:
	$MainMenu.hide()
	$SettingsMenu.open()


func _unhandled_input(event: InputEvent) -> void:
	if not Network.is_in_session():
		return
	if event.is_action_pressed("debug_fail_recycler"):
		_fail_recyclers()
	elif event.is_action_pressed("crew_locker"):
		$CrewLocker.open()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		$SettingsMenu.open()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _log_players:
		return
	_log_changes()
	_log_tows(delta)
	_log_timer += delta
	if _log_timer < LOG_INTERVAL_S:
		return
	_log_timer = 0.0
	for player: Player in _players.get_children():
		print("[main] player %s at %s roll %+.0f" % [player.name, player.position.snappedf(0.01),
			player.roll_degrees()])
		if player.is_gripping():
			print("[main] grip %s at %s" % [player.name, player.sync_grip_point.snappedf(0.01)])
	var now := Time.get_unix_time_from_system()
	for item: Item in _items.get_children():
		print("[main] item %s at %s (%s) t=%.3f" % [item.name, item.position.snappedf(0.01),
			item.describe(), now])
		print("[main] drawn %s %s (%s) t=%.3f" % [item.name,
			"yes" if item.is_visible_in_tree() else "no", item.describe(), now])
	var air := LifeSupport.find(get_tree())
	if air and Network.is_in_session():
		print("[main] air %s t=%.3f" % [air.describe(), now])
		for player: Player in _players.get_children():
			var status := air.breathing_of(player.peer_id())
			print("[main] breath %s: %s %.1f s t=%.3f" % [player.name,
				LifeSupport.SOURCE_NAMES[status[0]], status[1], now])
			if not player.is_multiplayer_authority():
				print("[main] limp %s %s" % [player.name, player.describe_limp()])
	var engines := EngineSystem.find(get_tree())
	if engines and Network.is_in_session():
		print("[main] engines %s t=%.3f" % [engines.describe(), now])
		print("[main] engines drawn %s t=%.3f" % [engines.describe_shown(), now])
	var upgrades := ShipUpgrades.find(get_tree())
	if upgrades and Network.is_in_session():
		print("[main] upgrades %s, shown %s t=%.3f" % [upgrades.describe(), upgrades.describe_shown(), now])
	if Network.is_in_session():
		for turret: BallTurret in BallTurret.all(get_tree()):
			print("[main] turret %s t=%.3f" % [turret.describe(), now])
	var ship := ShipState.find(get_tree())
	if ship and Network.is_in_session():
		print("[main] trip %s t=%.3f" % [ship.describe(), now])
	var window := get_node_or_null("World/Rooms/Bridge/WindowView")
	if window and Network.is_in_session():
		print("[main] window %s t=%.3f" % [window.describe(), now])
	_log_console.call_deferred()
	for stabilizer: GravityStabilizerView in get_tree().get_nodes_in_group("gravity_stabilizers"):
		print("[main] stabilizer spin %.2f" % stabilizer.spin)
	for peer_id in Network.pings_ms:
		print("[main] ping to %d: %d ms" % [peer_id, Network.pings_ms[peer_id]])


## Prints the bridge console's text at the end of the frame, once the console has written
## it: before that it's the last frame's, which is long ago after a stall.
func _log_console() -> void:
	var screen := get_node_or_null("World/BridgeConsole/ScreenView/Screen") as ConsoleScreen
	if screen and Network.is_in_session():
		print("[main] console %s t=%.3f" % [screen.text(), Time.get_unix_time_from_system()])


## Prints how far apart linked players (CrewGrab) are drawn, ten times a second.
func _log_tows(delta: float) -> void:
	_tow_log_timer += delta
	if _tow_log_timer < TOW_LOG_INTERVAL_S:
		return
	_tow_log_timer = 0.0
	for player: Player in _players.get_children():
		var mate := player.grab.held()
		if mate:
			player.update_view(delta)
			mate.update_view(delta)
			print("[main] tow %s %s gap %.3f at %s t=%.3f" % [player.name, mate.name,
				player.drawn_position().distance_to(mate.drawn_position()),
				mate.drawn_position().snappedf(0.001), Time.get_unix_time_from_system()])


## Prints the contracts on offer and the contract terminal's screen in the first frame
## that shows something new, so a log has everything this peer showed, however briefly.
func _log_changes() -> void:
	if not Network.is_in_session():
		return
	var board := ContractBoard.find(get_tree())
	var terminal := ContractTerminal.find(get_tree())
	var now := {}
	if board:
		now.contracts = board.describe()
	if terminal:
		now.terminal = "%s: %s" % [terminal.describe(), terminal.screen.text().replace("\n", " ")]
	for kind: String in now:
		if _logged.get(kind) != now[kind]:
			print("[main] %s %s" % [kind, now[kind]])
	_logged = now
