extends Node
## Autoload `Voice`. The crew's proximity voice: whoever is near a crewmate hears them talk,
## from where their head is, quieter with distance and muffled by what's in between.
##
## On its way: this computer's microphone -> VoiceCodec.Encoder -> the host -> each crewmate
## in range -> a VoiceSpeaker on the talker's head. The host decides who hears whom, so a
## player who's blacked out or out of range isn't sent to anyone, whatever a client says.
##
## Packets are unreliable and have a channel of their own, so they never hold up anything
## else, and a lost one is filled in. About 4 kB/s for each player talking, and nothing in
## silence. A packet holds up to two frames of 20 ms: one byte of flags (LAST), the number of
## its first frame (two bytes, counting on through every pause), and each frame after two
## bytes with its length.
##
## The microphone is open only during a session in which it isn't muted, or while the settings
## show its meter. Nothing from it is kept. macOS asks for permission when it first opens. A
## headless run has none. --voice-tone=HZ (after `--`) talks with a steady tone instead of a
## microphone, for tests.
##
## The settings (Settings): microphone, mic_level, mic_muted, voice_mode, voice_volume.

enum Mic { OFF, OPENING, WORKING, MISSING, SILENT }

## How far a voice carries. It's silent from there on.
const RANGE_M := 16.0
## The host sends a bit further, because players aren't quite where it sees them.
const RANGE_SLACK_M := 2.0
const FRAMES_A_PACKET := 2
const LAST := 1
## With the open microphone, a sound is sent if it's this loud (root mean square) and this
## many times louder than the room usually is.
const GATE_LEVEL := 0.01
const GATE_OVER_ROOM := 3.0
## The open microphone goes on this long after a sound, and starts this many frames before it.
const HANG_S := 0.4
const LEAD_FRAMES := 4
## What the host passes on for one player: this many packets a second, or so many at once
## after a stall.
const PACKETS_PER_S := 35.0
const PACKETS_AT_ONCE := 40.0
## No sound at all from an open microphone for this long is a problem to tell the player.
const PATIENCE_S := 3.0
const RETRY_S := 5.0
## The HUD says all of what's wrong for this long, and then only that something is.
const TELL_S := 20.0
const TONE_LEVEL := 0.3
const SHORT_PROBLEM := "Crewmates can't hear you: see Settings, Audio"
const BUS := &"Voice"
## How long the game waits before it quits, once crewmates' voices have stopped. The sound's
## mixer lets go of them meanwhile. If it still has one when the engine puts the add-on away,
## Windows says that the game crashed.
const QUIET_S := 0.2

var mic := Mic.OFF
## How loud the microphone is now, 0 to 1, for the settings' meter, and whether that's enough
## to be sent.
var level := 0.0
var is_loud := false
## Whether this player is being sent to the host.
var is_talking := false
## The settings' meter is on screen, so the microphone is open also outside a session.
var is_metering := false
## How many packets this peer has sent, and has been sent by each player. For tests.
var sent := 0
var received := {}

var _tone := 0.0
var _has_microphone := DisplayServer.get_name() != "headless"
var _works := VoiceCodec.works()
var _encoder: VoiceCodec.Encoder
var _rate := 0
var _device := ""
var _opened_ms := 0
var _retry_ms := 0
var _heard_sound := false
var _frames_ms := 0  # When the microphone last gave anything, silence included.
var _problem := ""
var _problem_ms := 0
var _room := 0.0  # How loud it usually is here.
var _loud_ms := -100000
var _fed := 0  # Chunks since the last one sent.
var _number := 0
var _frames: Array[PackedByteArray] = []
var _tone_start_us := 0
var _tone_frames := 0
var _speakers := {}
var _is_quitting := false
# Host only: how many more packets each player may send now, and when that was worked out.
var _allowance := {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--voice-tone="):
			_tone = arg.trim_prefix("--voice-tone=").to_float()
	if not _works:
		print("[voice] no voice chat: the TwoVoIP add-on didn't load")
	_add_bus(BUS, &"Master")
	for i in Network.MAX_PLAYERS - 1:
		_add_bus(_bus_of(i), BUS)
		AudioServer.add_bus_effect(AudioServer.get_bus_index(_bus_of(i)), AudioEffectLowPassFilter.new())
	Settings.changed.connect(_use_settings)
	_use_settings()
	Network.session_ended.connect(_on_session_ended)
	Network.player_left.connect(func(peer: int) -> void: _allowance.erase(peer))


func _exit_tree() -> void:
	_close()


func _notification(what: int) -> void:
	# Without a voice heard so far, the window closes by itself (auto_accept_quit).
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit and not _is_quitting:
		await hush()
		get_tree().quit()


## Before quitting: stops every crewmate's voice for good, and waits until that's done.
func hush() -> void:
	_is_quitting = true
	for speaker: Variant in _speakers.values():
		if is_instance_valid(speaker):
			speaker.queue_free()
	_speakers.clear()
	await get_tree().create_timer(QUIET_S, true, false, true).timeout


# --- What the rest of the game asks ------------------------------------------------

## How wide a player's mouth is open, 0 to 1, from what this peer hears of them now.
func mouth_of(peer_id: int) -> float:
	var speaker := speaker_of(peer_id)
	return speaker.mouth if speaker else 0.0


## Where this peer hears a player from, or null if it hasn't yet.
func speaker_of(peer_id: int) -> VoiceSpeaker:
	var speaker: Variant = _speakers.get(peer_id)
	return speaker if is_instance_valid(speaker) else null


## What the HUD says about this player's own voice. "" if there's nothing to say.
func status() -> String:
	var why := problem()
	if why != _problem:
		_problem = why
		_problem_ms = Time.get_ticks_msec()
	if why != "":
		return why if Time.get_ticks_msec() - _problem_ms < TELL_S * 1000.0 else SHORT_PROBLEM
	if Settings.values.mic_muted:
		return "Microphone muted"
	if is_talking:
		return "Talking"
	return "Hold %s to talk" % _talk_key() if Settings.values.voice_mode == "push" else ""


## Why crewmates can't hear this player, and what to do about it, or "".
func problem() -> String:
	return problem_text(mic, _works, OS.get_name())


static func problem_text(state: Mic, works: bool, system: String) -> String:
	if not works:
		return "Voice chat doesn't work on this computer: its add-on didn't load. The game still does."
	var where: String = {"macOS": "System Settings > Privacy & Security > Microphone",
		"Windows": "Settings > Privacy & security > Microphone"}.get(system, "the system's settings")
	match state:
		Mic.MISSING:
			return "No microphone works, so crewmates can't hear you. Is one plugged in, and allowed in %s?" % where
		Mic.SILENT:
			return "Your microphone is silent, so crewmates can't hear you. Is it allowed in %s?" % where
	return ""


static func _talk_key() -> String:
	for event in InputMap.action_get_events("talk"):
		if event is InputEventKey and DisplayServer.get_name() != "headless":
			return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode))
	return "V"


# --- The microphone ------------------------------------------------------------------

func _use_settings() -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(BUS), Settings.values.voice_volume / 100.0)
	if _encoder:
		_encoder.set_gain(Settings.values.mic_level / 100.0)
	if mic != Mic.OFF and _device != Settings.values.microphone:
		_close()


func _process(_delta: float) -> void:
	if not _works:
		return
	var wanted: bool = is_metering or Network.is_in_session() and not Settings.values.mic_muted
	if _tone > 0.0:
		_process_tone(wanted)
		return
	if not _has_microphone:
		return
	if not wanted:
		_close()
		return
	# A silent one is opened again too: it may have been allowed since, or plugged in again.
	if mic == Mic.OFF or mic in [Mic.MISSING, Mic.SILENT] and Time.get_ticks_msec() > _retry_ms:
		_open()
	if mic == Mic.MISSING:
		return
	if int(AudioServer.get_input_mix_rate()) != _rate:
		_make_encoder(int(AudioServer.get_input_mix_rate()))
	if _encoder == null:
		return
	while true:
		var sound := AudioServer.get_input_frames(_encoder.chunk)
		if sound.size() < _encoder.chunk:
			break
		_frames_ms = Time.get_ticks_msec()
		_take(sound)
	var patient_ms := Time.get_ticks_msec() - roundi(PATIENCE_S * 1000.0)
	if _frames_ms < patient_ms or not _heard_sound and _opened_ms < patient_ms:
		mic = Mic.SILENT
	elif _heard_sound:
		mic = Mic.WORKING


func _open() -> void:
	_retry_ms = Time.get_ticks_msec() + roundi(RETRY_S * 1000.0)
	if mic == Mic.SILENT:
		AudioServer.set_input_device_active(false)
	_device = Settings.values.microphone
	var devices := AudioServer.get_input_device_list()
	AudioServer.input_device = Settings.microphone_here(_device, devices)
	# "Default" is always there.
	if devices.size() < 2 or AudioServer.set_input_device_active(true) != OK:
		if mic != Mic.MISSING:
			print("[voice] no microphone")
		mic = Mic.MISSING
		return
	# One that's tried again stays what it was until there's sound.
	if mic != Mic.SILENT:
		mic = Mic.OPENING
		_opened_ms = Time.get_ticks_msec()
		print("[voice] microphone open at %d Hz" % int(AudioServer.get_input_mix_rate()))
	_frames_ms = Time.get_ticks_msec()
	_heard_sound = false
	_room = 0.0
	_make_encoder(int(AudioServer.get_input_mix_rate()))


func _close() -> void:
	if mic == Mic.OFF:
		return
	_stop_talking()
	if mic != Mic.MISSING and _tone <= 0.0:
		AudioServer.set_input_device_active(false)
	mic = Mic.OFF
	level = 0.0
	is_loud = false


func _make_encoder(rate: int) -> void:
	_stop_talking()
	_rate = rate
	_encoder = VoiceCodec.Encoder.new(rate) if rate > 0 else null
	_fed = 0
	if _encoder and _encoder.is_ready():
		_encoder.set_gain(Settings.values.mic_level / 100.0)
	else:
		_encoder = null


func _process_tone(wanted: bool) -> void:
	if not wanted:
		_close()
		return
	if mic == Mic.OFF:
		_make_encoder(VoiceCodec.RATE)
		mic = Mic.WORKING
		_tone_start_us = Time.get_ticks_usec()
		_tone_frames = 0
	while _tone_frames < (Time.get_ticks_usec() - _tone_start_us) * 1e-6 * VoiceCodec.RATE:
		var sound := PackedVector2Array()
		sound.resize(_encoder.chunk)
		for i in _encoder.chunk:
			sound[i] = Vector2.ONE * TONE_LEVEL * sin(TAU * fmod(_tone * (_tone_frames + i) / VoiceCodec.RATE, 1.0))
		_tone_frames += _encoder.chunk
		_take(sound)


## One chunk of the microphone: works out whether it's sent, and sends it.
func _take(sound: PackedVector2Array) -> void:
	_encoder.feed(sound)
	_fed += 1
	_heard_sound = _heard_sound or _encoder.level > 0.0
	level = _encoder.level
	_room += (level - _room) * (0.2 if level < _room else 0.002)
	is_loud = _tone > 0.0 or level > maxf(GATE_LEVEL, _room * GATE_OVER_ROOM)
	var now := Time.get_ticks_msec()
	if is_loud:
		_loud_ms = now
	var pushes: bool = Settings.values.voice_mode == "push"
	var me := get_tree().get_first_node_in_group("local_player") as Player
	var talks: bool = Network.is_in_session() and me != null and not Settings.values.mic_muted \
		and not is_out(me.peer_id()) and (me.wants_to_talk() if pushes else now - _loud_ms < HANG_S * 1000.0)
	if not talks:
		_stop_talking()
		return
	var lead := 0
	if not is_talking:
		is_talking = true
		_encoder.restart()
		lead = 0 if pushes else mini(LEAD_FRAMES, _fed - 1)
	for back in range(lead, -1, -1):
		_frames.append(_encoder.packet(back))
		if _frames.size() == FRAMES_A_PACKET:
			_send(false)
	_fed = 0


func _stop_talking() -> void:
	if not is_talking:
		return
	is_talking = false
	_send(true)


# --- Over the network ------------------------------------------------------------------

## A blacked-out player says and is heard saying nothing.
func is_out(peer_id: int) -> bool:
	var air := LifeSupport.find(get_tree())
	return air != null and air.breathing_of(peer_id)[0] == LifeSupport.Source.BLACKOUT


static func pack(number: int, frames: Array[PackedByteArray], last: bool) -> PackedByteArray:
	var data := PackedByteArray([LAST if last else 0, number & 0xff, number >> 8 & 0xff])
	for frame in frames:
		data.append_array([frame.size() & 0xff, frame.size() >> 8])
		data.append_array(frame)
	return data


## {"last", "number", "frames"}, or nothing if it isn't one of ours. It comes from another
## computer, so it may hold anything.
static func unpack(data: PackedByteArray) -> Dictionary:
	if data.size() < 3 or data[0] > LAST:
		return {}
	var frames: Array[PackedByteArray] = []
	var at := 3
	while at < data.size():
		if at + 2 > data.size() or frames.size() == FRAMES_A_PACKET:
			return {}
		var size := data[at] | data[at + 1] << 8
		if size == 0 or size > VoiceCodec.MAX_FRAME_BYTES or at + 2 + size > data.size():
			return {}
		frames.append(data.slice(at + 2, at + 2 + size))
		at += 2 + size
	return {"last": data[0] == LAST, "number": data[1] | data[2] << 8, "frames": frames}


func _send(last: bool) -> void:
	var data := pack(_number, _frames, last)
	_number = (_number + _frames.size()) & 0xffff
	_frames.clear()
	if not Network.is_in_session():
		return
	sent += 1
	if multiplayer.is_server():
		_host_pass_on(1, data)
	else:
		_say.rpc_id(1, data)


@rpc("any_peer", "unreliable", "call_remote", 2)
func _say(data: PackedByteArray) -> void:
	if multiplayer.is_server():
		_host_pass_on(multiplayer.get_remote_sender_id(), data)


## Host only: sends a player's voice to everyone near enough to hear it.
func _host_pass_on(from: int, data: PackedByteArray) -> void:
	var talker := Player.find(get_tree(), from)
	if talker == null or is_out(from) or unpack(data).is_empty() or not _may_pass(from):
		return
	for listener: Player in get_tree().get_nodes_in_group("players"):
		var to := listener.peer_id()
		if to == from or talker.global_position.distance_to(listener.global_position) > RANGE_M + RANGE_SLACK_M:
			continue
		if to == 1:
			_play(from, data)
		elif multiplayer.get_peers().has(to):
			_hear.rpc_id(to, from, data)


func _may_pass(from: int) -> bool:
	var now := Time.get_ticks_msec()
	var was: Array = _allowance.get(from, [PACKETS_AT_ONCE, now])
	var left := minf(was[0] + (now - was[1]) / 1000.0 * PACKETS_PER_S, PACKETS_AT_ONCE)
	_allowance[from] = [maxf(left - 1.0, 0.0), now]
	return left >= 1.0


@rpc("authority", "unreliable", "call_remote", 2)
func _hear(from: int, data: PackedByteArray) -> void:
	_play(from, data)


func _play(from: int, data: PackedByteArray) -> void:
	var packet := unpack(data)
	var talker := Player.find(get_tree(), from)
	if packet.is_empty() or not _works or _is_quitting or talker == null or talker.is_multiplayer_authority():
		return
	received[from] = received.get(from, 0) + 1
	var speaker := speaker_of(from)
	if speaker == null:
		get_tree().auto_accept_quit = false  # See _notification().
		speaker = VoiceSpeaker.new(_free_bus())
		_speakers[from] = speaker
		talker.add_voice(speaker)
	speaker.hear(packet)


func _on_session_ended(_reason: String) -> void:
	# The speakers go with their players.
	_speakers.clear()
	_allowance.clear()
	_frames.clear()
	is_talking = false


# --- Buses: one for each crewmate's voice, with its own muffling --------------------------

static func _bus_of(i: int) -> StringName:
	return StringName("%s%d" % [BUS, i + 1])


func _add_bus(bus: StringName, to: StringName) -> void:
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus)
	AudioServer.set_bus_send(i, to)


func _free_bus() -> StringName:
	var used := []
	for speaker: Variant in _speakers.values():
		if is_instance_valid(speaker) and not speaker.is_queued_for_deletion():
			used.append(speaker.bus)
	for i in Network.MAX_PLAYERS - 1:
		if not used.has(_bus_of(i)):
			return _bus_of(i)
	return BUS
