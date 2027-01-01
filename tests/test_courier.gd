extends SceneTree
## The borrowed vest and the four iced Americanos of M10: who wears them and when, and that the tray stays level in both hands while the player walks.
##   sh tools/mac.sh test tests/test_courier.gd -- --play
const Gestures := preload("res://place/gestures.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Picture := preload("res://ui/picture.gd")
const DT := 1.0 / 30.0
var failures := 0
var game
var host


func _initialize() -> void: run.call_deferred()


func check(value: bool, label: String) -> void:
	print("  " if value else "BAD ", label)
	if not value: failures += 1


func go(seconds: float, move := Vector2.ZERO, run_ := false) -> void:
	game.hands = {"move": move, "run": run_}
	for i in roundi(seconds / DT):
		game.think(DT)
		game.look_out(DT)
		game.parts.shoulder._process(DT)
		await process_frame


## The worst of both hands: how far the fingers hang or rise from level, how far the palm looks away from straight up, in degrees, and how far the skin of the
## palm is from the underside of the tray, in metres.
func hands() -> Dictionary:
	var who = game.parts.shoulder.who
	var worst := {"droop": 0.0, "palm": 0.0, "inward": 0.0, "under": 0.0}
	for side in ["left", "right"]:
		var h = who.wrists.hands[side]
		var hand: Basis = who.wrists._turned(h, h.hand)
		var ahead: Vector3 = (hand * h.ahead).normalized()
		var palm: Vector3 = (hand * h.palm).normalized()
		var middle: Vector3 = who.skeleton.get_bone_global_pose(h.hand).origin + hand * h.hollow
		var droop := rad_to_deg(asin(ahead.y))
		if absf(droop) > absf(worst.droop): worst.droop = droop
		worst.palm = maxf(worst.palm, rad_to_deg(palm.angle_to(Vector3.UP)))
		worst.inward = maxf(worst.inward, rad_to_deg(atan2(-ahead.x * signf(middle.x), ahead.z)))
		# The hollow of a hand is 2 cm above its skin, and the tray is 12 mm thick.
		worst.under = maxf(worst.under, absf(Gestures.TRAY.y - 0.006 - (middle.y - 0.02)))
	return worst


func tray() -> Node3D:
	# The attachment, the palm and what lies in it.
	for node: Node in game.parts.shoulder.who.held.values():
		if is_instance_valid(node): return node.get_child(0).get_child(0)
	return null


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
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
	if game.state() != "foot": game.act("leave")
	var spot: Transform3D = host.scenes.frame("technopark_lobby")
	# Out on the plaza before the doors: he needs room to walk, turn and run.
	spot.origin = game.town.footing.standing(spot.translated_local(Vector3(0, 0, 10)).origin)
	game.walker.place(spot.origin)
	game.yaw = spot.basis.get_euler().y + PI
	await go(0.5)
	var shoulder = game.parts.shoulder
	check(shoulder.who.figure.outfit == "uniform" and not shoulder.who.figure.over, "no vest before Trang lends it")
	host.story.line.set_fact("m10.tray")
	host.story.acquired.technopark_badge = true
	host.story.inspected.technopark_badge = true
	for outfit: String in Wardrobe.PLAYER:
		for hair: String in Picture.HAIRS:
			host.story.outfit = outfit
			host.story.hair = hair
			await go(0.1)
			var figure = shoulder.who.figure
			if not (figure.outfit == "courier" and figure.hair == hair and figure.over and figure.card): check(false, "%s with %s hair puts on the vest" % [outfit, hair])
	check(shoulder.who.figure.over != null, "every outfit and every hair goes under the vest")
	host.story.outfit = "haiau"
	check(host.senior().outfit == "courier", "the films and the fights dress alike")
	# The tray: one and the same, level, and both palms under it.
	host.player_holds("tray")
	await go(1.5)
	var one := tray()
	check(one != null and shoulder.who.doing() == "tray", "the tray is in the hands")
	var stands := hands()
	print("  standing ", stands)
	var worst := 0.0
	var same := true
	var hangs := {"droop": 0.0, "palm": 0.0, "under": 0.0}
	for part in 40:
		game.yaw += 0.12 if part > 20 else 0.0
		await go(0.1, Vector2(0, 1), part > 30)
		same = same and is_instance_valid(one) and tray() == one and shoulder.who.doing() == "tray"
		if same: worst = maxf(worst, rad_to_deg(one.global_basis.y.angle_to(Vector3.UP)))
		var now := hands()
		for key in hangs: hangs[key] = maxf(hangs[key], absf(now[key]))
	check(game.walker.body.distance_to(spot.origin) > 3.0, "walked %.1f m" % game.walker.body.distance_to(spot.origin))
	check(same, "it stays the same tray in both hands all the way")
	check(worst < 2.0, "it is level, at most %.1f degrees aslant" % worst)
	check(hangs.droop < 15.0 and hangs.palm < 20.0, "flat hands: fingers %.0f and palms %.0f degrees off" % [hangs.droop, hangs.palm])
	check(hangs.under < 0.02, "the palms touch it, %.3f m" % hangs.under)
	# A save in the middle has the vest again, and the plaza left behind takes it off.
	var saved: Dictionary = host.story.snapshot()
	host.story.line.set_fact("m10.tray", false)
	check(host.story.wears() == "haiau", "without the tray there is no vest")
	host.story.restore(saved)
	check(host.story.wears() == "courier", "a loaded game has the vest on")
	host.story.line.done_steps["m10_intern/exit_plaza"] = true
	check(host.story.line.is_step_done("m10_intern", "exit_plaza") and host.story.wears() == host.story.outfit, "it comes off when the plaza is left")
	host.player_holds("")
	await go(0.6)
	check(shoulder.who.figure.outfit == "haiau" and not shoulder.who.figure.over and not shoulder.who.figure.card and tray() == null, "own clothes again and empty hands")
	print("PASS" if not failures else "FAILED %d" % failures)
	quit(1 if failures else 0)
