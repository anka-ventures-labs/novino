shader_type spatial;
render_mode depth_draw_never;
#include "res://addons/anka_world/dressing/bent.gdshaderinc"

uniform sampler2D artwork : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 panel;

void vertex() {
	panel = VERTEX;
	bend(VERTEX, NORMAL, 1.);
}

void fragment() {
	// On the Evo the panel rises toward the tail. Local metres keep the print
	// on the sprung body, including its lean. Right on screen is -Z on the right flank.
	vec2 p = panel.zy - vec2(.375, .524);
	vec2 printed = vec2(dot(p, vec2(.981, .194)), dot(p, vec2(.194, -.981)));
	printed.x *= -sign(panel.x);
	vec2 st = printed / vec2(.35, .175) + .5;
	vec4 ink = texture(artwork, st);
	if (abs(panel.x) < .155 || any(greaterThan(abs(st-.5), vec2(.5))) || torn(panel)) discard;
	ALBEDO = ink.rgb;
	ALPHA = ink.a * (1. - scraped(panel));
	ROUGHNESS = .42;
	AO = COLOR.r;
}
