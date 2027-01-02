extends SceneTree
# The four screens with the real words, headless: they build and lay out within 1280 x 720 in both languages, change language where they stand, show all
# nine artifacts and take only names that Loc takes. Any engine error or warning on the way is a failure. See docs/UI_DRAFT.md for how to run it.

const Loc := preload("res://place/loc.gd")
const Kit := preload("res://ui/kit.gd")
const Hud := preload("res://ui/hud.gd")
const Menu := preload("res://ui/menu.gd")
const Card := preload("res://ui/card.gd")
const Artifact := preload("res://ui/artifact.gd")
const ROOM := Vector2i(1280, 720)


class Watch extends Logger:
	var said := []
	var lock := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		lock.lock()
		said.append("%s:%d %s %s" % [file, line, code, rationale])
		lock.unlock()


var watch := Watch.new()
var wrong := 0
var loc := Loc.new()
var story := {}
var key_like := RegEx.create_from_string("^(game|menu|custom|hud|arena|prop|district|settings)\\.[a-z0-9_.]+$")


func _initialize() -> void:
	OS.add_logger(watch)
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok: return
	wrong += 1
	print("FAIL ", what)


func settle() -> void:
	for i in 4: await process_frame


func shown(from: Node, kind: String) -> Array:
	return from.find_children("*", kind, true, false).filter(func(n): return n.is_visible_in_tree())


func text_of(from: Node) -> String:
	return "\n".join((shown(from, "Label") + shown(from, "Button")).map(func(n): return n.text))


# Nothing raw, nothing cut off, nothing outside of the window.
func tidy(screen: Node, what: String) -> void:
	await settle()
	var room := Rect2(Vector2.ZERO, ROOM).grow(0.5)
	for node in shown(screen, "Label") + shown(screen, "Button"):
		check(not key_like.search(node.text), "%s shows a key: %s" % [what, node.text])
		check(not node.text.contains("{"), "%s shows a placeholder: %s" % [what, node.text])
		check(room.encloses(node.get_global_rect()), "%s: outside of the window: %s %s" % [what, node.text, node.get_global_rect()])
		check(node.size.x >= node.get_minimum_size().x - 0.5 and node.size.y >= node.get_minimum_size().y - 0.5, "%s: cut off: %s" % [what, node.text])

	for button in shown(screen, "Button"):
		for picture in button.get_children():
			var at: Rect2 = picture.get_global_rect()
			check(button.get_global_rect().encloses(at) and absf(at.get_center().y - button.get_global_rect().get_center().y) < 1.0, "%s: a picture out of its button: %s" % [what, at])


func apart(nodes: Array, what: String) -> void:
	for i in nodes.size():
		for k in i: check(not nodes[i].get_global_rect().intersects(nodes[k].get_global_rect()), "%s: %d and %d overlap: %s %s" % [what, k, i, nodes[k].get_global_rect(), nodes[i].get_global_rect()])


func run() -> void:
	root.size = ROOM
	for file in ["missions", "artifacts", "regards", "dialogues_act1", "dialogues_acts2_to_4", "barks", "moves"]: story[file] = Kit.story(file)
	glyphs()
	await hud_works()
	await menu_works()
	await card_works()
	await artifacts_work()
	await settle()
	OS.remove_logger(watch)
	for line in watch.said: check(false, "the engine said " + line)
	print("UI FAILED: %d" % wrong if wrong else "UI OK")
	quit(int(wrong > 0))


# The engine's own font has to carry every letter of both languages.
func glyphs() -> void:
	var font := ThemeDB.fallback_font
	var missing := {}
	for file in ["missions", "artifacts", "regards", "dialogues_act1", "dialogues_acts2_to_4", "barks", "moves", "loc/ui_en", "loc/ui_vi"]:
		for letter in FileAccess.get_file_as_string("res://story/%s.json" % file):
			if letter.unicode_at(0) > 32 and not font.has_char(letter.unicode_at(0)): missing[letter] = true
	# A letter typed as base and marks has to come out as the one letter.
	for both in [["o\u031b", "ơ"], ["e\u0302\u0303", "ễ"], ["a\u0306\u0323", "ặ"], ["u\u031b\u0301", "ứ"]]:
		check(is_equal_approx(font.get_string_size(both[0]).x, font.get_string_size(both[1]).x), "marks join into " + both[1])
	# Symbols come from the system's fonts. A letter must not.
	print("  not in the built-in font: ", missing.keys())
	for letter in missing: check(letter.to_lower() == letter.to_upper(), "no glyph for " + letter)


func hud_works() -> void:
	loc.set_language("en")
	check(loc.set_player_name("Minh Đức"), "Minh Đức is a name")
	var hud := Hud.new()
	root.add_child(hud)
	hud.setup(loc)
	hud.set_clock(7.0 + 22.0 / 60.0, 1)
	hud.set_vnd(1500000)
	hud.set_heat(2)
	hud.set_conduct(85)
	hud.set_style("muay_thai")
	hud.set_slot(3)
	hud.set_flow(8)
	check(hud.flow_full(), "eight segments are full")
	var first: Dictionary = story.missions.missions[0]
	hud.set_mission(first, "read_probation")
	hud.show_prompts([{"key": "hud.prompt.talk", "vars": {"who": {"en": "{player}'s friend", "vi": "bạn của {player}"}}}, {"key": "hud.prompt.ride", "vars": {"vehicle": "Vibo200"}}])
	var line: Dictionary = story.dialogues_act1.scenes.open_eighteen[1]
	hud.say(line, 60.0)
	hud.show_counter(60.0)
	hud.show_dodge(60.0)
	await tidy(hud, "hud-en")
	check(hud.clock.text.ends_with("07:22") and hud.wallet.text == "1,500,000 VND", "clock and wallet: %s %s" % [hud.clock.text, hud.wallet.text])
	check(hud.heat_text.text == "2★ BQL Buggy Chase" and hud.style_text.text == "Muay Thai", "heat and style")
	check(hud.mission_title.text == first.title.en and hud.mission_step.text == first.steps[1].text.en, "mission in English")
	check(text_of(hud.prompt_box).contains("Talk to Minh Đức's friend"), "prompt in English: " + text_of(hud.prompt_box))
	check(hud.spoken_text.text.replace("\n", " ").begins_with("Happy birthday, Minh Đức!"), "subtitle: " + hud.spoken_text.text)
	var time_before: float = hud._said
	var ring_before: float = hud.counter.amount
	hud.toggle_language()
	check(hud.wallet.text == "1.500.000 đ" and hud.heat_text.text == "2★ Xe Điện BQL Truy Đuổi" and hud.style_text.text == "Muay Thái" and hud.slot_text.text == "Cán Chổi / Gậy Tre", "state in Vietnamese at once")
	check(hud.mission_title.text == first.title.vi and hud.mission_step.text == first.steps[1].text.vi, "mission in Vietnamese at once")
	check(text_of(hud.prompt_box).contains("Nói chuyện với bạn của Minh Đức") and text_of(hud.prompt_box).contains("Lên Xe / Mượn Tạm Vibo200"), "prompts in Vietnamese at once")
	check(hud.spoken_text.text.replace("\n", " ").begins_with("Chúc mừng sinh nhật, Minh Đức!"), "subtitle in Vietnamese at once")
	check(hud._said == time_before and hud.counter.amount == ring_before, "and no timer starts again")
	await tidy(hud, "hud-vi")
	hud.toggle_language()
	check(hud.wallet.text == "1,500,000 VND" and hud.mission_title.text == first.title.en, "and back")

	# Every step, heat, prop and spoken line in both languages has room.
	hud.set_heat(3)
	var corners := hud.root.get_children()
	for lang in ["en", "vi"]:
		loc.set_language(lang)
		for style in Hud.STYLES:
			hud.set_style(style)
			for slot in 4:
				hud.set_slot(slot + 1)
				await process_frame
				check(hud.flow_bar.get_parent().size.x <= 286.5, "%s and %s fit side by side" % [hud.style_text.text, hud.slot_text.text])
		for mission in story.missions.missions:
			for step in mission.steps:
				hud.set_mission(mission, step.id)
				check(hud.mission_step.text == loc.pick(step.text), "step " + step.id)
				await process_frame
		await settle()
		apart(corners, "hud " + lang)
		var rows := []
		for file in ["dialogues_act1", "dialogues_acts2_to_4"]:
			for scene in story[file].scenes.values(): rows.append_array(scene if scene is Array else scene.values())
		for group in story.barks.values():
			for lines in group.values(): rows.append_array(lines if lines is Array else [lines])
		for row in rows:
			var whole: String = loc.pick(row)
			var pages: PackedStringArray = hud.pages_of(whole)
			check(" ".join(pages).replace("\n", " ") == " ".join(whole.split(" ", false)), "no word is lost: " + whole)
			for page in pages:
				check(page.count("\n") <= 1, "two lines at most")
				for part in page.split("\n"): check(hud.spoken_text.get_theme_font("font").get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.SPOKEN_SIZE).x <= Hud.SPOKEN_WIDTH + 0.5, "too wide: " + part)
	loc.set_language("en")

	# Rings empty, a long line turns its page, a bark waits for its turn and nothing is left standing.
	hud.clear_mission()
	hud.clear_prompts()
	check(not hud.objective.visible and hud.prompt_box.get_child_count() == 0, "cleared")
	hud.show_counter(0.5)
	hud._process(0.25)
	check(is_equal_approx(hud.counter.amount, 0.5), "half a ring")
	hud._process(0.3)
	check(not hud.counter.visible, "an empty ring goes")
	var long: Dictionary = story.dialogues_acts2_to_4.scenes.act2_end_tu_ally.reduce(func(a, b): return a if a.en.length() > b.en.length() else b)
	hud.say(long, 4.0)
	hud.bark({"who": "linh", "en": "Hey", "vi": "Này"}, 1.0)
	var page_one: String = hud.spoken_text.text
	check(hud.spoken_name.text == 'Tú "Throne"', "Tú speaks: " + hud.spoken_name.text)
	hud._process(3.9)
	check(hud.spoken_text.text != page_one and hud.spoken_text.text, "the page turns")
	hud._process(0.2)
	check(hud.spoken_text.text == "Hey" and hud.spoken_name.text == "Linh", "then the bark")
	hud._process(1.1)
	check(not hud.spoken.visible, "then silence")
	# Other keys show at once.
	hud.caps = func(id): return {"use": "Q", "counter": "V"}.get(id, "")
	hud.show_prompt("hud.prompt.artifact", {"item": "prop.bat"})
	hud._redraw()
	check(text_of(hud.prompt_box) == "Q\nInspect Baseball Bat" and hud.counter.get_node("Cap").text == "V" and hud.dodge.get_node("Cap").text == "Space", "own keys: " + text_of(hud.prompt_box))
	hud.free()


func menu_works() -> void:
	loc.set_language("en")
	loc.set_player_name("Minh Đức")
	var menu := Menu.new()
	root.add_child(menu)
	menu.setup(loc)
	var heard := []
	menu.launch_arena.connect(func(id): heard.append(id))
	menu.start_new_game.connect(func(config): heard.append(config))
	menu.settings_changed.connect(func(settings): heard.append(settings))
	menu.quit_requested.connect(func(): heard.append("quit"))
	menu.continue_game.connect(func(): heard.append("continue"))
	menu.closed.connect(func(): heard.append("closed"))
	menu.open()
	check(menu.buttons.continue.disabled, "nothing to continue")
	menu.set_has_save(true)
	check(not menu.buttons.continue.disabled, "something to continue")
	for lang in ["en", "vi"]:
		for panel in ["title", "practice", "custom", "settings"]:
			menu.show_panel(panel)
			await tidy(menu, "menu-%s-%s" % [panel, lang])
			check(menu.showing() == panel, "panel " + panel)
			loc.set_language("vi" if lang == "en" else "en")
			var other := text_of(menu)
			loc.set_language(lang)
			check(other != text_of(menu), "%s changes language where it stands" % panel)
		loc.set_language("vi")
	check(menu.buttons.new.text == "Chơi Mới" and menu.game_line.text == "Hồi Trống Cuối ở MegaBay Park" and menu.game_name.text == "NOVINO", "title in Vietnamese")
	menu.show_panel("title")
	heard.clear()
	menu.buttons.language.pressed.emit()
	check(loc.language == "en" and menu.buttons.new.text == "New Story" and heard.size() == 1 and heard[0].language == "en", "the language button")
	menu.buttons.continue.pressed.emit()
	menu.buttons.quit.pressed.emit()
	check(heard.slice(1) == ["continue", "quit"], "continue and quit")
	menu.buttons.practice.pressed.emit()
	heard.clear()
	for id in Menu.ARENAS: menu.buttons[id].pressed.emit()
	check(heard == ["sapphire4", "vincom6", "lagoon16", "chutam"], "four arenas: %s" % [heard])
	menu.back()

	menu.buttons.new.pressed.emit()
	check(menu.showing() == "custom" and menu.name_edit.text == "Phong" and loc.player_name == "Phong" and menu.name_is_valid(), "Phong to begin with")
	var type := func(text: String) -> void:
		menu.name_edit.text = text
		menu.name_edit.text_changed.emit(text)
	for name in ["Minh Đức", "Nguyễn", "Đặng Ánh Thư", "Nguye\u0302\u0303n", "Bảo"]:
		type.call(name)
		check(menu.name_is_valid() and loc.player_name == name and menu.portrait_name.text == name and not menu.buttons.start.disabled, "a name: " + name)
	type.call("Nguye\u0302\u0303n")
	check(menu.name_count.text == "6/12", "marks are not letters: " + menu.name_count.text)
	heard.clear()
	for name in ["", " ", "Ph0ng", "A_B", "Đạt!", " Minh", "A🙂", "Nguyễn Hoàng Anh"]:
		type.call(name)
		check(not menu.name_is_valid() and loc.player_name == "Nguye\u0302\u0303n" and menu.buttons.start.disabled, "not a name: " + name)
		menu.name_edit.text_submitted.emit(name)
	check(heard.is_empty(), "and nothing starts with it")
	await tidy(menu, "menu-custom-invalid")
	type.call("Minh Đức")
	menu.buttons.hair_quiff.pressed.emit()
	menu.buttons.outfit_lagoon.pressed.emit()
	await tidy(menu, "menu-custom-chosen")
	check(menu.buttons.keys().filter(func(id): return menu.buttons[id].button_pressed and not id.begins_with("quality")) == ["hair_quiff", "outfit_lagoon"], "one of each is chosen")
	menu.buttons.start.pressed.emit()
	check(heard == [{"player_name": "Minh Đức", "hair": "quiff", "outfit": "lagoon"}], "what starts: %s" % [heard])
	menu.back()
	check(menu.showing() == "title" and loc.player_name == "Minh Đức", "the chosen name stays")
	menu.show_panel("custom")
	type.call("Bảo")
	menu.back()
	check(loc.player_name == "Minh Đức", "a name that was only tried does not")

	menu.buttons.settings.pressed.emit()
	heard.clear()
	menu.apply_settings({"quality": "cheap", "camera_shake": 0.25, "shockwave": "loud", "slow_motion": 7})
	check(heard.is_empty() and menu.settings.quality == "cheap" and menu.settings.camera_shake == 0.25 and menu.settings.shockwave == 1.0 and menu.settings.slow_motion == 1.0, "kept settings: %s" % [menu.settings])
	menu.sliders.camera_shake.value = 40
	menu.buttons.quality_full.pressed.emit()
	check(heard.size() == 2 and is_equal_approx(heard[1].camera_shake, 0.4) and heard[1].quality == "full" and heard[1].language == "en", "changed settings: %s" % [heard])
	menu.back()
	menu.open("settings")
	check(not menu.backdrop.visible, "the game stays behind its settings")
	menu.back()
	check(not menu.visible and heard[-1] == "closed", "and one step leads back to it")
	menu.free()


func card_works() -> void:
	loc.set_language("en")
	var card := Card.new()
	root.add_child(card)
	card.setup(loc)
	var heard := []
	card.closed.connect(func(kind): heard.append(kind))
	for lang in ["en", "vi"]:
		loc.set_language(lang)
		var other := "vi" if lang == "en" else "en"
		for mission in story.missions.missions:
			card.show_mission_complete(mission, mission.rewards)
			await settle()
			check(card.title.text == mission.title[lang] and card.note.text == loc.pick(mission.stinger), "card of " + mission.id)
			check(text_of(card.rewards).contains("+" + loc.t("hud.vnd", {"amount": int(mission.rewards.vnd)})), "its reward: " + text_of(card.rewards))
			if mission.id in ["m0_eighteen", "m6_bat_plastic"]:
				# At rest, for the way in ends larger than it stands.
				await create_timer(0.5).timeout
				await tidy(card, "card-%s-%s" % [mission.id, lang])
			loc.set_language(other)
			check(card.title.text == mission.title[other], "and in the other language")
			loc.set_language(lang)
			card.dismiss()
		for act in story.missions.acts:
			card.show_act_complete(act)
			await settle()
			check(card.title.text == act.title[lang] and card.kicker.text == loc.t("hud.act_complete") + " · " + act.name[lang], "act card: " + card.kicker.text)
			card.dismiss()
		for kind in ["bql", "school"]:
			card.show_busted(kind, 250000)
			await create_timer(0.5).timeout
			check(card.title.text == loc.t("hud.busted." + kind, {"fine": 250000}), "busted: " + card.title.text)
			await tidy(card, "card-busted-%s-%s" % [kind, lang])
			card.dismiss()
	loc.set_language("en")
	heard.clear()
	card.show_mission_complete(story.missions.missions[4], {}, 1.0)
	card.show_act_complete(story.missions.acts[0], 1.0)
	check(card.showing() == "mission" and not card.rewards.visible, "the mission first, without a reward if there is none")
	card._process(1.1)
	check(card.showing() == "act" and heard == ["mission"], "then the act")
	card._process(1.1)
	check(not card.visible and heard == ["mission", "act"], "then the game")
	card.free()


func artifacts_work() -> void:
	var reader := Artifact.new()
	root.add_child(reader)
	reader.setup(loc)
	var heard := []
	reader.inspected.connect(func(id): heard.append(id))
	reader.closed.connect(func(id): heard.append("closed " + id))
	check(story.artifacts.size() == 9, "nine artifacts")
	for it in story.artifacts:
		check(Artifact.SHEETS.has(it.kind), "a sheet for " + it.kind)
		loc.set_language("en")
		check(reader.open(it.id), "opens " + it.id)
		for lang in ["en", "vi", "en"]:
			loc.set_language(lang)
			var seen := text_of(reader)
			# Every word of the entry is there, whatever shape it has.
			for part in ["title", "about", "stamp", "heading", "text", "sign", "reaction"]:
				if it.has(part): check(seen.contains(loc.pick(it[part])), "%s of %s in %s" % [part, it.id, lang])
			for row in it.get("rows", []):
				for text in ([loc.pick(row.label), loc.pick(row.value)] if row.has("label") else row.cells[lang]): check(seen.contains(text), "a row of %s in %s: %s" % [it.id, lang, text])
			for text in it.get("columns", {}).get(lang, []): check(seen.contains(text), "a column of " + it.id)
			await settle()
			for node in shown(reader, "Label"):
				check(not node.text.contains("{") and not key_like.search(node.text), "%s shows %s" % [it.id, node.text])
				check(node.get_global_rect().position.x >= 0 and node.get_global_rect().end.x <= ROOM.x, "%s is too wide" % it.id)
			check(reader.note.get_global_rect().end.y <= ROOM.y, "Phong's note is on the screen")
			var over: float = reader.middle.size.y - reader.scroll.size.y
			if over > 0.5: print("  %s in %s scrolls by %d" % [it.id, lang, over])
		if it.id == "probation_notice": check(text_of(reader).contains("Minh Đức — Class 12A1"), "the player's own name on the form")
		reader.close()
	check(heard.size() == 18 and heard[0] == "probation_notice" and heard[1] == "closed probation_notice", "each inspected once and closed once")
	check(not reader.open("nothing") and not reader.visible, "what is not there does not open")
	reader.free()
