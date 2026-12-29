extends SceneTree
## The players of tools/six_test.sh, one per ROLE: "0" is the host, "1" to "5" its five
## clients, and "6" comes after "3" has left. Everyone wears their role as the number on
## their suit, so that every peer can tell who's who. They wait for each other with the
## bots' words (Player._bot_tell()), not for fixed times.
##
## The host also measures what it sends while everyone walks (_measure()).
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const LIMIT_S := 40.0  # For one step: starting six of them takes a while.
const WALK_S := 10.0
const TURN_S := 1.0
## They stand in a ring to hand the tank round, clear of all the start points.
const RING := Vector3(0.0, 0.05, -2.0)
const RING_RADIUS := 1.2
## What a host's upload may take, with room to spare on a home connection (Mbit/s).
const MOST_SENT := 5.0
## What UDP and IP add to every packet, which ENet doesn't count.
const PACKET_HEAD := 28

var _role := OS.get_environment("ROLE").to_int()
var _failures := 0
var _player: Node3D
var _network: Node
var _gravity: Node
var _starts := {}  # Where each player's spawn data put them, by peer id.
var _said := {}  # Every [player, word] this peer has heard. The next word can come in the same frame.
var _path := {}  # How far each crewmate walked, as this peer drew it, by peer id.
var _drawn := {}
var _holders := []  # Whose hand the tank was in, by role.


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/Players") == null:
		await process_frame
	root.get_node("Main/Players").child_entered_tree.connect(
		func(player: Node3D) -> void:
			_starts[player.name] = player.position
			player.look_changed.connect(func() -> void: _said[[player.name, player.look.name]] = true))
	await process_frame
	_network = root.get_node("Network")
	_gravity = root.get_node("GameState")
	var port := OS.get_environment("PORT").to_int()
	if _role == 0:
		_network.host(port)
	else:
		_network.join("127.0.0.1", port)
	await _until(func() -> bool: return get_first_node_in_group("local_player") != null, "its player")
	_player = get_first_node_in_group("local_player")
	process_frame.connect(_watch)
	if _role == 6:
		await _late()
	else:
		await _first_six()
	_finish()


func _finish() -> void:
	print("HOLDERS %s" % [_holders])
	print("PASS: %d" % _role if _failures == 0 else "FAIL: %d checks (%d)" % [_failures, _role])
	quit(1 if _failures else 0)


# --- The players ------------------------------------------------------------------

func _first_six() -> void:
	await _meet([0, 1, 2, 3, 4, 5])
	await _together("here", 5)

	# Everyone walks up and down their own lane, and sees the other five do it.
	_drawn.clear()
	_player._bot_aim(Vector3(-5.0 + 2.0 * _role, 0.05, 1.5), 0.0)
	await _seconds(0.5)
	_path.clear()
	if _role == 0:
		_measure()
	Input.action_press("move_forward")
	for i in roundi(WALK_S / TURN_S):
		await _seconds(TURN_S)
		_player.reset_look(PI if i % 2 == 0 else 0.0, 0.0)
	Input.action_release("move_forward")
	for mate in _mates():
		_check(_path.get(mate.name, 0.0) > WALK_S, "saw %d walk only %.1f m" % [mate.look.number, _path.get(mate.name, 0.0)])
	await _together("walked", 5)

	await _stand_in_ring([0, 1, 2, 3, 4, 5])
	await _together("ring", 5)
	await _hand_round([0, 1, 2, 3, 4, 5])
	await _together("handed", 5)

	# A seventh is told that it's full, which the shell script checks.
	if _role == 0:
		print("CHECK start the seventh")
		await _until(func() -> bool: return FileAccess.file_exists(OS.get_environment("REFUSED")), "the seventh to be refused")
		_check(_mates().size() == 5, "%d crewmates after refusing one" % _mates().size())
		_gravity.request_gravity(false)
		_player._bot_tell("leave now")
	else:
		await _told("leave now")
	if _role == 3:
		return
	await _until(func() -> bool: return _mates().size() == 4, "the leaver to go")
	if _role == 0:
		_check_free_start()
		print("CHECK start the sixth again")
	await _meet([0, 1, 2, 4, 5, 6])
	await _again()


func _late() -> void:
	await _meet([0, 1, 2, 4, 5, 6])
	await _until(func() -> bool: return not _gravity.gravity_on, "to hear that gravity is off")
	await _until(func() -> bool: return _holders == [0], "to see the tank in the host's hand")
	_check(_player._bot_item().state() == 1, "the tank is %s" % _player._bot_item().describe())
	await _again()


## The five who stayed and the one who came, in the ring once more.
func _again() -> void:
	await _stand_in_ring([0, 1, 2, 6, 4, 5])
	await _together("ring 2", 5)
	_holders.clear()
	await _together("ready", 5)
	await _hand_round([0, 1, 2, 6, 4, 5])
	await _together("done", 5)
	if _role == 0:
		await _seconds(0.5)  # Until the last word is out.
	else:
		_player._bot_tell("bye")
		await _until(func() -> bool: return not _network.is_in_session(), "the host to quit")


# --- What they do -------------------------------------------------------------------

## Waits for a crew of these roles, and checks that they all look different and that no two
## of them started in one place.
func _meet(roles: Array) -> void:
	await _until(func() -> bool: return _roles() == roles, "a crew of %s" % [roles])
	await _until(func() -> bool: return _suits().size() == 6, "six suit colors")
	for one in _crew():
		for other in _crew():
			if one != other:
				var gap: float = _starts[one.name].distance_to(_starts[other.name])
				_check(gap > 1.0, "%d and %d started %.1f m apart" % [one.look.number, other.look.number, gap])
	print("CREW %s in %s" % [_roles(), _suits()])


## Host: with someone on the only point that isn't given out, the next player still
## starts clear of everyone.
func _check_free_start() -> void:
	var main := root.get_node("Main")
	var at := _player.global_position
	var point: Node3D = main._free_start()
	_check(not main._starts.values().has(point), "%s was given out already" % point.name)
	_player._bot_teleport(point.global_position)
	var other: Node3D = main._free_start()
	for one in _crew():
		_check(one.global_position.distance_to(other.global_position) >= 1.0, "%d is in the way at %s" % [one.look.number, other.name])
	_player._bot_teleport(at)


## Goes to its place in the ring, and waits until it sees the others in theirs.
func _stand_in_ring(order: Array) -> void:
	_player._bot_teleport(_ring_place(order.find(_role)))
	await _until(func() -> bool: return _mates().all(func(mate: Node3D) -> bool:
		return mate.global_position.distance_to(_ring_place(order.find(mate.look.number))) < 0.15), "everyone in their place")


func _ring_place(i: int) -> Vector3:
	return RING + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0) * RING_RADIUS


## The tank goes round the ring from the host, back to the host, with E. Every peer must
## see it in every hand on the way.
func _hand_round(order: Array) -> void:
	var tank: Node3D = _player._bot_item()
	if _role == 0 and tank.net_holder != 1:
		_player._bot_teleport(tank.global_position + Vector3(0, -1.0, 1.0))
		await _until(func() -> bool: return _player.global_position.distance_to(tank.global_position) < 2.0, "the tank in reach")
		tank.request_pickup()
		_player._bot_teleport(_ring_place(0))
	await _until(func() -> bool: return _held_by(tank, _role), "its turn with the tank")
	await _seconds(0.3)  # Long enough for every peer to see it in this hand.
	var next: int = order[(order.find(_role) + 1) % order.size()]
	var mate: Node3D = _mates().filter(func(m: Node3D) -> bool: return m.look.number == next)[0]
	_player._bot_face(mate)
	await _until(func() -> bool: return _player.interact_target() == mate, "to aim at %d" % next)
	_tap()
	await _until(func() -> bool: return _holders.size() >= 7, "the tank to go all the way round")
	_check(_holders == order + [0], "saw the tank go %s" % [_holders])


## What the host sends in WALK_S, all of it, with everyone connected and moving.
func _measure() -> void:
	var enet: ENetConnection = _network._latency_peer.inner.host
	enet.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	enet.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS)
	var from := Time.get_ticks_usec()
	var frames := Engine.get_process_frames()
	await _seconds(WALK_S - 1.0)
	var s := (Time.get_ticks_usec() - from) / 1000000.0
	var packets := enet.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS) / s
	var bytes := enet.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) / s + packets * PACKET_HEAD
	var mbit := bytes * 8.0 / 1000000.0
	print("SENT %.0f kB/s (%.2f Mbit/s) in %.0f packets/s, at %.0f fps" % [
		bytes / 1000.0, mbit, packets, (Engine.get_process_frames() - frames) / s])
	_check(mbit < MOST_SENT, "the host sends %.2f Mbit/s" % mbit)


# --- Helpers --------------------------------------------------------------------------

func _crew() -> Array:
	return get_nodes_in_group("players")


func _mates() -> Array:
	return _crew().filter(func(player: Node3D) -> bool: return player != _player)


func _roles() -> Array:
	var roles := _crew().map(func(player: Node3D) -> int: return player.look.number)
	roles.sort()
	return roles


func _suits() -> Array:
	var suits := []
	for player in _crew():
		if not suits.has(player.look.suit_color):
			suits.append(player.look.suit_color)
	return suits


## Whether the host has said that the tank is in that player's hand.
func _held_by(tank: Node3D, role: int) -> bool:
	return tank.net_state == 1 and _crew().any(func(player: Node3D) -> bool:
		return player.look.number == role and player.peer_id() == tank.net_holder)


## Each frame: how far everyone moved, and who holds the tank now.
func _watch() -> void:
	for mate in _mates():
		if _drawn.has(mate.name):
			_path[mate.name] = _path.get(mate.name, 0.0) + mate.drawn_position().distance_to(_drawn[mate.name])
		_drawn[mate.name] = mate.drawn_position()
	var tank: Node3D = get_first_node_in_group("items")
	if tank == null:
		return
	for role in _roles():
		if _held_by(tank, role) and (_holders.is_empty() or _holders[-1] != role):
			_holders.append(role)


func _tap() -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame


## Says it, and waits for all the others to have said it.
func _together(word: String, count: int) -> void:
	_player._bot_tell(word)
	await _until(func() -> bool:
		return _said.keys().filter(func(said: Array) -> bool:
			return said[1] == word and said[0] != _player.name).size() == count, "all of them to say \"%s\"" % word)


func _told(word: String) -> void:
	await _until(func() -> bool:
		return _said.keys().any(func(said: Array) -> bool: return said[1] == word), "\"%s\"" % word)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)


func _until(true_when: Callable, what: String) -> void:
	var deadline := Time.get_ticks_msec() + LIMIT_S * 1000.0
	while not true_when.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, "waited %.0f s for %s" % [LIMIT_S, what])
			_finish()
			await create_timer(60.0).timeout  # quit() comes first.
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout
