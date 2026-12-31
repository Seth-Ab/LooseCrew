class_name TerminalView
extends Camera3D
## What this computer draws while its own player uses the contract terminal: straight in
## front of the glass, so that the screen itself is the menu. Stepping up eases the view
## there from the player's eyes, and stepping away eases it back.
##
## Only the view goes. The player's own camera stays on their head and everything that
## aims goes on using that one: E, the grip, throwing, the hook and the spray. So nothing
## ever acts from here, also on the way back. Nothing is sent either: it follows from
## ContractTerminal.user. Player.update_view() calls follow() once a frame.

## The numbers to tune by feel. How long the view takes there, and back.
const TIME_S := 0.3
## How much of the view's height the glass fills, and at most of its width, which decides
## in a narrow window.
const SHARE_HIGH := 0.8
const SHARE_WIDE := 0.92

## How far the way there keeps from anything solid.
const CLEARANCE := 0.12
## If the eyes are further than this from where they were on stepping up, the view cuts back.
const CUT_M := 1.0

## How far the view is from the eyes: 0 there, 1 in front of the glass.
var away := 0.0

var _terminal: ContractTerminal
var _start := Vector3.ZERO  # Where the eyes were on stepping up.
var _cuts := false  # Something solid is in the way from there, so the view jumps.


func _init() -> void:
	top_level = true


## Moves the view for this frame. `terminal` is the one the player is using, or null.
func follow(eyes: Camera3D, terminal: ContractTerminal, delta: float) -> void:
	if away == 0.0:
		if terminal == null:
			return
		_terminal = terminal
		_terminal.sharp = true
		_plan(eyes)
	var from := eyes.global_position
	var step := 1.0 if _cuts else delta / TIME_S
	if terminal:
		away = minf(away + step, 1.0)
	elif not is_instance_valid(_terminal) or from.distance_to(_start) > CUT_M:
		away = 0.0
	else:
		away = maxf(away - step, 0.0)
	if away == 0.0:
		if is_instance_valid(_terminal):
			_terminal.sharp = false
		_terminal = null
		eyes.make_current()
		return
	fov = eyes.fov
	near = eyes.near
	far = eyes.far
	var to := place(_terminal.glass.global_transform, fov, get_viewport().get_visible_rect().size)
	var t := smoothstep(0.0, 1.0, away)
	global_transform = Transform3D(
		Basis(eyes.global_basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), t)),
		from.lerp(to.origin, t))
	if not current:
		make_current()


## Where the view goes for this glass, with a field of view of `degrees` in a window of
## `size`: level with the middle of the glass, and as far off as the shares above ask for.
static func place(glass: Transform3D, degrees: float, size: Vector2) -> Transform3D:
	var high := tan(deg_to_rad(degrees) / 2.0)
	var off := maxf(ContractTerminal.GLASS.y / 2.0 / (SHARE_HIGH * high),
		ContractTerminal.GLASS.x / 2.0 / (SHARE_WIDE * high * size.x / size.y))
	return glass.orthonormalized().translated_local(Vector3(0, 0, off))


func _plan(eyes: Camera3D) -> void:
	_start = eyes.global_position
	_cuts = not _is_clear(_start, place(_terminal.glass.global_transform, eyes.fov, get_viewport().get_visible_rect().size).origin)


func _is_clear(from: Vector3, to: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = CLEARANCE
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = ball
	params.collision_mask = Player.LAYER_WORLD
	params.transform = Transform3D(Basis.IDENTITY, from)
	params.motion = to - from
	return get_world_3d().direct_space_state.cast_motion(params)[0] >= 1.0
