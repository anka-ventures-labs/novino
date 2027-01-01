extends "screen.gd"
## The title and the pause menu. Its pages are data, and it decides nothing: it says what was picked and the game acts.
##
##   menu.title = "game.name"                                    # large over the title page. `line` is under it
##   menu.pages.title = {"rows": ["continue", "new", "chapters", "settings", "credits", "quit"]}
##   menu.pages.pause = {"rows": ["resume", "save", "load", "settings", {"id": "to_title", "loses": func(): return game.unsaved}]}
##   menu.pages.chapters = {"rows": [{"id": "act.2", "says": "act.2", "note": "act.2.place", "picture": photo, "shut": "act.2.later"}]}
##   menu.pages.load = {"slots": ["auto", "1", "2"], "keep": keep, "tells": func(data): return {"says": data.place, "note": data.day}}
##   menu.pages.save = {"slots": ["auto", "1", "2"], "keep": keep, "tells": ..., "writes": true, "own": ["auto"]}
##   menu.pages.credits = {"parts": [{"head": "Music", "rows": [["Harbour waltz", "A. Name · CC BY 4.0"]], "text": "..."}]}
##   menu.pages.settings = {"screen": settings_screen}           # or any other screen of the game's
##   menu.picked.connect(func(page, id): ...)
##   menu.open("title")
##
## A row is a String, its id, or {"id", "says", "note", "picture", "shut", "on", "go", "loses"}. Words that are left out come from `ui.menu.<id>` in words.gd. A row leads to the page `go`, or
## to the one with its own id if there is one. `shut` is why it cannot be pressed, `on` false leaves it out, and both may be Callables that are asked each time. `loses` asks the player first;
## it is true, or a Callable that says whether there is anything to lose now, or {"ask", "note", "yes", "no"} in words of its own.
## `resume`, Escape and the start button close a menu that was opened on any page but `title`.

signal picked(page: String, id: String)

const Choice := preload("choice.gd")

## What the game is called, a line under it, and a picture that takes the place of the name.
var title = ""
var line = ""
var logo: Texture2D
## Behind the title page, if the game shows nothing there itself.
var backdrop: Texture2D
## The page that opened first is where the way back ends.
var pages := {}
var _path: Array = []
var _from := {}
## The question that lies over it now, or null.
var asking: Choice


func open(page := "pause") -> void:
	if not pages.has(page):
		push_warning("No page called %s. There are: %s" % [page, ", ".join(pages.keys())])
		return
	_path = [page]
	_from = {}
	_away = false
	first = ""
	_at = ""
	raise()


## The page that is open, or "".
func showing() -> String: return _path.back() if is_open() else ""


func go(page: String) -> void:
	var to: Dictionary = pages[page]
	if to.has("screen"):
		lay_over(to.screen, func() -> void:
			if to.screen.has_method("open"): to.screen.open()
			else: to.screen.raise())
		return
	_from[showing()] = focused()
	_path.append(page)
	_at = ""
	_renew()


func back() -> void:
	if _path.size() > 1:
		_path.pop_back()
		_at = _from.get(showing(), "")
		_renew()
	elif showing() != "title": shut()


## Asks before something is lost, and does it after a yes.
func sure(does: Callable, words := {}) -> void:
	asking = Choice.over(self, {"ask": words.get("ask", "ui.menu.lose"), "note": words.get("note", ""), "leave": "no", "first": "no", "vars": words.get("vars", {}), "options": [
		{"id": "no", "text": words.get("no", "ui.menu.lose_no")}, {"id": "yes", "text": words.get("yes", "ui.menu.lose_yes")}]},
		func(id: String) -> void: if id == "yes": does.call())


func _back() -> void: back()


func _take(event: InputEvent) -> bool:
	if not event is InputEventJoypadButton or event.button_index != JOY_BUTTON_START or not event.pressed or _path[0] == "title": return false
	shut()
	return true


func _ask_now(what) -> Variant: return what.call() if what is Callable else what


func _press(row: Dictionary) -> void:
	if _closed(row): return
	var id: String = row.id
	var does := _pick.bind(id, str(row.get("go", id)))
	var loses = _ask_now(row.get("loses", false))
	if loses: sure(does, loses if loses is Dictionary else {})
	else: does.call()


func _pick(id: String, to: String) -> void:
	var page := showing()
	if id == "resume": shut()
	elif pages.has(to) and to != page:
		go(to)
		return
	picked.emit(page, id)


func _closed(row: Dictionary) -> String:
	var shut_ = _ask_now(row.get("shut", ""))
	return say("ui.not_now") if shut_ is bool and shut_ else "" if not shut_ else say(shut_)


# --- what is seen

func _name_of(page: String) -> String: return say(pages[page].get("says", "ui.menu." + page))


func _build() -> void:
	var page := showing()
	var root_page := _path.size() == 1
	if _path[0] == "title" and backdrop:
		var behind := TextureRect.new()
		behind.texture = backdrop
		behind.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		behind.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		behind.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(behind)
		behind.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# A title lets its picture be seen. A game that waits steps back.
	shade(Color(Look.shade, 0.0) if page == "title" and not _away else Look.shade)
	if _away: return
	if root_page and pages[page].has("rows"): _column(page)
	else: _page_sheet(page)


# The first page: a column at the left on a ground that fades towards the picture.
func _column(page: String) -> void:
	var wide := u(430) * lerpf(1.0, Look.text_scale, 0.7)
	var margin := 20.0 if low() else 56.0
	var from := safe(margin).position.x
	var ground := TextureRect.new()
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Look.sheet(), Color(Look.sheet(), 0.94), Color(Look.sheet(), 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.68, 1.0])
	var fade := GradientTexture2D.new()
	fade.gradient = ramp
	fade.height = 1
	ground.texture = fade
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(ground)
	ground.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	ground.offset_right = minf((from + wide) / 0.68, _room().x)
	var around := frame(margin)
	var all := Look.stack(u(6 if low() else 10))
	all.custom_minimum_size.x = minf(wide, safe(margin).size.x)
	all.size_flags_horizontal = SIZE_SHRINK_BEGIN
	all.size_flags_vertical = SIZE_SHRINK_CENTER
	around.add_child(all)
	if page == "title":
		if logo:
			var image := TextureRect.new()
			image.texture = logo
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
			image.custom_minimum_size = Vector2(wide, u(70 if low() else 140))
			image.accessibility_name = say(title)
			all.add_child(image)
		else:
			var large := Look.label(say(title), "Title")
			large.add_theme_font_size_override("font_size", Look.points(32 if low() else 54, unit()))
			large.add_theme_constant_override("line_spacing", roundi(u(-4)))
			all.add_child(large)
		if line:
			var under := Look.label(say(line), "Kicker")
			under.add_theme_font_size_override("font_size", Look.points(16, unit()))
			all.add_child(under)
	else: all.add_child(Look.label(_name_of(page), "Title"))
	var gap := Control.new()
	gap.custom_minimum_size.y = u(2 if low() else 14)
	all.add_child(gap)
	var list := Look.stack(u(2))
	_rows(list, pages[page].rows, "Row")
	var long := roll(list)
	long.set_meta("id", "rows of " + showing())
	all.add_child(long)
	if not low(): all.add_child(hints([["ui_accept", "ui.choose"]] + ([] if page == "title" else [["ui_cancel", "ui.back"]])))
	fit(all, [long], safe(margin).size.y)
	appear(around)
	appear(ground)


# Any other page: one sheet in the middle, with its name and the way back above it.
func _page_sheet(page: String) -> void:
	var what: Dictionary = pages[page]
	var plate := Look.panel("Sheet")
	plate.mouse_filter = MOUSE_FILTER_STOP
	var room := safe(16.0 if low() else 36.0).size
	plate.custom_minimum_size.x = minf(room.x, u(780) * lerpf(1.0, Look.text_scale, 0.6))
	plate.size_flags_horizontal = SIZE_SHRINK_CENTER
	plate.size_flags_vertical = SIZE_SHRINK_CENTER
	frame().add_child(plate)
	var all := Look.stack(u(10 if low() else 16))
	plate.add_child(all)
	all.add_child(head(_name_of(page), back))
	var inside := Look.stack(u(8))
	if what.has("make"): inside.add_child(what.make.call(self))
	if what.has("slots"): _slots(inside, what)
	if what.has("rows"): _rows(inside, what.rows, "Option")
	if what.has("parts"): _parts(inside, what.parts)
	# A bar beside them needs its own room.
	var clear := MarginContainer.new()
	clear.add_theme_constant_override("margin_right", roundi(u(12)))
	clear.add_child(inside)
	var long := roll(clear)
	inside.size_flags_horizontal = SIZE_EXPAND_FILL
	long.set_meta("id", "parts of " + showing())
	all.add_child(long)
	_reader = long
	_only_reader = what.has("parts")
	if not low(): all.add_child(hints(([] if what.has("parts") else [["ui_accept", "ui.choose"]]) + [["ui_cancel", "ui.back"]]))
	fit(plate, [long], room.y)
	# Somebody who comes to read or to choose does not begin on the way out.
	if not _at:
		for row in inside.find_children("*", "Button", true, false):
			_at = str(row.get_meta("id", ""))
			break


func _rows(into: Control, rows: Array, kind: String) -> void:
	for given in rows:
		var row: Dictionary = given if given is Dictionary else {"id": given}
		if not _ask_now(row.get("on", true)) or row.id == "quit" and OS.has_feature("web"): continue
		var why := _closed(row)
		into.add_child(entry(row.id, say(row.get("says", "ui.menu." + str(row.id))), _both([say(row.get("note", "")), why]), why != "", _press.bind(row), kind, row.get("picture")))


static func _both(words: Array) -> String: return " · ".join(words.filter(func(w): return w != ""))


func _slots(into: Control, what: Dictionary) -> void:
	var there := {}
	for save in what.keep.all(what.slots): if not there.has(save.slot): there[save.slot] = save
	var writes: bool = what.get("writes", false)
	for slot in what.slots:
		var save: Dictionary = there.get(slot, {})
		var lost: bool = not save and what.keep.has(slot)
		var told: Dictionary = what.tells.call(save.data) if save and what.has("tells") else {}
		var name_: String = say("ui.slot.auto") if slot == "auto" else say("ui.slot.name", {"n": slot})
		var when := Time.get_datetime_string_from_unix_time(int(save.when) + Time.get_time_zone_from_system().bias * 60, true).left(16) if save else ""
		var why := ""
		if writes and slot in what.get("own", []): why = say("ui.slot.own")
		elif lost: why = say("ui.slot.unread")
		elif not save and not writes: why = say("ui.slot.empty")
		var note := _both([name_ if told.get("says") else "", say(told.get("note", "")) if told else "", when])
		var does := func() -> void:
			if why: return
			if writes and save: sure(picked.emit.bind(showing(), slot), {"ask": "ui.slot.over", "note": "ui.slot.over_note", "yes": "ui.slot.over_yes"})
			elif not writes and _path[0] != "title" and what.get("loses", true): sure(picked.emit.bind(showing(), slot))
			else: picked.emit(showing(), slot)
		into.add_child(entry(slot, say(told.says) if told.get("says") else name_, _both([note if save else say("ui.slot.empty") if not why else "", why]), why != "", does, "Option", told.get("picture")))


func _parts(into: Control, parts: Array) -> void:
	for part_ in parts:
		if part_.get("head"): into.add_child(Look.label(say(part_.head).to_upper(), "Kicker"))
		for row in part_.get("rows", []):
			var both := Look.stack(u(1))
			both.add_child(Look.label(say(row[0]), "Strong"))
			for more in row.slice(1): both.add_child(Look.label(say(more), "Quiet"))
			into.add_child(both)
		if part_.get("text"): into.add_child(Look.label(say(part_.text)))
		var gap := Control.new()
		gap.custom_minimum_size.y = u(10)
		into.add_child(gap)
