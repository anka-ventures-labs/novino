shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert;
// Atum World's lagoon/still.gdshader with three things of this place: a true mirror (place/mirror.gd), the path of the sun and of the moon on the ripples, and
// no net of sunlight on the bed when there is no sun. Everything else is as there:
// Still or slow water over a bed that is seen as far as the water is clear: lagoons, lakes, canals, pools.
// Opaque on purpose: it needs no second picture of the scene, sorts with everything, and can carry screen-space reflections.
// UV.x is metres from the shore, UV.y metres to the bed below.
#include "res://addons/anka_world/vegetation/vegetation.gdshaderinc"
#include "res://addons/anka_world/water/surface.gdshaderinc"
#include "res://addons/anka_world/finite.gdshaderinc"
#include "res://addons/anka_world/environment/mirror.gdshaderinc"
#include "air.gdshaderinc"

// A packed scan of the bed (tools/scan_pack.py), its size in metres, and the bed's colour, linear.
uniform sampler2D bed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bed_metres = 2.0;
uniform vec3 bed_tone = vec3(0.6, 0.56, 0.46);
// Share of light lost in each metre, and the colour that deep water sends back.
uniform vec3 loss = vec3(0.35, 0.06, 0.035);
uniform vec3 body = vec3(0.01, 0.07, 0.08);
// Tiles of a pool, metres. Zero for none.
uniform float tiles = 0.0;
// Metres a second at mast height, where it blows to, and how far the edge laps up and down.
uniform float wind = 1.6;
uniform vec2 blows = vec2(0.8, 0.6);
uniform float lap = 0.008;
// Toward the sun or the moon, whichever shines, and its light on a white card that faces it.
uniform vec3 shines_from = vec3(0.0, 1.0, 0.0);
uniform vec3 shines = vec3(0.0);
uniform float day = 1.0;
// For water that has no mirror: how high the town stands round the eye, as place/skyline.gd reckons it, and what its walls send back. Left to right all the way
// round. Red: the tangent of the height. Green: how many metres off. Without a picture of it there is no town, only sky.
uniform sampler2D skyline : filter_linear, repeat_enable, hint_default_black;
uniform vec3 town = vec3(0.1);
uniform vec3 town_in_sun = vec3(0.0);
// 1 when the sun is gone. What little light then comes out of the water has hardly any colour for an eye or a camera.
uniform float night = 0.0;
// For water that has no mirror: the street lamps round the eye by the way they stand in, as place/skyline.gd reckons them. Where each is, and what it throws on a
// white card one metre off.
uniform sampler2D lamps : filter_nearest, repeat_disable, hint_default_black;
uniform vec3 lamp_tone : source_color = vec3(1.0, 0.84, 0.63);
varying vec3 at;

// Slopes of many crossing waves of whole physics: long ones run faster. Each fades where a pixel cannot hold it.
vec3 ripples(vec2 p, float seconds, float span) {
	vec2 slope = vec2(0.0);
	float lost = 0.0;
	float height = anka_water_slope(wind);
	float along = atan(blows.y, blows.x);
	// Gusts leave smooth lanes.
	float gust = mix(0.35, 1.25, anka_patch(p - blows * seconds * 0.6, 23.0, 71u) * 0.6 + anka_patch(p - blows * seconds * 0.9, 7.0, 72u) * 0.4);
	for (int i = 0; i < 13; i++) {
		float f = float(i);
		float wave = 1.9 * pow(0.74, f);
		float k = 6.2832 / wave;
		// Gravity for the long ones, the water's skin for the short.
		float speed = sqrt(9.81 * k + 7.3e-5 * k * k * k);
		float turn = along + sin(f * 2.399 + 0.7) * 1.35;
		vec2 way = vec2(cos(turn), sin(turn));
		float bent = 1.7 * anka_patch(p + f * 13.0, wave * 5.0, uint(80 + i));
		float share = exp2(-pow(span * 2.2 / wave, 2.0));
		float steep = height * gust * 0.40;
		slope += way * cos(dot(p, way) * k - speed * seconds + f * 1.9 + bent * 3.0) * steep * share;
		lost += steep * steep * 0.5 * (1.0 - share * share);
	}
	return vec3(slope, sqrt(lost));
}

// What a ripple sends to the eye where nothing has drawn a mirror: the sky where the ray goes, and the town as a band under it. `hidden` as in mirror_seen().
vec3 open_air(vec3 n, vec3 eye, float hidden) {
	vec2 toward = normalize(eye.xz + 1e-5);
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (int i = 0; i < 5; i++) {
		float t = (float(i) + 0.5) / 5.0 * 2.0 - 1.0;
		vec3 r = reflect(-eye, normalize(n + vec3(toward.x, 0.0, toward.y) * hidden * t * 2.2));
		r.y = max(abs(r.y), 0.002);
		vec3 c = anka_atmosphere(r);
		// Clouds are wide: the middle ray stands for all.
		if (i == 2) c = anka_sky(r, true);
		c = (c + novino_air(r)) * balance;
		vec2 there = textureLod(skyline, vec2(atan(r.z, r.x) / 6.2831853, 0.5), 0.0).rg;
		float up = r.y / max(length(r.xz), 1e-3);
		// Roofs and crowns of trees make no straight line.
		float under = 1.0 - smoothstep(there.r * 0.75 - 0.004, there.r * 1.12 + 0.004 + hidden * 0.5, up);
		vec4 air = anka_distance(r, there.g);
		vec3 wall = town + town_in_sun * max(-dot(normalize(r.xz + 1e-5), normalize(anka_sun_dir.xz + 1e-5)), 0.0);
		c = mix(c, mix(wall, air.rgb * balance, air.a), under * step(1e-4, there.r));
		float weight = exp(-2.4 * t * t) * (i == 2 ? 1.5 : 1.0);
		sum += c * weight;
		all += weight;
	}
	return sum / all;
}

// Each lamp draws its streak toward the eye by the same law as the sun and the moon in fragment().
float streaks(vec3 n, vec3 eye, vec3 here, float hidden) {
	int all = textureSize(lamps, 0).x;
	float turn = fract(atan(-eye.z, -eye.x) / 6.2831853) * float(all);
	float rough = hidden * hidden + 0.0002;
	float sum = 0.0;
	for (int i = -2; i <= 2; i++) {
		vec4 lamp = texelFetch(lamps, ivec2((int(turn) + i + all) % all, 0), 0);
		vec3 to = lamp.xyz - here;
		float far = dot(to, to);
		float lean = max(dot(normalize(to * inversesqrt(far) + eye), n), 1e-3);
		lean *= lean;
		sum += lamp.w / far * exp(-(1.0 - lean) / lean / (2.0 * rough)) / (lean * lean) * smoothstep(2.0, 1.2, abs(float(i) + 0.5 - fract(turn)));
	}
	return min(sum / (8.0 * rough * max(dot(n, eye), 0.08)), 12.0);
}

void vertex() {
	VERTEX.y += lap * sin(anka_cloud_clock * 0.9 + dot(VERTEX.xz, vec2(0.11, 0.07))) * smoothstep(6.0, 0.0, UV.x);
	at = VERTEX;
}

void fragment() {
	vec3 here = anka_finite(at);
	// Metres from the shore and to the bed, which have no value where the place has none.
	vec2 shore = anka_somewhere(at) ? UV : vec2(10.0, 1.0);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - here);
	float span = anka_bounded(max(length(dFdx(here.xz)), length(dFdy(here.xz))));
	vec3 wave = ripples(here.xz, anka_cloud_clock, span);
	// The shore stills them.
	wave *= smoothstep(-0.2, 1.6, shore.x) * 0.8 + 0.2;
	vec3 n = normalize(vec3(-wave.x, 1.0, -wave.y));
	n = anka_water_visible(n, eye, wave.z);
	float deep = max(shore.y, 0.0);
	// Where the bent ray meets the bed.
	vec3 down = refract(-eye, n, 0.75);
	vec2 spot = here.xz + down.xz / max(-down.y, 0.3) * deep;
	vec3 got = texture(bed, spot / bed_metres).rgb;
	vec3 floor_ = bed_tone * (0.55 + 0.9 * got.b) * mix(0.86, 1.1, anka_patch(spot, 5.0, 90u));
	if (tiles > 0.0) {
		vec2 e = abs(fract(spot / tiles) - 0.5);
		float seen = span / tiles;
		floor_ *= 1.0 - 0.3 * smoothstep(0.46 - seen, 0.5, max(e.x, e.y)) * smoothstep(0.6, 0.15, seen);
	}
	// Light that the ripples gather on the bed.
	float a = anka_patch(spot * 1.0 + anka_cloud_clock * vec2(0.13, 0.07), 0.55, 91u);
	float b = anka_patch(spot * 1.13 - anka_cloud_clock * vec2(0.09, 0.12), 0.47, 92u);
	float net = pow(max(1.0 - abs(a - b) * 1.6, 0.0), 9.0);
	floor_ *= 1.0 + (net - 0.32) * 0.75 * smoothstep(0.05, 0.5, deep) * smoothstep(0.35, 0.06, span) * exp(-deep * loss.g * 4.0) * day;
	float path = deep * (1.0 / max(-down.y, 0.3) + 1.25);
	vec3 through = exp(-loss * path);
	// Sand at the waterline is wet, and so darker.
	floor_ *= mix(0.62, 0.8, smoothstep(0.0, 0.5, deep));
	vec3 colour = floor_ * through + body * (1.0 - through);
	colour = mix(colour, vec3(dot(colour, vec3(0.2126, 0.7152, 0.0722))) * vec3(0.85, 1.0, 1.12), night * 0.6);
	float mirror = anka_water_fresnel(dot(n, eye), wave.z);
	ALBEDO = colour * (1.0 - mirror);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 seen;
	if (anka_mirror_on > 0.5) {
		float dice = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		seen = anka_mirror_seen(n, eye, wave.z + 0.006, dice, VIEW_MATRIX, PROJECTION_MATRIX);
	} else {
		seen = open_air(n, eye, wave.z + 0.006);
		seen += lamp_tone * streaks(n, eye, here, wave.z) * night;
	}
	// Ripples that lean toward the light send it here (Cox and Munk).
	vec3 half_ = normalize(shines_from + eye);
	float c = max(dot(half_, n), 1e-3);
	float spread = wave.z * wave.z + 0.0007;
	float facets = exp(-(1.0 - c * c) / (c * c) / (2.0 * spread)) / (2.0 * PI * spread * c * c * c * c);
	seen += min(shines * PI * facets / (4.0 * max(dot(n, eye), 0.08)) * step(0.0, shines_from.y), vec3(24.0)) * 0.5;
	EMISSION = seen * mirror;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}
