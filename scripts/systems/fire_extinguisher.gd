class_name FireExtinguisher
extends Item
## A bottle that sprays where its holder looks for as long as they hold Use (RMB), until its
## charge runs out. It fills up again on its bracket (FireBracket). With gravity off the spray
## pushes whoever holds it the other way: their own peer moves them (Player), with push().
##
## The host owns `spraying` and `charge`, like the rest of an item's state. The holder asks
## for the spray to start or stop and shows it at once, and the host answers every peer with a
## reliable RPC. It stops the spray itself when the charge runs out and whenever the bottle
## leaves its holder's hand (let go of, handed over, put back, a blackout, leaving). The charge
## goes out with the item's Synchronizer, like an air tank's level, and both are spawn-synced
## for late joiners.
##
## There are no fires yet. One asks reaches() on the host.

## Seconds of spray in a full one, and seconds on the bracket to fill an empty one. These,
## REACH and the push are placeholders until a playtest.
const SPRAY_S := 12.0
const REFILL_S := 20.0
## How far the spray gets from the holder's eyes (m), and how wide it is, from its middle.
const REACH := 4.0
const SPREAD := deg_to_rad(14.0)
## With gravity off: the fastest the spray gets its holder going (m/s), and how quickly.
const PUSH_SPEED := 3.0
const PUSH_ACCEL := 2.0
const LAYER_WORLD := 1

## Fraction left, 0 to 1. Host-owned.
var charge := 1.0
# Host-owned, spawn-synced, kept current by _apply_spray(). Ask is_spraying().
var spraying := false

# The holder's prediction, shown until the host answers.
var _spray_pending := 0
var _spray_pred := false
var _spray_pred_ms := 0

var _needle: MeshInstance3D
var _horn: MeshInstance3D
var _horns: Array[ArrayMesh] = []  # Clipped to the bottle, and aimed.
var _cloud: SprayCloud
var _shown_charge := -1
var _aimed := false


func dress() -> void:
	_needle = ExtinguisherLooks.bottle(self)
	_horn = MeshInstance3D.new()
	_horn.name = "Horn"
	_horns = [ExtinguisherLooks.horn(self, false), ExtinguisherLooks.horn(self, true)]
	_horn.mesh = _horns[0]
	add_child(_horn)
	_cloud = SprayCloud.new()
	_cloud.position = ExtinguisherLooks.MOUTH
	add_child(_cloud)


func _ready() -> void:
	super()
	if not multiplayer.is_server() and spraying:
		print("[extinguisher] %s sprays (on join)" % name)


## Whether it sprays, as this peer should show it. Only one in a hand does, and it's off in
## the next one, also before the host has answered who has it.
func is_spraying() -> bool:
	if state() != State.HELD:
		return false
	if _spray_pending > 0 and holder() == multiplayer.get_unique_id():
		return _spray_pred
	return spraying and holder() == net_holder


func is_empty() -> bool:
	return charge <= 0.0


func detail() -> String:
	return "charge %d%%%s" % [ceili(charge * 100.0), ", spraying" if is_spraying() else ""]


func saved_state() -> Dictionary:
	return {"charge": charge}


func host_restore(saved: Dictionary) -> void:
	if saved.get("charge") is float and is_finite(saved.charge):
		charge = clampf(saved.charge, 0.0, 1.0)


## Whether the spray gets to something at `at` that's `radius` big: near enough, in front of
## the horn and with no wall between. For the host to ask, for a fire.
func reaches(at: Vector3, radius := 0.0) -> bool:
	var player := Player.find(get_tree(), holder())
	if player == null or not is_spraying():
		return false
	var eyes := player.eyes()
	var to := at - eyes.origin
	var distance := to.length()
	if distance <= radius:
		return true
	if distance - radius > REACH or to.angle_to(-eyes.basis.z) > SPREAD + asin(radius / distance):
		return false
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(eyes.origin, at, LAYER_WORLD))
	return hit.is_empty() or hit.position.distance_to(at) <= radius + 0.05


## The velocity of someone adrift who sprays along `aim`, after `delta` seconds of it. It
## never makes them faster than PUSH_SPEED, and doesn't slow down whoever already is.
static func push(velocity: Vector3, aim: Vector3, delta: float) -> Vector3:
	return (velocity - aim * PUSH_ACCEL * delta).limit_length(maxf(PUSH_SPEED, velocity.length()))


# --- Requests from the holder ------------------------------------------------

func request_spray(on: bool) -> void:
	if on == is_spraying() or on and is_empty():
		return
	if multiplayer.is_server():
		_rpc_spray(on)
		return
	_spray_pending += 1
	_spray_pred = on
	_spray_pred_ms = Time.get_ticks_msec()
	_rpc_spray.rpc_id(1, on)


# --- Host side ---------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_spray(on: bool) -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	if net_state != State.HELD or net_holder != peer or on and is_empty():
		print("[extinguisher] %s denied a request from %d" % [name, peer])
		if peer != multiplayer.get_unique_id():
			_rpc_spray_denied.rpc_id(peer)
		return
	_apply_spray.rpc(on, charge, peer)


func _host_before_change(p_state: State, p_holder: int) -> void:
	if spraying and (p_state != State.HELD or p_holder != net_holder):
		_apply_spray.rpc(false, charge, 0)


func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server():
		return
	if spraying:
		charge = maxf(charge - delta / SPRAY_S, 0.0)
		if is_empty():
			_apply_spray.rpc(false, charge, 0)
	elif net_state == State.SECURED and charge < 1.0:
		charge = minf(charge + delta / REFILL_S, 1.0)


# --- Applied on every peer -----------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_spray(on: bool, left: float, requester: int) -> void:
	if on != spraying:
		print("[extinguisher] %s %s, %d%% left" % [name, "sprays" if on else "stops", ceili(left * 100.0)])
	spraying = on
	charge = left
	if requester == multiplayer.get_unique_id() and not multiplayer.is_server():
		_spray_answered()


@rpc("authority", "reliable")
func _rpc_spray_denied() -> void:
	_spray_answered()


func _spray_answered() -> void:
	_spray_pending = maxi(_spray_pending - 1, 0)


# --- Presentation ----------------------------------------------------------------

func _process(delta: float) -> void:
	if _spray_pending > 0 and Time.get_ticks_msec() - _spray_pred_ms > PREDICTION_TIMEOUT_MS:
		_spray_pending = 0
	super(delta)
	var on := is_spraying()
	_cloud.show_spray(on, _free_ahead() if on else 0.0)


## The gauge and the horn follow what every peer already has. The needle moves a percent at a
## time, so a bottle that isn't used isn't touched.
func _update_visuals() -> void:
	super()
	var percent := ceili(charge * 100.0)
	if percent != _shown_charge:
		_shown_charge = percent
		ExtinguisherLooks.show_charge(_needle, percent / 100.0)
	var aimed := state() == State.HELD
	if aimed != _aimed:
		_aimed = aimed
		_horn.mesh = _horns[1 if aimed else 0]


## How far from the horn the cloud gets: as far as the spray, or to what's in its way.
func _free_ahead() -> float:
	var ahead := -global_basis.z
	var from := global_position + global_basis.y * ExtinguisherLooks.MOUTH.y
	var horn := -ExtinguisherLooks.MOUTH.z
	var player := Player.find(get_tree(), holder())
	var far := REACH - (from - player.eyes().origin).dot(ahead) if player else REACH
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, from + ahead * far, LAYER_WORLD))
	return (far if hit.is_empty() else from.distance_to(hit.position)) - horn
