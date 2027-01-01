extends CanvasLayer
## What the player sees while playing. The host calls setup() once and then only says what changed. Every text is kept as its pair or key, so a new language
## redraws what stands there without touching a timer.
##
##   hud.setup(loc, keys.cap)
##   hud.set_mission(mission, "ride_school")
##   hud.show_prompt("hud.prompt.talk", {"who": "Linh"})
##   hud.say({"who": "linh", "en": …, "vi": …})

const Kit := preload("res://ui/kit.gd")
const Picture := preload("res://ui/picture.gd")
const STYLES := {"boxing": Color("ff6b57"), "muay_thai": Color("b48cff"), "wing_chun": Color("35d6bb")}
const SLOTS := ["hands", "bat", "stick", "brick"]
const FLOW := 8
const EDGE := 20
## The makers of the map stand in one small line under everything at the bottom.
const FOOT := 30
const SPOKEN_WIDTH := 570.0
const SPOKEN_SIZE := 18
const QUEUE := 3

var loc
var caps := Callable()
var root := Control.new()
var clock := Kit.label(20)
var wallet := Kit.label(18)
var heat_text := Kit.label(15)
var stars: Array[Picture] = []
var tongues := {}
var objective := Kit.panel(Kit.plate())
var mission_title := Kit.label(15, Kit.GOLD, 330)
var mission_step := Kit.label(18, Kit.INK, 330)
var conduct_text := Kit.label(15)
var style_icon: Picture
var style_text := Kit.label(18)
var slot_text := Kit.label(14, Kit.MUTE)
var flow_bar: Picture
var slots: Array[PanelContainer] = []
var counter: Picture
var dodge: Picture
var cues := Kit.box(true, 26)
var prompt_box := Kit.box(false, 6)
var spoken := Kit.panel(Kit.plate(Color(Kit.PLATE, 0.94)))
var spoken_name := Kit.label(14, Kit.GOLD)
var spoken_text := Kit.label(SPOKEN_SIZE)

var _corners := {}
var _mode := ""
var _hour := 7.0
var _day := 1
var _days := 10
var _vnd := 0
var _heat := 0
var _conduct := 100
var _style := "boxing"
var _flow := 0
var _slot := 1
var _mission := {}
var _step = null
var _prompts := []
var _lines := []
var _pages := PackedStringArray()
var _said := 0.0
var _glow := 0.0
var _names := {}


func _init() -> void:
	layer = 10
	add_child(Kit.full(root))
	_build_state()
	_build_mission()
	_build_fight()
	_build_middle()


func setup(for_loc, cap_of := Callable()) -> void:
	loc = for_loc
	caps = cap_of
	_names = Kit.names()
	loc.changed.connect(func(_lang): _redraw())
	_redraw()


# --- what the host says

## What the picture needs: "film" shows only who speaks, "walk" leaves out the fighting corner, "fight" the mission, "ask" both, for a question stands in the
## middle, and whoever speaks waits with the rest of it. Everything without a mode.
func mode(id: String) -> void:
	if id == _mode: return
	_mode = id
	_corners.state.visible = id != "film"
	_corners.mission.visible = id not in ["film", "fight", "ask"]
	_corners.fight.visible = id not in ["film", "walk", "ask"]
	_corners.middle.visible = id != "ask"
	heat_text.visible = id != "ask"
	# A film has no plates: white words with a dark edge, on the black under the picture.
	_corners.middle.offset_bottom = -3.0 if id == "film" else -float(FOOT)
	if id == "film": spoken.add_theme_stylebox_override("panel", Kit.plate(Color(0, 0, 0, 0)))
	else: spoken.add_theme_stylebox_override("panel", Kit.plate(Color(Kit.PLATE, 0.94)))
	for label in [spoken_name, spoken_text]:
		label.add_theme_constant_override("outline_size", 7 if id == "film" else 0)
		label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.9))


## In a fight the keys stand on the right, and the middle belongs to the fighters.
func aside(on: bool) -> void:
	var to: Control = _corners.side if on else _corners.middle
	if prompt_box.get_parent() == to: return
	prompt_box.reparent(to, false)
	if not on: to.move_child(prompt_box, 0)
	_draw_prompts()


## The parts that can be seen now, in pixels of the screen.
func taken() -> Array:
	if not visible: return []
	var out := []
	for id in _corners:
		if not _corners[id].visible: continue
		for part in _corners[id].get_children():
			for plate in part.get_children() if part == prompt_box else [part]:
				if plate.is_visible_in_tree() and plate.size.x > 0.0: out.append(plate.get_global_rect())
	return out


## The middle of the rings for counter and dodge. The host sets it beside whoever strikes, see place/arena.gd.
func cues_at(middle: Vector2) -> void:
	cues.reset_size()
	cues.global_position = (middle - cues.size * 0.5).round()


func set_clock(hour: float, day: int, days := 10) -> void:
	var same := _minutes(hour) == _minutes(_hour) and day == _day and days == _days
	_hour = hour
	_day = day
	_days = days
	if not same: _redraw()


func set_vnd(amount: int) -> void:
	if amount == _vnd: return
	_flash(wallet, Kit.TEAL if amount > _vnd else Kit.RED)
	_vnd = amount
	_redraw()


func set_heat(level: int) -> void:
	level = clampi(level, 0, 3)
	if level == _heat: return
	if level > _heat: _flash(heat_text, Kit.RED)
	_heat = level
	_redraw()


func set_conduct(score: int) -> void:
	if score == _conduct: return
	_flash(conduct_text, Kit.TEAL if score > _conduct else Kit.RED)
	_conduct = score
	_redraw()


## `mission` is an entry of missions.json, `step` the id or the number of one of its steps.
func set_mission(mission: Dictionary, step: Variant = 0) -> void:
	_mission = mission
	_step = null
	var steps: Array = mission.get("steps", [])
	for i in steps.size():
		if (step is int and step == i) or (not step is int and steps[i].id == str(step)): _step = steps[i]
	_redraw()


func set_step(step: Variant) -> void:
	set_mission(_mission, step)


func clear_mission() -> void:
	set_mission({})


func set_style(id: String) -> void:
	if not STYLES.has(id):
		push_error("No fighting style called " + id)
		return
	if id != _style: _flash(style_text, STYLES[id])
	_style = id
	_redraw()


## 0 to 8. Eight is a Finisher.
func set_flow(filled: int) -> void:
	_flow = clampi(filled, 0, FLOW)
	flow_bar.queue_redraw()


func flow_full() -> bool:
	return _flow == FLOW


## Whether the four things to hold show their numbers. Where 1 to 3 choose a style they would be wrong.
func number_slots(shown: bool) -> void:
	for slot in slots: slot.get_child(0).get_child(0).visible = shown


## 1 to 4, as on the keyboard.
func set_slot(number: int) -> void:
	_slot = clampi(number, 1, SLOTS.size())
	_redraw()


## Rings that empty in `seconds` of game time, so slow motion slows them too.
func show_counter(seconds := 0.7) -> void:
	_cue(counter, seconds)


func show_dodge(seconds := 0.7) -> void:
	_cue(dodge, seconds)


func hide_counter() -> void:
	counter.visible = false


func hide_dodge() -> void:
	dodge.visible = false


## `vars` may hold pairs, UI keys, names and numbers.
func show_prompt(key: String, vars := {}) -> void:
	show_prompts([{"key": key, "vars": vars}])


func show_prompts(rows: Array) -> void:
	if rows == _prompts: return
	_prompts = rows.duplicate(true)
	_draw_prompts()


func clear_prompts() -> void:
	show_prompts([])


## Somebody speaks now: a dialogue row {who, en, vi}. `name` replaces who it is said to be. Without `seconds` it stays as long as it takes to read.
func say(line: Dictionary, seconds := 0.0, vars := {}) -> void:
	_lines.clear()
	_said = 0.0
	bark(line, seconds, vars)


## The same when nobody else speaks. More than a few waiting are dropped: a shout that comes late is worth nothing.
func bark(line: Dictionary, seconds := 0.0, vars := {}) -> void:
	if _lines.size() >= QUEUE: return
	if seconds <= 0.0: seconds = maxf(2.5, maxi(line.en.length(), line.vi.length()) / 15.0)
	_lines.append({"line": line, "seconds": seconds, "vars": vars})
	_draw_spoken()


## What stands there now, for whoever moves a mouth to it: the line, the text as it is shown, for how many seconds this page of it stays and since when it is
## there. Empty when nothing is said.
func speaks() -> Dictionary:
	if _lines.is_empty() or _pages.is_empty(): return {}
	var now: Dictionary = _lines[0]
	var long: float = now.seconds / _pages.size()
	var page := mini(int(_said / long), _pages.size() - 1)
	return {"line": now, "page": page, "text": _pages[page], "seconds": long, "since": _said - page * long}


func hush() -> void:
	_lines.clear()
	_said = 0.0
	_draw_spoken()


func toggle_language() -> void:
	loc.set_language("vi" if loc.language == "en" else "en")


# --- how it is built

func _corner(preset: int, across: int, down: int, gap := 8) -> BoxContainer:
	var out := Kit.box(false, gap)
	root.add_child(out)
	out.grow_horizontal = across as Control.GrowDirection
	out.grow_vertical = down as Control.GrowDirection
	out.set_anchors_and_offsets_preset(preset as Control.LayoutPreset, Control.PRESET_MODE_MINSIZE, EDGE)
	if down == Control.GROW_DIRECTION_BEGIN:
		out.offset_top -= FOOT - EDGE
		out.offset_bottom -= FOOT - EDGE
	return out


func _pill(children: Array, to: Control, side := Control.SIZE_SHRINK_END) -> void:
	var out := Kit.panel(Kit.plate(Kit.PLATE, 10, Vector2(12, 5)))
	out.size_flags_horizontal = side
	var row := Kit.box(true, 8)
	for child in children: row.add_child(child)
	out.add_child(row)
	to.add_child(out)


func _build_state() -> void:
	var at := _corner(Control.PRESET_TOP_RIGHT, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END, 6)
	_corners.state = at
	_pill([Kit.icon("day", 18, Kit.MUTE), clock], at)
	_pill([Kit.icon("coin", 20, Kit.GOLD), wallet], at)
	var row := []
	for i in 3:
		var one := Kit.picture(Vector2(20, 20), func(size): return Picture.icon("star", size, _star(i)))
		stars.append(one)
		row.append(one)
	_pill(row + [heat_text], at)
	row = [Kit.icon("language", 16, Kit.MUTE)]
	for lang in ["en", "vi"]:
		tongues[lang] = Kit.label(13)
		tongues[lang].text = lang.to_upper()
		row.append(tongues[lang])
	_pill(row, at)


func _star(i: int) -> Color:
	return ([Kit.GOLD, Kit.AMBER, Kit.RED][_heat - 1] as Color) if i < _heat else Color(1, 1, 1, 0.22)


func _build_mission() -> void:
	var at := _corner(Control.PRESET_TOP_LEFT, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_END)
	_corners.mission = at
	var paper := Kit.plate()
	paper.border_color = Kit.GOLD
	paper.border_width_left = 4
	objective.add_theme_stylebox_override("panel", paper)
	var rows := Kit.box(false, 2)
	rows.add_child(mission_title)
	rows.add_child(mission_step)
	objective.add_child(rows)
	at.add_child(objective)
	_pill([Kit.icon("conduct", 18, Kit.TEAL), conduct_text], at, Control.SIZE_SHRINK_BEGIN)


func _build_fight() -> void:
	var at := _corner(Control.PRESET_BOTTOM_LEFT, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	_corners.fight = at
	var plate := Kit.panel(Kit.plate(Kit.PLATE, 12, Vector2(12, 11)))
	at.add_child(plate)
	var rows := Kit.box(false, 10)
	plate.add_child(rows)
	var top := Kit.box(true, 8)
	rows.add_child(top)
	style_icon = Kit.picture(Vector2(24, 24), func(size): return Picture.icon(_style, size, STYLES[_style]))
	style_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part in [style_icon, style_text, slot_text]: top.add_child(part)
	flow_bar = Kit.picture(Vector2(286, 13), func(size): return Picture.segments(size, FLOW, _flow, flow_bar.amount))
	rows.add_child(flow_bar)
	var strip := Kit.box(true, 6)
	rows.add_child(strip)
	for i in SLOTS.size():
		var slot := Kit.panel(Kit.plate())
		slot.custom_minimum_size = Vector2(67, 40)
		var row := Kit.box(true, 7)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var number := Kit.label(14, Kit.MUTE)
		number.text = str(i + 1)
		row.add_child(number)
		row.add_child(Kit.picture(Vector2(24, 24), func(size): return Picture.icon(SLOTS[i], size, Kit.GOLD if i == _slot - 1 else Kit.MUTE)))
		slot.add_child(row)
		strip.add_child(slot)
		slots.append(slot)


func _build_middle() -> void:
	var at := _corner(Control.PRESET_CENTER_BOTTOM, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN, 10)
	_corners.middle = at
	_corners.side = _corner(Control.PRESET_BOTTOM_RIGHT, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN)
	root.add_child(cues)
	cues.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cues.grow_vertical = Control.GROW_DIRECTION_BOTH
	cues.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	counter = _cue_picture(Vector2(76, 76), 24, func(size): return Picture.ring(size, counter.amount))
	dodge = _cue_picture(Vector2(92, 92), 15, func(size): return Picture.diamond(size, dodge.amount))
	cues.add_child(counter)
	cues.add_child(dodge)
	prompt_box.alignment = BoxContainer.ALIGNMENT_CENTER
	at.add_child(prompt_box)
	spoken.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rows := Kit.box(false, 1)
	for part in [spoken_name, spoken_text]:
		part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(part)
	spoken.add_child(rows)
	spoken.visible = false
	at.add_child(spoken)


func _cue_picture(size: Vector2, letters: int, shapes: Callable) -> Picture:
	var out := Kit.picture(size, shapes)
	var cap := Kit.label(letters)
	cap.name = "Cap"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	out.add_child(Kit.full(cap))
	out.visible = false
	return out


func _cue(cue: Picture, seconds: float) -> void:
	cue.set_meta("seconds", maxf(seconds, 0.05))
	cue.amount = 1.0
	cue.visible = true


func _flash(label: Label, color: Color) -> void:
	if not is_inside_tree(): return
	label.modulate = color
	create_tween().tween_property(label, "modulate", Color.WHITE, 0.6)


# --- what moves by itself

func _process(dt: float) -> void:
	for cue in [counter, dodge]:
		if not cue.visible: continue
		cue.amount = maxf(0.0, cue.amount - dt / cue.get_meta("seconds"))
		if cue.amount == 0.0: cue.visible = false
	if flow_full():
		_glow = fmod(_glow + dt, 1.0)
		flow_bar.amount = 0.5 + 0.5 * sin(_glow * TAU)
	if _lines.is_empty() or _mode == "ask": return
	_said += dt
	if _said >= _lines[0].seconds:
		_lines.pop_front()
		_said = 0.0
		_draw_spoken()
	else: _turn_page()


# --- the words

static func _minutes(hour: float) -> int:
	return posmod(floori(hour * 60.0 + 0.001), 1440)


func _redraw() -> void:
	if not loc: return
	var minutes := _minutes(_hour)
	@warning_ignore("integer_division")
	clock.text = "%d/%d   %02d:%02d" % [_day, _days, minutes / 60, minutes % 60]
	wallet.text = loc.t("hud.vnd", {"amount": loc.format_vnd(_vnd)})
	var scooters: bool = _heat == 2 and _mission.get("id") == "m5_banner_swap"
	heat_text.text = loc.t("speaker.bql_guard" if scooters else "hud.heat.%d" % _heat)
	for star in stars: star.queue_redraw()
	for lang in tongues: tongues[lang].add_theme_color_override("font_color", Kit.GOLD if lang == loc.language else Color(Kit.MUTE, 0.6))
	objective.visible = not _mission.is_empty()
	if objective.visible:
		mission_title.text = Kit.words(loc, _mission.title)
		mission_step.visible = _step != null
		if _step: mission_step.text = Kit.words(loc, _step.text, {}, caps)
	conduct_text.text = "%s  %d" % [loc.t("hud.conduct"), _conduct]
	style_text.text = loc.t("hud.style." + _style)
	style_icon.queue_redraw()
	slot_text.text = loc.t("prop." + SLOTS[_slot - 1])
	for i in slots.size():
		var held := i == _slot - 1
		slots[i].add_theme_stylebox_override("panel", Kit.plate(Color("3d3520") if held else Color(1, 1, 1, 0.07), 8, Vector2(6, 4), Kit.GOLD if held else Color.TRANSPARENT, 2 if held else 0))
		slots[i].get_child(0).get_child(1).queue_redraw()
	counter.get_node("Cap").text = Kit.cap(caps, "counter", "C")
	dodge.get_node("Cap").text = Kit.cap(caps, "dodge", "Space")
	_draw_prompts()
	_draw_spoken()


# "[E] Talk to Linh" becomes a key cap and what it does. A cap in the middle of a sentence stays where it is.
func _draw_prompts() -> void:
	if not loc: return
	Kit.empty(prompt_box)
	for prompt in _prompts:
		var text := Kit.words(loc, prompt.key, prompt.get("vars", {}), caps)
		var plate := Kit.panel(Kit.plate(Kit.PLATE, 10, Vector2(10, 6)))
		plate.size_flags_horizontal = Control.SIZE_SHRINK_END if prompt_box.get_parent() == _corners.side else Control.SIZE_SHRINK_CENTER
		var row := Kit.box(true, 10)
		plate.add_child(row)
		var end := text.find("] ")
		if text.begins_with("[") and end > 0:
			var cap := Kit.label(17, Kit.NIGHT)
			cap.text = text.substr(1, end - 1)
			var key := Kit.panel(Kit.plate(Kit.INK, 6, Vector2(9, 1)))
			key.add_child(cap)
			row.add_child(key)
			text = text.substr(end + 2)
		var does := Kit.label(18)
		does.text = text
		row.add_child(does)
		prompt_box.add_child(plate)


func _draw_spoken() -> void:
	if not loc: return
	spoken.visible = not _lines.is_empty()
	if _lines.is_empty(): return
	var now: Dictionary = _lines[0]
	_pages = pages_of(Kit.words(loc, now.line, now.vars, caps))
	_turn_page()
	var who_id: String = str(now.line.get("who", ""))
	var who: Variant = now.line.get("name", _names.get(who_id, ""))
	if (not who or str(who) == "") and who_id != "" and loc != null:
		var sp_key := "speaker." + who_id
		if loc.t(sp_key) != sp_key:
			who = sp_key
	spoken_name.text = Kit.words(loc, who) if who else ""
	spoken_name.visible = spoken_name.text != ""


func _turn_page() -> void:
	spoken_text.text = _pages[mini(int(_said / _lines[0].seconds * _pages.size()), _pages.size() - 1)]


## Two lines at a time. A longer line is shown in turns, each for its share of the time. It is parted where the sentence breathes, and into turns that are
## about as long as each other, so that no word is left alone.
func pages_of(text: String) -> PackedStringArray:
	var many := ceili(_broken(text, SPOKEN_WIDTH).size() / 2.0)
	var out := PackedStringArray()
	var rest := text.strip_edges()
	while many > 1:
		var words := rest.split(" ", false)
		var share := float(rest.length()) / many
		var best := -1
		var least := INF
		var head := ""
		for i in words.size() - 1:
			head = (head + " " + words[i]).strip_edges()
			if _broken(head, SPOKEN_WIDTH).size() > 2: break
			var off := absf(head.length() - share) / share
			if words[i][-1] in [".", "!", "?", "…"] or words[i] == "—": off -= 0.34
			elif words[i][-1] in [",", ":", ";"]: off -= 0.24
			if off < least:
				least = off
				best = head.length()
		if best < 0: break
		out.append(_even(rest.substr(0, best)))
		rest = rest.substr(best).strip_edges()
		many = maxi(many - 1, ceili(_broken(rest, SPOKEN_WIDTH).size() / 2.0))
	out.append(_even(rest))
	return out


# Two lines of about the same length.
func _even(text: String) -> String:
	var lines := _broken(text, SPOKEN_WIDTH)
	if lines.size() != 2: return "\n".join(lines)
	var wide := float(SPOKEN_WIDTH)
	while wide > 120.0:
		var closer := _broken(text, wide - 12.0)
		if closer.size() > 2: break
		lines = closer
		wide -= 12.0
	return "\n".join(lines)


func _broken(text: String, wide: float) -> PackedStringArray:
	var font := spoken_text.get_theme_font("font")
	var lines := PackedStringArray([""])
	for word in text.split(" ", false):
		var longer := (lines[-1] + " " + word).strip_edges()
		if lines[-1] and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, SPOKEN_SIZE).x > wide: lines.append(word)
		else: lines[-1] = longer
	return lines
