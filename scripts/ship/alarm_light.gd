extends OmniLight3D
## A red warning light that pulses while any ship system is down. One sits in
## each main room, so the crew notices trouble anywhere and heads for the
## bridge console to find out what and where.

const PEAK_ENERGY := 2.5
const PULSE_HZ := 1.0


func _ready() -> void:
	light_color = Color(1.0, 0.1, 0.05)
	visible = false


func _process(_delta: float) -> void:
	visible = not LifeSupport.failed_systems(get_tree()).is_empty()
	if visible:
		var t := Time.get_ticks_msec() / 1000.0 * PULSE_HZ
		light_energy = PEAK_ENERGY * (0.5 + 0.5 * sin(t * TAU))
