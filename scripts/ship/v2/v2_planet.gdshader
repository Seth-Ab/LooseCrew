shader_type spatial;
// The place the ship is at: a banded orange world, lit from one side. It goes with the camera.
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 centre = vec3(200.0, 40.0, -300.0);
uniform float radius = 130.0;

varying vec3 own;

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
	own = normalize(VERTEX);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + centre + own * radius, 1.0);
}

void fragment() {
	vec3 n = normalize(own);
	float swirl = noise(n * 3.0) * 0.65 + noise(n * 8.0) * 0.35;
	float lat = dot(n, normalize(vec3(0.3, 0.92, 0.2))) * 9.0 + (swirl - 0.5) * 2.6;
	float a = 0.5 + 0.5 * sin(lat * 1.9);
	float b = 0.5 + 0.5 * sin(lat * 4.3 + 1.7);
	vec3 ground = mix(vec3(0.16, 0.05, 0.035), vec3(0.42, 0.17, 0.07), a);
	ground = mix(ground, vec3(0.62, 0.40, 0.20), b * a * 0.8);
	ground *= 0.82 + 0.36 * noise(n * 19.0);
	float sun = dot(n, normalize(vec3(-0.8, 0.45, 0.4)));
	float lit = smoothstep(-0.12, 0.75, sun);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - (CAMERA_POSITION_WORLD + centre + n * radius));
	float rim = pow(1.0 - clamp(dot(n, to_eye), 0.0, 1.0), 3.0);
	ALBEDO = ground * (0.01 + 0.34 * lit * lit) + vec3(0.62, 0.26, 0.07) * rim * (0.08 + 0.9 * lit);
}
