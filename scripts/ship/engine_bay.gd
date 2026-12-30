class_name EngineBay
extends Node3D
## A thruster bay on the engine room's stern wall: the mounting ring, whatever
## thruster is in it, and the port its hose plugs into. The node sits on the wall
## at the bay's middle, with +Z toward the stern. EngineView tells it what to
## show, and stern_nozzle.gd is its other end, outside.

## Every thruster there is. Lengths are meters. `nozzle` scales the one outside,
## and `stretch` its length. `plume` is how far the exhaust reaches.
const KINDS := {
	"scrap": {"radius": 0.62, "length": 1.35, "tint": "brass", "trim": "steel", "coils": 2, "fins": 6,
		"glow": "burn_scrap", "turn": 1.4, "nozzle": 0.72, "stretch": 1.0, "nozzle_tint": "brass", "plume": 2.2},
	"standard": {"radius": 0.76, "length": 1.7, "tint": "bone", "trim": "frame", "coils": 3, "fins": 6,
		"glow": "burn_standard", "turn": 3.2, "nozzle": 0.95, "stretch": 1.0, "nozzle_tint": "steel", "plume": 3.8},
	"efficient": {"radius": 0.6, "length": 2.05, "tint": "alloy", "trim": "teal", "coils": 7, "fins": 6,
		"glow": "burn_efficient", "turn": 3.2, "nozzle": 0.8, "stretch": 1.15, "nozzle_tint": "steel", "plume": 4.6},
	"heavy": {"radius": 0.9, "length": 1.9, "tint": "navy", "trim": "dark", "coils": 4, "fins": 8,
		"glow": "burn_heavy", "turn": 2.2, "nozzle": 1.15, "stretch": 1.0, "nozzle_tint": "dark", "plume": 6.0},
}
## Turns a shape that stands along Y, or a ring that lies flat, to face the bow.
const LYING := Vector3(PI / 2.0, 0, 0)
const TOWARD_BOW := Vector3(0, PI, 0)

@export var number := 1
## Where the hose plugs in, from the middle of the bay. A bay whose port is far
## below it is an upper one: a feed pipe leads down to the port.
@export var port := Vector3(0, -0.5, -2.23)

var _shown: Node3D
var _guard: Node3D
var _core: MeshInstance3D
var _kind := {}
var _type := ""


func _process(delta: float) -> void:
	if _kind.is_empty():
		return
	_guard.rotate_z(_kind.turn * delta)
	(_core.material_override as StandardMaterial3D).albedo_color = ShipKit.color(_kind.glow) * pulse(_type)


## How brightly a running thruster burns right now. The scrap one sputters.
static func pulse(type: String) -> float:
	var t := Time.get_ticks_msec() / 1000.0
	if type == "scrap":
		return 0.55 + 0.45 * clampf(sin(t * 9.0) * sin(t * 23.0 + 1.0) + 0.4, 0.0, 1.0)
	return 0.88 + 0.12 * sin(t * 5.0)


func show_state(type: String, hose: bool, on: bool, running: bool) -> void:
	var fitted := _shown != null and _type == ""
	if _shown:
		_shown.free()
	var kit := ShipKit.new()
	var upper := port.y < -2.0
	_ring(kit)
	if type == "":
		_cover(kit)
	else:
		_thruster(kit, type, running, upper)
	# A lower port is part of its thruster. An upper one is there from the start.
	if upper or type != "":
		_port(kit, type, hose, on, running, upper)
	_shown = kit.build("Shown")
	add_child(_shown)
	if type != "":
		_moving_parts(type, running)
	_type = type
	_kind = KINDS[type] if running else {}
	set_process(running)
	if type != "" and fitted:
		_clear_out(KINDS[type])


## A thruster that has just been fitted may stand where this peer's player does. Physics
## would push them out any way it can, also down into the deck, where they stick, so they're
## stepped out in front of it instead.
func _clear_out(kind: Dictionary) -> void:
	var player := get_tree().get_first_node_in_group("local_player") as CharacterBody3D
	if player == null:
		return
	var at := to_local(player.global_position)
	var half: float = kind.radius * 1.05 + 0.65  # A heavy one's tanks, and the player.
	if absf(at.x) > half or at.z < -kind.length - 0.4 or at.z > 0.4 \
			or at.y > kind.radius or at.y < -kind.radius - 1.8 - position.y * float(port.y > -2.0):
		return
	at.z = -kind.length - 0.7
	player.global_position = to_global(at)
	player.velocity = Vector3.ZERO


func _ring(kit: ShipKit) -> void:
	kit.torus("frame", 1.02, 0.11, ShipKit.at(0, 0, -0.03, LYING), ShipKit.MATTE)
	kit.torus("steel", 0.86, 0.05, ShipKit.at(0, 0, -0.06, LYING))
	for i in 8:
		var at := Vector2.from_angle(i * PI / 4.0 + 0.39) * 1.02
		kit.cylinder("steel", 0.05, 0.08, ShipKit.at(at.x, at.y, -0.15, LYING), -1.0, ShipKit.GLOSS, 8)
	kit.round_solid(1.1, 0.2, ShipKit.at(0, 0, -0.1, LYING))


func _cover(kit: ShipKit) -> void:
	kit.cylinder("dark", 0.84, 0.1, ShipKit.at(0, 0, -0.05, LYING), -1.0, ShipKit.MATTE, 32)
	for lean: float in [0.78, -0.78]:
		kit.block("frame", Vector3(1.45, 0.09, 0.05), ShipKit.at(0, 0, -0.12, Vector3(0, 0, lean)), 0.02)
	kit.sign_plate("Bay %d: empty" % number, ShipKit.at(0, 0, -0.15, TOWARD_BOW), Vector2(1, 0.34))


func _thruster(kit: ShipKit, type: String, running: bool, upper: bool) -> void:
	var kind: Dictionary = KINDS[type]
	var r: float = kind.radius
	var front: float = -kind.length
	var middle := front / 2.0
	kit.cylinder(kind.tint, r * 0.92, kind.length, ShipKit.at(0, 0, middle, LYING), -1.0, ShipKit.MATTE, 32)
	kit.cylinder(kind.trim, r * 1.12, 0.34, ShipKit.at(0, 0, -0.2, LYING), r * 0.94, ShipKit.MATTE, 32)
	kit.cylinder(kind.trim, r * 1.04, 0.2, ShipKit.at(0, 0, front + 0.16, LYING), -1.0, ShipKit.MATTE, 32)
	kit.cylinder("dark", r * 0.8, 0.16, ShipKit.at(0, 0, front + 0.02, LYING), -1.0, ShipKit.MATTE, 32)
	for i: int in kind.coils:
		var z: float = front + 0.4 + (kind.length - 0.85) * i / (kind.coils - 1)
		var thin := type == "efficient"
		kit.torus("steel" if i % 2 == 1 and not thin else kind.trim, r * 0.98, 0.045 if thin else 0.075, ShipKit.at(0, 0, z, LYING))
		if running and i % 2 == 0:
			kit.torus(kind.glow, r + 0.045, 0.016, ShipKit.at(0, 0, z + 0.06, LYING), ShipKit.GLOW)
	for i: int in kind.fins:
		var angle: float = i * TAU / kind.fins + 0.26
		var at := Vector2.from_angle(angle) * (r * 0.92 + 0.07)
		kit.block("dark", Vector3(0.05, 0.17, kind.length * 0.5), ShipKit.at(at.x, at.y, middle + 0.05,
			Vector3(0, 0, angle - PI / 2.0)), 0.015)
	kit.round_solid(r * 1.05, kind.length, ShipKit.at(0, 0, middle, LYING))
	if type == "scrap":
		kit.torus("tape", r * 0.95, 0.028, ShipKit.at(0, 0, middle - 0.1, Vector3(PI / 2.0 + 0.1, 0, 0)), ShipKit.MATTE)
		kit.torus("tape", r * 0.95, 0.028, ShipKit.at(0, 0, middle + 0.14, Vector3(PI / 2.0 - 0.1, 0, 0)), ShipKit.MATTE)
		kit.block("teal", Vector3(0.5, 0.36, 0.05), ShipKit.at(-0.3, r * 0.8, middle, Vector3(0.5 - PI / 2.0, 0, 0.1)), 0.02)
		kit.tube("plum", 0.03, [Vector3(0.3, r * 0.8, middle - 0.2), Vector3(0.55, r * 1.3, middle), Vector3(0.35, r * 0.9, middle + 0.35)])
	elif type == "heavy":
		for side: float in [-1.0, 1.0]:
			kit.capsule("steel", 0.17, 0.75, ShipKit.at(side * (r + 0.12), -0.35, middle, LYING))
			kit.torus("bone", 0.18, 0.03, ShipKit.at(side * (r + 0.12), -0.35, middle - 0.2, LYING))
			kit.round_solid(0.17, 1.09, ShipKit.at(side * (r + 0.12), -0.35, middle, LYING))
	if upper:
		for side: float in [-1.0, 1.0]:
			kit.block("frame", Vector3(0.09, 0.09, 1.2), ShipKit.at(side * r * 0.7, -r * 0.95, -0.5, Vector3(-0.7, 0, 0)), 0.02)
	else:
		var legs := position.y - r
		for z: float in [front + 0.3, -0.4]:
			kit.block("frame", Vector3(r * 1.5, 0.12, 0.16), ShipKit.at(0, -r * 1.02, z))
			for side: float in [-1.0, 1.0]:
				kit.block("frame", Vector3(0.11, legs, 0.13), ShipKit.at(side * r * 0.62, legs / 2.0 - position.y, z), 0.02)
			kit.solid(Vector3(r * 1.5, legs, 0.16), ShipKit.at(0, legs / 2.0 - position.y, z))
	# The number, on top.
	var plate := ShipKit.at(0, r * 0.93 + 0.012, middle - 0.05, Vector3(-PI / 2.0, PI, 0))
	kit.sign_plate(str(number), plate, Vector2(0.3, 0.3))


func _port(kit: ShipKit, type: String, hose: bool, on: bool, running: bool, upper: bool) -> void:
	var r: float = KINDS[type].radius if type != "" else 0.8
	# The box is off to one side below a thruster, so the hose hangs clear of its post.
	var box := port + Vector3(0.0 if upper else 0.12, 0, 0.12)
	if upper:
		kit.tube("steel", 0.055, [port + Vector3(0, 0.1, 0.2), Vector3(port.x, 3.1 - position.y, -0.19),
			Vector3(-position.x * 0.14, 4.1 - position.y, -0.23), Vector3(-position.x * 0.08, -r * 0.9, -0.35)])
	else:
		kit.tube("steel", 0.06, [port + Vector3(0, 0, 0.12), port + Vector3(0, -0.05, 0.35),
			Vector3(0, -r * 0.7, -KINDS[type].length + 0.3)])
		var post := port.y + position.y - 0.1
		var foot := Vector3(port.x + 0.24, post / 2.0 - position.y, port.z + 0.12)
		kit.block("frame", Vector3(0.1, post, 0.1), Transform3D(Basis.IDENTITY, foot), 0.02)
		kit.solid(Vector3(0.1, post, 0.1), Transform3D(Basis.IDENTITY, foot))
	kit.block("dark", Vector3(0.5, 0.44, 0.2), Transform3D(Basis.IDENTITY, box), 0.04)
	kit.solid(Vector3(0.5, 0.44, 0.2), Transform3D(Basis.IDENTITY, box))
	kit.cylinder("steel", 0.1, 0.1, _at_port(Vector3.ZERO, LYING))
	kit.cylinder("fuel" if hose else "ink", 0.06, 0.11, _at_port(Vector3(0, 0, -0.01), LYING))
	kit.ball("cart" if running else "unlit", 0.045, _at_port(Vector3(0.24, 0.12, 0.01)), ShipKit.GLOW)
	kit.block("grip", Vector3(0.05, 0.2, 0.05), _at_port(Vector3(0.24, -0.06, -0.03), Vector3(0, 0, 0.0 if on else 1.35)), 0.015)
	kit.sign_plate("Thruster %d" % number, Transform3D(Basis.from_euler(TOWARD_BOW), box + Vector3(0, 0.3, 0)), Vector2(0.46, 0.1))


func _at_port(offset: Vector3, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), port + offset)


## The core that lights up, and the guard that turns in front of it.
func _moving_parts(type: String, running: bool) -> void:
	var kind: Dictionary = KINDS[type]
	var r: float = kind.radius
	_core = MeshInstance3D.new()
	_core.name = "Core"
	var ball := SphereMesh.new()
	ball.radius = r * 0.62
	ball.height = r * 1.24
	ball.radial_segments = 24
	ball.rings = 12
	_core.mesh = ball
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = ShipKit.color(kind.glow if running else "cold")
	_core.material_override = lit
	_core.position.z = r * 0.12 - kind.length
	_core.scale.z = 0.45
	_shown.add_child(_core)

	var kit := ShipKit.new()
	var tint: String = kind.glow if running else "steel"
	kit.torus(tint, r * 0.72, 0.03, ShipKit.at(0, 0, 0, LYING))
	for i in 3:
		kit.block(tint, Vector3(r * 1.36, 0.05, 0.04), ShipKit.at(0, 0, 0, Vector3(0, 0, i * PI / 3.0)), 0.01, ShipKit.GLOSS)
	_guard = kit.build("Guard")
	# It spins, and a shadow that moves has to be drawn every frame.
	(_guard as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guard.position.z = -kind.length - r * 0.2
	_shown.add_child(_guard)
