shader_type spatial;
// A bowl of noodles or the drink in a glass that grows less, for whoever eats or drinks near the eye: meal.gd. One number says how much is left.
// UV.x: 0 stays where it is, 1 is a circle of one metre that lies on what is left (the surface, the upper edge of a drink), 2 floats on it.
// UV.y: 1 for the inside of a bowl and 2 for its outside, see below. On the vertices: RGB the colour, A how rough.
uniform float left = 1.0;
uniform vec4 sinks = vec4(0.014, 0.060, 0.042, 0.072);	// how high it stands when nothing and when all is left, and how wide it is there
uniform vec3 drink : source_color = vec3(0.16, 0.075, 0.03);	// what a glass holds
uniform float noodles = 0.0;	// 1 for a bowl
uniform float round_full = 0.0;	// 1 if it stands round a full bowl of the town
uniform float other = 0.0;	// a number by which two bowls differ
varying vec2 spot;
varying float soup;
varying float deep;	// how far down in a bowl, where less light comes

void vertex() {
	float y = mix(sinks.x, sinks.y, left);
	soup = UV.x > 0.5 && UV.x < 1.5 ? 1.0 : 0.0;
	spot = VERTEX.xz;
	if (soup > 0.5) VERTEX = vec3(VERTEX.x * mix(sinks.z, sinks.w, left), y, VERTEX.z * mix(sinks.z, sinks.w, left));
	// Ice that has nothing to float on lies on the bottom.
	if (UV.x > 1.5) VERTEX.y += max(y - 0.004, sinks.x + 0.009);
	deep = UV.y > 0.5 && UV.y < 1.5 ? clamp(1.0 - VERTEX.y / 0.074, 0.0, 1.0) : 0.0;
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * seen;
	// Every table of the town carries two bowls, and both are always full. This one stands round one of them and is a little larger. It counts as
	// nearer to the eye than the full one is, as if it all lay just above that, the higher the nearer and the outside before the rest: nothing moves in the
	// picture, and a hand over the bowl stays before it.
	if (round_full * UV.y > 0.5 && PROJECTION_MATRIX[3][3] < 0.5) {
		vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		float steep = max(dot(normalize(-seen.xyz), up), 0.2);
		seen.xyz *= 1.0 - min(max(0.071 + 0.15 * VERTEX.y - VERTEX.y + (UV.y > 1.5 ? 0.02 : 0.0), 0.0) / steep / length(seen.xyz), 0.5);
		vec4 nearer = PROJECTION_MATRIX * seen;
		POSITION.z = nearer.z / nearer.w * POSITION.w;
	}
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + other * 17.0) * 43758.5); }

// Strands that lie beside each other in loose bends. x: how much one sees of them, y: light or dark along each.
vec2 strands(vec2 p, float turn, float fine) {
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float f = (p.x + 0.20 * sin(p.y * 3.1 + turn) + 0.07 * sin(p.y * 8.0 + p.x * 4.0)) * 9.0;
	float e = abs(fract(f) - 0.5) * 2.0;
	float soft = clamp(fine * 9.0, 0.0, 1.0);
	return vec2(mix(smoothstep(0.95, 0.70, e), 0.8, soft), mix(1.0 - 0.45 * e * e, 0.85, soft) * (0.88 + 0.24 * hash(vec2(floor(f), turn))));
}

void fragment() {
	vec3 c = COLOR.rgb;
	float rough = COLOR.a;
	if (soup > 0.5 && noodles > 0.5) {
		float fine = length(fwidth(spot));
		float away = length(spot);
		// Broth, clearer and darker at the edge, and the white of the bowl under the last of it.
		c = mix(vec3(0.17, 0.075, 0.020), vec3(0.28, 0.17, 0.075), 0.5 * (1.0 - left));
		rough = 0.12;
		// Noodles go first where the chopsticks reach them.
		float heap = left * 1.5 - 0.15 - 0.35 * away * away - 0.18 * sin(spot.x * 5.0 + other * 9.0) * sin(spot.y * 4.0 - other * 5.0);
		vec2 under = strands(spot + other, 0.5 + other * 3.0, fine);
		vec2 over = strands(spot * 1.1 - other, 1.9 + other * 3.0, fine);
		float shows = smoothstep(0.0, 0.25, heap) * under.x;
		c = mix(c, vec3(0.34, 0.26, 0.15) * under.y * 0.8, shows * 0.85);
		rough = mix(rough, 0.35, shows);
		shows = smoothstep(0.25, 0.55, heap) * over.x;
		c = mix(c, vec3(0.46, 0.38, 0.25) * over.y, shows);
		rough = mix(rough, 0.35, shows);
		// Slices of meat, which are eaten one after the other, and leek.
		for (int i = 0; i < 4; i++) {
			float n = float(i);
			vec2 at = 0.48 * vec2(cos(n * 1.35 + other * 6.0), sin(n * 1.35 + other * 6.0));
			vec2 d = spot - at;
			d = mat2(vec2(cos(n * 2.0), sin(n * 2.0)), vec2(-sin(n * 2.0), cos(n * 2.0))) * d * vec2(1.0, 1.7);
			float slice = smoothstep(0.34, 0.31 - fine, length(d) + 0.03 * sin(atan(d.y, d.x) * 5.0 + n)) * step(0.22 * (n + 0.6), left);
			vec3 meat = mix(vec3(0.13, 0.050, 0.028), vec3(0.22, 0.105, 0.065), 0.5 + 0.5 * sin(d.x * 30.0 + n)) * (0.75 + 0.5 * smoothstep(0.34, 0.0, length(d)));
			c = mix(c, meat, slice);
			rough = mix(rough, 0.40, slice);
		}
		vec2 cell = floor(spot * 7.0);
		vec2 in_ = fract(spot * 7.0) - 0.5 - 0.5 * (vec2(hash(cell), hash(cell + 7.0)) - 0.5);
		float ring = smoothstep(0.24 + fine * 4.0, 0.20, length(in_)) * step(hash(cell + 3.0), 0.22 + 0.33 * left) * step(away, 0.9);
		c = mix(c, mix(vec3(0.035, 0.115, 0.012), vec3(0.17, 0.27, 0.06), hash(cell + 11.0)), ring);
	} else if (noodles < 0.5 && UV.x < 1.5) {
		c = drink;
		rough = 0.08;
	}
	ALBEDO = c * (1.0 - 0.45 * deep);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
}
