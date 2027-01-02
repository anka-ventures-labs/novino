extends RefCounted
## Browser / Compatibility renderer budget for building fronts, sports courts, shopfronts, and finish props.
## Active only under `Web.simple()` (`gl_compatibility`); desktop Forward+ is untouched.
## Far-tile merging, far shadows, sparing hysteresis, GPU-merged sign atlas, and court batching are native
## in Atum World `cbe50e90`; this module wires those native knobs and retains only the non-upstream `finish` cuts.

const Surroundings := preload("res://addons/anka_world/surroundings.gd")
const Web := preload("res://web.gd")


## Configure native `fronts` properties before `finish.dress()` on `Web.simple()`.
static func prepare_fronts(fronts: Node3D) -> void:
	if fronts == null or not Web.simple(): return
	var b := Web.walls_budget()
	if b.is_empty(): return
	fronts.apart = bool(b.get("apart", fronts.apart))
	fronts.fitted = bool(b.get("fitted", fronts.fitted))
	fronts.lived = bool(b.get("lived", fronts.lived))
	fronts.sparing = bool(b.get("sparing", fronts.sparing))
	fronts.tall = float(b.get("tall", fronts.tall))
	fronts.far_tile_merge = int(b.get("far_tile_merge", 2))
	fronts.far_body_merge = int(b.get("far_body_merge", 4))
	fronts.far_shadows = bool(b.get("far_shadows", false))
	fronts.move_step = float(b.get("move_step", 4.5))
	fronts.turn_dot = float(b.get("turn_dot", 0.985))
	fronts.cull_spare = float(b.get("cull_spare", 0.30))


## Native `Courts.setup(..., more)` spatial batching & shadow-reach config for `Web.simple()`.
static func courts_budget() -> Dictionary:
	var b := Web.walls_budget()
	if b.is_empty(): return {}
	return {
		"batch_cell": float(b.get("court_prop_cell", 160.0)),
		"surface_cell": float(b.get("court_surface_cell", 240.0)),
		"shadow_cell": float(b.get("court_shadow_cell", 80.0)),
		"surface_reach": float(b.get("court_surface_reach", 520.0)),
		"prop_reach": float(b.get("court_prop_reach", 220.0)),
		"wire_reach": float(b.get("court_wire_reach", 200.0)),
		"net_reach": float(b.get("court_net_reach", 120.0)),
		"shadow_reach": float(b.get("court_shadow_reach", 60.0)),
	}


## Apply post-dress `fronts` reach caps and non-upstream `finish` (`near`, wires, `_glows`, shadows, `bars`) cuts on `Web.simple()`.
static func trim_finish(finish_host: Node3D) -> void:
	if finish_host == null or not Web.simple(): return
	var b := Web.walls_budget()
	if b.is_empty(): return
	var fronts: Node3D = finish_host.fronts
	var finish: Node3D = finish_host.finish
	if fronts == null or finish == null: return
	fronts.near = float(b.get("fronts_near", fronts.near))
	fronts.shade = float(b.get("fronts_shade", fronts.shade))
	finish.near.reach = float(b.get("shop_reach", finish.near.reach))
	finish.near.shade = float(b.get("shop_shade", finish.near.shade))
	var wire_reach := float(b.get("wire_reach", 140.0))
	for child in finish.get_children():
		if child is MeshInstance3D and child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and child.layers == Surroundings.SMALL and is_equal_approx(child.visibility_range_end, 260.0):
			child.visibility_range_end = wire_reach
	_batch_shop_glows(finish, float(b.get("glow_cell", 180.0)))
	_cap_finish_shadows(finish, float(b.get("finish_shadow_reach", 60.0)))
	_cap_near_bars(finish, float(b.get("bars_reach", 75.0)))


# Re-bucket dusk shop-spill glow quads (`finish._glows`: 1,368 tiny 49.5m nodes -> ~80 180m nodes).
static func _batch_shop_glows(finish: Node3D, cell: float) -> void:
	if not ("_glows" in finish) or finish._glows.is_empty(): return
	var old_nodes: Array[MultiMeshInstance3D] = []
	var groups := {}
	var first_mesh: Mesh = null
	var first_mat: Material = null
	var was_vis := false
	for raw in finish._glows:
		if not raw is MultiMeshInstance3D or raw.multimesh == null: continue
		var n: MultiMeshInstance3D = raw
		old_nodes.append(n)
		if first_mesh == null:
			first_mesh = n.multimesh.mesh
			first_mat = n.material_override
			was_vis = n.visible
		var mm := n.multimesh
		for k in mm.instance_count:
			var xf := mm.get_instance_transform(k)
			var key := Vector2i(floori(xf.origin.x / cell), floori(xf.origin.z / cell))
			if not groups.has(key): groups[key] = []
			groups[key].append([xf, mm.get_instance_custom_data(k)])
	if old_nodes.is_empty() or first_mesh == null: return
	var new_nodes: Array = []
	var end_dist := 82.5 + cell * 0.7
	for list: Array in groups.values():
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = first_mesh
		many.instance_count = list.size()
		for k in list.size():
			many.set_instance_transform(k, list[k][0])
			many.set_instance_custom_data(k, list[k][1])
		var node := MultiMeshInstance3D.new()
		node.name = "web shop glows"
		node.multimesh = many
		node.material_override = first_mat
		node.visibility_range_end = end_dist
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = was_vis
		finish.add_child(node)
		new_nodes.append(node)
	finish._glows = new_nodes
	for n in old_nodes: n.queue_free()


# Cap shadow range on `finish` Spread.lay blocks and `finish.grounds` gates.
static func _cap_finish_shadows(finish: Node3D, reach: float) -> void:
	var parents: Array[Node3D] = [finish]
	if finish.grounds and finish.grounds.is_inside_tree(): parents.append(finish.grounds)
	for parent in parents:
		for child in parent.get_children():
			if not child is GeometryInstance3D: continue
			if child.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON: continue
			if child.visibility_range_end <= reach + 25.0: continue
			if child is MultiMeshInstance3D and child.multimesh != null:
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var sh := MultiMeshInstance3D.new()
				sh.name = str(child.name) + " web shade"
				sh.multimesh = child.multimesh
				sh.material_override = child.material_override
				sh.visibility_range_end = reach + minf(child.multimesh.get_aabb().size.length() * 0.5, 90.0)
				sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				parent.add_child(sh)
			elif child is MeshInstance3D and child.mesh != null:
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var sh_m := MeshInstance3D.new()
				sh_m.name = str(child.name) + " web shade"
				sh_m.mesh = child.mesh
				sh_m.transform = child.transform
				sh_m.material_override = child.material_override
				sh_m.visibility_range_end = reach + minf(child.mesh.get_aabb().size.length() * 0.5, 70.0)
				sh_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				parent.add_child(sh_m)


# Cull distant 3D `bars` MultiMeshes (`finish.bars[0]`) beyond where `bars.gdshader` collapses into `bars_far`.
static func _cap_near_bars(finish: Node3D, reach: float) -> void:
	if finish.bars.is_empty() or reach <= 0.0: return
	var near_mat: Material = finish.bars[0]
	var parents: Array[Node3D] = [finish]
	if finish.grounds and finish.grounds.is_inside_tree(): parents.append(finish.grounds)
	for parent in parents:
		for child in parent.get_children():
			if not child is MultiMeshInstance3D or child.multimesh == null: continue
			if child.material_override != near_mat: continue
			if child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
			child.visibility_range_end = minf(child.visibility_range_end, reach + minf(child.multimesh.get_aabb().size.length() * 0.5, 100.0))
