extends DeskWing
## A wing of the Jerry-Rig v2's desk: DeskWing with a worn look over the same solid shapes.
## Its old look and empty mounts are hidden, and the star chart's frame with them.


func _ready() -> void:
	super()
	var old := get_node("Desk") as MeshInstance3D
	old.mesh = null
	for mount: Node3D in old.get_children():
		mount.visible = false
	var kit := WornKit.new(232 + side)
	kit.handles = false
	kit.tidy()
	_body(kit)
	if side < 0:
		_chart_case(kit)
	else:
		_dead_screen(kit, 0.33, 0.62, "SIGNAL SCOPE")
		_dead_screen(kit, -0.33, 0.5, "BURN GAUGE")
	var key := ShipKit.at(_x(-0.72), TOP, 0.21, Vector3(-PI / 2.0, 0, 0))
	kit.plate("gun", Vector2(0.24, 0.25), key, 0.008)
	kit.bolts(key * ShipKit.at(0, 0, 0.008), Vector2(0.24, 0.25), 0.025, 0.01)
	kit.turned("iron", [Vector2(0.035, 0), Vector2(0.035, 0.014), Vector2(0, 0.014)], key * ShipKit.at(0, 0.03, 0.008), 0.42, 0.45, 16)
	kit.plate("soot", Vector2(0.01, 0.04), key * ShipKit.at(0, 0.03, 0.022), 0.002, 0.8)
	kit.sticker(Vector2(0.18, 0.045), key * ShipKit.at(0, -0.07, 0.009), "paper", "LAUNCH KEY")
	add_child(kit.build("Worn"))


func _body(kit: WornKit) -> void:
	var flat := Vector3(-PI / 2.0, 0, 0)
	kit.block("gun", Vector3(1.56, 0.1, 0.48), ShipKit.at(0, 0.05, -0.09))
	kit.block("oxide", Vector3(1.66, 0.82, 0.55), ShipKit.at(0, 0.5, -0.075))
	for x: float in [-0.81, 0.0, 0.81]:
		kit.block("gun", Vector3(0.06, 0.84, 0.05), ShipKit.at(x, 0.5, 0.2))
	kit.hatch("oxide", "umber", Vector2(0.7, 0.6), ShipKit.at(-0.41, 0.49, 0.2))
	kit.vent("alloy", Vector2(0.7, 0.6), ShipKit.at(0.41, 0.49, 0.2))
	kit.hazard(Vector2(1.56, 0.045), ShipKit.at(0, 0.075, 0.152))
	for x: float in [-0.41, 0.41]:  # Its back.
		kit.vent("umber", Vector2(0.7, 0.6), ShipKit.at(x, 0.49, -0.352, Vector3(0, PI, 0)))
	kit.block("gun", Vector3(SIZE.x - 0.02, 0.04, SIZE.y - 0.02), ShipKit.at(0, TOP - 0.07, 0))
	kit.block("alloy", Vector3(SIZE.x, 0.052, SIZE.y), ShipKit.at(0, TOP - 0.026, 0))
	kit.tube("pad", 0.022, [Vector3(-0.86, TOP - 0.03, SIZE.y / 2.0 - 0.006), Vector3(0.86, TOP - 0.03, SIZE.y / 2.0 - 0.006)], Transform3D.IDENTITY, false, 0.6, 0.0, 8)
	for along: float in [-0.7, 0.42]:  # What holds the grab rail.
		kit.block("iron", Vector3(0.05, 0.04, 0.12), ShipKit.at(_x(along), 0.945, SIZE.y / 2.0 + 0.03), 0.42, 0.45)
	# The corner filled in behind, as DeskWing has it.
	const HEIGHT := 0.98
	var outline: Array[Vector2] = []
	for corner in CORNER:
		outline.append(Vector2(_x(corner.x), -corner.y))
	var area := 0.0
	for i in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()])
	if area < 0.0:
		outline.reverse()
	kit.prism("umber", outline, HEIGHT - 0.004, ShipKit.at(0, HEIGHT / 2.0 - 0.002, 0, flat))


## A thick case round a screen whose face is at `face`, `size` of glass showing.
func _case(kit: WornKit, face: Transform3D, size: Vector2, hole: Vector2) -> void:
	var outer := size + Vector2.ONE * 0.085
	kit.prism("cream", WornKit.octagon(outer, 0.045), 0.052, face * ShipKit.at(0, 0, 0.02), WornKit.octagon(hole, 0.02))
	kit.prism("shell", WornKit.octagon(outer - Vector2.ONE * 0.012, 0.045), 0.094, face * ShipKit.at(0, 0, -0.053))
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.bolt(face * ShipKit.at(x * (outer.x / 2.0 - 0.03), y * (outer.y / 2.0 - 0.022), 0.046), 0.009, 0.006)


func _chart_case(kit: WornKit) -> void:
	(get_node("StarChart/Frame") as Node3D).visible = false
	var face := screen_face(0.0)
	_case(kit, face, StarChart.GLASS, StarChart.GLASS - Vector2.ONE * 0.012)
	# Under the wheels and buttons.
	var strip := ShipKit.at(0.16, TOP, 0.21, Vector3(-PI / 2.0, 0, 0))
	kit.plate("gun", Vector2(1.3, 0.2), strip, 0.006)
	kit.bolts(strip * ShipKit.at(0, 0, 0.006), Vector2(1.3, 0.2), 0.02, 0.009)


## A screen that's not wired up: dark glass, a label on it and two screws.
func _dead_screen(kit: WornKit, along: float, width: float, title: String) -> void:
	var face := screen_face(_x(along))
	var glass := Vector2(width - 0.03, SCREEN_HEIGHT - 0.05)
	_case(kit, face, glass, glass - Vector2.ONE * 0.03)
	kit.plate("rubber", glass - Vector2.ONE * 0.01, face * ShipKit.at(0, 0, -0.006), 0.022, 0.25)
	kit.sticker(Vector2(minf(0.3, width * 0.6), 0.065), face * ShipKit.at(0, 0, 0.017, Vector3(0, 0, -0.03)), "paper", title)
