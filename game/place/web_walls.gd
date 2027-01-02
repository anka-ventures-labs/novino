extends RefCounted
## Browser / Compatibility renderer budget for building fronts, far tiles, shopfronts, shop-sign atlas, and sports courts.
## Active only under `Web.simple()` (`gl_compatibility`); desktop Forward+ is untouched.
## When `Web.harness_enabled()` is true (`?harness=1`), rollback handles and live toggles are retained for alternating in-turns measurement.

const Boards := preload("res://addons/anka_world/fronts/boards.gd")
const Courts := preload("res://addons/anka_world/roadside/courts.gd")
const Surroundings := preload("res://addons/anka_world/surroundings.gd")
const Web := preload("res://web.gd")

const SIGN_SCALE := 0.625     # 1024x128 -> 640x80 (preserves exact 8:1 board aspect; 90 rows = 7200 px <= 8192)
const SIGN_STRIP_ROWS := 30   # 90 signs in 3 GPU-merged strips = 3 glReadPixels behind #wait instead of 90 during walking
const SIGN_MERGE_CODE := """shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D looks : filter_nearest;
uniform sampler2D shines : filter_nearest;
void fragment() {
	COLOR = vec4(texture(looks, UV).rgb, texture(shines, UV).r);
}
"""

static var _state := {}
static var _query_cache: Dictionary = {}
static var _query_read := false


static func _query_param(key: String) -> String:
	if not Web.harness_enabled(): return ""
	if not _query_read:
		_query_read = true
		var raw := str(JavaScriptBridge.eval("JSON.stringify(Object.fromEntries(new URLSearchParams(location.search)))"))
		var parsed = JSON.parse_string(raw)
		if parsed is Dictionary: _query_cache = parsed
	return str(_query_cache.get(key, ""))


static func _query_bool(key: String, fallback: bool) -> bool:
	var v := _query_param(key)
	if v == "1" or v == "true": return true
	if v == "0" or v == "false": return false
	return fallback


static func _query_float(key: String, fallback: float) -> float:
	var v := _query_param(key)
	return float(v) if not v.is_empty() and v.is_valid_float() else fallback


## Configure setup-time `fronts` properties before `finish.dress()` on `Web.simple()`.
static func prepare_fronts(fronts: Node3D) -> void:
	if fronts == null or not Web.simple(): return
	var budget := Web.walls_budget()
	if budget.is_empty(): return
	fronts.apart = _query_bool("apart", bool(budget.get("apart", fronts.apart)))
	fronts.fitted = _query_bool("fitted", bool(budget.get("fitted", fronts.fitted)))
	fronts.lived = _query_bool("lived", bool(budget.get("lived", fronts.lived)))
	fronts.sparing = _query_bool("sparing", bool(budget.get("sparing", fronts.sparing)))
	fronts.tall = _query_float("tall", float(budget.get("tall", fronts.tall)))
	if "web_hysteresis" in fronts:
		fronts.web_hysteresis = _query_bool("hysteresis", bool(budget.get("hysteresis", true)))
	if "web_fast_signs" in fronts:
		fronts.web_fast_signs = _query_bool("fast_signs", bool(budget.get("fast_signs", true)))


## Apply post-dress `fronts`, far-tile batching, and shopfront/`finish.near` cuts on `Web.simple()`.
static func trim_finish(finish_host: Node3D) -> void:
	if finish_host == null or not Web.simple(): return
	var budget := Web.walls_budget()
	if budget.is_empty(): return
	var fronts: Node3D = finish_host.fronts
	var finish: Node3D = finish_host.finish
	if fronts == null or finish == null: return
	var keep := Web.harness_enabled()

	# 1. Fronts distance & shadow distance & shader relief/mirrors
	var orig_near: float = fronts.near
	var orig_shade: float = fronts.shade
	fronts.near = _query_float("near", float(budget.get("fronts_near", orig_near)))
	fronts.shade = _query_float("shade", float(budget.get("fronts_shade", orig_shade)))
	var carved_v := _query_float("carved", float(budget.get("carved", 1.0)))
	var dressed_v := _query_float("dressed", float(budget.get("dressed", 1.0)))
	var mirrors_v := _query_float("mirrors", float(budget.get("mirrors", 1.0)))
	fronts.carved(carved_v, "plaster")
	fronts.homely(dressed_v, mirrors_v)
	if keep:
		_state["fronts_cfg"] = {
			"fronts": fronts,
			"orig_near": orig_near, "orig_shade": orig_shade,
			"carved": carved_v, "dressed": dressed_v, "mirrors": mirrors_v,
		}

	# 2. Batch far tiles: flat roofs (_deck), rooftop bodies, and far wall strips (_shell / _blind)
	if _query_bool("far_decks", bool(budget.get("far_decks", true))):
		_batch_far_decks(fronts, float(budget.get("deck_cell", 1400.0)), keep)
	if _query_bool("far_bodies", bool(budget.get("far_bodies", true))):
		_batch_far_bodies(fronts, float(budget.get("body_cell", 1280.0)), bool(budget.get("body_shadows", false)), keep)
	if _query_bool("far_strips", bool(budget.get("far_strips", true))):
		_batch_far_strips(fronts, float(budget.get("strip_cell", 640.0)), keep)

	# 3. Shopfronts (finish.near Gather) and finish Spread/wires distance & shadow caps
	var orig_near_reach: float = finish.near.reach
	var orig_near_shade: float = finish.near.shade
	var new_near_reach := _query_float("shop_reach", float(budget.get("shop_reach", orig_near_reach)))
	var new_near_shade := _query_float("shop_shade", float(budget.get("shop_shade", orig_near_shade)))
	finish.near.reach = new_near_reach
	finish.near.shade = new_near_shade
	var wire_nodes: Array[MeshInstance3D] = []
	var orig_wire_vis := 260.0
	var new_wire_vis := float(budget.get("wire_reach", 140.0))
	for child in finish.get_children():
		if child is MeshInstance3D and child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and child.layers == Surroundings.SMALL and is_equal_approx(child.visibility_range_end, 260.0):
			wire_nodes.append(child)
			child.visibility_range_end = new_wire_vis
	if keep:
		_state["shopfronts"] = {
			"near": finish.near,
			"orig_reach": orig_near_reach, "orig_shade": orig_near_shade,
			"new_reach": new_near_reach, "new_shade": new_near_shade,
			"wires": wire_nodes, "orig_wire": orig_wire_vis, "new_wire": new_wire_vis,
			"on": true,
		}

	# 4. Re-bucket dusk shop-spill glow quads (1,368 tiny 49.5m nodes -> ~80 180m nodes)
	if _query_bool("shop_glows", bool(budget.get("shop_glows", true))):
		_batch_shop_glows(finish, float(budget.get("glow_cell", 180.0)), keep)

	# 5. Cap shadow casting range on `finish` Spread blocks and `finish.grounds` gates, and cull distant 3D `bars` already drawn by `bars_far`
	if _query_bool("finish_shadows", bool(budget.get("finish_shadows", true))):
		_cap_finish_shadows(finish, float(budget.get("finish_shadow_reach", 60.0)), keep)
	_cap_near_bars(finish, float(budget.get("bars_reach", 75.0)))


## Apply late cuts to parts initialized after `finish` (such as `furniture/courts`). Called once from `finish.lit()`.
static func trim_late(main: Node) -> void:
	if main == null or not Web.simple(): return
	if _state.get("_late_done", false): return
	var furniture: Node3D = main.parts.get("furniture")
	if furniture == null: return
	_state["_late_done"] = true
	var budget := Web.walls_budget()
	if budget.is_empty(): return
	if _query_bool("courts", bool(budget.get("courts", true))):
		_batch_courts(furniture, budget, Web.harness_enabled())


# --- Re-bucket dusk shop-spill glow quads (`finish._glows`) ---
static func _batch_shop_glows(finish: Node3D, cell: float, keep: bool) -> void:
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
	for n in old_nodes:
		if keep:
			n.layers = 0
			n.visible = false
		else:
			n.queue_free()
	if keep:
		_state["shop_glows"] = {"finish": finish, "old": old_nodes, "new": new_nodes, "on": true}


# --- Cap shadow range on `finish` Spread.lay blocks and `finish.grounds` gates ---
static func _cap_finish_shadows(finish: Node3D, reach: float, keep: bool) -> void:
	var vis_nodes: Array[GeometryInstance3D] = []
	var sh_nodes: Array[GeometryInstance3D] = []
	var parents: Array[Node3D] = [finish]
	if finish.grounds and finish.grounds.is_inside_tree(): parents.append(finish.grounds)
	for parent in parents:
		for child in parent.get_children():
			if not child is GeometryInstance3D: continue
			if child.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON: continue
			if child.visibility_range_end <= reach + 25.0: continue
			if child is MultiMeshInstance3D and child.multimesh != null:
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				vis_nodes.append(child)
				var sh := MultiMeshInstance3D.new()
				sh.name = str(child.name) + " web shade"
				sh.multimesh = child.multimesh
				sh.material_override = child.material_override
				var half_diag: float = child.multimesh.get_aabb().size.length() * 0.5
				sh.visibility_range_end = reach + minf(half_diag, 90.0)
				sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				parent.add_child(sh)
				sh_nodes.append(sh)
			elif child is MeshInstance3D and child.mesh != null:
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				vis_nodes.append(child)
				var sh_m := MeshInstance3D.new()
				sh_m.name = str(child.name) + " web shade"
				sh_m.mesh = child.mesh
				sh_m.transform = child.transform
				sh_m.material_override = child.material_override
				var half_diag_m: float = child.mesh.get_aabb().size.length() * 0.5
				sh_m.visibility_range_end = reach + minf(half_diag_m, 70.0)
				sh_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				parent.add_child(sh_m)
				sh_nodes.append(sh_m)
	if keep and not vis_nodes.is_empty():
		_state["finish_shadows"] = {"vis": vis_nodes, "sh": sh_nodes, "on": true}


# --- Cull distant 3D `bars` MultiMeshes (`finish.bars[0]`) beyond where `bars.gdshader` collapses every bar/rail into `bars_far` ---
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
			var half_diag: float = child.multimesh.get_aabb().size.length() * 0.5
			child.visibility_range_end = minf(child.visibility_range_end, reach + minf(half_diag, 100.0))


# --- Far-tile flat roofs (_deck) ---
static func _batch_far_decks(fronts: Node3D, cell: float, keep: bool) -> void:
	var old_nodes: Array[MeshInstance3D] = []
	var groups := {}
	for child in fronts.get_children():
		if not child is MeshInstance3D or child.mesh == null: continue
		if child.material_override != fronts._deck: continue
		old_nodes.append(child)
		var c: Vector3 = child.mesh.get_aabb().get_center()
		var key := Vector2i(floori(c.x / cell), floori(c.z / cell))
		if not groups.has(key): groups[key] = []
		groups[key].append(child)
	if old_nodes.is_empty(): return
	var new_nodes: Array[MeshInstance3D] = []
	for list: Array in groups.values():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi: MeshInstance3D in list:
			if mi.mesh.get_surface_count() > 0: st.append_from(mi.mesh, 0, mi.transform)
		var merged := st.commit()
		var node := MeshInstance3D.new()
		node.name = "web far decks"
		node.mesh = merged
		node.material_override = fronts._deck
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fronts.add_child(node)
		new_nodes.append(node)
	for mi in old_nodes:
		if keep:
			mi.layers = 0
			mi.visible = false
		else:
			mi.queue_free()
	if keep:
		_state["far_decks"] = {"old": old_nodes, "new": new_nodes, "on": true}


# --- Far-tile rooftop bodies (tank, box, hip, shed, canopy, gable) ---
static func _batch_far_bodies(fronts: Node3D, cell: float, cast_shadows: bool, keep: bool) -> void:
	var old_nodes: Array[MultiMeshInstance3D] = []
	var groups := {}
	for child in fronts.get_children():
		if not child is MultiMeshInstance3D or child.multimesh == null: continue
		if child.material_override != null: continue
		if child == fronts._flats: continue
		if child in fronts._seen_nodes.values() or child in fronts._shade_nodes.values() or child in fronts._all.values(): continue
		old_nodes.append(child)
		var c: Vector3 = child.custom_aabb.get_center()
		var key := [Vector2i(floori(c.x / cell), floori(c.z / cell)), child.multimesh.mesh.get_instance_id()]
		if not groups.has(key): groups[key] = []
		groups[key].append(child)
	if old_nodes.is_empty(): return
	var new_nodes: Array[MultiMeshInstance3D] = []
	for list: Array in groups.values():
		var first: MultiMeshInstance3D = list[0]
		var buf := PackedFloat32Array()
		var box: AABB = first.custom_aabb
		for n: MultiMeshInstance3D in list:
			var mm := n.multimesh
			var cnt: int = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			if cnt <= 0: continue
			var b := mm.buffer
			buf.append_array(b.slice(0, cnt * fronts.FIELDS) if cnt < mm.instance_count else b)
			box = box.merge(n.custom_aabb)
		if buf.is_empty(): continue
		var node: MultiMeshInstance3D = fronts._instances(first.multimesh.mesh, buf, box, null)
		node.name = "web far bodies"
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fronts.add_child(node)
		new_nodes.append(node)
	for n in old_nodes:
		if keep:
			n.layers = 0
			n.visible = false
		else:
			n.queue_free()
	if keep:
		_state["far_bodies"] = {"old": old_nodes, "new": new_nodes, "on": true}


# --- Far-tile wall strips (_shell and _blind) ---
static func _batch_far_strips(fronts: Node3D, cell: float, keep: bool) -> void:
	var old_nodes: Array[MultiMeshInstance3D] = []
	var groups := {}
	for child in fronts.get_children():
		if not child is MultiMeshInstance3D or child.multimesh == null: continue
		if child.material_override != fronts._shell and child.material_override != fronts._blind: continue
		old_nodes.append(child)
		var c: Vector3 = child.custom_aabb.get_center()
		var key := [Vector2i(floori(c.x / cell), floori(c.z / cell)), child.material_override.get_instance_id()]
		if not groups.has(key): groups[key] = []
		groups[key].append(child)
	if old_nodes.is_empty(): return
	var new_nodes: Array[MultiMeshInstance3D] = []
	for list: Array in groups.values():
		var first: MultiMeshInstance3D = list[0]
		var buf := PackedFloat32Array()
		var box: AABB = first.custom_aabb
		for n: MultiMeshInstance3D in list:
			var mm := n.multimesh
			var cnt: int = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			if cnt <= 0: continue
			var b := mm.buffer
			buf.append_array(b.slice(0, cnt * fronts.FIELDS) if cnt < mm.instance_count else b)
			box = box.merge(n.custom_aabb)
		if buf.is_empty(): continue
		var node: MultiMeshInstance3D = fronts._instances(first.multimesh.mesh, buf, box, first.material_override)
		node.name = "web far strips"
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fronts.add_child(node)
		new_nodes.append(node)
	for n in old_nodes:
		if keep:
			n.layers = 0
			n.visible = false
		else:
			n.queue_free()
	if keep:
		_state["far_strips"] = {"old": old_nodes, "new": new_nodes, "on": true}


# --- Sports courts batching + visibility/shadow caps ---
static func _batch_courts(furniture: Node3D, budget: Dictionary, keep: bool) -> void:
	var courts: Node3D = null
	for child in furniture.get_children():
		if child.get_script() == Courts:
			courts = child
			break
	if courts == null: return
	var surf_cell := float(budget.get("court_surface_cell", 240.0))
	var prop_cell := float(budget.get("court_prop_cell", 160.0))
	var shade_cell := float(budget.get("court_shadow_cell", 80.0))
	var surf_reach := float(budget.get("court_surface_reach", 520.0))
	var prop_reach := float(budget.get("court_prop_reach", 220.0))
	var wire_reach := float(budget.get("court_wire_reach", 200.0))
	var net_reach := float(budget.get("court_net_reach", 120.0))
	var shade_reach := float(budget.get("court_shadow_reach", 60.0))

	var old_courts: Array[Node3D] = []
	var buckets := {}
	var sh_buckets := {}
	for court in courts.get_children():
		if not court is Node3D: continue
		old_courts.append(court)
		var pos: Vector3 = court.position
		for mi in court.get_children():
			if not mi is MeshInstance3D or mi.mesh == null or mi.mesh.get_surface_count() == 0: continue
			var mat: Material = mi.material_override
			var mat_id := mat.get_instance_id() if mat else 0
			var tag := ""
			var cell := prop_cell
			var reach := prop_reach
			if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				tag = "prop"
				cell = prop_cell
				reach = prop_reach
				if shade_reach > 0.0:
					var skey := [Vector2i(floori(pos.x / shade_cell), floori(pos.z / shade_cell)), mat_id]
					if not sh_buckets.has(skey): sh_buckets[skey] = {"mat": mat, "items": []}
					sh_buckets[skey].items.append([mi.mesh, court.transform * mi.transform])
			elif mi.visibility_range_end > 500.0:
				tag = "surf"
				cell = surf_cell
				reach = surf_reach
			elif mi.visibility_range_end >= 200.0:
				tag = "wire"
				cell = prop_cell
				reach = wire_reach
			else:
				tag = "net"
				cell = prop_cell
				reach = net_reach
			var ckey := Vector2i(floori(pos.x / cell), floori(pos.z / cell))
			var bkey := [tag, ckey, mat_id]
			if not buckets.has(bkey):
				buckets[bkey] = {"mat": mat, "reach": reach, "cell": cell, "items": []}
			buckets[bkey].items.append([mi.mesh, court.transform * mi.transform])

	if old_courts.is_empty(): return
	var holder := Node3D.new()
	holder.name = "web courts batched"
	courts.add_child(holder)
	for b: Dictionary in buckets.values():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pair: Array in b.items:
			st.append_from(pair[0], 0, pair[1])
		var merged := st.commit()
		if merged == null or merged.get_surface_count() == 0: continue
		var pad: float = float(b.cell) * 0.7
		var vis := MeshInstance3D.new()
		vis.mesh = merged
		vis.material_override = b.mat
		vis.visibility_range_end = float(b.reach) + pad
		vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(vis)
	for b: Dictionary in sh_buckets.values():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pair: Array in b.items:
			st.append_from(pair[0], 0, pair[1])
		var merged := st.commit()
		if merged == null or merged.get_surface_count() == 0: continue
		var sh_node := MeshInstance3D.new()
		sh_node.mesh = merged
		sh_node.material_override = b.mat
		sh_node.visibility_range_end = shade_reach + shade_cell * 0.7
		sh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		holder.add_child(sh_node)

	for c in old_courts:
		if keep:
			c.visible = false
			for mi in c.get_children():
				if mi is VisualInstance3D: mi.layers = 0
		else:
			c.queue_free()
	if keep:
		_state["courts"] = {"old": old_courts, "holder": holder, "on": true}


# --- Fast GPU-merged Web shop-sign atlas (eliminates 90 glReadPixels during walking + 11.8M GDScript pixel loop) ---
class FastBoards extends "res://addons/anka_world/fronts/boards.gd":
	var _merge: SubViewport
	var _merge_mat: ShaderMaterial

	func draw_fast(rows: Array, faces: Dictionary, scale_: float) -> Texture2D:
		_faces = faces
		_drawing = true
		_shared = true
		var row_w := int(round(WIDE * scale_))
		var row_h := int(round(HIGH * scale_))
		var plans: Array[Array] = []
		for i: int in rows.size():
			_list = []
			_board(filled(rows[i], i, faces.keys(), tones), i * HIGH, faces)
			plans.append(_list)
		var strip_rows := mini(SIGN_STRIP_ROWS, rows.size())
		var strip_px := Vector2i(row_w, row_h * strip_rows)
		size = strip_px
		disable_3d = true
		render_target_update_mode = UPDATE_DISABLED
		_shines = SubViewport.new()
		_shines.size = strip_px
		_shines.disable_3d = true
		_shines.render_target_update_mode = UPDATE_DISABLED
		add_child(_shines)
		_merge = SubViewport.new()
		_merge.size = strip_px
		_merge.disable_3d = true
		_merge.transparent_bg = true
		_merge.render_target_update_mode = UPDATE_DISABLED
		var sh := Shader.new()
		sh.code = SIGN_MERGE_CODE
		_merge_mat = ShaderMaterial.new()
		_merge_mat.shader = sh
		_merge_mat.set_shader_parameter("looks", get_texture())
		_merge_mat.set_shader_parameter("shines", _shines.get_texture())
		var rect := ColorRect.new()
		rect.size = Vector2(strip_px)
		rect.material = _merge_mat
		_merge.add_child(rect)
		add_child(_merge)

		var whole := Image.create_empty(row_w, row_h * rows.size(), false, Image.FORMAT_RGBA8)
		var bg := ColorRect.new()
		bg.size = Vector2(WIDE, HIGH * rows.size() + HIGH * strip_rows)
		bg.color = Color.BLACK
		add_child(bg)
		var bg_s := ColorRect.new()
		bg_s.size = bg.size
		bg_s.color = Color.BLACK
		_shines.add_child(bg_s)

		for start_row in range(0, rows.size(), strip_rows):
			var end_row := mini(start_row + strip_rows, rows.size())
			var added: Array[Node] = []
			var h0 := get_child_count()
			var h1 := _shines.get_child_count()
			for i in range(start_row, end_row):
				for one: Array in plans[i]: _put(one)
			added = get_children().slice(h0) + _shines.get_children().slice(h1)
			await get_tree().process_frame
			if not is_inside_tree(): return null
			var xf := Transform2D(0.0, Vector2(scale_, scale_), 0.0, Vector2(0.0, -float(start_row * row_h)))
			for vp: SubViewport in [self, _shines]:
				vp.canvas_transform = xf
				vp.render_target_update_mode = UPDATE_ONCE
			await RenderingServer.frame_post_draw
			if not is_inside_tree(): return null
			_merge.render_target_update_mode = UPDATE_ONCE
			await RenderingServer.frame_post_draw
			if not is_inside_tree(): return null
			var img := _merge.get_texture().get_image()
			var copy_h := (end_row - start_row) * row_h
			whole.blit_rect(img, Rect2i(0, 0, row_w, copy_h), Vector2i(0, start_row * row_h))
			for n in added: n.queue_free()

		_drawing = false
		_faces = {}
		whole.generate_mipmaps()
		return ImageTexture.create_from_image(whole)


static func build_signs(fronts: Node3D, words: Array, faces: Dictionary, tones: Array) -> void:
	if words.is_empty(): return
	words = words.slice(0, Boards.MOST)
	var trades := PackedInt32Array()
	trades.resize(Boards.MOST)
	trades.fill(-1)
	for i in words.size():
		if words[i] is Dictionary and words[i].has("trade"):
			trades[i] = fronts._trades.find(words[i].trade)
			if trades[i] < 0: trades[i] = fronts._trades.find(fronts.ALIKE.get(words[i].trade, ""))
	fronts.tell("anka_front_trade", trades)
	if DisplayServer.get_name() == "headless": return
	var fb := FastBoards.new()
	fronts.add_child(fb)
	if fronts._boards: fronts._boards.queue_free()
	fronts._boards = fb
	if tones: fb.tones = tones
	var tex: Texture2D = await fb.draw_fast(words, faces, _query_float("sign_scale", SIGN_SCALE))
	if not fronts.is_inside_tree() or tex == null: return
	fronts.written(tex, words.size())
	fb.queue_free()
	fronts._boards = null


# --- Live scene-tree breakdown & in-turns harness toggles (`?harness=1` only) ---
static func breakdown(main: Node) -> Dictionary:
	if not is_instance_valid(main): return {}
	var out := {}
	var fin = main.parts.get("finish")
	if fin and fin.fronts:
		var f: Node3D = fin.fronts
		var seen_vis := 0
		var shade_vis := 0
		for n: MultiMeshInstance3D in f._seen_nodes.values():
			if n.visible: seen_vis += 1
		for n: MultiMeshInstance3D in f._shade_nodes.values():
			if n.visible: shade_vis += 1
		var shells := 0
		var blinds := 0
		var bodies := 0
		var bodies_sh := 0
		var decks := 0
		var decks_sh := 0
		var boxes := 0
		for c in f.get_children():
			if not c is VisualInstance3D or not c.visible or c.layers == 0: continue
			if c is MultiMeshInstance3D:
				if c.material_override == f._shell: shells += 1
				elif c.material_override == f._blind: blinds += 1
				elif c.material_override == null and c != f._flats and not (c in f._seen_nodes.values()) and not (c in f._shade_nodes.values()):
					bodies += 1
					if c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: bodies_sh += 1
			elif c is MeshInstance3D:
				if c.material_override == f._deck:
					decks += 1
					if c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: decks_sh += 1
				elif c.material_override == f._shadow_box: boxes += 1
		out["fronts"] = {
			"near": f.near, "shade": f.shade, "tall": f.tall, "apart": f.apart, "fitted": f.fitted, "lived": f.lived, "sparing": f.sparing,
			"seen_nodes": seen_vis, "shade_nodes": shade_vis, "flats": int(f._flats != null and f._flats.visible),
			"shells": shells, "blinds": blinds,
			"bodies": bodies, "bodies_sh": bodies_sh, "decks": decks, "decks_sh": decks_sh, "boxes": boxes,
		}
	if fin and fin.finish:
		var fn: Node3D = fin.finish
		var near_cells: int = fn.near._here.size() if fn.near else 0
		var spread_vis := 0
		var spread_sh := 0
		var wires := 0
		for c in fn.get_children():
			if c is MultiMeshInstance3D and c.visible and c.layers != 0:
				spread_vis += 1
				if c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: spread_sh += 1
			elif c is MeshInstance3D and c.visible and c.layers != 0 and c.layers == Surroundings.SMALL:
				wires += 1
		var gr_vis := 0
		var gr_sh := 0
		if fn.grounds:
			for c in fn.grounds.get_children():
				if c is VisualInstance3D and c.visible and c.layers != 0:
					gr_vis += 1
					if c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: gr_sh += 1
		out["finish"] = {"near_cells": near_cells, "near_reach": fn.near.reach, "near_shade": fn.near.shade, "spread": spread_vis, "spread_sh": spread_sh, "wires": wires, "grounds": gr_vis, "grounds_sh": gr_sh}
	var furn: Node3D = main.parts.get("furniture")
	if furn:
		var court_vis := 0
		var court_sh := 0
		for ch in furn.get_children():
			if ch.get_script() == Courts:
				for mi in ch.find_children("*", "MeshInstance3D", true, false):
					if mi.is_visible_in_tree() and mi.layers != 0:
						court_vis += 1
						if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: court_sh += 1
		out["courts"] = {"meshes": court_vis, "shadows": court_sh}
	return out


static func toggle(main: Node, key: String, val: Variant) -> String:
	if not Web.harness_enabled() or not is_instance_valid(main): return "no_harness"
	var fin = main.parts.get("finish")
	if fin == null or fin.fronts == null: return "no_finish"
	var f: Node3D = fin.fronts
	var cam := main.get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	match key:
		"near":
			f.near = float(val)
			if f.has_method("reset_web_cache"): f.reset_web_cache()
			f.fill(eye)
			f._gather()
			return "ok"
		"shade":
			f.shade = float(val)
			if f.has_method("reset_web_cache"): f.reset_web_cache()
			f._stale[0] = true
			f._gather()
			return "ok"
		"carved":
			f.carved(float(val), "plaster")
			return "ok"
		"dressed":
			var mirrors = f._solid.get_shader_parameter("anka_front_mirrors")
			f.homely(float(val), float(mirrors) if mirrors != null else 1.0)
			return "ok"
		"mirrors":
			var dressed = f._solid.get_shader_parameter("anka_front_dressed")
			f.homely(float(dressed) if dressed != null else 1.0, float(val))
			return "ok"
		"sparing":
			f.sparing = bool(val)
			if f.has_method("reset_web_cache"): f.reset_web_cache()
			f._stale[0] = true
			f._gather()
			return "ok"
		"hysteresis":
			if "web_hysteresis" in f: f.web_hysteresis = bool(val)
			if f.has_method("reset_web_cache"): f.reset_web_cache()
			return "ok"
		"far_decks", "far_bodies", "far_strips":
			if not _state.has(key): return "no_" + key
			var st: Dictionary = _state[key]
			var on := bool(val)
			if bool(st.on) == on: return "ok"
			for n: VisualInstance3D in st.old:
				n.layers = 0 if on else 1
				n.visible = not on
			for n: VisualInstance3D in st.new:
				n.layers = 1 if on else 0
				n.visible = on
			st.on = on
			return "ok"
		"body_shadows":
			if not _state.has("far_bodies"): return "no_far_bodies"
			var cast := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(val) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for n: MultiMeshInstance3D in _state["far_bodies"].new: n.cast_shadow = cast
			return "ok"
		"courts":
			if not _state.has("courts"): return "no_courts"
			var st: Dictionary = _state["courts"]
			var on := bool(val)
			if bool(st.on) == on: return "ok"
			st.holder.visible = on
			for mi in st.holder.get_children():
				if mi is VisualInstance3D: mi.layers = 1 if on else 0
			for c: Node3D in st.old:
				c.visible = not on
				for mi in c.get_children():
					if mi is VisualInstance3D: mi.layers = 0 if on else 1
			st.on = on
			return "ok"
		"shopfronts":
			if not _state.has("shopfronts"): return "no_shopfronts"
			var st: Dictionary = _state["shopfronts"]
			var on := bool(val)
			st.near.reach = st.new_reach if on else st.orig_reach
			st.near.shade = st.new_shade if on else st.orig_shade
			st.near._from = Vector3.INF
			st.near._lit = Vector3.INF
			st.near.fill(eye)
			for w: MeshInstance3D in st.wires: w.visibility_range_end = st.new_wire if on else st.orig_wire
			st.on = on
			return "ok"
		"shop_glows":
			if not _state.has("shop_glows"): return "no_shop_glows"
			var st: Dictionary = _state["shop_glows"]
			var on := bool(val)
			if bool(st.on) == on: return "ok"
			var active_vis: bool = (st.new[0].visible if not st.new.is_empty() else false) if st.on else (st.old[0].visible if not st.old.is_empty() else false)
			for n: MultiMeshInstance3D in st.old:
				n.layers = 0 if on else 1
				n.visible = active_vis if not on else false
			for n: MultiMeshInstance3D in st.new:
				n.layers = 1 if on else 0
				n.visible = active_vis if on else false
			st.finish._glows = st.new if on else st.old
			st.on = on
			return "ok"
		"finish_shadows":
			if not _state.has("finish_shadows"): return "no_finish_shadows"
			var st: Dictionary = _state["finish_shadows"]
			var on := bool(val)
			if bool(st.on) == on: return "ok"
			for n: GeometryInstance3D in st.vis:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			for n: GeometryInstance3D in st.sh:
				n.layers = 1 if on else 0
				n.visible = on
			st.on = on
			return "ok"
		"flats":
			if f._flats:
				f._flats.visible = bool(val)
				f._flats.layers = 1 if bool(val) else 0
			return "ok"
		_:
			return "unknown"
