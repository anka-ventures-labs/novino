extends SubViewport
## Signs over shops as one picture, drawn once by the engine's own text: a row for each, eight times as wide as high. fronts.gd asks for it.
##
##   var boards := Boards.new()
##   add_child(boards)
##   var picture := await boards.draw([{"say": "CAFE", "under": "since 1998", "font": "lobster", "look": "box", "tones": ["7a1f1f", "fff4d6"]}, "BAKERY"], fonts)
##
## Whatever an entry does not say is chosen by its place in the list. The picture's alpha says how much of itself a spot shines at night: a box is lit from
## inside, letters shine alone, and a painted board only where a lamp reaches it.

const Threads := preload("../threads.gd")
const HIGH := 128
const WIDE := 1024
## Rows at the most: the picture is then 12,288 lines high, and graphics cards take 16,384. As many trades are in front.gdshaderinc.
const MOST := 96
## A board is rarely longer than this against its height, so writing keeps to the middle of its row.
const LONG := 4.6
const EDGE := 10
const LOOKS := ["box", "letters", "painted", "split", "banner"]
const TONES := [["a4161a", "fff3d9"], ["0b5d3b", "ffffff"], ["f2efe6", "b3161b"], ["123a6b", "ffe08a"], ["20201f", "f4c95d"], ["e9a917", "7a1010"], ["f6f4ee", "14532d"], ["6b2d5c", "fbe9f3"],
	["d9480f", "fff8ec"], ["0f4c5c", "f1faee"], ["ffffff", "1d3f8f"], ["3b2417", "ead7b7"], ["c2255c", "ffffff"], ["2b2d42", "edf2f4"]]


static func fonts(folder: String) -> Dictionary:
	var out := {}
	if not DirAccess.dir_exists_absolute(folder): return out
	for file in DirAccess.get_files_at(folder):
		var part := file.split(".")
		if part.size() != 3 or part[2] != "bin": continue
		var one := FontFile.new()
		one.data = FileAccess.get_file_as_bytes(folder.path_join(file))
		one.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		if not out.has(part[0]): out[part[0]] = {}
		out[part[0]][part[1]] = one
	for name in out:
		var row: Dictionary = out[name]
		# The part with the whole letters of Vietnamese comes first. Asked before it, the plain part sets such a letter together from a loose mark, on top of the other one.
		var first: FontFile = row.get("vietnamese", row.get("latin", row.values()[0]))
		var rest: Array[Font] = []
		for part in row:
			if row[part] != first: rest.append(row[part])
		first.fallbacks = rest
		out[name] = first
	return out


## What an entry becomes once every blank is filled in.
static func filled(entry: Variant, i: int, faces: Array, colours := TONES) -> Dictionary:
	var out: Dictionary = {"say": str(entry)} if entry is String else entry.duplicate()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([out.get("say", ""), i])
	if not out.has("look"): out.look = LOOKS[dice.randi() % LOOKS.size()]
	if not out.has("tones"): out.tones = colours[dice.randi() % colours.size()]
	if not out.has("font") and faces: out.font = faces[dice.randi() % faces.size()]
	return out


var tones: Array = TONES
var _light := false
# Between these two heights the ink of a board has to stay; menus have no such border.
var _room := Vector2(-INF, INF)
var _task := -1


func draw(rows: Array, faces: Dictionary) -> ImageTexture:
	size = Vector2i(WIDE, HIGH * rows.size())
	disable_3d = true
	render_target_update_mode = UPDATE_ALWAYS
	var pictures: Array[Image] = []
	# Twice: as the board looks, and how much each spot of it shines.
	for light in [false, true]:
		_light = light
		for child in get_children():
			remove_child(child)
			child.queue_free()
		_patch(Rect2(0, 0, WIDE, HIGH * rows.size()), Color.BLACK)
		for i in rows.size(): _board(filled(rows[i], i, faces.keys(), tones), i * HIGH, faces)
		for k in 2: await RenderingServer.frame_post_draw
		pictures.append(get_texture().get_image())
	render_target_update_mode = UPDATE_DISABLED
	# Twelve million spots and 60 MB for the longest list, so the game goes on meanwhile.
	var out: Array[ImageTexture] = [null]
	_task = WorkerThreadPool.add_task(func() -> void: out[0] = _shining(pictures[0], pictures[1]))
	while _task >= 0 and not WorkerThreadPool.is_task_completed(_task): await RenderingServer.frame_post_draw
	_wait()
	return out[0]


# How a board looks, and in its alpha how much each spot of it shines.
static func _shining(looks: Image, shines: Image) -> ImageTexture:
	looks.convert(Image.FORMAT_RGBA8)
	shines.convert(Image.FORMAT_R8)
	var data := looks.get_data()
	var shine := shines.get_data()
	for i: int in shine.size(): data[i * 4 + 3] = shine[i]
	var whole := Image.create_from_data(looks.get_width(), looks.get_height(), false, Image.FORMAT_RGBA8, data)
	whole.generate_mipmaps()
	return ImageTexture.create_from_image(whole)


func _wait() -> void:
	if _task >= 0: Threads.finish(_task)
	_task = -1


func _exit_tree() -> void: _wait()


## Menus and price lists, upright, below each other: {"title": "Menu", "lines": [["Coffee", "2.50"], ...], "tones": [ground, ink], "font": name}.
func menus(rows: Array, faces: Dictionary) -> ImageTexture:
	var tall := 480
	size = Vector2i(308, tall * rows.size())
	disable_3d = true
	render_target_update_mode = UPDATE_ALWAYS
	_light = false
	_room = Vector2(-INF, INF)
	var plain: Font = faces.get("be-vietnam-pro")
	for i in rows.size():
		var row: Dictionary = rows[i]
		var tones: Array = row.get("tones", [["26302a", "f3efe2"], ["f5f0e1", "8a1f17"], ["fbfaf5", "1d3f63"], ["7a1712", "ffe7a3"]][i % 4])
		var ink := Color(tones[1])
		_patch(Rect2(0, i * tall, 308, tall), Color(tones[0]))
		_write(row.title, Rect2(20, i * tall + 14, 268, 62), faces.get(row.get("font", faces.keys()[(i * 3 + 2) % faces.size()] if faces else "")), ink, 0.0)
		_patch(Rect2(20, i * tall + 82, 268, 3), ink)
		var step := minf(56.0, 380.0 / maxf(row.lines.size(), 1.0))
		for k in row.lines.size():
			var y: float = i * tall + 94 + k * step
			_write(row.lines[k][0], Rect2(20, y, 178, step * 0.8), plain, ink, 0.0, Color(0, 0, 0, 0), HORIZONTAL_ALIGNMENT_LEFT)
			_write(row.lines[k][1], Rect2(204, y, 84, step * 0.8), plain, ink, 0.0, Color(0, 0, 0, 0), HORIZONTAL_ALIGNMENT_RIGHT)
	for k in 2: await RenderingServer.frame_post_draw
	render_target_update_mode = UPDATE_DISABLED
	var image := get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _patch(at: Rect2, tone: Color, shines := 0.0) -> void:
	var one := ColorRect.new()
	one.position = at.position
	one.size = at.size
	one.color = Color(shines, shines, shines) if _light else tone
	add_child(one)


func _write(text: String, at: Rect2, face: Font, tone: Color, shines: float, edge := Color(0, 0, 0, 0), side := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if text == "": return
	var one := Label.new()
	one.text = text
	if face: one.add_theme_font_override("font", face)
	else: face = ThemeDB.fallback_font
	var tall := int(at.size.y * 0.86)
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	var high := maxi(8, int(tall * minf(1.0, at.size.x / maxf(wide, 1.0))))
	# A mark on a mark or a dot below can leave the row, and the next row covers it. Such writing is moved, and made smaller only if it is higher than the row.
	var room := _room + Vector2(EDGE, -EDGE) * (0.5 if edge.a > 0.0 else 0.0)
	var ink := _ink(text, face, high)
	while ink.y - ink.x > room.y - room.x and high > 8:
		high = mini(high - 1, int(high * (room.y - room.x) / (ink.y - ink.x)))
		ink = _ink(text, face, high)
	ink += Vector2.ONE * (at.position.y + maxf(0.0, at.size.y - face.get_height(high)) * 0.5)
	one.add_theme_font_size_override("font_size", high)
	one.add_theme_color_override("font_color", Color(shines, shines, shines) if _light else tone)
	if edge.a > 0.0:
		one.add_theme_constant_override("outline_size", EDGE)
		one.add_theme_color_override("font_outline_color", Color(shines, shines, shines) if _light else edge)
	one.horizontal_alignment = side
	one.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	one.position = at.position + Vector2(0.0, clampf(0.0, room.x - ink.x, maxf(room.x - ink.x, room.y - ink.y)))
	one.size = at.size
	add_child(one)


# The highest and the lowest spot of a line's ink, from the top of the line. What a face says of its own height does not hold for marks.
static func _ink(text: String, face: Font, high: int) -> Vector2:
	var line := TextLine.new()
	line.add_string(text, face, high)
	var server := TextServerManager.get_primary_interface()
	var out := Vector2(INF, -INF)
	for one in server.shaped_text_get_glyphs(line.get_rid()):
		if not one.font_rid.is_valid(): continue
		var tall: float = server.font_get_glyph_size(one.font_rid, Vector2i(one.font_size, 0), one.index).y
		if tall <= 0.0: continue
		var top: float = one.offset.y + server.font_get_glyph_offset(one.font_rid, Vector2i(one.font_size, 0), one.index).y
		out = Vector2(minf(out.x, top), maxf(out.y, top + tall))
	return out + Vector2.ONE * line.get_line_ascent() if out.x < out.y else Vector2.ZERO


func _board(row: Dictionary, y: float, faces: Dictionary) -> void:
	var ground := Color(row.tones[0])
	var ink := Color(row.tones[1])
	var face: Font = faces.get(row.get("font", ""))
	var half := HIGH * LONG * 0.5
	var middle := Rect2(WIDE * 0.5 - half + 14, y + 8, half * 2 - 28, HIGH - 16)
	var under: String = row.get("under", "")
	var main := Rect2(middle.position, Vector2(middle.size.x, middle.size.y * (0.68 if under else 1.0)))
	var small := Rect2(middle.position + Vector2(0, middle.size.y * 0.69), Vector2(middle.size.x, middle.size.y * 0.29))
	var plain: Font = faces.get("be-vietnam-pro")
	# The wall shows a row from the fourth line to the fourth from the end (front.gdshaderinc), and a painted board has a stripe above and below.
	_room = Vector2(y, y + HIGH) + Vector2(1, -1) * (10.0 if row.look == "painted" else 4.0)
	match row.look:
		"box":
			_patch(Rect2(0, y, WIDE, HIGH), ground, 0.55)
			_patch(Rect2(0, y, WIDE, 5), ground.darkened(0.45), 0.1)
			_patch(Rect2(0, y + HIGH - 5, WIDE, 5), ground.darkened(0.45), 0.1)
			_write(row.say, main, face, ink, 1.0)
			_write(under, small, plain, ink, 0.9)
		"letters":
			_patch(Rect2(0, y, WIDE, HIGH), ground, 0.03)
			_write(row.say, main, face, ink, 1.0, ground.darkened(0.5))
			_write(under, small, plain, ink.darkened(0.15), 0.25)
		"painted":
			_patch(Rect2(0, y, WIDE, HIGH), ground, 0.0)
			_patch(Rect2(0, y + 5, WIDE, 4), ink, 0.0)
			_patch(Rect2(0, y + HIGH - 9, WIDE, 4), ink, 0.0)
			_write(row.say, main, face, ink, 0.0)
			_write(under, small, plain, ink, 0.0)
		"split":
			var wide := HIGH * 0.95
			_patch(Rect2(0, y, WIDE, HIGH), ground, 0.4)
			_patch(Rect2(0, y, WIDE * 0.5 - half + wide, HIGH), ink, 0.55)
			_write(str(row.say).left(1), Rect2(WIDE * 0.5 - half, y + 4, wide, HIGH - 8), face, ground, 0.8)
			_write(row.say, Rect2(main.position + Vector2(wide, 0), main.size - Vector2(wide, 0)), face, ink, 0.9)
			_write(under, Rect2(small.position + Vector2(wide, 0), small.size - Vector2(wide, 0)), plain, ink, 0.7)
		_:
			_patch(Rect2(0, y, WIDE, HIGH), ground, 0.02)
			_patch(Rect2(0, y + HIGH * 0.72, WIDE, HIGH * 0.28), ink, 0.02)
			_write(row.say, Rect2(middle.position - Vector2(0, 4), Vector2(middle.size.x, HIGH * 0.68)), face, ink, 0.02, ground.darkened(0.35))
			_write(under, Rect2(Vector2(middle.position.x, y + HIGH * 0.74), Vector2(middle.size.x, HIGH * 0.24)), plain, ground, 0.02)
