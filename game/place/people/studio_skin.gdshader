shader_type spatial;
// The head of a performer of the private studio, on our skeleton and in our light (tools/people/studio/fit.py). Their sheet holds only the face. Its alpha
// is how deep a fold lies, the relief holds the slope, the gloss is a smaller picture. On the vertices: R open sky, G how sharply the surface curves, B eye,
// and on the scalp how dense the roots are, A mouth. UV2: what it is, and how far inside the hairline. After skin.gdshader; how the sheet is read follows Veil's people/v32/skin.gdshader, same owner.
#include "light.gdshaderinc"
#include "mane.gdshaderinc"
uniform vec3 hair : source_color = vec3(0.02);
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D gloss : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 roots = vec3(0.012, 0.008, 0.006);
uniform vec2 iris = vec2(0.5);
uniform vec3 flesh = vec3(0.45, 0.24, 0.16);	// where there is no sheet: neck, ears, back
uniform vec3 dye = vec3(0.04, 0.018, 0.008);	// of the iris
uniform vec3 beard = vec3(0.0);	// jaw, upper lip and chin
uniform vec3 bristle = vec3(0.02);
uniform float silver = 0.0;
uniform vec3 sheet = vec3(0.30, 0.30, 0.0);	// metres of the sheet, across and down
uniform float seed = 0.0;
uniform vec3 complexion = vec3(1.0);	// as in skin.gdshader
uniform float tone = 1.0;
uniform float sweat = 0.0;

// Creases that come and go with the face, as in skin.gdshader, but laid out for this sheet, which is the same for every performer.
uniform vec4 brows = vec4(0.0);	// middle of the brow raised, its left end, its right end, knit
uniform vec4 folds = vec4(0.0);	// eyes narrowed, fold beside the mouth left and right, corners of the mouth down
uniform float lined = 0.5;	// how deep they get: a fifth at eighteen, one in old age

varying flat int kind;

// One crease. `d` is how far the point lies from its middle line and `way` where to, `w` its breadth, `a` how steep. Adds slope in x and y, and depth in z.
void crease(inout vec3 sum, float d, vec2 way, float w, float a) {
	float q = d / w;
	float e = a * exp(-q * q);
	sum += vec3(way * (2.0 * q * e), e);
}

// All creases at a point of the sheet, of which one unit is 0.215 m. One half is described, and a little waver tells both apart. Young skin makes no lines, it only bends: the same
// creases are then broader and hardly deep.
vec3 creases(vec2 uv, float px) {
	float side = uv.x > 0.5 ? 1.0 : -1.0;
	vec2 p = vec2(abs(uv.x - 0.5), uv.y);
	float waver = noise(uv * vec2(19.0, 42.0) + seed) - 0.5;
	float broken = 0.45 + 0.9 * noise(uv * vec2(32.0, 64.0) + seed * 3.0);
	float soft = 2.1 - 1.1 * smoothstep(0.15, 0.8, lined);
	float fine = smoothstep(0.0045, 0.0014, px) * broken;	// thinner than a pixel is no crease but noise
	vec3 sum = vec3(0.0);
	// Three lines over the forehead, lower in the middle. Each brow lifts its own end.
	float up = brows.x * smoothstep(0.200, 0.050, p.x) + (side > 0.0 ? brows.y : brows.z) * smoothstep(0.040, 0.130, p.x) * smoothstep(0.265, 0.190, p.x);
	float row = (p.y - 0.007 * cos(p.x * 38.0) + waver * 0.012 - 0.202) / 0.040;
	float nth = clamp(floor(row + 0.5), 0.0, 2.0);
	crease(sum, (row - nth) * 0.040, vec2(0.0, 1.0), 0.0056 * soft, up * fine * (nth == 1.0 ? 0.55 : 0.40));
	// Two upright ones between the brows, and one across the root of the nose.
	float d = p.x - 0.0270 - 0.12 * (0.350 - p.y) + waver * 0.007;
	crease(sum, d, vec2(1.0, 0.12), 0.0055 * soft, brows.w * 0.65 * smoothstep(0.298, 0.325, p.y) * smoothstep(0.392, 0.365, p.y) * smoothstep(0.0048, 0.0017, px));
	crease(sum, p.y - 0.397 - 4.0 * p.x * p.x, vec2(0.0, 1.0), 0.0055 * soft, brows.w * 0.32 * smoothstep(0.046, 0.018, p.x));
	// Crow's feet: three rays from the outer corner of the eye. And the lower lid pushed up.
	vec2 c = p - vec2(0.246, 0.428);
	float r = length(c);
	float turn = atan(c.y, c.x) - 0.08 + waver * 0.14;
	float ray = clamp(floor(turn / 0.42 + 0.5), -1.0, 1.0);
	crease(sum, (turn - ray * 0.42) * r, vec2(-c.y, c.x) / max(r, 1e-4), 0.0042 * soft, folds.x * fine * 0.52 * smoothstep(0.030, 0.050, r) * smoothstep(0.100, 0.066, r) * step(0.0, c.x));
	d = p.y - 0.500 + 4.5 * (p.x - 0.165) * (p.x - 0.165) + waver * 0.006;
	crease(sum, d, vec2(0.0, 1.0), 0.0060 * soft, folds.x * 0.34 * broken * smoothstep(0.080, 0.115, p.x) * smoothstep(0.250, 0.215, p.x) * smoothstep(0.0048, 0.0017, px));
	// From the wing of the nose past the corner of the mouth: broad, and the cheek stands over it. This one even a child has.
	float t = p.y - 0.598;
	float lean = 0.62 - 2.2 * t;
	float even = inversesqrt(1.0 + lean * lean);
	d = (p.x - 0.099 - (0.62 - 1.1 * t) * t + waver * 0.006) * even;
	crease(sum, d, vec2(1.0, -lean) * even, (d > 0.0 ? 0.0115 : 0.0165) * soft, (side > 0.0 ? folds.y : folds.z) * mix(0.62, 0.46, lined) * smoothstep(0.592, 0.630, p.y) * smoothstep(0.785, 0.715, p.y) * smoothstep(0.0130, 0.0045, px));
	// Below the corners of the mouth, when they are pulled down.
	d = p.x - 0.1370 - 0.22 * (p.y - 0.765) + waver * 0.006;
	crease(sum, d, vec2(0.977, -0.215), 0.0085 * soft, folds.w * 0.42 * smoothstep(0.752, 0.772, p.y) * smoothstep(0.835, 0.800, p.y) * smoothstep(0.0090, 0.0030, px));
	sum.x *= side;
	return sum * lined;
}

// Where the face is pushed together, its own lines and pores deepen: forehead, between the brows, round the eyes, beside the mouth.
float pressed(vec2 uv) {
	float x = abs(uv.x - 0.5);
	float mouth = smoothstep(0.06, 0.12, x) * smoothstep(0.24, 0.17, x) * smoothstep(0.58, 0.64, uv.y) * smoothstep(0.86, 0.78, uv.y);
	float eyes = smoothstep(0.17, 0.24, x) * smoothstep(0.36, 0.17, abs(uv.y - 0.44) + x) + smoothstep(0.47, 0.49, uv.y) * smoothstep(0.55, 0.51, uv.y) * smoothstep(0.26, 0.20, x);
	float brow = smoothstep(0.31, 0.27, uv.y) * max(brows.x, (uv.x > 0.5 ? brows.y : brows.z) * smoothstep(0.03, 0.12, x));
	float knit = brows.w * smoothstep(0.075, 0.035, x) * smoothstep(0.28, 0.31, uv.y) * smoothstep(0.43, 0.39, uv.y);
	return clamp(brow + knit + folds.x * min(eyes, 1.0) + max(uv.x > 0.5 ? folds.y : folds.z, folds.w) * mouth, 0.0, 1.0);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	kind = int(UV2.x + 0.5);
	mane_ = under_mane(VERTEX, NORMAL);
}

void fragment() {
	bool pictured = kind == 0;
	float mask = pictured ? 1.0 - smoothstep(0.970, 0.995, UV.x) : 0.0;
	vec4 base = texture(picture, UV);
	vec3 r = vec3(texture(relief, UV).rg, texture(gloss, UV).r);
	float eye = kind == 2 ? 1.0 : 0.0;
	float tooth = kind == 5 ? 1.0 : 0.0;
	float skin = 1.0 - eye - tooth;
	float fold = (1.0 - base.a) * mask;
	vec3 smooth_normal = normalize(NORMAL);
	vec2 slope = (r.rg * 2.0 - 1.0) * 0.3 * mask;	// drawn five times too steep, and shown half as steep again
	vec3 c = mix(flesh, base.rgb, mask) * tone * complexion * (1.0 - 0.45 * fold);
	vec2 metres = pictured ? UV * sheet.xy : UV * 0.30;
	float shine = mix(0.35, r.b, mask);
	// The brows of the sheet. Hair does not shine as skin does.
	const vec3 SEEN = vec3(0.30, 0.59, 0.11);
	float drawn = mask * smoothstep(0.62, 0.30, dot(base.rgb, SEEN) / dot(flesh, SEEN));
	float wide = fwidth(UV.x);	// asked for out here: at the end of a branch it is anything
	float pore = 0.5;
	float wet = 0.0;
	float locks = 0.0;
	if (kind <= 1) {
		// What the camera of the studio did not see: how blood and pores vary, finer than their sheet.
		vec2 fine = metres / 0.30;
		float blood = noise(fine * 38.0 + seed * 1.7) * 0.6 + noise(fine * 105.0 + seed) * 0.4 - 0.5;
		c *= vec3(1.0) + vec3(0.05, -0.07, -0.08) * blood * mix(1.2, 0.3, mask);
		vec4 a = texture(weave, vec3(fine * 9.0, 11.0));
		vec4 b = texture(weave, vec3(fine.yx * 23.0, 11.0));
		slope += ((a.rg - 0.5) * 0.80 + (b.gr - 0.5) * 0.65) * mix(0.9, 0.45, mask);
		c *= 1.0 + (a.a - 0.5) * mix(0.14, 0.05, mask);
		pore = a.a;
		if (pictured) {
			// Roots on the scalp, so that nothing pale shows between the strips. UV2.y is 0.5 where they begin and one more is 24 mm.
			float inside = (UV2.y - 0.5) * 24.0 + (noise(metres * 900.0) - 0.5) * 3.0;
			// Under a full head of hair it is as good as dark. Where the sides are shaved, COLOR.b is low and skin shows.
			float dense = mix(COLOR.b, 0.98, smoothstep(3.0, 11.0, inside) * smoothstep(0.5, 0.8, COLOR.b));
			if (dot(brows + folds, vec4(1.0)) > 0.02 && UV.y < 0.87) {
				float much = pressed(UV) * lined * mask;
				slope *= 1.0 + 1.1 * much;
				c *= 1.0 - 0.30 * fold * much;
				vec3 bent = creases(UV, wide) * mask;
				slope += vec2(-bent.x, bent.y);
				// Less sky reaches the bottom, and blood is pressed out beside it.
				c *= vec3(1.0) - vec3(0.26, 0.36, 0.40) * min(bent.z, 1.0);
			}
			locks = dense * (0.66 * smoothstep(-5.8, 8.8, inside) + 0.34 * smoothstep(1.5, 11.2, inside)) * (0.90 + 0.10 * noise(metres * 2600.0));
		}
	} else if (kind == 6) {
		// The rims of the lids and the corner of the eye.
		c = mix(flesh, vec3(0.42, 0.17, 0.13), 0.45) * tone;
		shine = 1.0;
	} else if (kind == 3) {
		c = vec3(0.17, 0.045, 0.040);
		shine = 1.0;
	} else if (kind == 4) {
		c = vec3(0.34, 0.120, 0.105) * (0.85 + 0.3 * noise(metres * 2400.0));
		shine = 0.9;
	} else if (kind == 5) {
		c = vec3(0.64, 0.575, 0.485);
	} else {
		// Drawn, not pictured, as in skin.gdshader. One unit of the sheet is 0.30 m on the ball; an iris is 11.3 mm across.
		vec2 e = UV - iris;
		float mm = length(e) * 1000.0;	// iris 19, pupil 6
		float turn = atan(e.y, e.x);
		float low = COLOR.g * 8.0;	// mm above the lower lid
		float corner = smoothstep(18.0, 46.0, abs(e.x) * 1000.0);
		c = mix(vec3(0.46, 0.41, 0.36), vec3(0.36, 0.21, 0.17), corner * 0.75);
		float vein = smoothstep(0.075, 0.0, abs(noise(vec2(turn * 9.0 + 1.6 * noise(e * 90.0 + seed), mm * 0.063) + seed) - 0.5)) * smoothstep(20.0, 40.0, mm);
		c = mix(c, vec3(0.40, 0.13, 0.09), vein * (0.12 + 0.20 * corner));
		float streak = noise(vec2(turn * 11.0, mm * 0.10 + 3.0)) * 0.6 + noise(vec2(turn * 26.0, mm * 0.25)) * 0.4;
		vec3 brown = mix(dye * 1.15, dye * 0.42, smoothstep(8.0, 17.0, mm)) * (0.50 + 1.0 * streak);
		brown *= mix(1.0, 0.25, smoothstep(14.5, 18.5, mm));
		brown = mix(vec3(0.0015), brown, smoothstep(5.6, 6.6, mm));
		c = mix(c, brown, smoothstep(20.6, 17.6, mm));
		c *= mix(0.16, 1.0, COLOR.r);
		// Tears stand along the lower lid.
		wet = smoothstep(1.1, 0.35, low) * smoothstep(-0.7, 0.0, low);
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		NORMAL = normalize(mix(smooth_normal, normalize(smooth_normal + up * 0.9), wet));
	}
	locks *= skin;
	skin -= locks;
	if (skin > 0.001) NORMAL = normalize(smooth_normal + TANGENT * slope.x + BINORMAL * slope.y);
	// What is seen of the skin between roots lies in their shade and is hardly red any more. Left as it was, each thin place in dark hair was an orange patch.
	c = mix(mix(c, dot(c, SEEN) * vec3(1.06, 1.0, 0.94), 0.75 * locks) * (1.0 - 0.65 * locks), roots, locks);
	ALBEDO = mix(c * mix(0.90, 1.0, eye), hair * 0.4, mane_ * 0.92);
	flat_n = smooth_normal;
	strand = normalize(BINORMAL + TANGENT * 0.2);
	// The lips keep sun and lamps out of the mouth, as in skin.gdshader.
	float inside = kind == 3 || kind == 4 ? 1.0 : 0.0;
	part = vec4(skin * (1.0 - 0.7 * drawn) * (1.0 - 0.65 * inside), locks, eye, tooth * 0.8);
	// Light goes through teeth and from one to the next, so the gaps between them are not black.
	float open_ = mix(COLOR.r, max(COLOR.r, 0.55), tooth);
	misc = vec4(mix(open_, 1.0, eye) * 0.25, 0.0, 0.0, 0.0);
	wrap = clamp(FREE_PATH * max(COLOR.g * 200.0 * (1.0 - eye), 14.0), vec3(0.0), vec3(0.55)) * (1.0 - 0.8 * locks);
	LIGHT_VERTEX = VERTEX + smooth_normal * 0.010;
	SPECULAR = 0.418 * skin * (1.0 - 0.8 * drawn) * (1.0 - 0.9 * inside) + 0.08 * locks + 0.395 * eye + 0.42 * tooth;
	ROUGHNESS = clamp(mix(0.62, 0.36, shine) + 0.15 * fold + (pore - 0.5) * 0.14 + 0.25 * drawn - sweat * 0.16, 0.2, 0.8) * skin + 0.5 * locks + 0.09 * eye + 0.24 * tooth;
	vec4 bounced;
	vec3 town = surroundings((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, bounced);
	IRRADIANCE = bounced;
	AO = town.x * mix(0.22, 1.0, smoothstep(0.0, 0.75, open_)) * (1.0 - fold) * mix(1.0, 0.5, COLOR.a * (1.0 - 0.6 * tooth)) * mix(1.0, 0.45, locks) * (1.0 - 0.6 * mane_);
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = 3.0 * lens_light(ALBEDO, mix(0.3, 1.0, open_), smooth_normal, VIEW);
}
