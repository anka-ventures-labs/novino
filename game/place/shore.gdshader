shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert, cull_disabled;
// The last metres before the water: Atum World's lagoon/strand.gdshader, with the beach's own trodden relief running out into sand that the lap has washed
// smooth, dark and shining where it is soaked, and a thin line of foam and shell grit where the last one stopped. UV.x is metres from the land's edge.
#include "res://addons/anka_world/vegetation/vegetation.gdshaderinc"
#include "res://addons/anka_world/finite.gdshaderinc"
#include "res://addons/anka_world/shore/sand.gdshaderinc"

uniform sampler2D scan : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metres = 2.0;
uniform vec3 low = vec3(0.4, 0.36, 0.28);
uniform vec3 high = vec3(0.7, 0.66, 0.55);
uniform float relief = 1.0;
uniform float patches = 0.12;
uniform float level = -0.1;
uniform float soaked = 0.05;
// 1 for sand, 0 for stones and grass, which keep the look they had.
uniform float beach = 0.0;
// Tones of the dry beach that it runs on from, linear.
uniform vec3 beach_low = vec3(0.45);
uniform vec3 beach_high = vec3(0.78);
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
global uniform float anka_cloud_clock;
varying vec3 at;
varying vec3 up;

void vertex() { at = VERTEX; up = NORMAL; }

void fragment() {
	vec3 here = anka_finite(at);
	vec3 a = texture(scan, here.xz / metres).rgb;
	vec3 b = texture(scan, vec2(here.x * 0.51 + here.z * 0.86, here.z * 0.51 - here.x * 0.86) / (metres * 1.31) + 0.37).rgb;
	vec3 got = mix(a, b, smoothstep(0.35, 0.65, anka_patch(here.xz, metres * 1.7, 11u)));
	vec3 colour = mix(low, high, clamp(got.b, 0.0, 1.0)) * mix(1.0 - patches, 1.0 + patches, anka_patch(here.xz, 7.0, 21u) * 0.6 + anka_patch(here.xz, 31.0, 22u) * 0.4);
	float span = anka_bounded(length(fwidth(here.xz)));
	float over = here.y - level;
	// How far the last laps came, which is never a straight line.
	float reach = soaked * (0.75 + 0.9 * anka_patch(here.xz, 2.6, 23u) + 0.35 * anka_patch(here.xz, 0.7, 24u));
	float wet = 1.0 - smoothstep(reach * 0.75, reach * 1.35, over);
	float film = 1.0 - smoothstep(reach * 0.12, reach * 0.55, over);
	float show = smoothstep(0.03, 0.006, span);
	vec2 slope = vec2(0.5 - got.r, got.g - 0.5) * 2.0 * relief * show;
	float open = 1.0;
	if (beach > 0.5) {
		vec3 to_eye = normalize(CAMERA_POSITION_WORLD - here);
		float near = 1.0 - smoothstep(18.0, 45.0, distance(CAMERA_POSITION_WORLD, here));
		// Prints fade out toward the water.
		float trodden = 1.0 - smoothstep(0.3, 1.5, UV.x + 0.5 * (anka_patch(here.xz, 0.9, 25u) - 0.5));
		AnkaSand sand = anka_sand(here.xz, 1.0, 0.0, vec2(1.0, 0.0), sun, to_eye, near);
		float patch_ = anka_sand_patch(here.xz, 6.0) * 0.5 + anka_sand_patch(here.xz + 71.0, 0.35) * 0.3 + anka_sand_hash(floor(here.xz * 180.0)) * 0.2 * near + 0.1 * (1.0 - near);
		vec3 dry = mix(beach_low, beach_high, clamp(patch_ + sand.height * 4.0, 0.0, 1.0));
		colour = mix(colour, dry, 1.0 - smoothstep(0.6, 2.2, UV.x));
		slope = mix(slope * 0.35, sand.slope, trodden);
		open = mix(1.0, sand.open, trodden);
		// Shells and foam that the last lap left.
		float line = exp(-pow((over - reach * 1.12) / 0.0045, 2.0));
		float grit = step(0.62, anka_sand_hash(floor(here.xz * 70.0))) * show + 0.38 * (1.0 - show);
		colour = mix(colour, vec3(0.82, 0.8, 0.75), line * grit * 0.55);
	}
	// Water in the pores takes a good half of the light, the film on top gives the sky back.
	colour *= mix(vec3(1.0), vec3(0.42, 0.40, 0.38), wet);
	ALBEDO = colour;
	ROUGHNESS = mix(mix(0.95, 0.42, wet), 0.08, film);
	SPECULAR = mix(0.3, 0.5, wet);
	AO = open;
	AO_LIGHT_AFFECT = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up + vec3(-slope.x, 0.0, -slope.y) * mix(1.0, 0.12, wet)), 0.0)).xyz);
}
