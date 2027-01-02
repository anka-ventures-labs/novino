shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// The light that damp air round a lamp throws back: Hanoi's winter air is never dry. One square for each lamp that turns to the eye, soft where it meets a wall.
// It stands beside roadside/star.gdshader, which draws the head itself from afar. Fades out at arm's length, and where a pixel is wider than the glow.
uniform vec3 tone : source_color = vec3(1.0, 0.85, 0.65);
uniform float night = 0.0;
// How damp: 1 on a usual evening, 2 and more in rain.
uniform float damp = 1.0;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
varying float share;
varying vec3 middle;

void vertex() {
	vec3 head = MODEL_MATRIX[3].xyz;
	middle = (VIEW_MATRIX * vec4(head, 1.0)).xyz;
	float away = length(middle);
	float wide = 5.2 + away * 0.012;
	share = smoothstep(1.5, 7.0, away) * exp(-away / 420.0);
	VERTEX = inverse(mat3(MODEL_MATRIX)) * (INV_VIEW_MATRIX * vec4(VERTEX.xy * wide, 0.0, 0.0)).xyz;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float d = textureLod(depth, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;
#endif
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float room = clamp((VERTEX.z - behind.z / behind.w) / 2.5 + 0.35, 0.0, 1.0);
	// Light that has gone r metres has thinned with the square of it, and an eye looking past the lamp sums that along its way: one over r.
	float glow = (1.0 / (r + 0.035) - 1.0 / 1.035) * smoothstep(1.0, 0.45, r);
	ALBEDO = tone * night * damp * share * glow * room;
}
