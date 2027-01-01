extends Node3D
## Plays the cutscenes of story/cutscenes.json, word for word, with Atum World's staging/cinema.gd. What stands in a shot and who does what when is
## data/novino/staging.json, where in the town it is played is data/novino/stages.json. docs/CUTSCENES.md explains all three.
##
##   scenes.setup(sandbox)
##   scenes.play({"kind": "scene", "id": "act1_start"})     # an event of story.gd. False if nothing is written for it
##   scenes.talk(rows, {"my": node_or_id}, frame)           # any dialogue, covered as in a film: both, then whoever speaks
##   scenes.tick(dt)                                        # each frame while playing()

signal finished(skipped: bool)

## Where the player last stood in a scene of the script, for who plays on from there.
var left_at := Vector3.INF

const Actor := preload("res://place/actor.gd")
const Things := preload("res://place/things.gd")
const Kit := preload("res://ui/kit.gd")
const CINEMA := "res://addons/anka_world/staging/cinema.gd"
const STEAM := "res://addons/anka_world/vehicles/steam.gd"
const WALK := 1.35
const BAR := 0.115        # the black of cinema.gd, above and below
const INSERT := 3.0
## Which shots belong to an event of story.gd where it plays only some of them.
const PARTS := {
	"open_eighteen": ["open_eighteen", 0, 2], "open_eighteen_gate": ["open_eighteen", 2, 4],
	"standoff": ["act4_end_broadcast", 0, 1]}

var sandbox
var cinema
var written := {}
var staging := {}
var stages := {}
var _shots := []        # what this file knows of each shot, beside what cinema.gd is told
var _things := {}
var _set: Node3D
var _overlay := CanvasLayer.new()
var _white := ColorRect.new()
var _name := Kit.label(76)
var _line := Kit.label(26, Kit.GOLD)
var _picture: Control
var _drives := []
var _done := {}
var _shot := -1
var _fire := -1.0
var _title := -1.0
var _settling := 0
var _key := OmniLight3D.new()


func setup(host) -> void:
	sandbox = host
	cinema = load(CINEMA).new()
	add_child(cinema)
	cinema.finished.connect(_ended)
	# At night a weak lamp goes beside the camera, as on a film set, or people away from the street lamps are black shapes.
	_key.light_color = Color("ffe2c4")
	_key.omni_range = 9.0
	_key.omni_attenuation = 0.8
	_key.light_specular = 0.3
	_key.light_volumetric_fog_energy = 0.0
	_key.hide()
	add_child(_key)
	for scene in _read("res://story/cutscenes.json").cutscenes: written[scene.id] = scene
	staging = _read("res://data/novino/staging.json")
	stages = _read("res://data/novino/stages.json")
	_overlay.layer = 3
	add_child(_overlay)
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.color = Color(1, 1, 1, 0)
	_overlay.add_child(_white)
	var column := Kit.box(false, 10)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label in [_name, _line]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.modulate.a = 0.0
		column.add_child(label)
	_overlay.add_child(column)


static func _read(file: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(file))


func playing() -> bool: return cinema and cinema.playing()


## The middle of a place and which way its camera side looks. On the ground.
func frame(place: String) -> Transform3D:
	var row: Array = stages.get(place, {}).get("stage", [])
	if row.is_empty(): return Transform3D(Basis.IDENTITY, sandbox.position())
	return _framed(row)


## Where a talk of that place is filmed: its "talk", or else its stage. Things and posts of a mission are counted from the stage and stay where they are.
func talks_at(place: String) -> Transform3D:
	var row: Array = stages.get(place, {}).get("talk", [])
	return _framed(row) if row else frame(place)


func _framed(row: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, row[2]), _ground(Vector3(row[0], 0, row[1])))


func _ground(at: Vector3) -> Vector3:
	var y: float = sandbox.main.town.footing.floor_height_at(at)
	return Vector3(at.x, y if is_finite(y) else at.y, at.z)


# --- Neon's scenes

func play(event: Dictionary, vars := {}) -> bool:
	var part: Array = PARTS.get(event.id, [event.id, 0, 99])
	if event.id == "act4_end":
		for route in ["broadcast", "pier_clean", "deal"]:
			if sandbox.story.line.has_fact("finale." + route): part = ["act4_end_" + route, 0 if route == "deal" else 1, 99]
	if not written.has(part[0]): return false
	var scene: Dictionary = written[part[0]]
	var shots: Array = scene.shots.slice(part[1], part[2])
	if shots.is_empty(): return false
	_open(float(scene.hour), scene.kind != "busted_gag")
	left_at = Vector3.INF
	var said := {"cast": {}, "shots": [], "night": scene.night}
	for shot in shots: said.shots.append(_translate(scene, shot, vars))
	for tag in scene.cast:
		if shots.any(func(s): return s.get("put", {}).has(tag)) or _shots.any(func(s): return s.extra.get("put", {}).has(tag)): said.cast[tag] = scene.cast[tag]
	_first(said)
	if scene.kind != "busted_gag":
		for shot in said.shots: for row in shot.put: if row[0] == "player": left_at = _vector(row[1])
	return _begin(said)


## How long two lines of that length are read, whichever language is on.
static func reading(pair: Dictionary) -> float: return 0.9 + maxi(pair.en.length(), pair.vi.length()) * 0.05


# One shot of the script as cinema.gd reads it. Everything becomes a point in the town, so shots of one scene may be far apart.
func _translate(scene: Dictionary, shot: Dictionary, vars: Dictionary) -> Dictionary:
	var extra: Dictionary = staging.get("%s/%s" % [scene.id, shot.id], {})
	var at := _framed(extra.stage) if extra.has("stage") else frame(shot.get("place", scene.place))
	var turn := rad_to_deg(at.basis.get_euler().y)
	var out := {"put": [], "go": [], "says": [], "cam": _camera(shot.cam, at)}
	# Neon's seconds for each line are kept unless nobody could read it in that time.
	var hers := PackedFloat64Array([0.0, 0.35])
	var ours := PackedFloat64Array([0.0, 0.35])
	for line in shot.get("says", []):
		var pair := _pair(line[1])
		var needs := reading(pair)
		# Photo variants carry their own speaker labels, including the two-person exchange.
		var speaker: String = "" if shot.id == "graduation_polaroid" else line[0]
		out.says.append([speaker, {"en": pair.en, "vi": pair.vi, "vars": vars}, maxf(line[2], needs)])
		hers.append(hers[-1] + line[2])
		ours.append(ours[-1] + out.says[-1][2])
	hers.append(maxf(shot.duration, hers[-1] + 0.01))
	ours.append(ours[-1] + maxf(shot.duration - hers[-2], 0.0) + extra.get("tail", 0.0))
	var when := func(t: float) -> float:
		for i in range(1, hers.size()):
			if t <= hers[i]: return remap(t, hers[i - 1], hers[i], ours[i - 1], ours[i]) if hers[i] > hers[i - 1] else ours[i]
		return ours[-1] + t - hers[-1]
	out.time = ours[-1] + (3.6 if extra.get("title", false) else 0.0)
	var stands := {}
	for tag in shot.get("put", {}): stands[tag] = extra.get("put", {}).get(tag, shot.put[tag])
	for tag in stands:
		var p: Array = stands[tag]
		out.put.append([tag, _point(at, p), turn + rad_to_deg(p[3])])
	var walks := []
	for tag in shot.get("go", {}):
		var from := Vector3(stands[tag][0], 0, stands[tag][2])
		var goes: Array = extra.get("go", {}).get(tag, shot.go[tag])
		var to := Vector3(goes[0], 0, goes[2])
		walks.append([when.call(extra.get("go_at", {}).get(tag, 0.0)), tag, _point(at, goes), clampf(from.distance_to(to) / 6.0, WALK, 3.2)])
	var beats := []
	for beat in extra.get("beats", []): beats.append([when.call(beat[0])] + beat.slice(1))
	var known := {"extra": extra, "at": at, "beats": beats, "walks": walks, "insert": {}, "id": shot.id, "title_at": ours[-1] if extra.get("title", false) else -1.0}
	if shot.has("insert"):
		var begins: float = when.call(shot.insert.at)
		known.insert = {"from": begins, "to": begins + extra.get("insert_for", INSERT), "cam": _camera(shot.insert.cam, at), "mark": shot.insert.get("mark", "")}
	_shots.append(known)
	return out


func _camera(cam: Dictionary, at: Transform3D) -> Dictionary:
	var out := {"from": _list(at * _vector(cam.from)), "look": _list(at * _vector(cam.to)), "fov": open_up(cam.fov)}
	if cam.has("dolly"): out.to = _list(at * (_vector(cam.from) + _vector(cam.dolly)))
	return out


## The black bars take a share of the height. What Neon wants between them needs a wider lens.
static func open_up(fov: float) -> float: return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) * 0.5) / (1.0 - 2.0 * BAR)))


static func _vector(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2])
static func _list(p: Vector3) -> Array: return [p.x, p.y, p.z]


func _point(at: Transform3D, p: Array) -> Array:
	var here := _ground(at * Vector3(p[0], 0, p[2]))
	return [here.x, here.y + p[1], here.z]


## "open_eighteen:3" is the fourth line of that dialogue, "epilogue_photo_variants:my" one of several.
func _pair(token: String) -> Dictionary:
	var rows = sandbox.story.scenes.get(token.get_slice(":", 0))
	var which := token.get_slice(":", 1)
	if rows is Dictionary:
		return rows[_photo() if token.get_slice(":", 0) == "epilogue_photo_variants" else which]
	return rows[int(which)]


## Who stands beside the player on the last photograph.
func _photo() -> String:
	var dates: Dictionary = sandbox.story.counters
	var close := ["linh", "my", "chi", "trang"].filter(func(id): return dates.get("regard." + id, 0) >= 3)
	return "solo" if close.is_empty() else "multi_jealous" if close.size() > 1 else close[0]


# Whoever is on the photograph stands there too.
func _guests() -> Array:
	var who := _photo()
	return [] if who == "solo" else ["linh", "chi"] if who == "multi_jealous" else [who] if who != "trang" else []


# --- any other dialogue

## `rows` as in story/dialogues_*.json. `where` is the frame they talk in: the camera side is +Z. Whoever is not in `stands` gets a place.
func talk(rows: Array, where: Transform3D, stands := {}, vars := {}) -> bool:
	if rows.is_empty(): return false
	_open(-1.0, false)
	var tags := []
	for row in rows: if row.get("who", "") and not tags.has(row.who): tags.append(row.who)
	if not tags.has("player"): tags.push_front("player")
	var left := {"player": Vector3(-0.62, 0, 0.1)}
	var others := tags.filter(func(t): return t != "player")
	for i in others.size(): left[others[i]] = Vector3(0.62 + 0.75 * i, 0, -0.1 - 0.45 * i)
	left.merge(stands, true)
	var said := {"cast": {}, "shots": []}
	for tag in left: said.cast[tag] = {"role": _role(tag)}
	var delivery: bool = sandbox.carrying == "tray" and left.has("bql_guard")
	if delivery: said.cast.player.outfit = "varsity_orange"
	var middle := Vector3.ZERO
	for tag in left: middle += left[tag] / left.size()
	var turn := rad_to_deg(where.basis.get_euler().y)
	var put := []
	for tag in left:
		var to: Vector3 = (left.get(others[0], middle) if tag == "player" and others else left.player) - left[tag]
		put.append([tag, _point(where, _list(left[tag])), turn + rad_to_deg(atan2(to.x, to.z))])
	for i in rows.size():
		var who: String = rows[i].get("who", "")
		var shot := {"says": [[who if left.has(who) else "player", {"en": rows[i].en, "vi": rows[i].vi, "vars": vars}, reading(rows[i])]], "lead": 0.35 if i == 0 else 0.12}
		if i == 0: shot.put = put
		var known := {"extra": {}, "at": where, "beats": [[0.0, "act", who, ["talk_a", "talk_b", "talk_c"][i % 3]]] if left.has(who) else [], "walks": [], "insert": {}, "id": str(i), "title_at": -1.0}
		if delivery:
			known.extra.tray = true
			if who == "player": known.beats = []
		if i == 0 or not left.has(who): shot.cam = {"from": _list(where * (middle + Vector3(-0.9, 1.6, 3.3))), "look": _list(where * (middle + Vector3(0, 1.28, 0))), "to": _list(where * (middle + Vector3(-0.5, 1.58, 2.9))), "fov": 34}
		else:
			# Over the shoulder of whoever listens.
			var me: Vector3 = left[who]
			var you: Vector3 = left[others[0]] if who == "player" and others else left.player
			var way := (me - you).normalized()
			var side := Vector3.UP.cross(way).normalized()
			if side.z < 0.0: side = -side
			var eye := you - way * 0.75 + side * 0.62 + Vector3.UP * 1.62
			shot.cam = {"from": _list(where * eye), "look": _list(where * (me + Vector3.UP * 1.47)), "to": _list(where * (eye + way * 0.14)), "fov": 30}
		said.shots.append(shot)
		_shots.append(known)
	_first(said)
	return _begin(said)


## "coach_minh" and other voices that the cast does not list borrow a body.
func _role(tag: String) -> String:
	if sandbox._wardrobe.cast.has(tag): return tag
	return {"coach_minh": "chu_tam", "customer": "adult_resident", "guest": "adult_resident", "dispatch": "student"}.get(tag, "student")


# --- running it

func _open(hour: float, moves_on: bool) -> void:
	_shots = []
	_shot = -1
	_fire = -1.0
	_title = -1.0
	_done.clear()
	_drives.clear()
	_clear()
	_set = Node3D.new()
	add_child(_set)
	sandbox.scene_begins(hour, moves_on)


func _first(said: Dictionary) -> void: said.shots[0].fade = "in"


func _begin(said: Dictionary) -> bool:
	for guest in _guests() if _shots[0].id == "graduation_polaroid" else []:
		said.cast[guest] = {"role": guest}
		var side := 0.62 if said.cast.size() < 4 else -0.62
		said.shots[0].put.append([guest, _point(_shots[0].at, [side, 0, -0.05]), rad_to_deg(_shots[0].at.basis.get_euler().y)])
	if _shots[0].id == "graduation_polaroid" and _photo() == "trang":
		# With the timer running she is in the picture herself.
		for row in said.shots[0].put: if row[0] == "trang":
			row[1] = _point(_shots[0].at, [0.62, 0, -0.05])
			row[2] = rad_to_deg(_shots[0].at.basis.get_euler().y)
	if not cinema.play(said, _actor, func(_place): return Transform3D.IDENTITY, sandbox._resolve):
		_clear()
		return false
	_cut(0)
	return true


func _actor(tag: String, descriptor: Dictionary) -> Node3D:
	var id: String = descriptor.get("role", tag)
	if not sandbox._wardrobe.cast.has(id): return null
	var nth := int(tag.get_slice("_", tag.get_slice_count("_") - 1)) if "_" in tag else 0
	var out := Actor.new()
	var config: Dictionary = sandbox.senior() if id == "player" else {}
	if id == "player": config.outfit = descriptor.get("outfit", config.get("outfit", "uniform"))
	out.setup(sandbox._wardrobe.dress(id, config, nth), sandbox.main.town.footing.floor_height_at)
	return out


# The town is read where the camera goes, and things are set down, before the picture shows them.
func _cut(i: int) -> void:
	var was: Vector3 = _shots[_shot].at.origin if _shot >= 0 else Vector3.INF
	_shot = i
	var now: Dictionary = _shots[i]
	if not was.is_finite() or was.distance_to(now.at.origin) > 40.0:
		sandbox.scene_moves(cinema.camera.global_position, now.at.origin, 3.5 if now.extra.is_empty() else 9.0)
		_settling = 3
	if _picture: _picture.queue_free()
	_picture = null
	for thing in _things.values(): thing.queue_free()
	_things.clear()
	_drives.clear()
	_done.clear()
	for row in now.extra.get("sets", []): _stand(row, now.at)
	if now.insert and now.insert.mark.begins_with("artifact_"):
		var page := Things.make("sheet", {"artifact": now.insert.mark.trim_prefix("artifact_").replace("epilogue_ticket", "epilogue_ticket"), "reader": sandbox.artifact, "wide": 0.2})
		_set.add_child(page)
		var look: Vector3 = _vector(now.insert.cam.look)
		page.global_transform = Transform3D(Basis.looking_at(look - _vector(now.insert.cam.from)), look)
		page.hide()
		_things["_page"] = page
	for tag in cinema.cast:
		# The last shot may have ended on a page, with everybody out of the picture.
		cinema.cast[tag].visible = true
		cinema.cast[tag].hold(null, "right")
		cinema.cast[tag].hold(null, "left")
		if tag == "player" and now.extra.get("tray", false): cinema.cast[tag].serve(Things.delivery(sandbox.artifact))
		cinema.cast[tag].talking = false
		cinema.cast[tag].mood("neutral")
		if cinema.cast[tag].figure.life: cinema.cast[tag].figure.life.at_once = true
		# Clothes for one picture alone, such as the white shirt and the tie of the last photograph.
		var figure = cinema.cast[tag].figure
		if figure.has_meta("usual"):
			sandbox._wardrobe.wear(figure, {"outfit": figure.get_meta("usual")})
			figure.remove_meta("usual")
		if now.extra.get("wears", {}).has(tag):
			figure.set_meta("usual", figure.outfit)
			sandbox._wardrobe.wear(figure, {"outfit": now.extra.wears[tag]})


func _stand(row: Dictionary, at: Transform3D) -> void:
	var one: Node3D
	if row.has("car"):
		var with := {}
		if row.has("pigment"): with.pigment = "#" + Color(row.pigment[0], row.pigment[1], row.pigment[2]).to_html(false)
		one = Things.car("res://assets/" + row.car, with)
		if one and row.id == "evo": sandbox.workshop.dress(one)
	else:
		var more: Dictionary = row.get("more", {}).duplicate()
		if more.has("artifact"): more.reader = sandbox.artifact
		one = Things.make(row.thing, more)
	if not one: return
	_set.add_child(one)
	var here := _ground(at * Vector3(row.at[0], 0, row.at[2]))
	one.global_transform = Transform3D(at.basis * Basis.from_euler(Vector3(deg_to_rad(row.get("pitch", 0.0)), row.get("yaw", 0.0), 0)), here + Vector3.UP * row.at[1])
	one.visible = not row.get("hidden", false)
	_things[row.id] = one
	if row.has("car"):
		# Its springs and shadow settle once, and paint takes the light of the place.
		one.move(0.0, 0.0, 0.0)
		if sandbox.main.rig: one.light(sandbox.main.rig)
		if row.get("lamp", false):
			var beam := SpotLight3D.new()
			beam.light_color = Color("fff1d6")
			beam.light_energy = 3.0
			beam.spot_range = 11.0
			beam.spot_angle = 24.0
			one.add_child(beam)
			beam.position = Vector3(0, 0.85, -0.7)
			beam.rotation_degrees.x = -7.0
	if row.get("steam", false):
		var vent: CPUParticles3D = load(STEAM).new()
		one.add_child(vent)
		vent.position = Vector3(0, 0.95, -1.9)
		vent.color = Color(1, 1, 1, 0.55)
		vent.preprocess = 1.5
		vent.emitting = true


func tick(dt: float) -> void:
	if not playing(): return
	if _settling > 0:
		# A few frames behind black, for the light and the first picture of the town.
		_settling -= 1
		dt = minf(dt, 0.001)
	dt = minf(dt, 0.1)
	cinema.tick(dt)
	if not playing(): return
	if cinema._index != _shot: _cut(cinema._index)
	var now: Dictionary = _shots[_shot]
	var t: float = cinema._time
	for i in now.walks.size():
		if t < now.walks[i][0] or _done.has("walk%d" % i): continue
		_done["walk%d" % i] = true
		cinema._walk[now.walks[i][1]] = [_vector(now.walks[i][2]), now.walks[i][3]]
	for i in now.beats.size():
		if t < now.beats[i][0] or _done.has(i): continue
		_done[i] = true
		_beat(now.beats[i], now)
	for drive in _drives:
		drive.t = minf(drive.t + dt / drive.long, 1.0)
		var k := smoothstep(0.0, 1.0, drive.t)
		drive.what.global_position = drive.from.lerp(drive.to, k)
		if drive.what.has_method("move"): drive.what.move(dt, drive.from.distance_to(drive.to) / drive.long * 6.0 * drive.t * (1.0 - drive.t), 0.0)
	_focus()
	_light(now)
	_faces()
	for actor in cinema.cast.values(): actor.step(dt)
	if now.id == "township_vignettes": _one_at_a_time(now)
	_insert(now, t)
	if _fire >= 0.0:
		Things.fireworks(_fires(now.at), _fire + dt, _fire)
		_fire += dt
	_show_title(now, t, dt)
	_white.color.a = move_toward(_white.color.a, 0.0, dt * 2.2)


# As a lens does: sharp where the shot looks, softer further behind.
func _focus() -> void:
	var lens: CameraAttributesPractical = cinema.camera.attributes
	if not lens:
		lens = CameraAttributesPractical.new()
		lens.dof_blur_far_enabled = true
		lens.dof_blur_amount = 0.055
		cinema.camera.attributes = lens
	# Fireworks and the big screen are far away and still what the shot is about.
	lens.dof_blur_far_enabled = _fire < 0.0 and not _shots[_shot].extra.get("sharp", false)
	var look := _vector(_shots[_shot].insert.cam.look if _done.get("hidden", false) else cinema._shot.cam.look)
	var gap: float = cinema.camera.global_position.distance_to(look)
	lens.dof_blur_far_distance = gap + (0.15 if _done.get("hidden", false) else 1.6 + gap * 0.5)
	lens.dof_blur_far_transition = gap * 2.5


func _light(now: Dictionary) -> void:
	# A shot in the shade or at dusk may bring a reflector of its own: "key": [x, y, z, strength] in the frame of the shot.
	var own: Array = now.extra.get("key", [])
	_key.visible = (not own.is_empty() or cinema._scene.get("night", false)) and _fire < 0.0 and not now.extra.get("unlit", false)
	if own.is_empty():
		_key.global_position = cinema.camera.global_transform * Vector3(1.1, 0.7, 0.2)
		_key.light_energy = 0.3
	else:
		_key.global_position = now.at * _vector(own)
		_key.light_energy = own[3]


## Who of the cast says the line that stands there now, or "".
func talker() -> String:
	if not playing(): return ""
	var who := ""
	var says: Array = cinema._shot.get("says", [])
	if cinema._line >= 0 and cinema._line < says.size(): who = says[cinema._line][0]
	if _shots[_shot].id == "graduation_polaroid" and cinema.words:
		who = _photo()
		if who == "solo": who = "trang"
		elif who == "multi_jealous":
			var share: float = float(cinema.words.find(" · ")) / cinema.words.length()
			who = "linh" if cinema._time < cinema._ends[0] + says[0][2] * share else "chi"
	return who


# Whoever speaks moves their hands and mouth, and everybody else looks there.
func _faces() -> void:
	var who := talker()
	var says: Array = cinema._shot.get("says", [])
	if who and _done.get("said") != cinema._line:
		_done["said"] = cinema._line
		# In a scene without a word about faces, a line says itself how it is meant.
		if cinema.cast.has(who) and not _shots[_shot].beats.any(func(b): return b[1] == "mood"): cinema.cast[who].mood(tone(says[cinema._line][1]), 0.0, 0.6)
	for tag in cinema.cast:
		var actor = cinema.cast[tag]
		# When all is said the hands rest too, however long the words stay on the screen.
		actor.talking = tag == who and not (actor.figure.says and actor.figure.says.over())
		if _done.has("look " + tag): continue
		if tag != who: actor.look(cinema.cast[who].global_position + Vector3.UP * (1.55 + cinema.cast[who].figure.lift) if cinema.cast.has(who) else null)
		else:
			var near: Variant = null
			var least := 6.0
			for other in cinema.cast:
				var gap: float = cinema.cast[other].global_position.distance_to(actor.global_position)
				if other != tag and cinema.cast[other].visible and gap < least:
					least = gap
					near = cinema.cast[other].global_position + Vector3.UP * (1.55 + cinema.cast[other].figure.lift)
			actor.look(near)


## A mood of people/life.gd from the marks of a line, the English one. Rough on purpose, and weak where it is used.
static func tone(line: Variant) -> String:
	var text: String = line.get("en", "") if line is Dictionary else str(line)
	if "haha" in text.to_lower(): return "grin"
	if "?!" in text or "!?" in text: return "surprised"
	if "!!" in text: return "angry"
	if text.begins_with("..."): return "worried"
	return "smile" if text.ends_with("!") else "neutral"


# Three beats of four seconds: each speaker has the picture alone.
func _one_at_a_time(now: Dictionary) -> void:
	var says: Array = cinema._shot.says
	var who: String = says[clampi(cinema._line, 0, says.size() - 1)][0]
	for tag in cinema.cast: cinema.cast[tag].visible = tag == who
	var at: Vector3 = cinema.cast[who].global_position
	var side: Basis = now.at.basis
	cinema.camera.look_at_from_position(at + side * Vector3(-0.7, 1.55, 2.5), at + side * Vector3(0.15, 1.35, 0))
	cinema.camera.fov = 32.0


func _insert(now: Dictionary, t: float) -> void:
	var page = _things.get("_page")
	var close: bool = not now.insert.is_empty() and t >= now.insert.from and t < now.insert.to
	if page: page.visible = close
	if not close: return
	var cam: Dictionary = now.insert.cam
	var k: float = (t - now.insert.from) / (now.insert.to - now.insert.from)
	cinema.camera.look_at_from_position(_vector(cam.from).lerp(_vector(cam.look), 0.07 * k), _vector(cam.look))
	cinema.camera.fov = cam.fov
	if page and page.has_meta("size"):
		# The whole page, as large as fits between the bars.
		var size: Vector2 = page.get_meta("size")
		var tall: float = 2.0 * _vector(cam.from).distance_to(_vector(cam.look)) * tan(deg_to_rad(cam.fov) * 0.5) * (1.0 - 2.0 * BAR)
		page.scale = Vector3.ONE * minf(tall * 0.92 / size.y, tall * 1.9 / size.x)
	if page: for actor in cinema.cast.values(): actor.visible = false
	_done["hidden"] = page != null


func _process(_dt: float) -> void:
	if _done.has("hidden") and _done.hidden and playing():
		var now: Dictionary = _shots[_shot]
		if cinema._time >= now.insert.to:
			_done.erase("hidden")
			for actor in cinema.cast.values(): actor.visible = true


func _beat(beat: Array, now: Dictionary) -> void:
	var actor = cinema.cast.get(beat[2]) if beat.size() > 2 and beat[2] is String else null
	match beat[1]:
		"act": if actor: actor.act(beat[3], 1e6 if beat[3] in ["sit_kerb", "arms_crossed", "hold_phone", "hold_slip", "wrap_hands", "wipe_board", "stand_easy"] else 0.0)
		"hold":
			var more: Dictionary = beat[5].duplicate() if beat.size() > 5 else {}
			if more.has("artifact"): more.reader = sandbox.artifact
			if actor: actor.hold(Things.make(beat[3], more), beat[4])
		"drop": if actor: actor.hold(null, beat[3])
		"mood": if actor: actor.mood(beat[3], 0.0, beat[4] if beat.size() > 4 else 1.0)
		"out":
			if actor and actor.held.has(beat[3]):
				for part in ["Flame", "Glow"]: for node in actor.held[beat[3]].find_children(part, "", true, false): node.hide()
		"look":
			if actor:
				_done["look " + beat[2]] = beat[3] != null
				if beat[3] == null: _done.erase("look " + beat[2])
				else: actor.look(now.at * _vector(beat[3]))
		"show": if _things.has(beat[2]): _things[beat[2]].show()
		"hide": if _things.has(beat[2]): _things[beat[2]].hide()
		"drive":
			if _things.has(beat[2]): _drives.append({"what": _things[beat[2]], "from": _things[beat[2]].global_position, "to": _ground(now.at * _vector(beat[3])) + Vector3.UP * beat[3][1], "long": float(beat[4]), "t": 0.0})
		"splash":
			for size in [0.05, 0.09]:
				var one := Things.burst(Things.PINK, 160, 5.5, 1.3, size)
				_set.add_child(one)
				one.global_position = now.at * _vector(beat[2])
			sandbox.sound("splash", now.at.origin)
		"thud": sandbox.sound("stamp", now.at.origin)
		"flash":
			_white.color.a = 1.0
			sandbox.sound("shutter", now.at.origin)
		"polaroid": _polaroid()
		"fireworks": _fire = 0.0


func _fires(at: Transform3D) -> Node3D:
	if not _things.has("_fires"):
		var out := Node3D.new()
		_set.add_child(out)
		# Always behind whoever stands there.
		out.global_transform = at
		_things["_fires"] = out
	return _things["_fires"]


# The photograph itself, white rim and all, comes out over the picture and stays.
# What the camera in the scene saw: without whoever holds it, the bars, the words and the white of its flash.
func _polaroid() -> void:
	if DisplayServer.get_name() == "headless": return
	var eye := SubViewport.new()
	eye.size = Vector2i(640, 640)
	eye.world_3d = cinema.camera.get_world_3d()
	eye.render_target_update_mode = SubViewport.UPDATE_ONCE
	var lens := Camera3D.new()
	eye.add_child(lens)
	add_child(eye)
	var from: Vector3 = _shots[_shot].at * Vector3(0, 1.5, 2.6)
	lens.look_at_from_position(from, _shots[_shot].at * Vector3(0, 1.32, 0))
	lens.fov = 38.0
	lens.make_current()
	for layer in range(1, 21): lens.set_cull_mask_value(layer, layer != 20)
	if cinema.cast.has("trang") and _photo() != "trang":
		for mesh in cinema.cast.trang.find_children("*", "VisualInstance3D", true, false): mesh.layers = 1 << 19
	var taken := eye.get_texture()
	_picture = Control.new()
	_picture.set_anchors_preset(Control.PRESET_CENTER)
	_overlay.add_child(_picture)
	_overlay.move_child(_picture, 0)
	var paper := ColorRect.new()
	paper.color = Color("fbfaf4")
	paper.size = Vector2(430, 500)
	paper.position = -paper.size * 0.5
	_picture.add_child(paper)
	var inside := TextureRect.new()
	inside.texture = taken
	inside.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inside.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	inside.position = Vector2(22, 22)
	inside.size = Vector2(386, 386)
	inside.clip_contents = true
	paper.add_child(inside)
	_picture.tree_exited.connect(eye.queue_free)
	_picture.rotation = deg_to_rad(-3.5)
	_picture.scale = Vector2.ONE * 0.6
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_picture, "scale", Vector2.ONE, 0.5)


func _show_title(now: Dictionary, t: float, dt: float) -> void:
	if now.title_at < 0.0 or t < now.title_at: return
	if _title < 0.0:
		_title = 0.0
		var whole: String = sandbox.loc.t("game.title")
		_name.text = whole.get_slice(" · ", 0)
		_line.text = whole.get_slice(" · ", 1) if " · " in whole else sandbox.loc.t("game.subtitle")
		sandbox.sound("stamp", now.at.origin)
	_title += dt
	var seen := smoothstep(0.0, 0.18, _title)
	_name.modulate.a = seen
	_line.modulate.a = smoothstep(0.5, 0.9, _title)
	_name.pivot_offset = _name.size * 0.5
	_name.scale = Vector2.ONE * lerpf(1.7, 1.0, 1.0 - pow(1.0 - minf(_title / 0.22, 1.0), 3))
	cinema.curtain.visible = true
	cinema.curtain.color.a = maxf(cinema.curtain.color.a, 0.72 * seen)


func _ended(skipped: bool) -> void:
	_clear()
	finished.emit(skipped)


func _clear() -> void:
	_key.hide()
	if is_instance_valid(_set): _set.queue_free()
	_set = null
	_things.clear()
	_drives.clear()
	_name.modulate.a = 0.0
	_line.modulate.a = 0.0
	_white.color.a = 0.0
	if is_instance_valid(_picture): _picture.queue_free()
	_picture = null


func skip() -> void:
	if playing(): cinema.skip()


func abort() -> void:
	if cinema: cinema.abort()
	_clear()
