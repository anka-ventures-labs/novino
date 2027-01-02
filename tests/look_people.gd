extends SceneTree
## Draws the cast one by one in the town's own light, without the town.
##   sh tools/mac.sh draw OUT tests/look_people.gd -- [--ids player,linh] [--shots face,side,full,at8] [--at day,night] [--moods smile,angry|all] [--talk 12] [--tag before] [--size 960x1080] [--walkers]
## --line dialogues_act1/scenes/open_eighteen/8/vi [--step 0.1] [--seconds 6] draws somebody who says that line of the story, and prints what is said in each picture.
## --shots h40,h80,h150 goes as near as so many centimetres to the hair, aside from behind the ear, hf80 to the hairline from ahead and hb80 to the back of the head. --gathers draws as the
## window of a Mac does, half of the lines gathered by MetalFX over some pictures (or by Godot's own TAA where there is none), and --strip 8 that many pictures of a head that turns.
## The camera is that of a cutscene: 30 degrees across the face at 1.5 m, 34 degrees for the whole figure.

const Wardrobe := preload("res://place/wardrobe.gd")
const Rig := preload("res://addons/anka_world/lighting/light_rig.gd")
const Main := preload("res://main.gd")
const Words := preload("res://place/people/words.gd")
const Scenes := preload("res://place/scenes.gd")
## against: a low sun behind the head. shade: behind a wall, with the sky alone. lamp: the night under one street lamp.
const HOURS := {"day": 15.2, "dusk": 17.0, "night": 21.0, "noon": 11.5, "against": 16.4, "shade": 13.0, "lamp": 21.0}

var args := OS.get_cmdline_user_args()
var view := SubViewport.new()
var world := Node3D.new()
var camera := Camera3D.new()
var lamps: Array[OmniLight3D] = []
var screen: MeshInstance3D
var main
var rig
var clock
var wardrobe: Wardrobe


func said(what: String, otherwise: String) -> String:
	var at := args.find("--" + what)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else otherwise


func _initialize() -> void: run.call_deferred()


## A place to stand people in: the town's own light, pavers, a pale wall and three lamps for the night.
func stage() -> void:
	var size := said("size", "960x1080").split("x")
	view.size = Vector2i(int(size[0]), int(size[1]))
	view.msaa_3d = Viewport.MSAA_4X
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	if args.has("--gathers"):
		view.msaa_3d = Viewport.MSAA_DISABLED
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		view.scaling_3d_scale = float(said("scale", "0.65"))
		if RenderingServer.get_rendering_device().has_feature(RenderingDevice.SUPPORTS_METALFX_TEMPORAL): view.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
		else: view.use_taa = true
		# As place/turf.gd says it to the shaders.
		process_frame.connect(func(): RenderingServer.global_shader_parameter_set("novino_turn", fposmod(Engine.get_process_frames() * 0.61803399, 1.0)))
	view.positional_shadow_atlas_size = 2048
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.own_world_3d = true
	root.add_child(view)
	view.add_child(world)
	# The air of data/place.json, read by main.gd's own function.
	main = Main.new()
	main.place = JSON.parse_string(FileAccess.get_file_as_string("res://data/place.json"))
	rig = Rig.new()
	world.add_child(rig)
	rig.setup(main.air())
	rig.sun.shadow_enabled = true
	rig.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	rig.sun.directional_shadow_max_distance = 260.0
	rig.sun.directional_shadow_split_1 = 0.146
	var shade := WorldEnvironment.new()
	shade.environment = rig.environment
	world.add_child(shade)
	clock = Main.Clock.new(main.place.latitude.value, main.place.declination.value, 12.0)
	# Pavers, and a pale wall some way behind: what a face stands against in this town.
	for row in [[Vector3(40, 0.1, 40), Vector3(0, -0.05, 0), Color(0.33, 0.32, 0.30)], [Vector3(30, 9, 0.3), Vector3(0, 4.5, -9), Color(0.52, 0.49, 0.44)]]:
		var block := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = row[0]
		block.mesh = box
		block.position = row[1]
		var paint := StandardMaterial3D.new()
		paint.albedo_color = row[2]
		paint.roughness = 0.85
		block.material_override = paint
		world.add_child(block)
	# What keeps the sun off somebody who stands in the shade of a house.
	screen = MeshInstance3D.new()
	screen.mesh = BoxMesh.new()
	screen.mesh.size = Vector3(14, 9, 0.3)
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	world.add_child(screen)
	# A street lamp and a shop window, for the night.
	for row in [[Vector3(1.9, 3.6, 2.2), Color(1.0, 0.80, 0.58), 2.6, 9.0], [Vector3(-2.6, 1.9, 0.9), Color(0.72, 0.84, 1.0), 0.8, 6.0], [Vector3(0.5, 2.6, -2.6), Color(1.0, 0.72, 0.45), 1.4, 6.0]]:
		var lamp := OmniLight3D.new()
		lamp.position = row[0]
		lamp.light_color = row[1]
		lamp.light_energy = row[2]
		lamp.omni_range = row[3]
		lamp.light_size = 0.12
		lamp.shadow_enabled = lamps.is_empty()
		world.add_child(lamp)
		lamps.append(lamp)
	camera.near = 0.05
	world.add_child(camera)
	rig.toward = Vector3(0, 0, -1)
	wardrobe = Wardrobe.new("") if args.has("--public") else Wardrobe.new()


## The hour, with the sun brought round to the side of the face, as a cameraman would stand people.
func light(when: String) -> void:
	clock.hour = HOURS[when]
	var sun: Vector3 = clock.sun()
	var flat := Vector2(sun.x, sun.z).length()
	rig.sun_direction = Vector3(flat * 0.72, sun.y, flat * 0.69) if sun.y > 0.0 else sun
	if when == "against": rig.sun_direction = Vector3(-0.55, 0.42, -0.72).normalized()
	screen.visible = when == "shade"
	screen.look_at_from_position(rig.sun_direction * 5.0, Vector3.ZERO)
	for lamp in lamps: lamp.visible = sun.y < 0.02 and (when != "lamp" or lamp == lamps[0])
	rig.update_light()
	rig.update_sky()


func run() -> void:
	stage()
	var out := OS.get_environment("OUT")
	var ids: Array = Array(said("ids", "player,linh").split(",")) if said("ids", "") != "all" else wardrobe.cast.keys()
	for id: String in ids:
		# player:haiau:quiff asks for other clothes and hair, and student:::2 for the third of those who come in numbers.
		var part := id.split(":")
		var config := {}
		if part.size() > 1 and part[1]: config.outfit = part[1]
		if part.size() > 2 and part[2]: config.hair = part[2]
		var who := wardrobe.dress(part[0], config, int(part[3]) if part.size() > 3 else 0)
		world.add_child(who)
		_relax(who.skeleton)
		# A picture of the cast has open eyes. --life 1,0.1,0,0.5 asks for lids, eyes to the left, eyes down and jaw.
		var how := said("life", "0,0,0,0").split_floats(",")
		if who.life: who.life.set_process(false)
		var moods: Array = [""] if not args.has("--moods") else Wardrobe.Life.MOODS.keys() if said("moods", "") == "all" else Array(said("moods", "").split(","))
		var head := who.skeleton.get_bone_global_pose(who.skeleton.find_bone("Head")).origin
		for when in said("at", "day,night").split(","):
			light(when)
			for shot in said("shots", "face,full").split(","):
				var eye := head + Vector3(0, 0.075, 0.0)
				match shot:
					"face": _aim(camera, eye + Vector3(0.42, 0.02, 1.44), eye + Vector3(0, -0.055, 0), 24.0)
					"front": _aim(camera, eye + Vector3(0.0, 0.0, 1.5), eye + Vector3(0, -0.04, 0), 20.0)
					"near": _aim(camera, eye + Vector3(0.26, 0.0, 0.70), eye + Vector3(0, -0.01, 0), 24.0)
					"side": _aim(camera, eye + Vector3(1.45, 0.02, 0.25), eye + Vector3(0, -0.05, 0), 24.0)
					"back": _aim(camera, eye + Vector3(-0.8, 0.1, -1.3), eye + Vector3(0, -0.08, 0), 24.0)
					"chest": _aim(camera, Vector3(0.35, 1.35, 1.6), Vector3(0, 1.20, 0), 30.0)
					"full": _aim(camera, Vector3(0.9, 1.25, 3.3), Vector3(0, 0.90, 0), 34.0)
					"rear": _aim(camera, Vector3(-0.9, 1.25, -3.3), Vector3(0, 0.90, 0), 34.0)
					"feet": _aim(camera, Vector3(0.5, 0.55, 1.1), Vector3(0, 0.12, 0), 34.0)
					"hands": _aim(camera, Vector3(0.75, 1.0, 0.95), Vector3(0.24, 0.80, 0.05), 24.0)
					# A number of degrees round the head, as the studio takes its portraits: 0 in front, 180 behind.
					var turn when turn.is_valid_int(): _aim(camera, eye + Vector3(sin(deg_to_rad(float(turn))), 0.0, cos(deg_to_rad(float(turn)))) * 1.3, eye + Vector3(0, -0.05, 0), 16.5)
					# h40, hf40, hb40: so many centimetres from the hair of the side, the front and the back, as wide as the eye of the game (32 degrees).
					var near when near.trim_prefix("h").trim_prefix("f").trim_prefix("b").is_valid_int() and near.begins_with("h"):
						var way := Vector3(0.25, 0.10, 1.0) if near[1] == "f" else Vector3(0.5, 0.25, -0.9) if near[1] == "b" else Vector3(0.95, 0.12, 0.42)
						var middle := eye + (Vector3(0.0, 0.07, 0.07) if near[1] == "f" else Vector3(0.0, 0.03, -0.04) if near[1] == "b" else Vector3(0.05, 0.035, 0.0))
						_aim(camera, middle + way.normalized() * (float(near.trim_prefix("h").trim_prefix("f").trim_prefix("b")) * 0.01 + 0.05), middle, 32.0)
					# at3, at8, at20: from so many metres, as in a street. Sixty degrees high, like the eye of the game.
					var far when far.begins_with("at"): _aim(camera, Vector3(0.35, 0.12, 1.0).normalized() * float(far.substr(2)) + Vector3(0, 1.3, 0), Vector3(0, 1.2, 0), 60.0)
				for mood: String in moods:
					if who.life: who.life.pose(how[0], Vector2(how[1], how[2]), how[3], mood if mood else "neutral")
					# The sky needs a few frames before it lights what it should.
					for i in (4 if not args.has("--gathers") else 12) if shot != said("shots", "face,full").split(",")[0] or mood != moods[0] else 20: await process_frame
					await RenderingServer.frame_post_draw
					var name := "_".join([id.replace(":", "-"), shot, when, mood, said("tag", "")].filter(func(word): return word != ""))
					view.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.93)
					for k in int(said("strip", "0")):
						for i in 2:
							who.rotation.y += 0.02
							await process_frame
						await RenderingServer.frame_post_draw
						view.get_texture().get_image().save_jpg(out.path_join("%s_turn%02d.jpg" % [name, k]), 0.93)
					who.rotation.y = 0.0
					# --talk 12: that many pictures of somebody who speaks, a fifteenth of a second apart.
					for k in int(said("talk", "0")):
						for i in 4:
							who.life._now += 1.0 / 60
							who.life._express(1.0 / 60, true)
						for i in 2: await process_frame
						await RenderingServer.frame_post_draw
						view.get_texture().get_image().save_jpg(out.path_join("%s_talk%02d.jpg" % [name, k]), 0.93)
					if args.has("--line"): await _says(who, view, out.path_join(name), mood)
		who.free()
	print("LOOK PEOPLE OK ", ids.size())
	Wardrobe.forget()
	main.free()
	quit()


# Sixty steps a second as in the game, and a picture every --step.
func _says(who, view: SubViewport, file: String, mood: String) -> void:
	var path := said("line", "").split("/")
	var row = JSON.parse_string(FileAccess.get_file_as_string("res://story/%s.json" % path[0]))
	for part in path.slice(1, -1): row = row[int(part)] if row is Array else row[part]
	var language := path[-1]
	var text: String = row[language].replace("{player}", "Phong")
	var line := Words.line(text, language, Scenes.reading(row))
	print("SAYS %s\t%.2f\t%s" % [language, line.ends, text])
	who.says = line
	if mood: who.mood(mood)
	var step := float(said("step", "0.1"))
	var k := 0
	for i in int(minf(line.ends + 0.3, float(said("seconds", "99"))) * 60.0):
		line.at(i / 60.0)
		who.life._now += 1.0 / 60
		who.life._express(1.0 / 60, who.life._talks())
		if i / 60.0 < k * step: continue
		for n in 2: await process_frame
		await RenderingServer.frame_post_draw
		var here := ""
		for word in line.words: if word[1] <= i / 60.0 and word[2] > i / 60.0: here = word[0]
		var name := "%s_%s%03d.jpg" % [file, language, k]
		view.get_texture().get_image().save_jpg(name, 0.93)
		print("PICTURE %s\t%.2f\t%s\t%s" % [name.get_file(), i / 60.0, here if here else "·", " ".join(range(6).map(func(j): return "%.2f" % line.mouth[j]))])
		k += 1
	who.says = null


func _aim(camera: Camera3D, from: Vector3, to: Vector3, fov: float) -> void:
	camera.fov = fov
	camera.look_at_from_position(from, to)


# Arms down from the pose the figures are bound in, one weight on one leg.
func _relax(rig: Skeleton3D) -> void:
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		_turn(rig, side + "UpperArm", side + "LowerArm", Vector3(0.20 * s, -1.0, -0.02))
		_turn(rig, side + "LowerArm", side + "Hand", Vector3(0.09 * s, -1.0, 0.24))
		_turn(rig, side + "Hand", side + "MiddleProximal", Vector3(0.02 * s, -1.0, 0.16))


func _turn(rig: Skeleton3D, bone: String, child: String, way: Vector3) -> void:
	var i := rig.find_bone(bone)
	var at := rig.get_bone_global_pose(i)
	var now := (rig.get_bone_global_pose(rig.find_bone(child)).origin - at.origin).normalized()
	at.basis = Basis(Quaternion(now, way.normalized())) * at.basis
	var up := rig.get_bone_parent(i)
	rig.set_bone_pose(i, rig.get_bone_global_pose(up).affine_inverse() * at)
