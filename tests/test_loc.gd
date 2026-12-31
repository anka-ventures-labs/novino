extends SceneTree

const Loc := preload("res://place/loc.gd")
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _init() -> void:
	var loc := Loc.new()
	var changes := []
	loc.changed.connect(func(lang): changes.append(lang))
	var line := {"en": "{player} takes {item}", "vi": "{player} nhận {item}"}
	var cap := func(id): return {"use": "Q", "ride": "R", "skip": "Tab", "heavy": "RMB"}[id]
	check(loc.player_name == "Phong", "default")
	check(loc.set_player_name("Đặng Ánh Thư"), "12 letters and spaces")
	check(loc.set_player_name("Nguye\u0302\u0303n"), "decomposed name")
	check(loc.set_player_name("Đỗ Mỹ"), "Vietnamese name")
	for bad in ["", " ", "123", "A_B", "Đạt!", "A\nB", "A🙂", "Ю", "\u0301", "Đặng Ánh Thư\u0301a", "aaaaaaaaaaaaa"]:
		check(not loc.set_player_name(bad) and loc.player_name == "Đỗ Mỹ", "invalid name " + bad)
	check(loc.pick(line, {"item": "tea"}) == "Đỗ Mỹ takes tea", "player in EN")
	check(loc.t("hud.vnd", {"amount": 500000}) == "500,000 VND", "EN money")
	check(loc.t("hud.prompt.ride", {"vehicle": "Evo"}, cap) == "[R] Hop On / Borrow Evo", "ride")
	check(loc.t("hud.skip_cutscene", {}, cap) == "Press [Tab] again to skip", "skip")
	loc.set_language("vi")
	check(loc.pick(line, {"item": "trà"}) == "Đỗ Mỹ nhận trà", "same active line in VI")
	check(loc.t("hud.prompt.talk", {"who": "Tám"}, cap) == "[Q] Nói chuyện với Tám", "talk")
	check(loc.format_vnd(500000) == "500.000" and loc.format_vnd(-1000) == "-1.000", "VI digits")
	check(loc.t("hud.busted.bql", {"fine": 500000.0}, cap).ends_with("500.000 đ"), "fine")
	check(loc.t("hud.vnd", {"amount": 0}) == "0 đ", "zero")
	loc.set_language("vi")
	loc.set_language("fr")
	loc.set_language("en")
	check(changes == ["vi", "en"] and loc.language == "en", "live change signal")
	# Whatever the engine can say about a save has words of the game in both languages.
	var said := RegEx.create_from_string('(?:trouble = |why := |const (?:SHUT|NEWER) := )"([^"]{2,})"').search_all(FileAccess.get_file_as_string("res://addons/anka_world/interface/keep.gd"))
	check(said.size() == Loc.SAVING.size(), "%d messages about saves" % said.size())
	var other := Loc.new()
	for lang in ["en", "vi"]:
		other.language = lang
		for found in said:
			var words := other.saving(found.get_string(1))
			check(words != found.get_string(1) and not words.begins_with("car."), lang + " " + found.get_string(1))
	var prompt := {"en": "{job} {subject} {heavy} {item} {player}"}
	check(loc.pick(prompt, {"job": "shift", "subject": "PE", "item": "[E]"}, cap)
			== "shift PE RMB [E] Đỗ Mỹ", "only template actions resolve")
	check(loc.t("hud.prompt.job", {}, cap) == "[Q] Clock In: {job}", "missing variable is not a cap")
	if not failures: print("OK: live EN/VI, names, VND, prompt and inline bindings")
	quit(int(failures > 0))
