extends Node3D
## Everything that the town can draw is drawn once unseen, while the title stands. The first picture with a new kind of thing in it has to wait until the graphics card has a program for it, and a
## first night in a street needed some thirty of them: the whole street once more, because in the dark a picture is made in fewer passes than by day. The engine prepares most of these programs by
## itself when a mesh gets its material, but not those.
##
## Of each shader and each layout of corners, one triangle without any size stands before a camera of its own, 128 points wide, in a world of its own, for as many pictures as there are ways of
## drawing (WAYS). Nobody sees it. In the world of the town that camera and its sun went through everything that stands there once more, and each picture of a fight took twice as long while the
## materials of its people had their turn. Whatever comes into the town later, such as the figures of strangers, takes its turn as soon as it is there.
## Tests: tests/look_first.gd, and `--cold` there for the game without this.

const Taught := preload("taught.gd")
const Web := preload("res://web.gd")
## With light thrown from the screen (Environment.ssil_enabled) as by day, or without as in a dry night. That one switch was 22 programs in one street. Mirrors out of the screen, shade in corners
## and the moon were none: `--flip` in tests/look_first.gd. Each of them twice, for a thing that has moved is drawn in yet another way.
const WAYS := [false, false, true, true]
## How many kinds take their turn together: one more each time, and one again as soon as a picture took longer than this many seconds and than so many times the quickest picture of that turn. A busy
## machine has slow pictures without any of them, and used to get one kind at a time for it: 41 of 102 still waited when the title was left. In the game at most three.
const SLOW := 0.06
const MUCH := 1.6
const MOST := 8
const PLAYED := 3
## What the title does not have in its picture, but every street has as soon as one is in it: the glass of near cells, all strips of front, people who sit and the two kinds of hair of the first passer-by. [what wears it, layout of its corners]
const LATER := [["_clear", 0x80000e047], ["_panes", 0x80000e047], ["_shell", 0x800000017], ["_blind", 0x800000017],
	[preload("res://addons/anka_world/people/seated.gdshader"), 0x82000001f], [preload("people/hair.gdshader"), 0x80000003f], [preload("people/hair_far.gdshader"), 0x80000003f]]
## Corners of the trail behind a blow: a place and a colour.
const TRAIL := 0x800000009
## Skinning and the order of the corners make no other program.
const SAME := Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS | Mesh.ARRAY_FORMAT_INDEX | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE
## False, and nothing is prepared: to see what it is good for.
var on := true
var _main: Node
var _new: Array = []           # instance ids of whatever has come into the tree
var _known := {}
var _due: Array = []           # [material, mesh, shadow], or [a label]
var _shown: Array[GeometryInstance3D] = []
var _way := 0
var _many := 1
var _late := 0.0
var _least := INF
## Keep the opening shot still through the first four passes.
var opening := false
var _finishing := false
var _view: SubViewport
## With MetalFX, the same things once more without motion in their picture, see _open().
var _still: SubViewport
var _air := Environment.new()


func setup(main: Node) -> void:
	_main = main
	process_mode = PROCESS_MODE_ALWAYS
	set_process(false)
	if main.sandbox == null or DisplayServer.get_name() == "headless" or Web.simple(): return
	opening = true
	for node in get_tree().root.find_children("*", "GeometryInstance3D", true, false): _new.append(node.get_instance_id())
	get_tree().node_added.connect(_came)
	for row in LATER:
		var look: ShaderMaterial
		if row[0] is Shader:
			look = ShaderMaterial.new()
			look.shader = row[0]
		elif main.parts.has("finish"): look = main.parts.finish.finish.fronts.get(row[0])
		if look and look.shader: _add_kind(look, row[1], Mesh.PRIMITIVE_TRIANGLES, null, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)

	# As soon as the pier is dressed, give the renderer the first group along with the town. Wait for it to draw once before moving those triangles.
	_begin.call_deferred()


func _begin() -> void:
	if not on: return
	# Neither light of a fight is in the tree at the title. Each used to stop a different picture.
	var flash := ShaderMaterial.new()
	flash.shader = Taught.flash()
	_add(flash, QuadMesh.new(), 0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	if Taught.trail(): _add_kind(Taught.trail(), TRAIL, Mesh.PRIMITIVE_TRIANGLES, null, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_process(0.0)
	await RenderingServer.frame_post_draw
	set_process(true)


func _came(node: Node) -> void: if node is GeometryInstance3D and not node.has_meta("early"): _new.append(node.get_instance_id())


## At the first cut, take whatever the title did not get to, including the surfaces that came in with the street.
func finish() -> void:
	_finishing = true
	var until := Time.get_ticks_msec() + 1500
	while on and (opening or _new or _due or _way) and Time.get_ticks_msec() < until:
		await RenderingServer.frame_post_draw
	_finishing = false


func _process(dt: float) -> void:
	if not on: return
	_late = maxf(_late, dt)
	_least = minf(_least, dt)
	var together := opening or _finishing
	_look(_new.size() if together else 400)
	if _way > 0:
		_turn()
		return
	for one in _shown: one.queue_free()
	_shown.clear()
	if _due.is_empty():
		# Not freed: what comes later needs it again. A view that is not drawn costs nothing.
		for view in [_view, _still]: if view: view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if _view == null: _open()
	for view in [_view, _still]: if view: view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_many = 1 if _late > maxf(SLOW, _least * MUCH) else mini(_many + 1, PLAYED if _main.sandbox.started else MOST)
	_late = 0.0
	_least = INF
	for i in (_due.size() if together else mini(_many, _due.size())):
		var pair: Array = _due.pop_front()
		var one: GeometryInstance3D = pair[0] if pair.size() == 1 else MeshInstance3D.new()
		if one is MeshInstance3D:
			one.mesh = pair[1]
			one.material_override = pair[0]
			one.cast_shadow = pair[2]
		one.custom_aabb = AABB(-Vector3.ONE * 0.2, Vector3.ONE * 0.4)
		one.position = Vector3(0.1 * (i % MOST), 0, 0)
		one.set_meta("early", true)
		_view.add_child(one)
		_shown.append(one)
	_turn()


# The next way of drawing.
func _turn() -> void:
	_air.ssil_enabled = WAYS[_way]
	if _way % 2: for one in _shown: one.position.y += 0.01
	_way = (_way + 1) % WAYS.size()
	if _way == 0: opening = false


## What is new in the town, a few hundred things in a picture.
func _look(limit := 400) -> void:
	if _new.is_empty(): return
	var some := _new.slice(0, limit)
	_new = _new.slice(limit)
	for id in some:
		var node := instance_from_id(id) as GeometryInstance3D
		if node == null or not is_instance_valid(node) or node.is_queued_for_deletion(): continue
		if node is Label3D:
			_add_words(node)
			continue
		var mesh: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh if node is MultiMeshInstance3D and node.multimesh else null
		if mesh == null: continue
		for i in mesh.get_surface_count():
			var worn: Material = node.material_override
			if worn == null and node is MeshInstance3D: worn = node.get_surface_override_material(i)
			if worn == null: worn = mesh.surface_get_material(i)
			while worn:
				_add(worn, mesh, i, node.cast_shadow)
				worn = worn.next_pass
			if node.material_overlay: _add(node.material_overlay, mesh, i, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


# Writing makes its material by itself, of these words. One letter of it takes a turn as it is.
func _add_words(label: Label3D) -> void:
	var kind := ["words", label.shaded, label.double_sided, label.no_depth_test, label.fixed_size, label.billboard, label.alpha_cut, label.alpha_antialiasing_mode, label.texture_filter, label.outline_size > 0]
	if _known.has(kind): return
	_known[kind] = label.cast_shadow
	var one := Label3D.new()
	for what in ["font", "font_size", "outline_size", "shaded", "double_sided", "no_depth_test", "fixed_size", "billboard", "alpha_cut", "alpha_scissor_threshold", "alpha_antialiasing_mode", "texture_filter", "cast_shadow"]: one.set(what, label.get(what))
	one.text = "a"
	one.pixel_size = 0.3 / maxf(label.font_size, 1.0)
	_due.append([one])


func _exit_tree() -> void:
	for pair: Array in _due: if pair.size() == 1: pair[0].free()
	_due.clear()


func _add(look: Material, mesh: Mesh, i: int, shade: int) -> void:
	var layout: int = mesh.surface_get_format(i) & ~SAME if mesh is ArrayMesh else -1
	var drawn: int = mesh.surface_get_primitive_type(i) if mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
	_add_kind(look, layout, drawn, null if mesh is ArrayMesh else mesh, shade)


func _add_kind(look: Material, layout: int, drawn: int, mesh: Mesh, shade: int) -> void:
	# A thing that throws a shadow is ready for one that throws none.
	var throws := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if shade == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if shade == GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var kind := [_program(look), layout, drawn]
	if _known.get(kind, -1) == throws or _known.get(kind, -1) == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and throws == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: return
	_known[kind] = throws
	_due.append([look, mesh if mesh else _dot(layout, drawn), throws])


# Two materials that differ only in numbers share a program.
static func _program(look: Material) -> Variant:
	# Fights and driving markers make fresh shaders. Remember the program without keeping each copy alive.
	if look is ShaderMaterial:
		var shader: Shader = look.shader
		if not shader: return null
		return shader.resource_path if shader.resource_path else shader.code
	if look is BaseMaterial3D: return [look.transparency, look.cull_mode, look.shading_mode, look.depth_draw_mode, look.no_depth_test, look.blend_mode, look.billboard_mode, look.vertex_color_use_as_albedo,
		look.emission_enabled, look.normal_enabled, look.ao_enabled, look.clearcoat_enabled, look.rim_enabled, look.backlight_enabled, look.detail_enabled, look.uv1_triplanar, look.specular_mode, look.diffuse_mode,
		look.texture_filter, look.proximity_fade_enabled, look.distance_fade_mode, look.alpha_antialiasing_mode, look.orm_texture != null, look.heightmap_enabled, look.anisotropy_enabled, look.subsurf_scatter_enabled]
	return look


# One corner three times, with everything that corners of this layout have.
static func _dot(layout: int, drawn: int) -> ArrayMesh:
	var many: int = {Mesh.PRIMITIVE_POINTS: 1, Mesh.PRIMITIVE_LINES: 2, Mesh.PRIMITIVE_LINE_STRIP: 2}.get(drawn, 3)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	data[Mesh.ARRAY_VERTEX].resize(many)
	if layout & Mesh.ARRAY_FORMAT_NORMAL:
		data[Mesh.ARRAY_NORMAL] = PackedVector3Array()
		data[Mesh.ARRAY_NORMAL].resize(many)
		data[Mesh.ARRAY_NORMAL].fill(Vector3.UP)
	if layout & Mesh.ARRAY_FORMAT_TANGENT:
		data[Mesh.ARRAY_TANGENT] = PackedFloat32Array()
		for i in many: data[Mesh.ARRAY_TANGENT].append_array([1.0, 0.0, 0.0, 1.0])
	if layout & Mesh.ARRAY_FORMAT_COLOR:
		data[Mesh.ARRAY_COLOR] = PackedColorArray()
		data[Mesh.ARRAY_COLOR].resize(many)
	for pair in [[Mesh.ARRAY_FORMAT_TEX_UV, Mesh.ARRAY_TEX_UV], [Mesh.ARRAY_FORMAT_TEX_UV2, Mesh.ARRAY_TEX_UV2]]:
		if not layout & pair[0]: continue
		data[pair[1]] = PackedVector2Array()
		data[pair[1]].resize(many)
	for k in 4:
		if not layout & (Mesh.ARRAY_FORMAT_CUSTOM0 << k): continue
		var form := (layout >> (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS)) & Mesh.ARRAY_FORMAT_CUSTOM_MASK
		# Bytes or floats, and how many of them.
		var wide: int = {Mesh.ARRAY_CUSTOM_RGBA8_UNORM: 4, Mesh.ARRAY_CUSTOM_RGBA8_SNORM: 4, Mesh.ARRAY_CUSTOM_RG_HALF: 4, Mesh.ARRAY_CUSTOM_RGBA_HALF: 8}.get(form, form - Mesh.ARRAY_CUSTOM_R_FLOAT + 1)
		data[Mesh.ARRAY_CUSTOM0 + k] = PackedFloat32Array() if form >= Mesh.ARRAY_CUSTOM_R_FLOAT else PackedByteArray()
		data[Mesh.ARRAY_CUSTOM0 + k].resize(wide * many)
	var mesh := ArrayMesh.new()
	var customs := 0
	for k in 4: customs |= Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	mesh.add_surface_from_arrays(drawn, data, [], {}, layout & (customs | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	return mesh


# A camera whose pictures are made as those of the window are, only smaller.
func _open() -> void:
	_air.background_mode = Environment.BG_COLOR
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_view = _eye()
	_view.own_world_3d = true
	# MetalFX would build a machine of its own for this view, and the title stood still for three seconds. What moves is drawn for it as the engine's own gathering (TAA) draws everything, and what
	# stands still as in a picture that gathers nothing: two programs for each material. Without the second view the first dry street had to make eight or nine of them while it was drawn.
	if _view.scaling_3d_mode == Viewport.SCALING_3D_MODE_METALFX_TEMPORAL:
		_still = _eye()
		for view in [_view, _still]: view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		_view.use_taa = true
		_still.use_taa = false
	add_child(_view)
	# The sun of the town, which throws shadows in two steps.
	var sun := DirectionalLight3D.new()
	for what in ["shadow_enabled", "directional_shadow_mode", "directional_shadow_blend_splits", "light_angular_distance", "shadow_blur", "sky_mode"]: sun.set(what, _main.rig.sun.get(what))
	sun.directional_shadow_max_distance = 4.0
	_view.add_child(sun)
	# A lamp with a shadow: porch.gd has one.
	var lamp := SpotLight3D.new()
	lamp.shadow_enabled = true
	lamp.spot_range = 4.0
	_view.add_child(lamp)
	lamp.position = Vector3(0, 0, 2)
	if _still == null: return
	_still.world_3d = _view.find_world_3d()
	add_child(_still)


func _eye() -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(128, 128)
	for what in ["msaa_3d", "screen_space_aa", "use_taa", "use_debanding", "scaling_3d_mode", "scaling_3d_scale", "use_hdr_2d"]: view.set(what, get_window().get(what))
	view.positional_shadow_atlas_size = 256
	var eye := Camera3D.new()
	eye.near = 0.05
	# The shadow of the sun is drawn only as far as this eye sees.
	eye.far = 4.0
	eye.environment = _air
	view.add_child(eye)
	eye.position = Vector3(0, 0, 2)
	return view
