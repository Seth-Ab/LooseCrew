@tool
extends MeshInstance3D
## The view through the bridge window: five eight-sided panes that show one
## continuous picture. Each pane's UVs are its place in the whole window, so
## replacing the material changes the view everywhere at once. For now it's a
## still sky (window_view.gdshader); ShipState will drive it (#118).

const PANE := Vector2(1.1, 1.02)
const CORNER := 0.24
const PANES: Array[float] = [-2.45, -1.22, 0.0, 1.22, 2.45]
## The part of the picture the window shows, in meters.
const VIEW := Vector2(6.1, 1.1)


func _ready() -> void:
	var half := PANE / 2.0
	var cut := half - Vector2.ONE * CORNER
	# Clockwise from the top left, which is the front.
	var outline: Array[Vector2] = [Vector2(-cut.x, half.y), Vector2(cut.x, half.y), Vector2(half.x, cut.y),
		Vector2(half.x, -cut.y), Vector2(cut.x, -half.y), Vector2(-cut.x, -half.y), Vector2(-half.x, -cut.y),
		Vector2(-half.x, cut.y)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for x in PANES:
		for i in range(1, outline.size() - 1):
			for corner: Vector2 in [outline[0], outline[i], outline[i + 1]]:
				var p := corner + Vector2(x, 0)
				tool.set_uv(Vector2(0.5 + p.x / VIEW.x, 0.5 - p.y / VIEW.y))
				tool.add_vertex(Vector3(p.x, p.y, 0))
	mesh = tool.commit()
