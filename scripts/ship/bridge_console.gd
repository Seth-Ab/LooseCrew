extends StaticBody3D
## The base bridge console in the navigation room. It shows the alarm, which
## system failed and in which compartment, and the cabin air with the time left
## on it. Everything it shows is host-authoritative state that has been
## replicated (OxygenRecycler, LifeSupport), so every peer reads the same.
## Sensor upgrades (thermal, oxygen readers, cameras) come later.

const OK_COLOR := Color(0.45, 1.0, 0.6)
const WARN_COLOR := Color(1.0, 0.75, 0.2)
const ALARM_COLOR := Color(1.0, 0.25, 0.2)

var _lamp_material := StandardMaterial3D.new()

@onready var _screen: Label3D = $Screen
@onready var _lamp: MeshInstance3D = $AlarmLamp


func _ready() -> void:
	_lamp_material.emission_enabled = true
	_lamp.material_override = _lamp_material


func _process(_delta: float) -> void:
	var failed := LifeSupport.failed_systems(get_tree())
	var flash := fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5
	var lines := PackedStringArray(["SHIP STATUS", ""])
	if failed.is_empty():
		lines.append("ALL SYSTEMS NORMAL")
	for system: Node in failed:
		lines.append("ALARM: %s FAILED" % system.system_name.to_upper())
		lines.append("LOCATION: %s" % system.compartment.to_upper())
		lines.append("FAULT: %s" % system.fault.to_upper())
	lines.append("")
	var color := OK_COLOR
	var air := LifeSupport.find(get_tree())
	if air:
		var level := air.cabin_air_now()
		var line := "CABIN AIR %d%%" % floori(level * 100.0)
		if level <= 0.0:
			line += "  EMPTY: USE AIR TANKS"
		elif air.cabin_rate < 0.0:
			line += "  %s LEFT" % _clock(air.cabin_seconds_left())
		elif air.cabin_rate > 0.0:
			line += "  RECOVERING"
		lines.append(line)
		if level < 1.0:
			color = WARN_COLOR
	if not failed.is_empty():
		color = ALARM_COLOR if flash else Color(1.0, 0.9, 0.85)
	_screen.text = "\n".join(lines)
	_screen.modulate = color
	var lamp := OK_COLOR if failed.is_empty() else (ALARM_COLOR if flash else Color(0.3, 0.05, 0.05))
	_lamp_material.albedo_color = lamp
	_lamp_material.emission = lamp


static func _clock(seconds: float) -> String:
	var s := ceili(seconds)
	return "%d:%02d" % [floori(s / 60.0), s % 60]
