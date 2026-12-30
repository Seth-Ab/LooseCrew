class_name StarChart
extends Node3D
## The star chart on the port wing of the pilot's desk, where the crew plots a course by
## hand, one leg at a time. The map floats over the glass (ChartProjection), and the glass
## has the words (ChartScreen). Three number wheels set a heading, and a line on the map
## swings with them, from where the course has got to. When it meets a place, Add puts
## that leg on the course. Undo takes the last one off, and a dial zooms. The headings are
## in the code book (CodeBook), and nowhere on the chart.
##
## `course` is what the flight lever flies (ShipState). It starts at the place the ship is
## at, and it's kept when a trip ends back where it began, after a tow. Anywhere else a new
## one starts.
##
## Authority: the host owns `course`, and sends it as a reliable RPC on every change and to
## a peer when it connects. It works a press of Add out from its own wheels. The controls
## (HandControl) look after their own values. Everything else comes from what ShipState and
## EngineSystem replicate, and each peer draws its own screen and map, only when something
## on them changes. While any ship system is down that's the alarm, and the course
## can't be changed.

## The course changed, on every peer.
signal changed

## How far off the line may be, in degrees, to meet a place.
const TOLERANCE := 2.0
## The glass, in meters. Its middle bulges out this much.
const GLASS := Vector2(0.95, 0.42)
const BULGE := 0.02
## The ship's place on the way, in parsecs, is drawn in steps of this.
const DRAWN_STEP := 0.05

## Replicated from the host: the places along it, from where the ship is.
var course := PackedStringArray([ShipState.MAP.start])

var _shown := {}

@onready var screen: ChartScreen = $ScreenView/Screen
@onready var projection: ChartProjection = $Projection
@onready var _view: SubViewport = $ScreenView
@onready var _glass: MeshInstance3D = $Glass
## From the hundreds to the ones.
@onready var wheels: Array[NumberWheel] = [$HeadingHundreds, $HeadingTens, $HeadingOnes]
@onready var _add: ChartButton = $AddLeg
@onready var _undo: ChartButton = $UndoLeg
@onready var _zoom: HandDial = $ChartZoom


## Before anything is ready, because the flight lever looks for it then.
func _enter_tree() -> void:
	add_to_group("star_chart")


func _ready() -> void:
	_view.size = Vector2i(ChartScreen.SIZE)
	var face := DeskWing.screen_face(0.0)
	var kit := ShipKit.new()
	kit.block("dark", Vector3(GLASS.x + 0.05, GLASS.y + 0.05, 0.02), face * ShipKit.at(0, 0, 0.005), 0.01)
	add_child(kit.build("Frame"))
	_glass.transform = face * ShipKit.at(0, 0, 0.016)
	_glass.mesh = TubeScreen.make_glass(GLASS, BULGE)
	(_glass.material_override as ShaderMaterial).set_shader_parameter("screen", _view.get_texture())
	_add.changed.connect(_on_pressed.bind(_add))
	_undo.changed.connect(_on_pressed.bind(_undo))
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(func(_reason: String) -> void: _set_course([ShipState.MAP.start]))
	var ship := ShipState.find(get_tree())
	if ship:  # Not in a scene with only the console.
		ship.changed.connect(_on_ship_changed)


static func find(tree: SceneTree) -> StarChart:
	return tree.get_first_node_in_group("star_chart") as StarChart


## For logs, for example "berth>lantern heading 197".
func describe() -> String:
	return "%s heading %03d" % [">".join(course), heading()]


# --- Headings ----------------------------------------------------------------------

## The heading from one place to another in whole degrees: 0 is up on the chart, 90 to
## the right.
static func heading_to(from: String, to: String) -> int:
	var way := TubeScreen.spot_of(to) - TubeScreen.spot_of(from)
	return posmod(roundi(rad_to_deg(atan2(way.x, -way.y))), 360)


## The places a lane goes to from here.
static func next_places(from: String) -> Array[String]:
	return ShipState.MAP.places().filter(func(id: String) -> bool: return not ShipState.MAP.lane(from, id).is_empty())


## What the wheels are set to. Past 359 it goes round again.
func heading() -> int:
	return (wheels[0].value * 100 + wheels[1].value * 10 + wheels[2].value) % 360


## Where the next leg starts, and which page the code book is open at.
func next_from() -> String:
	return course[-1]


## What the line meets: {"place": id, "why": ""}, or no place ("") and why Add won't do.
func target() -> Dictionary:
	var from := next_from()
	var why := "no place on this heading"
	for id in ShipState.MAP.places():
		if id == from or absf(wrapf(heading() - heading_to(from, id), -180.0, 180.0)) > TOLERANCE:
			continue
		if ShipState.MAP.lane(from, id).is_empty():
			why = "no lane to %s" % ShipState.MAP.place_name(id)
		elif id in course:
			why = "%s is on the course already" % ShipState.MAP.place_name(id)
		else:
			return {"place": id, "why": ""}
	return {"place": "", "why": why}


# --- The course, on every peer -------------------------------------------------------

## Whether there's a course and it ends at this place.
func leads_to(place: String) -> bool:
	return course.size() > 1 and course[-1] == place


## Why Add won't put a leg on the course now, or "".
func add_problem() -> String:
	var locked := _locked()
	return locked if locked != "" else target().why


## Why Undo won't take the last leg off now, or "".
func undo_problem() -> String:
	var locked := _locked()
	return locked if locked != "" else "" if course.size() > 1 else "no course yet"


func _locked() -> String:
	if not LifeSupport.failed_systems(get_tree()).is_empty():
		return "not during an alarm"
	return "the course is locked until the ship arrives" if ShipState.find(get_tree()).is_travelling() else ""


# --- Host --------------------------------------------------------------------------

## A button counts its presses, so this comes once for each. On the host only that counts.
func _on_pressed(button: ChartButton) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	if button == _undo:
		if undo_problem() == "":
			_send(course.slice(0, -1))
	elif add_problem() == "":
		host_add(target().place)


## Host only. Puts a leg to this place on the course. False if there's no lane there, if
## the course has been there already, or during a trip.
func host_add(place: String) -> bool:
	if not multiplayer.is_server() or not Network.is_in_session() or ShipState.find(get_tree()).is_travelling() \
			or place in course or ShipState.MAP.lane(next_from(), place).is_empty():
		return false
	_send(course + PackedStringArray([place]))
	return true


## What a save keeps of this. host_restore() takes it back.
func saved_state() -> Dictionary:
	return {"course": Array(course)}


## Host only, after ShipState's own. Plots what saved_state() gave again, as far as it goes.
func host_restore(saved: Dictionary) -> void:
	var to: Variant = saved.get("course")
	if to is Array and to and to[0] is String and to[0] == next_from():
		for place: Variant in to.slice(1):
			if not place is String or not host_add(place):
				return


## A course starts where the ship is.
func _on_ship_changed() -> void:
	var ship := ShipState.find(get_tree())
	if multiplayer.is_server() and Network.is_in_session() and not ship.is_travelling() and course[0] != ship.place:
		_send(PackedStringArray([ship.place]))


func _send(to: PackedStringArray) -> void:
	_apply_course.rpc(to)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_course.rpc_id(peer_id, course)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_course(to: PackedStringArray) -> void:
	_set_course(to)
	print("[chart] course %s" % ">".join(course))


func _set_course(to: PackedStringArray) -> void:
	course = to
	changed.emit()


func _process(_delta: float) -> void:
	var now := _what_to_show()
	if now != _shown:
		_shown = now
		screen.show_state(now)
		projection.show_state(now)
		get_tree().call_group(ChartProjection.COPIES, &"show_state", now)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## What ChartScreen and ChartProjection draw, from what this peer knows. In whole numbers, so it isn't drawn
## again every frame while they change on the way.
func _what_to_show() -> Dictionary:
	var ship := ShipState.find(get_tree())
	var engines := EngineSystem.find(get_tree())
	if ship == null or engines == null:
		return {}
	var map := ShipState.MAP
	var going := ship.is_travelling()
	var route := ship.route if going else course
	var covered := ship.covered_now() if going else 0.0
	var ahead := map.left(route, covered)
	var lanes := map.legs(route)
	var runs := engines.thrust() > 0.0
	var legs: Array[Dictionary] = []
	for i in lanes.size():
		legs.append({"to": route[i + 1], "rocks": lanes[i].rocks, "fuel": map.has_fuel(route[i + 1]),
			"done": ahead[i] <= 0.0, "parsecs": ceili(ahead[i]), "gas": ceili(engines.trip_gas(ahead[i])) if runs else -1,
			"minutes": roundi(engines.leg_minutes(lanes[i].parsecs) * ahead[i] / lanes[i].parsecs) if runs else -1})
	var left := map.parsecs(route) - covered
	var plan := map.plan(route, engines.fuel_range(), engines.full_range(), covered)
	var job := ContractBoard.find(get_tree()).taken()
	var meets := target()
	return {
		"alarms": LifeSupport.failed_systems(get_tree()).map(func(system: Node) -> Array:
			return [system.system_name, system.compartment, system.fault]),
		"travelling": going,
		"route": route,
		"covered": snappedf(covered, DRAWN_STEP),
		"legs": legs,
		"total": {"parsecs": ceili(left), "gas": ceili(engines.trip_gas(left)) if runs else -1,
			"minutes": roundi(engines.trip_minutes(route, covered)) if runs else -1},
		"runs": runs,
		"reached": plan.reached,
		"stops": plan.stops.size(),
		"fuel": floori(engines.state.fuel),
		"heading": heading(),
		"meets": meets.place,
		"why": meets.why,
		"job": job.place if job else "",
		"zoom": _zoom.value,
	}
