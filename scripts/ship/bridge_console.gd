extends StaticBody3D
## The base bridge console in the navigation room. It shows the alarm, which
## system failed and in which compartment, and the cabin air with the time left
## on it. With nothing failed it also shows the trip: where to, and the time left, or
## before leaving what the job on the clip costs on the crew's course (StarChart). Then
## the gas, how far it goes with what's running, and whether that's enough. Without a way on it says how to call a tow.
## Before a knock (RockKnocks) its first line counts down to it, in an alarm too, and
## with nothing failed the lamp flashes yellow.
## Everything it shows is host-authoritative state that has been replicated
## (OxygenRecycler, LifeSupport, ShipState, RockKnocks), so every peer reads the same.
## Sensor upgrades (thermal, oxygen readers, cameras) come later.
##
## It's the middle of the wraparound pilot's desk. The wings are DeskWing. The yoke and
## the flight computer have empty mounts here, under Desk.
##
## The screen is sunk into the desk so it doesn't hide the window. The text is
## as large as fits it, so one emergency reads bigger than two.

const OK_COLOR := Color(0.45, 1.0, 0.6)
const WARN_COLOR := Color(1.0, 0.75, 0.2)
const ALARM_COLOR := Color(1.0, 0.25, 0.2)
const ALARM_FLASH_COLOR := Color(1.0, 0.6, 0.53)
## The part of the screen the text may fill, in meters: the desk hides its foot.
const TEXT_AREA := Vector2(1.86, 0.62)

var _lamp_material := StandardMaterial3D.new()

@onready var _screen: Label3D = $Screen
@onready var _lamp: MeshInstance3D = $AlarmLamp


func _ready() -> void:
	_lamp_material.emission_enabled = true
	_lamp.material_override = _lamp_material
	_screen.font = CrewSuit.font(700)
	add_child(_desk())


func _process(_delta: float) -> void:
	var failed := LifeSupport.failed_systems(get_tree())
	var flash := fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5
	var knocks := RockKnocks.find(get_tree())
	var rocks := knocks != null and knocks.coming
	var lines := PackedStringArray(["ROCKS IN %s  SECURE LOOSE ITEMS" % _clock(knocks.seconds_left()) if rocks else "SHIP STATUS"])
	if failed.is_empty():
		lines.append("ALL SYSTEMS NORMAL")
		var trip := _trip()
		if trip != "":
			lines.append(trip)
		var gas := _gas()
		if gas != "":
			lines.append(gas)
	for system: Node in failed:
		lines.append("ALARM: %s FAILED" % system.system_name.to_upper())
		lines.append("LOCATION: %s" % system.compartment.to_upper())
		lines.append("FAULT: %s" % system.fault.to_upper())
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
	var ship := ShipState.find(get_tree())
	if ship and (ship.offers_tow() or ship.is_travelling() and (ship.speed <= 0.0 or not ship.will_reach())):
		color = WARN_COLOR
	if rocks:
		color = WARN_COLOR
	if not failed.is_empty():
		color = ALARM_COLOR if flash else ALARM_FLASH_COLOR
	_show("\n".join(lines))
	_screen.modulate = color
	var lamp := OK_COLOR if failed.is_empty() else (ALARM_COLOR if flash else Color(0.3, 0.05, 0.05))
	if rocks and failed.is_empty():
		lamp = WARN_COLOR if flash else Color(0.3, 0.2, 0.05)
	_lamp_material.albedo_color = lamp
	_lamp_material.emission = lamp


## Where the ship is on its way to, or what the job on the clip takes. "" without either.
func _trip() -> String:
	var ship := ShipState.find(get_tree())
	if ship == null:
		return ""
	if ship.phase == ShipState.Phase.PARKED:
		return _offer()
	var place := ship.contract().place_name().to_upper()
	if ship.phase == ShipState.Phase.ARRIVED:
		return "ARRIVED AT %s  DOCKING" % place
	if ship.phase == ShipState.Phase.DOCKED:
		return "DOCKED AT %s  HAND IN DOCKET FOR PAY" % place
	if ship.speed <= 0.0:
		return "TO %s  STOPPED: NO %s" % [place, "GAS" if ship.needs_tow() else "THRUST"]
	return "TO %s  %s LEFT" % [place, _clock(ship.seconds_left())]


## What flying the taken contract would take with what's running now.
func _offer() -> String:
	var board := ContractBoard.find(get_tree())
	var def := board.taken() if board else null
	if def == null:
		return ""
	var place := def.place_name().to_upper()
	var trip := board.check(def)
	match trip.reach:
		ContractBoard.Reach.HERE:
			return "ALREADY AT %s" % place
		ContractBoard.Reach.NO_THRUST:
			return "%s: NO THRUST" % place
		ContractBoard.Reach.TOO_FAR:
			return "%s: TOO FAR" % place
	if not StarChart.find(get_tree()).leads_to(def.place):
		return "%s: PLOT A COURSE" % place
	return "%s: %d GAS  %d MIN" % [place, ceili(trip.gas), roundi(trip.flying)]


## The gas aboard and how far it goes.
func _gas() -> String:
	var ship := ShipState.find(get_tree())
	var engines := EngineSystem.find(get_tree())
	if ship == null or engines == null:
		return ""
	var gas := "GAS %d" % floori(engines.state.fuel)
	if ship.offers_tow():
		return gas + "  HOLD LEVER FOR TOW"
	if engines.thrust() <= 0.0:
		return gas
	return gas + "  RANGE %.1f PC%s" % [engines.fuel_range(), "" if ship.will_reach() else "  WON'T REACH"]


func _show(text: String) -> void:
	if text == _screen.text:
		return
	_screen.text = text
	var size := _screen.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, _screen.font_size)
	_screen.pixel_size = minf(TEXT_AREA.x / size.x, TEXT_AREA.y / size.y)


## The desk and the screen's frame, in the console's own coordinates.
func _desk() -> Node3D:
	var kit := ShipKit.new()
	kit.block("teal", Vector3(2.4, 0.9, 0.62), ShipKit.at(0, 0.47, -0.06))
	kit.block("panel", Vector3(2.7, 0.12, 0.95), ShipKit.at(0, 0.98, -0.02))
	kit.block("bone", Vector3(0.5, 0.5, 0.06), ShipKit.at(-0.7, 0.5, 0.27))
	kit.mount("Flight computer", Vector2(0.76, 0.56), ShipKit.at(0.55, 0.5, 0.25))
	kit.mount("Yoke", Vector2(0.5, 0.3), ShipKit.at(-0.5, 1.04, 0.27, Vector3(-PI / 2.0, 0, 0)))
	kit.block("frame", Vector3(2.12, 0.86, 0.1), ShipKit.at(0, 1.3, -0.18, Vector3(-0.42, 0, 0)), 0.05)
	return kit.build("Desk")


static func _clock(seconds: float) -> String:
	var s := ceili(seconds)
	return "%d:%02d" % [floori(s / 60.0), s % 60]
