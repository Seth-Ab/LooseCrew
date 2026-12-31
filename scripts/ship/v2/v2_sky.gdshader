shader_type spatial;
// The dark behind the stars, with a thin band of dust across it. It goes with the camera.
render_mode unshaded, cull_front, fog_disabled, depth_draw_never, shadows_disabled;

varying vec3 way;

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
	way = VERTEX;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + VERTEX, 1.0);
}

void fragment() {
	vec3 d = normalize(way);
	float band = exp(-pow(dot(d, normalize(vec3(0.25, 0.9, 0.35))) * 3.2, 2.0));
	float cloud = noise(d * 4.0) * 0.55 + noise(d * 9.0) * 0.3 + noise(d * 23.0) * 0.15;
	ALBEDO = vec3(0.0022, 0.0028, 0.005) + vec3(0.012, 0.010, 0.014) * band * smoothstep(0.35, 0.85, cloud);
}
