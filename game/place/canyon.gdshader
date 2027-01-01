shader_type canvas_item;
render_mode blend_disabled, unshaded;
// How high the houses across stand before a wall, for shade.gd. Drawn once at the start, from the same map of heights that the engine reads its share of the sky from.
// Left half: the steepness of what a wall at street level sees over the houses, facing east, west, south and north. Right half: how much of that it loses with each metre that it rises.
uniform sampler2D heights : filter_linear, repeat_disable;     // blue: metres of house over the ground
uniform float metres = 1.0;      // from edge to edge of that map
const float FAR[12] = float[12](4.5, 7.0, 10.0, 14.0, 19.0, 26.0, 35.0, 47.0, 63.0, 84.0, 112.0, 150.0);
const float ASIDE[5] = float[5](-1.1, -0.55, 0.0, 0.55, 1.1);

// The mean over the half circle before a wall: a house straight ahead takes more of its light than one far to the side.
float seen(vec2 from, float facing, float up) {
	float sum = 0.0, all = 0.0;
	for (int i = 0; i < 5; i++) {
		vec2 way = vec2(cos(facing + ASIDE[i]), sin(facing + ASIDE[i]));
		float steep = -1e3;
		bool out_ = false;
		for (int k = 0; k < 12; k++) {
			float high = textureLod(heights, from + way * FAR[k] / metres, 0.0).b;
			// The house that the wall itself belongs to does not stand before it.
			out_ = out_ || high < 1.0;
			if (out_) steep = max(steep, (high - up) / FAR[k]);
		}
		// Open land lies as a house of no height at the end of the street.
		steep = max(steep, -up / 150.0);
		float much = cos(ASIDE[i]);
		sum += much * steep / sqrt(1.0 + steep * steep);
		all += much;
	}
	float s = clamp(sum / all, -0.98, 0.98);
	return s / sqrt(1.0 - s * s);
}

void fragment() {
	vec2 from = vec2(fract(UV.x * 2.0), UV.y);
	vec4 low, high;
	for (int i = 0; i < 4; i++) {
		float facing = float[4](0.0, PI, PI * 0.5, -PI * 0.5)[i];
		low[i] = seen(from, facing, 0.0);
		if (UV.x > 0.5) high[i] = seen(from, facing, 12.0);
	}
	COLOR = UV.x > 0.5 ? max(low - high, vec4(0.0)) / 12.0 : low;
}
