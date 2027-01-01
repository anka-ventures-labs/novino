// What a polished floor, metal and glass mirror in the lobby (lobby.gd): a plain box of a room with lines of light in its ceiling and a bright front. A probe would have to be
// photographed again with every change of the light, and the picture's own mirrors (SSR) only know what the picture holds. Everything is in the frame of data/novino/lobby.json.
uniform mat4 hall;           // from the world into that frame
uniform vec3 sky_light = vec3(1.0);
uniform vec3 lamp_light = vec3(0.0);
uniform vec3 ground_light = vec3(0.2);   // what the plaza before the glass looks like, as a colour
uniform vec3 screen_light = vec3(0.0);   // what the screen upstairs shows, as one colour
const vec3 HALL_LOW = vec3(-11.1, 0.14, -10.0);
const vec3 HALL_HIGH = vec3(11.1, 6.4, 0.0);
const float HALL_LIP = 4.9;
// The gallery behind it, and the screen on its back wall: middle and half of its size.
const float UPSTAIRS = 3.03;
const float BACK = -17.0;
const vec3 SCREEN = vec3(0.6, 4.86, -16.93);
const vec2 SCREEN_HALF = vec2(2.47, 1.28);

// What the screen throws on a spot that faces `n`. Four points stand for it; nothing between is asked for, so a chair throws no shadow.
vec3 from_screen(vec3 p, vec3 n) {
	float sum = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 to = SCREEN + vec3(vec2(float(i & 1) - 0.5, float(i >> 1) - 0.5) * SCREEN_HALF, 0.0) - p;
		float far = dot(to, to);
		to *= inversesqrt(far);
		sum += max(dot(n, to), 0.0) * max(-to.z, 0.0) / max(far, 0.3);
	}
	return screen_light * sum * SCREEN_HALF.x * SCREEN_HALF.y * 0.3183;
}

// The plaza as it is seen through the glass or mirrored in it: paving, then trees and houses, then sky.
vec3 plaza(vec3 d, float soft) {
	vec3 far = mix(ground_light * 0.55, sky_light * 0.95, smoothstep(0.16 - soft, 0.34 + soft, d.y));
	return mix(ground_light, far, smoothstep(-0.04 - soft, 0.02 + soft, d.y));
}

// What one sees from `p` along `d`, as blurred as something that rough shows it.
vec3 seen(vec3 p, vec3 d, float rough) {
	d += vec3(equal(d, vec3(0.0))) * 1e-5;
	bool above = p.z < HALL_LOW.z;
	vec3 t3 = max((vec3(HALL_LOW.x, above ? UPSTAIRS : HALL_LOW.y, above ? BACK : HALL_LOW.z) - p) / d, (HALL_HIGH - p) / d);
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
	if (above && t == t3.z && d.z < 0.0) {
		vec2 off = abs(q.xy - SCREEN.xy) - SCREEN_HALF;
		out_ = mix(out_ * 0.7, screen_light, smoothstep(blur, -blur, max(off.x, off.y)));
	}
	// The front, between its fins and under the lower ceiling.
	float front = t == t3.z && d.z > 0.0 ? 1.0 : 0.0;
	float fin = smoothstep(0.03 + blur, 0.03 - blur, abs(mod(q.x + 1.41125, 2.8225) - 1.41125));
	return mix(out_, plaza(d, rough * 0.5) * 0.8, front * smoothstep(HALL_LIP + blur, HALL_LIP - blur, q.y) * (1.0 - fin * 0.8));
}
