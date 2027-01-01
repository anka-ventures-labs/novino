shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Water that falls from the rim of a bowl as a thin sheet, torn into threads lower down (named.gd, _basin).

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	float threads = noise(vec2(UV.x * 150.0, UV.y * 2.0 - TIME * 2.6)) * 0.6 + noise(vec2(UV.x * 47.0, UV.y * 5.0 - TIME * 4.1)) * 0.4;
	float much = smoothstep(0.35 + UV.y * 0.2, 0.85, threads);
	ALBEDO = vec3(0.78, 0.84, 0.86);
	ROUGHNESS = 0.25;
	ALPHA = 0.08 + much * 0.5;
}
