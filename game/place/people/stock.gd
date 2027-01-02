extends RefCounted
## The shapes and pictures of the public cast (assets/cast, made by tools/people), read once and shared by everybody who wears them.
##
##   var rig := Stock.rig("m", "nam")              a Skeleton3D of that person's build (build.gd), unrotated at rest, facing +Z, feet at the origin
##   Stock.hang(rig, "player", paint, "nam")       a mesh on it, or null if there is no such shape
##   Stock.paint("skin", {"picture": "face_player"})
##
## Every file ends in .bin so that Godot neither imports it nor leaves it out of an exported game. A .cast file is a small header and plain numbers, deflated. tools/people/pack.py writes it and says what lies where.

const Build := preload("build.gd")
const Feet := preload("../feet.gd")
const Threads := preload("res://addons/anka_world/threads.gd")
const Web := preload("res://web.gd")
const FOLDER := "res://assets/cast/"
const SHADERS := {"skin": preload("skin.gdshader"), "hair": preload("hair.gdshader"), "hair_far": preload("hair_far.gdshader"), "cloth": preload("cloth.gdshader"), "studio_skin": preload("studio_skin.gdshader"), "studio_hair": preload("studio_hair.gdshader")}
const WEAVES := 13
## How clothes hang, for swing.gd: from what height at rest they are free of the body, and how much of their weight goes with the swing. A third number is
## by how many metres the waist under them is drawn in, where the trousers were cut wider than the shirt.
const HANGS := {"m_polo": [1.01, 1.0], "m_lagoon": [1.03, 1.2, 0.020], "m_blazer": [1.12, 1.0], "f_blazer": [1.12, 1.0], "m_vest": [1.05, 1.1], "f_tee": [1.06, 0.8], "f_summer": [1.06, 0.8],
	"m_jacket": [1.02, 0.6], "f_jacket": [1.02, 0.6], "m_hoodie": [1.00, 0.5], "f_hoodie": [1.02, 0.5],
	"m_tee": [1.01, 1.0], "m_shirt": [1.03, 1.2, 0.020], "m_knit": [1.01, 1.0], "f_straps": [0.98, 0.8], "f_tank": [1.04, 0.6], "f_belt": [1.05, 0.8], "f_band": [1.06, 0.8]}
const SKIRTS := ["f_polo", "f_formal"]
## Metres of an open hem that swing.gd takes for one, and the hip and knee that a skirt hangs beside.
const FREE := 0.20
const THIGH: Array[float] = [0.923, 0.499]

static var _facts := {}
static var _meshes := {}
const GLOSS := " gloss"
static var _pictures := {}
static var _skins := {}
static var _rigs := {}
static var _early := {}	# file: [task, where the task puts what it read]
static var _queue: Array[String] = []


static func has(name: String) -> bool: return FileAccess.file_exists(_at(name) + ".cast.bin")


# A performer of the private studio is named by the whole path of the pack, see studio.gd. Everybody else lies in FOLDER.
static func _at(name: String) -> String: return name if name.is_absolute_path() and not name.begins_with("res:") else FOLDER + name


## The name of the picture of a face.
static func portrait(name: String) -> String: return name + "_face" if name.is_absolute_path() else "face_" + name


## What the header of a shape says: its sex, and for a head also tone, iris, grey and the middle of each eye.
static func facts(name: String) -> Dictionary:
	if not _facts.has(name) and has(name): _facts[name] = _opened(name)[1]
	return _facts.get(name, {})


static func rig(sex: String, who := "") -> Skeleton3D:
	# expect() has published the table to the workers reading soles. Leave it read-only.
	var bones := _bones()
	var out := Skeleton3D.new()
	out.name = "Skeleton3D"
	var at := _places(sex, who)
	for i in bones.names.size():
		out.add_bone(bones.names[i])
		var up := int(bones.parents[i])
		if up >= 0: out.set_bone_parent(i, up)
		out.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[up] if up >= 0 else Vector3.ZERO)))
	out.reset_bone_poses()
	return out


## Metres from the joint of the head up to where that hair begins to hang and down to its ends, whether these lie on the back, and how
## high over the ground they are, and whether that hair is tied. The third, for the middle and the ends of hair that lies on the back, the points of the bones that carry them: name, share, place.
static func falls(name: String) -> Array:
	var shape := mesh(name)
	var fact := facts(name)
	var head: float = _point(_bones().at[fact.sex][_bones().names.find("Head")]).y
	var lies := []
	for row: Dictionary in fact.get("lies", []):
		lies.append(row.keys().map(func(bone): return [bone, row[bone][0], row[bone][1] - _point(_bones().at[fact.sex][_bones().names.find(bone)])]))
	return [fact.tie - head if fact.has("tie") else 0.02, head - shape.get_aabb().position.y, lies, shape.get_aabb().position.y, fact.has("tie")]


## Where that hair stands or hangs more than a hand's breadth off the head, measured from between the eyes: a bun, a tail, a plait or what lies on the back. Empty if it does not.
static func loose(name: String) -> AABB:
	mesh(name)
	return facts(name).get("loose", AABB())


static func build(sex: String, who: String) -> RefCounted: return Build.of(who, sex, _bones())
static func drawn(sex: String, who: String) -> Vector3: return Build.drawn(who, sex, _bones())
static func _places(sex: String, who: String) -> Array[Vector3]:
	var build := Build.of(who, sex, _bones())
	if build: return build.at
	var out: Array[Vector3] = []
	for p: Array in _bones().at[sex]: out.append(_point(p))
	return out


## How far the head of that build is from where it was cut.
static func lifted(sex: String, who: String) -> Vector3:
	var i: int = _bones().names.find("Head")
	return _places(sex, who)[i] - _point(_bones().at[sex][i])


## A point of that shape as the bone sees it that carries it, on a body of this build: for a thing that hangs there on a BoneAttachment3D.
static func on_bone(name: String, who: String, bone: String, point: Vector3) -> Vector3:
	var skin := _skin(name, who)
	for i in skin.get_bind_count(): if skin.get_bind_name(i) == bone: return skin.get_bind_pose(i) * point
	return Vector3.ZERO


static func legs(sex: String, who: String) -> float: return _places(sex, who)[0].y / float(_bones().at[sex][0][1])
static func plain(who: String) -> bool: return not Build.BUILDS.has(who)


static func belly(sex: String, who: String) -> float:
	var build := Build.of(who, sex, _bones())
	return build.belly if build else 0.0


static func hang(on: Skeleton3D, name: String, material: Material, who := "") -> MeshInstance3D:
	var shape := mesh(name)
	if not shape: return null
	var out := MeshInstance3D.new()
	out.name = name.to_pascal_case()
	out.mesh = shape
	out.material_override = null
	out.set_surface_override_material(0, material)
	on.add_child(out)
	out.skin = _skin(name, who)
	out.skeleton = NodePath("..")
	return out


# One for each shape and build. The shape is stretched round each bone and then goes where that bone went.
static func _skin(name: String, who: String) -> Skin:
	var fact := facts(name)
	var build := Build.of(who, fact.sex, _bones())
	if not build: who = ""
	var key := name + " " + who
	if not _skins.has(key):
		var out := Skin.new()
		for bone: String in fact.bones:
			var i: int = _bones().names.find(bone)
			var at := _point(_bones().at[fact.sex][i])
			var grown: Basis = build.grown[i] if build else Basis()
			out.add_named_bind(bone, Transform3D(grown, -(grown * at)))
		_skins[key] = out
	return _skins[key]


static func mesh(name: String) -> ArrayMesh:
	if not _meshes.has(name):
		var got: Array = _fetched(name + ".cast") if _early.has(name + ".cast") else _shaped(name, true)
		if not got[0]: return null
		_meshes[name] = got[0] if got.size() == 2 else _formed(got)
		_facts[name] = got[1]
	return _meshes[name]


# The mesh and the facts. Beside the game it is made there as well: to sort twenty thousand points for the graphics card took up to 40 ms of a picture. Without a
# screen only what is read comes back from there, for the renderer that draws nothing may give one number to a prop and to somebody who arrives in that moment.
static func _shaped(name: String, here: bool) -> Array:
	var got := _read(name)
	return got if not got[0] or not here and _blind() else [_formed(got), got[1]]


static func _blind() -> bool: return DisplayServer.get_name() == "headless"


static func _formed(got: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	if got[2]:
		out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		for act: String in got[1].acts: out.add_blend_shape(act)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, got[0], got[2], got[3], got[4])
	out.set_meta("soles", got[5])
	return out


# The file behind its header, and what the header says.
static func _opened(name: String) -> Array:
	var file := FileAccess.open(_at(name) + ".cast.bin", FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii() != "NVC1":
		push_error("Not a shape of the cast: " + name)
		return [null, {}, 0]
	var head := file.get_32()
	var size := file.get_32()
	return [file, JSON.parse_string(file.get_buffer(head).get_string_from_utf8()), size]


# Mesh arrays, facts, face shapes and detail levels. Several packs start together. Keep operands typed even for
# private sums: first use of an untyped operator races in Godot 4.7.2 (anka_world/threads.gd).
static func _read(name: String) -> Array:
	if not has(name): return [null, {}]
	var opened := _opened(name)
	var file: FileAccess = opened[0]
	if not file: return [null, {}]
	var fact: Dictionary = opened[1]
	var size: int = opened[2]
	var kind: String = fact.kind
	var packed: String = fact.get("packed", "")
	var blob := file.get_buffer(file.get_length() - file.get_position()).decompress(size, FileAccess.COMPRESSION_ZSTD if packed == "zstd" else FileAccess.COMPRESSION_DEFLATE)
	if blob.size() != size:
		push_error("Broken shape of the cast: " + name)
		return [null, {}]
	var part := func(what: String) -> PackedByteArray: return blob.slice(int(fact.parts[what][0]), int(fact.parts[what][0]) + int(fact.parts[what][1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = part.call("at").to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = part.call("normal").to_vector3_array()
	arrays[Mesh.ARRAY_TANGENT] = part.call("tangent").to_float32_array()
	arrays[Mesh.ARRAY_TEX_UV] = part.call("uv").to_vector2_array()
	arrays[Mesh.ARRAY_COLOR] = part.call("color").to_color_array()
	arrays[Mesh.ARRAY_BONES] = part.call("bones").to_int32_array()
	arrays[Mesh.ARRAY_WEIGHTS] = part.call("weights").to_float32_array()
	arrays[Mesh.ARRAY_INDEX] = part.call("index").to_int32_array()
	if fact.parts.has("uv2"): arrays[Mesh.ARRAY_TEX_UV2] = part.call("uv2").to_vector2_array()
	var flags := 0
	if kind == "outfit":
		# Skinning moves the points before the shader sees them, and a print has to stay where it was sewn.
		var rest := PackedFloat32Array()
		var row: Array = HANGS.get(name, [])
		if row.size() > 2: _drawn_in(arrays, row[2])
		_slim_shoes(arrays)
		if name == "m_guard": _soft_seat(arrays, fact.bones)
		var hangs := _hang_of(name, fact, arrays)
		for i in hangs.size():
			var p: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
			rest.append_array([p.x, p.y, p.z, hangs[i]])
		arrays[Mesh.ARRAY_CUSTOM0] = rest
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	elif kind == "over":
		# It hangs just as the shirt does that it is worn over, or that would swing through it.
		var row: Array = HANGS[fact.over]
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var rest := PackedFloat32Array()
		for p: Vector3 in at: rest.append_array([p.x, p.y, p.z, clampf((row[0] - p.y) / FREE * 0.4 * row[1], 0.0, 0.99)])
		arrays[Mesh.ARRAY_CUSTOM0] = rest
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	elif kind == "hair" and not fact.has("shown"):
		# Hair that is tied hangs from the tie. Only there the strips sway so much, see tools/people/hair.py.
		var sway: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in sway.size(): if sway[i].b > 0.55: fact.tied = true
		if fact.get("tied"): fact.tie = Array(range(sway.size())).reduce(func(top, i): return maxf(top, arrays[Mesh.ARRAY_VERTEX][i].y) if sway[i].b > 0.03 else top, 0.0)
	if kind == "hair" and fact.has("shown") and not fact.shown.get("dyed"):
		# A few hundred points tell the middle colour of all.
		var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var sum := Vector3.ZERO
		var steps := maxi(tones.size() / 800, 1)
		for i: int in range(0, tones.size(), steps): sum += Vector3(tones[i].r, tones[i].g, tones[i].b)
		fact.shown.mean = sum / ceilf(float(tones.size()) / steps)
	if kind == "hair": fact.loose = _loose_of(fact, arrays[Mesh.ARRAY_VERTEX])
	if kind == "hair" and "UpperChest" in fact.bones: fact.lies = _lies_of(fact, arrays)
	var coarse := {}
	for k: int in fact.edges.size(): coarse[float(fact.edges[k])] = part.call("lod%d" % k).to_int32_array()
	if Web.simple() and kind == "hair" and fact.edges.size() > 0 and (fact.has("shown") or name.begins_with("street_")):
		_compact_hair_lod0(arrays, fact, coarse)
	# What the face can do, see life.gd.
	var acts := []
	for k: int in fact.get("acts", []).size():
		var act := []
		act.resize(Mesh.ARRAY_MAX)
		act[Mesh.ARRAY_VERTEX] = part.call("act%d" % k).to_vector3_array()
		act[Mesh.ARRAY_NORMAL] = part.call("bent%d" % k).to_vector3_array()
		act[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]
		acts.append(act)
	return [arrays, fact, acts, coarse, flags, _soles(fact, arrays)]


# Promote lod0 to base on WebGL 2 and compact the vertex buffer so transform-feedback
# skinning and GPU buffers do not carry 100k-vertex close-up strands that lod0 replaces at 0.5 m.
static func _compact_hair_lod0(arrays: Array, fact: Dictionary, coarse: Dictionary) -> void:
	var edge0 := float(fact.edges[0])
	var lod0: PackedInt32Array = coarse.get(edge0, PackedInt32Array())
	if lod0.is_empty(): return
	var old_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var old_count := old_v.size()
	var remap := PackedInt32Array()
	remap.resize(old_count)
	remap.fill(-1)
	var keep := PackedInt32Array()
	for idx in lod0:
		if remap[idx] == -1:
			remap[idx] = keep.size()
			keep.append(idx)
	for edge in coarse:
		if edge == edge0: continue
		var other: PackedInt32Array = coarse[edge]
		for idx in other:
			if remap[idx] == -1:
				remap[idx] = keep.size()
				keep.append(idx)
	var new_count := keep.size()
	if new_count == 0 or new_count >= old_count: return
	coarse.erase(edge0)
	var g0 := 1.0
	if fact.has("shown") and fact.shown.has("gain"):
		var gain: Array = fact.shown.gain
		if gain.size() >= 3 and float(gain[0]) > 0.0:
			g0 = float(gain[0])
			fact.shown.gain = [1.0, float(gain[1]) / g0, float(gain[2]) / g0]
			if fact.shown.has("last") and float(fact.shown.last) > 0.0:
				fact.shown.last = float(fact.shown.last) / g0
	var new_v := PackedVector3Array()
	var new_n := PackedVector3Array()
	var new_t := PackedFloat32Array()
	var new_uv := PackedVector2Array()
	var new_c := PackedColorArray()
	var old_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var old_t: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var old_uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var old_c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var old_b: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var old_w: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var stride := old_b.size() / old_count
	var new_b := PackedInt32Array()
	var new_w := PackedFloat32Array()
	new_v.resize(new_count)
	new_n.resize(new_count)
	new_t.resize(new_count * 4)
	new_uv.resize(new_count)
	new_c.resize(new_count)
	new_b.resize(new_count * stride)
	new_w.resize(new_count * stride)
	var has_uv2: bool = arrays[Mesh.ARRAY_TEX_UV2] != null
	var old_uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if has_uv2 else PackedVector2Array()
	var new_uv2 := PackedVector2Array()
	if has_uv2: new_uv2.resize(new_count)
	for i in new_count:
		var k := keep[i]
		new_v[i] = old_v[k]
		new_n[i] = old_n[k]
		new_t[i * 4] = old_t[k * 4]
		new_t[i * 4 + 1] = old_t[k * 4 + 1]
		new_t[i * 4 + 2] = old_t[k * 4 + 2]
		new_t[i * 4 + 3] = old_t[k * 4 + 3]
		new_uv[i] = old_uv[k]
		new_c[i] = old_c[k]
		if has_uv2:
			var u2 := old_uv2[k]
			new_uv2[i] = Vector2(u2.x * g0, u2.y)
		for s in stride:
			new_b[i * stride + s] = old_b[k * stride + s]
			new_w[i * stride + s] = old_w[k * stride + s]
	arrays[Mesh.ARRAY_VERTEX] = new_v
	arrays[Mesh.ARRAY_NORMAL] = new_n
	arrays[Mesh.ARRAY_TANGENT] = new_t
	arrays[Mesh.ARRAY_TEX_UV] = new_uv
	arrays[Mesh.ARRAY_COLOR] = new_c
	arrays[Mesh.ARRAY_BONES] = new_b
	arrays[Mesh.ARRAY_WEIGHTS] = new_w
	if has_uv2: arrays[Mesh.ARRAY_TEX_UV2] = new_uv2
	var mapped0 := PackedInt32Array()
	mapped0.resize(lod0.size())
	for i in lod0.size(): mapped0[i] = remap[lod0[i]]
	arrays[Mesh.ARRAY_INDEX] = mapped0
	for edge in coarse.keys():
		var src: PackedInt32Array = coarse[edge]
		var dst := PackedInt32Array()
		dst.resize(src.size())
		for i in src.size(): dst[i] = remap[src[i]]
		coarse[edge] = dst


# What place/feet.gd wants to know of the shoes of this garment, as the plain body wears them. To read a garment back from the graphics card for it took a picture 40 to 60 ms.
static func _soles(fact: Dictionary, arrays: Array) -> Dictionary:
	var kind: String = fact.kind
	if kind != "outfit": return {}
	var binds := {}
	for i: int in fact.bones.size():
		var bone: String = fact.bones[i]
		if bone not in Feet.SHOES: continue
		var at := _point(_bones().at[fact.sex][_bones().names.find(bone)])
		binds[i] = [bone, Transform3D(Basis(), Vector3.ZERO), at]
	return Feet.read([[arrays, binds, true]])


# The waist of the trousers goes inward where the shirt covers it, and the shirt has no shade of the trousers on it any more.
static func _drawn_in(arrays: Array, much: float) -> void:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var slots: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var hem := INF
	for i in at.size(): if roundi(slots[i].b * 10.0) == 0: hem = minf(hem, at[i].y)
	for i in at.size():
		if roundi(slots[i].b * 10.0) == 0 and at[i].y < hem + 0.12: slots[i].r = maxf(slots[i].r, 0.8)
		if roundi(slots[i].b * 10.0) != 1: continue
		var flat := Vector2(at[i].x, at[i].z - 0.012)
		flat = flat.limit_length(flat.length() - much * smoothstep(hem + 0.005, hem + 0.035, at[i].y))
		at[i] = Vector3(flat.x, at[i].y, flat.y + 0.012)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_COLOR] = slots


# Under long trousers the shafts of the shoes are narrow, or they come through the cloth when somebody bends their feet.
static func _slim_shoes(arrays: Array) -> void:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var slots: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var middle: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var count: Array[int] = [0, 0]
	var shafts: Array[int] = []
	var lowest := INF
	for i: int in at.size():
		var slot := roundi(slots[i].b * 10.0)
		if slot == 1: lowest = minf(lowest, at[i].y)
		if slot in [2, 8] and at[i].y > 0.075:
			shafts.append(i)
			middle[int(at[i].x > 0.0)] += at[i]
			count[int(at[i].x > 0.0)] += 1
	if lowest > 0.07: return
	for i: int in shafts:
		var side := int(at[i].x > 0.0)
		var off: Vector3 = at[i] - middle[side] / count[side]
		off.y = 0.0
		at[i] -= off * 0.4 * smoothstep(0.075, 0.105, at[i].y)
	arrays[Mesh.ARRAY_VERTEX] = at


# The seat of the guards' trousers went with the hips alone and stood out as a corner under whoever sat. Its lower half goes with the thighs as well.
static func _soft_seat(arrays: Array, names: Array) -> void:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var slots: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var shares: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var many := shares.size() / at.size()
	for i in at.size():
		if roundi(slots[i].b * 10.0) != 1 or at[i].z > -0.03 or at[i].y < 0.74 or at[i].y > 0.90: continue
		var legs := {names.find("LeftUpperLeg"): smoothstep(-0.05, 0.05, at[i].x), names.find("RightUpperLeg"): smoothstep(0.05, -0.05, at[i].x)}
		var now := {}
		for k in many: if shares[i * many + k] > 0.0: now[bones[i * many + k]] = now.get(bones[i * many + k], 0.0) + shares[i * many + k]
		var has := 0.0
		for bone: int in legs: has += now.get(bone, 0.0)
		var wants := lerpf(0.72, 0.10, smoothstep(0.78, 0.90, at[i].y))
		if has >= wants: continue
		for bone: int in now: now[bone] *= (1.0 - wants) / (1.0 - has) if not legs.has(bone) else 0.0
		for bone: int in legs: now[bone] = wants * legs[bone]
		var row := now.keys()
		for k in many:
			bones[i * many + k] = row[k] if k < row.size() else 0
			shares[i * many + k] = now[row[k]] if k < row.size() else 0.0
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = shares


# How every point of a garment hangs, for cloth.gdshader: up to one is a hem (0.4 for FREE metres), from one on a skirt (below nought
# on the turned hem inside it), from two on a tie or a string.
# What swing.gd has to know of it goes into the facts.
static func _hang_of(name: String, fact: Dictionary, arrays: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	out.resize(at.size())
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var slots: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var skirt: bool = name in SKIRTS
	var row: Array = HANGS.get(name, [0.0, 0.0])
	var hem: float = row[0]
	var pull: float = row[1]
	var arms: Array = fact.bones.map(func(bone: String): return "Arm" in bone or "Hand" in bone or "Shoulder" in bone)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var top := -INF
	var strings := 0
	for i: int in at.size():
		var slot := roundi(slots[i].b * 10.0)
		if slot == 4 and name != "m_blazer":
			strings += 1
			top = maxf(top, at[i].y)
		elif skirt:
			# Only the skirt has a drawing of its own. The shorts under it lie in the plain corner of the picture.
			if slot == 1 and uv[i].y > 0.03 and uv[i].y < 0.30: 
				out[i] = 1.0 + clampf((THIGH[0] - at[i].y) / (THIGH[0] - THIGH[1]), 0.0, 0.95)
				if at[i].x * normals[i].x + (at[i].z + 0.02) * normals[i].z < 0.0: out[i] *= -1.0
		elif slot == 0 and at[i].y < hem and not arms[bones[i * 4]]: out[i] = minf((hem - at[i].y) / FREE * 0.4 * pull, 0.99)
	# A tie hangs from the knot, and the short strings of a hood swing as far as they can.
	if strings: for i in at.size(): if roundi(slots[i].b * 10.0) == 4 and name != "m_blazer": out[i] = 2.0 + clampf((top - at[i].y) / 0.45 * (2.2 if name == "m_hoodie" else 0.8) - 0.02, 0.0, 0.9)
	fact.hang = {"skirt": skirt, "cords": strings > 0, "free": 0.055 if skirt else 0.05 if pull > 0.0 else 0.0}
	return out


# A thousand points tell. The outermost ones do not count, for they are single hairs.
static func _loose_of(fact: Dictionary, at: PackedVector3Array) -> AABB:
	var bones := _bones()
	var eye := _point(bones.at[fact.sex][bones.names.find("REye")]) * Vector3(0, 1, 1)
	var along: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var steps := maxi(at.size() / 1000, 1)
	for i: int in range(0, at.size(), steps):
		var p := at[i] - eye
		if ((p - Vector3(0, 0.02, -0.085)) / Vector3(0.115, 0.165, 0.14)).length_squared() > 1.0:
			for k in 3: along[k].append(p[k])
	var n := along[0].size()
	if n < 0.05 * at.size() / steps: return AABB()
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	for k in 3:
		along[k].sort()
		low[k] = along[k][int(n * 0.03)]
		high[k] = along[k][int(n * 0.97)]
	return AABB(low, high - low)


# Long hair whose ends lie on the back: which bones take its middle and its ends along, how much each does, and what point that is.
static func _lies_of(fact: Dictionary, arrays: Array) -> Array:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var shares: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var many := shares.size() / at.size()
	var low := INF
	for p in at: low = minf(low, p.y)
	var out := []
	for high: float in [0.12, 0.03]:
		var row := {}
		var all := 0.0
		for i: int in range(0, at.size(), 5):
			if absf(at[i].y - low - high) > 0.02 or at[i].z > -0.06: continue
			for k: int in many:
				var share := shares[i * many + k]
				if share <= 0.0: continue
				var bone: String = fact.bones[bones[i * many + k]]
				var sum: Array = row.get(bone, [0.0, Vector3.ZERO])
				var weight: float = sum[0]
				var weighted: Vector3 = sum[1]
				row[bone] = [weight + share, weighted + at[i] * share]
				all += share
		if not row: return []
		for bone: String in row:
			var weight: float = row[bone][0]
			var weighted: Vector3 = row[bone][1]
			row[bone] = [weight / all, weighted / weight]
		out.append(row)
	return out


static func _bones() -> Dictionary:
	if not _rigs and FileAccess.file_exists(FOLDER + "rig.json.bin"): _rigs = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "rig.json.bin"))
	return _rigs


## A material of its own for one person. Pictures are given by name.
static func paint(kind: String, pictures: Dictionary) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = SHADERS[kind]
	out.set_shader_parameter("dots", _chance())
	if not kind.begins_with("hair"): out.set_shader_parameter("weave", _weave())
	for key: String in pictures: put(out, key, pictures[key])
	return out


## Gives a material one of its pictures. A relief brings its gloss along.
static func put(paint_: ShaderMaterial, key: String, name: String) -> void:
	paint_.set_shader_parameter(key, picture(name))
	if key == "relief": paint_.set_shader_parameter("gloss", _pictures[name + GLOSS])


static func picture(name: String) -> Texture2D:
	if not _pictures.has(name):
		var both: Array = _fetched(name) if _early.has(name) else _small(name)
		if both[0] is Image: both = _painted(both)
		_pictures[name] = both[0]
		if both.size() > 1: _pictures[name + GLOSS] = both[1]
	return _pictures[name]


static func _painted(both: Array) -> Array: return both.map(func(image: Image) -> ImageTexture: return ImageTexture.create_from_image(image))


## Reads shapes and pictures beside the game, for people who will be needed soon. Whoever is dressed before it is done waits for the rest of it.
static func expect(shapes: Array, pictures: Array) -> void:
	if _bones().is_empty(): return
	for name: String in shapes:
		if not _meshes.has(name) and not _early.has(name + ".cast"): _start(name + ".cast", _shaped.bind(name, false))
	for name: String in pictures:
		if not _pictures.has(name) and not _early.has(name): _start(name, _seen.bind(name))


## Whether all of these are read.
static func there(shapes: Array, pictures: Array) -> bool:
	if not Web.threaded() and not _queue.is_empty(): step_pending(3.0)
	var done := func(key: String) -> bool:
		if not _early.has(key): return true
		var task: int = _early[key][0]
		return task == -2 or (task >= 0 and WorkerThreadPool.is_task_completed(task))
	return shapes.all(func(name): return done.call(name + ".cast")) and pictures.all(done)


## Advance queued non-threaded work within a millisecond budget so no frame stalls on Web.
static func step_pending(budget_ms := 3.0) -> void:
	if _queue.is_empty(): return
	var until := Time.get_ticks_usec() + int(budget_ms * 1000.0)
	while not _queue.is_empty():
		var key: String = _queue.pop_front()
		if not _early.has(key) or _early[key][0] != -1: continue
		_early[key][1][0] = _early[key][2].call()
		_early[key][0] = -2
		if Time.get_ticks_usec() >= until: break


## Takes over some of these that are read, until `long` milliseconds have gone. True as soon as all are here.
static func hand_over(shapes: Array, pictures: Array, long := 3.0) -> bool:
	var until := Time.get_ticks_usec() + long * 1000.0
	for name: String in shapes: if not _meshes.has(name) and mesh(name) and Time.get_ticks_usec() > until: return false
	for name: String in pictures: if not _pictures.has(name) and picture(name) and Time.get_ticks_usec() > until: return false
	return true


static func _start(key: String, work: Callable) -> void:
	var out := [null]
	if Web.threaded():
		_early[key] = [WorkerThreadPool.add_task(func(): out[0] = work.call()), out]
	else:
		_early[key] = [-1, out, work]
		_queue.append(key)


static func _fetched(key: String) -> Variant:
	var row: Array = _early[key]
	if row[0] >= 0: Threads.finish(row[0])
	elif row[0] == -1: row[1][0] = row[2].call()
	var got = row[1][0]
	_early.erase(key)
	return got


# The pictures of one name as textures, or as images where nothing is drawn.
static func _seen(name: String) -> Array: return _small(name) if _blind() else _painted(_small(name))


# Ready for the graphics card, which has no format for three values and would keep a fourth byte for nothing. The picture of a garment says only two things
# about a point. A relief says three, and the third, the gloss, becomes a picture of its own at half the size: that changes it by one part in a hundred.
static func _small(name: String) -> Array:
	var image := _image(name)
	if Web.simple():
		var side := maxi(image.get_width(), image.get_height())
		var is_face := name.begins_with("face_") or name.ends_with("_face") or name.ends_with("_face_relief")
		var is_street := name.begins_with("face_street_")
		var is_street_cloth := name in ["f_tee", "f_band", "f_straps", "f_tank", "f_belt", "m_knit", "m_vest"]
		# Keep main-cast faces and face reliefs at full 1024; halve street faces/garments, garment reliefs, and 2048 garment maps on WebGL 2.
		if is_street and side > 512: image.shrink_x2()
		elif is_street_cloth and side > 512:
			image.shrink_x2()
			if maxi(image.get_width(), image.get_height()) > 512: image.shrink_x2()
		elif name.ends_with("_relief") and not is_face and side > 512: image.shrink_x2()
		elif has(name) and not is_face and side > 1024: image.shrink_x2()
	var out := [image]
	if name.ends_with("_relief"):
		image.convert(Image.FORMAT_RGB8)
		# Every third byte: a row of bytes three times as long, moved by one, and of each three the engine keeps the middle one.
		var size := image.get_size()
		var bytes := image.get_data().slice(1)
		bytes.append(0)
		var gloss := Image.create_from_data(size.x * 3, size.y, false, Image.FORMAT_R8, bytes)
		gloss.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
		gloss.shrink_x2()
		gloss.generate_mipmaps()
		out.append(gloss)
	if has(name) or name.ends_with("_relief"): image.convert(Image.FORMAT_RG8)
	image.generate_mipmaps()
	return out


## Lets go of it all.
static func forget() -> void:
	for name: String in _early:
		if _early[name][0] >= 0: Threads.finish(_early[name][0])
	_early.clear()
	_queue.clear()
	Build.forget()
	for kept: Dictionary in [_facts, _meshes, _pictures, _skins, _rigs]: kept.clear()


static func _image(name: String) -> Image:
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(_at(name) + ".webp.bin")) != OK:
		push_error("No picture of the cast: " + name)
		image = Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	return image


static func _weave() -> Texture2DArray:
	if not _pictures.has(" weave"):
		var all := _image("weave")
		var side := all.get_width()
		var tiles: Array[Image] = []
		for k in WEAVES:
			var one := all.get_region(Rect2i(0, k * side, side, side))
			if Web.simple() and side > 256: one.shrink_x2()
			one.generate_mipmaps()
			tiles.append(one)
		var out := Texture2DArray.new()
		out.create_from_images(tiles)
		_pictures[" weave"] = out
	return _pictures[" weave"]


static func _chance() -> ImageTexture:
	if not _pictures.has(" chance"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var bytes := PackedByteArray()
		for i in 65536: bytes.append(rng.randi() & 255)
		_pictures[" chance"] = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_R8, bytes))
	return _pictures[" chance"]


static func _point(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2])
