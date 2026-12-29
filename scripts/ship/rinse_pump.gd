class_name RinsePump
extends HandControl
## The hand pump on the galley's counter, a game of timing. It rinses the spent cartridge
## in the cradle beside it (RinseCradle), and RecyclerCartridge.RINSES good strokes make
## that fresh. It works during an alarm, because that's when a crew needs it.
##
## A tap of E takes the handle, and the needle on the gauge starts to swing. From then on a
## tap pushes. In the green that's a good stroke and rinses once. Outside it's wasted. Both
## drop the needle, and it swings again once the handle is back up, later after a wasted
## one. The green is wider while another player holds the hose steady (RinseHose). Looking
## away, moving away, a blackout or a clean cartridge ends it. The rinses stay on the
## cartridge.
##
## The host owns the strokes, but judges each by what the player saw. The needle follows a
## clock that starts when the handle is taken. The player's own peer starts it right away,
## and the host when it hears of it, so the lag cancels out. A push carries the reading of
## the player's clock and whether their green was wide, and their peer shows the result at
## once, by the same rule. The host trusts both up to LAG_LIMIT_MS. After each push it sends
## the swing to everyone.

## The needle's way from rest to the end of the gauge and back.
const SWING_MS := 2600
## The green: from and to where the needle is in it. 0 is at rest, 1 the end of the gauge.
const GREEN := Vector2(0.55, 0.8)
const WIDE_GREEN := Vector2(0.42, 0.9)
## From a push until the needle swings again. With these, RINSES strokes take about 20 s
## when every one is good, and 45 s when every other one is wasted.
const GOOD_MS := 1200
const WASTED_MS := 1700
const DROP_MS := 250
## How far the host lets a player's clock, or their word on the hose, be off from its own.
const LAG_LIMIT_MS := 500
const CRADLE := "RinseCradle"
## The handle's angle at rest and at the end of a stroke.
const UP := -0.5
const DOWN := 0.45
## The needle's angle to either side of upright.
const NEEDLE_TURN := 2.27
const GAUGE := Vector3(0, 0.63, 0.02)
const GAUGE_RADIUS := 0.12

var _hose: RinseHose
var _player: Player
# When the clock was at 0, in this peer's time. The times below are on that clock.
var _zero_ms := 0
## The time the needle is drawn at, which is what a push goes by.
var _seen := 0
# When the needle swings from rest (again), when the last push was, and how high it came.
var _from := 0
var _pushed := -WASTED_MS
var _height := 0.0
var _good := false
# This player's pushes, and the last one the host answered.
var _pushes := 0
var _heard := 0
# Host: who the clock was started for. (`holder` has changed already in _on_state().)
var _started_for := 0
# Host: when somebody last held the hose steady.
var _steady_ms := -LAG_LIMIT_MS
# Where the needle is drawn.
var _at_needle := 0.0

var _handle: Node3D
var _needle: Node3D
var _bands: Array[Node3D] = []
var _lamps: Array[Node3D] = []


func _ready() -> void:
	super()
	_hose = get_node("../RinseHose")


## Where the needle is, `ms` after it starts to swing.
static func swing(ms: int) -> float:
	return (1.0 - cos(TAU * ms / SWING_MS)) / 2.0


static func is_green(height: float, wide: bool) -> bool:
	var green := WIDE_GREEN if wide else GREEN
	return height >= green.x and height <= green.y


## Whether someone other than the one at the handle holds the hose, so the green is wide.
func is_steady() -> bool:
	return _hose.hand() != 0 and _hose.hand() != hand()


func needle() -> float:
	return _at_needle


func is_recovering() -> bool:
	return _seen < _from


func describe() -> String:
	return "%s needle %.2f %s%s" % [super(), _at_needle, "wide" if is_steady() else "narrow", " recovering" if is_recovering() else ""]


# --- For the player ----------------------------------------------------------------

func interact(player: Node) -> void:
	if _mine:
		_push()
	elif _dirty() and _is_free():
		_player = player
		_mine = true
		_restart()
		_ask(TAKE)
		_wake()


func keeps_hold(player: Player) -> bool:
	return super(player) and _dirty() != null


func _is_held_kind() -> bool:
	return true


## Its value isn't used: strokes go through _rpc_push().
func _result(_to: int) -> int:
	return -1


func _action_hint() -> String:
	if _dirty() == null:
		var cradle := ItemSocket.find(get_tree(), CRADLE)
		return "The cartridge is clean" if cradle and cradle.shown_occupant() else "Rinse pump: put a spent cartridge under the tap first"
	var rinsed := rinsed_text()
	if not _mine:
		return "E: take the pump's handle %s" % rinsed
	if is_recovering():
		return "%s %s" % ["Good stroke" if _good else "Wasted: wait for the green", rinsed]
	return "E: push when the needle is in the green %s" % rinsed


## How far the cartridge in the cradle is, or "" without a spent one.
func rinsed_text() -> String:
	var cartridge := _dirty()
	return "(rinsed %d of %d)" % [cartridge.rinsed, RecyclerCartridge.RINSES] if cartridge else ""


## The spent cartridge in the cradle, or null.
func _dirty() -> RecyclerCartridge:
	var cradle := ItemSocket.find(get_tree(), CRADLE)
	var cartridge := cradle.shown_occupant() as RecyclerCartridge if cradle else null
	return cartridge if cartridge and cartridge.spent else null


func _push() -> void:
	if is_recovering():
		return
	_pushes += 1
	var wide := is_steady()
	if multiplayer.is_server():
		_rpc_push(_seen, wide, _pushes)
	else:
		_stroke(_seen, wide)
		_rpc_push.rpc_id(1, _seen, wide, _pushes)


# --- The swing -----------------------------------------------------------------------

func _now() -> int:
	return Time.get_ticks_msec() - _zero_ms


## Sets the clock to 0. The handle still has to come back up from the last stroke.
func _restart() -> void:
	var now := _now()
	_zero_ms += now
	_from = maxi(_from - now, 0)
	_pushed -= now
	_seen = 0


func _stroke(at: int, wide: bool) -> void:
	_height = swing(at - _from)
	_good = is_green(_height, wide)
	_pushed = at
	_from = at + (GOOD_MS if _good else WASTED_MS)
	_wake()


# --- Host --------------------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_push(at: int, wide: bool, ask: int) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	if holder == peer and _may_use(peer):
		at = clampi(at, _now() - LAG_LIMIT_MS, _now() + LAG_LIMIT_MS)
		if at >= _from:
			_stroke(at, wide and Time.get_ticks_msec() - _steady_ms <= LAG_LIMIT_MS)
			print("[pump] %d pushed at %.2f: %s" % [peer, _height, "good" if _good else "wasted"])
			if _good:
				_dirty().host_rinse()
	_send_swing(peer, ask)


func _may_use(peer: int) -> bool:
	return super(peer) and _dirty() != null


## Somebody else took the handle: the clock starts again.
func _on_state(_p_value: int, p_holder: int) -> void:
	if not multiplayer.is_server() or p_holder == _started_for:
		return
	_started_for = p_holder
	if p_holder != 0:
		_restart()
		_send_swing()


func _send_swing(by := 0, ask := 0) -> void:
	_rpc_swing.rpc(_now(), _from, _pushed, _height, _good, by, ask)


func _on_peer_connected(peer_id: int) -> void:
	super(peer_id)
	if multiplayer.is_server():
		_rpc_swing.rpc_id(peer_id, _now(), _from, _pushed, _height, _good, 0, 0)


func _physics_process(delta: float) -> void:
	super(delta)
	if is_steady():
		_steady_ms = Time.get_ticks_msec()
	if _mine and (_player.input_locked or _player.is_blacked_out() or not keeps_hold(_player) \
			or _player.interact_target() != self):
		let_go()


# --- Every peer ----------------------------------------------------------------------

## `by` and `ask` say whose push this answers, or are 0. The player at the handle keeps
## their own clock, unless it's too far off for the host.
@rpc("authority", "reliable")
func _rpc_swing(clock: int, from: int, pushed: int, height: float, good: bool, by: int, ask: int) -> void:
	if by == multiplayer.get_unique_id():
		_heard = ask
	if _mine and _heard < _pushes:
		return
	clock += int(Network.pings_ms.get(1, 0) / 2.0)
	if not _mine or absi(clock - _now()) > LAG_LIMIT_MS:
		_zero_ms = Time.get_ticks_msec() - clock
		_seen = clock
	_from = from
	_pushed = pushed
	_height = height
	_good = good
	_wake()


func _on_session_ended(reason: String) -> void:
	_from = 0
	_pushed = -WASTED_MS
	_pushes = 0
	_heard = 0
	_started_for = 0
	super(reason)


# --- Looks ------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_seen = _now()
	if is_recovering():
		_at = sin(PI * (_seen - _pushed) / (_from - _pushed))
		_at_needle = _height * clampf(1.0 - float(_seen - _pushed) / DROP_MS, 0.0, 1.0)
	else:
		_at = 0.0
		_at_needle = swing(_seen - _from) if hand() != 0 else move_toward(_at_needle, 0.0, delta * 4.0)
		if hand() == 0 and _at_needle == 0.0:
			set_process(false)
	_pose()


## The hose shakes while someone pumps.
func _wake() -> void:
	super()
	if _hose:
		_hose._wake()


func _pose() -> void:
	_handle.rotation.x = lerpf(UP, DOWN, _at)
	_needle.rotation.z = lerpf(NEEDLE_TURN, -NEEDLE_TURN, _at_needle)
	_lamps[0].visible = is_recovering() and _good
	_lamps[1].visible = is_recovering() and not _good


## The hose was taken or let go.
func show_green() -> void:
	_bands[0].visible = not is_steady()
	_bands[1].visible = is_steady()


## A crewmate's fist goes round the bar of the handle, wherever that is.
func hand_place() -> Vector3:
	return _handle.to_global(Vector3(0, 0, 0.24))


func hand_hold() -> Dictionary:
	return {"along": global_basis.x}


func _build() -> void:
	var kit := ShipKit.new()
	kit.cylinder("dark", 0.065, 0.03, ShipKit.at(0, 0.015, 0.08))
	kit.cylinder("steel", 0.045, 0.34, ShipKit.at(0, 0.19, 0.08))
	kit.ball("brass", 0.052, ShipKit.at(0, 0.36, 0.08))
	kit.cylinder("steel", 0.016, 0.52, ShipKit.at(0, 0.26, -0.02))
	var face := Vector3(PI / 2.0, 0, 0)
	kit.cylinder("brass", GAUGE_RADIUS, 0.04, ShipKit.at(GAUGE.x, GAUGE.y, GAUGE.z - 0.02, face), -1.0, ShipKit.GLOSS, 32)
	kit.cylinder("ink", GAUGE_RADIUS - 0.01, 0.004, ShipKit.at(GAUGE.x, GAUGE.y, GAUGE.z + 0.001, face), -1.0, ShipKit.MATTE, 32)
	# What tells the needle's place glows, to be read in an alarm's red light.
	for i in 11:
		var angle := lerpf(NEEDLE_TURN, -NEEDLE_TURN, i / 10.0)
		var tick := Transform3D(Basis(Vector3.BACK, angle), GAUGE + Vector3(0, 0, 0.004))
		kit.block("pale", Vector3(0.004, 0.014, 0.002), tick * ShipKit.at(0, GAUGE_RADIUS - 0.02, 0), 0.0005, ShipKit.GLOW)
	add_child(kit.build("Base"))
	add_child(ShipKit.lettering("Pump", ShipKit.at(0, 0.12, 0.128), Vector2(0.075, 0.03), "ink", 800))
	for green: Vector2 in [GREEN, WIDE_GREEN]:
		_bands.append(_band(green))
	_bands[1].visible = false
	for tint: String in ["cart", "alarm"]:
		kit = ShipKit.new()
		kit.ball(tint, 0.013, Transform3D(Basis.IDENTITY, GAUGE + Vector3(0, -0.065, 0.006)), ShipKit.GLOW)
		_lamps.append(kit.build("Lamp"))
		add_child(_lamps[-1])

	kit = ShipKit.new()
	kit.block("pale", Vector3(0.007, 0.1, 0.003), ShipKit.at(0, 0.04, 0), 0.001, ShipKit.GLOW)
	kit.cylinder("brass", 0.012, 0.008, ShipKit.at(0, 0, 0, face))
	_needle = kit.build("Needle")
	_needle.position = GAUGE + Vector3(0, 0, 0.012)
	_no_shadow(_needle)
	add_child(_needle)
	kit = ShipKit.new()
	kit.cylinder("steel", 0.014, 0.24, ShipKit.at(0, 0, 0.12, face))
	kit.capsule("grip", 0.022, 0.12, ShipKit.at(0, 0, 0.24, Vector3(0, 0, PI / 2.0)))
	_handle = kit.build("Handle")
	_handle.position = Vector3(0, 0.37, 0.08)
	add_child(_handle)
	_box(Vector3(0.15, 0.46, 0.24), Vector3(0, 0.23, 0.1))
	_box(Vector3(0.26, 0.3, 0.06), Vector3(0, 0.61, 0.0))


## The part of the gauge that's green.
func _band(green: Vector2) -> Node3D:
	var outline := PackedVector2Array()
	for edge: Array in [[green.y, green.x, GAUGE_RADIUS - 0.012], [green.x, green.y, GAUGE_RADIUS - 0.045]]:
		for i in 13:
			var angle := PI / 2.0 + lerpf(NEEDLE_TURN, -NEEDLE_TURN, lerpf(edge[0], edge[1], i / 12.0))
			outline.append(Vector2.from_angle(angle) * edge[2])
	var kit := ShipKit.new()
	kit.cutout("cart", outline, 0.003, Transform3D(Basis.IDENTITY, GAUGE + Vector3(0, 0, 0.005)), ShipKit.GLOW)
	var band := kit.build("Green")
	add_child(band)
	return band


func _box(size: Vector3, middle: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = middle
	add_child(shape)
