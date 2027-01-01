shader_type spatial;
render_mode ambient_light_disabled, unshaded;
// The lobby from so far that nobody tells it from this: one sheet behind the glass that shows a plain room with its lamps.
#include "lobby.gdshaderinc"
varying vec3 at;

void vertex() { at = (hall * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 d = normalize(at - (hall * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz);
	vec3 t3 = max((HALL_LOW - at) / d, (HALL_HIGH - at) / d);
	float t = min(t3.x, min(t3.y, t3.z));
	vec3 q = at + d * t;
	vec3 tone = t == t3.y ? (d.y < 0.0 ? vec3(0.40, 0.39, 0.37) : vec3(0.78)) : t == t3.z ? (q.x > 2.6 ? vec3(0.38, 0.21, 0.10) : vec3(0.14)) : vec3(0.72);
	if (t == t3.z && q.y > 2.7) tone = vec3(0.10);
	float near = smoothstep(-10.0, 0.0, q.z);
	vec3 here = tone * (lamp_light * 0.9 + sky_light * mix(0.02, 0.22, near * near));
	float line = step(abs(mod(q.x + 2.0, 4.0) - 2.0), 0.05 + 0.004 * t) * step(q.z, -3.6) * step(-9.6, q.z) * step(abs(q.x), 9.5);
	if (t == t3.y && d.y > 0.0) here += lamp_light * 5.0 * line;
	ALBEDO = here * 0.86 + plaza(reflect(d, vec3(0.0, 0.0, 1.0)), 0.02) * 0.09;
}
