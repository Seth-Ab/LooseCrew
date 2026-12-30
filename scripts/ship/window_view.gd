@tool
extends MeshInstance3D
## The view through the bridge window: one continuous picture across the Wheelhouse's
## five panes (wheelhouse.gd), so replacing the material changes the view everywhere.
##
## The panes stand at different angles and distances. So that the picture still looks
## flat, with straight paths across the frames, it's thrown onto them from EYE, between
## the pilots' heads: a point on the glass shows what's behind it, seen from there, on a
## flat picture at PICTURE_Z. UV2.x is how much nearer than the picture that point is,
## and UV the place on the picture times UV2.x, which the shader divides out again.
## The picture is in meters from MIDDLE, x to starboard and y down.
##
## The sky (window_view.gdshader) follows ShipState on each peer, and nothing is sent.
## While the ship moves, the stars spread slowly out from the middle, faster at a
## higher speed. They're still when it's parked, stopped or arrived. The planet is a
## place the ship is at: it leaves the window for the whole trip, a stop included.
##
## Comfort: MAX_FLOW caps how fast the stars go whatever the speed, so no star comes
## and goes in less than 5 s. Nothing moves sideways as a whole, which would look like
## the room turning.
##
## Another ship's window extends this with its own panes and eye (v2_window.gd).

const EYE := Vector3(0, 1.6, -11.2)
const PICTURE_Z := -13.775
const MIDDLE := Vector2(0, 1.9)
## The planet's middle and radius on the picture. For a trip it moves out from the
## picture's middle to PLANET_OUT times as far, where no pane shows it.
const PLANET := Vector2(1.24, 1.4)
const PLANET_RADIUS := 1.4
const PLANET_OUT := 1.75
## The flow is how many times a second a star goes all the way from far to near. It
## gets close to this at any great speed, --travel-scale's too.
const MAX_FLOW := 0.2
## Parsecs per second that give half of that. One scrap thruster makes 0.0167, and
## fitted-out engines up to 0.1, on the longest lane.
const HALF_FLOW_SPEED := 0.06
## Seconds from one flow to the next, and for the planet to leave or come back.
const EASE_S := 2.0
const PLANET_S := 4.0
## The shader's stars repeat after this much travel. As in window_view.gdshader.
const WRAP := 64.0

## What it was last given: ShipState's speed.
var speed := 0.0
## How fast the stars go now, and how far they've come.
var flow := 0.0
var travel := 0.0
## 0 with the planet in its place, 1 with it out of the window.
var planet_away := 0.0

## Where the picture looks flat from, how far away it is, and where its middle is.
var eye := EYE
var picture_z := PICTURE_Z
var middle := MIDDLE
var planet_out := PLANET_OUT

var _from_flow := 0.0
var _eased_s := EASE_S


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corners in _panes():
		tool.set_normal((corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized())
		# Godot's front faces go clockwise.
		corners.reverse()
		for corner in corners:
			var nearness := (corner.z - eye.z) / (picture_z - eye.z)
			tool.set_uv(picture_at(corner) * nearness)
			tool.set_uv2(Vector2(nearness, 0))
			tool.add_vertex(corner)
	tool.index()
	mesh = tool.commit()
	var sky := material_override as ShaderMaterial
	if sky:
		sky.set_shader_parameter("planet", PLANET)
		sky.set_shader_parameter("planet_radius", PLANET_RADIUS)
		sky.set_shader_parameter("planet_out", planet_out)


## Each pane's two triangles, counterclockwise as seen from the room.
func _panes() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for i in Wheelhouse.ACROSS.size() - 1:
		out.append(Wheelhouse.pane(i))
	return out


## The place on the picture that shows at a point on the glass.
func picture_at(point: Vector3) -> Vector2:
	var seen := eye + (point - eye) * ((picture_z - eye.z) / (point.z - eye.z))
	return Vector2(seen.x - middle.x, middle.y - seen.y)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var ship := ShipState.find(get_tree())
	if ship:
		show_trip(ship.speed, ship.is_travelling(), delta)


## Moves the picture on by delta seconds, for a ship going at to_speed.
func show_trip(to_speed: float, on_the_way: bool, delta: float) -> void:
	if to_speed != speed:
		speed = to_speed
		_from_flow = flow
		_eased_s = 0.0
	_eased_s = minf(_eased_s + delta, EASE_S)
	flow = lerpf(_from_flow, flow_for(speed), smoothstep(0.0, EASE_S, _eased_s))
	travel = fposmod(travel + flow * delta, WRAP)
	planet_away = move_toward(planet_away, 1.0 if on_the_way else 0.0, delta / PLANET_S)
	var sky := material_override as ShaderMaterial
	if sky:
		sky.set_shader_parameter("travel", travel)
		sky.set_shader_parameter("flow", flow)
		sky.set_shader_parameter("planet_away", smoothstep(0.0, 1.0, planet_away))


## The flow for a speed in parsecs per second: more for more, but never over MAX_FLOW.
static func flow_for(at_speed: float) -> float:
	return MAX_FLOW * at_speed / (at_speed + HALF_FLOW_SPEED)


## For logs, for example "speed 0.8333 flow 0.1931 travel 3.2075 planet 1.00".
func describe() -> String:
	return "speed %.4f flow %.4f travel %.4f planet %.2f" % [speed, flow, travel, planet_away]
