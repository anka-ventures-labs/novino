extends Node
## The town owns motion. This host owns campaign time, presentation boundaries
## and the one shared set of screens. Standalone practice never builds it.
const Story := preload("story.gd")
const Heat := preload("heat.gd")
const Arena := preload("arena.gd")
const Wardrobe := preload("wardrobe.gd")
const Scenes := preload("scenes.gd")
const Street := preload("street.gd")
const Knocks := preload("knocks.gd")
const Strangers := preload("strangers.gd")
const Missions := preload("missions.gd")
const Web := preload("res://web.gd")
const CLIPS := "res://assets/walkers/rocketbox/clips.res"
const Actions := preload("actions.gd")
const Kit := preload("res://ui/kit.gd")

var main
var loc := preload("loc.gd").new()
var hud := preload("res://ui/hud.gd").new()
var menu := preload("res://ui/menu.gd").new()
var card := preload("res://ui/card.gd").new()
var artifact := preload("res://ui/artifact.gd").new()
var story := Story.new(loc)
var heat := Heat.new(story)
var guards := preload("guards.gd").new()
var _guard_lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://story/barks.json"))
var _guard_next := {}
var arena := Arena.new()
## Neon's scenes, and any talk that is filmed like one.
var scenes := Scenes.new()
var cinema
var spots := preload("res://addons/anka_world/interface/spots.gd").new()
var choice := preload("res://ui/choice.gd").new()
var street := Street.new()
var knocks := Knocks.new()
var strangers := Strangers.new()
var missions := Missions.new()
var speech := preload("speech.gd").new()
## Story vehicles, and lessons, jobs and dates, where those parts are there.
var wheels
var activities
var workshop := preload("workshop.gd").new()
## Everything that is different under fingers.
var fingers := preload("fingers.gd").new()
var now_s := 0.0
var started := false
var _initial := {}
var _token := ""
var _spoken := ""
var _after := Callable()     # what follows a talk that no event of the story asked for
var _hour_before := NAN
var _orbit := {}
var _own := Node.new()       # what stops with the tree while the settings are open
var _mission := ""
var _target := ""
var _last_read := ""
var carrying := ""
var _grab := 0.0
var _excuse := -1
var _last_pair := -1
var _practice := SubViewportContainer.new()
var _stage := SubViewport.new()
var _still_layer: CanvasLayer
var _still_rect: TextureRect
var _town_culled := false
var _sheltered := false
var _sheltered_nodes := {}
var _fallen: CharacterBody3D
var _body
var _down := 0.0
var _wardrobe := Wardrobe.new()
var _unread: Array = []
var _asked := 0.0
var _zone := ""
var _been_at := {}
var _to_borrow := {}
var _bus := -INF
## The VinBus from stop to stop.
var bus := preload("res://place/bus_ride.gd").new()
var vista: Node3D
# Whether the player has been in the town since the game was opened. Until then the title has its own view of it.
var _been := false


static func available() -> bool:
	return ResourceLoader.exists(Story.LINE) and ResourceLoader.exists(Story.TRIP) and FileAccess.file_exists("res://story/missions.json")


static func bind_keys(old) -> void: old.keys = Actions.keys()


func setup(place) -> void:
	main = place
	# People stand in the same shade of walls as the ground they stand on, and those who are met first are read while the town opens.
	if main.parts.has("finish"): _wardrobe.lit = main.parts.finish.finish.still.bind
	_wardrobe.badge = func(): return Scenes.Things.make("badge", {"artifact": "technopark_badge", "reader": artifact})
	Wardrobe.Picture.own_hair = _wardrobe.studio != null and _wardrobe.studio.who("player") != ""
	# The rest are read one a second beside the game, so that nobody's entrance ever waits for a file.
	# On WebGL 2, load only the opening cast up front and let scenes/fights bring the rest on demand to hold VRAM down.
	var first := ["player", "nam"] if Web.simple() else ["player", "nam", "linh", "bql_guard"]
	_wardrobe.expect(first)
	_unread = [] if Web.simple() else _wardrobe.cast.keys().filter(func(id): return id not in first)
	add_child(guards)
	guards.setup(self)
	guards.barked.connect(_guard_bark)
	main.parts["guards"] = guards
	# Settings still accept F8 while the arena pauses its own fight.
	process_mode = PROCESS_MODE_ALWAYS
	_practice.process_mode = PROCESS_MODE_PAUSABLE
	main.hour = story.trip.hour
	# Older Trip readers ignore unknown currency fields.
	story.trip.rules.currency.group = "."
	main.hud.trip.hide()
	for screen in [hud, menu, card, artifact, choice]: add_child(screen)
	hud.setup(loc, main.hud.keys.cap)
	for screen in [menu, card, artifact, choice]: screen.setup(loc)
	choice.keys = main.hud.keys
	choice.closed.connect(func(): _ui(false))
	if Web.simple():
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		main.get_viewport().positional_shadow_atlas_size = 1024
	_still_layer = CanvasLayer.new()
	_still_layer.layer = -1
	_still_layer.visible = false
	add_child(_still_layer)
	_still_rect = TextureRect.new()
	_still_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_still_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_still_layer.add_child(Kit.full(_still_rect))
	# A separate world keeps the practice lights, floor and fighters out of
	# Ocean Park. Arena.setup owns the menu's launch and customization signals.
	add_child(_practice)
	_practice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_practice.stretch = true
	_practice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_practice.hide()
	_stage.own_world_3d = true
	_stage.positional_shadow_atlas_size = 0
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_practice.add_child(_stage)
	_stage.add_child(arena)
	arena.setup({"loc": loc, "hud": hud, "menu": menu, "card": card, "keys": main.hud.keys})
	arena.entered.connect(_entered)
	arena.left.connect(_left)
	arena.start_new_game.connect(start_new_game)
	menu.continue_game.connect(menu.close)
	menu.closed.connect(_resume)
	menu.quit_requested.connect(func(): main.autosave(); get_tree().quit())
	artifact.inspected.connect(story.inspect_artifact)
	artifact.closed.connect(func(_id): _resume())
	card.closed.connect(_card_closed)
	var pier: Node3D = load("res://place/pier.gd").new()
	main.add_child(pier)
	pier.setup(main)
	main.parts.pier = pier
	var lobby: Node3D = load("res://place/lobby.gd").new()
	main.add_child(lobby)
	lobby.setup(main)
	main.parts.lobby = lobby
	var colonnade: Node3D = load("res://place/colonnade.gd").new()
	main.add_child(colonnade)
	colonnade.setup(main)
	main.parts.colonnade = colonnade
	add_child(scenes)
	scenes.setup(self)
	cinema = scenes.cinema
	scenes.finished.connect(_finished)
	_own.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_own)
	_own.add_child(street)
	street.join(self)
	for part in ["wheels", "activities"]:
		if not ResourceLoader.exists("res://place/%s.gd" % part): continue
		set(part, load("res://place/%s.gd" % part).new())
		add_child(get(part))
		get(part).setup(self)
	add_child(workshop)
	workshop.setup(self)
	add_child(missions)
	missions.setup(self)
	add_child(knocks)
	knocks.setup(self)
	add_child(strangers)
	strangers.setup(self)
	if main.parts.has("driving"): main.parts.driving.bus_wanted.connect(_bus_wanted)
	add_child(speech)
	speech.setup(self)
	add_child(bus)
	bus.setup(self)
	loc.changed.connect(_language)
	var prefs: Dictionary = main.keep.read("settings")
	menu.apply_settings(prefs)
	loc.language = prefs.get("language", Web.default_language())
	Web.sync_language(loc.language)
	main.hud.loc = loc
	main.hud.speak()
	menu.settings_changed.connect(func(settings): main.keep.write("settings", settings))
	menu.settings_changed.connect(func(settings): fingers.settle(settings.get("touch", {})))
	menu.asked.connect(_asked_by_finger)
	vista = load("res://place/vista.gd").new()
	add_child(vista)
	vista.setup(self)
	menu.live = true
	menu.worn.connect(vista.wear)
	vista.wear(menu.config().hair, menu.config().outfit)
	add_child(fingers)
	fingers.setup(self)
	_initial = main.snapshot().duplicate(true)
	layout()


func title(saved: bool) -> void:
	started = saved
	menu.set_has_save(saved)
	menu.dim = 0.32 if _been else 0.0
	menu.plays = _been and saved
	hud.visible = false
	menu.open()
	_ui(true)


# Under fingers a unit of every screen is a point of the glass, and a point is two or three pixels. The stage is drawn with all of them, and counts in points.
func practice_sharp() -> void:
	_practice.stretch = not Kit.hand.on
	if Kit.hand.on: _stage.size = get_window().size
	_stage.size_2d_override = Vector2i(Kit.hand.room) if Kit.hand.on else Vector2i.ZERO
	_stage.size_2d_override_stretch = Kit.hand.on
	_practice.scale = Kit.hand.room / Vector2(_stage.size) if Kit.hand.on else Vector2.ONE


# Saving, loading and the page for the buttons stand in the menu, for a finger has no F5 and F9.
func _asked_by_finger(what: String) -> void:
	if what == "arrange":
		fingers.arrange()
		return
	menu.close()
	main.act(what)


func start_new_game(config: Dictionary) -> void:
	menu.close()
	Web.clear_pending_save()
	if started: main.restore(_initial.duplicate(true))
	loc.set_player_name(config.player_name)
	story.hair = config.hair
	story.outfit = config.outfit
	arena.senior = config.duplicate()
	started = true
	menu.set_has_save(true)
	_resume()


func _resume() -> void:
	if arena.state or street.state or scenes.playing(): return
	# close() and the new game both call this. Only the first cut from the live title needs a curtain.
	if not _been and vista.now and main.is_physics_processing() and main.load_curtain and main.parts.has("early"):
		main.load_curtain.across(_first_street)
		return
	_back()


func _first_street() -> void:
	# Without a screen nothing is ever drawn, and this would wait for good.
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	if not await Web.ensure_for_play(main): title(started); return
	_back()
	# The opening film begins in the dark as well, or the street would stand there for a moment and go black again.
	if not story.pending.is_empty(): present(0.0)
	await main.parts.early.finish()


func _back() -> void:
	_been = true
	vista.leave()
	# The view cuts from the title to the player. The engine has this from feat/novino-shopfronts on.
	if main.parts.has("finish") and main.parts.finish.fronts.has_method("signs_done"): main.parts.finish.fronts.signs_done()
	main.camera.make_current()
	_ui(false)
	hud.visible = true
	_mission = "-"
	_draw()
	_sync_view()


func _ui(open: bool) -> void:
	main.hud.visible = not open
	main.hud.set_process_unhandled_key_input(not open)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open or Kit.hand.on else Input.MOUSE_MODE_CAPTURED
	if open and _been and not _practice.visible and _still_rect and _still_rect.texture == null: _snap_town()
	_sync_view()


func _entered(_id: String) -> void:
	vista.leave()
	if main.parts.has("finish") and main.parts.finish.fronts.has_method("signs_done"): main.parts.finish.fronts.signs_done()
	hud.mode("fight")
	hud.visible = true
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_practice.show()
	_ui(true)
	if DisplayServer.get_name() != "headless" and not Kit.hand.on: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _left() -> void:
	_practice.hide()
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_ui(true)


# Keep the last frame of the frozen town behind dimmed full-screen overlays so
# the main 3D viewport can stop drawing without changing what the player sees.
func _snap_town() -> void:
	if DisplayServer.get_name() == "headless" or not main or not is_inside_tree(): return
	if main.load_curtain and main.load_curtain.busy: return
	var viewport: Viewport = main.get_viewport()
	if not viewport or viewport.disable_3d: return
	var tex: ViewportTexture = viewport.get_texture()
	if not tex: return
	var img: Image = tex.get_image()
	if not img or img.is_empty(): return
	_still_rect.texture = ImageTexture.create_from_image(img)


# While the opaque practice stage or a frozen full-screen overlay covers the
# town, disable main 3D rendering and pause the practice viewport when idle.
func _sync_view() -> void:
	if not main or not is_inside_tree(): return
	var fighting := _practice.visible and arena.state != ""
	var want_stage := SubViewport.UPDATE_ALWAYS if fighting else SubViewport.UPDATE_DISABLED
	if _stage.render_target_update_mode != want_stage: _stage.render_target_update_mode = want_stage
	if main.load_curtain and main.load_curtain.busy: return
	var overlay := _been and (artifact.visible or workshop.screen.visible or (menu.visible and menu.showing() != "custom"))
	var has_still := _still_rect != null and _still_rect.texture != null
	if not overlay and not menu.visible and has_still:
		_still_layer.visible = false
		_still_rect.texture = null
		has_still = false
	var cull := fighting or (overlay and has_still)
	if _still_layer: _still_layer.visible = not fighting and overlay and has_still
	if cull != _town_culled:
		_town_culled = cull
		main.get_viewport().disable_3d = cull


func _indoors() -> bool:
	if not scenes.playing() or scenes._shot < 0 or scenes._shot >= scenes._shots.size(): return false
	for row: Dictionary in scenes._shots[scenes._shot].extra.get("sets", []):
		if row.get("thing") == "kitchen": return true
	return false


# Closed indoor film sets (such as the opening kitchen) block every sightline to
# Ocean Park; hide the town and outdoor sun so nothing behind the walls draws.
func _shelter(closed: bool) -> void:
	if closed == _sheltered: return
	_sheltered = closed
	if closed:
		_sheltered_nodes.clear()
		var hide_list: Array = [main.town, main.drops, strangers, knocks]
		if wheels: hide_list.append(wheels)
		if activities: hide_list.append(activities)
		if main.rig:
			if main.rig.sun: hide_list.append(main.rig.sun)
			if main.rig.get("moon"): hide_list.append(main.rig.moon)
		for key: String in main.parts:
			if key not in ["sound", "early", "faces"]: hide_list.append(main.parts[key])
		for node in hide_list:
			if not is_instance_valid(node) or not node is Node3D: continue
			_sheltered_nodes[node] = node.visible
			node.visible = false
	else:
		for node in _sheltered_nodes:
			if is_instance_valid(node): node.visible = _sheltered_nodes[node]
		_sheltered_nodes.clear()


func layout() -> void:
	_sync_view()
	hud.mode("film" if scenes.playing() or _orbit else "fight" if street.state else "ask" if choice.visible or bus.screen.visible else "walk")
	# Hanoi recalculates these positions whenever the gear or viewport changes.
	hud.visible = not main.hud.guide.visible
	if not Kit.hand.on:
		main.hud.gauge.position.y = 200
		main.hud.dial.position.y = 280
	if activities: activities.ticket.offset_top = 75 if not Kit.hand.low else Kit.hand.top.y + 2.0 * Kit.hand.safe().position.y + 42.0
	# Nobody on foot has a speed to read, and nobody in a fight or before a question can get on anything.
	if street.state or main.state() != "car": main.hud.gauge.visible = false
	if street.state: _to_borrow = {}
	if choice.visible or bus.screen.visible: hud.clear_prompts()
	main.hud.hint.visible = not street.state and not choice.visible and not main.hud.hint.rows.is_empty() and (_apart(main.hud.hint) if Kit.hand.on else not hud.spoken.visible and not hud.prompt_box.get_child_count())
	# On a small screen what is told goes under the pills instead.
	if Kit.hand.low and main.hud.hint.rows and not main.hud.hint.visible and not street.state and not choice.visible:
		main.hud.hint.position.y = hud.pills_end() + 6.0
		main.hud.hint.visible = _apart(main.hud.hint)
	var marks := []
	var goal := goal_now()
	if goal.is_finite() and not blocked():
		if _mission in ["swap_usb", "exit_plaza"]: goal = missions.lobby_marker(goal)
		var label := "%d m" % roundi(position().distance_to(goal))
		var name_on_map := _goal_name(goal)
		if name_on_map: label = name_on_map + "  ·  " + label
		var cap: String = main.hud.keys.cap("back_to_car") if _mission == "escape_scooter" and main.state() == "foot" else "•"
		marks.append({"at": goal + Vector3.UP * 2.0, "label": label, "key": cap, "near": 1.0})
		# Both ways across the bridge are open. Only Hùng had a marker.
		if spots.rows.has("m.tu"):
			var tu: Vector3 = spots.rows["m.tu"].at.global_position
			marks.append({"at": tu + Vector3.UP * 2.0, "label": loc.t("speaker.tu") + "  ·  %d m" % roundi(position().distance_to(tu)), "key": "•", "near": 1.0})
	if not blocked(): marks.append_array(bus.marks())
	main.hud.marks.taken = taken() + (activities.marks.marks.map(activities.marks.plate_of) if activities and activities.marks.visible else [])
	main.hud.marks.show_marks(main.camera, marks)


## Where the plate of the mission stands now, or an infinite vector without one.
func goal_now() -> Vector3:
	var goal: Vector3 = missions.goal() if started and missions._key.get_slice("/", 1) == _mission else Vector3.INF
	return _frame(_target).origin if not goal.is_finite() and _target else goal


# Nothing else of the screen lies there. Under fingers what is told waits only then.
func _apart(what: Control) -> bool:
	var at := Rect2(what.position, what.size)
	return not hud.taken().any(func(other: Rect2) -> bool: return other.intersects(at))


# Prefer the person or vehicle being sought. An adjacent landmark can
# be nearer to the marker than the place named by the objective.
func _goal_name(goal: Vector3) -> String:
	match _mission:
		"chase_snitch":
			if missions.people.has("snitch") and not story.counters.get("m1.snitch", 0): return loc.t("speaker.villa_prefect")
		"escape_scooter": return loc.t("key.back_to_car")
		"pe_class": return loc.pick(activities.words.classes.pe.title)
		"barista_shift": return loc.pick(activities.words.jobs.barista.title)
		"clear_bridge":
			if spots.rows.has("m.crackers") and goal == spots.rows["m.crackers"].at:
				var road: Dictionary = main.traffic.net.nearest(goal)
				if road: return loc.parody(main.traffic.net.lanes[road.lane].name)
			if spots.rows.has("m.hung"): return loc.t("speaker.chu_hung")
		"getaway_vf7": return loc.parody(main.parts.driving.called_by_maker(wheels.VF7))
		"deliver_village":
			if not wheels.driving("m.van"): return loc.parody(main.parts.driving.called_by_maker(wheels.BUS if story.line.has_fact("m7.bus") else wheels.VAN))
		"escort_van":
			if not wheels.driving(wheels._s.get("vehicle", "")): return loc.parody(main.parts.driving.called_by_maker(wheels.VAN))
		"chase_vf9":
			if wheels._s.get("id") == "m11": return loc.parody(main.parts.driving.called_by_maker(wheels.VF9))
			if main.state() == "foot" and wheels._rows.has("m.vf7"): return loc.parody(main.parts.driving.called_by_maker(wheels.VF7))
		"wreck_vf9": return loc.parody(main.parts.driving.called_by_maker(wheels.VF9))
	var place := place_at(goal, 25.0)
	return loc.t(place) if place else ""


## What stands on the screen, in its pixels, for the marks over places in the town.
func taken() -> Array:
	var out: Array = hud.taken()
	for part in [main.hud.gauge, main.hud.dial, main.hud.hint, main.hud.credit]: if part.is_visible_in_tree(): out.append(part.get_global_rect())
	if activities and activities.marks.visible and activities.ticket.visible: out.append(activities.ticket.get_global_rect())
	return out + fingers.covered()


func blocked() -> bool:
	# A click behind the closed curtain struck whoever had just turned up there.
	if main.load_curtain and main.load_curtain.busy: return true
	return not started or menu.visible or artifact.visible or card.visible or choice.visible or workshop.screen.visible or arena.state != "" or street.state != "" or scenes.playing() or _orbit or bus.busy() or not story.pending.is_empty()


func _input(event: InputEvent) -> void:
	var keys = main.hud.keys
	if event is InputEventKey and keys.pressed(event, "scene") == "lang":
		hud.toggle_language()
		get_viewport().set_input_as_handled()
	elif arena.state and not menu.visible:
		# The result buttons belong to this viewport. Only the fight lives in the practice viewport.
		if card.visible and (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag): return
		_stage.push_input(event, true)
		get_viewport().set_input_as_handled()
	elif street.state and not menu.visible:
		street._unhandled_input(event)
		if event is InputEventKey or event is InputEventAction: get_viewport().set_input_as_handled()
	elif choice.visible or workshop.screen.visible or bus.busy(): pass
	elif cinema and cinema.playing() and keys.pressed(event, "scene") == "skip":
		cinema.request_skip()
		get_viewport().set_input_as_handled()
	elif cinema and cinema.playing() and keys.pressed(event, "scene") == "go_on":
		cinema.hurry()
		get_viewport().set_input_as_handled()
	elif card.visible and (event.is_action_pressed("ui_cancel") or keys.pressed(event, "card") == "dismiss"):
		if card.showing() != "busted": card.dismiss()
		get_viewport().set_input_as_handled()
	elif not menu.visible and not artifact.visible and blocked() and (event is InputEventKey or event is InputEventAction):
		get_viewport().set_input_as_handled()


func act(id: String) -> bool:
	if id == "lang":
		hud.toggle_language()
		return true
	if blocked() or falling() or street.gathers(): return true
	match id:
		"menu", "arena":
			title(true)
			if id == "arena": menu.show_panel("practice")
		"artifacts": _read()
		"right":
			# E is the right indicator in a vehicle, except at a seated E prompt.
			return main.state() == "car" and spots.use(position(), true)
		"use":
			if not spots.use(position(), main.state() == "car") and not _read(true) and main.parts.has("driving"): main.parts.driving.strike(main.walker.body)
		"later", "hour_later":
			story.perform(("hours 0.25" if id == "later" else "hours 1").split(" "))
			main.hour = story.trip.hour
			main.light()
		_: return false
	return true


func _read(objective_only := false, collected := false) -> bool:
	var id := ""
	# The bundle is unlocked at the end of the raid. J must not bypass
	# collecting it and starting the pursuit at the crate.
	var waiting: bool = not collected and story.current_step().get("id") == "take_bands" and not story.inspected.has("lagoon_wristband")
	if waiting and objective_only: return false
	# The objective's E/J plate names a particular item. Older unread
	# rewards stay available through the journal afterwards.
	for condition: String in story.current_step().get("done", []):
		if not condition.begins_with("artifact "): continue
		var wanted := condition.get_slice(" ", 1)
		if not waiting and story.acquired.has(wanted) and not story.inspected.has(wanted):
			id = wanted
			break
	var items: Array = story.acquired.keys()
	if waiting: items.erase("lagoon_wristband")
	for item in items:
		if id: break
		if not story.inspected.has(item):
			id = item
			break
	if not id and not objective_only and items:
		id = items[(items.find(_last_read) + 1) % items.size()]
	if not id or not artifact.open(id): return false
	_last_read = id
	_ui(true)
	return true


func snapshot() -> Dictionary:
	var data := {"story": story.snapshot(), "snitch": missions.snitch, "chase": wheels.chase_state() if wheels else {}, "loan": wheels.loan_state() if wheels else {}, "van": wheels.van_state() if wheels else {}, "heat": heat.snapshot(), "now_s": now_s, "grab": _grab, "excuse": _excuse, "last_pair": _last_pair, "scooter": workshop.saved.duplicate()}
	if missions.parked_vf9 != Transform3D.IDENTITY and story.current_step().get("id") in ["brawl_fountain", "wreck_vf9"]:
		data.parked_vf9 = missions.parked_vf9
	return data


func restore(data: Dictionary) -> void:
	if not data: return
	_token = ""
	_after = Callable()
	_orbit = {}
	show_player(false)
	scenes.abort()
	scenes.left_at = Vector3.INF
	_scene_over()
	street.stop()
	choice.close()
	spots.clear()
	bus.clear()
	if wheels: wheels.stop()
	if activities: activities.clear()
	missions.clear()
	_recover()
	hud.hush()
	while card.showing(): card.dismiss()
	story.restore(data.story)
	missions.snitch = data.get("snitch", {})
	missions.parked_vf9 = data.get("parked_vf9", Transform3D.IDENTITY)
	if wheels:
		wheels.saved_van = data.get("van", {})
		wheels.saved_chase = data.get("chase", {})
		wheels.saved_loan = data.get("loan", {})
	workshop.restore(data.get("scooter", {}))
	guards.clear()
	knocks.clear()
	strangers.clear()
	_zone = "-"
	heat.restore(data.heat)
	now_s = data.now_s
	_grab = data.get("grab", 0.0)
	_excuse = data.get("excuse", -1)
	_last_pair = data.get("last_pair", -1)
	arena.senior = {"player_name": loc.player_name, "hair": story.hair, "outfit": story.outfit}
	if started and not menu.visible:
		_resume()
	else:
		_mission = "-"
		_draw()


func position() -> Vector3:
	if street.state: return street.stands()
	return main.ride.car.global_position if main.state() == "car" else main.walker.body


func tick(dt: float) -> void:
	if _unread and floorf(now_s + dt) > floorf(now_s): _wardrobe.expect([_unread.pop_front()])
	if not Web.threaded(): Wardrobe.Stock.step_pending(3.0)
	Web.step_sandbox(self)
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
	var patrol := guards.tick(dt)
	if heat.level():
		var seen: bool = patrol.seen and heat.search.evaluate(story.outfit, []).score > 0.0
		heat.tick(dt, seen, story.outfit, story.position, false, story.line.facts, "open" if patrol.seen else "unseen")
		_grab = _grab + dt if seen and patrol.gap < 2.0 and main.state() == "foot" else 0.0
		if _grab >= _patience():
			bust()
			return
	_warning(patrol.gap)
	if main.parts.has("driving") and main.parts.driving.with_nam(): story.set_fact("m0.rode")
	if wheels: wheels.tick(dt)
	if activities: activities.tick(dt)
	knocks.tick(dt)
	missions.tick(dt)
	story.look()
	_draw()
	_asked -= dt
	if _asked <= 0.0:
		_asked = 0.25
		_look_round()
	workshop.tick(dt)
	bus.tick(dt)
	_prompts()


# Civic Ed: a guard hears out whoever has learned how to talk to one, as long as it is no more than a warning.
func _patience() -> float: return heat.rules.grab_seconds if heat.level() > 1 else story.trained("civic", "patience_seconds", heat.rules.grab_seconds)


func _warning(gap: float) -> void:
	if heat.level() == 0: _excuse = -1
	var guard = guards.after() if heat.level() == 1 and gap < 5.0 and main.state() == "foot" and story.line.has_fact("class.civic.1") and guards.has_method("after") else null
	if guard: spots.offer("talk.bql", guard, 5.0, "hud.prompt.talk", _talk_over, {"who": "speaker.bql_guard"}, {"first": true})
	else: spots.drop("talk.bql")


# Rows 1 and 3 are about grass and speed. The other two work for any warning.
func _talk_over() -> void:
	spots.drop("talk.bql")
	guards.calm()
	heat.search.capture()
	heat._sync(story.outfit)
	_grab = 0.0
	hud.set_heat(0)
	var n := _excuse
	if n < 0 or n == _last_pair:
		n = 2 if _last_pair == 0 else 0 if _last_pair == 2 else [0, 2].pick_random()
	_last_pair = n
	_excuse = -1
	hud.say(_guard_lines.bql_security.talked_over_player[n].merged({"who": "player"}))
	hud.bark(_guard_lines.bql_security.talked_over_guard[n].merged({"who": "bql_guard"}))


# What need not be known every tick: which quarter this is and what stands there to be borrowed.
func _look_round() -> void:
	if heat.level() == 1 and main.state() == "car" and story.line.has_fact("class.civic.1"):
		# Remember what happened before the rider got off. Neither adds a new offence.
		var at := position()
		if main.parts.has("ground") and main.parts.ground.on_grass(at):
			_excuse = 1
		elif _excuse != 1:
			var road: Dictionary = main.traffic.net.nearest(at)
			if road and absf(main.ride.driver.speed()) > main.traffic.net.lanes[road.lane].speed: _excuse = 3
	_to_borrow = {}
	if main.state() == "foot" and main.parts.has("driving") and main.parts.driving.wrecks:
		var driving = main.parts.driving
		var folder: String = driving.offered_vehicle(main.walker.body)
		var model: String = loc.parody(driving.called_by_maker(folder))
		if model: _to_borrow = {"key": "hud.prompt.ride", "vars": {"vehicle": model}}
	var zone: String = heat.zone_at(story.position).get("id", "")
	var place := place_at(position(), 14.0) if main.state() == "foot" else ""
	# Whoever loads a game knows where they are.
	if zone and zone != _zone:
		if _zone != "-": main.hud.tell("district." + zone)
		_zone = zone
	elif place and not _been_at.has(place):
		if _been_at: main.hud.tell(place)
		_been_at[place] = true


## The text key of the place that a point belongs to, or nothing.
func place_at(at: Vector3, reach: float) -> String:
	var name_of := ""
	for id in story.anchors:
		var there: Array = story.anchors[id].at
		var gap := Vector2(at.x - there[0], at.z - there[1]).length()
		if gap >= reach or not loc._ui.en.has("place." + id): continue
		reach = gap
		name_of = "place." + id
	return name_of


func _bus_wanted(at: Vector3) -> void:
	if now_s - _bus < 12.0: return
	_bus = now_s
	sound("wrong", at)
	hud.bark(_guard_lines.combat_barks.vehicle_jack_owner[3].merged({"who": "adult_resident", "from": strangers.speaker(at)}))


## Who of the cast somebody of the crowd is.
func role_of(one: Dictionary) -> String:
	var role := "adult_resident"
	var people: Array = main.parts.life.crowd.people
	if one.who >= people.size(): return role
	for id in heat.offences.rivals.roles + ["student"]:
		if _wardrobe.cast[id].crowd == people[one.who].person: role = id
	return role


# One place decides what stands at the bottom of the picture: what can be done here, and what waits to be read.
func _prompts() -> void:
	if blocked(): return
	var rows := []
	var near := spots.near(position(), main.state() == "car")
	if near: rows.append({"key": near.label, "vars": near.vars})
	for condition: String in story.current_step().get("done", []):
		if not condition.begins_with("artifact "): continue
		var item := condition.get_slice(" ", 1)
		if not story.acquired.has(item) or story.inspected.has(item) or item == "lagoon_wristband": continue
		# E reads it wherever nothing else is to be done.
		if not near and main.state() == "foot": rows.append({"key": "hud.prompt.artifact", "vars": {"item": story.artifacts[item].title}})
		else: rows.append({"key": {"en": "[J] " + story.artifacts[item].title.en, "vi": "[J] " + story.artifacts[item].title.vi}})
	if _to_borrow: rows.append(_to_borrow)
	hud.show_prompts(rows + missions.progress())


func _draw() -> void:
	hud.set_clock(story.trip.hour, story.trip.day)
	hud.set_vnd(story.trip.cash)
	hud.set_conduct(story.conduct)
	hud.set_heat(heat.level())
	var step := story.current_step()
	var id: String = step.get("id", "")
	if id != _mission:
		if id and _mission != "-": main.hud.tell("hud.goal.marker_new")
		_mission = id
		_target = step.get("mark", {}).get("place", "")
		if id:
			hud.set_mission(story.line.current_stop(), id)
			_opens(story.line.current_stop())
		else: hud.clear_mission()


# The first time that a mission is played: what the act is about, if it is the first of one, and why the player does this.
func _opens(stop: Dictionary) -> void:
	if story.line.has_fact("shown." + stop.id): return
	story.line.set_fact("shown." + stop.id)
	for act in story.acts:
		if act.id != stop.act or story.line.has_fact("shown.act%d" % act.id): continue
		story.line.set_fact("shown.act%d" % act.id)
		card.show_act(act)
	hud.bark(stop.why.merged({"who": ""}))


func _guard_bark(group: String, kind: String, who: String) -> void:
	if story.line.current_stop().get("id") == "m5_banner_swap":
		# Leave the buggy-specific lines for the ordinary two-star patrols.
		if kind in ["star_2_buggy_chase", "cooldown_lost"]:
			hud.bark(_guard_lines[group][kind][1].merged({"who": who}))
			return
	hud.bark(shout(group, kind, who))


## The next of Neon's shouts of one kind, or of the first few of them.
func shout(group: String, kind: String, who: String, first := 99) -> Dictionary:
	var lines: Array = _guard_lines[group][kind]
	var n: int = _guard_next.get(kind, 0)
	_guard_next[kind] = n + 1
	return lines[n % mini(lines.size(), first)].merged({"who": who})


## `folder` is the vehicle it happened to: some shouts name one.
func offence(event: String, at: Vector3, occupied: bool, folder := "") -> void:
	var witnessed := occupied or guards.sees(at)
	var model := folder.get_file()
	if occupied and event in ["jack_scooter", "jack_car"]:
		# A cup holder is no part of a scooter.
		var mine: int = {"veryfast_e200": 0, "veryfast_7": 1}.get(model, 2 if event == "jack_car" else -1)
		var whose := strangers.owner(at)
		if mine >= 0: hud.bark(_guard_lines.combat_barks.vehicle_jack_owner[mine].merged({"who": "adult_resident", "from": whose}))
	if not witnessed and main.parts.has("life"):
		for person in main.parts.life.strollers.people:
			if person.body.distance_to(at) < 15.0 and main.town.footing.hit(at, person.body, 0.01) < 0:
				witnessed = true
				if event in ["smash_car", "wreck_car"]: hud.bark(_guard_lines.combat_barks.vehicle_smash_bystander[0 if model == "veryfast_9" else 1].merged({"who": "adult_resident", "from": strangers.speaks(person)}))
				break
	heat.report_offence("vehicles." + event, at, witnessed, story.outfit, now_s)
	hud.set_heat(heat.level())


func bust() -> void:
	var result := heat.bust(story.position, story)
	if not result: return
	guards.clear()
	# The same step resumes after detention. Its waiting prompts still belong to it.
	_grab = 0.0
	var at: Vector3 = main.town.footing.standing(_frame(result.drop_anchor).origin)
	if at.is_finite(): main.walker.place(at)
	main.hour = story.trip.hour
	var says := func(): card.show_busted(result.kind, result.fine_vnd, heat.life.detention_seconds if result.kind == "school" else 5.0)
	if scenes.play({"id": "busted_" + result.kind}, {"fine": result.fine_vnd}):
		_filmed()
		_after = says
	else:
		main.arrive(main.walker.body)
		says.call()
	_draw()


# A boarding rig has Bip01 bones. The recovery body needs the dressed humanoid.
func falling() -> bool: return is_instance_valid(_fallen)


func fell(at: Vector3, kick: Vector3) -> void:
	var spot: Vector3 = main.town.footing.standing(at)
	if spot.is_finite(): main.walker.place(spot)
	if falling() or not ResourceLoader.exists(CLIPS): return
	var row := Knocks.fallen(self, _wardrobe.dress("player", senior()), main.walker.body)
	_fallen = row.who
	_body = row.body
	_down = 0.0
	_body.stood_up.connect(_recover)
	Knocks.strike(_body, at, kick)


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


func _resolve(token) -> String:
	if token is Dictionary: return loc.pick(token, token.get("vars", {}), main.hud.keys.cap)
	return loc.t(str(token), {}, main.hud.keys.cap)


func _language(lang: String) -> void:
	Web.sync_language(lang)
	main.hud.speak()
	if cinema and cinema.playing():
		cinema.refresh()
		_subtitles()


func _subtitles() -> void:
	var words: String = cinema.words if cinema.words else cinema.caption
	if words != _spoken:
		_spoken = words
		if words:
			# Both pages of a long line share the time that it really has.
			var says: Array = cinema._shot.get("says", [])
			hud.say({"who": cinema.speaker, "en": words, "vi": words}, says[cinema._line][2] if cinema._line >= 0 and cinema._line < says.size() else cinema.reading(words))
			# In another language it goes on where it was.
			if cinema.words: hud._said = maxf(0.0, cinema._time - cinema._ends[cinema._line])
		else: hud.hush()
	if cinema.asks(): hud.show_prompt("hud.skip_cutscene")
	else: hud.clear_prompts()


func present(dt: float) -> void:
	_sync_view()
	if workshop.screen.visible: return
	if menu.visible and not arena.state:
		if menu.showing() == "custom": vista.step(dt, "custom")
		elif not _been:
			var early = main.parts.get("early")
			vista.step(0.0 if early and early.on and early.opening and main.is_physics_processing() else dt, "title")
		else: vista.leave()
		return
	if not started or arena.state or menu.visible or card.visible or artifact.visible: return
	if street.state:
		main.seen_from(dt, street.camera)
		return
	if choice.visible:
		layout()
		main.seen_from(dt, main.camera)
		return
	if bus.busy():
		bus.present(dt)
		return
	if scenes.playing():
		scenes.tick(dt)
		if not scenes.playing():
			_shelter(false)
			return
		var closed := _indoors()
		_shelter(closed)
		if closed and main.rig:
			if main.rig.sun: main.rig.sun.visible = false
			if main.rig.get("moon"): main.rig.moon.visible = false
		if not closed: main.seen_from(dt, cinema.camera)
		_subtitles()
		return
	if _orbit:
		_circle(dt)
		return
	var event := story.presentation()
	if not event: return
	if Web.curtain_event(event, main): return
	_token = event.token
	if event.kind == "card":
		var mission: Dictionary = story.line.stop_by_id(event.id)
		card.show_mission_complete(mission, mission.rewards)
		_closes(mission)
		return
	if event.kind == "stinger":
		var line: Dictionary = story.line.stop_by_id(event.id).stinger
		_orbit = {"t": 0.0, "long": maxf(5.0, Scenes.reading(line)), "from": main.camera.global_position}
		main.hud.hide()
		hud.say(line.merged({"who": ""}), _orbit.long)
		return
	if scenes.play(event) or scenes.talk(story.dialogue(event.id), _where(event), {}, {}, event.id): _filmed()
	else: _finished(false)


# The last mission of an act: a second card, which waits for the first. The last act has three ends with words of their own.
func _closes(mission: Dictionary) -> void:
	for act in story.acts:
		if act.boss.mission != mission.id: continue
		var ending := {}
		for one in act.boss.get("ends", []): if story.line.holds(one.when): ending = one
		card.show_act_complete(act, 6.0, ending)


# After a mission the town is seen once round the player, with Neon's last line under it.
func _circle(dt: float) -> void:
	_orbit.t += dt
	var middle := position() + Vector3.UP * 1.5
	var turn: float = main.yaw + 0.5 + _orbit.t * 0.16
	var way := Vector3(sin(turn), 0.32, cos(turn)).normalized()
	var arm := 7.5
	while arm > 1.6 and main.town.footing.hit(middle, middle + way * arm, 0.3) >= 0: arm -= 0.4
	main.camera.look_at_from_position(middle + way * arm, middle)
	main.camera.fov = 48.0
	show_player(true)
	main.seen_from(dt, main.camera)
	if _orbit.t < _orbit.long: return
	_orbit = {}
	show_player(false)
	_finished(false)


func _filmed() -> void:
	main.hud.hide()
	hud.mode("film")
	# Whatever was being said on the street does not stand under the first picture. The first line of the scene takes its place.
	hud.spoken.hide()
	_spoken = ""
	_shelter(_indoors())
	_subtitles()


## Where people talk: a place of the story, a frame, or where the player stands.
func _where(event) -> Transform3D:
	var place = event.get("place", Missions.TALKS.get(event.get("id", ""), "")) if event is Dictionary else event
	if place is Transform3D: return place
	return scenes.talks_at(place) if place else Transform3D(Basis(Vector3.UP, main.yaw), position())


## Films any rows of dialogue and comes back when they are said or skipped.
func converse(rows: Array, where = "", stands := {}, vars := {}) -> void:
	if rows.is_empty() or not scenes.talk(rows, _where(where), stands, vars): return
	_filmed()
	await scenes.finished


# --- what scenes.gd and street.gd ask for

func scene_begins(hour: float, moves_on: bool) -> void:
	missions.hide()
	guards.hide()
	show_player(false)
	hud.clear_prompts()
	if hour < 0.0: return
	var ahead := fposmod(hour - story.trip.hour, 24.0)
	if moves_on and ahead < 18.0: story.perform(PackedStringArray(["hours", str(ahead)]))
	else: _hour_before = main.hour
	main.hour = hour
	main.light()


func scene_moves(eye: Vector3, middle := Vector3.INF, room := 0.0) -> void:
	if main.parts.has("life"): main.parts.life.hush(middle, room)
	main.fill(eye)
	main.light()


func _scene_over() -> void:
	_shelter(false)
	if main.parts.has("life"): main.parts.life.hush()
	missions.show()
	guards.show()
	if is_finite(_hour_before):
		main.hour = _hour_before
		main.light()
	_hour_before = NAN


## The player's own body belongs in the picture, also in first person: the town is seen from outside.
func show_player(shown: bool) -> void:
	if main.parts.has("shoulder"): main.parts.shoulder.filmed = shown


## What the player carries through the town: "bat", "stick" or "".
func player_holds(kind: String) -> void:
	carrying = kind
	if main.parts.has("shoulder"): main.parts.shoulder.carries = kind


func senior() -> Dictionary: return arena.senior.merged({"outfit": story.wears(), "hair": story.hair}, true)


func knows_style(id: String) -> bool:
	return id == "boxing" or story.line.has_fact({"muay_thai": "training.muay_thai.open", "wing_chun": "training.wing_chun_1.open"}.get(id, ""))


## Where there is room to fight near a place: x, z and how far.
func ground(place: String) -> Array: return scenes.stages[place].fight


## A fight in the town is over and the player walks on from there.
func fought(at: Vector3) -> void:
	var spot: Vector3 = main.town.footing.standing(at)
	if spot.is_finite(): main.walker.place(spot)
	_resume()


const HEARD := {"splash": ["pour", 78.0], "stamp": ["door_shut", 82.0], "shutter": ["shutter", 74.0], "whistle": ["horn", 60.0], "pop": ["breaker", 84.0], "smash": ["crunch", 84.0], "load": ["door_shut", 78.0], "plug": ["plug", 76.0], "serve": ["cup", 74.0], "wrong": ["slide", 66.0], "paid": ["till", 74.0], "bus": ["door_open", 84.0]}


func sound(key: String, at := Vector3.INF) -> void:
	if not main.parts.has("sound") or not HEARD.has(key) or DisplayServer.get_name() == "headless": return
	main.parts.sound.voices.play(HEARD[key][0], HEARD[key][1], at if at.is_finite() else null)


func _card_closed(kind: String) -> void:
	if kind == "mission": _finished(false)


func _finished(_skipped: bool) -> void:
	var token := _token
	_token = ""
	var left: Vector3 = scenes.left_at
	scenes.left_at = Vector3.INF
	_scene_over()
	hud.hush()
	hud.clear_prompts()
	main.hud.show()
	if not street.state: main.camera.make_current()
	# A scene somewhere else leaves the player there. The first one ends on the scooter that waits for the ride to school.
	if left.is_finite() and token != "scene:open_eighteen" and left.distance_to(position()) > 25.0:
		if main.state() == "car" and main.ride.has_method("leave"): main.ride.leave()
		var spot: Vector3 = main.town.footing.standing(left)
		if spot.is_finite() and main.state() == "foot":
			main.walker.place(spot)
			main.fill(spot)
	if token: story.finish(token)
	var after := _after
	_after = Callable()
	if after.is_valid(): after.call()
	_draw()


func _process(_dt: float) -> void:
	if Web.simple() and main and main.parts.has("finish") and main.parts.finish.fronts.has_method("signs_done") and main.parts.finish.fronts.named():
		main.parts.finish.fronts.signs_done()
	if _sheltered and not scenes.playing(): _shelter(false)
	_sync_view()


func _exit_tree() -> void:
	_shelter(false)
	if _town_culled and main and is_instance_valid(main) and main.get_viewport():
		main.get_viewport().disable_3d = false
		_town_culled = false
	Arena.Host.Taught.forget()
	Wardrobe.forget()
