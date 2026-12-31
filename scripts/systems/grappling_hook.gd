class_name GrapplingHook
extends Item
## A handheld line for zero-g movement. With the hook in hand and gravity off,
## the holder presses Use (RMB) to fire the line up to RANGE along the look
## direction. It attaches to ship geometry (layer 1) or misses. While Use stays
## held, the holder's own peer reels them toward the anchor (Player._reel), and
## letting go detaches the line: the holder keeps their velocity.
##
## The line is host-owned like the rest of an item's state. The holder
## predicts attach and detach and asks the host, which checks the request and
## sends the result to every peer as a reliable RPC. `line_attached` and
## `line_anchor` are spawn-synced for late joiners. The host detaches the line
## whenever the hook leaves its holder's hand (dropped, thrown, handed over,
## socketed, or the holder blacks out or leaves) and when gravity comes back on.
## Every peer draws the line from the hook, which sits at the holder's hand as
## that peer sees them, to the anchor. The claw is on the muzzle or, while the line
## is attached, open at the anchor (HookLooks).

const RANGE := 15.0
## Top reel speed (m/s).
const REEL_SPEED := 4.0
## How far short of the anchor (from the eyes) the reel stops.
const REEL_STOP := 1.0
## Reel speed per meter beyond REEL_STOP, so the pull eases to a stop (from
## REEL_SPEED / REEL_EASE out).
const REEL_EASE := 2.5
## How fast the reel takes over the holder's velocity (1/s). At 4 * REEL_EASE
## the stop is critically damped: it doesn't overshoot.
const REEL_RESPONSE := 10.0
## Host-side slack on the range check: the holder's feet are below the eyes,
## and the host sees them a little late.
const HOST_RANGE_SLACK := 3.0
const LAYER_WORLD := 1

# Host-owned, spawn-synced, kept current by _apply_line.
var line_attached := false
var line_anchor := Vector3.ZERO

# The holder's prediction, shown until the host answers.
var _line_pending := 0
var _line_pred_attached := false
var _line_pred_anchor := Vector3.ZERO
var _line_pred_ms := 0

var _claw: MeshInstance3D

@onready var _line: MeshInstance3D = $Line
@onready var _anchor_mark: MeshInstance3D = $AnchorMark


func dress() -> void:
	HookLooks.tool(self)
	_claw = HookLooks.folded(self)
	add_child(_claw)
	$Band.mesh = HookLooks.band()
	$Line.mesh = HookLooks.line()
	$AnchorMark.mesh = HookLooks.open(self)


func _ready() -> void:
	super()
	if not multiplayer.is_server() and line_attached:
		print("[hook] %s line attached at %s (on join)" % [name, line_anchor.snappedf(0.01)])


## Whether the line is attached, as this peer should show it. Only a hook in
## someone's hand can be attached.
func is_attached() -> bool:
	if state() != State.HELD:
		return false
	return _line_pred_attached if _line_pending > 0 else line_attached


func anchor() -> Vector3:
	return _line_pred_anchor if _line_pending > 0 else line_anchor


func detail() -> String:
	return "line attached" if is_attached() else "line ready"


# --- Requests from the holder ----------------------------------------------

## Holder's peer. Casts the line from `from` along `dir` and asks the host to
## attach it where it hits. Returns false on a miss (nothing within RANGE).
func fire(from: Vector3, dir: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, from + dir.normalized() * RANGE, LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		print("[hook] %s missed" % name)
		return false
	_request_line(true, hit.position)
	return true


## Holder's peer. Detaches the line.
func release_line() -> void:
	if is_attached():
		_request_line(false, anchor())


func _request_line(attached: bool, at: Vector3) -> void:
	if multiplayer.is_server():
		_rpc_line(attached, at)
		return
	_line_pending += 1
	_line_pred_attached = attached
	_line_pred_anchor = at
	_line_pred_ms = Time.get_ticks_msec()
	_rpc_line.rpc_id(1, attached, at)


# --- Host side ---------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_line(attached: bool, at: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	var player := Player.find(get_tree(), peer)
	var ok := player != null and net_state == State.HELD and net_holder == peer
	if attached:
		ok = ok and not GameState.gravity_on \
			and player.global_position.distance_to(at) <= RANGE + HOST_RANGE_SLACK
	else:
		ok = ok and line_attached
	if not ok:
		print("[hook] %s denied a line request from %d" % [name, peer])
		if peer != multiplayer.get_unique_id():
			_rpc_line_denied.rpc_id(peer)
		return
	_apply_line.rpc(attached, at, peer)


## Host only.
func host_detach() -> void:
	if line_attached:
		_apply_line.rpc(false, line_anchor, 0)


func _host_before_change(p_state: State, p_holder: int) -> void:
	if p_state != State.HELD or p_holder != net_holder:
		host_detach()


func _on_gravity_changed(on: bool) -> void:
	super(on)
	if on and multiplayer.is_server() and Network.is_in_session():
		host_detach()


# --- Applied on every peer -------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_line(attached: bool, at: Vector3, requester: int) -> void:
	line_attached = attached
	line_anchor = at
	if requester == multiplayer.get_unique_id() and not multiplayer.is_server():
		_line_answered()
	if attached:
		print("[hook] %s line attached at %s" % [name, at.snappedf(0.01)])
	else:
		print("[hook] %s line detached" % name)


@rpc("authority", "reliable")
func _rpc_line_denied() -> void:
	_line_answered()


func _line_answered() -> void:
	_line_pending = maxi(_line_pending - 1, 0)


# --- Presentation --------------------------------------------------------------

func _process(delta: float) -> void:
	if _line_pending > 0 and Time.get_ticks_msec() - _line_pred_ms > PREDICTION_TIMEOUT_MS:
		_line_pending = 0
	super(delta)
	if not _anchor_mark.visible:
		return
	var from := global_transform * HookLooks.MUZZLE
	var to := anchor()
	var dir := from.direction_to(to)
	if dir == Vector3.ZERO:
		dir = -global_basis.z
	var up := Vector3.RIGHT if absf(dir.y) > 0.99 else Vector3.UP
	var basis := Basis.looking_at(dir, up)
	_anchor_mark.global_transform = Transform3D(basis, to)
	# The line ends in the claw's eye.
	var length := from.distance_to(to) - HookLooks.EYE
	_line.visible = length > 0.01
	if _line.visible:
		_line.global_transform = Transform3D(Basis(basis.x, basis.y, basis.z * length), from + dir * length * 0.5)


## The claw is in one place at a time.
func _update_visuals() -> void:
	super()
	var out := is_attached()
	if out == _claw.visible:
		print("[hook] %s claw %s" % [name, "out" if out else "back"])
	_claw.visible = not out
	_anchor_mark.visible = out
	_line.visible = _line.visible and out
