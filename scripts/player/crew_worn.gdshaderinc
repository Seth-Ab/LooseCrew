// What the crew's worn cloth, gear and skin have in common. Bodies bend, so nothing here goes
// by where a vertex is now: every one knows its place on the body at rest, and the noise is
// laid on from three sides there. It's the ship's own noise (worn_paint.gdshaderinc), with
// mipmaps, so it fades out where it gets smaller than a pixel instead of flickering.
// tools/make_crew_meshes.gd gives every vertex:
//   COLOR    its color, and in alpha its KIND (SuitFigure.KIND)
//   CUSTOM0  its place at rest, and how dirty it is
//   CUSTOM1  its normal at rest, and how much light reaches it (-1 none, 1 all)

uniform sampler2D worn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grime_tint : source_color;
uniform vec3 dust_tint : source_color;

const float SLOPE = 2.0;  // tools/make_worn_paint.gd.

varying vec3 tint;
varying flat int kind;
varying vec3 rest;
varying vec3 rest_normal;
varying float light;
varying float dirt;

void vertex() {
	tint = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	kind = int(COLOR.a * 255.0 + 0.5);
	rest = CUSTOM0.xyz;
	dirt = CUSTOM0.w;
	rest_normal = CUSTOM1.xyz;
	light = CUSTOM1.w * 0.5 + 0.5;
}

vec3 sides(vec3 normal) {
	vec3 share = pow(abs(normal), vec3(4.0));
	return share / (share.x + share.y + share.z);
}

// Four kinds of noise in standard deviations, for pictures `size` meters wide.
vec4 noise(vec3 at, vec3 share, float size) {
	return ((texture(worn, at.zy / size) * share.x + texture(worn, at.xz / size + 0.37) * share.y
			+ texture(worn, at.xy / size + 0.71) * share.z) - 0.5) * 8.0;
}

// The way up a dented surface, along the body's axes at rest.
vec3 slopes(vec3 at, vec3 share, float size) {
	vec2 x = texture(dents, at.zy / size).rg - 0.5;
	vec2 y = texture(dents, at.xz / size + 0.37).rg - 0.5;
	vec2 z = texture(dents, at.xy / size + 0.71).rg - 0.5;
	return (vec3(0.0, x.y, x.x) * share.x + vec3(y.x, 0.0, y.y) * share.y + vec3(z.xy, 0.0) * share.z) * 2.0 / SLOPE;
}

// Tilts a normal by a slope given along the axes at rest, wherever the bones have turned it.
vec3 tilted(vec3 normal, vec3 slope, vec3 across, vec3 down, vec3 rest_across, vec3 rest_down) {
	vec3 r1 = cross(down, normal);
	vec3 r2 = cross(normal, across);
	float area = dot(across, r1);
	vec3 way = (dot(slope, rest_across) * r1 + dot(slope, rest_down) * r2) * sign(area);
	return normalize(abs(area) * normal - way);
}
