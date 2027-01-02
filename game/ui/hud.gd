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
const Actions := preload("res://place/actions.gd")
const STYLES := {"boxing": Color("ff6b57"), "muay_thai": Color("b48cff"), "wing_chun": Color("35d6bb")}
const SLOTS := ["hands", "bat", "stick", "brick"]
const FLOW := 8
const EDGE := 20
## The makers of the map stand in one small line under everything at the bottom.
const FOOT := 30
const SPOKEN_WIDTH := 570.0
## How wide the mission stands on a low screen.
const MISSION := 236.0
## The line of the map's makers under what is said, where fingers play.
const CREDIT := 17.0
## The keys as the story writes them at the beginning of a prompt, and what a finger does in place of each.
const CAPS := {"E": "use", "F": "ride", "J": "artifacts", "Enter": "again", "Esc": "skip"}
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
# Where every corner stands without fingers.
var _stood := {}
var _beside := false
# The pills of both upper corners in rows that break, for a low screen.
var _strip := HFlowContainer.new()
var _pills := []
var _wide := SPOKEN_WIDTH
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
	for id in _corners: _stood[id] = _place_of(_corners[id])
	# Clock, money and stars of the one corner, conduct of the other.
	_pills = _corners.state.get_children().slice(0, 3) + [_corners.mission.get_child(1)]
	_strip.alignment = FlowContainer.ALIGNMENT_END
	_strip.add_theme_constant_override("h_separation", 6)
	_strip.add_theme_constant_override("v_separation", 6)
	Kit.hand.changed.connect(_fit)


func setup(for_loc, cap_of := Callable()) -> void:
	loc = for_loc
	caps = cap_of
	_names = Kit.names()
	loc.changed.connect(func(_lang): _redraw())
	_fit()
	_redraw()


# --- what the host says

## What the picture needs: "film" shows only who speaks, "walk" leaves out the fighting corner, "fight" the mission, "ask" both, for a question stands in the
## middle, and whoever speaks waits with the rest of it. Everything without a mode.
func mode(id: String) -> void:
	if id == _mode: return
	_mode = id
	_corners.state.visible = id != "film" and not (Kit.hand.low and id in ["fight", "ask"])
	_corners.mission.visible = id not in ["film", "fight", "ask"]
	_corners.fight.visible = id not in ["film", "walk", "ask"]
	_corners.middle.visible = id != "ask"
	heat_text.visible = id != "ask" and not Kit.hand.low
	# A film has no plates: white words with a dark edge, on the black under the picture.
	_corners.middle.offset_bottom = -3.0 if id == "film" else -float(FOOT)
	if id == "film": spoken.add_theme_stylebox_override("panel", Kit.plate(Color(0, 0, 0, 0)))
	else: spoken.add_theme_stylebox_override("panel", Kit.plate(Color(Kit.PLATE, 0.94)))
	for label in [spoken_name, spoken_text]:
		label.add_theme_constant_override("outline_size", 7 if id == "film" else 0)
		label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.9))
	if Kit.hand.on: _fit()


## In a fight the keys stand on the right, and the middle belongs to the fighters.
func aside(on: bool) -> void:
	_beside = on
	# The thumb's buttons are there.
	on = on and not Kit.hand.on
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
			for plate in part.get_children() if part in [prompt_box, _strip] else [part]:
				if plate.is_visible_in_tree() and plate.size.x > 0.0: out.append(plate.get_global_rect())
	return out


## What can be pressed by its plate: [[Rect2, "use"]], for the fingers.
func tappable() -> Array:
	if not visible or not prompt_box.is_visible_in_tree(): return []
	var out := []
	for plate in prompt_box.get_children(): if plate.has_meta("does"): out.append([plate.get_global_rect(), plate.get_meta("does")])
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


# --- under fingers

static func _place_of(at: Control) -> Dictionary:
	return {"anchors": [at.anchor_left, at.anchor_top, at.anchor_right, at.anchor_bottom], "offsets": [at.offset_left, at.offset_top, at.offset_right, at.offset_bottom], "down": at.grow_vertical}


static func _stand(at: Control, how: Dictionary) -> void:
	for i in 4:
		at.set_anchor(i, how.anchors[i], false, false)
		at.set_offset(i, how.offsets[i])
	at.grow_vertical = how.down


# The thumbs have the lower corners and the buttons the upper right one. What is said and what can be done stands between the thumbs, how a fight stands at the top, and nothing under a notch.
func _fit() -> void:
	var hand := Kit.hand
	for id in _corners: _stand(_corners[id], _stood[id])
	var low: bool = hand.low
	_corners.state.visible = _mode != "film" and not (low and _mode in ["fight", "ask"])
	for one in [[counter, 76.0, 60.0], [dodge, 92.0, 72.0]]: one[0].custom_minimum_size = Vector2.ONE * (one[2] if low else one[1])
	for label in [mission_title, mission_step]:
		label.custom_minimum_size.x = mission_wide() if low else 330.0
		label.add_theme_font_size_override("font_size", 14 if low and label == mission_title else 15 if low or label == mission_title else 18)
	spoken_text.add_theme_font_size_override("font_size", _letters())
	_in_rows(low)
	flow_bar.custom_minimum_size.x = 190.0 if low else 286.0
	slots[0].get_parent().visible = not low
	tongues.en.get_parent().get_parent().visible = not hand.on
	_wide = SPOKEN_WIDTH
	if hand.on:
		var safe: Rect2 = hand.safe()
		var right: float = safe.end.x - hand.room.x
		var beside: bool = _mode == "fight"
		_put(_corners.state, [1, 0], Vector2(right - (hand.top.x if beside else 0.0), safe.position.y + (0.0 if beside or hand.top.y == 0.0 else hand.top.y + 8.0)))
		_put(_corners.mission, [0, 0], safe.position)
		_put(_corners.fight, [0, 0], safe.position)
		_corners.fight.grow_vertical = Control.GROW_DIRECTION_END
		_strip.custom_minimum_size.x = safe.size.x - (mission_wide() + 50.0 if not beside else hand.top.x + 230.0)
		var thumbs: Vector2 = hand.thumbs if _mode != "film" else Vector2.ZERO
		var from := safe.position.x + thumbs.x
		var to := safe.end.x - thumbs.y
		_put(_corners.middle, [0.5, 1], Vector2((from + to) * 0.5 - hand.room.x * 0.5, -maxf(hand.cut.w, 2.0) - (2.0 if _mode == "film" else CREDIT)))
		_wide = minf(SPOKEN_WIDTH, to - from - 48.0)
	aside(_beside)
	_redraw()


# A low screen has the pills beside each other under its buttons, for nothing is left under them.
func _in_rows(low: bool) -> void:
	if low == (_strip.get_parent() != null): return
	if low: _corners.state.add_child(_strip)
	for i in [2, 3, 1, 0] if low else [0, 1, 2, 3]:
		_pills[i].reparent(_strip if low else _corners.state if i < 3 else _corners.mission, false)
	if low: return
	for i in 3: _corners.state.move_child(_pills[i], i)
	_corners.state.remove_child(_strip)


func pills_end() -> float: return _corners.state.get_global_rect().end.y if _corners.state.visible else 0.0


func _exit_tree() -> void: if not _strip.get_parent(): _strip.queue_free()


## How wide the words of the mission are on a low screen. An old small phone has less.
static func mission_wide() -> float: return MISSION if Kit.hand.safe().size.x >= 700.0 else 196.0


func _letters() -> int: return 16 if Kit.hand.low else SPOKEN_SIZE


# What is said and offered goes before what is to be done, where a low screen has no room for both: the name of the mission stays, and its step comes back.
func _makes_room() -> void:
	var step: bool = _step != null
	if Kit.hand.low and step and _corners.mission.visible and _corners.middle.visible:
		var left: float = _corners.middle.get_combined_minimum_size().x * 0.5
		var middle: Control = _corners.middle
		mission_step.visible = true
		var wants: Vector2 = objective.get_combined_minimum_size()
		var free: float = Kit.hand.safe().size.y - 16.0 - middle.get_combined_minimum_size().y
		step = wants.y <= free or middle.offset_left + Kit.hand.room.x * 0.5 - left > Kit.hand.safe().position.x + wants.x + 8.0
	if mission_step.visible != step:
		mission_step.visible = step
		objective.reset_size()


static func _put(at: Control, anchor: Array, by: Vector2) -> void:
	for i in 4:
		at.set_anchor(i, anchor[i % 2], false, false)
		at.set_offset(i, by[i % 2])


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
	var drawn := CenterContainer.new()
	drawn.name = "Sign"
	drawn.visible = false
	out.add_child(Kit.full(drawn))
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
	if Kit.hand.low: _makes_room()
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
	# An old small phone has no room for the conduct.
	conduct_text.get_parent().get_parent().visible = not (Kit.hand.low and Kit.hand.safe().size.x < 700.0)
	conduct_text.text = "%s  %d" % [loc.t("hud.conduct"), _conduct] if not Kit.hand.low else str(_conduct)
	heat_text.visible = _mode != "ask" and not Kit.hand.low
	stars[0].get_parent().get_parent().visible = _heat > 0 or not Kit.hand.low
	style_text.text = loc.t("hud.style." + _style)
	style_icon.queue_redraw()
	slot_text.text = loc.t("prop." + SLOTS[_slot - 1])
	for i in slots.size():
		var held := i == _slot - 1
		slots[i].add_theme_stylebox_override("panel", Kit.plate(Color("3d3520") if held else Color(1, 1, 1, 0.07), 8, Vector2(6, 4), Kit.GOLD if held else Color.TRANSPARENT, 2 if held else 0))
		slots[i].get_child(0).get_child(1).queue_redraw()
	for one in [[counter, "counter", "C"], [dodge, "dodge", "Space"]]:
		one[0].get_node("Cap").text = "" if Kit.hand.on else Kit.cap(caps, one[1], one[2])
		one[0].get_node("Sign").visible = Kit.hand.on
		if Kit.hand.on and not one[0].get_node("Sign").get_child_count(): one[0].get_node("Sign").add_child(Kit.sign(Actions.icon_of(one[1]), 34))
	_draw_prompts()
	_draw_spoken()


# "[E] Talk to Linh" becomes a key cap and what it does. A cap in the middle of a sentence stays where it is.
func _draw_prompts() -> void:
	if not loc: return
	Kit.empty(prompt_box)
	# While somebody speaks a low screen has room for two.
	for prompt in _prompts.slice(0, 2) if Kit.hand.low and not _lines.is_empty() else _prompts:
		var text := Kit.words(loc, prompt.key, prompt.get("vars", {}), caps)
		var plate := Kit.panel(Kit.plate(Kit.PLATE, 10, Vector2(10, 6)))
		plate.size_flags_horizontal = Control.SIZE_SHRINK_END if prompt_box.get_parent() == _corners.side else Control.SIZE_SHRINK_CENTER
		var row := Kit.box(true, 10)
		plate.add_child(row)
		var end := text.find("] ")
		var does: String = _does(prompt) if Kit.hand.on else ""
		if does:
			# The card has buttons for these.
			if does in ["again", "skip"]:
				plate.free()
				continue
			var bare := Kit.words(loc, prompt.key, prompt.get("vars", {}))
			text = bare.substr(bare.find("] ") + 2)
			var button := Kit.panel(Kit.plate(Kit.INK, 15, Vector2(5, 5)))
			var drawn := Kit.sign(Actions.icon_of(does), 22)
			drawn.modulate = Kit.NIGHT
			button.add_child(drawn)
			row.add_child(button)
			plate.set_meta("does", does)
			plate.custom_minimum_size.y = Kit.hand.least()
		elif text.begins_with("[") and end > 0:
			var cap := Kit.label(17, Kit.NIGHT)
			cap.text = text.substr(1, end - 1)
			var key := Kit.panel(Kit.plate(Kit.INK, 6, Vector2(9, 1)))
			key.add_child(cap)
			row.add_child(key)
			text = text.substr(end + 2)
		var says := Kit.label(16 if Kit.hand.low else 18)
		says.text = text
		# A long one goes on two lines between the thumbs.
		if Kit.hand.on and says.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > _wide - 30.0:
			says.add_theme_font_size_override("font_size", 16)
			says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			says.custom_minimum_size.x = minf(_wide - 30.0, says.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 2.0)
		row.add_child(says)
		prompt_box.add_child(plate)


# What a finger on this prompt does: the action that its key stands for, or nothing if it only tells something.
func _does(prompt: Dictionary) -> String:
	if prompt.has("id"): return prompt.id
	var bare := Kit.words(loc, prompt.key, prompt.get("vars", {}))
	return CAPS.get(bare.substr(1, bare.find("]") - 1), "") if bare.begins_with("[") else ""



func _draw_spoken() -> void:
	if not loc: return
	if Kit.hand.low and spoken.visible == _lines.is_empty(): _draw_prompts()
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
	var many := ceili(_broken(text, _wide).size() / 2.0)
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
			if _broken(head, _wide).size() > 2: break
			var off := absf(head.length() - share) / share
			if words[i][-1] in [".", "!", "?", "…"] or words[i] == "—": off -= 0.34
			elif words[i][-1] in [",", ":", ";"]: off -= 0.24
			if off < least:
				least = off
				best = head.length()
		if best < 0: break
		out.append(_even(rest.substr(0, best)))
		rest = rest.substr(best).strip_edges()
		many = maxi(many - 1, ceili(_broken(rest, _wide).size() / 2.0))
	out.append(_even(rest))
	return out


# Two lines of about the same length.
func _even(text: String) -> String:
	var lines := _broken(text, _wide)
	if lines.size() != 2: return "\n".join(lines)
	var wide := float(_wide)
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
		if lines[-1] and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters()).x > wide: lines.append(word)
		else: lines[-1] = longer
	return lines
