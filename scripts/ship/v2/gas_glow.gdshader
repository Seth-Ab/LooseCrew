// The gas in the Jerry-Rig v2's fuel cells: slow swirls made of a few broad waves that bend
// each other. There's no noise in it and no edge, so nothing in it can flicker.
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
	float v = local.y * 3.2;
	float t = TIME * 0.55;
	float a = sin(u * 2.0 + 2.2 * sin(v * 0.9 - t * 0.7) + t * 0.4);
	float b = sin(v * 1.7 - t + 1.9 * sin(u * 3.0 + v * 0.55 + a));
	float c = sin(u + v * 0.8 - t * 0.6 + 1.8 * a + 1.6 * b);
	ALBEDO = mix(dark, light, smoothstep(-0.75, 0.95, c));
	ALBEDO += light * 0.25 * smoothstep(0.55, 1.0, b * a);
}
