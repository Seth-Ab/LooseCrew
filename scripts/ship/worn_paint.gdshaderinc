// The new ship's old paint on steel: chipped down to dark metal with a rusty rim, streaked
// downwards, dirty in the corners and dusty on top. worn_paint.gdshader is the paint itself,
// and worn_decal.gdshader what's sprayed or stuck on it, which is simply gone where it has
// flaked off. WornKit (worn_kit.gd) sets the uniforms and gives every vertex:
//   COLOR    the paint, and in alpha which part this is, so that no two look alike
//   UV       its place on its own face in meters, V up the wall
//   UV2      half the face's size, to know how far its edges are. If Y is below 0, X is that
//            distance itself
//   CUSTOM0  how much wear, rust, dust and grime there is (2 is 1.0 in the byte). With less wear
//            than usual it has fewer dents too, and with less grime it's more even
//   CUSTOM1  metal, roughness, gloom (how deep inside something it is) and a PATTERN
//   CUSTOM2  how far the four edges of the wall it's on are, where dirt gathers
//
// All noise comes from two pictures with mipmaps, laid on each face by its own coordinates.
// So it stays put when anything moves, costs five lookups, and fades out where it gets
// smaller than a pixel instead of flickering. Edges and patterns fade the same way.

uniform sampler2D worn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 chip_dark : source_color;
uniform vec3 chip_light : source_color;
uniform vec3 rim_tint : source_color;
uniform vec3 rust_dark : source_color;
uniform vec3 rust_light : source_color;
uniform vec3 grime_tint : source_color;
uniform vec3 dust_tint : source_color;
uniform vec3 stripe_tint : source_color;

const float TILE = 2.0;  // Meters the pictures cover: tools/make_worn_paint.gd.
const float SLOPE = 2.0;
const float DENTED = 0.4;
const float BEVEL = 0.006;  // Every edge looks this round.
const float CORNER = 0.24;  // How far dirt reaches out of a corner.
const float GRATE = 0.045;
const float GRATE_ACROSS = 0.16;
const float GRATE_BAR = 0.014;

varying vec3 paint;
varying flat float part;
varying vec4 amounts;
varying vec4 finish;
varying vec4 creases;
varying float up;

// How much of a pixel `px` wide is on a stripe, for stripes `wide` that repeat every `every`.
float striped(float x, float every, float wide, float px) {
	float t = x / every;
	float f = max(px / every, 0.0001);
	float duty = wide / every;
	float a = t - 0.5 * f;
	float b = t + 0.5 * f;
	return ((floor(b) - floor(a)) * duty + min(fract(b), duty) - min(fract(a), duty)) / f;
}

void vertex() {
	paint = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	part = COLOR.a;
	amounts = CUSTOM0 * 2.0;
	finish = CUSTOM1;
	creases = CUSTOM2;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec2 pixels = fwidth(UV);
	float pixel = max(pixels.x, pixels.y);
	vec2 inside = UV2 - abs(UV);
	float away = UV2.y < 0.0 ? UV2.x : min(inside.x, inside.y);

	// Which way U, V and the nearest edge run, to tilt the normal along them, and which of the
	// two is nearer to up and down.
	vec3 across = dFdx(VERTEX);
	vec3 down = dFdy(VERTEX);
	vec3 r1 = cross(down, NORMAL);
	vec3 r2 = cross(NORMAL, across);
	float area = dot(across, r1);
	area = abs(area) < 1e-12 ? 1e-12 : area;
	vec3 u_way = (dFdx(UV.x) * r1 + dFdy(UV.x) * r2) / area;
	vec3 v_way = (dFdx(UV.y) * r1 + dFdy(UV.y) * r2) / area;
	vec3 edge_way = (dFdx(away) * r1 + dFdy(away) * r2) / area;
	vec3 sky = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec2 fall = abs(dot(u_way, sky)) > abs(dot(v_way, sky)) ? UV.yx : UV;

	// Each part has its own piece of the pictures. The noise is in standard deviations.
	vec2 own = fract(vec2(part * 97.13, part * 57.71));
	vec2 on = vec2(UV.x, -UV.y);
	vec4 near = (texture(worn, on / TILE + own) - 0.5) * 8.0;
	vec4 wide = (texture(worn, on / 6.4 + own.yx) - 0.5) * 8.0;
	float streak = (texture(worn, fall * vec2(0.44, 0.035) + own).g - 0.5) * 8.0;
	float rusty = (texture(worn, fall * vec2(0.49, 0.11) + own.yx).a - 0.5) * 8.0;
	vec2 slope = (texture(dents, on / TILE + own).rg - 0.5) * 2.0 / SLOPE;

	float wear = amounts.x;
	float rust = amounts.y;
	float flat_up = smoothstep(0.55, 0.95, up);
	vec3 color = paint * mix(0.9, 1.1, fract(part * 31.7)) * mix(0.95, mix(0.72, 1.12, smoothstep(-2.4, 2.4, wide.b)), min(amounts.w, 1.0));

	// Dirt that ran down the walls, and soot in the corners.
	vec4 corners = 1.0 - smoothstep(0.0, CORNER, creases + near.b * 0.02);
	float corner = max(max(corners.x, corners.y), max(corners.z, corners.w));
	float joint = 1.0 - smoothstep(0.0, 0.02 + pixel, away);
	float grime = amounts.w * max(max(corner * 0.62, joint * 0.22),
			smoothstep(0.3, 4.0, streak + 0.5 * wide.g) * (1.0 - flat_up) * 0.6);
	color = mix(color, grime_tint, clamp(grime, 0.0, 1.0) * 0.85);
	color = mix(color, dust_tint, flat_up * smoothstep(-2.0, 2.6, wide.r) * clamp(amounts.z, 0.0, 1.0));

	// Chips: a few anywhere, and most along the edges.
	float edge = (1.0 - smoothstep(0.002, 0.017, away)) * smoothstep(-0.7, 0.9, wide.a + 0.5 * near.b);
	float bald = 3.45 - 1.36 * wear - 0.45 * wide.r;  // In patches, not evenly spread.
	float thin = 1.0 - 2.7 * wear;
	float soft = 0.1 + pixel * 40.0;
	float core = max(smoothstep(-soft, soft, near.r - bald), edge * smoothstep(-0.3, 0.9, near.g - thin - 0.4));
	float rim = max(smoothstep(-soft, soft, near.r - bald + 0.36), edge * smoothstep(-0.3, 0.9, near.g - thin));
	float worn_off = step(0.01, wear);
	core *= worn_off;
	rim *= worn_off;
	color = mix(color, rim_tint, rim * min(1.0, 0.35 + rust * 0.6));
	color = mix(color, mix(chip_dark, chip_light, smoothstep(-2.0, 2.0, near.b)), core);
	float eaten = smoothstep(1.67 - 0.83 * rust, 4.0, rusty) * min(0.9 * rust, 1.0);
	color = mix(color, mix(rust_dark, rust_light, smoothstep(-1.6, 1.6, near.g)), eaten);

	float metal = max(finish.x, core * 0.6) * (1.0 - 0.9 * eaten);
	float rough = clamp(finish.y + near.b * 0.065 + 0.2 * (eaten + 0.6 * grime), 0.12, 1.0);

	int pattern = int(finish.w * 255.0 + 0.5);
	float hidden = 0.0;
	if (pattern == 1) {  // A grate over the dark.
		float bars = max(striped(UV.x, GRATE, GRATE_BAR, pixels.x), striped(UV.y, GRATE_ACROSS, GRATE_BAR, pixels.y));
		hidden = 1.0 - bars;
		color = mix(color, grime_tint * 0.3, hidden);
		metal *= bars;
		rough = mix(rough, 1.0, hidden);
	} else if (pattern == 2) {  // Hazard stripes.
		float every = UV2.y * 3.6;
		color = mix(color, stripe_tint, striped(UV.x + UV.y, every, every * 0.5, pixels.x + pixels.y) * (1.0 - core));
	}

#ifdef DECAL
	if (max(core, eaten) > 0.5) {
		discard;
	}
#endif

	float round_ = (1.0 - smoothstep(0.0, BEVEL + pixel, away)) * clamp(BEVEL / max(pixel, 0.0001), 0.0, 1.0);
	NORMAL = normalize(NORMAL - (u_way * slope.x - v_way * slope.y) * DENTED * min(wear / 0.7, 1.0) * (1.0 - hidden)
			- normalize(edge_way + vec3(1e-9)) * round_ * 0.8);

	float gloom = 1.0 - finish.z;
	ALBEDO = color * gloom;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.3 * gloom;
	AO = (1.0 - 0.6 * corner) * gloom * (1.0 - 0.5 * joint);
	AO_LIGHT_AFFECT = 0.45;
}
