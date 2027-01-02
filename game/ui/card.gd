extends CanvasLayer
## Mission complete, act complete, busted. One card at a time: a second waits for the first. A card leaves by itself or by dismiss(), and `closed` tells the
## host that the next thing in its queue may begin.

signal closed(kind: String)

const Kit := preload("res://ui/kit.gd")
const Picture := preload("res://ui/picture.gd")
const BUSTED := ["bql", "school"]

var loc
var dim := ColorRect.new()
var plate := Kit.panel(Kit.plate())
var kicker := Kit.label(20, Kit.GOLD, 620)
var title := Kit.label(36, Kit.INK, 620)
var note := Kit.label(18, Kit.MUTE, 620)
var rewards := HFlowContainer.new()
var _bar := Kit.picture(Vector2(120, 5), func(size): return [["rect", Rect2(Vector2.ZERO, size), _accent]])
var _accent := Kit.GOLD
var _cards := []
var _left := 0.0
var _missions := {}
var _artifacts := {}
var _tween: Tween
# What a finger can choose on the card, where a key would: [[pair or key, Callable]].
var _choices := Kit.box(true, 12)


func _init() -> void:
	layer = 30
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	dim.color = Color(0.02, 0.03, 0.06, 0.55)
	add_child(Kit.full(dim))
	var middle := CenterContainer.new()
	add_child(Kit.full(middle))
	middle.add_child(plate)
	var rows := Kit.box(false, 10)
	plate.add_child(rows)
	rewards.alignment = FlowContainer.ALIGNMENT_CENTER
	rewards.add_theme_constant_override("h_separation", 10)
	rewards.add_theme_constant_override("v_separation", 8)
	_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	for part in [kicker, _bar, title, note, rewards, _choices]:
		if part is Label: part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(part)


func setup(for_loc) -> void:
	loc = for_loc
	_missions = Kit.by_id(Kit.story("missions").missions)
	_artifacts = Kit.by_id(Kit.story("artifacts"))
	loc.changed.connect(func(_lang): _redraw())
	Kit.hand.changed.connect(_redraw)


## `gained` has the shape of a mission's `rewards`: vnd, and unlock words of which `begin` and `artifact` can be shown.
func show_mission_complete(mission: Dictionary, gained: Dictionary, seconds := 6.0) -> void:
	var chips := []
	if gained.get("vnd", 0): chips.append({"icon": "coin", "what": "hud.vnd", "vars": {"amount": int(gained.vnd)}, "plus": true})
	for word in gained.get("unlock", []):
		var parts: PackedStringArray = word.split(" ")
		var from: Dictionary = {"begin": _missions, "artifact": _artifacts}.get(parts[0], {})
		if parts.size() == 2 and from.has(parts[1]): chips.append({"icon": "flag" if parts[0] == "begin" else "paper", "what": from[parts[1]].title})
	_add({"kind": "mission", "accent": Kit.GOLD, "kicker": "hud.mission_complete", "title": mission.title, "note": mission.get("stinger"), "chips": chips, "seconds": seconds})


## `ending` is one of the ways in which the last act can end. It has a head and a text of its own.
func show_act_complete(act: Dictionary, seconds := 6.0, ending := {}) -> void:
	_add({"kind": "act", "accent": Kit.TEAL, "kicker": "hud.act_complete", "over": act.name, "title": ending.get("head", act.title), "note": ending.get("text", act.get("place")), "chips": [],
		"seconds": seconds})


## What the act that begins now is about.
func show_act(act: Dictionary, seconds := 9.0) -> void:
	_add({"kind": "act", "accent": Kit.TEAL, "kicker": act.name, "title": act.title, "note": act.line, "chips": [], "seconds": seconds})


## `kind` is bql or school. Only the guards take money, and the host has already kept the fine to what is in the pocket.
func show_busted(kind: String, fine_vnd := 0, seconds := 5.0) -> void:
	if kind not in BUSTED:
		push_error("Nobody busts for " + kind)
		return
	_add({"kind": "busted", "accent": Kit.RED, "title": "hud.busted." + kind, "vars": {"fine": fine_vnd}, "note": Kit.story("barks").bql_security.busted_office[BUSTED.find(kind)],
		"chips": [], "seconds": seconds})


## The end of a bout: where it was, how it went and one line under it. Pairs or keys.
func show_bout(won: bool, place: Variant, title_: Variant, note_: Variant, seconds := 5.0) -> void:
	_add({"kind": "won" if won else "lost", "accent": Kit.GOLD if won else Kit.RED, "kicker": place, "title": title_, "note": note_, "chips": [], "seconds": seconds})


## What can be chosen while this card stands. A keyboard has its own keys for it, and only fingers see buttons.
func offers(rows: Array) -> void:
	if _cards.is_empty(): return
	_cards[-1].offers = rows
	_redraw()


func showing() -> String:
	return _cards[0].kind if _cards else ""


func dismiss() -> void:
	if _cards.is_empty(): return
	var kind: String = _cards.pop_front().kind
	if _cards: _enter()
	else: visible = false
	closed.emit(kind)


func _add(card: Dictionary) -> void:
	_cards.append(card)
	if _cards.size() == 1: _enter()


func _enter() -> void:
	_left = _cards[0].seconds
	visible = true
	_redraw()
	if not is_inside_tree(): return
	if _tween: _tween.kill()
	plate.modulate.a = 0.0
	dim.modulate.a = 0.0
	_tween = create_tween().set_parallel()
	_tween.tween_property(plate, "modulate:a", 1.0, 0.25)
	_tween.tween_property(dim, "modulate:a", 1.0, 0.25)
	# Drawn from its middle: a stamp comes down, a prize comes up.
	_tween.tween_method(_scale, 1.35 if _cards[0].kind == "busted" else 0.88, 1.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _scale(by: float) -> void:
	plate.pivot_offset = plate.size * 0.5
	plate.scale = Vector2.ONE * by


func _process(dt: float) -> void:
	if _cards.is_empty(): return
	_left -= dt
	if _left <= 0.0: dismiss()


func _redraw() -> void:
	if _cards.is_empty(): return
	var card: Dictionary = _cards[0]
	_accent = card.accent
	_bar.queue_redraw()
	var low: bool = Kit.hand.low
	plate.add_theme_stylebox_override("panel", Kit.plate(Color(Kit.PLATE, 0.96), 16, Vector2(26, 16) if low else Vector2(34, 26), _accent, 3))
	for label in [kicker, title, note]: label.custom_minimum_size.x = minf(620.0, Kit.hand.safe().size.x - 60.0) if Kit.hand.on else 620.0
	title.add_theme_font_size_override("font_size", 28 if low else 36)
	_offer(card.get("offers", []) if Kit.hand.on else [])
	kicker.add_theme_color_override("font_color", _accent)
	kicker.visible = card.has("kicker")
	if kicker.visible: kicker.text = Kit.words(loc, card.kicker) + (" · " + Kit.words(loc, card.over) if card.has("over") else "")
	title.text = Kit.words(loc, card.title, card.get("vars", {}))
	note.visible = card.get("note") != null
	if note.visible: note.text = Kit.words(loc, card.note)
	Kit.empty(rewards)
	rewards.visible = not card.chips.is_empty()
	for chip in card.chips:
		var pill := Kit.panel(Kit.plate(Kit.LIFT, 10, Vector2(12, 6)))
		var row := Kit.box(true, 8)
		row.add_child(Kit.icon(chip.icon, 20, Kit.GOLD))
		var text := Kit.label(17)
		text.text = ("+" if chip.get("plus") else "") + Kit.words(loc, chip.what, chip.get("vars", {}))
		row.add_child(text)
		pill.add_child(row)
		rewards.add_child(pill)


func _offer(rows: Array) -> void:
	Kit.empty(_choices)
	_choices.visible = not rows.is_empty()
	for row in rows:
		var button := Kit.button(18, Vector2(190, Kit.hand.least() + 4.0))
		var words := Kit.words(loc, row[0])
		button.text = words.substr(words.find("] ") + 2) if words.begins_with("[") else words
		button.pressed.connect(row[1])
		_choices.add_child(button)
