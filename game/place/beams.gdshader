shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// What the lamps of vehicles throw at night. A square lying on the road before each takes the light of its low beam, one that turns to the eye the glow round
// each lamp. Colour and strength come with the instance, and in INSTANCE_CUSTOM.x whether it lies: 1 before the car, 2 behind it.
uniform float damp = 1.0;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
varying flat vec3 tone;
varying flat float lies;

void vertex() {
	lies = INSTANCE_CUSTOM.x;
	tone = COLOR.rgb;
	if (lies < 0.5) VERTEX = inverse(mat3(MODEL_MATRIX)) * (INV_VIEW_MATRIX * vec4(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0, 0.0)).xyz;
}

void fragment() {
	if (lies > 1.5) {
		// What the tail lamps throw: brightest at the bumper, gone after three metres.
		ALBEDO = tone * smoothstep(0.0, 0.16, UV.y) * exp(-UV.y * UV.y * 4.0) * smoothstep(1.0, 0.6, UV.y) * smoothstep(0.5, 0.1, abs(UV.x - 0.5));
	} else if (lies > 0.5) {
		// Two lamps, bright a few steps ahead, wider and weaker further on. UV.y 0 is at the bumper.
		float far = UV.y * 17.0 + 0.6, side = abs(UV.x - 0.5) * 9.0;
		float wide = 0.75 + far * 0.2;
		ALBEDO = tone * smoothstep(0.6, 3.5, far) / (1.0 + far * far * 0.02) * exp(-pow(max(side - 0.4, 0.0) / wide, 2.0)) * smoothstep(1.0, 0.5, UV.y);
	} else {
		float r = length(UV - 0.5) * 2.0;
		float d = textureLod(depth, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		d = d * 2.0 - 1.0;
#endif
		vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
		float room = clamp((VERTEX.z - behind.z / behind.w) / 0.6 + 1.0, 0.0, 1.0);
		ALBEDO = tone * damp * (1.0 / (r + 0.05) - 1.0 / 1.05) * smoothstep(1.0, 0.4, r) * room;
	}
}
