shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert, shadows_disabled;
// Far fields to the horizon: warped agricultural blocks split into crop parcels,
// ditches/waterways and farm tracks, with optional pass-through of an unloaded town plan
// inside `anka_fld_town`. Guarded by anka_finite() and anka_bounded() for horizon slivers.
#define ANKA_SKY_NO_CLOUDS
#include "res://addons/anka_world/vegetation/vegetation.gdshaderinc"
#include "res://addons/anka_world/lighting/sky.gdshaderinc"
#include "res://addons/anka_world/paving/lies.gdshaderinc"
#include "res://addons/anka_world/finite.gdshaderinc"

// Optional town-plan pass-through (disabled when anka_fld_town.z <= 0.0).
uniform sampler2D anka_fld_land : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D anka_fld_drifts : hint_default_white, filter_linear, repeat_disable;
uniform vec4 anka_fld_town = vec4(0.0, 0.0, 0.0, 0.0);
// Where a place draws ground of its own (x, z, wide, deep). Nothing of the fields is drawn there.
uniform vec4 anka_fld_hole = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec3 anka_fld_tones[16];
uniform vec4 anka_fld_drift[16];
uniform int anka_fld_row_of[11];

// Field layout: block size (m), warp (scale m, amplitude m), parcel size (min_w, span_w, min_l, span_l).
uniform vec2 anka_fld_block = vec2(330.0, 250.0);
uniform vec2 anka_fld_warp = vec2(700.0, 260.0);
uniform vec4 anka_fld_parcel = vec4(11.0, 14.0, 62.0, 30.0);

// Four linear crop/ground tones and three cumulative share thresholds (0..1).
uniform vec3 anka_fld_crop_a = vec3(0.115, 0.100, 0.052);
uniform vec3 anka_fld_crop_b = vec3(0.062, 0.108, 0.030);
uniform vec3 anka_fld_crop_c = vec3(0.070, 0.075, 0.065);
uniform vec3 anka_fld_crop_d = vec3(0.130, 0.105, 0.070);
uniform vec3 anka_fld_shares = vec3(0.16, 0.80, 0.89);

// Parcel borders, tracks and ditches/water channels (linear colours + widths in metres).
uniform vec3 anka_fld_border_col = vec3(0.060, 0.075, 0.030);
uniform vec3 anka_fld_track_col = vec3(0.160, 0.145, 0.115);
uniform vec3 anka_fld_water_col = vec3(0.030, 0.055, 0.062);
// x: parcel border width, y: track half-width at block edge, z: water ditch half-width (<= 0 disables water).
uniform vec3 anka_fld_widths = vec3(0.5, 6.0, 3.0);

varying vec3 at;
varying vec3 anka_fld_nrm;

void vertex() {
	at = VERTEX;
	anka_fld_nrm = normalize(NORMAL);
}

void fragment() {
	vec2 pos = anka_finite(at).xz;
	if (all(greaterThan(pos, anka_fld_hole.xy)) && all(lessThan(pos, anka_fld_hole.xy + anka_fld_hole.zw))) {
		discard;
	}
	vec3 col;
	float rough = 0.95;
	float spec = 0.2;
	bool in_town = false;
	if (anka_fld_town.z > 0.0 && anka_fld_town.w > 0.0) {
		vec2 where = (pos - anka_fld_town.xy) / anka_fld_town.zw;
		if (all(greaterThan(where, vec2(0.0))) && all(lessThan(where, vec2(1.0)))) {
			in_town = true;
			int finish = anka_lies(pos);
			if (finish == ANKA_WATER) {
				discard;
			}
			int row = finish == ANKA_GROUND ? int(texture(anka_fld_land, where).r * 255.0 + 0.5) : anka_fld_row_of[clamp(finish, 0, 10)];
			if (row < 0 || row > 15) {
				row = clamp(anka_fld_row_of[6], 0, 15);
			}
			col = anka_fld_tones[row] * mix(0.85, 1.15, anka_patch(pos, 23.0, 5u)) * anka_lawn_tint(pos, anka_fld_drift[row], texture(anka_fld_drifts, where).r);
		}
	}
	if (!in_town) {
		vec2 blk_sz = max(anka_fld_block, vec2(20.0));
		float warp_sc = max(anka_fld_warp.x, 10.0);
		vec2 warp_off = vec2(anka_patch(pos, warp_sc, 1u), anka_patch(pos, warp_sc, 2u)) * anka_fld_warp.y;
		vec2 q = (pos + warp_off) / blk_sz;
		ivec2 blk_id = ivec2(floor(q));
		vec4 blk_hash = anka_cell_hash(blk_id, 7u);
		vec2 in_blk = fract(q) * blk_sz;
		vec2 plot_xy = blk_hash.x < 0.5 ? in_blk : in_blk.yx;
		vec2 plot_sz = vec2(
			max(anka_fld_parcel.x + anka_fld_parcel.y * blk_hash.y, 2.0),
			max(anka_fld_parcel.z + anka_fld_parcel.w * blk_hash.z, 4.0)
		);
		vec4 plot_hash = anka_cell_hash(blk_id * 64 + ivec2(floor(plot_xy / plot_sz)), 9u);
		col = plot_hash.x < anka_fld_shares.x ? anka_fld_crop_a
			: plot_hash.x < anka_fld_shares.y ? anka_fld_crop_b
			: plot_hash.x < anka_fld_shares.z ? anka_fld_crop_c
			: anka_fld_crop_d;
		col *= mix(0.80, 1.20, plot_hash.y);

		float px_m = anka_bounded(length(fwidth(pos)));
		vec2 plot_mod = mod(plot_xy, plot_sz);
		vec2 edge_d = min(plot_mod, plot_sz - plot_mod);
		float border_w = max(anka_fld_widths.x, 0.0);
		if (border_w > 0.01) {
			float border_m = (1.0 - smoothstep(border_w * 0.4, border_w + px_m, min(edge_d.x, edge_d.y))) * min(1.0, 0.8 / max(px_m, 0.01));
			col = mix(col, anka_fld_border_col, border_m);
		}

		vec2 blk_edge = min(in_blk, blk_sz - in_blk);
		float edge_min = min(blk_edge.x, blk_edge.y);
		if (anka_fld_widths.y > 0.05) {
			float track_m = 1.0 - smoothstep(max(anka_fld_widths.y - 1.0, 0.0), anka_fld_widths.y + px_m, edge_min);
			col = mix(col, anka_fld_track_col, track_m);
		}
		if (anka_fld_widths.z > 0.05) {
			float water_m = 1.0 - smoothstep(max(anka_fld_widths.z - 1.0, 0.0), anka_fld_widths.z + px_m, edge_min);
			col = mix(col, anka_fld_water_col, water_m);
			rough = mix(rough, 0.20, water_m);
			spec = mix(spec, 0.65, water_m);
		}
		col *= mix(0.90, 1.10, anka_patch(pos, 90.0, 5u));
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	FOG = anka_distance((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz, length(VERTEX));
	NORMAL = normalize((VIEW_MATRIX * vec4(anka_fld_nrm, 0.0)).xyz);
}
