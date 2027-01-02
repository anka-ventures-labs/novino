extends RefCounted
## Lawns that hold up beside the blades of grass, streets that shine in the rain, and plants that change their form without a pattern of dots. A few lines go into the engine's text when the game
## starts, as mirror.gd does with wet streets, and nothing is copied. Where the engine has changed, it stays as it is and says so.

const Paving := preload("res://addons/anka_world/paving/paving.gd")
const PLANTS := "res://addons/anka_world/vegetation/vegetation.gdshaderinc"
## Red: 128 at the edge of a lawn, more inside. Alpha: where no blade may stand. One dot is a metre, out of tools/lawns.py.
const LAWNS := "res://data/lawns.bin"
## Blades and clover from above, out of tools/sward.py. So many metres are one of its sides.
const SWARD := "res://data/sward.bin"
const GROUND := [
	["uniform vec4 grain[ROWS];", """uniform vec4 grain[ROWS];
uniform sampler2D lawns : filter_linear, repeat_disable;
#include "res://place/sward.gdshaderinc"
#include "res://place/thin.gdshaderinc"
#include "res://place/rows.gdshaderinc"
// How far the street lamps are up.
uniform float lamplit = 0.0;
// How far wet streets are drawn as below: 1, or 0 where place/mirror.gd does it. `street_lamps` is place/skyline.gd's picture of the lamps round the eye.
uniform float film = 0.0;
uniform sampler2D street_lamps : filter_nearest, repeat_disable, hint_default_black;
uniform vec3 street_tone = vec3(0.0);
// Head and tail lamps of the vehicles near by: place/beams.gd.
const int CARS = 12;
uniform int cars = 0;
uniform vec4 car_lamps[CARS];
uniform vec3 car_tones[CARS];

// Lamps in the water on a street. Each draws its light toward the eye, the longer the rougher the film is, by the law of place/water.gdshader. Sideways it stays
// narrow, for at a low angle a stone's slope to the side hardly turns the light.
float novino_streak(vec4 lamp, vec3 n, vec3 eye, vec3 here, vec3 lens, float steep) {
	vec3 to = lamp.xyz - here;
	float far = dot(to, to), rough = steep * steep + 0.0003;
	float tilt = max(dot(normalize(to * inversesqrt(far) + eye), n), 1e-3);
	tilt *= tilt;
	vec2 away = lamp.xz - lens.xz, look_ = normalize(eye.xz + 1e-5);
	float off = (away.x * look_.y - away.y * look_.x) / max(length(away), 1.0) / (0.007 + steep * 0.13 + 0.15 / max(length(away), 1.0));
	return lamp.w / far * exp(-(1.0 - tilt) / tilt / (2.0 * rough) - off * off) / (tilt * tilt) / (8.0 * rough * max(dot(n, eye), 0.08));
}

// Those of the vehicles alone: on the full level the mirror has all others.
vec3 novino_cars(vec3 n, vec3 eye, vec3 here, vec3 lens, float steep) {
	vec3 light = vec3(0.0);
	for (int i = 0; i < cars; i++) {
		// Low lamps close to the road lie in it longer than its stones alone would draw them, for drops and wheels stir the film. A hard upper limit made an oval with an edge of each.
		float much = novino_streak(car_lamps[i], n, eye, here, lens, steep * 1.35 + 0.04);
		light += much * 10.0 / (10.0 + much) * car_tones[i];
	}
	return light;
}

vec3 novino_streaks(vec3 n, vec3 eye, vec3 here, vec3 lens, float steep) {
	int all = textureSize(street_lamps, 0).x;
	float turn = fract(atan(-eye.z, -eye.x) / 6.2831853) * float(all);
	float sum = 0.0;
	for (int i = -2; i <= 2; i++) sum += novino_streak(texelFetch(street_lamps, ivec2((int(turn) + i + all) % all, 0), 0), n, eye, here, lens, steep);
	return street_tone * min(sum, 14.0) + novino_cars(n, eye, here, lens, steep);
}"""],
	# Lawn and paving are divided by one map, the same that the blades stand by, and not by a rule here and by squares of two metres there. It falls by four tenths a metre at the edge.
	["	if (r > 254) {", "	// Metres from the edge of a lawn, where that is known.\n	float rim = 9.0;\n	if (r > 254 || own < 0 && (r == split_rows.x || r == split_rows.y)) {"],
	["float inner = min(lie.g * 6.4 - split.x, lie.b * 8.0 - split.y);", "float inner = (textureLod(lawns, (p - town_near.xy) / town_near.zw, 0.0).r - 0.5) * 2.5;\n		rim = inner;"],
	# Rain leaves a film on the whole of a paved street, not only in its puddles: the sky and the lamps lie in it.
	["		anka_wet_look(water, colour, rough, shine);", """		bool street = drift[r].w <= 0.0;
		bool walk = street && look[r].w < 0.5 && !upright;
		if (street) water.x = max(water.x, 0.82 * wet * step(0.001, water.x));
		if (walk) {
			// Slabs have sunk here and there, and small puddles stand on them.
			float dip = smoothstep(0.6, 0.7, anka_patch(p, 2.1, 86u) * 0.65 + anka_patch(p, 0.7, 87u) * 0.35) * wet * step(0.001, water.x);
			water = max(water, vec2(dip, dip * 0.85));
		}
		anka_wet_look(water, colour, rough, shine);
		if (street && film > 0.0 && !upright) {
			// Where the film is thin the stones look out of it and break up what lies in it. x: how much mirrors, y: how steep it is where no pixel shows it.
			float thin = anka_patch(p, 1.9, 84u) * 0.55 + anka_patch(p, 0.43, 85u) * 0.45;
			lies = vec2(water.x * mix(mix(0.45, 1.0, smoothstep(0.3, 0.62, thin)), 1.0, water.y), mix(mix(0.17, 0.09, thin), 0.018, water.y));
			// Pale stone darkens most: its pores fill, and the light that falls in stays there.
			colour *= mix(1.0, walk ? 0.22 : 0.6, min(water.x * 1.4, 1.0));
			if (walk) lies = vec2(max(lies.x, water.x * 0.75), min(lies.y, 0.12));
			rough = mix(rough, mix(0.2, 0.03, water.y), min(water.x * 1.5, 1.0));
			shine = 0.5;
		}"""],
	# The coloured rows of a pavement follow the edge of the road by a map with squares of a metre, and wound like snakes beside a straight kerb. Its mean along the street is straight.
	["	float bearing = texture(land, where).g * PI;", """	float bearing = texture(land, where).g * PI;
	if (!upright && !lean && lie.g < 0.95) {
		bool rows = false;
		for (int i = 0; i < 4; i++) rows = rows || bands[i].w > 0.0 && int(bands[i].x + 0.5) == r;
		if (rows && distance(at, CAMERA_POSITION_WORLD) < 60.0) {
			vec2 along = vec2(cos(bearing), sin(bearing)) / town_near.zw, here = (p - town_near.xy) / town_near.zw;
			lie.g = (lie.g + textureLod(near_, here + along * 0.9, 0.0).g + textureLod(near_, here - along * 0.9, 0.0).g + textureLod(near_, here + along * 2.1, 0.0).g
				+ textureLod(near_, here - along * 2.1, 0.0).g + textureLod(near_, here + along * 3.6, 0.0).g + textureLod(near_, here - along * 3.6, 0.0).g) / 7.0;
		}
	}"""],
	["	float shine = 0.35;", "	vec2 lies = vec2(0.0);\n	float shine = 0.35;"],
	["	vec2 slope;\n", "	vec2 slope, lumps = vec2(0.0);\n"],
	# Sunlit fronts throw some of it onto the ground before them: shade.gd.
	["AO = anka_field(at).x;", "{\n			AO = anka_field(at).x;\n			EMISSION += ALBEDO * novino_thrown * length(novino_shade.zw) * 0.5 * (1.0 - AO);\n		}"],
	["		vec3 n = normalize(vec3(slope.x * show, 1.0, slope.y * show));", """		vec3 n = normalize(vec3(slope.x * show + lumps.x, 1.0, slope.y * show + lumps.y));
		if (lies.x > 0.0) {
			vec3 way = normalize(CAMERA_POSITION_WORLD - at);
			n = normalize(vec3(slope.x * show * 0.25, 1.0, slope.y * show * 0.25));
			EMISSION = novino_streaks(n, way, at, CAMERA_POSITION_WORLD, lies.y) * (0.02 + 0.98 * pow(1.0 - clamp(dot(n, way), 0.0, 1.0), 5.0)) * lies.x;
			// What is mirrored on the screen is a clear picture. Leaning a little otherwise at each point and in each frame, it is drawn out as well, and MetalFX makes it smooth. Where nothing gathers, it stays clear.
			// The screen is mirrored in squares of two points, so these lean alike. Far ahead, where a ray that leans meets nothing any more, there is less of it: that drew a weave of dots.
			// The pattern itself moves on too: where it stood still and only its numbers turned, lamps left a fine weave of it in the road.
			vec2 square = floor(FRAGCOORD.xy * 0.5) + floor(novino_turn * vec2(61.0, 37.0));
			float t = fract(52.9829189 * fract(dot(square, vec2(0.06711056, 0.00583715))) + novino_turn) * 2.0 - 1.0;
			n = normalize(n + vec3(way.x, 0.0, way.z) * t * abs(t) * step(1e-6, novino_turn) * min(lies.y * 0.6, dot(n, way) * 0.45) * smoothstep(0.08, 0.2, way.y));
		}"""],
	# A scan of a lawn is one flat green from some metres on. What an eye sees there are tufts that stand up before each other, the dark between them, and soft worn places. Two
	# looks into the same scan, at the height of the tips and half as high, make them stand. Nearer by, the blades themselves do, and need the even ground whose colour they have.
	["	float rough = mix(look[r].x, look[r].y, t);", """	if (!upright && drift[r].w > 0.0) {
		vec3 way = CAMERA_POSITION_WORLD - at;
		float far = length(way);
		way /= far;
		vec2 leans = way.xz / max(way.y, 0.05);
		float place = anka_patch(p, 2.9, 83u) * 0.6 + anka_patch(p, 0.9, 81u) * 0.4;
		// The scan is soft at one's feet, where each blade is seen: sward.gdshaderinc. Only one of the two is worked out where the other is not seen.
		float feet = sward * smoothstep(15.0, 8.0, far);
		vec3 blades = feet > 0.0 ? novino_sward(colour, p, way, seen, place) : vec3(0.0), tuft = vec3(1.0);
		float clump = 0.5, crumb = 0.5;
		if (feet < 1.0 || far > 4.0) {
			clump = anka_patch(p, 0.37, 82u);
			crumb = anka_patch(p, 0.15, 80u);
		}
		if (feet < 1.0) {
			float tips = lean ? light : max(texture(scans, vec3((p + leans * 0.045) / 1.1, lay[r].x), -1.2).b, texture(scans, vec3((p + leans * 0.02) / 1.1 + 0.4, lay[r].x), -1.2).b * 0.8);
			// The farther, the more of its light and dark the smaller copy of a scan has lost: it is given back.
			tuft = vec3(clamp(1.0 + (tips - 0.5) * mix(2.4, 9.0, smoothstep(0.01, 0.08, seen)), 0.45, 1.7));
			tuft *= 1.0 + 1.0 * (clump - 0.5) * smoothstep(1.0, 0.25, seen) + 0.9 * (crumb - 0.5) * smoothstep(0.35, 0.1, seen);
			tuft *= mix(vec3(0.9, 0.96, 0.95), vec3(1.35, 1.18, 1.08), smoothstep(0.52, 0.8, place));
			// At a low angle one looks at the lit tips and no longer at the soil between them.
			tuft *= mix(0.9, 1.25, 1.0 - way.y);
			// From some twenty metres on a tuft is less than a pixel, and a lawn was one soft sheet. What is left to see there is how it has grown: cushions of a hand to a pace across that lean
			// to the sun or away from it. The same scan says so, three times as large, and once more some twelve times.
			float afar = smoothstep(9.0, 24.0, far);
			if (afar > 0.0 && !lean) {
				vec3 grown = texture(scans, vec3(turned(p, 0.7) / 3.1, lay[r].x), -1.7).rgb, wide = texture(scans, vec3(turned(p, 2.1) / 13.7, lay[r].x), -1.7).rgb;
				tuft *= 1.0 + afar * (clamp((grown.b - 0.5) * 4.6, -0.45, 0.7) + clamp((wide.b - 0.5) * 4.2, -0.35, 0.6));
				lumps = ((grown.rg - 0.5) * 2.2 + (wide.rg - 0.5) * 1.8) * vec2(1.0, -1.0) * afar;
				// Farther than any tuft stands, each still has a lit side and a dark one. Against the sun one sees the dark ones, and light that comes through the tips. With the sun behind one
				// each hides its own shadow.
				float facing = dot(way.xz, novino_shade.zw) * novino_shade.x * smoothstep(20.0, 60.0, far);
				tuft *= facing > 0.0 ? vec3(1.0 + 0.22 * facing) : mix(vec3(1.0), vec3(0.86, 0.84, 0.66), -facing);
			}
		}
		colour = mix(colour * mix(vec3(0.82), tuft, smoothstep(2.5, 7.0, far)), blades, feet);
		if (!lean) {
			float thin = novino_thin(place, clump, crumb, rim), stands = smoothstep(12.0, 20.0, far) * smoothstep(95.0, 55.0, far);
			colour = novino_straw(colour, thin * smoothstep(4.0, 9.0, far), rim);
			if (stands > 0.0) colour *= mix(1.0, novino_rows(scans, lay[r].x, p, way, mix(0.075, 0.045, thin), length(dFdx(p))), stands);
		}
		// Under a warm lamp a lawn turned to mustard. Eye and camera give way to such a light, and grass keeps its green there.
		colour = mix(vec3(dot(colour, vec3(0.3, 0.6, 0.1))), colour, 1.0 - 0.3 * lamplit) * mix(vec3(1.0), vec3(0.68, 0.9, 1.25), lamplit);
	} else if (!upright && look[r].w > 0.5) {
		// A street was one dark grey from one's feet to its end. At a low angle one sees the tips of the stones, which wheels and dust have made pale, and no longer the tar between them.
		float low_eye = 1.0 - smoothstep(0.02, 0.34, normalize(CAMERA_POSITION_WORLD - at).y);
		colour *= mix(vec3(1.0), vec3(1.55, 1.5, 1.42), low_eye);
		if (!lean) {
			// Photographs of these roads show a mid grey with pale clouds of dust that wheels have drawn out, and dark spots where something dripped or was spilt, and hardly a patch. Tyres keep
			// their two tracks clear of dust. The clouds are the wide scan, twice, one bent by the other.
			vec2 bent = texture(scans, vec3(turned(p, 1.9) / 41.0, broad_scan.x)).rg - 0.5;
			float cloud = texture(scans, vec3((turned(p, 0.9) + bent * 9.0) / 26.0, broad_scan.x)).b;
			float off = lie.r * 2.55 - 0.82, dust = smoothstep(0.36, 0.72, cloud) * (1.0 - 0.6 * exp(-off * off / 0.12) * step(lie.r, 0.95));
			colour = mix(colour, colour * vec3(1.72, 1.66, 1.56) + 0.012, dust * (1.0 - 0.7 * wet));
			vec4 spill = anka_cell_hash(ivec2(floor(p / 2.3)), 91u);
			if (spill.z < 0.2) {
				float size_ = mix(0.05, 0.34, spill.w * spill.w), blot = distance(fract(p / 2.3) * 2.3, 0.45 + spill.xy * 1.4) + (anka_patch(p, 0.19, 92u) - 0.5) * size_ * 1.3;
				colour *= 1.0 - mix(0.15, 0.36, spill.x) * (1.0 - smoothstep(size_ * 0.15, size_ * 1.1 + max(seen, 0.02), blot)) * min(1.0, size_ * 2.0 / max(seen, 1e-4));
			}
		}
	}
	float rough = mix(look[r].x, look[r].y, t);"""]]
## Two forms of a plant share its pixels by a fixed pattern while one takes the other's place. MetalFX gathers many pictures, and if the pattern is another one in
## each, what it gathers is a soft change. `novino_turn` stands still where nothing gathers.
const DOTS := [
	["float anka_dither(vec2 pixel) {", "global uniform float novino_turn;\nglobal uniform float novino_calm;\nfloat anka_dither(vec2 pixel) {"],
	["return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));", "return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))) + novino_turn);"]]

## The same where one form of a tree takes the other's place: who rides past sees the pattern of it where nothing is gathered yet. Both forms ask the same bar, so there is never a hole.
const TRADE := [["	float d = anka_dither(pixel);\n	return share.x", "	float d = 0.5 + (anka_dither(pixel) - 0.5) * max(novino_calm, 0.3);\n	return share.x"]]
const SWAY := "res://addons/anka_world/planting/sway.gdshaderinc"

## No two trees of a street are one green: some have young yellow leaves, some old dark ones. The engine keeps them within a tenth of each other, which a whole town of one
## species makes one colour from afar. Near and far forms say the same.
const TREES := [["tint = mix(vec3(0.86, 0.9, 0.84), vec3(1.14, 1.08, 1.02), dice.x) * mix(0.9, 1.08, dice.y);",
	"""// It flows over some metres, so that trees in a row differ and the bushes of one hedge do not.
	vec2 grows = root.xz + vec2(anka_origin);
	float young = 0.5 + 0.25 * (sin(grows.x * 0.31 + 1.7 * sin(grows.y * 0.13)) + sin(grows.y * 0.37 + 1.3 * sin(grows.x * 0.11 + 2.0)));
	tint = mix(vec3(0.68, 0.82, 0.86), vec3(1.5, 1.24, 0.8), clamp(young * 0.85 + dice.x * 0.15, 0.0, 1.0)) * mix(0.9, 1.08, dice.y);"""]]
## The wax on a leaf mirrors the sky by day. At night a lamp beside the crown stood in it as white as the lamp itself.
const WAX := [["SPECULAR = shine * open * open *", "SPECULAR = shine * (1.0 - 0.9 * min(anka_lamp_tone.r, 1.0)) * open * open *"]]
## A leaf lets through nearly as much of the sun as it throws back, and yellower. The engine's let through a third of that, and crowns were black inside.
const SUNLIT := [["	BACKLIGHT = colour * through * mix(0.4, 1.5, open) * thin;", "	BACKLIGHT = colour * through * vec3(1.1, 1.0, 0.9) * mix(2.6, 0.7, min(anka_lamp_tone.r, 1.0)) * mix(0.6, 1.5, open) * thin;"],
	["	EMISSION += anka_through_leaves(colour,", "	EMISSION += 2.2 * anka_through_leaves(colour,"],
	["	AO = open * street;", "	AO = mix(0.2, 1.0, open) * street;"]]
const SUNLIT_FAR := [["	BACKLIGHT = ALBEDO * passes;", "	BACKLIGHT = ALBEDO * passes * vec3(1.1, 1.0, 0.9) * mix(2.6, 0.7, min(anka_lamp_tone.r, 1.0));"],
	["	EMISSION += anka_through_leaves(ALBEDO,", "	EMISSION += 2.2 * anka_through_leaves(ALBEDO,"]]
## Far from the eye a picture of leaves is a cloud of shares, and one bar for all of them made flat clumps of it. Where MetalFX gathers, each point and each frame has a bar of its
## own, and what it gathers is a crown with fine holes and soft tips. Whoever rides past uncovers a new strip of sky or leaves in each frame, where nothing is gathered yet, and saw the bars
## themselves there, as bright dots. So they draw together with the speed of the eye (`novino_calm`, rides()).
const FINE := [["	ALPHA_SCISSOR_THRESHOLD = cutoff;", """	bool gathers = novino_turn > 0.0 && PROJECTION_MATRIX[3][3] < 0.5;
	if (gathers) ALPHA = clamp(leaf.a * (1.0 + 0.1 * smaller), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = gathers ? mix(cutoff, 0.5 + 0.76 * novino_calm * (anka_dither(FRAGCOORD.xy + 41.0) - 0.5), clamp(smaller * 0.7, 0.0, 1.0)) : cutoff;"""]]
const FINE_FAR := [["	ALPHA_SCISSOR_THRESHOLD = 0.4;", """	bool gathers = novino_turn > 0.0 && PROJECTION_MATRIX[3][3] < 0.5;
	if (gathers) ALPHA = clamp(leaf.a * (0.94 + 0.05 * smaller), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = gathers ? 0.5 + 0.76 * novino_calm * (anka_dither(FRAGCOORD.xy + 41.0) - 0.5) : 0.4;"""]]
## MetalFX wants pictures finer than the points that are drawn, for it gathers several of them. Whoever rides leaves it no time, and the rims of crowns broke into single light and dark
## points. So the faster the eye goes, the coarser leaves are read, until a point holds what it can show by itself. Near
## trees, whose leaves are larger than a point, have no such dots and keep their leaves.
const HASTE := "novino_turn > 0.0 && !IN_SHADOW_PASS ? mix(1.6 * smoothstep(0.0, 1.4, ANKA_SMALLER(map, UV)), -%s, novino_calm) : 0.0"
## A crown from some thirty metres on is not a cloud of one green. Bunches of leaves stand in the sun before gaps that are nearly black, its inside and its underside are dark, and its green is a dull
## one: photographs of the estate show all of that. A smaller copy of a picture has lost most of it, so a finer copy is read, which MetalFX makes smooth, and what is darker or lighter in it than the
## picture as a whole is laid on once more. The sky lies on single leaves and not on a whole bunch, which was blue from it.
## At night the eye and a camera see little colour. Leaves beside a lamp were the brightest green of the picture, so they keep half of theirs there.
const DULL := "mix(vec3(dot(%s, vec3(0.3, 0.6, 0.1))), %s, 0.8 - 0.34 * min(anka_lamp_tone.r, 1.0))"
const BUNCHES := [["	vec4 leaf = texture(map, UV);", "	vec4 leaf = texture(map, UV, " + HASTE % "0.7" + ");"],
	["	vec3 colour = leaf.rgb * tint * mix(0.72, 1.1, open);", """	float afar = smoothstep(0.8, 2.8, smaller), usual = dot(textureLod(map, vec2(0.5), 12.0).rgb, vec3(0.3, 0.6, 0.1));
	vec3 colour = leaf.rgb * tint * mix(mix(0.72, 0.42, afar), mix(1.1, 1.08, afar), open);
	colour *= mix(1.0, clamp(dot(leaf.rgb, vec3(0.3, 0.6, 0.1)) / max(usual, 0.004), 0.35, 1.7), 0.85 * afar);
	colour = """ + DULL % ["colour", "colour"] + ";"],
	["	AO_LIGHT_AFFECT = 0.15;", "	AO_LIGHT_AFFECT = mix(0.15, 0.45, afar);\n	SPECULAR *= 1.0 - 0.75 * afar;"]]
const BUNCHES_FAR := [["	vec4 leaf = texture(map, UV);", "	vec4 leaf = texture(map, UV, " + HASTE % "0.8" + ");"],
	["	ALBEDO = leaf.rgb * mix(vec3(1.0), tint, green);", """	vec3 colour = leaf.rgb * mix(vec3(1.0), tint, green);
	float around = dot(textureLod(map, UV, smaller + 3.0).rgb, vec3(0.3, 0.6, 0.1)), bunch = clamp(dot(leaf.rgb, vec3(0.3, 0.6, 0.1)) / max(around, 0.004), 0.3, 2.0), tree = green * (1.0 - level);
	colour *= mix(1.0, bunch * bunch * 1.2, tree);
	ALBEDO = mix(colour, """ + DULL % ["colour", "colour"] + ", green);"],
	["	AO = street;", "	AO = street * mix(1.0, mix(0.35, 1.0, smoothstep(1.0, 0.25, under)) * min(bunch, 1.0), tree);\n	AO_LIGHT_AFFECT = 0.45 * tree;"]]
## A far tree is one upright pane, and it carried one of two pictures of the plant, taken at right angles. Past the diagonal it jumped from one to the other, its light turned with the eye, and the sun's
## shade cut it along a line. Now each point knows how far the crown bulges out towards the eye there: a small copy of the picture says so, for it is full where the crown is thick and nearly
## empty at the trunk and the rim. By that much leaves in the middle pass before those at the rim as the eye goes round, and shade falls as on something round. Near the diagonal one bunch after the
## other takes its leaves from the next picture. Light falls on the leaves as they stand in the world, wherever the eye is. Only where BUNCHES_FAR are.
const ROUND := [["varying float street;", """varying float street;
// The cell of its first picture, which way the eye looks at it in quarters of a turn, and whether this is the upright pane.
varying flat vec4 turns;
varying flat float size_;"""],
	["		picture = abs(dot(own, right)) > 0.7071 ? 0.0 : 1.0;\n		if (dot(own, right) + dot(vec3(to_z.x, 0.0, to_z.z) / broad, right) < 0.0) { at.x = 1.0 - at.x; right = -right; }",
		"		turns = vec4(0.0, 0.0, fract(atan(dot(ahead, own), dot(ahead, vec3(to_z.x, 0.0, to_z.z) / broad)) / 6.2831853) * 4.0, 1.0);\n		size_ = wide;"],
	["		picture = 2.0;", "		picture = 2.0;\n		turns = vec4(0.0);\n		size_ = 0.0;"],
	["	vec4 dice = anka_plant_dice(root);", "	turns.xy = vec2(mod(n, across) * 3.0, floor(n / across));\n	vec4 dice = anka_plant_dice(root);"],
	["	vec4 leaf = texture(map, UV, ", """	vec2 spot = UV;
	vec3 right_ = right, ahead_ = out_;
	float deep = 0.0;
	if (turns.w > 0.5) {
		vec2 in_ = UV * cells - turns.xy;
		float u = in_.x - 0.5, turned_ = fract(turns.z), first = floor(turns.z);
		vec2 sides = first > 2.5 ? vec2(-1.0, 1.0) : first > 1.5 ? vec2(-1.0) : first > 0.5 ? vec2(1.0, -1.0) : vec2(1.0);
		float odd = mod(first, 2.0);
		float next = step(0.5, turned_), shift_ = 0.0;
		if (!IN_SHADOW_PASS) {
			// Bunch by bunch, each as one piece: a shift that changed from leaf to leaf drew them out into streaks.
			vec2 lump = in_ * size_ * 1.1 + turns.xy * 1.7;
			lump += 0.35 * vec2(sin(lump.y * 2.3), sin(lump.x * 2.9 + 1.0));
			vec2 mid_ = mix(in_, in_ + (floor(lump) + 0.5 - lump) / (size_ * 1.1), smoothstep(1.0, 0.85, in_.y));
			float thick = mix(textureLod(map, (turns.xy + vec2(odd + 0.5 + (mid_.x - 0.5) * sides.x, mid_.y)) / cells, 6.0).a, textureLod(map, (turns.xy + vec2(1.5 - odd + (mid_.x - 0.5) * sides.y, mid_.y)) / cells, 6.0).a, smoothstep(0.2, 0.8, turned_));
			deep = smoothstep(0.1, 0.75, thick);
			// The trunk stands still while the crown turns. More than this and leaves are drawn out into streaks.
			float goes = 0.24 * deep * smoothstep(0.95, 0.5, in_.y);
			deep *= 0.34;
			float bunch_ = 2.0 * fract(sin(dot(floor(lump), vec2(12.99, 78.23))) * 43758.5) - 1.0;
			float bar = 0.5 + 0.17 * bunch_ * smoothstep(0.25, 0.5, thick) + (novino_turn > 0.0 ? 0.1 * novino_calm * (anka_dither(FRAGCOORD.xy + 17.0) - 0.5) : 0.0);
			next = step(bar, turned_);
			shift_ = goes;
		}
		float side_ = next > 0.5 ? sides.y : sides.x, off = (turned_ - next) * 1.5707963;
		spot = (turns.xy + vec2(next > 0.5 ? 1.0 - odd : odd, 0.0) + clamp(vec2(0.5 + (u + shift_ * sin(off)) * side_, in_.y), 0.004, 0.996)) / cells;
		right_ = (right * cos(off) + out_ * sin(off)) * side_;
		ahead_ = out_ * cos(off) - right * sin(off);
		LIGHT_VERTEX = VERTEX + (VIEW_MATRIX * vec4(out_, 0.0)).xyz * deep * size_;
	}
	// The pane faces the eye, so one copy of the picture serves, and its number is known beforehand. With textureGrad, and with the bunches in the shade too, tree-road took 0.9 ms more.
	vec4 leaf = textureLod(map, spot, max(ANKA_SMALLER(map, UV) + (""" + HASTE % "1.3" + """), 0.0));
	//"""],
	["texture(faces, UV)", "textureLod(faces, spot, ANKA_SMALLER(faces, UV))"],
	["textureLod(map, UV, smaller + 3.0)", "textureLod(map, spot, smaller + 3.0)"],
	["right * n.x + up * n.y + out_ * (n.z", "right_ * n.x + up * n.y + ahead_ * (n.z"]]
## From fourteen metres on and nearer one sees leaves and not a crown. There each card shows how it lies itself: palms by the plane of each leaflet, all others by their picture of slopes, laid on
## stronger. Each leaf has a tone and a gloss of its own. A card seen along its edge was a ribbon, and goes.
const CLOSE := [["	float smaller = max(ANKA_SMALLER(map, UV), 0.0);", """	float smaller = max(ANKA_SMALLER(map, UV), 0.0);
	float close = PROJECTION_MATRIX[3][3] < 0.5 ? smoothstep(14.0, 5.0, -VERTEX.z) : 0.0;
	vec3 plane = cross(dFdx(VERTEX), dFdy(VERTEX));
	plane = dot(plane, plane) > 1e-24 ? normalize(plane) : NORMAL;
	float along = abs(dot(plane, normalize(VERTEX)));"""],
	["	// NORMAL is already that of the crown.", "	ALPHA *= mix(1.0, smoothstep(0.06, 0.28, along), close);\n	// NORMAL is already that of the crown."],
	["	float thin = 1.0;", """	float thin = 1.0;
	if (!sloped && close > 0.0) {
		NORMAL = normalize(NORMAL + (dot(plane, NORMAL) < 0.0 ? -plane : plane) * 1.4 * close);
		colour *= mix(1.0, 0.75 + 0.5 * along, close);
		ALBEDO = colour;
	}"""],
	["		vec2 lean = (slope.rg * 2.0 - 1.0) * tilt;", """		vec2 lean = (slope.rg * 2.0 - 1.0) * tilt * (1.0 + 1.1 * close);
		colour *= 1.0 + clamp(1.1 * (slope.r - slope.g) + 0.7 * (slope.r + slope.g - 1.0), -0.4, 0.4) * close;
		ALBEDO = colour;"""],
	["	ROUGHNESS = rough;", """	ROUGHNESS = rough * mix(1.0, 0.72, close);
	// A leaf whose upper side looks away from the eye shows its dull underside. Reckoned as if seen along it, it was as white as the sky.
	float front = mix(1.0, smoothstep(0.05, 0.5, dot(NORMAL, VIEW)), close);"""],
	["SPECULAR = shine * ", "SPECULAR = shine * (1.0 + 0.7 * close) * front * "], ["* open * open *", "* open * mix(open, 1.0, 0.25 * close) *"]]
## A hedge is a box of leaves with twigs on it. Where no twig covered it, the box had a ruled edge, and its upper side mirrored the sky like glass. Now shears have left it a little
## uneven, the sky lies on its leaves and not on the box, and where the box is seen along its side, the dark between the leaves is a gap one looks through.
const HEDGES := [["varying vec3 at;", """varying vec3 at;
// Set by hedges() below.
uniform bool hedge = false;
// 1 on the box itself, 0 on twigs and on every other plant.
varying flat float box;"""],
	["	VERTEX = anka_bend(VERTEX,", """	box = hedge && COLOR.r + COLOR.a < 0.004 ? 1.0 : 0.0;
	if (hedge) {
		vec2 g = VERTEX.xz + anka_origin;
		VERTEX += vec3(sin(g.x * 2.9 - g.y * 3.7), sin(g.x * 4.1 + g.y * 2.7 + 1.0) + 0.6 * sin(g.x * 1.3 - g.y * 1.7), sin(g.x * 3.1 + g.y * 4.3 + 2.0)) * vec3(0.02, 0.028, 0.02) * smoothstep(0.5, 0.9, COLOR.b);
	}
	VERTEX = anka_bend(VERTEX,"""],
	["	float open = clamp(sky, 0.0, 1.0);", "	float open = clamp(sky, 0.0, 1.0);\n	if (box > 0.5) open = min(open, 0.7);"],
	["	ALBEDO = colour;\n	// A smaller copy", """	ALBEDO = colour;
	if (box > 0.5 && PROJECTION_MATRIX[3][3] < 0.5 && dot(leaf.rgb, vec3(0.3, 0.6, 0.1)) < 0.22 * smoothstep(0.45, 0.05, abs(dot(NORMAL, VIEW)))) discard;
	// A smaller copy"""],
	["	SPECULAR = shine", "	SPECULAR = shine * (1.0 - 0.8 * box)"]]
## Under a warm lamp all leaves were of one neon yellow. As with lawns.
const NIGHT := [["	tint *= hue;", "	tint *= hue * mix(vec3(1.0), vec3(0.72, 0.86, 1.4), min(anka_lamp_tone.r, 1.0));"]]
## Blades of one lawn are not one green sheet: light at the tip, and each leans another way in the sun. With dark roots they lay on it as litter.
const BLADES := [["uniform float spacing = 0.14;", "uniform float spacing = 0.14;\nuniform float lamplit = 0.0;"],
	["	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + vec3(0.0, 1e-4, 1e-4));\n	BACKLIGHT = green", "	green = mix(vec3(dot(green, vec3(0.3, 0.6, 0.1))), green, 1.0 - 0.3 * lamplit) * mix(vec3(1.0), vec3(0.68, 0.9, 1.25), lamplit);\n	ALBEDO = green;\n	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + vec3(0.0, 1e-4, 1e-4));\n	BACKLIGHT = green"],
	["vec3 green = colour * tips * got.rgb / max(mean, vec3(0.01));", "vec3 green = colour * tips * mix(vec3(1.0), got.rgb / max(mean, vec3(0.01)), 0.45) * mix(0.9, 1.4, sqrt(clamp(1.0 - fract(place.y * strip.y), 0.0, 1.0)));"],
	["	NORMAL = normalize(vec3(blade.x * 0.5, 1.0, blade.z * 0.5));", "	NORMAL = normalize(vec3(blade.x * 0.3 + (k.x - 0.5) * 0.5, 1.0, blade.z * 0.3 + (k.y - 0.5) * 0.5));"],
	["colour = mix(colour, colour * vec3(1.5, 1.2, 1.1), dry * dry * left);", "colour = mix(colour, colour * vec3(1.3, 1.2, 1.1), dry * dry * left);"],
	# One tuft is lighter than the next, and here and there one is straw.
	["0.24 * (k.y - 0.5)", "0.85 * (k.y - 0.5)"],
	["	colour *= anka_lawn_tint(root, tinge,", "#ifdef PICTURED\n	if (k.w > 0.955) colour *= mix(vec3(1.0), vec3(1.75, 1.35, 1.15), left);\n#endif\n	colour *= anka_lawn_tint(root, tinge,"],
	["	AO = sees;", "	AO = mix(sees, 1.0, 0.4);"],
	# The ground of a lawn hardly mirrors the sky. Blades that did were grey and blue on it wherever no sun fell.
	["	ROUGHNESS = 0.9;", "	ROUGHNESS = 0.9;\n	SPECULAR = 0.25;"]]
# Trunks were smooth and brown from foot to crown. In the open, bark turns grey, in streaks and patches that lichen and rain leave, and its cracks are darker than its ridges.
const BARK := [["	vec3 colour = tone * (0.35 + 1.3 * got.b);", """	float worn = smoothstep(0.3, 0.75, texture(scan, vec2(UV.x + 0.37, UV.y / metres * 0.19)).b);
	vec3 colour = tone * (0.12 + 1.75 * got.b);
	colour = mix(colour, dot(colour, vec3(0.3, 0.55, 0.15)) * vec3(1.62, 1.55, 1.4), 0.35 + 0.5 * worn);"""],
	["colour *= 1.0 - 0.38 * near *", "colour *= 1.0 - 0.55 * near *"]]
const STEM := "res://addons/anka_world/planting/stem.gdshader"
const LAWN := "res://addons/anka_world/planting/lawn.gdshaderinc"
## What lies and stands on a pavement gets wet with it. Dry leaves and paper were the brightest spots of a wet street at night.
const THINGS := "res://addons/anka_world/roadside/ware.gdshader"
const SOAKED := [
	["varying vec3 at;", "// How wet the town is, 0 to 1.\nuniform float novino_wet = 0.0;\nvarying vec3 at;"],
	["	if (a < 0.02) {\n		ALBEDO = vec3(0.6);", "	colour *= 1.0 - novino_wet * mix(0.15, 0.55, up);\n	if (a < 0.02) {\n		ALBEDO = vec3(0.6);"],
	["		ROUGHNESS = clamp(a + 0.15 * low, 0.2, 1.0);", "		ROUGHNESS = mix(clamp(a + 0.15 * low, 0.2, 1.0), 0.4, 0.7 * novino_wet * step(0.3, a));"]]
## The cheap level has no time for worn places and rows of tufts in far lawns, nor for bunches in far crowns (BUNCHES). It keeps the lawns and trees it had.
const PLAIN := [["""		if (!lean) {
			float thin = novino_thin(place, clump, crumb, rim), stands = smoothstep(12.0, 20.0, far) * smoothstep(95.0, 55.0, far);
			colour = novino_straw(colour, thin * smoothstep(4.0, 9.0, far), rim);
			if (stands > 0.0) colour *= mix(1.0, novino_rows(scans, lay[r].x, p, way, mix(0.075, 0.045, thin), length(dFdx(p))), stands);
		}
""", ""]]
const LEAVES := ["res://addons/anka_world/planting/leaf.gdshader", "res://addons/anka_world/planting/far.gdshaderinc"]

var _plants: ShaderInclude
var _sway: ShaderInclude
var _leaves := []
var _bark: Resource
var _calm := 1.0
## What is left of the bars at full speed.
var still := 0.15
var _blades: ShaderInclude
var _things: Shader
var _map: Image           # until the blades are cut
var _count := 0
var _green: Array[ShaderMaterial] = []
var _sward: Array[ImageTexture] = []
var _trodden: Array[ShaderMaterial] = []


func setup() -> void:
	RenderingServer.frame_pre_draw.connect(_turn)
	_change(Paving.SHADER, GROUND, "lawns stay flat and wet streets dull")
	var cheap := OS.get_cmdline_user_args().has("--cheap")
	if cheap: _change(Paving.SHADER, PLAIN, "far lawns cost more")
	_plants = load(PLANTS)
	_change(_plants, DOTS, "plants change form in dots")
	_sway = load(SWAY)
	if not cheap: _change(_sway, TRADE, "trees change form in dots at speed")
	for path in LEAVES:
		_leaves.append(load(path))
		_change(_leaves[-1], TREES, "trees are of one green")
	_change(_leaves[0], WAX, "leaves beside a lamp are white at night")
	_change(_leaves[0], FINE, "crowns are flat clumps")
	_change(_leaves[1], FINE_FAR, "crowns are flat clumps")
	_change(_leaves[0], SUNLIT, "no sun comes through leaves")
	_change(_leaves[1], SUNLIT_FAR, "no sun comes through leaves")
	if not cheap:
		_change(_leaves[0], BUNCHES, "crowns have no light and dark from afar")
		_change(_leaves[1], BUNCHES_FAR, "crowns have no light and dark from afar")
		if not OS.get_cmdline_user_args().has("--flat-crowns"): _change(_leaves[1], ROUND, "far crowns are flat pictures")
	_change(_leaves[0], CLOSE, "leaves are cards from nearby")
	_change(_leaves[0], HEDGES, "hedges are boxes")
	for leaf in _leaves: _change(leaf, NIGHT, "leaves under a lamp are yellow")
	_bark = load(STEM)
	_change(_bark, BARK, "trunks are smooth")
	_blades = load(LAWN)
	_change(_blades, BLADES, "blades of grass are one flat green")
	_things = load(THINGS)
	_change(_things, SOAKED, "leaves on a wet pavement stay dry")


static func _change(text: Resource, pairs: Array, else_: String) -> void:
	var code: String = text.code
	for pair in pairs:
		if not code.contains(pair[0]):
			push_warning("The engine has changed: %s." % else_)
			return
		code = code.replace(pair[0], pair[1])
	text.code = code


## Once the town is dressed.
func lay(paving: Paving) -> void:
	_map = Image.new()
	_map.load_webp_from_buffer(FileAccess.get_file_as_bytes(LAWNS))
	var image: Image = _map.duplicate()
	image.convert(Image.FORMAT_R8)
	var map := ImageTexture.create_from_image(image)
	for mat in paving.materials(): mat.set_shader_parameter("lawns", map)
	night(paving.materials())


## The pictures of blades and clover, for every ground that a lawn lies on. Once, and not on the cheap level.
func feet(materials: Array) -> void:
	if _sward.is_empty():
		var both := Image.new()
		both.load_webp_from_buffer(FileAccess.get_file_as_bytes(SWARD))
		var side := both.get_height()
		for i in 2:
			var one := both.get_region(Rect2i(i * side, 0, side, side))
			one.convert(Image.FORMAT_R8)
			one.generate_mipmaps()
			_sward.append(ImageTexture.create_from_image(one))
	for mat: ShaderMaterial in materials:
		mat.set_shader_parameter("sward_blades", _sward[0])
		mat.set_shader_parameter("sward_clover", _sward[1])
		_trodden.append(mat)
	sward(1.0)


## How much of the blades at one's feet is drawn on the ground.
func sward(much: float) -> void:
	for mat in _trodden: mat.set_shader_parameter("sward", much)


## Hedges are plants whose body is drawn at any distance. Once everything is planted.
func hedges(grove: Node3D) -> void:
	for kind: Dictionary in grove._kinds.values():
		if kind.variants[0].far >= 0: continue
		for mat: ShaderMaterial in grove.materials(): if mat.get_shader_parameter("map") == kind.leaf: mat.set_shader_parameter("hedge", true)


## Materials that want to know how far the lamps are up: grass and its ground.
func night(materials: Array) -> void: for mat: ShaderMaterial in materials: if mat: _green.append(mat)


## `sun` is the sine of its height. As furniture.gd turns the lamps on.
func lit(sun: float) -> void:
	for mat in _green: mat.set_shader_parameter("lamplit", smoothstep(0.03, -0.06, sun))


## Takes the blades from where the plot is paved now. After `lay()`, and once.
func clear(blades: Image) -> void:
	var bare := Image.create(blades.get_width(), blades.get_height(), false, blades.get_format())
	blades.blit_rect_mask(bare, _map, Rect2i(Vector2i.ZERO, blades.get_size()), Vector2i.ZERO)
	_map = null


# Before every picture that is drawn, behind a menu too, where the town itself stands still: MetalFX gathers there as well, and a pattern that stood still lay on leaves and wet streets as dots.
## How fast the eye goes, metres a second.
func rides(speed: float) -> void:
	var calm := lerpf(1.0, still, smoothstep(3.0, 9.0, speed)) if speed < 60.0 else 1.0
	if absf(calm - _calm) < 0.02 and calm != 1.0 or calm == _calm: return
	_calm = calm
	RenderingServer.global_shader_parameter_set("novino_calm", calm)


func _turn() -> void:
	_count += 1
	var window: Window = Engine.get_main_loop().root
	var gathers := window.scaling_3d_mode == Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
	RenderingServer.global_shader_parameter_set("novino_turn", fposmod(_count * 0.61803399, 1.0) if gathers else 0.0)
