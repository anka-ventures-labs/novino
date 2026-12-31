extends Node3D
## A level mirror: the town drawn a second time from under the water, for the lagoon and the lakes and for wet streets. Only on the full level, only while such a
## surface is before the eye, and at half of the lines. One mirror for one level at a time: that of the nearest water, or of the street when it rains.
##
##   mirror.setup(main, places)     # places: [{"faces": PackedVector3Array, "level": -0.1, "look": ShaderMaterial}, ...], the triangles in the world
##   mirror.street(materials)       # these take the street's mirror while the ground is wet
##   mirror.step(main.wet.amount)   # every drawn frame
##
## A material that uses it has `mirror_picture`, `mirror_on` and `mirror_eye`, see mirror.gdshaderinc. What it draws leaves out layer SELF, so water never mirrors
## itself, and everything too fine to be missed (surroundings.gd, SMALL).

const Surroundings := preload("res://addons/anka_world/surroundings.gd")
const SELF := Surroundings.MIRROR
const REACH := 60.0
## Metres of one square of the plan that says where water lies.
const CELL := 8.0
var _main: Node
var _places: Array = []
## Square: which of `_places` lies there.
var _plan := {}
var _turn := 0
var _stood := Vector3.INF
var _faced := Vector3.ZERO
var _found := {}
var _least := REACH
var _streets: Array = []
var _view := SubViewport.new()
var _eye := Camera3D.new()
var _air: Environment
var _using: Array = []
## False, and nothing is mirrored: to see what it costs.
var on := true
## Share of the picture's own lines.
var fine := 0.5


func setup(main: Node, places: Array) -> void:
	_main = main
	_places = places
	for i in places.size(): _lay(places[i].faces, i)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.use_hdr_2d = true
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_view.mesh_lod_threshold = 8.0
	_view.positional_shadow_atlas_size = 0
	_view.size = Vector2i(64, 64)
	add_child(_view)
	_view.add_child(_eye)
	_eye.cull_mask = 0xFFFFF & ~(SELF | Surroundings.SMALL | Surroundings.INSIDE)
	_air = main.rig.environment.duplicate()
	# Light as it is, not as a picture shows it.
	_air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_air.tonemap_exposure = 1.0
	_air.tonemap_white = 1.0
	_air.adjustment_enabled = false
	for what in ["glow", "ssr", "ssao", "ssil", "volumetric_fog"]: _air.set(what + "_enabled", false)
	_eye.environment = _air
	for row in _places: row.look.set_shader_parameter("mirror_picture", _view.get_texture())


## Roads and pavements that mirror when they are wet. They keep the engine's shader and its numbers, only the film of water on it is ours: see wet_street().
func street(materials: Array) -> void:
	var made := {}
	for mat: ShaderMaterial in materials:
		if mat.shader == null or not mat.shader.resource_path.ends_with("paving/laid.gdshader"): continue
		if not made.has(mat.shader): made[mat.shader] = wet_street(mat.shader)
		if made[mat.shader] == null: return
		mat.shader = made[mat.shader]
		mat.set_shader_parameter("mirror_picture", _view.get_texture())
		_streets.append(mat)


## The engine's paving with a few lines put in, not a copy of it: what changes there changes here. Null, and the street stays as it was, if those places are gone.
static func wet_street(from: Shader) -> Shader:
	var code := from.code
	for pair in [
		["#include \"../", "#include \"res://addons/anka_world/"],
		["#include \"wear.gdshaderinc\"", "#include \"res://addons/anka_world/paving/wear.gdshaderinc\"\n#include \"res://place/mirror.gdshaderinc\""],
		["	float shine = 0.35;", "	float shine = 0.35;\n	vec2 water = vec2(0.0);"],
		["		vec2 water = anka_wet_water(", "		water = anka_wet_water("],
		["	SPECULAR = shine;", """	SPECULAR = shine;
	if (mirror_on > 0.5 && !upright && water.x > 0.01) {
		// A film over the grain draws lights out long, a puddle keeps them whole.
		vec3 way = normalize(CAMERA_POSITION_WORLD - at);
		float still_ = smoothstep(0.1, 0.8, water.y);
		vec3 lies = normalize(vec3(slope.x * 0.06, 1.0, slope.y * 0.06));
		// Another pattern in every frame, where MetalFX gathers them. One that stood still lay on the road as a weave of dots.
		float dice_ = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))) + novino_turn);
		float back = 0.02 + 0.98 * pow(1.0 - clamp(dot(lies, way), 0.0, 1.0), 5.0);
		// The grain that stands out of a film hides half of it from a low eye.
		back = mix(min(back, 0.45) * 0.8, back, still_) * smoothstep(0.05, 0.3, water.x);
		EMISSION = mirror_seen(lies, way, mix(0.13, 0.012, still_), dice_, VIEW_MATRIX, PROJECTION_MATRIX) * back;
		// The mirror has the lamps of vehicles as small as they are. What makes a wet road at night is how far the film draws them out: turf.gd.
		if (cars > 0) EMISSION += novino_cars(normalize(vec3(slope.x * 0.25, 1.0, slope.y * 0.25)), way, at, CAMERA_POSITION_WORLD, mix(0.12, 0.018, still_)) * back * 0.6;
		ALBEDO *= 1.0 - back;
		SPECULAR = shine * 0.25;
		ROUGHNESS = max(ROUGHNESS, 0.3);
	}"""]]:
		if not code.contains(pair[0]):
			push_warning("The engine's paving has changed: wet streets have no mirror.")
			return null
		code = code.replace(pair[0], pair[1])
	var out := Shader.new()
	out.code = code
	return out


func step(wet: float) -> void:
	var seen := _main.camera.get_viewport().get_camera_3d() as Camera3D
	if seen == null: return
	var at := seen.global_position
	# Where the water is changes slowly, so one look in eight pictures will do, unless a scene has cut to another place.
	if _turn % 8 == 0 or at.distance_to(_stood) > 2.0 or _faced.dot(seen.global_basis.z) < 0.97:
		_look(seen, at)
		_stood = at
		_faced = seen.global_basis.z
	_turn += 1
	var best := _found
	var least := _least
	var level := 0.0
	var use: Array = []
	if wet > 0.12 and least > 6.0 and at.y < 25.0:
		use = _streets
	elif best:
		level = best.level
		use = [best.look]
	if not on: use = []
	if use != _using:
		for mat in _using: mat.set_shader_parameter("mirror_on", 0.0)
		for mat in use: mat.set_shader_parameter("mirror_on", 1.0)
		_using = use
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if use else SubViewport.UPDATE_DISABLED
	if use.is_empty(): return
	var port := seen.get_viewport()
	var size := Vector2(port.get_visible_rect().size if port is SubViewport else Vector2((port as Window).size)) * port.scaling_3d_scale * fine
	var whole := Vector2i(size.ceil()).max(Vector2i(16, 16))
	if _view.size != whole: _view.size = whole
	_eye.fov = seen.fov
	_eye.near = seen.near
	_eye.far = minf(seen.far, 2500.0)
	_eye.keep_aspect = seen.keep_aspect
	# Turned over at the level, and then left for right so that it is a camera again and no mirror image of one.
	var b := seen.global_basis
	var over := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	_eye.global_transform = Transform3D(Basis(-over.call(b.x), over.call(b.y), over.call(b.z)), Vector3(at.x, 2.0 * level - at.y, at.z))
	var env: Environment = _main.rig.environment
	for what in ["ambient_light_color", "ambient_light_energy", "ambient_light_sky_contribution", "fog_light_color", "fog_density"]: _air.set(what, env.get(what))


## Which water is nearest among what may be in the picture.
func _look(seen: Camera3D, at: Vector3) -> void:
	_found = {}
	_least = REACH
	var planes := seen.get_frustum()
	var around := ceili(REACH / CELL)
	var here := Vector2i((Vector2(at.x, at.z) / CELL).floor())
	for x in range(-around, around + 1):
		for z in range(-around, around + 1):
			var row: int = _plan.get(here + Vector2i(x, z), -1)
			if row < 0: continue
			var middle := Vector3((here.x + x + 0.5) * CELL, _places[row].level, (here.y + z + 0.5) * CELL)
			var away := maxf(Vector2(middle.x - at.x, middle.z - at.z).length() - CELL * 0.7, 0.0)
			if away >= _least or planes.any(func(plane: Plane): return plane.distance_to(middle) > CELL * 0.75): continue
			_least = away
			_found = _places[row]


# Every square that a triangle touches with a corner or covers with its middle.
func _lay(faces: PackedVector3Array, row: int) -> void:
	for i in range(0, faces.size() - 2, 3):
		var a := Vector2(faces[i].x, faces[i].z) / CELL
		var b := Vector2(faces[i + 1].x, faces[i + 1].z) / CELL
		var c := Vector2(faces[i + 2].x, faces[i + 2].z) / CELL
		for corner in [a, b, c]: _plan[Vector2i(corner.floor())] = row
		var from := Vector2i(a.min(b).min(c).floor())
		var to := Vector2i(a.max(b).max(c).floor())
		if to - from == Vector2i.ZERO: continue
		for x in range(from.x, to.x + 1):
			for z in range(from.y, to.y + 1):
				if Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, z + 0.5), a, b, c): _plan[Vector2i(x, z)] = row
