extends SceneTree
## The colonnade of M9 and the lobby of M10 in pictures, all in one run because opening the town takes longer than drawing it.
##   sh tools/mac.sh draw OUT tests/look_places_story.gd -- --play --middle --views res://tests/story_rooms_views.json [--only id,id] [--hour 15,21] [--in en]
## A view is {"id", "at", "look", "hour", "fov"}. `hour` may be a list. "pitch": Long and his investors are upstairs, "reel" with "page" for what is on the screen after the swap. "gym": the crew's things lie in the colonnade.
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const DT := 1.0 / 30.0
var game
var host
var view: SubViewport
var gym: Node3D


func _initialize() -> void: run.call_deferred()


func said(flag: String, other := "") -> PackedStringArray:
	var args := OS.get_cmdline_user_args()
	return (args[args.find(flag) + 1] if args.has(flag) else other).split(",", false)


func hours_of(row: Dictionary) -> PackedStringArray: return PackedStringArray((row.hour if row.hour is Array else [row.hour]).map(func(h): return str(h)))


func save(name: String) -> void:
	for i in 22:
		if i < 3: game.light()
		await Capture.draw(self)
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png(OS.get_environment("OUT").path_join(name + ".png"))
	print("Drew ", name)


func run() -> void:
	view = Capture.attach(root)
	# Forced draws do not count as frames, and what stands behind houses goes after nine counted ones (finish.gd, _occlude).
	RenderingServer.render_loop_enabled = true
	view.size = Vector2i(1600, 900)
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	for one in [game, game.sandbox, game.sandbox.hud]:
		one.set_process(false)
		one.set_physics_process(false)
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	for i in 60:
		host.present(DT)
		if host.cinema.playing(): host.cinema.skip()
		if host.card.showing(): host.card.dismiss()
		if not host.blocked(): break
	game.hud.visible = false
	host.hud.visible = false
	if OS.get_cmdline_user_args().has("--in"): host.loc.language = said("--in")[0]
	for i in 200:
		if game.parts.finish.fronts.named(): break
		await process_frame
	var only := said("--only")
	# One hour after the other: lamps and the eye need longer for a new hour than for a new place.
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(said("--views")[0]))
	var hours := said("--hour")
	if not hours:
		for row in rows: for h in hours_of(row): if not hours.has(h): hours.append(h)
	for hour in hours:
		for row: Dictionary in rows:
			if only and row.id not in only: continue
			if not said("--hour") and not hours_of(row).has(hour): continue
			var at := Vector3(row.at[0], row.at[1], row.at[2])
			var look := Vector3(row.look[0], row.look[1], row.look[2])
			game.fill(at)
			var lobby = game.parts.get("lobby")
			if row.get("pitch", false) and lobby:
				if not lobby._pitch: lobby._holds(true)
				lobby._shows("reel" if row.pitch is String else "deck")
				if row.pitch is String: lobby.turns_to(int(row.get("page", 1)))
			if row.get("gym", false) and not gym:
				gym = load("res://place/colonnade.gd").gym(host)
				game.add_child(gym)
				load("res://place/colonnade.gd").lay(gym, host.scenes._framed(host.scenes.stages.vinuni_arches.crew))
			game.camera.look_at_from_position(at, look)
			# People are read beside the game, and come one after the other.
			if lobby and at.distance_to(lobby.global_position) < 30.0:
				for i in 900:
					game.seen_from(DT, game.camera)
					await process_frame
					if lobby.people.size() >= (13 if lobby._pitch else 6) and i > 60: break
			game.hour = float(hour)
			game.camera.look_at_from_position(at, look)
			game.camera.fov = row.get("fov", 62.0)
			game.camera.make_current()
			game.seen_from(DT, game.camera)
			if lobby and lobby._pages: lobby.turns_to(int(row.get("page", 1)))
			await save("%s_%s" % [row.id, hour])
	quit()
