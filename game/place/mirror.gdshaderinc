// What place/mirror.gd has drawn from under the surface, read where a ripple throws the eye. For fragment() of a level spatial shader.
uniform sampler2D mirror_picture : filter_linear, repeat_disable, hint_default_black;
uniform float mirror_on = 0.0;
const int RAYS = 20;

// `n` is the ripple's normal and `eye` the way to the eye, both in the world. `hidden` is how steep the ripples are that a pixel cannot show: they draw every light
// out toward the eye, a few times its own size. `dice` is a number of the pixel's own, 0 to 1.
vec3 mirror_seen(vec3 n, vec3 eye, float hidden, float dice, mat4 view, mat4 projection) {
	vec2 toward = normalize(eye.xz + 1e-5);
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (int i = 0; i < RAYS; i++) {
		float t = (float(i) + dice) / float(RAYS) * 2.0 - 1.0;
		vec3 tilted = normalize(n + vec3(toward.x, 0.0, toward.y) * hidden * t * 2.2);
		vec3 r = reflect(-eye, tilted);
		// One that would go down has met the next wave, and went up from there.
		r.y = max(abs(r.y), 0.002);
		vec4 at = projection * vec4((view * vec4(r.x, -r.y, r.z, 0.0)).xyz, 1.0);
		vec2 uv = at.xy / max(at.w, 1e-4) * 0.5 + 0.5;
		// The projection already counts downward, as pictures do. Left and right are the mirror camera's own.
		uv = clamp(vec2(1.0 - uv.x, uv.y), vec2(0.002), vec2(0.998));
		float weight = exp(-2.4 * t * t);
		// A single point of light would be a row of dots.
		sum += min(textureLod(mirror_picture, uv, 0.0).rgb, vec3(9.0)) * weight;
		all += weight;
	}
	return sum / all;
}
