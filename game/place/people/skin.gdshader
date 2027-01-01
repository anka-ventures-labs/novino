shader_type spatial;
render_mode cull_disabled;	// the lining of the mouth has gaps. Behind them the inside of the head is drawn, and not the street
// A head. The picture's alpha is the share of hair, the relief holds the normal, the gloss is a smaller picture. On the vertices: R open sky, G how
// sharply the surface curves, B eye, A mouth. After Veil's people/skin.gdshader, same owner.
#include "light.gdshaderinc"
#include "mane.gdshaderinc"
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2D gloss : filter_linear_mipmap_anisotropic;
uniform sampler2DArray weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 hair : source_color = vec3(0.09, 0.075, 0.07);
uniform float grey = 0.0;
uniform vec2 iris = vec2(0.2796, 0.9150);
uniform float ruddy = 0.35;
uniform float stubble = 0.0;
uniform float lips = 0.0;	// how red
uniform float seed = 0.0;
uniform vec3 complexion = vec3(1.0);	// that of somebody in whose place they stand (strangers.gd)
uniform float tone = 1.0;	// lighter or darker, for people who share a face
uniform float sweat = 0.0;
uniform float shaved = 0.0;	// how far the painted hair gives way to scalp
// Creases that come and go with the face, from 0 to 1, set by life.gd together with the shapes.
uniform vec4 brows = vec4(0.0);	// middle of the brow raised, its left end, its right end, knit
uniform vec4 folds = vec4(0.0);	// eyes narrowed, fold beside the mouth left and right, corners of the mouth down
uniform float lined = 0.7;	// more with age

// One crease. `d` is how far the point lies from its middle line and `way` where to, `w` its breadth, `a` how steep. Adds slope in x and y, and depth in z.
void crease(inout vec3 sum, float d, vec2 way, float w, float a) {
	float q = d / w;
	float e = a * exp(-q * q);
	sum += vec3(way * (2.0 * q * e), e);
}

// All creases at a point of the sheet. Both halves of a face are the same but for a little waver, so one half is described.
vec3 creases(vec2 uv, float px) {
	float side = uv.x > 0.5 ? 1.0 : -1.0;
	vec2 p = vec2(abs(uv.x - 0.5), uv.y);
	float waver = noise(uv * vec2(26.0, 60.0) + seed) - 0.5;
	float broken = 0.45 + 0.9 * noise(uv * vec2(44.0, 90.0) + seed * 3.0);
	float fine = smoothstep(0.0032, 0.0010, px) * broken;	// thinner than a pixel is no crease but noise
	vec3 sum = vec3(0.0);
	// Three lines over the forehead. They dip in the middle, and each brow lifts its own end.
	float up = brows.x * smoothstep(0.110, 0.030, p.x) + (side > 0.0 ? brows.y : brows.z) * smoothstep(0.020, 0.075, p.x) * smoothstep(0.155, 0.110, p.x);
	float row = (p.y + 0.006 * cos(p.x * 48.0) + waver * 0.009 - 0.212) / 0.026;
	float nth = clamp(floor(row + 0.5), 0.0, 2.0);
	crease(sum, (row - nth) * 0.026, vec2(0.0, 1.0), 0.0042, up * fine * (nth == 1.0 ? 0.62 : 0.46));
	// Two upright ones between the brows, and one across the root of the nose.
	float d = p.x - 0.0155 - 0.10 * (0.335 - p.y) + waver * 0.005;
	crease(sum, d, vec2(1.0, 0.10), 0.0040, brows.w * 0.75 * smoothstep(0.268, 0.292, p.y) * smoothstep(0.345, 0.322, p.y) * smoothstep(0.0034, 0.0012, px));
	crease(sum, p.y - 0.347 - 6.0 * p.x * p.x, vec2(0.0, 1.0), 0.0040, brows.w * 0.40 * smoothstep(0.030, 0.012, p.x));
	// Crow's feet: three rays from the outer corner of the eye. And the lower lid pushed up.
	vec2 c = p - vec2(0.104, 0.374);
	float r = length(c);
	float turn = atan(c.y, c.x) - 0.10 + waver * 0.12;
	float ray = clamp(floor(turn / 0.42 + 0.5), -1.0, 1.0);
	crease(sum, (turn - ray * 0.42) * r, vec2(-c.y, c.x) / max(r, 1e-4), 0.0030, folds.x * fine * 0.62 * smoothstep(0.030, 0.042, r) * smoothstep(0.072, 0.050, r) * step(0.0, c.x));
	d = p.y - 0.4065 + 2.6 * (p.x - 0.088) * (p.x - 0.088) + waver * 0.004;
	crease(sum, d, vec2(0.0, 1.0), 0.0042, folds.x * 0.40 * broken * smoothstep(0.040, 0.066, p.x) * smoothstep(0.130, 0.105, p.x) * smoothstep(0.0034, 0.0012, px));
	// From the wing of the nose past the corner of the mouth: broad, and the cheek stands over it.
	d = (p.x - 0.0520 - 0.34 * (p.y - 0.462) + waver * 0.004) * 0.947;
	float long_ = smoothstep(0.452, 0.480, p.y) * smoothstep(0.606, 0.560, p.y);
	crease(sum, d, vec2(0.947, -0.322), d > 0.0 ? 0.0075 : 0.0110, (side > 0.0 ? folds.y : folds.z) * 0.52 * long_ * smoothstep(0.0090, 0.0030, px));
	// Below the corners of the mouth, when they are pulled down.
	d = p.x - 0.0800 - 0.16 * (p.y - 0.570) + waver * 0.004;
	crease(sum, d, vec2(0.987, -0.160), 0.0060, folds.w * 0.50 * smoothstep(0.566, 0.580, p.y) * smoothstep(0.622, 0.596, p.y) * smoothstep(0.0060, 0.0020, px));
	sum.x *= side;
	return sum * lined;
}

void vertex() {
	mane_ = under_mane(VERTEX, NORMAL); place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec4 base = texture(picture, UV);
	vec3 r = vec3(texture(relief, UV).rg, texture(gloss, UV).r);
	float eye = smoothstep(0.4, 0.6, COLOR.b);
	// Along the crown the sheets of the men have a seam without painted hair.
	float locks = max(base.a, 0.9 * smoothstep(0.050, 0.025, UV.y)) * (1.0 - eye) * (1.0 - COLOR.a) * (1.0 - shaved);
	vec3 n = vec3(r.rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	vec3 smooth_normal = normalize(NORMAL);
	NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + smooth_normal * n.z);
	float skin = 1.0 - eye - locks;
	vec3 c = base.rgb * tone * mix(vec3(1.0), complexion, skin);
	// Red where blood runs near the surface: cheeks, nose, ears.
	vec2 f = UV - vec2(0.5, 0.42);
	vec2 k = vec2(abs(f.x) - 0.13, f.y + 0.02) / vec2(0.07, 0.06);
	vec2 q = (f + vec2(0.0, 0.03)) / vec2(0.035, 0.05);
	c *= mix(vec3(1.0), vec3(1.10, 0.87, 0.83), clamp(exp(-dot(k, k)) + exp(-dot(q, q)) * 0.8, 0.0, 1.0) * ruddy * skin);
	// The sheet is squeezed fourfold down the neck; undo it for what is fine.
	vec2 even = vec2(UV.x, UV.y < 0.72 ? UV.y : 0.72 + (UV.y - 0.72) * 4.1);
	float blood = noise(even * 38.0 + seed * 1.7) * 0.6 + noise(even * 105.0 + seed) * 0.4 - 0.5;
	c *= vec3(1.0) + vec3(0.05, -0.07, -0.08) * blood * 1.4 * skin;
	vec2 m = vec2(abs(UV.x - 0.5) / 0.068, UV.y);
	float mouth = smoothstep(-0.003, 0.004, m.y - mix(0.5385, 0.5600, m.x * m.x) - 0.0030 * exp(-m.x * m.x * 60.0)) * smoothstep(0.003, -0.005, m.y - mix(0.5885, 0.5610, m.x * m.x)) * smoothstep(0.98, 0.74, m.x) * (1.0 - COLOR.a) * skin;
	c = mix(c, vec3(1.42, 0.52, 0.50) * dot(c, vec3(0.35, 0.5, 0.15)), mouth * lips);
	// Inside the mouth. What light gets in was thrown about between red walls, and teeth stand in the shade of the lips.
	float inside = COLOR.a;
	float deep = inside * (1.0 - smoothstep(0.03, 0.26, COLOR.r));
	float most = max(c.r, max(c.g, c.b));
	float tooth = inside * smoothstep(0.60, 0.40, 1.0 - min(c.r, min(c.g, c.b)) / max(most, 1e-3)) * smoothstep(0.06, 0.20, most);
	c *= mix(vec3(1.0), mix(vec3(2.10, 0.95, 0.90), vec3(1.10, 1.00, 0.88), tooth), inside) * mix(vec3(1.0), mix(vec3(0.62, 0.45, 0.42), vec3(0.75, 0.68, 0.62), tooth), deep);
	float gets = 1.0 - inside * mix(0.65, 0.30, tooth);	// of the light of lamps and the sun, which the lips keep out
	float pore = 0.5;
	if (skin > 0.001) {
		vec4 a = texture(weave, vec3(even * 9.0, 11.0));
		vec4 b = texture(weave, vec3(even.yx * 23.0, 11.0));
		vec2 dents = (a.rg - 0.5) * 0.80 + (b.gr - 0.5) * 0.65;
		NORMAL = normalize(NORMAL + (TANGENT * dents.x + BINORMAL * dents.y) * skin);
		c *= 1.0 + (a.a - 0.5) * 0.16 * skin;
		pore = a.a;
	}
	float wide = fwidth(UV.x);	// asked for out here: at the end of a branch it is anything
	if (dot(brows + folds, vec4(1.0)) > 0.02 && skin > 0.001 && UV.y < 0.64) {
		vec3 bent = creases(UV, wide) * skin;
		NORMAL = normalize(NORMAL - TANGENT * bent.x + BINORMAL * bent.y);
		// Less sky reaches the bottom, and blood is pressed out beside it.
		c *= vec3(1.0) - vec3(0.30, 0.40, 0.44) * min(bent.z, 1.0);
	}
	if (stubble > 0.0) {
		// Roots just under the skin, one by one near by and a cool shade from farther off.
		vec2 b = vec2(abs(UV.x - 0.5), UV.y);
		float lip = smoothstep(0.082, 0.050, b.x) * smoothstep(0.505, 0.530, b.y) * smoothstep(0.566, 0.546, b.y - b.x * 0.55) * mix(0.55, 1.0, smoothstep(0.0, 0.012, b.x));
		float chin = smoothstep(0.085, 0.030, b.x) * smoothstep(0.598, 0.640, b.y) * smoothstep(0.735, 0.69, b.y);
		float jaw = smoothstep(0.27, 0.17, b.x) * smoothstep(0.615, 0.70, b.y + b.x * 0.42) * smoothstep(0.740, 0.70, b.y) * 0.40;
		float where = max(max(lip, chin), jaw) * smoothstep(0.722, 0.700, UV.y) * skin * smoothstep(0.15, 0.75, noise(UV * 34.0 + seed) * 0.8 + stubble * 0.45);
		vec2 cell = UV * vec2(500.0, 430.0);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		vec2 id = floor(cell);
		vec2 off = fract(cell) - 0.5 - (vec2(texelFetch(dots, ivec2(mod(id, 256.0)), 0).r, texelFetch(dots, ivec2(mod(id + 31.0, 256.0)), 0).r) - 0.5) * 0.6;
		float px = max(fwidth(cell.x), fwidth(cell.y));
		float root = smoothstep(0.17 + px * 0.6, 0.13 - px * 0.2, length(off * vec2(1.0, 0.62))) * step(texelFetch(dots, ivec2(mod(id + 77.0, 256.0)), 0).r, 0.35 + 0.6 * where);
		root = mix(root, 0.10, smoothstep(0.5, 1.4, px));
		float much = where * min(stubble, 1.0);
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.82, 0.76, 0.72), much * 0.36);
		c = mix(c, mix(hair * 1.5, vec3(0.30), grey * 0.8), root * much * 0.75);
	}
	c = mix(c, mix(hair * 0.85, vec3(0.30, 0.29, 0.28), grey * 0.9), locks * 0.92);
	float wet = 0.0;
	if (eye > 0.5) {
		// Drawn, not pictured. One unit of the sheet is about 0.30 m on the ball; an iris is 11.3 mm across.
		vec2 e = UV - iris;
		float mm = length(e) * 1000.0;	// iris 19, pupil 6
		float turn = atan(e.y, e.x);
		float lid = COLOR.r;	// shade of the upper lid
		float low = COLOR.g * 8.0;	// mm above the lower lid
		float corner = smoothstep(18.0, 46.0, abs(e.x) * 1000.0);
		c = mix(vec3(0.46, 0.41, 0.36), vec3(0.36, 0.21, 0.17), corner * 0.75);
		float vein = smoothstep(0.075, 0.0, abs(noise(vec2(turn * 9.0 + 1.6 * noise(e * 90.0 + seed), mm * 0.063) + seed) - 0.5)) * smoothstep(20.0, 40.0, mm);
		c = mix(c, vec3(0.40, 0.13, 0.09), vein * (0.12 + 0.20 * corner));
		float streak = noise(vec2(turn * 11.0, mm * 0.10 + 3.0)) * 0.6 + noise(vec2(turn * 26.0, mm * 0.25)) * 0.4;
		vec3 brown = mix(vec3(0.046, 0.021, 0.010), vec3(0.016, 0.0075, 0.004), smoothstep(8.0, 17.0, mm)) * (0.50 + 1.0 * streak);
		brown *= mix(1.0, 0.25, smoothstep(14.5, 18.5, mm));
		brown = mix(vec3(0.0015), brown, smoothstep(5.6, 6.6, mm));
		c = mix(c, brown, smoothstep(20.6, 17.6, mm));
		c *= mix(0.16, 1.0, lid);
		// Tears stand along the lower lid.
		wet = smoothstep(1.1, 0.35, low) * smoothstep(-0.7, 0.0, low);
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		NORMAL = normalize(mix(smooth_normal, normalize(smooth_normal + up * 0.9), wet));
	}
	ALBEDO = mix(c * mix(0.90, 1.0, eye), hair * 0.4, mane_ * 0.92);
	flat_n = smooth_normal;
	strand = normalize(BINORMAL + TANGENT * (UV.x - 0.5) * 1.4);
	part = vec4(skin * gets, locks, eye, 0.0);
	misc = vec4(mix(COLOR.r, 1.0, eye) * 0.25, 0.0, 0.0, 0.0);	// hair on the scalp lies in the shade of the rest
	wrap = clamp(FREE_PATH * max(COLOR.g * 200.0 * (1.0 - eye), 14.0), vec3(0.0), vec3(0.55));
	LIGHT_VERTEX = VERTEX + smooth_normal * 0.010;
	// It is wet, but there is no sky in there to be mirrored: that made it blue. Lamps and the sun still glint a little, for light() has a gloss of its own.
	SPECULAR = 0.418 * skin * (1.0 - 0.92 * inside) + 0.08 * locks + 0.395 * eye;
	ROUGHNESS = clamp(mix(0.60, 0.38, smoothstep(0.02, 0.5, r.b)) + (pore - 0.5) * 0.14 - sweat * 0.16, 0.2, 0.8) * skin + 0.5 * locks + 0.09 * eye;
	ROUGHNESS = mix(ROUGHNESS, 0.36, mouth * 0.7);
	vec4 bounced;
	vec3 town = surroundings((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, bounced);
	IRRADIANCE = bounced;
	AO = town.x * mix(0.22, 1.0, smoothstep(0.0, 0.75, COLOR.r)) * mix(1.0, 0.42, inside) * mix(1.0, 0.45, locks) * (1.0 - 0.6 * mane_);
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = 3.0 * lens_light(ALBEDO, mix(0.3, 1.0, COLOR.r), smooth_normal, VIEW);
	if (!FRONT_FACING) {
		// The far side of the neck, which an open collar lets one see under its foot, is skin like the rest and no hole.
		float foot = smoothstep(0.66, 0.70, UV.y) * (1.0 - COLOR.a);
		ALBEDO = mix(vec3(0.004, 0.001, 0.001), ALBEDO * 0.75, foot);
		SPECULAR = 0.0;
		AO *= foot;
		IRRADIANCE *= foot;
		EMISSION *= foot;
		part = vec4(0.6 * foot, 0.0, 0.0, 0.0);
	}
}
