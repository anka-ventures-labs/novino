extends CanvasLayer
# What the driver or walker is told: how fast, which gear, where to, and the keys. Every key stands in place/actions.gd once: what it does, its hint and
# its line in the guide come from there. All of it is Atum World's interface/.

const Keys := preload("res://addons/anka_world/interface/keys.gd")
const Actions := preload("res://place/actions.gd")
const Legend := preload("res://addons/anka_world/interface/legend.gd")
const Marks := preload("res://place/marks.gd")
const Kit := preload("res://ui/kit.gd")
const Beside := preload("res://ui/hud.gd")
const Photo := preload("res://addons/anka_world/interface/photo.gd")
const Dial := preload("res://addons/anka_world/interface/dial.gd")
const Curtain := preload("res://addons/anka_world/interface/curtain.gd")
const Web := preload("res://web.gd")
const INK := Color("fffaf2")

## What keys, mouse and fingers do: place/actions.gd. The sandbox puts the whole of it here.
var keys: Keys = Actions.keys(false)
var game
## Neon's words in both languages. The sandbox puts its own here.
var loc := preload("loc.gd").new()
var speed := Label.new()
var unit := Label.new()
var trip := Label.new()
var credit := Label.new()
var hint := Legend.new()
var guide := Legend.new()
var marks := Marks.new()
var dial := Dial.new()
var photo := Photo.new()
var curtain := Curtain.new()
var gauge := PanelContainer.new()
## How fast it runs and what it draws, on a key.
var numbers := Label.new()
var _times := PackedFloat32Array()
var said := ""
var _left := 0.0
var _since := 1.0
var _laid := 0


func _init() -> void:
	for node in [curtain, photo, marks, gauge, trip, hint, guide, dial, credit, numbers]: add_child(node)
	photo.saved.connect(func(_path): tell("world.photo_saved"))
	photo.failed.connect(func(_path): tell("world.photo_failed"))
	guide.visible = false
	guide.text_size = 14
	guide.leading = 5.0
	guide.pad = Vector2(28, 22)
	guide.plate = Color(0.03, 0.06, 0.075, 0.93)
	guide.columns = PackedFloat32Array([240, 230, 230, 220])
	dial.visible = false
	var plate := StyleBoxFlat.new()
	plate.bg_color = hint.plate
	plate.set_corner_radius_all(12)
	for side in [SIDE_LEFT, SIDE_RIGHT]: plate.set_content_margin(side, 16)
	for side in [SIDE_TOP, SIDE_BOTTOM]: plate.set_content_margin(side, 8)
	gauge.add_theme_stylebox_override("panel", plate)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	gauge.add_child(row)
	speed.add_theme_font_size_override("font_size", 34)
	speed.custom_minimum_size.x = 62
	speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	unit.add_theme_font_size_override("font_size", 14)
	unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trip.add_theme_font_size_override("font_size", 15)
	trip.add_theme_stylebox_override("normal", plate)
	credit.add_theme_font_size_override("font_size", 12)
	credit.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	credit.add_theme_constant_override("outline_size", 4)
	numbers.visible = false
	numbers.add_theme_font_size_override("font_size", 14)
	numbers.add_theme_stylebox_override("normal", plate)
	for label in [speed, unit, trip, credit, numbers]:
		label.add_theme_color_override("font_color", INK)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(speed)
	row.add_child(unit)


func setup(for_game) -> void:
	game = for_game
	guide.visible = false
	dial.setup(game.clock)
	dial.rain_changed.connect(func(amount): game.rain = amount)
	credit.text = thanks()
	speak()


## Everything that a key does, in the language of now.
func speak() -> void:
	for row in keys.rows:
		row.says = Actions.says(loc, row)
		if row.has("touch"): row.short = Actions.short_word(loc, row)
		if not row.has("under"): row.under = row.group.to_lower()
		row.group = loc.t("group." + row.under)
	for id in dial.words:
		var word: String = loc.t("world.hold_time" if id == "hold" else "world." + id)
		for label in dial.find_children("*", "", true, false):
			if (label is Label or label is Button) and label.text == dial.words[id]: label.text = word
		dial.words[id] = word
	# Laying out rows also shows them.
	var open := guide.visible
	guide.show_rows(keys.guide())
	guide.visible = open
	if game: credit.text = thanks()
	_since = 1.0


# The licences ask for this wherever the town and the cars are shown: the map's makers always, the cars' beside the guide.
func thanks() -> String:
	var out: String = game.town.credit()
	var notice: String = loc.t("legal.parody")
	var show_notice: bool = notice != "legal.parody" and (guide.visible or not Kit.hand.on)
	if not guide.visible:
		return (out + "   ·   " + notice) if show_notice and out else (notice if show_notice else out)
	var lines := PackedStringArray()
	if show_notice: lines.append(notice)
	for from in ([game.parts.life.fleet.credits()] if game.parts.has("life") else []) + ([game.ride.car.sheet.get("credit", "")] if game.ride else []):
		for line in from.split("\n", false):
			if line not in lines: lines.append(line)
	return "   ·   ".join(lines + PackedStringArray([out.replace("\n", "   ·   ")]))


func tell(key: String, vars := {}) -> void: say(loc.t(key, vars))


func say(words: String, seconds := 3.5) -> void:
	said = words
	_left = seconds
	_since = 1.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not game or game.capturing: return
	if guide.visible and event.is_action_pressed("ui_cancel"):
		press("guide")
		get_viewport().set_input_as_handled()
		return
	press(keys.pressed(event, game.state()))


# A finger comes as an action and not as a key, but the same lock holds for both.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventAction and is_processing_unhandled_key_input(): _unhandled_key_input(event)


func press(id: String) -> void:
	_since = 1.0
	match id:
		"": return
		"photo": photo.take([self])
		"numbers": numbers.visible = not numbers.visible
		"hide": visible = not visible
		"guide":
			guide.visible = not guide.visible
			credit.text = thanks()
		"dial":
			dial.visible = not dial.visible
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if dial.visible else Input.MOUSE_MODE_CAPTURED
		_: game.act(id)


func show_now(dt: float) -> void:
	_left = maxf(0.0, _left - dt)
	if numbers.visible: _count(dt)
	# Ten times a second is as often as anybody reads. Laying out text anew costs a millisecond.
	_since += dt
	if _since < 0.1: return
	_since = 0.0
	var ride = game.ride
	var driving: bool = game.state() == "car"
	gauge.visible = driving
	if driving:
		speed.text = str(roundi(absf(ride.driver.speed()) * 3.6))
		unit.text = Web.safe_text("km/h\n%s   %s" % [ride.gear(), {-1: "◀  ", 1: "  ▶", 2: "◀  ▶"}.get(ride.blink(), "")])
	var itself: bool = driving and ride.driver.driving_itself()
	trip.text = "%s   ·   %s" % [game.clock.words(), loc.t("car.itself" if itself else "car.driving" if driving else "car.on_foot")]
	if game.parts.has("driving"):
		var car = game.parts.driving
		var street: String = loc.parody(car.street(dt))
		if street: trip.text += "   ·   " + street
		if driving:
			var metres: float = car.left_to_go()
			trip.text += "\n%s   ·   %s" % [car.called(car.destination), "%.1f km" % (metres / 1000.0) if metres >= 950 else "%d m" % (roundi(metres / 10.0) * 10)]
	var rows := []
	if _left > 0.0: rows.append([["", said, 1.0]])
	# Fingers see what there is to press.
	if not keys.using_touch(): rows.append_array(keys.hint(game.state(), [keys.cap("enter"), loc.t("key.enter")] if ride and ride.near(game.walker.body) else []))
	dial.show_now(game.rain)
	var room := get_viewport().get_visible_rect().size
	# Laid out anew only when something is said that was not there before.
	var now := [rows, guide.visible, dial.visible, trip.text, speed.text.length(), unit.text, driving, numbers.visible, numbers.text, credit.text, room, Kit.hand.on, Kit.hand.thumbs, Kit.hand.top, Kit.hand.cut].hash()
	if now == _laid: return
	_laid = now
	hint.show_rows([] if guide.visible else rows)
	trip.reset_size()
	gauge.reset_size()
	# Beside the key list stand the licences of everything on wheels: a small block of its own under the list, which moves up for it.
	var open := guide.visible
	credit.add_theme_font_size_override("font_size", 9 if open else 12)
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if open else TextServer.AUTOWRAP_OFF
	credit.custom_minimum_size.x = guide.size.x if open else 0.0
	credit.reset_size()
	trip.position = Vector2(16, 16)
	gauge.position = Vector2(room.x - gauge.size.x - 16, 16)
	dial.position = Vector2(room.x - dial.size.x - 16, 100)
	hint.position = Vector2((room.x - hint.size.x) * 0.5, room.y - hint.size.y - 28)
	guide.position = (room - guide.size) * 0.5
	credit.position = room - credit.size - Vector2(8, 6)
	if open:
		guide.position.y = maxf(12.0, (room.y - guide.size.y - credit.size.y - 12.0) * 0.5)
		credit.position = guide.position + Vector2(0, guide.size.y + 12.0)
	numbers.position = Vector2(16, 24 + trip.size.y)
	_under_fingers(room)


# The lower corners belong to the thumbs: how fast stands at the top beside the buttons, what is told under it, and the map's makers between the thumbs at the very bottom.
func _under_fingers(room: Vector2) -> void:
	var hand = Kit.hand
	speed.add_theme_font_size_override("font_size", 24 if hand.low else 34)
	unit.add_theme_font_size_override("font_size", 11 if hand.low else 14)
	speed.custom_minimum_size.x = 46 if hand.low else 62
	if not hand.on: return
	gauge.reset_size()
	var safe: Rect2 = hand.safe()
	gauge.position = Vector2(safe.end.x - hand.top.x - gauge.size.x - 8.0, safe.position.y)
	# What is told stands where nothing else does: between the mission and the buttons if that is wide enough.
	var from: float = safe.position.x + Beside.mission_wide() + 36.0
	var to: float = gauge.position.x if gauge.visible else safe.end.x - hand.top.x
	if not hand.low: hint.position.y = room.y * 0.2
	elif to - from >= hint.size.x + 8.0: hint.position = Vector2((from + to - hint.size.x) * 0.5, safe.position.y)
	else: hint.position.y = safe.position.y + hand.top.y + 50.0
	if guide.visible: return
	credit.add_theme_font_size_override("font_size", 9)
	credit.reset_size()
	credit.position = Vector2((safe.position.x + hand.thumbs.x + safe.end.x - hand.thumbs.y - credit.size.x) * 0.5, room.y - maxf(hand.cut.w, 2.0) - credit.size.y)


# Over the last second or so, for one frame says little.
func _count(dt: float) -> void:
	_times.append(dt * 1000.0)
	var sum := 0.0
	for t in _times: sum += t
	if sum < 1000.0: return
	var sorted := _times.duplicate()
	sorted.sort()
	numbers.text = "%d pictures a second   ·   slowest %d ms\n%s" % [roundi(_times.size() * 1000.0 / sum), roundi(sorted[-1]), cost(get_viewport())]
	numbers.reset_size()
	_times.clear()


## What the last frame drew.
static func cost(view: Viewport) -> String:
	var id := view.get_viewport_rid()
	var got := func(sort: int, what: int) -> int: return RenderingServer.viewport_get_render_info(id, sort, what)
	return "%.1f + %.1f million triangles   ·   %d + %d draws   ·   %.1f GB on the card" % [got.call(0, 1) / 1e6, got.call(1, 1) / 1e6, got.call(0, 2), got.call(1, 2), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e9]
