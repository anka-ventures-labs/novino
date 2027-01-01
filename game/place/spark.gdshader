shader_type spatial;
// The burst of light where a blow lands, for place/fighter_host.gd. One file, so that no fight compiles it again.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform vec4 hue : source_color; uniform float age; uniform float turn;

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x) + turn;
	float rays = pow(abs(cos(a * 3.0)), 14.0) + 0.6 * pow(abs(cos(a * 2.0 + 0.7)), 26.0);
	float heart = exp(-r * r * 34.0);
	float star = rays * exp(-r * 4.2) * smoothstep(1.0, 0.55, r);
	float ring = exp(-pow((r - 0.25 - 0.6 * age) * 16.0, 2.0)) * 0.35;
	ALBEDO = hue.rgb * (heart * 1.5 + star + ring) * hue.a * (1.0 - age) * (1.0 - age);
}
