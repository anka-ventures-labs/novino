extends Node3D
## Street furniture of Ocean Park: lamps, signs, stops, courts, benches and the rest, set by tools/furniture.py in the styles of data/furniture.json.

const Spread := preload("res://addons/anka_world/roadside/spread.gd")
const Kit := preload("res://addons/anka_world/roadside/kit.gd")
const Bench := preload("res://addons/anka_world/props/bench.gd")
const Grounds := preload("res://addons/anka_world/roadside/grounds.gd")
const Grove := preload("res://addons/anka_world/planting/grove.gd")
const Courts := preload("res://addons/anka_world/roadside/courts.gd")
const Lamps := preload("res://addons/anka_world/roadside/lamps.gd")
const Foot := preload("res://addons/anka_world/lighting/foot.gd")
const Surroundings := preload("res://addons/anka_world/surroundings.gd")
const DATA := "res://data/ground/"
## What takes the sky from the ground at its foot and is round enough, or thin enough, to pass for a post.
const UPRIGHT := ["lamp", "lamp_double", "lamp_low", "lamp_alley", "lamp_scroll", "lamp_park", "post", "signal", "bollard", "cable_pole", "bin", "planter", "hut", "parasol"]
## And what stands square on it, or on several feet.
const STANDS := ["bench", "booth", "cabin", "gate", "shelter", "charger", "scooter_box", "lounger", "stakes"]
## Metres to which things throw a shadow.
const SHADE := 70.0
## What is left in the wet of the light that a far lamp throws on the road: the film darkens the stones by that much (turf.gd, `film`), and what it mirrors turf.gd draws itself.
const WET_POOL := 0.12
var book: Dictionary
var ware := ShaderMaterial.new()
var plates := ShaderMaterial.new()
var lamps := Lamps.new()
var foot := Foot.new()
var _signals: Array = []
var _clock := 0.0
var _main: Node
var _halo := ShaderMaterial.new()
var _halos: Array[Node3D] = []
var heads := PackedVector3Array()
## Lamp heads by blocks of 50 m, to count those near the eye.
var _near := {}
var _stood := Vector3.INF


func setup(main) -> void:
	_main = main
	book = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture.json"))
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA + "set.json"))
	var more: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lamps.json"))
	# Lamps for lanes that the plan of the town leaves dark.
	var added := []
	for kind: String in ["lamp_low", "lamp_alley"]:
		plan.set[kind] = plan.set.get(kind, []) + more[kind]
		for row in more[kind]: added.append([row[0], row[2], 0.09])
	# And for places where the story needs to see somebody at night (named.gd).
	var ours: Dictionary = preload("named.gd").lamps()
	for kind: String in ours:
		plan.set[kind] = plan.set.get(kind, []) + ours[kind]
		for row in ours[kind]: added.append([row[0], row[2], 0.09])
	main.town.footing.furnish([], added)
	ware.shader = preload("ware.gdshader")
	plates.shader = preload("res://addons/anka_world/roadside/plate.gdshader")
	plates.set_shader_parameter("map", Grove.picture(DATA + "signs.bin"))
	for kind in plan.set:
		var poses: Array[Transform3D] = []
		for row in plan.set[kind]: poses.append(pose(row))
		var mesh := make(kind)
		if mesh: spread(mesh, poses, ware, book.seen.get(kind, 250.0), kind)
		if mesh and kind in UPRIGHT: foot.plant(Foot.upright_as(mesh), poses)
		if mesh and kind in STANDS:
			for one in Foot.feet_of(mesh): foot.plant(one[0], poses.map(func(p): return p * one[1]))
		var style: Dictionary = book.styles.get(kind, {})
		if style.get("mesh", false):
			var wire := ShaderMaterial.new()
			wire.shader = preload("res://addons/anka_world/roadside/mesh_fence.gdshader")
			wire.set_shader_parameter("tone", Color(style.tone))
			spread(Kit.pane(style.long, style.high - 0.1, 0.08), poses, wire, book.seen.get(kind, 250.0), kind + " mesh", false)
	for row in plan.get("roofs", []):
		var one: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, row.turn), Vector3(row.at[0], 0, row.at[1]))]
		spread(Kit.open_roof(book.styles.get("open_roof", {}).merged(row, true)), one, ware, 900.0, "open roof")
	signs(plan)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.65, 0.66, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var back: Array[Transform3D] = []
	for row in plan.set.get("shelter", []): back.append(pose(row) * Transform3D(Basis(), Vector3(-0.1, 0, -0.6)))
	spread(Kit.pane(3.0, 1.75, 0.35), back, glass, 200.0, "shelter glass", false)
	var courts := Courts.new()
	add_child(courts)
	courts.setup(plan.courts, ware, book.get("courts", {}))
	add_child(lamps)
	add_child(foot)
	var lit_ := []
	for kind in ["lamp", "lamp_double", "lamp_low", "lamp_scroll", "lamp_park", "lamp_alley"]:
		var style: Dictionary = book.styles[kind]
		for row in plan.set.get(kind, []):
			for arm in int(style.get("arms", 1)): lit_.append([pose(row) * Kit.lamp_at(style, arm), style.height])
	# `halo` in data/furniture.json is for halos() below. The engine has such a glow of its own since its third round, and a number there would draw both.
	lamps.setup(lit_, book.get("night", {}).merged({"halo": 0.0}, true))
	lamps._look.shader = pool()
	halos(lit_, book.night)
	if main.parts.has("finish") and "before" in main.parts.finish.fronts: main.parts.finish.fronts.before.plant(main.parts.finish.finish.grove)
	if main.parts.has("ground") and main.parts.has("finish"): main.parts.ground.skyline.hang(heads, "res://data/finish/lies.bin", main.parts.finish.finish.book.maps.town)
	var walls: Array = main.parts.finish.fronts.materials() if main.parts.has("finish") else []
	var leaves: Array = main.parts.finish.finish.grove.materials() if main.parts.has("finish") else []
	lamps.reach([ware] + walls + leaves + ([main.parts.ground.beach] + ([main.parts.ground.spray.look] if main.parts.ground.spray else []) if main.parts.has("ground") else []))
	_signals = plan.set.get("signal", [])
	signal_lights()
	cables(plan)
	for run in plan.get("rails", []):
		var posts := MeshInstance3D.new()
		posts.name = "shore rail"
		posts.mesh = Kit.rope_rail(run, book.styles[run.style])
		posts.material_override = ware
		posts.visibility_range_end = book.seen[run.style]
		add_child(posts)


static func pose(row: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, row[3]), Vector3(row[0], row[1], row[2]))


func make(kind: String) -> ArrayMesh:
	if kind == "bench": return bench()
	var style: Dictionary = book.styles.get(kind, {})
	if not style.has("make"):
		push_error("No style for " + kind)
		return null
	if has_method("_" + style.make): return call("_" + style.make, style)
	if style.make == "stakes": return Grounds.stakes(style)
	if style.make == "post": return Kit.post(2.75, 0.038, style.get("banded", false))
	return Kit.new().call(style.make, style)


## One metre of a high kerb of cast stone, bevelled towards the road (+Z or -Z, it is the same on both sides).
func _kerb_high(style: Dictionary) -> ArrayMesh:
	var s := Kit.Shapes.new()
	s.bar(Transform3D(Basis(), Vector3(0, style.high * 0.5 - 0.03, 0)), Vector3(1.0, style.high + 0.06, style.wide), Kit.tone(style.tone, 0.9), 0.02)
	return Kit._done(s)


func bench() -> ArrayMesh:
	var style: Dictionary = book.styles.get("bench", {})
	var mesh := Bench.build(style)
	for i in mesh.get_surface_count(): mesh.surface_set_material(i, ware)
	return mesh


## One picture for each block of the town, so that what is far or behind costs nothing.
func spread(mesh: ArrayMesh, poses: Array[Transform3D], look: Material, seen: float, title: String, shade := true, custom := PackedColorArray()) -> void:
	var cast_to: float = SHADE if mesh.get_aabb().size.y < 15.0 else seen
	Spread.lay(self, mesh, poses, look, seen, shade, custom, title, cast_to)


func signs(plan: Dictionary) -> void:
	var poses: Array[Transform3D] = []
	var cells := PackedColorArray()
	for row in plan.signs:
		poses.append(Transform3D(Basis(Vector3.UP, row[4]).scaled_local(Vector3(row[5], row[6], 1.0)), Vector3(row[1], row[2], row[3])))
		var c: Array = plan.cells[int(row[0])]
		cells.append(Color(c[0], c[1], c[2], c[3]))
	var screen: int = plan.names.find("charger")
	for row in plan.set.get("charger", []):
		var c: Array = plan.cells[screen]
		poses.append(pose(row) * Transform3D(Basis.from_scale(Vector3(0.34, 0.68, 1)), Vector3(0, 1.45, 0.256)))
		cells.append(Color(c[0], c[1], c[2], c[3]))
	spread(Kit.pane(1.0, 1.0, -0.5, true), poses, plates, 260.0, "signs", false, cells)


## The lamps of the traffic lights: red, amber, green, in time with nobody yet.
func signal_lights() -> void:
	var poses: Array[Transform3D] = []
	var tones := PackedColorArray()
	for i in _signals.size():
		for at in Kit.signal_lamps():
			for k in 3:
				poses.append(pose(_signals[i]) * Transform3D(Basis(Vector3.RIGHT, PI / 2), at + Vector3(0, 0.32 - 0.32 * k, 0.1)))
				tones.append(Color(k, absf(cos(_signals[i][3])) > 0.7, 0, 0))
	if poses.is_empty(): return
	var disc := CylinderMesh.new()
	disc.top_radius = 0.12
	disc.bottom_radius = 0.12
	disc.height = 0.02
	disc.radial_segments = 14
	disc.rings = 1
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, disc.get_mesh_arrays())
	var look := ShaderMaterial.new()
	look.shader = preload("res://addons/anka_world/roadside/signal.gdshader")
	spread(mesh, poses, look, 400.0, "signal lights", false, tones)


## The engine's pool of a far lamp. Near the eye, where a real light does its work, a pool gives nothing, but its sheet of 43 m was laid over the street all the same, one for each lamp. Now it
## is not drawn there.
static func pool() -> Shader:
	var shader: Shader = preload("res://addons/anka_world/roadside/pool.gdshader")
	var line := "MODEL_MATRIX[3].xyz, eye)); }"
	if not shader.code.contains(line):
		push_warning("The engine's pools of light have another text now: those near the eye are drawn for nothing.")
		return shader
	var ours := Shader.new()
	ours.code = shader.code.replace(line, "MODEL_MATRIX[3].xyz, eye)); if (share <= 0.0) VERTEX = vec3(0.0); }")
	return ours


## A glow in the damp air round each lamp, one draw for each 250 m of town.
func halos(rows: Array, how: Dictionary) -> void:
	_halo.shader = preload("halo.gdshader")
	_halo.set_shader_parameter("tone", Color(how.tone))
	for row in rows:
		heads.append(row[0])
		var block := Vector2i((Vector2(row[0].x, row[0].z) / 50.0).floor())
		if not _near.has(block): _near[block] = PackedVector3Array()
		_near[block].append(row[0])
	var blocks := {}
	for row in rows:
		var key := Vector2i((Vector2(row[0].x, row[0].z) / 250.0).floor())
		if not blocks.has(key): blocks[key] = []
		blocks[key].append(row[0])
	for key in blocks:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = QuadMesh.new()
		many.instance_count = blocks[key].size()
		for i in blocks[key].size(): many.set_instance_transform(i, Transform3D(Basis(), blocks[key][i]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = _halo
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 8.0
		node.visibility_range_end = 900.0
		node.layers = Surroundings.SMALL
		add_child(node)
		_halos.append(node)


func cables(plan: Dictionary) -> void:
	var spans := []
	for s in plan.cables:
		for off in [-0.5, 0.0, 0.5]:
			var a := Vector3(s[0], 8.35, s[1])
			var b := Vector3(s[2], 8.35, s[3])
			var side: Vector3 = (b - a).cross(Vector3.UP).normalized() * off
			spans.append([a + side, b + side])
	if spans.is_empty(): return
	var node := MeshInstance3D.new()
	node.mesh = Kit.cables(spans)
	node.material_override = ware
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func lit(sun: float) -> void:
	# Lamps come on a little after sunset.
	var night := smoothstep(0.03, -0.06, sun)
	ware.set_shader_parameter("lit", 6.0 * night)
	ware.set_shader_parameter("wet", _main.wet.amount)
	plates.set_shader_parameter("glow", 0.04 * night)
	lamps.night = night
	# The engine paints the pools of far lamps over the ground and knows no rain: where a wet road darkens and mirrors, they were almost white (WET_POOL).
	lamps._look.set_shader_parameter("night", night * float(book.night.pool) * lerpf(1.0, WET_POOL, smoothstep(0.0, 0.6, _main.wet.amount)))
	# A wet street draws the lamps itself (turf.gd).
	for light in lamps._lights: light.light_specular = lerpf(0.6, 0.3, _main.wet.amount)
	_halo.set_shader_parameter("night", night * float(book.night.halo))
	_halo.set_shader_parameter("damp", 1.0 + 1.4 * _main.rain)
	for node in _halos: node.visible = night > 0.02
	opened()


## Where few lamps stand near, the camera opens, as a telephone does on a dark beach. Slowly, but at once when a scene cuts to another place.
func opened() -> void:
	var eye: Vector3 = _main.camera.get_viewport().get_camera_3d().global_position
	var here := Vector2i((Vector2(eye.x, eye.z) / 50.0).floor())
	var light := 0.0
	for x in range(-1, 2):
		for z in range(-1, 2):
			for head in _near.get(here + Vector2i(x, z), PackedVector3Array()): light += smoothstep(50.0, 15.0, head.distance_to(eye))
	var to := lerpf(float(book.night.dark_stop), 1.0, clampf(light / 6.0, 0.0, 1.0))
	_main.rig.opens = to if eye.distance_to(_stood) > 30.0 else move_toward(_main.rig.opens, to, 0.04)
	_stood = eye


func step(_dt: float, eye: Vector3) -> void:
	lamps.update(eye)
	foot.follow(eye)


func fill(eye: Vector3) -> void:
	lamps.update(eye)
	foot.follow(eye)
