extends RefCounted
## Smooth, rounded and custom shapes for the mess hall (mess_hall.gd), built on top of
## WornKit.Shape so they join the room's single paint/decal mesh with smooth vertex normals
## and zero color literals outside WornKit.COLORS.

const DART_NUMBERS: Array[int] = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]


## A box with smooth rounded edges and corners, strictly inside `size`.
## `crown` adds a soft outward bulge on each axis (still keeping the total inside `size`).
## `sag` pulls the +Y face down in its middle, and `dimples` are local (x, z) spots on +Y
## (or (x, y) on +Z when `dimple_face == "z"`) pinched inward for tufted buttons.
static func rounded_box(kit: WornKit, tint: String, size: Vector3, radius: float, place: Transform3D,
		rough := 0.55, metal := 0.0, segs := 3, crown := Vector3.ZERO, sag := 0.0,
		dimples: Array[Vector2] = [], dimple_face := "y", dimple_depth := 0.018, dimple_r := 0.07) -> void:
	var shape := _rounded_box_shape(size, radius, segs, crown, sag, dimples, dimple_face, dimple_depth, dimple_r)
	kit._add(WornKit.PAINT, shape, place, tint, rough, metal)


static func _rounded_box_shape(size: Vector3, radius: float, segs: int, crown: Vector3, sag: float,
		dimples: Array[Vector2], dimple_face: String, dimple_depth: float, dimple_r: float) -> WornKit.Shape:
	var half := size * 0.5
	var c := Vector3(minf(crown.x, half.x * 0.35), minf(crown.y, half.y * 0.35), minf(crown.z, half.z * 0.35))
	var r := clampf(radius, 0.002, minf(half.x - c.x, minf(half.y - c.y, half.z - c.z)) * 0.96)
	var inner := (half - c - Vector3.ONE * r).max(Vector3.ZERO)
	# Parameter samples along each axis: denser near rounded edges, sparse on flat/thin axes.
	var has_mid := sag > 0.0 or not dimples.is_empty() or crown.length_squared() > 1e-6
	var ax := _axis_samples(half.x - c.x, inner.x, segs, has_mid and size.x > 0.25)
	var ay := _axis_samples(half.y - c.y, inner.y, segs, has_mid and size.y > 0.25)
	var az := _axis_samples(half.z - c.z, inner.z, segs, has_mid and size.z > 0.25)
	# Six faces: [right_axis, up_axis, normal_axis, u_samples, v_samples, w_val]
	var faces: Array = [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK, ax, ay, half.z - c.z],
		[Vector3.LEFT, Vector3.UP, Vector3.FORWARD, ax, ay, half.z - c.z],
		[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT, az, ay, half.x - c.x],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT, az, ay, half.x - c.x],
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, ax, az, half.y - c.y],
		[Vector3.RIGHT, Vector3.BACK, Vector3.DOWN, ax, az, half.y - c.y],
	]
	var out := WornKit.Shape.new()
	var keys: Array[Vector3i] = []
	var accum := {}
	for face: Array in faces:
		var rx: Vector3 = face[0]
		var ry: Vector3 = face[1]
		var rz: Vector3 = face[2]
		var us: PackedFloat32Array = face[3]
		var vs: PackedFloat32Array = face[4]
		var wv: float = face[5]
		var nu := us.size()
		var nv := vs.size()
		var base_idx := out.vertices.size()
		for j in nv:
			for i in nu:
				var raw := rx * us[i] + ry * vs[j] + rz * wv
				var clamped := Vector3(clampf(raw.x, -inner.x, inner.x), clampf(raw.y, -inner.y, inner.y), clampf(raw.z, -inner.z, inner.z))
				var delta := raw - clamped
				var n0 := delta.normalized() if delta.length_squared() > 1e-10 else rz
				var pos := clamped + n0 * r
				var u_norm := clampf(pos.x / maxf(half.x, 1e-4), -1.0, 1.0)
				var v_norm := clampf(pos.y / maxf(half.y, 1e-4), -1.0, 1.0)
				var w_norm := clampf(pos.z / maxf(half.z, 1e-4), -1.0, 1.0)
				# Pillow crown bulge (stays strictly within `half`).
				pos.x += c.x * u_norm * (1.0 - v_norm * v_norm) * (1.0 - w_norm * w_norm)
				pos.y += c.y * v_norm * (1.0 - u_norm * u_norm) * (1.0 - w_norm * w_norm)
				pos.z += c.z * w_norm * (1.0 - u_norm * u_norm) * (1.0 - v_norm * v_norm)
				if sag > 0.0 and n0.y > 0.15:
					pos.y -= sag * n0.y * exp(-(u_norm * u_norm * 3.0 + w_norm * w_norm * 2.4))
				if not dimples.is_empty():
					var inv_r2 := 1.0 / maxf(dimple_r * dimple_r, 1e-5)
					for d in dimples:
						if dimple_face == "y" and n0.y > 0.2:
							var dist2 := (pos.x - d.x) * (pos.x - d.x) + (pos.z - d.y) * (pos.z - d.y)
							pos.y -= dimple_depth * n0.y * exp(-dist2 * inv_r2)
						elif dimple_face == "z" and n0.z > 0.2:
							var dist2 := (pos.x - d.x) * (pos.x - d.x) + (pos.y - d.y) * (pos.y - d.y)
							pos.z -= dimple_depth * n0.z * exp(-dist2 * inv_r2)
						elif dimple_face == "z_both" and absf(n0.z) > 0.2:
							var dist2 := (pos.x - d.x) * (pos.x - d.x) + (pos.y - d.y) * (pos.y - d.y)
							pos.z -= signf(n0.z) * dimple_depth * absf(n0.z) * exp(-dist2 * inv_r2)
				out.vertices.append(pos)
				out.normals.append(n0)
				out.uvs.append(Vector2(pos.dot(rx), pos.dot(ry)))
				out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
				var key := Vector3i(roundi(raw.x * 10000.0), roundi(raw.y * 10000.0), roundi(raw.z * 10000.0))
				keys.append(key)
				if not accum.has(key):
					accum[key] = Vector3.ZERO
		for j in nv - 1:
			for i in nu - 1:
				var a := base_idx + j * nu + i
				var b := a + 1
				var c_idx := a + nu + 1
				var d_idx := a + nu
				out.indices.append_array([a, c_idx, b, a, d_idx, c_idx])
				var pa := out.vertices[a]
				var pb := out.vertices[b]
				var pc := out.vertices[c_idx]
				var pd := out.vertices[d_idx]
				var n1 := (pb - pa).cross(pc - pa)
				var n2 := (pc - pa).cross(pd - pa)
				accum[keys[a]] += n1 + n2
				accum[keys[b]] += n1
				accum[keys[c_idx]] += n1 + n2
				accum[keys[d_idx]] += n2
	for i in out.vertices.size():
		var sum: Vector3 = accum[keys[i]]
		if sum.length_squared() > 1e-10:
			out.normals[i] = sum.normalized()
	return out


static func _axis_samples(limit: float, inner: float, segs: int, has_mid := true) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var r := limit - inner
	if r < 1e-4:
		var steps := maxi(2, segs) if has_mid else 1
		for i in steps + 1:
			out.append(lerpf(-limit, limit, float(i) / steps))
		return out
	# Rounded edge on -limit side.
	for i in segs:
		var t := float(i) / segs
		out.append(-inner - r * cos(t * PI * 0.5))
	# Middle stretch: subdivided only when bulging/dimpled, single span when flat.
	var mid := 2 if has_mid else 1
	if inner > 1e-4:
		for i in mid:
			out.append(lerpf(-inner, inner, float(i) / mid))
	# Rounded edge on +limit side.
	for i in segs + 1:
		var t := float(i) / segs
		out.append(inner + r * sin(t * PI * 0.5))
	return out


## A plump, tufted seat or back cushion with piping seams and buttons, strictly inside `size`.
## `on_top` true = seat cushion (buttons/sag on +Y); false = backrest cushion (buttons on +Z).
static func cushion(kit: WornKit, tint: String, size: Vector3, place: Transform3D,
		on_top := true, sag := 0.0, buttons := 2, pipe_tint := "rug_dark", worn_extra := 0.0) -> void:
	var crown := Vector3(0.008, minf(0.022, size.y * 0.16), 0.008) if on_top else Vector3(0.008, 0.008, minf(0.024, size.z * 0.16))
	var radius := minf(0.048, minf(size.x, minf(size.y, size.z)) * 0.34)
	var dimples: Array[Vector2] = []
	if buttons == 1:
		dimples.append(Vector2.ZERO)
	elif buttons >= 2:
		var span := size.x * 0.24
		for i in buttons:
			dimples.append(Vector2(lerpf(-span, span, float(i) / (buttons - 1)), 0.0))
	var face := "y" if on_top else "z"
	var depth := 0.015 if on_top else 0.014
	var worn_by := kit.wear
	var dust_by := kit.dust
	kit.wear = clampf(kit.wear + worn_extra, 0.0, 2.0)
	kit.dust = clampf(kit.dust + worn_extra * 0.5, 0.0, 2.0)
	rounded_box(kit, tint, size, radius, place, 0.62, 0.0, 2, crown, sag, dimples, face, depth, 0.065)
	kit.wear = worn_by
	kit.dust = dust_by
	# Piping cord round the main perimeter seam.
	var pr := 0.0065
	if on_top:
		var ring := _rounded_rect_loop(size.x - 0.022, size.z - 0.022, minf(radius * 0.85, 0.04), size.y * 0.5 - radius * 0.62, "y")
		kit.tube(pipe_tint, pr, ring, place, false, 0.7, 0.0, 4)
	else:
		var ring := _rounded_rect_loop(size.x - 0.022, size.y - 0.022, minf(radius * 0.85, 0.04), size.z * 0.5 - radius * 0.62, "z")
		kit.tube(pipe_tint, pr, ring, place, false, 0.7, 0.0, 4)
	# Tufted buttons nestled in the dimples.
	for d in dimples:
		var btn_place: Transform3D
		if on_top:
			var dip := sag * exp(-(pow(d.x / maxf(size.x * 0.5, 0.01), 2.0) * 3.0))
			var y := size.y * 0.5 - crown.y * pow(d.x / maxf(size.x * 0.5, 0.01), 2.0) - dip - depth * 0.82
			btn_place = place * ShipKit.at(d.x, y, d.y, Vector3(-PI / 2.0, 0, 0))
		else:
			var z := size.z * 0.5 - crown.z * pow(d.x / maxf(size.x * 0.5, 0.01), 2.0) - depth * 0.82
			btn_place = place * ShipKit.at(d.x, d.y, z)
		kit.turned(pipe_tint, [Vector2(0.014, 0), Vector2(0.015, 0.004), Vector2(0.011, 0.008), Vector2(0, 0.009)], btn_place, 0.6, 0.0, 8, true)


## A pinched-seam throw pillow with smooth puffy bulge, corner ears, piping and a center button.
static func throw_pillow(kit: WornKit, tint: String, pipe_tint: String, size: Vector3, place: Transform3D) -> void:
	var shape := _pillow_shape(size, 4)
	kit._add(WornKit.PAINT, shape, place, tint, 0.9, 0.0)
	var ring := _rounded_rect_loop(size.x - 0.014, size.y - 0.014, minf(size.x, size.y) * 0.14, 0.0, "z")
	kit.tube(pipe_tint, 0.007, ring, place, false, 0.9, 0.0, 4)
	for side: float in [-1.0, 1.0]:
		var btn := place * ShipKit.at(0, 0, side * (size.z * 0.5 - 0.024), Vector3(0, 0 if side > 0 else PI, 0))
		kit.turned(pipe_tint, [Vector2(0.017, 0), Vector2(0.018, 0.005), Vector2(0.012, 0.01), Vector2(0, 0.011)], btn, 0.85, 0.0, 8, true)


static func _pillow_shape(size: Vector3, steps: int) -> WornKit.Shape:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var out := WornKit.Shape.new()
	var n := steps * 2
	var keys: Array[Vector3i] = []
	var accum := {}
	for side: float in [1.0, -1.0]:
		var base_idx := out.vertices.size()
		for j in n + 1:
			var v := lerpf(-1.0, 1.0, float(j) / n)
			for i in n + 1:
				var u := lerpf(-1.0, 1.0, float(i) / n)
				var u_eff := u if side > 0.0 else -u
				# Gently pull sides inward slightly so the corners read like soft pillow ears.
				var edge_u := 1.0 - 0.055 * (1.0 - v * v)
				var edge_v := 1.0 - 0.055 * (1.0 - u_eff * u_eff)
				var x := u_eff * hx * edge_u
				var y := v * hy * edge_v
				var env := maxf(0.0, (1.0 - u_eff * u_eff) * (1.0 - v * v))
				var puff := pow(env, 0.52)
				var r2 := u_eff * u_eff + v * v
				var dimple := 0.022 * exp(-r2 * 14.0)
				var z := side * maxf(0.0, hz * puff - dimple)
				out.vertices.append(Vector3(x, y, z))
				out.normals.append(Vector3(0, 0, side))
				out.uvs.append(Vector2(x, y))
				out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
				var key := Vector3i(roundi(x * 10000.0), roundi(y * 10000.0), roundi(z * 10000.0))
				keys.append(key)
				if not accum.has(key):
					accum[key] = Vector3.ZERO
		for j in n:
			for i in n:
				var a := base_idx + j * (n + 1) + i
				var b := a + 1
				var c_idx := a + n + 2
				var d_idx := a + n + 1
				out.indices.append_array([a, c_idx, b, a, d_idx, c_idx])
				var pa := out.vertices[a]
				var pb := out.vertices[b]
				var pc := out.vertices[c_idx]
				var pd := out.vertices[d_idx]
				var n1 := (pb - pa).cross(pc - pa)
				var n2 := (pc - pa).cross(pd - pa)
				accum[keys[a]] += n1 + n2
				accum[keys[b]] += n1
				accum[keys[c_idx]] += n1 + n2
				accum[keys[d_idx]] += n2
	for i in out.vertices.size():
		var sum: Vector3 = accum[keys[i]]
		if sum.length_squared() > 1e-10:
			out.normals[i] = sum.normalized()
	return out


static func _rounded_rect_loop(w: float, h: float, r: float, offset: float, axis: String) -> PackedVector3Array:
	var hx := maxf(0.0, w * 0.5 - r)
	var hy := maxf(0.0, h * 0.5 - r)
	var pts := PackedVector3Array()
	var corners: Array[Vector2] = [Vector2(hx, hy), Vector2(-hx, hy), Vector2(-hx, -hy), Vector2(hx, -hy)]
	for ci in 4:
		var c := corners[ci]
		for k in 3:
			var ang := (ci + float(k) / 2.0) * PI * 0.5
			var p := c + Vector2(cos(ang), sin(ang)) * r
			if axis == "y":
				pts.append(Vector3(p.x, offset, p.y))
			else:
				pts.append(Vector3(p.x, p.y, offset))
	pts.append(pts[0])
	return pts


## A rounded-corner tabletop slab with a brushed metal bumper band around its edge.
## `size` is (width, thickness, depth), centered on `place`.
static func rounded_tabletop(kit: WornKit, top_tint: String, band_tint: String, size: Vector3,
		corner_r: float, place: Transform3D, rivets := true) -> void:
	var r := minf(corner_r, minf(size.x, size.z) * 0.45)
	# Inner top slab fits cleanly inside the metal band with zero coplanar overlap.
	var band_t := 0.012
	var poly := _rounded_rect_2d(size.x - band_t * 2.0, size.z - band_t * 2.0, maxf(0.02, r - band_t), 6)
	kit.prism(top_tint, poly, size.y, place * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0)), PackedVector2Array(), 0.48)
	# Outer metal edge band with rolled lips (band stops clear of the lips so no faces overlap).
	var outer := _rounded_rect_2d(size.x, size.z, r, 6)
	var inner := _rounded_rect_2d(size.x - band_t * 2.0, size.z - band_t * 2.0, maxf(0.02, r - band_t), 6)
	kit.prism(band_tint, outer, maxf(0.008, size.y - 0.016), place * ShipKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0)), inner, 0.38)
	# Smooth rolled lip around top and bottom of the metal band (same 6-seg corners, strictly outside top slab).
	var lip_2d := _rounded_rect_2d(size.x - band_t, size.z - band_t, maxf(0.02, r - band_t * 0.5), 6)
	for sy: float in [-1.0, 1.0]:
		var loop := PackedVector3Array()
		var ly := sy * (size.y * 0.5 - 0.007)  # Below the slab's own top.
		for p in lip_2d:
			loop.append(Vector3(p.x, ly, p.y))
		loop.append(loop[0])
		kit.tube(band_tint, 0.0045, loop, place, false, 0.38, 0.35, 6)
	if rivets:
		var hx := size.x * 0.5
		var hz := size.z * 0.5
		var nx := maxi(2, roundi((size.x - 2.0 * r) / 0.55))
		for i in nx + 1:
			var x := lerpf(-(hx - r), hx - r, float(i) / nx)
			for sz: float in [-1.0, 1.0]:
				kit.bolt(place * ShipKit.at(x, 0, sz * hz, Vector3(0, 0 if sz > 0 else PI, 0)), 0.008, 0.005)
		var nz := maxi(1, roundi((size.z - 2.0 * r) / 0.45))
		for i in nz + 1:
			var z := lerpf(-(hz - r), hz - r, float(i) / nz)
			for sx: float in [-1.0, 1.0]:
				kit.bolt(place * ShipKit.at(sx * hx, 0, z, Vector3(0, sx * PI * 0.5, 0)), 0.008, 0.005)


static func _rounded_rect_2d(w: float, h: float, r: float, segs := 5) -> PackedVector2Array:
	var hx := maxf(0.0, w * 0.5 - r)
	var hy := maxf(0.0, h * 0.5 - r)
	var out := PackedVector2Array()
	var corners: Array[Vector2] = [Vector2(hx, hy), Vector2(-hx, hy), Vector2(-hx, -hy), Vector2(hx, -hy)]
	for ci in 4:
		var c := corners[ci]
		for k in segs:
			var ang := (ci + float(k) / segs) * PI * 0.5
			out.append(c + Vector2(cos(ang), sin(ang)) * r)
	return out


## A striped woven blanket draped softly in folds over a couch backrest.
## `place` is centered on the top of the backrest: X along the couch, Y up, Z forward (+Z front, -Z back).
## Stays within `half_depth + 0.01` in Z and `+0.011` in Y so it fits inside the backrest GrayBlock (+12 mm).
static func draped_blanket(kit: WornKit, stripes: Array[String], width: float, half_depth: float,
		front_drop: float, back_drop: float, place: Transform3D) -> void:
	const THICK := 0.005
	const V_STEPS := 16
	var sw := width / stripes.size()
	var curve_r := 0.032
	var top_y := 0.005
	# Build a smooth centerline profile along `v` strictly inside half_depth + 0.011 m (+12 mm limit).
	var profile := PackedVector2Array()  # (z, y)
	for k in V_STEPS + 1:
		var t := float(k) / V_STEPS
		var pt: Vector2
		if t < 0.36:
			var s := t / 0.36
			pt = Vector2(half_depth + 0.0015, lerpf(-front_drop, -curve_r, s))
		elif t < 0.64:
			var s := (t - 0.36) / 0.28
			var ang := lerpf(0.0, PI, s)
			var flat := maxf(0.0, half_depth - curve_r)
			pt = Vector2(cos(ang) * (flat + curve_r + 0.0015), -curve_r + sin(ang) * (curve_r + top_y))
		else:
			var s := (t - 0.64) / 0.36
			pt = Vector2(-(half_depth + 0.0015), lerpf(-curve_r, -back_drop, s))
		profile.append(pt)
	for si in stripes.size():
		var u0 := -width * 0.5 + si * sw
		var u1 := u0 + sw
		var shape := _blanket_strip(u0, u1, width, profile, THICK)
		kit._add(WornKit.PAINT, shape, place, stripes[si], 0.92, 0.0)
	# Soft woven fringe tassels along both hems.
	var count := 16
	for end_idx: int in [0, V_STEPS]:
		var sign_z := 1.0 if end_idx == 0 else -1.0
		var base_pt := profile[end_idx]
		for i in count:
			var x := lerpf(-width * 0.47, width * 0.47, float(i) / (count - 1))
			var fold := _blanket_fold(x, width, 1.0)
			var drop := 0.030 + 0.007 * sin(i * 2.3)
			var p0 := Vector3(x, base_pt.y + 0.004, base_pt.x + sign_z * fold)
			var p1 := Vector3(x + 0.004 * sin(i * 1.7), base_pt.y - drop, base_pt.x + sign_z * (fold + 0.002))
			kit.tube("wool", 0.0028, [p0, p1], place, false, 0.92, 0.0, 4)


static func _blanket_fold(x: float, width: float, hang: float) -> float:
	var u := x / maxf(width * 0.5, 0.01)
	return hang * (0.0036 * sin(u * 9.5 + 0.4) + 0.0018 * cos(u * 17.0 - 0.7))


static func _blanket_strip(u0: float, u1: float, total_w: float, profile: PackedVector2Array, thick: float) -> WornKit.Shape:
	const U_STEPS := 3
	var nv := profile.size()
	var out := WornKit.Shape.new()
	# Compute profile outward normals in (z, y).
	var pnorm := PackedVector2Array()
	for k in nv:
		var a := profile[maxi(0, k - 1)]
		var b := profile[mini(nv - 1, k + 1)]
		var tan := (b - a).normalized()
		# As k goes front(+z, low) -> top(high) -> back(-z, low), tan goes (0,+1) -> (-1,0) -> (0,-1).
		# Outward normal is (+tan.y, -tan.x): (1,0) on front, (0,1) on top, (-1,0) on back!
		pnorm.append(Vector2(tan.y, -tan.x))
	for side: float in [1.0, -1.0]:
		var base_idx := out.vertices.size()
		for k in nv:
			var t := float(k) / (nv - 1)
			var hang := clampf(absf(t - 0.5) * 2.8 - 0.35, 0.0, 1.0)
			var pn := pnorm[k]
			var pt := profile[k]
			for i in U_STEPS + 1:
				var x := lerpf(u0, u1, float(i) / U_STEPS)
				var fold := _blanket_fold(x, total_w, hang)
				var hem_wave := hang * 0.016 * sin(x * 11.0 + 0.3)
				var off := pn * (fold + (thick * 0.5 if side > 0.0 else -thick * 0.5))
				var pos := Vector3(x, pt.y + off.y + hem_wave, pt.x + off.x)
				out.vertices.append(pos)
				out.normals.append(Vector3(0, pn.y, pn.x) * side)
				out.uvs.append(Vector2(x, t * 0.9))
				out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
		for k in nv - 1:
			for i in U_STEPS:
				var a := base_idx + k * (U_STEPS + 1) + i
				var b := a + 1
				var c_idx := a + U_STEPS + 2
				var d_idx := a + U_STEPS + 1
				if side > 0.0:
					out.indices.append_array([a, c_idx, b, a, d_idx, c_idx])
				else:
					out.indices.append_array([a, b, c_idx, a, c_idx, d_idx])
		# Recompute smooth vertex normals on this side.
		var acc := PackedVector3Array()
		acc.resize((U_STEPS + 1) * nv)
		acc.fill(Vector3.ZERO)
		var tri_start := out.indices.size() - (nv - 1) * U_STEPS * 6
		for ti in range(tri_start, out.indices.size(), 3):
			var i0 := out.indices[ti]
			var i1 := out.indices[ti + 1]
			var i2 := out.indices[ti + 2]
			var fn := (out.vertices[i2] - out.vertices[i0]).cross(out.vertices[i1] - out.vertices[i0])
			acc[i0 - base_idx] += fn
			acc[i1 - base_idx] += fn
			acc[i2 - base_idx] += fn
		for idx in acc.size():
			if acc[idx].length_squared() > 1e-10:
				out.normals[base_idx + idx] = acc[idx].normalized()
	return out


## A woven rug with real thickness, a gently wavy edge, non-overlapping pattern bands
## (no stacked coplanar faces), and a wool fringe on both short ends.
## `place` is on the floor (Y up, X along rug length, Z across rug width).
static func rug(kit: WornKit, size: Vector2, place: Transform3D) -> void:
	const THICK := 0.017
	const SIDES := 32
	# Concentric non-overlapping rings from outside in: [tint, scale_outer, scale_inner, height_extra]
	var bands: Array = [
		["rug_dark", 1.00, 0.91, 0.0],
		["rug", 0.91, 0.78, 0.001],
		["wool", 0.78, 0.72, 0.002],
		["rug", 0.72, 0.52, 0.0015],
		["rug_dark", 0.52, 0.45, 0.002],
		["rug", 0.45, 0.0, 0.0015],
	]
	var loops: Array[PackedVector2Array] = []
	for bi in bands.size():
		var s: float = bands[bi][1]
		loops.append(_wavy_rug_loop(size * s, SIDES, 0.012 * s))
	# Build outer vertical skirt + bevelled top rings so nothing overlaps in the same plane.
	var worn_by := kit.wear
	kit.wear = 0.35
	for bi in bands.size():
		var tint: String = bands[bi][0]
		var top_y := THICK + float(bands[bi][3])
		var outer := loops[bi]
		var has_inner: bool = bands[bi][2] > 0.0
		var inner := loops[bi + 1] if has_inner else PackedVector2Array()
		var shape := _rug_band_shape(outer, inner, top_y, bi == 0)
		kit._add(WornKit.PAINT, shape, place, tint, 0.92, 0.0)
	# Woven cream/wool fringe along both short ends (fuller, soft tassels catching light cleanly).
	var fringe_count := 32
	kit.wear = 0.15
	for side: float in [-1.0, 1.0]:
		for i in fringe_count:
			var t := lerpf(-0.74, 0.74, float(i) / (fringe_count - 1))
			var z := t * size.y * 0.5
			var edge_x := _wavy_rug_edge_x(size, z, side)
			var flen := 0.078 + 0.016 * sin(i * 3.1 + side)
			var skew := 0.010 * cos(i * 2.3 - side)
			var p0 := Vector3(edge_x - side * 0.01, 0.009, z)
			var p1 := Vector3(edge_x + side * flen, 0.006, z + skew)
			kit.tube("letters" if i % 3 == 0 else "wool", 0.0062, [p0, p1], place, false, 0.92, 0.0, 4)
	kit.wear = worn_by


static func _wavy_rug_loop(size: Vector2, sides: int, wave: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var oct := WornKit.octagon(size, minf(size.x, size.y) * 0.16)
	# Sample evenly around the octagon perimeter with smooth gentle edge ripples.
	var perim := 0.0
	var lens := PackedFloat32Array()
	for i in 8:
		var l := oct[i].distance_to(oct[(i + 1) % 8])
		lens.append(l)
		perim += l
	for k in sides:
		var dist := perim * float(k) / sides
		var acc := 0.0
		var pt := oct[0]
		var nrm := Vector2.RIGHT
		for i in 8:
			if dist <= acc + lens[i] or i == 7:
				var f := clampf((dist - acc) / maxf(lens[i], 1e-4), 0.0, 1.0)
				pt = oct[i].lerp(oct[(i + 1) % 8], f)
				var dir := (oct[(i + 1) % 8] - oct[i]).normalized()
				nrm = Vector2(dir.y, -dir.x)
				break
			acc += lens[i]
		var ripple := wave * (sin(k * TAU * 3.0 / sides + 0.4) * 0.65 + cos(k * TAU * 7.0 / sides) * 0.35)
		out.append(pt + nrm * ripple)
	return out


static func _wavy_rug_edge_x(size: Vector2, z: float, side: float) -> float:
	var ripple := 0.012 * (sin(z * 5.2 + side) * 0.65 + cos(z * 11.0) * 0.35)
	return side * (size.x * 0.5 + ripple)


static func _rug_band_shape(outer: PackedVector2Array, inner: PackedVector2Array, top_y: float, skirt: bool) -> WornKit.Shape:
	var out := WornKit.Shape.new()
	var n := outer.size()
	if skirt:
		# Softly bevelled outer edge from deck (0.002) up to top_y.
		for i in n:
			var j := (i + 1) % n
			var a := outer[i]
			var b := outer[j]
			var edge := (b - a).normalized()
			var nrm := Vector3(edge.y, 0.35, -edge.x).normalized()
			var first := out.vertices.size()
			out.vertices.append_array([
				Vector3(a.x, 0.002, a.y),
				Vector3(b.x, 0.002, b.y),
				Vector3(b.x * 0.996, top_y, b.y * 0.996),
				Vector3(a.x * 0.996, top_y, a.y * 0.996),
			])
			for _k in 4:
				out.normals.append(nrm)
				out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
			out.uvs.append_array([a, b, b, a])
			out.indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	if inner.is_empty():
		var center := out.vertices.size()
		out.vertices.append(Vector3(0, top_y, 0))
		out.normals.append(Vector3.UP)
		out.uvs.append(Vector2.ZERO)
		out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
		for i in n:
			var p := outer[i]
			out.vertices.append(Vector3(p.x, top_y, p.y))
			out.normals.append(Vector3.UP)
			out.uvs.append(p)
			out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
		for i in n:
			var a := center + 1 + i
			var b := center + 1 + (i + 1) % n
			out.indices.append_array([center, a, b])
	else:
		for i in n:
			var j := (i + 1) % n
			var oa := outer[i] * (0.996 if skirt else 1.0)
			var ob := outer[j] * (0.996 if skirt else 1.0)
			var ia := inner[i]
			var ib := inner[j]
			var first := out.vertices.size()
			out.vertices.append_array([
				Vector3(oa.x, top_y, oa.y),
				Vector3(ob.x, top_y, ob.y),
				Vector3(ib.x, top_y, ib.y),
				Vector3(ia.x, top_y, ia.y),
			])
			for _k in 4:
				out.normals.append(Vector3.UP)
				out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
			out.uvs.append_array([oa, ob, ib, ia])
			out.indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	return out


## Stencil text bent cleanly around a vertical cylinder of `radius` centered on `place`'s origin,
## facing out along `place`'s +Z at the center of the word.
static func curved_stencil(kit: WornKit, text: String, radius: float, place: Transform3D,
		height := 0.07, tint := "letters") -> void:
	var letters := WornKit._text_shape(text, WornKit.STENCIL_FONT)
	var box := WornKit._text_box(letters)
	var scale := height / box.size.y
	var center := box.get_center()
	var out := WornKit.Shape.new()
	for i in range(0, letters.indices.size(), 3):
		var v0 := (letters.vertices[letters.indices[i]] - center) * scale
		var v1 := (letters.vertices[letters.indices[i + 1]] - center) * scale
		var v2 := (letters.vertices[letters.indices[i + 2]] - center) * scale
		_append_curved_tri(out, v0, v1, v2, radius)
	kit._add(WornKit.DECAL, out, place, tint, 0.75, 0.0, 1.0)


## A name plate (WornKit.name_plate) bent round an upright cylinder of `radius` centered on
## `place`'s origin, its middle out along `place`'s +Z.
static func curved_plate(kit: WornKit, text: String, radius: float, place: Transform3D, width := 0.6, tint := "navy") -> void:
	const HIGH := 0.17
	const THICK := 0.012
	const STEPS := 12
	const RIM := 0.012
	var half := width / radius / 2.0
	var worn_by := kit.wear
	var rusty_by := kit.rust
	kit.wear *= 0.35
	kit.rust *= 0.25
	for i in STEPS:  # Flat strips, close enough to round. Each goes back into the cylinder.
		var angle := lerpf(-half, half, (i + 0.5) / STEPS)
		var wide := 2.0 * (radius + THICK) * tan(half / STEPS)
		var strip := place * Transform3D(Basis(Vector3.UP, angle), Vector3(sin(angle), 0, cos(angle)) * radius)
		kit.plate(tint, Vector2(wide, HIGH), strip * ShipKit.at(0, 0, -0.01), THICK + 0.01)
	var out := radius + THICK
	for side: float in [-1.0, 1.0]:
		var edge := PackedVector3Array()
		for i in STEPS + 1:
			var angle := lerpf(-half, half, float(i) / STEPS)
			edge.append(Vector3(sin(angle) * out, side * (HIGH / 2.0 - 0.004), cos(angle) * out))
		kit.tube("letters", 0.004, edge, place, false, 0.4, 0.0, 6)
		var end := Vector3(sin(side * (half - 0.004 / radius)) * out, 0, cos(side * (half - 0.004 / radius)) * out)
		kit.tube("letters", 0.004, [end - Vector3.UP * (HIGH / 2.0 - 0.004), end + Vector3.UP * (HIGH / 2.0 - 0.004)], place, false, 0.4, 0.0, 6)
		var at := side * (half - (RIM + 0.03) / radius)
		kit.bolt(place * Transform3D(Basis(Vector3.UP, at), Vector3(sin(at), 0, cos(at)) * out), 0.011, 0.006)
	# As big as it fits between the screws.
	var letters := WornKit._text_box(WornKit._text_shape(text.to_upper(), WornKit.STENCIL_FONT))
	var high := minf(HIGH * 0.52, (width - 0.17) * letters.size.y / letters.size.x)
	curved_stencil(kit, text.to_upper(), out + 0.003, place, high, "letters")
	kit.wear = worn_by
	kit.rust = rusty_by


static func _append_curved_tri(out: WornKit.Shape, a: Vector3, b: Vector3, c: Vector3, radius: float) -> void:
	# Subdivide wide horizontal triangles once so long strokes hug the cylinder cleanly.
	var span := maxf(absf(a.x - b.x), maxf(absf(b.x - c.x), absf(c.x - a.x)))
	if span > 0.014:
		var ab := (a + b) * 0.5
		var bc := (b + c) * 0.5
		var ca := (c + a) * 0.5
		_append_curved_tri(out, a, ab, ca, radius)
		_append_curved_tri(out, ab, b, bc, radius)
		_append_curved_tri(out, ca, bc, c, radius)
		_append_curved_tri(out, ab, bc, ca, radius)
		return
	var first := out.vertices.size()
	for v: Vector3 in [a, b, c]:
		var theta := v.x / radius
		var s := sin(theta)
		var cs := cos(theta)
		out.vertices.append(Vector3(radius * s, v.y, radius * cs))
		out.normals.append(Vector3(s, 0.0, cs))
		out.uvs.append(Vector2(v.x, v.y))
		out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
	out.indices.append_array([first, first + 1, first + 2])


## A real bristle dartboard in a round wooden surround: 20 wedges in two colors, double and
## triple rings, double bull, thin metal spider wires, numbers, real darts and missed holes.
## `place` is on the wall panel's face (Z out). Total protrusion <= 0.072 m so it stays under
## 0.12 m from the raw wall (0.047 + 0.071 = 0.118 m).
static func dartboard(kit: WornKit, place: Transform3D) -> void:
	const SURROUND_R := 0.35
	const SURROUND_Z := 0.008
	const BOARD_R := 0.252
	const BOARD_Z := 0.017  # Front face of bristle board (leaves 0.056 m for darts <= 0.119 m total).
	var worn_by := kit.wear
	kit.wear = 0.3
	# Round wooden surround backboard + recessed cork catcher ring.
	kit.turned("umber", [Vector2(SURROUND_R, 0), Vector2(SURROUND_R, SURROUND_Z * 0.7), Vector2(SURROUND_R - 0.012, SURROUND_Z),
		Vector2(0.31, SURROUND_Z), Vector2(0.31, SURROUND_Z - 0.002), Vector2(0, SURROUND_Z - 0.002)], place, 0.65, 0.0, 36)
	kit.turned("pad", [Vector2(0.308, SURROUND_Z - 0.002), Vector2(0.308, SURROUND_Z + 0.001), Vector2(BOARD_R, SURROUND_Z + 0.001)], place, 0.9, 0.0, 36)
	# Board side rim (gun-gray metal band).
	kit.turned("gun", [Vector2(BOARD_R + 0.005, SURROUND_Z), Vector2(BOARD_R + 0.005, BOARD_Z + 0.001),
		Vector2(BOARD_R, BOARD_Z + 0.001), Vector2(BOARD_R, BOARD_Z)], place, 0.48, 0.2, 40)
	# Non-overlapping bristle face rings at z = BOARD_Z: zero coplanar overlap!
	var face := place * ShipKit.at(0, 0, BOARD_Z)
	_disc_sector(kit, "warning", 0.0, 0.011, 0.0, TAU, 20, face)
	_disc_sector(kit, "leaf_dark", 0.011, 0.027, 0.0, TAU, 24, face)
	_disc_sector(kit, "ink", 0.192, BOARD_R, 0.0, TAU, 40, face)
	var rings: Array = [
		[0.027, 0.110, "ink", "cream"],
		[0.110, 0.125, "warning", "leaf_dark"],
		[0.125, 0.177, "ink", "cream"],
		[0.177, 0.192, "warning", "leaf_dark"],
	]
	for w in 20:
		# Wedge 0 ("20") centered straight up (PI/2).
		var a0 := PI * 0.5 - (w + 0.5) * TAU / 20.0
		var a1 := a0 + TAU / 20.0
		var even := (w % 2) == 0
		for ring: Array in rings:
			_disc_sector(kit, ring[2] if even else ring[3], ring[0], ring[1], a0, a1, 3, face)
	# Thin spider wires proud by 2 mm.
	var wire_z := BOARD_Z + 0.0022
	for r: float in [0.011, 0.027, 0.110, 0.125, 0.177, 0.192, 0.238]:
		var loop := PackedVector3Array()
		var segs := 24 if r > 0.1 else 14
		for k in segs + 1:
			var a := TAU * float(k) / segs
			loop.append(Vector3(cos(a) * r, sin(a) * r, wire_z))
		kit.tube("bare", 0.0016, loop, place, false, 0.45, 0.35, 4)
	for w in 20:
		var a := PI * 0.5 - (w + 0.5) * TAU / 20.0
		kit.tube("bare", 0.0015, [Vector3(cos(a) * 0.027, sin(a) * 0.027, wire_z),
			Vector3(cos(a) * 0.192, sin(a) * 0.192, wire_z)], place, false, 0.45, 0.35, 4)
	# All 20 numbers around the black outer band.
	for w in 20:
		var a := PI * 0.5 - w * TAU / 20.0
		var num_at := place * ShipKit.at(cos(a) * 0.221, sin(a) * 0.221, BOARD_Z + 0.0032)
		kit._letters(str(DART_NUMBERS[w]), WornKit.LABEL_FONT, 0.025, 0.038, num_at, "letters")
	# Missed-dart holes scattered on the cork surround and outer ring.
	var holes: Array[Vector2] = [
		Vector2(-0.29, 0.12), Vector2(-0.27, 0.15), Vector2(0.28, 0.16), Vector2(0.30, -0.08),
		Vector2(-0.18, -0.26), Vector2(0.11, 0.28), Vector2(0.05, 0.265), Vector2(-0.08, 0.27),
		Vector2(0.24, -0.21), Vector2(-0.28, -0.14), Vector2(0.29, 0.04), Vector2(-0.03, -0.29),
	]
	for h in holes:
		var hz := SURROUND_Z + 0.0018 if h.length() > BOARD_R else BOARD_Z + 0.0014
		kit.turned("soot", [Vector2(0.005, 0), Vector2(0.005, 0.0016), Vector2(0, 0.0016)], place * ShipKit.at(h.x, h.y, hz), 0.9, 0.0, 8)
	# Three proper darts tilted at readable angles: needle tip, knurled brass barrel, shaft, 4-vane flights!
	_dart(kit, place * ShipKit.at(0.008, 0.118, BOARD_Z, Vector3(0.62, -0.45, 0.0)), "sand")  # Triple 20!
	_dart(kit, place * ShipKit.at(-0.082, -0.032, BOARD_Z, Vector3(0.58, 0.48, 0.0)), "warning")  # Single 8/11
	_dart(kit, place * ShipKit.at(0.278, 0.125, SURROUND_Z + 0.001, Vector3(0.52, 0.42, 0.0)), "petrol")  # Missed into surround!
	kit.wear = worn_by


static func _disc_sector(kit: WornKit, tint: String, r0: float, r1: float, a0: float, a1: float, segs: int, place: Transform3D) -> void:
	var out := WornKit.Shape.new()
	if r0 < 1e-4:
		out.vertices.append(Vector3.ZERO)
		out.normals.append(Vector3.BACK)
		out.uvs.append(Vector2.ZERO)
		out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
		for k in segs + 1:
			var a := lerpf(a0, a1, float(k) / segs)
			var p := Vector2(cos(a), sin(a)) * r1
			out.vertices.append(Vector3(p.x, p.y, 0.0))
			out.normals.append(Vector3.BACK)
			out.uvs.append(p)
			out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
		for k in segs:
			out.indices.append_array([0, k + 2, k + 1])
	else:
		for k in segs + 1:
			var a := lerpf(a0, a1, float(k) / segs)
			var dir := Vector2(cos(a), sin(a))
			for r: float in [r0, r1]:
				var p := dir * r
				out.vertices.append(Vector3(p.x, p.y, 0.0))
				out.normals.append(Vector3.BACK)
				out.uvs.append(p)
				out.uv2s.append(Vector2(WornKit.NO_CREASE, -1.0))
		for k in segs:
			var i := k * 2
			out.indices.append_array([i, i + 3, i + 1, i, i + 2, i + 3])
	kit._add(WornKit.PAINT, out, place, tint, 0.88, 0.0)


static func _dart(kit: WornKit, place: Transform3D, flight_tint: String) -> void:
	# Total length along +Z is 0.058 m; tilted ~44 deg it stays strictly <= 0.116 m off raw wall.
	kit.turned("steel", [Vector2(0.0010, 0.0), Vector2(0.0016, 0.009)], place, 0.38, 0.45, 6)
	kit.turned("brass", [Vector2(0.0018, 0.009), Vector2(0.0054, 0.013), Vector2(0.0056, 0.019),
		Vector2(0.0045, 0.021), Vector2(0.0055, 0.023), Vector2(0.0052, 0.029), Vector2(0.0028, 0.033)], place, 0.4, 0.45, 10)
	kit.turned("ink", [Vector2(0.0028, 0.033), Vector2(0.0022, 0.050), Vector2(0.0, 0.050)], place, 0.5, 0.0, 8)
	# Four crossed flight vanes oriented cleanly along +Z (Basis(RIGHT, +PI/2) maps +Y -> +Z).
	var fin := PackedVector2Array([Vector2(0.0, 0.038), Vector2(0.015, 0.044), Vector2(0.015, 0.057), Vector2(0.003, 0.058), Vector2(0.0, 0.055)])
	for rot: float in [0.0, PI * 0.5]:
		var fplace := place * Transform3D(Basis(Vector3.BACK, rot), Vector3.ZERO)
		for mirror: float in [1.0, -1.0]:
			var shape := PackedVector2Array()
			for p in fin:
				shape.append(Vector2(p.x * mirror, p.y))
			if mirror < 0.0:
				shape.reverse()
			kit.prism(flight_tint, shape, 0.0018, fplace * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), PackedVector2Array(), 0.7)


## A rounded 1950s fridge with feet, rounded doors, chrome-free cast alloy handles, badge,
## and crew notes with chunky magnets, strictly inside `block`.
static func fridge_1950s(kit: WornKit, block: GrayBlock, turn := 0.0) -> void:
	var size := block.size
	var foot_h := 0.075
	var on := block.transform * Transform3D(Basis(Vector3.UP, turn), Vector3.DOWN * size.y * 0.5)
	# Four stubby rounded feet + dark recessed bottom grille.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var fp := on * ShipKit.at(sx * (size.x * 0.5 - 0.11), 0.0, sz * (size.z * 0.5 - 0.11), Vector3(-PI / 2.0, 0, 0))
			kit.turned("rubber", [Vector2(0.042, 0), Vector2(0.042, 0.015), Vector2(0.036, 0.018)], fp, 0.85, 0.0, 12)
			kit.turned("gun", [Vector2(0.036, 0.016), Vector2(0.032, foot_h + 0.01)], fp, 0.55, 0.0, 12)
	kit.block("soot", Vector3(size.x - 0.14, 0.06, size.z - 0.14), on * ShipKit.at(0, foot_h + 0.01, -0.01), 0.85)
	# Main rounded retro body (generous 1950s shoulder radius + soft domed roof crown).
	var body_h := size.y - foot_h - 0.01
	var body_d := size.z - 0.135
	var body_z := -size.z * 0.5 + body_d * 0.5
	var worn_by := kit.wear
	kit.wear = 0.35
	rounded_box(kit, "olive", Vector3(size.x - 0.01, body_h, body_d), 0.125,
		on * ShipKit.at(0, foot_h + body_h * 0.5, body_z), 0.44, 0.0, 3, Vector3(0.012, 0.038, 0.008))
	# Recessed dark rubber gasket around both doors.
	var front_z := body_z + body_d * 0.5
	rounded_box(kit, "rubber", Vector3(size.x - 0.065, body_h - 0.11, 0.032), 0.065,
		on * ShipKit.at(0, foot_h + body_h * 0.5 - 0.01, front_z + 0.004), 0.88, 0.0, 2)
	# Two generously rounded, softly bulging 1950s doors (lower main + upper freezer).
	var door_d := 0.076
	var door_z := front_z + door_d * 0.5 + 0.002
	var lower_h := body_h * 0.60
	var upper_h := body_h * 0.31
	var lower_y := foot_h + 0.055 + lower_h * 0.5
	var upper_y := foot_h + 0.055 + lower_h + 0.026 + upper_h * 0.5
	var door_w := size.x - 0.028
	var door_crown := 0.020
	rounded_box(kit, "olive", Vector3(door_w, lower_h, door_d), 0.072,
		on * ShipKit.at(0, lower_y, door_z), 0.42, 0.0, 3, Vector3(0.006, 0.006, door_crown))
	rounded_box(kit, "olive", Vector3(door_w, upper_h, door_d), 0.072,
		on * ShipKit.at(0, upper_y, door_z), 0.42, 0.0, 3, Vector3(0.006, 0.006, door_crown))
	var face_z := door_z + door_d * 0.5
	# Helper to place things cleanly on the softly curved door front without clipping its bulge.
	var door_z_at := func(dx: float, dy: float, dh: float) -> float:
		var ux := clampf(dx / (door_w * 0.5), -1.0, 1.0)
		var uy := clampf(dy / (dh * 0.5), -1.0, 1.0)
		return face_z - door_crown + door_crown * (1.0 - ux * ux) * (1.0 - uy * uy)
	# Chunky chrome-free 1950s handles (warm cream cast handles with dark gun escutcheons, inside GrayBlock).
	var hx := -door_w * 0.5 + 0.095
	for hspec: Array in [[lower_y + lower_h * 0.24, 0.28, lower_y, lower_h], [upper_y - upper_h * 0.14, 0.19, upper_y, upper_h]]:
		var hy: float = hspec[0]
		var hl: float = hspec[1]
		var hbase: float = door_z_at.call(hx, hy - float(hspec[2]), float(hspec[3])) - 0.006
		var hreach := minf(size.z * 0.5 - 0.022, hbase + 0.044)
		for sy: float in [-1.0, 1.0]:
			kit.turned("gun", [Vector2(0.025, 0), Vector2(0.020, 0.018), Vector2(0.015, 0.020)],
				on * ShipKit.at(hx, hy + sy * hl * 0.40, hbase), 0.58, 0.0, 10)
		var bar := PackedVector3Array([
			Vector3(hx, hy - hl * 0.42, hbase + 0.006),
			Vector3(hx, hy - hl * 0.34, hreach),
			Vector3(hx, hy, hreach + 0.004),
			Vector3(hx, hy + hl * 0.34, hreach),
			Vector3(hx, hy + hl * 0.42, hbase + 0.006),
		])
		kit.tube("cream", 0.015, bar, on, true, 0.52, 0.0, 10)
	# Vintage rounded enamel badge on upper door with trim wings.
	var badge_y := upper_y + upper_h * 0.20
	var badge_z: float = door_z_at.call(0.04, badge_y - upper_y, upper_h)
	var badge_at := on * ShipKit.at(0.04, badge_y, badge_z + 0.002)
	kit.prism("alloy", _rounded_rect_2d(0.32, 0.020, 0.008, 4), 0.004, badge_at * ShipKit.at(0, 0, 0.002), PackedVector2Array(), 0.55)
	kit.prism("alloy", _rounded_rect_2d(0.25, 0.068, 0.026, 5), 0.004, badge_at * ShipKit.at(0, 0, 0.006), PackedVector2Array(), 0.55)
	kit.prism("cream", _rounded_rect_2d(0.225, 0.050, 0.020, 5), 0.004, badge_at * ShipKit.at(0, 0, 0.010), PackedVector2Array(), 0.45)
	kit._letters("COLDER", WornKit.STENCIL_FONT, 0.028, 0.18, badge_at * ShipKit.at(0, 0, 0.015), "ink")
	# Crew notes held by chunky domed magnets (following the door curve with >= 4 mm clearance).
	var notes: Array = [
		[0.06, upper_y - 0.04, 0.16, 0.10, "NOT YOURS", "warning", upper_y, upper_h],
		[0.17, lower_y + 0.17, 0.12, 0.14, "", "petrol", lower_y, lower_h],
		[-0.02, lower_y + 0.05, 0.19, 0.11, "EAT ME FIRST", "sand", lower_y, lower_h],
		[0.14, lower_y - 0.14, 0.11, 0.10, "MILK?", "oxide", lower_y, lower_h],
	]
	for n: Array in notes:
		var nx: float = n[0]
		var ny: float = n[1]
		var nz: float = door_z_at.call(nx, ny - float(n[6]), float(n[7])) + 0.006
		var nplace := on * ShipKit.at(nx, ny, nz, Vector3(0, 0, nx * 0.4 - 0.03))
		kit.sticker(Vector2(n[2], n[3]), nplace, "paper" if n[4] else "letters", n[4])
		kit.turned(n[5], [Vector2(0.015, 0), Vector2(0.015, 0.007), Vector2(0.011, 0.012), Vector2(0, 0.013)],
			nplace * ShipKit.at(0, n[3] * 0.36, 0.002), 0.5, 0.0, 12, true)
	kit.wear = worn_by
