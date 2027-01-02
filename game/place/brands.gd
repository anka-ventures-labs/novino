extends RefCounted
## Signs of the made-up firms, schools and estates of Novino (docs/PARODY_SIGNS.md): panels, emblems and letters, all of one sign in one mesh and so one draw.
##
## The emblems are triangles in data/novino/emblems.json, which tools/emblems.py draws. What hangs where stands in data/novino/brands.json:
##   `instead`   other numbers for a row of data/landmarks.json, which belongs to the Hanoi project (ocp1.lock.json) and stays as it is
##   `rows`      more rows, made like those there
##   `numbers`   what the towers are called instead
##   `grounds`   what the boards of schools say, by where they stand (grounds.gd)
## Every name in it comes from the table of names (docs/NAMES.md).
##
## A frame has x to the right as one looks at a sign, y up, z towards whoever looks. Colours are as they look. The alpha of a colour belongs to the material: with sign.gdshader it is how much
## a patch shines, a quarter for each step of one, and with ware.gdshader how rough it is, where 0.25 is bare metal.

const Shapes := preload("res://addons/anka_world/props/shapes.gd")
const Boards := preload("res://addons/anka_world/fronts/boards.gd")
const FONTS := "res://assets/finish/common/fonts"
## In a pane of glass or a wall of stone nothing is set deeper than this.
const DEEP := 0.03
const METAL := 0.25
static var _book := {}
static var _emblems := {}
static var _fonts := {}


static func book() -> Dictionary:
	if _book.is_empty(): _book = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/brands.json"))
	return _book


static func emblem_of(name: String) -> Dictionary:
	if _emblems.is_empty(): _emblems = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/emblems.json"))
	return _emblems[name]


static func font(name: String) -> Font:
	if _fonts.is_empty(): _fonts = Boards.fonts(FONTS)
	return _fonts.get(name)


static func tone(c: String, shine: float) -> Color:
	var out := Color(c)
	out.a = clampf(shine * 0.25, 0.0, 1.0)
	return out


static func metal(c: String) -> Color:
	var out := Color(c)
	out.a = METAL
	return out


## A flat rectangle round `middle`, from one colour above to another below.
static func panel(s: Shapes, f: Transform3D, middle: Vector2, size: Vector2, above: Color, below: Color) -> void:
	var h := size * 0.5
	var out := f.basis.z.normalized()
	var k := s.points.size()
	for p in [[-1, 1, above], [1, 1, above], [1, -1, below], [-1, -1, below]]:
		s._corner(f * Vector3(middle.x + p[0] * h.x, middle.y + p[1] * h.y, 0.0), out, p[2], Vector2(p[0], p[1]) * h)
	s.indices.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## An emblem `high` metres high with its middle in `at`. `paint` gives the colour of each patch its alpha: tone() or metal(). `one`: all of it in this colour, as if cut out of one sheet.
static func emblem(s: Shapes, f: Transform3D, name: String, at: Vector2, high: float, paint: Callable, deep := DEEP, one := "") -> void:
	var what := emblem_of(name)
	var out := f.basis.z.normalized()
	var box: Array = what.box
	var k: float = high / (box[3] - box[1])
	var middle := Vector2(box[0] + box[2], box[1] + box[3]) * 0.5
	var spot := func(x: float, y: float, z: float) -> Vector3: return f * Vector3(at.x + (x - middle.x) * k, at.y + (y - middle.y) * k, z)
	for face: Dictionary in what.faces:
		var c: Color = paint.call(one if one else face.tone)
		var known := {}
		var three: Array = face.triangles
		for i in range(0, three.size(), 3):
			# Front faces wind clockwise here.
			for j in [0, 2, 1]:
				var p := int(three[i + j])
				if not known.has(p): known[p] = s._corner(spot.call(what.points[2 * p], what.points[2 * p + 1], deep), out, c, Vector2(what.points[2 * p], what.points[2 * p + 1]) * k)
				s.indices.append(known[p])
	if deep <= 0.0: return
	# The edge all round, in the colour of the patch that is lowest in the list.
	var edge: Color = paint.call(one if one else what.faces[0].tone)
	for ring: Array in what.rims:
		var n := ring.size() / 2
		for i in n:
			var j := (i + 1) % n
			var a := Vector2(ring[2 * i], ring[2 * i + 1])
			var b := Vector2(ring[2 * j], ring[2 * j + 1])
			var way := (b - a).normalized()
			var side := (f.basis * Vector3(way.y, -way.x, 0.0)).normalized()
			var first := s.points.size()
			for p in [[a, deep], [b, deep], [b, 0.0], [a, 0.0]]: s._corner(spot.call(p[0].x, p[0].y, p[1]), side, edge, Vector2.ZERO)
			s.indices.append_array([first, first + 2, first + 1, first, first + 3, first + 2])


## How wide an emblem is if it is one metre high.
static func wide(name: String) -> float:
	var box: Array = emblem_of(name).box
	return (box[2] - box[0]) / (box[3] - box[1])


static func text(say: String, name: String, high: float, deep := DEEP, step := 1.5) -> TextMesh:
	var mesh := TextMesh.new()
	mesh.text = say
	if font(name): mesh.font = font(name)
	mesh.font_size = 64
	# A capital has some seven tenths of the size of its font.
	mesh.pixel_size = high / (64.0 * 0.7)
	# Steps of a hundredth of a metre on a curve, not of three thousandths: a name had 7,000 triangles.
	mesh.curve_step = step
	mesh.depth = deep
	return mesh


## Puts a mesh of letters into the sign.
static func set_in(s: Shapes, f: Transform3D, mesh: TextMesh, c: Color) -> void:
	var data := mesh.get_mesh_arrays()
	if data.is_empty() or data[Mesh.ARRAY_VERTEX] == null: return
	var k := s.points.size()
	var turn := f.basis.inverse().transposed()
	var paint := c.srgb_to_linear()
	for p: Vector3 in data[Mesh.ARRAY_VERTEX]: s.points.append(f * p)
	for n: Vector3 in data[Mesh.ARRAY_NORMAL]: s.normals.append((turn * n).normalized())
	for i in data[Mesh.ARRAY_VERTEX].size():
		s.colors.append(paint)
		s.uvs.append(Vector2.ZERO)
	if data[Mesh.ARRAY_INDEX]: for i: int in data[Mesh.ARRAY_INDEX]: s.indices.append(k + i)
	else: for i in data[Mesh.ARRAY_VERTEX].size(): s.indices.append(k + i)


## A line of letters whose capitals are `high` and have their middle in `at`, no wider than `most`. By the capitals, whatever hangs below or stands above them.
static func words(s: Shapes, f: Transform3D, say: String, name: String, at: Vector2, high: float, c: Color, most := INF, deep := DEEP) -> void:
	var mesh := text(say, name, high, deep)
	var bare := text("H", name, high, deep)
	var box := mesh.get_aabb()
	var foot := bare.get_aabb()
	var k := minf(1.0, most / maxf(box.size.x, 0.001))
	set_in(s, f * Transform3D(Basis.from_scale(Vector3(k, k, 1.0)), Vector3(at.x - box.get_center().x * k, at.y - foot.get_center().y * k, deep * 0.5)), mesh, c)


## Everything that a sign says it has: see `parts` in data/novino/brands.json. What is of `metal` goes into `stone`, the mesh of the thing it is on, and costs no draw at all.
static func put(f: Transform3D, parts: Array, lit: Shapes, stone: Shapes = null) -> void:
	for part: Dictionary in parts:
		var into := stone if part.get("metal", false) else lit
		var shine: float = part.get("shine", 0.0)
		var paint := metal if part.get("metal", false) else func(c: String) -> Color: return tone(c, shine)
		var at := Vector2(part.at[0], part.at[1])
		var g := f * Transform3D(Basis(), Vector3(0, 0, part.get("z", 0.0)))
		if part.has("panel"): panel(into, g, at, Vector2(part.panel[0], part.panel[1]), paint.call(part.tones[0]), paint.call(part.tones[-1]))
		elif part.has("emblem"): emblem(into, g, part.emblem, at, part.high, paint, part.get("deep", DEEP), part.get("tone", ""))
		else: words(into, g, part.say, part.get("font", "be-vietnam-pro"), at, part.high, paint.call(part.tone), part.get("wide", INF), part.get("deep", DEEP))
