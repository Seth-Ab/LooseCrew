class_name EngineView
extends Node3D
## Shows the state of the ship's engines: the four thruster bays, the gas tank,
## the hoses, and the nozzles on the stern outside. It never decides anything.
## EngineSystem calls show_state() on every peer.
##
## A state is a Dictionary:
##     {"cells": 1 to 3, "fuel": gas left in all of them,
##      "bays": four of {"type": a key of EngineBay.KINDS or "" for an empty bay,
##                       "hose": plugged in, "on": the shut-off lever}}
## Any hose fits any port, so where each one goes is a list with, for each reel, the
## bay (from 0) its hose is plugged into, ON_REEL or IN_HAND.

## Gas in a full cell.
const CELL := 40.0
const BAYS := 4
const ON_REEL := -1
const IN_HAND := -2
const PRESETS := {
	"day-one": {"cells": 1, "fuel": 40.0, "bays": [
		{"type": "scrap", "hose": true, "on": true}, {"type": "", "hose": false, "on": false},
		{"type": "", "hose": false, "on": false}, {"type": "", "hose": false, "on": false}]},
	"fitted": {"cells": 3, "fuel": 120.0, "bays": [
		{"type": "heavy", "hose": true, "on": true}, {"type": "heavy", "hose": true, "on": true},
		{"type": "efficient", "hose": true, "on": true}, {"type": "efficient", "hose": true, "on": true}]},
}

var state := {}
var hoses: Array[int] = []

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


## Without `to_hoses`, each reel feeds the bay with its own number.
func show_state(to: Dictionary, to_hoses := hoses_in(to)) -> void:
	state = to.duplicate(true)
	hoses = to_hoses.duplicate()
	var level := clampf(state.fuel / (state.cells * CELL), 0.0, 1.0)
	for i in tanks.size():
		tanks[i].show_level(i < state.cells, level,
			"%d / %d" % [roundi(state.fuel), roundi(state.cells * CELL)] if i == 0 else "Cell %d" % (i + 1))
	for i in bays.size():
		var bay: Dictionary = state.bays[i]
		var running := is_running(state, i)
		bays[i].show_state(bay.type, bay.hose, bay.on, running)
		for nozzle: SternNozzle in get_tree().get_nodes_in_group("stern_nozzles"):
			if nozzle.bay == i + 1:
				nozzle.show_state(bay.type, running)
	var reels: Array[Dictionary] = []
	for bay in hoses:
		if bay < 0:
			reels.append({"in": false, "coiled": bay == ON_REEL})
		else:
			reels.append({"in": true, "to": rack.to_local(bays[bay].to_global(bays[bay].port)), "live": is_running(state, bay)})
	rack.show_hoses(reels)


static func hoses_in(in_state: Dictionary) -> Array[int]:
	var each: Array[int] = []
	for i in BAYS:
		each.append(i if in_state.bays[i].hose else ON_REEL)
	return each


## A thruster runs when it's fitted, its hose is in, its lever is on and there's gas.
static func is_running(in_state: Dictionary, bay: int) -> bool:
	var it: Dictionary = in_state.bays[bay]
	return it.type != "" and it.hose and it.on and in_state.fuel > 0.0
