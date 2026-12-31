class_name VoiceSpeaker
extends AudioStreamPlayer3D
## One crewmate's voice, at their head (Voice makes it and passes it their packets). It
## waits a moment before it plays, so that packets that come unevenly don't leave gaps, and
## waits longer after it has run dry. It works out what's between that head and this
## player's ears by itself, on each peer, so nothing is sent for that.

## It's as loud as spoken up to about this far, and then fades out to Voice.RANGE_M.
const NEAR_M := 3.0
## Behind a wall, a shut door or a shut hatch: this much quieter, and nothing much above
## this pitch.
const MUFFLED_DB := 9.0
const MUFFLED_HZ := 700.0
const CLEAR_HZ := 20000.0
## The filter's pitch stays under this share of the sound output's rate. At half of it and up
## the filter breaks, and the voice goes silent. A wireless headset with its microphone in use
## often plays at 16000 or 24000 Hz.
const MOST_OF_RATE := 0.4
const MUFFLE_SPEED := 9.0
## The lines that have to be free, side by side from ear to mouth: with only the middle one,
## a rail or a table's edge would muffle a voice. Up to CLEAR_LINES of them may be blocked.
const LINES: Array[Vector2] = [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.25), Vector2(0, -0.25)]
const CLEAR_LINES := 1
const TICKS_A_LOOK := 4

## How long it waits before it plays, in seconds.
const MIN_WAIT := 0.1
const MAX_WAIT := 0.3
const MORE_WAIT := 0.04
const LESS_WAIT := 0.01
## More than this beyond the wait is a backlog, and is skipped at once.
const BACKLOG := 0.3
## A voice that was held up, or a clock a little slower than the talker's, leaves it further
## behind than it has to be. If it was never less than this beyond the wait for CATCH_UP_MS,
## it skips one frame of 20 ms, which is hardly heard, and looks again.
const SPARE := 0.05
const CATCH_UP_MS := 400
## No packets for this long: they've stopped, and the last one was lost.
const GONE_MS := 300
## The most lost frames in a row that are filled in.
const MAX_FILL := 5

const MOUTH_GAIN := 3.5
const MOUTH_SPEED := 22.0
## How fast it shuts after a loud sound. Sound is mixed less often than frames are drawn, so
## not every frame has some.
const MOUTH_FALL := 9.0

enum { SILENT, WAITING, PLAYING }

## How wide the mouth is open, 0 to 1.
var mouth := 0.0
## How much the ship muffles this voice, 0 to 1.
var muffled := 0.0
## How many frames never came, how many were skipped as a backlog, and how often it ran dry.
## For tests.
var lost := 0
var skipped := 0
var gaps := 0

var _decoder := VoiceCodec.Decoder.new()
var _state := SILENT
var _wait := MIN_WAIT
var _next := -1
var _heard_ms := 0
var _dry := 0.0
var _ran_dry := false
var _blocked := 0.0
var _peak := 0.0
var _least := INF  # Queued since _least_ms.
var _least_ms := 0
var _tick := randi() % TICKS_A_LOOK
var _looked := false


func _init(to_bus: StringName) -> void:
	name = "Voice"
	bus = to_bus
	stream = VoiceCodec.Decoder.stream()
	unit_size = NEAR_M
	max_distance = Voice.RANGE_M
	attenuation_filter_db = -12.0


func _ready() -> void:
	play()
	_decoder.use(get_stream_playback())


## For logs and tests.
func describe() -> String:
	return "%.0f ms waiting, lost %d, skipped %d, ran dry %d times" % [_decoder.queued_s() * 1000.0, lost, skipped, gaps]


## A packet from Voice.unpack().
func hear(packet: Dictionary) -> void:
	var gap := 0
	if _next >= 0:
		gap = wrapi(packet.number - _next, -32768, 32768)
		if gap < 0 and gap > -100:
			return  # Too late: it has been filled in.
	_heard_ms = Time.get_ticks_msec()
	_next = (packet.number + packet.frames.size()) & 0xffff
	if _state != SILENT and gap > 0:
		lost += gap
		for i in gap if gap <= MAX_FILL else 0:
			_decoder.push_lost()
	var frames: Array = packet.frames
	var skip := frames.size() if _decoder.queued_s() > _wait + BACKLOG else mini(_catch_up(), frames.size())
	skipped += skip
	for frame: PackedByteArray in frames.slice(skip):
		_decoder.push(frame)
	if _state == SILENT and not packet.last:
		_state = WAITING
		_ran_dry = false
		_least = INF
		_least_ms = _heard_ms
	if packet.last and _state != SILENT:
		_end()


## How many frames to skip now: one, or none.
func _catch_up() -> int:
	if _state != PLAYING:
		return 0
	_least = minf(_least, _decoder.queued_s())
	if Time.get_ticks_msec() - _least_ms < CATCH_UP_MS:
		return 0
	var is_behind := _least > _wait + SPARE
	_least = INF
	_least_ms = Time.get_ticks_msec()
	return 1 if is_behind else 0


## Plays what's left, and then nothing until there's more.
func _end() -> void:
	if _state == WAITING:
		_decoder.resume()
	_decoder.finish()
	_state = SILENT
	if not _ran_dry:
		_wait = maxf(_wait - LESS_WAIT, MIN_WAIT)


func _process(delta: float) -> void:
	var is_gone := Time.get_ticks_msec() - _heard_ms > GONE_MS
	var dry := _decoder.dry_s()
	if _state == WAITING:
		if _decoder.queued_s() >= _wait:
			_decoder.resume()
			_state = PLAYING
		elif is_gone:
			_end()
	elif _state == PLAYING and is_gone:
		_end()
	elif _state == PLAYING and dry > _dry:
		_ran_dry = true
		gaps += 1
		_wait = minf(_wait + MORE_WAIT, MAX_WAIT)
		_decoder.finish()
		_state = WAITING
	_dry = dry
	_peak = maxf(_decoder.loudness(), _peak * exp(-MOUTH_FALL * delta))
	mouth = lerpf(mouth, clampf(_peak * MOUTH_GAIN, 0.0, 1.0), 1.0 - exp(-MOUTH_SPEED * delta))
	muffled = lerpf(muffled, _blocked, 1.0 - exp(-MUFFLE_SPEED * delta))
	volume_db = -MUFFLED_DB * muffled
	var index := AudioServer.get_bus_index(bus)
	if AudioServer.get_bus_effect_count(index) > 0:
		var filter := AudioServer.get_bus_effect(index, 0) as AudioEffectLowPassFilter
		AudioServer.set_bus_effect_enabled(index, 0, muffled > 0.02)
		filter.cutoff_hz = filter_hz(muffled, AudioServer.get_mix_rate())


## Nothing much above this pitch is heard, muffled this much, with the sound output at `rate`.
static func filter_hz(how_muffled: float, rate: float) -> float:
	return minf(CLEAR_HZ * pow(MUFFLED_HZ / CLEAR_HZ, how_muffled), rate * MOST_OF_RATE)


func _physics_process(_delta: float) -> void:
	_tick += 1
	if _looked and _tick % TICKS_A_LOOK != 0:
		return
	# Not the viewport's camera: at the contract terminal that's at the screen (TerminalView),
	# and the ears stay on the head.
	var me := get_tree().get_first_node_in_group("local_player") as Player
	if me == null:
		return
	_blocked = _share_blocked(me.eyes().origin, global_position)
	if not _looked:
		_looked = true
		muffled = _blocked


func _share_blocked(ear: Vector3, head: Vector3) -> float:
	var way := head - ear
	if way.length() < 0.5:
		return 0.0
	var side := way.cross(Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT).normalized()
	var up := side.cross(way).normalized()
	var space := get_world_3d().direct_space_state
	var blocked := 0
	for line in LINES:
		var off := side * line.x + up * line.y
		blocked += 0 if space.intersect_ray(PhysicsRayQueryParameters3D.create(ear + off, head + off, Player.LAYER_WORLD)).is_empty() else 1
	return clampf(float(blocked - CLEAR_LINES) / (LINES.size() - CLEAR_LINES), 0.0, 1.0)
