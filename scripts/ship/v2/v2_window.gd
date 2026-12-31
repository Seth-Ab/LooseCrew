@tool
extends "res://scripts/ship/window_view.gd"
## The glass of the Jerry-Rig v2's bridge nose, on the panes V2Room builds from the layout.
## It's clear: the sky behind it is the ship's one sky (v2_sky.gd). It keeps window_view.gd's
## account of the trip for the log, so that it says what the sky does. The bars between the
## panes are part of the hull's frame (v2_hull.gd).

const GLASS := preload("res://scripts/ship/v2/v2_glass.gdshader")
## From the glass into the room, and where that is.
const OFF_GLASS := 0.012
const INSIDE := Vector3(0, 4.7, -23.0)


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pane in _panes():
		_glaze(tool, pane)
	tool.generate_normals()
	mesh = tool.commit()
	var glass := ShaderMaterial.new()
	glass.shader = GLASS
	material_override = glass
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One pane, as a list of its triangles, split round its middle so that the shader knows how
## near its rim a place is: the rim is every side that only one of the triangles has.
static func _glaze(tool: SurfaceTool, pane: PackedVector3Array) -> void:
	var sides := {}
	var middle := Vector3.ZERO
	var corners := {}
	for i in range(0, pane.size(), 3):
		for k in 3:
			var a := pane[i + k]
			var b := pane[i + (k + 1) % 3]
			var key := [a.snappedf(0.001), b.snappedf(0.001)]
			corners[key[0]] = a
			if sides.has([key[1], key[0]]):
				sides.erase([key[1], key[0]])
			else:
				sides[key] = [a, b]
	for corner: Vector3 in corners.values():
		middle += corner / corners.size()
	# A lone triangle is a facet of something bigger, with no rim of its own.
	var rim := 1.0 if pane.size() > 3 else 0.0
	for side: Array in sides.values():
		for point: Array in [[middle, 0.0], [side[0], rim], [side[1], rim]]:
			tool.set_uv(Vector2(point[1], 0))
			tool.add_vertex(point[0])


func _panes() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for pane: Array in V2Room.nose_panes():
		var corners: PackedVector3Array = pane[0]
		var into: Vector3 = pane[1]
		var turned := (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(into) < 0.0
		var shown := PackedVector3Array()
		for i in range(1, corners.size() - 1):
			var next := [corners[0], corners[i + 1], corners[i]] if turned else [corners[0], corners[i], corners[i + 1]]
			for corner: Vector3 in next:
				# Toward the middle of the nose and not straight off the pane, so that panes still meet.
				shown.append(corner + corner.direction_to(INSIDE) * OFF_GLASS)
		out.append(shown)
	return out
