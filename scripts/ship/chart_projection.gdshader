shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never;
// Holographic projection shader:
// UV.x > 0.5: solid-looking see-through 3D shapes (planets, sun, ship hull) with bright Fresnel
//             rim glow and fine horizontal scan lines (hologram-1.png & hologram-2.png).
// UV.x <= 0.5: thin lines of light (orbits, lanes, plotted course) with scan shimmer & flicker.

varying float v_is_3d;
varying float v_scan_y;

void vertex() {
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	v_is_3d = UV.x;
	v_scan_y = VERTEX.y - VERTEX.z * 0.65;
}

void fragment() {
	float scan = 0.72 + 0.28 * sin(v_scan_y * 260.0 - TIME * 4.6);
	float band = 0.85 + 0.15 * sin(v_scan_y * 34.0 - TIME * 2.0);
	float flicker = 0.94 + 0.035 * sin(TIME * 19.3) + 0.025 * sin(TIME * 43.1);
	if (v_is_3d > 0.5) {
		float ndotv = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float fresnel = pow(clamp(1.0 - ndotv, 0.0, 1.0), 1.65);
		float rim = 0.24 + 1.25 * fresnel;
		float pulse = scan * band * flicker;
		vec3 col = mix(COLOR.rgb, vec3(0.85, 1.0, 1.0), fresnel * 0.35);
		ALBEDO = col * rim * pulse;
		ALPHA = clamp(COLOR.a * rim * pulse, 0.0, 1.0);
	} else {
		float line_scan = 0.84 + 0.16 * sin(v_scan_y * 190.0 - TIME * 4.6);
		float pulse = line_scan * band * flicker;
		ALBEDO = COLOR.rgb * pulse;
		ALPHA = clamp(COLOR.a * pulse, 0.0, 1.0);
	}
}
