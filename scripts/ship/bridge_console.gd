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
## The screen is sunk into the desk so it doesn't hide the window. ConsoleScreen draws it on
## the same kind of glass as the contract terminal's and the star chart's, only when
## something on it changes. The lamp beside it flashes, the screen doesn't.

const OK_COLOR := Color(0.45, 1.0, 0.6)
const WARN_COLOR := Color(1.0, 0.75, 0.2)
const ALARM_COLOR := Color(1.0, 0.25, 0.2)
## The glass, in meters. Its middle bulges out this much.
const GLASS := Vector2(1.96, 0.75)
const BULGE := 0.04

var _lamp_material := StandardMaterial3D.new()
var _shown := {}

@onready var screen: ConsoleScreen = $ScreenView/Screen
@onready var glass: MeshInstance3D = $Glass
@onready var _view: SubViewport = $ScreenView
@onready var _lamp: MeshInstance3D = $AlarmLamp


func _ready() -> void:
	_lamp_material.emission_enabled = true
	_lamp.material_override = _lamp_material
	_view.size = Vector2i(ConsoleScreen.SIZE)
	glass.mesh = TubeScreen.make_glass(GLASS, BULGE)
	(glass.material_override as ShaderMaterial).set_shader_parameter("screen", _view.get_texture())
	add_child(_desk())


func _process(_delta: float) -> void:
	var now := _what_to_show()
	if now != _shown:
		_shown = now
		screen.show_state(now)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var flash := fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5
	var lamp := OK_COLOR
	if now.alarms:
		lamp = ALARM_COLOR if flash else Color(0.3, 0.05, 0.05)
	elif now.rocks:
		lamp = WARN_COLOR if flash else Color(0.3, 0.2, 0.05)
	_lamp_material.albedo_color = lamp
	_lamp_material.emission = lamp


## What ConsoleScreen draws, from what this peer knows.
func _what_to_show() -> Dictionary:
	var failed := LifeSupport.failed_systems(get_tree())
	var knocks := RockKnocks.find(get_tree())
	var rocks := knocks != null and knocks.coming
	var rows: Array[Array] = []
	if failed.is_empty():
		rows.append(["", "All systems normal", ""])
		rows.append_array(_trip())
		rows.append_array(_gas())
	var warning := rocks
	var air := LifeSupport.find(get_tree())
	if air:
		var level := air.cabin_air_now()
		var note := ""
		if level <= 0.0:
			note = "Empty: use air tanks"
		elif air.cabin_rate < 0.0:
			note = "%s left" % _clock(air.cabin_seconds_left())
		elif air.cabin_rate > 0.0:
			note = "Recovering"
		rows.append(["Cabin air", "%d%%" % floori(level * 100.0), note])
		warning = warning or level < 1.0
	var ship := ShipState.find(get_tree())
	if ship and (ship.offers_tow() or ship.is_travelling() and (ship.speed <= 0.0 or not ship.will_reach())):
		warning = true
	return {
		"rocks": ["Rocks in %s" % _clock(knocks.seconds_left()), "Secure loose items"] if rocks else [],
		"alarms": failed.map(func(system: Node) -> Array:
			return [system.system_name, system.compartment, system.fault]),
		"warning": warning,
		"rows": rows,
	}


## Where the ship is on its way to, or what the job on the clip takes. No rows without either.
func _trip() -> Array[Array]:
	var ship := ShipState.find(get_tree())
	if ship == null:
		return []
	if ship.phase == ShipState.Phase.PARKED:
		return _offer()
	var place := ship.contract().place_name()
	if ship.phase == ShipState.Phase.ARRIVED:
		return [["Arrived at", place, "Docking"]]
	if ship.phase == ShipState.Phase.DOCKED:
		return [["Docked at", place, ""], ["", "Hand in docket for pay", ""]]
	if ship.speed <= 0.0:
		return [["To", place, "Stopped: no %s" % ("gas" if ship.needs_tow() else "thrust")]]
	return [["To", place, "%s left" % _clock(ship.seconds_left())]]


## What flying the taken contract would take with what's running now.
func _offer() -> Array[Array]:
	var board := ContractBoard.find(get_tree())
	var def := board.taken() if board else null
	if def == null:
		return []
	var place := def.place_name()
	var trip := board.check(def)
	match trip.reach:
		ContractBoard.Reach.HERE:
			return [["Already at", place, ""]]
		ContractBoard.Reach.NO_THRUST:
			return [["Job to", place, "No thrust"]]
		ContractBoard.Reach.TOO_FAR:
			return [["Job to", place, "Too far"]]
	if not StarChart.find(get_tree()).leads_to(def.place):
		return [["Job to", place, "Plot a course"]]
	return [["Job to", place, "%d gas, %d min" % [ceili(trip.gas), roundi(trip.flying)]]]


## The gas aboard and how far it goes.
func _gas() -> Array[Array]:
	var ship := ShipState.find(get_tree())
	var engines := EngineSystem.find(get_tree())
	if ship == null or engines == null:
		return []
	var gas := "%d" % floori(engines.state.fuel)
	if ship.offers_tow():
		return [["Gas", gas, "Hold lever for tow"]]
	if engines.thrust() <= 0.0:
		return [["Gas", gas, ""]]
	return [["Gas", "%s, range %.1f pc" % [gas, engines.fuel_range()], "" if ship.will_reach() else "Won't reach"]]


## The desk and the screen's frame, in the console's own coordinates.
func _desk() -> Node3D:
	var kit := ShipKit.new()
	kit.block("teal", Vector3(2.4, 0.9, 0.62), ShipKit.at(0, 0.47, -0.06))
	kit.block("panel", Vector3(2.7, 0.12, 0.95), ShipKit.at(0, 0.98, -0.02))
	kit.block("bone", Vector3(0.5, 0.5, 0.06), ShipKit.at(-0.7, 0.5, 0.27))
	kit.mount("Flight computer", Vector2(0.76, 0.56), ShipKit.at(0.55, 0.5, 0.25))
	kit.mount("Yoke", Vector2(0.5, 0.3), ShipKit.at(-0.5, 1.04, 0.27, Vector3(-PI / 2.0, 0, 0)))
	kit.block("frame", Vector3(2.12, 0.86, 0.1), ShipKit.at(0, 1.3, -0.18, Vector3(-0.42, 0, 0)), 0.05)
	kit.block("dark", Vector3(GLASS.x, GLASS.y, 0.012), ShipKit.at(0, 1.32, -0.125, Vector3(-0.42, 0, 0)), 0.004)
	return kit.build("Desk")


static func _clock(seconds: float) -> String:
	var s := ceili(seconds)
	return "%d:%02d" % [floori(s / 60.0), s % 60]
