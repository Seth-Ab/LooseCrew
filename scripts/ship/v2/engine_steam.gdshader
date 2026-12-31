// Soft rising steam from an engine-room relief valve: broad smooth waves with no noise,
// so it never flickers and casts no shadow.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color;
uniform float opacity = 0.34;

void fragment() {
	vec2 uv = UV;
	float t = TIME * 1.35;
	// Plume widens gently as it rises from the nozzle (uv.y = 0 at base, 1 at top).
	float spread = mix(0.22, 0.92, pow(uv.y, 0.72));
	float dx = (uv.x - 0.5) * 2.0;
	float sway = 0.14 * sin(uv.y * 4.5 - t * 1.1) * uv.y;
	float radial = clamp(1.0 - abs(dx - sway) / spread, 0.0, 1.0);
	radial = smoothstep(0.0, 1.0, radial);
	float puff_a = 0.5 + 0.5 * sin(uv.y * 7.5 - t * 1.9 + dx * 2.2);
	float puff_b = 0.5 + 0.5 * sin(uv.y * 12.0 - t * 2.7 - dx * 2.8 + puff_a * 1.4);
	float wisp = mix(0.45, 1.0, puff_a * 0.6 + puff_b * 0.4);
	float vertical = smoothstep(0.0, 0.12, uv.y) * smoothstep(1.0, 0.25, uv.y);
	ALBEDO = tint;
	ALPHA = radial * vertical * wisp * opacity;
}
