class_name FuelHose
extends Item
## One of the fuel hoses on the gas tank's rack. Carry its end to a thruster's port
## to feed it (see EngineSystem). It's tied to its reel, so it's never loose: when
## it's let go, or carried further than TETHER from the reel, or its holder leaves,
## it winds back onto its own reel. The host decides that by turning every "loose"
## into "secured on the reel".
##
## Every peer draws the line of a hose in someone's hand, from the reel to where it
## sees that hand. HoseRack draws the ones that are plugged in.

const TETHER := 9.0
const WIND_BACK_S := 0.45
const LINE_RADIUS := 0.052

## Which reel is its own, from 1: the number in its name.
var number := 1

var _wind_t := 0.0
var _wind_from := Vector3.ZERO
var _was_held := false
var _way := Vector3.ZERO
var _drawn := false
var _line: Array[MeshInstance3D] = []
var _shell: Node3D

static var _line_mesh: ArrayMesh


func _ready() -> void:
	number = name.trim_prefix("FuelHose").to_int()
	super()
	var kit := ShipKit.new()
	var lying := Vector3(PI / 2.0, 0, 0)
	kit.cylinder("steel", 0.07, 0.16, ShipKit.at(0, 0, -0.06, lying))
	kit.cylinder("grip", 0.082, 0.1, ShipKit.at(0, 0, 0.06, lying), -1.0, ShipKit.MATTE)
	kit.cylinder("hose", 0.056, 0.08, ShipKit.at(0, 0, 0.14, lying), -1.0, ShipKit.MATTE)
	_shell = kit.build("Shell")
	add_child(_shell)
	if _line_mesh == null:
		_line_mesh = CrewBody.make_hose_mesh()
	for i in 2:
		var part := MeshInstance3D.new()
		var skin := ShaderMaterial.new()
		skin.shader = CrewBody.hose_shader
		skin.set_shader_parameter("color", ShipKit.color("hose"))
		skin.set_shader_parameter("start_radius", LINE_RADIUS)
		skin.set_shader_parameter("end_radius", LINE_RADIUS)
		part.mesh = _line_mesh
		part.material_override = skin
		part.top_level = true
		# The shader moves every vertex, so the mesh's own bounds mean nothing.
		part.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
		part.visible = false
		add_child(part)
		_line.append(part)


func reel() -> ItemSocket:
	return ItemSocket.find(get_tree(), "HoseReel%d" % number)


## Whether this peer still shows it winding back.
func is_winding() -> bool:
	return _wind_t > 0.0


func pickup_hint() -> String:
	var socket := ItemSocket.find(get_tree(), socket_name())
	return socket.take_hint(self) if socket else super.pickup_hint()


func hold_hint() -> String:
	var left := maxf(TETHER - global_position.distance_to(reel().global_position), 0.0)
	return "%.1f m of hose left · E connect/hand over · G let it wind back" % left


# --- Never loose ---------------------------------------------------------------------

func request_release(_at: Transform3D, _velocity: Vector3) -> void:
	_send(&"_rpc_wind_back", [], State.SECURED, 0, "HoseReel%d" % number)


@rpc("any_peer", "reliable")
func _rpc_wind_back() -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	if net_state != State.HELD or net_holder != peer:
		_deny(peer)
		return
	host_secure(reel(), peer)


func _host_change(p_state: State, p_holder: int, p_socket: String, pos: Vector3,
		rot: Quaternion, velocity: Vector3, requester: int) -> void:
	if p_state == State.LOOSE and reel():
		host_secure(reel(), requester)
		return
	super(p_state, p_holder, p_socket, pos, rot, velocity, requester)


func _physics_process(delta: float) -> void:
	super(delta)
	if multiplayer.is_server() and net_state == State.HELD and Network.is_in_session():
		var player := Player.find(get_tree(), net_holder)
		if player == null or player.hand_transform().origin.distance_to(reel().global_position) > TETHER:
			print("[hose] %s pulled out of %d's hand" % [name, net_holder])
			host_drop()


# --- Presentation ----------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	var held := state() == State.HELD
	var on_reel := state() == State.SECURED and socket_name() == "HoseReel%d" % number
	if held:
		_wind_from = global_position
		_wind_t = 0.0
	elif _was_held and on_reel:
		_wind_t = WIND_BACK_S
	elif not on_reel:
		_wind_t = 0.0
	_was_held = held
	_wind_t = maxf(_wind_t - delta, 0.0)
	var end := global_transform
	if _wind_t > 0.0:
		end.origin = global_position.lerp(_wind_from, smoothstep(0.0, 1.0, _wind_t / WIND_BACK_S))
	_shell.global_transform = end
	_band.global_transform = end * ShipKit.at(0, 0, -0.03, Vector3(PI / 2.0, 0, 0))
	# The rack and the bays show the hoses that are in place.
	_label.visible = _label.visible and held
	var drawn := (held or _wind_t > 0.0) and reel() != null
	for part in _line:
		part.visible = drawn
	if drawn:
		_draw_line(end * Vector3(0, 0, 0.16), delta)
	_drawn = drawn


## Out of the reel to a point on the floor, then along it and up to the hand. In
## zero-g it floats higher. The point is past the end of the rack when the hand is
## on the tank's other side, so the line goes round the tank.
func _draw_line(to: Vector3, delta: float) -> void:
	var from := reel().global_position + Vector3(0, 0, 0.05)
	var floor_y := from.y - (0.65 if GameState.gravity_on else 0.1)
	var way := Vector3(lerpf(from.x, to.x, 0.3), floor_y, from.z + 0.4)
	if to.z < from.z:
		way = Vector3(1.4 * signf(to.x if to.x != 0.0 else from.x), floor_y, from.z + 0.1)
	_way = _way.lerp(way, 1.0 - exp(-8.0 * delta)) if _drawn else way
	var along := Vector3(to.x - from.x, 0, to.z - _way.z).normalized()
	_bend(_line[0], from, _way - along * 0.35, _way)
	_bend(_line[1], _way, _way + along * _way.distance_to(to) * 0.6, to)


func _bend(part: MeshInstance3D, from: Vector3, bend: Vector3, to: Vector3) -> void:
	var skin: ShaderMaterial = part.material_override
	var across := (bend - from).cross(to - bend)
	if across.length() < 0.0001:
		across = (to - from).cross(Vector3.UP)
	if across.length() < 0.0001:
		across = Vector3.RIGHT
	skin.set_shader_parameter("start", from)
	skin.set_shader_parameter("bend", bend)
	skin.set_shader_parameter("end", to)
	skin.set_shader_parameter("across", across.normalized())
