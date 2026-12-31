extends RefCounted
## Lawns that hold up beside the blades of grass, streets that shine in the rain, and plants that change their form without a pattern of dots. A few lines go into the engine's text when the game
## starts, as mirror.gd does with wet streets, and nothing is copied. Where the engine has changed, it stays as it is and says so.

const Paving := preload("res://addons/anka_world/paving/paving.gd")
const PLANTS := "res://addons/anka_world/vegetation/vegetation.gdshaderinc"
## Red: 128 at the edge of a lawn, more inside. Green: only a sliver of grass is left there beside a road. Alpha: where no blade may stand. One dot is a metre, out of tools/lawns.py.
const LAWNS := "res://data/lawns.bin"
const GROUND := [
	["uniform vec4 grain[ROWS];", "uniform vec4 grain[ROWS];\nuniform sampler2D lawns : filter_linear, repeat_disable;"],
	# The edge lies where the map says and not where a rule of metres from kerb and wall puts it. It falls by four tenths a metre there.
	["float inner = min(lie.g * 6.4 - split.x, lie.b * 8.0 - split.y);", "float inner = (textureLod(lawns, (p - town_near.xy) / town_near.zw, 0.0).r - 0.5) * 2.5;"],
	["	r = clamp(r, 0, ROWS - 1);", """	if (own < 0 && r == split_rows.y) {
		// A sliver, or a fleck that the loose edge of the map carries into a paved plot beside a road.
		vec2 lawn = textureLod(lawns, (p - town_near.xy) / town_near.zw, 0.0).rg;
		if (lawn.g > 0.5 || lawn.r < 0.5 && lie.g < 0.55 && textureLod(land, where, 0.0).r > 0.998) r = split_rows.x;
	}
	r = clamp(r, 0, ROWS - 1);"""],
	# Rain leaves a film on the whole of a paved street, not only in its puddles: the sky and the lamps lie in it.
	["		anka_wet_look(water, colour, rough, shine);", "		if (drift[r].w <= 0.0) water.x = max(water.x, 0.82 * wet * step(0.001, water.x));\n		anka_wet_look(water, colour, rough, shine);"],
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

var _plants: ShaderInclude
var _map: Image           # until the blades are cut
var _count := 0


func setup() -> void:
	_change(Paving.SHADER, GROUND, "lawns stay flat and wet streets dull")
	_plants = load(PLANTS)
	_change(_plants, DOTS, "plants change form in dots")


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
