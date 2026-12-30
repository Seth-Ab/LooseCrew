class_name BallTurret
extends Node3D
## A ball turret of the Jerry-Rig v2 (docs/SHIP_V2.md, "The ball turrets"), one in each gun
## room. A caged glass ball with a seat in it and a barrel on each side. At rest its open back
## stands behind the round opening in the outer wall. With a gunner in it, it rides out on two
## rails until all of it is outside the skin, and there the mouse turns it and the guns.
##
## Its origin is the ball's middle at rest, with -Z out of the ship, so port and starboard are
## the same. The gunner's eyes are at the ball's middle, so turning it never moves the view.
##
## The hatch: a solid disc in the opening is always there, so nothing gets into the well or
## gets shut out. It's also what E aims at. The iris over it is only looks.
##
## Authority: the host owns who sits in it, whether it's out (mode, where this run started and
## since when), where it aims and every shot. It sends the state as a reliable RPC on every
## change and to a peer that connects. The gunner's own aim and shots show at once: their peer
## sends the aim unreliably as it moves (and once reliably when it stops) and each shot
## reliably, and the host checks them and passes them on.

enum Mode { IN, GOING_OUT, OUT, COMING_IN }

const MODE_NAMES := ["in", "going out", "out", "coming in"]
## The middle of the ball at rest, from the ship's middle.
const REST_X := 9.75
const RADIUS := 1.1
## Where the ball's open back is, behind its middle.
const BACK := 0.6
## How far it rides out, and how long that takes.
const TRAVEL := 3.25
const RIDE_S := 1.5
const AIM_SPEED := deg_to_rad(70.0)
const YAW_MAX := deg_to_rad(70.0)
const PITCH_MAX := deg_to_rad(65.0)
## How far the aim asked for may run ahead of the guns.
const AIM_LEAD := deg_to_rad(20.0)
## The gunner's eyes over their feet.
const EYES := 1.6
## The opening's radius, the iris's and the well's.
const OPENING := 1.6
## Where the barrels are: to each side and under the middle, and their muzzles ahead.
const GUN_SIDE := 1.3
const GUN_LOW := -0.3
const MUZZLE := 2.45
const FIRE_GAP := 0.13
const TRACER_SPEED := 160.0
const TRACER_RANGE := 300.0
## Tracers cross the sight's line this far out.
const CONVERGE := 60.0
## How far the gunner's eyes may be from the hatch to get in.
const REACH := 2.6
## The mouth of each ammunition box and the port on the ring its belt goes into, from the
## ball's middle at rest (the left one has x negated).
const BOX := Vector3(1.38, -0.79, 1.2)
const PORT := Vector3(1.7, -0.7, 0.8)
## Where the grips and the footrests are in the ball.
const GRIP_AT := Vector3(0.3, -0.46, -0.48)
const FOOT_AT := Vector3(0.16, -0.88, -0.43)

## -1 port, 1 starboard.
@export var side := -1.0

## Replicated from the host.
var user := 0
var mode := Mode.IN
## Where the guns point: yaw (left is positive) and pitch (up is positive), from straight out.
var aim := Vector2.ZERO
## Shots fired this session, as this peer counts them.
var shots := 0
## This peer's gunner holds the trigger (a test's bot sets it).
var trigger := false

var _from := 0.0  # Where this run started, 0 in to 1 out.
var _aim_from := Vector2.ZERO
var _since_ms := 0
var _goal := Vector2.ZERO  # The gunner's: where the mouse asks for.
var _remote := Vector2.ZERO  # Others: the last aim from the host.
var _sent := Vector2.ZERO
var _sent_ms := 0
var _still_sent := true
var _fire_wait := 0.0
var _barrel := 0
# Host: shots a gunner may still send, so a stall's bunch gets through.
var _allow := 8.0
var _frame := -1
var _shown_amount := -1.0
var _recoil := [0.0, 0.0]
var _flash_left := 0.0
var _heat := 0.0  # For the panel's dial only.
var _cockpit: OmniLight3D
var _heat_needle: Node3D
var _tracers: Array[Dictionary] = []
var _cases: Array[Dictionary] = []

var _slide := Node3D.new()
var _yaw := Node3D.new()
var _pitch := Node3D.new()
var _guns: Array[Node3D] = []
var _flashes: Array[MeshInstance3D] = []
var _flash_light: OmniLight3D
var _ball_body: AnimatableBody3D
var _iris: MeshInstance3D
var _hub: Node3D
var _belts: Array[MultiMeshInstance3D] = []
var _beacon: MeshInstance3D
var _beacon_light: OmniLight3D
var _steam: Array[CPUParticles3D] = []
var _tracer_mesh: Mesh
var _case_mesh: Mesh


## A plug in the round opening. E here gets in.
class Hatch extends StaticBody3D:
	var turret: BallTurret

	func can_interact() -> bool:
		return turret.problem(get_tree().get_first_node_in_group("local_player")) == ""

	func interact_hint() -> String:
		var why := turret.problem(get_tree().get_first_node_in_group("local_player"))
		return "get into the ball turret" if why == "" else "Ball turret: %s" % why

	func interact(_player: Node) -> void:
		if can_interact():
			turret.request("sit")


func _ready() -> void:
	add_to_group("turrets")
	process_priority = 50  # Before the players, which sit in it.
	process_physics_priority = -90
	var blister: Dictionary = V2Layout.data.blister
	position = Vector3(side * REST_X, blister.y, blister.z)
	rotation = Vector3(0, -side * PI / 2.0, 0)
	_build()
	_pose(0.0)
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(_on_session_ended)
	Network.player_left.connect(_on_player_left)


static func all(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("turrets")


## The turret that a player sits in, or null.
static func of(player: Node) -> BallTurret:
	if player == null or not player.is_inside_tree():
		return null
	var peer: int = player.peer_id()
	for turret: BallTurret in all(player.get_tree()):
		if turret.user == peer:
			return turret
	return null


func describe() -> String:
	return "%s user %d %s amount %.2f aim %.1f %.1f shots %d" % ["port" if side < 0.0 else "starboard", user,
		MODE_NAMES[mode], amount(), rad_to_deg(aim.x), rad_to_deg(aim.y), shots]


# --- Where it is, on every peer -----------------------------------------------------

## How long the guns take to point straight again before it rides in.
func _recentre_s() -> float:
	return maxf(absf(_aim_from.x), absf(_aim_from.y)) / AIM_SPEED


func _ride_s(goal: float) -> float:
	return maxf(RIDE_S * absf(goal - _from), 0.05)


## How far out it is, 0 to 1.
func amount(ms := -1) -> float:
	if mode == Mode.IN:
		return 0.0
	if mode == Mode.OUT:
		return 1.0
	var t := (Time.get_ticks_msec() if ms < 0 else ms) - _since_ms
	var goal := 1.0 if mode == Mode.GOING_OUT else 0.0
	var seconds := t / 1000.0 - (_recentre_s() if mode == Mode.COMING_IN else 0.0)
	return lerpf(_from, goal, smoothstep(0.0, 1.0, clampf(seconds / _ride_s(goal), 0.0, 1.0)))


## Whether the iris has closed behind the ball, so that nothing shows through the opening.
func is_shut() -> bool:
	return amount() > 0.02


## The yaw that points straight out of this side.
func base_yaw() -> float:
	return -side * PI / 2.0


## Where the gunner's eyes are now, in the world.
func eye() -> Vector3:
	return to_global(Vector3(0, 0, -TRAVEL * amount()))


## Where the gunner's feet are now: what their body stands on.
func feet() -> Vector3:
	return eye() + Vector3.DOWN * EYES


## What the gunner had in their hand stays in the room, on the aft ammunition box.
func stow() -> Transform3D:
	var blister: Dictionary = V2Layout.data.blister
	return Transform3D(Basis(Vector3.UP, base_yaw()), Vector3(side * 8.5, 0.9, blister.z + 1.38))


## Where a hand holds its grip, and how, for CrewBody.reach and .holds.
func grip_place(right: bool) -> Vector3:
	return _pitch.to_global(GRIP_AT * Vector3(1.0 if right else -1.0, 1, 1))


## Where a foot rests, and which way its toes point.
func foot_place(right: bool) -> Vector3:
	return _pitch.to_global(FOOT_AT * Vector3(1.0 if right else -1.0, 1, 1))


func facing() -> Vector3:
	return -_pitch.global_basis.z


func grip_hold() -> Dictionary:
	return {"along": _pitch.global_basis.y, "facing": -_pitch.global_basis.z, "round": true}


## Why `player` can't get in, or "". Every peer works it out from replicated state.
func problem(player: Player) -> String:
	if player == null:
		return "no one there"
	if user != 0 and user != player.peer_id():
		return "%s is in it" % Player.crew_name(user)
	if user == player.peer_id() or mode != Mode.IN:
		return "not back in yet"
	var air := LifeSupport.find(get_tree())
	if air and air.breathing_of(player.peer_id())[0] == LifeSupport.Source.BLACKOUT:
		return "blacked out"
	if air and air.cabin_air_now() <= 0.0:
		return "no air in the ship"
	return ""


# --- For the gunner ------------------------------------------------------------------

## The mouse, as the pixels it moved times the sensitivity.
func turn(pixels: Vector2) -> void:
	if mode != Mode.OUT:
		return
	_goal -= pixels * Player.MOUSE_SENSITIVITY
	_goal = _limit(_goal)
	_goal = aim + (_goal - aim).limit_length(AIM_LEAD)


static func _limit(at: Vector2) -> Vector2:
	return Vector2(clampf(at.x, -YAW_MAX, YAW_MAX), clampf(at.y, -PITCH_MAX, PITCH_MAX))


## Asks the host for "sit" or "leave". Safe to call on any peer.
func request(what: String) -> void:
	if multiplayer.is_server():
		_rpc_request(what)
	else:
		_rpc_request.rpc_id(1, what)


## Sets the aim asked for, in radians (bots and tests).
func ask_aim(to: Vector2) -> void:
	_goal = _limit(to)


# --- Host --------------------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_request(what: String) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	if what == "leave":
		if peer == user and mode != Mode.COMING_IN:
			_send(user, Mode.COMING_IN)
		return
	var player := Player.find(get_tree(), peer)
	var why := problem(player)
	if why == "" and BallTurret.of(player):
		why = "already in one"
	if why == "" and (player.global_position + Vector3.UP * EYES).distance_to(_hatch_place()) > REACH:
		why = "out of reach"
	if why != "":
		print("[turret] denied %d: %s" % [peer, why])
		return
	player.grab.host_end_link("turret")
	_allow = 8.0
	_send(peer, Mode.GOING_OUT)


func _hatch_place() -> Vector3:
	return to_global(Vector3(0, 0, REST_X - 8.95))


func _send(to_user: int, to_mode: Mode) -> void:
	_apply_state.rpc(to_user, to_mode, amount(), aim if to_mode == Mode.COMING_IN else Vector2.ZERO, 0.0)


func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var running := mode == Mode.GOING_OUT or mode == Mode.COMING_IN
	var age := (Time.get_ticks_msec() - _since_ms) / 1000.0 if running else 0.0
	_apply_state.rpc_id(peer_id, user, mode, _from, _aim_from if mode == Mode.COMING_IN else aim, age)


func _on_player_left(peer_id: int) -> void:
	if multiplayer.is_server() and peer_id == user:
		_send(0, Mode.COMING_IN)


func _host_tick() -> void:
	_allow = minf(_allow + get_physics_process_delta_time() / FIRE_GAP, 8.0)
	if user != 0:
		var player := Player.find(get_tree(), user)
		var air := LifeSupport.find(get_tree())
		if player == null or air and air.breathing_of(user)[0] == LifeSupport.Source.BLACKOUT:
			_send(0, Mode.COMING_IN)  # Nobody to carry: it comes back in by itself.
		elif mode != Mode.COMING_IN and air and air.cabin_air_now() <= 0.0:
			_send(user, Mode.COMING_IN)
	if mode == Mode.GOING_OUT and amount() >= 1.0:
		_send(user, Mode.OUT)
	elif mode == Mode.COMING_IN and amount() <= 0.0 \
			and Time.get_ticks_msec() - _since_ms >= _recentre_s() * 1000.0:
		_send(0, Mode.IN)


@rpc("any_peer", "unreliable_ordered")
func _rpc_aim(to: Vector2) -> void:
	_host_aim(to)


@rpc("any_peer", "reliable")
func _rpc_aim_end(to: Vector2) -> void:
	_host_aim(to)


func _host_aim(to: Vector2) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != user or mode != Mode.OUT:
		return
	aim = _limit(to)
	_remote = aim
	for peer in multiplayer.get_peers():
		if peer != user:
			_apply_aim.rpc_id(peer, aim)


@rpc("authority", "unreliable_ordered")
func _apply_aim(to: Vector2) -> void:
	_remote = to


@rpc("any_peer", "reliable")
func _rpc_shot(barrel: int, at: Vector2) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != user or mode != Mode.OUT:
		return
	_host_shot(clampi(barrel, 0, 1), _limit(at))


func _host_shot(barrel: int, at: Vector2) -> void:
	if _allow < 1.0:
		return
	_allow -= 1.0
	if user != multiplayer.get_unique_id():
		_show_shot(barrel, at)
	for peer in multiplayer.get_peers():
		if peer != user:
			_apply_shot.rpc_id(peer, barrel, at)


@rpc("authority", "reliable")
func _apply_shot(barrel: int, at: Vector2) -> void:
	_show_shot(barrel, at)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(p_user: int, p_mode: int, p_from: float, p_aim: Vector2, age: float) -> void:
	var was := mode
	user = p_user
	mode = p_mode as Mode
	_from = p_from
	_aim_from = p_aim
	_since_ms = Time.get_ticks_msec() - int((age + (0.0 if multiplayer.is_server()
		else Network.pings_ms.get(1, 0) / 2000.0)) * 1000.0)
	if mode == Mode.OUT:
		aim = p_aim
		_remote = p_aim
	elif mode != Mode.COMING_IN:
		aim = Vector2.ZERO
		_remote = Vector2.ZERO
	_goal = aim
	_sent = aim
	_still_sent = true
	if mode != was and (mode == Mode.GOING_OUT or mode == Mode.COMING_IN):
		for steam in _steam:
			steam.restart()
			steam.emitting = true
	print("[turret] %s" % describe())


func _on_session_ended(_reason: String) -> void:
	user = 0
	mode = Mode.IN
	aim = Vector2.ZERO
	_remote = aim
	_goal = aim
	shots = 0
	trigger = false
	for tracer in _tracers:
		tracer.node.queue_free()
	_tracers.clear()
	for case in _cases:
		case.node.queue_free()
	_cases.clear()


## Whether this peer's player is the one in it.
func _mine() -> bool:
	return Network.is_in_session() and user == multiplayer.get_unique_id()


func _physics_process(delta: float) -> void:
	if not Network.is_in_session():
		return
	if multiplayer.is_server():
		_host_tick()
	_ball_body.position.z = -TRAVEL * amount()
	_fire_wait = maxf(_fire_wait - delta, 0.0)
	if not _mine() or mode != Mode.OUT:
		return
	var player := Player.find(get_tree(), user)
	var held := trigger or player != null and not player.bot and not player.input_locked \
			and Input.is_action_pressed("grip") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if held and _fire_wait <= 0.0:
		_fire_wait = FIRE_GAP
		_barrel = 1 - _barrel
		_show_shot(_barrel, aim)
		if multiplayer.is_server():
			_host_shot(_barrel, aim)
		else:
			_rpc_shot.rpc_id(1, _barrel, aim)


func _process(delta: float) -> void:
	update_view(delta)
	_tick_effects(delta)


## Turns and places it for this frame, once: the gunner's view needs it before its own
## _process().
func update_view(delta: float) -> void:
	if _frame == Engine.get_process_frames():
		return
	_frame = Engine.get_process_frames()
	if mode == Mode.COMING_IN:
		var seconds := (Time.get_ticks_msec() - _since_ms) / 1000.0
		aim = Vector2(move_toward(_aim_from.x, 0.0, AIM_SPEED * seconds), move_toward(_aim_from.y, 0.0, AIM_SPEED * seconds))
	elif mode == Mode.OUT and _mine():
		aim = Vector2(move_toward(aim.x, _goal.x, AIM_SPEED * delta), move_toward(aim.y, _goal.y, AIM_SPEED * delta))
		_send_aim()
	elif mode == Mode.OUT:
		aim = Vector2(move_toward(aim.x, _remote.x, AIM_SPEED * 1.5 * delta), move_toward(aim.y, _remote.y, AIM_SPEED * 1.5 * delta))
	_pose(amount())


func _send_aim() -> void:
	if multiplayer.is_server():
		if aim != _sent and Time.get_ticks_msec() - _sent_ms >= 33:
			_sent = aim
			_sent_ms = Time.get_ticks_msec()
			for peer in multiplayer.get_peers():
				_apply_aim.rpc_id(peer, aim)
		return
	if not aim.is_equal_approx(_sent):
		if Time.get_ticks_msec() - _sent_ms >= 33:
			_sent = aim
			_sent_ms = Time.get_ticks_msec()
			_still_sent = false
			_rpc_aim.rpc_id(1, aim)
	elif not _still_sent and aim.is_equal_approx(_goal):
		_still_sent = true
		_rpc_aim_end.rpc_id(1, aim)


# --- Shots -----------------------------------------------------------------------------

## Where a barrel's muzzle is and which way its shot goes, for an aim.
func _muzzle(barrel: int, at: Vector2) -> Array:
	var turned := global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -TRAVEL * amount())) \
		* Transform3D(Basis.from_euler(Vector3(at.y, at.x, 0)), Vector3.ZERO)
	var from := turned * Vector3(GUN_SIDE if barrel else -GUN_SIDE, GUN_LOW, -MUZZLE)
	return [from, from.direction_to(turned * Vector3(0, 0, -CONVERGE))]


func _show_shot(barrel: int, at: Vector2) -> void:
	shots += 1
	var muzzle := _muzzle(barrel, at)
	var node := MeshInstance3D.new()
	node.mesh = _tracer_mesh
	node.layers = 3
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = true
	add_child(node)
	node.global_position = muzzle[0]
	node.global_basis = Basis.looking_at(muzzle[1], Vector3.UP if absf(muzzle[1].y) < 0.99 else Vector3.RIGHT)
	_tracers.append({"node": node, "at": muzzle[0], "way": muzzle[1], "gone": 0.0})
	_recoil[barrel] = 0.14
	_heat = minf(_heat + 0.05, 1.0)
	_flashes[barrel].visible = true
	_flashes[barrel].rotation.z = shots * 1.3
	_flash_left = 0.05
	var case := MeshInstance3D.new()
	case.mesh = _case_mesh
	case.layers = 3
	case.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	case.top_level = true
	add_child(case)
	var breech := _guns[barrel].global_transform
	case.global_position = breech * Vector3(0, -0.16, -0.1)
	var out := breech.basis * Vector3((0.5 if barrel else -0.5), -1.6, 0.5)
	_cases.append({"node": case, "way": out, "spin": 7.0 + shots % 5, "left": 1.4})


func _tick_effects(delta: float) -> void:
	for i in range(_tracers.size() - 1, -1, -1):
		var tracer := _tracers[i]
		var step := minf(TRACER_SPEED * delta, TRACER_RANGE - tracer.gone)
		var to: Vector3 = tracer.at + tracer.way * step
		var query := PhysicsRayQueryParameters3D.create(tracer.at, to, 1, [_ball_body.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		tracer.gone += step
		tracer.at = to
		tracer.node.global_position = to
		if not hit.is_empty() or tracer.gone >= TRACER_RANGE - 0.01:
			if not hit.is_empty():
				print("[turret] tracer hit %s after %.0f m" % [hit.collider.name, tracer.gone])
			tracer.node.queue_free()
			_tracers.remove_at(i)
	for i in range(_cases.size() - 1, -1, -1):
		var case := _cases[i]
		case.left -= delta
		case.node.global_position += case.way * delta
		case.node.rotate_x(case.spin * delta)
		if case.left <= 0.0:
			case.node.queue_free()
			_cases.remove_at(i)
	_flash_left -= delta
	if _flash_left <= 0.0:
		for flash in _flashes:
			flash.visible = false
	_flash_light.visible = _flash_left > 0.0
	_cockpit.visible = user != 0
	_heat = move_toward(_heat, 0.0, delta * 0.12)
	_heat_needle.rotation.z = lerpf(0.9, -0.9, _heat)
	for barrel in 2:
		_recoil[barrel] = move_toward(_recoil[barrel], 0.0, delta * 1.6)
		_guns[barrel].position.z = _recoil[barrel]
	var moving := mode == Mode.GOING_OUT or mode == Mode.COMING_IN
	var lit := moving and fmod(Time.get_ticks_msec() / 1000.0, 0.4) < 0.25
	_beacon_light.visible = lit
	(_beacon.material_override as StandardMaterial3D).emission_energy_multiplier = 3.0 if lit else 0.15


# --- Looks -----------------------------------------------------------------------------

func _pose(out: float) -> void:
	_slide.position.z = -TRAVEL * out
	_yaw.rotation.y = aim.x
	_pitch.rotation.x = aim.y
	if absf(out - _shown_amount) > 0.001:
		_shown_amount = out
		_draw_iris(smoothstep(0.02, 0.3, out))
	_draw_belts(out)


static func _paint(tint: String, rough := 0.7, metal := 0.25) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = WornKit.COLORS[tint]
	material.roughness = rough
	material.metallic = metal
	return material


static func _glow(color: Color, energy := 2.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _part(under: Node3D, mesh: Mesh, material: Material, at: Transform3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.transform = at
	part.layers = 3  # The room's lamps, and the sun outside.
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(part)
	return part


func _box(under: Node3D, material: Material, size: Vector3, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(under, mesh, material, Transform3D(Basis.from_euler(turn), at))


## A rounded upright slab: `half` wide to each side, `high` overall and `deep` through.
func _slab(under: Node3D, material: Material, half: float, high: float, deep: float, at: Vector3) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = half
	mesh.height = high
	mesh.radial_segments = 16
	mesh.rings = 4
	_part(under, mesh, material, Transform3D(Basis.from_scale(Vector3(1, 1, deep / half / 2.0)), at))


## A round bar from `from` to `to`.
func _rod(under: Node3D, material: Material, radius: float, from: Vector3, to: Vector3, sides := 10) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = sides
	mesh.rings = 0
	var way := from.direction_to(to)
	var across := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.FORWARD).normalized()
	return _part(under, mesh, material, Transform3D(Basis(across, way, across.cross(way)), (from + to) / 2.0))


func _sphere_at(under: Node3D, material: Material, radius: float, at: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return _part(under, mesh, material, Transform3D(Basis.IDENTITY, at))


## A place on the ball's skin: `polar` from straight ahead (-Z), `around` from the top.
static func _on_ball(polar: float, around: float, radius := RADIUS) -> Vector3:
	return Vector3(sin(polar) * sin(around), sin(polar) * cos(around), -cos(polar)) * radius


func _build() -> void:
	var iron := _paint("iron", 0.55, 0.45)
	var gun := _paint("gun", 0.6, 0.35)
	var soot := _paint("soot", 0.9, 0.1)
	var pad := _paint("pad", 0.95, 0.0)
	var vinyl := _paint("vinyl", 0.8, 0.0)
	var oxide := _paint("oxide")
	var olive := _paint("olive")
	var brass := _paint("brass", 0.65, 0.5)
	var held := _paint("grip", 0.7, 0.1)
	_slide.name = "Slide"
	add_child(_slide)
	_yaw.name = "Yaw"
	_slide.add_child(_yaw)
	_pitch.name = "Pitch"
	_yaw.add_child(_pitch)
	_build_ball(iron, gun)
	_build_seat(gun, iron, pad, _paint("umber", 0.8, 0.0), held)
	_build_guns(gun, iron, soot, olive, brass)

	# The fork: from a pivot on the carriage's top post, down to the trunnion at each side.
	_rod(_yaw, gun, 0.07, Vector3(0, 1.12, 0.12), Vector3(0, 1.2, 0.12))
	for way: float in [-1.0, 1.0]:
		var bends := [Vector3(0, 1.16, 0.12), Vector3(way * 0.7, 0.97, 0.1), Vector3(way * 1.12, 0.44, 0.04), Vector3(way * 1.17, GUN_LOW, 0)]
		for i in bends.size() - 1:
			_rod(_yaw, gun, 0.045, bends[i], bends[i + 1])
			_sphere_at(_yaw, gun, 0.047, bends[i + 1])
	# The carriage: a shoe on each rail, and posts to the pivots.
	for way: float in [-1.0, 1.0]:
		_box(_slide, iron, Vector3(0.3, 0.09, 0.5), Vector3(0, way * 1.3, 0.12))
		_rod(_slide, gun, 0.055, Vector3(0, way * 1.27, 0.12), Vector3(0, way * 1.14, 0.12))
	_rod(_slide, gun, 0.05, Vector3(0, -1.14, 0.12), Vector3(0, -RADIUS, 0))
	# The two rails, from just behind the iris to where the ball ends up, with their stops.
	for way: float in [-1.0, 1.0]:
		for x: float in [-0.11, 0.11]:
			_box(self, iron, Vector3(0.05, 0.06, TRAVEL + 0.8), Vector3(x, way * 1.38, 0.45 - (TRAVEL + 0.8) / 2.0))
		for i in 7:
			_box(self, gun, Vector3(0.34, 0.035, 0.09), Vector3(0, way * 1.425, 0.4 - i * (TRAVEL + 0.7) / 6.0))
		_box(self, oxide, Vector3(0.36, 0.13, 0.08), Vector3(0, way * 1.36, 0.45 - TRAVEL - 0.8))

	# Solid where the ball is.
	_ball_body = AnimatableBody3D.new()
	_ball_body.name = "BallBody"
	_ball_body.sync_to_physics = false
	_ball_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var ball := ConvexPolygonShape3D.new()  # The ball without its open back.
	var points := PackedVector3Array()
	for r in 13:
		for i in 24:
			points.append(_on_ball((PI - acos(BACK / RADIUS)) * r / 12.0, TAU * i / 24.0))
	ball.points = points
	shape.shape = ball
	_ball_body.add_child(shape)
	add_child(_ball_body)
	# And the plug in the opening, which E aims at.
	var hatch := Hatch.new()
	hatch.name = "Hatch"
	hatch.turret = self
	hatch.collision_mask = 0
	hatch.position = Vector3(0, 0, REST_X - 9.0)
	var plug := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = OPENING + 0.02
	disc.height = 0.1
	plug.shape = disc
	plug.rotation.x = PI / 2.0
	hatch.add_child(plug)
	add_child(hatch)

	_build_surround(iron, gun, soot, olive)
	_build_effects()


func _build_ball(iron: Material, gun: Material) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.7, 0.72, 0.018)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var open := acos(BACK / RADIUS)  # The back's rim, as an angle from straight behind.
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 14
	const SIDES := 32
	for r in RINGS:
		for i in SIDES:
			var corners: Array[Vector3] = []
			for pair: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				corners.append(_on_ball((PI - open) * (r + pair.x) / RINGS, TAU * (i + pair.y) / SIDES))
			for corner in corners:
				skin.set_normal(corner.normalized())
				skin.add_vertex(corner)
	_part(_pitch, skin.commit(), glass, Transform3D.IDENTITY).name = "Glass"
	# The cage: hoops round, and ribs from the front one back to the rim. Straight ahead is clear.
	var rim := PI - open
	for polar: float in [0.6, 1.3, rim]:
		for i in SIDES:
			_rod(_pitch, iron if polar != rim else gun, 0.02 if polar != rim else 0.06,
				_on_ball(polar, TAU * i / SIDES), _on_ball(polar, TAU * (i + 1) / SIDES), 8)
	for i in 8:
		var around := TAU * (i + 0.5) / 8.0
		for n in 6:
			_rod(_pitch, iron, 0.022, _on_ball(lerpf(0.6, rim, n / 6.0), around), _on_ball(lerpf(0.6, rim, (n + 1) / 6.0), around), 8)
		_sphere_at(_pitch, gun, 0.05, _on_ball(1.3, around))
	for i in 16:
		_sphere_at(_pitch, iron, 0.028, _on_ball(rim - 0.01, TAU * (i + 0.5) / 16.0, RADIUS + 0.05))


func _build_seat(gun: Material, iron: Material, pad: Material, vinyl: Material, held: Material) -> void:
	# The floor of the ball, the chair on it, and what the hands and feet go on.
	_box(_pitch, gun, Vector3(0.6, 0.05, 0.76), Vector3(0, -0.965, -0.02))
	_rod(_pitch, iron, 0.08, Vector3(0, -0.95, 0.12), Vector3(0, -0.86, 0.12))
	_box(_pitch, gun, Vector3(0.52, 0.05, 0.46), Vector3(0, -0.86, 0.12))
	_box(_pitch, pad, Vector3(0.44, 0.09, 0.38), Vector3(0, -0.8, 0.12))
	_rod(_pitch, pad, 0.045, Vector3(-0.22, -0.8, -0.07), Vector3(0.22, -0.8, -0.07))
	for way: float in [-1.0, 1.0]:
		_rod(_pitch, pad, 0.055, Vector3(way * 0.22, -0.785, -0.07), Vector3(way * 0.22, -0.785, 0.31))
		_sphere_at(_pitch, pad, 0.055, Vector3(way * 0.22, -0.785, -0.07))
	var back := Node3D.new()
	back.position = Vector3(0, -0.45, 0.4)
	back.rotation.x = 0.12
	_pitch.add_child(back)
	_slab(back, gun, 0.27, 0.78, 0.07, Vector3(0, 0, 0.035))
	_slab(back, pad, 0.21, 0.66, 0.08, Vector3(0, -0.01, -0.025))
	for way: float in [-1.0, 1.0]:
		var low := Vector3(way * 0.23, -0.29, -0.03)
		var high := Vector3(way * 0.23, 0.2, -0.03)
		_rod(back, pad, 0.05, low, high)
		_sphere_at(back, pad, 0.05, low)
		_sphere_at(back, pad, 0.05, high)
		# Behind: an air bottle each side of the spine, strapped on.
		_rod(back, iron, 0.065, Vector3(way * 0.12, -0.24, 0.12), Vector3(way * 0.12, 0.2, 0.12), 12)
		_sphere_at(back, iron, 0.065, Vector3(way * 0.12, -0.24, 0.12))
		_sphere_at(back, iron, 0.065, Vector3(way * 0.12, 0.2, 0.12))
		_rod(back, gun, 0.022, Vector3(way * 0.12, 0.25, 0.12), Vector3(way * 0.12, 0.31, 0.12), 8)
		_rod(back, gun, 0.014, Vector3(way * 0.12, 0.31, 0.12), Vector3(0, 0.34, 0.09), 6)
	for y: float in [-0.13, 0.09]:
		_box(back, vinyl, Vector3(0.42, 0.045, 0.02), Vector3(0, y, 0.19))
		_box(back, iron, Vector3(0.06, 0.06, 0.03), Vector3(0, y, 0.195))
	_rod(back, iron, 0.025, Vector3(0, -0.38, 0.08), Vector3(0, 0.44, 0.08), 8)
	# The headrest: a roll on two stems.
	for way: float in [-1.0, 1.0]:
		_rod(back, iron, 0.016, Vector3(way * 0.08, 0.33, 0.02), Vector3(way * 0.08, 0.45, 0.02), 8)
	_rod(back, pad, 0.075, Vector3(-0.13, 0.45, 0.01), Vector3(0.13, 0.45, 0.01), 14)
	for way: float in [-1.0, 1.0]:
		_sphere_at(back, pad, 0.075, Vector3(way * 0.13, 0.45, 0.01))
	for way: float in [-1.0, 1.0]:
		_box(_pitch, vinyl, Vector3(0.07, 0.06, 0.34), Vector3(way * 0.33, -0.66, 0.14))
		var grip := GRIP_AT * Vector3(way, 1, 1)
		_rod(_pitch, iron, 0.025, Vector3(way * 0.3, -0.95, -0.4), grip + Vector3(0, -0.13, 0.02))
		_rod(_pitch, held, 0.032, grip + Vector3(0, -0.13, 0.01), grip + Vector3(0, 0.08, -0.01))
		_sphere_at(_pitch, held, 0.032, grip + Vector3(0, 0.095, -0.012))
		_box(_pitch, iron, Vector3(0.16, 0.03, 0.13), Vector3(way * FOOT_AT.x, -0.955, -0.4))
	_rod(_pitch, iron, 0.02, GRIP_AT * Vector3(-1, 1, 1) + Vector3(0, -0.13, 0.02), GRIP_AT + Vector3(0, -0.13, 0.02))
	# A warm lamp by the feet.
	_sphere_at(_pitch, _glow(Color("#ffb45c"), 1.4), 0.035, Vector3(0.24, -0.9, -0.55))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, -0.55, -0.35)
	lamp.light_color = Color("#ffb45c")
	lamp.light_energy = 0.35
	lamp.omni_range = 1.7
	lamp.light_cull_mask = 1
	_pitch.add_child(lamp)
	# The gunner's own light, over their knees: it reaches them and the seat, little else.
	_cockpit = OmniLight3D.new()
	_cockpit.name = "CockpitLight"
	_cockpit.position = Vector3(0, 0.3, -0.6)
	_cockpit.light_color = Color("#e6e2b0")
	_cockpit.light_energy = 0.55
	_cockpit.omni_range = 1.45
	_cockpit.light_cull_mask = 1
	_cockpit.visible = false
	_pitch.add_child(_cockpit)
	_build_panel(gun, iron, vinyl)
	# The sight on the glass: two rings and a cross with its middle left open.
	var light := _glow(Color("#ffb347"), 1.6)
	for ring: float in [0.11, 0.055]:
		for i in 40:
			_rod(_pitch, light, 0.0022, _sight(ring, TAU * i / 40.0), _sight(ring, TAU * (i + 1) / 40.0), 5)
	for i in 4:
		_rod(_pitch, light, 0.0022, _sight(0.02, TAU * i / 4.0), _sight(0.085, TAU * i / 4.0), 5)


## The panel under the sight: two dials, a small green screen and a row of lamps, on a post.
func _build_panel(gun: Material, iron: Material, trim: Material) -> void:
	_rod(_pitch, iron, 0.022, Vector3(0, -0.95, -0.62), Vector3(0, -0.53, -0.75), 8)
	var panel := Node3D.new()
	panel.position = Vector3(0, -0.47, -0.76)
	panel.rotation.x = -0.55  # Its face turned up to the eyes.
	_pitch.add_child(panel)
	_box(panel, gun, Vector3(0.46, 0.17, 0.05), Vector3.ZERO)
	_box(panel, trim, Vector3(0.48, 0.025, 0.07), Vector3(0, 0.095, 0))
	var face := _glow(Color("#c9a86a"), 0.55)
	var dark := _paint("soot", 0.9, 0.0)
	for way: float in [-1.0, 1.0]:
		var at := Vector3(way * 0.15, 0.005, 0.025)
		_rod(panel, iron, 0.062, at, at + Vector3(0, 0, 0.012), 16)
		_rod(panel, face, 0.05, at + Vector3(0, 0, 0.012), at + Vector3(0, 0, 0.015), 16)
		var needle := Node3D.new()
		needle.position = at + Vector3(0, 0, 0.018)
		needle.rotation.z = 0.7
		panel.add_child(needle)
		_box(needle, dark, Vector3(0.007, 0.042, 0.003), Vector3(0, 0.018, 0))
		_rod(panel, dark, 0.008, at + Vector3(0, 0, 0.015), at + Vector3(0, 0, 0.022), 8)
		if way > 0.0:
			_heat_needle = needle
	var screen := _glow(Color("#1d3a2a"), 1.0)
	var lines := _glow(Color("#7fd69a"), 1.0)
	_box(panel, screen, Vector3(0.12, 0.085, 0.006), Vector3(0, 0.012, 0.027))
	for i in 3:
		_box(panel, lines, Vector3(0.09 - i * 0.022, 0.006, 0.002), Vector3(-i * 0.011, 0.034 - i * 0.022, 0.031))
	for i in 7:
		var lamp := _glow(Color("#ffb347") if i != 5 else Color("#7fd69a"), 1.2 if i % 3 != 2 else 0.25)
		_box(panel, lamp, Vector3(0.018, 0.012, 0.008), Vector3((i - 3) * 0.045, -0.062, 0.027))


static func _sight(radius: float, turn: float) -> Vector3:
	return Vector3(cos(turn) * radius, sin(turn) * radius, -0.98)


func _build_guns(gun: Material, iron: Material, soot: Material, olive: Material, brass: Material) -> void:
	for way: float in [-1.0, 1.0]:
		var at := Vector3(way * GUN_SIDE, GUN_LOW, 0)
		# The trunnion through the fork, on the ball's side.
		_rod(_pitch, iron, 0.09, Vector3(way * 1.02, GUN_LOW, 0), Vector3(way * 1.22, GUN_LOW, 0))
		var gun_node := Node3D.new()
		gun_node.name = "Gun%d" % _guns.size()
		_pitch.add_child(gun_node)
		_guns.append(gun_node)
		_box(gun_node, olive, Vector3(0.2, 0.28, 0.52), at + Vector3(0, 0, -0.05))
		_box(gun_node, gun, Vector3(0.22, 0.05, 0.36), at + Vector3(0, 0.16, -0.05))
		_box(gun_node, iron, Vector3(0.23, 0.3, 0.05), at + Vector3(0, 0, -0.2))
		_box(gun_node, soot, Vector3(0.09, 0.06, 0.18), at + Vector3(0, -0.15, -0.05))
		_rod(gun_node, gun, 0.085, at + Vector3(0, 0, -0.3), at + Vector3(0, 0, -1.2), 14)
		for i in 7:
			_rod(gun_node, iron, 0.112, at + Vector3(0, 0, -0.42 - i * 0.11), at + Vector3(0, 0, -0.47 - i * 0.11), 14)
		_rod(gun_node, iron, 0.052, at + Vector3(0, 0, -1.2), at + Vector3(0, 0, -MUZZLE + 0.16), 12)
		_rod(gun_node, gun, 0.085, at + Vector3(0, 0, -MUZZLE + 0.2), at + Vector3(0, 0, -MUZZLE), 12)
		_rod(gun_node, soot, 0.045, at + Vector3(0, 0, -MUZZLE + 0.01), at + Vector3(0, 0, -MUZZLE - 0.004), 12)
		_rod(gun_node, brass, 0.018, at + Vector3(way * -0.09, -0.06, -0.3), at + Vector3(way * -0.09, -0.06, -1.2), 8)
		var flash := _flash()
		flash.position = at + Vector3(0, 0, -MUZZLE - 0.06)
		gun_node.add_child(flash)
		_flashes.append(flash)


## A muzzle flash: a small hot core, a soft round glow and a few sparks thrown forward.
func _flash() -> MeshInstance3D:
	var flash := MeshInstance3D.new()
	var core := SphereMesh.new()
	core.radius = 0.045
	core.height = 0.09
	core.radial_segments = 10
	core.rings = 5
	flash.mesh = core
	flash.material_override = _glow(Color("#fff0c4"), 4.0)
	flash.scale = Vector3(1, 1, 2.4)
	flash.layers = 3
	flash.visible = false
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.82, 0.45, 0.85), Color(1.0, 0.55, 0.18, 0.32), Color(1.0, 0.4, 0.1, 0.0)])
	var round_fade := GradientTexture2D.new()
	round_fade.gradient = fade
	round_fade.fill = GradientTexture2D.FILL_RADIAL
	round_fade.fill_from = Vector2(0.5, 0.5)
	round_fade.fill_to = Vector2(0.5, 0.0)
	var soft := StandardMaterial3D.new()
	soft.albedo_texture = round_fade
	soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	soft.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42)
	_part(flash, quad, soft, Transform3D.IDENTITY)
	var spark := _glow(Color("#ffc25e"), 3.0)
	for i in 6:
		var way := Vector3(cos(TAU * i / 6.0 + i), sin(TAU * i / 6.0 + i), -1.3 - 0.4 * (i % 3)).normalized()
		var from := way * (0.09 + 0.025 * (i % 3))
		_rod(flash, spark, 0.004, from, from + way * (0.07 + 0.03 * (i % 2)), 4)
	return flash


## What stays in the room's wall: the iris, the belts, the beacon and the steam.
func _build_surround(iron: Material, gun: Material, soot: Material, olive: Material) -> void:
	_iris = MeshInstance3D.new()
	_iris.name = "Iris"
	_iris.layers = 3
	_iris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_iris.position = Vector3(0, 0, REST_X - 9.12)
	add_child(_iris)
	_hub = Node3D.new()
	_hub.position = _iris.position + Vector3(0, 0, -0.12)
	add_child(_hub)
	_rod(_hub, gun, 0.27, Vector3(0, 0, -0.02), Vector3(0, 0, 0.03), 16)
	_rod(_hub, iron, 0.19, Vector3(0, 0, 0.03), Vector3(0, 0, 0.06), 16)
	_rod(_hub, gun, 0.06, Vector3(0, 0, 0.06), Vector3(0, 0, 0.1), 10)
	for i in 8:
		var spot := Vector2.from_angle(TAU * (i + 0.5) / 8.0) * 0.23
		_sphere_at(_hub, iron, 0.022, Vector3(spot.x, spot.y, 0.03))
	# A soft lamp in the pod's well, so that it never looks like a hole. It doesn't reach the room.
	var well := OmniLight3D.new()
	well.position = Vector3(0, 0.55, -0.9)
	well.light_color = Color("#ffd9a8")
	well.light_energy = 0.7
	well.omni_range = 2.6
	well.light_cull_mask = 2
	add_child(well)
	# A shoe round the rim for the iris to seat in.
	for i in 40:
		var a := Vector2.from_angle(TAU * i / 40.0) * (OPENING - 0.03)
		var b := Vector2.from_angle(TAU * (i + 1) / 40.0) * (OPENING - 0.03)
		_rod(self, gun, 0.055, Vector3(a.x, a.y, REST_X - 9.12), Vector3(b.x, b.y, REST_X - 9.12), 8)

	for way: float in [-1.0, 1.0]:
		# Where the belt goes into the wall, on the ring.
		var port := Vector3(way * PORT.x, PORT.y, REST_X - 8.8)
		_box(self, olive, Vector3(0.24, 0.24, 0.12), port + Vector3(0, 0, 0.0))
		_box(self, soot, Vector3(0.06, 0.16, 0.1), port + Vector3(-way * 0.1, 0, -0.012))
		for bolt: float in [-0.085, 0.085]:
			_sphere_at(self, iron, 0.022, port + Vector3(way * 0.07, bolt, 0.062))
	for i in 4:
		var way := -1.0 if i < 2 else 1.0
		var belt := MultiMeshInstance3D.new()
		belt.multimesh = MultiMesh.new()
		belt.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		belt.multimesh.mesh = _cartridge()
		belt.multimesh.instance_count = 44
		belt.layers = 3
		belt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(belt)
		_belts.append(belt)
		if i % 2 == 0:  # The feed's mouth on the box.
			_box(self, iron, Vector3(0.16, 0.07, 0.22), Vector3(way * BOX.x, BOX.y - 0.045, BOX.z))
			_box(self, soot, Vector3(0.1, 0.01, 0.16), Vector3(way * BOX.x, BOX.y - 0.008, BOX.z))

	# The beacon over the ring.
	_box(self, olive, Vector3(0.34, 0.09, 0.1), Vector3(0, 1.38, REST_X - 8.9))
	var dome := SphereMesh.new()
	dome.radius = 0.06
	dome.height = 0.12
	_beacon = _part(self, dome, _glow(Color("#ff9d2e"), 0.15), Transform3D(Basis.IDENTITY, Vector3(0, 1.31, REST_X - 8.87)))
	_beacon_light = OmniLight3D.new()
	_beacon_light.name = "BeaconLight"
	_beacon_light.position = Vector3(0, 1.2, REST_X - 8.6)
	_beacon_light.light_color = Color("#ff9d2e")
	_beacon_light.light_energy = 1.2
	_beacon_light.omni_range = 2.6
	_beacon_light.visible = false
	add_child(_beacon_light)


func _cartridge() -> Mesh:
	var tool := SurfaceTool.new()
	var brass := CylinderMesh.new()
	brass.top_radius = 0.022
	brass.bottom_radius = 0.026
	brass.height = 0.13
	brass.radial_segments = 8
	brass.rings = 0
	tool.append_from(brass, 0, Transform3D.IDENTITY)
	var mesh := tool.commit()
	mesh.surface_set_material(0, _paint("brass", 0.65, 0.5))
	var head := CylinderMesh.new()
	head.top_radius = 0.0
	head.bottom_radius = 0.02
	head.height = 0.05
	head.radial_segments = 8
	head.rings = 0
	var tip := SurfaceTool.new()
	tip.append_from(head, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0)))
	tip.set_material(_paint("warning", 0.5, 0.2))
	return tip.commit(mesh)


func _build_effects() -> void:
	var tracer := BoxMesh.new()
	tracer.size = Vector3(0.05, 0.05, 1.8)
	tracer.material = _glow(Color("#ffcf6b"), 4.0)
	_tracer_mesh = tracer
	var case := CylinderMesh.new()
	case.top_radius = 0.022
	case.bottom_radius = 0.025
	case.height = 0.11
	case.radial_segments = 8
	case.rings = 0
	case.material = _paint("brass", 0.35, 0.75)
	_case_mesh = case
	_flash_light = OmniLight3D.new()
	_flash_light.name = "FlashLight"
	_flash_light.position = Vector3(0, GUN_LOW, -MUZZLE)
	_flash_light.light_color = Color("#ffc46a")
	_flash_light.light_energy = 1.6
	_flash_light.omni_range = 3.5
	_flash_light.light_cull_mask = 3
	_flash_light.visible = false
	_pitch.add_child(_flash_light)
	# A hiss of steam from each side of the ring, into the room.
	var puff := SphereMesh.new()
	puff.radius = 0.05
	puff.height = 0.1
	puff.radial_segments = 8
	puff.rings = 4
	var mist := StandardMaterial3D.new()
	mist.albedo_color = Color(0.85, 0.82, 0.76, 0.14)
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = mist
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.3))
	grow.add_point(Vector2(1, 2.4))
	for way: float in [-1.0, 1.0]:
		var steam := CPUParticles3D.new()
		steam.mesh = puff
		steam.amount = 26
		steam.lifetime = 0.8
		steam.one_shot = true
		steam.explosiveness = 0.3
		steam.emitting = false
		steam.direction = Vector3(-way * 0.3, 0.2, 1)
		steam.spread = 18.0
		steam.initial_velocity_min = 0.5
		steam.initial_velocity_max = 1.1
		steam.gravity = Vector3.ZERO
		steam.damping_min = 0.8
		steam.damping_max = 1.4
		steam.scale_amount_curve = grow
		steam.position = Vector3(way * 1.45, -0.55, REST_X - 8.95)
		steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(steam)
		_steam.append(steam)


## The iris: eight armor blades that close over the opening, dished, with a hub over their
## points once they've met.
func _draw_iris(shut: float) -> void:
	var mesh := ImmediateMesh.new()
	# Open, it sits round the ball's back rim, so there's never a gap to the well.
	var inner := (sqrt(RADIUS * RADIUS - BACK * BACK) + 0.03) * (1.0 - shut)
	var rim := OPENING - 0.04
	var plates: Array[Material] = [_paint("iron", 0.5, 0.5), _paint("alloy", 0.55, 0.45)]
	var rib := _paint("iron", 0.6, 0.4)
	var stud := _paint("alloy", 0.95, 0.1)
	for i in 8:
		# Each lies a hair behind the one before, so no two share a plane.
		var deep := (i % 2) * 0.008
		var from := TAU * i / 8.0 + shut * 0.5
		# Rings from the inner edge out, each with its depth.
		var rings: Array[Vector2] = [Vector2(inner, deep - 0.14 * shut), Vector2(lerpf(inner, rim, 0.5), deep - 0.09 * shut),
			Vector2(lerpf(inner, rim, 0.56), deep - 0.04 * shut), Vector2(rim, deep)]
		for r in rings.size() - 1:
			for n in 3:
				var a := Vector2.from_angle(from + TAU / 8.0 * n / 3.0)
				var b := Vector2.from_angle(from + TAU / 8.0 * (n + 1) / 3.0)
				_quad(mesh, plates[(i + int(r == 1)) % 2], Vector3(a.x * rings[r].x, a.y * rings[r].x, rings[r].y),
					Vector3(a.x * rings[r + 1].x, a.y * rings[r + 1].x, rings[r + 1].y),
					Vector3(b.x * rings[r + 1].x, b.y * rings[r + 1].x, rings[r + 1].y), Vector3(b.x * rings[r].x, b.y * rings[r].x, rings[r].y))
		# A raised rib along the blade's leading edge.
		var edge := Vector2.from_angle(from)
		var across := Vector3(-edge.y, edge.x, 0) * 0.04
		for r in rings.size() - 1:
			var a := Vector3(edge.x * rings[r].x, edge.y * rings[r].x, rings[r].y + 0.014)
			var b := Vector3(edge.x * rings[r + 1].x, edge.y * rings[r + 1].x, rings[r + 1].y + 0.014)
			_quad(mesh, rib, a, b, b + across, a + across)
		# Rivets: small raised squares near the rim.
		for n in 3:
			var spot := Vector2.from_angle(from + TAU / 8.0 * (n + 0.7) / 3.2) * (rim - 0.13)
			var at := Vector3(spot.x, spot.y, deep + 0.012)
			_quad(mesh, stud, at + Vector3(-0.022, 0, 0), at + Vector3(0, 0.022, 0), at + Vector3(0.022, 0, 0), at + Vector3(0, -0.022, 0))
	_iris.mesh = mesh
	_hub.visible = shut > 0.99


static func _quad(mesh: ImmediateMesh, material: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var normal := (c - a).cross(d - b).normalized()
	if normal.z < 0.0:
		normal = -normal
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for corner: Vector3 in [a, b, c, a, c, d]:
		mesh.surface_set_normal(normal)
		mesh.surface_add_vertex(corner)
	mesh.surface_end()


## The belts: from each ammunition box into the port on the ring, and behind the iris from
## there to the breech, which the ball takes with it.
func _draw_belts(out: float) -> void:
	var turned := Transform3D(Basis.IDENTITY, Vector3(0, 0, -TRAVEL * out)) \
		* Transform3D(Basis.from_euler(Vector3(aim.y, aim.x, 0)), Vector3.ZERO)
	for i in _belts.size():
		var way := -1.0 if i < 2 else 1.0
		var line := Curve3D.new()
		if i % 2 == 0:
			line.add_point(Vector3(way * BOX.x, BOX.y, BOX.z), Vector3.ZERO, Vector3(0, 0.28, 0))
			line.add_point(Vector3(way * (PORT.x - 0.1), PORT.y, REST_X - 8.8), Vector3(-way * 0.22, 0.02, 0), Vector3.ZERO)
		else:
			var breech := turned * Vector3(way * GUN_SIDE, GUN_LOW - 0.17, -0.05)
			line.add_point(Vector3(way * GUN_SIDE, -0.6, REST_X - 9.16), Vector3.ZERO, Vector3(0, -0.15, -0.3))
			line.add_point(breech, Vector3(0, -0.4, 0.3), Vector3.ZERO)
		var long := line.get_baked_length()
		var belt := _belts[i].multimesh
		var count := mini(belt.instance_count, maxi(2, int(long / 0.06)))
		belt.visible_instance_count = count
		for n in count:
			# Cartridges lie across the belt, pointing along the gun.
			var at := line.sample_baked(long * n / (count - 1))
			belt.set_instance_transform(n, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), at))
