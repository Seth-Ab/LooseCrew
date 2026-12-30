shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never;
// Soft rays of light fanning UP from the projector lens to the full width of the hologram,
// glowing segmented cyan emitter arcs around the lens, and small bright cyan specks drifting up.
// UV.x = angle [0..1], UV.y = height [0..1] from lens to hologram.
// UV2.x = mode (0 = outer wide light cone, 1 = crisp fanning light rays, 2 = emitter arcs, 3 = drifting specks).
// UV2.y = per-element phase.

varying float v_mode;
varying float v_phase;
varying float v_height;

void vertex() {
	v_mode = UV2.x;
	v_phase = UV2.y;
	v_height = UV.y;
	if (v_mode > 2.5) {
		float t = fract(v_phase + TIME * 0.065);
		float lift = (t - 0.5) * 0.52;
		float swirl = TIME * 0.30 + v_phase * 6.28318;
		VERTEX.y += lift;
		VERTEX.x += cos(swirl) * 0.02;
		VERTEX.z += sin(swirl) * 0.02;
		v_height = t;
	}
}

void fragment() {
	float flicker = 0.94 + 0.035 * sin(TIME * 17.7) + 0.025 * sin(TIME * 39.3);
	vec3 cyan = vec3(0.16, 0.88, 1.0);
	vec3 pale = vec3(0.60, 0.98, 1.0);
	if (v_mode < 0.5) {
		// Soft wide volumetric light cone fanning up to the full hologram width.
		float ndotv = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float edge = smoothstep(0.04, 0.65, ndotv);
		float vfade = smoothstep(0.0, 0.08, UV.y) * pow(1.0 - UV.y, 0.65);
		float rays = 0.55 + 0.45 * sin(UV.x * 6.28318 * 12.0 + TIME * 0.35) * sin(UV.x * 6.28318 * 7.0 - TIME * 0.22);
		float scan = 0.86 + 0.14 * sin(UV.y * 130.0 - TIME * 3.8);
		float a = edge * vfade * rays * scan * flicker * 0.28;
		ALBEDO = mix(pale, cyan, UV.y * 0.85) * a;
		ALPHA = clamp(a, 0.0, 1.0);
	} else if (v_mode < 1.5) {
		// Distinct upward-fanning light rays (hologram-1.png curtains & hologram-2.png radial shafts).
		float vfade = smoothstep(0.0, 0.05, UV.y) * pow(1.0 - UV.y, 1.05);
		float r1 = pow(0.5 + 0.5 * sin(UV.x * 6.28318 * 18.0 - TIME * 0.28), 3.0);
		float r2 = pow(0.5 + 0.5 * sin(UV.x * 6.28318 * 11.0 + TIME * 0.20 + 1.3), 2.5);
		float a = vfade * (0.20 + 0.65 * r1 + 0.35 * r2) * flicker * 0.30;
		ALBEDO = mix(pale, cyan, UV.y * 0.65) * a;
		ALPHA = clamp(a, 0.0, 1.0);
	} else if (v_mode < 2.5) {
		// Glowing segmented cyan arc ring around the projector lens (hologram-2.png).
		float arc = smoothstep(0.05, 0.22, sin(UV.x * 6.28318 * 4.0 + v_phase * 1.57 + TIME * (v_phase > 0.5 ? 0.35 : -0.45)));
		float a = (0.18 + 0.82 * arc) * flicker * 0.92;
		ALBEDO = pale * a;
		ALPHA = clamp(a, 0.0, 1.0);
	} else {
		// Small bright cyan specks drifting upward through the beam.
		vec2 d = UV - vec2(0.5);
		float r = length(d) * 2.0;
		float dot_glow = pow(max(0.0, 1.0 - r), 2.0);
		float env = smoothstep(0.0, 0.14, v_height) * smoothstep(1.0, 0.76, v_height);
		float twink = 0.55 + 0.45 * sin(TIME * 3.4 + v_phase * 31.4);
		float a = dot_glow * env * twink * flicker * 0.95;
		ALBEDO = mix(pale, vec3(0.95, 1.0, 1.0), 0.4) * a;
		ALPHA = clamp(a, 0.0, 1.0);
	}
}
