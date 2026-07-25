shader_type spatial;
// Banded moonlight (ART_DIRECTION_SPEC §3.1): lighting quantised to 2-3 HARD
// steps under the one directional light. Band colors are supplied per
// material (the spec palette authors shadow AND lit values) — the light only
// picks the band, so the palette stays exact. No specular, no ambient: the
// two colors ARE the entire lighting model. Cheap on purpose (per-pixel cost
// is a dot product and a mix — PERFORMANCE.md).
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled;

uniform vec3 lit_color : source_color = vec3(0.8, 0.8, 0.8);
uniform vec3 shadow_color : source_color = vec3(0.2, 0.18, 0.28);
uniform float band_hi = 0.35;   // N.L at/above this = fully moonlit
uniform float band_lo = 0.02;   // between lo and hi = the half band; below = shadow

void fragment() {
	ALBEDO = vec3(0.0);   // all color arrives through the banded DIFFUSE_LIGHT
}

void light() {
	float ndl = dot(normalize(NORMAL), normalize(LIGHT));
	float band = ndl >= band_hi ? 1.0 : (ndl >= band_lo ? 0.5 : 0.0);
	DIFFUSE_LIGHT = mix(shadow_color, lit_color, band * ATTENUATION);
}
