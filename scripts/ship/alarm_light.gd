extends OmniLight3D
## A red warning light that pulses while any ship system is down. Every room has
## one, so the crew notices trouble anywhere and heads for the bridge console to
## find out what and where. ship_lighting.gd dims the normal lights under it.

const PEAK_ENERGY := 1.4
const LOW_ENERGY := 0.2
const PULSE_HZ := 1.0
## Holds the light at STEADY_ENERGY instead of pulsing, for players bothered by
## flashing. A settings screen can turn this into an option.
const STEADY := false
const STEADY_ENERGY := 0.9

## For a room too big for one normal alarm light.
@export var strength := 1.0

## Off while this peer's camera is outside the ship (ship_lighting.gd).
var shown := true


func _ready() -> void:
	add_to_group("alarm_lights")
	light_color = Color(1.0, 0.1, 0.05)
	visible = false


func _process(_delta: float) -> void:
	visible = shown and not LifeSupport.failed_systems(get_tree()).is_empty()
	if visible:
		light_energy = strength * energy_at(Time.get_ticks_msec() / 1000.0)


static func energy_at(seconds: float, steady := STEADY) -> float:
	if steady:
		return STEADY_ENERGY
	return lerpf(LOW_ENERGY, PEAK_ENERGY, 0.5 + 0.5 * sin(seconds * PULSE_HZ * TAU))
