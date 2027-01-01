// A lawn seen along itself, for the ground of the town (turf.gd). A scan that lies flat is smeared sideways at that angle, whatever is done to its colour. What an eye sees there are the sides of
// tufts, one behind the other. So they stand in rows here that are not drawn but reckoned: the line of sight crosses some of them before it meets the ground, and the first one whose tufts are high
// enough there is seen. The rows lie still in the world. How high a tuft is, the scan says.
// `way`: to the eye. `high`: metres of the highest tuft. `fine`: metres of lawn in a pixel, from side to side. Returns light and dark, about 1 on the whole.
const float NOVINO_ROW = 0.27;
float novino_rows(sampler2DArray blades, float layer, vec2 p, vec3 way, float high, float fine) {
	bool turn = abs(way.x) < abs(way.z);
	// x: from row to row, y: along them.
	vec2 at_ = turn ? p.yx : p, run = (turn ? way.zx : way.xz) / max(way.y, 0.008);
	float ahead = run.x > 0.0 ? 1.0 : -1.0, each = NOVINO_ROW / abs(run.x), number = floor(at_.x / NOVINO_ROW), in_ = at_.x / NOVINO_ROW - number;
	float first = ahead > 0.0 ? 1.0 - in_ : in_;
	float size = max(log2(fine / 0.9 * float(textureSize(blades, 0).x)), 0.0), soft = max(fine * 0.8, 0.004);
	// From the one nearest to the eye back to the ground. Four are enough to close a lawn.
	float i = floor(high / each - first), left = 1.0, light = 0.0;
	for (int n = 0; n < 4; n++) {
		if (i < 0.0 || left < 0.08) break;
		float rise = (first + i) * each, k = number + (ahead > 0.0 ? 1.0 + i : -i), s = at_.y + run.y * rise;
		float told = textureLod(blades, vec3(vec2(s / 0.9 + k * 0.618, k * 0.377), layer), size).b;
		float top = high * clamp(0.62 + (told - 0.5) * 3.2, 0.12, 1.0), much = left * smoothstep(-soft, soft, top - rise);
		light += much * mix(0.72, 1.42, clamp(rise / top, 0.0, 1.0)) * (0.82 + 0.36 * fract(k * 0.754 + floor(s * 3.1) * 0.569));
		left -= much;
		i -= 1.0;
	}
	// Between them one sees down to where it is dark.
	return light + left * 0.68;
}
