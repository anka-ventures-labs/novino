shader_type spatial;
render_mode cull_disabled;
// Clothes, shoes and hands of one figure (tools/people/dress.py). Picture: R light and dark of the cloth beside its own middle (0.5), G where trim runs, and on shoes where the bare foot is.
// Relief: normal in R and G, gloss in B. UV2 is metres on the cloth. On the vertices: R open sky, G how far from an edge (1 = 8 cm), B the slot, A where
// weight settles. CUSTOM0 is where the point lies at rest, and its W how it hangs (stock.gd, hang_of).
#include "light.gdshaderinc"
#include "mane.gdshaderinc"
uniform sampler2D picture : filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2D gloss : filter_linear_mipmap_anisotropic;
uniform sampler2DArray weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 top : source_color = vec3(1.0);
uniform vec3 trim : source_color = vec3(1.0);
uniform vec3 legs : source_color = vec3(0.1);
uniform vec3 shoes : source_color = vec3(0.9);
uniform vec3 tie : source_color = vec3(1.0);
uniform vec3 shirt : source_color = vec3(0.92);	// what shows under an open jacket
uniform vec3 leather : source_color = vec3(0.05, 0.045, 0.042);
uniform vec3 sole : source_color = vec3(0.85);
uniform vec3 sock : source_color = vec3(0.9);
uniform vec3 skin : source_color = vec3(0.75, 0.58, 0.47);
uniform vec3 hair : source_color = vec3(0.09, 0.075, 0.07);
uniform int stuff_top = 0;
uniform int stuff_legs = 2;
uniform int stuff_shoes = 8;
uniform int print = 0;
uniform int style = 0;
uniform float number = 0.0;
uniform float tone = 1.0;
uniform float stout = 0.0;	// metres of belly
uniform float seed = 0.0;
// Where the emblem of the school is sewn on, across and high at rest. Nought is without one.
uniform vec2 badge = vec2(0.0);
// Long hair lies on the back from this height at rest upwards. White trim under it would shine between its ends. Nought is without.
uniform float under = 0.0;
// The neck of this cut is so wide that the inside of its back is seen beside the neck, where the body has no skin.
uniform bool low_neck = false;
// By stuff, in the order of tools/people/weave.py: one over metres a tile, roughness, fuzz, strength of relief.
const vec4 STUFFS[13] = {vec4(31.25, 0.80, 0.22, 0.75), vec4(27.8, 0.82, 0.28, 0.8), vec4(27.8, 0.80, 0.25, 0.8), vec4(27.8, 0.86, 0.30, 0.9), vec4(25.0, 0.92, 0.75, 0.9), vec4(27.8, 0.86, 0.45, 0.8), vec4(31.25, 0.80, 0.12, 0.9),
	vec4(13.3, 0.62, 0.10, 0.8), vec4(16.7, 0.50, 0.0, 0.8), vec4(25.0, 0.90, 0.55, 1.0), vec4(22.2, 0.88, 0.65, 0.9), vec4(20.0, 0.55, 0.0, 0.5), vec4(33.3, 0.84, 0.25, 0.9)};
// What people/swing.gd says about now, in the space of the skeleton. 0: how far a hem has swung, and turned. 1: up along the body. 2: the hips. 3: how far a
// tie has swung, 8: away from the chest. 4 to 7: hip and knee of both legs, with how much of a lap they are and how thick.
uniform vec4 swing[9];
varying flat float slot_;
varying vec3 at;

vec3 hung(vec3 v, float how) {
	bool inner = how < 0.0;
	how = abs(how);
	vec3 up = swing[1].xyz;
	if (dot(up, up) < 0.5) return v;
	if (how >= 2.0) {
		vec3 d = swing[3].xyz * (how - 2.0);
		return v + d - swing[8].xyz * min(dot(d, swing[8].xyz), 0.0);
	}
	vec3 q = v - swing[2].xyz;
	q -= up * dot(q, up);
	if (how < 1.0) {
		// 0.4 are the 20 cm of swing.gd. It lies on the body: only outward.
		float w = how * 2.5;
		vec3 d = swing[0].xyz * w * sqrt(w) + cross(up, q) * swing[0].w * w;
		vec3 out_ = normalize(q + vec3(0.0, 0.0, 1e-5));
		// And a finger off it, or the shorts of the broadest men look through their shirts.
		return v + d + out_ * (0.009 * w - min(dot(d, out_), 0.0));
	}
	// A skirt. t is the share of the thigh from the hip down that it hangs beside.
	float t = how - 1.0;
	float w = t * 1.25;
	v += swing[0].xyz * w * w + cross(up, q) * swing[0].w * w;
	// Out of both thighs and of what is between them. On a lap it lies.
	vec3 a = mix(swing[4].xyz, swing[5].xyz, t), b = mix(swing[6].xyz, swing[7].xyz, t);
	float u = clamp(dot(v - a, b - a) / max(dot(b - a, b - a), 1e-6), 0.0, 1.0);
	vec3 along = normalize(mix(swing[5].xyz - swing[4].xyz, swing[7].xyz - swing[6].xyz, u));
	vec3 off = v - mix(a, b, u);
	vec3 across = off - along * dot(off, along);
	// In a long stride front and back stay on their own side of the line between the legs.
	vec3 ahead = normalize(cross(b - a, along)) * (at.z > -0.02 ? 1.0 : -1.0);
	if (abs(at.x) < 0.08) across -= ahead * 2.0 * min(dot(across, ahead), 0.0);
	float far = max(length(across), 1e-4);
	// The turned hem inside stays inside.
	float room = swing[5].w * mix(0.102, 0.088, smoothstep(0.5, 0.8, t)) * smoothstep(0.02, 0.25, t);
	float lap = mix(swing[4].w, swing[6].w, u) * smoothstep(0.10, 0.35, t);
	return v + across * ((max(mix(far, room + 0.004, lap), room) - (inner ? 0.014 : 0.0)) / far - 1.0);
}

void vertex() {
	slot_ = COLOR.b * 10.0;
	at = CUSTOM0.xyz;
	VERTEX += NORMAL * COLOR.a * stout;
	mane_ = under_mane(VERTEX, NORMAL);
	if (CUSTOM0.w != 0.0) VERTEX = hung(VERTEX, CUSTOM0.w);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Nought to one, one inside. How wide a pixel is there (`w`) has to be asked for outside of any branch: where a branch ends inside a block of four pixels the
// answer is anything, and white dots of the emblem ran down the sides of every polo, where front and back meet.
float inside(float x, float half_wide, float w) { w = max(w, 0.0005); return 1.0 - smoothstep(half_wide - w, half_wide + w, abs(x)); }

// A star of five points: how far outside of it p is.
float star(vec2 p, float r, float inner) {
	const vec2 k = vec2(0.809017, -0.587785);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k, p), 0.0) * k;
	p -= 2.0 * max(dot(vec2(-k.x, k.y), p), 0.0) * vec2(-k.x, k.y);
	p.x = abs(p.x);
	p.y -= r;
	vec2 side = inner * vec2(-k.y, k.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, side) / dot(side, side), 0.0, r);
	return length(p - side * h) * sign(p.y * side.x - p.x * side.y);
}

float stroke(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// The crest of VeryGoodSchool (docs/PARODY_SIGNS.md), sewn on in threads: a shield, red above and blue below, and a gold star that is much too large for it, with a tick of approval.
// p is in millimetres from its middle. The last number says how much of it is there.
vec4 crest(vec2 p, float w) {
	w = max(w, 0.15) * 0.6;
	float half_ = p.y > -1.0 ? 14.5 : 14.5 * pow(max(1.0 - (-1.0 - p.y) / 17.5, 0.0), 0.6);
	float shield = max(abs(p.x) - half_, max(p.y - 12.5, -18.5 - p.y));
	float gold = star(p - vec2(0.0, 2.6), 16.5, 0.52);
	float turn = fract(atan(p.x, p.y - 2.6) / TAU * 5.0 + 5.0);
	float tick_ = min(stroke(p, vec2(-4.2, 2.6), vec2(-1.2, -0.6)), stroke(p, vec2(-1.2, -0.6), vec2(4.6, 6.4))) - 1.2;
	vec3 c = mix(vec3(0.80), mix(vec3(0.045, 0.10, 0.52), vec3(0.56, 0.018, 0.025), smoothstep(-w, w, p.y + 1.5)), smoothstep(w, -w, shield + 1.5));
	c = mix(c, vec3(0.80), smoothstep(w, -w, gold - 1.1));
	c = mix(c, mix(vec3(0.90, 0.50, 0.035), vec3(0.66, 0.31, 0.014), smoothstep(0.5 - w * 0.05, 0.5 + w * 0.05, turn)), smoothstep(w, -w, gold));
	c = mix(c, vec3(0.50, 0.014, 0.02), smoothstep(w, -w, tick_));
	return vec4(c, smoothstep(w, -w, min(shield, gold - 1.1)));
}

float leaf(vec2 p, float turn) {
	float c = cos(turn), s = sin(turn);
	p = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	float w = 0.34 * (1.0 - p.y * p.y);
	float ribs = smoothstep(0.10, 0.22, abs(fract(p.y * 5.0 + abs(p.x) * 4.0) - 0.5) * 2.0);
	return step(abs(p.y), 1.0) * smoothstep(w, w - 0.10, abs(p.x)) * ribs;
}

void fragment() {
	int slot = int(slot_ + 0.5);
	vec3 pic = texture(picture, UV).rgb;
	vec3 r = vec3(texture(relief, UV).rg, texture(gloss, UV).r);
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 n0 = NORMAL;
	vec3 n = vec3(r.rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + n0 * n.z);
	float light = pic.r * 2.0;
	if (slot == 2 && pic.g > 0.5) slot = 3;
	bool bare = slot == 3;
	float open_ = COLOR.r;
	if (low_neck && (slot == 0 || slot == 3) && !FRONT_FACING && at.y > 1.24) {
		slot = 3;
		bare = true;
		light = 0.9;
		open_ = 0.7;
		// It faces whoever looks.
		n0 = -n0;
		NORMAL = n0;
	}
	// The skin over the breast meets that of the neck, which is less rosy.
	float throat = low_neck && slot == 3 && FRONT_FACING ? smoothstep(1.27, 1.35, at.y) * smoothstep(0.15, 0.08, abs(at.x)) : 0.0;
	vec3 trim_ = under > 0.0 ? mix(trim, top, smoothstep(under, under + 0.05, at.y) * smoothstep(0.10, 0.08, abs(at.x)) * smoothstep(-0.02, -0.04, at.z)) : trim;
	int stuff = slot == 0 ? stuff_top : slot == 1 ? stuff_legs : slot == 2 ? stuff_shoes : slot == 3 ? 11 : slot == 4 ? 1 : slot == 5 ? 0 : slot >= 8 ? 9 : 8;
	vec3 c = slot == 0 || slot == 9 ? top : slot == 1 ? legs : slot == 2 ? shoes : slot == 3 ? skin * tone : slot == 4 ? tie : slot == 5 ? shirt : slot == 6 ? leather : slot == 7 ? sole : sock;
	float edge = COLOR.g * 0.08;
	float edge_wide = fwidth(edge);
	vec2 wide = fwidth(at.xy);
	// A white line is knitted into the ribs of collar and cuffs.
	if (slot == 9) c = mix(c, trim_, inside(edge - 0.0062, 0.0011, edge_wide));
	// The uniform of VeryGoodSchool has a second one in gold.
	if (slot == 9 && badge.x > 0.0) c = mix(c, vec3(0.80, 0.42, 0.035), inside(edge - 0.0098, 0.0011, edge_wide));
	if (slot == 0 || slot == 1) {
		c = mix(c, trim_, pic.g);
		if (print == 4 && slot == 0) {	// palm leaves of the lagoon, pale on teal
			// Along the cloth and not across the room, or they would be cut to pieces on sleeves and sides.
			vec2 q = UV2 * 10.5;
			vec2 id = floor(q);
			float l = 0.0;
			for (int i = 0; i < 9; i++) {
				vec2 o = id + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
				float h = texelFetch(dots, ivec2(mod(o + 40.0, 256.0)), 0).r, h2 = texelFetch(dots, ivec2(mod(o + 90.0, 256.0)), 0).r;
				l = max(l, leaf((q - o - 0.5 - (vec2(h, h2) - 0.5) * 0.5) * 1.5, h * TAU));
			}
			c = mix(c, trim, l * 0.88);
		}
		if (print == 5 && slot == 0) {	// bands that a lamp finds at night
			float band = max(inside(at.y - 1.30, 0.024, wide.y), inside(at.y - 1.14, 0.024, wide.y)) * step(abs(at.x), 0.30);
			float middle = max(inside(at.y - 1.30, 0.009, wide.y), inside(at.y - 1.14, 0.009, wide.y)) * step(abs(at.x), 0.30);
			c = mix(c, trim, band);
			c = mix(c, vec3(0.62, 0.64, 0.65), middle);
		}
		if (print == 6 && slot == 0) {	// the number of the man, front and back
			vec2 q = vec2(at.x * sign(at.z), at.y - 1.24);
			float ring = inside(length((q - vec2(0.040, 0.0)) * vec2(1.35, 1.0)) - 0.050, 0.011, wide.x + wide.y);
			float bar = number > 0.5 ? inside(q.x + 0.050, 0.011, wide.x) * inside(q.y, 0.061, wide.y) : inside(length((q + vec2(0.050, 0.0)) * vec2(1.35, 1.0)) - 0.050, 0.011, wide.x + wide.y);
			c = mix(c, mix(trim, top, step(0.5, pic.g)), max(ring, bar) * step(abs(at.x), 0.13));
		}
	}
	if (print > 19 && slot == 0) {	// for people of the street
		if (print == 20) {	// a worn pale patch that leans over, nothing that could be read
			vec2 q = mat2(vec2(0.88, 0.47), vec2(-0.47, 0.88)) * vec2(at.x, at.y - 1.275);
			float patch_ = inside(q.x, 0.030 + 0.55 * max(0.055 - abs(q.y), 0.0), wide.x) * inside(q.y, 0.075, wide.y);
			c = mix(c, trim_, patch_ * step(0.0, at.z) * smoothstep(0.15, 0.75, noise(at.xy * 60.0) + 0.2) * 0.7);
		}
		if (print == 21) {	// small pale squares on their corners, on the chest
			vec2 q = vec2(at.x, at.y - 1.235) / 0.040;
			vec2 of = abs(fract(q) - 0.5);
			float gem = inside(of.x + of.y, 0.40, wide.x * 25.0) * step(0.12, abs(of.x + of.y - 0.24)) * step(abs(at.x), 0.10) * step(abs(at.y - 1.235), 0.14) * step(0.0, at.z);
			c = mix(c, trim_, gem * 0.55);
		}
	}
	if (badge.x > 0.0 && slot == 0 && at.z > 0.0) {
		vec4 sewn = crest((at.xy - badge) * 1000.0, (wide.x + wide.y) * 1000.0);
		c = mix(c, sewn.rgb, sewn.a);
	}
	vec4 table = STUFFS[stuff];
	vec2 uv = UV2 * table.x;
	vec4 w = texture(weave, vec3(uv, float(stuff)));
	vec2 dents = (w.rg * 2.0 - 1.0) * table.w;
	NORMAL = normalize(NORMAL + (TANGENT * dents.x + BINORMAL * dents.y) * (bare ? 0.7 : 1.0));
	float fuzz = table.z;
	float rough = table.y;
	float broad = noise(UV2 * 3.1 + seed * 13.0) * 0.6 + noise(UV2 * 9.0 + seed * 5.0) * 0.4;
	if (bare) {
		// The reds of a photographed palm are stronger than a face's.
		float l = clamp(light, 0.0, 1.5);
		c *= mix(vec3(l), pow(vec3(l), vec3(0.75, 1.05, 1.1)), 0.7);
		c *= vec3(1.0) + vec3(0.05, -0.06, -0.07) * (broad - 0.5) * 1.2;
		c *= mix(vec3(1.0), vec3(0.97, 0.87, 0.78), throat);
		rough = mix(0.62, 0.44, smoothstep(0.05, 0.5, r.b));
	} else {
		c *= 1.0 + (w.a - 0.5) * 0.42;
		c *= mix(1.0, w.b, 0.45);
		c *= clamp(light, 0.0, 1.25);
		// Turned over and stitched at the hem: a dark line where the needle went, and the doubled cloth a little raised.
		if (slot == 0 || slot == 1 || slot == 5) {
			float seam = smoothstep(0.0022, 0.0, abs(edge - 0.018));
			c *= 1.0 - 0.16 * seam * (0.6 + 0.4 * step(0.4, fract(UV2.x * 330.0 + UV2.y * 330.0)));
			c *= 1.0 + 0.04 * smoothstep(0.018, 0.012, edge);
		}
		if (slot == 2 || slot == 6 || slot == 7 || slot == 8) rough = mix(0.68, 0.36, smoothstep(0.05, 0.6, r.b));
		if (!FRONT_FACING) c *= 0.72;
	}
	// Real white cloth throws back about three quarters of the light.
	ALBEDO = clamp(c * (bare ? 0.90 : 0.82), vec3(0.0), vec3(0.80));
	ALBEDO = mix(ALBEDO, hair * 0.4, mane_ * 0.92);
	ROUGHNESS = clamp(rough + (broad - 0.5) * 0.08, 0.15, 1.0);
	SPECULAR = bare ? 0.418 : stuff == 6 ? 0.26 : 0.38;
	flat_n = n0;
	strand = vec3(0.0, 1.0, 0.0);
	part = vec4(bare ? 1.0 : 0.0, 0.0, 0.0, bare ? 0.0 : 1.0);
	misc = vec4(open_, 0.0, bare ? 0.0 : fuzz, (slot == 0 || slot == 5) && stuff_top < 2 ? 0.06 : 0.0);
	wrap = bare ? clamp(FREE_PATH * 45.0, vec3(0.0), vec3(0.16)) : vec3(0.0);
	// The skin that stands in for a missing neck is not in the shade of the shirt.
	LIGHT_VERTEX = VERTEX + n0 * 0.008 + (bare && slot_ < 0.5 ? VIEW * 0.14 : vec3(0.0));
	vec4 bounced;
	vec3 town = surroundings((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, bounced);
	IRRADIANCE = bounced;
	AO = town.x * mix(0.16, 1.0, open_) * mix(1.0, w.b, bare ? 0.0 : 0.6) * (1.0 - 0.6 * mane_);
	AO_LIGHT_AFFECT = 0.30;
	EMISSION = (bare ? 3.0 : 1.0) * lens_light(ALBEDO, mix(0.3, 1.0, open_), n0, VIEW);
}
