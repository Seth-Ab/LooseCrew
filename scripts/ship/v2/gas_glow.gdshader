// The gas in the Jerry-Rig v2's fuel cells and under-grate conduits: slow luminous swirls made
// of broad waves that bend each other. Zero noise, so nothing can flicker, and casts no shadow.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 dark : source_color;
uniform vec3 light : source_color;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// Round the cell (whole waves only, so that they meet behind) and up it.
	float u = atan(local.x, local.z);
	float v = local.y * 2.4;
	float t = TIME * 0.55;
	float a = sin(u * 2.0 + 1.0 * sin(v * 0.9 - t * 0.7) + t * 0.4);
	float b = sin(v * 1.7 - t + 0.8 * sin(u * 2.0 + v * 0.55 + a));
	float c = sin(u + v * 0.8 - t * 0.6 + 0.9 * a + 0.8 * b);
	vec3 gas = mix(dark, light, smoothstep(-1.25, 1.35, c));
	gas += light * 0.42 * smoothstep(0.15, 1.05, b * a);
	// You look through more of it in the middle than at the edges, so it glows hottest at its heart.
	float through = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = gas * mix(0.55, 2.15, through * through);
}
