extends Node3D
## Four rooms to fight in, each a cut-out of 40 m with nothing of the town behind it. Nothing here reads or writes a save.
##
##   tools/godot.sh --path game -- --spar --duel | --court | --plaza | --pressure [--finish] [--style wing_chun] [--hold bat]
##
##   var arena := Arena.new()
##   add_child(arena)
##   arena.setup({"loc": loc, "hud": hud, "menu": menu, "card": card})      what the game already has. It makes the rest itself
##   arena.begin_with(OS.get_cmdline_user_args())                           --style and --hold
##   arena.play(Arena.wanted(OS.get_cmdline_user_args()))                   "" opens the title. menu.launch_arena plays too
##
## Keys are in place/actions.gd. 1, 2 and 3 choose a style and Q the next one, F picks up what lies there, 4 changes what is held for practice. F8 changes the
## language in the middle of a blow, Tab holds the fight for the settings, Enter plays again, Esc is back to the menu.

## A room was entered, won, lost or left.
signal entered(id: String)
signal ended(id: String, won: bool)
signal left
## The senior from the menu. Whoever owns the campaign starts it. Here they are only dressed.
signal start_new_game(config: Dictionary)

const Host := preload("res://place/fighter_host.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Loc := preload("res://place/loc.gd")
const Hud := preload("res://ui/hud.gd")
const Menu := preload("res://ui/menu.gd")
const Card := preload("res://ui/card.gd")
const Kit := preload("res://ui/kit.gd")
const Boom := preload("res://addons/anka_world/camera/boom.gd")
const Passes := preload("res://addons/anka_world/people/passes.gd")
const Web := preload("res://web.gd")
const Actions := preload("res://place/actions.gd")
const Web := preload("res://web.gd")
const CROWD := "res://addons/anka_world/people/crowd.gd"
const VOICES := "res://addons/anka_world/audio/"
const BANK := "res://assets/sounds/everyday/sounds"
const SHOCK := "res://addons/anka_world/fighting/shock.gdshader"

const FLAGS := {"--duel": "chutam", "--court": "sapphire4", "--plaza": "vincom6", "--pressure": "lagoon16"}
const HALF := 20.0          # of the cut-out
const KERB := Vector2(12.0, 9.0)     # half of the ground that is fought on
## The keys of a fight as place/actions.gd has them.
static var BINDINGS: Dictionary = Actions.codes(Actions.FIGHT)
const STYLES := ["boxing", "muay_thai", "wing_chun"]
const HOLDS := ["", "bat", "stick"]
## How many people wait on although nobody expects them any more.
const SPARE := 4
const FIGHT := ["strike", "heavy", "counter", "dodge", "grab", "finish"]

## `waves` are how many stand up at a time, `rounds` how often each has to be put down. Wind and light are gameplay and look, both by eye.
const ROOMS := {
	"chutam": {"role": "chu_tam", "waves": [1], "wind": 260.0, "rounds": 3, "lies": {"bat": Vector3(3.4, 0.1, 4.6), "stick": Vector3(-3.6, 0.1, 4.8)}, "won": ["chu_tam_sparring", "boxing"], "opens": ["chu_tam_sparring", "muay_thai"],
		"ground": "4a4640", "court": "b5483f", "line": "f0cf7a", "sky": ["31406e", "e8a878"], "sun": [-20.0, 215.0, "ffb080", 0.8], "lamps": "ffcf94", "fog": "7a6660", "ambient": 1.3},
	"sapphire4": {"role": "varsity_jock", "waves": [4], "wind": 230.0, "won": ["combat_barks", "rival_knockout"], "opens": ["combat_barks", "rival_taunt"],
		"ground": "8b8f92", "court": "2c67a8", "line": "f4f6fa", "sky": ["4a8fd0", "ffd9a8"], "sun": [-26.0, 235.0, "ffd6a0", 1.35], "lamps": "fff0d0", "fog": "d8cdbd", "ambient": 0.9},
	"vincom6": {"role": "haiau_rider", "waves": [6], "wind": 190.0, "prop": "bat", "won": ["combat_barks", "rival_knockout"], "opens": ["combat_barks", "rival_taunt"],
		"ground": "b9b2a6", "court": "d6cfc2", "line": "c8332f", "sky": ["171d3a", "e0708a"], "sun": [-9.0, 250.0, "ff8f7a", 0.5], "lamps": "ffd9e2", "fog": "4b3f5c", "ambient": 0.85},
	"lagoon16": {"role": "bql_guard", "waves": [4, 4, 4, 4], "wind": 150.0, "won": ["bql_security", "cooldown_lost"], "opens": ["bql_security", "star_1_spot"],
		"ground": "e3d3ac", "court": "eadcb8", "line": "27b7a4", "sky": ["2f8fd6", "d6f0f4"], "sun": [-58.0, 200.0, "fff4dc", 1.5], "lamps": "", "fog": "dfeef0", "ambient": 1.0}}

var loc
## The game's table of actions. A room that runs by itself makes its own.
var keys
var hud
var menu
var card
var host: Host
## The next fight before it begins: a host out of the way, in whom those wait who will be needed. See make_ready().
var soon: Host
## Milliseconds that the last step of make_ready() took, for tests.
var took := 0.0
## Seconds between two steps of make_ready(). A test sets it to 0.
var every := 0.1
var _rests := 1.0
var room := ""
## The row of ROOMS that is played, or what place/street.gd was told to play in the town.
var rules := {}
var wave := 0
## "", "fight", "won" or "lost".
var state := ""
var camera := Camera3D.new()
var yaw := 0.0
var pitch := -0.16
## What a test holds down in place of a keyboard: {"move": Vector2, "held": {}}.
var hands := {}
## The senior as the menu last said. It lives as long as the arena and is kept nowhere.
var senior := {}
var full_bar := false
## What a room begins with, and what the player last chose.
var style := "boxing"
var held := ""
var _own_ui := false
var _pressed := {}
var _cut: Node3D
var _boom := Boom.new()
var _focus := Vector3.ZERO
var _far := 4.4
var _wave := ShaderMaterial.new()
var _glass := CanvasLayer.new()
var _strip := CanvasLayer.new()
var _breath := ColorRect.new()
var _pips := HBoxContainer.new()
## In words what the pips show: waves done, rivals left.
var _stands := Kit.label(15)
var _rows := Kit.box(false, 7)
# Fingers have put it beside its place.
var _moved := false
## At which side of the one who strikes the rings are.
var _side := 0
var _crowd
var _onlookers := []
var _voices
var _next := INF
var _words := {}
var _frozen := {}
var _sat_at := {}
var _crowd_dt := 0.0


## Which room the command line asks for, or "".
static func wanted(args: PackedStringArray) -> String:
	if not args.has("--spar"): return ""
	for flag in FLAGS: if args.has(flag): return FLAGS[flag]
	return "sapphire4"


## Takes `--style wing_chun` and `--hold bat` from the command line, for every fight from now on.
func begin_with(args: PackedStringArray) -> void:
	for row in [["--style", STYLES, "style"], ["--hold", HOLDS, "held"]]:
		var at := args.find(row[0])
		if at < 0: continue
		if at + 1 < args.size() and args[at + 1] in row[1]: set(row[2], args[at + 1])
		else: push_warning("%s is one of %s" % [row[0], ", ".join(row[1])])


## `given` may hold loc, hud, menu and card that a running game has already set up.
func setup(given := {}) -> void:
	loc = given.get("loc", Loc.new())
	keys = given.get("keys", Actions.keys())
	hud = given.get("hud")
	menu = given.get("menu")
	card = given.get("card")
	if not hud:
		hud = Hud.new()
		add_child(hud)
		hud.setup(loc, cap)
	if not card:
		card = Card.new()
		add_child(card)
		card.setup(loc)
	if not menu:
		_own_ui = true
		menu = Menu.new()
		add_child(menu)
		menu.setup(loc)
	_connect()
	hud.number_slots(false)
	if _own_ui: menu.quit_requested.connect(func(): get_tree().quit())
	_dress()


func _connect() -> void:
	menu.launch_arena.connect(play)
	menu.settings_changed.connect(_settings)
	menu.start_new_game.connect(_senior)
	menu.closed.connect(func():
		get_tree().paused = false
		if state == "fight": _mouse(true))


# The camera and what lies over its picture.
func _dress() -> void:
	for lang in ["en", "vi"]: _words[lang] = JSON.parse_string(FileAccess.get_file_as_string("res://story/loc/ui_%s.json" % lang))
	camera.fov = 58.0
	camera.near = 0.06
	camera.far = 400.0
	add_child(camera)
	_build_glass()
	_build_strip()
	hud.visible = false


## "" is the title. An id of ui/menu.gd is a fight that starts at once. False if there is nothing to fight with yet.
func play(id: String) -> bool:
	clear()
	if not ROOMS.has(id):
		if id != "": push_error("No arena called " + id)
		if not menu.visible: menu.open()
		return false
	if Web.curtain_arena(id, self): return true
	var new := _opened()
	if not new:
		if not menu.visible: menu.open()
		return false
	host = new
	room = id
	rules = ROOMS[id]
	wave = 0
	_cut = Node3D.new()
	_cut.name = "Cutout"
	add_child(_cut)
	_build(ROOMS[id])
	host.camera = camera
	host.voices = _sounds()
	host.settings.merge(menu.settings, true)
	host.bounds = Rect2(-KERB, KERB * 2.0)
	host.seats = _seats()
	host.teach([], ["boxing", "muay_thai", "wing_chun"])
	host.enter("player", Vector3(0, 0, 3.2), PI, 0, {"config": senior})
	host.beaten.connect(func(_who): _count())
	host.player_down.connect(_lost)
	hud.visible = true
	hud.aside(true)
	hud.clear_prompts()
	hud.clear_mission()
	hud.set_slot(1)
	hud.set_heat(1 if ROOMS[id].role == "bql_guard" else 0)
	host.set_style(style)
	host.equip(held)
	hud.set_flow(0)
	for kind in ROOMS[id].get("lies", {}): _lay(kind, ROOMS[id].lies[kind])
	_next_wave()
	if full_bar: host.fight.combo.flow = host.fight.FULL
	host.say(ROOMS[id].opens[0], ROOMS[id].opens[1], ROOMS[id].role)
	yaw = 0.0
	pitch = -0.16
	_focus = host.player.global_position + Vector3.UP * 1.4
	_boom.reset()
	state = "fight"
	menu.close()
	_mouse(true)
	entered.emit(id)
	return true


# --- what is ready before a fight

## One small step toward a fight with these people, each [id, more] in the words of Host.enter(). True if it did something. Nothing waits here: clips are baked
## and files are read beside the game. Call it once in a picture at most.
func make_ready(rows: Array) -> bool:
	took = 0.0
	if not Host.ready_to_fight(): return false
	Host.Taught.expect()
	if not Host.Taught.there(): return false
	var from := Time.get_ticks_usec()
	var did := true
	if not soon:
		soon = Host.new()
		add_child(soon)
		soon.rests(true)
		soon.begin(loc, hud)
	else:
		soon.forgets(rows, SPARE)
		did = soon.makes(rows)
	took = (Time.get_ticks_usec() - from) / 1000.0
	return did


# Whoever waits for the next fight, or a new host with nobody in it. Null if there is nothing to fight with.
func _opened() -> Host:
	var out := soon
	soon = null
	if out: out.rests(false)
	else:
		out = Host.new()
		add_child(out)
		if not out.begin(loc, hud):
			out.free()
			return null
	out.name = "Fight"
	return out


func _role(_of_wave: int, _i: int) -> String: return rules.role


## Everybody of these waves, in the words of Host.enter().
func _roster(from_wave := 0) -> Array:
	var out := []
	for later in range(from_wave, rules.waves.size()): for i in rules.waves[later]: out.append([_role(later, i), _who(later, i)])
	return out


func _me() -> Array: return ["player", {"config": senior}]


# Who is made ready now: the later waves of this fight, and behind the card at its end everybody once more, for whoever wants it again.
func _readies() -> void:
	if state == "fight":
		var later := _roster(wave + 1)
		if host.waiting() or later: host.forgets(later)
		if later: host.makes(later)
	elif state in ["won", "lost"]: make_ready([_me()] + _roster())
	elif menu.visible and menu.showing() == "practice":
		# The button that a player has under their hand is the likeliest.
		for id: String in ROOMS:
			if not menu.buttons[id].is_hovered() and not menu.buttons[id].has_focus(): continue
			rules = ROOMS[id]
			make_ready([_me()] + _roster())
			if menu.buttons[id].is_hovered(): return
	elif soon:
		soon.queue_free()
		soon = null


## Everything of the last fight goes. The words, the menu and the senior stay.
func clear() -> void:
	for rest in _frozen.values(): rest.wake()
	_frozen.clear()
	_sat_at.clear()
	_crowd_dt = 0.0
	if Web.simple(): Passes.clear()
	state = ""
	room = ""
	_next = INF
	Engine.time_scale = 1.0
	_pressed.clear()
	if host: host.free()
	host = null
	if _cut: _cut.free()
	_cut = null
	_crowd = null
	_voices = null
	hud.hush()
	hud.hide_counter()
	hud.hide_dodge()
	hud.clear_prompts()
	hud.aside(false)
	while card.showing(): card.dismiss()
	hud.visible = false
	_strip.visible = false
	_glass.visible = false


func to_menu() -> void:
	clear()
	_mouse(false)
	left.emit()
	menu.open()
	menu.show_panel("practice")


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if _own_ui:
		Host.Taught.forget()
		Wardrobe.forget()
		Host.Prop.forget()


# --- how it goes

func _next_wave() -> void:
	var how: Dictionary = rules
	var many: int = how.waves[wave]
	for i in many:
		# The first wave stands before the player, the next come from the far side.
		var turn := (float(i) - (many - 1) * 0.5) * (0.62 if many < 6 else 0.5)
		var centre := host.player.global_position if wave else Vector3(0, 0, 3.2)
		var at := centre + Vector3(sin(turn), 0, -cos(turn)) * (2.6 if many == 1 else 3.6)
		if wave: at = Vector3((float(i) - (many - 1) * 0.5) * 2.2, 0, -signf(centre.z + 0.01) * (KERB.y - 1.4))
		at = Vector3(clampf(at.x, 1.0 - KERB.x, KERB.x - 1.0), 0, clampf(at.z, 1.0 - KERB.y, KERB.y - 1.0))
		var way := centre - at
		host.enter(how.role, at, atan2(way.x, way.z), 1, _who(wave, i))
	_count()


# The `i`th of a wave, in the words that Host.enter takes.
func _who(of_wave: int, i: int) -> Dictionary:
	var how: Dictionary = rules
	var out := {"wind": how.wind, "rounds": how.get("rounds", 1), "nth": how.waves.slice(0, of_wave).reduce(func(sum, n): return sum + n, 0) + i}
	if how.has("prop"): out.prop = how.prop
	return out


# Something to pick up.
func _lay(kind: String, at: Vector3) -> void:
	var body := Host.Prop.loose(Host.Prop.make(kind))
	host.add_child(body)
	body.global_transform = Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, PI * 0.5), at)
	host.loose.append(body)


func _count() -> void:
	if not host: return
	var here := host.standing().size()
	var how: Dictionary = rules
	var to_come: int = how.waves.slice(wave + 1).reduce(func(sum, n): return sum + n, 0)
	var all: int = how.waves.reduce(func(sum, n): return sum + n, 0)
	for i in maxi(_pips.get_child_count(), all):
		if i >= _pips.get_child_count():
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(16, 5)
			_pips.add_child(pip)
		_pips.get_child(i).visible = i < all
		_pips.get_child(i).color = Kit.RED if i < here + to_come else Color(1, 1, 1, 0.2)
	if here == 0 and state == "fight": _next = host.now() + (1.1 if to_come else 1.4)


func _won() -> void:
	state = "won"
	host.finish()
	hud.hush()
	var how: Dictionary = rules
	card.show_bout(true, "arena." + room, "arena.won.title", _line(how.won), 3600.0)
	_offer()
	ended.emit(room, true)


func _lost() -> void:
	if state != "fight": return
	state = "lost"
	host.finish()
	hud.hush()
	card.show_bout(false, "arena." + room, "arena.lost.title", "arena.lost.subtitle", 3600.0)
	_offer()
	ended.emit(room, false)


# What Enter and Esc do. The story has both in one line, "[Enter] … · [Esc] …", and each gets its own key cap.
func _offer() -> void:
	hud.aside(false)
	var rows := []
	for i in _words.en["arena.lost.retry"].split("  ·  ").size():
		rows.append({"key": {"en": _words.en["arena.lost.retry"].split("  ·  ")[i], "vi": _words.vi["arena.lost.retry"].split("  ·  ")[i]}, "id": ["again", "skip"][i]})
	_offers(rows)


# Keys stand at the bottom of the picture, and for fingers the card has buttons.
func _offers(rows: Array) -> void:
	hud.show_prompts(rows)
	card.offers(rows.map(func(row: Dictionary) -> Array: return [row.key, press.bind(row.id)]))


func _pair(key: String, before := "") -> Dictionary:
	return {"en": before + _words.en[key], "vi": before + _words.vi[key]}


# The name of what lies at the player's feet, with the key that takes it.
func _show_reach() -> void:
	var there = host.within_reach()
	if there: hud.show_prompts([{"key": _pair("prop." + there.get_meta("prop"), "[%s] " % cap("grab")), "id": "grab"}])
	else: hud.clear_prompts()


func _line(from: Array) -> Dictionary:
	var lines: Array = Kit.story("barks")[from[0]][from[1]]
	return lines[-1]


func _settings(now: Dictionary) -> void:
	if host: host.settings.merge(now, true)


func _senior(config: Dictionary) -> void:
	senior = config.duplicate()
	if host: host.wardrobe.wear(host.player.figure, senior)
	start_new_game.emit(config)
	if _own_ui: menu.show_panel("practice")


# --- hands

static func cap(id: String) -> String:
	if not BINDINGS.has(id): return ""
	return OS.get_keycode_string(BINDINGS[id]).replace("Escape", "Esc") if BINDINGS[id] > 16 else "LMB"


## As if its key had been hit. A blow waits for the next tick.
func press(id: String) -> void:
	match id:
		"lang", "language": hud.toggle_language()
		"again": if state in ["won", "lost"]: play(room)
		"skip": if state != "": to_menu()
		"settings":
			if state != "fight": return
			_mouse(false)
			get_tree().paused = true
			menu.open("settings")
		"boxing", "muay_thai", "wing_chun":
			style = id
			if state == "fight": host.set_style(id)
		"style": if state == "fight": press(STYLES[(STYLES.find(host.style) + 1) % STYLES.size()])
		"hold": if state == "fight": host.equip(HOLDS[(HOLDS.find(host.player.prop.kind if host.player.prop else "") + 1) % HOLDS.size()])
		_: if state == "fight" and id in FIGHT: _pressed[id] = true


func _unhandled_input(event: InputEvent) -> void:
	if menu.visible:
		if event is InputEventKey and keys.pressed(event, "over") == "lang": press("lang")
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw = wrapf(yaw - event.relative.x * 0.0026, -PI, PI)
		pitch = clampf(pitch - event.relative.y * 0.0022, -0.85, 0.35)
	elif (event is InputEventKey or event is InputEventMouseButton or event is InputEventAction) and event.pressed and not event.is_echo():
		if state == "fight": _mouse(true)
		var id: String = keys.pressed(event, "fight" if state == "fight" else "over")
		if id not in BINDINGS: return
		get_viewport().set_input_as_handled()
		press(id)


func _held(id: String) -> bool:
	if hands: return hands.get("held", {}).get(id, false)
	return keys.held(id, "fight")


func _way() -> Vector2:
	if hands: return hands.get("move", Vector2.ZERO)
	return (keys.way("move", "fight") + keys.way("arrows", "fight")).clamp(-Vector2.ONE, Vector2.ONE)


func _mouse(held: bool) -> void:
	if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if held and not Kit.hand.on else Input.MOUSE_MODE_VISIBLE


# --- each tick and each frame

func _physics_process(dt: float) -> void:
	if not host: return
	var way := _way().limit_length()
	host.wish = Basis(Vector3.UP, yaw) * Vector3(way.x, 0, -way.y)
	host.thumb = Kit.hand.on and not hands
	host.step(dt, _pressed.duplicate(), {"counter": _held("counter"), "sprint": _held("sprint")})
	_pressed.clear()
	if state == "fight": _show_reach()
	if state != "fight" or host.now() < _next: return
	_next = INF
	if wave + 1 < rules.waves.size():
		wave += 1
		_next_wave()
	else: _won()


func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.01)
	_rests -= real
	if _rests <= 0.0:
		_rests = every
		_readies()
	if not host or not host.player: return
	_look(real)
	# Whoever has more breath than others has a longer bar.
	_breath.get_parent().custom_minimum_size.x = 286.0 * host.player.full / Host.PLAYER_WIND
	_breath.size.x = 286.0 * clampf(host.player.wind, 0.0, host.player.full) / Host.PLAYER_WIND
	_breath.color = Kit.TEAL if host.player.wind > 35.0 else Kit.RED
	_strip.visible = hud.visible and state == "fight"
	if _strip.visible:
		var says := _standing()
		if says != _stands.text: _stands.text = says
		_stands.get_parent().visible = says != ""
		_place_cues()
		_place_strip()
	if _voices: _voices.listener = camera.global_position
	_freeze_seated()
	if _crowd:
		for one in _onlookers: one.phase += dt / one.long
		_crowd_dt += dt
		if not Web.simple() or _crowd_dt >= 0.05:
			_crowd_dt = 0.0
			_crowd.show_people(camera.global_position, _onlookers)


# Beaten rivals who finished sitting down on the kerb stay motionless; on WebGL 2
# bake their posed meshes one part per frame to eliminate idle skinning passes.
func _freeze_seated() -> void:
	if not Web.simple() or not host: return
	var now: float = host.now()
	for who in host.rivals:
		if not is_instance_valid(who) or not who.figure or not who.figure.skeleton: continue
		if who.state == Host.Fighter.SITS:
			if not _sat_at.has(who): _sat_at[who] = now
			if now - float(_sat_at[who]) < 0.75: continue
			if not _frozen.has(who):
				if who.player: who.player.pause()
				if who.figure.life: who.figure.life.set_process(false)
				var parts: Array = []
				for child in who.figure.skeleton.get_children():
					if child is MeshInstance3D: parts.append(child)
				_frozen[who] = Passes.new(who.figure.skeleton, parts)
			_frozen[who].step()
		elif _frozen.has(who):
			_frozen[who].wake()
			_frozen.erase(who)
			_sat_at.erase(who)
			if who.player: who.player.play()
			if who.figure.life: who.figure.life.set_process(true)


# Behind the player and a little beside, drawn towards whoever is fought, and further back the more of them there are.
func _look(real: float) -> void:
	var much: float = host.setting("combat_camera")
	var at := host.player.global_position + Vector3.UP * 1.38
	var near := 0
	for who in host.rivals: if not who.beaten and who.global_position.distance_to(host.player.global_position) < 5.0: near += 1
	var foe = host.fight.target
	if is_instance_valid(foe) and not foe.beaten and foe.global_position.distance_to(host.player.global_position) < 4.5:
		at = at.lerp(foe.global_position + Vector3.UP * 1.38, 0.30 * much)
	_focus = _focus.lerp(at, 1.0 - exp(-9.0 * real))
	_far = lerpf(_far, 3.7 + 0.28 * mini(near, 6) * much, 1.0 - exp(-2.5 * real))
	var turned := Basis.from_euler(Vector3(pitch, yaw, 0))
	camera.position = _boom.place(_open, _focus, turned.z, _far, turned.x, 0.42, real)
	var feel := host.feel(real)
	camera.basis = turned * Basis.from_euler(feel.turn)
	camera.fov = 58.0 - feel.zoom
	var seen := not camera.is_position_behind(host.eye.at)
	_glass.visible = seen and feel.shock.y > 0.0 and _wave.shader != null
	if not _glass.visible: return
	_wave.set_shader_parameter("contact", camera.unproject_position(host.eye.at) / Vector2(get_viewport().get_visible_rect().size))
	_wave.set_shader_parameter("shock", Vector2(feel.shock.x, feel.shock.y * float(host.setting("shockwave"))))


# How the fight stands, where there is more than one to beat.
func _standing() -> String:
	var says := PackedStringArray()
	if rules.waves.size() > 1: says.append(loc.t("hud.goal.waves", {"done": wave, "of": rules.waves.size()}))
	if rules.waves.max() > 1: says.append(loc.t("hud.goal.standing", {"left": host.standing().size()}))
	return "   ·   ".join(says)


const PARTS := ["Head", "Hips", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot"]


## Where somebody is on the screen, all of them. Nothing of them there, or behind the camera, is an empty rectangle.
func seen(who: Host.Fighter) -> Rect2:
	var out := Rect2()
	if not is_instance_valid(who) or not who.figure: return out
	var rig: Skeleton3D = who.figure.skeleton
	var full: Vector2 = camera.get_viewport().get_visible_rect().size
	var scale_: Vector2 = hud.root.get_viewport_rect().size / full
	for part in PARTS:
		var at: Vector3 = rig.global_transform * rig.get_bone_global_pose(rig.find_bone(part)).origin
		# The joint of the head is at the neck.
		var thick := 0.10
		if part == "Head":
			at += Vector3.UP * 0.11
			thick = 0.15
		if camera.is_position_behind(at): return Rect2()
		var p := camera.unproject_position(at)
		var half := Vector2.ONE * p.distance_to(camera.unproject_position(at + camera.global_basis.x * thick))
		var here := Rect2((p - half) * scale_, half * 2.0 * scale_)
		out = here if out.size == Vector2.ZERO else out.merge(here)
	return out


# The ring says who is to be answered, so it stands at their head or beside them, but never over them, nor over anything else on the screen.
func _place_cues() -> void:
	if not hud.counter.visible and not hud.dodge.visible:
		_side = 0
		return
	var him := seen(host.turns.active.actor if host.turns.active != null else host.fight.target)
	var me := seen(host.player)
	var on := him if him.size.x > 0.0 else me
	var size: Vector2 = hud.cues.get_combined_minimum_size()
	var room: Rect2 = hud.root.get_viewport_rect().grow(-12.0) if not Kit.hand.on else Kit.hand.safe()
	var others: Array = hud.taken() + Kit.hand.places
	for row in _rows.get_children(): if row.visible: others.append(row.get_global_rect())
	var rest := host.standing().filter(func(g): return seen(g) != him).map(seen)
	var way := signf(on.get_center().x - me.get_center().x + 0.01)
	var best := INF
	var spot := on.get_center()
	var side := 0
	var n := 0
	for by: Vector2 in [Vector2(0, -1), Vector2(way, -0.6), Vector2(-way, -0.6), Vector2(way, 0), Vector2(-way, 0), Vector2(way, 0.6), Vector2(-way, 0.6)]:
		n += 1
		var middle := on.get_center() + by * (on.size + size) * 0.5
		# Above is above, beside is beside, however far.
		if by.x == 0.0: middle.y -= 14.0
		else: middle.x += by.x * 8.0
		var here := Rect2(middle - size * 0.5, size)
		here.position = here.position.clamp(room.position, room.end - size)
		var cost := n * 0.05 + (0.0 if n == _side else 0.3) + _over(here, me) * 2.0 + _over(here, him) * 40.0
		for one in others: cost += _over(here, one.grow(4.0)) * 60.0
		for one in rest: cost += _over(here, one) * 0.5
		if cost >= best: continue
		best = cost
		spot = here.get_center()
		side = n
	_side = side
	hud.cues_at(spot)


# In the middle, or under fingers between how the player fights and the button at the top.
func _place_strip() -> void:
	if not Kit.hand.on and not _moved: return
	_moved = Kit.hand.on
	var aside := 0.0
	if Kit.hand.low:
		var safe: Rect2 = Kit.hand.safe()
		aside = (safe.position.x + 222.0 + safe.end.x - Kit.hand.top.x - Kit.hand.room.x) * 0.5
	_rows.offset_left = aside - _rows.size.x * 0.5
	_rows.offset_right = aside + _rows.size.x * 0.5
	_rows.offset_top = 20.0 if not Kit.hand.on else Kit.hand.safe().position.y + 4.0
	_stands.add_theme_font_size_override("font_size", 13 if Kit.hand.low else 15)


# The share of one that lies under the other, and a little more for touching at all.
static func _over(one: Rect2, other: Rect2) -> float:
	var both := one.intersection(other).get_area()
	return 0.1 + both / one.get_area() if both > 0.0 else 0.0


func _open(at: Vector3) -> bool:
	if at.y < 0.15: return false
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	query.collision_mask = Host.SCENERY
	return get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()


# --- what is over the picture

func _build_glass() -> void:
	_glass.layer = 1
	_glass.visible = false
	add_child(_glass)
	if ResourceLoader.exists(SHOCK): _wave.shader = load(SHOCK)
	var pane := ColorRect.new()
	pane.material = _wave
	_glass.add_child(Kit.full(pane))


# The player's wind and how many are left, together at the top.
func _build_strip() -> void:
	_strip.layer = 9
	_strip.visible = false
	add_child(_strip)
	var rows := _rows
	_strip.add_child(rows)
	rows.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 20)
	rows.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var trough := ColorRect.new()
	trough.color = Color(Kit.NIGHT, 0.6)
	trough.custom_minimum_size = Vector2(286, 8)
	trough.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_breath.size = Vector2(286, 8)
	trough.add_child(_breath)
	rows.add_child(trough)
	_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	_pips.add_theme_constant_override("separation", 5)
	rows.add_child(_pips)
	var plate := Kit.panel(Kit.plate(Kit.PLATE, 10, Vector2(12, 4)))
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.add_child(_stands)
	rows.add_child(plate)
	for node in [trough, _breath, _pips, rows]: node.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _sounds() -> Node:
	if DisplayServer.get_name() == "headless" or not FileAccess.file_exists(BANK + ".json") or not ResourceLoader.exists(VOICES + "bank.gd"): return null
	var bank = load(VOICES + "bank.gd").open(BANK + ".json", BANK + ".bin")
	if not bank: return null
	bank.protect()
	_voices = load(VOICES + "voices.gd").new()
	_cut.add_child(_voices)
	_voices.setup(bank)
	return _voices


# --- the cut-out

func _build(how: Dictionary) -> void:
	_light(how)
	var ground := _matt(how.ground, 0.95)
	_box(Vector3(HALF * 2.0, 1.0, HALF * 2.0), Vector3(0, -0.5, 0), ground)
	# The court lies on the ground and is not felt.
	_box(Vector3(KERB.x * 2.0 - 1.6, 0.01, KERB.y * 2.0 - 1.6), Vector3(0, 0.005, 0), _matt(how.court, 0.55), false)
	_lines(_matt(how.line, 0.6))
	# A kerb to sit on all round, 0.36 m high, and a fence behind it.
	var stone := _matt("c9c5bb", 0.9)
	for side in [-1.0, 1.0]:
		_box(Vector3(KERB.x * 2.0 + 1.6, 0.36, 0.5), Vector3(0, 0.18, side * (KERB.y + 0.55)), stone)
		_box(Vector3(0.5, 0.36, KERB.y * 2.0 + 0.6), Vector3(side * (KERB.x + 0.55), 0.18, 0), stone)
		_wall(Vector3(HALF * 2.0, 6, Host.THICK), Vector3(0, 3, side * (KERB.y + 0.4 + Host.THICK * 0.5)))
		_wall(Vector3(Host.THICK, 6, HALF * 2.0), Vector3(side * (KERB.x + 0.4 + Host.THICK * 0.5), 3, 0))
	_things(how, stone)
	_behind(how)
	_people()


func _light(how: Dictionary) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(how.sun[0], how.sun[1], 0)
	sun.light_color = Color(how.sun[2])
	sun.light_energy = how.sun[3]
	sun.shadow_enabled = menu.settings.quality != "cheap"
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	_cut.add_child(sun)
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(how.sky[0])
	sky.sky_horizon_color = Color(how.sky[1])
	sky.ground_horizon_color = Color(how.sky[1])
	sky.ground_bottom_color = Color(how.ground).darkened(0.4)
	sky.sun_angle_max = 12.0
	var air := Environment.new()
	air.background_mode = Environment.BG_SKY
	air.sky = Sky.new()
	air.sky.sky_material = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	air.ambient_light_energy = how.ambient
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.fog_enabled = true
	air.fog_light_color = Color(how.fog)
	air.fog_density = 0.0035
	air.fog_sky_affect = 0.0
	air.ssao_enabled = not preload("res://web.gd").simple() and menu.settings.quality == "full"
	air.glow_enabled = menu.settings.quality != "cheap"
	air.glow_intensity = 0.35
	air.glow_hdr_threshold = 1.2
	var world := WorldEnvironment.new()
	world.environment = air
	_cut.add_child(world)
	if how.lamps == "": return
	var iron := _matt("2b2f36", 0.5)
	var bulb := _matt(how.lamps, 0.4)
	bulb.emission_enabled = true
	bulb.emission = Color(how.lamps)
	bulb.emission_energy_multiplier = 2.6
	for x in [-1.0, 1.0]: for z in [-1.0, 1.0]:
		var at := Vector3(x * (KERB.x + 1.6), 0, z * (KERB.y + 1.6))
		_box(Vector3(0.14, 6.0, 0.14), at + Vector3.UP * 3.0, iron, false)
		_box(Vector3(0.9, 0.12, 0.3), at + Vector3(-x * 0.4, 6.0, 0), bulb, false)
		var lamp := OmniLight3D.new()
		lamp.position = at + Vector3(-x * 0.5, 5.7, 0)
		lamp.light_color = Color(how.lamps)
		lamp.light_energy = 1.1 if room == "sapphire4" else 3.4
		lamp.omni_range = 17.0
		_cut.add_child(lamp)


func _lines(paint: Material) -> void:
	var x := KERB.x - 1.5
	var z := KERB.y - 1.5
	var line := func(size: Vector2, at: Vector2): _box(Vector3(size.x, 0.012, size.y), Vector3(at.x, 0.006, at.y), paint, false)
	for side in [-1.0, 1.0]:
		line.call(Vector2(x * 2.0, 0.07), Vector2(0, side * z))
		line.call(Vector2(0.07, z * 2.0), Vector2(side * x, 0))
	if room == "sapphire4":
		line.call(Vector2(0.07, z * 2.0), Vector2.ZERO)
		for side in [-1.0, 1.0]:
			# The key of a basketball court.
			line.call(Vector2(5.0, 0.07), Vector2(side * (x - 2.5), -2.45))
			line.call(Vector2(5.0, 0.07), Vector2(side * (x - 2.5), 2.45))
			line.call(Vector2(0.07, 4.9), Vector2(side * (x - 5.0), 0))
	if room in ["sapphire4", "chutam"]:
		var ring := TorusMesh.new()
		ring.inner_radius = 1.77
		ring.outer_radius = 1.84
		ring.rings = 64
		_show(ring, Vector3(0, -0.022, 0), paint)


# What a throw can end at: two benches, a low wall and something tall, not twice in the same place.
func _things(how: Dictionary, stone: Material) -> void:
	var wood := _matt("8a5a34", 0.7)
	for side in [-1.0, 1.0]:
		var at := Vector3(side * 6.4, 0, -4.6 * side)
		_box(Vector3(2.0, 0.46, 0.5), at + Vector3.UP * 0.23, wood)
	_box(Vector3(3.4, 0.95, 0.34), Vector3(4.6, 0.475, 5.6), stone)
	match room:
		"sapphire4":
			var iron := _matt("30353d", 0.4)
			for side in [-1.0, 1.0]:
				_box(Vector3(0.2, 3.4, 0.2), Vector3(side * 10.9, 1.7, 0), iron)
				_box(Vector3(0.05, 1.05, 1.8), Vector3(side * 10.35, 3.3, 0), _matt("f6f8fa", 0.3), false)
				var hoop := TorusMesh.new()
				hoop.inner_radius = 0.225
				hoop.outer_radius = 0.25
				_show(hoop, Vector3(side * 10.05, 3.05, 0), _matt("ff6a2b", 0.5))
		"vincom6":
			for side in [-1.0, 1.0]: _parasol(Vector3(side * -7.2, 0, 3.4 * side), "c8332f")
			_box(Vector3(1.4, 0.7, 1.4), Vector3(0, 0.35, -6.2), stone)
			_box(Vector3(1.1, 1.0, 1.1), Vector3(0, 1.0, -6.2), _matt("3f7a3a", 0.95), false)
		"lagoon16":
			for at in [Vector3(-7.6, 0, 3.0), Vector3(7.8, 0, -1.4), Vector3(-3.0, 0, -6.4)]: _parasol(at, "27b7a4")
		"chutam":
			# The lane is two metres wide behind the mat: walls on two sides.
			var plaster := _matt("b08e5e", 0.95)
			_box(Vector3(9.0, 3.6, 0.4), Vector3(-6.5, 1.8, -7.4), plaster)
			_box(Vector3(0.4, 3.6, 7.0), Vector3(-10.4, 1.8, -3.6), plaster)
			_box(Vector3(9.4, 0.18, 1.0), Vector3(-6.5, 3.66, -7.2), _matt("9c4a32", 0.9), false)
			# The heavy bag.
			var bag := CylinderMesh.new()
			bag.top_radius = 0.19
			bag.bottom_radius = 0.19
			bag.height = 1.15
			_show(bag, Vector3(-9.2, 1.35, -5.9), _matt("6d1f1c", 0.6))
			_box(Vector3(0.03, 1.7, 0.03), Vector3(-9.2, 2.7, -5.9), _matt("2b2f36", 0.4), false)


func _parasol(at: Vector3, color: String) -> void:
	_box(Vector3(0.1, 2.5, 0.1), at + Vector3.UP * 1.25, _matt("e8e4da", 0.6))
	var top := CylinderMesh.new()
	top.top_radius = 0.04
	top.bottom_radius = 1.5
	top.height = 0.55
	top.radial_segments = 8
	_show(top, at + Vector3.UP * 2.6, _matt(color, 0.9))


# Towers, a mall or a shore, far enough off to be only a shape.
func _behind(how: Dictionary) -> void:
	if room == "lagoon16":
		var water := _matt("2aa7b8", 0.06)
		water.metallic = 0.3
		_box(Vector3(260, 0.1, 120), Vector3(0, -0.12, -HALF - 60.0), water, false)
		_box(Vector3(260, 0.1, 160), Vector3(0, -0.14, 60.0), _matt(how.ground, 0.95), false)
	else: _box(Vector3(300, 0.1, 300), Vector3(0, -0.12, 0), _matt(how.ground, 0.95), false)
	var random := RandomNumberGenerator.new()
	random.seed = hash(room)
	var night: bool = how.sun[3] < 1.0
	var face := _windows(night)
	for i in 22:
		var turn := TAU * (i + random.randf() * 0.5) / 22.0
		if room == "lagoon16" and cos(turn) < 0.2 and i % 3: continue
		var tall := random.randf_range(38, 92) if room != "vincom6" or i % 4 else 16.0
		if room == "chutam" and i % 5: tall = random.randf_range(5, 11)
		var wide := random.randf_range(14, 24)
		var away := random.randf_range(75, 130) if tall > 14.0 else random.randf_range(30, 48)
		var tower := BoxMesh.new()
		tower.size = Vector3(wide, tall, random.randf_range(12, 18))
		var node := _show(tower, Vector3(sin(turn) * away, tall * 0.5 - 0.2, cos(turn) * away), face)
		node.rotation.y = snappedf(turn, PI * 0.5)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _window_shader: Shader

# Floors and windows by the metre, some of them lit in the evening.
func _windows(night: bool) -> Material:
	if _window_shader == null:
		_window_shader = Shader.new()
		_window_shader.code = preload("res://web.gd").adapt_shader("
shader_type spatial;
uniform float night;
varying vec3 at; varying vec3 out_;
void vertex() { at = VERTEX; out_ = NORMAL; }
void fragment() {
	vec2 q = vec2(abs(out_.x) > 0.5 ? at.z : at.x, at.y) / vec2(3.4, 3.2);
	vec2 cell = floor(q);
	vec2 f = abs(fract(q) - 0.5);
	float soft = clamp(1.6 - fwidth(q.y) * 2.0, 0.0, 1.0);
	float pane = step(f.x, 0.34) * step(f.y, 0.30) * step(abs(out_.y), 0.5);
	float lit = step(0.62, fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5)) * night;
	ALBEDO = mix(vec3(0.72, 0.70, 0.66), vec3(0.16, 0.22, 0.28), mix(0.4, pane, soft));
	EMISSION = vec3(1.0, 0.72, 0.42) * pane * lit * 0.35;
	ROUGHNESS = mix(0.9, 0.25, pane);
}")
	var out := ShaderMaterial.new()
	out.shader = _window_shader
	out.set_shader_parameter("night", float(night))
	return out


# Schoolmates and neighbours behind the fence, who only look. Two draws for each of eight people.
func _people() -> void:
	_onlookers.clear()
	if DisplayServer.get_name() == "headless" or menu.settings.quality == "cheap" or not ResourceLoader.exists(CROWD): return
	var crowd = load(CROWD).new()
	_cut.add_child(crowd)
	if not crowd.open("res://assets/people"):
		crowd.queue_free()
		return
	_crowd = crowd
	if Web.simple():
		for shade in crowd._shades: shade.visible = false
	var kinds: int = mini(4, crowd.people.size()) if Web.simple() else crowd.people.size()
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in 18:
		var side := -1.0 if i % 2 else 1.0
		var at := Vector3(random.randf_range(-10.5, 10.5), 0, side * (KERB.y + random.randf_range(1.6, 3.2)))
		if i % 5 == 0: at = Vector3(side * (KERB.x + random.randf_range(1.6, 2.8)), 0, random.randf_range(-7, 7))
		var clip: String = ["idle", "talk"][i % 2]
		# They look along -Z.
		var who := i % kinds
		_onlookers.append({"who": who, "at": Transform3D(Basis(Vector3.UP, atan2(at.x, at.z) + random.randf_range(-0.3, 0.3)), at), "clip": clip,
			"phase": random.randf(), "long": crowd.seconds(clip, who)})


# Every metre along the kerb, facing the court.
func _seats() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in range(-4, 5):
		for side in [-1.0, 1.0]:
			out.append(Transform3D(Basis(Vector3.UP, 0.0 if side < 0 else PI), Vector3(i * 2.0, 0, side * (KERB.y + 0.02))))
	for i in range(-2, 3):
		for side in [-1.0, 1.0]:
			out.append(Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * (KERB.x + 0.02), 0, i * 2.0)))
	return out


static func _matt(color: String, rough: float) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = Color(color)
	out.roughness = rough
	return out


func _show(mesh: Mesh, at: Vector3, look: Material) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = look
	out.position = at
	_cut.add_child(out)
	return out


func _box(size: Vector3, at: Vector3, look: Material, solid := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_show(mesh, at, look)
	if solid: _solid(size, at, Host.SCENERY)


# Only feet notice it. A look and a camera go through.
func _wall(size: Vector3, at: Vector3) -> void:
	_solid(size, at, Host.EDGE)


func _solid(size: Vector3, at: Vector3, layer: int) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	_cut.add_child(body)
