extends SceneTree
## A UDP relay that stands in for a bad connection between one client and the host, for
## tools/gaps_test.sh. The simulated latency in the game sits above ENet, so ENet doesn't
## notice it. This sits below, so ENet's own acknowledgements, resends and throttle see
## the late and lost packets.
##
## Options (after `--`): --listen=PORT, --to=PORT on this machine, and for each direction:
##   --delay=MS
##   --uneven=MS: up to that much more delay, changing every 100 ms.
##   --loss=PERCENT
##   --cut=MS, --every=MS: lose everything for the first --cut of every --every, once
##   CONNECT_S have passed, so that the client gets to join.
##   --rate=BYTES a second the link carries (0: no limit), and --queue=BYTES it holds back
##   before it drops packets, as a router does.
##   --slow-from=S, --slow-until=S: --rate and --uneven only count between these times
##   after the client's first packet.
## Quits once the client has said nothing for QUIET_S.

const QUIET_S := 4.0
const CONNECT_S := 2.0
const UDP_HEADER := 28

var _opt := {"listen": 0, "to": 0, "delay": 0.0, "uneven": 0.0, "loss": 0.0, "rate": 0.0,
	"queue": 65536.0, "cut": 0.0, "every": 1000.0, "slow-from": 0.0, "slow-until": 1e9}
var _in := PacketPeerUDP.new()   # The client talks to this one.
var _out := PacketPeerUDP.new()  # This one talks to the host.
var _start := -1.0
var _heard := 0.0
var _ways := [{"queue": [], "free": 0.0, "bytes": 0, "lost": 0}, {"queue": [], "free": 0.0, "bytes": 0, "lost": 0}]
var _extra := 0.0
var _extra_until := 0.0
var _report := 0.0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=")
		if _opt.has(parts[0]):
			_opt[parts[0]] = parts[1].to_float()
	Engine.max_fps = 500
	var err := _in.bind(int(_opt.listen), "127.0.0.1")
	if err == OK:
		err = _out.connect_to_host("127.0.0.1", int(_opt.to))
	if err != OK:
		printerr("ERROR: slow_link: %s" % error_string(err))
		quit(1)


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec() / 1e6
	if now > _extra_until:
		_extra_until = now + 0.1
		_extra = randf() * _opt.uneven / 1000.0
	while _in.get_available_packet_count() > 0:
		var data := _in.get_packet()
		_heard = now
		if _start < 0.0:
			_start = now
		_in.set_dest_address(_in.get_packet_ip(), _in.get_packet_port())
		_take(_ways[0], data, now)
	while _out.get_available_packet_count() > 0:
		_take(_ways[1], _out.get_packet(), now)
	for i in 2:
		var queue: Array = _ways[i].queue
		while not queue.is_empty() and queue[0][0] <= now:
			(_out if i == 0 else _in).put_packet(queue.pop_front()[1])
	if _start >= 0.0 and now - _report >= 1.0:
		_report = now
		print("[link] %.0f s: up %d B/s, %d lost, %.2f s behind; down %d B/s, %d lost, %.2f s behind" % [
			now - _start, _ways[0].bytes, _ways[0].lost, maxf(_ways[0].free - now, 0.0),
			_ways[1].bytes, _ways[1].lost, maxf(_ways[1].free - now, 0.0)])
		for way: Dictionary in _ways:
			way.bytes = 0
			way.lost = 0
	return _start >= 0.0 and now - _heard > QUIET_S


func _take(way: Dictionary, data: PackedByteArray, now: float) -> void:
	var size := data.size() + UDP_HEADER
	way.bytes += size
	var since := now - _start
	var due := now
	if randf() * 100.0 < _opt.loss \
			or (since > CONNECT_S and fmod(since * 1000.0, _opt.every) < _opt.cut):
		way.lost += 1
		return
	if since >= _opt["slow-from"] and since < _opt["slow-until"]:
		if _opt.rate > 0.0:
			way.free = maxf(way.free, now)
			if (way.free - now) * _opt.rate + size > _opt.queue:
				way.lost += 1
				return
			way.free += size / _opt.rate
			due = way.free
		due += _extra
	due += _opt.delay / 1000.0
	# In order, as a single route delivers them.
	if not way.queue.is_empty():
		due = maxf(due, way.queue[-1][0])
	way.queue.append([due, data])
