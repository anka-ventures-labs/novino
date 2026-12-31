extends SceneTree
## A street at night as it is played: the player's back over the shoulder, people of the cast and passers-by, and faces from near. Each place without and with
## the light that place/faces.gd puts on people.
##   sh tools/mac.sh draw OUT tests/look_night.gd -- --play [--middle] [--at sapphire,village] [--hour 21.5]
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Actor := preload("res://place/actor.gd")
## Where the player stands and which way they look.
const PLACES := {"sapphire": [Vector2(-764, 55), Vector2(-745, 30)], "haiau": [Vector2(752, 243), Vector2(800, 252)], "village": [Vector2(-1280, 728), Vector2(-1300, 740)], "beach": [Vector2(835, 177), Vector2(935, 100)]}
var view: SubViewport
var game


func _initialize() -> void: run.call_deferred()


func said(name: String, usual: String) -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(name) + 1] if args.has(name) else usual


func run() -> void:
	view = Capture.attach(root)
	view.size = Vector2i(1280, 720)
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	game.keep = null
	# The story starts on a scooter at twenty past seven. This is the free play long after that: on foot, and the clock stands where it is asked to.
	host.set_process(false)
	var hour := float(said("--hour", "21.5"))
	for place in said("--at", "sapphire,beach").split(","):
		var from: Vector2 = PLACES[place][0]
		var way: Vector2 = (PLACES[place][1] - from).normalized()
		if game.ride.seated: game.ride.get_out() if game.ride.has_method("get_out") else game.parts.driving.view({})
		game.hour = hour
		host.story.trip.hour = hour
		game.walker.place(game.town.footing.standing(Vector3(from.x, 0, from.y)))
		game.yaw = atan2(-way.x, -way.y)
		game.pitch = -0.04
		var cast := []
		for one in [["linh", 3.2, -0.9], ["nam", 4.0, 1.1], ["bql_guard", 9.0, 0.6]]:
			var who := Actor.new()
			game.add_child(who)
			who.setup(host._wardrobe.dress(one[0]), game.town.footing.floor_height_at)
			var at: Vector2 = from + way * one[1] + way.orthogonal() * one[2]
			var floor_y: float = game.town.footing.floor_height_at(Vector3(at.x, 2, at.y))
			who.global_position = Vector3(at.x, floor_y if is_finite(floor_y) else 0.0, at.y)
			who.global_basis = Basis.looking_at(Vector3(from.x - at.x, 0, from.y - at.y))
			who.reset()
			who.rest()
			cast.append(who)
		game.fill(game.walker.body)
		for with in [false, true]:
			game.parts.faces.on = with
			for i in 40:
				for who in cast: who.step(1 / 30.0)
				host.story.trip.hour = hour
				game._physics_process(1 / 30.0)
				game.advance(1 / 30.0)
				if i % 4 == 0 or i > 34: await Capture.draw(self)
			game.hud.visible = false
			host.hud.visible = false
			await Capture.draw(self)
			print("drew %s at %.2f, %s, day %.2f, key %.3f" % [place, game.hour, game.state(), game.rig.day, game.parts.faces._key.light_energy])
			keep("%s_%s" % [place, "with" if with else "without"])
			var near := Camera3D.new()
			view.add_child(near)
			near.fov = 26.0
			near.look_at_from_position(cast[0].global_position + cast[0].global_basis * Vector3(0.25, 1.62, -1.7), cast[0].global_position + Vector3.UP * 1.5)
			near.make_current()
			for i in 4:
				game.seen_from(1 / 30.0, near)
				await Capture.draw(self)
			keep("%s_face_%s" % [place, "with" if with else "without"])
			game.camera.make_current()
			near.free()
		for who in cast: who.free()
	quit()


func keep(name: String) -> void:
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png(OS.get_environment("OUT").path_join(name + ".png"))
