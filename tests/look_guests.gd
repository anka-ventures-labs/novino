extends "res://tests/look_place.gd"
# Who sits behind the panes, as somebody on the footway sees them: one shop of each trade that has whole rooms, nearest to --near, from 2, 3.5 and 5 m before its pane.
#   sh tools/mac.sh draw OUT tests/look_guests.gd                     by day and by night, TRADE-day.jpg and TRADE-night.jpg with three pictures each
#   ... --near 1182x340 --only cafe,salon --skip 1                    another place, some trades, and not the nearest shop but the one after it
#   ... --aside 1.5                                                   the eye stands so many metres to the side and looks along the room
#   ... --live 6                                                      as many pictures from 3 m, one every 1.3 s, for what moves in there: TRADE-live.jpg
#   ... --coarse                                                      the engine's own crowd in place of our guests, as it was before them

const Shopfronts := preload("res://place/shopfronts.gd")
const FAR := [2.0, 3.5, 5.0]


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
	target.size = Vector2i(1280, 960)
	target.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	target.scaling_3d_scale = 1.0
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	var fronts = main.parts.finish.fronts
	for i in 300:
		if fronts.named(): break
		# Behind a locked screen nothing is drawn by itself, and the names wait for pictures.
		await Capture.draw(self)
	# The engine's own crowd in place of our guests, to compare.
	if OS.get_cmdline_user_args().has("--coarse"): fronts.tell("anka_front_guests_kinds", 0)
	var at := said("--near", "1182x340")
	var near := Vector3(float(at.get_slice("x", 0)), 0, float(at.get_slice("x", 1)))
	var aside := float(said("--aside", "0"))
	for trade in said("--only", "cafe,restaurant,salon,clinic").split(","):
		var shop: Variant = _find(fronts, trade, near, int(said("--skip", "0")))
		if shop == null:
			print("nobody sells as ", trade)
			continue
		if said("--live"):
			await live(trade, shop, int(said("--live")), out)
			continue
		for hour: Array in [["day", 10.0], ["night", 19.5]]:
			var sheet := Image.create(1280 * FAR.size(), 960, false, Image.FORMAT_RGB8)
			for n in FAR.size():
				var eye: Vector3 = shop * Vector3(aside, 0, FAR[n])
				eye.y = main.town.footing.floor_height_at(eye + Vector3.UP * 2.0) + 1.65
				var look: Vector3 = shop * Vector3(0, 0, -1.5)
				look.y = eye.y - 0.35
				main.show_view({"id": trade, "at": [eye.x, eye.y, eye.z], "look": [look.x, look.y, look.z], "hour": hour[1], "fov": 50})
				for i in 12:
					again()
					await Capture.draw(self)
				var one: Image = target.get_texture().get_image()
				one.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(one, Rect2i(0, 0, 1280, 960), Vector2i(1280 * n, 0))
			sheet.save_jpg(out.path_join("%s-%s.jpg" % [trade, hour[0]]), 0.92)
		print("drew %s at %s" % [trade, shop.origin])
	quit()


func live(trade: String, shop: Transform3D, many: int, out: String) -> void:
	var eye: Vector3 = shop * Vector3(0, 0, 3.0)
	eye.y = main.town.footing.floor_height_at(eye + Vector3.UP * 2.0) + 1.65
	var look: Vector3 = shop * Vector3(0, 0, -1.5)
	main.show_view({"id": trade, "at": [eye.x, eye.y, eye.z], "look": [look.x, eye.y - 0.45, look.z], "hour": 19.5, "fov": 50})
	for i in 12:
		again()
		await Capture.draw(self)
	var sheet := Image.create(1280 * (many / 2), 1920, false, Image.FORMAT_RGB8)
	for n in many:
		await create_timer(1.3).timeout
		await Capture.draw(self)
		var one: Image = target.get_texture().get_image()
		one.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(one, Rect2i(0, 0, 1280, 960), Vector2i(1280 * (n / 2), 960 * (n % 2)))
	sheet.save_jpg(out.path_join(trade + "-live.jpg"), 0.92)
	print("drew ", trade)


# A pane on the ground with nothing of the shop's before it.
func _find(fronts, trade: String, near: Vector3, skip: int) -> Variant:
	var words: Array = fronts._styles.signs.slice(0, fronts.Boards.MOST)
	var found := []
	var records: PackedFloat32Array = fronts._records
	for i in Shopfronts.shops(fronts):
		if fronts._styles.kinds[fronts.index.kinds[int(records[i * 20 + 12])]].get("back", "glass") != "glass": continue
		if words[Shopfronts.row_of(records[i * 20 + 19], words.size())].trade != trade: continue
		var shop: Transform3D = Shopfronts.place(fronts, i)
		if shop.origin.distance_to(near) > 1500.0: continue
		if fronts.before.groups.any(func(group): return Vector2(group[0] - shop.origin.x, group[2] - shop.origin.z).length() < 4.5): continue
		found.append([shop.origin.distance_to(near), shop])
	found.sort_custom(func(a, b): return a[0] < b[0])
	return found[skip][1] if found.size() > skip else null
