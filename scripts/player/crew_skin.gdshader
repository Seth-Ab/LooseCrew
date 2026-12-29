shader_type spatial;
// The living parts of a crew member: skin and eyes. See crew_worn.gdshaderinc for what the
// mesh gives. An eye's place at rest is the way from its middle, so the iris is always round
// and sharp.
#include "crew_worn.gdshaderinc"

uniform vec3 iris : source_color;
uniform vec3 white : source_color;
// Half the pupil's width and height, in radians.
uniform vec2 pupil = vec2(0.36, 0.12);
uniform float iris_size = 0.76;

const int EYE = 8;

void fragment() {
	if (kind == EYE) {
		vec3 way = normalize(rest);
		float off = acos(clamp(way.z, -1.0, 1.0));
		vec2 on = way.xy / max(length(way.xy), 0.0001) * off;
		float px = max(fwidth(off), 0.0001);
		float turn = atan(on.y, on.x);
		float rays = texture(worn, vec2(turn * 0.35, off * 0.08)).g;
		vec3 colored = iris * mix(0.5, 1.25, rays) * mix(1.1, 0.55, smoothstep(0.55, 1.0, off / iris_size));
		vec3 color = white * mix(1.0, 0.62, smoothstep(0.7, 1.5, off));
		// Fine veins toward the back.
		color = mix(color, vec3(0.32, 0.09, 0.05), smoothstep(0.62, 0.72, texture(worn, rest.xy * 0.45 + 0.2).g) * smoothstep(0.75, 1.4, off) * 0.5);
		color = mix(color, colored * 0.25, smoothstep(px, -px, off - iris_size - 0.06));
		color = mix(color, colored, smoothstep(px, -px, off - iris_size));
		// A flat bar with round ends.
		vec2 out_ = abs(on) - vec2(pupil.x - pupil.y, 0.0);
		float bar = length(max(out_, vec2(0.0))) - pupil.y;
		color = mix(color, vec3(0.004), smoothstep(px, -px, bar));
		ALBEDO = color;
		ROUGHNESS = 0.07;
		SPECULAR = 0.5;
		CLEARCOAT = 0.25;
		CLEARCOAT_ROUGHNESS = 0.04;
	} else {
		vec3 share = sides(rest_normal);
		vec4 near = noise(rest, share, 0.55);
		vec4 fine = noise(rest, share, 0.12);
		float hollow = 1.0 - light;
		vec3 color = tint * mix(0.72, 1.22, smoothstep(-2.0, 2.0, near.b + 0.4 * fine.r));
		color = mix(color, tint * 0.42, smoothstep(1.2, 2.3, near.g + 0.3 * fine.b) * 0.7);
		color *= mix(vec3(1.0), vec3(0.3, 0.25, 0.2), smoothstep(0.05, 0.8, hollow));
		vec3 slope = slopes(rest, share, 0.34) * 0.7 + slopes(rest.zxy, share.zxy, 0.085) * 0.55;
		NORMAL = tilted(NORMAL, slope, dFdx(VERTEX), dFdy(VERTEX), dFdx(rest), dFdy(rest));
		ALBEDO = color;
		// Damp, but not wet.
		ROUGHNESS = clamp(0.5 + 0.07 * near.a + 0.05 * fine.g + 0.25 * hollow, 0.3, 1.0);
		SPECULAR = 0.42 * (1.0 - 0.6 * hollow);
		AO = 1.0 - 0.7 * hollow;
		AO_LIGHT_AFFECT = 0.35;
		// A little light comes through.
		BACKLIGHT = tint * 0.1;
	}
}
