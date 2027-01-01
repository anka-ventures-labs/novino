extends "res://addons/anka_world/fronts/fronts.gd"
## Atum World's fronts, of which only those cells go to the graphics card that the eye can see. The engine sends every window and balcony of each section of the
## town within reach, also those behind the camera, on the far side of a house and past the reach itself: at the foot of the S1 towers 16,900 cells, of which
## 1,200 were in the picture. Its picture is the same.
##
## A section is cut into stretches of wall that look one way. A stretch counts if it is near enough, if the eye stands before it and if the camera is turned
## to it, with room to spare, so that the choice holds for some steps and some degrees. The last cell before a corner counts from behind too, for its posts and
## rooms reach round the corner. Stretches that were left out stand there as the engine's flat strip: nobody sees that in the picture itself, but water, car
## mirrors and paint look the other way.

const Shops := preload("shops.gd")
const Shopfronts := preload("shopfronts.gd")
const APART := 24.0        # metres of wall in one stretch
const SPARE := 0.17        # radians to each side of the picture
const TURN := 0.996        # the choice is made anew when the eye has turned by some five degrees
const STEP := 1.5          # or gone so far
## Sunlight that the front across throws into the shade, shade.gd.
## And panes at a low angle: Godot mirrors all of the sky there in whatever is metal, also where the engine has found a house in the way. Such panes were white. AO alone keeps that sky out.
const BACK := {"cell": [["AO *= anka_field_wall(v_world, (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz).x;", "{
			vec3 turned_ = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
			EMISSION += ALBEDO * AO * novino_back(v_world, turned_);
			AO *= anka_field_wall(v_world, turned_).x;
		}"], ["METALLIC = 1.0;", "METALLIC = 1.0;
		AO = clamp(mirror / max(tint.a, 1e-3), 0.0, 1.0);"]],
	"shell": [["AO *= anka_field_wall(world, wall_out).x;", "{
		if (!glass) EMISSION += ALBEDO * AO * novino_back(world, wall_out);
		AO *= anka_field_wall(world, wall_out).x;
	}"], ["metal = 1.0 - frame;", "metal = 1.0 - frame;
					shade *= mix(clamp(mirror / max(tint.a, 1e-3), 0.0, 1.0), 1.0, frame);"]]}
const BEHIND := 3.0        # metres behind a wall from where nothing of it is seen, balconies included

## The node whose camera looks. Before that is known all stretches count.
var watched: Node3D
## False, and every cell is sent as the engine does: to see what that costs.
var sparing := true:
	set(to):
		sparing = to
		_stale[0] = true
## What stands on the paving before the shops, by the names over them.
var before := Shopfronts.new()
var _flat := ShaderMaterial.new()
var _flats: MultiMeshInstance3D
var _seen_nodes := {}
var _shade_nodes := {}
var _stood := Vector3.INF
var _ahead := Vector3.ZERO
var _wide := 0.0


func _tables(styles: Dictionary, scans: RefCounted) -> void:
	var rule := "distance(foot.xz, MAIN_CAM_INV_VIEW_MATRIX[3].xz) <= (shade ? anka_front_shade : anka_front_near)"
	# What a plain front never shows is no part of its program: an engine without relief does not know the word, and nothing happens.
	var word: Array = [["shader_type spatial;", "shader_type spatial;\n#define ANKA_PLAIN"]] if plain else []
	# Rain pipes and caps of fans on walls without windows.
	if get("fitted") == true: word.append(["render_mode", "#define ANKA_FITTED\nrender_mode"])
	# Washing, pots, blinds, bars and air conditioners on far strips as well. The strip within reach of the cells is only seen in water and car mirrors, and does without.
	var far: Array = word + ([["render_mode", "#define ANKA_LIVED\nrender_mode"]] if get("lived") == true and not plain else [])
	# Plain wall and rooms behind glass each have a program of their own, where the engine knows how. So have far strips without an opening.
	_solid.shader = Shops.shader("cell", BACK.cell + word + _only("ANKA_WALLS"))
	if _parted():
		get("_panes").shader = Shops.shader("cell", BACK.cell + word + _only("ANKA_PANES"))
		get("_blind").shader = Shops.shader("shell", BACK.shell + far + _only("ANKA_BLIND"))
	# The same strip on opposite sides of the distance limit. Compiling the whole wall again just for mirrors used to cost seconds on Metal.
	var both := [["void vertex() {", "uniform bool novino_flat = false;\nvoid vertex() {"], [rule, "(" + rule + ") != novino_flat"]]
	if far != word:
		both.append(["if (HAS_ROOMS && back != 3 && pixel < 2.6)", "if (!novino_flat && HAS_ROOMS && back != 3 && pixel < 2.6)"])
		both.append(["if (!glass && !inside) color *=", "if (!novino_flat && !glass && !inside) color *="])
	_shell.shader = Shops.shader("shell", BACK.shell + far + both)
	if _shell.shader.code.contains("uniform bool novino_flat"):
		_flat.shader = _shell.shader
		_flat.set_shader_parameter("novino_flat", true)
		_more.append(_flat)
	else: push_warning("The engine's fronts have changed: water and car mirrors miss some walls near the eye.")
	super._tables(styles, scans)
	before.begin(get_parent(), self, styles.signs.slice(0, _most()))


func _parted() -> bool: return get("apart") == true


func _only(part: String) -> Array: return [["render_mode", "#define %s\nrender_mode" % part]] if _parted() else []


func materials() -> Array[ShaderMaterial]:
	var all := super.materials()
	if _flat.shader: all.append(_flat)
	return all


## The names hang some fifty frames after the start. Whoever takes a picture waits for them.
func named() -> bool:
	if DisplayServer.get_name() == "headless" or not _styles.get("signs"): return true
	var rows = _solid.get_shader_parameter("anka_front_word_rows")
	return rows != null and rows > 0.0


# How many of the names the engine hangs: 96, or 48 before feat/novino-even-start. What stands before the shops has to reckon with the same number.
func _most() -> int: return (Boards as GDScript).get_script_constant_map().get("MOST", 48)


# The names are known now, and the engine has not yet set tables and stools before their shops.
func signs(words: Array, faces := {}, tones := []) -> void:
	before.fit(get_parent())
	super.signs(words, faces, tones)


# Most shops here have plain white walls and an air conditioner over the shelves. Brick with pictures is for cafés and noodle shops, not for everybody.
func _rooms(folder: String) -> void:
	super._rooms(folder)
	var uppers = _solid.get_shader_parameter("anka_front_upper")
	if uppers == null: return
	var over: Array = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("rooms.json"))).layers.filter(func(name): return name.begins_with("over."))
	for i in _trades.size(): if _trades[i] in ["books", "clothes"]: uppers[i] = over.find("over.plain") + 4 * (int(uppers[i]) >> 2)
	tell("anka_front_upper", uppers)


## The stretches of a section. Runs on any thread.
func cells(row: Dictionary) -> Dictionary:
	var out := {}
	var upper: float = row.low[1] + tall if _boxed else INF
	var ends := _ends(row)
	for i in range(int(row.strips[0]), int(row.strips[0] + row.strips[1])):
		var one := _records.slice(i * FIELDS, (i + 1) * FIELDS)
		var right := Vector2(one[0], one[8])
		var face := Vector2(one[2], one[10])
		var middle := Vector2(one[3], one[11]) + right * one[16] * 0.5
		var corner := not _goes_on(ends, one, true) or not _goes_on(ends, one, false)
		var key := Vector4i(roundi(face.angle() / 0.17), floori(middle.dot(right) / APART), floori(middle.dot(face) / 6.0), int(corner))
		var part: Dictionary = out.get(key, {})
		if part.is_empty():
			part = {"cells": {}, "strips": PackedFloat32Array(), "low": Vector3.INF, "high": -Vector3.INF, "face": face, "before": INF, "corner": corner}
			out[key] = part
		part.strips.append_array(one)
		part.before = minf(part.before, middle.dot(part.face))
		var half := Vector3(absf(right.x), 0, absf(right.y)) * one[16] * 0.5 + Vector3.ONE * 2.0
		part.low = part.low.min(Vector3(middle.x, one[7], middle.y) - half)
		part.high = part.high.max(Vector3(middle.x, one[7] + one[14] * one[17], middle.y) + half)
		var y := one[7]
		var seed_ := one[19]
		var said := int(one[15])
		var mesh := _worn[int(one[12])]
		for storey in int(one[14]):
			one[7] = y + storey * one[17]
			one[19] = fposmod(seed_ + storey * 0.61803, 1.0)
			# What stands over the strip stands over its last storey.
			one[15] = said if storey == int(one[14]) - 1 else said & 255
			var at := mesh + (HIGH if one[7] > upper else 0)
			var rows: PackedFloat32Array = part.cells.get(at, PackedFloat32Array())
			rows.append_array(one)
			part.cells[at] = rows
	return out


# Where the records of a section begin and end, by place: [whether it ends there, the way it looks].
func _ends(row: Dictionary) -> Dictionary:
	var ends := {}
	for i in range(int(row.strips[0]), int(row.strips[0] + row.strips[1])):
		var at := i * FIELDS
		var foot := Vector2(_records[at + 3], _records[at + 11])
		for last in [false, true]:
			var key := Vector2i(((foot + Vector2(_records[at], _records[at + 8]) * _records[at + 16] * float(last)) * 2.0).round())
			if not ends.has(key): ends[key] = []
			ends[key].append([last, Vector2(_records[at + 2], _records[at + 10])])
	return ends


# Whether another record ends where this one begins, or begins where it ends, and looks the same way.
static func _goes_on(ends: Dictionary, one: PackedFloat32Array, first: bool) -> bool:
	var key := Vector2i(((Vector2(one[3], one[11]) + Vector2(one[0], one[8]) * one[16] * float(not first)) * 2.0).round())
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for other in ends.get(key + Vector2i(x, y), []):
				if other[0] == first and other[1].dot(Vector2(one[2], one[10])) > 0.995: return true
	return false


func _show() -> void:
	var all := 0
	for part: Dictionary in _made.values():
		for mesh in part.cells: all += part.cells[mesh].size() / FIELDS * _triangles(mesh % HIGH)
	shown[_loading.id] = {"walls": _made.values(), "row": _loading, "triangles": all}
	counted.near_triangles += all
	_stale[0] = true
	_made = {}


func _drop(id: String) -> void:
	counted.near_triangles -= shown[id].triangles
	shown.erase(id)
	_stale[0] = true


# Which stretch throws a shadow is chosen with the rest.
func _cast(_one: Dictionary) -> void: pass


func follow(at: Vector3) -> void:
	_step(at)
	if _stale or _moved(at): _gather()


func fill(at: Vector3) -> void:
	super.fill(at)
	if _moved(at): _gather()


func _lens() -> Camera3D:
	if watched == null or not watched.is_inside_tree(): return null
	return watched.get_viewport().get_camera_3d()


func _moved(at: Vector3) -> bool:
	if index.is_empty(): return false
	var lens := _lens()
	if lens == null: return at.distance_to(_stood) > STEP
	return lens.global_position.distance_to(_stood) > STEP or lens.global_basis.z.dot(_ahead) < TURN or absf(_open(lens) - _wide) > 0.05


# How far to each side of its middle a level camera sees, in radians. One that looks up or down sees the sides wider, and from some height on all round.
func _open(lens: Camera3D) -> float:
	var size := lens.get_viewport().get_visible_rect().size
	var up := tan(deg_to_rad(lens.fov) * 0.5)
	var across := up * size.x / maxf(size.y, 1.0)
	var pitch := asin(clampf(absf(lens.global_basis.z.y), 0.0, 1.0))
	var level := cos(pitch) - up * sin(pitch)
	return PI if level < 0.15 else atan(across / level)


func _gather() -> void:
	_stale.clear()
	var lens := _lens()
	var eye := lens.global_position if lens else _shaded if _shaded.is_finite() else Vector3.ZERO
	_stood = eye
	_ahead = lens.global_basis.z if lens else Vector3.ZERO
	_wide = _open(lens) if lens else PI
	var all_round := _wide + SPARE > PI * 0.48
	var way := -Vector2(_ahead.x, _ahead.z).normalized()
	var left := way.rotated(PI * 0.5 - _wide - SPARE)
	var right := way.rotated(_wide + SPARE - PI * 0.5)
	var at := Vector2(eye.x, eye.z)
	var seen := {}
	var dark := {}
	var flat := PackedFloat32Array()
	var box := AABB(eye, Vector3.ZERO)
	for one in shown.values():
		for wall: Dictionary in one.walls:
			var low: Vector3 = wall.low
			var high: Vector3 = wall.high
			var away := Vector2(maxf(maxf(low.x - at.x, at.x - high.x), 0.0), maxf(maxf(low.z - at.y, at.y - high.z), 0.0)).length()
			if sparing and away > near + STEP: continue
			box = box.merge(AABB(low, high - low))
			if away < shade + STEP:
				for mesh: int in wall.cells: if mesh < HIGH: _put(dark, mesh, wall)
			var middle := Vector2(low.x + high.x, low.z + high.z) * 0.5 - at
			var reach := Vector2(high.x - low.x, high.z - low.z).length() * 0.5 + STEP
			if sparing and (not wall.corner and at.dot(wall.face) - wall.before < -BEHIND - STEP or not all_round and (middle.dot(left) < -reach or middle.dot(right) < -reach)): flat.append_array(wall.strips)
			else: for mesh: int in wall.cells: _put(seen, mesh, wall)
	_lay(_seen_nodes, seen, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_lay(_shade_nodes, dark, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	if _flat.shader:
		if _flats == null and flat.size():
			_flats = _instances(_strip(), flat, box, _flat)
			_flats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_flats)
		elif _flats: _fill(_flats, flat, box)
	counted.near_nodes = (_seen_nodes.values() + _shade_nodes.values()).filter(func(n): return n.visible).size()


static func _put(into: Dictionary, mesh: int, wall: Dictionary) -> void:
	var kind := mesh % HIGH
	if not into.has(kind): into[kind] = []
	into[kind].append([wall.cells[mesh], wall])


# One MultiMesh for each shape.
func _lay(nodes: Dictionary, rows: Dictionary, shade_: GeometryInstance3D.ShadowCastingSetting) -> void:
	for mesh in nodes: if not rows.has(mesh): nodes[mesh].visible = false
	for mesh: int in rows:
		var buffer := PackedFloat32Array()
		var low := Vector3.INF
		var high := -Vector3.INF
		for pair in rows[mesh]:
			buffer.append_array(pair[0])
			low = low.min(pair[1].low)
			high = high.max(pair[1].high)
		var box := AABB(low, high - low)
		if nodes.has(mesh): _fill(nodes[mesh], buffer, box)
		else:
			# An engine that cannot part walls and panes has no such function, and two surfaces at the most.
			if has_method("_wear"): call("_wear", _kinds[mesh])
			else: for i in _kinds[mesh].get_surface_count(): _kinds[mesh].surface_set_material(i, _clear if i else _solid)
			nodes[mesh] = _instances(_kinds[mesh], buffer, box, null)
			nodes[mesh].cast_shadow = shade_
			add_child(nodes[mesh])


# Room for more is made in steps and kept, or every turn of the head would ask the card for new memory.
func _fill(node: MultiMeshInstance3D, buffer: PackedFloat32Array, box: AABB) -> void:
	node.visible = not buffer.is_empty()
	if buffer.is_empty(): return
	var many := node.multimesh
	var count := buffer.size() / FIELDS
	if many.instance_count < count: many.instance_count = count + count / 2 + 8
	buffer.resize(many.instance_count * FIELDS)
	many.buffer = buffer
	many.visible_instance_count = count
	many.custom_aabb = box
	node.custom_aabb = box


static func _strip() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3(1, 1, 0), Vector3.UP])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
