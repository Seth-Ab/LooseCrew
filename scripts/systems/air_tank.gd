class_name AirTank
extends Item
## A personal air tank. Wear it on your back (E with it in hand) and you
## breathe from it once the cabin air runs out. LifeSupport drains it on the
## host, and the air store's filling station (FillValve) fills it up again.
## The level is spawn-synced for late joiners and replicated continuously by
## the item's Synchronizer.

## Seconds of breathing in a full tank, before LifeSupport's time scale.
@export var capacity_s := 90.0

## Fraction left, 0 to 1. Host-owned.
var air := 1.0

var _needle: MeshInstance3D
var _shown_air := -1


func dress() -> void:
	_needle = TankLooks.air_tank(self)
	TankLooks.show_air(_needle, air)


## The gauge follows `air`, which every peer has. It moves a percent at a time, so a tank
## that isn't used isn't touched.
func _update_visuals() -> void:
	super()
	var percent := roundi(air * 100.0)
	if percent != _shown_air:
		_shown_air = percent
		TankLooks.show_air(_needle, percent / 100.0)


func detail() -> String:
	return "air %d%%" % roundi(air * 100.0)


## Host only. Breathe `seconds` of air from the tank.
func host_drain(seconds: float) -> void:
	air = maxf(air - seconds / capacity_s, 0.0)


## Host only. Put `seconds` of air in, up to a full tank. The air store's filling valve does
## (FillValve).
func host_fill(seconds: float) -> void:
	air = minf(air + seconds / capacity_s, 1.0)


func saved_state() -> Dictionary:
	return {"air": air}


func host_restore(saved: Dictionary) -> void:
	if saved.get("air") is float:
		air = clampf(saved.air, 0.0, 1.0)


func is_empty() -> bool:
	return air <= 0.0
