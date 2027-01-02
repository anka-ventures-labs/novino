extends Node
## Shade that has a shape. The engine keeps a map of how much sky each spot of the town sees (environment/still.gd). In it a wall across the street always gives back four tenths of the sky that it
## hides, whether the sun lies on it or not, and a house front is counted as open to the whole sky from 2.5 m over the pavement. So by day a street between towers was nearly as bright as an open
## square, and its walls were lit alike from the foot to the twentieth storey.
##
## - What a wall hides of the sky gives back less (THROWS), and by what it is: in the shade little.
## - A front sees over the houses across only as it rises. `canyon.gdshader` draws once, at the start, how high these stand before each side of each wall.
## - Where the sun lies on the wall across, its light comes back from there (`novino_thrown`), warm, on fronts that look away from the sun and on the ground before them.
##
## The walls take all three from the engine itself (environment/canyon.gd), which has them from here. The map of that is the one that the ground and everything else read too.
##
## By night all is as the engine has it: lamps stand low, and the glow over the city is weak. A few lines go into the engine's text at the start, as in turf.gd.

const Canyon := preload("res://addons/anka_world/environment/canyon.gd")
const FIELD := "res://addons/anka_world/environment/field.gdshaderinc"
const CHANGES := [
	["uniform sampler2D anka_field_near :", """global uniform sampler2D novino_canyon : filter_linear, repeat_disable;
// x: how far all this is up, 1 by day. y: what a house gives back of the sky it hides. zw: where the sun stands, on the ground.
global uniform vec4 novino_shade;
// Sunlight as a wall across gives it back.
global uniform vec3 novino_thrown;
uniform sampler2D anka_field_near :"""],
	["// How much of the answer at this place comes from each level.", """// The engine's share of sky counts four tenths of what houses hide. Here they give back what novino_shade says.
float novino_sees(float x) {
	return mix(x, mix(novino_shade.y, 1.0, clamp((x - 0.4) / 0.6, 0.0, 1.0)), novino_shade.x);
}

// The sky that a wall sees over the houses across, 0 to 1, by how high it stands over the ground.
float novino_over(vec3 world, vec3 normal, float ground) {
	if (novino_shade.x <= 0.0 || anka_field_far_frame.z <= 0.0) return 1.0;
	vec2 uv = clamp((world.xz + normal.xz * 3.0 - anka_field_far_frame.xy) * anka_field_far_frame.z + 0.5, 0.001, 0.999) * vec2(0.5, 1.0);
	vec4 to = vec4(max(normal.x, 0.0), max(-normal.x, 0.0), max(normal.z, 0.0), max(-normal.z, 0.0));
	to *= to;
	to /= max(to.x + to.y + to.z + to.w, 1e-4);
	float steep = max(dot(textureLod(novino_canyon, uv, 0.0), to) - max(world.y - ground, 0.0) * dot(textureLod(novino_canyon, uv + vec2(0.5, 0.0), 0.0), to), 0.0);
	return mix(1.0, 1.0 - steep / sqrt(1.0 + steep * steep), novino_shade.x);
}

// How much of the answer at this place comes from each level."""],
	["		field = mix(field, near, reach.x);\n	}\n	return field;", "		field = mix(field, near, reach.x);\n	}\n	field.x = novino_sees(field.x);\n	return field;"],
	["	field.x = mix(field.x, min(field.x / anka_field_foot, 1.0), side);\n	float over = mix(max(field.z, 0.5), mix(2.5, 0.6, smoothstep(0.2, 0.6, field.x)), side);\n	float lift = clamp((world.y - field.w) / over, 0.0, 1.0);\n	return vec2(mix(field.x, 1.0, lift * lift), mix(field.y, 1.0, lift));\n}\n\n// The same for a tall plain wall", """	// The houses across are reckoned below. What is left here is the dark in the corner between wall and ground.
	field.x = mix(field.x, max(min(field.x / (anka_field_foot < 1.0 ? novino_sees(anka_field_foot) : 1.0), 1.0), 0.7 * novino_shade.x), side);
	float over = mix(max(field.z, 0.5), mix(2.5, 0.6, smoothstep(0.2, 0.6, field.x)), side);
	float lift = clamp((world.y - field.w) / over, 0.0, 1.0);
	float across = side > 0.3 ? mix(1.0, mix(novino_shade.y, 1.0, novino_over(world, normal, field.w)), smoothstep(0.3, 0.8, side)) : 1.0;
	return vec2(mix(field.x, 1.0, lift * lift) * across, mix(field.y, 1.0, lift));
}

// The same for a tall plain wall"""],
]

var on := true
## Its `throws` is the share of the sky's light that comes from a house that hides it, 0.2 where the plain engine has 0.4. Its `paint` is what the paint of the wall across gives back of the sun,
## times the part of such a wall that no other house shades.
var canyon := Canyon.new()
var _main: Node
static var _field: ShaderInclude


## Before anything of the town is read.
static func lines() -> void:
	_field = load(FIELD)
	var code: String = _field.code
	for pair in CHANGES:
		if not code.contains(pair[0]):
			push_warning("The engine has changed: shade between houses stays even.")
			return
		code = code.replace(pair[0], pair[1])
	_field.code = code


func setup(main: Node, still: RefCounted, walls: Array) -> void:
	_main = main
	add_child(canyon)
	canyon.setup(still)
	canyon.bind(walls)
	if canyon.texture(): RenderingServer.global_shader_parameter_set("novino_canyon", canyon.texture())


func lit() -> void:
	canyon.on = on
	canyon.light(_main.rig)
	RenderingServer.global_shader_parameter_set("novino_shade", canyon.shade)
	RenderingServer.global_shader_parameter_set("novino_thrown", canyon.thrown)
