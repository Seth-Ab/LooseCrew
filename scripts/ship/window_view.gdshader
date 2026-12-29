shader_type spatial;
render_mode unshaded;
// The sky in the bridge window: stars, and the edge of an orange planet low to
// starboard. UV covers the whole window (window_view.gd), which moves it all.
//
// The stars are in layers. Each layer spreads out from the middle of the window as
// `travel` grows, fades in when it's small and far, and out when it's big and near,
// and then starts again with other stars. With `travel` still, so is the picture.

uniform vec2 size = vec2(6.1, 1.1);  // meters
uniform vec3 space : source_color = vec3(0.063, 0.082, 0.137);
uniform vec3 star : source_color = vec3(1.0, 0.98, 0.92);
uniform vec3 planet_light : source_color = vec3(0.941, 0.78, 0.584);
uniform vec3 planet_mid : source_color = vec3(0.82, 0.541, 0.369);
uniform vec3 planet_dark : source_color = vec3(0.549, 0.318, 0.376);
// In meters from the window's top left corner.
uniform vec2 planet = vec2(4.29, 1.95);
uniform float planet_radius = 1.4;

// How many times a layer has gone all the way, from 0 to window_view.gd's WRAP.
uniform float travel = 0.0;
// How much `travel` grows a second. Only for the length of the stars' tails.
uniform float flow = 0.0;
// 0: the planet is in its place. 1: it's out of the window.
uniform float planet_away = 0.0;

const float WRAP = 64.0;  // As in window_view.gd.
const int LAYERS = 4;
const float SPREAD = 4.0;  // How much a layer grows from start to end.
const float CELL = 0.25;  // Meters, when a layer starts. One possible star in each.
const float TAIL_S = 0.12;  // A tail is as long as the star moves in this time.
const float PLANET_OUT = 1.55;  // How far out it goes, times its place from the middle.

vec2 random(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

void fragment() {
	vec2 at = UV * size;
	vec2 middle = size / 2.0;
	// Not the fwidth() of anything in a cell, which jumps from one to the next.
	float blur = max(length(fwidth(at)), 0.001);
	float light = 0.0;
	for (int i = 0; i < LAYERS; i++) {
		float run = travel + float(i) / float(LAYERS);
		float age = fract(run);
		float scale = CELL * pow(SPREAD, age);
		// Which stars this layer has this time round.
		vec2 shift = 100.0 * random(vec2(mod(floor(run), WRAP), float(i) + 0.5));
		vec2 spot = (at - middle) / scale + shift;
		vec2 cell = floor(spot);
		vec2 where = random(cell);
		vec2 kind = random(cell + 40.0);
		if (kind.x >= 0.75) {
			continue;
		}
		vec2 place = cell + 0.1 + 0.8 * where;
		vec2 off = (spot - place) * scale;
		float radius = (0.003 + 0.007 * kind.y) * (0.7 + 0.6 * age);
		float shine = 1.0 - smoothstep(radius, radius + blur, length(off));
		// The tail points back to the middle, and fades before the cell's edge cuts it.
		vec2 tail = (shift - place) * scale * flow * log(SPREAD) * TAIL_S;
		float along = clamp(dot(off, tail) / max(dot(tail, tail), 1e-8), 0.0, 1.0);
		vec2 inside = min(spot - cell, 1.0 - (spot - cell));
		float trail = (1.0 - smoothstep(radius * 0.6, radius * 0.6 + blur, distance(off, tail * along)))
			* 0.5 * (1.0 - along) * smoothstep(0.0, 0.1, min(inside.x, inside.y));
		float fade = smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(0.75, 1.0, age));
		light = max(light, max(shine, trail) * (0.4 + 0.6 * where.x) * fade);
	}
	vec3 color = mix(space, star, light);

	vec2 center = middle + (planet - middle) * mix(1.0, PLANET_OUT, planet_away);
	float shade = distance(at, center - vec2(0.35, 0.5)) / planet_radius;
	vec3 ground = mix(planet_light, planet_mid, smoothstep(0.3, 0.8, shade));
	ground = mix(ground, planet_dark, smoothstep(0.8, 1.35, shade));
	float edge = distance(at, center) - planet_radius;
	ALBEDO = mix(ground, color, smoothstep(0.0, max(fwidth(edge), 0.002), edge));
}
