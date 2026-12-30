shader_type spatial;
// Worn painted armor plates for the Jerry-Rig v2 hull, out of the interior haze.
// 3D plates supply per-plate local UVs in UV (0..1 across each plate face),
// UV2.x = 1.0 where the painted ship name may land,
// UV2.y = per-plate seam/wear variation (0 = non-plate, 0.4..1.0 = plate with varied edge weight).
render_mode fog_disabled;

uniform float wear : hint_range(0.0, 1.0) = 0.5;
uniform vec3 accent : source_color;
uniform vec3 bare : source_color;
uniform vec3 name_paint : source_color;
uniform sampler2D name_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 name_at;
uniform vec2 name_size;
uniform float name_deep = 0.85;
uniform float soot_from = 17.5;
uniform float soot_to = 27.0;
uniform float seam_width = 0.035;

varying vec3 at;
varying vec3 paint;
varying vec3 world_n;

float hash(ivec3 p) {
	uvec3 v = uvec3(p) * 1664525u + 1013904223u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	return float(v.z >> 8u) / 16777216.0;
}

float noise(vec3 p, float pixel) {
	float shown = 1.0 - smoothstep(0.45, 1.0, pixel);
	if (shown <= 0.0) {
		return 0.5;
	}
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float near = mix(mix(hash(i), hash(i + ivec3(1, 0, 0)), f.x),
			mix(hash(i + ivec3(0, 1, 0)), hash(i + ivec3(1, 1, 0)), f.x), f.y);
	float far = mix(mix(hash(i + ivec3(0, 0, 1)), hash(i + ivec3(1, 0, 1)), f.x),
			mix(hash(i + ivec3(0, 1, 1)), hash(i + ivec3(1, 1, 1)), f.x), f.y);
	return mix(0.5, mix(near, far, f.z), shown);
}

float fbm(vec3 p, float pixel) {
	return 0.52 * noise(p, pixel)
		+ 0.28 * noise(p * 2.13 + 3.7, pixel * 2.13)
		+ 0.14 * noise(p * 4.37 + 7.1, pixel * 4.37)
		+ 0.06 * noise(p * 8.91 + 1.3, pixel * 8.91);
}

float over(float edge, float ramp, float value) {
	return smoothstep(-0.5, 0.5, (value - edge) / max(ramp, fwidth(value) * 1.5));
}

void vertex() {
	at = VERTEX;
	world_n = NORMAL;
	paint = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

void fragment() {
	float pixel = length(fwidth(at));
	float allow_name = UV2.x;
	float plate_weight = UV2.y;
	float is_plate = step(0.05, plate_weight);
	vec3 color = paint;

	// Two smooth bow stripes in `accent` paint just aft of the cockpit hood,
	// sweeping cleanly diagonally up the flanks and smoothly straight across the roof.
	if (is_plate > 0.5 && at.z > -21.25 && at.z < -15.65 && at.y > 2.95) {
		float dy = max(0.0, 7.15 - at.y);
		float smooth_drop = dy * smoothstep(0.0, 1.4, dy);
		float z_slant = at.z + smooth_drop * 0.42 - 0.55;
		float b1 = smoothstep(-20.35 - pixel, -20.35 + pixel, z_slant) * (1.0 - smoothstep(-19.20 - pixel, -19.20 + pixel, z_slant));
		float b2 = smoothstep(-18.75 - pixel, -18.75 + pixel, z_slant) * (1.0 - smoothstep(-18.30 - pixel, -18.30 + pixel, z_slant));
		float bow_stripe = max(b1, b2);
		color = mix(color, accent, bow_stripe);
	}

	// Fine hammered paint grain (subtle variation, no muddy blotches).
	float grain = fbm(at * 2.0, pixel * 2.0);
	color *= 1.0 + (grain - 0.5) * 0.08 * wear;

	// Varied edge wear & subtle light-catching bevel highlight per 3D plate.
	float edge_d = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float edge_band = (1.0 - smoothstep(0.0, 0.09, edge_d)) * is_plate;
	float border_dark = (1.0 - smoothstep(0.0, 0.018, edge_d)) * plate_weight;
	float border_catch = smoothstep(0.012, 0.036, edge_d) * (1.0 - smoothstep(0.036, 0.085, edge_d)) * plate_weight;
	color *= 1.0 - 0.12 * border_dark + 0.05 * border_catch;

	// Vertical rust & grime streaks running down from top plate seams, vents, and fittings.
	float side_factor = 1.0 - smoothstep(0.55, 0.92, abs(world_n.y));
	float streak_fine = noise(vec3(at.z * 3.8 + at.x * 2.1, at.y * 0.28, 4.0), pixel * 3.8)
			* noise(vec3(at.z * 10.5 + at.x * 6.5, at.y * 0.55, 9.0), pixel * 10.5);
	float from_top_seam = (1.0 - smoothstep(0.0, 0.65, 1.0 - UV.y)) * is_plate;
	float rust_streak = smoothstep(0.24, 0.58, streak_fine) * (0.20 + 0.80 * from_top_seam) * side_factor * wear;
	// Extra weathering streaks around the upper vent & window belt (y = 3.5..6.8) and aft vent housing.
	float vent_zone = smoothstep(2.6, 3.6, at.y) * (1.0 - smoothstep(6.6, 7.6, at.y));
	float aft_vent = smoothstep(10.5, 12.2, at.z) * (1.0 - smoothstep(20.5, 22.0, at.z)) * smoothstep(2.8, 4.6, at.y);
	float rust_amt = clamp(rust_streak * (0.48 + 0.45 * vent_zone + 0.55 * aft_vent), 0.0, 0.62);
	vec3 rust_tint = color * vec3(0.58, 0.40, 0.27);
	color = mix(color, rust_tint, rust_amt);

	// Exhaust soot washing over the stern hull & around the aft engine cowls and vents.
	float stern_soot = smoothstep(soot_from, soot_to, at.z + (grain - 0.5) * 3.2) * 0.56 * wear;
	float roof_soot = smoothstep(11.0, 18.0, at.z) * smoothstep(0.5, 0.9, world_n.y) * (1.0 - smoothstep(1.5, 4.8, abs(at.x))) * 0.28 * wear;
	float soot = clamp(stern_soot + roof_soot + aft_vent * 0.16 * wear, 0.0, 0.72);
	color = mix(color, color * vec3(0.32, 0.30, 0.28), soot);

	// The ship's name projected cleanly onto the lower hull plates (mask untouched).
	vec2 spot = vec2(0.5 - sign(at.x) * (at.z - name_at.z) / name_size.x, 0.5 - (at.y - name_at.y) / name_size.y);
	float mask = texture(name_mask, spot).a;
	float flakes = fbm(at * 5.2 + 23.0, pixel * 5.2);
	float flaked = over(0.85 - 0.12 * wear, 0.03, flakes);
	if (abs(abs(at.x) - name_at.x) < name_deep && allow_name > 0.5 && spot.x >= 0.0 && spot.x <= 1.0 && spot.y >= 0.0 && spot.y <= 1.0) {
		float letters = mask * (1.0 - 0.72 * flaked * step(0.05, wear));
		color = mix(color, name_paint, letters);
	}

	// Metallic paint chips concentrated along plate edges.
	float chip_n = fbm(at * 4.4 + 11.0, pixel * 4.4);
	float chips = over(0.81, 0.025, chip_n + edge_band * 0.16 * plate_weight + wear * 0.06 - 0.04) * step(0.05, wear);
	color = mix(color, bare, chips * 0.78);

	ALBEDO = color;
	ROUGHNESS = clamp(0.60 + soot * 0.28 + rust_amt * 0.18 - chips * 0.26 - border_catch * 0.08, 0.22, 0.96);
	METALLIC = clamp(0.06 + chips * 0.44, 0.0, 0.65);
}
