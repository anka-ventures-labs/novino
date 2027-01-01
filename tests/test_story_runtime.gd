extends SceneTree

const Story := preload("res://place/story.gd")
const Loc := preload("res://place/loc.gd")
var failures := 0
var story
var loc := Loc.new()
var keep


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _init() -> void:
	quit(1) # Also fail if the script aborts before the final assertion.
	var keep_path := "res://addons/anka_world/interface/keep.gd"
	if not ResourceLoader.exists(keep_path):
		push_error("Run in the isolated Journey + Keep project")
		return
	keep = load(keep_path).new("user://novino-story-test")
	for bridge in ["hung_tea", "tu_decoy"]:
		for ending in ["broadcast", "pier_clean", "deal"]:
			walk(bridge, ending)
			if failures:
				return
	print("OK: six campaign walks, 17 missions, native Journey/Keep, skip, rewards, EN/VI and repeats")
	quit(0)


func reload_campaign() -> void:
	var saved: Dictionary = story.snapshot()
	check(keep.write("auto", saved), "Keep.write")
	loc.player_name = "Phong"
	story = Story.new(loc)
	story.restore(keep.read("auto"))
	check(story.snapshot() == saved, "Keep round trip")


func finish(kind: String, id: String) -> void:
	var token := kind + ":" + id
	check(story.presentation().get("token") == token, "expected " + token + " got " + str(story.presentation()))
	if kind in ["scene", "talk", "epilogue"]:
		check(not story.dialogue(id).is_empty(), "bound lines " + id)
	var before: Dictionary = story.snapshot()
	story.look()
	check(story.snapshot() == before and story.current_step().is_empty(), "blocked " + token)
	check(story.finish(token), "finish " + token)
	var after: Dictionary = story.snapshot()
	check(not story.finish(token) and story.snapshot() == after, "stale skip " + token)


func reward(index: int) -> void:
	var stop: Dictionary = story.line.stops[index]
	check(story.line.is_stop_done(stop.id), "finished " + stop.id)
	var cash: int = story.trip.cash
	if index < 16:
		check(not story.line.has_fact("begun." + story.line.stops[index + 1].id), "held begin")
	if index in [0, 4]:
		reload_campaign()
	finish("stinger", stop.id)
	check(story.trip.cash == cash + int(stop.rewards.vnd), "wallet " + stop.id)
	if index in [0, 4]:
		reload_campaign()
		check(not story.finish("stinger:" + stop.id), "reward replay after load")
	finish("card", stop.id)
	check(story.trip.cash == cash + int(stop.rewards.vnd), "single grant")
	if index < 16:
		check(story.line.has_fact("begun." + story.line.stops[index + 1].id), "next begin")


func visit(anchor: String) -> void:
	var at: Array = story.anchors[anchor].at
	story.position = Vector2(at[0], at[1])
	story.look()


func event(id: String) -> void:
	story.perform(("fact " + id).split(" "))
	story.look()


func inspect(id: String) -> void:
	var fact: String = story.artifacts[id].gives[0]
	check(story.acquired.has(id) and not story.line.holds([fact]), "acquired only " + id)
	check(story.inspect_artifact(id) and story.line.holds([fact]), "inspection " + id)
	check(not story.inspect_artifact(id), "repeat " + id)
	story.look()


func talk(id: String) -> void:
	check(story.start_talk(id) and not story.talks.has(id), "start " + id)
	finish("talk", id)
	check(story.talks.has(id) and not story.start_talk(id), "completed " + id)
	story.look()


func walk(bridge: String, ending: String) -> void:
	story = Story.new(loc)
	check(story.ready, "Journey scripts required")
	if not story.ready:
		return
	check(story.line.stops.size() == 17 and story.trip.cash == 0, "fresh campaign")
	check(story.trip.format_money(500000) == "500000₫", "integer currency")
	story.line.apply(["begin m1_first_bell"])
	check(story.pending.size() == 1 and not story.line.has_fact("begun.m1_first_bell"), "reject early begin")
	check(not story.set_fact("fight.m2_patio.won") and not story.start_talk("my.hire"), "no banking future events")
	check(not story.inspect_artifact("probation_notice"), "no inspection before acquisition")
	check(not story.set_fact("hung_tea") and not story.set_fact("finale.deal"), "no early choice")
	check(story.dialogue("open_eighteen") + story.dialogue("open_eighteen_gate")
			== story.scenes.open_eighteen, "opening split")
	finish("scene", "open_eighteen")
	check(not story.set_fact("m0.rode"), "ride must reach school")
	visit("vinschool_gate")
	check(story.current_step().id == "ride_school", "walking is insufficient")
	event("m0.rode")
	reload_campaign()
	finish("scene", "open_eighteen_gate")
	inspect("probation_notice")
	reward(0)
	story.line.apply(["take cash 500000", "unlock test.perk"])
	check(story.trip.cash == 500000 and story.line.has_fact("test.perk"), "fee and unlock")
	story.line.apply(["give cash 500000"])
	finish("scene", "act1_start")
	inspect("gate_cam_slip")
	var progress: Dictionary = story.line.snapshot()
	var pair: Dictionary = story.current_step().text
	var original = story.line
	loc.language = "vi"
	check(loc.pick(pair) == pair.vi, "Vietnamese")
	loc.language = "en"
	check(loc.pick(pair) == pair.en and story.line == original and story.line.snapshot() == progress, "live switch")
	loc.player_name = "Đỗ Mỹ"
	story.outfit = "lagoon"
	story.hair = "quiff"
	story.line.apply(["conduct -1", "hours 24"])
	check(story.line.holds(["day 2", "hour 7-8", "conduct 99", "has cash 1000000"]), "late arrival")
	check(story.available("class", "pe"), "the lesson of the story waits")
	story.complete_activity("class", "pe")
	story.look()
	story.trip.hour = 7.75
	check(story.available("class", "pe"), "inclusive bell")
	story.trip.hour = 8.75
	check(not story.available("class", "pe"), "exclusive bell")
	visit("old_village_shack")
	check(story.current_step().id == "chase_snitch", "the shack alone cannot skip the prefect")
	story.increment("m1.snitch")
	story.heat = 1
	story.look()
	check(story.current_step().id == "chase_snitch", "near AND cold")
	story.heat = 0
	story.look()
	finish("scene", "m1_chu_tam_meet")
	check(story.learn_move("boxing_12hook") and not story.learn_move("muay_elbow"), "training gates")
	story.look()
	reward(1)
	talk("my.hire")
	story.trip.hour = 13.0
	check(story.available("job", "barista"), "shift")
	var cash: int = story.trip.cash
	story.complete_activity("job", "barista", 10000)
	story.look()
	story.complete_activity("class", "english_art")
	story.complete_activity("job", "barista", 10000)
	check(story.trip.cash == cash + 182500, "tips after English/Art")
	story.line.apply(["hours 18.75"])
	story.complete_activity("class", "pe")
	check(story.line.holds(["count attendance 3", "count class.pe 2", "count job.barista 2",
			"fact probation.attended", "fact job.barista.2"]), "repeatable activities")
	reload_campaign()
	check(story.current_step().id == "patio_brawl", "mid mission")
	event("fight.m2_patio.won")
	event("m2.escaped")
	reward(2)
	cash = story.trip.cash
	check(story.learn_move("muay_elbow") and not story.learn_move("muay_elbow")
			and story.trip.cash == cash - 150000, "paid once")
	visit("brighton_gate")
	event("m3.guard_lured")
	event("fight.m3_brighton.won")
	reload_campaign()
	check(story.current_step().id == "scrap_ringers", "still need the bag")
	event("m3.bag")
	reward(3)
	visit("sapphire_court")
	check(story.current_step().id == "meet_court", "must step onto court")
	event("m4.walked")
	finish("scene", "m4_duc_showdown")
	event("boss.duc.beaten")
	finish("scene", "act1_end")
	inspect("vip_lagoon_flyer")
	reward(4)
	finish("scene", "act2_start")
	for i in 4:
		story.increment("m5.banners")
	story.look() # two steps in one native pass
	reward(5)
	talk("chi.bat")
	for i in 5:
		story.increment("m6.smashed")
	story.look()
	event("m6.escaped")
	reward(6)
	inspect("group_chat_leak")
	event("m7.loaded")
	visit("old_village_edge")
	check(story.current_step().id == "deliver_village", "the speakers have to come along")
	event("m7.delivered")
	reward(7)
	event("race.m8.won")
	event("boss.tu.beaten")
	finish("scene", "act2_end")
	reward(8)
	finish("scene", "act3_start")
	event("fight.m9_vinuni.won")
	talk("trang.card")
	reward(9)
	check(not story.inspect_artifact("technopark_badge"), "badge still with Trang")
	event("m10.tray")
	story.perform(["artifact", "technopark_badge"])
	inspect("technopark_badge")
	event("m10.deck_swapped")
	visit("technopark_fountain")
	reward(10)
	event("m11.cornered")
	event("m11.plaza_reached")
	reward(11)
	event("boss.long.beaten")
	event("m12.trunk_open")
	finish("scene", "act3_end")
	inspect("signed_invoice")
	reward(12)
	event("fight.m13_saobien.won")
	inspect("lagoon_wristband")
	check(story.current_step().id == "take_bands", "bundle and zero heat alone are insufficient")
	story.heat = 1
	event("m13.crossed")
	check(story.current_step().id == "take_bands", "crossing while wanted is insufficient")
	story.heat = 0
	story.look()
	reward(13)
	finish("scene", "act4_start")
	check(story.set_fact(bridge), "bridge")
	reload_campaign()
	check(not story.set_fact("tu_decoy" if bridge == "hung_tea" else "hung_tea"), "no second bridge")
	check(story.line.has_fact("hung.friend") == (bridge == "hung_tea"), "Hung favour")
	story.look()
	reward(14)
	check(not story.set_fact("m15.escorted"), "van must reach lagoon")
	visit("lagoon_gate")
	check(story.current_step().id == "escort_van", "requires van")
	event("m15.escorted")
	event("fight.m15_gate.won")
	reward(15)
	event("fight.m16_sand.won")
	check(story.show("standoff") and not story.show("standoff"), "standoff once")
	finish("scene", "standoff")
	check(story.set_fact("finale." + ending), "finale")
	for other in ["broadcast", "pier_clean", "deal"]:
		check(not story.set_fact("finale." + other), "latched ending")
		check(story.line.has_fact("finale." + other) == (ending == other), "exclusive fact")
	story.look()
	finish("scene", "act4_end")
	reward(16)
	reload_campaign()
	finish("epilogue", "epilogue")
	inspect("epilogue_ticket")
	check(story.line.done_stop_count() == 17 and story.pending.is_empty()
			and story.line.holds(["fact freeroam.forever", "fact epilogue.complete"]), "free roam")
