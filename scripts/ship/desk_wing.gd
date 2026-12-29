class_name DeskWing
extends StaticBody3D
## One wing of the wraparound pilot's desk: the chart's to port, the signal's and the
## burn's to starboard. bridge_console.tscn has both. The node stands on the floor in
## the middle of the wing, turned so that its +Z faces whoever works at it.
##
## The port wing has the star chart and its controls (StarChart), a child of it in that
## scene. The rest has empty mounts, children of Desk named after the part
## (MountSignalScope), which make way with fit() once it's built. The screens'
## mounts lean back on a housing that stays low enough to leave the window's middle
## pane clear.
##
## The grab rails along the front edges are DeskRailPort and DeskRailStarboard, under
## Rails in jerry_rig.tscn.

const SIZE := Vector2(1.8, 0.8)
## A little below the middle of the desk, which overlaps the wing's inner end.
const TOP := 1.0
## How far the screens lean back, and how tall their mounts are.
const LEAN := 0.6
const SCREEN_HEIGHT := 0.42
## The housing round a screen's mount, and how deep it is.
const HOUSING_EDGE := 0.04
const HOUSING_DEPTH := 0.1
## The back corner between the wing and the middle of the desk, in the port wing's own
## coordinates (x and z). It's filled in, so nothing that drifts loose gets stuck there.
const CORNER: Array[Vector2] = [Vector2(0.86, -0.34), Vector2(0.9, 0.33), Vector2(1.24, -0.07), Vector2(0.9, -0.4)]

## -1 to port and 1 to starboard, which is its mirror image.
@export_range(-1, 1, 2) var side := -1


func _ready() -> void:
	var kit := ShipKit.new()
	kit.block("teal", Vector3(1.66, 0.88, 0.56), ShipKit.at(0, 0.46, -0.07))
	kit.block("bone", Vector3(SIZE.x, 0.09, SIZE.y), ShipKit.at(0, TOP - 0.045, 0))
	_solid(Vector3(SIZE.x, TOP, SIZE.y), ShipKit.at(0, TOP / 2.0, 0))
	_corner(kit)
	if side < 0:
		_screen(kit, "Star chart", 0.0, 0.95)
		_control(kit, "Heading wheels", -0.2, 0.62)
	else:
		_screen(kit, "Signal scope", 0.33, 0.62)
		_screen(kit, "Burn gauge", -0.33, 0.5)
	_control(kit, "Launch key", -0.72, 0.28)
	# What holds the grab rail.
	for along: float in [-0.7, 0.42]:
		kit.block("steel", Vector3(0.05, 0.04, 0.12), ShipKit.at(_x(along), 0.945, SIZE.y / 2.0 + 0.03), 0.01)
	var desk := kit.build("Desk")
	add_child(desk)
	if has_node("StarChart"):
		for part: String in ["MountStarChart", "MountHeadingWheels"]:
			(desk.get_node(part) as ShipKit.Mount).fit()


## Distances along the wing count from its middle, toward the middle of the desk.
func _x(along: float) -> float:
	return -side * along


## Where a screen's face is: its middle, with +Z out of it. `x` is the wing's own.
static func screen_face(x: float) -> Transform3D:
	var up := SCREEN_HEIGHT / 2.0 + HOUSING_EDGE
	return ShipKit.at(x, TOP + up * cos(LEAN), 0.02 - up * sin(LEAN), Vector3(-LEAN, 0, 0))


## An empty mount for a screen, leaning back on its housing.
func _screen(kit: ShipKit, part: String, along: float, width: float) -> void:
	var up := SCREEN_HEIGHT / 2.0 + HOUSING_EDGE
	var face := screen_face(_x(along))
	var size := Vector3(width + HOUSING_EDGE * 2.0, up * 2.0, HOUSING_DEPTH)
	var housing := face * ShipKit.at(0, 0, -HOUSING_DEPTH / 2.0)
	kit.block("bone", size, housing)
	_solid(size, housing)
	kit.mount(part, Vector2(width, SCREEN_HEIGHT), face)


## An empty mount for something worked by hand, flat on the desk near its front edge.
func _control(kit: ShipKit, part: String, along: float, width: float) -> void:
	kit.mount(part, Vector2(width, 0.28), ShipKit.at(_x(along), TOP, 0.21, Vector3(-PI / 2.0, 0, 0)))


func _corner(kit: ShipKit) -> void:
	const HEIGHT := 0.98
	var outline := PackedVector2Array()
	var points := PackedVector3Array()
	for corner in CORNER:
		outline.append(Vector2(_x(corner.x), -corner.y))
		for y: float in [0.0, HEIGHT]:
			points.append(Vector3(_x(corner.x), y, corner.y))
	kit.shape("teal", ShipKit._make_prism(outline, HEIGHT, 0.014), ShipKit.at(0, HEIGHT / 2.0, 0, Vector3(-PI / 2.0, 0, 0)))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	_collide(shape, Transform3D.IDENTITY)


func _solid(size: Vector3, place: Transform3D) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_collide(box, place)


func _collide(with: Shape3D, place: Transform3D) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = with
	shape.transform = place
	add_child(shape)
