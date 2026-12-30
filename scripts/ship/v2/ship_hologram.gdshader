shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, blend_add, depth_draw_never;
// Real ship hull hologram (hologram-1.png): pale cyan see-through 3D hull with bright Fresnel
// edges, fine horizontal scan lines, upward scan wave, and soft projector flicker.

varying float v_world_y;

void vertex() {
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float ndotv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fresnel = pow(clamp(1.0 - ndotv, 0.0, 1.0), 1.55);
	float scan = 0.66 + 0.34 * sin(v_world_y * 170.0 - TIME * 4.2);
	float band = 0.84 + 0.16 * sin(v_world_y * 18.0 - TIME * 1.8);
	float flicker = 0.94 + 0.035 * sin(TIME * 19.3) + 0.025 * sin(TIME * 43.1);
	float glow = (0.17 + 1.12 * fresnel) * scan * band * flicker;
	vec3 cyan = vec3(0.22, 0.90, 1.0);
	vec3 rim = vec3(0.80, 1.0, 1.0);
	ALBEDO = mix(cyan, rim, fresnel) * glow;
	ALPHA = clamp(glow, 0.0, 1.0);
}
