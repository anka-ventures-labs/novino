extends Node3D
## Tufts on lawns beyond the blades at one's feet: tufts.gdshader. Three rings of them, the farther the fewer and the wider (RINGS). Each is cut into tiles, of which those behind the eye and
## those without any lawn are not drawn. They move by nothing but the place of the eye, so nothing is built in play.

const Surroundings := preload("res://addons/anka_world/surroundings.gd")
## `span`: where they come, are all there, begin to go and are gone, metres. `spacing`: one stands in each square of so many metres. `tall`: the lowest and the highest. `blade`: how wide one is.
## `parts`: tiles from side to side. Most of what tufts cost are the corners of those that lie over streets and are nothing, so a tile is some ten to fifteen metres wide and not more.
## From some fifteen metres on one looks along a lawn and not down on it. What is seen there are the sides of tufts one behind the other, so far fewer of them close it.
const RINGS := [
	{"span": Vector4(3.0, 7.0, 13.0, 21.0), "spacing": 0.19, "tall": Vector2(0.038, 0.074), "blade": 0.013, "parts": 4},
	{"span": Vector4(12.0, 20.0, 26.0, 36.0), "spacing": 0.5, "tall": Vector2(0.045, 0.085), "blade": 0.019, "parts": 6},
	{"span": Vector4(25.0, 35.0, 44.0, 60.0), "spacing": 1.05, "tall": Vector2(0.055, 0.1), "blade": 0.034, "parts": 8}]
var looks: Array[ShaderMaterial] = []
## Metres the eye goes before it is asked anew which tiles have any lawn.
const STEP := 1.5
var _tiles: Array[Array] = []
## Where lawns are, in squares of a few metres, and what ground they cover.
var _green: Image
var _town: Rect2
## Where the eye was when each ring was asked.
var _asked: Array[Vector2] = []


## `like`: the material of the blades, planting/lawn.gd, whose maps and colours these take.
func setup(like: ShaderMaterial) -> void:
	var town: Vector4 = like.get_shader_parameter("town")
	_town = Rect2(town.x, town.y, town.z, town.w)
	_green = like.get_shader_parameter("lawn").get_image()
	for i in 2: _green.shrink_x2()
	for ring: Dictionary in RINGS:
		var look := ShaderMaterial.new()
		look.shader = preload("tufts.gdshader")
		for key in ["lawn", "town", "ground", "low", "high", "tinge", "drifts", "drifts_town"]:
			var value = like.get_shader_parameter(key)
			if value != null: look.set_shader_parameter(key, value)
		for key in ["span", "spacing", "tall", "blade"]: look.set_shader_parameter(key, ring[key])
		looks.append(look)
		_ring(look, ring.span, ring.spacing, ring.parts)


func _ring(look: ShaderMaterial, span: Vector4, spacing: float, parts: int) -> void:
	var reach := span.w
	var n := ceili(reach / spacing)
	var part := ceili(n * 2 / float(parts))
	var tiles := []
	_tiles.append(tiles)
	_asked.append(Vector2.INF)
	for tile in parts * parts:
		var at := PackedVector3Array()
		var uv := PackedVector2Array()
		var cells := PackedVector2Array()
		var order := PackedInt32Array()
		for i in part:
			for j in part:
				var c := Vector2(tile % parts * part + i - n, tile / parts * part + j - n)
				var off := c.length() * spacing
				if off > reach or off < span.x - 1.0: continue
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
		node.set_meta("low", Vector2(tile % parts * part - n, tile / parts * part - n) * spacing)
		node.set_meta("wide", part * spacing)
		tiles.append(node)
		add_child(node)


func update(eye: Vector3) -> void:
	visible = eye.y < 14.0
	if not visible: return
	for look in looks: look.set_shader_parameter("eye", eye)
	# A tile over a street would draw nothing, but each of its corners would be asked in every frame.
	# One ring in a picture is enough for anybody who walks or rides.
	var here := Vector2(eye.x, eye.z)
	for i in _tiles.size():
		var went := here.distance_to(_asked[i])
		if went < STEP: continue
		_asked[i] = here
		for node: MeshInstance3D in _tiles[i]:
			var over := Rect2(here + node.get_meta("low"), Vector2.ONE * node.get_meta("wide")).grow(STEP * 2.0)
			node.visible = _any(over)
			node.custom_aabb = AABB(Vector3(over.position.x, -0.1, over.position.y), Vector3(over.size.x, 0.6, over.size.y))
		if went < STEP * 1.5: return


func _any(at: Rect2) -> bool:
	var fine := Vector2(_green.get_size()) / _town.size
	var from := Vector2i(((at.position - _town.position) * fine).floor()).maxi(0)
	var to := Vector2i(((at.end - _town.position) * fine).ceil()).min(_green.get_size())
	for y in range(from.y, to.y): for x in range(from.x, to.x): if _green.get_pixel(x, y).r > 0.0: return true
	return false
