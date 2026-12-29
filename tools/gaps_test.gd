extends SceneTree
## Hosts the test room and watches a client pace its length, as the host draws it. Run it
## with tools/gaps_test.sh, which starts the client (--bot-pace) and says what it checks.
## Options are in the environment variable GAPS, as the game warns of flags it doesn't
## know: watch=S, max-freeze=S, max-speed=M/S, max-wait=S and settled=S (check only from
## then on), with commas between. A limit that's left out isn't checked. Exits 0 if all is
## within the limits.

const FRAMES := 60
const START_LIMIT_S := 20.0
## CrewLook.DEFAULT.number, which the client has before it asks for any.
const DEFAULT_NUMBER := 7
## Where the client walks at an even speed, and the shaft's far wall, less its body.
const FROM_X := -3.0
const TO_X := 15.0
const WALL_X := 19.0 - 0.35
## How far into it the smoothing may draw the client for a moment.
const WALL_SLACK := 0.15

var _opt := {"watch": 20.0, "max-freeze": INF, "max-speed": INF, "max-wait": INF, "settled": 0.0}
var _t := 0.0
var _seen_s := -1.0  # Since the first number came, or -1.
var _still_s := 0.0
var _silent_s := 0.0
var _last := Vector3.INF
var _last_sync := Vector3.INF
var _freeze := 0.0
var _silence := 0.0
var _fastest := 0.0
var _furthest := -INF
var _frames := 0
var _walk_speed := 5.0
var _numbers: Array[int] = []
var _early := INF  # When number 0 would have come, by the quickest one.
var _came: Array[float] = []


func _initialize() -> void:
	for option in OS.get_environment("GAPS").split(",", false):
		var parts := option.split("=")
		if _opt.has(parts[0]):
			_opt[parts[0]] = parts[1].to_float()
	Engine.max_fps = FRAMES
	var watcher := Watcher.new()
	watcher.watch = _watch
	watcher.process_priority = 10000
	root.add_child.call_deferred(watcher)
	change_scene_to_file("res://scenes/main.tscn")


func _watch(delta: float) -> void:
	_t += delta
	if _seen_s < 0.0 and _t > START_LIMIT_S:
		_finish(["the client never paced"])
		return
	for player: Node3D in get_nodes_in_group("players"):
		if player.name != "1":
			_watch_player(player, delta)
			return
	if _seen_s >= 0.0:
		_finish(["the client left after %.0f s" % _seen_s])


func _watch_player(player: Node3D, delta: float) -> void:
	var number: int = player.look.number
	if _seen_s < 0.0:
		# The first few may come at once.
		if number == DEFAULT_NUMBER:
			return
		_seen_s = 0.0
	_seen_s += delta
	if _numbers.is_empty() or _numbers[-1] != number:
		_numbers.append(number)
		_came.append(_seen_s)
		_early = minf(_early, _seen_s - number * player.PACE_ASK_S)
	var at := player.global_position
	var sync: Vector3 = player.sync_position
	if _seen_s >= _opt.settled and at.x > FROM_X and at.x < TO_X and _last != Vector3.INF:
		_frames += 1
		var speed := at.distance_to(_last) / delta
		# Not when it's put back to the start.
		if at.x > _last.x - 8.0:
			_fastest = maxf(_fastest, speed)
		_still_s = _still_s + delta if speed < _walk_speed * 0.25 else 0.0
		_freeze = maxf(_freeze, _still_s)
		_silent_s = _silent_s + delta if sync == _last_sync else 0.0
		_silence = maxf(_silence, _silent_s)
	else:
		_still_s = 0.0
		_silent_s = 0.0
	_furthest = maxf(_furthest, at.x)
	_last = at
	_last_sync = sync
	if _seen_s >= _opt.watch:
		_judge(player.PACE_ASK_S)


func _judge(ask_s: float) -> void:
	var wait := 0.0
	for i in _numbers.size():
		if _came[i] >= _opt.settled:
			wait = maxf(wait, _came[i] - _numbers[i] * ask_s - _early)
	wait = maxf(wait, _seen_s - (_numbers[-1] + 1) * ask_s - _early)
	print("  %d frames: no update for %.2f s, drawn still for %.2f s, at most %.1f m/s, x up to %.2f; %d numbers, up to %.2f s late" % [
		_frames, _silence, _freeze, _fastest, _furthest, _numbers.size(), wait])
	var problems: Array[String] = []
	if _frames < FRAMES:
		problems.append("the client was seen walking in only %d frames" % _frames)
	if _freeze > _opt["max-freeze"]:
		problems.append("the client froze for %.2f s in mid-walk" % _freeze)
	if _fastest > _opt["max-speed"]:
		problems.append("the client jumped ahead at %.1f m/s" % _fastest)
	if _furthest > WALL_X + WALL_SLACK:
		problems.append("the client was drawn in the wall, at x %.2f" % _furthest)
	if wait > _opt["max-wait"]:
		problems.append("a reliable update was %.2f s late" % wait)
	_finish(problems)


func _finish(problems: Array) -> void:
	for problem: String in problems:
		printerr("FAIL: %s" % problem)
	if problems.is_empty():
		print("PASS")
	_t = -INF
	_seen_s = -INF
	quit(0 if problems.is_empty() else 1)


class Watcher extends Node:
	var watch: Callable

	func _process(delta: float) -> void:
		watch.call(delta)
