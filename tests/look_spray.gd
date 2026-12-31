extends "res://tests/look_place.gd"
# Vehicles in the rain, seen from beside and behind them while they drive, at 30 pictures a second.
#   sh tools/mac.sh draw OUT tests/look_spray.gd -- --middle --hour 16.5,20 --rain 0.7 --kinds car,motorcycle [--from behind,beside,ahead]
# The eye goes along with the fastest vehicle of a kind near the place of --at. KIND-HOUR-FROM.0.png and .1.png follow each other.

const STEP := 1.0 / 30.0
# To the right of the vehicle, up, and behind it. Then what the eye looks at, in the same way.
const PLACES := {"behind": [Vector3(1.6, 1.5, 7.5), Vector3(0, 0.5, 0)], "beside": [Vector3(4.6, 1.3, 2.8), Vector3(0, 0.5, 1.0)], "ahead": [Vector3(3.2, 1.4, -6.5), Vector3(0, 0.6, 1.5)]}


func run() -> void:
	var out := OS.get_environment("OUT")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	main.hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	target = Capture.attach(root)
	target.size = root.size
	target.scaling_3d_mode = root.scaling_3d_mode
	target.scaling_3d_scale = root.scaling_3d_scale
	target.texture_mipmap_bias = root.texture_mipmap_bias
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	var eye: Camera3D = main.camera
	var at := Array(said("--at", "780:246").split(":")).map(func(t): return float(t))
	for hour in said("--hour", "16.5,20").split(","):
		main.show_view({"id": "spray", "at": [at[0], 1.65, at[1]], "look": [at[0] + 40, 1.5, at[1] + 6], "hour": float(hour), "rain": float(said("--rain", "0.7")), "fov": 58})
		for i in 200: main.traffic.step(0.05, [])
		for kind in said("--kinds", "car,motorcycle").split(","):
			var best := {}
			for i in 400:
				main.traffic.step(STEP, [])
				if i % 20: continue
				for v: Dictionary in main.traffic.vehicles:
					if v.away or v.kind.as != kind or main.traffic.pose(v).origin.distance_to(Vector3(at[0], 0, at[1])) > 150.0: continue
					if best.is_empty() or v.v > best.v: best = v
				if best and best.v > 8.0: break
			if best.is_empty():
				print("nobody drives a ", kind)
				continue
			for from in said("--from", "behind,beside").split(","):
				for i in 45:
					main.traffic.step(STEP, [])
					var pose: Transform3D = main.traffic.pose(best)
					eye.look_at_from_position(pose * PLACES[from][0], pose * PLACES[from][1])
					main.seen_from(STEP, eye)
					# On a busy machine the whole form of a vehicle comes late.
					if i > 20 or i % 5 == 0: await Capture.draw(self)
					if i > 42: save(out.path_join("%s-%s-%s.%d.png" % [kind, hour, from, i - 43]))
				print("drew %s at %s from %s, %.1f m/s" % [kind, hour, from, best.v])
	quit()


func save(path: String) -> void:
	var image := target.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(path)
