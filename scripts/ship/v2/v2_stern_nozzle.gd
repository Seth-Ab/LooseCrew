extends SternNozzle
## The Jerry-Rig v2's stern nozzles: smooth 36-sided metal exhaust bells with a ring of
## external ribs, a deep dark throat that glows hot when running, and long soft orange plumes
## with a bright white core (docs/SHIP_V2.md, The hull). Follows EngineView's state via
## SternNozzle's "stern_nozzles" group. All meshes sit on EXTERIOR_LAYER with fog disabled.

const SIDES := 36
const RIBS := 24

static var _plume_shader: Shader
static var _metal_mats := {}
static var _throat_mats := {}


func _ready() -> void:
	add_to_group("stern_nozzles")
	# Sync immediately with EngineView if it already ran _ready() before Exterior entered the tree.
	var view := get_tree().get_first_node_in_group("engine_view") as EngineView
	if view and not view.state.is_empty() and bay >= 1 and bay <= view.state.bays.size():
		var info: Dictionary = view.state.bays[bay - 1]
		show_state(info.type, EngineView.is_running(view.state, bay - 1))
	else:
		show_state("", false)


func _process(_delta: float) -> void:
	if _plume:
		var p := EngineBay.pulse(_type)
		_plume.scale.z = 0.88 + 0.18 * p
		var w := 0.96 + 0.06 * p
		_plume.scale.x = w
		_plume.scale.y = w


func show_state(type: String, running: bool) -> void:
	if _shown:
		_shown.free()
	_plume = null
	_type = type
	_shown = Node3D.new()
	_shown.name = "Shown"
	add_child(_shown)
	if type == "":
		_build_empty_cap()
	else:
		_build_v2_nozzle(type, running)
		if running:
			_build_v2_plume(type)
	for node: Node in _shown.find_children("*", "VisualInstance3D", true, false):
		(node as VisualInstance3D).layers = EXTERIOR_LAYER
	set_process(running)


func _build_empty_cap() -> void:
	var dark_mat := _get_metal_mat("empty_dark", Color("#222428"), 0.65, 0.35)
	var trim_mat := _get_metal_mat("empty_trim", Color("#4a4c50"), 0.52, 0.55)
	# Heavy shuttered cover ring and recessed plate inside the cowl.
	var outer := _lathe_mesh([
		Vector2(0.0, 0.18), Vector2(1.18, 0.18), Vector2(1.22, 0.28),
		Vector2(1.48, 0.28), Vector2(1.52, 0.16), Vector2(1.52, -0.05)
	], SIDES)
	_add_mesh("CapBody", outer, dark_mat)
	var ring := _lathe_mesh([
		Vector2(1.18, 0.28), Vector2(1.22, 0.38), Vector2(1.46, 0.38), Vector2(1.50, 0.28)
	], SIDES)
	_add_mesh("CapRing", ring, trim_mat)
	# Crossed locking bars and bolt ring.
	var bar_mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle: float in [0.785, -0.785]:
		_st_box(st, Vector3(2.25, 0.11, 0.08), Transform3D(Basis(Vector3.BACK, angle), Vector3(0, 0, 0.24)))
	for i in 12:
		var a := i * TAU / 12.0
		_st_box(st, Vector3(0.09, 0.09, 0.06), Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * 1.34, sin(a) * 1.34, 0.39)))
	st.generate_normals()
	st.commit(bar_mesh)
	_add_mesh("CapBars", bar_mesh, trim_mat)


func _build_v2_nozzle(type: String, running: bool) -> void:
	var kind: Dictionary = EngineBay.KINDS[type]
	var f: float = clampf(kind.nozzle, 0.92, 1.10)
	var length: float = 1.48 * (kind.stretch if kind.stretch > 1.0 else lerpf(0.95, 1.06, (f - 0.92) / 0.18))
	var r_base := 1.12 * f
	var r_exit := 1.48 * f
	var r_inner_base := 0.92 * f
	var r_inner_exit := 1.35 * f
	var bell_col: Color = {
		"scrap": Color("#46392d"),
		"standard": Color("#2d3138"),
		"efficient": Color("#293239"),
		"heavy": Color("#22252b"),
	}.get(type, Color("#2d3138"))
	var bell_mat := _get_metal_mat("bell_" + type, bell_col, 0.42, 0.78)
	var rib_mat := _get_metal_mat("rib_" + type, bell_col.lightened(0.28), 0.30, 0.88)
	var throat_mat := _get_throat_mat(type, running)

	# Smooth curved outer bell profile + lip + inner liner.
	var profile: Array[Vector2] = [
		Vector2(r_base, -0.15),
		Vector2(r_base * 1.04, 0.15),
		Vector2(lerpf(r_base, r_exit, 0.36), length * 0.34),
		Vector2(lerpf(r_base, r_exit, 0.72), length * 0.68),
		Vector2(r_exit, length),
		Vector2(r_exit - 0.04, length + 0.05),
		Vector2(r_inner_exit, length + 0.04),
		Vector2(r_inner_exit - 0.02, length - 0.03),
	]
	_add_mesh("Bell", _lathe_mesh(profile, SIDES), bell_mat)

	# Inner throat liner (dark matte when off, radiant hot inner wall when running).
	var inner_profile: Array[Vector2] = [
		Vector2(r_inner_exit - 0.02, length - 0.03),
		Vector2(lerpf(r_inner_base, r_inner_exit, 0.62), length * 0.62),
		Vector2(lerpf(r_inner_base, r_inner_exit, 0.25), length * 0.28),
		Vector2(r_inner_base * 0.82, 0.08),
		Vector2(0.0, 0.06),
	]
	_add_mesh("Throat", _lathe_mesh(inner_profile, SIDES), throat_mat, false)

	# Ring of 24 external longitudinal ribs + 3 reinforcing hoops around the bell.
	var ribs_st := SurfaceTool.new()
	ribs_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RIBS:
		var a := i * TAU / RIBS
		var ca := cos(a)
		var sa := sin(a)
		var p0 := Vector3(ca * (r_base + 0.04), sa * (r_base + 0.04), 0.12)
		var p1 := Vector3(ca * (r_exit + 0.04), sa * (r_exit + 0.04), length - 0.03)
		var mid := (p0 + p1) * 0.5
		var along := p0.direction_to(p1)
		var radial := Vector3(ca, sa, 0.0).normalized()
		var tang := along.cross(radial).normalized()
		var basis := Basis(tang, radial, along).orthonormalized()
		_st_box(ribs_st, Vector3(0.042, 0.095, p0.distance_to(p1)), Transform3D(basis, mid))
	ribs_st.generate_normals()
	var ribs_mesh := ArrayMesh.new()
	ribs_st.commit(ribs_mesh)
	_add_mesh("Ribs", ribs_mesh, rib_mat)

	# Reinforcing metal hoops encircling the ribs.
	for frac: float in [0.22, 0.56, 0.92]:
		var rz := length * frac
		var rr := lerpf(r_base, r_exit, frac) + 0.055
		var hoop := _lathe_mesh([
			Vector2(rr - 0.03, rz - 0.045),
			Vector2(rr + 0.025, rz - 0.035),
			Vector2(rr + 0.025, rz + 0.035),
			Vector2(rr - 0.03, rz + 0.045),
		], SIDES)
		_add_mesh("Hoop_%d" % int(frac * 100), hoop, rib_mat)


func _build_v2_plume(type: String) -> void:
	var kind: Dictionary = EngineBay.KINDS[type]
	var f: float = clampf(kind.nozzle, 0.92, 1.10)
	var bell_len: float = 1.48 * (kind.stretch if kind.stretch > 1.0 else lerpf(0.95, 1.06, (f - 0.92) / 0.18))
	var reach: float = clampf(kind.plume * 2.45, 7.6, 12.6)
	_plume = Node3D.new()
	_plume.name = "Plume"
	# Start right inside the exit rim so the dark metallic nozzle wall & inner rim stay clearly visible!
	_plume.position.z = bell_len * 0.90
	_shown.add_child(_plume)

	# Each kind of drive burns in its own color, redder at the edge and nearly white inside.
	var glow := ShipKit.color(kind.glow)
	var outer_col := glow.lerp(Color(1.0, 0.24, 0.02), 0.6)
	var mid_col := glow
	var core_col := glow.lerp(Color(1.0, 0.94, 0.80), 0.75)

	# Tighter root radii and balanced additive brightness so the nozzle interior rim reads cleanly around the jet!
	var layers: Array = [
		["Outer", 1.08 * f, reach * 1.18, outer_col, 0.72, 1.65, 1.35],
		["Mid", 0.78 * f, reach * 0.74, mid_col, 0.78, 1.30, 1.15],
		["Core", 0.48 * f, reach * 0.40, core_col, 1.25, 0.95, 0.95],
	]
	for spec: Array in layers:
		var mesh := _plume_cone_mesh(spec[1], spec[2], SIDES)
		var mat := ShaderMaterial.new()
		mat.shader = _get_plume_shader()
		mat.set_shader_parameter("plume_color", spec[3])
		mat.set_shader_parameter("intensity", spec[4])
		mat.set_shader_parameter("edge_power", spec[5])
		mat.set_shader_parameter("length_power", spec[6])
		var inst := MeshInstance3D.new()
		inst.name = spec[0]
		inst.mesh = mesh
		inst.material_override = mat
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_plume.add_child(inst)


func _add_mesh(title: String, mesh: Mesh, mat: Material, shadow := true) -> void:
	var inst := MeshInstance3D.new()
	inst.name = title
	inst.mesh = mesh
	inst.material_override = mat
	if not shadow:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shown.add_child(inst)


## Smooth-normal surface of revolution around +Z from (radius, z) profile points.
static func _lathe_mesh(profile: Array[Vector2], sides: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var rings := profile.size()
	var p_norms: Array[Vector2] = []
	for r in rings:
		var t := Vector2.ZERO
		if r > 0:
			t += (profile[r] - profile[r - 1]).normalized()
		if r < rings - 1:
			t += (profile[r + 1] - profile[r]).normalized()
		t = t.normalized()
		# Outward normal in (r, z) plane.
		p_norms.append(Vector2(t.y, -t.x).normalized())
	for r in rings:
		var rad := profile[r].x
		var z := profile[r].y
		var pn := p_norms[r]
		var v := float(r) / maxf(1.0, rings - 1)
		for s in sides + 1:
			var a := float(s) / sides * TAU
			var ca := cos(a)
			var sa := sin(a)
			verts.append(Vector3(ca * rad, sa * rad, z))
			norms.append(Vector3(ca * pn.x, sa * pn.x, pn.y).normalized())
			uvs.append(Vector2(float(s) / sides, v))
	var stride := sides + 1
	for r in rings - 1:
		for s in sides:
			var i0 := r * stride + s
			var i1 := i0 + 1
			var i2 := (r + 1) * stride + s
			var i3 := i2 + 1
			indices.append_array([i0, i1, i3, i0, i3, i2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Smooth tapered plume cone along +Z with UV.y = 0 at nozzle throat -> 1 at tip.
static func _plume_cone_mesh(radius: float, length: float, sides: int) -> ArrayMesh:
	var rings := 10
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for r in rings + 1:
		var t := float(r) / rings
		# Slight belly expansion near exit, then smooth needle taper.
		var rad := radius * pow(maxf(0.001, 1.0 - t), 0.92) * (1.0 + 0.14 * sin(t * PI) * (1.0 - t))
		var z := t * length
		for s in sides + 1:
			var a := float(s) / sides * TAU
			var ca := cos(a)
			var sa := sin(a)
			verts.append(Vector3(ca * rad, sa * rad, z))
			norms.append(Vector3(ca, sa, 0.25).normalized())
			uvs.append(Vector2(float(s) / sides, t))
	var stride := sides + 1
	for r in rings:
		for s in sides:
			var i0 := r * stride + s
			var i1 := i0 + 1
			var i2 := (r + 1) * stride + s
			var i3 := i2 + 1
			indices.append_array([i0, i1, i3, i0, i3, i2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static func _st_box(st: SurfaceTool, size: Vector3, place: Transform3D) -> void:
	var h := size * 0.5
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var pts: Array[Vector3] = []
			for p: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var q := Vector3.ZERO
				q[axis] = way * h[axis]
				q[u] = p.x * h[u]
				q[v] = p.y * h[v]
				pts.append(place * q)
			var out := Vector3.ZERO
			out[axis] = way
			var n := (pts[2] - pts[0]).cross(pts[1] - pts[0])
			if n.dot(place.basis * out) < 0.0:
				st.add_vertex(pts[0]); st.add_vertex(pts[2]); st.add_vertex(pts[1])
				st.add_vertex(pts[0]); st.add_vertex(pts[3]); st.add_vertex(pts[2])
			else:
				st.add_vertex(pts[0]); st.add_vertex(pts[1]); st.add_vertex(pts[2])
				st.add_vertex(pts[0]); st.add_vertex(pts[2]); st.add_vertex(pts[3])


static func _get_metal_mat(key: String, color: Color, rough: float, metal: float) -> StandardMaterial3D:
	if not _metal_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		m.disable_fog = true
		_metal_mats[key] = m
	return _metal_mats[key]


static func _get_throat_mat(type: String, running: bool) -> Material:
	var key := "%s_%s" % [type, "on" if running else "off"]
	if not _throat_mats.has(key):
		if running:
			var sm := ShaderMaterial.new()
			var sh := Shader.new()
			sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 glow : source_color;  // The kind of drive's own.
void fragment() {
	// UV.y = 0 at bell lip -> 1 deep in the throat. Dark soot-stained inner bell wall near lip,
	// glowing in the drive's color deeper inside, and nearly white only at the deep throat.
	float d = clamp(UV.y, 0.0, 1.0);
	vec3 lip = vec3(0.06, 0.035, 0.02);
	vec3 wall = glow * 0.4;
	vec3 mid = glow * 1.1;
	vec3 core = mix(glow, vec3(1.0), 0.55) * 1.6;
	vec3 col = mix(lip, wall, smoothstep(0.04, 0.38, d));
	col = mix(col, mid, smoothstep(0.38, 0.72, d));
	col = mix(col, core, smoothstep(0.72, 0.98, d));
	ALBEDO = col;
}
"""
			sm.shader = sh
			sm.set_shader_parameter("glow", ShipKit.color(EngineBay.KINDS[type].glow))
			_throat_mats[key] = sm
		else:
			var m := StandardMaterial3D.new()
			m.disable_fog = true
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color("#0c0d10")
			m.roughness = 0.92
			m.metallic = 0.15
			_throat_mats[key] = m
	return _throat_mats[key]


static func _get_plume_shader() -> Shader:
	if _plume_shader == null:
		_plume_shader = Shader.new()
		_plume_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec3 plume_color : source_color = vec3(1.0, 0.45, 0.08);
uniform float intensity = 1.2;
uniform float edge_power = 1.5;
uniform float length_power = 1.2;

void fragment() {
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fres = pow(clamp(ndv, 0.0, 1.0), edge_power);
	float tail = pow(clamp(1.0 - UV.y, 0.0, 1.0), length_power);
	float root = smoothstep(0.0, 0.08, UV.y);
	float alpha = fres * tail * root;
	ALBEDO = plume_color * intensity * alpha;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
"""
	return _plume_shader
