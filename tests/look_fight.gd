extends SceneTree
## The night of the story as it is played: each fight from the fight camera, from four sides and close to a face, and the steps round it from behind the player's back.
## Everybody keeps still, so that two versions can be laid side by side.
##   sh tools/mac.sh draw OUT tests/look_fight.gd -- --play --middle [--only brawl_fountain,take_bands] [--rain 0.7] [--sides 2]
const Capture := preload("res://addons/anka_world/lab/capture.gd")
## Hour, place. A fight is a name of missions.gd FIGHTS. Everything else is the player at z metres before the stage, who looks at it or at `to`.
const SHOTS := {
	"brawl_fountain": {"place": "technopark_fountain", "hour": 23.35},
	"raid_saobien": {"place": "saobien_shop", "hour": 0.7},
	"brawl_crew": {"place": "vincom_plaza", "hour": 3.4},
	"confront_khanh": {"place": "lagoon_pier", "hour": 19.8},
	"wreck_vf9": {"place": "technopark_fountain", "hour": 23.35, "from": [-662.0, 596.0], "to": [-656.0, 597.0]},
	"read_invoice": {"place": "technopark_fountain", "hour": 23.4, "from": [-661.0, 590.0], "to": [-657.0, 578.0]},
	"reach_fountain": {"place": "technopark_fountain", "hour": 23.3, "from": [-661.0, 606.0]},
	"take_bands": {"place": "saobien_shop", "hour": 0.7},
	"race_tu": {"place": "haiau_start", "hour": 23.8},
	"clear_bridge_hung": {"place": "ngoc_trai_lake_walk", "hour": 1.0},
	"clear_bridge_radio": {"place": "saobien_promenade", "hour": 1.2},
	"escort_van": {"place": "lagoon_gate", "hour": 3.5},
	"grab_rig": {"place": "vincom_bay", "hour": 21.5},
	"deliver_village": {"place": "old_village_edge", "hour": 22.7},
	"vinschool_gate": {"place": "vinschool_gate", "hour": 21.0},
	"vinschool_bench": {"place": "vinschool_bench", "hour": 21.0},
	"brighton_gate": {"place": "brighton_gate", "hour": 21.0},
}
var view: SubViewport
var game
var host


func _initialize() -> void: run.call_deferred()


func said(name: String, usual: String) -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(name) + 1] if args.has(name) else usual


func run() -> void:
	view = Capture.attach(root)
	view.size = Vector2i(1280, 720)
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	game.keep = null
	game.set_process(false)
	game.set_physics_process(false)
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.set_process(false)
	host.set_physics_process(false)
	host.story.pending.clear()
	for fact in ["sandbox.open", "shown.fight", "shown.styles"]: host.story.line.set_fact(fact)
	if game.ride.seated: game.parts.driving.act("leave")
	game.clock.held = true
	for i in 300:
		if game.parts.finish.fronts.named(): break
		await Capture.draw(self)
	for id in said("--only", ",".join(SHOTS.keys())).split(","): await shot(id, SHOTS[id])
	quit()


func shot(id: String, how: Dictionary) -> void:
	if said("--hour", ""): how = how.merged({"hour": float(said("--hour", ""))}, true)
	var frame: Transform3D = host.scenes.frame(how.place)
	var from: Vector3 = Vector3(how.from[0], 0, how.from[1]) if how.has("from") else frame * Vector3(0, 0, 4)
	var to: Vector3 = Vector3(how.to[0], 0, how.to[1]) if how.has("to") else frame.origin
	game.hour = how.hour
	host.story.trip.hour = how.hour
	game.rain = float(said("--rain", "0"))
	game.walker.place(game.town.footing.standing(from))
	var way := (to - from) * Vector3(1, 0, 1)
	game.yaw = atan2(-way.x, -way.z)
	game.pitch = -0.08
	game.fill(game.walker.body)
	var fights: Dictionary = host.missions.FIGHTS
	if fights.has(id):
		var row: Dictionary = fights[id].merged({"ground": host.ground(how.place), "title": {"en": "", "vi": ""}})
		if not await gathered(row):
			print("FAIL nobody came to ", id)
			return
		host.street.fight(row)
		host.street.host.ai = false
		var yaw: float = host.street.yaw
		for side in int(said("--sides", "4")):
			host.street.yaw = yaw + TAU * side / int(said("--sides", "4"))
			await settle(how.hour, 30 if side else 90)
			keep("%s_%d" % [id, side])
		await face(id, host.street.host.rivals[0].global_transform, 1.62)
		host.street._end(false)
		host.card.dismiss()
		host.hud.visible = true
		await settle(how.hour, 4)
		return
	await settle(how.hour, 90)
	keep(id)


func gathered(row: Dictionary) -> bool:
	var done := [false, false]
	var wait := func():
		done[1] = await host.street.gather(row)
		done[0] = true
	wait.call()
	for i in 900:
		if done[0]: break
		one()
		await Capture.draw(self)
	return done[1]


func one() -> void:
	if host.blocked(): host.present(1 / 30.0)
	else: game.think(1 / 30.0)
	host.tick(1 / 30.0)
	game.advance(1 / 30.0)


func settle(hour: float, n: int) -> void:
	for i in n:
		game.hour = hour
		host.story.trip.hour = hour
		one()
		if i % 3 == 0 or i > n - 8: await Capture.draw(self)


func face(id: String, who: Transform3D, high: float) -> void:
	var was := view.get_camera_3d()
	var near := Camera3D.new()
	view.add_child(near)
	near.fov = 26.0
	near.look_at_from_position(who * Vector3(0.5, high, 1.9), who.origin + Vector3.UP * (high - 0.1))
	near.make_current()
	for i in 4:
		game.seen_from(1 / 30.0, near)
		await Capture.draw(self)
	keep(id + "_face")
	was.make_current()
	near.free()


func keep(name: String) -> void:
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png(OS.get_environment("OUT").path_join(name + ".png"))
	print("drew %s at %.2f, opens %.2f, key %.2f" % [name, game.hour, game.rig.opens, game.parts.faces._key.light_energy])
