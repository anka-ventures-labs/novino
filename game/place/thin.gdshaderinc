// Where a lawn is thin: for the ground (turf.gd) and for the tufts on it (tufts.gdshader), which have to agree or a ring shows where one ends. The lawns of the estate, as photographs show them, are
// short and full of straw, and worn where people cut a corner or step over a kerb.
// `place`, `clump`, `crumb`: 0 to 1, what turf.gd calls by these names and has reckoned anyway. `rim`: metres from the edge of the lawn.
float novino_thin(float place, float clump, float crumb, float rim) {
	// By the hand's breadth too: a worn place is not a stain but many small ones, with grass between them.
	return smoothstep(0.52, 0.68, place * 0.74 + clump * 0.15 + crumb * 0.13 + 0.28 * smoothstep(0.55, 0.05, rim));
}

// Straw among the green, and at the edge soil.
vec3 novino_straw(vec3 green, float thin, float rim) {
	return mix(green, dot(green, vec3(0.3, 0.6, 0.1)) * mix(vec3(1.62, 1.25, 0.72), vec3(1.75, 1.22, 0.8), smoothstep(0.4, 0.0, rim)), thin * 0.55);
}
