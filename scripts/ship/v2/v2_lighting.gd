class_name V2Lighting
extends Node
## Dims the Jerry-Rig v2 while any ship system is down: its room lights, everything that
## shines in the worn kit (WornKit.LAMP) and the ambient light. The red on top comes from the
## alarm lights in the finished rooms (alarm_light.gd). Like them, it reads what each peer
## already knows from the `ship_systems` group, so nothing is sent for it, and a late joiner's
## ship is dark from the start.
##
## It only changes how bright lamps are. V2View decides which are drawn.

## How much of the normal light is left in an alarm.
const ALARM_ROOMS := 0.12
const ALARM_AMBIENT := 0.45
const ALARM_LAMPS := 0.3
const FADE_S := 0.3
## Thinner than in the kit's preview, because this ship has 25 m to look along.
const FOG := 0.03

@export var environment: WorldEnvironment

## 1 in normal light, 0 in an alarm.
var level := 1.0

var _alarm := false
var _energies := {}
var _ambient := 0.0


func _ready() -> void:
	# A copy: the file is the same one wherever else it's used.
	environment.environment = environment.environment.duplicate()
	environment.environment.fog_density = FOG
	_ambient = environment.environment.ambient_light_energy
	for light: Light3D in get_node("../Rooms").find_children("*", "Light3D"):
		if light.is_in_group("room_lights"):
			_energies[light] = light.light_energy


## The lamps' material outlives this ship.
func _exit_tree() -> void:
	WornKit.material(WornKit.LAMP).set_shader_parameter("brightness", WornKit.LAMP_BRIGHTNESS)
	for paint: int in [WornKit.PAINT, WornKit.DECAL]:
		WornKit.material(paint).set_shader_parameter("room_light", 1.0)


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
	WornKit.material(WornKit.LAMP).set_shader_parameter("brightness", WornKit.LAMP_BRIGHTNESS * lerpf(ALARM_LAMPS, 1.0, level))
	for paint: int in [WornKit.PAINT, WornKit.DECAL]:  # What shines mirrors the lamps.
		WornKit.material(paint).set_shader_parameter("room_light", lerpf(ALARM_ROOMS, 1.0, level))
