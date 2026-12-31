extends SceneTree
## People of the cast in the real town, in its own light: a scene for three from 2.6 m, and one face, at two places and hours.
##   sh tools/mac.sh draw OUT tests/look_people_town.gd -- [--open-sky] [--only lagoon_night,sapphire]
## --open-sky leaves the town's shade of walls off them, to compare.

const Wardrobe := preload("res://place/wardrobe.gd")
## name, where they stand, which way they look, hour, who
const SHOTS := [["sapphire", Vector2(-447, 52), -1.9, 9.5, ["linh", "player", "nam"]], ["sapphire_evening", Vector2(-447, 52), -1.9, 19.2, ["linh", "player", "bql_guard"]], ["lagoon", Vector2(835, 177), 2.4, 16.4, ["my", "player", "chu_tam"]],
	["lagoon_night", Vector2(835, 177), 2.4, 22.5, ["my", "player", "chu_tam"]], ["sapphire_night", Vector2(-447, 52), -1.9, 23.0, ["linh", "player", "nam"]]]


func _initialize() -> void: run.call_deferred()


func run() -> void:
	root.size = Vector2i(1280, 720)
	var scene: Node3D = load("res://main.tscn").instantiate()
	scene.saves = "user://look-people"
	root.add_child(scene)
	scene.set_process(false)
	scene.hud.hide()
	if scene.sandbox: scene.sandbox.menu.hide()
	var wardrobe := Wardrobe.new("")
	if not OS.get_cmdline_user_args().has("--open-sky"): wardrobe.lit = scene.parts.finish.finish.still.bind
	var args := OS.get_cmdline_user_args()
	for shot in SHOTS:
		if args.has("--only") and not shot[0] in args[args.find("--only") + 1].split(","): continue
		var people := []
		var way := Vector3(sin(shot[2]), 0, cos(shot[2]))
		var side := Vector3.UP.cross(way)
		for i in 3:
			var who := wardrobe.dress(shot[4][i])
			scene.add_child(who)
			var at := Vector3(shot[1].x, 0, shot[1].y) + side * (i - 1) * 0.62 - way * (0.25 * absf(i - 1))
			at.y = scene.town.footing.floor_height_at(at)
			who.position = at
			who.rotation.y = shot[2] - (i - 1) * 0.25
			for s: String in ["Left", "Right"]:
				var out := 1.0 if s == "Left" else -1.0
				_turn(who.skeleton, s + "UpperArm", s + "LowerArm", Vector3(0.20 * out, -1.0, -0.02))
				_turn(who.skeleton, s + "LowerArm", s + "Hand", Vector3(0.09 * out, -1.0, 0.24))
			people.append(who)
		var eye: Vector3 = people[1].position + way * 2.6 + side * 0.5 + Vector3.UP * 1.55
		scene.clock.hour = shot[3]
		scene.camera.fov = 34.0
		scene.camera.look_at_from_position(eye, people[1].position + Vector3.UP * 1.38)
		scene.fill(eye)
		for close in [false, true]:
			if close:
				scene.camera.fov = 28.0
				scene.camera.look_at_from_position(people[0].position + people[0].basis.z * 1.35 + side * 0.3 + Vector3.UP * 1.6, people[0].position + Vector3.UP * 1.56)
			for i in 24:
				scene.light()
				scene.seen_from(0.05, scene.camera)
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(OS.get_environment("OUT").path_join("%s%s.jpg" % [shot[0], "_near" if close else ""]), 0.93)
		for who in people: who.free()
	print("LOOK TOWN OK")
	scene.free()
	Wardrobe.forget()
	quit()


func _turn(rig: Skeleton3D, bone: String, child: String, way: Vector3) -> void:
	var i := rig.find_bone(bone)
	var at := rig.get_bone_global_pose(i)
	var now := (rig.get_bone_global_pose(rig.find_bone(child)).origin - at.origin).normalized()
	at.basis = Basis(Quaternion(now, way.normalized())) * at.basis
	rig.set_bone_pose(i, rig.get_bone_global_pose(rig.get_bone_parent(i)).affine_inverse() * at)
