extends Node3D
## Far countryside to the horizon: crops in warped parcels with water ditches and tracks,
## far village clusters (from rules or open-data records), tree lines / hedgerows, and an
## eye-following horizon haze band — all in at most 4 draw calls.
##
##   var country := preload("res://addons/anka_world/landscape/far_country.gd").new()
##   add_child(country)
##   country.setup(rig, config)    # returns stats: draw_calls, houses, trees, villages, build_ms
##   country.follow(camera.global_position)
##   country.set_night(1.0 - rig.day)

const FIELDS_SHADER := preload("fields.gdshader")
const VILLAGES_SHADER := preload("villages.gdshader")
const TREES_SHADER := preload("far_trees.gdshader")
const RIM_SHADER := preload("horizon_rim.gdshader")

## Base elevation of the surrounding plain (metres). Used as fallback when height_fn is omitted
## and as the base of the horizon haze band.
var ground_y := 0.0
## Summary of the most recent setup().
var stats := {}
## When true, retains generated house and tree transforms on CPU for inspection/tests (default false: zero extra RAM).
var retain_poses := false
var house_poses: Array[Transform3D] = []
var tree_poses: Array[Transform3D] = []
## Built child nodes and materials, exposed for binding or inspection.
var fields_node: MeshInstance3D = null
var villages_node: MultiMeshInstance3D = null
var trees_node: MultiMeshInstance3D = null
var rim_node: MeshInstance3D = null
var fields_material: ShaderMaterial = null
var villages_material: ShaderMaterial = null
var trees_material: ShaderMaterial = null
var rim_material: ShaderMaterial = null

var _height_fn: Callable = Callable()
var _excludes: Array[Rect2] = []
var _rig: Node3D = null
var _village_centres: Array = []
## Heights of the plane that is drawn over hills, row by row, and how wide and how finely cut it is.
var _plane := PackedFloat32Array()
var _plane_extent := 0.0
var _plane_cells := 0


## Builds the far countryside under this node and binds all shaders to `rig` (optional).
## `config` keys (all optional):
##   ground_y: float (default 0.0), extent: float (default 40000.0), subdivisions: int (default 40),
##   height_fn: Callable(x: float, z: float) -> float,
##   exclude: Array of Rect2 or [x, z, w, h] where villages and tree lines are omitted,
##   hole: Rect2 or [x, z, w, h] where the fields are not drawn, for the ground that a place draws itself,
##   fields: Dictionary (block, warp, parcel, crops, shares, border_color, track_color, water_color, widths,
##                       town_rect, land, drifts, tones, drift, row_of, finish),
##   villages: Dictionary (enabled, count, density, inner_radius, outer_radius, cluster_radius,
##                         storeys, storey_height, width, depth, wall_tones, roof_tones, roof_split,
##                         side_color, window_grid, seed, centres, records),
##   trees: Dictionary (enabled, along_fields, spacing, village_rim, height, radius, tones, seed, lines, points),
##   rim: Dictionary (enabled, radius).
func setup(rig: Node3D, config := {}) -> Dictionary:
	clear()
	var t0 := Time.get_ticks_usec()
	_rig = rig
	ground_y = float(config.get("ground_y", 0.0))
	_height_fn = config.get("height_fn", Callable()) if config.get("height_fn") is Callable else Callable()
	_excludes.clear()
	for rect_v in config.get("exclude", []):
		if rect_v is Rect2:
			_excludes.append(rect_v)
		elif rect_v is Array and rect_v.size() >= 4:
			_excludes.append(Rect2(float(rect_v[0]), float(rect_v[1]), float(rect_v[2]), float(rect_v[3])))

	var extent := maxf(float(config.get("extent", 40000.0)), 100.0)
	var subdivs := clampi(int(config.get("subdivisions", 40)), 2, 160)
	var draws := 0

	_plane = PackedFloat32Array()

	# 1. Fields plane (1 draw call).
	var fields_cfg: Dictionary = config.get("fields", {})
	if bool(fields_cfg.get("enabled", true)):
		_build_fields(extent, subdivs, fields_cfg)
		if config.has("hole"):
			fields_material.set_shader_parameter("anka_fld_hole", _rect_vec4(config.hole))
		draws += 1

	# 2. Far villages MultiMesh (0 or 1 draw call).
	var village_cfg: Dictionary = config.get("villages", {})
	var house_count := 0
	if bool(village_cfg.get("enabled", true)):
		house_count = _build_villages(village_cfg)
		if villages_node != null:
			draws += 1

	# 3. Tree lines & village groves MultiMesh (0 or 1 draw call).
	var tree_cfg: Dictionary = config.get("trees", {})
	var tree_count := 0
	if bool(tree_cfg.get("enabled", true)):
		tree_count = _build_trees(tree_cfg, fields_cfg)
		if trees_node != null:
			draws += 1

	# 4. Horizon haze rim (0 or 1 draw call).
	var rim_cfg: Dictionary = config.get("rim", {})
	if bool(rim_cfg.get("enabled", true)):
		_build_rim(float(rim_cfg.get("radius", extent * 0.475)))
		draws += 1

	stats = {
		"draw_calls": draws,
		"villages": _village_centres.size(),
		"houses": house_count,
		"trees": tree_count,
		"build_ms": (Time.get_ticks_usec() - t0) * 0.001,
	}
	return stats


## Keeps the horizon haze rim centred on the camera and spanning from ground_y up to eye.y.
func follow(eye: Vector3) -> void:
	if rim_node == null:
		return
	var above := maxf(eye.y - ground_y, 0.1)
	rim_node.position = Vector3(eye.x, ground_y + above * 0.5, eye.z)
	rim_node.scale.y = above


## Sets night window glow on far villages (0 day, 1 night).
func set_night(level: float, glow := 1.4, lit_share := 0.42) -> void:
	if villages_material != null:
		villages_material.set_shader_parameter("anka_vlg_night", clampf(level, 0.0, 1.0))
		villages_material.set_shader_parameter("anka_vlg_glow", glow)
		villages_material.set_shader_parameter("anka_vlg_lit_share", clampf(lit_share, 0.0, 1.0))


## Ground height at world XZ (calls height_fn when supplied, else ground_y).
func sample_height(x: float, z: float) -> float:
	if _height_fn.is_valid():
		return float(_height_fn.call(x, z))
	return ground_y


## Height of the ground that is drawn at world XZ. Over hills that is the plane with its cells of hundreds of metres, not
## the function between their corners, and a house that stood by the function would hang over it or lie under it.
func surface_height(x: float, z: float) -> float:
	var step := _plane_extent / maxf(_plane_cells, 1.0)
	var u := (x + _plane_extent * 0.5) / maxf(step, 0.001)
	var v := (z + _plane_extent * 0.5) / maxf(step, 0.001)
	if _plane.is_empty() or u < 0.0 or v < 0.0 or u > _plane_cells or v > _plane_cells:
		return sample_height(x, z)
	var i := mini(int(u), _plane_cells - 1)
	var j := mini(int(v), _plane_cells - 1)
	u -= i
	v -= j
	var n := _plane_cells + 1
	var b := _plane[j * n + i + 1]
	var c := _plane[(j + 1) * n + i]
	# The two triangles of a cell meet between its corners b and c.
	if u + v <= 1.0:
		var a := _plane[j * n + i]
		return a + (b - a) * u + (c - a) * v
	var d := _plane[(j + 1) * n + i + 1]
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


# A house on a slope: its foot where the ground is lowest under it, its roof as high as on the flat.
func _house_pose(p: Vector2, size: Vector3, yaw: float) -> Transform3D:
	var turn := Basis(Vector3.UP, yaw)
	var y := surface_height(p.x, p.y)
	var foot := y
	if not _plane.is_empty():
		for c: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
			var at := turn * Vector3(c.x * size.x, 0.0, c.y * size.z)
			foot = minf(foot, surface_height(p.x + at.x, p.y + at.z))
	var tall := size.y + y - foot
	return Transform3D(turn.scaled_local(Vector3(size.x, tall, size.z)), Vector3(p.x, foot + tall * 0.5, p.y))


## True if world XZ lies inside any configured exclusion rectangle.
func is_excluded(p: Vector2) -> bool:
	for rect in _excludes:
		if rect.has_point(p):
			return true
	return false


## Removes all generated meshes and clears references.
func clear() -> void:
	for node in [fields_node, villages_node, trees_node, rim_node]:
		if is_instance_valid(node):
			if node.get_parent() == self:
				remove_child(node)
			node.queue_free()
	fields_node = null
	villages_node = null
	trees_node = null
	rim_node = null
	fields_material = null
	villages_material = null
	trees_material = null
	rim_material = null
	_village_centres.clear()
	house_poses.clear()
	tree_poses.clear()
	stats = {}


func _bind(mat: ShaderMaterial) -> void:
	if _rig != null and _rig.has_method("bind"):
		_rig.bind(mat)


func _build_fields(extent: float, subdivs: int, cfg: Dictionary) -> void:
	fields_material = ShaderMaterial.new()
	fields_material.shader = FIELDS_SHADER
	_bind(fields_material)

	if cfg.has("block"):
		fields_material.set_shader_parameter("anka_fld_block", _vec2(cfg.block, Vector2(330.0, 250.0)))
	if cfg.has("warp"):
		fields_material.set_shader_parameter("anka_fld_warp", _vec2(cfg.warp, Vector2(700.0, 260.0)))
	if cfg.has("parcel"):
		fields_material.set_shader_parameter("anka_fld_parcel", _vec4(cfg.parcel, Vector4(11.0, 14.0, 62.0, 30.0)))
	var crops: Array = cfg.get("crops", [])
	if crops.size() >= 4:
		fields_material.set_shader_parameter("anka_fld_crop_a", _vec3_col(crops[0]))
		fields_material.set_shader_parameter("anka_fld_crop_b", _vec3_col(crops[1]))
		fields_material.set_shader_parameter("anka_fld_crop_c", _vec3_col(crops[2]))
		fields_material.set_shader_parameter("anka_fld_crop_d", _vec3_col(crops[3]))
	if cfg.has("shares"):
		fields_material.set_shader_parameter("anka_fld_shares", _vec3(cfg.shares, Vector3(0.16, 0.80, 0.89)))
	if cfg.has("border_color"):
		fields_material.set_shader_parameter("anka_fld_border_col", _vec3_col(cfg.border_color))
	if cfg.has("track_color"):
		fields_material.set_shader_parameter("anka_fld_track_col", _vec3_col(cfg.track_color))
	if cfg.has("water_color"):
		fields_material.set_shader_parameter("anka_fld_water_col", _vec3_col(cfg.water_color))
	if cfg.has("widths"):
		fields_material.set_shader_parameter("anka_fld_widths", _vec3(cfg.widths, Vector3(0.5, 6.0, 3.0)))

	# Optional unloaded town-plan pass-through.
	if cfg.has("finish") and cfg.finish != null and cfg.finish.has_method("tell_lies"):
		cfg.finish.tell_lies(fields_material)
	if cfg.has("town_rect"):
		fields_material.set_shader_parameter("anka_fld_town", _rect_vec4(cfg.town_rect))
	if cfg.has("land") and cfg.land != null:
		fields_material.set_shader_parameter("anka_fld_land", cfg.land)
	if cfg.has("drifts") and cfg.drifts != null:
		fields_material.set_shader_parameter("anka_fld_drifts", cfg.drifts)
	if cfg.has("tones"):
		fields_material.set_shader_parameter("anka_fld_tones", cfg.tones)
	if cfg.has("drift"):
		fields_material.set_shader_parameter("anka_fld_drift", cfg.drift)
	if cfg.has("row_of"):
		fields_material.set_shader_parameter("anka_fld_row_of", cfg.row_of)

	var mesh: Mesh
	if _height_fn.is_valid():
		mesh = _build_displaced_plane(extent, subdivs)
	else:
		var plane := PlaneMesh.new()
		plane.size = Vector2(extent, extent)
		plane.subdivide_width = subdivs
		plane.subdivide_depth = subdivs
		mesh = plane

	fields_node = MeshInstance3D.new()
	fields_node.name = "far_fields"
	fields_node.mesh = mesh
	fields_node.material_override = fields_material
	fields_node.position.y = 0.0 if _height_fn.is_valid() else (ground_y - 0.04)
	fields_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fields_node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(fields_node)


func _build_displaced_plane(extent: float, subdivs: int) -> ArrayMesh:
	var n := subdivs + 1
	var half := extent * 0.5
	var step := extent / float(subdivs)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var indices := PackedInt32Array()
	verts.resize(n * n)
	norms.resize(n * n)
	_plane.resize(n * n)
	_plane_extent = extent
	_plane_cells = subdivs
	for j in n:
		var z := -half + float(j) * step
		for i in n:
			var x := -half + float(i) * step
			_plane[j * n + i] = sample_height(x, z) - 0.04
			verts[j * n + i] = Vector3(x, _plane[j * n + i], z)
	var eps := maxf(step * 0.25, 1.0)
	for j in n:
		var z := -half + float(j) * step
		for i in n:
			var x := -half + float(i) * step
			var hx := (sample_height(x + eps, z) - sample_height(x - eps, z)) / (2.0 * eps)
			var hz := (sample_height(x, z + eps) - sample_height(x, z - eps)) / (2.0 * eps)
			norms[j * n + i] = Vector3(-hx, 1.0, -hz).normalized()
	indices.resize(subdivs * subdivs * 6)
	var w := 0
	for j in subdivs:
		for i in subdivs:
			var a := j * n + i
			var b := a + 1
			var c := a + n
			var d := c + 1
			indices[w] = a; indices[w + 1] = b; indices[w + 2] = c
			indices[w + 3] = b; indices[w + 4] = d; indices[w + 5] = c
			w += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_villages(cfg: Dictionary) -> int:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(cfg.get("seed", 11))

	var wall_tones: Array = cfg.get("wall_tones", [
		Color(0.74, 0.67, 0.49), Color(0.64, 0.61, 0.52), Color(0.77, 0.64, 0.36),
		Color(0.52, 0.58, 0.52), Color(0.67, 0.55, 0.46), Color(0.49, 0.46, 0.41), Color(0.81, 0.77, 0.70),
	])
	var poses: Array[Transform3D] = []
	var colors: Array[Color] = []

	# A. Explicit open-data building records.
	for rec: Dictionary in cfg.get("records", []):
		var p := _vec2(rec.get("at", Vector2.ZERO), Vector2.ZERO)
		if is_excluded(p):
			continue
		var sz := _vec3(rec.get("size", Vector3(6.0, 6.0, 12.0)), Vector3(6.0, 6.0, 12.0))
		var yaw := float(rec.get("yaw", 0.0))
		var wall := _color(rec.get("wall", wall_tones[dice.randi() % wall_tones.size()]))
		var roof_pick := float(rec.get("roof_pick", dice.randf()))
		poses.append(_house_pose(p, sz, yaw))
		colors.append(Color(wall.r, wall.g, wall.b, roof_pick))

	# B. Cluster centres (explicit open-data centres and/or golden-angle rule clusters).
	var clusters := []
	for c_rec: Dictionary in cfg.get("centres", []):
		clusters.append({
			"at": _vec2(c_rec.get("at", Vector2.ZERO), Vector2.ZERO),
			"radius": float(c_rec.get("radius", 160.0)),
			"density": float(c_rec.get("density", cfg.get("density", 0.55))),
			"yaw": float(c_rec.get("yaw", dice.randf() * PI)),
		})
	var count := int(cfg.get("count", 0 if (not clusters.is_empty() or not cfg.get("records", []).is_empty()) else 36))
	var inner_r := float(cfg.get("inner_radius", 1900.0))
	var outer_r := float(cfg.get("outer_radius", 7100.0))
	var rad_range := _vec2(cfg.get("cluster_radius", Vector2(110.0, 260.0)), Vector2(110.0, 260.0))
	var density := float(cfg.get("density", 0.55))
	for i in count:
		var turn := float(i) * 2.39996
		var dist := lerpf(inner_r, outer_r, float(i) / maxf(float(count), 1.0))
		var at := Vector2(cos(turn), sin(turn) * 0.92) * dist + Vector2(dice.randf_range(-300.0, 300.0), dice.randf_range(-300.0, 300.0))
		clusters.append({
			"at": at,
			"radius": dice.randf_range(rad_range.x, rad_range.y),
			"density": density,
			"yaw": dice.randf() * PI,
		})

	var storey_range := _vec2(cfg.get("storeys", Vector2(1.0, 4.0)), Vector2(1.0, 4.0))
	var storey_h := float(cfg.get("storey_height", 3.2))
	var width_range := _vec2(cfg.get("width", Vector2(4.0, 7.0)), Vector2(4.0, 7.0))
	var depth_range := _vec2(cfg.get("depth", Vector2(9.0, 16.0)), Vector2(9.0, 16.0))

	for cl: Dictionary in clusters:
		var c_at: Vector2 = cl.at
		var c_rad: float = cl.radius
		var c_den: float = cl.density
		var c_yaw: float = cl.yaw
		var n_houses := maxi(int(c_rad * c_rad * PI / 260.0 * c_den), 0)
		var kept_in_cluster := 0
		for _k in n_houses:
			var p := Vector2(dice.randfn(0.0, 0.5), dice.randfn(0.0, 0.5)) * c_rad + c_at
			if is_excluded(p):
				continue
			var st := dice.randi_range(int(storey_range.x), int(storey_range.y))
			var tall := storey_h * float(st) + 1.0
			var w := dice.randf_range(width_range.x, width_range.y)
			var d := dice.randf_range(depth_range.x, depth_range.y)
			var yaw := c_yaw + (PI * 0.5 if dice.randf() < 0.5 else 0.0) + dice.randfn(0.0, 0.08)
			var wall := _color(wall_tones[dice.randi() % wall_tones.size()])
			poses.append(_house_pose(p, Vector3(w, tall, d), yaw))
			colors.append(Color(wall.r, wall.g, wall.b, dice.randf()))
			kept_in_cluster += 1
		if kept_in_cluster > 0:
			_village_centres.append({"at": c_at, "radius": c_rad, "houses": kept_in_cluster})

	if poses.is_empty():
		return 0

	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	many.mesh = box
	many.instance_count = poses.size()
	for i in poses.size():
		many.set_instance_transform(i, poses[i])
		many.set_instance_color(i, colors[i])
	if retain_poses:
		house_poses = poses

	villages_material = ShaderMaterial.new()
	villages_material.shader = VILLAGES_SHADER
	_bind(villages_material)
	var roofs: Array = cfg.get("roof_tones", [])
	if roofs.size() >= 3:
		villages_material.set_shader_parameter("anka_vlg_roof_a", _vec3_col(roofs[0]))
		villages_material.set_shader_parameter("anka_vlg_roof_b", _vec3_col(roofs[1]))
		villages_material.set_shader_parameter("anka_vlg_roof_c", _vec3_col(roofs[2]))
	if cfg.has("roof_split"):
		villages_material.set_shader_parameter("anka_vlg_roof_split", _vec2(cfg.roof_split, Vector2(0.45, 0.72)))
	if cfg.has("side_color"):
		villages_material.set_shader_parameter("anka_vlg_side_col", _vec3_col(cfg.side_color))
	if cfg.has("window_grid"):
		villages_material.set_shader_parameter("anka_vlg_window_grid", _vec2(cfg.window_grid, Vector2(2.2, 3.2)))

	villages_node = MultiMeshInstance3D.new()
	villages_node.name = "far_villages"
	villages_node.multimesh = many
	villages_node.material_override = villages_material
	villages_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	villages_node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(villages_node)
	return poses.size()


func _build_trees(cfg: Dictionary, fields_cfg: Dictionary) -> int:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(cfg.get("seed", 29))
	var tones: Array = cfg.get("tones", [
		Color(0.045, 0.090, 0.028), Color(0.058, 0.105, 0.032),
		Color(0.038, 0.072, 0.024), Color(0.075, 0.100, 0.035),
	])
	var h_range := _vec2(cfg.get("height", Vector2(7.0, 14.0)), Vector2(7.0, 14.0))
	var r_range := _vec2(cfg.get("radius", Vector2(3.5, 6.5)), Vector2(3.5, 6.5))
	var spacing := maxf(float(cfg.get("spacing", 18.0)), 4.0)

	var poses: Array[Transform3D] = []
	var colors: Array[Color] = []

	# A. Explicit open-data tree points.
	for pt: Dictionary in cfg.get("points", []):
		var p := _vec2(pt.get("at", Vector2.ZERO), Vector2.ZERO)
		if is_excluded(p):
			continue
		var th := float(pt.get("height", dice.randf_range(h_range.x, h_range.y)))
		var tr := float(pt.get("radius", dice.randf_range(r_range.x, r_range.y)))
		var tone := _color(pt.get("tone", tones[dice.randi() % tones.size()]))
		poses.append(_tree_pose(p, th, tr, dice.randf() * TAU))
		colors.append(tone)

	# B. Explicit open-data tree-line polylines (windbreaks, hedgerows, canal banks).
	for line: Array in cfg.get("lines", []):
		for seg_i in range(line.size() - 1):
			var a := _vec2(line[seg_i], Vector2.ZERO)
			var b := _vec2(line[seg_i + 1], Vector2.ZERO)
			var dist := a.distance_to(b)
			var steps := maxi(int(dist / spacing), 1)
			for s in range(steps + 1):
				var p := a.lerp(b, float(s) / float(steps)) + Vector2(dice.randf_range(-1.5, 1.5), dice.randf_range(-1.5, 1.5))
				if is_excluded(p):
					continue
				var th := dice.randf_range(h_range.x, h_range.y)
				var tr := dice.randf_range(r_range.x, r_range.y)
				var tone := _color(tones[dice.randi() % tones.size()])
				poses.append(_tree_pose(p, th, tr, dice.randf() * TAU))
				colors.append(tone)

	# C. Rule-based groves ringing village edges (classic shelterbelt around rural hamlets).
	if bool(cfg.get("village_rim", true)):
		for cl: Dictionary in _village_centres:
			var c_at: Vector2 = cl.at
			var c_rad: float = cl.radius
			var n_rim := clampi(int(TAU * c_rad / maxf(spacing * 1.4, 10.0)), 6, 64)
			for k in n_rim:
				if dice.randf() < 0.25:
					continue
				var ang := TAU * float(k) / float(n_rim) + dice.randf_range(-0.08, 0.08)
				var rr := c_rad * dice.randf_range(0.72, 1.12)
				var p := c_at + Vector2(cos(ang), sin(ang)) * rr
				if is_excluded(p):
					continue
				var th := dice.randf_range(h_range.x, h_range.y)
				var tr := dice.randf_range(r_range.x, r_range.y)
				var tone := _color(tones[dice.randi() % tones.size()])
				poses.append(_tree_pose(p, th, tr, dice.randf() * TAU))
				colors.append(tone)

	# D. Rule-based hedgerow / ditchside tree lines spaced across field blocks.
	var line_count := int(cfg.get("along_fields", 28))
	var blk := _vec2(fields_cfg.get("block", Vector2(330.0, 250.0)), Vector2(330.0, 250.0))
	var inner_r := float(cfg.get("inner_radius", 1700.0))
	var outer_r := float(cfg.get("outer_radius", 6500.0))
	for i in line_count:
		var ang := float(i) * 2.39996 + 0.7
		var dist := lerpf(inner_r, outer_r, float(i) / maxf(float(line_count), 1.0))
		var start := Vector2(cos(ang), sin(ang)) * dist
		var dir := Vector2(1.0, 0.0) if (i % 2 == 0) else Vector2(0.0, 1.0)
		var run_len := (blk.x if (i % 2 == 0) else blk.y) * dice.randf_range(0.6, 1.1)
		var n_row := maxi(int(run_len / spacing), 2)
		for s in n_row:
			if dice.randf() < 0.15:
				continue
			var p := start + dir * (float(s) * spacing) + Vector2(dice.randf_range(-1.8, 1.8), dice.randf_range(-1.8, 1.8))
			if is_excluded(p):
				continue
			var th := dice.randf_range(h_range.x, h_range.y)
			var tr := dice.randf_range(r_range.x, r_range.y)
			var tone := _color(tones[dice.randi() % tones.size()])
			poses.append(_tree_pose(p, th, tr, dice.randf() * TAU))
			colors.append(tone)

	if poses.is_empty():
		return 0

	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _crown_mesh()
	many.instance_count = poses.size()
	for i in poses.size():
		many.set_instance_transform(i, poses[i])
		many.set_instance_color(i, colors[i])
	if retain_poses:
		tree_poses = poses

	trees_material = ShaderMaterial.new()
	trees_material.shader = TREES_SHADER
	_bind(trees_material)

	trees_node = MultiMeshInstance3D.new()
	trees_node.name = "far_trees"
	trees_node.multimesh = many
	trees_node.material_override = trees_material
	trees_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trees_node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(trees_node)
	return poses.size()


func _tree_pose(p: Vector2, height: float, radius: float, yaw: float) -> Transform3D:
	var y := surface_height(p.x, p.y)
	return Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(radius, height, radius)), Vector3(p.x, y, p.y))


# A round crown that comes down to the ground, as a row of trees looks from half a kilometre: 30 triangles, one metre
# in radius and one high. The shader pulls every tree into a shape of its own.
static func _crown_mesh() -> ArrayMesh:
	var sides := 6
	var rings := [Vector2(0.55, 0.0), Vector2(1.0, 0.36), Vector2(0.76, 0.76)]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var indices := PackedInt32Array()
	for r in rings.size():
		for i in sides:
			# Every second ring is turned by half a side, so no edge runs from foot to top.
			var turn := TAU * (i + 0.5 * (r % 2)) / sides
			var ring: Vector2 = rings[r]
			verts.append(Vector3(cos(turn) * ring.x, ring.y, sin(turn) * ring.x))
			norms.append(Vector3(cos(turn) * ring.x, (ring.y - 0.3) * 1.3, sin(turn) * ring.x).normalized())
	verts.append(Vector3(0.0, 1.0, 0.0))
	norms.append(Vector3.UP)
	for r in rings.size() - 1:
		for i in sides:
			var a := r * sides + i
			var b := r * sides + (i + 1) % sides
			var c := a + sides
			var d := b + sides
			if r % 2 == 0: indices.append_array([a, b, c, b, d, c])
			else: indices.append_array([a, b, d, a, d, c])
	var last := (rings.size() - 1) * sides
	for i in sides: indices.append_array([last + i, last + (i + 1) % sides, rings.size() * sides])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_rim(radius: float) -> void:
	var ring := CylinderMesh.new()
	ring.top_radius = radius
	ring.bottom_radius = radius
	ring.height = 1.0
	ring.radial_segments = 48
	ring.rings = 1
	ring.cap_top = false
	ring.cap_bottom = false
	rim_material = ShaderMaterial.new()
	rim_material.shader = RIM_SHADER
	_bind(rim_material)
	rim_node = MeshInstance3D.new()
	rim_node.name = "horizon_rim"
	rim_node.mesh = ring
	rim_node.material_override = rim_material
	rim_node.position.y = ground_y + 0.5
	rim_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim_node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(rim_node)


static func _vec2(v: Variant, fallback: Vector2) -> Vector2:
	if v is Vector2: return v
	if v is Array and v.size() >= 2: return Vector2(float(v[0]), float(v[1]))
	return fallback


static func _vec3(v: Variant, fallback: Vector3) -> Vector3:
	if v is Vector3: return v
	if v is Array and v.size() >= 3: return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return fallback


static func _vec4(v: Variant, fallback: Vector4) -> Vector4:
	if v is Vector4: return v
	if v is Array and v.size() >= 4: return Vector4(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
	return fallback


static func _rect_vec4(v: Variant) -> Vector4:
	if v is Rect2: return Vector4(v.position.x, v.position.y, v.size.x, v.size.y)
	return _vec4(v, Vector4.ZERO)


static func _color(v: Variant) -> Color:
	if v is Color: return v
	if v is Array and v.size() >= 3: return Color(float(v[0]), float(v[1]), float(v[2]))
	return Color.WHITE


static func _vec3_col(v: Variant) -> Vector3:
	var c := _color(v)
	return Vector3(c.r, c.g, c.b)
