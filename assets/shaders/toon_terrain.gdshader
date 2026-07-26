shader_type spatial;
// Terrain variant of the banded shader: the lit color rides the VERTEX COLORS
// (the arena builder paints districts into the grid — night palette applied
// there), shadow band = lit pulled toward the §4.1 shadow ratio. Two-sided
// because the heightfield winding is authored for the top-down view.
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled, cull_disabled;

uniform vec3 shadow_ratio = vec3(0.55, 0.52, 0.64);   // #4A4258 -> #2A2438 shape
uniform float band_hi = 0.35;
uniform float band_lo = 0.02;

varying vec3 v_lit;
varying vec3 v_shadow;

void vertex() {
	// District colors are painted in sRGB and the shadow ratio is an sRGB
	// relationship, so pull the shadow FIRST and convert both to linear —
	// DIFFUSE_LIGHT is linear, and feeding it raw sRGB washes the world out to
	// pale grey (see art_pipeline._linear, the same fix on the world shader).
	v_lit = pow(COLOR.rgb, vec3(2.2));
	v_shadow = pow(COLOR.rgb * shadow_ratio, vec3(2.2));
}

void fragment() {
	ALBEDO = vec3(1.0);   // see toon_world.gdshader: DIFFUSE_LIGHT is multiplied by ALBEDO
}

void light() {
	float ndl = dot(normalize(NORMAL), normalize(LIGHT));
	float band = ndl >= band_hi ? 1.0 : (ndl >= band_lo ? 0.5 : 0.0);
	DIFFUSE_LIGHT = mix(v_shadow, v_lit, band * ATTENUATION);
}
