// Mown grass at the eye's feet. A fixed grid of tufts travels with the eye. Each stands for whatever the whole-number cell
// under it holds, so a cell keeps its tuft whenever the eye comes back. lawn.gd fills in the numbers.
#include "sway.gdshaderinc"
#include "../environment/field.gdshaderinc"
#include "../smaller.gdshaderinc"

// Red: metres into the lawn, as `reads` has them. Green: whether it lies raised by `ground`. Blue: whether it is
// weeds and long grass. And what the picture covers: corner and size.
uniform sampler2D lawn : filter_linear, repeat_disable;
uniform vec4 town;
// Red to metres into the lawn: what stands for its edge, and how many metres a whole step is.
uniform vec2 reads = vec2(0.0, 2.55);
// 0 where blue means something else.
uniform float weedy = 1.0;
// Hills, told by lay() of lawn.gd: the ground's height is `heights` over the same corner and size, in metres from `level`.
uniform bool uneven = false;
uniform sampler2D heights : hint_default_black, filter_linear, repeat_disable;
uniform float level = 0.0;
#ifdef ANKA_LAWN_LUSH
uniform float spacing = 0.14;
uniform float lamplit = 0.0;
#else
uniform float spacing = 0.14;
#endif
uniform float radius = 13.0;
uniform vec2 tall = vec2(0.03, 0.065);
uniform float ground = 0.125;
uniform vec3 low : source_color = vec3(0.2, 0.28, 0.1);
uniform vec3 high : source_color = vec3(0.42, 0.5, 0.2);
// As the ground below has it: see anka_lawn_tint().
uniform vec4 tinge = vec4(0.0);
// The share of it from place to place, and what that map covers: laid.gdshader's `drifts`.
uniform sampler2D drifts : hint_default_white, filter_linear, repeat_disable;
uniform vec4 drifts_town = vec4(0.0, 0.0, 1.0, 1.0);
varying vec3 colour;
// Sky that a blade sees between the others, and over the street.
varying float sees;
#ifdef PICTURED
// Strips of scanned turf, tools/planting/turf.py: how many across and down, metres of one, and the mean colour of each row: green, half dry, dry, broad-leaved weeds.
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 strip = vec4(4.0, 4.0, 0.26, 0.1);
uniform vec3 means[4] : source_color;
// How much of the lawn is worn: thin, dry and low in patches some metres wide. 0 for a green like carpet.
uniform float worn = 0.35;
// How light the picture is let be beside the ground: one sees more of its tips than of the dark between them.
uniform float tips = 0.95;
varying vec2 place;
varying flat vec3 mean;
#endif

void vertex() {
	vec3 slot = MODEL_MATRIX[3].xyz;
	vec3 blade = VERTEX - slot;
	ivec2 cell = ivec2(floor(eye.xz / spacing)) + ivec2(round(slot.xz));
	vec4 h = anka_cell_hash(cell, 101u);
	vec4 k = anka_cell_hash(cell, 102u);
	vec2 root = (vec2(cell) + h.xy) * spacing;
	vec2 spot = (root - town.xy) / town.zw;
	vec4 told = texture(lawn, spot);
	float into = (told.r - reads.x) * reads.y;
	// How far inside its edge the first blade stands.
	float rim = uneven ? 0.02 : 0.3;
	float away = distance(root, eye.xz);
	float there = step(rim, into) * (1.0 - smoothstep(0.55 * radius, radius, away + h.z * 2.0));
	// Nothing grows there: no lawn, or out of reach. Most of the sums below are for the others.
	// A square of hills goes with the eye, and past its border neither the lawn nor the height is known.
	if (into < rim || away > radius + 0.1 || (uneven && spot != clamp(spot, 0.0, 1.0))) {
		VERTEX = vec3(root.x, ground, root.y);
		colour = vec3(0.0);
		sees = 0.0;
#ifdef PICTURED
		place = vec2(0.0);
		mean = vec3(1.0);
#endif
	} else {
		float weeds = step(0.5, told.b) * weedy;
		float drift = anka_patch(root, 2.3, 7u);
		// Weeds stand in clumps with bare ground between them.
		there *= mix(1.0, step(h.y, smoothstep(0.35, 0.7, drift + 0.25 * (k.w - 0.5))), weeds);
		float size = mix(tall.x, tall.y, h.w) * there * mix(0.75, 1.3, drift) * mix(1.0, 1.6 + 3.2 * h.w * h.w, weeds);
#ifdef PICTURED
		// Patches of some metres are worn: paler, shorter and thinner. Where the mower does not reach, at kerbs and walls, a few stand longer.
		float dry = clamp((anka_patch(root, 3.1, 33u) + 0.5 * anka_patch(root, 0.9, 34u) - 1.05 + 0.6 * worn) * 1.5 + 0.5 * (k.y - 0.5) + 0.35 * weeds, 0.0, 1.0);
		float row = dry > 0.72 ? 2.0 : dry > 0.35 ? 1.0 : 0.0;
		if (k.w > mix(0.9985, 0.93, weeds)) row = 3.0;
		mean = means[int(row)];
		// Half a strip on each card.
		place = (vec2(floor(k.z * 2.0 * strip.x) * 0.5, row) + clamp(UV * vec2(0.5, 1.0), 0.004, 0.996)) / strip.xy;
		float edge = 1.0 - smoothstep(rim, rim + 0.25, into);
		// It thins out into the ground, whose colour it has, over more than half of its reach.
		float left = 1.0 - smoothstep(0.35 * radius, radius, away);
		there = step(rim, into) * step(h.z, left * 1.4) * step(0.5 * dry * dry, h.x) * mix(1.0, step(h.y, smoothstep(0.35, 0.7, drift + 0.25 * (k.w - 0.5))), weeds);
		size = strip.w * mix(0.75, 1.2, h.w) * mix(1.0, 0.65, dry) * (1.0 + edge * step(0.45, k.z) * 1.3) * mix(1.0, 1.3 + 1.6 * h.w * h.w, weeds) * mix(0.55, 1.0, left) * there;
#endif
		float a = 6.2832 * k.x;
#ifdef PICTURED
		// Each card leans over, for blades of a lawn do, and so covers the ground also from above.
		vec2 along = vec2(cos(a), sin(a)) * strip.z * mix(0.5, 0.75, h.w), aside = vec2(-sin(a), cos(a)) * mix(0.5, 1.2, k.y) * size;
		vec3 off = vec3(along.x * blade.x + aside.x * blade.y, size * blade.y, along.y * blade.x + aside.y * blade.y) * step(0.001, there);
#else
		blade.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * blade.xz;
		vec3 off = blade * vec3(spacing * 1.5, size, spacing * 1.5) * step(0.001, there);
#endif
		vec3 at = vec3(root.x, told.g > 0.5 ? ground : 0.0, root.y) + off;
		// Every corner on the ground below itself: a tuft is as broad as three blades are high, and on a slope one side of it would hang in the air.
		if (uneven) at.y = textureLod(heights, (at.xz - town.xy) / town.zw, 0.0).r + level + off.y;
		float gust = sin(anka_cloud_clock * 2.1 + dot(root, vec2(0.7, 0.4)));
		at.x += blade.y * blade.y * size * 0.25 * gust;
		VERTEX = at;
		sees = mix(0.4, 1.0, clamp(blade.y, 0.0, 1.0)) * anka_field(at).x;
		// Lit as the lawn it stands in.
#ifdef ANKA_LAWN_LUSH
		NORMAL = normalize(vec3(blade.x * 0.3 + (k.x - 0.5) * 0.5, 1.0, blade.z * 0.3 + (k.y - 0.5) * 0.5));
#else
		NORMAL = normalize(vec3(blade.x * 0.5, 1.0, blade.z * 0.5));
#endif
		if (uneven) {
			// A bank turned from the sun is darker, and blades that are not stand out on it like straw.
			vec2 one = 1.0 / vec2(textureSize(heights, 0));
			// The sampler stops at the first and last texel centres. Count only the distance it travelled.
			// With a single row or column the difference is zero and needs a nonzero divisor.
			vec2 sampled_span = min(one, spot - 0.5 * one) + min(one, 1.0 - 0.5 * one - spot);
			vec2 fall = vec2(
				textureLod(heights, spot - vec2(one.x, 0.0), 0.0).r - textureLod(heights, spot + vec2(one.x, 0.0), 0.0).r,
				textureLod(heights, spot - vec2(0.0, one.y), 0.0).r - textureLod(heights, spot + vec2(0.0, one.y), 0.0).r
			) / (max(sampled_span, 0.5 * one) * town.zw);
			NORMAL = normalize(NORMAL + vec3(fall.x, 0.0, fall.y));
		}
		colour = mix(low, high, clamp(blade.y * 0.75 + 0.35 * (k.y - 0.5) + 0.25 * (anka_patch(root, 7.0, 21u) - 0.5), 0.0, 1.0));
#ifdef PICTURED
		// The ground's own mean, a little lighter and yellower where it is worn, and more alike the farther it is.
#ifdef ANKA_LAWN_LUSH
		colour = mix(low, high, 0.5) * (1.0 + left * (0.85 * (k.y - 0.5) + 0.3 * (anka_patch(root, 4.3, 21u) - 0.5)));
		colour = mix(colour, colour * vec3(1.3, 1.2, 1.1), dry * dry * left);
		if (k.w > 0.955) colour *= mix(vec3(1.0), vec3(1.75, 1.35, 1.15), left);
#else
		colour = mix(low, high, 0.5) * (1.0 + left * (0.24 * (k.y - 0.5) + 0.3 * (anka_patch(root, 4.3, 21u) - 0.5)));
		colour = mix(colour, colour * vec3(1.5, 1.2, 1.1), dry * dry * left);
#endif
#else
		// Here and there a dry blade, and many among weeds.
		colour = mix(colour, vec3(0.32, 0.26, 0.12), step(mix(0.965, 0.5, weeds), k.z) * 0.6);
#endif
		colour *= anka_lawn_tint(root, tinge, textureLod(drifts, (root - drifts_town.xy) / drifts_town.zw, 0.0).r);
	}
}

void fragment() {
#ifdef PICTURED
	vec4 got = texture(turf, place);
	// The picture gives the blade, the place its green.
	// Its tips are lighter than its mean and hide the dark between them from any eye but one that looks down.
#ifdef ANKA_LAWN_LUSH
	vec3 green = colour * tips * mix(vec3(1.0), got.rgb / max(mean, vec3(0.01)), 0.45) * mix(0.9, 1.4, sqrt(clamp(1.0 - fract(place.y * strip.y), 0.0, 1.0)));
#else
	vec3 green = colour * tips * got.rgb / max(mean, vec3(0.01));
#endif
	ALPHA = clamp(got.a * (1.0 + 0.25 * max(ANKA_SMALLER(turf, place), 0.0)), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
#else
	vec3 green = colour;
#endif
#ifdef ANKA_LAWN_LUSH
	green = mix(vec3(dot(green, vec3(0.3, 0.6, 0.1))), green, 1.0 - 0.3 * lamplit) * mix(vec3(1.0), vec3(0.68, 0.9, 1.25), lamplit);
	ALBEDO = green;
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + vec3(0.0, 1e-4, 1e-4));
	BACKLIGHT = green * vec3(0.4, 0.45, 0.1);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	AO = mix(sees, 1.0, 0.4);
#else
	ALBEDO = green;
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + vec3(0.0, 1e-4, 1e-4));
	BACKLIGHT = green * vec3(0.4, 0.45, 0.1);
	ROUGHNESS = 0.9;
	AO = sees;
#endif
}
