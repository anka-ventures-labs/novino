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
const Lens := preload("res://place/lens.gd")
const Astride := preload("res://place/astride.gd")
const CINEMA := "res://addons/anka_world/staging/cinema.gd"
const STEAM := "res://addons/anka_world/vehicles/steam.gd"
const WALK := 1.35
const BAR := 0.115        # the black of cinema.gd, above and below
const INSERT := 3.0
## Where somebody sits or leans whom a shot does not put on a scooter, in the words of a vehicle's sheet: on the edge of a saddle with both feet on the ground,
## against a wall or a car, and behind the wheel of the buggy.
const SEATS := {
	"perch": {"hip": [0, 0.865, 0.02], "feet": [0.135, 0.088, -0.34], "hands": [0.16, 0.93, -0.19], "knees": 0.05, "lean": 5},
	"lean": {"hip": [0, 0.90, 0.07], "feet": [0.115, 0.088, -0.17], "knees": 0.0, "lean": -9},
	"buggy": {"hip": [0, 0.965, -0.17], "feet": [0.12, 0.535, -0.66], "grips": [0.15, 1.15, -0.60], "bar": [0.94, -0.28, 0.20], "knees": 0.08, "lean": 2}}
## The driver of the buggy sits on the left.
const BUGGY := Vector3(-0.32, 0, 0)
## Đức's high-tops, which Neon names and a printout of the gate camera shows. The clothes of the cast have one colour of shoes for a whole team.
const SHOES := {"duc": Color("f2691c")}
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
var _rides := {}		# who sits on what: {"seat": Astride, "on", "at", "more", "visor", "lifts"}
var _twirls := []
var _flies := []
var _done := {}
var _shot := -1
var _fire := -1.0
var _title := -1.0
var _settling := 0
var lens := Lens.new()
## Lamps are lit, and the sun is gone or nearly so.
var late := false
var _idle := {}		# seconds until somebody who only listens moves again
var _dice := RandomNumberGenerator.new()
var _ours := false		# whether place/lens.gd films this shot


func setup(host) -> void:
	sandbox = host
	cinema = load(CINEMA).new()
	add_child(cinema)
	cinema.finished.connect(_ended)
	add_child(lens)
	lens.setup(self)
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
	for shot in shots:
		var apart: Array = staging.get("%s/%s" % [scene.id, shot.id], {}).get("parts", [])
		if apart.is_empty(): said.shots.append(_translate(scene, shot, vars))
		# Each of its lines is said somewhere else in the town.
		for i in apart.size():
			var who: String = shot.says[i][0]
			said.shots.append(_translate(scene, shot.merged({"says": [shot.says[i]], "duration": shot.says[i][2] + 0.35, "place": apart[i].get("place", shot.get("place", scene.place)), "put": {who: [0, 0, 0, 0]}, "go": {}}, true), vars, apart[i]))
	for tag in scene.cast:
		if shots.any(func(s): return s.get("put", {}).has(tag)) or _shots.any(func(s): return s.extra.get("put", {}).has(tag)): said.cast[tag] = scene.cast[tag]
	for known in _shots: for tag in known.extra.get("cast", {}): said.cast[tag] = {"role": _role(known.extra.cast[tag])}
	_first(said)
	if scene.kind != "busted_gag":
		for shot in said.shots: for row in shot.put: if row[0] == "player": left_at = _vector(row[1])
	return _begin(said)


## How long two lines of that length are read, whichever language is on.
static func reading(pair: Dictionary) -> float: return 0.9 + maxi(pair.en.length(), pair.vi.length()) * 0.05


# One shot of the script as cinema.gd reads it. Everything becomes a point in the town, so shots of one scene may be far apart.
func _translate(scene: Dictionary, shot: Dictionary, vars: Dictionary, extra := {}) -> Dictionary:
	if extra.is_empty(): extra = staging.get("%s/%s" % [scene.id, shot.id], {})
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
	# A moment in staging.json is a number of the script's seconds, or it goes with the words: "1" when the second line begins, "1+0.8" that many seconds
	# later, "1%70" when so much of it is over, "1%70-0.3", "end-2".
	var when := func(moment: Variant) -> float:
		if moment is String:
			var line: String = moment.get_slice("+", 0).get_slice("-", 0).get_slice("%", 0)
			var n := ours.size() - 1 if line == "end" else int(line) + 1
			var from := ours[n]
			if "%" in moment: from = lerpf(from, ours[n + 1], float(moment.get_slice("%", 1).get_slice("+", 0).get_slice("-", 0)) * 0.01)
			return maxf(0.0, from + (float(moment.get_slice("+", 1)) if "+" in moment else -float(moment.get_slice("-", 1)) if "-" in moment else 0.0))
		var t := float(moment)
		for i in range(1, hers.size()):
			if t <= hers[i]: return remap(t, hers[i - 1], hers[i], ours[i - 1], ours[i]) if hers[i] > hers[i - 1] else ours[i]
		return ours[-1] + t - hers[-1]
	out.time = ours[-1] + (3.6 if extra.get("title", false) else 0.0)
	var stands := {}
	for tag in shot.get("put", {}): stands[tag] = extra.get("put", {}).get(tag, shot.put[tag])
	# Who is named in the script and not in its list, such as the rest of six scooters.
	for tag in extra.get("cast", {}): stands[tag] = extra.put[tag]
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
	beats.sort_custom(func(a, b): return a[0] < b[0])
	var cuts := []
	for cut in extra.get("cuts", []): cuts.append(cut.merged({"t": when.call(cut.at)}))
	cuts.sort_custom(func(a, b): return a.t < b.t)
	var known := {"extra": extra, "at": at, "beats": beats, "cuts": cuts, "walks": walks, "insert": {}, "id": shot.id, "title_at": ours[-1] if extra.get("title", false) else -1.0}
	if shot.has("insert"):
		var begins: float = when.call(extra.get("insert_at", shot.insert.at))
		known.insert = {"from": begins, "to": begins + extra.get("insert_for", INSERT), "cam": _camera(extra.get("insert_cam", shot.insert.cam), at), "mark": shot.insert.get("mark", "")}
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
## "talk/<id>" in staging.json may add who else is there ("cast", "put"), what stands there ("sets") and what is done in which line ("beats", "0" is the first line,
## in seconds after it begins).
func talk(rows: Array, where: Transform3D, stands := {}, vars := {}, id := "") -> bool:
	if rows.is_empty(): return false
	_open(-1.0, false)
	var tags := []
	for row in rows: if row.get("who", "") and not tags.has(row.who): tags.append(row.who)
	if not tags.has("player"): tags.push_front("player")
	var left := {"player": Vector3(-0.62, 0, 0.1)}
	var others := tags.filter(func(t): return t != "player")
	for i in others.size(): left[others[i]] = Vector3(0.62 + 0.75 * i, 0, -0.1 - 0.45 * i)
	left.merge(stands, true)
	var told: Dictionary = staging.get("talk/" + id, {})
	var turned := {}
	for tag in told.get("put", {}):
		var p: Array = told.put[tag]
		left[tag] = _vector(p)
		if p.size() > 3: turned[tag] = float(p[3])
	var hour: float = sandbox.main.clock.hour
	var said := {"cast": {}, "shots": [], "night": hour < 6.0 or hour > 18.3}
	for tag in left: said.cast[tag] = {"role": _role(told.get("cast", {}).get(tag, tag))}
	var delivery: bool = sandbox.carrying == "tray" and left.has("bql_guard")
	var middle := Vector3.ZERO
	for tag in tags: middle += left[tag] / tags.size()
	var turn := rad_to_deg(where.basis.get_euler().y)
	var put := []
	for tag in left:
		var to: Vector3 = (left.get(others[0], middle) if tag == "player" and others else left.player) - left[tag]
		put.append([tag, _point(where, _list(left[tag])), turn + rad_to_deg(turned.get(tag, atan2(to.x, to.z)))])
	for i in rows.size():
		var who: String = rows[i].get("who", "")
		var shot := {"says": [[who if left.has(who) else "player", {"en": rows[i].en, "vi": rows[i].vi, "vars": vars}, reading(rows[i])]], "lead": 0.35 if i == 0 else 0.12}
		if i == 0: shot.put = put
		var known := {"extra": {}, "at": where, "beats": [[0.0, "act", who, ["talk_a", "talk_b", "talk_c"][i % 3]]] if left.has(who) else [], "cuts": [], "walks": [], "insert": {}, "id": str(i), "title_at": -1.0}
		if told:
			known.extra.sets = told.get("sets", [])
			if told.has("sharp"): known.extra.sharp = told.sharp
			var mine: Array = told.get("beats", {}).get(str(i), []).map(func(b): return [shot.lead + float(b[0])] + b.slice(1))
			# What is written for a line goes before what any line does.
			if mine.any(func(b): return b[1] == "act" and b[2] == who): known.beats = []
			known.beats = known.beats + mine
			known.beats.sort_custom(func(a, b): return a[0] < b[0])
		if others: known.cuts = _covers(rows, i, left, others[0], shot.lead, shot.says[0][2])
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


# How one line of a talk is cut: whoever says it, now over a shoulder and now alone, and in a long one whoever has to listen to it.
func _covers(rows: Array, i: int, left: Dictionary, friend: String, lead: float, seconds: float) -> Array:
	var who: String = rows[i].get("who", "")
	if not left.has(who): return [{"t": 0.0, "on": ["player", friend], "size": "waist", "push": 0.1, "safe": true}]
	var to := "player"
	if who == "player":
		to = friend
		for k in range(i - 1, -1, -1):
			if rows[k].get("who", "") != "player" and left.has(rows[k].get("who", "")):
				to = rows[k].who
				break
	var out := []
	if i == 0: out.append({"t": 0.0, "on": ["player", friend], "size": 1.5, "push": 0.2, "safe": true})
	var said := {"t": lead + seconds * 0.38 if i == 0 else 0.0, "on": who, "safe": true, "push": 0.06}
	if i % 3 == 1: said.merge({"to": to, "size": "chest"})
	elif i % 3 == 2: said.merge({"to": to, "size": "close"})
	else: said.merge({"over": to, "size": "chest"})
	out.append(said)
	if seconds > 5.5:
		out.append({"t": lead + seconds * 0.60, "on": to, "to": who, "size": "close", "push": 0.03, "safe": true})
		out.append({"t": lead + seconds * 0.80, "on": who, "to": to, "size": "close" if i % 3 != 2 else "chest", "push": 0.04, "safe": true})
	return out


## "coach_minh" and other voices that the cast does not list borrow a body.
func _role(tag: String) -> String:
	if sandbox._wardrobe.cast.has(tag): return tag
	return {"coach_minh": "chu_tam", "customer": "adult_resident", "guest": "adult_resident", "dispatch": "student"}.get(tag, "student")


# --- running it

func _open(hour: float, moves_on: bool) -> void:
	var now: float = hour if hour >= 0.0 else sandbox.main.clock.hour
	late = now < 6.0 or now > 18.0
	_shots = []
	_shot = -1
	_fire = -1.0
	_title = -1.0
	_done.clear()
	_drives.clear()
	_idle.clear()
	_dice.seed = 18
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
	if SHOES.has(id): for paint in out.figure.paints: paint.set_shader_parameter("shoes", SHOES[id])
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
	_twirls.clear()
	for tag in _rides.keys(): _gets_off(tag)
	for one in _flies: one.what.queue_free()
	_flies.clear()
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
		cinema.cast[tag].visible = cinema._placed.has(tag)
		# Somebody who stays goes on with what they do. Whoever stands elsewhere now begins anew.
		if now.cuts and cinema._shot.get("put", []).any(func(row): return row[0] == tag): cinema.cast[tag].reset()
		# By night each single hair was drawn again into the shadow picture of every lamp, 5 to 8 ms with close faces. The head throws its shadow without it.
		for lock: GeometryInstance3D in cinema.cast[tag].figure.locks:
			if not lock: continue
			lock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if late else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if late:
			# On a layer of their own, so that a lamp can leave them out.
			for part: GeometryInstance3D in cinema.cast[tag].figure.find_children("*", "GeometryInstance3D", true, false): Lens.moves(part, part.layers & ~1 | Lens.CAST)
		cinema.cast[tag].hold(null, "right")
		cinema.cast[tag].hold(null, "left")
		cinema.cast[tag].wears_on_face(null)
		if tag == "player" and now.extra.get("tray", false): cinema.cast[tag].serve(Things.make("tray"))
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


# What a line quotes, so that the note on the fridge says what is read from it.
func _quoted(token: String) -> String:
	var text: String = _pair(token)[sandbox.loc.language]
	return text.get_slice("'", 1) if text.count("'") >= 2 else text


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
		if more.has("quotes"): more.note = _quoted(more.quotes)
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
		# true, or how bright: what stands close before a full beam burns out.
		if row.get("lamp", false):
			var beam := SpotLight3D.new()
			beam.light_color = Color("fff1d6")
			beam.light_energy = 3.0 if row.lamp is bool else float(row.lamp)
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
		if drive.turns: drive.what.global_rotation.y = lerp_angle(drive.yaw, drive.yaw + drive.turns, k)
		drive.what.set_meta("speed", drive.from.distance_to(drive.to) / drive.long * 6.0 * drive.t * (1.0 - drive.t))
		if drive.what.has_method("move"): drive.what.move(dt, drive.what.get_meta("speed"), 0.0)
	_fly(dt)
	for tag in _rides: _seat(tag)
	_faces()
	_listens(dt)
	for tag in cinema.cast:
		if _rides.has(tag): _ride(dt, _rides[tag])
		elif cinema._placed.has(tag): cinema.cast[tag].step(dt)
	_twirl(dt)
	_ours = lens.step(dt, _shot, now, t)
	if not _ours: _light(now)
	_insert(now, t)
	_focus()
	_goes_on(dt, now)
	if _fire >= 0.0:
		Things.fireworks(_fires(now.at), _fire + dt, _fire)
		_fire += dt
	_show_title(now, t, dt)
	_white.color.a = move_toward(_white.color.a, 0.0, dt * 2.2)


# As a lens does: sharp where the shot looks, softer further behind.
func _focus() -> void:
	var glass: CameraAttributesPractical = cinema.camera.attributes
	if not glass:
		glass = CameraAttributesPractical.new()
		glass.dof_blur_far_enabled = true
		glass.dof_blur_amount = 0.055
		cinema.camera.attributes = glass
	if _ours and not _done.get("hidden", false):
		lens.focus(glass)
		return
	glass.dof_blur_near_enabled = false
	# Fireworks and the big screen are far away and still what the shot is about.
	glass.dof_blur_far_enabled = _fire < 0.0 and not _shots[_shot].extra.get("sharp", false)
	var look := _vector(_shots[_shot].insert.cam.look if _done.get("hidden", false) else cinema._shot.cam.look)
	var gap: float = cinema.camera.global_position.distance_to(look)
	glass.dof_blur_far_distance = gap + (0.15 if _done.get("hidden", false) else 1.6 + gap * 0.5)
	glass.dof_blur_far_transition = gap * 2.5


# For talks in missions and shots without cuts: the light stands beside the camera.
func _light(now: Dictionary) -> void:
	lens.beside(cinema.camera, now, cinema._scene.get("night", false))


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
			var to := _told(who)
			var least := 6.0 if to == "" else 0.0
			if to: near = cinema.cast[to].global_position + Vector3.UP * (1.55 + cinema.cast[to].figure.lift)
			for other in cinema.cast:
				var gap: float = cinema.cast[other].global_position.distance_to(actor.global_position)
				if other != tag and cinema.cast[other].visible and gap < least:
					least = gap
					near = cinema.cast[other].global_position + Vector3.UP * (1.55 + cinema.cast[other].figure.lift)
			actor.look(near)


# Whom a line is said to, as the cuts have it: the last one that showed the speaker, or the first that will.
func _told(who: String) -> String:
	var out := ""
	for cut in _shots[_shot].cuts:
		var to: Variant = cut.get("to", cut.get("over", ""))
		if cut.get("on") is String and cut.on == who and to is String and cinema.cast.has(to) and (out == "" or cut.t <= cinema._time + 0.05): out = to
	return out


## A mood of people/life.gd from the marks of a line, the English one. Rough on purpose, and weak where it is used.
static func tone(line: Variant) -> String:
	var text: String = line.get("en", "") if line is Dictionary else str(line)
	if "haha" in text.to_lower(): return "grin"
	if "?!" in text or "!?" in text: return "surprised"
	if "!!" in text: return "angry"
	if text.begins_with("..."): return "worried"
	return "smile" if text.ends_with("!") else "neutral"


# Whoever listens is not a statue: now and then the weight goes over to the other foot, or the head says that it was heard.
func _listens(dt: float) -> void:
	var who := talker()
	for tag in cinema.cast:
		var actor = cinema.cast[tag]
		_idle[tag] = _idle.get(tag, _dice.randf_range(0.6, 2.6)) - dt
		if _idle[tag] > 0.0 or not actor.visible or actor.speed > 0.1 or actor.doing() or tag == who: continue
		_idle[tag] = _dice.randf_range(3.6, 7.5)
		actor.act("nod" if who and _dice.randf() < 0.22 else "shift_l" if _dice.randf() < 0.5 else "shift_r")
		actor._plays[-1].much = _dice.randf_range(0.6, 1.0)
		actor._plays[-1].rate = _dice.randf_range(0.75, 1.1)


# The town behind them does not hold its breath. Cars stop before the scene and passers-by go round it: see life.gd.
func _goes_on(dt: float, now: Dictionary) -> void:
	var main = sandbox.main
	if _settling > 0 or not main.parts.has("life") or sandbox._sheltered: return
	var room: float = main.parts.life._set[1] if main.parts.life._set else 4.0
	main.traffic.step(dt, main.on_the_road() + [{"at": now.at.origin, "radius": room * 0.5, "velocity": Vector3.ZERO}])
	main.parts.life.think(dt, cinema.camera.global_position)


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
			lens.seen()


func _beat(beat: Array, now: Dictionary) -> void:
	var actor = cinema.cast.get(beat[2]) if beat.size() > 2 and beat[2] is String else null
	match beat[1]:
		"is": if actor: actor.is_at(beat[3], beat[4] if beat.size() > 4 else 1e6)
		"walk":
			if actor: cinema._walk[beat[2]] = [_vector(_point(now.at, beat[3])), beat[4] if beat.size() > 4 else WALK]
		"stand":
			if actor:
				cinema._walk.erase(beat[2])
				actor.global_transform = Transform3D(now.at.basis * Basis(Vector3.UP, PI + beat[3][3]), _vector(_point(now.at, beat[3])))
		"face":
			if actor:
				var to: Vector3 = (cinema.cast[beat[3]].global_position if beat[3] is String else now.at * _vector(beat[3])) - actor.global_position
				to.y = 0.0
				if to.length() > 0.05: actor.global_basis = Basis.looking_at(to)
		"fly": _throw(beat, now)
		"act": if actor: actor.act(beat[3], beat[4] if beat.size() > 4 else 1e6 if beat[3] in ["sit_kerb", "arms_crossed", "hold_phone", "hold_slip", "hold_cake", "wrap_fist", "hold_out", "wrap_hands", "wipe_board", "stand_easy", "sit_kerb", "sit_talk", "chair", "chair_talk", "stool", "lean", "wipe_low", "sit_propped"] else 0.0)
		"hold":
			var more: Dictionary = beat[5].duplicate() if beat.size() > 5 else {}
			if more.has("artifact"): more.reader = sandbox.artifact
			var thing := Things.make(beat[3], more)
			if more.has("turned"): thing.rotation_degrees = _vector(more.turned)
			if actor: actor.hold(thing, beat[4])
		"wears": if actor: actor.wears_on_face(Things.make(beat[3]) if beat[3] else null)
		"drop": if actor: actor.hold(null, beat[3])
		"mood": if actor: actor.mood(beat[3], 0.0, beat[4] if beat.size() > 4 else 1.0)
		"out":
			if actor and actor.held.has(beat[3]):
				for part in ["Flame", "Glow"]: for node in actor.held[beat[3]].find_children(part, "", true, false): node.hide()
		"look":
			if actor:
				_done["look " + beat[2]] = beat[3] != null
				if beat[3] == null: _done.erase("look " + beat[2])
				else: actor.look(cinema.cast[beat[3]].global_position + Vector3.UP * (1.55 + cinema.cast[beat[3]].figure.lift) if beat[3] is String else now.at * _vector(beat[3]))
		"show": if _things.has(beat[2]): _things[beat[2]].show()
		"hide": if _things.has(beat[2]): _things[beat[2]].hide()
		"drive":
			if _things.has(beat[2]):
				_drives.append({"what": _things[beat[2]], "from": _things[beat[2]].global_position, "to": _ground(now.at * _vector(beat[3])) + Vector3.UP * beat[3][1], "long": float(beat[4]), "t": 0.0,
					"yaw": _things[beat[2]].global_rotation.y, "turns": float(beat[5]) if beat.size() > 5 else 0.0})
		"ride": if actor: _gets_on(beat, now)
		"gets_off": _gets_off(beat[2])
		"visor": if _rides.has(beat[2]): _rides[beat[2]].lifts = [float(beat[3]), float(beat[4]) if beat.size() > 4 else 0.0]
		"twirl": if actor and actor.held.has(beat[3]): _twirls.append({"what": actor.held[beat[3]].get_child(0).get_child(0), "turns": float(beat[4]), "long": float(beat[5]), "t": 0.0})
		"splash":
			for size in [0.05, 0.09]:
				var one := Things.burst(Things.PINK, 160, 5.5, 1.3, size)
				_set.add_child(one)
				one.global_position = now.at * _vector(beat[2])
			sandbox.sound("splash", now.at.origin)
		"blow": _whistles(now)
		"thud": sandbox.sound("stamp", now.at.origin)
		"flash":
			_white.color.a = 1.0
			sandbox.sound("shutter", now.at.origin)
		"polaroid": _polaroid()
		"fireworks": _fire = 0.0


# [when, "ride", who, what they sit on, {…}]: a vehicle or a thing of the shot, or a place [x, 0, z, yaw] with "as", one of SEATS. "pillion" behind somebody, "off" from
# the middle of what they sit on, "helmet" as place/things.gd makes one, "in" the seconds that it takes to get on. They talk, look and use their hands as on foot.
func _gets_on(beat: Array, now: Dictionary) -> void:
	_gets_off(beat[2])
	var more: Dictionary = beat[4] if beat.size() > 4 else {}
	var actor = cinema.cast[beat[2]]
	cinema._walk.erase(beat[2])
	var seat := Astride.new()
	_set.add_child(seat)
	_rides[beat[2]] = {"seat": seat, "on": beat[3] if beat[3] is String else "", "more": more, "visor": 0.0, "lifts": [],
		"at": Transform3D.IDENTITY if beat[3] is String else Transform3D(now.at.basis * Basis(Vector3.UP, PI + beat[3][3]), _vector(_point(now.at, beat[3])))}
	var from: Transform3D = actor.figure.global_transform
	_seat(beat[2])
	actor.figure.global_transform = from
	seat.borrow(actor, true)
	if more.has("in"): seat.gets_on(more.in)


func _gets_off(tag: String) -> void:
	if not _rides.has(tag): return
	var seat: Astride = _rides[tag].seat
	_rides.erase(tag)
	if not is_instance_valid(seat): return
	if is_instance_valid(seat.who):
		var actor = seat.who
		seat.give_back()
		actor.reset()
	seat.queue_free()


func _under(ride: Dictionary) -> Transform3D:
	if not ride.on: return ride.at
	if not _things.has(ride.on): return ride.seat.global_transform
	return _things[ride.on].global_transform * Transform3D(Basis.IDENTITY, _vector(ride.more.off) if ride.more.has("off") else BUGGY if ride.more.get("as") == "buggy" else Vector3.ZERO)


# The actor is where they sit, for whoever looks at them and for the lens.
func _seat(tag: String) -> void:
	var ride: Dictionary = _rides[tag]
	var at := _under(ride)
	var behind := 0.0
	if ride.on and not ride.more.has("as") and _things.has(ride.on): behind = _things[ride.on].sheet["pillion" if ride.more.get("pillion", false) else "rider"].hip[2]
	cinema.cast[tag].global_transform = Transform3D(at.basis.orthonormalized(), at * Vector3(0, 0, behind))


func _ride(dt: float, ride: Dictionary) -> void:
	var on = _things.get(ride.on)
	var how := {"at": _under(ride), "pillion": ride.more.get("pillion", false), "speed": on.get_meta("speed", 0.0) if on else 0.0, "helmet": ride.more.get("helmet"), "acts": true}
	if ride.more.has("as"): how.seat = SEATS[ride.more.as]
	else: how.car = on
	ride.seat.step(dt, how)
	if ride.lifts:
		ride.visor = move_toward(ride.visor, ride.lifts[0], dt / ride.lifts[1] if ride.lifts[1] > 0.0 else 1.0)
	if how.helmet is Dictionary: ride.seat.lifts_visor(smoothstep(0.0, 1.0, ride.visor))


func _whistles(now: Dictionary) -> void:
	if DisplayServer.get_name() == "headless": return
	var one := AudioStreamPlayer3D.new()
	one.stream = Things.shrill()
	one.unit_size = 9.0
	one.volume_db = -5.0
	_set.add_child(one)
	one.global_position = cinema.cast.chu_hung.global_position + Vector3.UP * 1.6 if cinema.cast.has("chu_hung") else now.at.origin
	one.play()


# What a hand holds turns in it, about the line out of the palm.
func _twirl(dt: float) -> void:
	for one in _twirls:
		one.t = minf(one.t + dt / one.long, 1.0)
		if is_instance_valid(one.what): one.what.rotation.z = smoothstep(0.0, 1.0, one.t) * TAU * one.turns
	_twirls = _twirls.filter(func(one): return one.t < 1.0)


# Something goes through the air from one hand to another, or to a place: [when, "fly", thing, from, to, seconds, what it is like].
func _throw(beat: Array, now: Dictionary) -> void:
	var more: Dictionary = beat[6].duplicate() if beat.size() > 6 else {}
	if more.has("artifact"): more.reader = sandbox.artifact
	var what := Things.make(beat[2], more)
	_set.add_child(what)
	var from: Vector3 = cinema.cast[beat[3]].palm() if beat[3] is String else now.at * _vector(beat[3])
	_flies.append({"what": what, "from": from, "to": beat[4], "long": float(beat[5]), "t": 0.0, "at": now.at})
	what.global_position = from


func _fly(dt: float) -> void:
	for one in _flies:
		one.t += dt / one.long
		if not is_instance_valid(one.what) or one.t >= 1.0:
			if is_instance_valid(one.what): one.what.queue_free()
			continue
		var to: Vector3 = cinema.cast[one.to].palm() if one.to is String else one.at * _vector(one.to)
		one.what.global_position = one.from.lerp(to, one.t) + Vector3.UP * 0.32 * 4.0 * one.t * (1.0 - one.t)
		one.what.rotation = Vector3(one.t * 7.0, one.t * 4.0, 0.0)
	_flies = _flies.filter(func(one): return one.t < 1.0)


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
	var glass := Camera3D.new()
	eye.add_child(glass)
	add_child(eye)
	var from: Vector3 = _shots[_shot].at * Vector3(0, 1.5, 2.6)
	glass.look_at_from_position(from, _shots[_shot].at * Vector3(0, 1.32, 0))
	glass.fov = 38.0
	glass.make_current()
	for layer in range(1, 21): glass.set_cull_mask_value(layer, layer != 20)
	if cinema.cast.has("trang") and _photo() != "trang":
		for mesh in cinema.cast.trang.find_children("*", "VisualInstance3D", true, false): Lens.moves(mesh, 1 << 19)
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
	lens.rest()
	_flies.clear()
	_twirls.clear()
	for tag in _rides.keys(): _gets_off(tag)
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
