extends RefCounted
## Plants that change their form without a pattern of dots, crowns with light and dark in them, and what this town tells the engine's lawns (`detailed_lawns` of its paving, `lush` of its blades). A few
## lines go into the engine's text of plants when the game starts, and nothing is copied. Where the engine has changed, it stays as it is and says so.

const Paving := preload("res://addons/anka_world/paving/paving.gd")
const Lawn := preload("res://addons/anka_world/planting/lawn.gd")
const PLANTS := "res://addons/anka_world/vegetation/vegetation.gdshaderinc"
## Red: 128 at the edge of a lawn, more inside. Alpha: where no blade may stand. One dot is a metre, out of tools/lawns.py.
const LAWNS := "res://data/lawns.bin"
## Blades and clover from above, out of tools/sward.py, 1.28 m of each.
const SWARD := "res://data/sward.bin"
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
# Trunks were smooth and brown from foot to crown. In the open, bark turns grey, in streaks and patches that lichen and rain leave, and its cracks are darker than its ridges.
const BARK := [["	vec3 colour = tone * (0.35 + 1.3 * got.b);", """	float worn = smoothstep(0.3, 0.75, texture(scan, vec2(UV.x + 0.37, UV.y / metres * 0.19)).b);
	vec3 colour = tone * (0.12 + 1.75 * got.b);
	colour = mix(colour, dot(colour, vec3(0.3, 0.55, 0.15)) * vec3(1.62, 1.55, 1.4), 0.35 + 0.5 * worn);"""],
	["colour *= 1.0 - 0.38 * near *", "colour *= 1.0 - 0.55 * near *"]]
const STEM := "res://addons/anka_world/planting/stem.gdshader"
const BLADES := "res://addons/anka_world/planting/lawn.gdshaderinc"
## The cheap level has no time for worn places and rows of tufts in far lawns, nor for bunches in far crowns (BUNCHES). It keeps the lawns and trees it had.
const PLAIN := [["""			colour = anka_lawn_straw(colour, l_thin * smoothstep(4.0, 9.0, l_far), l_rim);
			if (l_stands > 0.0) {
				colour *= mix(1.0, anka_lawn_rows(scans, lay[r].x, p, l_way, mix(0.075, 0.045, l_thin), length(dFdx(p))), l_stands);
			}
""", ""]]
## Each point of a wet street leans a little otherwise in each picture, and MetalFX makes that a smooth stretch of light. The engine moves that pattern only together with its mirror, and a street that
## has the film alone stands still. The mirror's lines in the program of every road are work for a level that never draws one.
const STIR := [["float f_turn = 0.0;", "float f_turn = novino_turn;"]]
const LEAVES := ["res://addons/anka_world/planting/leaf.gdshader", "res://addons/anka_world/planting/far.gdshaderinc"]

var _paving: Paving
var _plants: ShaderInclude
var _sway: ShaderInclude
var _leaves := []
var _bark: Resource
var _blades: Resource
var _calm := 1.0
var _turned := 0.0
## What is left of the bars at full speed.
var still := 0.15
var _map: Image           # until the blades are cut
var _sward: ImageTexture
var _count := 0
## The engine's tufts, whose dots go with those of leaves. Set by finish.gd.
var tufts: Node3D:
	set(value):
		tufts = value
		var budget := Web.outdoor_budget()
		if tufts and not budget.is_empty(): WebTrim.lawn_and_tufts(tufts, tufts.get_parent(), budget)
		_dots()


func setup() -> void:
	RenderingServer.frame_pre_draw.connect(_turn)
	var cheap := OS.get_cmdline_user_args().has("--cheap")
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
	# The simple renderer does not know textureQueryLod, which the engine's lawns ask for, and without this line it draws none of their blades (docs/engine-wishes/05-lawn-texturequerylod.md).
	if Web.simple():
		_blades = load(BLADES)
		_change(_blades, [], "lawns have no blades in a browser")


## The ground that `paving` will lay. Once it has been told what it is to draw, and before it has laid anything: the engine writes this text by what it was told.
func ground(paving: Paving) -> void:
	_paving = paving
	paving.detailed_lawns = true
	paving.detailed_roads = true
	if OS.get_cmdline_user_args().has("--cheap"): _change(paving._shader(), PLAIN, "far lawns cost more")
	if not paving.mirror: _change(paving._shader(), STIR, "what lies in a wet street is a weave of dots")


const Web := preload("res://web.gd")
const WebTrim := preload("web_trim.gd")

static func _change(text: Resource, pairs: Array, else_: String) -> void:
	var code := Web.patch_shader(text.code, pairs)
	if code.is_empty():
		push_warning("The engine has changed: %s." % else_)
		return
	text.code = code


## Once the town is dressed. Lawn and paving are divided by the map that the blades stand by.
func lay() -> void:
	_map = Image.new()
	_map.load_webp_from_buffer(FileAccess.get_file_as_bytes(LAWNS))
	var image: Image = _map.duplicate()
	image.convert(Image.FORMAT_R8)
	_paving.set_lawns(ImageTexture.create_from_image(image))
	if not OS.get_cmdline_user_args().has("--cheap"): _paving.set_sward(sward())


## The picture of blades and clover, for every ground that a lawn lies on.
func sward() -> ImageTexture:
	if _sward == null:
		var both := Image.new()
		both.load_webp_from_buffer(FileAccess.get_file_as_bytes(SWARD))
		_sward = Paving.pack_sward_sheet(both)
	return _sward


## Hedges are plants whose body is drawn at any distance. Once everything is planted.
func hedges(grove: Node3D) -> void:
	for kind: Dictionary in grove._kinds.values():
		if kind.variants[0].far >= 0: continue
		for mat: ShaderMaterial in grove.materials(): if mat.get_shader_parameter("map") == kind.leaf: mat.set_shader_parameter("hedge", true)
	var budget := Web.outdoor_budget()
	if not budget.is_empty(): WebTrim.grove(grove, budget)


## Takes the blades from where the plot is paved now. After `lay()`, and once.
func clear(blades: Image) -> void:
	Lawn.clear_mask(blades, _map)
	_map = null


# Before every picture that is drawn, behind a menu too, where the town itself stands still: MetalFX gathers there as well, and a pattern that stood still lay on leaves and wet streets as dots.
## How fast the eye goes, metres a second.
func rides(speed: float) -> void:
	var calm := lerpf(1.0, still, smoothstep(3.0, 9.0, speed)) if speed < 60.0 else 1.0
	if absf(calm - _calm) < 0.02 and calm != 1.0 or calm == _calm: return
	_calm = calm
	RenderingServer.global_shader_parameter_set("novino_calm", calm)
	_dots()


func _turn() -> void:
	_count += 1
	var window: Window = Engine.get_main_loop().root
	var gathers := window.scaling_3d_mode == Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
	var turn := fposmod(_count * 0.61803399, 1.0) if gathers else 0.0
	RenderingServer.global_shader_parameter_set("novino_turn", turn)
	if _paving and _paving.mirror and turn + _turned > 0.0: _paving.mirror_turn(turn)
	var other := (turn > 0.0) != (_turned > 0.0)
	_turned = turn
	if other: _dots()


# The pattern of tufts is that of all plants, which turns already (DOTS). They only have to know that something gathers it, and how fast the eye goes.
func _dots() -> void: if tufts: tufts.set_temporal(1.0 if _turned > 0.0 else 0.0, _calm)
