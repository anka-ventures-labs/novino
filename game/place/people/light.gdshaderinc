// How people take light: skin, hair, eyes and cloth in one light(). Taken over from Veil's people/light.gdshaderinc (same owner), whose lobes for skin
// and hair are those of Atum World's addons/anka_world/people/person.gdshaderinc. The papers are named there.
//   part    skin, hair, eye, cloth
//   flat_n  the surface without its fine relief
//   strand  direction of the hair, view space
//   wrap    how far light spreads round a curve, by colour
//   misc    open sky, how this strand differs, fuzz of the cloth, light through thin cloth
#include "res://addons/anka_world/environment/field.gdshaderinc"
#include "res://addons/anka_world/environment/bounce.gdshaderinc"

// Metres that red, green and blue travel in skin.
const vec3 FREE_PATH = vec3(0.00367, 0.00137, 0.00068);

varying vec3 place;
varying vec4 part;
varying vec3 flat_n;
varying vec3 strand;
varying vec3 wrap;
varying vec4 misc;

// Chance on a grid of 256: one look instead of four hashes.
uniform sampler2D dots : filter_linear, repeat_enable;

float noise(vec2 p) {
	vec2 f = fract(p);
	return textureLod(dots, (floor(p) + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}

float ggx(float nh, float nv, float nl, float rough) {
	float a = rough * rough;
	float a2 = a * a;
	float d = (nh * a2 - nh) * nh + 1.0;
	return a2 / (PI * d * d) * 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 1e-4);
}

float schlick(float f0, float c) {
	float m = clamp(1.0 - c, 0.0, 1.0);
	float m2 = m * m;
	return f0 + (1.0 - f0) * m2 * m2 * m;
}

float gauss(float b, float x) { return exp(-0.5 * x * x / (b * b)) / (sqrt(TAU) * b); }

// Between two street lamps a camera would find a black shape. Eyes would not, and films cheat with a weak light beside the lens. This is that light: too
// little to be seen by day, when it is a hundredth of the rest, and enough for the longer exposure of the night.
const float LENS_LIGHT = 0.020;	// on cloth; skin gets three times as much, for faces are what is looked for
vec3 lens_light(vec3 albedo, float open_, vec3 n, vec3 v) { return albedo * vec3(1.0, 0.90, 0.78) * (LENS_LIGHT * open_ * (0.25 + 0.75 * max(dot(n, v), 0.0))); }

// What the town lets in here: its sky share, and light thrown back by walls. A person stands out in the street and is no front of a house, which sees only the
// sky over the houses across: they get the share of the ground they stand on, as the distant crowd does, so nobody grows darker in the shade by coming near.
vec3 surroundings(vec3 world_normal, out vec4 bounced) {
	AnkaBounce near = anka_bounce_at(place, world_normal);
	bounced = vec4(anka_bounce_light(near, world_normal), near.weight);
	return vec3(mix(anka_field(place).x, 1.0, near.weight), 0.0, 0.0);
}

// The way hair looks at the sky. A hair mirrors a whole ring of it, of which the part toward the eye is seen, and each hair stands a little otherwise. So dark
// hair in the shade has a sheen that follows its waves and single hairs in it, where the normal of the head alone gives one flat tone. `own` is that of this hair.
vec3 mirrors(vec3 n, vec3 along, vec3 v, float own) {
	vec3 b = v - along * dot(v, along);
	return normalize(n * 0.75 + b * inversesqrt(max(dot(b, b), 1e-4)) * 0.45 + along * own);
}

void light() {
	vec3 h = LIGHT + VIEW;
	h *= inversesqrt(max(dot(h, h), 1e-12));
	float vh = clamp(dot(VIEW, h), 0.0, 1.0);
	float nv = max(dot(NORMAL, VIEW), 1e-3);
	float nl = dot(NORMAL, LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float c0 = max(nl, 0.0);
	float soft_nl = dot(flat_n, LIGHT);
	vec3 energy = LIGHT_COLOR * ATTENUATION;
	vec3 diffuse = vec3(0.0);
	vec3 shine = vec3(0.0);
	if (part.x > 0.01) {
		// Red light wanders farthest under the skin, so it sees the least of the relief and reaches farthest round a curve.
		vec3 c = mix(vec3(nl), vec3(soft_nl), vec3(0.65, 0.35, 0.15));
		vec3 lit = max((c + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0);
		vec3 shade = LIGHT_IS_DIRECTIONAL ? pow(vec3(clamp(ATTENUATION, 0.0, 1.0)), vec3(0.80, 1.0, 1.05)) * LIGHT_COLOR : energy;
		diffuse += part.x * lit * shade / PI;
		float film = ggx(nh, nv, c0, ROUGHNESS * 0.72);
		float under = ggx(nh, nv, c0, min(ROUGHNESS * 1.25, 1.0));
		shine += part.x * mix(under, film, 0.35) * schlick(0.028, vh) * c0 * energy;
	}
	if (part.y > 0.01) {
		vec3 t = strand;
		float sl = clamp(dot(t, LIGHT), -1.0, 1.0);
		float sv = clamp(dot(t, VIEW), -1.0, 1.0);
		float cl = sqrt(1.0 - sl * sl);
		float cv = sqrt(1.0 - sv * sv);
		float cd = max(cos(0.5 * abs(asin(sv) - asin(sl))), 1e-4);
		float cos_phi = clamp(dot(LIGHT - sl * t, VIEW - sv * t) / max(cl * cv, 1e-3), -1.0, 1.0);
		float half_phi = sqrt(clamp(0.5 + 0.5 * cos_phi, 0.0, 1.0));
		vec3 pigment = clamp(ALBEDO, vec3(0.004), vec3(0.95));
		// Broad enough that two locks a few degrees apart do not shine all or nothing; what differs is one hair from the next.
		float b = 0.15;
		float tilt = 0.26 * misc.y;
		float ring = sl + sv + 0.07 + tilt;
		// The broad part is that of a whole lock, the narrow one the shine of smooth hair in the sun.
		float first = mix(gauss(b, ring), gauss(0.065, ring), 0.45) * 0.22 * half_phi * min(schlick(0.046, sqrt(clamp(0.5 + 0.5 * dot(VIEW, LIGHT), 0.0, 1.0))), 0.30);
		float f = schlick(0.046, cd * 0.5);
		vec3 second = gauss(b * 2.0, sl + sv - 0.14 + tilt) * exp(17.0 * cos_phi - 16.78) * (1.0 - f) * (1.0 - f) * f * pow(pigment, vec3(0.8 / cd));
		vec3 through = gauss(b * 0.5 + 0.06, sl + sv - 0.035) * exp(-3.65 * cos_phi - 3.98) * (1.0 - f) * (1.0 - f) * pow(pigment, vec3(0.5 / cd));
		float body = clamp((soft_nl + 0.35) / 1.35, 0.0, 1.0);
		// One hair lets that light through, a head of hair does not: it glows along the outline, where little hair lies behind.
		through *= mix(0.06, 0.6, smoothstep(-0.75, 0.0, soft_nl) * smoothstep(0.65, 0.15, abs(dot(flat_n, VIEW))));
		float sure = misc.x * clamp(1.0 + 0.9 * misc.y, 0.15, 2.0);
		shine += part.y * sure * ((first + second) * body + through) * energy;
		// A shadow is too coarse to fall from one hair to the next, so what lies deeper is told here that it does. In the shade the sky does the same. (Hair that is painted on skin is part skin and knows its depth.)
		diffuse += part.y * (part.y < 0.995 ? 1.0 : mix(0.15, 1.0, misc.x)) * clamp((soft_nl + 0.3) / 1.69, 0.0, 1.0) * mix(1.0, cl, 0.5) * energy / PI;
	}
	float rest = part.z + part.w;
	if (rest > 0.01) {
		float lit = mix(c0, max((soft_nl + 0.2) / 1.44, 0.0), part.z);
		diffuse += rest * lit * energy / PI;
		diffuse += misc.w * max(-soft_nl, 0.0) * energy / PI;
		shine += rest * ggx(nh, nv, c0, ROUGHNESS) * schlick(mix(0.036, 0.025, part.z), vh) * c0 * energy;
		// Loose fibres stand off cloth and catch light at the rim (the inverted Gaussian of Ashikhmin and Premoze 2007).
		if (misc.z > 0.01) {
			float s2 = max(1.0 - nh * nh, 1e-3);
			float d = 1.0 + 4.0 * exp(-nh * nh / (s2 * 0.25)) / (s2 * s2);
			shine += misc.z * d / (PI * 5.0) / (4.0 * (c0 + nv - c0 * nv) + 1e-3) * c0 * energy * sqrt(clamp(ALBEDO, vec3(0.0), vec3(1.0))) * 0.35;
		}
	}
	DIFFUSE_LIGHT += diffuse;
	SPECULAR_LIGHT += shine * SPECULAR_AMOUNT;
}
