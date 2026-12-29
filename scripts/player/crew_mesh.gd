class_name CrewMesh
extends RefCounted
## Geometry for the crew characters, all of it made in code: the egg-shaped head
## and the shells wrapped around it (hair, beards, hats), tubes, and simple
## solids. Shapes are plain surface arrays, cached by key because the shells are
## slow to make, and a Builder merges them into one mesh per material.
##
## Characters are modelled facing +Z, in meters.

## Half-size of the head.
const HEAD := Vector3(0.235, 0.255, 0.225)
const SHELL_COLUMNS := 84
const SHELL_ROWS := 58
## A shell this far under the skin is hidden, so it needs no triangles.
const HIDDEN_THICKNESS := -0.045

static var _shapes := {}
static var _materials := {}


## Merges shapes into one mesh with a surface per material.
class Builder:
	class Surface:
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		## One per vertex, or empty if every shape was left white.
		var colors := PackedColorArray()
		## The same for shapes that come with texture coordinates.
		var uvs := PackedVector2Array()
		var uv2s := PackedVector2Array()

	var _surfaces := {}

	## `color` is per vertex, for materials that take their color from it. A shape may
	## have UV and UV2 after its indices. Shapes that don't get zeros.
	func add(material: Material, shape: Array, at := Transform3D.IDENTITY, color := Color.WHITE) -> void:
		if not _surfaces.has(material):
			_surfaces[material] = Surface.new()
		var surface: Surface = _surfaces[material]
		var first := surface.vertices.size()
		var turn := Transform3D(at.basis.inverse().transposed(), Vector3.ZERO)
		surface.vertices.append_array(at * (shape[0] as PackedVector3Array))
		surface.normals.append_array(turn * (shape[1] as PackedVector3Array))
		var indices: PackedInt32Array = shape[2]
		var start := surface.indices.size()
		surface.indices.resize(start + indices.size())
		for i in indices.size():
			surface.indices[start + i] = first + indices[i]
		if color != Color.WHITE or not surface.colors.is_empty():
			var added := PackedColorArray()
			added.resize(surface.vertices.size() - surface.colors.size())
			added.fill(Color.WHITE)
			for i in range(first - surface.colors.size(), added.size()):
				added[i] = color
			surface.colors.append_array(added)
		if shape.size() > 3 or not surface.uvs.is_empty():
			surface.uvs.resize(first)
			surface.uv2s.resize(first)
			if shape.size() > 3:
				surface.uvs.append_array(shape[3])
				surface.uv2s.append_array(shape[4])
			surface.uvs.resize(surface.vertices.size())
			surface.uv2s.resize(surface.vertices.size())

	func shape() -> Array:
		var surface: Surface = _surfaces.values()[0]
		return [surface.vertices, surface.normals, surface.indices]

	func mesh() -> ArrayMesh:
		var out := ArrayMesh.new()
		for material: Material in _surfaces:
			var surface: Surface = _surfaces[material]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = surface.vertices
			arrays[Mesh.ARRAY_NORMAL] = surface.normals
			arrays[Mesh.ARRAY_INDEX] = surface.indices
			if not surface.colors.is_empty():
				arrays[Mesh.ARRAY_COLOR] = surface.colors
			if not surface.uvs.is_empty():
				arrays[Mesh.ARRAY_TEX_UV] = surface.uvs
				arrays[Mesh.ARRAY_TEX_UV2] = surface.uv2s
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(out.get_surface_count() - 1, material)
		return out

	func instance() -> MeshInstance3D:
		var node := MeshInstance3D.new()
		node.mesh = mesh()
		return node


## A shared material. Characters reuse the same few colors.
static func material(color: Color, roughness := 0.85, metallic := 0.0) -> StandardMaterial3D:
	var key := [color, roughness, metallic]
	if not _materials.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = color
		made.roughness = roughness
		made.metallic = metallic
		_materials[key] = made
	return _materials[key]


## Mixes two colors the way light does, not by their sRGB values.
static func blend(from: Color, to: Color, amount: float) -> Color:
	return from.srgb_to_linear().lerp(to.srgb_to_linear(), amount).linear_to_srgb()


## The shape made by `make`, built once per key.
static func cached(key: String, make: Callable) -> Array:
	if not _shapes.has(key):
		_shapes[key] = make.call()
	return _shapes[key]


static func place(position: Vector3, scale := Vector3.ONE, rotation := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rotation) * Basis.from_scale(scale), position)


# --- Solids ------------------------------------------------------------------

static func _primitive(key: String, mesh: PrimitiveMesh) -> Array:
	return cached(key, func() -> Array:
		var arrays := mesh.get_mesh_arrays()
		return [arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_INDEX]])


## A ball of radius 1, to scale into an ellipsoid.
static func ball(segments := 20, rings := 10) -> Array:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	return _primitive("ball %d %d" % [segments, rings], mesh)


## The top half of ball(), open below.
static func dome() -> Array:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 1.0
	mesh.is_hemisphere = true
	mesh.radial_segments = 20
	mesh.rings = 6
	return _primitive("dome", mesh)


static func cylinder(top: float, bottom: float, height: float, segments := 20) -> Array:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return _primitive("cylinder %s %s %s %d" % [top, bottom, height, segments], mesh)


## `length` is the straight part, between the round ends.
static func capsule(radius: float, length: float, segments := 14) -> Array:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length + 2.0 * radius
	mesh.radial_segments = segments
	mesh.rings = 4
	return _primitive("capsule %s %s %d" % [radius, length, segments], mesh)


## A ring lying flat, around the Y axis.
static func torus(radius: float, thickness: float) -> Array:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 28
	mesh.ring_segments = 10
	return _primitive("torus %s %s" % [radius, thickness], mesh)


static func box(size: Vector3) -> Array:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _primitive("box %s" % size, mesh)


## A flat outline (counterclockwise, in XY) pushed out from z0 to z1, open at
## the back.
static func extrude(outline: PackedVector2Array, z0: float, z1: float) -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for p in outline:
		vertices.append(Vector3(p.x, p.y, z1))
		normals.append(Vector3.BACK)
	var cut := Geometry2D.triangulate_polygon(outline)
	for i in range(0, cut.size(), 3):
		var a := outline[cut[i]]
		var clockwise := (outline[cut[i + 1]] - a).cross(outline[cut[i + 2]] - a) < 0.0
		indices.append_array([cut[i], cut[i + 1], cut[i + 2]] if clockwise \
			else [cut[i], cut[i + 2], cut[i + 1]])
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var out := (b - a).orthogonal().normalized()
		var first := vertices.size()
		vertices.append_array([Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0),
			Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)])
		for k in 4:
			normals.append(Vector3(out.x, out.y, 0.0))
		indices.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
	return [vertices, normals, indices]


# --- Tubes -------------------------------------------------------------------

## A point on a smooth curve through `points` (centripetal Catmull-Rom).
static func _curve(points: PackedVector3Array, closed: bool, t: float) -> Vector3:
	var n := points.size()
	var at := t * (n if closed else n - 1)
	var i := floori(at)
	var u := at - i
	if not closed and i >= n - 1:
		i = n - 2
		u = 1.0
	var p1 := points[i % n]
	var p2 := points[(i + 1) % n]
	var p0 := points[(i - 1 + n) % n] if closed or i > 0 else p1 * 2.0 - p2
	var p3 := points[(i + 2) % n] if closed or i + 2 < n else p2 * 2.0 - p1
	var d1 := maxf(sqrt(p1.distance_to(p2)), 0.0001)
	var d0 := sqrt(p0.distance_to(p1))
	var d2 := sqrt(p2.distance_to(p3))
	d0 = d0 if d0 > 0.0001 else d1
	d2 = d2 if d2 > 0.0001 else d1
	var m1 := ((p1 - p0) / d0 - (p2 - p0) / (d0 + d1) + (p2 - p1) / d1) * d1
	var m2 := ((p2 - p1) / d1 - (p3 - p1) / (d1 + d2) + (p3 - p2) / d2) * d1
	var c2 := (p2 - p1) * 3.0 - m1 * 2.0 - m2
	var c3 := (p1 - p2) * 2.0 + m1 + m2
	return p1 + m1 * u + c2 * u * u + c3 * u * u * u


## A tube along a smooth curve through `points`, with rounded ends unless it's
## closed into a loop.
static func tube(points: PackedVector3Array, radius: float, closed := false,
		steps := 20, sides := 8) -> Array:
	var centers := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in steps + 1:
		centers.append(_curve(points, closed, float(i) / steps))
		radii.append(radius)
	if not closed:
		var back := (centers[0] - centers[1]).normalized() * radius
		var ahead := (centers[steps] - centers[steps - 1]).normalized() * radius
		var head := centers[0]
		var tail := centers[steps]
		for a: float in [0.5, 0.85, 1.0]:
			centers.insert(0, head + back * a)
			radii.insert(0, radius * sqrt(maxf(1.0 - a * a, 0.0)))
			centers.append(tail + ahead * a)
			radii.append(radius * sqrt(maxf(1.0 - a * a, 0.0)))
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var count := centers.size()
	var side := Vector3.ZERO
	for i in count:
		var before := centers[maxi(i - 1, 0)]
		var after := centers[mini(i + 1, count - 1)]
		if closed and (i == 0 or i == count - 1):
			before = centers[count - 2]
			after = centers[1]
		var along := (after - before).normalized()
		if i == 0:
			side = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
		side = (side - along * side.dot(along)).normalized()
		var up := along.cross(side)
		# At a rounded end the surface turns to face along the tube.
		var end := sqrt(maxf(1.0 - pow(radii[i] / radius, 2.0), 0.0)) * (-1.0 if i * 2 < count else 1.0)
		for j in sides + 1:
			var angle := TAU * j / sides
			var out := side * cos(angle) + up * sin(angle)
			vertices.append(centers[i] + out * radii[i])
			normals.append((out * (radii[i] / radius) + along * end).normalized())
			if i < count - 1 and j < sides:
				var a := i * (sides + 1) + j
				var b := a + sides + 1
				indices.append_array([a, b, a + 1, b, b + 1, a + 1])
	return [vertices, normals, indices]


# --- The head and its shells ---------------------------------------------------

## A point on the head: `ax` turns around it (0 is the front), `ay` goes up, and
## `t` is how far out from the skin, as a fraction of the head's size.
static func head_point(ax: float, ay: float, t := 0.0) -> Vector3:
	var out := 1.0 + t
	var ring := cos(ay) * (1.0 + 0.07 * smoothstep(0.1, -0.7, ay)) * out
	return Vector3(HEAD.x * sin(ax) * ring, HEAD.y * sin(ay) * out, HEAD.z * cos(ax) * ring)


## Sits something on the face, looking straight out.
static func on_face(ax: float, ay: float, t := 0.0) -> Transform3D:
	var at := head_point(ax, ay, t)
	var out := Vector3(at.x, at.y * 0.4, at.z).normalized()
	var across := Vector3.UP.cross(out).normalized()
	return Transform3D(Basis(across, out.cross(across), out), at)


## Wraps the head in a skin whose thickness at (ax, ay) is thickness.call(ax, ay).
static func shell(thickness: Callable) -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var hidden := PackedByteArray()
	var row := SHELL_COLUMNS + 1
	for j in SHELL_ROWS + 1:
		var ay := (float(j) / SHELL_ROWS - 0.5) * PI
		for i in row:
			var ax := (float(i) / SHELL_COLUMNS - 0.5) * TAU
			var t: float = thickness.call(ax, ay)
			vertices.append(head_point(ax, ay, t))
			hidden.append(1 if t < HIDDEN_THICKNESS else 0)
	normals.resize(vertices.size())
	for j in SHELL_ROWS:
		for i in SHELL_COLUMNS:
			var a := j * row + i
			var b := a + 1
			var c := a + row
			var d := c + 1
			if hidden[a] + hidden[b] + hidden[c] + hidden[d] == 4:
				continue
			indices.append_array([a, d, b, a, c, d])
			var face := (vertices[d] - vertices[a]).cross(vertices[c] - vertices[b])
			normals[a] += face
			normals[b] += face
			normals[c] += face
			normals[d] += face
	for j in SHELL_ROWS + 1:
		# The first and last columns meet at the back of the head.
		var a := j * row
		var joined := normals[a] + normals[a + SHELL_COLUMNS]
		normals[a] = joined
		normals[a + SHELL_COLUMNS] = joined
	for i in normals.size():
		var pole := i < row or i >= normals.size() - row
		normals[i] = Vector3(0.0, signf(vertices[i].y), 0.0) if pole else normals[i].normalized()
	return [vertices, normals, indices]
