shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// The star chart's projection: the mesh's own colors, with a slow, faint shimmer going up it.

void vertex() {
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	UV = vec2(0.0, VERTEX.y - VERTEX.z);
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.94 + 0.06 * sin(UV.y * 30.0 - TIME * 1.5));
}
