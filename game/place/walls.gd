extends "res://addons/anka_world/fronts/fronts.gd"
## Atum World's fronts, with two moments at which shopfronts.gd has its say. Everything that is drawn is the engine's; finish.gd says which of its settings are on.

const Shopfronts := preload("shopfronts.gd")
const Web := preload("res://web.gd")
const WebWalls := preload("web_walls.gd")

const WEB_STEP := 4.5
const WEB_TURN := 0.985
const WEB_SPARE := 0.30

## What stands on the paving before the shops, by the names over them.
var before := Shopfronts.new()
## Browser-only wider culling hysteresis and unchanged-MultiMesh upload skip (set by WebWalls on Web.simple()).
var web_hysteresis := false
## Browser-only batched GPU-merged shop-sign atlas builder (set by WebWalls on Web.simple()).
var web_fast_signs := false

var _next_wid := 1
var _mesh_sigs := {}
var _flat_sig := PackedInt32Array()


# Under WebGL 2 / Compatibility, unroll the 2-round loop in anka_bills() (docs/engine-wishes/09-bills-loop.md)
# before Godot compiles wall shaders so Chrome over NVIDIA OpenGL ES does not drop the depth and shadow passes.
func _worded(name: String, part := "") -> Shader:
	var out: Shader = super._worded(name, part)
	if Web.simple():
		var inc := "#include \"" + HERE + "front.gdshaderinc\""
		if out.code.contains(inc):
			var mended: String = Web.mend_fronts(FileAccess.get_file_as_string(HERE + "front.gdshaderinc"))
			out.code = out.code.replace(inc, mended.replace("#include \"../", "#include \"res://addons/anka_world/"))
	return out


func reset_web_cache() -> void:
	_mesh_sigs.clear()
	_flat_sig = PackedInt32Array()
	_stood = Vector3.INF


func release_memory() -> void:
	_mesh_sigs.clear()
	_flat_sig = PackedInt32Array()
	super.release_memory()


func _show() -> void:
	if _spared and Web.simple():
		for part: Dictionary in _made.values():
			part["_wid"] = _next_wid
			_next_wid += 1
	super._show()


func _moved(at: Vector3) -> bool:
	if not web_hysteresis: return super._moved(at)
	if index.is_empty(): return false
	var lens := _lens()
	if lens == null: return at.distance_to(_stood) > WEB_STEP
	return lens.global_position.distance_to(_stood) > WEB_STEP or lens.global_basis.z.dot(_ahead) < WEB_TURN or absf(_open(lens) - _wide) > 0.05


func _gather_spared() -> void:
	if not web_hysteresis:
		super._gather_spared()
		return
	_stale.clear()
	var lens := _lens()
	var eye := lens.global_position if lens else _shaded if _shaded.is_finite() else Vector3.ZERO
	_stood = eye
	_ahead = lens.global_basis.z if lens else Vector3.ZERO
	_wide = _open(lens) if lens else PI
	var all_round := _wide + WEB_SPARE > PI * 0.48
	var way := -Vector2(_ahead.x, _ahead.z).normalized()
	var left := way.rotated(PI * 0.5 - _wide - WEB_SPARE)
	var right := way.rotated(_wide + WEB_SPARE - PI * 0.5)
	var at := Vector2(eye.x, eye.z)
	var seen := {}
	var dark := {}
	var flat_walls: Array = []
	var flat_ids := PackedInt32Array()
	var box := AABB(eye, Vector3.ZERO)
	for one in shown.values():
		for wall: Dictionary in one.walls:
			var low: Vector3 = wall.low
			var high: Vector3 = wall.high
			var away := Vector2(maxf(maxf(low.x - at.x, at.x - high.x), 0.0), maxf(maxf(low.z - at.y, at.y - high.z), 0.0)).length()
			if sparing and away > near + WEB_STEP: continue
			box = box.merge(AABB(low, high - low))
			if shade > 0.0 and away < shade + WEB_STEP:
				for mesh: int in wall.cells: if mesh < HIGH: _put_spared(dark, mesh, wall)
			var middle := Vector2(low.x + high.x, low.z + high.z) * 0.5 - at
			var reach := Vector2(high.x - low.x, high.z - low.z).length() * 0.5 + WEB_STEP
			if sparing and (not wall.corner and at.dot(wall.face) - wall.before < -_BEHIND - WEB_STEP or not all_round and (middle.dot(left) < -reach or middle.dot(right) < -reach)):
				flat_walls.append(wall)
				flat_ids.append(int(wall.get("_wid", 0)))
			else:
				for mesh: int in wall.cells: _put_spared(seen, mesh, wall)
	_lay_spared(_seen_nodes, seen, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_lay_spared(_shade_nodes, dark, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	if _flat.shader:
		if _flats == null and not flat_walls.is_empty():
			var flat := PackedFloat32Array()
			for w: Dictionary in flat_walls: flat.append_array(w.strips)
			_flats = _instances(_strip_quad(), flat, box, _flat)
			_flats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_flats)
			_flat_sig = flat_ids
		elif _flats and flat_ids != _flat_sig:
			var flat := PackedFloat32Array()
			for w: Dictionary in flat_walls: flat.append_array(w.strips)
			_fill_spared(_flats, flat, box)
			_flat_sig = flat_ids
	counted.near_nodes = (_seen_nodes.values() + _shade_nodes.values()).filter(func(n): return n.visible).size()


func _lay_spared(nodes: Dictionary, rows: Dictionary, shade_: GeometryInstance3D.ShadowCastingSetting) -> void:
	if not web_hysteresis:
		super._lay_spared(nodes, rows, shade_)
		return
	for mesh in nodes:
		if not rows.has(mesh):
			nodes[mesh].visible = false
			_mesh_sigs.erase(nodes[mesh].get_instance_id())
	for mesh: int in rows:
		var pairs: Array = rows[mesh]
		var sig := PackedInt32Array()
		sig.resize(pairs.size())
		for i in pairs.size(): sig[i] = int(pairs[i][1].get("_wid", 0))
		if nodes.has(mesh):
			var node: MultiMeshInstance3D = nodes[mesh]
			var nid := node.get_instance_id()
			if node.visible and _mesh_sigs.get(nid) == sig: continue
			_mesh_sigs[nid] = sig
		var buffer := PackedFloat32Array()
		var low := Vector3.INF
		var high := -Vector3.INF
		for pair in pairs:
			buffer.append_array(pair[0])
			low = low.min(pair[1].low)
			high = high.max(pair[1].high)
		var box := AABB(low, high - low)
		if nodes.has(mesh):
			_fill_spared(nodes[mesh], buffer, box)
		else:
			_wear(_kinds[mesh])
			nodes[mesh] = _instances(_kinds[mesh], buffer, box, null)
			nodes[mesh].cast_shadow = shade_
			add_child(nodes[mesh])
			_mesh_sigs[nodes[mesh].get_instance_id()] = sig


# The records are read and nothing is drawn from them yet: the places of the story get the names and the fronts that the story gives them.
func _tables(styles: Dictionary, scans: RefCounted) -> void:
	super._tables(styles, scans)
	before.begin(get_parent(), self, styles.signs.slice(0, Boards.MOST))


# The names are known now, and the engine has not yet set tables and stools before their shops.
func signs(words: Array, faces := {}, tones := []) -> void:
	before.fit(get_parent())
	if Web.simple() and web_fast_signs:
		WebWalls.build_signs(self, words, faces, tones)
		return
	super.signs(words, faces, tones)
