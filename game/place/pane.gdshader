shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, unshaded;
// Clear glass of the lobby. Outside it mirrors the plaza, inside the room, and the more the flatter one looks at it.
#include "lobby.gdshaderinc"
uniform vec3 tint = vec3(0.90, 0.95, 0.94);
// What both faces of a pane throw back to whoever stands straight before it.
uniform float shine = 0.09;
varying vec3 at;
varying vec3 out_way;

void vertex() {
	at = (hall * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = mat3(hall) * (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 v = normalize((hall * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - at);
	vec3 n = normalize(out_way);
	n *= dot(n, v) < 0.0 ? -1.0 : 1.0;
	vec3 d = reflect(-v, n);
	// The eye before the front or behind it: that decides what the glass has before it.
	vec3 mirrored = at.z > -0.2 && v.z > 0.0 ? plaza(d, 0.02) * 0.85 : seen(at + n * 0.01, d, 0.03);
	float share = shine + (1.0 - shine) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	float through = (1.0 - share) * tint.g;
	ALPHA = 1.0 - through;
	ALBEDO = (mirrored * share + sky_light * 0.004) / max(ALPHA, 0.01);
}
