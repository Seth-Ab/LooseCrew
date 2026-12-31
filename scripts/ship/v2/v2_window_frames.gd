extends RefCounted
## The side windows of the Jerry-Rig v2, from the glass out to the hull's skin: where each one
## is, what shape its opening has, and the one frame that goes through the hull's thickness,
## which is the same from inside and out. V2Hull cuts its skin open where that frame comes
## out, and puts a collar round it. All of it comes from the rooms' `windows`.

const Hull := preload("res://scripts/ship/v2/v2_hull.gd")

## The glass is this far into the room from the wall's line.
const GLASS_AT := 0.045
## The cabins' frames cut their corners more than the mess hall's (cabin.gd, mess_hall.gd).
const CUT := {"mess": 0.2}
const CUT_ELSE := 0.24
## Points on each of the eight sides, so that the frame follows the curved skin.
const STEPS := 4


## Where a room's window is: its middle on the wall's line at the glass's height, which way the
## room is and which way is out to the right, its size and corner cut, and which side.
static func place(room: String, window: Dictionary) -> Dictionary:
	var outline := V2Layout.outline(room)
	var at := Vector2(window.x, window.z)
	var into := Vector2(-signf(window.x), 0)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) <= 0.02:
			into = V2Layout.inward(a.direction_to(b))
			break
	var inward := Vector3(into.x, 0, into.y)
	var height: float = window.top - window.sill
	return {"middle": Vector3(at.x, V2Layout.floor_y(room) + window.sill + height / 2.0, at.y), "into": inward,
		"right": (-inward).cross(Vector3.UP), "size": Vector2(window.width, height), "cut": CUT.get(room, CUT_ELSE),
		"side": signf(window.x), "room": room}


## The points of an eight-sided opening of `size` round the window's middle, `deep` into the
## room from the wall's line, counterclockwise as seen from the room, STEPS to a side.
static func ring(spot: Dictionary, size: Vector2, cut: float, deep: float) -> PackedVector3Array:
	var corners := WornKit.octagon(size, cut)
	var out := PackedVector3Array()
	for i in corners.size():
		for step in STEPS:
			var at := corners[i].lerp(corners[(i + 1) % corners.size()], float(step) / STEPS)
			out.append(spot.middle + spot.right * at.x + Vector3.UP * at.y + spot.into * deep)
	return out


## Whether a point is outside the ship's skin, which the windows are all high enough up to be
## clear of the gun rooms' bulge and the heel.
static func beyond(at: Vector3) -> bool:
	return absf(at.x) >= Hull._round_x(at.z, at.y)


## Each point of a ring, taken straight out from the wall until it's at the skin.
static func out_to_skin(spot: Dictionary, points: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for point in points:
		var near := 0.0
		var far := 4.0
		for i in 24:
			var middle := (near + far) / 2.0
			if beyond(point - spot.into * middle):
				far = middle
			else:
				near = middle
		out.append(point - spot.into * far)
	return out


## The frame through the hull, on the rooms' side of it: a lining from just behind the glass to
## the skin, a step halfway and a rubber gasket at the glass. It's lit as the room is.
static func build(spots: Array[Dictionary]) -> MeshInstance3D:
	var kit := WornKit.new(311)
	kit.wear = 0.8
	for spot: Dictionary in spots:
		var size: Vector2 = spot.size + Vector2.ONE * 0.012
		var inner := ring(spot, size, spot.cut, GLASS_AT)
		var outer := out_to_skin(spot, inner)
		var middle: Vector3 = spot.middle
		_tube(kit, "gun", inner, outer, middle, 0.35)
		# The pane's gasket, seen from both sides of the glass.
		var lip := ring(spot, size - Vector2.ONE * 0.06, spot.cut - 0.012, GLASS_AT + 0.006)
		var lip_back := ring(spot, size - Vector2.ONE * 0.06, spot.cut - 0.012, GLASS_AT - 0.02)
		_tube(kit, "rubber", ring(spot, size, spot.cut, GLASS_AT + 0.006), lip, middle + spot.into * 3.0)
		_tube(kit, "rubber", lip, lip_back, middle)
		_tube(kit, "rubber", lip_back, ring(spot, size, spot.cut, GLASS_AT - 0.02), middle - spot.into * 3.0)
		# A step in the lining, two thirds of the way out, where the outer frame is bolted to.
		var from := PackedVector3Array()
		var to := PackedVector3Array()
		var from_in := PackedVector3Array()
		var to_in := PackedVector3Array()
		for i in inner.size():
			var here := inner[i].lerp(outer[i], 0.55)
			var there := inner[i].lerp(outer[i], 0.72)
			var toward: Vector3 = middle - here
			toward -= spot.into * toward.dot(spot.into)
			from.append(here)
			to.append(there)
			from_in.append(here + toward.normalized() * 0.045)
			to_in.append(there + toward.normalized() * 0.045)
		_tube(kit, "iron", from, from_in, middle + spot.into * 3.0)
		_tube(kit, "iron", from_in, to_in, middle)
		_tube(kit, "iron", to_in, to, middle - spot.into * 3.0)
		for i in range(2, inner.size(), STEPS):
			var at := from_in[i].lerp(to_in[i], 0.5)
			var normal := (middle - at)
			normal -= spot.into * normal.dot(spot.into)
			var z := normal.normalized()
			var x := Vector3(spot.into).cross(z).normalized()
			kit.bolt(Transform3D(Basis(x, z.cross(x), z), at), 0.016, 0.012)
	var out := kit.build("WindowFrames")
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## The band between two rings with as many points each, its face toward `toward`.
static func _tube(kit: WornKit, tint: String, a: PackedVector3Array, b: PackedVector3Array, toward: Vector3, metal := 0.0) -> void:
	var shape := WornKit.Shape.new()
	var count := a.size()
	for side in range(0, count, STEPS):
		var long := 0.0
		for k in STEPS:
			long += a[(side + k) % count].distance_to(a[(side + k + 1) % count])
		var deep := 0.0
		for k in STEPS + 1:
			deep += a[(side + k) % count].distance_to(b[(side + k) % count]) / (STEPS + 1)
		var half := Vector2(long / 2.0, maxf(deep / 2.0, 0.005))
		var along := -half.x
		for k in STEPS:
			var i := (side + k) % count
			var j := (i + 1) % count
			var next := along + a[i].distance_to(a[j])
			var corners := PackedVector3Array([a[i], a[j], b[j], b[i]])
			var places := PackedVector2Array([Vector2(along, -half.y), Vector2(next, -half.y), Vector2(next, half.y), Vector2(along, half.y)])
			if (corners[1] - corners[0]).cross(corners[3] - corners[0]).dot(toward - corners[0]) < 0.0:
				corners = PackedVector3Array([a[j], a[i], b[i], b[j]])
				places = PackedVector2Array([Vector2(-next, -half.y), Vector2(-along, -half.y), Vector2(-along, half.y), Vector2(-next, half.y)])
			shape.quad(corners, places, half)
			along = next
	kit._add(WornKit.PAINT, shape, Transform3D.IDENTITY, tint, 0.55, metal)
