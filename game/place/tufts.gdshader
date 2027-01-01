shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_lambert, specular_disabled;
// A lawn from where the blades of planting/lawn.gd end to some seventy metres off, in three rings (tufts.gd): low tufts that stand up before each other. Without them it is a drawn surface there. A fixed grid
// travels with the eye, as the blades do, but each corner knows its own cell (UV2), so nothing is drawn once for each tuft. The scan of the blades near by is nine tenths
// empty and nothing is left of it from ten metres. So these blades are reckoned here, and each as softly as a pixel is wide.
#include "res://addons/anka_world/vegetation/vegetation.gdshaderinc"
#include "res://addons/anka_world/environment/field.gdshaderinc"
#include "res://place/thin.gdshaderinc"
uniform vec3 eye = vec3(0.0);
uniform sampler2D lawn : filter_linear, repeat_disable;
uniform vec4 town;
uniform sampler2D drifts : hint_default_white, filter_linear, repeat_disable;
uniform vec4 drifts_town = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 tinge = vec4(0.0);
uniform float spacing = 0.24;
// Where they come, are all there, begin to go and are gone, metres.
uniform vec4 span = vec4(4.0, 9.0, 14.0, 23.0);
uniform float ground = 0.125;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
// How high, metres, and how wide one blade is.
uniform vec2 tall = vec2(0.038, 0.074);
uniform float blade = 0.013;
// How far the street lamps are up.
uniform float lamplit = 0.0;
varying vec3 colour;
varying float sees;
varying float up;
varying float across;       // in blades
varying float side;         // from one end of the tuft to the other, -1 to 1

void vertex() {
	ivec2 cell = ivec2(floor(eye.xz / spacing)) + ivec2(round(UV2));
	vec4 h = anka_cell_hash(cell, 131u), k = anka_cell_hash(cell, 132u);
	vec2 root = (vec2(cell) + h.xy) * spacing;
	vec4 told = textureLod(lawn, (root - town.xy) / town.zw, 0.0);
	vec3 way = CAMERA_POSITION_WORLD - vec3(root.x, ground, root.y);
	float away = length(way);
	// From above a tuft is a comb that lies there. The blades on the ground are seen then.
	float share = smoothstep(0.42, 0.24, way.y / away) * smoothstep(span.x, span.y, away) * smoothstep(span.w, span.z, away);
	// Those with a high throw come last and go first, and every one grows out of the ground.
	float there = step(0.35, told.r * 2.55) * smoothstep(h.z, h.z + 0.15, share * 1.15);
	float worn = 0.0, thin = 0.0;
	if (there > 0.02) {
		worn = anka_patch(root, 2.9, 83u) * 0.6 + anka_patch(root, 0.9, 81u) * 0.4;
		thin = novino_thin(worn, anka_patch(root, 0.37, 82u), anka_patch(root, 0.15, 80u), 9.0);
		// Few stand where it is worn, and low.
		there *= mix(1.0, 0.6, thin) * step(thin * 0.6, k.w);
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
	if (there < 0.02) VERTEX = vec3(0.0);
	else {
		float size = mix(tall.x, tall.y, h.w * h.w) * there;
		// Turned to the eye by and large: seen from its end a tuft was a leaf that lay there.
		vec2 to = normalize(way.xz + vec2(1e-4));
		float a = atan(to.x, -to.y) + 1.5 * (k.x - 0.5), wide = spacing * mix(0.9, 1.9, k.y);
		up = 1.0 - UV.y;
		side = UV.x * 2.0 - 1.0;
		across = UV.x * wide / blade + floor(k.w * 900.0);
		vec2 along = vec2(cos(a), sin(a)) * wide * VERTEX.x, aside = vec2(-sin(a), cos(a)) * (k.z - 0.5) * size * up;
		VERTEX = vec3(root.x + along.x + aside.x, (told.g > 0.5 ? ground : 0.0) + size * up, root.y + along.y + aside.y);
		NORMAL = normalize(vec3((h.x - 0.5) * 0.9, 1.0, (h.y - 0.5) * 0.9));
		// The colour of the ground there, as turf.gd draws it.
		colour = mix(low, high, 0.5) * anka_lawn_tint(root, tinge, textureLod(drifts, (root - drifts_town.xy) / drifts_town.zw, 0.0).r);
		colour *= mix(vec3(0.9, 0.96, 0.95), vec3(1.35, 1.18, 1.08), smoothstep(0.52, 0.8, worn)) * mix(0.9, 1.25, 1.0 - way.y / away) * mix(1.02, mix(0.84, 1.22, k.y), smoothstep(17.0, 6.0, away) * 0.2 + 0.8) * (h.y > 0.95 ? vec3(1.5, 1.25, 1.1) : vec3(1.0));
		colour = novino_straw(colour, thin, 9.0);
		// As the ground under them looks from there, by day and under lamps.
		colour *= mix(vec3(1.02, 1.0, 0.62), vec3(0.56, 0.68, 1.35), lamplit);
		sees = anka_field(VERTEX).x;
	}
}

float throw(float n) { return fract(sin(n * 78.233) * 43758.5453); }

void fragment() {
	// Two rows of blades, one behind the other. Each leans and has a height and a tone of its own.
	float tops = 0.0, tone = 1.0;
	for (int i = 0; i < 2; i++) {
		float x = across * (i == 0 ? 1.0 : 0.73) + float(i) * 31.7;
		float own = throw(floor(x));
		float off = abs(fract(x) - 0.5 + (own - 0.5) * 0.7 * up + side * 0.35 * up) * 2.0;
		float top = mix(0.25, 1.0, own * own) * (1.0 - off * off);
		if (top > tops) tone = mix(0.76, 1.35, throw(floor(x) + 0.5));
		tops = max(tops, top);
	}
	float ends = 1.0 - side * side;
	float pixel = fwidth(across), soft = max(fwidth(up), 0.02);
	float share = clamp((tops * ends - up) / soft + 0.5, 0.0, 1.0);
	// Where a pixel is wider than a blade it holds a share of many. Their outline stays torn: as a smooth dome each tuft was a scale of a fish.
	float torn = mix(0.5, 1.0, throw(floor(across * 0.22))) * mix(0.75, 1.0, throw(floor(across * 0.09) + 0.3));
	float many = smoothstep(0.4, 1.4, pixel);
	share = mix(share, smoothstep(1.0, 0.25, up / max(ends * torn, 0.05)), many);
	ALPHA = share;
	ALPHA_SCISSOR_THRESHOLD = novino_turn > 0.0 ? 0.5 + 0.84 * novino_calm * (anka_dither(FRAGCOORD.xy + 17.0) - 0.5) : 0.5;
	// From afar no blade has a tone any more, but each bunch of them has.
	vec3 green = colour * mix(tone, mix(0.8, 1.22, throw(floor(across * 0.22) + 0.7)), many) * mix(0.84, 1.34, mix(up, 0.5, many * 0.15));
	ALBEDO = green;
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + vec3(0.0, 1e-4, 1e-4));
	BACKLIGHT = green * vec3(0.4, 0.45, 0.2) * (1.0 - 0.7 * lamplit);
	ROUGHNESS = 0.9;
	// As the lawn under it: with more, those that leaned away from the eye were blue with sky.
	SPECULAR = 0.2;
	AO = sees * mix(0.75, 1.0, up);
}
