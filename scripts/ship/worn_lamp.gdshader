shader_type spatial;
render_mode unshaded, shadows_disabled;
// Whatever shines aboard the new ship: tubes, bulbs and small lamps (worn_kit.gd). COLOR is
// the light, and its alpha how bright it is beside the brightest.

uniform float brightness = 7.0;

void fragment() {
	vec3 light = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	ALBEDO = light * brightness * COLOR.a;
}
