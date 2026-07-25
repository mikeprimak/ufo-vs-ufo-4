shader_type sky;
// Sector 51 night sky (ART_DIRECTION_SPEC §4.2) — the one surface the asset
// library doesn't constrain, and a huge fraction of every screenshot: invest
// here. Vertical zenith->horizon gradient, a thin haze band that lifts the
// whole scene, procedural star sparkle, and a deliberately OVERSIZED slightly
// warm moon — landmark and style signature. All computed once per sky pixel;
// no geometry, no textures.

uniform vec3 zenith_color : source_color = vec3(0.051, 0.043, 0.094);  // #0D0B18
uniform vec3 horizon_color : source_color = vec3(0.180, 0.157, 0.251); // #2E2840
uniform vec3 haze_color : source_color = vec3(0.227, 0.204, 0.314);    // #3A3450
uniform vec3 moon_color : source_color = vec3(0.910, 0.894, 0.816);    // #E8E4D0
uniform vec3 moon_dir = vec3(0.45, 0.55, -0.55);  // must match the moon light's aim
uniform float moon_size = 0.12;    // angular radius, radians — oversized on purpose
uniform float star_amount = 0.9975; // hash threshold — higher = fewer stars

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, pow(up, 0.6));
	// the haze band sits just above the horizon line
	col = mix(col, haze_color, smoothstep(0.10, 0.015, abs(d.y - 0.02)));
	// stars: coarse direction-grid hash, fading toward the horizon haze
	vec3 cell = floor(d * 220.0);
	float h = fract(sin(dot(cell, vec3(12.9898, 78.233, 45.164))) * 43758.5453);
	col += vec3(0.75, 0.80, 1.00) * step(star_amount, h) * smoothstep(0.04, 0.25, d.y) * 0.6;
	// the moon: hard-edged warm disc + a faint tight halo (bloom is 6.3's job)
	float md = dot(d, normalize(moon_dir));
	float disc = smoothstep(cos(moon_size), cos(moon_size * 0.9), md);
	col += moon_color * 0.05 * smoothstep(cos(moon_size * 2.6), 1.0, md);
	col = mix(col, moon_color, disc);
	COLOR = col;
}
