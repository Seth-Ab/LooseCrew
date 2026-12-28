shader_type spatial;
render_mode unshaded, shadows_disabled;
// The contract terminal's tube: soft edges, faint scan lines and round corners.

uniform sampler2D screen : source_color, filter_linear, repeat_disable;
uniform float aspect = 1.535;
uniform float corner = 0.06;
uniform float lines = 176.0;

void fragment() {
	vec2 inside = abs(UV - 0.5) * vec2(aspect, 1.0) - (vec2(aspect, 1.0) * 0.5 - corner);
	if (length(max(inside, 0.0)) + min(max(inside.x, inside.y), 0.0) > corner) {
		discard;
	}
	// The picture has no mipmaps, so average what one pixel covers from afar.
	vec2 across = dFdx(UV) / 3.0;
	vec2 down = dFdy(UV) / 3.0;
	vec3 color = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			color += texture(screen, UV + across * float(i) + down * float(j)).rgb;
		}
	}
	color /= 9.0;
	// Scan lines fade out before they're too fine to draw.
	float fine = clamp(1.0 - fwidth(UV.y * lines) * 2.0, 0.0, 1.0);
	color *= 1.0 - 0.16 * fine * (0.5 + 0.5 * cos(UV.y * lines * TAU));
	vec2 edge = UV * (1.0 - UV) * 4.0;
	color *= mix(0.6, 1.0, smoothstep(0.0, 0.3, edge.x * edge.y));
	ALBEDO = color;
}
