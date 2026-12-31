class_name VoiceCodec
extends RefCounted
## Turns sound into small packets and back, with Opus. This is the only script that touches
## the add-on that does it (addons/twovoip, TwoVoIP 6.6.2). To replace the add-on, write
## Encoder and Decoder again with the same functions: nothing else knows about it.
##
## It names the add-on's classes only as text, so that the game still runs, without voice,
## on a computer where the add-on doesn't load. Check works() before making either.

## What goes over the network: one voice, in frames of 20 ms.
const RATE := 48000
const FRAME := 960
const FRAME_S := 0.02
const BITRATE := 24000
## No frame of ours comes near this. A longer one isn't ours.
const MAX_FRAME_BYTES := 400
## The most the decoder keeps waiting to be played.
const BUFFER_S := 1.0

const _ENCODER := &"TwovoipOpusEncoder"
const _STREAM := &"AudioStreamOpus"


static func works() -> bool:
	return ClassDB.can_instantiate(_ENCODER) and ClassDB.can_instantiate(_STREAM)


## A microphone's sound to packets.
class Encoder:
	## How many of the microphone's frames feed() takes at once: 20 ms.
	var chunk := 0
	## How loud the last chunk was, 0 to 1 (its root mean square).
	var level := 0.0

	var _encoder: Object

	func _init(input_rate: int) -> void:
		var made: Object = ClassDB.instantiate(_ENCODER)
		# One channel, and neither the noise suppression nor the gain control.
		if made.initialize(input_rate, RATE, 1, 0, 0, FRAME) == OK and made.create_opus_encoder(BITRATE, 5, true):
			_encoder = made
			chunk = made.get_required_input_chunk_size()

	func is_ready() -> bool:
		return _encoder != null

	func set_gain(gain: float) -> void:
		_encoder.set_gain(gain)

	## Takes the next `chunk` frames of the microphone.
	func feed(sound: PackedVector2Array) -> void:
		level = _encoder.get_rms() if _encoder.process_chunk(sound) > 0 else 0.0

	## The last chunk as a packet, or the one `back` chunks before it (up to 1 s). Each one
	## at most once, in order.
	func packet(back := 0) -> PackedByteArray:
		return _encoder.encode_chunk(PackedByteArray(), back)

	## Call it before the first packet after a pause.
	func restart() -> void:
		_encoder.reset_opus_encoder()


## Packets to one voice. Give stream() to an audio player, play it, and pass its playback to
## use(). It's silent until resume().
class Decoder:
	var _playback: Object
	var _last_kind := PackedByteArray()

	static func stream() -> AudioStream:
		var made: AudioStream = ClassDB.instantiate(_STREAM)
		made.set("opus_sample_rate", RATE)
		made.set("opus_channels", 1)
		made.set("buffer_length", BUFFER_S)
		return made

	func use(playback: AudioStreamPlayback) -> void:
		_playback = playback

	func push(frame: PackedByteArray) -> void:
		if frame.is_empty() or _playback.available_space_frames() < FRAME:
			return
		_playback.push_opus_packet(frame, 0, 0)
		# An Opus frame with only its first byte, which says what kind it is, is a lost one:
		# the decoder then makes up 20 ms that go on from the last.
		_last_kind = PackedByteArray([frame[0] & 0xfc])

	## Fills in for one frame that never came.
	func push_lost() -> void:
		push(_last_kind)

	## How much is waiting to be played, in seconds.
	func queued_s() -> float:
		return float(_playback.queue_length_frames()) / RATE

	## Plays what's waiting and what comes.
	func resume() -> void:
		_playback.mark_end_opus_stream(true)

	## Plays what's waiting and then stops, without counting it as having run dry.
	func finish() -> void:
		_playback.mark_end_opus_stream(false)

	## The loudest it has played since the last call, 0 to 1.
	func loudness() -> float:
		return clampf(_playback.get_chunk_max(), 0.0, 1.0)

	## How much silence it has played for want of packets, in seconds.
	func dry_s() -> float:
		return float(_playback.get_underflow_frames()) / RATE
