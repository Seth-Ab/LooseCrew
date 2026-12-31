// Round oscilloscope trace for the comms room: soft green phosphor glow, faint
// graticule lines, and a smooth modulated carrier wave driven by `phase`.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 trace_color : source_color;
uniform vec3 back_color : source_color;
uniform float phase = 0.0;
uniform float level = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	float mask = 1.0 - smoothstep(0.92, 0.99, r);

	// Faint phosphor graticule grid.
	vec2 g = abs(fract(p * 3.0 + 0.5) - 0.5);
	float grid = (1.0 - smoothstep(0.018, 0.045, min(g.x, g.y))) * 0.20;
	float axis = (1.0 - smoothstep(0.012, 0.032, min(abs(p.x), abs(p.y)))) * 0.26;

	// Modulated radio carrier wave (flattens gently when level drops in alarm).
	float env = 0.34 + 0.20 * sin(p.x * 2.4 - phase * 1.1) * cos(phase * 0.45);
	float wave = (sin(p.x * 11.0 - phase * 4.2) * 0.65 + sin(p.x * 19.0 + phase * 2.6) * 0.35) * env * level;
	float d = abs(p.y - wave);
	float core = exp(-d * d * 240.0);
	float halo = exp(-d * d * 28.0) * 0.42;

	// Secondary faint harmonic trace.
	float wave2 = sin(p.x * 6.0 + phase * 1.8) * 0.22 * level;
	float d2 = abs(p.y - wave2);
	float sub = exp(-d2 * d2 * 140.0) * 0.28;

	float glow = (core * 1.35 + halo + sub) * mix(0.28, 1.0, level);
	float bg = (0.10 + (grid + axis) * 0.55) * mix(0.35, 1.0, level);
	vec3 col = back_color * 0.14 + trace_color * (bg + glow * 1.45);
	ALBEDO = col * mask;
}
