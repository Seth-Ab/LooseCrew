extends SceneTree
## Hosts the test room and watches a client climb off the ladder onto the deck,
## as the host draws it. Run it with tools/mantle_test.sh, which starts the client
## (--bot-mantle). Exits 0 when CLIMBS climbs looked right, 1 on the first failure.

const CLIMBS := 3
const DECK_Y := 12.0
## The climb as it's watched: from this height until the player is this far onto the deck.
const FROM_Y := 10.6
const TO_X := 19.5
## The hand has to show on the ladder somewhere from this height up. That's lower than the
## climb, whose own few frames with the hand on the ladder one late packet could hide. The
## client starts at 8.8 and climbs at 3 m/s, so there are about 30 frames to see it in.
const HAND_FROM_Y := 9.0
## How much faster than the climb's top speed a drawn frame may move, for packets that
## arrive unevenly and are smoothed out: with --latency=120 and its jitter that gets to
## 1.8 times the top speed. A jump onto the deck is drawn at three times or more.
const SPEED_MARGIN := 2.4
const FRAMES := 60
const TIMEOUT_S := 25.0

var _t := 0.0
var _climbs := 0
var _frames := 0
var _fastest := 0.0
var _hand_frames := 0
var _last := Vector3.INF


func _initialize() -> void:
	Engine.max_fps = FRAMES
	var watcher := Watcher.new()
	watcher.watch = _watch
	watcher.process_priority = 10000
	root.add_child.call_deferred(watcher)
	change_scene_to_file("res://scenes/main.tscn")


func _watch(delta: float) -> void:
	_t += delta
	if _t > TIMEOUT_S:
		_finish("saw only %d climbs in %.0f s" % [_climbs, TIMEOUT_S])
		return
	for player: Node3D in get_nodes_in_group("players"):
		if player.name != "1":
			_watch_player(player, delta)


func _watch_player(player: Node3D, delta: float) -> void:
	var at := player.global_position
	var climbing := at.y > FROM_Y and at.x < TO_X and at.x > 18.0
	if at.y > HAND_FROM_Y and at.x < TO_X and at.x > 18.0 and player.is_gripping():
		_hand_frames += 1
	if climbing and _last != Vector3.INF:
		var speed := at.distance_to(_last) / delta
		_fastest = maxf(_fastest, speed)
		_frames += 1
		if speed > player.MANTLE_SPEED * SPEED_MARGIN:
			_finish("the client moved at %.1f m/s in a frame, at %s" % [speed, at])
			return
	elif _frames > 0:
		print("  climb %d: %d frames, at most %.1f m/s, hand seen on the ladder in %d" % [
			_climbs + 1, _frames, _fastest, _hand_frames])
		if _frames < 0.2 * FRAMES or _hand_frames == 0 or at.y < DECK_Y - 0.2 or player.is_gripping():
			_finish("a climb of %d frames ended at %s (hand seen on the ladder: %s, still on it: %s)" % [
				_frames, at, _hand_frames > 0, player.is_gripping()])
			return
		_climbs += 1
		_frames = 0
		_fastest = 0.0
		_hand_frames = 0
		if _climbs == CLIMBS:
			_finish("")
			return
	_last = at if climbing else Vector3.INF


func _finish(problem: String) -> void:
	if problem == "":
		print("PASS: the host saw %d climbs onto the deck, with no jump" % _climbs)
	else:
		printerr("FAIL: %s" % problem)
	_t = -INF
	quit(0 if problem == "" else 1)


class Watcher extends Node:
	var watch: Callable

	func _process(delta: float) -> void:
		watch.call(delta)
