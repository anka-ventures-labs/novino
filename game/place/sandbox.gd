extends Node
## The town owns motion. This host owns campaign time, presentation boundaries
## and the one shared set of screens. Standalone practice never builds it.
const Story := preload("story.gd")
const Heat := preload("heat.gd")
const Arena := preload("arena.gd")
const Wardrobe := preload("wardrobe.gd")
const Bears := preload("bears.gd")
const Cinema := "res://addons/anka_world/staging/cinema.gd"
const CLIPS := "res://assets/walkers/rocketbox/clips.res"
const Keys := preload("res://addons/anka_world/interface/keys.gd")
const BINDINGS := [
	{"id": "use", "keys": [KEY_E], "in": ["foot"], "says": "Use"},
	{"id": "ride", "keys": [KEY_F], "in": ["foot"], "says": "Hop on / borrow"},
	{"id": "skip", "keys": [KEY_ESCAPE], "in": ["scene"], "says": "Skip"},
	{"id": "counter", "keys": [KEY_C], "in": ["fight"], "says": "Counter"},
	{"id": "dodge", "keys": [KEY_SPACE], "in": ["fight"], "says": "Dodge"},
	{"id": "heavy", "keys": [KEY_R], "in": ["fight"], "says": "Heavy"},
	{"id": "lang", "keys": [KEY_F8], "says": "EN / VI"},
	{"id": "menu", "keys": [KEY_ESCAPE], "in": ["foot", "car"], "says": "Menu"},
	{"id": "artifacts", "keys": [KEY_J], "says": "Artifacts"},
	{"id": "arena", "keys": [KEY_B], "in": ["foot"], "says": "Practice"},
]

var main
var loc := preload("loc.gd").new()
var hud := preload("res://ui/hud.gd").new()
var menu := preload("res://ui/menu.gd").new()
var card := preload("res://ui/card.gd").new()
var artifact := preload("res://ui/artifact.gd").new()
var story := Story.new(loc)
var heat := Heat.new(story)
var arena := Arena.new()
var cinema
var now_s := 0.0
var started := false
var _initial := {}
var _token := ""
var _spoken := ""
var _mission := ""
var _target := ""
var _last_read := ""
var _grab := 0.0
var _practice := SubViewportContainer.new()
var _stage := SubViewport.new()
var _fallen: CharacterBody3D
var _body
var _down := 0.0
var _wardrobe := Wardrobe.new()


static func available() -> bool:
	return ResourceLoader.exists(Story.LINE) and ResourceLoader.exists(Story.TRIP) and FileAccess.file_exists("res://story/missions.json")


static func bind_keys(old) -> void:
	var rows: Array = old.keys.rows.duplicate(true)
	# Hanoi's hint still asks for the cap of enter. Only ride handles F on foot.
	for row in rows:
		if row.id == "enter": row["in"] = ["legacy"]
	for binding in BINDINGS: rows.append(binding.merged({"group": "World"}))
	old.keys = Keys.new(rows)


func setup(place) -> void:
	main = place
	# Settings still accept F8 while the arena pauses its own fight.
	process_mode = PROCESS_MODE_ALWAYS
	_practice.process_mode = PROCESS_MODE_PAUSABLE
	main.hour = story.trip.hour
	# Older Trip readers ignore unknown currency fields.
	story.trip.rules.currency.group = "."
	main.hud.trip.hide()
	for screen in [hud, menu, card, artifact]: add_child(screen)
	hud.setup(loc, main.hud.keys.cap)
	for screen in [menu, card, artifact]: screen.setup(loc)
	# A separate world keeps the practice lights, floor and fighters out of
	# Ocean Park. Arena.setup owns the menu's launch and customization signals.
	add_child(_practice)
	_practice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_practice.stretch = true
	_practice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_practice.hide()
	_stage.own_world_3d = true
	_practice.add_child(_stage)
	_stage.add_child(arena)
	arena.setup({"loc": loc, "hud": hud, "menu": menu, "card": card})
	arena.entered.connect(_entered)
	arena.left.connect(_left)
	arena.start_new_game.connect(start_new_game)
	menu.continue_game.connect(menu.close)
	menu.closed.connect(_resume)
	menu.quit_requested.connect(func(): main.autosave(); get_tree().quit())
	artifact.inspected.connect(story.inspect_artifact)
	artifact.closed.connect(func(_id): _resume())
	card.closed.connect(_card_closed)
	if ResourceLoader.exists(Cinema):
		cinema = load(Cinema).new()
		add_child(cinema)
		cinema.finished.connect(_finished)
	loc.changed.connect(_language)
	var prefs: Dictionary = main.keep.read("settings")
	menu.apply_settings(prefs)
	loc.language = prefs.get("language", "en")
	menu.settings_changed.connect(func(settings): main.keep.write("settings", settings))
	_initial = main.snapshot().duplicate(true)
	layout()


func title(saved: bool) -> void:
	started = saved
	menu.set_has_save(saved)
	menu.open()
	_ui(true)


func start_new_game(config: Dictionary) -> void:
	menu.close()
	if started: main.restore(_initial.duplicate(true))
	loc.set_player_name(config.player_name)
	story.hair = config.hair
	story.outfit = config.outfit
	arena.senior = config.duplicate()
	started = true
	menu.set_has_save(true)
	_resume()


func _resume() -> void:
	if arena.state: return
	main.camera.make_current()
	_ui(false)
	hud.visible = true
	_mission = "-"
	_draw()


func _ui(open: bool) -> void:
	main.hud.visible = not open
	main.hud.set_process_unhandled_key_input(not open)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED


func _entered(_id: String) -> void:
	_practice.show()
	_ui(true)
	if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _left() -> void:
	_practice.hide()
	_ui(true)


func layout() -> void:
	# Hanoi recalculates these positions whenever the gear or viewport changes.
	main.hud.gauge.position.y = 200
	main.hud.dial.position.y = 280
	main.hud.hint.visible = not main.hud.hint.rows.is_empty() and not hud.spoken.visible and not hud.prompt_box.get_child_count()
	var marks := []
	if _target:
		var goal := _frame(_target).origin
		marks.append({"at": goal + Vector3.UP * 2.0, "label": "%d m" % roundi(position().distance_to(goal)), "key": "•", "near": 1.0})
	main.hud.marks.show_marks(main.camera, marks)


func blocked() -> bool:
	return not started or menu.visible or artifact.visible or card.visible or arena.state != "" or (cinema and cinema.playing()) or not story.pending.is_empty()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and main.hud.keys.pressed(event, "scene") == "lang":
		hud.toggle_language()
		get_viewport().set_input_as_handled()
	elif arena.state and not menu.visible:
		_stage.push_input(event, true)
		get_viewport().set_input_as_handled()
	elif cinema and cinema.playing() and main.hud.keys.pressed(event, "scene") == "skip":
		cinema.request_skip()
		get_viewport().set_input_as_handled()
	elif card.visible and event.is_action_pressed("ui_cancel"):
		if card.showing() != "busted": card.dismiss()
		get_viewport().set_input_as_handled()
	elif not menu.visible and not artifact.visible and blocked() and event is InputEventKey:
		get_viewport().set_input_as_handled()


func act(id: String) -> bool:
	if id == "lang":
		hud.toggle_language()
		return true
	if blocked() or falling(): return true
	match id:
		"menu", "arena":
			title(true)
			if id == "arena": menu.show_panel("practice")
		"artifacts": _read()
		"use":
			if not _read(true) and main.parts.has("driving"): main.parts.driving.strike(main.walker.body)
		"later", "hour_later":
			story.perform(("hours 0.25" if id == "later" else "hours 1").split(" "))
			main.hour = story.trip.hour
			main.light()
		_: return false
	return true


func _read(objective_only := false) -> bool:
	var id := ""
	for item in story.acquired:
		if not story.inspected.has(item):
			id = item
			break
	if not id and not objective_only and story.acquired:
		var items: Array = story.acquired.keys()
		id = items[(items.find(_last_read) + 1) % items.size()]
	if not id or not artifact.open(id): return false
	_last_read = id
	_ui(true)
	return true


func snapshot() -> Dictionary:
	return {"story": story.snapshot(), "heat": heat.snapshot(), "now_s": now_s, "grab": _grab}


func restore(data: Dictionary) -> void:
	if not data: return
	_token = ""
	if cinema: cinema.abort()
	_recover()
	hud.hush()
	while card.showing(): card.dismiss()
	story.restore(data.story)
	heat.restore(data.heat)
	now_s = data.now_s
	_grab = data.get("grab", 0.0)
	arena.senior = {"player_name": loc.player_name, "hair": story.hair, "outfit": story.outfit}
	_mission = "-"
	_draw()


func position() -> Vector3:
	return main.ride.car.global_position if main.state() == "car" else main.walker.body


func tick(dt: float) -> void:
	now_s += dt
	if falling():
		_down += dt
		_body.go(Vector3.ZERO, dt)
		if _down > 7.0: _recover()
		return
	var at := position()
	story.position = Vector2(at.x, at.z)
	if main.hud.dial.visible: story.trip.hour = main.hour
	elif not main.clock.held: story.trip.step(dt, 0.0, true)
	main.hour = story.trip.hour
	if heat.level():
		var distance := _post_distance(at)
		var seen: bool = distance < 28.0 and heat.search.evaluate(story.outfit, []).score > 0.0
		heat.tick(dt, seen, story.outfit, story.position, false, story.line.facts)
		_grab = _grab + dt if seen and distance < 2.0 and main.state() == "foot" else 0.0
		if _grab >= heat.rules.grab_seconds:
			bust()
			return
	if main.parts.has("driving") and main.parts.driving.with_nam(): story.set_fact("m0.rode")
	story.look()
	_draw()


func _draw() -> void:
	hud.set_clock(story.trip.hour, story.trip.day)
	hud.set_vnd(story.trip.cash)
	hud.set_conduct(story.conduct)
	hud.set_heat(heat.level())
	var step := story.current_step()
	var id: String = step.get("id", "")
	if id != _mission:
		_mission = id
		_target = step.get("mark", {}).get("place", "")
		if id: hud.set_mission(story.line.current_stop(), id)
		else: hud.clear_mission()
		hud.clear_prompts()
		for condition: String in step.get("done", []):
			if condition.begins_with("artifact "):
				var item := condition.get_slice(" ", 1)
				if story.acquired.has(item):
					var prompt := {"en": "[J] " + story.artifacts[item].title.en, "vi": "[J] " + story.artifacts[item].title.vi}
					hud.show_prompts([{"key": prompt}])


# Stationary BQL posts and nearby walkers are witnesses in this slice.
func _post_distance(at: Vector3) -> float:
	if not heat.allows_buggy(Vector2(at.x, at.z)): return INF
	var nearest := INF
	for id in heat.active_posts(story.line.facts):
		var point: Array = heat.posts[id].at
		var post := Vector3(point[0], at.y, point[1])
		var gap := post.distance_to(at)
		if gap < minf(nearest, 30.0) and main.town.footing.hit(at, post, 0.01) < 0: nearest = gap
	return nearest


func offence(event: String, at: Vector3, occupied: bool) -> void:
	var witnessed := occupied or _post_distance(at) < 28.0
	if not witnessed and main.parts.has("life"):
		for person in main.parts.life.strollers.people:
			if person.body.distance_to(at) < 15.0 and main.town.footing.hit(at, person.body, 0.01) < 0:
				witnessed = true
				break
	heat.report_offence("vehicles." + event, at, witnessed, story.outfit, now_s)
	hud.set_heat(heat.level())


func bust() -> void:
	var result := heat.bust(story.position, story)
	if not result: return
	_grab = 0.0
	var at: Vector3 = main.town.footing.standing(_frame(result.drop_anchor).origin)
	if at.is_finite(): main.walker.place(at)
	main.hour = story.trip.hour
	card.show_busted(result.kind, result.fine_vnd, heat.life.detention_seconds if result.kind == "school" else 5.0)
	_draw()


# A boarding rig has Bip01 bones. The recovery body needs the dressed humanoid.
func falling() -> bool: return is_instance_valid(_fallen)


func fell(at: Vector3, kick: Vector3) -> void:
	var spot: Vector3 = main.town.footing.standing(at)
	if spot.is_finite(): main.walker.place(spot)
	if falling() or not ResourceLoader.exists(CLIPS): return
	_fallen = CharacterBody3D.new()
	var capsule := CollisionShape3D.new()
	capsule.shape = CapsuleShape3D.new()
	capsule.shape.radius = 0.26
	capsule.shape.height = 1.74
	capsule.position.y = 0.87
	_fallen.add_child(capsule)
	var figure := _wardrobe.dress("player", arena.senior)
	_fallen.add_child(figure)
	add_child(_fallen)
	_fallen.global_position = main.walker.body
	_body = load("res://addons/anka_world/reacting/body.gd").new(_fallen, figure.skeleton, load(CLIPS))
	_body.bears = Bears.new()
	_fallen.add_child(_body)
	_down = 0.0
	_body.stood_up.connect(_recover)
	_body.struck({"kind": "car", "at": at, "push": kick.length() * _body.mass(), "way": kick.normalized()})
	if _body.state == _body.STANDS: _body.fall()


func _recover() -> void:
	if not falling(): return
	var spot: Vector3 = main.town.footing.standing(_fallen.global_position)
	if spot.is_finite() and spot.distance_to(main.walker.body) < 20.0: main.walker.place(spot)
	_fallen.queue_free()
	_fallen = null
	_body = null


func _frame(id: String) -> Transform3D:
	var at := position()
	if story.anchors.has(id):
		var point: Array = story.anchors[id].at
		at = Vector3(point[0], 0, point[1])
		var y: float = main.town.footing.floor_height_at(at)
		if is_finite(y): at.y = y
	return Transform3D(Basis.IDENTITY, at)


func _actor(tag: String, descriptor: Dictionary) -> Node3D:
	var id: String = descriptor.get("role", tag)
	if not _wardrobe.cast.has(id): return null
	return _wardrobe.dress(id, arena.senior if id == "player" else {})


func _resolve(token) -> String:
	if token is Dictionary: return loc.pick(token, {}, main.hud.keys.cap)
	return loc.t(str(token), {}, main.hud.keys.cap)


func play_cutscene(scene: Dictionary) -> bool:
	if not cinema or not cinema.play(scene, _actor, _frame, _resolve): return false
	main.hud.hide()
	_spoken = ""
	_subtitles()
	return true


func _language(_lang: String) -> void:
	if cinema and cinema.playing():
		cinema.refresh()
		_subtitles()


func _subtitles() -> void:
	var words: String = cinema.words if cinema.words else cinema.caption
	if words != _spoken:
		_spoken = words
		if words: hud.say({"who": cinema.speaker, "en": words, "vi": words}, cinema.reading(words))
		else: hud.hush()
	if cinema.asks(): hud.show_prompt("hud.skip_cutscene")
	else: hud.clear_prompts()


func present(dt: float) -> void:
	if not started or arena.state or menu.visible or card.visible or artifact.visible: return
	if cinema and cinema.playing():
		cinema.tick(dt)
		if cinema.playing(): _subtitles()
		return
	var event := story.presentation()
	if not event: return
	_token = event.token
	if event.kind == "card":
		var mission: Dictionary = story.line.stop_by_id(event.id)
		card.show_mission_complete(mission, mission.rewards)
		return
	var lines := []
	if event.kind == "stinger": lines.append(["", story.line.stop_by_id(event.id).stinger])
	else:
		for row in story.dialogue(event.id): lines.append([row.get("who", ""), row])
	# The story currently supplies dialogue, without shot lists. Establish the
	# current street and use the native line clock and double-press skip.
	var shot := {"says": lines, "cam": {"from": [3, 2.2, 4], "look": [0, 1, 0]}}
	if not play_cutscene({"shots": [shot]}): _finished(false)


func _card_closed(kind: String) -> void:
	if kind == "mission": _finished(false)


func _finished(_skipped: bool) -> void:
	var token := _token
	_token = ""
	hud.hush()
	hud.clear_prompts()
	main.hud.show()
	if token: story.finish(token)
	_draw()


func _exit_tree() -> void:
	Wardrobe.forget()
