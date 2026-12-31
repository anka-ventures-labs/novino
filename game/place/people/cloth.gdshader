shader_type spatial;
render_mode cull_disabled;
// Clothes, shoes and hands of one figure (tools/people/dress.py). Picture: R light and dark of the cloth beside its own middle (0.5), G where trim runs.
// Relief: normal in R and G, gloss in B. UV2 is metres on the cloth. On the vertices: R open sky, G how far from an edge (1 = 8 cm), B the slot, A where
// weight settles. CUSTOM0 is where the point lies at rest.
#include "light.gdshaderinc"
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
// By stuff, in the order of tools/people/weave.py: one over metres a tile, roughness, fuzz, strength of relief.
const vec4 STUFFS[13] = {vec4(31.25, 0.80, 0.22, 0.75), vec4(27.8, 0.82, 0.28, 0.8), vec4(27.8, 0.80, 0.25, 0.8), vec4(27.8, 0.86, 0.30, 0.9), vec4(25.0, 0.92, 0.75, 0.9), vec4(27.8, 0.86, 0.45, 0.8), vec4(31.25, 0.80, 0.12, 0.9),
	vec4(13.3, 0.62, 0.10, 0.8), vec4(16.7, 0.50, 0.0, 0.8), vec4(25.0, 0.90, 0.55, 1.0), vec4(22.2, 0.88, 0.65, 0.9), vec4(20.0, 0.55, 0.0, 0.5), vec4(33.3, 0.84, 0.25, 0.9)};
varying flat float slot_;
varying vec3 at;

void vertex() {
	slot_ = COLOR.b * 10.0;
	at = CUSTOM0.xyz;
	VERTEX += NORMAL * COLOR.a * stout;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float inside(float x, float half_wide) { float w = max(fwidth(x), 0.0005); return 1.0 - smoothstep(half_wide - w, half_wide + w, abs(x)); }

// An open book in a ring, white threads on the cloth. p is in millimetres from its middle.
float emblem(vec2 p) {
	float w = max(fwidth(p.x) + fwidth(p.y), 0.15) * 0.6;
	float ring = smoothstep(w, -w, abs(length(p) - 16.5) - 0.75);
	// Two pages that sink toward the back of the book.
	vec2 q = vec2(abs(p.x), p.y);
	float bend = 2.2 * sin(clamp(q.x / 10.5, 0.0, 1.0) * 2.6);
	float page = max(max(q.x - 10.5, 0.7 - q.x), max(q.y - 5.4 - bend, -6.6 + bend * 0.9 - q.y));
	float lines = max(abs(fract((q.y - bend) / 3.2) - 0.5) * 3.2 - 1.25, max(2.6 - q.x, q.x - 8.6));
	float back = max(abs(q.y + 7.7 - bend * 0.9) - 0.5, q.x - 10.8);
	return max(ring, max(smoothstep(w, -w, page) * mix(0.35, 1.0, smoothstep(-w, w, lines)), smoothstep(w, -w, back)));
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
	bool bare = slot == 3;
	int stuff = slot == 0 ? stuff_top : slot == 1 ? stuff_legs : slot == 2 ? stuff_shoes : slot == 3 ? 11 : slot == 4 ? 1 : slot == 5 ? 0 : slot >= 8 ? 9 : 8;
	vec3 c = slot == 0 || slot == 9 ? top : slot == 1 ? legs : slot == 2 ? shoes : slot == 3 ? skin * tone : slot == 4 ? tie : slot == 5 ? shirt : slot == 6 ? leather : slot == 7 ? sole : sock;
	float edge = COLOR.g * 0.08;
	// A white line is knitted into the ribs of collar and cuffs.
	if (slot == 9) c = mix(c, trim, inside(edge - 0.0062, 0.0011));
	if (slot == 0 || slot == 1) {
		c = mix(c, trim, pic.g);
		if (print == 4 && slot == 0) {	// palm leaves of the lagoon, pale on teal
			vec2 q = vec2(at.x + sign(at.x) * max(abs(at.x) - 0.17, 0.0) * -0.3, at.y) * 10.5;
			if (at.z < 0.0) q.x += 0.37;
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
			float band = max(inside(at.y - 1.30, 0.024), inside(at.y - 1.14, 0.024)) * step(abs(at.x), 0.30);
			float middle = max(inside(at.y - 1.30, 0.009), inside(at.y - 1.14, 0.009)) * step(abs(at.x), 0.30);
			c = mix(c, trim, band);
			c = mix(c, vec3(0.62, 0.64, 0.65), middle);
		}
		if (print == 6 && slot == 0) {	// the number of the man, front and back
			vec2 q = vec2(at.x * sign(at.z), at.y - 1.24);
			float ring = inside(length((q - vec2(0.040, 0.0)) * vec2(1.35, 1.0)) - 0.050, 0.011);
			float bar = number > 0.5 ? inside(q.x + 0.050, 0.011) * inside(q.y, 0.061) : inside(length((q + vec2(0.050, 0.0)) * vec2(1.35, 1.0)) - 0.050, 0.011);
			c = mix(c, mix(trim, top, step(0.5, pic.g)), max(ring, bar) * step(abs(at.x), 0.13));
		}
	}
	if (badge.x > 0.0 && slot == 0 && at.z > 0.0) c = mix(c, trim, emblem((at.xy - badge) * 1000.0));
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
	ROUGHNESS = clamp(rough + (broad - 0.5) * 0.08, 0.15, 1.0);
	SPECULAR = bare ? 0.418 : stuff == 6 ? 0.26 : 0.38;
	flat_n = n0;
	strand = vec3(0.0, 1.0, 0.0);
	part = vec4(bare ? 1.0 : 0.0, 0.0, 0.0, bare ? 0.0 : 1.0);
	misc = vec4(COLOR.r, 0.0, bare ? 0.0 : fuzz, (slot == 0 || slot == 5) && stuff_top < 2 ? 0.06 : 0.0);
	wrap = bare ? clamp(FREE_PATH * 45.0, vec3(0.0), vec3(0.16)) : vec3(0.0);
	LIGHT_VERTEX = VERTEX + n0 * 0.008;
	vec4 bounced;
	vec3 town = surroundings((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, bounced);
	IRRADIANCE = bounced;
	AO = town.x * mix(0.16, 1.0, COLOR.r) * mix(1.0, w.b, bare ? 0.0 : 0.6);
	AO_LIGHT_AFFECT = 0.30;
	EMISSION = (bare ? 3.0 : 1.0) * lens_light(ALBEDO, mix(0.3, 1.0, COLOR.r), n0, VIEW);
}
