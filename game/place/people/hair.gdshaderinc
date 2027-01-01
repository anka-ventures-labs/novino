// Hair, lashes and brows: narrow cards that wear a picture of tapering strands (tools/people/hair.py). Near by they are blended, inner cards first, so that
// strands thinner than a pixel stay soft (hair.gdshader). Farther off they are cut out and smoothed by the samples of a pixel, which is cheaper
// (hair_far.gdshader, CUT). Picture: R tone of each strand, G how deep it lies, A cover. U runs from root to tip. UV2: chance of this card, how dense. On
// the vertices: R how much sky the hair above lets through, G root to tip, B sway, A whether it greys.
#include "light.gdshaderinc"
#include "swing.gdshaderinc"
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hair : source_color = vec3(0.09, 0.075, 0.07);
uniform vec3 tips : source_color = vec3(0.09, 0.075, 0.07);
uniform float grey = 0.0;
varying vec4 room;
varying float roof;
varying flat float close;	// lies on the head all along: 1

void vertex() {
	if (COLOR.b > 0.0001) VERTEX += (inverse(MODEL_MATRIX) * vec4(1.0, 0.0, 0.4, 0.0)).xyz * 0.006 * sin(TIME * 1.7 + VERTEX.y * 9.0 + UV2.x * 2.0) * COLOR.b * COLOR.b;
	if (COLOR.b > 0.0001) VERTEX = swung(VERTEX, smoothstep(0.0, 0.08, COLOR.b) * (0.88 + 0.24 * UV2.x), TANGENT);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	close = dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? 1.0 : 0.0;
	// Not for the shadow of the sun, which is drawn several times and has no use for it.
	roof = 1.0;
	room = vec4(0.0);
	if (PROJECTION_MATRIX[3][3] < 0.5) roof = surroundings(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), room).x;
}

void fragment() {
	// Beyond the horizon of the head such hair would show its inside, and the outline would be made of the corners of strips.
	if (!FRONT_FACING && close > 0.5) discard;
	vec4 s = texture(strands, UV);
	// Small copies of the picture lose cover, and hair would thin out with distance.
	vec2 size = vec2(textureSize(strands, 0));
	vec2 dx = dFdx(UV * size), dy = dFdy(UV * size);
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	float cover = s.a * UV2.y * smoothstep(0.0, 0.06, UV.x + 0.03 * UV2.x) * (1.0 + 0.22 * lod);
	ALPHA = clamp(cover, 0.0, 1.0);
#ifdef CUT
	ALPHA_SCISSOR_THRESHOLD = 0.34;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * size;
#else
	if (ALPHA < 0.03) discard;
#endif
	float tone = (0.55 + 0.9 * s.r + 0.20 * (UV2.x - 0.5));
	vec3 c = mix(hair, tips, smoothstep(0.25, 0.9, COLOR.g + (s.r - 0.5) * 0.4)) * tone * mix(vec3(1.0), vec3(1.40, 1.10, 0.92), UV2.x * COLOR.g * 0.7);
	// Grey comes hair by hair.
	float g = grey * COLOR.a;
	float white = smoothstep(-0.05, 0.35, g * 1.25 - fract(s.r * 2.3 + UV2.x * 3.7));
	// Where hairs are thinner than a pixel their share is all that can be seen. Single ones would break into dashes.
	float part_ = clamp((g * 1.25 + 0.05) / 0.4, 0.0, 1.0);
	float share = 0.4 * part_ * part_ * part_ * (1.0 - 0.5 * part_) + max(g * 1.25 - 0.35, 0.0);
	white = mix(white, share, 0.85 * smoothstep(0.1, 1.5, lod));
	// On a grey head no whole lock stays dark, only single hairs.
	white = max(white, smoothstep(0.45, 0.75, g) * 0.82);
	c = mix(c, vec3(0.30, 0.29, 0.275) * (0.75 + 0.5 * s.r), white * mix(0.55, 1.0, g) * step(0.01, g));
	ALBEDO = c;
	// It says where the hair bulges, whichever side of a strip is seen. Turned round, as the engine does it, it would take its light from the ground.
	flat_n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	strand = normalize(TANGENT);
	NORMAL = mirrors(flat_n, strand, VIEW, 0.55 * (s.r - 0.5) + 0.16 * (UV2.x - 0.5));
	part = vec4(0.0, 1.0, 0.0, 0.0);
	float open_ = COLOR.r * mix(0.45, 1.0, s.g);
	misc = vec4(open_, (s.r - 0.5) * 2.0, 0.0, 0.0);
	wrap = vec3(0.0);
	LIGHT_VERTEX = VERTEX + NORMAL * 0.012;
	// In the shade dark hair is seen by the sky in it and by little else.
	SPECULAR = mix(0.08, 0.62, open_) * clamp(1.0 + 1.6 * (s.r - 0.5), 0.35, 1.5);
	ROUGHNESS = 0.5;
	IRRADIANCE = room;
	// Light passes from hair to hair, and grey ones swallow little of it.
	AO = roof * mix(mix(0.2, 0.7, white * g), 1.0, open_);
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = 3.0 * lens_light(ALBEDO, open_, NORMAL, VIEW);
}
