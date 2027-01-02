extends RefCounted
## Browser / Compatibility renderer cuts for sun shadows, plants, lawns and water.
## Every cut is gated by `Web.outdoor_budget()` (empty on Forward+ desktop, so desktop rendering is untouched).
## When `Web.harness_enabled()` is true (`?harness=1`), rollback handles are retained so each cut can be measured in turns.

const Shapes := preload("res://addons/anka_world/props/shapes.gd")
const Surroundings := preload("res://addons/anka_world/surroundings.gd")
const Tufts := preload("res://addons/anka_world/planting/tufts.gd")
const Web := preload("res://web.gd")

const WATER_PATCH := [
	["\tfor (int i = 0; i < 13; i++) {\n\t\tfloat f = float(i);\n\t\tfloat wave = 1.9 * pow(0.74, f);",
		"\tfor (int i = 0; i < 7; i++) {\n\t\tfloat f = float(i);\n\t\tfloat wave = 1.9 * pow(0.58, f);"],
	["\t\tfloat steep = height * gust * 0.40;", "\t\tfloat steep = height * gust * 0.54;"],
	["\tfor (int w_i = 0; w_i < 5; w_i++) {\n\t\tfloat w_t = (float(w_i) + 0.5) / 5.0 * 2.0 - 1.0;",
		"\tfor (int w_i = 0; w_i < 3; w_i++) {\n\t\tfloat w_t = (float(w_i) + 0.5) / 3.0 * 2.0 - 1.0;"],
	["\t\tif (w_i == 2) w_c = anka_sky(w_r, true);", "\t\tif (w_i == 1) w_c = anka_sky(w_r, true);"],
	["\t\tfloat w_weight = exp(-2.4 * w_t * w_t) * (w_i == 2 ? 1.5 : 1.0);",
		"\t\tfloat w_weight = exp(-2.4 * w_t * w_t) * (w_i == 1 ? 1.5 : 1.0);"],
]

static var _state := {}


## Replace heavy 200 m thatched-hut and slatted-lounger shadow blocks with small-cell low-poly shadow proxies.
static func furniture_shadows(furniture: Node3D, budget: Dictionary) -> void:
	if furniture == null or budget.is_empty(): return
	var hut_reach := float(budget.get("hut_shadow_reach", 55.0))
	var lounger_reach := float(budget.get("lounger_shadow_reach", 35.0))
	var hut_mesh: Mesh = null
	var lounger_mesh: Mesh = null
	for child in furniture.get_children():
		if not child is MultiMeshInstance3D or child.multimesh == null: continue
		if child.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		if child.name == "hut shade": hut_mesh = child.multimesh.mesh
		elif child.name == "lounger shade": lounger_mesh = child.multimesh.mesh
	var old_nodes: Array[MultiMeshInstance3D] = []
	var new_nodes: Array[MultiMeshInstance3D] = []
	var keep := Web.harness_enabled()
	if hut_mesh:
		_replace_shadow_group(furniture, hut_mesh, _hut_shadow_mesh(), 48.0, hut_reach, "hut shade web", old_nodes, new_nodes, keep)
	if lounger_mesh:
		_replace_shadow_group(furniture, lounger_mesh, _lounger_shadow_mesh(), 36.0, lounger_reach, "lounger shade web", old_nodes, new_nodes, keep)
	if keep:
		_state["furniture_shadows"] = {"old": old_nodes, "new": new_nodes}


static func _replace_shadow_group(parent: Node3D, src_mesh: Mesh, proxy_mesh: ArrayMesh, cell: float, reach: float, title: String, old_nodes: Array[MultiMeshInstance3D], new_nodes: Array[MultiMeshInstance3D], keep: bool) -> void:
	var matched: Array[MultiMeshInstance3D] = []
	var look: Material = null
	for child in parent.get_children():
		if not child is MultiMeshInstance3D or child.multimesh == null: continue
		if child.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		if child.multimesh.mesh != src_mesh: continue
		matched.append(child)
		if look == null: look = child.material_override
	if matched.is_empty(): return
	var blocks := {}
	for node in matched:
		var mm := node.multimesh
		for k in mm.instance_count:
			var xf := mm.get_instance_transform(k)
			var key := Vector2i(floori(xf.origin.x / cell), floori(xf.origin.z / cell))
			if not blocks.has(key): blocks[key] = []
			blocks[key].append(xf)
		if keep:
			node.layers = 0
			node.visible = false
			old_nodes.append(node)
		else:
			node.queue_free()
	var end_dist := reach + cell * 0.7
	for key in blocks:
		var list: Array = blocks[key]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = proxy_mesh
		many.instance_count = list.size()
		for k in list.size(): many.set_instance_transform(k, list[k])
		var node := MultiMeshInstance3D.new()
		node.name = title
		node.multimesh = many
		node.material_override = look
		node.visibility_range_end = end_dist
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		parent.add_child(node)
		new_nodes.append(node)


# 14-sided solid cone + post matching data/furniture.json "hut" (radius 1.5, high 3.5, drop 1.5, post 0.1). ~84 tris vs ~900+ for 72-sided 4-tier thatch.
static func _hut_shadow_mesh() -> ArrayMesh:
	var s := Shapes.new()
	s.turned(Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO), PackedVector2Array([
		Vector2(0.10, 0.0), Vector2(0.10, 2.0), Vector2(1.52, 2.0), Vector2(0.0, 3.5)
	]), 14, Color.WHITE)
	var mesh := ArrayMesh.new()
	s.add_to(mesh)
	return mesh


# 2-box solid proxy matching Kit.lounger() seat + angled backrest. 24 tris vs ~450+ for 22 slats.
static func _lounger_shadow_mesh() -> ArrayMesh:
	var s := Shapes.new()
	s.bar(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24, 0.15)), Vector3(0.65, 0.16, 1.85), Color.WHITE, 0.0)
	s.bar(Transform3D(Basis(Vector3.RIGHT, 0.65), Vector3(0.0, 0.53, -0.48)), Vector3(0.65, 0.10, 0.75), Color.WHITE, 0.0)
	var mesh := ArrayMesh.new()
	s.add_to(mesh)
	return mesh


## Collapse grove variants to 1 per species, tighten near/mid/shade radii, and disable distant billboard and ground-cover sun shadows.
static func grove(grove_node: Node3D, budget: Dictionary) -> void:
	if grove_node == null or budget.is_empty(): return
	grove_node._drop_sort()
	var keep := Web.harness_enabled()
	var old_profile: Dictionary = grove_node.profile.duplicate()
	var old_near := float(old_profile.near)
	var old_mid := float(old_profile.mid)
	var old_shade := float(grove_node._shade())
	var new_near := float(budget.get("grove_near", old_near))
	var new_mid := float(budget.get("grove_mid", old_mid))
	var new_shade := float(budget.get("grove_shade", old_shade))
	var one_variant := int(budget.get("grove_variants", 0)) == 1
	var min_shadow_h := float(budget.get("grove_min_shadow_height", 0.0))

	var saved_which := {}
	if one_variant:
		for key in grove_node._cells:
			var cell: Array = grove_node._cells[key]
			var old_w: PackedInt32Array = cell[1]
			if keep: saved_which[key] = old_w.duplicate()
			var collapsed := PackedInt32Array()
			collapsed.resize(old_w.size())
			for i in old_w.size(): collapsed[i] = old_w[i] & ~255
			cell[1] = collapsed

	var low_shades: Array[MultiMeshInstance3D] = []
	for kind: Dictionary in grove_node._kinds.values():
		if min_shadow_h > 0.0 and not kind.variants.is_empty() and float(kind.variants[0].height) < min_shadow_h:
			for sh: MultiMeshInstance3D in kind.shades:
				sh.layers = 0
				low_shades.append(sh)

	var far_shades: Array[MultiMeshInstance3D] = []
	var old_bodies: Array[MultiMeshInstance3D] = []
	var new_bodies: Array[MultiMeshInstance3D] = []
	var body_groups := {}
	var block_m := float(grove_node.profile.block)
	for raw_node in grove_node._far:
		if not raw_node is MultiMeshInstance3D or raw_node.multimesh == null: continue
		var node: MultiMeshInstance3D = raw_node
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			node.layers = 0
			node.visible = false
			far_shades.append(node)
		elif one_variant and not node.multimesh.use_custom_data and node.multimesh.instance_count > 0:
			var p0: Vector3 = node.multimesh.get_instance_transform(0).origin
			var gkey := "%d:%d:%d" % [node.material_override.get_instance_id() if node.material_override else 0, floori(p0.x / block_m), floori(p0.z / block_m)]
			if not body_groups.has(gkey): body_groups[gkey] = []
			body_groups[gkey].append(node)

	for group: Array in body_groups.values():
		if group.size() <= 1: continue
		var first: MultiMeshInstance3D = group[0]
		var merged := MultiMesh.new()
		merged.transform_format = MultiMesh.TRANSFORM_3D
		merged.mesh = first.multimesh.mesh
		var total := 0
		for n: MultiMeshInstance3D in group: total += n.multimesh.instance_count
		merged.instance_count = total
		var idx := 0
		for n: MultiMeshInstance3D in group:
			var mm := n.multimesh
			for k in mm.instance_count:
				merged.set_instance_transform(idx, mm.get_instance_transform(k))
				idx += 1
			if keep:
				n.layers = 0
				n.visible = false
				old_bodies.append(n)
			else:
				grove_node._far.erase(n)
				n.queue_free()
		var combined := MultiMeshInstance3D.new()
		combined.multimesh = merged
		combined.material_override = first.material_override
		combined.visibility_range_end = first.visibility_range_end
		combined.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grove_node.add_child(combined)
		grove_node._far.append(combined)
		new_bodies.append(combined)

	_apply_grove_spans(grove_node, old_near, old_mid, old_shade, new_near, new_mid, new_shade)
	grove_node._sorted = Vector3.INF
	if keep:
		_state["grove"] = {
			"node": grove_node,
			"old_near": old_near, "old_mid": old_mid, "old_shade": old_shade,
			"new_near": new_near, "new_mid": new_mid, "new_shade": new_shade,
			"saved_which": saved_which,
			"low_shades": low_shades,
			"far_shades": far_shades,
			"old_bodies": old_bodies,
			"new_bodies": new_bodies,
			"on": true,
		}


static func _apply_grove_spans(grove_node: Node3D, from_near: float, from_mid: float, from_shade: float, to_near: float, to_mid: float, to_shade: float) -> void:
	grove_node.profile.near = to_near
	grove_node.profile.mid = to_mid
	grove_node.profile.shade = to_shade
	for mat: ShaderMaterial in grove_node.materials():
		var sp = mat.get_shader_parameter("span")
		if not sp is Vector2: continue
		if is_equal_approx(sp.x, 0.0) and is_equal_approx(sp.y, from_near):
			mat.set_shader_parameter("span", Vector2(0.0, to_near))
		elif is_equal_approx(sp.x, from_near) and is_equal_approx(sp.y, from_mid):
			mat.set_shader_parameter("span", Vector2(to_near, to_mid))
		elif is_equal_approx(sp.x, 0.0) and is_equal_approx(sp.y, from_shade):
			mat.set_shader_parameter("span", Vector2(0.0, to_shade))
		elif is_equal_approx(sp.x, from_mid) and sp.y > 1e6:
			mat.set_shader_parameter("span", Vector2(to_mid, sp.y))
		elif is_equal_approx(sp.x, from_shade) and sp.y > 1e6:
			mat.set_shader_parameter("span", Vector2(to_shade, sp.y))


## Trim near lawn blade density/tiles and mid/far tuft rings for WebGL 2.
static func lawn_and_tufts(tufts: Node3D, finish_host: Node3D, budget: Dictionary) -> void:
	if tufts == null or finish_host == null or budget.is_empty(): return
	var finish: Node3D = finish_host.finish
	var lawn: Node3D = finish.lawn
	var keep := Web.harness_enabled()
	var old_radius := float(lawn.material.get_shader_parameter("radius"))
	var old_spacing := float(lawn.material.get_shader_parameter("spacing"))
	var new_radius := float(budget.get("lawn_radius", old_radius))
	var new_spacing := float(budget.get("lawn_spacing", old_spacing))
	var old_tiles: Array[MultiMeshInstance3D] = []
	for t: MultiMeshInstance3D in lawn._tiles: old_tiles.append(t)
	var new_tiles := _build_lawn_tiles(lawn, new_radius, new_spacing, 2)
	for tile in old_tiles:
		if keep:
			tile.layers = 0
			tile.visible = false
		else:
			tile.queue_free()
	lawn._tiles = new_tiles
	lawn.material.set_shader_parameter("radius", new_radius)
	lawn.material.set_shader_parameter("spacing", new_spacing)

	var web_rings: Array = budget.get("tuft_rings", [])
	if not web_rings.is_empty():
		tufts.setup(lawn.material, web_rings)
		if finish.still:
			for look in tufts.looks: finish.still.bind(look)
	if keep:
		_state["lawn"] = {
			"lawn": lawn, "tufts": tufts, "still": finish.still,
			"old_radius": old_radius, "old_spacing": old_spacing,
			"new_radius": new_radius, "new_spacing": new_spacing,
			"old_tiles": old_tiles, "new_tiles": new_tiles,
			"web_rings": web_rings,
			"full_rings": Tufts.DEFAULT_RINGS.map(func(ring): return ring.merged({"tall": ring.tall * 1.4, "blade": ring.blade * 1.4}, true)),
			"on": true,
		}


static func _build_lawn_tiles(lawn: Node3D, radius: float, spacing: float, grid: int) -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	if lawn._tiles.is_empty(): return out
	var card_mesh: Mesh = lawn._tiles[0].multimesh.mesh
	var n := ceili(radius / spacing)
	var part := ceili(n * 2 / float(grid))
	for tile in grid * grid:
		var spots: Array[Vector2i] = []
		for i in part:
			for j in part:
				var c := Vector2i(tile % grid * part + i - n, tile / grid * part + j - n)
				if Vector2(c).length() <= n: spots.append(c)
		if spots.is_empty(): continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = card_mesh
		many.instance_count = spots.size()
		for k in spots.size(): many.set_instance_transform(k, Transform3D(Basis(), Vector3(spots[k].x, 0.0, spots[k].y)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.layers = Surroundings.SMALL
		node.material_override = lawn.material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var low := Vector2(tile % grid * part - n, tile / grid * part - n) * spacing
		node.custom_aabb = AABB(Vector3(low.x - 0.3, 0.0, low.y - 0.3), Vector3(part * spacing + 0.6, 0.4, part * spacing + 0.6))
		node.set_meta("low", low)
		lawn.add_child(node)
		out.append(node)
	return out


## Reduce lagoon/lake water shader ripple octaves (13 -> 7) and open-air sky reflection rays (5 -> 3) in the simple renderer.
static func water(lakes: Node3D, budget: Dictionary) -> void:
	if lakes == null or budget.is_empty() or lakes._water_shader == null: return
	var patched := Web.patch_shader(lakes._water_shader.code, WATER_PATCH)
	if patched.is_empty():
		push_warning("The engine has changed: water ripples and rays could not be trimmed.")
		return
	if Web.harness_enabled():
		var orig: Shader = lakes._water_shader
		var trimmed := Shader.new()
		trimmed.code = patched
		for key: String in lakes._kinds:
			if lakes.materials.has(key): lakes.materials[key].shader = trimmed
		_state["water"] = {"lakes": lakes, "orig": orig, "trimmed": trimmed, "on": true}
	else:
		lakes._water_shader.code = patched


## Toggle one cut ON or OFF when running under `?harness=1` so each cut can be measured in turns against the state before it.
static func toggle(main: Node, name: String, enabled: bool) -> String:
	if not Web.harness_enabled(): return "no_harness"
	var budget := Web.outdoor_budget()
	if budget.is_empty(): return "not_simple"
	match name:
		"shadows":
			var rig = main.rig
			if enabled:
				rig.sun.directional_shadow_max_distance = float(budget.shadow_distance)
				rig.sun.directional_shadow_split_1 = float(budget.shadow_split)
				RenderingServer.directional_shadow_atlas_set_size(int(budget.shadow_atlas), true)
			else:
				rig.sun.directional_shadow_max_distance = 260.0
				rig.sun.directional_shadow_split_1 = 0.146
				RenderingServer.directional_shadow_atlas_set_size(4096, true)
			if _state.has("furniture_shadows"):
				var fs: Dictionary = _state["furniture_shadows"]
				for n: MultiMeshInstance3D in fs.old:
					n.layers = 0 if enabled else 1
					n.visible = not enabled
				for n: MultiMeshInstance3D in fs.new:
					n.layers = 1 if enabled else 0
					n.visible = enabled
			return "ok"
		"grove":
			if not _state.has("grove"): return "no_grove"
			var g: Dictionary = _state["grove"]
			if bool(g.on) == enabled: return "ok"
			var grove_node: Node3D = g.node
			grove_node._drop_sort()
			if enabled:
				for key in g.saved_which:
					var old_w: PackedInt32Array = g.saved_which[key]
					var collapsed := PackedInt32Array()
					collapsed.resize(old_w.size())
					for i in old_w.size(): collapsed[i] = old_w[i] & ~255
					grove_node._cells[key][1] = collapsed
				_apply_grove_spans(grove_node, g.old_near, g.old_mid, g.old_shade, g.new_near, g.new_mid, g.new_shade)
			else:
				for key in g.saved_which:
					grove_node._cells[key][1] = (g.saved_which[key] as PackedInt32Array).duplicate()
				_apply_grove_spans(grove_node, g.new_near, g.new_mid, g.new_shade, g.old_near, g.old_mid, g.old_shade)
			for sh: MultiMeshInstance3D in g.low_shades: sh.layers = 0 if enabled else 1
			for fs: MultiMeshInstance3D in g.far_shades:
				fs.layers = 0 if enabled else 1
				fs.visible = not enabled
			for ob: MultiMeshInstance3D in g.old_bodies:
				ob.layers = 0 if enabled else 1
				ob.visible = not enabled
			for nb: MultiMeshInstance3D in g.new_bodies:
				nb.layers = 1 if enabled else 0
				nb.visible = enabled
			grove_node._sorted = Vector3.INF
			var cam := main.get_viewport().get_camera_3d()
			if cam: grove_node.update(cam.global_position)
			g.on = enabled
			return "ok"
		"lawn":
			if not _state.has("lawn"): return "no_lawn"
			var l: Dictionary = _state["lawn"]
			if bool(l.on) == enabled: return "ok"
			var lawn_node: Node3D = l.lawn
			var tufts_node: Node3D = l.tufts
			for t: MultiMeshInstance3D in l.old_tiles:
				t.layers = 0 if enabled else Surroundings.SMALL
				t.visible = not enabled
			for t: MultiMeshInstance3D in l.new_tiles:
				t.layers = Surroundings.SMALL if enabled else 0
				t.visible = enabled
			lawn_node._tiles = l.new_tiles if enabled else l.old_tiles
			lawn_node.material.set_shader_parameter("radius", l.new_radius if enabled else l.old_radius)
			lawn_node.material.set_shader_parameter("spacing", l.new_spacing if enabled else l.old_spacing)
			tufts_node.setup(lawn_node.material, l.web_rings if enabled else l.full_rings)
			if l.still:
				for look in tufts_node.looks: l.still.bind(look)
			var lamplit = lawn_node.material.get_shader_parameter("lamplit")
			if lamplit != null: tufts_node.set_lamplit(float(lamplit))
			var cam := main.get_viewport().get_camera_3d()
			if cam:
				lawn_node.update(cam.global_position)
				tufts_node.update(cam.global_position)
			l.on = enabled
			return "ok"
		"water":
			if not _state.has("water"): return "no_water"
			var w: Dictionary = _state["water"]
			if bool(w.on) == enabled: return "ok"
			var lakes_node: Node3D = w.lakes
			var sh: Shader = w.trimmed if enabled else w.orig
			for key: String in lakes_node._kinds:
				if lakes_node.materials.has(key): lakes_node.materials[key].shader = sh
			w.on = enabled
			return "ok"
		_:
			return "unknown"
