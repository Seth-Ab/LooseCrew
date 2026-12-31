extends SceneTree
## The parts of tools/voice_test.sh, one per ROLE. It doesn't use class names, because a -s
## script compiles before the autoloads exist.
##
## units:  packets, what's made of broken ones, lost frames, names of microphones, and what
##         the player is told. No session.
## ship:   what each door, open and shut, window and ball turret's hatch does to a voice. No session.
## host:   talks with a tone of HOST_HZ, says which phase it is (in the file GO) and hears the
##         mate.
## mate:   a client that talks with a tone of MATE_HZ, from wherever a phase puts it.
## ear:    a client that joins while both talk, says nothing and measures what comes out of
##         its speakers.

const HOST_HZ := 440.0
const MATE_HZ := 1500.0
## [name, seconds]. Each peer acts on it at once, and measures from SETTLE_S on.
const PHASES := [["near", 2.6], ["view", 2.6], ["far", 2.6], ["shut", 2.8], ["open", 2.8], ["mute", 2.4], ["quiet", 2.4],
	["push", 2.4], ["menu", 2.4], ["walk", 4.0], ["out", 1.7], ["end", 1.8]]
const SETTLE_S := 1.2
const LISTEN_S := 1.0
const WINDOW_S := 0.05
const TIMEOUT_S := 80.0
# In the port passage and the hold, on each side of the door between them.
const EAR := Vector3(-4.65, 0.05, 0.0)
const HOST := Vector3(-4.65, 0.05, 3.0)
const MATE := Vector3(-4.65, 0.05, -3.0)
const FAR := Vector3(0.0, 0.05, 20.0)
const EAR_AT_DOOR := Vector3(-5.1, 0.05, 1.8)
const MATE_AT_DOOR := Vector3(-1.9, 0.05, 1.8)

var _role := OS.get_environment("ROLE")
var _go := OS.get_environment("GO")
var _port := OS.get_environment("PORT").to_int()
var _failures := 0
var _voice: Node
var _net: Node
var _capture := AudioEffectCapture.new()


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	while root.get_node_or_null("Main/Players") == null:
		await process_frame
	await process_frame
	_voice = root.get_node("Voice")
	_net = root.get_node("Network")
	create_timer(TIMEOUT_S).timeout.connect(func() -> void:
		print("FAIL: %s ran out of time" % _role)
		quit(1))
	_capture.buffer_length = 4.0
	AudioServer.add_bus_effect(0, _capture)
	_check(load("res://scripts/network/voice_codec.gd").works(), "the add-on loads")
	if _failures == 0:
		if _role == "units":
			await _units()
		elif _role == "quit":
			# Throwaway: a crewmate's voice is playing, and the game quits at once or as Voice does it.
			for i in 5:
				var speaker: Node = load("res://scripts/player/voice_speaker.gd").new(_voice._bus_of(i))
				root.get_node("Main").add_child(speaker)
				_voice._speakers[100 + i] = speaker
				var codec: Object = load("res://scripts/network/voice_codec.gd")
				var encoder: Object = codec.Encoder.new(codec.RATE)
				for n in 12:
					encoder.feed(_tone(HOST_HZ, encoder.chunk))
					var frames: Array[PackedByteArray] = [encoder.packet()]
					speaker.hear({"number": n, "frames": frames, "last": false})
			await _seconds(0.15)
			if OS.get_environment("QUIT") == "now":
				quit(0)
				return
			await _voice.hush()
			quit(0)
			return
		elif _role == "ship":
			await _ship()
		else:
			await _session()
	print("PASS: %s" % _role if _failures == 0 else "FAIL: %d checks (%s)" % [_failures, _role])
	if _failures or _role in ["units", "ship"]:
		await _voice.hush()
		quit(1 if _failures else 0)
		return
	# As when the player closes the window.
	_check(not auto_accept_quit, "with voices heard the game quits by itself")
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(_voice.speaker_of(1 if _role != "host" else _voice.received.keys()[0]) == null, "voices stop before it quits")
	if _failures:
		print("FAIL: %d checks (%s)" % [_failures, _role])
		quit(1)
	await _seconds(3.0)
	print("FAIL: closing the window didn't quit")
	quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAILED: %s" % what)


func _seconds(s: float) -> Signal:
	return create_timer(s).timeout


# --- The sound ----------------------------------------------------------------------

## How strong one pitch is in the left and the right ear, on average over short windows: a
## skipped frame shifts the wave, and one long window would take that for silence.
func _strength(sound: PackedVector2Array, hz: float) -> Vector2:
	var size := int(WINDOW_S * AudioServer.get_mix_rate())
	var sum := Vector2.ZERO
	var count := sound.size() / size
	for i in count:
		sum += _window(sound.slice(i * size, (i + 1) * size), hz)
	return sum / maxi(count, 1)


## The same in one window (Goertzel).
func _window(sound: PackedVector2Array, hz: float) -> Vector2:
	var k := 2.0 * cos(TAU * hz / AudioServer.get_mix_rate())
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	for v in sound:
		var c := v + k * a - b
		b = a
		a = c
	var power := a * a + b * b - k * a * b
	return Vector2(sqrt(maxf(power.x, 0)), sqrt(maxf(power.y, 0))) * 2.0 / maxi(sound.size(), 1)


## What comes out of the speakers for LISTEN_S.
func _listen() -> PackedVector2Array:
	_capture.clear_buffer()
	await _seconds(LISTEN_S)
	return _capture.get_buffer(_capture.get_frames_available())


## The share of short windows in which a pitch is there as strongly as it usually is.
func _steadiness(sound: PackedVector2Array, hz: float) -> float:
	var size := int(WINDOW_S * AudioServer.get_mix_rate())
	var all: Array[float] = []
	for i in sound.size() / size:
		all.append(_window(sound.slice(i * size, (i + 1) * size), hz).length())
	var sorted := all.duplicate()
	sorted.sort()
	var usual: float = sorted[sorted.size() / 2] if sorted else 0.0
	return all.filter(func(one: float) -> bool: return one > usual * 0.5).size() / float(maxi(all.size(), 1)) if usual > 0.001 else 0.0


# --- The session ----------------------------------------------------------------------

func _session() -> void:
	if _role == "host":
		_net.host(_port)
	else:
		_net.join("127.0.0.1", _port)
	while _me() == null:
		await process_frame
	_stand({"host": HOST, "mate": MATE, "ear": EAR}[_role])
	if _role == "host":
		await _host()
		return
	print("CHECK ready")
	var doing := ""
	while doing != "end":
		await process_frame
		var phase := FileAccess.get_file_as_string(_go) if FileAccess.file_exists(_go) else ""
		if phase == doing or phase == "":
			continue
		doing = phase
		await call("_%s_in" % _role, phase)


func _host() -> void:
	while get_nodes_in_group("players").size() < 3 or _voice.received.is_empty():
		await process_frame
	await _seconds(1.5)  # The late joiner loads its ship while the others talk.
	var door: int = _doors().number_of("hold", "port")
	for phase: Array in PHASES:
		var mate := _other("mate")
		if phase[0] in ["shut", "open"]:
			await _seconds(0.3)
		var file := FileAccess.open(_go + ".new", FileAccess.WRITE)
		file.store_string(phase[0])
		file.close()
		DirAccess.rename_absolute(_go + ".new", _go)
		match phase[0]:
			"near":
				await _seconds(SETTLE_S)
				var sound := await _listen()
				_check(_strength(sound, MATE_HZ).length() > 0.01, "the host hears the mate")
				_check(_strength(sound, HOST_HZ).length() < 0.001, "the host doesn't hear itself")
				await _seconds(phase[1] - SETTLE_S - LISTEN_S)
			"shut":
				await _seconds(0.7)  # They're on their way to it.
				_check(_doors().host_set(door, false), "the door shuts")
				await _seconds(phase[1] - 0.7)
			"open":
				_doors().host_set(door, true)
				await _seconds(phase[1])
			"out":
				var air: Node = load("res://scripts/ship/life_support.gd").find(self)
				air._host_black_out(mate)
				_check(_voice.is_out(mate.peer_id()), "the mate is blacked out")
				await _seconds(phase[1])
			_:
				await _seconds(phase[1])


func _mate_in(phase: String) -> void:
	match phase:
		"far":
			_stand(FAR)
		"shut", "open":
			_stand(MATE_AT_DOOR)
		"mute":
			_stand(MATE)
			_change({"mic_muted": true})
		"quiet":
			_change({"mic_muted": false, "voice_mode": "push"})
		"push":
			Input.action_press("talk")
			for data: PackedByteArray in [PackedByteArray([0]), PackedByteArray([9, 0, 0]),
					PackedByteArray([0, 0, 0, 255, 255, 1]), PackedByteArray([0, 0, 0, 1])]:
				_voice._say.rpc_id(1, data)
		"menu":
			_me().input_locked = true
		"walk":
			_me().input_locked = false
			Input.action_release("talk")
			_change({"voice_mode": "open"})
			_stand(MATE)
			for way: String in ["move_forward", "move_back", "move_forward"]:
				Input.action_press(way)
				await _seconds(1.2)
				Input.action_release(way)
		"end":
			await _seconds(0.7)
		"out":
			await _seconds(0.6)
			_check(_me().is_blacked_out() and not _voice.is_talking, "a blacked-out player doesn't talk")
			# What a changed game could still send.
			var codec: Object = load("res://scripts/network/voice_codec.gd")
			var encoder: Object = codec.Encoder.new(codec.RATE)
			encoder.feed(_tone(MATE_HZ, encoder.chunk))
			var frames: Array[PackedByteArray] = [encoder.packet()]
			for i in 10:
				_voice._say.rpc_id(1, _voice.pack(i, frames, false))


func _ear_in(phase: String) -> void:
	var mate: int = _other("mate").peer_id()
	match phase:
		"near":
			_me().reset_look(PI / 2.0, 0.0)  # To port: the host is on the left and the mate on the right.
		"view":
			# As at the contract terminal: something else is drawn, behind walls and turned round.
			var view := Camera3D.new()
			root.add_child(view)
			view.look_at_from_position(FAR + Vector3.UP, FAR + Vector3(1, 1, 0))
			view.make_current()
		"far":
			_me()._camera.make_current()
		"shut":
			_stand(EAR_AT_DOOR)
		"mute":
			_stand(EAR)
		"walk":
			await _watch_walk()
			return
		"out":
			await _seconds(0.5)
			var before: int = _voice.received.get(mate, 0)
			await _seconds(0.8)
			_check(_voice.received.get(mate, 0) == before, "nothing comes from a blacked-out player")
			return
		"end":
			return  # The mate leaves after this one, and the host last.
	await _seconds(SETTLE_S)
	var had: int = _voice.received.get(mate, 0)
	var sound := await _listen()
	var came: int = _voice.received.get(mate, 0) - had
	var hosts := _strength(sound, HOST_HZ)
	var mates := _strength(sound, MATE_HZ)
	var speaker: Node = _voice.speaker_of(mate)
	var hosts_speaker: Node = _voice.speaker_of(1)
	print("CHECK %s, the host's voice: %s" % [phase, hosts_speaker.describe()])
	_check(hosts_speaker.gaps <= 2, "%s: the host's voice doesn't keep running dry" % phase)
	print("CHECK %s: host %.3f %.3f, mate %.4f %.4f, %d packets, muffled %.2f, mouth %.2f" % [phase, hosts.x, hosts.y,
		mates.x, mates.y, came, speaker.muffled if speaker else -1.0, _voice.mouth_of(mate)])
	_check(hosts.length() > 0.01, "%s: the host is heard" % phase)
	match phase:
		"view":
			_check(root.get_camera_3d() != _me()._camera, "the view is somewhere else")
			_check(hosts.x > hosts.y * 1.3 and mates.y > mates.x * 1.3 and speaker.muffled < 0.1,
				"with the view somewhere else they're still heard from the head")
		"near":
			_check(hosts.x > hosts.y * 1.3 and mates.y > mates.x * 1.3, "each is heard from their own side")
			_check(came > 15 and came < 35, "about 25 packets a second come: %d" % came)
			for hz: float in [HOST_HZ, MATE_HZ]:
				var steady := _steadiness(sound, hz)
				print("CHECK %.0f Hz is steady %.0f%% of the time" % [hz, steady * 100.0])
				_check(steady >= 0.9, "%.0f Hz comes without holes" % hz)
			_check(speaker.get_parent().get_parent() == _other("mate"), "it comes from the mate's head")
			_check(_voice.mouth_of(mate) > 0.3, "the mate's mouth is open")
			_check(speaker.muffled < 0.1, "nothing muffles it")
		"open":
			_check(speaker.muffled < 0.1 and mates.length() > 0.01, "it's clear through the open door")
			_check(mates.length() > _shut.length() * 4.0, "and much louder than through the shut one")
		"shut":
			_shut = mates
			_check(speaker.muffled > 0.9 and mates.length() > 0.0002, "it's muffled by the shut door, and still there")
		"push":
			_check(mates.length() > 0.01, "holding the key talks")
		_:
			_check(came == 0 and mates.length() < 0.001, "%s: nothing is heard of the mate" % phase)
			_check(_voice.mouth_of(mate) < 0.05, "%s: their mouth is shut" % phase)


var _shut := Vector2.ZERO


## While everyone near talks, positions come as they do in silence.
func _watch_walk() -> void:
	var mate := _other("mate")
	await _seconds(0.5)
	var last: Vector3 = mate.sync_position
	var last_ms := Time.get_ticks_msec()
	var worst := 0
	var moved := 0.0
	var until := last_ms + 2800
	while Time.get_ticks_msec() < until:
		await process_frame
		if mate.sync_position != last:
			moved += mate.sync_position.distance_to(last)
			worst = maxi(worst, Time.get_ticks_msec() - last_ms)
			last = mate.sync_position
			last_ms = Time.get_ticks_msec()
	print("CHECK walk: %.1f m, at most %d ms between positions" % [moved, worst])
	_check(moved > 2.0 and worst < 250, "a talking crewmate's positions keep coming")


func _tone(hz: float, count: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in count:
		out.append(Vector2.ONE * 0.3 * sin(TAU * hz * i / 48000.0))
	return out


func _me() -> Node3D:
	return get_first_node_in_group("local_player")


## The mate says who it is by being the one the host or the ear hears besides the host.
func _other(_who: String) -> Node3D:
	for player: Node3D in get_nodes_in_group("players"):
		if player != _me() and player.peer_id() != 1 and (_role != "host" or _voice.received.has(player.peer_id())):
			return player
	return null


func _stand(at: Vector3) -> void:
	_me().global_position = at
	_me().velocity = Vector3.ZERO


func _doors() -> Node:
	return root.get_node("Main/World/Doors")


func _change(values: Dictionary) -> void:
	root.get_node("Settings").change(values)


# --- Without a session ------------------------------------------------------------------

## Two people on each side of whatever is between them, at the height of their heads.
func _ship() -> void:
	const HEAD := 1.6
	const OFF := 0.8
	var speaker: Node = load("res://scripts/player/voice_speaker.gd").new(&"Voice")
	root.get_node("Main").add_child(speaker)
	var doors: Array = _doors().doors
	for open: bool in [false, true]:
		for door: Node3D in doors:
			door.jump(open)
		for i in 3:
			await physics_frame
		for door: Node3D in doors:
			var middle := Vector3(door.global_position.x, _layout().floor_y(door.from) + HEAD, door.global_position.z)
			var out := door.global_basis.z.normalized() * OFF
			for way: float in [1.0, -1.0]:
				var blocked: float = speaker._share_blocked(middle - out * way, middle + out * way)
				_check(blocked == (0.0 if open else 1.0), "the %s door between %s and %s muffles %.2f" % ["open" if open else "shut", door.from, door.to, blocked])
	print("CHECK ship: %d doors" % doors.size())
	var windows := 0
	var frames: GDScript = load("res://scripts/ship/v2/v2_window_frames.gd")
	for room: Node in root.get_node("Main/World/Rooms").get_children():
		for window: Dictionary in room.get("windows") if room.get("windows") else []:
			var spot: Dictionary = frames.place(room.room, window)
			var side: Vector3 = spot.right * 0.6
			var here: Vector3 = spot.middle + spot.into * 0.6
			_check(speaker._share_blocked(here, spot.middle - spot.into * 3.0) == 1.0, "a window in %s stops a voice" % room.room)
			_check(speaker._share_blocked(here - side, here + side) == 0.0, "two people at a window in %s hear each other" % room.room)
			windows += 1
	_check(windows > 0, "there are windows")
	var hatches := get_nodes_in_group("turrets")
	for turret: Node3D in hatches:
		var gunner: Vector3 = turret.to_global(Vector3(0, 0, -turret.TRAVEL))
		var mate: Vector3 = turret.to_global(Vector3(0, 0, 2.5))
		_check(speaker._share_blocked(mate, gunner) == 1.0 and speaker._share_blocked(gunner, mate) == 1.0,
			"a gunner outside is muffled for the gun room: %s" % turret.describe())
	_check(hatches.size() == 2, "both ball turrets are there")
	print("CHECK ship: %d windows, %d hatches" % [windows, hatches.size()])
	speaker.queue_free()


func _layout() -> GDScript:
	return load("res://scripts/ship/v2/v2_layout.gd")


func _units() -> void:
	var codec: Object = load("res://scripts/network/voice_codec.gd")
	var two: Array[PackedByteArray] = [PackedByteArray([1, 2, 3]), PackedByteArray([4])]
	var packet: Dictionary = _voice.unpack(_voice.pack(65535, two, true))
	_check(packet == {"last": true, "number": 65535, "frames": two}, "a packet comes back as it was: %s" % packet)
	_check(_voice.unpack(_voice.pack(0, [] as Array[PackedByteArray], true)).frames.is_empty(), "an ending may be empty")
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i in 3000:
		var data := PackedByteArray()
		for j in random.randi_range(0, 40):
			data.append(random.randi() % (4 if j < 6 else 256))
		var read: Dictionary = _voice.unpack(data)
		_check(read.is_empty() or read.frames.size() <= 2, "anything can come")
	var long := PackedByteArray()
	long.resize(500)
	_check(_voice.unpack(_voice.pack(0, [long] as Array[PackedByteArray], false)).is_empty(), "a frame too long is refused")

	# Microphones that work at other rates, and frames that are lost.
	for rate: int in [48000, 44100, 24000, 16000, 8000]:
		var encoder: Object = codec.Encoder.new(rate)
		_check(encoder.is_ready() and encoder.chunk == rate / 50, "a microphone at %d Hz" % rate)
	var player := AudioStreamPlayer.new()
	player.stream = codec.Decoder.stream()
	root.add_child(player)
	player.play()
	var decoder: Object = codec.Decoder.new()
	decoder.use(player.get_stream_playback())
	var encoder: Object = codec.Encoder.new(48000)
	for i in 10:
		var sound := PackedVector2Array()
		for j in encoder.chunk:
			sound.append(Vector2.ONE * 0.3 * sin(TAU * HOST_HZ * (i * encoder.chunk + j) / 48000.0))
		encoder.feed(sound)
		var frame: PackedByteArray = encoder.packet()
		if i in [5, 8]:
			decoder.push_lost()
		else:
			decoder.push(frame)
	_check(is_equal_approx(decoder.queued_s(), 0.2), "lost frames take up their time: %.3f s" % decoder.queued_s())
	_capture.clear_buffer()
	decoder.resume()
	decoder.finish()
	await _seconds(0.5)
	var out := _capture.get_buffer(_capture.get_frames_available())
	while not out.is_empty() and out[0].length() < 0.001:
		out = out.slice(200 if out.size() > 200 else out.size())
	out = out.slice(0, int(0.19 * AudioServer.get_mix_rate()))
	_check(_steadiness(out, HOST_HZ) >= 0.99, "and are filled in with what was said: %.2f" % _steadiness(out, HOST_HZ))
	_check(decoder.dry_s() == 0.0, "an ending isn't a gap")
	player.queue_free()

	# Headsets with an open microphone play at a low rate, where a filter set too high breaks.
	var voice_speaker: GDScript = load("res://scripts/player/voice_speaker.gd")
	for rate: float in [8000.0, 16000.0, 24000.0, 44100.0, 48000.0]:
		for i in 21:
			var hz: float = voice_speaker.filter_hz(i / 20.0, rate)
			_check(hz < rate / 2.0 - 500.0 and hz >= voice_speaker.MUFFLED_HZ - 0.1, "the filter works at %d Hz: %.0f" % [rate, hz])

	var settings: Node = root.get_node("Settings")
	var here := PackedStringArray(["Default", "Seth\u2019s Headset (104)", "Built-in (92)"])
	_check(settings.microphone_here("Seth\u2019s Headset (71)", here) == here[1], "a microphone with a new number is the same one")
	_check(settings.microphone_here("Gone (92)", here) == "Default", "one that's gone gives the system's own")
	var file := OS.get_environment("GO")
	settings._path = file
	settings.change({"microphone": here[1] + " \U01f3a4", "voice_volume": 50})
	_check(settings.read(file).microphone == here[1] + " \U01f3a4" and settings.read(file).voice_volume == 50,
		"a microphone with any name is saved: %s" % settings.read(file).microphone)
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Voice")), 0.5), "voice volume")
	_check(_voice.problem_text(_voice.Mic.WORKING, true, "macOS") == "", "nothing to say when it works")
	for state: int in [_voice.Mic.MISSING, _voice.Mic.SILENT]:
		for system: String in ["macOS", "Windows"]:
			_check(_voice.problem_text(state, true, system).contains("can't hear you"), "says what's wrong")
	_check(_voice.problem_text(_voice.Mic.OFF, false, "Windows").contains("add-on"), "says that the add-on is missing")
