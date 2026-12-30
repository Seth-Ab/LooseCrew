// The Jerry-Rig's worn paint: metal() in docs/design/jerry-rig-exterior/hull.js.
// jerry_rig_hull.gd sets the uniforms and gives each vertex its paint (COLOR), its
// place on the plating in meters (UV: along the hull, then round it, PLATING for each
// side) and whether it has plates and the white band (UV2).
//
// Everything comes from the hull's own coordinates and whole-number hashes, so it's
// the same on every graphics card. Whatever gets smaller than a pixel fades out
// instead of flickering: `pixel` is how many meters one covers.

uniform float wear : hint_range(0.0, 1.0) = 0.5;
uniform vec3 accent : source_color;
uniform vec3 bare : source_color;
uniform vec3 name_paint : source_color;
uniform sampler2D name_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 name_at;  // The name's middle, on the starboard wall.
uniform vec2 name_size;
uniform float name_deep = 0.01;  // How far the skin under the name may be from name_at.x.
uniform float soot_from = 9.0;  // The soot toward the stern starts here (z),
uniform float soot_to = 14.5;  // and is full here.
uniform float seam_width = 0.02;

const float PLATING = 16.9;
const float PLATE_HIGH = 2.05;
const float PLATE_LONG = 2.7;

varying vec3 at;
varying vec3 paint;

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

// `pixel` is in the same units as `p`.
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

float layers(vec3 p, float pixel) {
	return 0.5 * noise(p, pixel) + 0.27 * noise(p * 2.1 + 3.0, pixel * 2.1)
			+ 0.15 * noise(p * 4.3 + 7.0, pixel * 4.3) + 0.08 * noise(p * 8.7 + 1.0, pixel * 8.7);
}

// How much of a pixel is over `edge`, for a value that ramps up over `ramp`.
float over(float edge, float ramp, float value) {
	return smoothstep(-0.5, 0.5, (value - edge) / max(ramp, fwidth(value) * 1.5));
}

// A dark line where `away` is 0, `strength` thinner than a pixel.
float line(float away, float width, float pixel) {
	return (1.0 - smoothstep(0.4 * width, width + pixel, away)) * clamp(1.75 * width / (pixel + 0.001), 0.0, 1.0);
}

float stripe(float from, float to, float z, float pixel) {
	return clamp((min(z - from, to - z)) / max(pixel, 0.001) + 0.5, 0.0, 1.0);
}

void vertex() {
	at = VERTEX;
	paint = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

void fragment() {
	float pixel = length(fwidth(at));
	float plated = UV2.x;
	vec3 color = mix(paint, accent, UV2.y * max(stripe(8.7, 10.3, at.z, pixel), stripe(8.1, 8.35, at.z, pixel)));

	// Seams line up from belly to roof like real frames. Some plates are two long.
	float side = floor(UV.y / PLATING);
	vec2 on = vec2((UV.x + 0.55 * sin(UV.x * 0.9)) / PLATE_LONG, (UV.y - side * PLATING) / PLATE_HIGH);
	ivec3 plate = ivec3(int(floor(on.x)), int(floor(on.y) + side * 7.0), 0);
	vec2 part = fract(on);
	bool joins_last = hash(plate + ivec3(0, 0, 1)) < 0.34;
	bool joins_next = hash(plate + ivec3(1, 0, 1)) < 0.34;
	float end = min(joins_last ? 9.0 : part.x, joins_next ? 9.0 : 1.0 - part.x) * PLATE_LONG;
	float seam = min(end, min(part.y, 1.0 - part.y) * PLATE_HIGH);
	float lines = line(seam, seam_width, pixel);
	if (hash(plate + ivec3(0, 0, 2)) > 0.8) {
		vec2 hatch = abs((part - 0.5) * vec2(PLATE_LONG, PLATE_HIGH)) - vec2(0.62, 0.42);
		lines = max(lines, 0.7 * line(abs(max(hatch.x, hatch.y)), 0.016, pixel));
	}
	lines *= plated;

	// Each plate's own shade, and a few that came from somewhere else.
	if (joins_last) {
		plate.x -= 1;
	}
	float inside = plated * smoothstep(0.0, max(pixel, 0.001), seam);
	color *= 1.0 + (hash(plate + ivec3(0, 0, 3)) - 0.5) * mix(0.05, 0.17, wear) * inside;
	if (hash(plate + ivec3(0, 0, 8)) < 0.09 * wear) {
		color = mix(color, vec3(dot(color, vec3(0.33))) * 0.62 + vec3(0.014, 0.008, 0.005), 0.75 * inside);
	}

	// The name is a coat of paint like the rest, flaking off faster.
	float letters = 0.0;
	vec2 spot = vec2(0.5 - sign(at.x) * (at.z - name_at.z) / name_size.x, 0.5 - (at.y - name_at.y) / name_size.y);
	float mask = texture(name_mask, spot).a;
	float flakes = layers(at * 5.0 + 23.0, pixel * 5.0);
	float flaked = over(0.8 - 0.2 * wear, 0.03, flakes);
	if (abs(abs(at.x) - name_at.x) < name_deep && plated > 0.5) {
		letters = mask * (1.0 - 0.9 * flaked * step(0.05, wear));
		color = mix(color, name_paint, letters);
	}

	// Streaks down the sides, patches of grime, and soot toward the stern.
	float grime = layers(at * 0.55, pixel * 0.55);
	float across = at.z + at.x;
	float streaks = noise(vec3(across * 3.2, at.y * 0.45, 2.0), pixel * 3.2) * noise(vec3(across * 9.0, at.y * 0.8, 5.0), pixel * 9.0);
	float dirt = clamp((smoothstep(0.42, 0.72, grime) * 0.42 + smoothstep(0.22, 0.6, streaks) * 0.5) * wear, 0.0, 1.0);
	dirt = max(dirt, smoothstep(soot_from, soot_to, at.z + grime * 3.0) * 0.5 * wear);
	color = mix(color, color * vec3(0.42, 0.39, 0.35), dirt);

	// Chips down to the metal, mostly along the seams.
	float edge = (1.0 - smoothstep(0.0, 0.16, seam)) * plated;
	float chips = over(0.7875, 0.025, layers(at * 3.4, pixel * 3.4) + edge * 0.12 + wear * 0.09 - 0.02) * step(0.05, wear);
	color = mix(color, bare, chips * 0.85);

	ALBEDO = color * (1.0 - 0.55 * lines);
	ROUGHNESS = clamp(0.72 + dirt * 0.25 - chips * 0.2, 0.2, 1.0);
	METALLIC = chips * 0.3;
}
