class_name AirTank
extends Item
## A personal air tank. Wear it on your back (E with it in hand) and you
## breathe from it once the cabin air runs out. LifeSupport drains it on the
## host. The level is spawn-synced for late joiners and replicated
## continuously by the item's Synchronizer.

## Seconds of breathing in a full tank, before LifeSupport's time scale.
@export var capacity_s := 90.0

## Fraction left, 0 to 1. Host-owned.
var air := 1.0


func detail() -> String:
	return "air %d%%" % roundi(air * 100.0)


## Host only. Breathe `seconds` of air from the tank.
func host_drain(seconds: float) -> void:
	air = maxf(air - seconds / capacity_s, 0.0)


func saved_state() -> Dictionary:
	return {"air": air}


func host_restore(saved: Dictionary) -> void:
	if saved.get("air") is float:
		air = clampf(saved.air, 0.0, 1.0)


func is_empty() -> bool:
	return air <= 0.0
