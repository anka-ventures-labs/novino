extends Node3D
## Mouths, heads and glasses for the people of the crowd, whom strangers.gd gives no figure of their own. All of it is in their shader and costs the processor one number in a picture:
## whoever talks opens the mouth and moves the head, and whoever listens nods. Those who face each other take turns. Whoever drinks at a table within GLASSES metres holds a glass.
##
##   chatter.setup(crowd, clothes)   `crowd` is addons/anka_world/people/crowd.gd, already open
##   chatter.step(dt, eye, people)   those whom the crowd draws in this picture
##   chatter.turn(one)               above 0 while it is this one's turn to talk: the near figures (strangers.gd) keep to the same turns

const Meal := preload("res://place/meal.gd")
const Glass := preload("res://place/people/glass_far.gdshader")
const FOLDER := "res://assets/people"
const ENGINE := "res://addons/anka_world/people/crowd.gdshader"
## Half the width of the mouth, its height and how far in front it is, in metres on the figure at rest. Measured on the pages of the crowd.
const LIPS := {
	"summer_1": Vector3(0.033, 1.549, 0.054), "summer_2": Vector3(0.032, 1.547, 0.055), "summer_3": Vector3(0.033, 1.549, 0.054), "summer_4": Vector3(0.030, 1.549, 0.061),
	"summer_5": Vector3(0.033, 1.613, 0.123), "summer_6": Vector3(0.033, 1.608, 0.126), "summer_7": Vector3(0.033, 1.608, 0.126), "summer_8": Vector3(0.033, 1.613, 0.123)}
## What the pages of the crowd have and no near figure may: writing and a face on a shirt, two tattoos, and the bracelets that nobody near wears. They went from one picture to the next when a
## figure took the place. So the crowd goes without them, with the same patch and squares on the chest as near by (`print` in people/cloth.gdshader), all in metres on the figure at rest:
## [where a sleeve ends, the skin of the arms, up to two spots on them (x, y, how large), the middle and half the size of what is printed on the chest, the cloth round it].
## The pages have arms on the half that is dyed with the clothes. From the end of the sleeve on they keep their own colour now, as near by.
const MENDS := {
	"summer_1": [0.12, "bf8c6d", [Vector3(-0.255, 1.33, 0.055), Vector3(-0.494, 1.094, 0.045)]],
	"summer_2": [0.12, "cc9b7c", [Vector3(0.515, 1.07, 0.045)]],
	"summer_3": [0.14, "af7a5b", [Vector3(0.509, 1.085, 0.045)], Vector4(0.012, 1.25, 0.145, 0.125), "84837d"],
	"summer_4": [0.22, "ad7755", [Vector3(0.515, 1.073, 0.04)]],
	"summer_5": [0.29, "cfa07d", [Vector3(-0.525, 1.124, 0.075)], Vector4(0.02, 1.306, 0.125, 0.14), "28262d"],
	"summer_6": [0.34, "c0824d", []], "summer_7": [0.31, "b67d4b", []],
	"summer_8": [0.29, "be8f69", [Vector3(0.57, 1.085, 0.05)], Vector4(0.005, 1.25, 0.13, 0.20), "415872"]}
## The joints of head and right hand, and the middle of a glass in that hand, women and men.
const HEAD := 5
const HAND := 16
const PALM := [Vector3(-0.555, 1.000, 0.075), Vector3(-0.620, 0.975, 0.125)]
const GLASSES := 30.0
const MOST := 48
## What the engine's shader says, and what it says here.
const CHANGES := [
	["#include \"../", "#include \"res://addons/anka_world/"],
	["varying float street;", "varying float street;
uniform float now = 0.;
uniform vec3 lips = vec3(.033, 1.549, .054);
// From which row of the bones until before which: who stands or sits and talks, who sits with them, and who sells.
uniform ivec4 talks = ivec4(-1);
uniform ivec4 sits = ivec4(-1);
uniform ivec2 sells = ivec2(-1);
uniform int head = 5;
varying flat float opens;
uniform float sleeve = 9.;
uniform vec3 arms : source_color = vec3(.7, .5, .4);
uniform vec3 spot_a = vec3(9., 9., .01);
uniform vec3 spot_b = vec3(9., 9., .01);
uniform vec4 chest = vec4(9., 9., .01, .01);
uniform vec3 plain : source_color = vec3(.5);
uniform int print = 0;
uniform vec3 trim : source_color = vec3(.5);
bool among(int a, ivec2 rows) { return a >= rows.x && a < rows.y; }"],
	["	straw = VERTEX;\n", "	straw = VERTEX;
	opens = 0.;
	bool talking = among(a, talks.xy) || among(a, talks.zw) || among(a, sits.xy), selling = among(a, sells);
	if ((talking || selling || among(a, sits.zw)) && hat < .1) {
		vec3 spot = MODEL_MATRIX[3].xyz;
		float place = dot(spot.xz, vec2(.31, .23)), own = fract(place * 7.13) * 6.283;
		// turn() in chatter.gd: who faces the other way has the other half of the time.
		float turn = sin(now * .8 + atan(MODEL_MATRIX[0].z, MODEL_MATRIX[0].x) + place);
		float says = talking ? smoothstep(-.1, .1, turn) : selling ? smoothstep(.5, .6, sin(now * .5 + own)) : 0.;
		float word = smoothstep(-.6, -.2, sin(now * 2.3 + own) + .5 * sin(now * 3.7 + own * 2.));
		opens = says * word * (.5 + .5 * sin(now * 26. + own + 2. * sin(now * 5.))) * (.4 + .6 * abs(sin(now * 6.1 + own)));
		float moves = dot(w, vec4(equal(j, ivec4(head))));
		float low = at.y - lips.y;
		at.y -= .010 * opens * moves * smoothstep(.004, -.008, low) * smoothstep(-.085, -.055, low) * smoothstep(lips.z - .075, lips.z - .03, at.z) * smoothstep(.06, .03, abs(at.x));
		float nods = says * (.05 * sin(now * 3.3 + own) + .03 * opens) + (1. - says) * .07 * max(sin(now * .9 + own), 0.) * sin(now * 5.5);
		float looks = (.05 + .06 * says) * sin(now * 1.1 + own) + .04 * says * sin(now * 2.7 + own), leans = .04 * sin(now * .6 + own);
		vec3 pivot = vec3(0., lips.y - .10, lips.z - .06);
		mat3 way = mat3(vec3(cos(looks), leans, -sin(looks)), vec3(-leans, 1., nods), vec3(sin(looks), -nods, cos(looks)));
		at.xyz = mix(at.xyz, way * (at.xyz - pivot) + pivot, moves);
		NORMAL = mix(NORMAL, way * NORMAL, moves);
	}
"],
	["		ALBEDO = seen.rgb * (UV.x < .5 ? tint : vec3(1.));", "		vec3 c = seen.rgb;
		float far = abs(straw.x), cloth = UV.x < .5 ? 1. : 0.;
		if (far > .2) cloth *= 1. - smoothstep(sleeve, sleeve + .02, .79 * far + .62 * (1.40 - straw.y));
		if (straw.z > 0. && cloth > .5) {
			vec2 q = abs(straw.xy - chest.xy) - chest.zw;
			c = mix(c, plain, 1. - smoothstep(-.02, .0, max(q.x, q.y)));
			// As cloth.gdshader draws them.
			if (print == 20) {
				q = abs(mat2(vec2(.88, .47), vec2(-.47, .88)) * vec2(straw.x, straw.y - 1.275));
				c = mix(c, trim, step(q.x, .030 + .55 * max(.055 - q.y, 0.)) * step(q.y, .075) * .55);
			}
			if (print == 21) {
				q = abs(fract(vec2(straw.x, straw.y - 1.235) / .040) - .5);
				c = mix(c, trim, step(q.x + q.y, .40) * step(.12, abs(q.x + q.y - .24)) * step(far, .10) * step(abs(straw.y - 1.235), .14) * .55);
			}
		}
		c = mix(c, arms, max(1. - smoothstep(.7, 1., distance(straw.xy, spot_a.xy) / spot_a.z), 1. - smoothstep(.7, 1., distance(straw.xy, spot_b.xy) / spot_b.z)));
		ALBEDO = c * mix(vec3(1.), tint, cloth);"],
	["		ROUGHNESS = UV.x < .5 ? .85 : .62;", "		if (opens > .02 && straw.z > lips.z - .03) {
			float gap = length(vec2(straw.x / lips.x * 1.25, (straw.y - lips.y + .002) / (.002 + .0055 * opens)));
			ALBEDO = mix(ALBEDO, vec3(.085, .030, .026), (1. - smoothstep(.6, 1.1, gap)) * min(opens * 3., 1.));
		}
		ROUGHNESS = UV.x < .5 ? .85 : .62;"]]

var now := 0.0
var _crowd: Node3D
var _looks: Array[ShaderMaterial] = []
var _hands := []	# of each figure, where the glass is in each moment of `sit_eat`
var _glasses: MultiMeshInstance3D


## `clothes` says what strangers.gd puts on whoever takes the place of each: its CLOTHES.
func setup(crowd: Node3D, clothes := {}) -> void:
	_crowd = crowd
	if crowd.people.is_empty(): return
	var code := FileAccess.get_file_as_string(ENGINE)
	for pair: Array in CHANGES:
		if not code.contains(pair[0]):
			push_warning("The engine's crowd has changed: nobody of it moves the mouth.")
			return
		code = code.replace(pair[0], pair[1])
	var shader := Shader.new()
	shader.code = code
	for i in crowd.people.size():
		var person: Dictionary = crowd.people[i]
		var look: ShaderMaterial = crowd._looks[i]
		_hands.append(_drinks(person))
		if not LIPS.has(person.person): continue
		look.shader = shader
		look.set_shader_parameter("lips", LIPS[person.person])
		look.set_shader_parameter("head", HEAD)
		var rows := func(clip: String) -> Vector2i:
			var one: Dictionary = person.clips.get(clip, {"from": -1, "frames": 0})
			return Vector2i(one.from, one.from + one.frames)
		var both := func(a: String, b: String) -> Vector4i:
			var x: Vector2i = rows.call(a)
			var y: Vector2i = rows.call(b)
			return Vector4i(x.x, x.y, y.x, y.y)
		look.set_shader_parameter("talks", both.call("talk", "low_talk"))
		look.set_shader_parameter("sits", both.call("sit", "low"))
		look.set_shader_parameter("sells", rows.call("serve"))
		_looks.append(look)
		var mends: Array = MENDS[person.person]
		look.set_shader_parameter("sleeve", mends[0])
		look.set_shader_parameter("arms", Color(mends[1]))
		for k in mends[2].size(): look.set_shader_parameter(["spot_a", "spot_b"][k], mends[2][k])
		if mends.size() < 4: continue
		look.set_shader_parameter("chest", mends[3])
		look.set_shader_parameter("plain", Color(mends[4]))
		var worn: Array = clothes.get(person.person, [])
		var more: Dictionary = worn[5] if worn.size() > 5 else {}
		if more.has("print"): for key: String in ["print", "trim"]: look.set_shader_parameter(key, more[key])
	_glasses = MultiMeshInstance3D.new()
	_glasses.multimesh = MultiMesh.new()
	_glasses.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_glasses.multimesh.use_colors = true
	_glasses.multimesh.mesh = _glass()
	_glasses.multimesh.instance_count = MOST
	_glasses.multimesh.visible_instance_count = 0
	_glasses.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glasses.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	add_child(_glasses)


func turn(one: Dictionary) -> float:
	var at: Transform3D = one.at
	return sin(now * 0.8 + atan2(at.basis.x.z, at.basis.x.x) + Vector2(at.origin.x, at.origin.z).dot(Vector2(0.31, 0.23)))


func step(dt: float, eye: Vector3, people: Array) -> void:
	# A clock that starts again at a moment when nobody is likely to look: sines of large numbers jerk.
	now = fmod(now + dt, 3600.0)
	for look in _looks: look.set_shader_parameter("now", now)
	if not _glasses: return
	var n := 0
	var clock := Time.get_ticks_msec() / 240000
	for one: Dictionary in people:
		if one.clip != "sit_eat" or n == MOST or one.at.origin.distance_squared_to(eye) > GLASSES * GLASSES: continue
		if _hands[one.who].is_empty(): continue
		_glasses.multimesh.set_instance_transform(n, glass(one))
		# The same drink, as far gone, as the near figure would have: meal.gd.
		var dice := absi(hash([one.id, clock]))
		var drink := Color(Meal.DRINKS[dice / 5 % Meal.DRINKS.size()]).srgb_to_linear()
		drink.a = pow(Meal.TAKES.sit_eat[0], dice % 12)
		_glasses.multimesh.set_instance_color(n, drink)
		n += 1
	_glasses.multimesh.visible_instance_count = n


## Where the glass of somebody who drinks is now.
func glass(one: Dictionary) -> Transform3D:
	var hands: Array = _hands[one.who]
	var t: float = fposmod(one.phase, 1.0) * hands.size()
	return one.at * hands[int(t) % hands.size()].interpolate_with(hands[(int(t) + 1) % hands.size()], t - floorf(t))


# Where the glass is, from the same table of bones as the shader has. It stands upright and leans to the face at the mouth.
func _drinks(person: Dictionary) -> Array:
	var clip: Dictionary = person.clips.get("sit_eat", {})
	var file := FileAccess.open(FOLDER.path_join(person.person + ".bones.bin"), FileAccess.READ)
	if clip.is_empty() or not file: return []
	var out := []
	var palm: Vector3 = PALM[0 if int(person.person.right(1)) < 5 else 1]
	for i in int(clip.frames):
		file.seek(((int(clip.from) + i) * int(person.bones) + HAND) * 24)
		var at := Vector3.ZERO
		for k in 3: for m in 4: at[k] += file.get_half() * (palm[m] if m < 3 else 1.0)
		out.append(Transform3D(Basis(Vector3.RIGHT, 0.9 * smoothstep(0.86, 1.06, at.y)), at))
	return out


# A tumbler as the near ones hold it (strangers.gd). UV.y: how high, for the drink in it.
static func _glass() -> ArrayMesh:
	var form := CylinderMesh.new()
	form.top_radius = 0.034
	form.bottom_radius = 0.028
	form.height = 0.11
	form.radial_segments = 8
	form.rings = 0
	var look := ShaderMaterial.new()
	look.shader = Glass
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, form.get_mesh_arrays())
	out.surface_set_material(0, look)
	return out
