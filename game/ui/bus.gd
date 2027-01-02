extends CanvasLayer
## The stops of the VeryBus: a list beside a small map of the town, for mouse and keys, a gamepad or fingers. The words are Neon's, in story/loc.
##
##   screen.setup(loc)
##   screen.draws(net, places, credit)      # once: streets for the map, and where every stop lies
##   screen.ask(here, rows, goal, chosen)   # rows [{"stop", "metres", "goal"}] in their order. `goal` is a place, or infinite. chosen gets the stop, or -1
##
## Choosing takes two steps with a pointer, one to look where a stop is and one to ride, and one with keys: whatever has the focus is shown on the map.

signal closed

const Kit := preload("res://ui/kit.gd")
const Picture := preload("res://ui/picture.gd")
const Town := preload("res://ui/bus_map.gd")
## Whoever still taps for the prompt must not choose with it: so many seconds nothing is chosen.
const SETTLES := 0.3

var loc
## Which stop is looked at.
var picked := -1
## The button of every stop in the list.
var buttons := {}
var hop: Button
var stay: Button
var map := Town.new()
var _dim := ColorRect.new()
var _middle := CenterContainer.new()
var _plate := Kit.panel(Kit.plate(Color(Kit.PLATE, 0.97), 18, Vector2(24, 20)))
var _rows := Kit.box(false, 12)
var _head := Kit.box(true, 14)
var _title := Kit.label(26)
var _here := Kit.label(16, Kit.MUTE)
var _sides := Kit.box(true, 20)
var _list := Kit.box(false, 6)
var _roll := Kit.roll()
var _side := Kit.box(false, 10)
var _name := Kit.label(23)
var _walk := Kit.label(16, Kit.MUTE)
var _near := Kit.label(15, Kit.GOLD)
var _foot := Kit.box(true, 10)
var _credit := Kit.label(11, Color(Kit.MUTE, 0.75))
var _names := {}
var _now := {}
var _since := 0.0
var _by_pointer := false
var _fresh := -1


func _init() -> void:
	layer = 28
	visible = false
	_dim.color = Color(Kit.NIGHT, 0.55)
	add_child(Kit.full(_dim))
	add_child(Kit.full(_middle))
	# What is under the list is not for the mouse.
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_middle.add_child(_plate)
	_plate.add_child(_rows)
	_rows.add_child(_head)
	var words := Kit.box(false, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for part in [_title, _here]:
		part.clip_text = true
		part.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(part)
	_head.add_child(Kit.icon("bus", 44.0, Kit.TEAL))
	_head.add_child(words)
	_rows.add_child(_sides)
	_roll.follow_focus = true
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll.add_child(_list)
	_sides.add_child(_roll)
	_sides.add_child(_side)
	var says := Kit.box(false, 0)
	says.size_flags_vertical = Control.SIZE_EXPAND_FILL
	says.alignment = BoxContainer.ALIGNMENT_CENTER
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for part in [_near, _name, _walk]: says.add_child(part)
	hop = Kit.button(20)
	stay = Kit.button(18)
	for look in [["normal", Kit.GOLD], ["hover", Kit.GOLD.lightened(0.25)], ["pressed", Kit.AMBER]]: hop.add_theme_stylebox_override(look[0], Kit.plate(look[1]))
	for kind in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: hop.add_theme_color_override(kind, Kit.NIGHT)
	hop.pressed.connect(func(): _choose(picked))
	stay.pressed.connect(func(): _choose(-1))
	for part in [stay, hop]:
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_foot.add_child(part)
	hop.size_flags_stretch_ratio = 1.5
	for part in [map, _credit, says, _foot]: _side.add_child(part)
	_credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func setup(for_loc) -> void:
	loc = for_loc
	Kit.hand.changed.connect(func(): if visible: _redraw())
	loc.changed.connect(func(_lang): if visible: _redraw())


func draws(net, places: Array, names: Array, credit: String) -> void:
	map.take(net, places)
	_names = {}
	for i in names.size(): _names[i] = names[i]
	_credit.text = credit.replace("\n", "  ·  ")


func ask(here: int, rows: Array, goal: Vector3, chosen: Callable) -> void:
	_now = {"here": here, "rows": rows, "goal": goal, "chosen": chosen}
	_since = 0.0
	_fresh = -1
	picked = rows[0].stop if rows else -1
	visible = true
	_roll.scroll_vertical = 0
	_redraw()


func close() -> void:
	visible = false
	_now = {}


func called(stop: int) -> String: return loc.t("stop." + _names[stop])


func _choose(stop: int) -> void:
	if not visible or _since < SETTLES: return
	var chosen: Callable = _now.chosen
	close()
	closed.emit()
	chosen.call(stop)


func _process(dt: float) -> void:
	if visible: _since += dt


func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventMouseButton or event is InputEventScreenTouch: _by_pointer = event.pressed
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion: _by_pointer = false
	var pad: bool = event is InputEventJoypadButton and event.pressed
	if event.is_action_pressed("ui_cancel") or pad and event.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		_choose(-1)
	elif pad and event.button_index == JOY_BUTTON_A:
		# The project binds the D-pad but has keyboard-only ui_accept.
		get_viewport().set_input_as_handled()
		var current := get_viewport().gui_get_focus_owner()
		if current is Button and is_ancestor_of(current): current.pressed.emit()


# --- its looks

func _redraw() -> void:
	var low: bool = Kit.hand.low
	var safe: Rect2 = Kit.hand.safe(8.0) if Kit.hand.on else Rect2(40, 36, 1200, 640)
	var pad := Vector2(14, 10) if low else Vector2(24, 20)
	_plate.add_theme_stylebox_override("panel", Kit.plate(Color(Kit.PLATE, 0.97), 18, pad, Color(Kit.TEAL, 0.55), 1))
	var inside := (safe.size - pad * 2.0 - Vector2(2, 2)).min(Vector2(1000, 600))
	_rows.add_theme_constant_override("separation", 8 if low else 14)
	_sides.add_theme_constant_override("separation", 14 if low else 22)
	_side.add_theme_constant_override("separation", 4 if low else 8)
	_title.add_theme_font_size_override("font_size", 19 if low else 26)
	_here.add_theme_font_size_override("font_size", 14 if low else 16)
	_name.add_theme_font_size_override("font_size", 19 if low else 23)
	_walk.add_theme_font_size_override("font_size", 14 if low else 16)
	_near.add_theme_font_size_override("font_size", 13 if low else 15)
	_credit.add_theme_font_size_override("font_size", 9 if low else 11)
	_credit.custom_minimum_size.x = 100.0
	var badge: Picture = _head.get_child(0)
	badge.custom_minimum_size = Vector2.ONE * (34.0 if low else 46.0)
	var head := 50.0 if low else 58.0
	_head.custom_minimum_size = Vector2(inside.x, head)
	var left := roundf(inside.x * (0.52 if low else 0.5))
	var right := inside.x - left - (14.0 if low else 22.0)
	var tall := inside.y - head - (8.0 if low else 14.0)
	_roll.custom_minimum_size = Vector2(left, tall)
	_side.custom_minimum_size = Vector2(right, tall)
	var least := maxf(46.0, Kit.hand.least() + 2.0) if Kit.hand.on else 48.0
	for part in [stay, hop]: part.custom_minimum_size = Vector2(0, least)
	hop.add_theme_font_size_override("font_size", 18 if low else 20)
	stay.add_theme_font_size_override("font_size", 16 if low else 18)
	# As high as the town is long, or as what is under it leaves.
	map.custom_minimum_size = Vector2(right, minf(right * Town.SHARE, tall - least - (100.0 if low else 120.0)))
	_title.text = loc.t("hud.bus.title")
	_here.text = loc.t("hud.bus.here", {"stop": called(_now.here)})
	hop.text = loc.t("hud.bus.ride")
	stay.text = loc.t("hud.bus.stay")
	_fill(left, least)
	_show(picked)
	# Only now: a box is never smaller than what was in it before.
	_middle.set_anchors_preset(Control.PRESET_TOP_LEFT if Kit.hand.on else Control.PRESET_FULL_RECT)
	if Kit.hand.on:
		_middle.position = safe.position
		_middle.size = safe.size
	else: _middle.set_offsets_preset(Control.PRESET_FULL_RECT)
	if is_inside_tree() and buttons.has(picked) and not Kit.hand.on: buttons[picked].grab_focus()


func _fill(wide: float, least: float) -> void:
	Kit.empty(_list)
	buttons.clear()
	for row in _now.rows:
		var button := Kit.button(18, Vector2(0, least + 20.0 if row.goal else least))
		button.toggle_mode = false
		button.clip_contents = true
		_list.add_child(button)
		buttons[row.stop] = button
		button.focus_entered.connect(_look.bind(row.stop))
		button.pressed.connect(_press.bind(row.stop))
		var line := Kit.box(true, 12)
		button.add_child(Kit.full(line))
		line.offset_left = 14
		line.offset_right = -14
		line.add_child(Kit.icon("flag", 22.0, Kit.GOLD) if row.goal else Kit.picture(Vector2(22, 22), func(z: Vector2) -> Array: return [["ring", z * 0.5, z.x * 0.2, Kit.TEAL, 3.0, 0.0, TAU]]))
		var words := Kit.box(false, 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(words)
		if row.goal:
			var kicker := Kit.label(14, Kit.GOLD)
			kicker.text = loc.t("hud.bus.goal")
			words.add_child(kicker)
		var name_ := Kit.label(17 if Kit.hand.low else 18)
		name_.text = called(row.stop)
		name_.clip_text = true
		name_.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(name_)
		var far := Kit.label(14, Kit.INK if row.goal else Kit.MUTE)
		far.text = _metres(row)
		far.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(far)
	_list.custom_minimum_size.x = wide - 12.0


func _metres(row: Dictionary) -> String: return loc.t("hud.bus.walk", {"metres": roundi(row.metres)})


func _look(stop: int) -> void:
	if _by_pointer and stop != picked: _fresh = stop
	_show(stop)


## With a pointer the first press looks and the second rides. With keys whatever has the focus was looked at already.
func _press(stop: int) -> void:
	var first := stop != picked or _fresh == stop
	_fresh = -1
	_show(stop)
	if not (first and _by_pointer or first and Kit.hand.on): _choose(stop)


func _show(stop: int) -> void:
	picked = stop
	hop.disabled = stop < 0
	for id in buttons:
		var on: bool = id == stop
		var goal: bool = _now.rows.any(func(row): return row.stop == id and row.goal)
		var fill := Color("26435a") if on else Color("3a3420") if goal else Kit.LIFT
		buttons[id].add_theme_stylebox_override("normal", Kit.plate(fill, 10, Vector2(14, 6), Kit.TEAL if on else Color(Kit.GOLD, 0.7) if goal else Color.TRANSPARENT, 2 if on else 1 if goal else 0))
		buttons[id].add_theme_stylebox_override("hover", Kit.plate(fill.lightened(0.1), 10, Vector2(14, 6), Kit.TEAL if on else Color(Kit.GOLD, 0.7) if goal else Color.TRANSPARENT, 2 if on else 1 if goal else 0))
	for row in _now.rows:
		if row.stop != stop: continue
		_name.text = called(stop)
		_walk.text = _metres(row)
		_near.text = loc.t("hud.bus.goal")
		_near.visible = row.goal
	map.show_trip(_now.here, stop, _now.goal)
