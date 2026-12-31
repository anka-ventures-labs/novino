shader_type canvas_item;
// The dark side of the title behind its words. A picture of the fall had 184 steps across 1,400 points, and each step was a stripe on the sky. Here each point is
// told apart by less than one step of the screen.
void fragment() {
	float left = 1.0 - UV.x;
	float dice = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	COLOR = vec4(0.02, 0.035, 0.07, 0.72 * left + (dice - 0.5) * 0.008 * smoothstep(0.0, 0.05, left));
}
