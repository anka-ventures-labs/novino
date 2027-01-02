extends "screen.gd"
## A question in a talk and two to four answers, by keys 1 to 4, arrows and Enter, mouse, finger or gamepad.
##
##   choice.chosen.connect(func(id, by): story.answered(id))
##   choice.ask({"over": "Inès", "ask": "ferry.ask", "seconds": 12.0, "otherwise": "wait", "options": [
##       {"id": "pay", "text": "ferry.pay", "note": "ferry.pay.note", "shut": "" if purse >= 4 else "ferry.pay.poor"},
##       {"id": "wait", "text": "ferry.wait"}]})
##
## `shut` is why an answer cannot be given: it stays readable, and nobody can press it. With `seconds` the answer `otherwise` is given when they are over,
## and `strict` is for a limit that no setting may lengthen.
## `leave` is the id that Escape gives, one of the options. Without it a question waits for an answer. `middle` puts it into the middle of the screen, as menu.gd does before something is lost.

## What was chosen, and how: "player", "time" or "left". It is closed by then.
signal chosen(id: String, by: String)
## Somebody pressed an answer that is shut.
signal refused(id: String)

## How much more time a player gets who asked for it. 0 takes the limit away. settings.gd sets it.
static var patience := 1.0
var _now := {}
var _left := INF
var _all := INF
var _bar: ProgressBar
var _clock: Label


func _init() -> void:
	super()
	guard = 0.3


## False if it cannot be asked as it is, and a warning says why.
func ask(question: Dictionary) -> bool:
	var why := fault(question)
	if why:
		push_warning("Cannot ask this: " + why)
		return false
	_now = question.duplicate(true)
	var more := 1.0 if question.get("strict", false) else patience
	_left = float(question.seconds) * more if question.get("seconds", 0.0) > 0.0 and more > 0.0 else INF
	_all = _left
	var open: Array = question.options.filter(func(o): return not _shut(o))
	first = str(question.get("first", open[0].id))
	if is_open():
		# The next question begins anew, also for the key that is still down.
		_age = 0.0
		_at = ""
	raise()
	return true


## A question over another screen, in the middle, that goes when it is answered: `does` gets the id.
static func over(screen: Control, question: Dictionary, does: Callable) -> Control:
	var made := new()
	screen.get_parent().add_child(made)
	screen.get_parent().move_child(made, screen.get_index() + 1)
	made.loc = screen.loc
	made.keys = screen.keys
	made.holds = screen.holds
	made.chosen.connect(func(id: String, _by: String) -> void:
		made.queue_free()
		does.call(id))
	made.ask(question.merged({"middle": true}))
	return made


## What is wrong with a question, or "". For a check that reads a whole story.
static func fault(question: Dictionary) -> String:
	var options: Array = question.get("options", [])
	if options.size() < 2 or options.size() > 4: return "%d answers, and it takes 2 to 4" % options.size()
	var open := []
	var ids := {}
	for option in options:
		if not option.has("id") or not option.has("text"): return "an answer without an id or a text"
		ids[option.id] = true
		if not _shut(option): open.append(option.id)
	if ids.size() < options.size(): return "two answers have the same id"
	if open.is_empty(): return "every answer is shut"
	if question.get("seconds", 0.0) > 0.0 and not question.get("otherwise") in open: return "a time limit needs `otherwise`, an answer that is open"
	for key in ["leave", "first"]: if question.has(key) and not question[key] in open: return "`%s` is no open answer" % key
	return ""


## As if the player had chosen it. False if it is shut or not there.
func answer(id: String, by := "player") -> bool:
	if not is_open(): return false
	for option in _now.options:
		if option.id != id: continue
		if _shut(option):
			refused.emit(id)
			return false
		shut()
		chosen.emit(id, by)
		return true
	return false


## Seconds that are left, INF without a limit.
func left() -> float: return _left


static func _shut(option: Dictionary) -> bool: return option.get("shut") != null and option.shut is not bool and str(option.shut) != "" or option.get("shut") is bool and option.shut


func _back() -> void: if _now.has("leave") and _age >= guard: answer(_now.leave, "left")


func _tick(dt: float) -> void:
	if not is_finite(_left): return
	# A window that nobody looks at does not count.
	if not _now.get("strict", false) and get_viewport() is Window and not get_viewport().has_focus() and DisplayServer.get_name() != "headless": return
	_left -= dt
	if _left <= 0.0: answer(_now.otherwise, "time")
	else: _show_time()


func _show_time() -> void:
	if not _bar: return
	_bar.value = _left
	_clock.text = say("ui.choice.time", {"n": ceili(_left)})


func _take(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo: return false
	var n := Keys.code(event) - KEY_1
	if n < 0 or n >= _now.options.size(): n = Keys.code(event) - KEY_KP_1
	if n < 0 or n >= _now.options.size(): return false
	if _age >= guard: answer(_now.options[n].id)
	return true


func _build() -> void:
	var middle: bool = _now.get("middle", false)
	shade(Look.shade if middle else Color(Look.shade, Look.shade.a * 0.5))
	var vars: Dictionary = _now.get("vars", {})
	var around := frame()
	var plate := Look.panel("Sheet")
	plate.mouse_filter = MOUSE_FILTER_STOP
	var room := safe(16.0 if low() else 36.0).size
	# On a phone that lies on its side the question stands beside the answers, for there is no height to put it above them.
	var beside := low() and not middle
	plate.custom_minimum_size.x = minf(room.x, u(1040.0 if beside else 620.0 if middle else 800.0) * lerpf(1.0, Look.text_scale, 0.6))
	plate.size_flags_horizontal = SIZE_SHRINK_CENTER
	plate.size_flags_vertical = SIZE_SHRINK_CENTER if middle else SIZE_SHRINK_END
	around.add_child(plate)
	var all := Look.stack(u(14))
	plate.add_child(all)
	_bar = null
	if is_finite(_left):
		var top := Look.stack(u(14), true)
		_bar = ProgressBar.new()
		_bar.show_percentage = false
		_bar.max_value = _all
		_bar.step = 0.0
		_bar.size_flags_horizontal = SIZE_EXPAND_FILL
		_bar.size_flags_vertical = SIZE_SHRINK_CENTER
		_bar.custom_minimum_size.y = u(5)
		_bar.add_theme_stylebox_override("background", Look.padded(Color(Look.ink, 0.16), u(3), 0, 0))
		_bar.add_theme_stylebox_override("fill", Look.padded(Look.legible(Look.accent, Look.sheet(), 3.0), u(3), 0, 0))
		_clock = Look.label("", "Quiet", false)
		_clock.custom_minimum_size.x = u(44)
		_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(_bar)
		top.add_child(_clock)
		all.add_child(top)
		_show_time()
	var halves := Look.stack(u(24 if beside else 16), beside)
	all.add_child(halves)
	var asked := Look.stack(u(4))
	if _now.get("over"): asked.add_child(Look.label(say(_now.over, vars).to_upper(), "Kicker"))
	var question := Look.label(say(_now.get("ask", ""), vars), "Heading")
	question.add_theme_font_size_override("font_size", Look.points(21 if low() else 24, unit()))
	question.add_theme_font_override("font", Look.inter(600))
	asked.add_child(question)
	if _now.get("note"): asked.add_child(Look.label(say(_now.note, vars), "Quiet"))
	var list := Look.stack(u(8))
	var number := 0
	for option in _now.options:
		number += 1
		list.add_child(_row(option, number, vars))
	var answers := roll(list)
	answers.set_meta("id", "answers")
	halves.add_child(roll(asked))
	halves.add_child(answers)
	_reader = halves.get_child(0)
	answers.size_flags_stretch_ratio = 1.45
	if beside: fit(plate, [_reader, answers], room.y)
	else:
		# The question keeps what it needs up to two fifths of the screen, and the answers get the rest.
		var high := func() -> void: if is_instance_valid(asked): asked.get_parent().custom_minimum_size.y = minf(asked.get_combined_minimum_size().y, room.y * 0.4)
		asked.minimum_size_changed.connect(high)
		asked.resized.connect(high)
		high.call()
		fit(plate, [answers], room.y)
	appear(plate)


func _row(option: Dictionary, number: int, vars: Dictionary) -> Button:
	var its := vars.merged(option.get("vars", {}), true)
	var barred := _shut(option)
	var more := [] if not option.get("note") else [say(option.note, its)]
	if barred: more = [say("ui.not_now" if option.shut is bool else option.shut, its)]
	elif is_finite(_left) and _now.otherwise == option.id: more.append(say("ui.choice.otherwise"))
	return entry(option.id, say(option.text, its), " · ".join(more), barred, answer.bind(option.id), "Option", null, "" if barred or touch or keys.using_pad() else str(number))
