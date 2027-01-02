extends RefCounted
## Everything by which the browser (Web / WebGL 2 / Compatibility) differs from desktop Forward+.
## Keep every browser or simple-renderer decision behind this file so Forward+ stays untouched.

const Simple := preload("res://addons/anka_world/display/simple.gd")
const _GLYPH_FALLBACKS := {"◀": "<", "▶": ">", "↔": "—", "★": "*"}

static var _browser := OS.has_feature("web")
static var _simple := RenderingServer.get_current_rendering_method() == "gl_compatibility"
static var _hide_cb: Variant = null
static var _boot_marks := {}
static var _harness_cbs: Array = []
static var _main: Node = null
static var _saved_glass := []
static var _skip_mat: ShaderMaterial = null
static var _harness_want := -1


## True when running inside a web browser export.
static func in_browser() -> bool:
	return _browser


## True when using Godot's Compatibility (WebGL 2 / OpenGL ES 3) renderer.
static func simple() -> bool:
	return _simple


## True when background worker threads really run off the main thread.
## Our Web export is single-threaded, so WorkerThreadPool tasks would block the main thread.
static func threaded() -> bool:
	return not _browser


## Desktop apps can quit to the OS; a browser tab stays open.
static func can_quit() -> bool:
	return not _browser


## True when the game should begin in touch mode (native mobile, phone/tablet browser, or mobile web build).
static func starts_with_touch() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"): return true
	if not _browser: return false
	if DisplayServer.is_touchscreen_available() and bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true)): return true
	return bool(JavaScriptBridge.eval("Boolean(window.atumMobile || window.novinoMobile)", true))


## Convert a runtime-authored spatial/sky shader for Compatibility; no-op in Forward+.
static func adapt_shader(code: String) -> String:
	return Simple.adapt(code) if _simple else code


## Apply text replacements to a shader that may already have been turned by display/simple_files.gd.
## Returns "" if any target fails to match, so callers can warn and keep the original shader.
static func patch_shader(code: String, pairs: Array) -> String:
	if not _simple:
		for pair in pairs:
			if not code.contains(pair[0]): return ""
			code = code.replace(pair[0], pair[1])
		return code
	# Workaround for upstream addons/anka_world/planting/lawn.gdshaderinc using textureQueryLod in WebGL 2.
	if code.contains("textureQueryLod(turf, place).x"):
		if not code.contains("smaller.gdshaderinc"):
			code = "#include \"res://addons/anka_world/smaller.gdshaderinc\"\n" + code
		code = code.replace("textureQueryLod(turf, place).x", "ANKA_SMALLER(turf, place)")
	var turned := code.contains(Simple.HELP)
	var pictures: Array = Simple._marked(code, true) if turned else []
	var colours: Array = Simple._marked(code, false) if turned else []
	for pair in pairs:
		var target: String = pair[0]
		var replacement: String = pair[1]
		if code.contains(target):
			code = code.replace(target, _adapt_snippet(replacement, pictures, colours) if turned else replacement)
			continue
		if not turned: return ""
		var adapted_target := _adapt_snippet(target, pictures, colours)
		if code.contains(adapted_target):
			code = code.replace(adapted_target, _adapt_snippet(replacement, pictures, colours))
			continue
		# Handle partial call targets such as "\tvec4 leaf = texture(map, UV, " whose call was wrapped in anka_to_light(...) by an earlier pass.
		var prefix_target := _adapt_prefix(target, pictures)
		if prefix_target != target and code.contains(prefix_target):
			code = code.replace(prefix_target, _adapt_snippet(replacement, pictures, colours))
			continue
		return ""
	if turned and code.contains("ALBEDO = anka_to_screen(ALBEDO);") and not code.contains("EMISSION = anka_to_screen(EMISSION);") and code.contains("EMISSION"):
		code = code.replace("ALBEDO = anka_to_screen(ALBEDO);", "ALBEDO = anka_to_screen(ALBEDO); EMISSION = anka_to_screen(EMISSION);")
	return code


static func _adapt_snippet(snippet: String, pictures: Array, colours: Array) -> String:
	var out := snippet
	for name: String in pictures:
		out = Simple._around(out, Simple.READ % name)
	for name: String in colours:
		out = Simple._named(out, name)
	return out


static func _adapt_prefix(snippet: String, pictures: Array) -> String:
	var out := snippet
	for name: String in pictures:
		var pat := "texture(%s," % name
		if out.contains(pat) and not out.contains("anka_to_light(" + pat):
			out = out.replace(pat, "anka_to_light(" + pat)
	return out


## Replace the four glyphs absent from the bundled font in a browser where no system font fallback exists.
static func safe_text(text: String) -> String:
	if not _browser: return text
	for missing: String in _GLYPH_FALLBACKS:
		if text.contains(missing): text = text.replace(missing, _GLYPH_FALLBACKS[missing])
	return text


## Report startup progress (0..1) to tools/play/web/shell.html.
static func progress(done: float, next: float, stage := "") -> void:
	if not _browser: return
	if stage: _boot_marks[stage] = Time.get_ticks_msec()
	JavaScriptBridge.eval("window.atumProgress?.(%f, %f)" % [done, next])


## Signal tools/play/web/shell.html that the first live title frame is ready.
static func ready() -> void:
	if not _browser: return
	_boot_marks["ready"] = Time.get_ticks_msec()
	JavaScriptBridge.eval("window.atumReady?.()")


## Tell the page which language the player chose so browser-level messages follow it.
static func sync_language(lang: String) -> void:
	if _browser:
		JavaScriptBridge.eval("window.novinoLang?.('%s')" % lang.c_escape())


## Initial language from the browser (saved choice or navigator.language), or "en" on desktop.
static func default_language() -> String:
	if not _browser: return "en"
	var chosen := str(JavaScriptBridge.eval("window.novinoInitialLang || 'en'"))
	return "vi" if chosen == "vi" else "en"


## Flush autosaves when a browser tab is hidden or unloaded.
static func on_page_hide(callback: Callable) -> void:
	if not _browser or _hide_cb != null: return
	_hide_cb = JavaScriptBridge.create_callback(func(_args):
		if callback.is_valid(): callback.call())
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if win:
		win.addEventListener("pagehide", _hide_cb)
		win.addEventListener("beforeunload", _hide_cb)


## Optional inspection/camera/probe bridge for automated verification and benchmarks.
## Enabled only in a browser when the URL query includes harness=1.
static func attach_harness(main: Node) -> void:
	if not _browser: return
	var want := bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('harness') === '1'"))
	if not want: return
	_main = main
	_harness_cbs.clear()
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if not win: return
	var api: Variant = JavaScriptBridge.create_object("Object")
	var reg := func(name: String, fn: Callable) -> void:
		var cb := JavaScriptBridge.create_callback(fn)
		_harness_cbs.append(cb)
		api[name] = cb
	reg.call("state", func(_a): api._state = JSON.stringify(_state()))
	reg.call("view", func(args): api._last = _set_view(str(args[0]) if args.size() > 0 else "{}"))
	reg.call("resumePlay", func(_a): api._last = _resume_play())
	reg.call("goto", func(args): api._last = _goto(str(args[0]) if args.size() > 0 else "{}"))
	reg.call("hide", func(args): api._last = _hide_part(str(args[0]) if args.size() > 0 else "", bool(args[1]) if args.size() > 1 else true))
	reg.call("frontsInfo", func(_a): api._fronts = JSON.stringify(_fronts_info()))
	reg.call("cut", func(args): api._last = load("res://place/web_trim.gd").toggle(_main, str(args[0]) if args.size() > 0 else "", bool(args[1]) if args.size() > 1 else true))
	reg.call("saveNow", func(_a):
		if _main: _main.autosave()
		api._last = "ok")
	reg.call("newGame", func(_a):
		if _main and _main.sandbox:
			_main.sandbox.start_new_game(_main.sandbox.menu.config())
			api._last = "ok"
		else:
			api._last = "no_sandbox")
	reg.call("practice", func(args):
		if _main and _main.sandbox:
			var id := str(args[0]) if args.size() > 0 else "sapphire4"
			_main.sandbox.arena.play(id)
			api._last = "ok"
		else:
			api._last = "no_sandbox")
	win.novino = api


static func _state() -> Dictionary:
	if not is_instance_valid(_main): return {}
	var m := _main
	var vp := m.get_viewport()
	var rid := vp.get_viewport_rid()
	var pos: Vector3 = m.sandbox.position() if m.sandbox else m.walker.body
	var cam := vp.get_camera_3d()
	var cam_pos := cam.global_position if cam else Vector3.ZERO
	return {
		"started": bool(m.sandbox.started) if m.sandbox else true,
		"menuVisible": bool(m.sandbox.menu.visible) if m.sandbox else false,
		"menuPanel": str(m.sandbox.menu.showing()) if m.sandbox else "",
		"lang": str(m.sandbox.loc.language) if m.sandbox else "en",
		"hour": float(m.hour),
		"rain": float(m.rain),
		"grey": float(m.grey),
		"pos": [pos.x, pos.y, pos.z],
		"cam": [cam_pos.x, cam_pos.y, cam_pos.z],
		"yaw": float(m.yaw),
		"pitch": float(m.pitch),
		"mode": str(m.state()),
		"scenePlaying": bool(m.sandbox.scenes.playing()) if m.sandbox else false,
		"curtainBusy": bool(m.load_curtain and m.load_curtain.busy),
		"frontsNamed": bool(m.parts.finish.fronts.named()) if m.parts.has("finish") and m.parts.finish.fronts and m.parts.finish.fronts.has_method("named") else true,
		"fightState": str(m.sandbox.street.state) if m.sandbox else "",
		"arenaState": str(m.sandbox.arena.state) if m.sandbox else "",
		"mission": str(m.sandbox.story.current_step().get("id", "")) if m.sandbox else "",
		"draws": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"tris": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		"shadowDraws": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"shadowTris": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		"vramBytes": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		"staticMemBytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"fps": float(Engine.get_frames_per_second()),
		"bootMarks": _boot_marks,
	}


static func _set_view(json_str: String) -> String:
	if not is_instance_valid(_main): return "no_main"
	var view = JSON.parse_string(json_str)
	if not view is Dictionary: return "bad_json"
	var m := _main
	if m.sandbox:
		if m.sandbox.arena.state != "": m.sandbox.arena.to_menu()
		m.sandbox.menu.visible = false
		m.sandbox.hud.visible = false
		m.sandbox.vista.leave()
		m.sandbox.scenes.abort()
		m.sandbox.street.stop()
	m.hud.visible = false
	m.set_process(false)
	m.set_physics_process(false)
	m.camera.make_current()
	m.show_view(view)
	if m.parts.has("landmarks"): m.parts.landmarks.fill(m.camera.global_position)
	m.light()
	m.drops.sync(1.0 / 60.0, m.camera.global_position, m.rain, maxf(m.rig.day, 0.5))
	return "ok"


static func _resume_play() -> String:
	if not is_instance_valid(_main): return "no_main"
	_main.set_process(true)
	_main.set_physics_process(true)
	if _main.sandbox: _main.sandbox.hud.visible = true
	_main.hud.visible = true
	return "ok"


static func _goto(json_str: String) -> String:
	if not is_instance_valid(_main): return "no_main"
	var req = JSON.parse_string(json_str)
	if not req is Dictionary: return "bad_json"
	var m := _main
	if m.sandbox:
		if m.sandbox.arena.state != "": m.sandbox.arena.to_menu()
		m.sandbox.menu.visible = false
		m.sandbox.vista.leave()
		m.sandbox.scenes.abort()
		m.sandbox.story.pending.clear()
		m.sandbox.started = true
		m.sandbox._been = true
		m.sandbox.hud.visible = true
	m.hud.visible = true
	m.set_process(true)
	m.set_physics_process(true)
	m.camera.make_current()
	if req.has("hour"):
		m.hour = float(req.hour)
		if m.sandbox: m.sandbox.story.trip.hour = m.hour
	if req.has("rain"):
		m.rain = float(req.rain)
		m.wet.step(1.0, m.rain, true)
	if req.has("grey"): m.grey = float(req.grey)
	if req.has("x") and req.has("z"):
		var target := Vector3(float(req.x), float(req.get("y", 0.0)), float(req.z))
		var stood: Vector3 = m.stands_at(target)
		if stood.is_finite(): m.walker.place(stood)
		else: m.walker.place(target)
	if req.has("yaw"): m.yaw = float(req.yaw)
	if req.has("pitch"): m.pitch = float(req.pitch)
	if req.has("vehicle") and m.parts.has("driving"):
		var kind := str(req.vehicle)
		if kind == "foot" and m.ride and m.ride.seated:
			m.ride.driver.place(m.ride.driver.pose.origin, m.ride.driver.pose.basis.get_euler().y)
			m.ride.seated = false
			m.ride._door = 9.0
			m.ride._out = 1.0
		elif kind in ["scooter", "car"]:
			var folder := "res://assets/bikes/vinfast_evo200" if kind == "scooter" else "res://assets/cars/vinfast_vf7"
			var way := Vector3.FORWARD.rotated(Vector3.UP, float(m.yaw))
			if m.ride:
				if m.ride.folder != folder:
					m.ride._open(folder, {}, {})
					m.parts.driving._dashboard()
					if m.parts.driving.wrecks: m.parts.driving._safe_car()
				m.parts.driving.put(m.walker.body, way)
				m.ride.enter(m.camera)
				m.parts.driving.shut()
				m.parts.driving.sit("behind")
	m.light()
	m.arrive(m.walker.body)
	if m.parts.has("landmarks"): m.parts.landmarks.fill(m.walker.body)
	m.look_out(0.0)
	return "ok"


static func _hide_part(kind: String, hidden: bool) -> String:
	if not is_instance_valid(_main): return "no_main"
	var m := _main
	var fin = m.parts.get("finish")
	var gnd = m.parts.get("ground")
	var life = m.parts.get("life")
	var vis := not hidden
	match kind:
		"reflections":
			if fin and fin.finish and fin.finish.mirror: fin.finish.mirror.visible = vis
			if gnd and gnd.mirror: gnd.mirror.on = vis
		"water":
			if gnd and gnd.lakes: gnd.lakes.visible = vis
		"leaves":
			if fin and fin.finish:
				if fin.finish.grove: fin.finish.grove.visible = vis
				if fin.finish.lawn: fin.finish.lawn.visible = vis
			if fin and fin.tufts: fin.tufts.visible = vis
		"glass":
			if fin and fin.fronts:
				if hidden:
					if _skip_mat == null:
						var sh := Shader.new()
						sh.code = "shader_type spatial;\nrender_mode unshaded, skip_vertex_transform;\nvoid vertex() { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }\nvoid fragment() { discard; }\n"
						_skip_mat = ShaderMaterial.new()
						_skip_mat.shader = sh
					if _saved_glass.is_empty():
						var meshes := {}
						for node in fin.fronts.find_children("*", "MultiMeshInstance3D", true, false):
							if node.multimesh and node.multimesh.mesh: meshes[node.multimesh.mesh] = true
						for node in fin.fronts.find_children("*", "MeshInstance3D", true, false):
							if node.mesh: meshes[node.mesh] = true
						for mesh: Mesh in meshes.keys():
							for s in mesh.get_surface_count():
								var mat := mesh.surface_get_material(s)
								if mat == fin.fronts._clear or mat == fin.fronts._panes:
									_saved_glass.append([mesh, s, mat])
									mesh.surface_set_material(s, _skip_mat)
				else:
					for entry: Array in _saved_glass:
						if is_instance_valid(entry[0]): entry[0].surface_set_material(entry[1], entry[2])
					_saved_glass.clear()
		"fronts":
			if fin and fin.fronts: fin.fronts.visible = vis
		"vehicles":
			if life and life.fleet: life.fleet.visible = vis
		"people":
			if life:
				if life.crowd: life.crowd.visible = vis
				if life.visitors: life.visitors.visible = vis
		"ground":
			if m.town: m.town.visible = vis
			if gnd: gnd.visible = vis
		_: return "unknown"
	return "ok"


static func _fronts_info() -> Dictionary:
	if not is_instance_valid(_main) or not _main.parts.has("finish"): return {}
	var f = _main.parts.finish.fronts
	if f == null: return {}
	var seen := []
	var dict = f.get("_seen_nodes")
	if dict is Dictionary:
		for k in dict:
			var n: MultiMeshInstance3D = dict[k]
			var mm := n.multimesh
			var mesh: Mesh = mm.mesh if mm else null
			var surfs := []
			if mesh:
				for s in mesh.get_surface_count():
					var mat: Material = mesh.surface_get_material(s)
					var sh_len: int = mat.shader.code.length() if mat is ShaderMaterial and mat.shader else 0
					surfs.append({"name": mesh.surface_get_name(s) if mesh is ArrayMesh else "", "mat": "solid" if mat == f._solid else ("panes" if mat == f.get("_panes") else ("clear" if mat == f._clear else "other")), "shLen": sh_len})
			seen.append({"k": k, "vis": n.visible, "inst": mm.instance_count if mm else 0, "visInst": mm.visible_instance_count if mm else 0, "cast": n.cast_shadow, "surfs": surfs})
	return {
		"apart": f.get("apart"),
		"near": f.near,
		"shade": f.shade,
		"named": f.named() if f.has_method("named") else true,
		"wordRows": f._solid.get_shader_parameter("anka_front_word_rows"),
		"shownCount": f.shown.size(),
		"seenCount": seen.size(),
		"seen": seen.slice(0, 12),
	}


## True when running in a browser with `?harness=1` (automated verification / benchmarking).
static func harness_enabled() -> bool:
	if _harness_want < 0:
		_harness_want = 1 if (_browser and bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('harness') === '1'"))) else 0
	return _harness_want == 1


## Performance budget for sun shadows, plants, lawns and water in the simple renderer (WebGL 2 / Compatibility).
## Empty on Forward+ desktop so desktop appearance and counts stay untouched.
static func outdoor_budget() -> Dictionary:
	if not _simple: return {}
	return {
		"shadow_distance": 95.0,
		"shadow_split": 0.34,
		"shadow_atlas": 2048,
		"hut_shadow_reach": 55.0,
		"lounger_shadow_reach": 35.0,
		"grove_near": 14.0,
		"grove_mid": 52.0,
		"grove_shade": 36.0,
		"grove_variants": 1,
		"grove_min_shadow_height": 0.65,
		"lawn_radius": 6.5,
		"lawn_spacing": 0.115,
		"tuft_rings": [
			{"span": Vector4(3.0, 6.5, 13.0, 20.0), "spacing": 0.28, "tall": Vector2(0.053, 0.104), "blade": 0.018, "parts": 2},
			{"span": Vector4(12.0, 19.0, 25.0, 35.0), "spacing": 0.65, "tall": Vector2(0.063, 0.119), "blade": 0.027, "parts": 2},
		],
		"water_ripples": 7,
		"water_rays": 3,
	}
