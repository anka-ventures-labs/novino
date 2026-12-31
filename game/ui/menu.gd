extends CanvasLayer
## Title, practice arenas, the senior and the settings. It decides nothing: it says what was chosen and the host acts.
##
##   menu.setup(loc)
##   menu.set_has_save(keep.exists())
##   menu.open()              the title; open("settings") from a running game goes back to the game
##
## Icons stand where the locked story has no word yet. Once ui_en.json and ui_vi.json hold `settings.quality`, `settings.combat_camera` and so on, those
## words appear beside them without a change here.

signal start_new_game(config: Dictionary)
signal continue_game
signal launch_arena(arena_id: String)
signal settings_changed(settings: Dictionary)
signal quit_requested
signal closed

const Kit := preload("res://ui/kit.gd")
const Picture := preload("res://ui/picture.gd")
const Loc := preload("res://place/loc.gd")
const ARENAS := {"sapphire4": "boxing", "vincom6": "bat", "lagoon16": "conduct", "chutam": "wing_chun"}
const OUTFITS := ["uniform", "sapphire", "haiau", "lagoon"]
const QUALITY := ["cheap", "middle", "full"]
const FEEL := {"combat_camera": "camera", "slow_motion": "slow", "shockwave": "shock", "camera_shake": "shake"}
const LONGEST := 12

## Hair and clothes that are being tried on.
signal worn(hair: String, outfit: String)

var loc
## From 0 to 1, apart from the tier. The language is Loc's own.
var settings := {"quality": "middle", "combat_camera": 1.0, "slow_motion": 1.0, "shockwave": 1.0, "camera_shake": 0.6}
var buttons := {}
var sliders := {}
var backdrop := Kit.picture(Vector2.ZERO, Picture.view)
## The host shows the town behind the menus. Without a town, as in the practice alone, the drawing is there.
var live := false:
	set(to):
		live = to
		_frame.get_parent().visible = not live
		# The senior stands in the town on the left, so the page is on the right.
		_panels.custom.anchor_left = 0.36 if live else 0.0
## How far the town behind is darkened: little at the title, more over a game that waits.
var dim := 0.0
var game_name := Kit.label(76)
var game_line := Kit.label(30, Kit.GOLD)
var name_edit := LineEdit.new()
var name_count := Kit.label(15, Kit.MUTE)
var portrait: Picture
var portrait_name := Kit.label(22)
var _shade := ColorRect.new()
var _side := TextureRect.new()
var _frame: PanelContainer
var _panels := {}
var _texts := []
var _names := {}
var _now := ""
var _from := ""
var _hair: String = Picture.HAIRS[0]
var _outfit: String = OUTFITS[0]
var _name_before := ""
var _valid := true
var _letter := RegEx.create_from_string(Loc.LETTER + "| ")
var _setting := false


func _init() -> void:
	layer = 50
	# Works while the host holds the game still.
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	add_child(Kit.full(backdrop))
	_shade.color = Color(0.02, 0.04, 0.09, 0.45)
	add_child(Kit.full(_shade))
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	# Darker on the side where the words of the title are.
	var fall := Gradient.new()
	fall.set_color(0, Color(0.02, 0.035, 0.07, 0.72))
	fall.set_color(1, Color(0.02, 0.035, 0.07, 0.0))
	var side := GradientTexture2D.new()
	side.gradient = fall
	side.width = 256
	side.height = 4
	_side.texture = side
	_side.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(Kit.full(_side))
	_side.anchor_right = 0.55
	_build_title()
	_build_practice()
	_build_custom()
	_build_settings()


func setup(for_loc) -> void:
	loc = for_loc
	loc.changed.connect(_language_changed)
	_redraw()


func open(panel := "title") -> void:
	_from = panel
	visible = true
	show_panel(panel)


func close() -> void:
	if not visible: return
	_forget_name()
	visible = false
	_now = ""
	closed.emit()


func showing() -> String:
	return _now


## title, practice, custom or settings.
func show_panel(panel: String) -> void:
	if panel != "custom": _forget_name()
	elif _now != "custom":
		_name_before = loc.player_name
		name_edit.text = loc.t("custom.name_default")
		_check_name(name_edit.text)
	_now = panel
	for id in _panels: _panels[id].visible = id == panel
	backdrop.visible = _from == "title" and not live
	_shade.color.a = dim if live and panel in ["title", "custom"] else 0.12 if panel == "title" else 0.5
	_side.visible = live and panel == "title"
	_redraw()
	if is_inside_tree(): (name_edit if panel == "custom" else buttons[{"title": "new", "practice": "sapphire4", "settings": "language_settings"}[panel]]).grab_focus()


## One step back.
func back() -> void:
	if _now != _from: show_panel(_from)
	elif _now != "title": close()


func set_has_save(there: bool) -> void:
	buttons.continue.disabled = not there


## What the host kept from last time. Unknown or broken values are left out.
func apply_settings(kept: Dictionary) -> void:
	_setting = true
	if kept.get("quality") in QUALITY: settings.quality = kept.quality
	for id in FEEL:
		if kept.get(id) is float or kept.get(id) is int:
			settings[id] = clampf(kept[id], 0.0, 1.0)
			sliders[id].value = settings[id] * 100.0
	_setting = false
	_redraw()


func config() -> Dictionary:
	return {"player_name": loc.player_name, "hair": _hair, "outfit": _outfit}


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"): return
	get_viewport().set_input_as_handled()
	back()


func _language_changed(lang: String) -> void:
	_redraw()
	settings_changed.emit(settings.merged({"language": lang}))


func _changed(id: String, value: Variant) -> void:
	settings[id] = value
	_redraw()
	if not _setting: settings_changed.emit(settings.merged({"language": loc.language}))


func _toggle_language() -> void:
	loc.set_language("vi" if loc.language == "en" else "en")


# --- how it is built

func _named(id: String, key: String, press: Callable, size := 19, least := Vector2(0, 44)) -> Button:
	var out := Kit.button(size, least)
	buttons[id] = out
	if key: _texts.append([out, key])
	out.pressed.connect(press)
	return out


func _heading(key: String, size := 26) -> Label:
	var out := Kit.label(size)
	_texts.append([out, key])
	return out


# A panel in the middle, with its heading and the way back.
func _panel(id: String, key: String) -> BoxContainer:
	var middle := CenterContainer.new()
	add_child(Kit.full(middle))
	middle.visible = false
	_panels[id] = middle
	var plate := Kit.panel(Kit.plate(Color(Kit.PLATE, 0.96), 18, Vector2(30, 24)))
	middle.add_child(plate)
	var rows := Kit.box(false, 16)
	plate.add_child(rows)
	var top := Kit.box(true, 14)
	var away := _named("back_" + id, "", back, 16, Vector2(44, 40))
	Kit.into(away, Kit.icon("back", 18))
	top.add_child(away)
	top.add_child(_heading(key))
	rows.add_child(top)
	return rows


func _build_title() -> void:
	var page := Control.new()
	add_child(Kit.full(page))
	_panels.title = page
	var rows := Kit.box(false, 10)
	page.add_child(rows)
	rows.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 72)
	rows.grow_vertical = Control.GROW_DIRECTION_BOTH
	for part in [game_name, game_line]:
		part.add_theme_color_override("font_outline_color", Color(Kit.NIGHT, 0.75))
		part.add_theme_constant_override("outline_size", 8)
		rows.add_child(part)
	var under := _heading("game.subtitle", 17)
	under.add_theme_color_override("font_outline_color", Color(Kit.NIGHT, 0.75))
	under.add_theme_constant_override("outline_size", 6)
	rows.add_child(under)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	rows.add_child(gap)
	for one in [["new", "menu.new_game", show_panel.bind("custom")], ["continue", "menu.continue", func(): continue_game.emit()],
			["practice", "menu.brawl_practice", show_panel.bind("practice")], ["settings", "menu.settings", show_panel.bind("settings")],
			["language", "menu.language", _toggle_language], ["quit", "menu.quit", func(): quit_requested.emit()]]:
		var button := _named(one[0], one[1], one[2], 20, Vector2(320, 48))
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rows.add_child(button)
	buttons.continue.disabled = true


func _build_practice() -> void:
	var rows := _panel("practice", "arena.title")
	for id in ARENAS:
		var button := _named(id, "arena." + id, func(): launch_arena.emit(id), 20, Vector2(640, 64))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]: button.get_theme_stylebox(state).content_margin_left = 64
		var picture := Kit.icon(ARENAS[id], 30, Kit.GOLD)
		Kit.into(button, picture, 18)
		rows.add_child(button)


func _build_custom() -> void:
	var sides := Kit.box(true, 30)
	_panel("custom", "custom.title").add_child(sides)
	var left := Kit.box(false, 8)
	sides.add_child(left)
	var frame := Kit.panel(Kit.plate(Color("7fc4dd"), 14, Vector2(0, 0)))
	_frame = frame
	portrait = Kit.picture(Vector2(280, 320), func(size): return Picture.portrait(size, _hair, _outfit))
	portrait.clip_contents = true
	frame.add_child(portrait)
	left.add_child(frame)
	portrait_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(portrait_name)
	var right := Kit.box(false, 9)
	sides.add_child(right)
	right.add_child(_heading("custom.name_label", 16))
	var name_row := Kit.box(true, 10)
	right.add_child(name_row)
	name_edit.custom_minimum_size = Vector2(360, 44)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.add_theme_font_size_override("font_size", 20)
	# Twelve letters may be written with up to three marks each. Loc says what counts.
	name_edit.max_length = 48
	name_edit.text_changed.connect(_check_name)
	name_edit.text_submitted.connect(func(_text): _start())
	name_row.add_child(name_edit)
	name_row.add_child(name_count)
	right.add_child(_heading("custom.hair", 16))
	var hairs := Kit.box(true, 10)
	right.add_child(hairs)
	var group := ButtonGroup.new()
	for id in Picture.HAIRS:
		var button := _named("hair_" + id, "", func(): _wear(id, _outfit), 16, Vector2(98, 84))
		button.toggle_mode = true
		button.button_group = group
		var head := Kit.picture(Vector2(76, 76), func(size): return Picture.portrait(size * Vector2(1, 1.25), id, _outfit).filter(func(s): return s[0] != "rect"))
		head.clip_contents = true
		Kit.into(button, head)
		hairs.add_child(button)
	right.add_child(_heading("custom.outfit", 16))
	group = ButtonGroup.new()
	for id in OUTFITS:
		var button := _named("outfit_" + id, "custom.outfit." + id, func(): _wear(_hair, id), 17, Vector2(422, 40))
		button.toggle_mode = true
		button.button_group = group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]: button.get_theme_stylebox(state).content_margin_left = 50
		var cloth: Array = Picture.OUTFITS[id]
		var swatch := Kit.picture(Vector2(24, 24), func(size): return [["disc", size * 0.5, size.x * .5, cloth[0]], ["poly", PackedVector2Array([size * Vector2(.5, .1), size * Vector2(.9, .5), size * Vector2(.5, .9)]), cloth[1]]])
		Kit.into(button, swatch, 14)
		right.add_child(button)
	var start := _named("start", "custom.start", _start, 21, Vector2(422, 52))
	start.add_theme_stylebox_override("normal", Kit.plate(Kit.GOLD))
	start.add_theme_stylebox_override("hover", Kit.plate(Kit.GOLD.lightened(0.25)))
	start.add_theme_stylebox_override("pressed", Kit.plate(Kit.AMBER))
	for kind in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: start.add_theme_color_override(kind, Kit.NIGHT)
	right.add_child(start)
	_wear(_hair, _outfit)


func _build_settings() -> void:
	var rows := _panel("settings", "menu.settings")
	rows.add_child(_named("language_settings", "menu.language", _toggle_language, 19, Vector2(560, 46)))
	var tiers := Kit.box(true, 8)
	var group := ButtonGroup.new()
	for i in QUALITY.size():
		var button := _named("quality_" + QUALITY[i], "", func(): _changed("quality", QUALITY[i]), 16, Vector2(100, 44))
		button.toggle_mode = true
		button.button_group = group
		var tier := Kit.picture(Vector2(26, 26), func(size): return Picture.bars(size, i + 1, Kit.INK))
		Kit.into(button, tier)
		tiers.add_child(button)
	rows.add_child(_setting_row("quality", "quality", tiers))
	for id in FEEL:
		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(250, 32)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.step = 5
		slider.value = settings[id] * 100.0
		slider.add_theme_stylebox_override("slider", Kit.plate(Color(1, 1, 1, 0.2), 4, Vector2(0, 4)))
		for part in ["grabber_area", "grabber_area_highlight"]: slider.add_theme_stylebox_override(part, Kit.plate(Kit.GOLD, 4, Vector2(0, 4)))
		var value := Kit.label(17)
		value.custom_minimum_size.x = 58
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slider.value_changed.connect(func(now): _changed(id, now / 100.0))
		slider.set_meta("says", value)
		sliders[id] = slider
		var both := Kit.box(true, 8)
		both.add_child(slider)
		both.add_child(value)
		rows.add_child(_setting_row(id, FEEL[id], both))


func _setting_row(id: String, icon: String, what: Control) -> Control:
	var out := Kit.box(true, 14)
	out.add_child(Kit.icon(icon, 26, Kit.GOLD))
	var word := Kit.label(18)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_names[id] = word
	out.add_child(word)
	out.add_child(what)
	return out


# --- the senior

func _wear(hair: String, outfit: String) -> void:
	_hair = hair
	_outfit = outfit
	worn.emit(hair, outfit)
	portrait.queue_redraw()
	for id in Picture.HAIRS:
		buttons["hair_" + id].set_pressed_no_signal(id == hair)
		buttons["hair_" + id].get_child(0).queue_redraw()
	for id in OUTFITS: buttons["outfit_" + id].set_pressed_no_signal(id == outfit)


func _check_name(text: String) -> void:
	_valid = loc.set_player_name(text)
	var edge := Kit.TEAL if _valid else Kit.RED
	for state in ["normal", "focus"]: name_edit.add_theme_stylebox_override(state, Kit.plate(Kit.NIGHT, 10, Vector2(14, 8), edge, 2))
	# Letters as Loc counts them, so that a mark on its own key is not one more.
	var letters := _letter.search_all(text.to_lower())
	var known: int = letters.reduce(func(sum, found): return sum + found.get_string().length(), 0)
	name_count.text = "%d/%d" % [letters.size() + text.length() - known, LONGEST]
	name_count.add_theme_color_override("font_color", edge)
	buttons.start.disabled = not _valid
	portrait_name.text = loc.player_name if _valid else ""


# A name that was only tried is not kept.
func _forget_name() -> void:
	if _now == "custom": loc.set_player_name(_name_before)


func _start() -> void:
	if not _valid: return
	_name_before = loc.player_name
	start_new_game.emit(config())


func name_is_valid() -> bool:
	return _valid


# --- the words

func _redraw() -> void:
	if not loc: return
	for one in _texts: one[0].text = loc.t(one[1])
	# "NOVINO · Last Bell at Ocean Park" on two lines.
	var whole: String = loc.t("game.title")
	game_name.text = whole.get_slice(" · ", 0)
	game_line.text = whole.trim_prefix(game_name.text).trim_prefix(" · ")
	for id in _names:
		var key: String = "settings." + id
		var word: String = loc.t(key)
		_names[id].text = "" if word == key else word
	for tier in QUALITY: buttons["quality_" + tier].set_pressed_no_signal(tier == settings.quality)
	for id in sliders: sliders[id].get_meta("says").text = "%d%%" % roundi(settings[id] * 100.0)
