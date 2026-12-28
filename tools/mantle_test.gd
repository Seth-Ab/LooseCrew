extends SceneTree
## Hosts the test room and watches a client climb off the ladder onto the deck,
## as the host draws it. Run it with tools/mantle_test.sh, which starts the client
## (--bot-mantle). Exits 0 when CLIMBS climbs looked right, 1 on the first failure.

const CLIMBS := 3
const DECK_Y := 12.0
## The climb as it's watched: from this height until the player is this far onto the deck.
const FROM_Y := 10.6
const TO_X := 19.5
## How much faster than the climb's top speed a drawn frame may move, for packets that
## arrive unevenly and are smoothed out. A jump onto the deck would be about four times
## the top speed.
const SPEED_MARGIN := 1.8
const FRAMES := 60
const TIMEOUT_S := 25.0

var _t := 0.0
var _climbs := 0
var _frames := 0
var _fastest := 0.0
var _held := false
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
	if climbing and _last != Vector3.INF:
		var speed := at.distance_to(_last) / delta
		_fastest = maxf(_fastest, speed)
		_frames += 1
		_held = _held or player.is_gripping()
		if speed > player.MANTLE_SPEED * SPEED_MARGIN:
			_finish("the client moved at %.1f m/s in a frame, at %s" % [speed, at])
			return
	elif _frames > 0:
		print("  climb %d: %d frames, at most %.1f m/s" % [_climbs + 1, _frames, _fastest])
		if _frames < 0.2 * FRAMES or not _held or at.y < DECK_Y - 0.2 or player.is_gripping():
			_finish("a climb of %d frames ended at %s (hand seen on the ladder: %s, still on it: %s)" % [
				_frames, at, _held, player.is_gripping()])
			return
		_climbs += 1
		_frames = 0
		_fastest = 0.0
		_held = false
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
