extends Node3D
## The round pier of the last mission, over the Crystal Salt Lagoon. Ocean Park has none: the script asks for one, so this is Novino's own. A boardwalk
## leads out from the beach between two pairs of loungers. People walk on it as on any floor, because its deck is told to the town's footing.
##
##   pier.setup(main)     once, after the town is there

const Mirror := preload("res://addons/anka_world/environment/mirror.gd")
const MIDDLE := Vector3(930.6, 0.2, 118.0)
const R := 8.8
const SHORE := 140.2        # z where the boardwalk meets the sand
const WIDE := 2.4
const PLANK := 0.145
const WOOD := Color("9a7650")

var _lamps: Array[OmniLight3D] = []
var _bulbs: StandardMaterial3D
var _shared := {}


func setup(main) -> void:
	position = MIDDLE
	# A circle out of a few level rectangles: nobody notices the corners behind the rail.
	var floors: Array = main.town.footing.floors
	for row in [[2.2, 8.4], [4.3, 7.5], [6.1, 6.1], [7.4, 4.5], [8.3, 2.6]]:
		floors.append({"y": MIDDLE.y, "min_x": MIDDLE.x - row[1], "max_x": MIDDLE.x + row[1], "min_z": MIDDLE.z - row[0], "max_z": MIDDLE.z + row[0]})
	floors.append({"y": MIDDLE.y, "min_x": MIDDLE.x - WIDE * 0.5 + 0.1, "max_x": MIDDLE.x + WIDE * 0.5 - 0.1, "min_z": MIDDLE.z + 8.0, "max_z": SHORE})
	if DisplayServer.get_name() == "headless": return
	_planks()
	_frame()
	_rail()
	_lights()
	lit(1.0)


## Called by main.light() with the height of the sun.
func lit(sun: float) -> void:
	if not _bulbs: return
	var dark := 1.0 - smoothstep(-0.02, 0.2, sun)
	_bulbs.emission_energy_multiplier = lerpf(0.25, 5.0, dark)
	for lamp in _lamps:
		lamp.light_energy = 1.7 * dark
		lamp.visible = dark > 0.01


func _look(color: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f %.2f" % [color.to_html(), rough, metal]
	if not _shared.has(key):
		var out := StandardMaterial3D.new()
		out.albedo_color = color
		out.roughness = rough
		out.metallic = metal
		_shared[key] = out
	return _shared[key]


func _part(mesh: Mesh, look: Material, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = look
	add_child(out)
	out.position = at
	out.rotation = turn
	return out


func _many(mesh: Mesh, look: Material, rows: Array, tint := false) -> MultiMeshInstance3D:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_colors = tint
	all.mesh = mesh
	all.instance_count = rows.size()
	for i in rows.size():
		all.set_instance_transform(i, rows[i][0])
		if tint: all.set_instance_color(i, rows[i][1])
	var out := MultiMeshInstance3D.new()
	out.multimesh = all
	out.material_override = look
	add_child(out)
	return out


# Every board is one of its own, a little lighter or darker and never quite level with the next.
func _planks() -> void:
	var board := BoxMesh.new()
	board.size = Vector3(1, 0.034, PLANK - 0.009)
	var dice := RandomNumberGenerator.new()
	dice.seed = 18
	var rows := []
	var lay := func(z: float, from: float, to: float) -> void:
		var tint := WOOD.lightened(dice.randf_range(0.0, 0.16)).darkened(dice.randf_range(0.0, 0.24))
		tint.s *= dice.randf_range(0.65, 1.0)
		rows.append([Transform3D(Basis.from_scale(Vector3(to - from, 1, 1)), Vector3((from + to) * 0.5, -0.017 + dice.randf_range(-0.0025, 0.0), z)), tint])
	var z := -R + PLANK * 0.5
	while z < R:
		var half := sqrt(maxf(R * R - z * z, 0.0))
		# Long rows are two or three boards, and the joints lie on the beams below.
		var joints := [-half] + ([-2.4, 2.4] if int(z / PLANK) % 2 else [0.0]).filter(func(x): return absf(x) < half - 0.5) + [half]
		for i in joints.size() - 1: lay.call(z, joints[i] + 0.002, joints[i + 1] - 0.002)
		z += PLANK
	while z < SHORE - MIDDLE.z:
		lay.call(z, -WIDE * 0.5, WIDE * 0.5)
		z += PLANK
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = 0.74
	# Grain along the board: noise pulled long.
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var grain := NoiseTexture2D.new()
	grain.width = 256
	grain.height = 256
	grain.seamless = true
	grain.noise = noise
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.62, 0.6, 0.58), Color.WHITE])
	grain.color_ramp = ramp
	look.albedo_texture = grain
	look.uv1_triplanar = true
	look.uv1_world_triplanar = true
	look.uv1_scale = Vector3(0.35, 3.0, 7.0)
	# From under the water the mirror would see the bottom of the deck that the player stands on.
	_many(board, look, rows, true).layers = Mirror.SELF


func _frame() -> void:
	var beam := BoxMesh.new()
	beam.size = Vector3(1, 0.2, 0.12)
	var dark := _look(Color("5b4430"), 0.85)
	var ring := []
	for i in 48:
		var turn := TAU * (i + 0.5) / 48.0
		ring.append([Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(TAU * R / 48.0 + 0.02, 1, 1)), Vector3(sin(turn), 0, cos(turn)) * (R - 0.03) + Vector3.DOWN * 0.125)])
	for side in [-1.0, 1.0]:
		var long: float = SHORE - MIDDLE.z - R + 0.4
		ring.append([Transform3D(Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3(long, 1, 1)), Vector3(side * (WIDE * 0.5 - 0.02), -0.125, R + long * 0.5 - 0.4))])
	_many(beam, dark, ring).layers = Mirror.SELF
	var pile := CylinderMesh.new()
	pile.top_radius = 0.13
	pile.bottom_radius = 0.15
	pile.height = 2.6
	pile.radial_segments = 14
	var piles := []
	for i in 14:
		var turn := TAU * i / 14.0
		piles.append([Transform3D(Basis(), Vector3(sin(turn), 0, cos(turn)) * (R - 0.45) + Vector3.DOWN * 1.34)])
	for z in [11.5, 15.0, 18.5]: for x in [-0.95, 0.95]: piles.append([Transform3D(Basis(), Vector3(x, -1.34, z))])
	# They go down into the lake, where the eye of the mirror is, and would stand before everything that it shows.
	_many(pile, dark, piles).layers = Mirror.SELF


# Posts and two ropes that hang a little, round the deck and along both sides of the boardwalk.
func _rail() -> void:
	var stands := []
	for i in range(1, 22):
		var turn := TAU * i / 22.0
		stands.append(Vector3(sin(turn), 0, cos(turn)) * (R - 0.16))
	var lines := [stands]
	for side in [-1.0, 1.0]: lines.append(range(0, 6).map(func(i): return Vector3(side * (WIDE * 0.5 - 0.07), 0, 8.95 + i * 2.35)))
	var post := CylinderMesh.new()
	post.top_radius = 0.045
	post.bottom_radius = 0.05
	post.height = 1.04
	post.radial_segments = 12
	var posts := []
	var ropes := []
	for line in lines:
		for at in line: posts.append([Transform3D(Basis(), at + Vector3.UP * 0.52)])
		for i in line.size() - 1:
			for high in [0.94, 0.5]: _hang(ropes, line[i] + Vector3.UP * high, line[i + 1] + Vector3.UP * high, 0.09, 7)
	_many(post, _look(Color("6b5038"), 0.8), posts)
	var rope := CylinderMesh.new()
	rope.top_radius = 0.016
	rope.bottom_radius = 0.016
	rope.height = 1.0
	rope.radial_segments = 8
	rope.rings = 0
	_many(rope, _look(Color("cbb38a"), 0.95), ropes)


func _hang(into: Array, from: Vector3, to: Vector3, sag: float, many: int) -> void:
	var last := from
	for k in range(1, many + 1):
		var t := float(k) / many
		var at := from.lerp(to, t) + Vector3.DOWN * sag * (1.0 - pow(2.0 * t - 1.0, 2))
		var way := at - last
		var side := way.cross(Vector3.UP).normalized()
		into.append([Transform3D(Basis(side, way, side.cross(way).normalized()), (last + at) * 0.5)])
		last = at


func _lights() -> void:
	var tops := []
	for i in 8:
		var turn := TAU * (i + 0.5) / 8.0
		var foot := Vector3(sin(turn), 0, cos(turn)) * (R - 0.16)
		tops.append(foot + Vector3.UP * 3.5)
		var pole := CylinderMesh.new()
		pole.top_radius = 0.035
		pole.bottom_radius = 0.05
		pole.height = 3.6
		_part(pole, _look(Color("6b5038"), 0.8), foot + Vector3.UP * 1.8)
	_bulbs = StandardMaterial3D.new()
	_bulbs.albedo_color = Color("ffe2b0")
	_bulbs.emission_enabled = true
	_bulbs.emission = Color("ffc878")
	var bulbs := []
	var wire := []
	for i in 8:
		var from: Vector3 = tops[i]
		var to: Vector3 = tops[(i + 1) % 8]
		_hang(wire, from, to, 0.55, 14)
		for k in range(1, 14):
			var t := k / 14.0
			bulbs.append([Transform3D(Basis(), from.lerp(to, t) + Vector3.DOWN * (0.55 * (1.0 - pow(2.0 * t - 1.0, 2)) + 0.06))])
		if i % 2: continue
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffc27a")
		lamp.omni_range = 9.5
		lamp.omni_attenuation = 1.1
		add_child(lamp)
		lamp.position = (from + to) * 0.5 * Vector3(0.86, 1, 0.86) + Vector3.DOWN * 0.5
		_lamps.append(lamp)
	var bulb := SphereMesh.new()
	bulb.radius = 0.032
	bulb.height = 0.075
	bulb.radial_segments = 10
	bulb.rings = 6
	_many(bulb, _bulbs, bulbs)
	var thin := CylinderMesh.new()
	thin.top_radius = 0.006
	thin.bottom_radius = 0.006
	thin.height = 1.0
	thin.radial_segments = 5
	thin.rings = 0
	_many(thin, _look(Color("1b1b1d"), 0.7), wire)
