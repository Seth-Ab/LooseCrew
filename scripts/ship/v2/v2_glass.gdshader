shader_type spatial;
// A window's clear glass: a faint tint, a little dirt toward the rim and a soft reflection.
// UV.x is 0 in a pane's middle and 1 at its rim.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

varying vec3 at;

float hash(vec3 p) {
	uvec3 v = uvec3(ivec3(p) + 1000) * uvec3(1597334673u, 3812015801u, 2798796415u);
	uint n = (v.x ^ v.y ^ v.z) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grime = noise(at * 7.0) * 0.6 + noise(at * 19.0) * 0.4;
	float dirt = smoothstep(0.55, 1.0, UV.x + (grime - 0.5) * 0.35) * (0.4 + 0.6 * grime);
	float glance = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	// Two wide soft streaks, as a lamp in the room would leave.
	float streak = dot(at, vec3(0.83, 1.0, 0.71)) * 0.7;
	float gleam = pow(0.5 + 0.5 * sin(streak * 2.3), 14.0) * 0.6 + pow(0.5 + 0.5 * sin(streak * 3.7 + 2.0), 22.0) * 0.4;
	float sheen = 0.014 * gleam + 0.07 * glance;
	float alpha = 0.03 + 0.22 * dirt + sheen;
	ALBEDO = mix(vec3(0.05, 0.09, 0.10), vec3(0.10, 0.075, 0.05), dirt) * (0.03 + 0.22 * dirt) / alpha
			+ vec3(0.85, 0.72, 0.56) * sheen / alpha;
	ALPHA = alpha;
}
