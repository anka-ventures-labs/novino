// What a polished floor, metal and glass mirror in the lobby (lobby.gd): a plain box of a room with lines of light in its ceiling and a bright front. A probe would have to be
// photographed again with every change of the light, and the picture's own mirrors (SSR) only know what the picture holds. Everything is in the frame of data/novino/lobby.json.
uniform mat4 hall;           // from the world into that frame
uniform vec3 sky_light = vec3(1.0);
uniform vec3 lamp_light = vec3(0.0);
uniform vec3 ground_light = vec3(0.2);   // what the plaza before the glass looks like, as a colour
const vec3 HALL_LOW = vec3(-11.1, 0.14, -10.0);
const vec3 HALL_HIGH = vec3(11.1, 6.4, 0.0);
const float HALL_LIP = 4.9;

// The plaza as it is seen through the glass or mirrored in it: paving, then trees and houses, then sky.
vec3 plaza(vec3 d, float soft) {
	vec3 far = mix(ground_light * 0.55, sky_light * 0.95, smoothstep(0.16 - soft, 0.34 + soft, d.y));
	return mix(ground_light, far, smoothstep(-0.04 - soft, 0.02 + soft, d.y));
}

// What one sees from `p` along `d`, as blurred as something that rough shows it.
vec3 seen(vec3 p, vec3 d, float rough) {
	d += vec3(equal(d, vec3(0.0))) * 1e-5;
	vec3 t3 = max((HALL_LOW - p) / d, (HALL_HIGH - p) / d);
	float t = max(min(t3.x, min(t3.y, t3.z)), 0.0);
	vec3 q = p + d * t;
	vec3 room = lamp_light * 0.42 + sky_light * 0.055;
	float blur = 0.03 + rough * 0.55 * t;
	vec3 out_ = room * mix(0.55, 1.0, smoothstep(0.0, 4.0, q.y));
	if (t == t3.y && d.y > 0.0) {
		// Five lines along the hall, four metres apart.
		float x = abs(mod(q.x + 2.0, 4.0) - 2.0);
		float on = (1.0 - smoothstep(0.045 - blur, 0.045 + blur, x)) * min(1.0, 0.09 / (0.045 + blur));
		on *= smoothstep(-9.6 - blur, -9.6 + blur, q.z) * smoothstep(-3.6 + blur, -3.6 - blur, q.z) * step(abs(q.x), 9.5);
		out_ = room * 0.9 + lamp_light * 9.0 * on;
	}
	// The front, between its fins and under the lower ceiling.
	float front = t == t3.z && d.z > 0.0 ? 1.0 : 0.0;
	float fin = smoothstep(0.03 + blur, 0.03 - blur, abs(mod(q.x + 1.41125, 2.8225) - 1.41125));
	return mix(out_, plaza(d, rough * 0.5) * 0.8, front * smoothstep(HALL_LIP + blur, HALL_LIP - blur, q.y) * (1.0 - fin * 0.8));
}
