class_name EngineView
extends Node3D
## Shows the state of the ship's engines: the four thruster bays, the gas tank,
## the hoses, and the nozzles on the stern outside. It never decides anything.
## Whatever owns the engines calls show_state() on every peer. Until the fuel
## system exists (M3) that's nobody, so it shows the day-one state.
##
## A state is a Dictionary:
##     {"cells": 1 to 3, "fuel": gas left in all of them,
##      "bays": four of {"type": a key of EngineBay.KINDS or "" for an empty bay,
##                       "hose": plugged in, "on": the shut-off lever}}

## Gas in a full cell.
const CELL := 40.0
const PRESETS := {
	"day-one": {"cells": 1, "fuel": 40.0, "bays": [
		{"type": "scrap", "hose": true, "on": true}, {"type": "", "hose": false, "on": false},
		{"type": "", "hose": false, "on": false}, {"type": "", "hose": false, "on": false}]},
	"fitted": {"cells": 3, "fuel": 120.0, "bays": [
		{"type": "heavy", "hose": true, "on": true}, {"type": "heavy", "hose": true, "on": true},
		{"type": "efficient", "hose": true, "on": true}, {"type": "efficient", "hose": true, "on": true}]},
}

var state := {}

@onready var bays: Array[EngineBay] = [$Bay1, $Bay2, $Bay3, $Bay4]
@onready var tanks: Array[GasTank] = [$Tank1, $Tank2, $Tank3]
@onready var rack: HoseRack = $HoseRack


func _ready() -> void:
	add_to_group("engine_view")
	show_preset("day-one")


func show_preset(preset: String) -> void:
	if not PRESETS.has(preset):
		push_warning("Unknown engine preset '%s'. Known: %s" % [preset, ", ".join(PRESETS.keys())])
		return
	show_state(PRESETS[preset])


func show_state(to: Dictionary) -> void:
	state = to.duplicate(true)
	var level := clampf(state.fuel / (state.cells * CELL), 0.0, 1.0)
	for i in tanks.size():
		tanks[i].show_level(i < state.cells, level,
			"%d / %d" % [roundi(state.fuel), roundi(state.cells * CELL)] if i == 0 else "Cell %d" % (i + 1))
	var hoses: Array[Dictionary] = []
	for i in bays.size():
		var bay: Dictionary = state.bays[i]
		var running := is_running(state, i)
		bays[i].show_state(bay.type, bay.hose, bay.on, running)
		hoses.append({"to": rack.to_local(bays[i].to_global(bays[i].port)), "in": bay.hose, "live": running})
		for nozzle: SternNozzle in get_tree().get_nodes_in_group("stern_nozzles"):
			if nozzle.bay == i + 1:
				nozzle.show_state(bay.type, running)
	rack.show_hoses(hoses)


## A thruster runs when it's fitted, its hose is in, its lever is on and there's gas.
static func is_running(in_state: Dictionary, bay: int) -> bool:
	var it: Dictionary = in_state.bays[bay]
	return it.type != "" and it.hose and it.on and in_state.fuel > 0.0
