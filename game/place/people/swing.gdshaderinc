// Hair that hangs: people/swing.gd says how it is bent now, and here every point goes with it by how far it hangs down.
// 0 and 1: the bend, w * (a + w * b), where w runs from nought at the scalp to one at the ends. 2: a plane that gives w. 3 and 4: breadth and depth of the
// chest, an oval of the size one round nought. All in the space of the skeleton. Whoever is far away has noughts.
uniform vec4 swing[5];

vec3 swung(vec3 v, float much, inout vec3 along) {
	float w = min(dot(vec4(v, 1.0), swing[2]) * much, 1.2);
	if (w <= 0.0) return v;
	vec2 was = vec2(dot(vec4(v, 1.0), swing[3]), dot(vec4(v, 1.0), swing[4]));
	v += w * (swing[0].xyz + w * swing[1].xyz);
	along = normalize(along + (swing[0].xyz + 2.0 * w * swing[1].xyz) * dot(along, swing[2].xyz) * much);
	// Nowhere nearer to the chest or the neck than it was combed.
	vec2 now = vec2(dot(vec4(v, 1.0), swing[3]), dot(vec4(v, 1.0), swing[4]));
	float far = max(length(now), 0.001), least = min(length(was), 1.06);
	// A head that is thrown back would carry what hangs behind it into the collar. There it stays outside.
	least = max(least, 0.60 * smoothstep(0.26, 0.42, w) * smoothstep(0.35, 0.0, now.y));
	now *= max(least / far - 1.0, 0.0);
	return v + swing[3].xyz / dot(swing[3].xyz, swing[3].xyz) * now.x + swing[4].xyz / dot(swing[4].xyz, swing[4].xyz) * now.y;
}
