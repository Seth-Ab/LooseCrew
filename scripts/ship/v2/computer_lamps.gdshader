// Mainframe register lamp matrix for the computer room: rows of small recessed
// indicator lamps behind dark glass, blinking in calm binary and shift patterns.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 c_cool : source_color;
uniform vec3 c_amber : source_color;
uniform vec3 c_work : source_color;
uniform vec3 c_back : source_color;
uniform float phase = 0.0;
uniform float level = 1.0;

void fragment() {
	vec2 grid = vec2(16.0, 8.0);
	vec2 cell = floor(UV * grid);
	vec2 f = fract(UV * grid) - vec2(0.5);

	// Soft rectangular lens inside each recessed cell (crisp dark bezel, zero flicker).
	vec2 lens_d = abs(f) - vec2(0.24, 0.19);
	float inside = 1.0 - smoothstep(0.0, 0.07, max(lens_d.x, lens_d.y));

	// Calm deterministic mainframe register patterns per row.
	float row = cell.y;
	float col_i = cell.x;
	float tick = floor(phase * (1.2 + mod(row, 3.0) * 0.45));
	float smooth_t = fract(phase * (1.2 + mod(row, 3.0) * 0.45));
	float blend = smoothstep(0.0, 0.25, smooth_t);

	// Binary counter on upper rows, calm shift register / wave on lower rows.
	float bit_a = step(0.5, fract(floor((tick + row * 5.0) / exp2(mod(col_i, 6.0))) * 0.5));
	float bit_b = step(0.5, fract(floor((tick - 1.0 + row * 5.0) / exp2(mod(col_i, 6.0))) * 0.5));
	float bin_lit = mix(bit_b, bit_a, blend);

	float wave_lit = smoothstep(0.15, 0.65, sin(col_i * 0.65 - phase * 1.4 + row * 1.35) * cos(col_i * 0.31 + phase * 0.55 + row * 0.7));
	float lit = (row >= 4.0) ? bin_lit : wave_lit;

	// Subtle per-row lamp tint: mostly cool pale, with amber register row and green status row.
	vec3 tint = c_cool;
	if (abs(row - 2.0) < 0.5 || abs(row - 6.0) < 0.5) {
		tint = c_amber;
	} else if (abs(row - 0.0) < 0.5) {
		tint = c_work;
	}

	float bright = mix(0.06, 1.18, lit) * mix(0.24, 1.0, level);
	vec3 col = c_back * 0.08 + tint * inside * bright;
	ALBEDO = col;
}
