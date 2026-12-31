shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Hair, lashes and brows: narrow cards that wear a picture of tapering strands (tools/people/hair.py). Cut out and smoothed by the samples of a pixel, so
// that they need no sorting. Picture: R tone of each strand, G how deep it lies, A cover. U runs from root to tip. UV2: chance of this card, how dense. On
// the vertices: R how much sky the hair above lets through, G root to tip, B sway, A whether it greys.
#include "light.gdshaderinc"
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hair : source_color = vec3(0.09, 0.075, 0.07);
uniform vec3 tips : source_color = vec3(0.09, 0.075, 0.07);
uniform float grey = 0.0;
varying vec4 room;
varying float roof;

void vertex() {
	if (COLOR.b > 0.0001) VERTEX += (inverse(MODEL_MATRIX) * vec4(1.0, 0.0, 0.4, 0.0)).xyz * 0.006 * sin(TIME * 1.7 + VERTEX.y * 9.0 + UV2.x * 2.0) * COLOR.b * COLOR.b;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 bounced;
	roof = surroundings(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), bounced).x;
	room = bounced;
}

void fragment() {
	vec4 s = texture(strands, UV);
	// Small copies of the picture lose cover, and hair would thin out with distance.
	vec2 size = vec2(textureSize(strands, 0));
	vec2 dx = dFdx(UV * size), dy = dFdy(UV * size);
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	float cover = s.a * UV2.y * smoothstep(0.0, 0.06, UV.x + 0.03 * UV2.x) * (1.0 + 0.22 * lod);
	ALPHA = clamp(cover, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.34;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * size;
	float tone = 0.55 + 0.9 * s.r + 0.35 * (UV2.x - 0.5);
	vec3 c = mix(hair, tips, smoothstep(0.25, 0.9, COLOR.g + (s.r - 0.5) * 0.4)) * tone * mix(vec3(1.0), vec3(1.40, 1.10, 0.92), UV2.x * UV.x * 0.7);
	// Grey comes hair by hair.
	float g = grey * COLOR.a;
	float white = smoothstep(-0.12, 0.12, g * 1.15 - fract(s.r * 5.3 + UV2.x * 3.7) - 0.02);
	c = mix(c, vec3(0.40, 0.385, 0.36) * (0.75 + 0.5 * s.r), white * step(0.01, g));
	ALBEDO = c;
	NORMAL = normalize(NORMAL);
	flat_n = NORMAL;
	strand = normalize(TANGENT);
	part = vec4(0.0, 1.0, 0.0, 0.0);
	float open_ = COLOR.r * mix(0.45, 1.0, s.g);
	misc = vec4(open_, (s.r - 0.5) * 2.0, 0.0, 0.0);
	wrap = vec3(0.0);
	LIGHT_VERTEX = VERTEX + NORMAL * 0.012;
	SPECULAR = 0.3;
	ROUGHNESS = 0.5;
	IRRADIANCE = room;
	AO = roof * mix(0.2, 1.0, open_);
	AO_LIGHT_AFFECT = 0.3;
}
