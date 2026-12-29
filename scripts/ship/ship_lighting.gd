extends Node
## Dims the ship while any ship system is down: the room lights, the light strips
## and the ambient light. The red pulse on top is alarm_light.gd's, one in each
## room. Like it, this reads what each peer already knows about the ship's systems,
## so it needs no network state, and a late joiner's ship is dark from the start.
##
## A room light is any light in the "room_lights" group. The strips share one
## material (ShipKit.LAMP), so they dim together.
##
## It also turns off the lights this peer's camera can't see the effect of. Every
## light costs time wherever it reaches, even through walls and floors.

## How much of the normal light is left in an alarm.
const ALARM_ROOMS := 0.25
const ALARM_AMBIENT := 0.25
const ALARM_STRIPS := Color(0.34, 0.2, 0.17)
const FADE_S := 0.3

## Where the camera can be, to the middle of the walls. The first match counts.
## Anywhere else is outside the ship.
const PLACES := {
	"Bridge": AABB(Vector3(-5, -0.2, -14), Vector3(10, 7, 7)),
	"Corridor": AABB(Vector3(-1.5, -0.2, -7), Vector3(3, 3.45, 11)),
	"ArtilleryPort": AABB(Vector3(-7, -0.2, -7), Vector3(5.5, 3.45, 5)),
	"ArtilleryStarboard": AABB(Vector3(1.5, -0.2, -7), Vector3(5.5, 3.45, 5)),
	"Utility": AABB(Vector3(-7, -0.2, -2), Vector3(5.5, 3.45, 6)),
	"Cargo": AABB(Vector3(1.5, -0.2, -2), Vector3(5.5, 3.45, 6)),
	# Inside the engine room's box, so it comes first.
	"Electrical": AABB(Vector3(4, 3.25, 3.8), Vector3(3, 3.5, 2.66)),
	"EngineRoom": AABB(Vector3(-7, -0.2, 3.8), Vector3(14, 7, 8.4)),
	"Crew1": AABB(Vector3(-7, 3.25, -7), Vector3(5.5, 3.5, 5)),
	"Crew2": AABB(Vector3(-7, 3.25, -2), Vector3(5.5, 3.5, 5.8)),
	"Crew3": AABB(Vector3(1.5, 3.25, -7), Vector3(5.5, 3.5, 5)),
	"CrewDeck": AABB(Vector3(-1.5, 3.25, -7), Vector3(8.5, 3.5, 10.8)),
}
## The lights that don't show from each place, found by turning each one off and
## comparing pictures. Moving a light, doorway or wall means checking this again.
## Alarm lights cast no shadows, so they shine through walls and always stay on
## inside: turning them off by room makes the picture jump at the doorways.
const UNSEEN := {
	"Bridge": ["Electrical", "Crew2"],
	"Corridor": ["Electrical", "CrewHall", "Crew1", "Crew2", "Crew3"],
	"ArtilleryPort": ["Electrical", "CrewCommon", "CrewHall", "Crew1", "Crew2", "Crew3"],
	"ArtilleryStarboard": ["Electrical", "CrewCommon", "CrewHall", "Crew1", "Crew2", "Crew3"],
	"Utility": ["Ladder", "Electrical", "CrewCommon", "CrewHall", "Crew1", "Crew2", "Crew3"],
	"Cargo": ["Ladder", "Electrical", "Crew3"],
	"Electrical": ["Bridge", "Ladder", "ArtilleryPort", "ArtilleryStarboard", "Cargo", "CrewHall", "Crew1", "Crew3"],
	"EngineRoom": [],
	"Crew1": ["Corridor", "ArtilleryPort", "ArtilleryStarboard", "Utility", "Electrical", "Crew2"],
	"Crew2": ["Corridor", "ArtilleryPort", "ArtilleryStarboard", "Utility", "Electrical", "Crew1"],
	"Crew3": ["Corridor", "ArtilleryPort", "ArtilleryStarboard", "Utility", "Electrical", "Cargo"],
	"CrewDeck": ["ArtilleryPort", "ArtilleryStarboard", "Utility"],
}

## The room lights that stay on for a camera outside: they show through the bridge window.
const FROM_OUTSIDE: Array[String] = ["Bridge", "Ladder", "Corridor"]

@export var environment: WorldEnvironment

## 1 in normal light, 0 in an alarm.
var level := 1.0

var _alarm := false
var _energies := {}
var _ambient := 0.0
var _place := "unknown"
var _outside_lights: Array[Node] = []


func _ready() -> void:
	_ambient = environment.environment.ambient_light_energy
	for light: Light3D in get_tree().get_nodes_in_group("room_lights"):
		_energies[light] = light.light_energy
	_outside_lights = environment.get_parent().get_node("Exterior").find_children("*", "DirectionalLight3D", false)
	_apply()


func _exit_tree() -> void:
	# The strips' material outlives this ship.
	level = 1.0
	_apply()


func _process(delta: float) -> void:
	var alarm := not LifeSupport.failed_systems(get_tree()).is_empty()
	if alarm != _alarm:
		_alarm = alarm
		print("[lighting] %s" % ("dimmed for an alarm" if alarm else "back to normal"))
	var target := 0.0 if alarm else 1.0
	if level != target:
		level = move_toward(level, target, delta / FADE_S)
		_apply()
	var camera := get_viewport().get_camera_3d()
	if camera:
		_show_lights_for(place_of(camera.global_position))


## The place in PLACES that holds `point`, or "" outside the ship.
static func place_of(point: Vector3) -> String:
	for place: String in PLACES:
		if PLACES[place].has_point(point):
			return place
	return ""


func _show_lights_for(place: String) -> void:
	if place == _place:
		return
	_place = place
	# The room lights don't light the hull, and the sun doesn't light the rooms.
	for light: Light3D in _outside_lights:
		light.visible = place == ""
	for light: Light3D in _energies:
		var room := String(light.name).trim_prefix("Light")
		light.visible = room in FROM_OUTSIDE if place == "" else room not in UNSEEN[place]
	for light: Light3D in get_tree().get_nodes_in_group("alarm_lights"):
		light.shown = place != ""


func _apply() -> void:
	environment.environment.ambient_light_energy = _ambient * lerpf(ALARM_AMBIENT, 1.0, level)
	for light: Light3D in _energies:
		light.light_energy = _energies[light] * lerpf(ALARM_ROOMS, 1.0, level)
	var lamp: StandardMaterial3D = ShipKit.LAMP
	lamp.albedo_color = ALARM_STRIPS.lerp(Color.WHITE, level)
