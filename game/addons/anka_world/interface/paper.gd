extends "screen.gd"
## Something to read that one holds up: a letter, a photograph, a ticket, a document. Pages, a closer look, and the same words in plain type.
##
##   paper.put_away.connect(func(id): story.read(id))
##   paper.hold({"id": "letter.ines", "title": "letter.ines.title", "pages": [
##       {"picture": scan, "text": "letter.ines.1"},                                       a picture, and what stands on it
##       {"heading": "ticket.head", "rows": [["ticket.from", "ticket.quay"]], "text": "ticket.text", "sign": "ticket.sign", "face": handwriting}]})   typed here, on paper
##
## Whoever cannot read the picture takes the text instead, or beside it where there is room. `text` may be left out of a photograph that says nothing. `ground` and `ink` on a page colour its paper.
## Page Up, Page Down and the shoulders of a gamepad turn pages, + and − and its triggers zoom, and so do the wheel and two fingers.

signal put_away(id: String)
## A page has been looked at for the first time since it was held up. 0 is the first.
signal turned(page: int)

const MOST := 4.0

var page := 0
var _now := {}
var _zoom := 1.0
var _plain := false
var _seen := {}
var _done := Callable()
var _sheet: Control
var _whole := Vector2.ZERO
var _fingers := {}
var _pulled := {}
# What the tools take from the width where they stand at the side.
var _beside := 0.0


func _init() -> void:
	super()
	guard = 0.3


func hold(what: Dictionary, done := Callable()) -> void:
	_now = what.duplicate()
	_done = done
	page = 0
	_zoom = 1.0
	_plain = false
	_seen = {}
	first = "close"
	raise()
	_look()


## For presenting.gd.
func present(entry: Dictionary, done: Callable) -> void: hold({"id": entry.get("id", "")}.merged(entry.get("data", {}), true), done)


func turn(by: int) -> void:
	var to := clampi(page + by, 0, _pages().size() - 1)
	if to == page: return
	page = to
	_zoom = 1.0
	_renew()
	_look()


## 1 shows the whole page, 4 is the nearest.
func zoom(to: float) -> void:
	to = clampf(to, 1.0, MOST)
	if _plain or not _sheet or is_equal_approx(to, _zoom): return
	# What is in the middle stays there.
	var half := _reader.size * 0.5
	var middle := (Vector2(_reader.scroll_horizontal, _reader.scroll_vertical) + half) / _sheet.custom_minimum_size.max(half * 2.0)
	_zoom = to
	_enlarge()
	await get_tree().process_frame
	if not is_instance_valid(_reader): return
	var at := middle * _sheet.custom_minimum_size.max(half * 2.0) - half
	_reader.scroll_horizontal = roundi(at.x)
	_reader.scroll_vertical = roundi(at.y)


func zoomed() -> float: return _zoom


func plain(on: bool) -> void:
	if not _words_of(_page()): return
	_plain = on
	_zoom = 1.0
	_renew()


func shut() -> void:
	if not is_open(): return
	super()
	var done := _done
	_done = Callable()
	put_away.emit(str(_now.get("id", "")))
	if done.is_valid(): done.call()


func _pages() -> Array: return _now.get("pages", [{}])
func _page() -> Dictionary: return _pages()[page]


func _look() -> void:
	if _seen.has(page): return
	_seen[page] = true
	turned.emit(page)


func _back() -> void:
	# Out of a near look first.
	if _zoom > 1.0: zoom(1.0)
	elif _age >= guard: shut()


func _words_of(of: Dictionary) -> String:
	var vars: Dictionary = _now.get("vars", {})
	var out := PackedStringArray()
	if of.get("heading"): out.append(say(of.heading, vars))
	for row in of.get("rows", []): out.append(say(row[0], vars) + ": " + say(row[1], vars))
	for key in ["text", "sign"]: if of.get(key): out.append(say(of[key], vars))
	return "\n\n".join(out)


func _build() -> void:
	shade(Color(Look.shade, maxf(Look.shade.a, 0.82)))
	var vars: Dictionary = _now.get("vars", {})
	var of := _page()
	var around := frame(16.0 if low() else 28.0)
	# The tools stand below, and at the right of a phone, where there is no height to give away.
	var all := Look.stack(u(14), low())
	around.add_child(all)
	var has_words := _words_of(of) != ""
	var picture: Texture2D = of.get("picture")
	var room := safe(16.0 if low() else 28.0).size
	var side := has_words and picture and not low() and room.x / unit() > 1100.0 * Look.text_scale
	var tools := _tools(has_words and not side)
	all.add_child(tools)
	_beside = tools.get_combined_minimum_size().x + u(14) if low() else 0.0
	var desk := Look.stack(u(10))
	desk.size_flags_horizontal = SIZE_EXPAND_FILL
	desk.size_flags_vertical = SIZE_EXPAND_FILL
	all.add_child(desk)
	all.move_child(desk, 0)
	# On the dark behind everything, whatever the colours of the game are.
	var light := Look.legible(Color(1, 1, 1, 1), Color.BLACK)
	if _now.get("title"):
		var title := Look.label(say(_now.title, vars), "Heading")
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_color", light)
		if low(): title.add_theme_font_size_override("font_size", Look.points(18, unit()))
		desk.add_child(title)
	var halves := Look.stack(u(20), true)
	halves.size_flags_vertical = SIZE_EXPAND_FILL
	desk.add_child(halves)
	_sheet = null
	if _plain and has_words: halves.add_child(_typed(of))
	else:
		halves.add_child(_shown(of, picture))
		if side:
			var beside := _typed(of)
			beside.size_flags_stretch_ratio = 0.62
			halves.add_child(beside)
			_reader = halves.get_child(0).get_child(0)
	_only_reader = true
	appear(desk)


# The words alone, in the type of everything else.
func _typed(of: Dictionary) -> Control:
	var plate := Look.panel("Sheet")
	plate.size_flags_horizontal = SIZE_EXPAND_FILL
	plate.size_flags_vertical = SIZE_SHRINK_CENTER
	plate.mouse_filter = MOUSE_FILTER_STOP
	var words := Look.label(_words_of(of))
	words.add_theme_constant_override("line_spacing", roundi(u(7)))
	var long := roll(words)
	long.set_meta("id", "words %d" % page)
	plate.add_child(long)
	_reader = long
	# Lines that are too long are hard to find back from.
	if _plain:
		plate.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_CENTER
		plate.custom_minimum_size.x = minf(u(760) * Look.text_scale, safe(16.0).size.x - _beside)
	fit(plate, [long], safe(28.0).size.y - u(0 if low() else 130))
	return plate


func _shown(of: Dictionary, picture: Texture2D) -> Control:
	var holder := MarginContainer.new()
	holder.size_flags_horizontal = SIZE_EXPAND_FILL
	holder.size_flags_vertical = SIZE_EXPAND_FILL
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	_reader = ScrollContainer.new()
	_reader.set_meta("id", "sheet %d" % page)
	_reader.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if picture else ScrollContainer.SCROLL_MODE_DISABLED
	holder.add_child(_reader)
	var middle := CenterContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.size_flags_vertical = SIZE_EXPAND_FILL
	middle.mouse_filter = MOUSE_FILTER_PASS
	_reader.add_child(middle)
	if picture:
		var image := TextureRect.new()
		image.texture = picture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		image.mouse_filter = MOUSE_FILTER_PASS
		image.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		image.accessibility_name = _words_of(of)
		_sheet = image
		_whole = picture.get_size()
		_reader.resized.connect(_enlarge)
	else:
		_sheet = _leaf(of)
		_whole = Vector2.ZERO
	middle.add_child(_sheet)
	_reader.gui_input.connect(_pull)
	return holder


# As large as it fits, times the zoom. Paper that is typed here gets larger letters instead, so that its lines break anew and stay on the screen.
func _enlarge() -> void:
	if not _sheet: return
	if _whole == Vector2.ZERO:
		_renew()
		return
	var by := minf(_reader.size.x / _whole.x, _reader.size.y / _whole.y)
	_sheet.custom_minimum_size = (_whole * by * _zoom).floor()


func _leaf(of: Dictionary) -> Control:
	var vars: Dictionary = _now.get("vars", {})
	var plate := Look.panel("Paper")
	var ground: Color = of.get("ground", Look.paper)
	var ink := Look.legible(of.get("ink", Look.paper_ink), ground)
	var box: StyleBoxFlat = Look.theme(unit()).get_stylebox("panel", "Paper").duplicate()
	box.bg_color = Color(ground, 1.0)
	plate.add_theme_stylebox_override("panel", box)
	plate.custom_minimum_size.x = minf(safe(16.0).size.x - (_beside if low() else u(20)), u(600) * sqrt(_zoom) * lerpf(1.0, Look.text_scale, 0.6))
	var rows := Look.stack(u(12) * sqrt(_zoom))
	plate.add_child(rows)
	var face: Font = of.get("face", Look.inter(480))
	var line := func(what, size_: float, font: Font, colour := ink) -> Label:
		var made := Look.label(say(what, vars))
		made.add_theme_font_override("font", font)
		made.add_theme_font_size_override("font_size", roundi(Look.points(size_, unit()) * _zoom))
		made.add_theme_color_override("font_color", colour)
		made.add_theme_constant_override("line_spacing", roundi(u(6) * _zoom))
		return made
	if of.get("heading"): rows.add_child(line.call(of.heading, 24, Look.TITLE))
	if of.get("rows"):
		var faint := Look.legible(Color(ground, 1.0).lerp(ink, 0.55), ground)
		for row in of.rows:
			var rule := ColorRect.new()
			rule.color = Color(ink, 0.25)
			rule.custom_minimum_size.y = maxf(1.0, u(1))
			rule.mouse_filter = MOUSE_FILTER_IGNORE
			rows.add_child(rule)
			var both := Look.stack(u(14), true)
			var name_: Label = line.call(row[0], 15, Look.inter(500), faint)
			name_.size_flags_stretch_ratio = 0.5
			both.add_child(name_)
			both.add_child(line.call(row[1], 18, Look.inter(650)))
			rows.add_child(both)
	if of.get("text"): rows.add_child(line.call(of.text, 18, face))
	if of.get("sign"):
		var signed: Label = line.call(of.sign, 20, face)
		signed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rows.add_child(signed)
	return plate


func _tools(can_read: bool) -> Control:
	var upright := low()
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", Look.padded(Look.sheet(), u(Look.corner), u(8), u(8), Look.edge, maxf(1.0, u(1))))
	plate.size_flags_horizontal = SIZE_SHRINK_CENTER
	plate.size_flags_vertical = SIZE_SHRINK_CENTER
	var row: Container
	if not upright: row = Look.stack(u(8), true)
	else:
		row = GridContainer.new()
		# Two beside each other, where seven would not fit below each other.
		row.columns = 2
		row.add_theme_constant_override("h_separation", roundi(u(4)))
		row.add_theme_constant_override("v_separation", roundi(u(4)))
	plate.add_child(row)
	if _pages().size() > 1:
		var back := press_icon("before", "back", "ui.paper.before", turn.bind(-1))
		var on := press_icon("next", "next", "ui.paper.next", turn.bind(1))
		_grey(back, page == 0)
		_grey(on, page == _pages().size() - 1)
		row.add_child(back)
		if not upright:
			var count := Look.label(say("ui.paper.page", {"n": page + 1, "of": _pages().size()}), "Quiet", false)
			count.size_flags_vertical = SIZE_SHRINK_CENTER
			row.add_child(count)
		row.add_child(on)
	if not _plain:
		row.add_child(press_icon("further", "less", "ui.paper.further", func() -> void: zoom(_zoom / 1.5)))
		row.add_child(press_icon("closer", "more", "ui.paper.closer", func() -> void: zoom(_zoom * 1.5)))
	if can_read or _plain:
		var says := "ui.paper.as_paper" if _plain else "ui.paper.as_text"
		row.add_child(press_icon("text", "photo" if _plain else "text", says, func() -> void: plain(not _plain)) if upright else press("text", says, func() -> void: plain(not _plain), "", "photo" if _plain else "text"))
	row.add_child(press_icon("close", "close", "ui.paper.put_away", shut) if upright else press("close", "ui.paper.put_away", shut, "Primary"))
	return plate


# It keeps its place and the focus, so that nobody who turns to the last page is thrown out of the row.
func _grey(button: Button, on: bool) -> void:
	if on: button.modulate.a = 0.45


func _pull(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and not touch:
		scroll_by(-event.relative)
		_reader.accept_event()
	elif event is InputEventMouseButton and event.pressed and _whole != Vector2.ZERO and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom(_zoom * (1.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2))
		_reader.accept_event()


func _take(event: InputEvent) -> bool:
	if event is InputEventMagnifyGesture:
		zoom(_zoom * event.factor)
		return true
	if event is InputEventScreenTouch:
		if event.pressed: _fingers[event.index] = event.position
		else: _fingers.erase(event.index)
		return false
	if event is InputEventScreenDrag and _fingers.has(event.index):
		if _fingers.size() != 2:
			_fingers[event.index] = event.position
			return false
		var was: float = _fingers.values()[0].distance_to(_fingers.values()[1])
		_fingers[event.index] = event.position
		if was > 1.0: zoom(_zoom * _fingers.values()[0].distance_to(_fingers.values()[1]) / was)
		return true
	if event is InputEventJoypadMotion:
		var was: float = _pulled.get(event.axis, 0.0)
		_pulled[event.axis] = event.axis_value
		for pair in [[JOY_AXIS_TRIGGER_RIGHT, 1.5], [JOY_AXIS_TRIGGER_LEFT, 1.0 / 1.5]]:
			if event.axis == pair[0] and event.axis_value > 0.5 and was <= 0.5: zoom(_zoom * pair[1])
		# Near by, the left stick moves the page and not the focus. The cross still does that.
		return _zoom > 1.0 and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER: turn(-1)
			JOY_BUTTON_RIGHT_SHOULDER: turn(1)
			_: return false
		return true
	if not event is InputEventKey or not event.pressed: return false
	match Keys.code(event):
		KEY_PAGEUP: turn(-1)
		KEY_PAGEDOWN: turn(1)
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD: zoom(_zoom * 1.5)
		KEY_MINUS, KEY_KP_SUBTRACT: zoom(_zoom / 1.5)
		KEY_LEFT, KEY_RIGHT:
			if _zoom == 1.0: return false
			scroll_by(Vector2(u(56) * (1 if Keys.code(event) == KEY_RIGHT else -1), 0))
		_: return false
	return true


func _tick(dt: float) -> void:
	if _zoom == 1.0 or not keys.using_pad(): return
	var pan := Vector2(_pulled.get(JOY_AXIS_LEFT_X, 0.0), _pulled.get(JOY_AXIS_LEFT_Y, 0.0))
	if pan.length() > 0.25: scroll_by(pan * u(900) * dt)
