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
## "save", "load" or "arrange": what a keyboard has keys for, or needs no page for. Only fingers see buttons for these.
signal asked(what: String)
signal closed

const Kit := preload("res://ui/kit.gd")
const Picture := preload("res://ui/picture.gd")
const Loc := preload("res://place/loc.gd")
const Web := preload("res://web.gd")
const SIDE := preload("res://ui/side.gdshader")
const ARENAS := {"sapphire4": "boxing", "vincom6": "bat", "lagoon16": "conduct", "chutam": "wing_chun"}
const OUTFITS := ["uniform", "sapphire", "haiau", "lagoon"]
const QUALITY := ["cheap", "middle", "full"]
const FEEL := {"combat_camera": "camera", "slow_motion": "slow", "shockwave": "shock", "camera_shake": "shake"}
const LONGEST := 12
const Words := preload("res://addons/anka_world/interface/words.gd")
## How the thumbs' buttons are: the engine's words, a picture, the smallest and the largest value of a slider.
const TOUCH := {"large": ["ui.set.touch_size", "more", 85, 130], "clear": ["ui.set.touch_clear", "sheer", 0, 100], "left": ["ui.set.touch_left", "hand"], "fixed": ["ui.set.touch_fixed", "lock"]}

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
var _side := ColorRect.new()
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
## A game waits behind the title. Then it can be saved and loaded there.
var plays := false
## Whether the engine has the page on which the thumbs' buttons are moved.
var arranges := false
var _plates := {}
var _inner := {}
var _rolls := {}
var _grid: GridContainer
var _title: BoxContainer
var _legal: Label
var _knob: Texture2D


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
	_side.material = ShaderMaterial.new()
	_side.material.shader = SIDE
	add_child(Kit.full(_side))
	_side.anchor_right = 0.55
	_build_title()
	_build_practice()
	_build_custom()
	_build_settings()


func setup(for_loc) -> void:
	loc = for_loc
	loc.changed.connect(_language_changed)
	Kit.hand.changed.connect(_fit)
	if Kit.hand.on: _fit()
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
	if Kit.hand.on: _fit()
	elif is_inside_tree(): (name_edit if panel == "custom" else buttons[{"title": "new", "practice": "sapphire4", "settings": "language_settings"}[panel]]).grab_focus()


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
	if kept.get("touch") is Dictionary: settings.touch = kept.touch.duplicate(true)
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
	_plates[id] = plate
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
	_title = rows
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
	if not Web.can_quit(): buttons.quit.visible = false
	_legal = Kit.label(12, Kit.MUTE)
	_legal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legal.add_theme_color_override("font_outline_color", Color(Kit.NIGHT, 0.8))
	_legal.add_theme_constant_override("outline_size", 4)
	_legal.anchor_left = 0.0
	_legal.anchor_right = 1.0
	_legal.anchor_top = 1.0
	_legal.anchor_bottom = 1.0
	_legal.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_legal.offset_left = 72.0
	_legal.offset_right = -24.0
	_legal.offset_top = -12.0
	_legal.offset_bottom = -12.0
	_texts.append([_legal, "legal.parody"])
	page.add_child(_legal)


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
	var column := Kit.box(false, 9)
	sides.add_child(column)
	# All but the last button is one part, which a phone lets a finger pull.
	var right := Kit.box(false, 9)
	column.add_child(right)
	_inner.custom = right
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
	column.add_child(start)
	_wear(_hair, _outfit)


func _build_settings() -> void:
	var page := _panel("settings", "menu.settings")
	var rows := Kit.box(false, 16)
	page.add_child(rows)
	_inner.settings = rows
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
		var made := _slider(0, 100, settings[id] * 100.0, func(now): _changed(id, now / 100.0))
		sliders[id] = made[0]
		rows.add_child(_setting_row(id, FEEL[id], made[1]))


# A slider and its number: [slider, both].
func _slider(from: float, to: float, now: float, changed: Callable) -> Array:
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(250, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.min_value = from
	slider.max_value = to
	slider.step = 5
	slider.value = now
	slider.add_theme_stylebox_override("slider", Kit.plate(Color(1, 1, 1, 0.2), 4, Vector2(0, 4)))
	for part in ["grabber_area", "grabber_area_highlight"]: slider.add_theme_stylebox_override(part, Kit.plate(Kit.GOLD, 4, Vector2(0, 4)))
	var value := Kit.label(17)
	value.custom_minimum_size.x = 58
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(changed)
	slider.set_meta("says", value)
	var both := Kit.box(true, 8)
	both.add_child(slider)
	both.add_child(value)
	return [slider, both]


func _setting_row(id: String, icon: String, what: Control, sign := "") -> Control:
	var out := Kit.box(true, 14)
	if sign:
		var drawn := Kit.sign(sign, 26)
		drawn.modulate = Kit.GOLD
		out.add_child(drawn)
	else: out.add_child(Kit.icon(icon, 26, Kit.GOLD))
	var word := Kit.label(18)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_names[id] = word
	out.add_child(word)
	out.add_child(what)
	return out


# --- under fingers

# The same pages on the glass of a phone: everything high enough for a finger, two columns where one is too high, and what is still too much is pulled. On a tablet only the buttons
# grow. Without fingers every part goes back to where it was built.
func _fit() -> void:
	var hand := Kit.hand
	var low: bool = hand.low
	var safe: Rect2 = hand.safe()
	if hand.on: _build_touch()
	for id in _names:
		if id.begins_with("touch_"): _names[id].get_parent().visible = hand.on
	_fit_title(low)
	# The page of the senior leaves the left for whoever is being dressed.
	var column: float = safe.size.x * (0.64 if live else 0.6) - 46.0
	name_edit.custom_minimum_size = Vector2(minf(360.0, column - 60.0) if low else 360.0, maxf(44.0, hand.least()) if hand.on else 44.0)
	for id in buttons:
		var button: Button = buttons[id]
		if not button.has_meta("built"): button.set_meta("built", button.custom_minimum_size)
		var built: Vector2 = button.get_meta("built")
		var high := maxf(minf(built.y, 52.0) if low else built.y, hand.least() + 2.0)
		if id.begins_with("hair_"): high = built.y if not low else 72.0
		var wide: float = safe.size.x - 60.0
		if low and (id == "start" or id.begins_with("outfit_")): wide = column
		if low and _grid and button.get_parent() == _grid: wide = (safe.size.x - 32.0) * 0.5
		if low and id.begins_with("hair_"): wide = (column - 30.0) / Picture.HAIRS.size()
		button.custom_minimum_size = Vector2(maxf(minf(built.x, wide), high if built.x > 0.0 and built.x < 100.0 else 0.0), high) if hand.on else built
	for id in _plates:
		_plates[id].add_theme_stylebox_override("panel", Kit.plate(Color(Kit.PLATE, 0.96), 18, Vector2(18, 12) if low else Vector2(30, 24)))
		_plates[id].get_child(0).add_theme_constant_override("separation", 8 if low else 16)
		var middle: Control = _panels[id]
		middle.offset_left = safe.position.x if hand.on and not (id == "custom" and live) else 0.0
		middle.offset_right = safe.end.x - hand.room.x if hand.on else 0.0
		middle.offset_top = safe.position.y if hand.on else 0.0
		middle.offset_bottom = safe.end.y - hand.room.y if hand.on else 0.0
	for id in _inner: _fit_roll(id, low)
	if _knob == null and hand.on: _knob = _round_knob()
	for id in sliders:
		var slider: HSlider = sliders[id]
		slider.custom_minimum_size.y = hand.least() if hand.on else 32.0
		for part in ["grabber", "grabber_highlight"]:
			if hand.on: slider.add_theme_icon_override(part, _knob)
			else: slider.remove_theme_icon_override(part)


func _fit_title(low: bool) -> void:
	var hand := Kit.hand
	game_name.add_theme_font_size_override("font_size", 46 if low else 76)
	game_line.add_theme_font_size_override("font_size", 20 if low else 30)
	_title.add_theme_constant_override("separation", 5 if low else 10)
	_title.offset_left = hand.safe().position.x + 12.0 if hand.on else 72.0
	_title.offset_right = _title.offset_left
	if _legal:
		_legal.add_theme_font_size_override("font_size", 10 if low else 12)
		_legal.offset_left = _title.offset_left
		_legal.offset_right = hand.safe().end.x - hand.room.x - 12.0 if hand.on else -24.0
		_legal.offset_bottom = hand.safe().end.y - hand.room.y - 4.0 if hand.on else -12.0
		_legal.offset_top = _legal.offset_bottom
	if hand.on:
		buttons.quit.visible = not (OS.has_feature("web") or OS.has_feature("mobile"))
		for id in ["save", "load"]: buttons[id].visible = plays
	elif buttons.has("save"):
		buttons.quit.visible = true
		for id in ["save", "load"]: buttons[id].visible = false
	if low == (_grid != null): return
	var order := ["new", "continue", "save", "load", "practice", "settings", "language", "quit"]
	if low:
		_grid = GridContainer.new()
		_grid.columns = 2
		for side in ["h_separation", "v_separation"]: _grid.add_theme_constant_override(side, 8)
		_title.add_child(_grid)
		for id in ["continue", "new", "save", "load", "practice", "settings", "language", "quit"]: buttons[id].reparent(_grid, false)
	else:
		for id in order: if buttons.has(id): buttons[id].reparent(_title, false)
		_grid.queue_free()
		_grid = null


func _fit_roll(id: String, low: bool) -> void:
	var inner: BoxContainer = _inner[id]
	inner.add_theme_constant_override("separation", 7 if low else 9 if id == "custom" else 16)
	if low and not _rolls.has(id):
		var made := Kit.roll()
		var around := inner.get_parent()
		var at := inner.get_index()
		around.remove_child(inner)
		made.add_child(inner)
		around.add_child(made)
		around.move_child(made, at)
		_rolls[id] = made
	elif not low and _rolls.has(id):
		var gone: ScrollContainer = _rolls[id]
		var around := gone.get_parent()
		var at := gone.get_index()
		gone.remove_child(inner)
		around.add_child(inner)
		around.move_child(inner, at)
		gone.queue_free()
		_rolls.erase(id)
	if not low: return
	# What is above and below it: the head of the page, and the button that begins the game.
	var rest: float = Kit.hand.least() + 2.0 + 8.0 + 24.0 + (Kit.hand.least() + 11.0 if id == "custom" else 0.0)
	var wants := inner.get_combined_minimum_size()
	_rolls[id].custom_minimum_size = Vector2(wants.x + 10.0, minf(wants.y, Kit.hand.safe().size.y - rest))


# What only fingers need: saving and loading, and how their buttons are.
func _build_touch() -> void:
	if buttons.has("save"): return
	for id in ["save", "load"]:
		var button := _named(id, "key." + id, func(): asked.emit(id), 20, Vector2(320, 48))
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		(_grid if _grid else _title).add_child(button)
		if not _grid: _title.move_child(button, buttons.practice.get_index())
	for id in TOUCH:
		var how: Array = TOUCH[id]
		if how.size() > 2:
			var made := _slider(how[2], how[3], _touch_now(id) * 100.0, func(now): _touch_changed(id, now / 100.0))
			sliders["touch_" + id] = made[0]
			_inner.settings.add_child(_setting_row("touch_" + id, "", made[1], how[1]))
			continue
		var button := Kit.button(16, Vector2(58, 46))
		buttons["touch_" + id] = button
		button.toggle_mode = true
		button.set_pressed_no_signal(_touch_now(id))
		var tick := Kit.sign("check", 22)
		var middle := CenterContainer.new()
		button.add_child(Kit.full(middle))
		middle.add_child(tick)
		tick.modulate.a = 1.0 if button.button_pressed else 0.15
		button.toggled.connect(func(now: bool):
			tick.modulate.a = 1.0 if now else 0.15
			_touch_changed(id, now))
		_inner.settings.add_child(_setting_row("touch_" + id, "", button, how[1]))
	if arranges:
		# The words of this page are the engine's: see docs/TOUCH_WORDS_WANTED.md.
		var button := Kit.button(18, Vector2(58, 46))
		buttons.arrange = button
		button.pressed.connect(func(): asked.emit("arrange"))
		_inner.settings.add_child(_setting_row("touch_arrange", "", button, "hand"))
		Kit.into(button, Kit.icon("next", 18))
	_redraw()


func _touch_now(id: String): return settings.get("touch", {}).get(id, {"large": 1.0, "clear": 0.5}.get(id, false))


func _touch_changed(id: String, value: Variant) -> void:
	var touch: Dictionary = settings.get("touch", {}).duplicate()
	touch[id] = value
	_changed("touch", touch)


static func _round_knob() -> Texture2D:
	var image := Image.new()
	image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='28' height='28'><circle cx='14' cy='14' r='12.500' fill='#fffaf2' stroke='#0b1220' stroke-width='2'/></svg>")
	return ImageTexture.create_from_image(image)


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
		if id.begins_with("touch_"): _names[id].text = _engine_word(TOUCH.get(id.trim_prefix("touch_"), ["ui.set.touch_arrange"])[0])
	for tier in QUALITY: buttons["quality_" + tier].set_pressed_no_signal(tier == settings.quality)
	for id: String in sliders: sliders[id].get_meta("says").text = "%d%%" % roundi((_touch_now(id.trim_prefix("touch_")) if id.begins_with("touch_") else settings[id]) * 100.0)


# The story's word, and until it has one the engine's, which is English: a slider without any name would be worse.
func _engine_word(key: String) -> String:
	var words: String = loc.t(key)
	return words if words != key else Words.WORDS.get(key, "")
