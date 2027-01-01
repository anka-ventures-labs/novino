extends "screen.gd"
## A mission, an act or a result: a line above, a title, a note, what came of it, and a colour. One at a time, in the order in which they were shown.
##
##   card.show_card({"kicker": "errand.done", "title": "errand.ice", "note": "errand.ice.note", "accent": Color("2f8f6b"), "rows": [["card.time", "4:10"], ["card.pay", "+12 €"]]})
##   card.show_card({"kicker": "errand.new", "title": "errand.ferry", "short": true})
##   Presenting.new(line, {"card": card.present})         # the queue of journey/line.gd, see presenting.gd
##
## Held, which is the rule, it stops the world and waits for the player. `short` is a strip at the top that takes neither the keys nor the time and goes by itself, after `seconds` or as long as
## it takes to read. A tap or `dismiss()` ends it earlier. `grand` fills the whole screen, for an act.

## This one has gone. `card` is what was shown.
signal dismissed(card: Dictionary)

var _waiting: Array = []
var _left := INF


func _init() -> void:
	super()
	guard = 0.3


func show_card(card: Dictionary) -> void: _add(card.duplicate(true), Callable())


## For presenting.gd: shows `data` of an entry, and calls `done` once when it has gone.
func present(entry: Dictionary, done: Callable) -> void: _add(entry.get("data", {}).duplicate(true), done)


## What is on the screen, or {}.
func showing() -> Dictionary: return _waiting[0].card if _waiting else {}


func dismiss() -> void:
	if _waiting.is_empty(): return
	var gone: Dictionary = _waiting.pop_front()
	# The next one may be of the other kind, so each of them opens and closes by itself.
	if gone.card.get("short", false):
		visible = false
		_clear()
		closed.emit()
	else: shut()
	dismissed.emit(gone.card)
	if gone.done.is_valid(): gone.done.call()
	if _waiting and not visible: _enter()


## Forgets all of them, without a word to anybody. For a game that loads another save.
func drop() -> void:
	_waiting.clear()
	shut()
	visible = false
	_clear()


func _add(card: Dictionary, done: Callable) -> void:
	_waiting.append({"card": card, "done": done})
	if _waiting.size() == 1: _enter()


func _enter() -> void:
	var card := showing()
	_age = 0.0
	if not card.get("short", false):
		mouse_filter = MOUSE_FILTER_STOP
		first = "go_on"
		raise()
		return
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = true
	_renew()
	_left = card.get("seconds", clampf(2.0 + text.length() * 0.056, 3.5, 12.0))


func _back() -> void: if _age >= guard: dismiss()


func _process(dt: float) -> void:
	super(dt)
	if is_open() or not visible or _waiting.is_empty(): return
	_age += dt
	if _stale: _renew()
	# Under a menu it would be read by nobody.
	if any_open() or get_tree().paused: return
	_left -= dt
	if _left <= 0.0: dismiss()


func _notification(what: int) -> void: if what == NOTIFICATION_RESIZED and visible: refresh()


func _build() -> void:
	var card := showing()
	if card.is_empty(): return
	var short: bool = card.get("short", false)
	var grand: bool = card.get("grand", false)
	var vars: Dictionary = card.get("vars", {})
	var ground := Color(Look.plate, 1.0)
	var colour: Color = card.get("accent", Look.accent)
	if not short: shade(Color(ground, 1.0) if grand else Look.shade)
	var plate := Look.panel("Sheet" if short else "Band")
	var around := frame(-1.0 if short else 0.0)
	var room := safe(-1.0 if short else 16.0).size
	around.add_child(plate)
	plate.size_flags_vertical = SIZE_SHRINK_BEGIN if short else SIZE_SHRINK_CENTER
	if short:
		plate.size_flags_horizontal = SIZE_SHRINK_CENTER
		plate.custom_minimum_size.x = minf(safe(16.0).size.x, u(520) * lerpf(1.0, Look.text_scale, 0.6))
		plate.mouse_filter = MOUSE_FILTER_STOP
		plate.gui_input.connect(func(event: InputEvent) -> void: if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: dismiss())
		var close: StyleBoxFlat = theme.get_stylebox("panel", "Sheet").duplicate()
		close.content_margin_top = u(14)
		close.content_margin_bottom = u(14)
		close.content_margin_left = u(20)
		plate.add_theme_stylebox_override("panel", close)
	elif grand: plate.add_theme_stylebox_override("panel", Look.padded(Color.TRANSPARENT, 0, 0, 0))
	var middle := Look.stack(u(16 if short else 24), true)
	middle.size_flags_horizontal = SIZE_FILL if short else SIZE_SHRINK_CENTER
	if not short and not low(): middle.custom_minimum_size.x = minf(safe(24.0).size.x, u(860) * lerpf(1.0, Look.text_scale, 0.5))
	var line := ColorRect.new()
	line.color = Look.legible(colour, ground, 3.0)
	line.custom_minimum_size.x = u(5)
	line.mouse_filter = MOUSE_FILTER_IGNORE
	middle.add_child(line)
	var rows := Look.stack(u(2 if short else 8))
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.add_child(rows)
	if card.get("kicker"):
		var over := Look.label(say(card.kicker, vars).to_upper(), "Kicker")
		over.add_theme_color_override("font_color", Look.legible(colour, ground))
		rows.add_child(over)
	var title := Look.label(say(card.get("title", ""), vars), "Title")
	title.add_theme_font_size_override("font_size", Look.points(24 if short else (40 if low() else 64) if grand else 26 if low() else 42, unit()))
	rows.add_child(title)
	if card.get("note"): rows.add_child(Look.label(say(card.note, vars), "Quiet" if short else ""))
	if card.get("rows"): rows.add_child(_results(card.rows, vars))
	if short: plate.add_child(middle)
	else:
		var go := press("go_on", card.get("go_on", "ui.card.go_on"), dismiss, "Primary")
		go.size_flags_horizontal = SIZE_SHRINK_BEGIN
		var foot := Look.stack(0)
		foot.add_theme_constant_override("separation", roundi(u(18)))
		foot.size_flags_horizontal = SIZE_SHRINK_CENTER
		# Beside the words on a phone, where a button below them would hide what came of it.
		var all := Look.stack(u(18), low())
		var long := roll(middle)
		if not low(): middle.size_flags_horizontal = SIZE_SHRINK_CENTER | SIZE_EXPAND
		all.add_child(long)
		if low(): foot.size_flags_vertical = SIZE_SHRINK_END
		else: foot.custom_minimum_size.x = middle.custom_minimum_size.x
		var indent := MarginContainer.new()
		indent.add_theme_constant_override("margin_left", roundi(u(4 if low() else 29)))
		indent.add_theme_constant_override("margin_right", roundi(u(4)))
		indent.add_theme_constant_override("margin_top", roundi(u(4)))
		indent.add_theme_constant_override("margin_bottom", roundi(u(4)))
		indent.add_child(go)
		foot.add_child(indent)
		all.add_child(foot)
		var edges := MarginContainer.new()
		for at in ["left", "right"]: edges.add_theme_constant_override("margin_" + at, roundi(u(20 if low() else 0)))
		edges.add_child(all)
		plate.add_child(edges)
		_reader = long
		_only_reader = true
		fit(plate, [long], room.y)
	appear(plate, 0.25)


func _results(results: Array, vars: Dictionary) -> Control:
	var out := HFlowContainer.new()
	out.mouse_filter = MOUSE_FILTER_IGNORE
	out.add_theme_constant_override("h_separation", roundi(u(36)))
	out.add_theme_constant_override("v_separation", roundi(u(8)))
	for row in results:
		var both := Look.stack(0)
		both.add_child(Look.label(say(row[0], vars), "Quiet", false))
		var value := Look.label(say(row[1], vars), "Strong", false)
		value.add_theme_font_size_override("font_size", Look.points(22, unit()))
		both.add_child(value)
		out.add_child(both)
	return out
