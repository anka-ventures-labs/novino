extends CanvasLayer
## The game under the fingers. Atum World's interface/touch.gd makes buttons out of place/actions.gd. This tells it what goes on, turns the view, gives the picture the size of a
## phone or a tablet, and asks for an upright phone to be turned. docs/TOUCH.md says where everything stands and why. While nobody touches the screen nothing of it is there.

const Touch := preload("res://addons/anka_world/interface/touch.gd")
const Look := preload("res://addons/anka_world/interface/look.gd")
const Screen := preload("res://addons/anka_world/interface/screen.gd")
const Kit := preload("res://ui/kit.gd")
const Actions := preload("actions.gd")

## Radians for a point that the finger moves: half of a phone's width turns the view by about 150 degrees.
const TURNS := Vector2(0.0062, 0.0046)
## The view of a driver turns less: nobody rides on while looking backwards.
const RIDES := Vector2(0.0045, 0.0034)
## After a fight the large button means something else. So many seconds a thumb that still strikes uses nothing.
const CALMS := 0.7
## A card or a cutscene that has just come up does not take the tap of a thumb that was still striking or steering.
const COMES := 0.6
## Whoever gives gas and gets nowhere for so many seconds is offered the way back to the road.
const STUCK := 2.5
## From so far the own vehicle can be called to mind.
const FAR := 12.0
## How near to a thing on the screen a tap has to be, in points.
const NEAR := 64.0
## What a tablet is laid out as, at least: the screens were drawn for it.
const WIDE := 1280.0
## A phone with fewer points than that gets everything a little smaller.
const LOW := 360.0

## The game's own pictures, one line in a field of 24 as look.gd draws them.
const ICONS := {
	"hand": "M8 12V5.500a1.500 1.500 0 0 1 3 0V11 M11 10V4.500a1.500 1.500 0 0 1 3 0V11 M14 10.500V6a1.500 1.500 0 0 1 3 0v8q0 7-6 7-4 0-6-4l-2-4q1.500-2 3 0l2 2",
	"scooter": "M3.400 18a2.600 2.600 0 1 0 5.200 0 2.600 2.600 0 1 0-5.200 0 M15.400 18a2.600 2.600 0 1 0 5.200 0 2.600 2.600 0 1 0-5.200 0 M8.600 18h4q.6-5 4.600-5.400L15 5h-3 M3.400 14.500q1-3.500 5.600-3.500l.8 7 M3.500 10.800h6",
	"fist": "M5 13V8.500a1.750 1.750 0 0 1 3.500 0 1.750 1.750 0 0 1 3.500 0 1.750 1.750 0 0 1 3.500 0 1.750 1.750 0 0 1 3.500 0V15q0 5-5 5h-4q-5 0-5-5z M5 13h6.500a1.700 1.700 0 0 1 0 3.400H9",
	"heavy": "M3.500 15v-3.500a1.400 1.400 0 0 1 2.800 0 1.400 1.400 0 0 1 2.800 0 1.400 1.400 0 0 1 2.800 0 1.400 1.400 0 0 1 2.800 0V17q0 4.500-4.400 4.500H8q-4.500 0-4.500-4.500z M15.500 7l2-4 M18 10.500l4-2 M11 6.500V2.500",
	"shield": "M12 2.500l8 3v6q0 7-8 10-8-3-8-10v-6z",
	"dodge": "M11 6l-6 6 6 6 M19 6l-6 6 6 6",
	"grab": "M3.500 20.500l6-6 M8.500 13.500L17 4q3-2 4 1 .5 1.500-1 3L10.500 15.500z",
	"finish": "M12 3l2.700 5.800 6.300.8-4.600 4.400 1.200 6.300L12 17.200 6.400 20.300l1.200-6.300L3 9.600l6.300-.8z",
	"style": "M4 9a8 8 0 0 1 14-3l2 2.500 M20 4v4.500h-4.500 M20 15a8 8 0 0 1-14 3l-2-2.500 M4 20v-4.500h4.500",
	"sheer": "M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16 M12 4v16 M12 8h7 M12 12h8 M12 16h7",
	"papers": "M6 3h8l4 4v14H6z M14 3v4h4 M9 12h6 M9 16h6",
	"skip": "M4 5l7 7-7 7z M11.500 5l7 7-7 7z M21 5v14",
	"view": "M3 7h4l2-3h6l2 3h4v13H3z M15.500 13.500a3.500 3.500 0 1 1-1-2.500 M15.200 8.800v2.600h-2.600",
	"self": "M2.500 12a9.500 9.500 0 1 0 19 0 9.500 9.500 0 1 0-19 0 M8.500 16.500L12 7l3.500 9.500 M9.700 13.500h4.600",
	"leave": "M13 4H5v16h8 M10 12h11 M17 8l4 4-4 4",
	"gas": "M6 12.500l6-7 6 7 M6 18.500l6-7 6 7",
	"slow": "M6 5.500l6 7 6-7 M6 11.500l6 7 6-7",
	"handbrake": "M2.500 12a9.500 9.500 0 1 0 19 0 9.500 9.500 0 1 0-19 0 M9.700 17V7H13a3 3 0 0 1 0 6H9.700",
	"horn": "M3 10v4h4l7 5V5L7 10z M17.500 9q2 3 0 6 M20 6.500q4 5.500 0 11",
	"rescue": "M4 12a8 8 0 1 0 3-6.200 M7 2v4h4",
}
## Of the buttons over the lower right corner, the furthest edge from there, in points: touch.gd puts `near` and `far` around the large one.
const CORNER := {"near": Touch.MAIN + 2.0 + Touch.NEAR + Touch.SMALL, "far": Touch.MAIN + 2.0 + Touch.FAR + Touch.SMALL}

var host
var main
var keys
var touch := Touch.new()
## Pixels of a point, for a test or a picture of another machine's screen. 0 asks the screen.
static var density := 0.0
var upright := false
var _turn := ColorRect.new()
var _stretch := {}
var _paused := false
var _calm := 0.0
var _fought := false
var _stuck := 0.0
var _looks := 0.0
var _foe := false
var _tapped_since := 0.0
var _taps := ""


func setup(sandbox) -> void:
	host = sandbox
	main = host.main
	keys = main.hud.keys
	# Over the card after a mission, which a tap takes away, and under papers and menus.
	layer = 35
	process_mode = PROCESS_MODE_ALWAYS
	# Before touch.gd hears it, so that its buttons are painted in the colours of the game.
	keys.changed.connect(_device)
	add_child(touch)
	for id in ICONS: Look.icons[id] = ICONS[id]
	touch.loc = host.loc
	touch.keys = keys
	touch.looked.connect(turn)
	_ask_to_turn()
	get_window().size_changed.connect(_fit)
	host.menu.arranges = arranges()
	settle(host.menu.settings.get("touch", {}))
	if starts_with_fingers(): keys._set_device("touch")


## A phone or a tablet begins with fingers, before anybody touched it: the title would otherwise stand there as on a desk until the first tap.
static func starts_with_fingers() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"): return true
	return OS.has_feature("web") and DisplayServer.is_touchscreen_available() and bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true))


func _exit_tree() -> void:
	if _paused: get_tree().paused = false
	_unstretch()
	Kit.hand.take(false, Vector2(1280, 720), Vector4.ZERO, 1.0)


# --- the picture

func _device() -> void:
	if keys.using_touch():
		Look.ink = Kit.INK
		Look.quiet = Kit.MUTE
		Look.plate = Kit.PLATE
		Look.accent = Kit.GOLD
		Look.danger = Kit.RED
		if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif Kit.hand.on and DisplayServer.get_name() != "headless":
		# The first key may arrive during a film. Give the camera back unless a screen needs the pointer.
		if not (host.menu.visible or host.artifact.visible or host.choice.visible or host.workshop.screen.visible or main.hud.dial.visible):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_fit()
	# Caps become buttons, and letters again.
	host.hud._redraw()
	main.hud._since = 1.0
	main.hud._laid = 0


# While fingers play, one unit of every screen is one point of the glass: the picture fills all of it, and letters and buttons have the size that they are said to have.
# A tablet has room for the screens as they were drawn, so they keep that room there.
func _fit() -> void:
	var window := get_window()
	if not keys.using_touch():
		upright = false
		_upright()
		_unstretch()
		Kit.hand.take(false, Vector2(1280, 720), Vector4.ZERO, 1.0)
		host.practice_sharp()
		return
	var real := density if density > 0.0 else maxf(1.0, DisplayServer.screen_get_scale()) if DisplayServer.get_name() != "headless" else 1.0
	var points := Vector2(window.size) / real
	if points.x < 2.0 or points.y < 2.0: return
	upright = points.y > points.x
	var flat := Vector2(maxf(points.x, points.y), minf(points.x, points.y))
	var px := maxf(1.0, LOW / flat.y) if flat.y < 540.0 else maxf(1.0, WIDE / flat.x)
	if not _stretch: _stretch = {"size": window.content_scale_size, "aspect": window.content_scale_aspect}
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_size = Vector2i((points * px).round())
	Screen.density = px
	Kit.hand.take(true, points * px, Screen.cut_off(touch, points * px), px)
	host.practice_sharp()
	_upright()
	touch.refresh()


func _unstretch() -> void:
	if not _stretch: return
	var window := get_window()
	var was := _stretch
	# Before the window tells that its size changed, which comes back here.
	_stretch = {}
	Screen.density = 0.0
	window.content_scale_size = was.size
	window.content_scale_aspect = was.aspect


# A phone that stands, and an arrow round it. There are no words for it yet: docs/TOUCH_WORDS_WANTED.md.
func _ask_to_turn() -> void:
	_turn.color = Color(Kit.NIGHT, 0.96)
	_turn.visible = false
	var over := CanvasLayer.new()
	over.layer = 110
	add_child(over)
	over.add_child(Kit.full(_turn))
	_turn.mouse_filter = Control.MOUSE_FILTER_STOP
	var middle := CenterContainer.new()
	_turn.add_child(Kit.full(middle))
	var rows := Kit.box(false, 18)
	middle.add_child(rows)
	rows.add_child(Kit.picture(Vector2(150, 150), func(z: Vector2) -> Array: return [
		["line", PackedVector2Array([z * Vector2(.1, .2), z * Vector2(.4, .2), z * Vector2(.4, .78), z * Vector2(.1, .78), z * Vector2(.1, .2)]), Kit.MUTE, 4.0],
		["line", PackedVector2Array([z * Vector2(.34, .62), z * Vector2(.94, .62), z * Vector2(.94, .94), z * Vector2(.34, .94), z * Vector2(.34, .62)]), Kit.GOLD, 5.0],
		["ring", z * Vector2(.5, .5), z.x * .28, Kit.INK, 4.0, -PI * 0.5, 0.0],
		["line", PackedVector2Array([z * Vector2(.7, .42), z * Vector2(.78, .52), z * Vector2(.86, .42)]), Kit.INK, 4.0]]))
	var words := Kit.label(18, Kit.INK, 280)
	words.name = "Words"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(words)


func _upright() -> void:
	if _turn.visible == upright: return
	_turn.visible = upright
	var words: Label = _turn.find_child("Words", true, false)
	words.text = host.loc.t("touch.turn") if host.loc.t("touch.turn") != "touch.turn" else ""
	words.visible = words.text != ""
	if upright:
		touch.let_go()
		_paused = not get_tree().paused
		get_tree().paused = true
	elif _paused:
		_paused = false
		get_tree().paused = false


## What the player chose for the buttons, from the settings.
func settle(how: Dictionary) -> void:
	touch.large = clampf(how.get("large", 1.0), 0.85, 1.3)
	touch.clear = clampf(how.get("clear", 0.5), 0.0, 1.0)
	touch.left_handed = bool(how.get("left", false))
	touch.fixed = bool(how.get("fixed", false))
	if arranges(): touch.layout = how.get("layout", {})


## Whether this Atum World lets the player move the buttons. The settings show the page for it from then on.
func arranges() -> bool: return touch.has_method("arrange")


func arrange() -> void:
	if not arranges(): return
	# The menu stays open, so that the game waits, but out of the picture: the buttons are moved over the town.
	host.menu.offset.x = 100000.0
	touch.arrange(func(layout: Dictionary) -> void:
		host.menu.offset.x = 0.0
		host.menu._touch_changed("layout", layout))


# --- what goes on

func _process(dt: float) -> void:
	if not keys.using_touch():
		if touch.state: touch.show_state("")
		Kit.hand.places = []
		host.hud.root.visible = true
		return
	# What a whole screen covers would only shine through its title.
	host.hud.root.visible = not (host.artifact.visible or host.menu.visible or host.workshop.screen.visible or Kit.hand.low and host.card.visible)
	var cut := Screen.cut_off(touch, Kit.hand.room)
	if cut != Kit.hand.cut: Kit.hand.take(true, Kit.hand.room, cut, Kit.hand.px)
	var fights: bool = host.street.state == "fight" or host.arena.state == "fight"
	_calm = CALMS if fights else maxf(0.0, _calm - dt)
	var to := state()
	_tapped_since = _tapped_since + dt if to == _taps else 0.0
	_taps = to
	if to in ["scene", "card"] and _tapped_since < COMES: to = ""
	touch.prompts = host.hud.tappable() if to in ["foot", "car", "fight"] else []
	# What is used from a seat is the signal's key.
	if to == "car": for row in touch.prompts: if row[1] == "use": row[1] = "right"
	touch.show_state(to, _moment(to, dt))
	Kit.hand.places = touch.places()
	_covers(to)


## Which of the states of place/actions.gd it is. "" leaves the fingers to screens with buttons of their own.
func state() -> String:
	if upright or main.load_curtain and main.load_curtain.busy: return ""
	if host.menu.visible or host.artifact.visible or host.choice.visible or host.workshop.screen.visible: return ""
	for one in [host.arena, host.street]: if one.state: return "fight" if one.state == "fight" else ""
	# The guards' card stays as long as the guards want.
	if host.card.visible: return "card" if host.card.showing() != "busted" else ""
	if host.scenes.playing(): return "scene"
	if host.blocked() or host.falling(): return ""
	return main.state()


func _moment(to: String, dt: float) -> Dictionary:
	var calls := []
	var away := []
	match to:
		"foot":
			_looks -= dt
			if _looks <= 0.0:
				_looks = 0.2
				_foe = host.story.line.has_fact("sandbox.open") and not host.street.gathers() and not host.street._before_me().is_empty()
			var near: bool = not host.spots.near(host.position(), false).is_empty() or host.hud.tappable().any(func(row): return row[1] == "use")
			if near: calls.append("use")
			if _calm > 0.0: away.append("use")
			if not _rides(): away.append("ride")
			if not _foe or _calm > 0.0: away.append("strike")
			if host.story.acquired.is_empty(): away.append("artifacts")
			if not main.ride or not main.ride.folder or main.ride.away(main.walker.body) < FAR: away.append("back_to_car")
		"car":
			var gets_nowhere: bool = keys.held("gas", "car") and absf(main.ride.driver.speed()) < 0.4
			_stuck = _stuck + dt if gets_nowhere else maxf(0.0, _stuck - dt * 0.4)
			if _stuck < STUCK: away.append("rescue")
			else: calls.append("rescue")
			if main.ride.driver.driving_itself(): calls.append("self")
			if absf(main.ride.driver.speed()) > 0.6: away.append("leave")
		"fight":
			var one = host.arena if host.arena.state else host.street
			var fighter = one.host
			if not fighter or not fighter.player: return {}
			if host.hud.counter.visible: calls.append("counter")
			if host.hud.dodge.visible: calls.append("dodge")
			if host.hud.flow_full(): calls.append("finish")
			else: away.append("finish")
			if not fighter.within_reach() and not fighter.player.prop: away.append("grab")
			if one == host.street and one.STYLES.filter(host.knows_style).size() < 2: away.append("style")
			if not _lesson(): away.append("skip")
		"scene": if host.cinema.asks(): calls.append("skip")
	return {"calls": calls, "away": away}


func _rides() -> bool: return not host._to_borrow.is_empty() or main.ride and main.ride.folder and main.ride.near(main.walker.body)


func _lesson() -> bool: return host.activities and host.activities.lesson != null


# Where thumbs and buttons are, for the words between them. By state and not by button, or a prompt would jump whenever one comes or goes.
func _covers(to: String) -> void:
	var px: float = touch._px
	var thumbs := Vector2.ZERO
	var top := Vector2.ZERO
	if to in ["foot", "car", "fight"]:
		thumbs = Vector2(Touch.RING * 2.0 * px, CORNER["far" if to == "fight" else "near"] * px)
		if touch.left_handed: thumbs = Vector2(thumbs.y, thumbs.x)
		var many: int = {"foot": 4, "car": 5, "fight": 1}[to]
		top = Vector2(many * (Touch.TOP + Touch.GAP), Touch.TOP) * touch._unit
	Kit.hand.covers(thumbs, top)


## Where the buttons are and what the glass does not show, in pixels of the screen, for the marks over places in the town.
func covered() -> Array:
	if not Kit.hand.on: return []
	var room: Vector2 = Kit.hand.room
	var cut: Vector4 = Kit.hand.cut
	var out: Array = touch.places()
	for side in [Rect2(0, 0, cut.x, room.y), Rect2(room.x - cut.z, 0, cut.z, room.y), Rect2(0, 0, room.x, cut.y), Rect2(0, room.y - cut.w, room.x, cut.w)]: if side.has_area(): out.append(side)
	return out


# --- the view, and a tap on a thing

func turn(by: Vector2) -> void:
	var who = host.arena if host.arena.state else host.street if host.street.state else main
	var rides: bool = who == main and main.state() == "car"
	var how := RIDES if rides else TURNS
	who.yaw -= by.x * how.x
	who.pitch -= by.y * how.y
	if who == main: who.pitch = clampf(who.pitch, -1.4, 1.4)
	else:
		who.yaw = wrapf(who.yaw, -PI, PI)
		who.pitch = clampf(who.pitch, -0.85, 0.35)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventAction or keys.pressed(event, main.state()) != "point" or host.blocked(): return
	get_viewport().set_input_as_handled()
	var id := meant(touch.tapped)
	if id: main.hud.press(id)


## What a tap at that place of the picture is for: the thing that can be used from here, or what can be ridden, if it is seen close to there.
func meant(at: Vector2) -> String:
	var seated: bool = main.state() == "car"
	var spot: Dictionary = host.spots.near(host.position(), seated)
	if spot:
		var there: Vector3 = spot.at if spot.at is Vector3 else spot.at.global_position
		if _seen_near(there, at): return "right" if seated else "use"
	if not seated and _rides() and main.ride.folder and main.ride.near(main.walker.body) and _seen_near(main.ride.car.global_position, at): return "ride"
	return ""


# Somebody or something is from the ground to a man's height.
func _seen_near(there: Vector3, at: Vector2) -> bool:
	var eye: Camera3D = main.camera
	var ends := []
	for up in [0.1, 1.7]:
		var point: Vector3 = there + Vector3.UP * up
		if eye.is_position_behind(point): return false
		ends.append(eye.unproject_position(point))
	return Geometry2D.get_closest_point_to_segment(at, ends[0], ends[1]).distance_to(at) < NEAR * Kit.hand.px
