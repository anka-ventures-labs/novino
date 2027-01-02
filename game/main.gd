extends Node3D
# Hanoi, beginning with Vinhomes Ocean Park. The town, its light and hour, somebody to walk, what every key does, and the parts in place/ that dress it.
#   -- --capture FOLDER [IDS]   draws data/views.json (all, or those named with commas) into FOLDER and leaves. --views FILE takes another list with optional [width, height] size per view, --size 1920x1080 overrides them all
#
# Every part in PARTS is a Node3D script in res://place with
#   func setup(main) -> void              once, before anything is shown. main.town, main.rig, main.place are ready
# and, only if it needs them,
#   func step(dt: float, eye: Vector3)    every drawn frame
#   func lit(sun_height: float)           after every change of the light. sun_height is the sine of its elevation
#   func fill(eye: Vector3)               everything near, at once, for a picture
#   func in_the_way() -> Array            who is in the road, as streets/traffic.gd wants it
#   func view(row: Dictionary)            before a picture: what else its row in views.json asks for
# `-- --parts ground,green` starts with only those.
# A part draws one kind of thing and never reaches into another. What two of them need is here: town, traffic, ride, rig, walker, camera.

const Rig := preload("res://addons/anka_world/lighting/light_rig.gd")
const Clock := preload("res://addons/anka_world/lighting/clock.gd")
const Rain := preload("res://addons/anka_world/weather/rain.gd")
const Wet := preload("res://addons/anka_world/weather/wet.gd")
const Walker := preload("res://addons/anka_world/walking/walker.gd")
const Town := preload("res://addons/anka_world/streets/town.gd")
const Threads := preload("res://addons/anka_world/threads.gd")
const Traffic := preload("res://addons/anka_world/streets/traffic.gd")
const Ride := preload("res://addons/anka_world/streets/ride.gd")
const Keep := preload("res://addons/anka_world/interface/keep.gd")
const Panel_ := preload("res://addons/anka_world/display/panel.gd")
const Frame := preload("res://addons/anka_world/lab/frame.gd")
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Rehearsal := preload("res://addons/anka_world/display/rehearsal.gd")
const Web := preload("res://web.gd")
const Hud := preload("place/hud.gd")
const PARTS := ["finish", "garage", "ground", "landmarks", "furniture", "life", "driving", "shoulder", "faces", "sound", "early"]
const WALK := 1.35
const RUN := 3.4
## Metres around a jump within which nothing may appear afterwards.
const NEAR := 300.0
## Seconds that a saved game's neighbourhood may take behind the curtain. What is not there by then comes in while one plays.
const LATEST := 15.0
# Saves of the first days, before interface/keep.gd.
const OLD_SAVE := "user://hanoi-1.json"

var place: Dictionary
var clock: Clock
var hour: float:
	get: return clock.hour
	set(to): clock.hour = to
var yaw := 0.0
var pitch := 0.0
var rain := 0.0
## A closed sky without rain, 0 to 1, as Hanoi has it for weeks in winter.
var grey := 0.0
var rig: Rig
var drops: Rain
var wet := Wet.new()
var walker := Walker.new()
var camera: Camera3D
var town: Town
const Fences := preload("place/fences.gd")
var fences: Fences
## Everybody who drives. The part `life` puts them there, and the player's car is one of them while it drives itself.
var traffic := Traffic.new()
## The player's car, made by the part `driving`, or null.
var ride: Ride
var hud: Hud
var parts := {}
var capturing := false
var keep: Keep
var saves := "user://hanoi"
# The last save as it was read, with what this place has no use for today.
var kept := {}
## What a test holds down instead of keys: {"move": Vector2, "run": bool, "brake": bool}.
var hands := {}
var _sky := 0.0
var _drawn_in := 0.0
var sandbox
var load_curtain
var load_seconds := 0.0
var latest := LATEST
# The save that is being put in, while only part of it is.
var _incoming := {}
var _timing := OS.get_cmdline_user_args().has("--timing")
var _web_tour_cbs: Array = []
const Arena := preload("res://place/arena.gd")
const Sandbox := preload("res://place/sandbox.gd")
const Altered := preload("res://place/altered.gd")


# Hải Đăng's planted island is missing from the junction in the street
# graph. Bend the through and left movements round it before indexing.
class Roads extends "res://addons/anka_world/streets/network.gd":
	const CENTRE := Vector2(-874.8, -70.1)

	func setup(data: Dictionary) -> void:
		for lane in data.lanes:
			if lane.get("junction") != 1877 or lane.turn == "right": continue
			var p: Array = lane.points
			var a := Vector2(p[0], p[2]) - CENTRE
			var b := Vector2(p[-3], p[-1]) - CENTRE
			if maxf(a.length(), b.length()) > 16: continue
			var arc := fposmod(a.angle() - b.angle(), TAU)
			var count := ceili(arc * 6)
			var points := p.slice(0, 3)
			for i in range(1, count):
				var t := float(i) / count
				var radius := lerpf(10.8, lerpf(a.length(), b.length(), t), pow(2.0 * t - 1, 4))
				var q := CENTRE + Vector2.from_angle(a.angle() - arc * t) * radius
				points.append_array([q.x, 0.0, q.y])
			points.append_array(p.slice(-3))
			lane.points = points
		super(data)


static func practice(args: PackedStringArray) -> String:
	return "" if args.has("--capture") else Arena.wanted(args)


func _mark(stage: String) -> void:
	if _timing: print("boot ", stage, " ", Time.get_ticks_msec(), " ms")


func _ready() -> void:
	_mark("main")
	var args := OS.get_cmdline_user_args()
	var room := practice(args)
	if room:
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		var arena := Arena.new()
		add_child(arena)
		arena.setup()
		arena.full_bar = args.has("--finish")
		arena.play(room)
		return
	capturing = args.has("--capture")
	# Hanoi test scenes and the pinned P0 tree keep their own controls and saves.
	if not capturing and (args.has("--play") or get_tree().current_scene == self) and Sandbox.available():
		sandbox = Sandbox.new()
		if saves == "user://hanoi": saves = "user://novino"
	var title: bool = sandbox != null and DisplayServer.get_name() != "headless"
	# Read the lanes alongside the sky, walls and footing.
	var roads := Roads.new()
	var grounds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fences.BOOK))
	var reading := -1
	if Web.threaded():
		reading = WorkerThreadPool.add_task(func():
			roads.open("res://data/town")
			Fences.clearances(roads, grounds.walls))
	else:
		roads.open("res://data/town")
		Fences.clearances(roads, grounds.walls)
	Web.progress(0.05, 0.15, "roads")
	if title: sandbox._wardrobe.expect(["player", "nam"])
	rig = preload("res://place/rig.gd").new()
	drops = Rain.new()
	town = Town.new()
	camera = Camera3D.new()
	# The car that the player sits in is the largest thing to read. It is read beside all that follows.
	if not sandbox: Ride.Car.ahead("res://assets/cars/" + Altered.id(JSON.parse_string(FileAccess.get_file_as_string("res://data/driving.json")).car))
	place = JSON.parse_string(FileAccess.get_file_as_string("res://data/place.json"))
	clock = Clock.new(place.latitude.value, place.declination.value, place.hour)
	add_child(rig)
	rig.setup(air())
	rig.sun.shadow_enabled = true
	# Two shadow maps in place of four: everything near stands in each of them and is drawn again. The first ends after 38 m as before, the second at the
	# end of the street, beyond which only towers would throw a shadow that anybody sees.
	rig.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	rig.sun.directional_shadow_max_distance = 260.0
	rig.sun.directional_shadow_split_1 = 0.146
	var world := WorldEnvironment.new()
	world.environment = rig.environment
	# Lamps, light strips and the sun on glass spill a little in any lens.
	rig.environment.glow_enabled = true
	rig.environment.glow_intensity = 0.45
	rig.environment.glow_hdr_threshold = 1.1
	rig.environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	# Lakes mirror the towers behind them. What the picture does not hold is mirrored as sky.
	rig.environment.ssr_enabled = not Web.simple()
	rig.environment.ssr_max_steps = 96
	rig.environment.ssr_depth_tolerance = 1.5
	rig.environment.ssr_fade_in = 0.05
	rig.environment.ssr_fade_out = 1.0
	add_child(world)
	add_child(drops)
	# More drops than usual, and longer ones: drawn with half of the lines, most thin ones were lost.
	drops.setup(null, 4200)
	drops.drops.set_shader_parameter("shutter", 0.032)
	add_child(town)
	_mark("light")
	# Four sections by four are one mesh for each finish, and all level ground is one: see place/ground.gd.
	town.block = 256.0
	town.reach = 900.0
	town.open("res://data/town")
	Web.defer_town(town)
	_mark("town")
	# Lamp posts, benches, signs and trunks, for feet and wheels: tools/furniture.py.
	var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
	town.footing.furnish(solids.boxes, solids.rounds)
	fences = Fences.new(town.footing, grounds.walls)
	_mark("solids")
	if reading >= 0: Threads.finish(reading)
	Web.progress(0.25, 0.45, "town")
	# Newer Footing can reuse the same network to find the nearest street.
	if town.footing.has_method("set_network"): town.footing.call("set_network", roads)
	traffic.setup(roads, int(place.get("seed", 7)))
	_mark("traffic")
	traffic.ground = town.footing
	traffic.unseen = unseen
	walker.setup(town.footing)
	var start: Vector3 = town.footing.standing(vector(place.start.at))
	if fences: fences.yards()
	if not start.is_finite():
		push_error("Nobody can stand anywhere near the start")
		start = Vector3.ZERO
	walker.place(start)
	yaw = place.start.yaw
	camera.fov = 62.0
	camera.near = 0.05
	camera.far = 6000.0
	add_child(camera)
	hud = Hud.new()
	add_child(hud)
	var wanted: PackedStringArray = args[args.find("--parts") + 1].split(",") if args.has("--parts") else PackedStringArray(PARTS)
	# Life builds its crowd and fleet off the tree. Join before attaching either.
	var life: Node3D
	var bringing := -1
	if title and wanted.has("life") and ResourceLoader.exists("res://place/life.gd") and Web.threaded():
		life = load("res://place/life.gd").new()
		bringing = Threads.loading(life.read.bind(traffic))
	var part_idx := 0
	for name in PARTS:
		if not wanted.has(name) or not ResourceLoader.exists("res://place/%s.gd" % name): continue
		if name == "life" and bringing >= 0: Threads.finish(bringing)
		var part: Node3D = life if name == "life" and life else load("res://place/%s.gd" % name).new()
		part.name = name
		parts[name] = part
		add_child(part)
		part.setup(self)
		_mark(name)
		part_idx += 1
		Web.progress(0.45 + 0.35 * float(part_idx) / float(PARTS.size()), minf(0.85, 0.45 + 0.35 * float(part_idx + 1) / float(PARTS.size())), name)
		# The ground was the last to say what the town leaves out: from here on its sections can be read.
		if name == "ground": town.ahead(vector(preload("res://place/vista.gd").VIEWS.title.from) if title else start)
	if sandbox: sandbox.bind_keys(hud)
	hud.setup(self)
	_mark("hud")
	light()
	if capturing:
		# A picture stands still. Nothing else may stop the game: it can also be played where no window draws it.
		set_process(false)
		var at := args.find("--capture")
		var ids: String = args[at + 2] if args.size() > at + 2 and not args[at + 2].begins_with("--") else "all"
		capture.call_deferred(args[at + 1], PackedStringArray() if ids == "all" else ids.split(","))
		return
	keep = Web.make_keep(saves)
	keep.every = 20.0
	if sandbox:
		add_child(sandbox)
		sandbox.setup(self)
		if DisplayServer.get_name() != "headless" or args.has("--test-fade"):
			var cover := CanvasLayer.new()
			cover.layer = 100
			add_child(cover)
			load_curtain = preload("res://addons/anka_world/interface/curtain.gd").new()
			cover.add_child(load_curtain)
	_mark("sandbox")
	var last := keep.read("auto", {} if sandbox else snapshot())
	if keep.trouble: hud.say(hud.loc.saving(keep.trouble))
	if last or not sandbox: restore(Web.prepare_boot_save(last) if last else older())
	look_out(0.0)
	_mark("restore")
	# The title opens at the pier. Keep the same first traffic and pedestrians, but build the street meshes only where the camera is.
	if not title: fill(camera.position)
	elif parts.has("life"): parts.life.fill(camera.position)
	_mark("fill")
	Panel_.fit(get_window(), Vector2i(1280, 720))
	get_window().size_changed.connect(lines)
	lines()
	if sandbox:
		sandbox.title(not last.is_empty())
		if title:
			sandbox.present(0.0)
			_mark("pier")
			if _timing: RenderingServer.frame_post_draw.connect(_mark.bind("drawn"), CONNECT_ONE_SHOT)
			if Web.in_browser(): _web_warm_up()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if Web.in_browser(): _web_warm_up()
	Web.on_page_hide(autosave)
	Web.attach_harness(self)
	if Web.in_browser(): _attach_web_tour()


## Browser-only warming up behind #wait so street fronts, weather, night, lobby, hair and fight
## shaders claim pre-linked programs (or compile in parallel) before the curtain lifts.
func _web_warm_up() -> void:
	Web.progress(0.95, 1.0)
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var eye_cam := get_viewport().get_camera_3d()
	var eye := eye_cam.global_position if eye_cam else camera.global_position
	var basis := eye_cam.global_basis if eye_cam else camera.global_basis
	if parts.has("finish") and parts.finish.fronts and parts.finish.fronts.has_method("rehearse"):
		await parts.finish.fronts.rehearse(eye - basis.z * 3.0)
		if not is_inside_tree(): return
	var items: Array = []
	if drops and drops.drops: items.append(drops.drops)
	if parts.has("ground"):
		if parts.ground.spray and parts.ground.spray.look: items.append(parts.ground.spray.look)
		if parts.ground.beams and parts.ground.beams._look: items.append(parts.ground.beams._look)
	if parts.has("furniture"):
		if parts.furniture._halo: items.append(parts.furniture._halo)
		if parts.furniture.lamps and parts.furniture.lamps._look: items.append(parts.furniture.lamps._look)
	if parts.has("finish") and parts.finish.tufts and not parts.finish.tufts.looks.is_empty():
		items.append(parts.finish.tufts.looks[0])
	if ResourceLoader.exists("res://place/taught.gd"):
		var taught := load("res://place/taught.gd")
		if taught.flash(): items.append(taught.flash())
		if taught.trail(): items.append(taught.trail())
	for path: String in ["res://place/people/hair.gdshader", "res://place/people/hair_far.gdshader", "res://place/lobby.gdshader", "res://place/pane.gdshader"]:
		if ResourceLoader.exists(path): items.append(load(path))
	if not items.is_empty():
		await Rehearsal.materials(self, items, eye, {"basis": basis, "spot_light": true, "omni_light": true, "frames": 3})
		if not is_inside_tree(): return
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	Web.ready()
	JavaScriptBridge.eval("window.curtain = 'open'; if (!window.atumAheadRecord) window.atumAhead?.seen?.()")


## Opt-in ?harness=1 tour hooks used only by tools/web_programs.mjs to exercise cutscenes, touch, custom and workshop.
func _attach_web_tour() -> void:
	if not sandbox: return
	var api: Variant = JavaScriptBridge.eval("window.novino || null")
	if not api is JavaScriptObject: return
	_web_tour_cbs.clear()
	var reg := func(id: String, fn: Callable) -> void:
		var cb := JavaScriptBridge.create_callback(fn)
		_web_tour_cbs.append(cb)
		api[id] = cb
	reg.call("scene", func(args):
		var id := str(args[0]) if args.size() > 0 else ""
		var ending := str(args[1]) if args.size() > 1 else ""
		if id.is_empty():
			sandbox.scenes.abort()
			api._last = "aborted"
			return
		if sandbox.arena.state != "": sandbox.arena.to_menu()
		sandbox.menu.visible = false
		sandbox.vista.leave()
		sandbox.scenes.abort()
		sandbox.started = true
		sandbox._been = true
		set_process(true)
		set_physics_process(true)
		for way in ["broadcast", "pier_clean", "deal"]: sandbox.story.line.facts.erase("finale." + way)
		if not ending.is_empty(): sandbox.story.line.set_fact("finale." + ending)
		api._last = "ok" if sandbox.scenes.play({"id": id}, {"fine": 200000}) else "missing")
	reg.call("touch", func(args):
		var on := bool(args[0]) if args.size() > 0 else true
		sandbox.fingers.keys._set_device("touch" if on else "keyboard")
		api._last = "ok")
	reg.call("custom", func(args):
		var on := bool(args[0]) if args.size() > 0 else true
		sandbox.menu.open("custom" if on else "title")
		api._last = "ok")
	reg.call("workshop", func(args):
		var on := bool(args[0]) if args.size() > 0 else true
		if on: sandbox.workshop.screen.open(sandbox.workshop.saved, {})
		else: sandbox.workshop.screen.close()
		api._last = "ok")


## A Mac's window has four times the pixels that one thinks. In middle and cheap quality the town is drawn with at most so many lines and made larger, the
## writing over it is not. `-- --middle --every-line` draws every line of the window.
##
## Making one picture of 720 lines larger can only guess at edges: windows and lettering across the street came out as if painted. Where the machine has MetalFX,
## each frame is drawn a fraction of a point aside instead, and the last frames together give the finer one. That smooths edges too, so nothing else has to.
## `-- --one-picture` guesses as before, to compare.
func lines() -> void:
	var finish = parts.finish.finish if parts.has("finish") else null
	if not finish or OS.get_cmdline_user_args().has("--every-line"): return
	# Seen in a browser elsewhere, the place is drawn into a view that has a size of its own, and not into this window.
	if get_viewport() != get_window(): return
	# On a dense screen Panel_.fit() may already draw fewer lines than that. A level for weaker hardware must never draw more than the full one.
	var window := get_window()
	if not window.has_meta("panel"): window.set_meta("panel", {"mode": window.scaling_3d_mode, "scale": window.scaling_3d_scale})
	var panel: Dictionary = window.get_meta("panel")
	var most := 900.0 if finish.cheap else 1080.0 if finish.middle else INF
	var share := clampf(most / maxf(window.size.y, 1.0), 0.5, 1.0)
	var up_mode := Viewport.SCALING_3D_MODE_BILINEAR if Web.simple() else Viewport.SCALING_3D_MODE_FSR
	window.scaling_3d_mode = up_mode if share < panel.scale else panel.mode
	window.scaling_3d_scale = minf(share, panel.scale)
	if Web.simple(): return
	var device := RenderingServer.get_rendering_device()
	if finish.cheap or window.scaling_3d_scale >= 1.0 or OS.get_cmdline_user_args().has("--one-picture") or not device or not device.has_feature(RenderingDevice.SUPPORTS_METALFX_TEMPORAL): return
	window.msaa_3d = Viewport.MSAA_DISABLED
	window.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
	# After that everything has all points of the window. A lens' spill is soft and needs no fine drawing.
	RenderingServer.environment_glow_set_use_bicubic_upscale(false)
	# Fewer lines than half would pay for it, but MetalFX then leaves a row of dots along every edge.


## What the sky and the distance are made of, from data/place.json.
func air() -> Dictionary:
	var said: Dictionary = place.air
	var over: Vector3 = vector(said.glow.value)
	var grey_light: Vector3 = vector(said.grey.value)
	return {"distance": 1.0, "even_sky": true, "overcast_tint": Color(grey_light.x, grey_light.y, grey_light.z), "land": vector(said.land.value), "night_glow": Color(over.x, over.y, over.z), "atmosphere": {"scattering": 2, "aerosol_depth": said.depth.value, "aerosol_angstrom": said.angstrom.value, "aerosol_albedo": said.albedo.value,
		"mie_anisotropy": said.asymmetry.value, "mie_height": said.height.value, "ground": vector(said.land.value)}}


static func vector(v: Array) -> Vector3:
	return Vector3(v[0], v[1], v[2])


## Whether nobody would see something appear there.
func unseen(at: Vector3) -> bool:
	var far := at.distance_to(camera.global_position)
	return far > 330.0 or (far > 60.0 and not camera.is_position_in_frustum(at + Vector3.UP))


func light() -> void:
	rig.sun_direction = clock.sun()
	rig.cover = clampf(maxf(rain * 2.0, grey), 0.0, 1.0)
	rig.toward = -camera.global_basis.z
	# Under a closed sky by day nothing is brighter than the sky, so white may lie lower and there is a little more light: walls and road come up, the dark stays. In the sun, from the last light on and by night all is as usual.
	var how: Dictionary = parts.finish.finish.how if parts.has("finish") else {}
	var sky: Dictionary = how.get("sky", {})
	var by_day := smoothstep(0.1, 0.35, rig.sun_direction.y)
	if sky.has("closed_gain"): rig.profile.overcast_gain = float(sky.overcast) * lerpf(1.0, float(sky.closed_gain), by_day)
	rig.closed_white = float(sky.get("closed_white", 0.0))
	rig.update_light()
	rig.update_sky()
	for part in parts.values():
		if part.has_method("lit"): part.lit(rig.sun_direction.y)


func fill(eye: Vector3) -> void:
	town.fill(eye)
	for part in parts.values():
		if part.has_method("fill"): part.fill(eye)


## Where one stands at a place that the story's data names. tests/test_fences.gd walks out of all of them to a street, so nobody has to look for the way
## again while the game runs: that is 30 to 150 ms.
func stands_at(at: Vector3, radius := 0.184, step := 0.2) -> Vector3:
	return Vector3(at.x, town.footing.floor_height_at(at), at.z) if town.footing.room(at, radius) else town.footing.standing(at, radius, step)


## After a jump that no card and no cut hides. What stands near is there in the first picture of it, and the distance comes in while one looks.
func arrive(at: Vector3) -> void:
	if town.complete_near(at, NEAR): return
	if town.has_method("fill_near"): town.fill_near(at, NEAR)
	else: town.fill(at)
	for part in parts.values():
		if part.has_method("fill"): part.fill(at)


func state() -> String:
	return "car" if ride and ride.seated else "foot"


## What a key does, by its name in place/hud.gd. What the parts do themselves they are asked for first.
func act(id: String) -> void:
	if load_curtain and load_curtain.busy: return
	if sandbox and sandbox.act(id): return
	if id == "view" and state() == "foot":
		if parts.has("shoulder"): parts.shoulder.first = not parts.shoulder.first
		return
	for part in parts.values():
		if part.has_method("act") and part.act(id): return
	match id:
		"later", "hour_later":
			clock.hour = fmod(clock.hour + (0.25 if id == "later" else 1.0), 24.0)
			light()
		"save": hud.say(hud.loc.t("car.saved") if keep.write("hand", snapshot()) else hud.loc.saving(keep.trouble))
		"load":
			var from := keep.read("hand", {} if sandbox else snapshot())
			if not from:
				hud.say(hud.loc.saving(keep.trouble) if keep.trouble else hud.loc.t("car.nothing_saved"))
			elif load_curtain:
				# Start reading during the fade. ahead waits for any old job,
				# so defer this if a street is still being read.
				if town._task < 0:
					var target: Vector3 = from.ride.pose.origin if from.ride.get("seated", false) else from.at
					town.ahead(target, NEAR)
				load_curtain.across(_load_hand.bind(from))
			else: _load_hand(from)


# While the curtain is opaque, let each loader read the next section on
# its worker. Only gather the finished fronts once, with the new camera.
# False if something was not ready in time.
func _neighbourhood(at: Vector3) -> bool:
	var finish = parts.get("finish")
	var life = parts.get("life")
	# Nearby town blocks can already be present on a short hop while
	# their doors, trees and traffic are still outside their own ranges.
	var streets := not town.complete_near(at, NEAR)
	var reach := town.reach
	var end := Time.get_ticks_msec() + int(latest * 1000.0)
	var late := false
	if streets: town.reach = minf(NEAR, reach)
	while true:
		var until := Time.get_ticks_usec() + 16000
		if streets:
			town.follow(at)
			streets = not town.complete_near(at, NEAR)
		var left := streets
		if finish and finish.finish.how:
			finish.fronts._step(at)
			var near = finish.finish.near
			if near.is_inside_tree(): near.follow(at)
			left = left or finish.fronts._task >= 0 or near._task >= 0
		if life:
			life.parked.follow(at)
			while life.parked._new and Time.get_ticks_usec() < until: life.parked.follow(at)
			left = left or life.parked._new
		if not left: break
		if Time.get_ticks_msec() >= end:
			late = true
			break
		await get_tree().process_frame
	if town.reach != reach: town.reach = reach
	# The fills below wait for whatever is still being read, and that is what did not come.
	if late:
		push_warning("The neighbourhood was not ready after %.0f s" % latest)
		return false
	await get_tree().process_frame
	# Gather the finished fronts separately from the lights and greenery.
	if finish and finish.finish.how:
		finish.fronts.follow(at)
		await get_tree().process_frame
	var until := Time.get_ticks_usec() + 16000
	for part in parts.values():
		if part == life: await life.arrival(at)
		elif part.has_method("fill"): part.fill(at)
		if Time.get_ticks_usec() >= until:
			await get_tree().process_frame
			until = Time.get_ticks_usec() + 16000
	return true


func _load_hand(from: Dictionary) -> void:
	# Let the opaque frame reach the screen before filling the new neighbourhood.
	if load_curtain and DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	var before := Time.get_ticks_usec()
	if load_curtain:
		if Web.in_browser(): JavaScriptBridge.eval("window.curtain = 'shut'")
		await get_tree().process_frame
		var viewport := get_viewport()
		var disabled := viewport.disable_3d
		viewport.disable_3d = true
		# A browser load can still be cancelled while its files are arriving.
		# Until then pagehide must save the game that is actually being played.
		if not await Web.ensure_for_save(from, self):
			viewport.disable_3d = disabled
			if Web.in_browser(): JavaScriptBridge.eval("window.curtain = 'open'")
			return
		_incoming = from
		Web.clear_pending_save()
		await restore(from, true)
		_incoming = {}
		await get_tree().process_frame
		look_out(0.0)
		await _neighbourhood(ride.car.position if ride and ride.seated else walker.body)
		viewport.disable_3d = disabled
		if Web.in_browser(): JavaScriptBridge.eval("window.curtain = 'open'")
	else:
		restore(from)
		arrive(ride.car.position if ride and ride.seated else walker.body)
		look_out(0.0)
	load_seconds = (Time.get_ticks_usec() - before) / 1e6
	hud.say(hud.loc.saving(keep.trouble) if keep.trouble else hud.loc.t("car.loaded"))


func _unhandled_input(event: InputEvent) -> void:
	if load_curtain and load_curtain.busy: return
	if sandbox and sandbox.blocked(): return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0025
		pitch = clampf(pitch - event.relative.y * 0.0025, -1.4, 1.4)
	elif event is InputEventMouseButton and not hud.dial.visible and not hud.keys.using_touch(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"): Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(dt: float) -> void:
	if load_curtain and load_curtain.busy: return
	if sandbox and not sandbox.blocked():
		think(dt)
		sandbox.tick(dt)


func _process(dt: float) -> void:
	if load_curtain and load_curtain.busy: return
	Web.step_volumes(dt, self)
	if sandbox and sandbox.blocked():
		sandbox.present(dt)
		return
	advance(dt)


## One frame of the whole place. Tests call it with their own time.
func advance(dt: float) -> void:
	if not sandbox: clock.step(dt)
	_sky += dt
	wet.step(dt, rain)
	if _sky > 0.25:
		_sky = 0.0
		light()
	if not sandbox: think(dt)
	look_out(dt)
	draw_in(dt)
	seen_from(dt, camera)
	hud.show_now(dt)
	if sandbox: sandbox.layout()
	if keep and hands.is_empty() and not keep.tick(dt, snapshot): hud.say(hud.loc.saving(keep.trouble))


## Out of a tree's crown, towards whom the camera is behind. Street trees stand every eight metres: whoever runs or drives past them keeps the usual
## distance, and it never changes at once, or the view would lunge at each trunk.
func draw_in(dt: float) -> void:
	if not sandbox or not parts.has("finish"): return
	var driven: bool = ride and ride.seated
	if sandbox.falling() or not (ride.outside and ride.view != "hood" if driven else parts.has("shoulder") and parts.shoulder.sees()):
		_drawn_in = 0.0
		return
	var calm := 1.0 - (smoothstep(0.5, 4.0, absf(ride.driver.speed())) if driven else smoothstep(WALK, RUN, walker.stride.velocity.length()))
	_drawn_in = lerpf(_drawn_in, parts.finish.pits.covered(camera.position) * calm, 1.0 - exp(-2.5 * dt))
	var middle: Vector3 = (ride.car.position if driven else walker.body) + Vector3.UP * 1.25
	var keeps: float = ride._half.y + 2.0 if driven else 1.45
	camera.position = camera.position.move_toward(middle, maxf(0.0, camera.position.distance_to(middle) - keeps) * _drawn_in)


## The place as it is seen by the player's camera, or by that of a scene or a fight.
func seen_from(dt: float, eye: Camera3D) -> void:
	rig.toward = -eye.global_basis.z
	rig.update_light()
	town.follow(eye.global_position)
	for part in parts.values():
		if part.has_method("step"): part.step(dt, eye.global_position)
	drops.sync(dt, eye.global_position, rain, maxf(rig.day, 0.5))


## Whoever walks and drives, without any picture.
func think(dt: float) -> void:
	for part in parts.values():
		if part.has_method("think"): part.think(dt, camera.position)
	var wish: Vector2 = hands.get("move", Vector2.ZERO) if hands else (hud.keys.way("move", state()) + hud.keys.way("arrows", state())).clamp(-Vector2.ONE, Vector2.ONE)
	if not hands and state() == "car": wish = hud.keys.drives(wish)
	if not ride:
		traffic.step(dt, on_the_road())
	if ride: ride.step(dt, wish if ride.seated else Vector2.ZERO, ride.seated and (hands.get("brake", false) if hands else hud.keys.held("brake", "car")), rain, walker.body, on_the_road())
	if sandbox and parts.has("driving"): parts.driving.after_motion(dt)
	if state() == "foot" and not (sandbox and sandbox.falling()): walker.step(dt, wish, yaw, RUN if (hands.get("run", false) if hands else hud.keys.held("run", "foot")) else WALK)
	if parts.has("shoulder"): parts.shoulder.walk(dt)


## The camera where the eye is.
func look_out(dt: float) -> void:
	if sandbox and sandbox.falling(): return
	if parts.has("shoulder") and parts.shoulder.sees():
		var over: Transform3D = parts.shoulder.eye(dt)
		# Out of a car the view comes over to the shoulder, not to the eyes.
		if ride and ride._out < 0.75 and parts.has("driving"): over = ride.walk_out(dt, parts.driving._seen, over)
		camera.global_transform = over
		camera.fov = 62.0
		return
	if parts.has("driving") and parts.driving.look(dt): return
	camera.position = walker.eye(yaw)
	camera.rotation = Vector3(pitch, yaw, 0)
	camera.fov = 62.0


## Who is not one of the traffic and must be waited for. The player and the player's car are known to ride.gd.
func on_the_road() -> Array:
	var road := []
	if not ride: road.append({"at": walker.body, "radius": 0.4, "velocity": walker.stride.velocity})
	for part in parts.values():
		if part.has_method("in_the_way"): road.append_array(part.in_the_way())
	return road


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: autosave()


func autosave() -> void:
	# Whoever closes the window while a saved game is being put in goes on with that one, and not with half of each.
	if keep and (not sandbox or sandbox.started): keep.write("auto", _incoming if _incoming else snapshot())


func snapshot() -> Dictionary:
	var save := kept.merged({"fenced": true, "hour": clock.hour, "held": clock.held, "rain": rain, "at": walker.body, "yaw": yaw, "ride": ride.state() if ride else kept.get("ride", {}),
		"trip": parts.driving.trip() if parts.has("driving") else kept.get("trip", {})}, true)
	if sandbox: save.novino = sandbox.snapshot()
	if parts.has("shoulder"): save.first_person = parts.shoulder.first
	return Web.merge_pending_save(save)


func restore(from: Dictionary, spread := false) -> void:
	if from.is_empty(): return
	# A game from before the parody vehicles names the engine's own.
	from = Altered.all(from)
	# Cancel the old scene, fall and mission parking before installing the saved
	# clock, walker and Ride returns. Their cleanup belongs to the outgoing game.
	if sandbox: sandbox.restore(from.get("novino", {}))
	if parts.has("lobby"): parts.lobby.restore(from.at)
	kept = from
	clock.hour = from.hour
	clock.held = from.get("held", false)
	rain = from.get("rain", 0.0)
	yaw = from.yaw
	if spread: await get_tree().process_frame
	if ride:
		var vehicle: Dictionary = from.ride
		# A parked vehicle that hasn't changed already has its body, paint
		# and plates. Restore the pose and clearance without rebuilding it.
		if spread and not ride.seated and ride.folder and not ride._returned and vehicle == ride.state():
			vehicle = vehicle.duplicate()
			vehicle.erase("folder")
		ride.restore(vehicle, from.at)
	if spread: await get_tree().process_frame
	# A save from before the fences can be in a perfectly empty but sealed
	# yard. Check for a route to a public street once, on migration.
	var old: bool = fences != null and not from.get("fenced", false)
	if old and ride and ride.folder:
		var own: Dictionary = town.footing.bodies
		town.footing.bodies = {}
		var trapped := not town.footing.gets_out(ride.car.position, walker.radius, walker.step_height, {})
		town.footing.bodies = own
		if trapped:
			ride.driver.rescue()
			ride.set_down(ride.driver.pose)
			ride._solid(from.at)
	if state() == "foot":
		var at: Vector3 = from.at if not old and town.footing.room(from.at) else town.footing.standing(from.at)
		if not at.is_finite() and old: at = town.footing.standing(vector(place.start.at))
		if at.is_finite(): walker.place(at)
	if parts.has("driving"): parts.driving.resume(from.get("trip", {}))
	if parts.has("shoulder"):
		parts.shoulder.first = from.get("first_person", false)
		parts.shoulder.resume()
	light()


# What the first days of this place kept, once.
func older() -> Dictionary:
	if not FileAccess.file_exists(OLD_SAVE): return {}
	var read := JSON.new()
	if read.parse(FileAccess.get_file_as_string(OLD_SAVE)) != OK or not read.data is Dictionary: return {}
	var was: Dictionary = read.data
	if was.get("version") != 1.0 or not was.has_all(["car", "at_wheel", "feet", "yaw", "hour", "seat", "to"]) or was.car.size() != 3 or was.feet.size() != 3: return {}
	return {"hour": was.hour, "yaw": was.yaw, "at": vector(was.feet), "ride": {"pose": Transform3D(Basis(Vector3.UP, was.car[2]), Vector3(was.car[0], 0, was.car[1])), "seated": was.at_wheel, "outside": was.seat == "chase", "bonnet": was.seat == "hood"},
		"trip": {"to": was.to, "itself": false, "lamps": int(was.get("lamps", 0))}}


func capture(folder: String, only: PackedStringArray) -> void:
	if DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(folder):
		push_error("Capture needs a graphics device and a folder that exists")
		get_tree().quit(1)
		return
	hud.visible = false
	var target := Capture.attach(get_window())
	remove_child(camera)
	target.add_child(camera)
	var args := OS.get_cmdline_user_args()
	if args.has("--size"): target.size = Vector2i(int(args[args.find("--size") + 1].get_slice("x", 0)), int(args[args.find("--size") + 1].get_slice("x", 1)))
	var usual := target.size
	camera.current = true
	var records := {}
	var list: String = args[args.find("--views") + 1] if args.has("--views") else "res://data/views.json"
	var views = JSON.parse_string(FileAccess.get_file_as_string(list))
	var fronts = parts.finish.fronts if parts.has("finish") else null
	for i in 300:
		if not fronts or not fronts.has_method("named") or fronts.named(): break
		await get_tree().process_frame
	for view in views.views if views is Dictionary else views:
		if only.size() and not only.has(view.id): continue
		# Keep a calibrated lens and the source aspect even in a mixed list of studies.
		if not args.has("--size"):
			var size: Array = view.get("size", [usual.x, usual.y])
			if size.size() != 2 or mini(int(size[0]), int(size[1])) < 1 or maxi(int(size[0]), int(size[1])) > 8192:
				push_error("Invalid capture size for " + view.id)
				get_tree().quit(1)
				return
			target.size = Vector2i(int(size[0]), int(size[1]))
		show_view(view)
		# A still, unlike play, can wait for the local wardrobe after moving to each camera.
		if parts.has("life"):
			var guests = parts.life.visitors
			guests.step(0.0, camera.position)
			while guests.loading:
				await get_tree().process_frame
				guests.step(0.0, camera.position)
		# After a jump in time the sky's light takes some frames to come round. That needs no town, which takes long to draw. A car mirrors one.
		for i in 12:
			for node: Node3D in [town] + parts.values(): node.visible = i > 8 or view.has("car")
			light()
			drops.sync(1 / 60.0, camera.global_position, rain, maxf(rig.day, 0.5))
			await Capture.draw(get_tree())
		# What paint mirrors is taken face by face, and until all of it is there cars mirror the sky alone.
		var mirror = parts.finish.finish.mirror if parts.has("finish") else null
		if mirror and mirror.has_method("whole"):
			for i in 40:
				if mirror.whole(): break
				await Capture.draw(get_tree())
		var image := target.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		if image.get_size() != target.size or image.save_png(folder.path_join(view.id + ".png")) != OK:
			push_error("Could not save the requested frame for " + view.id)
			get_tree().quit(1)
			return
		records[view.id] = {"hour": view.hour, "lab": Frame.camera_record(camera, image)}
		print("view ", view.id)
	FileAccess.open(folder.path_join("metrics.json"), FileAccess.WRITE).store_string(JSON.stringify(records, "  "))
	print("%d views in %s" % [records.size(), folder])
	get_tree().quit()


## A row of views.json as a scene, but for the light, which needs a few frames.
func show_view(view: Dictionary) -> void:
	clock.hour = view.hour
	rain = view.get("rain", 0.0)
	grey = view.get("grey", 0.0)
	wet.step(1.0, rain, true)
	light()
	# A camera solved from a photograph leans a little: `up`.
	if view.has("at"): camera.look_at_from_position(vector(view.at), vector(view.look), vector(view.up) if view.has("up") else Vector3.UP)
	camera.fov = view.get("fov", 62.0)
	for part in parts.values():
		if part.has_method("view"): part.view(view)
	fill(camera.position)
