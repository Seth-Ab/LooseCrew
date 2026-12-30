shader_type spatial;
// The stars: one quad each, drawn a few pixels wide straight on the screen, so they stay sharp
// and don't shimmer. See v2_sky.gd for what's in INSTANCE_CUSTOM.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float travel = 0.0;  // From 0 to 64, as in window_view.gd.
uniform float flow = 0.0;
const float AT = 420.0;
const float ENDS = 3.0;  // ln(tan(a / 2)) at the two ends of a star's way, about 6 and 174 degrees.
const float TAIL_S = 0.14;

varying vec2 spot;  // Pixels from the star, along and across its way.
varying float long_px;
varying float thick;
varying vec3 shine;

vec3 place(float angle, float round_at) {
	return vec3(sin(angle) * cos(round_at), sin(angle) * sin(round_at), -cos(angle));
}

void vertex() {
	float round_at = INSTANCE_CUSTOM.x;
	float rate = INSTANCE_CUSTOM.z;
	float own = INSTANCE_CUSTOM.w;
	float angle;
	float before;
	float fade = 1.0;
	if (rate > 0.0) {
		float phase = fract(INSTANCE_CUSTOM.y + travel * rate);
		angle = 2.0 * atan(exp(mix(-ENDS, ENDS, phase)));
		before = 2.0 * atan(exp(mix(-ENDS, ENDS, max(phase - flow * rate * TAIL_S, 0.0))));
		// Fewer near the two points that they'd crowd into.
		float room = sin(angle) * 1.15 + 0.04;
		fade = smoothstep(0.0, 0.14, phase) * (1.0 - smoothstep(0.86, 1.0, phase))
				* smoothstep(fract(own * 7.31) - 0.12, fract(own * 7.31) + 0.12, room);
	} else {
		angle = acos(1.0 - 2.0 * INSTANCE_CUSTOM.y);
		before = angle;
	}
	vec4 head = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + place(angle, round_at) * AT, 1.0);
	vec4 tail = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + place(before, round_at) * AT, 1.0);
	float bright = pow(own, 3.0) * (rate > 0.0 ? 1.0 : 0.45);
	float scale = VIEWPORT_SIZE.y / 900.0;
	thick = max((0.75 + 1.3 * bright) * scale, 0.75);
	if (head.w <= 0.01 || fade <= 0.001) {
		POSITION = vec4(0.0, 0.0, -2.0, 1.0);  // Behind the camera, or not there now.
	} else {
		vec2 half_screen = VIEWPORT_SIZE * 0.5;
		vec2 a = head.xy / head.w * half_screen;
		vec2 b = tail.w > 0.01 ? tail.xy / tail.w * half_screen : a;
		vec2 back = b - a;
		long_px = length(back);
		vec2 along = long_px > 0.5 ? back / long_px : vec2(1.0, 0.0);
		long_px = min(long_px, 60.0 * scale);
		float edge = thick + 1.0;
		spot = vec2(VERTEX.x < 0.0 ? -edge : long_px + edge, VERTEX.y * edge);
		vec2 at = a + along * spot.x + vec2(-along.y, along.x) * spot.y;
		// At the far plane's depth, so that the planet and the ship hide it.
		POSITION = vec4(at / half_screen * head.w, head.z, head.w);
	}
	vec3 tint = mix(vec3(0.66, 0.78, 1.0), vec3(1.0, 0.86, 0.66), fract(own * 13.7));
	shine = tint * (0.16 + 1.5 * bright) * fade;
}

void fragment() {
	float along = clamp(spot.x, 0.0, long_px);
	float away = length(spot - vec2(along, 0.0));
	float dot_of = 1.0 - smoothstep(thick - 0.7, thick + 0.5, away);
	float tail_fade = long_px > 0.5 ? 1.0 - 0.8 * along / long_px : 1.0;
	ALBEDO = shine * dot_of * tail_fade;
}
