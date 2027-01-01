// A lawn at one's feet, blade by blade: for the ground of the town, which place/turf.gd changes, and for the sand that a lawn runs out into. The pictures are ours: tools/sward.py.
uniform sampler2D sward_blades : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D sward_clover : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
// How much of it is drawn. 0 on the cheap level.
uniform float sward = 0.0;

float novino_dice(vec2 cell) {
	cell = fract(cell * vec2(0.1031, 0.1030) + 0.37);
	cell += dot(cell, cell.yx + 33.33);
	return fract((cell.x + cell.y) * cell.x);
}

float novino_soft(vec2 p, float wide) {
	p /= wide;
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(novino_dice(i), novino_dice(i + vec2(1.0, 0.0)), f.x), mix(novino_dice(i + vec2(0.0, 1.0)), novino_dice(i + 1.0), f.x), f.y);
}

// `plain`: the mean colour of the lawn here. `way`: to the eye, `far` metres off. `seen`: metres of ground in a pixel. `place`: 0 to 1, from about a half it is worn.
vec3 novino_sward(vec3 plain, vec2 p, vec3 way, float seen, float place) {
	vec2 leans = way.xz / max(way.y, 0.05);
	leans /= max(1.0, length(leans) * 0.35);
	const mat2 TURN = mat2(vec2(0.88, 0.475), vec2(-0.475, 0.88));
	vec2 q = TURN * p / 1.28, lean_ = TURN * leans / 1.28;
	// Tips stand before the shade between them: two looks, at their height and lower.
	float usual = textureLod(sward_blades, q, 10.0).r;
	float tip = max(texture(sward_blades, q + lean_ * 0.022).r, texture(sward_blades, q * 1.13 + 0.37).r * 0.62) / max(usual, 0.05);
	float thin = smoothstep(0.56, 0.78, place);
	vec3 grass = plain * mix(vec3(0.84, 0.92, 0.8), vec3(1.12, 1.04, 0.92), clamp(tip - 0.4, 0.0, 1.0)) * clamp(pow(tip, 1.25) * 0.98, 0.14, 2.6);
	// Some blades are straw, and more of them where many feet go. There the soil looks through.
	grass *= mix(vec3(1.0), vec3(1.85, 1.32, 1.05), smoothstep(0.7, 0.82, novino_soft(p, 0.021)) * (0.25 + 0.75 * thin) * smoothstep(0.006, 0.002, seen));
	grass = mix(grass, vec3(0.135, 0.098, 0.062) * (0.7 + 0.5 * tip), thin * smoothstep(1.25, 0.55, tip) * 0.85);
	// Clover grows in patches that run into the grass.
	float grows = smoothstep(0.57, 0.7, novino_soft(p + 31.0, 1.7) * 0.62 + novino_soft(p, 0.38) * 0.38) * (1.0 - thin), leaf = texture(sward_clover, q * 0.91 + lean_ * 0.03).r;
	grass = mix(grass * mix(1.0, 0.75, grows), plain * vec3(0.8, 1.03, 0.82) * clamp(leaf * 2.1, 0.0, 1.9), grows * smoothstep(0.1, 0.3, leaf));
	// At a low angle one looks at the lit tips and no longer at the soil between them.
	return grass * mix(0.95, 1.2, 1.0 - way.y) * mix(vec3(0.94, 0.98, 0.96), vec3(1.16, 1.08, 1.02), smoothstep(0.45, 0.75, place));
}
