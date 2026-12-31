// What lies under long hair on a back: collar, shirt and nape. Hair in the game is thinner than on a real head, and pale cloth would shine through between
// the strands. Here it is as dark as hair is inside. people/swing.gd says where the hair is now, with the numbers of swing.gdshaderinc. Noughts are without.
uniform vec4 mane[5];
varying vec4 mane_at;	// how far down the hair, how far to the side and to the front, in chests, and whether the surface looks back

vec4 under_mane(vec3 v, vec3 n) {
	float w = dot(vec4(v, 1.0), mane[2]);
	vec4 u = vec4(v - clamp(w, 0.0, 1.0) * (mane[0].xyz + clamp(w, 0.0, 1.0) * mane[1].xyz), 1.0);
	return vec4(w, dot(u, mane[3]), dot(u, mane[4]), -dot(n, mane[4].xyz) * inversesqrt(max(dot(mane[4].xyz, mane[4].xyz), 1e-6)));
}

float maned() {
	return smoothstep(0.10, 0.25, mane_at.x) * smoothstep(0.92, 0.62, mane_at.x) * smoothstep(0.62, 0.38, abs(mane_at.y) + 0.25 * max(mane_at.x - 0.5, 0.0)) * smoothstep(0.25, -0.05, mane_at.z) * smoothstep(-0.15, 0.25, mane_at.w);
}
