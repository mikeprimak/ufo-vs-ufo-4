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
	// MUST NOT be 0.0: Godot multiplies DIFFUSE_LIGHT by ALBEDO when it
	// composites, so a zero albedo zeroes the banded color and the whole world
	// renders pure black (found by screenshot, both renderers). White makes that
	// multiply a no-op — the band colors below then stay exact.
	//
	// COLOR, not vec3(1.0), since 2026-07-31 (PERFORMANCE_AUDIT item 1): a mesh
	// with NO vertex colors feeds (1,1,1,1) here, so every material that came
	// through ArtPipeline._convert before this is byte-identical — verified by
	// pixel sample, unmerged geometry is unchanged to the bit. A MERGED pickup
	// instead carries its per-part colors on the verts rather than in twelve
	// separate materials, and this is what lets the banding still see them.
	//
	// ⚑ NO sRGB DECODE HERE, and that was established by measurement, not by
	// reasoning — the reasoning got it wrong twice. ModelLib bakes sRGB into the
	// 8-bit ARRAY_COLOR (linear quantises these dark packs to black), and the
	// tempting conclusion is that this shader must therefore decode it. It must
	// not: the Compatibility renderer already delivers COLOR linearised, so an
	// explicit decode converts twice and a tank renders pure (0,0,0). Measured on
	// the same tank pixel: original 19,29,22 · double-decoded 0,0,0 · as written
	// here 21,35,25. If you are about to "fix" this line, sample a pixel first.
	ALBEDO = COLOR.rgb;
}

void light() {
	float ndl = dot(normalize(NORMAL), normalize(LIGHT));
	float band = ndl >= band_hi ? 1.0 : (ndl >= band_lo ? 0.5 : 0.0);
	DIFFUSE_LIGHT = mix(shadow_color, lit_color, band * ATTENUATION);
}
