// What lies under long hair on a back: collar, shirt and nape. Hair in the game is thinner than on a real head, and pale cloth would shine through between
// the strands. Here it is as dark as hair is inside. people/swing.gd says where the hair is now, with the numbers of swing.gdshaderinc. Noughts are without.
uniform vec4 mane[5];
varying float mane_;	// how much hair lies on it. Worked out for each point, for the edges are soft, and most people have nothing there

float under_mane(vec3 v, vec3 n) {
	if (mane[2].xyz == vec3(0.0)) return 0.0;
	// How far down the hair, how far to the side and to the front, in chests, and whether the surface looks back.
	float w = dot(vec4(v, 1.0), mane[2]);
	vec4 u = vec4(v - clamp(w, 0.0, 1.0) * (mane[0].xyz + clamp(w, 0.0, 1.0) * mane[1].xyz), 1.0);
	float side = abs(dot(u, mane[3]));
	float back = -dot(n, mane[4].xyz) * inversesqrt(max(dot(mane[4].xyz, mane[4].xyz), 1e-6));
	return smoothstep(0.10, 0.25, w) * smoothstep(0.92, 0.62, w) * smoothstep(0.62, 0.38, side + 0.25 * max(w - 0.5, 0.0)) * smoothstep(0.25, -0.05, dot(u, mane[4])) * smoothstep(-0.15, 0.25, back);
}
