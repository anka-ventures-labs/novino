extends RefCounted
## The shapes and pictures of the public cast (assets/cast, made by tools/people), read once and shared by everybody who wears them.
##
##   var rig := Stock.rig("m")                     a Skeleton3D, unrotated at rest, facing +Z, feet at the origin
##   Stock.hang(rig, "player", paint)              a mesh on it, or null if there is no such shape
##   Stock.paint("skin", {"picture": "face_player"})
##
## Every file ends in .bin so that Godot neither imports it nor leaves it out of an exported game. A .cast file is a small header and plain numbers, deflated. tools/people/pack.py writes it and says what lies where.

const FOLDER := "res://assets/cast/"
const SHADERS := {"skin": preload("skin.gdshader"), "hair": preload("hair.gdshader"), "hair_far": preload("hair_far.gdshader"), "cloth": preload("cloth.gdshader")}
const WEAVES := 13

static var _facts := {}
static var _meshes := {}
static var _pictures := {}
static var _skins := {}
static var _rigs := {}
static var _early := {}	# file: [task, where the task puts what it read]


static func has(name: String) -> bool: return FileAccess.file_exists(FOLDER + name + ".cast.bin")


## What the header of a shape says: its sex, and for a head also tone, iris, grey and the middle of each eye.
static func facts(name: String) -> Dictionary:
	if not _facts.has(name) and has(name): _facts[name] = _opened(name)[1]
	return _facts.get(name, {})


static func rig(sex: String) -> Skeleton3D:
	_rigs = _bones()
	var out := Skeleton3D.new()
	out.name = "Skeleton3D"
	var at: Array = _rigs.at[sex]
	for i in _rigs.names.size():
		out.add_bone(_rigs.names[i])
		var up := int(_rigs.parents[i])
		if up >= 0: out.set_bone_parent(i, up)
		out.set_bone_rest(i, Transform3D(Basis(), _point(at[i]) - (_point(at[up]) if up >= 0 else Vector3.ZERO)))
	out.reset_bone_poses()
	return out


static func hang(on: Skeleton3D, name: String, material: Material) -> MeshInstance3D:
	var shape := mesh(name)
	if not shape: return null
	var out := MeshInstance3D.new()
	out.name = name.to_pascal_case()
	out.mesh = shape
	out.material_override = null
	out.set_surface_override_material(0, material)
	on.add_child(out)
	out.skin = _skins[name]
	out.skeleton = NodePath("..")
	return out


static func mesh(name: String) -> ArrayMesh:
	if not _meshes.has(name):
		var got: Array = _fetched(name + ".cast") if _early.has(name + ".cast") else _read(name)
		if not got[0]: return null
		# Only the main thread allocates renderer handles. The dummy renderer
		# can otherwise assign one mesh id to a prop and an arriving person.
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, got[0], [], got[3], got[4])
		_meshes[name] = out
		_facts[name] = got[1]
		_skins[name] = got[2]
	return _meshes[name]


# The file behind its header, and what the header says.
static func _opened(name: String) -> Array:
	var file := FileAccess.open(FOLDER + name + ".cast.bin", FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii() != "NVC1":
		push_error("Not a shape of the cast: " + name)
		return [null, {}, 0]
	var head := file.get_32()
	var size := file.get_32()
	return [file, JSON.parse_string(file.get_buffer(head).get_string_from_utf8()), size]


# Decode mesh arrays, facts, skin and detail levels beside the game.
static func _read(name: String) -> Array:
	if not has(name): return [null, {}, null]
	var opened := _opened(name)
	var file: FileAccess = opened[0]
	if not file: return [null, {}, null]
	var fact: Dictionary = opened[1]
	var blob := file.get_buffer(file.get_length() - file.get_position()).decompress(opened[2], FileAccess.COMPRESSION_DEFLATE)
	if blob.size() != opened[2]:
		push_error("Broken shape of the cast: " + name)
		return [null, {}, null]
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
	if fact.kind == "outfit":
		# Skinning moves the points before the shader sees them, and a print has to stay where it was sewn.
		var rest := PackedFloat32Array()
		for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]: rest.append_array([p.x, p.y, p.z, 1.0])
		arrays[Mesh.ARRAY_CUSTOM0] = rest
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var coarse := {}
	for k in fact.edges.size(): coarse[float(fact.edges[k])] = part.call("lod%d" % k).to_int32_array()
	var skin := Skin.new()
	var bones := _bones()
	for bone: String in fact.bones: skin.add_named_bind(bone, Transform3D(Basis(), -_point(bones.at[fact.sex][bones.names.find(bone)])))
	return [arrays, fact, skin, coarse, flags]


static func _bones() -> Dictionary:
	if not _rigs and FileAccess.file_exists(FOLDER + "rig.json.bin"): _rigs = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "rig.json.bin"))
	return _rigs


## A material of its own for one person. Pictures are given by name.
static func paint(kind: String, pictures: Dictionary) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = SHADERS[kind]
	out.set_shader_parameter("dots", _chance())
	if not kind.begins_with("hair"): out.set_shader_parameter("weave", _weave())
	for key: String in pictures: out.set_shader_parameter(key, picture(pictures[key]))
	return out


static func picture(name: String) -> Texture2D:
	if not _pictures.has(name): _pictures[name] = ImageTexture.create_from_image(_fetched(name) if _early.has(name) else _small(name))
	return _pictures[name]


## Reads shapes and pictures beside the game, for people who will be needed soon. Whoever is dressed before it is done waits for the rest of it.
static func expect(shapes: Array, pictures: Array) -> void:
	if _bones().is_empty(): return
	for name: String in shapes:
		if not _meshes.has(name) and not _early.has(name + ".cast"): _start(name + ".cast", _read.bind(name))
	for name: String in pictures:
		if not _pictures.has(name) and not _early.has(name): _start(name, _small.bind(name))


static func _start(key: String, work: Callable) -> void:
	var out := [null]
	_early[key] = [WorkerThreadPool.add_task(func(): out[0] = work.call()), out]


static func _fetched(key: String) -> Variant:
	WorkerThreadPool.wait_for_task_completion(_early[key][0])
	var got = _early[key][1][0]
	_early.erase(key)
	return got


# Ready for the graphics card. The picture of a garment says only two things about a point, so it needs half of the memory.
static func _small(name: String) -> Image:
	var image := _image(name)
	if has(name): image.convert(Image.FORMAT_RG8)
	image.generate_mipmaps()
	return image


## Lets go of it all.
static func forget() -> void:
	for name: String in _early: WorkerThreadPool.wait_for_task_completion(_early[name][0])
	_early.clear()
	for kept: Dictionary in [_facts, _meshes, _pictures, _skins, _rigs]: kept.clear()


static func _image(name: String) -> Image:
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(FOLDER + name + ".webp.bin")) != OK:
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
