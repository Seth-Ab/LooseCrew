shader_type spatial;
render_mode unshaded;
// A still sky for the bridge window: stars, and the edge of an orange planet
// low to starboard. UV covers the whole window (window_view.gd).

uniform vec2 size = vec2(6.1, 1.1);  // meters
uniform vec3 space : source_color = vec3(0.063, 0.082, 0.137);
uniform vec3 star : source_color = vec3(1.0, 0.98, 0.92);
uniform vec3 planet_light : source_color = vec3(0.941, 0.78, 0.584);
uniform vec3 planet_mid : source_color = vec3(0.82, 0.541, 0.369);
uniform vec3 planet_dark : source_color = vec3(0.549, 0.318, 0.376);
// In meters from the window's top left corner.
uniform vec2 planet = vec2(4.29, 1.95);
uniform float planet_radius = 1.4;

vec2 random(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

void fragment() {
	vec2 at = UV * size;
	// One possible star per 0.2 m cell, kept away from the cell's edges.
	vec2 cell = floor(at / 0.2);
	vec2 where = random(cell);
	vec2 kind = random(cell + 40.0);
	float far = distance(at, (cell + 0.1 + 0.8 * where) * 0.2);
	float radius = 0.003 + 0.007 * kind.y;
	// Not fwidth(far), which jumps from one cell to the next.
	float blur = max(length(fwidth(at)), 0.001);
	float shine = kind.x < 0.75 ? 1.0 - smoothstep(radius, radius + blur, far) : 0.0;
	vec3 color = mix(space, star, shine * (0.4 + 0.6 * where.x));

	float shade = distance(at, planet - vec2(0.35, 0.5)) / planet_radius;
	vec3 ground = mix(planet_light, planet_mid, smoothstep(0.3, 0.8, shade));
	ground = mix(ground, planet_dark, smoothstep(0.8, 1.35, shade));
	float edge = distance(at, planet) - planet_radius;
	ALBEDO = mix(ground, color, smoothstep(0.0, max(fwidth(edge), 0.002), edge));
}
