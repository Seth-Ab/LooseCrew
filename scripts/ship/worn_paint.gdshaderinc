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
//   CUSTOM1  metal, roughness, gloom (how deep inside something it is), and a PATTERN plus 16
//            times what it's made of (WornKit.STUFF): PAINTED steel, bare METAL, PLASTIC,
//            RUBBER, CLOTH, HAMMERED
//            paint, WOVEN cloth or ROLLED, dark sheet metal
//   CUSTOM2  how far the four edges of the wall it's on are, where dirt gathers
//
// What tells materials apart is mostly how they shine. Paint has a soft gloss and chips down
// to bright steel, metal is brushed one way and mirrors the lamps, plastic is smooth, even and
// scuffed, and rubber and cloth hardly shine. Hammered paint has fine dimples that glint. The lamps in the mirror are made up: rows of
// them on a ceiling over the camera's room, `room_light` bright. V2Lighting dims that too.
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
uniform vec3 lamp_tint : source_color;
uniform float room_light = 1.0;

const float TILE = 2.0;  // Meters the pictures cover: tools/make_worn_paint.gd.
const float SLOPE = 2.0;
const float DENTED = 0.08;  // More, and steel looks like plaster.
const float BEVEL = 0.006;  // Every edge looks this round,
const float MOULDED = 0.016;  // but plastic ones are rounder.
const float QUILT = 0.2;  // Between the seams of padding.
const float CEILING = 2.4;  // How far over everything the lamps in the mirror hang,
const vec2 LAMPS = vec2(2.3, 3.4);  // and how far apart.
const int METAL = 1;
const int PLASTIC = 2;
const int RUBBER = 3;
const int CLOTH = 4;
const int HAMMERED = 5;
const int WOVEN = 6;
const int ROLLED = 7;
const float DIMPLES = 0.11;  // Meters the dents' picture covers as hammered paint.
const float THREAD = 0.012;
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

// What a shiny thing at `at` mirrors along `way`, blurred by how `rough` it is.
vec3 mirrored(vec3 at, vec3 way, float rough) {
	float blur = 0.12 + rough * 1.1;
	vec3 out_ = mix(vec3(0.05, 0.045, 0.04), vec3(0.2, 0.19, 0.18), smoothstep(-0.7, 0.8, way.y));
	float over = max(way.y, 0.08);
	vec2 hit = at.xz + way.xz / over * CEILING;
	vec2 off = abs(fract(hit / LAMPS) - 0.5) * LAMPS;
	float lamp = (1.0 - smoothstep(0.08, 0.08 + blur, off.x)) * (1.0 - smoothstep(0.5, 0.5 + blur, off.y));
	return out_ + lamp_tint * lamp * smoothstep(0.0, 0.45, way.y) * 1.5 / (0.6 + blur);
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
	int code = int(finish.w * 255.0 + 0.5);
	int pattern = code & 15;
	int stuff = code >> 4;
	bool chips = stuff == 0 || stuff == HAMMERED;
	float mottled = min(amounts.w, 1.0) * (chips ? 0.6 : 0.35);
	vec3 color = paint * mix(0.9, 1.1, fract(part * 31.7)) * mix(0.97, mix(0.72, 1.12, smoothstep(-2.4, 2.4, wide.b)), mottled);
	float shine = 0.5;
	vec2 bent = slope * DENTED * min(wear / 0.7, 1.0);
	float metal = finish.x;
	float rough = finish.y;
	if (stuff == METAL) {
		// Brushed along its longer side, with a few deeper scratches.
		bool along_u = UV2.y > 0.0 && UV2.x > UV2.y;  // A pipe runs along V.
		vec2 grain = along_u ? UV : UV.yx;
		float fine = (texture(worn, grain * vec2(0.35, 9.0) + own).r - 0.5) * 8.0;
		float scratch = smoothstep(1.7, 2.6, (texture(worn, grain.yx * vec2(1.3, 0.12) + own.yx).b - 0.5) * 8.0);
		color *= 1.0 + 0.07 * fine + 0.25 * scratch;
		metal = 0.9;
		rough = finish.y * 0.75 + 0.05 * fine + 0.05 * wide.r + 0.24 * flat_up;  // Feet dull a floor.
		bent = bent * 0.7 + (along_u ? vec2(0.0, fine) : vec2(fine, 0.0)) * 0.018 * (1.0 - 0.8 * flat_up);
	} else if (stuff == PLASTIC) {
		// Even, a little yellowed, and scuffed paler where people brush past.
		float scuff = smoothstep(1.2, 3.0, streak + 0.4 * near.g) * 0.22 + (1.0 - smoothstep(0.0, 0.02, away)) * 0.14 * smoothstep(-0.5, 1.0, near.b);
		color = mix(color, color * vec3(1.05, 0.98, 0.82), smoothstep(-1.0, 2.0, wide.a) * 0.6);
		color = mix(color, vec3(dot(color, vec3(0.33))) * 1.5 + 0.03, scuff * min(wear * 1.4, 1.0));
		rough = 0.36 + 0.25 * scuff;
		bent = vec2(0.0);
	} else if (stuff == RUBBER) {
		color = mix(color, dust_tint, 0.07 * smoothstep(-1.0, 2.0, near.g));
		rough = 0.82;
		shine = 0.3;
		bent *= 0.4;
	} else if (stuff == CLOTH) {
		// Padding, sewn into diamonds that bulge, with a button where the seams cross.
		vec2 turned = vec2(UV.x + UV.y, UV.y - UV.x) * 0.7071;
		vec2 cell = fract(turned / QUILT) - 0.5;
		float clear_ = clamp(0.35 * QUILT / max(pixel, 0.0001) - 1.0, 0.0, 1.0);
		vec2 seam = 0.5 - abs(cell);
		float sewn = 1.0 - smoothstep(0.0, 0.16, min(seam.x, seam.y));
		float button = 1.0 - smoothstep(0.06, 0.08, length(seam));
		vec2 bulge = -sign(cell) * pow(abs(cell) * 2.0, vec2(1.6)) * 0.95 * clear_;
		bent = vec2(bulge.x - bulge.y, bulge.x + bulge.y) * 0.7071;
		color *= mix(1.0, mix(1.12 - 0.7 * dot(cell, cell), 0.6, sewn * sewn), clear_) * (1.0 + 0.05 * near.r);
		color = mix(color, color * 0.4, button * clear_);
		rough = 0.95;
		shine = 0.15;
	} else if (stuff == HAMMERED) {
		vec2 dimple = (texture(dents, on / DIMPLES + own.yx).rg - 0.5) * 2.0;
		bent = bent * 0.5 + dimple * 0.2;
		color *= 1.0 + 0.3 * (dimple.x + dimple.y);
		metal = 0.12;
		rough = 0.6;
	} else if (stuff == ROLLED) {
		// Old sheet that has gone brown: cloudy, not brushed, with a few pale scratches.
		float cloud = smoothstep(-2.2, 2.2, wide.b + 0.6 * wide.r + 0.25 * near.g);
		float scratch = smoothstep(2.0, 2.9, (texture(worn, on.yx * vec2(1.3, 0.12) + own.yx).b - 0.5) * 8.0);
		color = color * mix(0.72, 1.3, cloud) + 0.05 * scratch;
		metal = 0.75;
		rough = mix(0.62, 0.44, cloud);
		bent *= 1.2;
	} else if (stuff == WOVEN) {
		float clear_ = clamp(0.4 * THREAD / max(pixel, 0.0001) - 0.6, 0.0, 1.0);
		vec2 thread = abs(fract(UV / THREAD + vec2(0.5 * floor(UV.y / THREAD), 0.0)) - 0.5);
		color *= (1.0 + 0.1 * near.r) * mix(0.9, 1.15 - 0.9 * max(thread.x, thread.y), clear_);
		bent = vec2(0.0);
		rough = 1.0;
		shine = 0.1;
	}

	// Dirt that ran down the walls, and soot in the corners.
	vec4 corners = 1.0 - smoothstep(0.0, CORNER, creases + near.b * 0.02);
	float corner = max(max(corners.x, corners.y), max(corners.z, corners.w));
	float joint = 1.0 - smoothstep(0.0, 0.02 + pixel, away);
	float grime = amounts.w * max(max(corner * 0.62, joint * 0.22),
			smoothstep(0.3, 4.0, streak + 0.5 * wide.g) * (1.0 - flat_up) * 0.6);
	color = mix(color, grime_tint, clamp(grime, 0.0, 1.0) * 0.85);
	color = mix(color, dust_tint, flat_up * smoothstep(-2.0, 2.6, wide.r) * clamp(amounts.z, 0.0, 1.0));

	// Chips: a few anywhere, and most along the edges. Fade sub-pixel edge chips so frames don't shimmer from afar.
	float edge_fade = smoothstep(0.016, 0.004, pixel);
	float edge = (1.0 - smoothstep(0.002, 0.017 + pixel * 1.5, away)) * smoothstep(-0.7, 0.9, wide.a + 0.5 * near.b) * edge_fade;
#ifdef DECAL
	edge = 0.0;
#endif
	float bald = 3.45 - 1.36 * wear - 0.45 * wide.r;  // In patches, not evenly spread.
	float thin = 1.0 - 2.7 * wear;
	float soft = 0.1 + pixel * 40.0;
	float edge_soft = 0.6 + pixel * 40.0;
	float core = max(smoothstep(-soft, soft, near.r - bald), edge * smoothstep(-edge_soft, edge_soft, near.g - thin - 0.1));
	float rim = max(smoothstep(-soft, soft, near.r - bald + 0.36), edge * smoothstep(-edge_soft, edge_soft, near.g - thin + 0.3));
	float worn_off = step(0.01, wear) * (chips ? 1.0 : 0.0);
	core *= worn_off;
	rim *= worn_off;
	color = mix(color, rim_tint, rim * min(1.0, 0.35 + rust * 0.6));
	color = mix(color, mix(chip_dark, chip_light, smoothstep(-2.0, 2.0, near.b)), core);
	float eaten = smoothstep(1.67 - 0.83 * rust, 4.0, rusty) * min(0.9 * rust, 1.0) * (chips ? 1.0 : stuff == METAL || stuff == ROLLED ? 0.6 : 0.0);
	color = mix(color, mix(rust_dark, rust_light, smoothstep(-1.6, 1.6, near.g)), eaten);

	metal = max(metal, core * 0.8) * (1.0 - 0.9 * eaten) * (1.0 - 0.5 * clamp(grime, 0.0, 1.0));
	// Paint keeps its gloss where nobody rubs it off.
	rough = chips ? mix(rough - 0.13 + 0.05 * wide.r, 0.4, core) : rough;
	rough = clamp(rough + near.b * 0.03 + 0.35 * eaten + 0.3 * clamp(grime, 0.0, 1.0) + 0.25 * flat_up * amounts.z * 0.5, 0.16, 1.0);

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
	if (max(core, eaten) * smoothstep(0.012, 0.003, pixel) > 0.5) {
		discard;
	}
#endif

	float bevel = stuff == PLASTIC ? MOULDED : BEVEL;
	float bevel_fade = smoothstep(bevel * 0.85, bevel * 0.22, pixel);
	float round_ = (1.0 - smoothstep(0.0, bevel + pixel, away)) * bevel_fade;
	float detail_fade = smoothstep(0.025, 0.004, pixel);
	float elen = length(edge_way);
	vec3 edge_dir = elen > 1e-4 ? edge_way / elen : vec3(0.0);
	NORMAL = normalize(NORMAL - (u_way * bent.x - v_way * bent.y) * (1.0 - hidden) * detail_fade
			- edge_dir * round_ * 0.55);

	// Specular anti-aliasing: widen roughness where normals vary rapidly across a pixel (edges, bolts, grazing views).
	vec3 dndx = dFdx(NORMAL);
	vec3 dndy = dFdy(NORMAL);
	float normal_var = clamp(dot(dndx, dndx) + dot(dndy, dndy), 0.0, 1.0);
	rough = clamp(sqrt(rough * rough + normal_var * 0.6), 0.16, 1.0);

	float gloom = 1.0 - finish.z;
	ALBEDO = color * gloom;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = shine * gloom;
	vec3 eye = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	RADIANCE = vec4(mirrored((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, eye, rough) * room_light * gloom
			* (1.0 - 0.7 * corner) * (1.0 - 0.6 * flat_up), 1.0);
	AO = (1.0 - 0.6 * corner) * gloom * (1.0 - 0.5 * joint);
	AO_LIGHT_AFFECT = 0.45;
}
