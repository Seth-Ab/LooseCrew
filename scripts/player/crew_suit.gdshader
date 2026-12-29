shader_type spatial;
// The crew's work suit: padded cloth, straps, reflective bands, gloves and boots, all of it
// old. See crew_worn.gdshaderinc for what the mesh gives. SuitFigure sets the colors, and
// `marks`, a picture of the name and number.
#include "crew_worn.gdshaderinc"

uniform vec3 suit : source_color;
uniform vec3 trim : source_color;
uniform vec3 letters : source_color;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, hint_default_black;
// Middle, half size and place in the picture of the marks: SuitFigure.MARKS.
uniform vec4 mark_at[3];
uniform vec4 mark_from[3];

const int CLOTH = 0;
const int SEAM = 1;
const int WEB = 2;
const int TRIM = 3;
const int LEATHER = 4;
const int RUBBER = 5;
const int PATCH = 6;

float marked(int which) {
	vec2 on = (rest.xy - mark_at[which].xy) / mark_at[which].zw;
	on.x *= which == 0 ? 1.0 : -1.0;  // The other two are read from behind.
	vec2 inside = step(abs(on), vec2(1.0));
	vec2 from = mark_from[which].xy + (vec2(on.x, -on.y) * 0.5 + 0.5) * mark_from[which].zw;
	return texture(marks, from).r * inside.x * inside.y;
}

void fragment() {
	vec3 share = sides(rest_normal);
	vec4 near = noise(rest, share, 0.9);
	vec4 wide = noise(rest, share, 3.4);
	vec4 grain = noise(rest, share, 0.19);
	float hollow = 1.0 - light;
	vec3 color = tint;
	float rough = 0.93;
	float bumpy = 0.55;
	float soiled = dirt;

	if (kind == CLOTH || kind == SEAM || kind == PATCH) {
		color = kind == PATCH ? trim : suit;
		// Faded where it sticks out, and thin where it's rubbed.
		float rubbed = smoothstep(0.75, 1.0, light) * smoothstep(-0.4, 2.2, near.b + 0.4 * wide.b + 0.35 * grain.g);
		color *= mix(0.68, 1.22, smoothstep(-2.0, 2.0, wide.b + 0.35 * near.b));
		color = mix(color, color * 1.7 + 0.016, rubbed * 0.7);
		color *= 1.0 + 0.07 * grain.r;
		if (kind == SEAM) {
			color *= 0.82;
		}
		float text = kind == PATCH ? marked(2) : kind == CLOTH ? marked(rest_normal.z > 0.0 ? 0 : 1) : 0.0;
		// The letters are printed on, and flaking.
		text *= smoothstep(2.6, 2.0, near.r + 0.4 * grain.g);
		color = mix(color, kind == PATCH ? suit * 0.35 : letters, text * 0.88);
	} else if (kind == WEB) {
		color *= mix(0.72, 1.2, smoothstep(-2.0, 2.0, near.b + 0.5 * grain.b));
		bumpy = 0.7;
	} else if (kind == TRIM) {
		color = trim * mix(0.75, 1.1, smoothstep(-2.0, 2.0, near.b));
		rough = 0.5 + 0.1 * grain.b;
		soiled = 0.4 + 0.6 * dirt;
		bumpy = 0.4;
	} else {
		// Gloves and boots: scuffed on the outside, darker in the creases.
		float scuffed = smoothstep(0.7, 1.0, light) * smoothstep(0.5, 2.4, near.r + 0.55 * grain.g);
		color *= mix(0.75, 1.2, smoothstep(-2.0, 2.0, near.b));
		color = mix(color, color * 1.9 + 0.022, scuffed * (kind == RUBBER ? 0.4 : 0.75));
		rough = mix(kind == RUBBER ? 0.8 : 0.58, 0.88, scuffed) + 0.05 * grain.b;
	}

	// Oil in blots, dust and dirt low down, soot in the folds.
	float blot = smoothstep(1.55, 2.5, near.a + 0.35 * wide.g) * 0.55;
	color = mix(color, grime_tint, clamp(blot + soiled * smoothstep(-0.9, 2.3, wide.a + 0.55 * near.g) * 0.5, 0.0, 0.85));
	color = mix(color, dust_tint * 0.75, soiled * smoothstep(-0.2, 2.6, wide.r + 0.5 * near.b) * 0.42);
	color *= mix(1.0, 0.34, smoothstep(0.05, 0.75, hollow));

	vec3 across = dFdx(VERTEX);
	vec3 down = dFdy(VERTEX);
	vec3 slope = slopes(rest, share, 0.62) * bumpy + slopes(rest.zxy, share.zxy, 0.14) * 0.3;
	NORMAL = tilted(NORMAL, slope, across, down, dFdx(rest), dFdy(rest));

	ALBEDO = color;
	ROUGHNESS = clamp(rough, 0.2, 1.0);
	SPECULAR = 0.28 * (1.0 - 0.7 * hollow);
	AO = 1.0 - 0.75 * hollow;
	AO_LIGHT_AFFECT = 0.35;
}
