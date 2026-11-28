extends CharacterBody3D
## First-person crew member. The owning peer simulates its own movement and
## look, and MultiplayerSynchronizer replicates the result to everyone else.
## Zero-g grip movement arrives in M1.

const WALK_SPEED := 5.0
const ACCELERATION := 40.0
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.0025
const MAX_PITCH := deg_to_rad(89.0)
const BOT_TURN_RATE := 1.0

## When true, the local player walks in a circle by itself. Set by the --bot
## flag for headless smoke tests.
var bot := false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D


func _enter_tree() -> void:
	# The host names each player node after its owning peer id.
	set_multiplayer_authority(name.to_int())


func _ready() -> void:
	var is_local := is_multiplayer_authority()
	_camera.current = is_local
	# Hide our own body so it doesn't block the first-person camera.
	$Body.visible = not is_local
	$Head/Visor.visible = not is_local
	_apply_crew_color()
	print("[player] ready %s (local=%s)" % [name, is_local])


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		_head.rotation.x = clampf(
			_head.rotation.x - event.relative.y * MOUSE_SENSITIVITY, -MAX_PITCH, MAX_PITCH)


func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	var input: Vector2
	if bot:
		rotate_y(BOT_TURN_RATE * delta)
		input = Vector2(0.0, -1.0)
	else:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	var target := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized() * WALK_SPEED
	velocity.x = move_toward(velocity.x, target.x, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCELERATION * delta)

	if GameState.gravity_on:
		if not is_on_floor():
			velocity.y -= _gravity * delta
		elif Input.is_action_just_pressed("push"):
			velocity.y = JUMP_VELOCITY

	move_and_slide()


func _apply_crew_color() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.from_hsv(fmod(name.to_int() * 0.618034, 1.0), 0.6, 0.9)
	$Body.material_override = material
