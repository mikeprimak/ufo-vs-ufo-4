shader_type spatial;
// Inverted-hull outline (ART_DIRECTION_SPEC §3.2): drawn as a next_pass — the
// same mesh, inflated along its normals, inside-out, flat dark. The visible
// fringe is the line. Semantic, not decorative: ONLY saucers and abductables
// get this (outlined = interactable); scenery never does. NO post-process
// edge detection anywhere — that is the §3.2 potato-killer.
render_mode unshaded, cull_front;

uniform vec3 line_color : source_color = vec3(0.04, 0.03, 0.07);
uniform float width = 0.06;

void vertex() {
	VERTEX += normalize(NORMAL) * width;
}

void fragment() {
	ALBEDO = line_color;
}
