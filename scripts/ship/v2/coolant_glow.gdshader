// Glowing coolant liquid behind the coolant room's sight window and level tubes:
// slow broad teal convection waves driven by `phase`, with no noise or hard edges.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 dark_color : source_color;
uniform vec3 light_color : source_color;
uniform float phase = 0.0;
uniform float level = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float t = phase * 0.65;
	float a = sin(p.x * 2.6 + 0.9 * sin(p.y * 2.2 - t * 0.8) + t * 0.4);
	float b = sin(p.y * 3.1 - t * 1.15 + 0.8 * sin(p.x * 2.4 + p.y * 1.3 + a));
	float c = sin(p.x * 1.5 + p.y * 2.0 - t * 0.7 + 0.85 * a + 0.75 * b);
	vec3 col = mix(dark_color * 0.55, light_color * 1.15, smoothstep(-1.1, 1.25, c));
	col += light_color * 0.55 * smoothstep(0.10, 1.05, a * b);
	// Brighter in the middle of the window, darker near the iron bezel rim.
	float center = clamp(1.0 - dot(p, p) * 0.48, 0.30, 1.0);
	ALBEDO = col * mix(0.30, 1.85, level) * center;
}
