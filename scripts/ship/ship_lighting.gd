extends Node
## Dims the ship while any ship system is down: the room lights, the light strips
## and the ambient light. The red pulse on top is alarm_light.gd's, one in each
## room. Like it, this reads what each peer already knows about the ship's systems,
## so it needs no network state, and a late joiner's ship is dark from the start.
##
## A room light is any light in the "room_lights" group. The strips share one
## material (ShipKit.LAMP), so they dim together.

## How much of the normal light is left in an alarm.
const ALARM_ROOMS := 0.25
const ALARM_AMBIENT := 0.25
const ALARM_STRIPS := Color(0.34, 0.2, 0.17)
const FADE_S := 0.3

@export var environment: WorldEnvironment

## 1 in normal light, 0 in an alarm.
var level := 1.0

var _alarm := false
var _energies := {}
var _ambient := 0.0


func _ready() -> void:
	_ambient = environment.environment.ambient_light_energy
	for light: Light3D in get_tree().get_nodes_in_group("room_lights"):
		_energies[light] = light.light_energy
	_apply()


func _exit_tree() -> void:
	# The strips' material outlives this ship.
	level = 1.0
	_apply()


func _process(delta: float) -> void:
	var alarm := not LifeSupport.failed_systems(get_tree()).is_empty()
	if alarm != _alarm:
		_alarm = alarm
		print("[lighting] %s" % ("dimmed for an alarm" if alarm else "back to normal"))
	var target := 0.0 if alarm else 1.0
	if level != target:
		level = move_toward(level, target, delta / FADE_S)
		_apply()


func _apply() -> void:
	environment.environment.ambient_light_energy = _ambient * lerpf(ALARM_AMBIENT, 1.0, level)
	for light: Light3D in _energies:
		light.light_energy = _energies[light] * lerpf(ALARM_ROOMS, 1.0, level)
	var lamp: StandardMaterial3D = ShipKit.LAMP
	lamp.albedo_color = ALARM_STRIPS.lerp(Color.WHITE, level)
