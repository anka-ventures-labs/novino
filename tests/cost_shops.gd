extends "res://tests/look_place.gd"
# What the things and people before the shops cost in a frame: the town is opened by turns as it was dressed and with place/shopfronts.gd, in one run, since the machine is never quiet.
#   sh tools/mac.sh draw OUT tests/cost_shops.gd -- --middle [--rounds 3]
# The names of the shops and the engine are the same in both. Milliseconds are the middle of 60 pictures, and draws and triangles are those of the last one with its shadows.

const Shopfronts := preload("res://place/shopfronts.gd")
const VIEWS := ["s1-row-day", "haiau-row-day", "village-row-day"]


func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.render_loop_enabled = false
	var views := {}
	for view in JSON.parse_string(FileAccess.get_file_as_string("res://tests/shop_views.json")).views: views[view.id] = view
	var all := {}
	for round in int(said("--rounds", "3")):
		for old in [round % 2 == 0, round % 2 == 1]:
			Shopfronts.idle = old
			main = load("res://main.tscn").instantiate()
			root.add_child(main)
			await process_frame
			main.set_process(false)
			main.set_physics_process(false)
			main.keep = null
			main.hud.visible = false
			target = Capture.attach(root)
			target.size = root.size
			target.scaling_3d_mode = root.scaling_3d_mode
			target.scaling_3d_scale = root.scaling_3d_scale
			target.texture_mipmap_bias = root.texture_mipmap_bias
			main.remove_child(main.camera)
			target.add_child(main.camera)
			main.camera.current = true
			main.show_view(views[VIEWS[0]])
			for i in 90: await one()
			for id in VIEWS:
				main.show_view(views[id])
				for i in 25: await one()
				var times := []
				for i in 60:
					var from := Time.get_ticks_usec()
					await one()
					times.append((Time.get_ticks_usec() - from) / 1000.0)
				times.sort()
				var key: String = "%s %s" % [id, "old" if old else "new"]
				all.get_or_add(key, []).append("%.1f" % times[30])
				all[key + " draws"] = [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW].map(func(kind): return [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME].map(func(what): return RenderingServer.viewport_get_render_info(target.get_viewport_rid(), kind, what)))
			main.free()
			target.free()
			for i in 3: await process_frame
	for key in all: print(key, ": ", all[key])
	quit()


func one() -> void:
	step()
	await process_frame
	RenderingServer.force_draw(false)


# As main.gd's seen_from().
func step() -> void:
	var eye: Camera3D = main.camera
	main.rig.toward = -eye.global_basis.z
	main.rig.update_light()
	main.town.follow(eye.global_position)
	for part in main.parts.values(): if part.has_method("step"): part.step(1 / 60.0, eye.global_position)
	main.drops.sync(1 / 60.0, eye.global_position, main.rain, 1.0)
