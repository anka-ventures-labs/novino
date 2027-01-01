shader_type spatial;
render_mode diffuse_lambert, shadows_disabled;
// Far village buildings drawn in one MultiMeshInstance3D: configurable painted walls,
// roof tones, side faces, facade window rows and optional warm night emission.
#define ANKA_SKY_NO_CLOUDS
#include "res://addons/anka_world/lighting/sky.gdshaderinc"

uniform vec3 anka_vlg_roof_a = vec3(0.22, 0.09, 0.06);
uniform vec3 anka_vlg_roof_b = vec3(0.10, 0.16, 0.24);
uniform vec3 anka_vlg_roof_c = vec3(0.30, 0.29, 0.27);
uniform vec2 anka_vlg_roof_split = vec2(0.45, 0.72);
uniform vec3 anka_vlg_side_col = vec3(0.30, 0.27, 0.24);
uniform vec2 anka_vlg_window_grid = vec2(2.2, 3.2);
uniform float anka_vlg_night : hint_range(0.0, 1.0) = 0.0;
uniform float anka_vlg_glow = 1.4;
uniform float anka_vlg_lit_share : hint_range(0.0, 1.0) = 0.42;
uniform vec3 anka_vlg_lamp_col = vec3(1.0, 0.74, 0.38);

varying vec3 anka_vlg_local;
varying vec3 anka_vlg_size;
varying vec3 anka_vlg_face;
varying flat vec2 anka_vlg_house;

float anka_vlg_hash(vec2 q) {
	vec3 p = fract(vec3(q.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	anka_vlg_local = VERTEX + 0.5;
	anka_vlg_size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	anka_vlg_face = NORMAL;
	anka_vlg_house = MODEL_MATRIX[3].xz;
}

void fragment() {
	vec3 m = anka_vlg_local * anka_vlg_size;
	vec3 wall = COLOR.rgb;
	vec3 emit = vec3(0.0);
	float roof_seed = COLOR.a;
	if (anka_vlg_face.y > 0.5) {
		wall = roof_seed < anka_vlg_roof_split.x ? anka_vlg_roof_a
			: roof_seed < anka_vlg_roof_split.y ? anka_vlg_roof_b
			: anka_vlg_roof_c;
	} else if (abs(anka_vlg_face.z) > 0.5) {
		vec2 grid = max(anka_vlg_window_grid, vec2(0.8));
		vec2 cell_uv = vec2(m.x / grid.x, (m.y - 0.3) / grid.y);
		vec2 w = fract(cell_uv);
		if (w.x > 0.25 && w.x < 0.75 && w.y > 0.25 && w.y < 0.75 && m.y > 0.8 && m.y < anka_vlg_size.y - 0.5) {
			wall *= 0.22;
			if (anka_vlg_night > 0.001) {
				float seed = anka_vlg_hash(floor(cell_uv) + floor(anka_vlg_house * 0.1));
				float lit = step(1.0 - anka_vlg_lit_share, seed);
				emit = anka_vlg_lamp_col * (anka_vlg_glow * anka_vlg_night * lit * (0.7 + 0.6 * seed));
			}
		}
	} else {
		wall = mix(wall, anka_vlg_side_col, 0.55);
	}
	ALBEDO = wall;
	EMISSION = emit;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	FOG = anka_distance((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz, length(VERTEX));
}
