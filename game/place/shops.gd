extends RefCounted
## Shop insides that read as lit rooms, by day too. The engine's fronts draw each room in the shader of its pane (fronts/front.gdshaderinc). This puts a few lines
## into that text when the game starts, as mirror.gd does with the paving, and copies nothing:
##
## - Lamps in shops burn while the shops are open, whatever the hour. The engine lit them by the share of windows that glow at night, so by day all were dark, and
##   at night whole stretches of 41 m, as if they were flats.
## - A shop's pane is clear glass. The engine used the brown tint of the flats above, which let through four tenths of the light.
## - Tubes in rows under the ceiling, and a floor of tiles that mirrors them: both run into the depth and tell how deep a room is.
## - The mirror image of the houses across is soft. Its windows stood in the shop as pale bars.
## - Goods are read from finer pictures. MetalFX gathers what would have flickered.

const HERE := "res://addons/anka_world/fronts/"
const CHANGES := [
	["#include \"../", "#include \"res://addons/anka_world/"],
	# Sun and monsoon do not reach a wall evenly. In fields far larger than a window, of two sizes that never meet twice, paint is a little bleached or grey with damp. Photographs of the
	# school and the towers show clean smooth paint: drawn four times as strong, these fields made bare concrete of it.
	["	float joint = anka_wall_line(min(p.y, size.y - p.y), 0.014, pixel);", """	float on = world.x * 0.8 + world.z * 0.6;
	float field = anka_soft(vec2(on * 0.049, world.y * 0.083) + 19.0) * 0.55 + anka_soft(vec2(on * 0.23 + world.y * 0.05, world.y * 0.17) + 3.0) * 0.45;
	float bleached = smoothstep(0.5, 0.78, field), damp = smoothstep(0.5, 0.22, field) * mix(0.6, 1.0, age);
	color = mix(color, mix(vec3(dot(color, vec3(0.3, 0.6, 0.1))), color, 0.72) * 1.1 + 0.02, bleached * 0.25);
	color *= mix(vec3(1.0), vec3(0.93, 0.936, 0.925), damp);
	float joint = anka_wall_line(min(p.y, size.y - p.y), 0.014, pixel);"""],
	# Mended render was painted over since: a shade beside the old paint, not raw cement.
	["mix(vec3(0.58, 0.57, 0.55), vec3(0.84, 0.82, 0.78), c / 0.6) : vec3(1.2, 1.19, 1.16)", "mix(vec3(0.76, 0.76, 0.74), vec3(0.93, 0.92, 0.89), c / 0.6) : vec3(1.1, 1.09, 1.07)"],
	["// Shop floors are deep, bright and full of shelves.", """
// Share of shops that are open now, and how strong their lamps are.
uniform float anka_front_trading = 0.0;
uniform float anka_front_shop_lamp = 0.0;

// What a shop's own pane lets through: hardly a tint, and a tenth less for each of its two faces.
vec3 anka_shop_glass(vec4 tint) {
	float most = max(max(tint.r, tint.g), max(tint.b, 1e-3));
	return mix(vec3(1.0), tint.rgb / most, 0.12) * 0.86 * (1.0 - tint.a);
}

// Tubes of 1.2 m in rows that run into the room. 1 on a tube.
float anka_shop_tube(vec3 at, vec3 size, float seed, float wide) {
	float rows = max(floor(size.x / 1.9), 1.0), x = abs(fract(at.x / size.x * rows) - 0.5) * size.x / rows;
	float along = fract((at.z - 0.5) / 2.1);
	return smoothstep(wide + 0.02, wide, x) * step(along, 0.57) * step(0.5, at.z);
}

// Polished tiles: what stands over them, upside down. `d` is the look that met the floor at `at`.
vec3 anka_shop_floor(vec3 at, vec3 d, vec3 size, vec3 light, vec3 lamp, float seed) {
	float slope = max(-d.y, 0.02), flat_ = max(length(d), 1e-3);
	float back = 0.035 + 0.5 * pow(1.0 - clamp(slope / flat_, 0.0, 1.0), 4.0);
	vec3 up = at + vec3(d.x, slope, d.z) * (size.y - 0.05) / slope;
	vec3 seen = up.z < size.z ? lamp * (0.45 + 9.0 * anka_shop_tube(up, size, seed, 0.09)) : light * 0.34;
	return seen * back;
}

// Guests behind a pane sat as still as the picture that they are. Where each of them has their head in each picture, as shares of it, and 1 for who looks out at the street; -1: nobody.
// In the order of Fronts.guests(): two rows of each trade, and then the second company.
const vec3 anka_heads[64] = {
	vec3(0.11, 0.481, 0.0), vec3(0.314, 0.449, 0.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0),
	vec3(0.397, 0.478, 1.0), vec3(0.545, 0.289, 0.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0),
	vec3(0.086, 0.481, 0.0), vec3(0.372, 0.443, 0.0), vec3(0.908, 0.494, 0.0), vec3(0, 0, -1.0),
	vec3(0.19, 0.383, 1.0), vec3(0.344, 0.352, 1.0), vec3(0.611, 0.314, 1.0), vec3(0, 0, -1.0),
	vec3(0.091, 0.333, 0.0), vec3(0.176, 0.377, 1.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0),
	vec3(0.207, 0.506, 1.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0),
	vec3(0.086, 0.465, 1.0), vec3(0.349, 0.496, 1.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0),
	vec3(0.333, 0.449, 1.0), vec3(0.79, 0.298, 1.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0),
	vec3(0.18, 0.465, 1.0), vec3(0.566, 0.493, 0.0), vec3(0.832, 0.496, 0.0), vec3(0, 0, -1.0),
	vec3(0.197, 0.449, 1.0), vec3(0.34, 0.49, 1.0), vec3(0.885, 0.459, 0.0), vec3(0, 0, -1.0),
	vec3(0.516, 0.396, 1.0), vec3(0.656, 0.427, 1.0), vec3(0.789, 0.405, 1.0), vec3(0, 0, -1.0),
	vec3(0.1, 0.49, 0.0), vec3(0.508, 0.355, 1.0), vec3(0.617, 0.452, 0.0), vec3(0.91, 0.487, 0.0),
	vec3(0.811, 0.421, 1.0), vec3(0.884, 0.308, 0.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0),
	vec3(0.317, 0.452, 1.0), vec3(0.774, 0.342, 1.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0),
	vec3(0.244, 0.49, 1.0), vec3(0.716, 0.465, 1.0), vec3(0.844, 0.481, 1.0), vec3(0, 0, -1.0),
	vec3(0.23, 0.333, 1.0), vec3(0.744, 0.424, 1.0), vec3(0, 0, -1.0), vec3(0, 0, -1.0)};

// Somebody who sits does not swing: they hold a pose for some seconds, take another within one, and no two times are alike. -1 to 1.
float anka_pose(vec2 who, float every) {
	float t = TIME / every + 57.0 * anka_dice(who + 0.7), i = floor(t);
	return 2.0 * mix(anka_dice(who + mod(i, 512.0) * 1.31), anka_dice(who + mod(i + 1.0, 512.0) * 1.31), smoothstep(0.0, 1.1 / every, fract(t))) - 1.0;
}

// The spot of the picture that stands at `uv` now. They lean by three centimetres, turn or bow their head by some degrees, and their hands are busy. Chairs, tables and plants stay.
// `large`: how many metres the picture shows.
vec2 anka_guest(vec2 uv, vec2 large, vec3 head, vec2 who) {
	vec2 q = (uv - head.xy) * vec2(large.x, -large.y);
	if (head.z < 0.0 || abs(q.x) > 0.4 || q.y > 0.3 || q.y < -0.8) return uv;
	float wide = smoothstep(0.4, 0.2, abs(q.x)), upright = smoothstep(-0.8, -0.05, q.y);
	float bow = anka_pose(who, 5.3), glance = anka_pose(who + 3.1, 3.7), hand = anka_pose(who + 7.7, 1.9);
	vec2 from = q;
	from.x -= (0.03 * anka_pose(who + 5.9, 8.9) + 0.003 * sin(TIME * 1.3 + who.x)) * upright * upright * wide;
	float in_ = smoothstep(0.24, 0.10, length(q - vec2(0.0, 0.02)));
	from += in_ * 0.13 * bow * vec2(q.y + 0.13, -q.x);
	from.x -= in_ * 0.022 * glance * head.z * sqrt(max(1.0 - q.x * q.x / 0.012, 0.0));
	from.y -= 0.014 * hand * wide * smoothstep(-0.66, -0.46, q.y) * smoothstep(-0.2, -0.36, q.y);
	return head.xy + from / vec2(large.x, -large.y);
}

vec2 anka_guests_now(vec2 uv, int row, float seed, float level) {
	// Farther off than a few houses nobody sees it.
	if (level > 2.6 || row > 15) return uv;
	for (int i = 0; i < 4; i++) {
		vec3 head = anka_heads[row * 4 + i];
		if (head.z >= 0.0 && abs(uv.x - head.x) < 0.065) return anka_guest(uv, vec2(4.8, 2.4), head, vec2(seed * 41.0 + float(i) * 9.0, float(row)));
	}
	return uv;
}

// Shop floors are deep, bright and full of shelves."""],
	# Who sits behind the pane, and who stands at the counter.
	["vec3(u, v, float(scene * 2 + i / 2 + 2 * anka_front_guests_kinds * (((beside >> (i / 2)) & 1) % anka_front_guests_sets)))",
		"vec3(anka_guests_now(vec2(u, v), scene * 2 + i / 2 + 8 * (((beside >> (i / 2)) & 1) % anka_front_guests_sets), seed, level), float(scene * 2 + i / 2 + 2 * anka_front_guests_kinds * (((beside >> (i / 2)) & 1) % anka_front_guests_sets)))"],
	["clamp(who, 0.01, 0.99)) / vec2(6.0, 2.0)", "clamp(level > 2.6 ? who : anka_guest(who, vec2(0.8, 1.2), vec3(0.54, 0.52, 1.0), vec2(seed * 41.0, n)), 0.01, 0.99)) / vec2(6.0, 2.0)"],
	# A strip of light is as strong as it has to be to shine across the lake. From the foot of the wall it was a white bar that hid the wall. So its strength goes with the metres in a
	# pixel, and where it is wider than some pixels it is a tube: light in its middle, darker along its edges.
	["	return lamp.rgb * lamp.a * anka_front_show * step(d, w) * wide / w;", """	float round_ = mix(1.0, 0.3 + 0.7 * sqrt(max(1.0 - pow(d / w * 2.0 - 1.0, 2.0), 0.0)), smoothstep(0.3, 0.1, pixel / wide));
	return lamp.rgb * mix(min(lamp.a, 1.9), lamp.a, smoothstep(0.03, 0.3, pixel)) * round_ * anka_front_show * step(d, w) * wide / w;"""],
	["(on ? anka_shop_lamp(int(kind), seed) * anka_front_lamp *", "(on ? anka_shop_lamp(int(kind), seed) * max(anka_front_lamp, anka_front_shop_lamp) *"],
	["on ? anka_shop_lamp(int(kind), seed) * anka_front_lamp : vec3(0.0)", "on ? anka_shop_lamp(int(kind), seed) * max(anka_front_lamp, anka_front_shop_lamp) : vec3(0.0)"],
	["size.y >= 2.9) return vec3(0.5) * light *", "size.y >= 2.9) return lamp_ * 7.0 * anka_shop_tube(at, size, seed, 0.06) + vec3(0.5) * light *"],
	["min(fract(at.x / 0.4), fract(at.z / 0.4)))) * light * under;", "min(fract(at.x / 0.4), fract(at.z / 0.4)))) * light * under + anka_shop_floor(at, d, size, light, lamp_, seed) * under;"],
	["tone = mix(tone, vec3(0.06), hole * 0.6);", "tone = mix(tone, vec3(0.06), hole * 0.22);"],
	["max((t == tz ? level : aside) + 0.7, 0.0)", "max((t == tz ? level : aside) - 0.4, 0.0)"],
	["max(level + 0.5, 0.0)", "max(level - 0.5, 0.0)"],
	["max(level - 1.0, 0.0)", "max(level - 1.7, 0.0)"],
]
# A light that stands for what paving throws back is no point that glass could mirror, and says so (light_specular). The engine's own light() of walls did not ask, and a pale disc stood in the panes.
const DULL := ["40.0) * f * 0.25 +", "40.0) * f * 0.25 * step(0.001, SPECULAR_AMOUNT) +"]
# What differs between a front near by and one far off. A room counts as a shop if its kind burns more light than any office: see finish.gd.
const PANES := {
	"cell": [["EMISSION = lamp.rgb * lamp.a * anka_front_show;", "EMISSION = lamp.rgb * mix(min(lamp.a, 1.9), lamp.a, smoothstep(0.03, 0.3, pixel)) * mix(0.45, 1.0, abs(dot(n, VIEW))) * anka_front_show;"],
		["room * anka_through(tint)", "room * (t4.w > 7.0 ? anka_shop_glass(tint) : anka_through(tint))"],
		["vec3 room = t4.w", "if (t6.z > 1.35) share = max(share, anka_front_trading);\n		vec3 room = t4.w"], DULL],
	"shell": [["room * anka_through(tint)", "room * (t[4].w > 7.0 ? anka_shop_glass(tint) : anka_through(tint))"],
		["vec3 room = t[4].w", "if (t[6].z > 1.35) share = max(share, anka_front_trading);\n					vec3 room = t[4].w"], DULL]}


## The engine's shader of that name with these changes. The engine's own, and a warning, where its text has changed so that one of them no longer fits.
static func shader(name: String, more := []) -> Shader:
	var shared := _change(FileAccess.get_file_as_string(HERE + "front.gdshaderinc"), CHANGES)
	var code := _change(FileAccess.get_file_as_string(HERE + name + ".gdshader"), PANES[name] + [["#include \"front.gdshaderinc\"", shared], ["#include \"../", "#include \"res://addons/anka_world/"]] + more) if shared else ""
	if code.is_empty():
		push_warning("The engine's fronts have changed: shops stay as the engine draws them.")
		return load(HERE + name + ".gdshader")
	var out := Shader.new()
	out.code = code
	return out


static func _change(code: String, pairs: Array) -> String:
	for pair in pairs:
		if not code.contains(pair[0]): return ""
		code = code.replace(pair[0], pair[1])
	return code
