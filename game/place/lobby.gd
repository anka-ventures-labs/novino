extends Node3D
## The lobby of the TechnoPark, behind the glass of its west entrance. Mission M10 is played in it, and anybody may walk in from the plaza at any hour: nothing is loaded behind a picture.
## tools/lobby.py draws it and bakes its light. Here it gets its glass, its doors, the gates, the hour of the day and its people.
##
##   lobby.setup(main)            once, after the town is there. main calls think(), step(), lit() and fill()
##   lobby.spot(x, z, y)          a place in the lobby's own frame (data/novino/lobby.json), in the town
##   lobby.opened                 the guard has let the player through: the wide gate opens for them too
##
## What goes on in here it reads from the story: Long and his investors are upstairs as long as M10 lasts, the gate is open once the guard has seen the badge, and the screen shows what the
## projector was given.
##
## What it costs: from NEAR metres on there is one sheet behind the glass, and footing knows two floors more. Walls and furniture are told to footing only while somebody is close, for
## everybody in town asks that list with every step.

const DATA := "res://data/novino/lobby.json"
const BOOK := "res://assets/lobby/lobby.bin"
const Actor := preload("res://place/actor.gd")
const Things := preload("res://place/things.gd")
const Faces := preload("res://place/faces.gd")
const Boards := preload("res://addons/anka_world/fronts/boards.gd")
const Shelter := preload("res://addons/anka_world/weather/shelter.gd")
const Threads := preload("res://addons/anka_world/threads.gd")
const Web := preload("res://web.gd")
const Look := preload("lobby.gdshader")
const Pane := preload("pane.gdshader")
const Far := preload("lobby_far.gdshader")
## Metres from the eye to the door: when the file is read, when the room itself stands there, when its walls count, and when its people are there and move.
const READ := 240.0
const NEAR := 130.0
const WALLS := 70.0
const PEOPLE := 38.0
## The colour of the lamps, how strong they are at night, and by day as a share of the light outdoors.
const LAMPS := Vector3(1.0, 0.93, 0.82)
const AT_NIGHT := 0.62
const BY_DAY := 1.9
## The moon throws shadows only at the full level of detail, so it would shine through the roof. It does not light this layer, which nothing else is on.
const INDOORS := 1 << 13
## Seconds in which a door or a gate opens.
const OPENS := 0.75
## Who works and waits here, in the lobby's frame: who of the company of the street, what they wear, where, how far turned from looking out at the plaza (degrees to their left), what they do.
## `high` is the seat of what they sit on.
const STAFF := [
	{"id": "desk", "role": "street_f2", "outfit": "villa_white", "at": [4.9, -6.98], "turn": 0.0, "sits": "chair", "high": 0.47},
	{"id": "clerk", "role": "street_m5", "outfit": "street_shirt", "at": [8.05, -6.85], "turn": 20.0},
	{"id": "reads", "role": "street_f6", "outfit": "street_shirt", "at": [10.22, -2.2], "turn": 90.0, "sits": "chair", "high": 0.43},
	{"id": "waits", "role": "street_m4", "outfit": "street_knit", "at": [-4.15, -8.75], "turn": 168.0},
	{"id": "talks", "role": "street_f1", "outfit": "street_knit", "at": [-3.35, -8.35], "turn": -130.0},
	{"id": "guard", "role": "bql_guard", "at": [-0.85, -4.3], "turn": 0.0, "does": "arms_crossed"}]
## The investors on the chairs upstairs, by the number of the chair.
const GUESTS := [["street_m1", 1], ["street_f4", 2], ["street_m7", 4], ["street_m2", 7], ["street_f5", 9], ["street_m5", 10]]
const LONG := [-2.4, -15.95]
## The steps of the story in which the pitch upstairs goes on.
const PITCH := ["swap_usb", "exit_plaza"]
# What Nam's stick shows, one after the other and round again: a slide of the story's, or the invoice (-1). And for how many seconds.
const INVOICE := Color("b9bcb4")
const REEL := [[0, 4.0], [-1, 7.0], [1, 5.5], [2, 5.5]]

var main
var data := {}
## The wide gate opens for whoever comes from the plaza.
var opened := false
var built := false
## How far the doors and the wide gate are open, 0 to 1.
var door := 0.0
var gate := 0.0
var people := {}
var _turn := 0
# Seconds since each of them moved last.
var _waits := PackedFloat32Array()
var _frame := Transform3D()
var _back := Transform3D()
var _walls := {}
var _steps := []
var _there := false
var _room: Node3D
var _far: MeshInstance3D
var _task := -1
var _book := {}
var _prep: Array[Callable] = []
var _left: Array[Callable] = []
var _tones: Array[ShaderMaterial] = []
var _leaves: Array[Node3D] = []
var _flaps: Array[Node3D] = []
var _lamps: Array[Light3D] = []
var _screen: Node3D
var _slide := ""
var _pages: Array[Node3D] = []
var _page := 0
var _stays := 0.0
var _pitch := false
var _away := INF
var _light := {}
var _said := {}
## What the screen shows as one colour, and the light that it throws on faces.
var _glare := Vector3.ZERO
var _beam: SpotLight3D
var _asks := 0.0
var _step := ""
var _headless := DisplayServer.get_name() == "headless"


func setup(place) -> void:
	main = place
	name = "Lobby"
	_waits.resize(16)
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_frame = Transform3D(Basis(Vector3.UP, data.here.turn), Vector3(data.here.at[0], data.here.at[1], data.here.at[2]))
	_back = _frame.affine_inverse()
	transform = _frame
	_tell()
	if _headless: return
	_far = _sheet(Vector3(0, (data.floor + data.low) * 0.5, -0.35), Vector2(data.half * 2.0, data.low - data.floor), _shader(Far))
	_far.visibility_range_end = 900.0
	_glass()
	main.rig.moon.light_cull_mask &= ~INDOORS
	# No drop falls in here. One roof costs one comparison for each drop.
	var roof := Shelter.new()
	roof.add(_frame * Transform3D(Basis(), Vector3(0, 0, data.deep * 0.5)), Vector2(data.half * 2.0, -data.deep), data.high, 1.0)
	roof.bind(main.drops.drops)
	main.parts.landmarks.porch.window(_frame * Transform3D(Basis(), Vector3(0, 2.4, 0)), Vector2(data.half * 2.0, 4.6), Color("ffe7c8"), 2.2)
	lit(main.rig.sun_direction.y)


func spot(x: float, z: float, y := NAN) -> Vector3: return _frame * Vector3(x, data.floor if is_nan(y) else y, z)


## Where somebody is in the lobby's own frame.
func inside(at: Vector3) -> Vector3: return _back * at


## Whether that is in the room, between its walls.
func within(at: Vector3) -> bool:
	var p := _back * at
	return absf(p.x) < data.half and p.z < 0.0 and p.z > data.deep and p.y < data.high


# --- what feet, wheels and the camera know

func _tell() -> void:
	var foot = main.town.footing
	var turn: float = data.here.turn
	for row: Dictionary in data.floors:
		var middle := _frame * Vector3((row.min[0] + row.max[0]) * 0.5, 0, (row.min[1] + row.max[1]) * 0.5)
		var half := Vector2(row.max[0] - row.min[0], row.max[1] - row.min[1]) * 0.5
		var one := {"min_x": middle.x - half.x, "max_x": middle.x + half.x, "min_z": middle.z - half.y, "max_z": middle.z + half.y, "y": row.y, "rotation": turn, "ceiling": row.ceiling}
		# The hall and the gallery are always known, or nobody could be sent there from afar. The steps of the stair lie over the hall, so they have to come first.
		if half.x > data.half - 0.1: foot.floors.append(one)
		else: _steps.append(one)
	for id: String in data.blocks:
		var b: Dictionary = data.blocks[id]
		_walls["lobby " + id] = {"at": _frame * Vector3(b.at[0], b.at[1], b.at[2]), "size": Vector3(b.size[0], b.size[1], b.size[2]), "rotation": turn + b.turn}
	for i in data.lanes.size(): _walls["lobby lane %d" % i] = {"at": _frame * Vector3(data.lanes[i].x, data.floor + 0.5, data.gates), "size": Vector3(data.lanes[i].wide, 1.0, 0.08), "rotation": turn}
	# The wall of the town's map ends where the door is. What stands beside the door is told with the other walls, as long as the whole front.
	foot.gaps.append({"at": _frame.origin, "width": data.door})


func _walled(now: bool) -> void:
	_there = now
	var foot = main.town.footing
	for one: Dictionary in _steps:
		if now: foot.floors.push_front(one)
		else: foot.floors.erase(one)
	for id: String in _walls:
		if now: foot.blocks[id] = _walls[id]
		else: foot.blocks.erase(id)
	if now and gate > 0.5: foot.blocks.erase("lobby lane 0")


## Before placing a saved walker or looking over their shoulder. The curtain holds
## physics still, so there may be no step before the first picture of the hall.
func restore(at: Vector3) -> void:
	var near := at.distance_to(_frame.origin) < WALLS
	if near != _there: _walled(near)
	if near: _doors(OPENS, at)


## Who walks, before every step of theirs: the walls, the doors, the gate.
func think(dt: float, eye: Vector3) -> void:
	var who: Vector3 = main.walker.body
	var away := minf(who.distance_to(_frame.origin), eye.distance_to(_frame.origin))
	if away < WALLS != _there: if away < WALLS or away > WALLS + 10.0: _walled(not _there)
	if _there: _doors(dt, who)


func _doors(dt: float, who: Vector3) -> void:
	var comes := [who]
	var host = main.sandbox
	_asks -= dt
	if host and _asks <= 0.0:
		_asks = 0.25
		_told()
	if host:
		for one in host.missions.people.values(): if is_instance_valid(one) and one.visible: comes.append(one.global_position)
	var wants := false
	var passes := false
	for at: Vector3 in comes:
		var p := _back * at
		if p.y > 2.0: continue
		if absf(p.x) < 2.2 and absf(p.z) < 2.6: wants = true
		# From the lifts' side the gate lets everybody out.
		var from_within: bool = p.z < data.gates
		if absf(p.x - data.lanes[0].x) < 0.9 and absf(p.z - data.gates) < (1.9 if from_within else 1.6) and (opened or from_within): passes = true
	door = move_toward(door, 1.0 if wants else 0.0, dt / OPENS)
	var was := gate > 0.5
	gate = move_toward(gate, 1.0 if passes else 0.0, dt / (OPENS * 0.6))
	if was != (gate > 0.5):
		if gate > 0.5: main.town.footing.blocks.erase("lobby lane 0")
		else: main.town.footing.blocks["lobby lane 0"] = _walls["lobby lane 0"]


# How far the story is.
func _told() -> void:
	var story = main.sandbox.story
	_step = story.current_step().get("id", "")
	opened = int(story.counters.get("m10.lobby", 0)) > 0
	var on := _step in PITCH
	if on != _pitch: _holds(on)
	var what := "" if not on else "reel" if story.line.has_fact("m10.deck_swapped") else "deck"
	if what != _slide: _shows(what)


# --- what one sees

func step(dt: float, eye: Vector3) -> void:
	if _headless: return
	_away = eye.distance_to(_frame.origin)
	if _away < READ and _task < 0 and _book.is_empty() and _prep.is_empty() and not built:
		if not FileAccess.file_exists(BOOK): Web.want_volume("lobby"); return
		if Web.threaded(): _task = Threads.loading(_read)
		else: _begin_read()
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task): _take()
	if not _prep.is_empty():
		_prep.pop_front().call()
	# One thing in a picture, so that none of them takes long.
	elif not _left.is_empty(): _build()
	var p := _back * eye
	var near: bool = built and _away < NEAR and p.z > data.deep - 1.0
	_room.visible = near
	_far.visible = not near and p.z > 0.0
	if not near: return
	for i in 2: _leaves[i].position.x = (0.5 - i) * -2.0 * (data.door * 0.25 + door * data.door * 0.47)
	for i in 2: _flaps[i].rotation.y = (0.5 - i) * 2.0 * gate * deg_to_rad(86.0)
	if _pages:
		_stays -= dt
		if _stays <= 0.0: turns_to(_page + 1)
	_company(dt, p)


## For a picture that waits for nothing.
func fill(eye: Vector3) -> void:
	if _headless or eye.distance_to(_frame.origin) > NEAR: return
	if _task < 0 and _book.is_empty() and _prep.is_empty() and not built:
		if not FileAccess.file_exists(BOOK): Web.want_volume("lobby"); return
		if Web.threaded(): _task = Threads.loading(_read)
		else: _begin_read()
	if _task >= 0:
		Threads.finish(_task)
		_take(false)
	while not _prep.is_empty(): _prep.pop_front().call()
	while not _left.is_empty(): _build()
	# The first frame under the fade must already show the finished room.
	step(0.0, eye)


func _exit_tree() -> void:
	if _task >= 0: Threads.finish(_task)


func _take(wait := true) -> void:
	if wait: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_left.assign(_plan())


func _build() -> void:
	_left.pop_front().call()
	if not _left.is_empty(): return
	_book = {}
	built = true


# Incremental unpack for single-threaded Web builds: one mesh group or texture decode per frame.
func _begin_read() -> void:
	var raw := FileAccess.get_file_as_bytes(BOOK)
	var all := raw.slice(4).decompress(raw.decode_u32(0), FileAccess.COMPRESSION_GZIP)
	var long := all.decode_u32(4)
	var head: Dictionary = JSON.parse_string(all.slice(8, 8 + long).get_string_from_utf8())
	var from := 8 + long
	var part := func(at: Array) -> PackedByteArray: return all.slice(from + int(at[0]), from + int(at[0]) + int(at[1]))
	var out := {"head": head, "meshes": {}, "pictures": {}, "light": []}
	for group: String in head.groups:
		_prep.append(func():
			out.meshes[group] = []
			for row: Dictionary in head.groups[group]:
				var arrays := []
				arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX] = part.call(row.points).to_vector3_array()
				arrays[Mesh.ARRAY_NORMAL] = part.call(row.normals).to_vector3_array()
				arrays[Mesh.ARRAY_TEX_UV] = part.call(row.uv).to_vector2_array()
				if row.has("uv2"): arrays[Mesh.ARRAY_TEX_UV2] = part.call(row.uv2).to_vector2_array()
				arrays[Mesh.ARRAY_INDEX] = part.call(row.index).to_int32_array()
				out.meshes[group].append(arrays))
	for id: String in head.pictures:
		_prep.append(func():
			out.pictures[id] = {}
			for what: String in head.pictures[id]:
				var image := Image.new()
				image.load_jpg_from_buffer(part.call(head.pictures[id][what]))
				image.generate_mipmaps(what == "N")
				out.pictures[id][what] = image)
	_prep.append(func():
		for page: Dictionary in head.light:
			out.light.append([Image.create_from_data(int(page.light[2]), int(page.light[3]), false, Image.FORMAT_RGBA8, part.call(page.light)),
				Image.create_from_data(int(page.tint[2]), int(page.tint[3]), false, Image.FORMAT_RGB8, part.call(page.tint)), Vector3(page.scale[0], page.scale[1], page.scale[2])])
		_book = out
		_left.assign(_plan()))


# Beside the game: the file, its arrays and its pictures.
func _read() -> void:
	var raw := FileAccess.get_file_as_bytes(BOOK)
	var all := raw.slice(4).decompress(raw.decode_u32(0), FileAccess.COMPRESSION_GZIP)
	var long := all.decode_u32(4)
	var head: Dictionary = JSON.parse_string(all.slice(8, 8 + long).get_string_from_utf8())
	var from := 8 + long
	var part := func(at: Array) -> PackedByteArray: return all.slice(from + int(at[0]), from + int(at[0]) + int(at[1]))
	var out := {"head": head, "meshes": {}, "pictures": {}, "light": []}
	for group: String in head.groups:
		out.meshes[group] = []
		for row: Dictionary in head.groups[group]:
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = part.call(row.points).to_vector3_array()
			arrays[Mesh.ARRAY_NORMAL] = part.call(row.normals).to_vector3_array()
			arrays[Mesh.ARRAY_TEX_UV] = part.call(row.uv).to_vector2_array()
			if row.has("uv2"): arrays[Mesh.ARRAY_TEX_UV2] = part.call(row.uv2).to_vector2_array()
			arrays[Mesh.ARRAY_INDEX] = part.call(row.index).to_int32_array()
			out.meshes[group].append(arrays)
	for id: String in head.pictures:
		out.pictures[id] = {}
		for what: String in head.pictures[id]:
			var image := Image.new()
			image.load_jpg_from_buffer(part.call(head.pictures[id][what]))
			image.generate_mipmaps(what == "N")
			out.pictures[id][what] = image
	for page: Dictionary in head.light:
		out.light.append([Image.create_from_data(int(page.light[2]), int(page.light[3]), false, Image.FORMAT_RGBA8, part.call(page.light)),
			Image.create_from_data(int(page.tint[2]), int(page.tint[3]), false, Image.FORMAT_RGB8, part.call(page.tint)), Vector3(page.scale[0], page.scale[1], page.scale[2])])
	_book = out


# What is left to do on the card, in steps.
func _plan() -> Array:
	var head: Dictionary = _book.head
	var pictures := {}
	var pages := []
	var out := []
	for id: String in _book.pictures:
		out.append(func(): pictures[id] = {"colour": ImageTexture.create_from_image(_book.pictures[id].colour), "N": ImageTexture.create_from_image(_book.pictures[id].N) if _book.pictures[id].has("N") else null})
	for page: Array in _book.light: out.append(func(): pages.append([ImageTexture.create_from_image(page[0]), ImageTexture.create_from_image(page[1]), page[2]]))
	var looks := {}
	for group: String in _book.meshes:
		var mesh := ArrayMesh.new()
		for i in _book.meshes[group].size():
			out.append(func():
				var row: Dictionary = head.groups[group][i]
				var page: int = head.pages.get(group, 0) if head.has("pages") else -1
				var key := [row.finish, page if row.baked else -1]
				if not looks.has(key): looks[key] = _finish(head.finishes[row.finish], pictures, pages[page] if row.baked else [])
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _book.meshes[group][i])
				mesh.surface_set_material(mesh.get_surface_count() - 1, looks[key]))
		out.append(func():
			var node := MeshInstance3D.new()
			node.name = group
			node.mesh = mesh
			# The boards of the walls have to keep the sun out from both sides. Upstairs it never comes.
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if group == "Hall" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON if group == "Goods" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.layers = INDOORS
			_room.add_child(node))
	return out


func _finish(said: Dictionary, pictures: Dictionary, page: Array) -> ShaderMaterial:
	var out := _shader(Look)
	out.set_shader_parameter("tone", Vector3(said.tone[0], said.tone[1], said.tone[2]))
	out.set_shader_parameter("rough", said.rough)
	out.set_shader_parameter("metal", said.metal)
	out.set_shader_parameter("glow", 7.0 if said.glow else 0.0)
	if pictures.has(said.picture):
		out.set_shader_parameter("picture", pictures[said.picture].colour)
		if pictures[said.picture].N:
			out.set_shader_parameter("relief", pictures[said.picture].N)
			out.set_shader_parameter("relieved", 1.0)
	if page:
		out.set_shader_parameter("baked", true)
		out.set_shader_parameter("light_page", page[0])
		out.set_shader_parameter("tint_page", page[1])
		out.set_shader_parameter("light_scale", page[2])
	return out


func _shader(code: Shader) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = code
	out.set_shader_parameter("hall", Projection(_back))
	for id: String in _light: out.set_shader_parameter(id, _light[id])
	_tones.append(out)
	return out


func _sheet(at: Vector3, size: Vector2, look: Material, turn := 0.0, on: Node3D = self) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	out.mesh = quad
	out.material_override = look
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(out)
	out.position = at
	out.rotation.y = turn
	return out


# --- glass, doors, gates, words

func _glass() -> void:
	_room = Node3D.new()
	_room.name = "Room"
	_room.hide()
	add_child(_room)
	var clear := _shader(Pane)
	var bay := 22.58 / 8.0
	var y0: float = data.floor + 0.09
	var top: float = data.low
	for i in 8:
		var x := -11.29 + bay * (i + 0.5)
		if i in [3, 4]:
			# Over the door and beside it.
			_sheet(Vector3(x, (2.81 + top) * 0.5, -0.06), Vector2(bay - 0.06, top - 2.81), clear, 0.0, _room)
			var side := signf(x)
			var wide: float = bay - data.door * 0.5 - 0.06
			_sheet(Vector3(side * (bay - wide * 0.5), (y0 + 2.57) * 0.5, -0.06), Vector2(wide, 2.57 - y0), clear, 0.0, _room)
			continue
		_sheet(Vector3(x, (y0 + 2.75) * 0.5, -0.06), Vector2(bay - 0.06, 2.75 - y0), clear, 0.0, _room)
		_sheet(Vector3(x, (2.81 + top) * 0.5, -0.06), Vector2(bay - 0.06, top - 2.81), clear, 0.0, _room)
	var steel := _plain(Color("4a5056"), 0.35, 0.7)
	for side in [-1.0, 1.0]:
		var leaf := Node3D.new()
		_room.add_child(leaf)
		_leaves.append(leaf)
		leaf.position = Vector3(side * data.door * 0.25, 0, -0.115)
		var wide: float = data.door * 0.5 + 0.03
		_sheet(Vector3(0, 1.36, 0), Vector2(wide - 0.06, 2.3), clear, 0.0, leaf)
		for x in [-1.0, 1.0]: _bar(leaf, Vector3(x * (wide * 0.5 - 0.0225), 1.36, 0), Vector3(0.045, 2.42, 0.035), steel)
		for y in [data.floor + 0.05, 2.535]: _bar(leaf, Vector3(0, y, 0), Vector3(wide, 0.075, 0.035), steel)
	# Round the gates and on the stair.
	for row: Array in data.fences:
		var a := Vector3(row[0], 0, row[1])
		var b := Vector3(row[2], 0, row[3])
		_sheet((a + b) * 0.5 + Vector3.UP * (data.floor + 0.58), Vector2(a.distance_to(b) - 0.06, 0.98), clear, 0.0 if row[1] == row[3] else PI / 2, _room)
	_sheet(Vector3((-9.35 + data.half) * 0.5, data.up + 0.53, data.edge - 0.06), Vector2(data.half + 9.35, 0.96), clear, 0.0, _room)
	_incline(clear)
	for i in data.lanes.size():
		var lane: Dictionary = data.lanes[i]
		for side in [-1.0, 1.0]:
			var flap := Node3D.new()
			_room.add_child(flap)
			flap.position = Vector3(lane.x + side * lane.wide * 0.5, data.floor + 0.62, data.gates)
			_sheet(Vector3(-side * lane.wide * 0.245, 0, 0), Vector2(lane.wide * 0.47, 0.6), clear, 0.0, flap)
			if i == 0: _flaps.append(flap)
	_words()
	_screens()
	_people_light()


# The sheet beside the stair: its edges go up with the steps.
func _incline(look: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-9.36, data.floor + 0.2, -5.45)
	var b := Vector3(-9.36, data.up + 0.03, data.edge - 0.02)
	for p: Vector3 in [a, a + Vector3.UP * 0.82, b + Vector3.UP * 0.84, a, b + Vector3.UP * 0.84, b]:
		tool.set_normal(Vector3.RIGHT)
		tool.add_vertex(p)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room.add_child(node)


func _bar(on: Node3D, at: Vector3, size: Vector3, look: Material) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = look
	on.add_child(node)
	node.position = at


# Something small that is no part of the baked room.
func _plain(tone: Color, rough: float, metal := 0.0) -> ShaderMaterial:
	var out := _shader(Look)
	var c := tone.srgb_to_linear()
	out.set_shader_parameter("tone", Vector3(c.r, c.g, c.b))
	out.set_shader_parameter("rough", rough)
	out.set_shader_parameter("metal", metal)
	return out


# The name that is on the building already, in letters of steel on the wood behind the desk.
func _words() -> void:
	var mesh := TextMesh.new()
	mesh.text = "GIZMOPARK TOWER"
	mesh.font = Boards.fonts("res://assets/finish/common/fonts").get("be-vietnam-pro")
	mesh.font_size = 64
	mesh.pixel_size = 0.27 / (64.0 * 0.7)
	mesh.curve_step = 1.5
	mesh.depth = 0.03
	mesh.material = _plain(Color("d9d6cf"), 0.3, 0.55)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room.add_child(node)
	node.position = Vector3(6.1, data.floor + 1.95, data.edge + 0.075)


# --- the screen upstairs

func _screens() -> void:
	_screen = Node3D.new()
	_room.add_child(_screen)
	_screen.position = Vector3(0.6, 4.86, data.deep + 0.066)
	_shows(_slide)


# "deck": the title of the pitch. "reel": what Nam's stick holds, their own slides and the invoice that Long signed. Or nothing.
func _shows(what: String) -> void:
	_slide = what
	if not _screen: return
	for id: String in people: if id == "long" or id.begins_with("guest"): _takes_it(people[id], id)
	for old in _screen.get_children(): old.queue_free()
	_pages.clear()
	var page := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(4.94, 2.56)
	page.mesh = quad
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color("16264f") if what == "deck" else Color("0d0e12") if what else Color("08090b")
	page.material_override = look
	page.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_screen.add_child(page)
	_said = {"page": look, "tone": look.albedo_color}
	_shines(look.albedo_color)
	if what == "deck":
		# Both names are the story's (missions.json, M10).
		_screen.add_child(_writes("Gala Vịnh Muối" if main.sandbox.loc.language == "vi" else "Web3 Beach Gala", 0.46, Color("f7e3a6"), 0.1))
		for row in [[-0.62, 2.2, "e9b949"], [-0.72, 1.3, "6fc3d6"]]:
			var line := MeshInstance3D.new()
			var bar := QuadMesh.new()
			bar.size = Vector2(row[1], 0.035)
			line.mesh = bar
			var ink := StandardMaterial3D.new()
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ink.albedo_color = Color(row[2])
			line.material_override = ink
			_screen.add_child(line)
			line.position = Vector3(0, row[0], 0.008)
	elif what:
		for row in REEL:
			var one := Node3D.new()
			_screen.add_child(one)
			_pages.append(one)
			if row[0] < 0: continue
			var says: Dictionary = main.sandbox.missions.says("m10/slides")[row[0]]
			one.add_child(_writes(main.sandbox.loc.pick(says.title).replace(" (", "\n(").replace(" · ", "\n"), 0.38, Color("ff7ac2"), 0.55))
			one.add_child(_writes(main.sandbox.loc.pick(says.line), 0.27, Color("f4f1ea"), -0.3, true))
		var sheet := Things.make("sheet", {"artifact": "signed_invoice", "reader": main.sandbox.artifact, "wide": 4.6})
		for i in REEL.size(): if REEL[i][0] < 0: _pages[i].add_child(sheet)
		sheet.position = Vector3(0, 0, 0.012)
		for node: MeshInstance3D in sheet.find_children("*", "MeshInstance3D", true, false):
			if node.material_override is StandardMaterial3D: node.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		turns_to(0)


## The next of the slides on Nam's stick.
func turns_to(page: int) -> void:
	_page = page % _pages.size()
	_stays = REEL[_page][1]
	for i in _pages.size(): _pages[i].visible = i == _page
	_shines(INVOICE if REEL[_page][0] < 0 else _said.tone)


# The mean colour of a page, writing and all.
func _shines(tone: Color) -> void:
	var c := tone.srgb_to_linear()
	_glare = Vector3(c.r, c.g, c.b) + Vector3.ONE * 0.012 * float(_slide != "")
	if main.rig: lit(0.0)


# Words on the screen in letters for lines `high` metres apart. What is too wide becomes smaller, or goes on below if it `flows`.
func _writes(line: String, high: float, tone: Color, up: float, flows := false) -> Label3D:
	var text := Label3D.new()
	text.text = line
	text.font = Boards.fonts("res://assets/finish/common/fonts").get("be-vietnam-pro")
	text.font_size = 96
	text.pixel_size = high / 96.0
	if flows:
		text.width = 4.5 / text.pixel_size
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		var wide := text.font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, -1, text.font_size).x * text.pixel_size
		text.pixel_size *= minf(1.0, 4.5 / wide)
	text.modulate = tone
	text.outline_size = 0
	text.shaded = false
	text.double_sided = false
	text.position = Vector3(0, up, 0.01)
	return text


# --- the hour

func lit(_sun: float) -> void:
	if _headless: return
	var day: float = main.rig.day
	var sky: Vector3 = main.rig.sky_light() * main.rig.balance
	var sun: Vector3 = main.rig.sun_light() * main.rig.balance * maxf(main.rig.sun_direction.y, 0.0)
	var outside := (sky + sun * 0.15).dot(Vector3(0.2126, 0.7152, 0.0722))
	# Lamps burn all day. By day the eye is set for the plaza, and they are a good deal weaker than that.
	var lamps := lerpf(AT_NIGHT, outside * BY_DAY, day)
	# What the sunlit paving throws in comes with the sky.
	_light = {"sky_light": sky + sun * 0.10, "lamp_light": LAMPS * lamps, "ground_light": (sky + sun * 0.5) * 0.36 + Vector3(1.0, 0.86, 0.68) * 0.07 * (1.0 - day)}
	for look in _tones: for id: String in _light: look.set_shader_parameter(id, _light[id])
	for lamp in _lamps: lamp.light_energy = lamp.get_meta("full") * lamps
	if _said:
		_said.page.albedo_color = _said.tone * (1.0 + 2.0 * day)
		var screen := _glare * (1.0 + 2.0 * day)
		for look in _tones: look.set_shader_parameter("screen_light", screen)
		var most := maxf(screen.x, maxf(screen.y, screen.z))
		if _beam:
			_beam.visible = most > 0.004
			_beam.light_energy = most * 9.0
			_beam.light_color = Color(screen.x / maxf(most, 1e-4), screen.y / maxf(most, 1e-4), screen.z / maxf(most, 1e-4)).linear_to_srgb()


# People are no part of what was baked. A few soft lights that fall on them alone stand for the lines in the ceiling and for the front.
func _people_light() -> void:
	for row in [[-5.5, 5.2, -5.5, 11.0, 1.0], [5.5, 5.2, -5.5, 11.0, 1.0], [0.0, 4.4, -1.5, 9.0, 0.7], [0.0, 5.9, -13.5, 11.0, 0.7]]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(row[0], row[1], row[2])
		lamp.omni_range = row[3]
		lamp.omni_attenuation = 0.8
		lamp.light_color = Color(LAMPS.x, LAMPS.y, LAMPS.z).linear_to_srgb()
		lamp.light_cull_mask = Faces.PEOPLE
		lamp.light_specular = 0.3
		lamp.light_volumetric_fog_energy = 0.0
		lamp.set_meta("full", row[4] * 2.4)
		_room.add_child(lamp)
		_lamps.append(lamp)
	# What the screen upstairs throws on whoever sits before it.
	_beam = SpotLight3D.new()
	_beam.position = Vector3(0.6, 4.7, data.deep + 0.1)
	_beam.rotation.y = PI
	_beam.spot_angle = 84.0
	_beam.spot_angle_attenuation = 0.6
	_beam.spot_range = 13.0
	_beam.spot_attenuation = 1.2
	_beam.light_cull_mask = Faces.PEOPLE
	_beam.light_specular = 0.4
	_beam.light_volumetric_fog_energy = 0.0
	_room.add_child(_beam)


# --- who is there

# Long holds his pitch, or nobody is upstairs.
func _holds(on: bool) -> void:
	_pitch = on
	if on: return
	for id: String in people.keys():
		if id == "long" or id.begins_with("guest"):
			people[id].queue_free()
			people.erase(id)


func _company(dt: float, p: Vector3) -> void:
	var close := _away < PEOPLE and main.sandbox != null
	if people.has("guard") and _step == "swap_usb":
		people.guard.queue_free()
		people.erase("guard")
	_turn += 1
	var eye: Camera3D = get_viewport().get_camera_3d()
	for i in people.size():
		var who: Actor = people.values()[i]
		who.visible = close
		if not close: continue
		# To move one of them takes a millisecond or more. They stand and sit, so those far off move less often and not all in one picture, and whoever is behind the eye need not breathe.
		var far := eye.global_position.distance_to(who.global_position)
		var every := 1 if far < 4.0 else 2 if far < 8.0 else 4 if far < 14.0 else 8
		_waits[i % _waits.size()] += dt
		if (_turn + i) % every: continue
		if eye.is_position_in_frustum(who.global_position + Vector3.UP): who.step(minf(_waits[i % _waits.size()], 0.15))
		_waits[i % _waits.size()] = 0.0
	if not close: return
	var wanted := STAFF.duplicate()
	if _pitch and (p.y > 2.4 or p.z > -9.0):
		wanted.append({"id": "long", "role": "long", "at": LONG, "up": data.up + 0.18, "turn": 12.0})
		for row in GUESTS:
			var seat: Array = data.seats[row[1]]
			wanted.append({"id": "guest%d" % row[1], "role": row[0], "outfit": "street_shirt" if row[0].contains("_m") else "villa_white", "at": [seat[0], seat[2]], "up": seat[1], "turn": 180.0, "sits": "chair", "high": 0.47})
	for row: Dictionary in wanted:
		if people.has(row.id): continue
		# While the story has a guard of its own there, this one is he.
		if row.id == "guard" and _step == "swap_usb": continue
		var config := {"outfit": row.outfit} if row.has("outfit") else {}
		# Read beside the game and handed to the card by and by, one of them at a time.
		if main.sandbox._wardrobe.brings(row.role, config) != main.sandbox._wardrobe.ALL: return
		_comes(row, config)
		return


func _comes(row: Dictionary, config: Dictionary) -> void:
	var who := Actor.new()
	_room.add_child(who)
	who.setup(main.sandbox._wardrobe.dress(row.role, config), main.town.footing.floor_height_at)
	who.position = Vector3(row.at[0], row.get("up", data.floor), row.at[1])
	who.rotation.y = PI + deg_to_rad(row.turn)
	if row.has("sits"):
		who.seat = row.high
		who.sits(row.sits, randf())
	if row.has("does"): who.act(row.does, INF)
	if row.id == "long" or row.id.begins_with("guest"): _takes_it(who, row.id)
	people[row.id] = who


# What faces say to what is on the screen.
func _takes_it(who: Actor, id: String) -> void:
	if _slide == "reel":
		who.mood("angry" if id == "long" else ["surprised", "grin", "smile"][id.hash() % 3])
		who.look(_screen.global_position)
	else:
		who.mood("smug" if id == "long" else "neutral")
		who.look(people.long.global_position + Vector3.UP * 1.6 if id != "long" and people.has("long") else null)
