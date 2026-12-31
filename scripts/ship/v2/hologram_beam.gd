extends Node3D
## Volumetric cyan light cone, upward-fanning light rays, glowing emitter arc rings, and
## drifting bright cyan specks rising from the central projector lens up to the floating
## ship hologram. Syncs visibility with sibling `ShipHologram` (snaps off in an alarm).
## Its MeshInstance3D is named `Projection` so V2Room dressing checks skip it cleanly.

const BEAM_SHADER := preload("res://scripts/ship/v2/hologram_beam.gdshader")
## Relative to pedestal top lens (y=0 is lens surface at y=4.41 in world space).
const LENS_R := 0.205
const TOP_Y := 0.86
const TOP_R := 0.68
const CONE_SIDES := 40
const DUST_COUNT := 84

var _mesh_node := MeshInstance3D.new()
var _source: Node3D


func _ready() -> void:
	_source = get_parent().get_node_or_null("ShipHologram")
	_mesh_node.name = "Projection"
	_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = BEAM_SHADER
	_mesh_node.material_override = mat
	_mesh_node.mesh = _build_mesh()
	add_child(_mesh_node)
	visible = false


func _process(_delta: float) -> void:
	if _source != null:
		visible = _source.visible


func _build_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()

	var add_frustum := func(r_bot: float, r_top: float, h_top: float, mode: float) -> void:
		for i in CONE_SIDES:
			var u0 := float(i) / CONE_SIDES
			var u1 := float(i + 1) / CONE_SIDES
			var a0 := u0 * TAU
			var a1 := u1 * TAU
			var b0 := Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot)
			var b1 := Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot)
			var t0 := Vector3(cos(a0) * r_top, h_top, sin(a0) * r_top)
			var t1 := Vector3(cos(a1) * r_top, h_top, sin(a1) * r_top)
			var n0 := Vector3(cos(a0), 0.32, sin(a0)).normalized()
			var n1 := Vector3(cos(a1), 0.32, sin(a1)).normalized()
			verts.append_array([b0, b1, t1, b0, t1, t0])
			norms.append_array([n0, n1, n1, n0, n1, n0])
			uvs.append_array([Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0)])
			for _k in 6:
				uv2s.append(Vector2(mode, 0.0))

	# 1. Wide translucent cyan cone fanning up from the lens to the full width of the ship hologram.
	add_frustum.call(LENS_R * 0.95, TOP_R, TOP_Y, 0.0)
	# 2. Soft rays of light fanning upward through the beam (hologram-1.png & hologram-2.png).
	add_frustum.call(LENS_R * 0.72, TOP_R * 0.86, TOP_Y * 1.04, 1.0)
	add_frustum.call(LENS_R * 0.36, TOP_R * 0.50, TOP_Y * 1.08, 1.0)

	# 3. Glowing segmented cyan emitter arc rings right around the lens (hologram-2.png).
	for ring: Array in [[LENS_R * 1.12, LENS_R * 1.32, 0.014, 0.0], [LENS_R * 1.44, LENS_R * 1.60, 0.008, 1.0], [LENS_R * 0.74, LENS_R * 0.88, 0.024, 0.5]]:
		var r_in: float = ring[0]
		var r_out: float = ring[1]
		var ry: float = ring[2]
		var phase: float = ring[3]
		for i in CONE_SIDES:
			var u0 := float(i) / CONE_SIDES
			var u1 := float(i + 1) / CONE_SIDES
			var a0 := u0 * TAU
			var a1 := u1 * TAU
			var p0 := Vector3(cos(a0) * r_in, ry, sin(a0) * r_in)
			var p1 := Vector3(cos(a0) * r_out, ry, sin(a0) * r_out)
			var p2 := Vector3(cos(a1) * r_out, ry, sin(a1) * r_out)
			var p3 := Vector3(cos(a1) * r_in, ry, sin(a1) * r_in)
			verts.append_array([p0, p1, p2, p0, p2, p3])
			for _k in 6:
				norms.append(Vector3.UP)
				uv2s.append(Vector2(2.0, phase))
			uvs.append_array([Vector2(u0, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u0, 0.0), Vector2(u1, 1.0), Vector2(u1, 0.0)])

	# 4. Small bright cyan specks drifting upward through the beam & around the ship hologram.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in DUST_COUNT:
		var h := rng.randf_range(0.06, 1.15)
		var ang := rng.randf() * TAU
		var rad := lerpf(LENS_R * 0.9, TOP_R * 0.96, clampf(h, 0.0, 1.0)) * sqrt(rng.randf())
		var center := Vector3(cos(ang) * rad, h * TOP_Y, sin(ang) * rad)
		var sz := rng.randf_range(0.007, 0.015)
		var phase := rng.randf()
		for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			var q0 := center - axis * sz - Vector3.UP * sz
			var q1 := center + axis * sz - Vector3.UP * sz
			var q2 := center + axis * sz + Vector3.UP * sz
			var q3 := center - axis * sz + Vector3.UP * sz
			verts.append_array([q0, q1, q2, q0, q2, q3])
			for _k in 6:
				norms.append(Vector3.UP)
				uv2s.append(Vector2(3.0, phase))
			uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
