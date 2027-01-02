extends SceneTree
## How long the pictures of Neon's cutscenes take, in the real town with everything in it going on, and what the two film lights of place/lens.gd are of that.
##
##   sh tools/mac.sh draw OUT tests/pace_scenes.gd --fixed-fps 15 -- --play --middle --shots visor_flip_challenge,vf9_steam_invoice
##   ... --fixed-fps 6 -- --play --middle             every shot of every scene, in fewer steps: which are the heavy ones?
##   ... --without lights,blur,people,hair,shadows,things,lamps,town,life      what each of these costs, one after the other
##   ... --whole --times 4            only as it is played, to compare with another checkout. Each scene four times, and of each picture the fastest: on a busy machine only that says anything
##   ... --hold                       each cut stands still in its middle and is drawn again and again: the same picture with and without something, without the work of the game
##   ... --hold --pictures            keeps both pictures of each kind as well, at the full size, in OUT
##
## Ten whole pictures and ten without something by turns, the first two of each left out, so that somebody else's work on the machine falls on both alike.
## --fixed-fps says only how far the scene goes on between two pictures. Each is drawn as large as the window of the game is, and none waits for the screen.
## An older checkout without lens.gd runs it too: then there is one row for a shot.
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const TURN := 10
const SKIP := 2
var game
var host
var view: SubViewport
## With --times: how long each picture of a shot took in every play of it.
var plays := {}
var _dark := []


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var said := func(flag: String) -> PackedStringArray: return args[args.find(flag) + 1].split(",") if args.has(flag) else PackedStringArray()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	view = Capture.attach(root)
	view.handle_input_locally = true
	game = load("res://main.tscn").instantiate()
	game.saves = "user://test-nobody"
	view.add_child(game)
	game.keep = null
	# As the window that the player gets: main.lines() says how much of it is really drawn.
	view.size = root.size
	view.use_occlusion_culling = root.use_occlusion_culling
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	var walls = game.parts.finish.fronts
	for k in 200:
		if walls.named(): break
		await Capture.draw(self)
	for of in ["scaling_3d_mode", "scaling_3d_scale", "texture_mipmap_bias", "msaa_3d", "screen_space_aa", "use_taa"]: view.set(of, root.get(of))
	print("window %s drawn at %.2f" % [view.size, view.scaling_3d_scale])
	var wanted: PackedStringArray = said.call("--shots")
	var ids: Array = host.scenes.written.keys()
	# The opening goes on at the gate with its other two shots.
	ids.insert(ids.find("open_eighteen") + 1, "open_eighteen_gate")
	for id: String in ids:
		var scene: Dictionary = host.scenes.written[id.trim_suffix("_gate")]
		if wanted and not scene.shots.any(func(shot): return shot.id in wanted): continue
		for ending in ["broadcast", "pier_clean", "deal"]: host.story.line.facts.erase("finale." + ending)
		for k in int(said.call("--times")[0]) if args.has("--times") else 1:
			host.scenes.play({"id": id}, {"fine": 200000})
			host._filmed()
			await through(id, wanted)
			host.story.pending.clear()
	for name: String in plays:
		if plays[name].size() < 2: continue
		# Work of others on the machine only ever adds. So of each picture the fastest of all plays counts.
		var best := []
		for i in plays[name].map(func(row): return row.size()).min(): best.append(plays[name].map(func(row): return row[i]).min())
		var sorted := best.duplicate()
		sorted.sort()
		print("best %-44s %5.1f ms in the middle, 95 of 100 within %5.1f, %d plays." % [name, middle(best), sorted[int(sorted.size() * 0.95)], plays[name].size()])
	quit()


func through(id: String, wanted: PackedStringArray) -> void:
	var args := OS.get_cmdline_user_args()
	var kinds: PackedStringArray = args[args.find("--without") + 1].split(",") if args.has("--without") else PackedStringArray(["lights"])
	if args.has("--beside"): kinds = ["view"]
	elif not "lens" in host.scenes or args.has("--whole"): kinds = []
	var shot := -1
	var name := ""
	var took := {}
	var turns := []
	var n := 0
	var off: Array[RID] = []
	var held := {}
	# The engine draws by itself whenever something on the graphics card waits to be freed (lab/pace.gd).
	var state := {"drawn": false}
	var mark := func(): state.drawn = true
	RenderingServer.frame_post_draw.connect(mark)
	while host.scenes.playing():
		var now: int = host.scenes._shot
		if now != shot:
			if shot >= 0: says(id, name, took, turns)
			shot = now
			name = host.scenes._shots[now].id
			took = {}
			turns = []
			n = 0
		if wanted and name not in wanted:
			await process_frame
			continue
		if args.has("--hold"):
			var cuts: Array = host.scenes._shots[now].cuts
			var i: int = host.scenes.lens._which
			if i >= 0 and i < cuts.size() and not held.has([now, i]):
				var till: float = cuts[i + 1].t if i < cuts.size() - 1 else host.cinema._length
				if host.cinema._time > (cuts[i].t + till) * 0.5:
					held[[now, i]] = true
					game.process_mode = Node.PROCESS_MODE_DISABLED
					await still("%s/%d at %.1f s" % [name, i, host.cinema._time], kinds)
					game.process_mode = Node.PROCESS_MODE_INHERIT
			RenderingServer.force_draw(false)
			await process_frame
			continue
		# Everything, without the first kind, everything, without the second, …
		@warning_ignore("integer_division")
		var turn := n / TURN
		@warning_ignore("integer_division")
		var without: String = kinds[turn / 2 % kinds.size()] if turn % 2 and kinds else ""
		if n % TURN == 0: turns.append([without, []])
		var began := Time.get_ticks_usec()
		state.drawn = false
		await process_frame
		if not host.scenes.playing(): break
		# The scene has moved on and is not drawn yet.
		off = _of(without)
		for one in off: RenderingServer.instance_set_visible(one, false)
		if without == "shadows": _shadows(false)
		if without == "view": _view()
		if without == "blur": RenderingServer.camera_attributes_set_dof_blur(host.cinema.camera.attributes.get_rid(), false, 10.0, 1.0, false, 1.0, 1.0, 0.0)
		if not state.drawn: RenderingServer.force_draw(false)
		var ms := (Time.get_ticks_usec() - began) / 1000.0
		for one in off: RenderingServer.instance_set_visible(one, true)
		if without == "shadows": _shadows(true)
		if without == "view":
			RenderingServer.camera_set_transform(host.cinema.camera.get_camera_rid(), host.cinema.camera.global_transform)
			RenderingServer.camera_set_perspective(host.cinema.camera.get_camera_rid(), host.cinema.camera.fov, host.cinema.camera.near, host.cinema.camera.far)
		if n % TURN >= SKIP:
			if not took.has(without): took[without] = []
			took[without].append(ms)
			turns[-1][1].append(ms)
		n += 1
	RenderingServer.frame_post_draw.disconnect(mark)
	says(id, name, took, turns)


func still(what: String, kinds: PackedStringArray) -> void:
	for i in 6:
		RenderingServer.force_draw(false)
		await process_frame
	var whole := []
	var line := ""
	for kind in kinds:
		var more := []
		for round_ in 3:
			var both := [[], []]
			for without in 2:
				var off: Array[RID] = []
				if without: off = _of(kind)
				for one in off: RenderingServer.instance_set_visible(one, false)
				if without and kind == "shadows": _shadows(false)
				if without: _instead(kind, true)
				for k in 8:
					var began := Time.get_ticks_usec()
					await process_frame
					RenderingServer.force_draw(false)
					if k >= SKIP: both[without].append((Time.get_ticks_usec() - began) / 1000.0)
				if OS.get_cmdline_user_args().has("--pictures") and round_ == 0: view.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [OS.get_environment("OUT"), what.get_slice(" at ", 0).replace("/", "_"), kind, without])
				for one in off: RenderingServer.instance_set_visible(one, true)
				if without and kind == "shadows": _shadows(true)
				if without: _instead(kind, false)
			whole.append_array(both[0])
			more.append(middle(both[0]) - middle(both[1]))
		line += " %s %+.1f%s" % [kind, middle(more), " (%d)" % _of(kind).size() if kind in ["town", "spared", "kept", "plain_lamps", "shadow_lamps"] else ""]
	print("pace %-44s %5.1f ms.%s" % [what, middle(whole), line])


## Something else in its place, with --hold: fewer strips of hair, or no lamp of the town on people.
func _instead(kind: String, on: bool) -> void:
	var lens = host.scenes.lens
	if kind.begins_with("strips"):
		for who in host.cinema.cast.values():
			for lock: GeometryInstance3D in who.figure.locks: if lock: lock.lod_bias = lock.lod_bias * float(kind.trim_prefix("strips")) if on else lock.lod_bias / float(kind.trim_prefix("strips"))
	if kind == "lamps_on_people":
		if on: _dark = lens._town.filter(func(one): return one.light_cull_mask & lens.CAST)
		for one in _dark: lens._mask(one, one.light_cull_mask & ~lens.CAST if on else one.light_cull_mask | lens.CAST)


## The town from above the stage, without anybody of the film: the same in every checkout, and as slow as the machine is at this moment.
func _view() -> void:
	var at: Transform3D = host.scenes._shots[0].at
	var eye: Camera3D = host.cinema.camera
	RenderingServer.camera_set_transform(eye.get_camera_rid(), Transform3D(Basis.looking_at(Vector3(0, -0.35, -1)), at.origin + Vector3(0, 9, 22)))
	RenderingServer.camera_set_perspective(eye.get_camera_rid(), 40.0, eye.near, eye.far)
	if eye.attributes: RenderingServer.camera_attributes_set_dof_blur(eye.attributes.get_rid(), false, 10.0, 1.0, false, 1.0, 1.0, 0.0)


func _shadows(on: bool) -> void:
	for who in host.cinema.cast.values():
		for one: GeometryInstance3D in who.find_children("*", "GeometryInstance3D", true, false):
			var usual := one.cast_shadow as RenderingServer.ShadowCastingSetting
			RenderingServer.instance_geometry_set_cast_shadows_setting(one.get_instance(), usual if on else RenderingServer.SHADOW_CASTING_SETTING_OFF)


# What is seen now of a kind of things.
func _of(kind: String) -> Array[RID]:
	var out: Array[RID] = []
	var roots := []
	match kind:
		"lights": roots = [host.scenes.lens]
		"view": roots = host.cinema.cast.values() + [host.scenes._set] + ([host.scenes.lens] if "lens" in host.scenes and host.scenes.lens is Node else [])
		"people": roots = host.cinema.cast.values()
		"things": roots = [host.scenes._set]
		"rim": return [host.scenes.lens._rim.get_instance()]
		"key": return [host.scenes.lens._key.get_instance()]
		"lamps": roots = [host.scenes._set]
		"hair": roots = host.cinema.cast.values()
		"town", "shadow_lamps", "plain_lamps", "sun": roots = [game]
		"life": roots = [game.parts.life, host.strangers]
	if kind == "spared":
		for light in host.scenes.lens._spared: out.append(light.get_instance())
	if kind == "kept":
		for light in host.scenes.lens._town: if light.is_visible_in_tree() and light.light_cull_mask & host.scenes.lens.CAST: out.append(light.get_instance())
	for root_ in roots:
		if not root_ is Node: continue
		for one in ([root_] + root_.find_children("*", "VisualInstance3D", true, false)):
			if one is VisualInstance3D and one.is_visible_in_tree() and _counts(kind, one): out.append(one.get_instance())
	return out


func _counts(kind: String, one: VisualInstance3D) -> bool:
	match kind:
		"lamps": return one is Light3D
		"town": return one is OmniLight3D or one is SpotLight3D
		"shadow_lamps": return (one is OmniLight3D or one is SpotLight3D) and one.shadow_enabled
		"plain_lamps": return (one is OmniLight3D or one is SpotLight3D) and not one.shadow_enabled
		"sun": return one is DirectionalLight3D
		"hair": return "hair" in one.name.to_lower() or one is MeshInstance3D and one.mesh and range(one.get_surface_override_material_count()).any(func(i): return one.get_active_material(i) is ShaderMaterial and "hair" in one.get_active_material(i).shader.resource_path)
	return true


func says(id: String, shot: String, took: Dictionary, turns: Array) -> void:
	if not took.has(""): return
	plays.get_or_add(id + "/" + shot, []).append(took[""].duplicate())
	var all: Array = took[""].duplicate()
	all.sort()
	var line := "pace %-44s %5.1f ms in the middle, 95 of 100 within %5.1f, %4d pictures." % [id + "/" + shot, middle(all), all[int(all.size() * 0.95)], all.size()]
	for kind in took:
		if kind == "": continue
		if kind == "view":
			var times := []
			for i in range(1, turns.size() - 1, 2):
				if turns[i][1].size():
					for ms in turns[i - 1][1] + turns[i + 1][1]: times.append(ms / middle(turns[i][1]))
			if times: print("beside %-42s %5.2f times the view from above in the middle, 95 of 100 within %5.2f. The view took %5.1f ms." % [id + "/" + shot, middle(times), sorted_(times)[int(times.size() * 0.95)], middle(took[kind])])
			continue
		# Each turn without it against the whole pictures before and after.
		var more := []
		for i in range(1, turns.size() - 1):
			if turns[i][0] == kind and turns[i][1].size() and turns[i - 1][1].size() and turns[i + 1][1].size():
				more.append((middle(turns[i - 1][1]) + middle(turns[i + 1][1])) * 0.5 - middle(turns[i][1]))
		if more: line += " %s %+.1f" % [kind, middle(more)]
	print(line)


static func sorted_(of: Array) -> Array:
	var row := of.duplicate()
	row.sort()
	return row


static func middle(of: Array) -> float:
	var row := of.duplicate()
	row.sort()
	@warning_ignore("integer_division")
	return row[row.size() / 2]
