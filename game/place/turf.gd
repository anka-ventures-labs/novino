extends RefCounted
## Lawns that hold up beside the blades of grass, streets that shine in the rain, and plants that change their form without a pattern of dots. A few lines go into the engine's text when the game
## starts, as mirror.gd does with wet streets, and nothing is copied. Where the engine has changed, it stays as it is and says so.

const Paving := preload("res://addons/anka_world/paving/paving.gd")
const PLANTS := "res://addons/anka_world/vegetation/vegetation.gdshaderinc"
## Red: 128 at the edge of a lawn, more inside. Green: only a sliver of grass is left there beside a road. Alpha: where no blade may stand. One dot is a metre, out of tools/lawns.py.
const LAWNS := "res://data/lawns.bin"
const GROUND := [
	["uniform vec4 grain[ROWS];", """uniform vec4 grain[ROWS];
uniform sampler2D lawns : filter_linear, repeat_disable;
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

vec3 novino_streaks(vec3 n, vec3 eye, vec3 here, vec3 lens, float steep) {
	int all = textureSize(street_lamps, 0).x;
	float turn = fract(atan(-eye.z, -eye.x) / 6.2831853) * float(all);
	float sum = 0.0;
	for (int i = -2; i <= 2; i++) sum += novino_streak(texelFetch(street_lamps, ivec2((int(turn) + i + all) % all, 0), 0), n, eye, here, lens, steep);
	vec3 light = street_tone * min(sum, 14.0);
	for (int i = 0; i < cars; i++) light += min(novino_streak(car_lamps[i], n, eye, here, lens, steep), 10.0) * car_tones[i];
	return light;
}"""],
	# The edge lies where the map says and not where a rule of metres from kerb and wall puts it. It falls by four tenths a metre there.
	["float inner = min(lie.g * 6.4 - split.x, lie.b * 8.0 - split.y);", "float inner = (textureLod(lawns, (p - town_near.xy) / town_near.zw, 0.0).r - 0.5) * 2.5;"],
	["	r = clamp(r, 0, ROWS - 1);", """	if (own < 0 && r == split_rows.y) {
		// A sliver, or a fleck that the loose edge of the map carries into a paved plot beside a road.
		vec2 lawn = textureLod(lawns, (p - town_near.xy) / town_near.zw, 0.0).rg;
		if (lawn.g > 0.5 || lawn.r < 0.5 && lie.g < 0.55 && textureLod(land, where, 0.0).r > 0.998) r = split_rows.x;
	}
	r = clamp(r, 0, ROWS - 1);"""],
	# Rain leaves a film on the whole of a paved street, not only in its puddles: the sky and the lamps lie in it.
	["		anka_wet_look(water, colour, rough, shine);", """		bool street = drift[r].w <= 0.0;
		if (street) water.x = max(water.x, 0.82 * wet * step(0.001, water.x));
		anka_wet_look(water, colour, rough, shine);
		if (street && film > 0.0 && !upright) {
			// Where the film is thin the stones look out of it and break up what lies in it. x: how much mirrors, y: how steep it is where no pixel shows it.
			float thin = anka_patch(p, 1.9, 84u) * 0.55 + anka_patch(p, 0.43, 85u) * 0.45;
			lies = vec2(water.x * mix(mix(0.45, 1.0, smoothstep(0.3, 0.62, thin)), 1.0, water.y), mix(mix(0.17, 0.09, thin), 0.018, water.y));
			colour *= mix(1.0, look[r].w > 0.5 ? 0.6 : 0.5, min(water.x * 1.4, 1.0));
			rough = mix(rough, mix(0.2, 0.03, water.y), min(water.x * 1.5, 1.0));
			shine = 0.5;
		}"""],
	["	float shine = 0.35;", "	vec2 lies = vec2(0.0);\n	float shine = 0.35;"],
	["		vec3 n = normalize(vec3(slope.x * show, 1.0, slope.y * show));", """		vec3 n = normalize(vec3(slope.x * show, 1.0, slope.y * show));
		if (lies.x > 0.0) {
			vec3 way = normalize(CAMERA_POSITION_WORLD - at);
			n = normalize(vec3(slope.x * show * 0.25, 1.0, slope.y * show * 0.25));
			EMISSION = novino_streaks(n, way, at, CAMERA_POSITION_WORLD, lies.y) * (0.02 + 0.98 * pow(1.0 - clamp(dot(n, way), 0.0, 1.0), 5.0)) * lies.x;
			// What is mirrored on the screen is a clear picture. Leaning a little otherwise at each point and in each frame, it is drawn out as well, and MetalFX makes it smooth. Where nothing gathers, it stays clear.
			float t = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))) + novino_turn) * 2.0 - 1.0;
			n = normalize(n + vec3(way.x, 0.0, way.z) * t * abs(t) * step(1e-6, novino_turn) * min(lies.y * 0.6, dot(n, way) * 0.45));
		}"""],
	# A scan of a lawn is one green from ten metres on. Tufts, clumps and dry places are what an eye sees there, each until it is smaller than a point of the picture.
	# Nearer by, the blades themselves stand on it, and need the even ground whose colour they have.
	["	float rough = mix(look[r].x, look[r].y, t);", """	if (!upright && drift[r].w > 0.0 && !lean) {
		float clump = anka_patch(p, 0.55, 82u), place = anka_patch(p, 2.3, 83u);
		vec3 tones = mix(vec3(0.84, 0.9, 0.86), vec3(1.26, 1.1, 1.0), smoothstep(0.3, 0.8, place * 0.75 + clump * 0.25));
		tones *= 1.0 + (seen < 0.17 ? 0.5 * (anka_patch(p, 0.17, 81u) - 0.5) * smoothstep(0.17, 0.05, seen) : 0.0) + 0.6 * (clump - 0.5) * smoothstep(0.6, 0.15, seen);
		colour *= mix(vec3(1.0), tones, smoothstep(3.0, 9.0, distance(CAMERA_POSITION_WORLD, at)));
	}
	float rough = mix(look[r].x, look[r].y, t);"""]]
## Two forms of a plant share its pixels by a fixed pattern while one takes the other's place. MetalFX gathers many pictures, and if the pattern is another one in
## each, what it gathers is a soft change. `novino_turn` stands still where nothing gathers.
const DOTS := [
	["float anka_dither(vec2 pixel) {", "global uniform float novino_turn;\nfloat anka_dither(vec2 pixel) {"],
	["return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));", "return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))) + novino_turn);"]]

## No two trees of a street are one green: some have young yellow leaves, some old dark ones. The engine keeps them within a tenth of each other, which a whole town of one
## species makes one colour from afar. Near and far forms say the same.
const TREES := [["tint = mix(vec3(0.86, 0.9, 0.84), vec3(1.14, 1.08, 1.02), dice.x) * mix(0.9, 1.08, dice.y);",
	"""// It flows over some metres, so that trees in a row differ and the bushes of one hedge do not.
	vec2 grows = root.xz + vec2(anka_origin);
	float young = 0.5 + 0.25 * (sin(grows.x * 0.31 + 1.7 * sin(grows.y * 0.13)) + sin(grows.y * 0.37 + 1.3 * sin(grows.x * 0.11 + 2.0)));
	tint = mix(vec3(0.68, 0.82, 0.86), vec3(1.5, 1.24, 0.8), clamp(young * 0.85 + dice.x * 0.15, 0.0, 1.0)) * mix(0.9, 1.08, dice.y);"""]]
## The wax on a leaf mirrors the sky by day. At night a lamp beside the crown stood in it as white as the lamp itself.
const WAX := [["SPECULAR = shine * open * open *", "SPECULAR = shine * (1.0 - 0.9 * min(anka_lamp_tone.r, 1.0)) * open * open *"]]
const LEAVES := ["res://addons/anka_world/planting/leaf.gdshader", "res://addons/anka_world/planting/far.gdshaderinc"]

var _plants: ShaderInclude
var _leaves := []
var _map: Image           # until the blades are cut
var _count := 0


func setup() -> void:
	_change(Paving.SHADER, GROUND, "lawns stay flat and wet streets dull")
	_plants = load(PLANTS)
	_change(_plants, DOTS, "plants change form in dots")
	for path in LEAVES:
		_leaves.append(load(path))
		_change(_leaves[-1], TREES, "trees are of one green")
	_change(_leaves[0], WAX, "leaves beside a lamp are white at night")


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
	image.convert(Image.FORMAT_RG8)
	var map := ImageTexture.create_from_image(image)
	for mat in paving.materials(): mat.set_shader_parameter("lawns", map)


## Takes the blades from where the plot is paved now. After `lay()`, and once.
func clear(blades: Image) -> void:
	var bare := Image.create(blades.get_width(), blades.get_height(), false, blades.get_format())
	blades.blit_rect_mask(bare, _map, Rect2i(Vector2i.ZERO, blades.get_size()), Vector2i.ZERO)
	_map = null


## Every frame.
func step(window: Window) -> void:
	_count += 1
	var gathers := window.scaling_3d_mode == Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
	RenderingServer.global_shader_parameter_set("novino_turn", fposmod(_count * 0.61803399, 1.0) if gathers else 0.0)
