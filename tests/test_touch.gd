extends "res://tests/test_screen.gd"
## Novino under real touch events, sent the way a phone sends them, so that Godot makes its mouse out of the first finger as well: every action in every state once, two and three
## fingers together, fingers that are lost, a state that changes while something is held, prompts and things that are tapped, cutscenes, cards, menus and another language.
## tests/touch_faults.py puts faults into the game by hand, one after the other, and this has to find each of them.
##
##   sh tools/mac.sh test tests/test_touch.gd                     [-- --only every,lost]
##   sh tools/mac.sh draw OUT tests/test_touch.gd -- --only practice,screens,after   also checks mouse capture, saves no pictures
const Actions := preload("res://place/actions.gd")
const Screen := preload("res://addons/anka_world/interface/screen.gd")
const Touch := preload("res://addons/anka_world/interface/touch.gd")
const Kit := preload("res://ui/kit.gd")
const PARTS := ["desk", "table", "wakes", "every", "together", "lost", "changes", "language", "prompts", "fights", "practice", "aims", "films", "cards", "questions", "screens", "arranges", "stands", "after"]
const PHONE := Vector2i(844, 390)
## What the keys and mouse buttons of the desktop did before there were fingers, by state. Nobody may notice a difference.
const DESK := {
	"foot": {KEY_E: "use", KEY_F: "ride", KEY_R: "back_to_car", KEY_C: "view", KEY_ESCAPE: "menu", KEY_J: "artifacts", KEY_B: "arena", KEY_TAB: "hide", KEY_F5: "save", KEY_F9: "load", KEY_F8: "lang", KEY_SHIFT: "run", KEY_Y: "dial",
		KEY_N: "traffic", KEY_M: "mute", KEY_P: "photo", KEY_I: "numbers", KEY_F1: "guide", KEY_L: "later"},
	"car": {KEY_F: "leave", KEY_R: "rescue", KEY_C: "view", KEY_G: "self", KEY_T: "where", KEY_SPACE: "brake", KEY_X: "reverse", KEY_Q: "left", KEY_E: "right", KEY_Z: "hazard", KEY_B: "lamps", KEY_H: "horn", KEY_ESCAPE: "menu",
		KEY_J: "artifacts", KEY_F8: "lang", KEY_TAB: "hide"},
	"fight": {KEY_R: "heavy", KEY_C: "counter", KEY_SPACE: "dodge", KEY_F: "grab", KEY_E: "finish", KEY_SHIFT: "sprint", KEY_1: "boxing", KEY_2: "muay_thai", KEY_3: "wing_chun", KEY_Q: "style", KEY_4: "hold", KEY_F8: "lang",
		KEY_TAB: "settings", KEY_ESCAPE: "skip"},
	"over": {KEY_ENTER: "again", KEY_KP_ENTER: "again", KEY_ESCAPE: "skip", KEY_1: "boxing"},
	"scene": {KEY_ESCAPE: "skip", KEY_F8: "lang"},
	"choice": {KEY_1: "first", KEY_2: "second", KEY_3: "third", KEY_4: "fourth", KEY_5: "fifth", KEY_6: "sixth", KEY_ESCAPE: "no_answer"}}


## Hears every action that runs through the game, before the game does.
class Ear extends Node:
	var keys
	var heard := []
	func _input(event: InputEvent) -> void:
		if not event is InputEventAction or not str(event.action).begins_with("finger/"): return
		heard.append(("+" if event.pressed else "-") + str(event.action).trim_prefix("finger/") + ("!" if event.has_meta("lost") else ""))


## Writes down what the town was asked to do, and does it only if nobody wants it to stand still.
class Town_ extends Fixture:
	var did := []
	var deaf := false
	func act(id: String) -> void:
		did.append(id)
		if not deaf: super(id)


var ear := Ear.new()
var fingers
var touch
var keys
var done := 0


func check(ok: bool, why: String) -> void:
	done += 1
	if not ok: super(ok, where + ": " + why)


func run() -> void:
	game = Town_.new()
	if DisplayServer.get_name() != "headless":
		# The one-lane fixture has no lighting rig for the lobby. Only the window and the controls need to draw.
		node_added.connect(func(node):
			if node.get_script() == preload("res://place/lobby.gd"): node._headless = true
			if node.get_script() == preload("res://place/fingers.gd"): node.density = 1.0)
	root.add_child(game)
	host = game.sandbox
	drive = game.parts.driving
	ride = game.ride
	fingers = host.fingers
	touch = fingers.touch
	keys = game.hud.keys
	ui = host.loc._ui
	ear.keys = keys
	root.size = Vector2i(1280, 720)
	kept = {"size": root.content_scale_size, "aspect": root.content_scale_aspect}
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	host.scenes.skip()
	host.story.line.set_fact("sandbox.open")
	for one in [host, host.hud, host.street, host.activities]:
		one.set_process(false)
		one.set_physics_process(false)
	# Last in the tree hears first.
	root.add_child(ear)
	var args := OS.get_cmdline_user_args()
	var only: PackedStringArray = args[args.find("--only") + 1].split(",") if args.has("--only") else []
	for part in PARTS:
		if only and part not in only: continue
		var before := done
		await part_of(part)
		print("%s: %d checks" % [part, done - before])
	await settled()
	game.free()
	await process_frame
	OS.remove_logger(watch)
	failures = maxi(failures, watch.errors)
	print("TOUCH FAILED: %d" % failures if failures else "TOUCH OK: %d checks" % done)
	quit(int(failures > 0))


func part_of(part: String) -> void:
	where = part
	await settled()
	await call(part)


# --- hands

func finger(index: int, at: Vector2, down := true, canceled := false) -> void:
	var out := InputEventScreenTouch.new()
	out.index = index
	out.position = at * seen_scale()
	out.pressed = down
	out.canceled = canceled
	send(out)


func drag(index: int, at: Vector2) -> void:
	var out := InputEventScreenDrag.new()
	out.index = index
	out.position = at * seen_scale()
	send(out)


# A finger touches pixels of the glass, and everything else here counts units of the picture.
func seen_scale() -> Vector2: return Vector2(root.size) / root.get_visible_rect().size


func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func press_key(code: int, down := true) -> void:
	var out := key(code)
	out.keycode = code as Key
	out.pressed = down
	send(out)


func frames(many := 3) -> void:
	for i in many: await process_frame
	for i in 2000:
		if touch._ending.is_empty(): return
		await process_frame


func wait(seconds: float) -> void: await create_timer(seconds, true, false, true).timeout


func middle(id: String) -> Vector2:
	for b in touch.buttons: if b.id == id: return b.rect.get_center()
	check(false, "there is no button for %s when %s" % [id, touch.state])
	return Vector2(-99, -99)


func there(id: String) -> bool: return touch.buttons.any(func(b): return b.id == id)
func air() -> Vector2: return Vector2(Kit.hand.room.x * 0.62, Kit.hand.room.y * 0.42)


func tap(at: Vector2, index := 0) -> void:
	finger(index, at)
	await frames(2)
	finger(index, at, false)
	await frames(2)


# What the picture shows after a moment, with the hud laid out as the game does it.
func laid() -> void:
	for i in 3:
		game.hud._since = 1.0
		game.hud.show_now(DT)
		host.layout()
		await frames(1)


# No finger on the glass, no screen open, a phone that lies on its side, and the last device was a finger.
func settled(seated := false) -> void:
	for i in 6: finger(i, Vector2.ZERO, false)
	paused = false
	Screen.insets = null
	root.size = PHONE
	host.menu.close()
	host.artifact.close()
	host.card.dismiss()
	if host.scenes.playing(): host.scenes.skip()
	host.story.pending.clear()
	game.deaf = false
	on(seated)
	host._ui(false)
	host.loc.set_language("en")
	keys._set_device("touch")
	touch._waits = 0
	fingers.set_process(true)
	await laid()
	clean()


func clean() -> void:
	ear.heard.clear()
	game.did.clear()
	host.street._pressed.clear()


func held() -> Array:
	var out := []
	for row in keys.rows: for state in row["in"] if row["in"] else ["foot", "car", "fight"]: if keys.held(row.id, state) or keys.strength(row.id, state) > 0.0 or keys.way(row.id, state) != Vector2.ZERO: out.append(row.id)
	return out


func brawl() -> void:
	check(host.street.fight({"ground": [host.position().x, host.position().z, 9.0], "who": "varsity_jock", "waves": [3], "wind": 210.0}), "no fight")
	host.street.set_process(false)
	host.street.set_physics_process(false)
	await laid()
	clean()


# --- without fingers

func desk() -> void:
	keys._set_device("keyboard")
	await laid()
	check(root.content_scale_size == kept.size and root.content_scale_aspect == kept.aspect and Screen.density == 0.0, "the picture of a desk has another size: %s" % root.content_scale_size)
	check(touch.places().is_empty() and not touch._face.visible and not Kit.hand.on, "buttons on a desk")
	for state in DESK: for code in DESK[state]: check(keys.pressed(key(code), state) == DESK[state][code], "%s when %s is %s and was %s" % [OS.get_keycode_string(code), state, keys.pressed(key(code), state), DESK[state][code]])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	for state in ["foot", "fight"]: check(keys.pressed(click, state) == "strike", "the left button does not strike when " + state)
	for state in ["car", "scene", "choice", "card", "over"]: check(keys.pressed(click, state) == "", "the left button does something when " + state)
	check(keys.clashes().is_empty(), "two actions on a key: %s" % keys.clashes())
	# The list on F1 and the line at the bottom show what they always showed.
	for group in keys.guide(): for row in group.rows if group is Dictionary else []: check(not "strike" in str(row), "a row for fingers in the list of keys")
	check(keys.hint("foot")[0].size() == Actions.ROWS.filter(func(row): return row.get("hint") and "foot" in row.get("in", ["foot"])).size(), "the hint of the keys")
	# The same key does the same to the game.
	clean()
	game.deaf = true
	press_key(KEY_C)
	press_key(KEY_C, false)
	check(game.did == ["view"], "C does %s" % [game.did])


# --- the table

func table() -> void:
	check(touch.faults().is_empty(), "the table has faults: %s" % touch.faults())
	for row in keys.rows:
		for state in (row["in"] if row["in"] else ["foot", "car", "fight"]):
			for seat: String in Touch._seats(row, state): if Touch.MOST.has(seat): check(Touch.Look.icons.has(row.get("icon", "")), "%s has a button without a picture" % row.id)
	# No button is smaller than a fingertip, and none leaves what the notch leaves, on any of the screens.
	for size in [PHONE, Vector2i(932, 430), Vector2i(667, 375), Vector2i(568, 320), Vector2i(1180, 820)]:
		root.size = size
		Screen.insets = Vector4(59, 0, 59, 21) if size.x == 932 else Vector4.ZERO
		fingers._fit()
		fingers.set_process(false)
		for state in ["foot", "car", "fight", "scene"]:
			touch.show_state(state, {})
			await process_frame
			var free: Rect2 = Kit.hand.safe(0.0)
			for b in touch.buttons:
				check(b.rect.size.x >= 44.0 * Kit.hand.px - 0.1 and b.rect.size.y >= 44.0 * Kit.hand.px - 0.1, "%s is only %s at %s" % [b.id, b.rect.size, size])
				check(free.grow(0.5).encloses(b.rect), "%s leaves the picture at %s: %s of %s" % [b.id, size, b.rect, free])
				for other in touch.buttons: if other.id != b.id: check(not other.rect.grow(-1.0).intersects(b.rect) or middle(other.id).distance_to(middle(b.id)) >= (other.rect.size.y + b.rect.size.y) * 0.5, "%s lies on %s at %s" % [b.id, other.id, size])


func wakes() -> void:
	keys._set_device("keyboard")
	await laid()
	finger(2, Vector2(200, 300))
	check(keys.using_touch(), "a finger does not bring the buttons")
	finger(2, Vector2(200, 300), false)
	await laid()
	check(Kit.hand.on and root.content_scale_size == PHONE, "a unit is not a point: %s" % root.content_scale_size)
	check(there("use") and there("menu"), "no buttons after the first finger")
	# On a glass with two pixels for a point practice is drawn with both, and counts in points as everything does.
	fingers.density = 2.0
	root.size = PHONE * 2
	fingers._fit()
	await frames(2)
	check(Kit.hand.room == Vector2(PHONE), "points of a sharp glass: %s" % Kit.hand.room)
	check(host._stage.size == PHONE * 2 and host._stage.get_visible_rect().size == Vector2(PHONE), "practice is drawn with %s pixels and counts %s" % [host._stage.size, host._stage.get_visible_rect().size])
	check((host._practice.get_global_transform() * Vector2(host._stage.size)).is_equal_approx(Vector2(PHONE)), "practice does not fill the glass")
	fingers.density = 0.0
	root.size = PHONE
	fingers._fit()
	await frames(2)
	check(game.did.is_empty() and ear.heard.filter(func(one): return not one.contains("run")).is_empty(), "the first finger did something: %s" % [ear.heard])
	# Sharp glass: three pixels to a point.
	root.size = PHONE * 3
	fingers.density = 3.0
	fingers._fit()
	check(root.content_scale_size == PHONE and Kit.hand.low, "a sharp phone: %s" % root.content_scale_size)
	fingers.density = 0.0


# --- every action once

## What has a button in each state, by hand and not out of the table: a row that loses its place must be noticed.
const BUTTONS := {"foot": ["use", "ride", "strike", "menu", "artifacts", "view", "back_to_car"], "car": ["gas", "slow", "brake", "horn", "menu", "leave", "self", "view", "rescue"],
	"fight": ["strike", "counter", "dodge", "heavy", "grab", "finish", "style", "settings", "skip"]}


func every() -> void:
	# Everything has its button here, whether it makes sense now or not, and the town only writes down what it is told.
	for state in ["foot", "car", "fight"]:
		await settled(state == "car")
		if state == "fight": await brawl()
		await wait(0.02)
		fingers.set_process(false)
		game.deaf = true
		touch.show_state(state, {})
		await process_frame
		var are: Array = touch.buttons.map(func(b): return b.id)
		var should: Array = BUTTONS[state].duplicate()
		are.sort()
		should.sort()
		check(are == should, "buttons when %s are %s and not %s" % [state, are, should])
		for b in touch.buttons.duplicate():
			if state == "fight" and b.id in ["settings", "skip"]: continue
			clean()
			var at: Vector2 = b.rect.get_center()
			var waits: bool = touch._held_for.has(b.id)
			finger(0, at)
			await frames(2)
			if not waits:
				check(ear.heard == ["+" + b.id], "%s when %s: a finger began %s" % [b.id, state, ear.heard])
				check(keys.held(b.id, state), "%s when %s is not held" % [b.id, state])
			finger(0, at, false)
			await frames(3)
			check(ear.heard == ["+" + b.id, "-" + b.id], "%s when %s: heard %s" % [b.id, state, ear.heard])
			check(held().is_empty(), "%s when %s leaves %s held" % [b.id, state, held()])
			# And what it is for.
			if state == "fight":
				if b.id == "style": pass
				else: check(host.street._pressed.keys() == [b.id], "%s does %s in a fight" % [b.id, host.street._pressed.keys()])
			elif b.id == "strike": check(game.did in [[], ["strike"]], "a blow on foot told the town %s" % [game.did])
			elif b.id in ["gas", "slow", "brake"]: pass
			else: check(game.did == [b.id], "%s when %s did %s" % [b.id, state, game.did])
		# What is held down rather than tapped.
		for id in touch._held_for:
			clean()
			finger(0, middle(id))
			await wait(0.5)
			await frames(2)
			check(ear.heard == ["+" + touch._held_for[id]], "holding %s when %s: heard %s" % [id, state, ear.heard])
			finger(0, middle(id), false)
			await frames(3)
			check(not "+" + id in ear.heard, "holding %s also taps it" % id)
		# The stick, all round, and past its ring.
		var home: Vector2 = touch._home
		finger(0, home)
		for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			drag(0, home + way * 50.0 * touch._px)
			var goes: Vector2 = keys.way("move", state)
			check(goes.distance_to(Vector2(way.x, -way.y)) < 0.2, "the stick to %s goes %s when %s" % [way, goes, state])
		drag(0, home + Vector2.UP * 80.0 * touch._px)
		await frames(1)
		var runs: String = {"foot": "run", "fight": "sprint"}.get(state, "")
		if runs: check(keys.held(runs, state), "past the ring nobody runs when " + state)
		finger(0, home, false)
		await frames(3)
		check(held().is_empty(), "the stick leaves %s held when %s" % [held(), state])
		# The free picture turns the view.
		var who = host.street if state == "fight" else game
		var yaw: float = who.yaw
		finger(0, air())
		drag(0, air() + Vector2(-100, 0))
		finger(0, air() + Vector2(-100, 0), false)
		check(absf(wrapf(who.yaw - yaw, -PI, PI)) > 0.3, "a drag turned the view by %.2f when %s" % [who.yaw - yaw, state])
	host.street.stop()


# --- two and three fingers

func together() -> void:
	on(true)
	await laid()
	game.deaf = true
	var home: Vector2 = touch._home
	finger(0, home)
	drag(0, home + Vector2.RIGHT * 50.0 * touch._px)
	finger(1, middle("gas"))
	await frames(2)
	var wish: Vector2 = keys.drives(Vector2(keys.way("move", "car")))
	check(wish.x > 0.8 and is_equal_approx(wish.y, 1.0), "steering with gas goes %s" % wish)
	finger(2, middle("horn"))
	await frames(2)
	check("+horn" in ear.heard and keys.held("gas", "car"), "the horn with two fingers down")
	finger(2, middle("horn"), false)
	finger(1, middle("gas"), false)
	finger(1, middle("slow"))
	await frames(2)
	wish = keys.drives(keys.way("move", "car"))
	check(wish.x > 0.8 and is_equal_approx(wish.y, -1.0), "steering with the brake goes %s" % wish)
	finger(0, home, false)
	await frames(2)
	wish = keys.drives(keys.way("move", "car"))
	check(wish == Vector2(0, -1), "the brake alone goes %s" % wish)
	finger(1, middle("slow"), false)
	await frames(3)
	check(held().is_empty(), "three fingers leave %s" % [held()])
	# A thumb on a fight's button turns the view, and the other walks.
	game.deaf = false
	on(false)
	await brawl()
	clean()
	var yaw: float = host.street.yaw
	finger(0, home)
	drag(0, home + Vector2.UP * 50.0 * touch._px)
	finger(1, middle("counter"))
	drag(1, middle("counter") + Vector2(-60, 0))
	drag(1, middle("counter") + Vector2(-120, 0))
	await frames(2)
	check(absf(wrapf(host.street.yaw - yaw, -PI, PI)) > 0.3, "a thumb on a button does not turn the view")
	check(host.street._held("counter") and host.street._way().y > 0.8, "walking and guarding at once")
	finger(2, middle("strike"))
	await frames(2)
	check(host.street._pressed.has("strike") and host.street._pressed.has("counter"), "a blow with three fingers: %s" % host.street._pressed)
	for i in 3: finger(i, Vector2.ZERO, false)
	await frames(3)
	check(held().is_empty(), "a fight leaves %s" % [held()])
	host.street.stop()


# --- fingers that go away by themselves

func lost() -> void:
	on(true)
	await laid()
	game.deaf = true
	var ways := {
		"a canceled touch": func(): for i in 2: finger(i, Vector2.ZERO, false, true),
		"the window loses the focus": func(): root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT),
		"another window": func(): root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT),
		"the app goes to the background": func(): root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED),
		"a menu opens": func(): game.deaf = false; game.act("menu"),
		"the phone is turned": func(): root.size = Vector2i(390, 844),
		"a key is pressed": func(): press_key(KEY_W); press_key(KEY_W, false)}
	for why in ways:
		await settled(true)
		finger(0, touch._home)
		drag(0, touch._home + Vector2.RIGHT * 50.0)
		finger(1, middle("gas"))
		await frames(2)
		check("gas" in held() and "move" in held(), "nothing held before " + why)
		ways[why].call()
		await frames(4)
		check(held().is_empty(), "%s leaves %s held" % [why, held()])
		if why not in ["a menu opens", "the phone is turned"]: check("-gas!" in ear.heard, "%s: nobody hears that the gas was lost: %s" % [why, ear.heard])
		for i in 2: finger(i, Vector2.ZERO, false)
	# A finger whose end never came and that touches again.
	await settled(true)
	finger(1, middle("gas"))
	finger(1, middle("gas"))
	await frames(2)
	finger(1, middle("gas"), false)
	await frames(3)
	check(held().is_empty(), "a touch without an end leaves %s" % [held()])


# --- the state changes under the fingers

func changes() -> void:
	# Getting off: the stick goes on, the gas does not.
	on(true)
	await laid()
	finger(0, touch._home)
	drag(0, touch._home + Vector2.UP * 50.0)
	finger(1, middle("gas"))
	await frames(2)
	game.act("leave")
	await laid()
	check(game.state() == "foot", "still seated")
	check(keys.way("move", "foot").y > 0.8, "the thumb on the stick stands still after getting off")
	check(not "gas" in held() and "-gas!" in ear.heard, "the gas stays held on foot")
	check(not ear.heard.any(func(one): return one in ["+use", "+strike", "+ride"]), "the thumb of the gas uses something: %s" % [ear.heard])
	finger(1, Vector2.ZERO, false)
	# A fight begins while walking, and ends while striking.
	await brawl()
	check(keys.way("move", "fight").y > 0.8, "the stick is let go as a fight begins")
	finger(1, middle("strike"))
	await frames(2)
	host.street.stop()
	await laid()
	check(not "strike" in held(), "the blow stays held after the fight")
	finger(1, Vector2.ZERO, false)
	clean()
	await tap(middle("use"), 1)
	check(not "+use" in ear.heard, "the large button uses something in the very moment in which a fight ends: %s" % [ear.heard])
	await wait(0.8)
	await laid()
	check(there("use"), "nothing to use after a fight")
	await tap(middle("use"), 1)
	check("+use" in ear.heard, "the large button stays deaf after settling: %s" % [ear.heard])
	finger(0, Vector2.ZERO, false)
	await frames(3)
	check(held().is_empty(), "left: %s" % [held()])


func language() -> void:
	on(true)
	await laid()
	host._to_borrow = {}
	finger(0, touch._home)
	drag(0, touch._home + Vector2.RIGHT * 50.0)
	finger(1, middle("gas"))
	await frames(2)
	host.loc.set_language("vi")
	await laid()
	check("gas" in held() and keys.way("move", "car").x > 0.8, "another language lets go of the gas")
	check(touch.faults(true).is_empty(), "Vietnamese words on the buttons: %s" % touch.faults(true))
	var words: Array = keys.rows.filter(func(row): return row.id == "horn").map(func(row): return row.says)
	check(words == [ui.vi["key.horn"]], "the horn is called %s" % [words])
	for i in 2: finger(i, Vector2.ZERO, false)
	on(false)
	host._to_borrow = {"key": "hud.prompt.ride", "vars": {"vehicle": "Vibo200"}}
	host._prompts()
	await laid()
	check(host.hud.tappable().size() == 1 and not parts(host.hud).any(func(p): return "[" in p[0]), "a letter on a prompt in Vietnamese: %s" % [parts(host.hud)])


# --- prompts and things

func prompts() -> void:
	on(false)
	var used := [0]
	var before: Vector3 = host.position() + Vector3(0, 0, -3)
	host.spots.offer("x", before, 6.0, "hud.prompt.talk", func(): used[0] += 1, {"who": "Linh"})
	host._to_borrow = {"key": "hud.prompt.ride", "vars": {"vehicle": "Vibo200"}}
	host._prompts()
	await laid()
	await frames(2)
	var rows: Array = host.hud.tappable()
	check(rows.map(func(row): return row[1]) == ["use", "ride"], "prompts that can be tapped: %s" % [rows])
	if rows.size() < 2: return
	check(rows.all(func(row): return row[0].size.y >= 44.0), "a prompt is too small: %s" % [rows])
	var seen := " ".join(parts(host.hud).map(func(p): return p[0]))
	check("Linh" in seen and not "[E]" in seen and not "E Talk" in seen, "a letter stands on a prompt: %s" % seen)
	await tap(rows[0][0].get_center())
	check(used[0] == 1, "a tap on the prompt used it %d times" % used[0])
	game.deaf = true
	clean()
	await tap(rows[1][0].get_center())
	check(game.did == ["ride"], "a tap on the second prompt did %s" % [game.did])
	# On the thing itself, which stands three metres in front of the camera.
	game.deaf = false
	game.camera.global_transform = Transform3D(Basis.IDENTITY, before + Vector3(0, 1.6, 4))
	host._to_borrow = {}
	host._prompts()
	await laid()
	var at: Vector2 = game.camera.unproject_position(before + Vector3.UP * 1.2)
	used[0] = 0
	await tap(at)
	check(used[0] == 1, "a tap on somebody at %s used them %d times" % [at, used[0]])
	await tap(Vector2(at.x + 150.0, 110.0))
	check(used[0] == 1, "a tap on nothing used somebody")
	finger(0, at)
	drag(0, at + Vector2(60, 0))
	finger(0, at + Vector2(60, 0), false)
	await frames(3)
	check(used[0] == 1, "a look around used somebody")
	# What is offered to a driver is the signal's key on a desk.
	on(true)
	host.spots.offer("y", host.position(), 6.0, "hud.prompt.talk", func(): used[0] += 10, {"who": "Linh"}, {"car": "only"})
	host._prompts()
	await laid()
	await frames(2)
	rows = host.hud.tappable()
	check(rows.size() == 1, "a prompt for a driver: %s" % [rows])
	if rows: await tap(rows[0][0].get_center())
	check(used[0] == 11, "a tap from the seat: %d" % used[0])
	# The keyboard again: letters.
	on(false)
	host.spots.offer("x", before, 6.0, "hud.prompt.talk", func(): pass, {"who": "Linh"})
	keys._set_device("keyboard")
	host._prompts()
	await laid()
	seen = " ".join(parts(host.hud).map(func(p): return p[0]))
	check("E " in seen and host.hud.tappable().is_empty(), "no letters for a keyboard: " + seen)
	host.spots.clear()


# --- a fight

func fights() -> void:
	on(false)
	await brawl()
	var street = host.street
	check(there("strike") and there("dodge") and there("counter") and there("heavy") and there("settings"), "buttons of a fight: %s" % [touch.buttons.map(func(b): return b.id)])
	check(not there("finish"), "a finishing blow without the breath for it")
	for i in 8: host.hud.set_flow(i + 1)
	await laid()
	check(there("finish") and "finish" in touch._now.calls, "nothing calls for the finishing blow")
	host.hud.show_counter(5.0)
	await laid()
	check("counter" in touch._now.calls, "nothing calls for the answer")
	host.hud.hide_counter()
	host.hud.set_flow(0)
	# The settings stop the fight, and it goes on from there.
	await tap(middle("settings"))
	check(paused and host.menu.visible and touch.places().is_empty(), "the settings in a fight")
	check(held().is_empty(), "the settings hold %s" % [held()])
	host.menu.close()
	paused = false
	await laid()
	check(there("strike"), "no fight after the settings")
	# Lost: the card has buttons, and a tap on it is no blow.
	street._lost()
	await laid()
	await wait(0.1)
	check(touch.places().is_empty(), "buttons of a fight over the card")
	var ways: Array = host.card.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
	check(ways.size() == 2, "ways out of a lost fight: %d" % ways.size())
	check(not host.hud.prompt_box.get_children().any(func(p): return p.has_meta("does") and p.visible), "prompts beside the buttons of the card")
	if ways.size() == 2:
		await tap(ways[1].get_global_rect().get_center())
		check(street.state == "", "leaving a lost fight leaves it %s" % street.state)
	street.stop()


# The practice fight lives in its own viewport. Its result card lives in the town.
func practice() -> void:
	var arena = host.arena
	check(arena.play("sapphire4"), "practice did not start")
	if not arena.state: return
	arena.set_physics_process(false)
	arena.set_process(false)
	await laid()
	finger(0, middle("counter"))
	check(arena._held("counter"), "no guard in practice")
	press_key(KEY_W)
	press_key(KEY_W, false)
	check(not arena._held("counter"), "guard still held after a key in practice")
	finger(0, Vector2.ZERO, false)
	await tap(air())
	await laid()
	for outcome in ["lost", "won"]:
		if outcome == "lost": arena._lost()
		else: arena._won()
		await laid()
		await wait(0.4)
		var ways: Array = host.card.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
		check(ways.size() == 2, "no choices after practice")
		if ways.size() != 2: break
		await tap(ways[0 if outcome == "lost" else 1].get_global_rect().get_center())
		check(arena.state == ("fight" if outcome == "lost" else "") and not host.card.visible, "tap left practice " + arena.state)
		if arena.state != "fight": break
	if arena.state: arena.to_menu()
	host.menu.close()
	arena.set_physics_process(true)
	arena.set_process(true)


# A thumb that points a little beside somebody still means them, and nobody else's keys do.
func aims() -> void:
	on(false)
	await brawl()
	var fighters = host.street.host
	var me: Vector3 = fighters.player.global_position
	for i in 3: fighters.rivals[i].global_position = me + [Vector3(0, 0, -2), Vector3(3.5, 0, 0), Vector3(-20, 0, 0)][i]
	fighters.wish = Vector3(0.7, 0, -0.7)
	fighters.thumb = true
	fighters._blow = true
	check(fighters.steer().normalized().is_equal_approx(Vector3(0, 0, -1)), "a thumb 45 degrees beside somebody means %s" % fighters.steer())
	check(is_equal_approx(fighters.steer().length(), fighters.wish.length()), "a thumb pushes harder than it does")
	fighters.wish = Vector3(1, 0, 0.1)
	check(fighters.steer().normalized().is_equal_approx(Vector3(1, 0, 0)), "a thumb at the one on the right means %s" % fighters.steer())
	fighters.wish = Vector3(-0.7, 0, 0.7)
	check(fighters.steer() == fighters.wish, "a thumb that points away from everybody means somebody")
	fighters.wish = Vector3(0.7, 0, -0.7)
	# No blow: where one walks and dodges is where the thumb points. And keys are taken at their word.
	fighters.step(DT, {"dodge": true, "strike": true}, {})
	check(not fighters._blow and fighters.steer() == fighters.wish, "a dodge goes elsewhere")
	fighters.thumb = false
	fighters.step(DT, {"strike": true}, {})
	check(not fighters._blow and fighters.steer() == fighters.wish, "help for somebody with keys")
	host.street.stop()


# --- cutscenes, cards, questions

func film() -> void:
	host.converse([{"who": "nam", "en": "One", "vi": "Một"}, {"who": "nam", "en": "Two", "vi": "Hai"}, {"who": "nam", "en": "Three", "vi": "Ba"}], "", {}, {})
	for i in 9: host.present(0.1)


func films() -> void:
	on(false)
	film()
	check(host.scenes.playing() and host.cinema.words == "One", "no cutscene: " + host.cinema.words)
	# Whoever was still tapping does not miss the first words.
	await laid()
	await tap(air())
	host.present(DT)
	check(host.cinema.words == "One", "a tap in the first moment went on")
	await wait(0.7)
	await laid()
	check(there("skip") and touch.buttons.size() == 1, "the buttons of a cutscene: %s" % [touch.buttons.map(func(b): return b.id)])
	await tap(air())
	for i in 3: host.present(0.1)
	check(host.cinema.words == "Two", "a tap goes on to: " + host.cinema.words)
	await tap(middle("skip"))
	check(host.cinema.asks() and host.scenes.playing(), "one tap skips")
	await laid()
	check("skip" in touch._now.get("calls", []), "nobody sees that a second tap is asked for")
	await tap(middle("skip"))
	for i in 3: host.present(0.1)
	check(not host.scenes.playing(), "two taps do not skip")
	host.scenes.skip()


func cards() -> void:
	on(false)
	host.card.show_mission_complete(Kit_story("missions").missions[0], {"vnd": 1000}, 60.0)
	await laid()
	await tap(air())
	check(host.card.visible, "a tap in the first moment took the card away")
	await wait(0.7)
	await laid()
	await tap(air())
	check(not host.card.visible, "a tap leaves the card standing")
	check(not "+use" in ear.heard, "the tap on a card used something")


func questions() -> void:
	on(false)
	var got := [-5]
	host.choice.ask("hud.prompt.date", ["milk_tea", "coffee", "x"].map(func(_i): return {"text": "hud.prompt.gift", "vars": {"item": "prop.stick", "who": "Linh"}}), func(i): got[0] = i, {"vars": {"who": "Linh"}, "leave": "hud.prompt.leave"})
	await laid()
	check(touch.places().is_empty(), "buttons over a question")
	check(not "[" in host.choice._ask.text and host.choice._ask.text.contains("Linh"), "a letter in a question: " + host.choice._ask.text)
	var ways: Array = host.choice.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
	check(ways.size() == 4, "answers that can be tapped: %d" % ways.size())
	if ways.size() == 4:
		check(ways.all(func(b): return b.size.y >= 44.0), "an answer is too small")
		await tap(ways[1].get_global_rect().get_center())
		check(got[0] == -5, "a thumb that was still tapping answered %d" % got[0])
		await wait(0.45)
		await tap(ways[1].get_global_rect().get_center())
		check(got[0] == 1, "the second answer is %d" % got[0])
	host.choice.close()


# --- menus and papers

func screens() -> void:
	on(false)
	await laid()
	await tap(middle("menu"))
	await frames(3)
	check(host.menu.visible and host.menu.showing() == "title", "the menu: " + host.menu.showing())
	check(touch.places().is_empty(), "buttons of the street over the menu")
	# A button of the menu, by the mouse that Godot makes out of a finger.
	host.menu.show_panel("settings")
	await frames(3)
	var rolls: Array = host.menu.find_children("*", "ScrollContainer", true, false).filter(func(r): return r.is_visible_in_tree())
	check(rolls.size() == 1, "lists in the settings: %d" % rolls.size())
	if rolls:
		var list: ScrollContainer = rolls[0]
		check(list.get_child(0).size.y > list.size.y, "the settings fit on a phone, so this checks nothing")
		# A missing release must not turn the next tap into a change to a slider.
		var slider: Slider = host.menu.sliders.combat_camera
		list.ensure_control_visible(slider)
		await frames()
		var value := slider.value
		finger(0, slider.get_global_rect().get_center())
		check(list._slider == slider, "no slider held before losing focus")
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(list._finger == -1, "the lost finger still owns the list")
		await tap(list.get_global_rect().position + Vector2(14, 20))
		check(slider.value == value, "a slider stayed pressed while the window was away")
		slider.value = value
		list.scroll_vertical = 0
		for language in ["vi", "en"]:
			host.loc.set_language(language)
			await frames(2)
			for id in ["large", "clear", "left", "fixed"]: check(host.menu._names["touch_" + id].text != "", "a row of the settings without a name in %s: %s" % [language, id])
		var from: Vector2 = list.get_global_rect().get_center()
		var of: Dictionary = host.menu.settings.duplicate(true)
		finger(0, from)
		for i in 12:
			drag(0, from - Vector2(0, 10 * (i + 1)))
			await process_frame
		finger(0, from - Vector2(0, 120), false)
		await frames(3)
		check(list.scroll_vertical > 60, "a finger pulled the settings by %d" % list.scroll_vertical)
		check(host.menu.settings == of, "pulling the list changed a setting")
		# The same from a button that turns something on, and from every slider that is in sight.
		for one in list.find_children("*", "BaseButton", true, false) + list.find_children("*", "Slider", true, false):
			list.scroll_vertical = 0
			list.ensure_control_visible(one)
			await frames(2)
			from = one.get_global_rect().get_center()
			if not one.is_visible_in_tree() or not list.get_global_rect().has_point(from): continue
			var way := 1.0 if list.scroll_vertical < 60 else -1.0
			finger(0, from)
			for i in 6:
				drag(0, from - Vector2(0, 10 * (i + 1) * way))
				await process_frame
			finger(0, from - Vector2(0, 60 * way), false)
			await frames(2)
			check(host.menu.settings == of, "pulling the list from %s changed a setting" % one.name)
			host.menu.settings = of.duplicate(true)
	host.menu.close()
	host._ui(false)
	# Papers.
	host.story.acquired = {"probation_notice": true}
	await laid()
	check(there("artifacts"), "no button for papers")
	if there("artifacts"): await tap(middle("artifacts"))
	await frames(3)
	check(host.artifact.visible, "the papers do not open")
	check(not host.hud.mission_title.is_visible_in_tree(), "the mission shines through a paper")
	var ways: Array = host.artifact.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree())
	check(not ways.is_empty(), "no way to close a paper")
	if ways: await tap(ways[0].get_global_rect().get_center())
	check(not host.artifact.visible, "a paper stays open")
	await frames(2)
	check(host.hud.root.visible, "nothing stands on the screen after a paper")
	# Saving and loading, which are F5 and F9 on a desk.
	await laid()
	host.menu.plays = true
	await tap(middle("menu"))
	await frames(3)
	for id in ["save", "load"]:
		var button = host.menu.buttons.get(id)
		check(button != null and button.is_visible_in_tree(), "no button to " + id)
		if button == null: continue
		game.deaf = true
		clean()
		await tap(button.get_global_rect().get_center())
		await frames(2)
		check(game.did == [id], "%s in the menu does %s" % [id, game.did])
		game.deaf = false
		host.menu.open()
		await frames(3)
	host.menu.close()


# The page where the player moves the buttons, which Atum World has from 5f5f0c42 on. With an older one there is no row for it.
func arranges() -> void:
	on(false)
	await laid()
	await tap(middle("menu"))
	await frames(3)
	host.menu.show_panel("settings")
	await frames(3)
	var button = host.menu.buttons.get("arrange")
	if not touch.has_method("arrange"):
		check(button == null, "a row for a page that this Atum World does not have")
		host.menu.close()
		return
	check(button != null, "no row for the page where buttons are moved")
	if button == null: return
	button.pressed.emit()
	await frames(3)
	var page = host.fingers.find_children("*", "", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("touch_arrange.gd"))
	check(page.size() == 1 and page[0].is_visible_in_tree(), "the page where buttons are moved does not open")
	if page:
		check(host.menu.offset.x > Kit.hand.room.x and host.blocked(), "the page lies under the menu, or the game goes on")
		page[0].layout = {"main": {"x": 0.3, "y": 0.5, "size": 1.0}}
		page[0]._finish()
		await frames(3)
	check(host.menu.offset == Vector2.ZERO, "the menu does not come back")
	check(host.menu.settings.get("touch", {}).get("layout", {}).has("main"), "the new places are not kept with the settings")
	host.menu.close()
	host._ui(false)
	await laid()
	var at: Vector2 = middle("use")
	check(at.x < Kit.hand.room.x * 0.8, "the large button did not move: %s" % at)
	host.menu._touch_changed("layout", {})
	await laid()


# --- a phone that stands

func stands() -> void:
	on(true)
	await laid()
	finger(1, middle("gas"))
	root.size = Vector2i(390, 844)
	await frames(4)
	check(fingers.upright and paused and fingers._turn.visible, "an upright phone plays on")
	check(held().is_empty() and touch.places().is_empty(), "an upright phone holds %s" % [held()])
	finger(1, Vector2(200, 600))
	await frames(2)
	finger(1, Vector2(200, 600), false)
	await frames(2)
	root.size = PHONE
	await frames(4)
	check(not paused and not fingers._turn.visible, "a phone that lies again still waits")
	await laid()
	check(there("gas"), "no buttons after turning")
	# Whoever stopped the game goes on with it stopped.
	paused = true
	root.size = Vector2i(390, 844)
	await frames(4)
	root.size = PHONE
	await frames(4)
	check(paused, "turning the phone went on with a game that somebody had stopped")
	paused = false


# The keyboard takes over again, and nothing is left of it all.
func after() -> void:
	on(false)
	await laid()
	host.menu.open("settings")
	await frames()
	check(host.menu.sliders.touch_large.is_visible_in_tree(), "no touch settings with fingers")
	press_key(KEY_A)
	press_key(KEY_A, false)
	await frames()
	check(not host.menu.sliders.touch_large.is_visible_in_tree(), "touch settings still on the desk")
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the menu lost the pointer")
	host.menu.close()
	await laid()
	if DisplayServer.get_name() != "headless":
		keys._set_device("touch")
		press_key(KEY_W)
		press_key(KEY_W, false)
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "the keyboard did not get the camera back")
	check(not keys.using_touch() and touch.places().is_empty() and not touch._face.visible, "buttons after a key")
	check(root.content_scale_size == kept.size and root.content_scale_aspect == kept.aspect and Screen.density == 0.0, "the picture keeps the size of a phone")
	check(host._practice.stretch and host._practice.scale == Vector2.ONE and host._stage.size_2d_override == Vector2i.ZERO, "practice stays as it was for the glass")
	check(host.hud.tongues.en.is_visible_in_tree() and host.hud._corners.state.offset_top == 20.0, "the corners of the screen stay moved")
