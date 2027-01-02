extends RefCounted
## Places of the story that look like what the story calls them. The names of shops are dealt out over the town by one number each (shopfronts.gd, row_of()), and the dealer
## knows nothing of the story: My's café was a housewares shop. data/novino/story_places.json says for each place which shop wears which name of the list, which board hangs
## there besides with the place's own name, and what stands before it. A shop with a name has the trade, the room and the light that go with it, for the same number gives all four.
##
## shopfronts.gd calls wear() before the first front is drawn and puts out the `sets`, landmarks.gd calls build() for boards, awnings and the rest. Everything here is given in a
## frame: that of a shop by its strip (`by`), or a point and a turn (`at`, `turn`). In it x runs to the right as one looks at it, z towards whoever looks, in metres.

const Shapes := preload("res://addons/anka_world/props/shapes.gd")
const Brands := preload("brands.gd")
const DATA := "res://data/novino/story_places.json"
const FIELDS := 20
## The list of names as it is now cannot grow without every shop of the town getting another one.
static var _said := {}


static func said() -> Dictionary:
	if _said.is_empty(): _said = JSON.parse_string(FileAccess.get_file_as_string(DATA)).places
	return _said


## anka_dice() of front.gdshaderinc: below the share of open shops, a shop is lit.
static func dice(x: float, y: float) -> float:
	var q := Vector3(fposmod(x * 0.1031, 1.0), fposmod(y * 0.1030, 1.0), fposmod(x * 0.0973, 1.0))
	q += Vector3.ONE * q.dot(Vector3(q.y, q.z, q.x) + Vector3.ONE * 33.33)
	return fposmod((q.x + q.y) * q.z, 1.0)


## A number that gives a shop this row of the list, and lets it be open among the first and close among the last. `which` is one of several that do, so that neighbours have rooms
## of their own.
static func number(row: int, rows: int, which := 0) -> float:
	var good: Array[float] = []
	for step in range(10, 91, 2):
		for third in 3:
			var one: float = PackedFloat32Array([((row + step / 100.0) / (rows * 0.9999) + third) / 3.0])[0]
			# The second throw is for a shutter: whether it is up.
			if dice(one * 613.0, one * 271.0 + 1.0) < 0.45 and dice(one * 431.0, 6.0) < 0.45: good.append(one)
	return good[which * 7 % good.size()] if good else PackedFloat32Array([((row + 0.5) / (rows * 0.9999)) / 3.0])[0]


## Gives the shops of the story their names. What a shop throws on the paving asks the same number, hence the answer: the old number in ten thousandths to the new one and its kind.
static func wear(fronts, words: Array) -> Dictionary:
	var names := words.map(func(word): return word.say)
	var changed := {}
	# Taken out and put back, or writing into it would copy all strips of the town.
	var records: PackedFloat32Array = fronts._records
	fronts._records = PackedFloat32Array()
	for id: String in said():
		for shop: Dictionary in said()[id].get("shops", []):
			var k := int(shop.strip) * FIELDS
			if k >= records.size() or Vector2(records[k + 3] + records[k] * records[k + 16] * 0.5, records[k + 11] + records[k + 8] * records[k + 16] * 0.5).distance_to(Vector2(shop.at[0], shop.at[1])) > 1.0:
				push_warning("%s: the town was built anew and strip %d is another wall. See data/novino/story_places.json." % [id, shop.strip])
				continue
			var row := names.find(shop.name)
			if row < 0:
				push_warning("%s: no shop of the town is called %s" % [id, shop.name])
				continue
			var was := records[k + 19]
			records[k + 19] = number(row, words.size(), int(shop.get("which", 0)))
			if shop.has("kind"): records[k + 12] = fronts.index.kinds.find(shop.kind)
			changed[roundi(was * 10000.0)] = {"at": Vector2(shop.at[0], shop.at[1]), "seed": records[k + 19], "kind": records[k + 12], "palette": records[k + 13]}
		if said()[id].has("hollow"): _hollow(records, id, said()[id].hollow)
	fronts._records = records
	return changed


## Lamps for places that the town leaves dark, as rows of data/ground/set.json by kind. furniture.gd adds them to those of the town, so they cost what any street lamp does: nothing for
## being there, since only the sixteen nearest to the eye are real lights.
static func lamps() -> Dictionary:
	var out := {}
	for id: String in said():
		for row: Array in said()[id].get("lamps", []):
			if not out.has(row[0]): out[row[0]] = []
			out[row[0]].append([row[1], said()[id].base, row[2], deg_to_rad(row[3])])
	return out


## Makes room for a hall behind a front (lobby.gd). The town has walls in there that nobody saw. Every strip keeps its number, for others count on it: `gone` ones are nothing wide, and of
## those under `up` the lowest storeys go, as many as it says. `around`: x, z and metres, so that a town built anew is noticed.
static func _hollow(records: PackedFloat32Array, id: String, how: Dictionary) -> void:
	for row: Array in how.gone + how.up:
		for strip in range(int(row[0]), int(row[1]) + 1):
			var k := strip * FIELDS
			if k >= records.size() or Vector2(records[k + 3], records[k + 11]).distance_to(Vector2(how.around[0], how.around[1])) > how.around[2]:
				push_warning("%s: the town was built anew and strip %d is another wall. See data/novino/story_places.json." % [id, strip])
				return
	for row: Array in how.gone:
		for strip in range(int(row[0]), int(row[1]) + 1):
			records[strip * FIELDS + 16] = 0.0
			records[strip * FIELDS + 17] = 0.0
			# The trims round a cell keep their size however small the cell is: out of sight with them.
			records[strip * FIELDS + 7] -= 90.0
	for row: Array in how.up:
		for strip in range(int(row[0]), int(row[1]) + 1):
			var k := strip * FIELDS
			records[k + 7] += row[2] * records[k + 17]
			records[k + 14] -= row[2]
			# What stands in a cell comes from its storey: those that stay look as before.
			records[k + 19] += row[2] * 0.61803


## Where something of a place stands.
static func frame(fronts, row: Dictionary, height := 0.0) -> Transform3D:
	var at: Transform3D
	if row.has("by"): at = load("res://place/shopfronts.gd").place(fronts, int(row.by))
	else: at = Transform3D(Basis(Vector3.UP, deg_to_rad(row.get("turn", 0.0))), Vector3(row.at[0], 0.0, row.at[1]))
	at.origin.y = height
	return at * Transform3D(Basis(Vector3.UP, deg_to_rad(row.get("about", 0.0))), Vector3(row.get("x", 0.0), 0.0, row.get("z", 0.0)))


## Boards, awnings and what else has to be made, one mesh for each place and one for all that is written there. `marks` is landmarks.gd.
static func build(marks: Node3D) -> void:
	if not marks.main.parts.has("finish"): return
	var fronts = marks.main.parts.finish.fronts
	for id: String in said():
		var s := Shapes.new()
		var lit := Shapes.new()
		for row: Dictionary in said()[id].get("made", []):
			var ground: float = row.get("base", 0.0)
			var f := frame(fronts, row, ground)
			match row.make:
				"sign": _sign(f, row, s, lit)
				"awning": _awning(f, row, s)
				"glow": marks.porch.window(f * Transform3D(Basis(), Vector3(0, row.middle, 0)), Vector2(row.wide, row.high), Color(row.light), row.throws)
				"basin": _basin(marks, id, f, row, s)
				"pier": _pier(marks, id, f, row, s)
				"seat": _seat(marks, id, f, s)
		if lit.triangles():
			var board := MeshInstance3D.new()
			board.name = "signs " + id
			board.mesh = ArrayMesh.new()
			lit.add_to(board.mesh, marks.signs)
			_hang(marks, board)
			marks.made["signs " + id] = board
		if s.triangles() == 0: continue
		var mesh := ArrayMesh.new()
		s.add_to(mesh, marks.ware)
		var node := MeshInstance3D.new()
		node.name = "story " + id
		node.mesh = mesh
		node.visibility_range_end = 400.0
		marks.add_child(node)
		marks.made["story " + id] = node


static func _tone(c: String, rough: float) -> Color:
	var tone := Color(c)
	tone.a = rough
	return tone


# A material that shines in the evening, as landmarks.gd lights its own.
static func _lamp(marks: Node3D, tone: String, much: float, day := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tone)
	mat.roughness = 0.5
	mat.emission_enabled = true
	mat.emission = Color(tone)
	mat.set_meta("full", much)
	mat.set_meta("day", day)
	marks.glows.append(mat)
	return mat


## A board with a name: `wide`, `high`, its middle at `middle` above the ground, `thick`. `lines` are [text, height of a capital, metres up from the middle of the board and, if it is not in the
## middle, to the right of it], `font` one of assets/finish/common/fonts. What shines at night is the letters, or with `box` the face, as of a box with lamps in it. `both` writes on the back
## as well. `emblems`: those of brands.gd on it, {"name", "x", "y", "high"}, `dark` for one that does not shine. `rim`: a line round the face, [colour, how broad].
static func _sign(f: Transform3D, row: Dictionary, s: Shapes, lit: Shapes) -> void:
	var thick: float = row.get("thick", 0.08)
	s.bar(f * Transform3D(Basis(), Vector3(0, row.middle, 0)), Vector3(row.wide, row.high, thick), _tone(row.get("frame", row.panel), 0.5), 0.008)
	var box: bool = row.get("box", false)
	var bright: float = row.get("bright", 1.6)
	var ink := Brands.tone(row.ink, 0.0 if box else bright)
	var sheet := Brands.tone(row.panel, bright if box else 0.0)
	var deep := 0.012 if box else 0.03
	for side in [1.0, -1.0] if row.get("both", false) else [1.0]:
		var face := f * Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(0, row.middle, side * (thick * 0.5 + 0.004)))
		var size := Vector2(row.wide - 0.05, row.high - 0.05)
		if row.has("rim"):
			Brands.panel(lit, face, Vector2.ZERO, size, Brands.tone(row.rim[0], bright * 0.5), Brands.tone(row.rim[0], bright * 0.5))
			size -= Vector2.ONE * row.rim[1] * 2.0
			face = face.translated_local(Vector3(0, 0, 0.006))
		Brands.panel(lit, face, Vector2.ZERO, size, sheet, sheet)
		for line: Array in row.lines:
			var x: float = line[3] if line.size() > 3 else 0.0
			Brands.words(lit, face, line[0], row.get("font", "be-vietnam-pro"), Vector2(x, line[2]), line[1], ink, size.x * 0.96 - absf(x) * 2.0, deep)
		for one: Dictionary in row.get("emblems", []):
			Brands.emblem(lit, face, one.name, Vector2(one.x, one.get("y", 0.0)), one.high, func(c: String) -> Color: return Brands.tone(c, 0.0 if one.get("dark", false) else bright * 0.8), deep)


static func _hang(marks: Node3D, node: MeshInstance3D) -> void:
	node.visibility_range_end = 160.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.add_child(node)


## Canvas on a frame: `wide`, from `high` at the wall down to `low` at its edge `out` metres away, in stripes of two `tones`, with a strip that hangs from the edge.
static func _awning(f: Transform3D, row: Dictionary, s: Shapes) -> void:
	var many := maxi(roundi(row.wide / row.get("stripe", 0.28)), 1)
	var step: float = row.wide / many
	var fall: float = row.get("fall", 0.2)
	var out: float = row.out
	for i in many:
		var outline := PackedVector2Array([Vector2(out, row.low), Vector2(out, row.low - fall), Vector2(out - 0.01, row.low - fall), Vector2(out - 0.01, row.low - 0.014), Vector2(0.0, row.high - 0.014), Vector2(0.0, row.high)])
		s.plate(f * Transform3D(Basis(), Vector3((i + 0.5) * step - row.wide * 0.5, 0, 0)), outline, step, _tone(row.tones[i % row.tones.size()], 0.92), 0.0, 10.0)
	var steel := _tone("3a3d3f", 0.45)
	for x in [-row.wide * 0.5 + 0.04, 0.0, row.wide * 0.5 - 0.04]:
		s.tube(PackedVector3Array([f * Vector3(x, row.high - 0.03, 0.0), f * Vector3(x, row.low - 0.03, out - 0.02)]), PackedFloat32Array([0.013]), 6, steel)
		s.tube(PackedVector3Array([f * Vector3(x, row.low - 0.25, 0.0), f * Vector3(x, row.low - 0.03, out - 0.02)]), PackedFloat32Array([0.011]), 6, steel)
	s.tube(PackedVector3Array([f * Vector3(-row.wide * 0.5, row.low - 0.03, out - 0.02), f * Vector3(row.wide * 0.5, row.low - 0.03, out - 0.02)]), PackedFloat32Array([0.014]), 6, steel)


## A round basin of stone with water in it and a bowl on a stem: `reach` is its outer radius.
static func _basin(marks: Node3D, id: String, f: Transform3D, row: Dictionary, s: Shapes) -> void:
	var r: float = row.reach
	var stone := _tone(row.get("tone", "c9c5bb"), 0.7)
	var up := f * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
	s.turned(up, PackedVector2Array([Vector2(r, 0.0), Vector2(r, 0.1), Vector2(r - 0.08, 0.12), Vector2(r - 0.08, 0.4), Vector2(r, 0.44), Vector2(r, 0.52), Vector2(r - 0.42, 0.52), Vector2(r - 0.42, 0.1), Vector2(0.0, 0.1)]), 40, stone)
	s.turned(up, PackedVector2Array([Vector2(0.5, 0.1), Vector2(0.42, 0.5), Vector2(0.2, 0.7), Vector2(0.16, 1.25), Vector2(0.3, 1.38), Vector2(r * 0.36, 1.62), Vector2(r * 0.38, 1.7), Vector2(r * 0.34, 1.7), Vector2(0.0, 1.5)]), 28, stone)
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = r - 0.41
	disc.bottom_radius = r - 0.41
	disc.height = 0.01
	disc.radial_segments = 40
	disc.rings = 0
	water.mesh = disc
	# Lamps under the water from dusk till dawn. What they throw goes up: on the bowl, the falling water and whoever stands beside it. The rim keeps it from the paving.
	var mat := _lamp(marks, "1d3a3e", 0.5)
	mat.set_meta("night", 1.0)
	marks.porch.under(f.origin + Vector3.UP * 0.45, 9.0, Color("cfeaf0"), row.get("throws", 2.0))
	mat.roughness = 0.06
	mat.metallic_specular = 0.6
	water.material_override = mat
	water.transform = f * Transform3D(Basis(), Vector3(0, 0.4, 0))
	_hang(marks, water)
	# A thin sheet falls from the rim of the bowl.
	var fall := MeshInstance3D.new()
	var skirt := CylinderMesh.new()
	skirt.top_radius = r * 0.38
	skirt.bottom_radius = r * 0.43
	skirt.height = 1.28
	skirt.radial_segments = 32
	skirt.cap_top = false
	skirt.cap_bottom = false
	fall.mesh = skirt
	var wet := ShaderMaterial.new()
	wet.shader = preload("fall.gdshader")
	fall.material_override = wet
	fall.transform = f * Transform3D(Basis(), Vector3(0, 1.05, 0))
	_hang(marks, fall)
	marks.solid("story " + id, f.origin, Vector3(r * 1.7, 1.2, r * 1.7), f.basis.get_euler().y)
	marks.solid("story " + id + " across", f.origin, Vector3(r * 1.7, 1.2, r * 1.7), f.basis.get_euler().y + PI / 4)


## A square pillar of a gate with a cap: `wide` and `high`. `ball`: one of this colour on the cap, [colour, radius]. `band`: a painted ring below it, [colour, height, how high].
static func _pier(marks: Node3D, id: String, f: Transform3D, row: Dictionary, s: Shapes) -> void:
	var wide: float = row.wide
	var high: float = row.high
	var body := _tone(row.get("tone", "d8d2c4"), 0.75)
	var trim := _tone(row.get("trim", "b9b1a0"), 0.7)
	s.bar(f * Transform3D(Basis(), Vector3(0, high * 0.5, 0)), Vector3(wide, high, wide), body, 0.01)
	s.bar(f * Transform3D(Basis(), Vector3(0, 0.25, 0)), Vector3(wide + 0.1, 0.5, wide + 0.1), trim, 0.015)
	s.bar(f * Transform3D(Basis(), Vector3(0, high + 0.06, 0)), Vector3(wide + 0.18, 0.12, wide + 0.18), trim, 0.02)
	if row.has("band"): s.bar(f * Transform3D(Basis(), Vector3(0, row.band[1], 0)), Vector3(wide + 0.04, row.band[2], wide + 0.04), _tone(row.band[0], 0.55), 0.006)
	if row.has("ball"):
		var r: float = row.ball[1]
		var round_ := PackedVector2Array([Vector2(r * 0.9, 0.0), Vector2(r * 0.55, 0.06)])
		for i in 9: round_.append(Vector2(cos(-1.0 + 2.5708 * i / 8.0) * r, 0.05 + r * (0.84 + sin(-1.0 + 2.5708 * i / 8.0))))
		s.turned(f * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, high + 0.12, 0)), round_, 20, _tone(row.ball[0], 0.25))
	marks.solid("story %s %.1f" % [id, f.origin.x], f.origin, Vector3(wide, high, wide), f.basis.get_euler().y)


## A bench of ground stone with a back, as they stand in school yards. Whoever sits looks along z.
static func _seat(marks: Node3D, id: String, f: Transform3D, s: Shapes) -> void:
	var stone := _tone("b9b4a8", 0.45)
	s.bar(f * Transform3D(Basis(), Vector3(0, 0.42, 0)), Vector3(1.4, 0.07, 0.42), stone, 0.012)
	for x in [-0.48, 0.48]: s.bar(f * Transform3D(Basis(), Vector3(x, 0.19, 0)), Vector3(0.12, 0.38, 0.36), stone, 0.01)
	s.bar(f * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.68, -0.2)), Vector3(1.4, 0.4, 0.06), stone, 0.012)
	for x in [-0.48, 0.48]: s.bar(f * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(x, 0.45, -0.18)), Vector3(0.1, 0.16, 0.07), stone, 0.005)
	marks.solid("story %s %.1f" % [id, f.origin.z], f.origin, Vector3(1.4, 0.9, 0.5), f.basis.get_euler().y)
