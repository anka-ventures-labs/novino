extends Node3D
## Tufts on lawns from 4 to 26 metres off, beyond the blades at one's feet: tufts.gdshader. Sixteen meshes, of which those behind the eye are not drawn. They move by nothing but
## the place of the eye, so nothing is built in play.

const Surroundings := preload("res://addons/anka_world/surroundings.gd")
var look := ShaderMaterial.new()
## Metres the eye goes before it is asked anew which tiles have any lawn.
const STEP := 1.5
var _tiles: Array[MeshInstance3D] = []
## Where lawns are, in squares of a few metres, and what ground they cover.
var _green: Image
var _town: Rect2
var _asked := Vector2.INF


## `like`: the material of the blades, planting/lawn.gd, whose maps and colours these take.
func setup(like: ShaderMaterial, reach := 26.0, spacing := 0.22) -> void:
	look.shader = preload("tufts.gdshader")
	for key in ["lawn", "town", "ground", "low", "high", "tinge", "drifts", "drifts_town"]:
		var value = like.get_shader_parameter(key)
		if value != null: look.set_shader_parameter(key, value)
	var town: Vector4 = like.get_shader_parameter("town")
	_town = Rect2(town.x, town.y, town.z, town.w)
	_green = like.get_shader_parameter("lawn").get_image()
	for i in 2: _green.shrink_x2()
	look.set_shader_parameter("spacing", spacing)
	look.set_shader_parameter("span", Vector4(4.0, 9.0, reach * 0.62, reach))
	var n := ceili(reach / spacing)
	var part := ceili(n * 2 / 4.0)
	for tile in 16:
		var at := PackedVector3Array()
		var uv := PackedVector2Array()
		var cells := PackedVector2Array()
		var order := PackedInt32Array()
		for i in part:
			for j in part:
				var c := Vector2(tile % 4 * part + i - n, tile / 4 * part + j - n)
				var off := c.length() * spacing
				if off > reach or off < 3.0: continue
				var first := at.size()
				for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					at.append(Vector3(corner.x - 0.5, 1.0 - corner.y, 0))
					uv.append(corner)
					cells.append(c)
				for k in [0, 1, 2, 0, 2, 3]: order.append(first + k)
		if at.is_empty(): continue
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = at
		var up := PackedVector3Array()
		up.resize(at.size())
		up.fill(Vector3.UP)
		data[Mesh.ARRAY_NORMAL] = up
		data[Mesh.ARRAY_TEX_UV] = uv
		data[Mesh.ARRAY_TEX_UV2] = cells
		data[Mesh.ARRAY_INDEX] = order
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = look
		node.layers = Surroundings.SMALL
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.set_meta("low", Vector2(tile % 4 * part - n, tile / 4 * part - n) * spacing)
		node.set_meta("wide", part * spacing)
		_tiles.append(node)
		add_child(node)


func update(eye: Vector3) -> void:
	visible = eye.y < 14.0
	if not visible: return
	look.set_shader_parameter("eye", eye)
	# A tile over a street would draw nothing, but each of its corners would be asked in every frame.
	var here := Vector2(eye.x, eye.z)
	if here.distance_to(_asked) > STEP:
		_asked = here
		for node in _tiles: node.visible = _any(Rect2(here + node.get_meta("low"), Vector2.ONE * node.get_meta("wide")).grow(STEP + 1.0))
	for node in _tiles:
		var low: Vector2 = node.get_meta("low")
		var wide: float = node.get_meta("wide")
		node.custom_aabb = AABB(Vector3(eye.x + low.x - 0.8, -0.1, eye.z + low.y - 0.8), Vector3(wide + 1.6, 0.6, wide + 1.6))


func _any(at: Rect2) -> bool:
	var fine := Vector2(_green.get_size()) / _town.size
	var from := Vector2i(((at.position - _town.position) * fine).floor()).maxi(0)
	var to := Vector2i(((at.end - _town.position) * fine).ceil()).min(_green.get_size())
	for y in range(from.y, to.y): for x in range(from.x, to.x): if _green.get_pixel(x, y).r > 0.0: return true
	return false
