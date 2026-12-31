class_name Item
extends RigidBody3D
## A carryable item (tank, cargo, part, ammo). Every item has three states:
## loose (drifting or resting), held by a player, or secured in a socket.
## A wearable item (an air tank) has a fourth: worn on a player's back, which
## leaves that player's hand free.
##
## Authority: the host owns the state and simulates loose items. Clients never
## simulate physics for items. They freeze them and place them by hand:
##   - held: at the holder's hand, as this peer sees that player, so a held
##     item never lags behind its holder.
##   - worn: on the wearer's back, as this peer sees that player. The wearer's
##     own screen doesn't draw it, as it doesn't draw their body.
##   - secured: at the socket mount.
##   - loose: at the host's last sample, extrapolated forward by its age plus
##     the one-way latency, then smoothed, so drifting items don't stutter or
##     snap back.
## The local player's own pick up (by E or an LMB grab), release, pass and
## insert are predicted and shown at once. The host confirms or denies, and a
## release is fast-forwarded on the host by the sender's one-way latency so
## both timelines line up.
##
## The host's loose items move in physics ticks, so the host draws their parts
## between ticks (TickSmoother). The body itself stays where physics has it.
##
## State changes travel as reliable RPCs. The continuous transform travels
## through the MultiplayerSynchronizer, tagged with the state epoch so samples
## from before a change are ignored.

enum State { LOOSE, HELD, SECURED, WORN }

const SMOOTHING := 14.0
const MAX_LEAD_S := 0.5
const MAX_FAST_FORWARD_S := 0.25
const PREDICTION_TIMEOUT_MS := 2000
## Host-side sanity check on reach, generous to allow for latency.
const HOST_REACH := 4.5
## Farther than this from the middle of the ship (m), a loose item has got out of it: thrown
## into a hollow wall by a knock, say. The host puts it back where it started.
const OUTSIDE_M := 100.0
const STATE_NAMES := ["loose", "held", "secured", "worn"]

@export var item_type: StringName = &"tank"
@export var display_name := "Tank"
## Whether a player can put this on their back (E with it in hand).
@export var wearable := false
## How far from the middle a carrying hand holds it.
@export var grip_radius := 0.14

# Authoritative state. Spawn-synced for late joiners and kept current by
# `_apply_state` on every peer.
var net_state := State.LOOSE
var net_holder := 0
var net_socket := ""
var net_epoch := 0
# Continuous samples from the host (unreliable, every sync interval).
var net_sample_epoch := 0
var net_position := Vector3.ZERO:
	set(value):
		net_position = value
		_sample_ms = Time.get_ticks_msec()
var net_rotation := Quaternion.IDENTITY
var net_velocity := Vector3.ZERO

var _sample_ms := 0
# The transform carried by the last state change, used until samples from the
# same epoch arrive.
var _seed_position := Vector3.ZERO
var _seed_rotation := Quaternion.IDENTITY
var _seed_velocity := Vector3.ZERO
var _seed_ms := 0
var _seed_is_local := false

# Local prediction, shown until the host answers every pending request.
var _pending := 0
var _pred_active := false
var _pred_state := State.LOOSE
var _pred_holder := 0
var _pred_socket := ""
var _pred_ms := 0

var _start := Transform3D.IDENTITY  # Host only.

# Where this peer shows the item. Applied to the frozen body every frame.
var _vis_position := Vector3.ZERO
var _vis_rotation := Quaternion.IDENTITY
var _vis_ready := false
# Host: the parts to draw between physics ticks while loose, and where each
# belongs on the body.
var _smoother := TickSmoother.new()
var _parts: Dictionary[Node3D, Transform3D] = {}
var _parts_shift := Transform3D.IDENTITY

var _band_material := StandardMaterial3D.new()

@onready var _label: Label3D = $StateLabel
@onready var _band: MeshInstance3D = $Band


func _ready() -> void:
	dress()  # First: the parts to draw smoothly are collected below.
	add_to_group("items")
	_band_material.emission_enabled = true
	_band_material.emission_energy_multiplier = 1.5
	_band.material_override = _band_material
	for part: Node3D in find_children("*", "VisualInstance3D", false, false):
		if not part.top_level:
			_parts[part] = part.transform
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	GameState.gravity_changed.connect(_on_gravity_changed)
	_on_gravity_changed(GameState.gravity_on)
	if multiplayer.is_server():
		net_position = global_position
		net_rotation = global_basis.get_rotation_quaternion()
		_start = global_transform
		Network.player_left.connect(_on_player_left)
	else:
		global_position = net_position
		quaternion = net_rotation
	_seed_position = net_position
	_seed_rotation = net_rotation
	_seed_velocity = net_velocity
	_seed_ms = Time.get_ticks_msec()
	_update_freeze()


## Adds the item's looks: a mesh built with WornKit, "Looks", with what may stick out of the
## collision shape in others that tools/items_test.gd knows by name ("Valve"). Subclasses
## override it. It runs before anything else in _ready(), and previews call it on an item
## that's never in the tree, so it may only use the item's own exported values and name. What
## changes later goes in _update_visuals(). The Band stays in the scene, in sight from every
## side.
func dress() -> void:
	pass


# --- Effective (possibly predicted) state ---------------------------------

func state() -> State:
	return _pred_state if _pred_active else net_state


func holder() -> int:
	return _pred_holder if _pred_active else net_holder


func socket_name() -> String:
	return _pred_socket if _pred_active else net_socket


func describe() -> String:
	var text := "%s: loose" % display_name
	match state():
		State.HELD:
			text = "%s: held by %s" % [display_name, Player.peer_label(holder())]
		State.WORN:
			text = "%s: worn by %s" % [display_name, Player.peer_label(holder())]
		State.SECURED:
			text = "%s: secured in %s" % [display_name, socket_name()]
	var extra := detail()
	return text if extra == "" else "%s, %s" % [text, extra]


## Item-specific state for logs and labels, such as an air tank's level.
## Subclasses override it.
func detail() -> String:
	return ""


## What the HUD offers for this item, after "E: ", while it isn't in a hand.
func pickup_hint() -> String:
	return "pick up %s (%s)" % [display_name, STATE_NAMES[state()]]


## Where a crewmate's palm holds it, from the item's origin: its outer side.
func palm_offset() -> Vector3:
	return Vector3(0.8, 0, 0.6) * grip_radius


## What the HUD says can be done with it while the local player holds it.
func hold_hint() -> String:
	return "E socket/hand over · G release (hold to throw)"


## Whether it's in a socket that won't let go of it, as this peer sees it.
func is_locked() -> bool:
	return state() == State.SECURED and _locked_in(socket_name())


func _locked_in(in_socket: String) -> bool:
	var socket := ItemSocket.find(get_tree(), in_socket)
	return socket != null and socket.is_locked()


# --- Requests from the local player ----------------------------------------

## Take the item into the hand. `grab` (an LMB grab) takes only a loose item:
## the host denies it for one in a socket or on a player's back.
func request_pickup(grab := false) -> void:
	_send(&"_rpc_pickup", [grab], State.HELD, multiplayer.get_unique_id(), "")


## Let go. `at` is where the local player sees the item now, `velocity` the
## throw velocity.
func request_release(at: Transform3D, velocity: Vector3) -> void:
	if not multiplayer.is_server():
		_seed(at.origin, at.basis.get_rotation_quaternion(), velocity, true)
		_vis_position = at.origin
		_vis_rotation = at.basis.get_rotation_quaternion()
	_send(&"_rpc_release", [at.origin, at.basis.get_rotation_quaternion(), velocity],
		State.LOOSE, 0, "")


func request_pass(to_peer: int) -> void:
	_send(&"_rpc_pass", [to_peer], State.HELD, to_peer, "")


func request_insert(socket: ItemSocket) -> void:
	_send(&"_rpc_insert", [socket.name], State.SECURED, 0, socket.name)


## Put the held item on. A tank already worn drops off (the host does that).
func request_wear() -> void:
	_send(&"_rpc_wear", [], State.WORN, multiplayer.get_unique_id(), "")


func _send(method: StringName, args: Array, p_state: State, p_holder: int, p_socket: String) -> void:
	if multiplayer.is_server():
		callv(method, args)
		return
	_pending += 1
	_pred_active = true
	_pred_state = p_state
	_pred_holder = p_holder
	_pred_socket = p_socket
	_pred_ms = Time.get_ticks_msec()
	_update_freeze()
	callv(&"rpc_id", [1, method] + args)


# --- Host-side handling ----------------------------------------------------

func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()


@rpc("any_peer", "reliable")
func _rpc_pickup(grab: bool) -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	var player := Player.find(get_tree(), peer)
	# A worn item can only be taken off by its wearer.
	var ok := player != null and net_state != State.HELD \
		and (not grab or net_state == State.LOOSE) \
		and (net_state != State.WORN or net_holder == peer) \
		and not (net_state == State.SECURED and _locked_in(net_socket)) \
		and player.global_position.distance_to(global_position) <= HOST_REACH \
		and _holding_count(peer) == 0
	if not ok:
		_deny(peer)
		return
	_host_change(State.HELD, peer, "", global_position, net_rotation, Vector3.ZERO, peer)


@rpc("any_peer", "reliable")
func _rpc_release(at: Vector3, rot: Quaternion, velocity: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	if net_state != State.HELD or net_holder != peer:
		_deny(peer)
		return
	# The sender let go one-way-latency ago. Catch the host's copy up so it
	# matches what the sender already sees, unless something is in the way.
	var lead := 0.0
	if peer != multiplayer.get_unique_id() and not GameState.gravity_on:
		lead = minf(Network.pings_ms.get(peer, 0) / 2000.0, MAX_FAST_FORWARD_S)
	var target := at + velocity * lead
	if lead > 0.0:
		var query := PhysicsRayQueryParameters3D.create(at, target, 1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			target = at
	_host_change(State.LOOSE, 0, "", target, rot, velocity, peer)


@rpc("any_peer", "reliable")
func _rpc_pass(to_peer: int) -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	var target := Player.find(get_tree(), to_peer)
	var ok := net_state == State.HELD and net_holder == peer and target != null \
		and _holding_count(to_peer) == 0
	if not ok:
		_deny(peer)
		return
	_host_change(State.HELD, to_peer, "", global_position, net_rotation, Vector3.ZERO, peer)


@rpc("any_peer", "reliable")
func _rpc_insert(socket_name_: String) -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	var socket := ItemSocket.find(get_tree(), socket_name_)
	var ok := net_state == State.HELD and net_holder == peer and socket != null \
		and socket.accepts(self) and socket.host_occupant() == null \
		and socket.global_position.distance_to(global_position) <= HOST_REACH
	if not ok:
		_deny(peer)
		return
	host_secure(socket, peer)


@rpc("any_peer", "reliable")
func _rpc_wear() -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	if not wearable or net_state != State.HELD or net_holder != peer:
		_deny(peer)
		return
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item != self and item.net_state == State.WORN and item.net_holder == peer:
			item.host_drop()
	_host_change(State.WORN, peer, "", global_position, net_rotation, Vector3.ZERO, peer)


## Host only. Turn the item loose where it is now, at rest.
func host_drop() -> void:
	_host_change(State.LOOSE, 0, "", global_position, net_rotation, Vector3.ZERO, 0)


## Host only. Loose and at rest somewhere else.
func host_place(at: Transform3D) -> void:
	_host_change(State.LOOSE, 0, "", at.origin, at.basis.get_rotation_quaternion(), Vector3.ZERO, 0)


## Host only. Where it comes back to if it gets out of the ship, instead of where it spawned.
func host_set_start(at: Transform3D) -> void:
	_start = at


## What a save (SaveGame) keeps of this item, besides its socket. Subclasses override it,
## and host_restore(), with the state that's theirs.
func saved_state() -> Dictionary:
	return {}


## Host only. Takes back what saved_state() gave. It comes from a file, so anything that
## isn't that is ignored.
func host_restore(_saved: Dictionary) -> void:
	pass


## Host only. Lock this item into `socket`.
func host_secure(socket: ItemSocket, requester := 0) -> void:
	var mount := socket.mount_transform()
	_host_change(State.SECURED, 0, socket.name, mount.origin,
		mount.basis.get_rotation_quaternion(), Vector3.ZERO, requester)


func _host_change(p_state: State, p_holder: int, p_socket: String, pos: Vector3,
		rot: Quaternion, velocity: Vector3, requester: int) -> void:
	_host_before_change(p_state, p_holder)
	_apply_state.rpc(p_state, p_holder, p_socket, net_epoch + 1, pos, rot, velocity, requester)


## Host only. Called just before every state change goes out, for subclasses
## with state tied to the holder (the grappling hook's line).
func _host_before_change(_p_state: State, _p_holder: int) -> void:
	pass


func _deny(peer: int) -> void:
	print("[item] %s denied a request from %d (%s%s)" % [name, peer, STATE_NAMES[net_state],
		_state_suffix()])
	if peer == multiplayer.get_unique_id():
		return
	_rpc_denied.rpc_id(peer)


## What's in `peer`'s hand: items, and a crewmate they hold (CrewGrab). A worn item
## doesn't count.
func _holding_count(peer: int) -> int:
	var player := Player.find(get_tree(), peer)
	var count := 1 if player and player.grab.target != 0 else 0
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item.net_state == State.HELD and item.net_holder == peer:
			count += 1
	return count


func _on_player_left(peer_id: int) -> void:
	if (net_state == State.HELD or net_state == State.WORN) and net_holder == peer_id:
		host_drop()


# --- Applied on every peer -------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(p_state: State, p_holder: int, p_socket: String, epoch: int,
		pos: Vector3, rot: Quaternion, velocity: Vector3, requester: int) -> void:
	net_state = p_state
	net_holder = p_holder
	net_socket = p_socket
	net_epoch = epoch
	if requester == multiplayer.get_unique_id() and not multiplayer.is_server():
		_answered()
	if multiplayer.is_server():
		net_sample_epoch = epoch
		_update_freeze()
		if p_state == State.LOOSE:
			global_position = pos
			quaternion = rot
			# Tell the physics now: from an input event it would first put back where it was.
			force_update_transform()
			freeze = false
			linear_velocity = velocity
			angular_velocity = Vector3.ZERO
			sleeping = false
		net_position = pos
		net_rotation = rot
		net_velocity = velocity
		print("[item] %s -> %s%s" % [name, STATE_NAMES[p_state], _state_suffix()])
	else:
		# Keep a locally predicted release's seed while our own prediction is
		# still showing; it's on the same timeline as the host's.
		if not (_pred_active and _pred_state == State.LOOSE and p_state == State.LOOSE):
			_seed(pos, rot, velocity, false)
		_update_freeze()


@rpc("authority", "reliable")
func _rpc_denied() -> void:
	_answered()


func _answered() -> void:
	_pending = maxi(_pending - 1, 0)
	if _pending == 0 and _pred_active:
		_pred_active = false
		_update_freeze()


func _state_suffix() -> String:
	match net_state:
		State.HELD, State.WORN:
			return " by %d" % net_holder
		State.SECURED:
			return " in %s" % net_socket
	return ""


func _seed(pos: Vector3, rot: Quaternion, velocity: Vector3, is_local: bool) -> void:
	_seed_position = pos
	_seed_rotation = rot
	_seed_velocity = velocity
	_seed_ms = Time.get_ticks_msec()
	_seed_is_local = is_local


func _update_freeze() -> void:
	# Clients never simulate items. The host simulates only loose ones.
	freeze = not multiplayer.is_server() or net_state != State.LOOSE


func _on_gravity_changed(on: bool) -> void:
	gravity_scale = 1.0 if on else 0.0
	if multiplayer.is_server() and net_state == State.LOOSE:
		sleeping = false


# --- Placement --------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or not is_inside_tree():
		return
	if net_state == State.LOOSE and global_position.length() > OUTSIDE_M:
		print("[items] %s was outside the ship, back to its start" % name)
		host_place(_start)
	net_sample_epoch = net_epoch
	net_position = global_position
	net_rotation = global_basis.get_rotation_quaternion()
	net_velocity = linear_velocity if net_state == State.LOOSE else Vector3.ZERO
	_smoother.tick(global_transform)


func _process(delta: float) -> void:
	if _pred_active and Time.get_ticks_msec() - _pred_ms > PREDICTION_TIMEOUT_MS:
		_pending = 0
		_pred_active = false
		_update_freeze()
	if not _vis_ready:
		_vis_position = global_position
		_vis_rotation = global_basis.get_rotation_quaternion()
		_vis_ready = true

	var placed := false
	match state():
		State.HELD, State.WORN:
			var player := Player.find(get_tree(), holder())
			if player:
				var at := player.hand_transform() if state() == State.HELD \
					else player.back_transform()
				_vis_position = at.origin
				_vis_rotation = at.basis.get_rotation_quaternion()
				placed = true
		State.SECURED:
			var socket := ItemSocket.find(get_tree(), socket_name())
			if socket:
				var mount := socket.mount_transform()
				_vis_position = mount.origin
				_vis_rotation = mount.basis.get_rotation_quaternion()
				placed = true
		State.LOOSE:
			if multiplayer.is_server():
				_vis_position = global_position
				_vis_rotation = global_basis.get_rotation_quaternion()
				placed = false
			else:
				_place_loose_client(delta)
				placed = true
	if placed and freeze:
		# Leave out rounding errors: every shadow near a mesh that moves, however
		# little, is drawn again.
		var at := Transform3D(Basis(_vis_rotation.normalized()), _vis_position)
		if not global_transform.is_equal_approx(at):
			global_transform = at
	if multiplayer.is_server():
		_smooth_parts()
	_update_visuals()


## Host. Shifts the visible parts to where a loose item is between two ticks.
func _smooth_parts() -> void:
	var shift := Transform3D.IDENTITY
	if net_state == State.LOOSE:
		var shown := _smoother.shown(global_transform)
		_vis_position = shown.origin
		if shown != global_transform:
			shift = global_transform.affine_inverse() * shown
	if shift == _parts_shift:
		return  # A resting mesh isn't moved (see _process).
	_parts_shift = shift
	for part in _parts:
		part.transform = shift * _parts[part]


func _place_loose_client(delta: float) -> void:
	var now := Time.get_ticks_msec()
	var pos: Vector3
	var rot: Quaternion
	var vel: Vector3
	var age: float
	var lead: float
	var use_samples := not (_pred_active) and net_sample_epoch == net_epoch \
		and _sample_ms >= _seed_ms
	if use_samples:
		pos = net_position
		rot = net_rotation
		vel = net_velocity
		age = (now - _sample_ms) / 1000.0
		lead = age + Network.pings_ms.get(1, 0) / 2000.0
	else:
		pos = _seed_position
		rot = _seed_rotation
		vel = _seed_velocity
		age = (now - _seed_ms) / 1000.0
		lead = age if _seed_is_local else age + Network.pings_ms.get(1, 0) / 2000.0
	var target := pos + vel * minf(lead, MAX_LEAD_S)
	var blend := 1.0 - exp(-SMOOTHING * delta)
	_vis_position = (_vis_position + vel * delta).lerp(target, blend)
	# On the cargo lift it's as high over the platform as when the host said, or it'd lag.
	var lift := CargoLift.find(get_tree())
	if lift and use_samples:
		var on := lift.ride_y(self, pos, _sample_ms - roundi(Network.pings_ms.get(1, 0) / 2.0))
		if is_finite(on):
			_vis_position.y = on
	_vis_rotation = _vis_rotation.slerp(rot, blend)


## The band's color says what state the item is in.
func show_band(color: Color) -> void:
	_band_material.albedo_color = color
	_band_material.emission = color


func _update_visuals() -> void:
	var color: Color
	var text: String
	var local_id := multiplayer.get_unique_id()
	match state():
		State.HELD, State.WORN:
			color = Player.crew_color(holder())
			text = "%s · %s" % ["HELD" if state() == State.HELD else "WORN",
				"you" if holder() == local_id else Player.crew_name(holder())]
		State.SECURED:
			color = Color(0.2, 0.95, 0.35)
			text = "SECURED"
		_:
			color = Color(1.0, 0.6, 0.1)
			text = "LOOSE"
	var extra := detail()
	if extra != "":
		text += "\n" + extra.to_upper()
	show_band(color)
	_label.text = text
	_label.modulate = color
	_label.global_position = _vis_position + Vector3.UP * 0.5
	# Your own body isn't drawn, so what's on your back would float behind you.
	# This hides the label and the shadow too.
	# What's in your hand would hang in front of the contract terminal's screen.
	visible = not (holder() == local_id and (state() == State.WORN \
		or (state() == State.HELD and Player.find(get_tree(), local_id) != null \
			and Player.find(get_tree(), local_id).view_is_away())))
	# Don't float a label in the holder's own face.
	_label.visible = not ((state() == State.HELD or state() == State.WORN) \
		and holder() == local_id)
