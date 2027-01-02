extends Node3D
## Mouths, heads and glasses for the people of the crowd, whom strangers.gd gives no figure of their own. All of it is in their shader and costs the processor one number in a picture:
## whoever talks opens the mouth and moves the head, and whoever listens nods. Those who face each other take turns. Whoever drinks at a table within GLASSES metres holds a glass.
##
##   chatter.setup(crowd, clothes)   `crowd` is addons/anka_world/people/crowd.gd, already open
##   chatter.step(dt, eye, people)   those whom the crowd draws in this picture
##   chatter.takes_after(who, flesh, loose)   that figure of the crowd gets the hue of skin of whoever will take the place, and their hair hangs or is tied where that one has it (Stock.loose)
##   chatter.turn(one)               above 0 while it is this one's turn to talk: the near figures (strangers.gd) keep to the same turns

const Meal := preload("res://place/meal.gd")
const Glass := preload("res://place/people/glass_far.gdshader")
const FOLDER := "res://assets/people"
const ENGINE := "res://addons/anka_world/people/crowd.gdshader"
## Half the width of the mouth, its height and how far in front it is, in metres on the figure at rest. Measured on the pages of the crowd.
const LIPS := {
	"summer_1": Vector3(0.033, 1.549, 0.054), "summer_2": Vector3(0.032, 1.547, 0.055), "summer_3": Vector3(0.033, 1.549, 0.054), "summer_4": Vector3(0.030, 1.549, 0.061),
	"summer_5": Vector3(0.033, 1.613, 0.123), "summer_6": Vector3(0.033, 1.608, 0.126), "summer_7": Vector3(0.033, 1.608, 0.126), "summer_8": Vector3(0.033, 1.613, 0.123)}
## What the pages of the crowd have and no near figure may: a face on a shirt and letters, two tattoos, and a bracelet and a watch that the near men and the near woman in that dress do not wear. They went from
## one picture to the next when a figure took the place. So the crowd goes without them, with the same patch and squares on the chest as near by (`print` in people/cloth.gdshader), in metres on the figure at rest:
## [the skin of the arms, up to two spots on them (x, y, how large), the middle and half the size of what is printed on the chest, the cloth round it].
const MENDS := {
	"summer_1": ["bf8c6d", [Vector3(-0.255, 1.33, 0.055), Vector3(-0.494, 1.094, 0.045)]],
	"summer_5": ["cfa07d", [Vector3(-0.525, 1.124, 0.075)], Vector4(0.02, 1.306, 0.125, 0.14), "28262d"],
	"summer_8": ["be8f69", [Vector3(0.57, 1.085, 0.05)], Vector4(0.005, 1.25, 0.13, 0.20), "415872"]}
## Who of the crowd has hair that hangs or is tied: the box it fills on the figure at rest, and behind which z there is nothing else.
const TAILS := {
	"summer_1": [AABB(Vector3(-0.085, 1.34, -0.20), Vector3(0.17, 0.19, 0.08)), -0.119], "summer_3": [AABB(Vector3(-0.085, 1.34, -0.20), Vector3(0.17, 0.19, 0.08)), -0.119],
	"summer_2": [AABB(Vector3(-0.065, 1.29, -0.215), Vector3(0.13, 0.24, 0.085)), -0.119],
	"summer_5": [AABB(Vector3(-0.065, 1.43, -0.17), Vector3(0.13, 0.18, 0.07)), -0.088], "summer_8": [AABB(Vector3(-0.065, 1.43, -0.17), Vector3(0.13, 0.18, 0.07)), -0.088]}
## The joints of head and right hand, and the middle of a glass in that hand, women and men.
const HEAD := 5
const HAND := 16
const PALM := [Vector3(-0.555, 1.000, 0.075), Vector3(-0.620, 0.975, 0.125)]
const GLASSES := 30.0
const MOST := 48
## What the engine's shader says, and what it says here. The third and the fifth are only for those within crowd.gd's FAR (26 m), who can be seen to talk: points of everybody as far as 220 m cost 0.4 ms.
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
// How the skin of whoever takes the place differs in hue.
uniform vec3 flesh = vec3(1.);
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
	// Most points belong to no head, and most heads to nobody who talks.
	float moves = hat < .1 ? dot(w, vec4(equal(j, ivec4(head)))) : 0.;
	bool talking = moves > 0. && (among(a, talks.xy) || among(a, talks.zw) || among(a, sits.xy)), selling = moves > 0. && among(a, sells);
	if (talking || selling || moves > 0. && among(a, sits.zw)) {
		vec3 spot = MODEL_MATRIX[3].xyz;
		float place = dot(spot.xz, vec2(.31, .23)), own = fract(place * 7.13) * 6.283;
		// turn() in chatter.gd: who faces the other way has the other half of the time.
		float turn = sin(now * .8 + atan(MODEL_MATRIX[0].z, MODEL_MATRIX[0].x) + place);
		float says = talking ? smoothstep(-.1, .1, turn) : selling ? smoothstep(.5, .6, sin(now * .5 + own)) : 0.;
		float word = smoothstep(-.6, -.2, sin(now * 2.3 + own) + .5 * sin(now * 3.7 + own * 2.));
		opens = says * word * (.5 + .5 * sin(now * 26. + own + 2. * sin(now * 5.))) * (.4 + .6 * abs(sin(now * 6.1 + own)));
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
		// Arms, legs and necks lie on the half of the page that is dyed with the clothes, and somebody in green had green arms. Nothing else there is as red. Shoes and belts are, but they may be.
		float bare = 1., cloth = 0.;
		if (UV.x < .5) {
			vec2 red = c.rr / max(c.gb, vec2(.001));
			bare = straw.y > .12 && !(chest.z > .05 && abs(straw.x) < .2 && straw.y > .8 && straw.y < 1.42) ? smoothstep(1.45, 1.75, red.x) * smoothstep(1.7, 2.2, red.y) : 0.;
			cloth = 1. - bare;
			if (spot_a.x < 5.) {
				float spot = max(1. - smoothstep(.7, 1., distance(straw.xy, spot_a.xy) / spot_a.z), 1. - smoothstep(.7, 1., distance(straw.xy, spot_b.xy) / spot_b.z));
				c = mix(c, arms, spot);
				bare = max(bare, spot);
				cloth *= 1. - spot;
			}
		}
		if (chest.x < 5. && straw.z > 0. && cloth > .5) {
			vec2 q = abs(straw.xy - chest.xy) - chest.zw;
			c = mix(c, plain, max(1. - smoothstep(-.02, .0, max(q.x, q.y)), chest.z > .05 && straw.y < 1.42 ? smoothstep(1.3, 1.6, c.r / max(c.g, .001)) : 0.));
			// As cloth.gdshader draws them.
			if (print == 20) {
				q = abs(mat2(vec2(.88, .47), vec2(-.47, .88)) * vec2(straw.x, straw.y - 1.275));
				c = mix(c, trim, step(q.x, .030 + .55 * max(.055 - q.y, 0.)) * step(q.y, .075) * .30);
			}
			if (print == 21) {
				q = abs(fract(vec2(straw.x, straw.y - 1.235) / .040) - .5);
				c = mix(c, trim, step(q.x + q.y, .40) * step(.12, abs(q.x + q.y - .24)) * step(abs(straw.x), .10) * step(abs(straw.y - 1.235), .14) * .22);
			}
		}
		ALBEDO = c * mix(mix(vec3(1.), flesh, bare), tint, cloth);"],
	["		ROUGHNESS = UV.x < .5 ? .85 : .62;", "		if (opens > .02 && straw.z > lips.z - .03) {
			float gap = length(vec2(straw.x / lips.x * 1.25, (straw.y - lips.y + .002) / (.002 + .0055 * opens)));
			ALBEDO = mix(ALBEDO, vec3(.085, .030, .026), (1. - smoothstep(.6, 1.1, gap)) * min(opens * 3., 1.));
		}
		ROUGHNESS = UV.x < .5 ? .85 : .62;"],
	# Dark points beside the clothes are hair, which is matt from far off. With the gloss of skin it turned brown against a low sun.
	["		SPECULAR = .35;", "		SPECULAR = UV.x < .5 ? .35 : mix(.08, .35, smoothstep(.02, .08, seen.r));"],
	# Much of a body is turned to itself or to the ground, and sees less of the sky than the street does. light.gdshaderinc asks each point of the near figures; here all get the middle of that.
	["	AO = street;", "	AO = street * .6;"]]

var now := 0.0
var _crowd: Node3D
var _looks: Array[ShaderMaterial] = []	# of each figure, as long as it is near enough to be seen talking, and farther off
var _fars: Array[ShaderMaterial] = []
var _hands := []	# of each figure, where the glass is in each moment of `sit_eat`
var _glasses: MultiMeshInstance3D


## `clothes` says what strangers.gd puts on whoever takes the place of each: its CLOTHES.
func setup(crowd: Node3D, clothes := {}) -> void:
	_crowd = crowd
	if crowd.people.is_empty(): return
	var shaders: Array[Shader] = []
	for near_ in [true, false]:
		var code := FileAccess.get_file_as_string(ENGINE)
		for i in CHANGES.size():
			if not code.contains(CHANGES[i][0]):
				push_warning("The engine's crowd has changed: nobody of it moves the mouth.")
				return
			if near_ or i not in [2, 4]: code = code.replace(CHANGES[i][0], CHANGES[i][1])
		shaders.append(Shader.new())
		shaders[-1].code = code
	for i in crowd.people.size():
		var person: Dictionary = crowd.people[i]
		var look: ShaderMaterial = crowd._looks[i]
		_hands.append(_drinks(person))
		if not LIPS.has(person.person): continue
		look.shader = shaders[0]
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
		_mends(look, person.person, clothes)
		var far: ShaderMaterial = look.duplicate()
		far.shader = shaders[1]
		crowd._far[i].material_override = far
		_fars.append(far)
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


func _mends(look: ShaderMaterial, person: String, clothes: Dictionary) -> void:
	if not MENDS.has(person): return
	var mends: Array = MENDS[person]
	look.set_shader_parameter("arms", Color(mends[0]))
	for k in mends[1].size(): look.set_shader_parameter(["spot_a", "spot_b"][k], mends[1][k])
	if mends.size() < 3: return
	look.set_shader_parameter("chest", mends[2])
	look.set_shader_parameter("plain", Color(mends[3]))
	var worn: Array = clothes.get(person, [])
	var more: Dictionary = worn[5] if worn.size() > 5 else {}
	if more.has("print"): for key: String in ["print", "trim"]: look.set_shader_parameter(key, more[key])


## The skin of this figure of the crowd (as in `people`) takes a hue: each colour times so much. `loose` is where whoever takes the place has hair off the head, or null if nobody knows.
func takes_after(who: int, flesh: Vector3, loose: Variant) -> void:
	if who >= _looks.size(): return
	for look: ShaderMaterial in [_looks[who], _fars[who]]: look.set_shader_parameter("flesh", flesh)
	var person: String = _crowd.people[who].person
	if loose != null and TAILS.has(person): _ties(who, LIPS[person] + Vector3(0, 0.066, -0.02), loose)


# Moves what hangs or is tied in both meshes of this figure, once. Theirs are the positions of the file, which lie in front of all else in the buffer.
func _ties(who: int, eye: Vector3, loose: AABB) -> void:
	var person: Dictionary = _crowd.people[who]
	var tail: AABB = TAILS[person.person][0]
	var behind: float = TAILS[person.person][1]
	eye.x = 0.0
	var box := AABB(loose.position + eye, loose.size)
	# What is as wide as the neck and begins under the jaw lies on the back: it stays where it is, and gets as wide and as long. What comes from behind over a shoulder is thin and falls forward.
	var hangs := loose.size.x > 0.14 and loose.end.z < 0.0
	var over := not hangs and loose.end.z > 0.0
	if hangs: box = AABB(Vector3(box.position.x, box.position.y, 0), Vector3(box.size.x, tail.end.y - box.position.y, 0))
	var half := Vector3(maxf(box.size.x / 2, 0.02), box.size.y / 2, 0.02) if over else box.size / 2
	# Where it leaves the head. Without any it all goes there.
	var root := Vector3(0, eye.y + (clampf(loose.end.y, -0.08, 0.06) if loose.has_volume() else -0.01), eye.z - 0.09)
	var file := FileAccess.open(FOLDER.path_join(person.person + ".crowd.bin"), FileAccess.READ)
	for level in 2:
		var place: Array = person.levels[level].position
		file.seek(int(place[0]))
		var at := file.get_buffer(int(place[1])).to_float32_array()
		file.seek(int(person.levels[level].uv[0]))
		var page := file.get_buffer(int(person.levels[level].uv[1])).to_float32_array()
		for i in range(0, at.size(), 3):
			# Clothes lie on the left half of the page.
			if page[i / 3 * 2] < 0.5: continue
			var p := Vector3(at[i], at[i + 1], at[i + 2])
			var down := (tail.end.y - p.y) / tail.size.y
			if down <= 0.0 or p.z > behind and not (hangs and absf(p.x) > 0.065 and p.y > 1.45) or absf(p.x) > 0.11 or p.y < tail.position.y - 0.02: continue
			var to := box.get_center() + (p - tail.get_center()) / (tail.size / 2) * half
			if hangs: to = Vector3(lerpf(p.x, to.x, smoothstep(0.0, 0.4, down)), to.y, p.z)
			elif down < 0.2 or not loose.has_volume(): to = root
			elif over: to.z += (down * 2.0 - 1.0) * box.size.z / 2
			at[i] = to.x
			at[i + 1] = to.y
			at[i + 2] = to.z
		([_crowd._near, _crowd._far][level][who].multimesh.mesh as ArrayMesh).surface_update_vertex_region(0, 0, at.to_byte_array())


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
	_glasses.visible = n > 0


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
