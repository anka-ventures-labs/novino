extends Node3D
## The lakes of Ocean Park, stripes at its crossings and the flat land around it, out of data/surfaces.json and data/ground/ (tools/green.py). The level
## ground itself is laid by place/finish.gd.

const Paving := preload("res://addons/anka_world/paving/paving.gd")
const Lagoon := preload("res://addons/anka_world/lagoon/lagoon.gd")
const Relief := preload("res://addons/anka_world/shore/sand_relief.gd")
const Mirror := preload("mirror.gd")
const Skyline := preload("skyline.gd")
const Beams := preload("beams.gd")
const Spray := preload("spray.gd")
const Surroundings := preload("res://addons/anka_world/surroundings.gd")
const Web := preload("res://web.gd")
const SCANS := "res://assets/scans"
const DATA := "res://data/ground/"
const FINISH := "res://data/finish/"
## The mean colour of its houses and crowns of trees, linear, and what lamps and windows add to it at night. By eye beside the mirror of the full level.
const TOWN := Vector3(0.34, 0.33, 0.30)
## Of the street lamps, as in data/furniture.json.
const LAMP_TONE := "ffd9a8"
const WINDOWS := Vector3(0.085, 0.06, 0.04)
var paving: Paving
var lakes := Lagoon.new()
var surfaces: Dictionary
var relief := Relief.new()
var beach := ShaderMaterial.new()
var _lawn := Image.new()
var _bounds: Rect2
## On the full level only: what the lagoon, the lakes and wet streets give back.
var mirror: Mirror
## The town's outline for water that has no mirror.
var skyline := Skyline.new()
var beams := Beams.new()
## What wheels throw up in the wet. Not on the cheap level.
var spray: Spray
## How far the street lamps are up.
var lamps := 0.0
var _rim := MeshInstance3D.new()
var _main


static func colour(v: Array) -> Color:
	return Color(v[0], v[1], v[2])


func setup(main) -> void:
	_main = main
	surfaces = JSON.parse_string(FileAccess.get_file_as_string("res://data/surfaces.json"))
	var finish: Node3D = main.parts.finish.finish
	if finish.book.is_empty(): return
	paving = finish.paving
	# The town's own water lies flat and level with the streets. The lakes below take its place.
	main.town.without.append("water")
	laid()
	floors()
	add_child(lakes)
	lakes.open(DATA + "shores.glb.bin", surfaces.water, SCANS)
	sand(finish)
	waters(finish)
	add_child(beams)
	beams.setup(main, paving.materials())
	if not finish.cheap:
		spray = Spray.new()
		add_child(spray)
		beams.spray = spray.look
	around(main, finish)


## Level sand as people leave it, in place of the flat finish: its own mesh in each square of the town.
func sand(finish: Node3D) -> void:
	add_child(relief)
	relief.setup(Relief.scanned("res://assets/sand/beach", PackedVector2Array([Vector2.ZERO, Vector2.RIGHT]), 1024 if finish.cheap else 2048))
	beach.shader = preload("sand.gdshader")
	beach.set_shader_parameter("low", Paving.linear(surfaces.rows.sand.low))
	beach.set_shader_parameter("high", Paving.linear(surfaces.rows.sand.high))
	var tones: Dictionary = finish.how.ground.rows.grass
	var at: Array = JSON.parse_string(FileAccess.get_file_as_string(DATA + "plants.json")).town.near
	_bounds = Rect2(at[0], at[1], at[2], at[3])
	_lawn.load_webp_from_buffer(FileAccess.get_file_as_bytes(DATA + "lawn.bin"))
	beach.set_shader_parameter("lawn", ImageTexture.create_from_image(_lawn))
	_lawn.convert(Image.FORMAT_R8)
	beach.set_shader_parameter("lawn_town", Vector4(at[0], at[1], at[2], at[3]))
	beach.set_shader_parameter("grass_low", Paving.linear(tones.low))
	beach.set_shader_parameter("grass_high", Paving.linear(tones.high))
	relief.bind(beach)
	if relief.settling(): RenderingServer.frame_post_draw.connect(_settle)
	finish.still.bind(beach)
	# A lawn that runs out into the sand is the same lawn.
	if not finish.cheap: _main.parts.finish.turf.feet([beach])
	_main.town.together.marks.erase("sand")
	_main.town.materials["sand"] = beach


## All the street finishes share a collider. Read the same map the turf uses,
## whose red channel is the distance inside the grass in centimetres.
func on_grass(at: Vector3) -> bool:
	var p := Vector2(at.x, at.z)
	if not _bounds.has_point(p): return false
	var uv := (p - _bounds.position) / _bounds.size
	return _lawn.get_pixelv(Vector2i(uv * Vector2(_lawn.get_size()))).r8 >= 25


## Water and shore of this place in place of the engine's: place/water.gdshader and place/shore.gdshader read the same numbers and some more.
func waters(finish: Node3D) -> void:
	skyline.open("res://data/town/buildings.json")
	for key: String in surfaces.water:
		lakes.materials[key].shader = preload("water.gdshader")
		lakes.materials[key].set_shader_parameter("skyline", skyline.picture)
		lakes.materials[key].set_shader_parameter("lamps", skyline.lamps)
		_main.rig.bind(lakes.materials[key])
		var shore: ShaderMaterial = lakes.materials[key + " shore"]
		shore.shader = preload("shore.gdshader")
		if surfaces.water[key].shore.scan != "sand": continue
		shore.set_shader_parameter("beach", 1.0)
		shore.set_shader_parameter("beach_low", Paving.linear(surfaces.rows.sand.low))
		shore.set_shader_parameter("beach_high", Paving.linear(surfaces.rows.sand.high))
		relief.bind(shore)
	if finish.cheap or finish.middle:
		for mat in paving.materials():
			mat.set_shader_parameter("film", 1.0)
			mat.set_shader_parameter("street_lamps", skyline.over_streets)
		return
	_main.rig.moon.shadow_enabled = true
	# The mirror does without the moon and so without a second round of its shadows: its camera leaves this layer out.
	_main.rig.moon.layers = Surroundings.SMALL
	var places := []
	for node: MeshInstance3D in lakes.find_children("*", "MeshInstance3D", true, false):
		node.layers = Mirror.SELF
		for i in node.mesh.get_surface_count():
			var look: Material = node.mesh.surface_get_material(i)
			for key: String in surfaces.water:
				if look == lakes.materials[key]: places.append({"faces": node.global_transform * _faces(node.mesh, i), "level": float(surfaces.water[key].level), "look": look})
	mirror = Mirror.new()
	add_child(mirror)
	mirror.setup(_main, places)
	mirror.street(paving.materials())


# The triangles of one surface.
static func _faces(mesh: Mesh, surface: int) -> PackedVector3Array:
	var data := mesh.surface_get_arrays(surface)
	var corners: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	if data[Mesh.ARRAY_INDEX] == null: return corners
	var out := PackedVector3Array()
	for i: int in data[Mesh.ARRAY_INDEX]: out.append(corners[i])
	return out


# Its squares are drawn once by the graphics card and then read back. Only a picture that was really drawn counts, whoever asked for it: a window, a
# capture or somebody's browser.
func _settle() -> void:
	relief.update()
	if not relief.settling(): RenderingServer.frame_post_draw.disconnect(_settle)


func lit(_sun: float) -> void:
	# As furniture.gd turns them on.
	lamps = smoothstep(0.03, -0.06, _sun)
	var rig = _main.rig
	beach.set_shader_parameter("sun", rig.sun_direction)
	var by_moon: bool = rig.moon.visible
	var shines: Vector3 = rig.sun_light() if not by_moon else Vector3(rig.moon.light_color.r, rig.moon.light_color.g, rig.moon.light_color.b) * rig.moon.light_energy
	# What the walls of the town send back: half of the sky's light and what the street throws up, the sun where it reaches them, and by night their windows.
	var sky: Vector3 = rig.sky_light() * rig.balance
	var walls: Vector3 = TOWN * (sky * 0.62 + rig.sun_light() * 0.08) + WINDOWS * (1.0 - rig.day)
	var in_sun: Vector3 = TOWN * rig.sun_light() * 0.55 * sqrt(maxf(1.0 - rig.sun_direction.y * rig.sun_direction.y, 0.0))
	for key: String in surfaces.water:
		if not lakes.materials.has(key): continue
		lakes.materials[key].set_shader_parameter("shines_from", rig.sun_direction if not by_moon else (rig.profile.moon_direction as Vector3).normalized())
		lakes.materials[key].set_shader_parameter("shines", shines)
		lakes.materials[key].set_shader_parameter("day", rig.day * (1.0 - rig.cover))
		rig.tell_air(lakes.materials[key])
		lakes.materials[key].set_shader_parameter("town", walls)
		lakes.materials[key].set_shader_parameter("town_in_sun", in_sun)
		lakes.materials[key].set_shader_parameter("night", 1.0 - rig.day)
		lakes.materials[key + " shore"].set_shader_parameter("sun", rig.sun_direction)
	if mirror == null and paving:
		var tone: Color = Color(LAMP_TONE).srgb_to_linear() * lamps
		for mat in paving.materials(): mat.set_shader_parameter("street_tone", Vector3(tone.r, tone.g, tone.b))
	# The wind drops in the evening, and the lakes draw the towers out into long lights.
	var calm: float = lerpf(1.0, surfaces.evening.wind, smoothstep(0.0, -0.12, _sun))
	for key in surfaces.water: if lakes.materials.has(key): lakes.materials[key].set_shader_parameter("wind", surfaces.water[key].wind * calm)


## Stripes at the crossings that the map names, as pieces laid a centimetre over the road.
func laid() -> void:
	var plan = JSON.parse_string(FileAccess.get_file_as_string(DATA + "crossings.json"))
	if not plan is Dictionary: return
	var how: Dictionary = surfaces.zebra
	var step: float = how.stripe + how.gap
	var stripes := []
	for row in plan.rows:
		var many := floori((row[3] - 0.5) / step)
		var pose := Transform3D(Basis(Vector3.UP, row[2]), Vector3(row[0], 0.012, row[1]))
		for k in many: stripes.append([pose * Transform3D(Basis(), Vector3(0, 0, (k - (many - 1) * 0.5) * step)), how.depth, how.stripe])
	pieces(stripes, "zebra")


func pieces(rows: Array, finish: String) -> void:
	var blocks := {}
	for row in rows:
		var key := Vector2i(floori(row[0].origin.x / 300.0), floori(row[0].origin.z / 300.0))
		if not blocks.has(key): blocks[key] = PackedVector3Array()
		var c := []
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: c.append(row[0] * Vector3(q[0] * row[1] * 0.5, 0, q[1] * row[2] * 0.5))
		blocks[key].append_array([c[0], c[1], c[2], c[0], c[2], c[3]])
	var tone: Dictionary = surfaces.paint[finish]
	var look := paving.material("road", colour(tone.tone), tone.left)
	for corners in blocks.values():
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = corners
		var up := PackedVector3Array()
		up.resize(corners.size())
		up.fill(Vector3.UP)
		data[Mesh.ARRAY_NORMAL] = up
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 700.0
		add_child(node)


## Concrete under the big car parks. The map has no ground under a house, and theirs is open to the street all round.
func floors() -> void:
	if not "concrete" in paving.names: return
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/town/buildings.json")):
		if row.use != "parking" or row.top < 10.0: continue
		var ring := PackedVector2Array()
		for edge: Array in row.fronts:
			for p in [Vector2(edge[0], edge[1]), Vector2(edge[2], edge[3])]:
				if ring.is_empty() or ring[-1].distance_to(p) > 0.05: ring.append(p)
		if ring.size() > 1 and ring[0].distance_to(ring[-1]) < 0.05: ring.remove_at(ring.size() - 1)
		var order := Geometry2D.triangulate_polygon(ring)
		if order.is_empty(): continue
		var corners := PackedVector3Array()
		var normals := PackedVector3Array()
		for i in range(0, order.size(), 3):
			var t := [ring[order[i]], ring[order[i + 1]], ring[order[i + 2]]]
			# Faces are seen from above, whichever way the map went round the house.
			if (t[1] - t[0]).cross(t[2] - t[0]) < 0.0: t.reverse()
			for p: Vector2 in t:
				corners.append(Vector3(p.x, 0.02, p.y))
				normals.append(Vector3.UP)
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = corners
		data[Mesh.ARRAY_NORMAL] = normals
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		var node := MeshInstance3D.new()
		node.name = "floor " + str(row.id).get_file()
		node.mesh = mesh
		node.material_override = paving.material("concrete")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 500.0
		add_child(node)


## The town's plan for where its sections are not loaded, and the fields and villages of the delta beyond the map.
func around(main, finish: Node3D) -> void:
	var look := ShaderMaterial.new()
	look.shader = preload("delta.gdshader")
	# Where water and roads are is the engine's to say, which sort of plain ground is our own map's.
	finish.tell_lies(look)
	var land := Image.new()
	land.load_webp_from_buffer(FileAccess.get_file_as_bytes(DATA + "land.bin"))
	land.convert(Image.FORMAT_R8)
	look.set_shader_parameter("land", ImageTexture.create_from_image(land))
	if finish.drifting(): look.set_shader_parameter("drifts", finish.drifting().drifts)
	var town: Array = finish.book.maps.town
	look.set_shader_parameter("town", Vector4(town[0], town[1], town[2], town[3]))
	var tones := PackedVector3Array()
	var rows: Dictionary = finish.how.ground.rows
	for name in rows: tones.append((Paving.linear(rows[name].low) + Paving.linear(rows[name].high)) * 0.5)
	while tones.size() < 16: tones.append(Vector3.ONE * 0.2)
	var drift := PackedVector4Array()
	for name in rows: drift.append(Paving.drift_of(rows[name]))
	drift.resize(16)
	look.set_shader_parameter("drift", drift)
	look.set_shader_parameter("tones", tones)
	# Which row stands for a finish of the town's plan: nothing, road, pavement, path, kerb, plain ground, grass, wood, sand, water, house.
	var row_of := PackedInt32Array()
	for name in ["grass", "road", "pavement", "path", "kerb", "yard", "grass", "leaves", "sand", "grass", "concrete"]: row_of.append(rows.keys().find(name))
	look.set_shader_parameter("row_of", row_of)
	var plane := PlaneMesh.new()
	plane.size = Vector2(40000, 40000)
	plane.subdivide_width = 40
	plane.subdivide_depth = 40
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = look
	node.position.y = -0.04
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# From the air the fields must reach the horizon, or a bare band shows under it.
	main.camera.far = 20000.0
	# The last strip between those fields and eye level, twenty kilometres away and all haze.
	var ring := CylinderMesh.new()
	ring.top_radius = 19000.0
	ring.bottom_radius = 19000.0
	ring.height = 1.0
	ring.cap_top = false
	ring.cap_bottom = false
	var haze := ShaderMaterial.new()
	haze.shader = preload("rim.gdshader")
	main.rig.bind(haze)
	main.rig.bind(look)
	_rim.mesh = ring
	_rim.material_override = haze
	_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rim)
	villages()


func step(_dt: float, eye: Vector3) -> void:
	beach.set_shader_parameter("wet", _main.wet.amount)
	if mirror: mirror.step(_main.wet.amount)
	# Without the mirror, what is mirrored on the screen pays for finer lines (main.lines). Only a wet street shows the difference.
	else: _main.rig.environment.ssr_enabled = not Web.simple() and _main.wet.amount > 0.01
	skyline.streets = mirror == null and _main.wet.amount > 0.01
	skyline.step(eye, _dt <= 0.0)
	_shaded()
	beams.step(eye, lamps)
	if spray: _splash(_dt, eye)
	_rim.position = Vector3(eye.x, eye.y * 0.5, eye.z)
	_rim.scale.y = maxf(eye.y, 0.1)


## The player's own car or scooter splashes as all others do.
func _splash(dt: float, eye: Vector3) -> void:
	var movers := beams.near
	var ride = _main.ride
	if ride and ride.seated and ride.driver and _main.wet.amount > 0.05:
		var at: Transform3D = ride.driver.pose
		movers = [[at.origin.distance_to(eye), at, {"kind": ride.driver.kind, "v": ride.driver.speed()}]] + movers
	var rig = _main.rig
	spray.step(dt, eye, movers, _main.wet.amount, (rig.sky_light() * 0.75 + rig.sun_light() * 0.25) * rig.balance)


## The picture that paint and glass of vehicles mirror is taken without shadows, for these are dear. In a street that lies in shade every wall in it was lit by the
## sun, and in the morning wheels and windows there looked like copper. So where houses hide the sun, that picture is taken without it.
func _shaded() -> void:
	var probe: ReflectionProbe = _main.parts.finish.finish.mirror
	if probe == null: return
	var layer: int = 1 if skyline.open_to(_main.rig.sun_direction) else Surroundings.LAYER
	if _main.rig.sun.layers == layer: return
	_main.rig.sun.layers = layer
	# Another light, so a new picture.
	probe._light = -1.0


func fill(eye: Vector3) -> void: step(0.0, eye)


func _exit_tree() -> void: skyline.close()


## Low houses with their trees, as villages of the delta lie: every kilometre or so, 200 to 500 m across. Invented, but for the way they lie.
func villages() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var row: Dictionary = surfaces.villages
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	many.mesh = box
	var poses: Array[Transform3D] = []
	var half := Vector2(1660, 1300)
	for i in int(row.count):
		var turn := i * 2.39996
		var far: float = 1900.0 + 5200.0 * float(i) / float(row.count)
		var at: Vector2 = Vector2(cos(turn), sin(turn) * 0.92) * far + Vector2(dice.randf_range(-300, 300), dice.randf_range(-300, 300))
		var size := dice.randf_range(110, 260)
		var lie := dice.randf() * PI
		for k in int(size * size * PI / 260.0 * row.houses):
			var p: Vector2 = Vector2(dice.randfn(0, 0.5), dice.randfn(0, 0.5)) * size + at
			if absf(p.x) < half.x and absf(p.y) < half.y: continue
			var tall := 3.2 * dice.randi_range(1, 4) + 1.0
			poses.append(Transform3D(Basis(Vector3.UP, lie + (PI / 2 if dice.randf() < 0.5 else 0.0) + dice.randfn(0, 0.08)).scaled_local(Vector3(dice.randf_range(4, 7), tall, dice.randf_range(9, 16))), Vector3(p.x, tall * 0.5, p.y)))
	many.instance_count = poses.size()
	for i in poses.size():
		many.set_instance_transform(i, poses[i])
		var tone: Array = row.tones[dice.randi() % row.tones.size()]
		many.set_instance_color(i, colour(tone))
	var look := ShaderMaterial.new()
	look.shader = preload("village.gdshader")
	_main.rig.bind(look)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
