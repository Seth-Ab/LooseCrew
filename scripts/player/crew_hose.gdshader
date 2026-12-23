shader_type spatial;
// A crew member's arm or leg: a tube bent along a curve from `start` through
// `bend` to `end`, so it has no elbow and can stretch. The mesh is a unit grid
// (UV.x along the limb, UV.y around it) and never changes. crew_body.gd sets
// the uniforms each frame.

uniform vec3 color : source_color = vec3(1.0);
uniform vec3 start;
uniform vec3 bend;
uniform vec3 end = vec3(0.0, -1.0, 0.0);
// Perpendicular to the plane the limb bends in.
uniform vec3 across = vec3(1.0, 0.0, 0.0);
uniform float start_radius = 0.07;
uniform float end_radius = 0.05;
// How much a stretched limb narrows in the middle, 1 for not at all.
uniform float thin = 1.0;

void vertex() {
	float u = UV.x;
	float w = 1.0 - u;
	vec3 center = start * w * w + bend * 2.0 * u * w + end * u * u;
	vec3 along = normalize((bend - start) * w + (end - bend) * u);
	vec3 side = normalize(cross(across, along));
	float angle = UV.y * TAU;
	vec3 out_dir = side * cos(angle) + across * sin(angle);
	float radius = mix(start_radius, end_radius, u) * mix(1.0, thin, sin(u * PI) * 0.8 + 0.2);
	VERTEX = center + out_dir * radius;
	NORMAL = out_dir;
}

void fragment() {
	ALBEDO = color;
	ROUGHNESS = 0.92;
}
