extends SceneTree
## The real sandbox with a flat floor. Advance cinema by skipping each filmed
## exchange, and drive the same choice buttons, spots and street as the game.
const Fixture := preload("res://tests/test_sandbox_host.gd").Fixture
const DT := 1.0 / 60.0
const LASTING := {"pe": ["wind_multiplier", "flow_multiplier"], "civic": ["patience_seconds"], "physics": ["impact_multiplier", "handling_multiplier"], "english_art": ["tip_multiplier"]}
var game
var host
var story
var life
var choice
var loc
var failures := 0
var log_watch := preload("res://tests/test_sandbox_host.gd").Watch.new()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _initialize() -> void:
	OS.add_logger(log_watch)
	run.call_deferred()


func run() -> void:
	game = Fixture.new()
	root.add_child(game)
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "quiff"})
	game.ride.leave()
	story = host.story
	story.pending.clear()
	life = host.activities
	choice = host.choice
	loc = host.loc
	var saved: Dictionary = host.snapshot()
	for language in ["en", "vi"]:
		host.restore(saved)
		loc.language = language
		barista()
		await process_frame
		classes()
		await process_frame
		jobs()
		await process_frame
		dates()
		await process_frame
		training()
		await process_frame
		interruptions()
		await process_frame
		life.clear()
	game.queue_free()
	await process_frame
	OS.remove_logger(log_watch)
	check(log_watch.errors == 0, "engine errors")
	print("Daily life EN/VI failures: ", failures)
	quit(mini(1, failures))


func skip() -> void:
	check(host.scenes.playing(), "expected filmed dialogue")
	host.cinema.skip()


func use(id: String) -> void:
	life.tick(DT)
	var row: Dictionary = host.spots.rows["life." + id]
	var at: Vector3 = row.at if row.at is Vector3 else row.at.global_position
	game.walker.place(at)
	check(host.spots.near(at).id == row.id, "nearest " + id)
	host.spots.use(at)


func barista() -> void:
	life.due("job", "barista")
	var before: int = story.trip.cash
	use("barista")
	skip()
	var orders := []
	for i in 4:
		skip()
		var order: Dictionary = choice._now.ask
		check(not order in orders and loc.pick(order) == choice._ask.text, "order")
		orders.append(order)
		choice._left = 8.0
		var correct: int = story.life.cafe_prices_vnd.keys().find(order.item)
		choice.answer(correct if i else (correct + 1) % 4)
		skip()
	skip()
	check(story.trip.cash == before + 107000 and story.counters["job.barista"] == 1, "shift")
	check(host.hud.spoken_text.text == loc.t("work.done", {"pay":80000, "tips":27000}), "receipt")


func classes() -> void:
	for id in LASTING:
		for what in LASTING[id]: check(story.trained(id, what) == 1.0, "nothing before the lesson: " + what)
	use("physics")
	check(not life.busy and "10:15" in host.hud.spoken_text.text, "closed")
	for id in ["civic", "physics", "english_art"]:
		story.trip.hour = story.life.classes[id].from
		use(id)
		skip()
		for i in 3:
			check(choice.visible and is_finite(choice._left), "timed question")
			choice.answer(i % 2)
			skip()
		skip()
		check(story.counters["class." + id] == 1, id)
	check(story.line.has_fact("probation.attended"), "probation")
	life.due("class", "pe")
	use("pe")
	skip()
	var street = host.street
	for i in 2400:
		if not street.state: break
		var lesson = life.lesson
		if i > 180 and is_finite(lesson.contact) and lesson.contact - street.host.now() < 0.20 and lesson.contact > street.host.now():
			street.press("dodge" if lesson.passed % 2 == 0 else "counter")
		lesson._physics_process(DT)
		street._physics_process(DT)
	check(not street.state, "six timed slips and counters")
	skip()
	check(story.counters.get("class.pe") == 1, "PE attendance")
	var kept: Dictionary = story.snapshot()
	story.restore(kept)
	for id in LASTING:
		for what in LASTING[id]: check(story.trained(id, what) == story.life.classes[id][what] and story.trained(id, what) > 1.0, "lasts, and is saved: " + what)


func jobs() -> void:
	story.trip.hour = 14.0
	for id in ["garage_helper", "beach_attendant", "courier"]:
		var before: int = story.trip.cash
		use(id)
		skip()
		for i in (3 if id == "courier" else 5):
			var label: String = host._resolve(host.spots.rows["life.goal"].label)
			check(label.begins_with("[E] "), "the key stands before: " + label)
			if id == "courier" or (id == "garage_helper" and i == 2):
				host.spots.rows["life.goal"].does.call()
				check(life.route and not life.route.ridden, "walking alone cannot complete the scooter job")
				game.ride.set_down(Transform3D(Basis.IDENTITY, life.route.to + Vector3.RIGHT * 8))
				game.ride.enter()
				game.ride.driver.drive.speed = 3.0
				life.tick(DT)
				game.ride.driver.drive.stop()
				game.walker.place(game.ride.leave())
			if id == "courier" and i == 1:
				life.tick(DT)
				check(":" in life.ticket.text, "courier clock")
				# Past the door on the road, and back again.
				for x in [5.5, 60.0]:
					game.ride.set_down(Transform3D(Basis.IDENTITY, life.route.to + Vector3.RIGHT * x))
					game.ride.enter()
					life.tick(DT)
				check(life.busy and not life.route.is_empty(), "riding past does not end the shift")
				game.ride.set_down(Transform3D(Basis.IDENTITY, life.route.to))
				game.ride.enter()
				life.tick(DT)
				check(game.state() == "car" and host.scenes.playing(), "mounted delivery")
				game.walker.place(game.ride.leave())
			else:
				use("goal")
			if id == "courier": skip()
		skip()
		var tips := 37500 if id == "courier" else 0
		check(story.trip.cash == before + story.life.jobs[id].pay_vnd + tips and story.counters["job." + id] == 1, id)
	lent()
	var purse: int = story.trip.cash
	story.perform(("take cash %d" % purse).split(" "))
	use("noodles")
	check(not story.counters.get("noodles", 0) and host.hud.spoken_text.text == loc.t("train.short_of_cash"), "an empty purse is told")
	story.perform(("give cash %d" % purse).split(" "))
	use("noodles")
	use("rest")
	check(story.counters.noodles == 1 and story.counters.rest == 1 and story.trip.hour == 15.25, "rest")


# Whoever rode the lent scooter off and comes back on foot for another shift is lent one again, and nobody who has one standing there.
func lent() -> void:
	var was: Vector3 = game.walker.body
	var standing: Array = game.ride.fleet.standing
	var there := func() -> Array: return standing.filter(func(row): return String(row.get("id", "")).begins_with("life.evo.") and row.at.origin.distance_to(game.walker.body) < 20)
	game.walker.place(Vector3(400, 0, 400))
	life.loan_bike()
	check(there.call().size() == 1, "a scooter is lent")
	life.loan_bike()
	check(there.call().size() == 1, "and not a second beside it")
	standing.erase(there.call()[0])
	life.loan_bike()
	check(there.call().size() == 1, "another one when the first was ridden off")
	for row in there.call():
		standing.erase(row)
		game.town.footing.blocks.erase(row.id)
	game.walker.place(was)


func dates() -> void:
	story.trip.hour = 14
	use("shop.haiau_cafe")
	choice.answer(0)
	check(story.counters["gift.peach_tea"] == 1, "tea")
	for friend in life.dates.friends:
		var id: String = friend.id
		story.set_fact(friend.unlock.trim_prefix("fact "))
		if id == "linh":
			use("friend.linh")
			choice.answer(2)
			skip()
			check(story.counters["regard.linh"] == 2, "favourite")
		use("friend." + id)
		choice.answer(1)
		choice.answer(0)
		skip()
		use("goal")
		skip()
		choice.answer(choice._now.answers.find_custom(func(row): return row.good))
		skip()
		check(story.counters["regard." + id] == (4 if id == "linh" else 2), id + ": Civic Ed adds its share")
		use("friend." + id)
		choice.answer(1)
		skip()
		check(not life.busy, "daily limit")
	check(host.scenes._photo() == "linh", "photograph")
	story.perform("hours 24".split(" "))
	use("friend.my")
	choice.answer(1)
	choice.answer(1)
	skip()
	check(life.route.place == "haiau_scooter_cruise", "My chose the cruise")
	var waiting: Vector3 = life.dates.meeting.at
	use("goal")
	check(life.busy and not life.route.ridden, "arriving on foot is not a scooter ride")
	game.ride.set_down(Transform3D(Basis.IDENTITY, waiting + Vector3.RIGHT * 40))
	game.ride.enter()
	game.ride.driver.drive.speed = 2.0
	life.dates.tick(DT)
	check(not life.dates.riding() and life.dates.people.my.global_position.distance_to(waiting) < 0.1, "My waits where invited")
	game.ride.set_down(Transform3D(Basis.IDENTITY, waiting + Vector3.RIGHT))
	life.dates.tick(DT)
	check(life.dates.riding(), "My joins near the invitation")
	game.walker.place(game.ride.leave())
	life.dates.tick(DT)
	var kerb: Vector3 = life.dates.people.my.global_position
	check(kerb.distance_to(waiting) < 4.0 and not life.dates.riding(), "My gets off at the kerb")
	game.ride.set_down(Transform3D(Basis.IDENTITY, kerb + Vector3.RIGHT * 30))
	game.ride.enter()
	life.dates.tick(DT)
	check(not life.dates.riding() and life.dates.people.my.global_position == kerb, "My stays behind on a distant remount")
	game.ride.set_down(Transform3D(Basis.IDENTITY, kerb + Vector3.RIGHT))
	life.dates.tick(DT)
	check(life.dates.riding(), "return to collect My")
	game.ride.set_down(Transform3D(Basis.IDENTITY, life.route.to))
	game.ride.driver.drive.speed = 2.0
	life.tick(DT)
	game.parts.driving._pose_riders(DT)
	check(life.dates.riding() and game.parts.driving.passenger.visible and not life.dates.people.has("my"), "My sits on the pillion instead of waiting at the mark")
	game.ride.driver.drive.stop()
	check(host.spots.use(host.position(), true), "end the cruise at the mark")
	skip()
	choice.answer(0)
	skip()
	check(not life.busy and story.counters["date.my"] == story.trip.day, "cruise conversation completes")
	game.walker.place(game.ride.leave())


func training() -> void:
	var before: int = story.trip.cash
	use("mat")
	choice.answer(0)
	choice.answer(1)
	skip()
	var street = host.street
	for i in 2600:
		if not street.state: break
		if life.lesson.contact - street.host.now() < 0.2: street.press("counter")
		life.lesson._physics_process(DT)
		street._physics_process(DT)
	check(not street.state and story.learned.has("boxing_slip"), "training")
	check(before - story.trip.cash == story.moves.boxing_slip.cost_vnd, "fee")

	check(not story.learned.has("boxing_12hook"), "first move reserved")
	check(not story.counters.has("m1.training"), "paid practice cannot advance the timed introduction")
	use("mat")
	choice.answer(2)
	choice.answer(0)
	check(not life.busy and host.hud.spoken_text.text == loc.t("train.locked"), "Wing Chun locked")
	story.line.done_stops[story.line.stops[3].id] = true
	story.perform("give cash 500000".split(" "))
	before = story.trip.cash
	for attempt in 2:
		use("mat")
		choice.answer(2)
		choice.answer(0)
		if not attempt: skip()
		skip()
		check(street.state == "fight" and street.host.style == "wing_chun", "Wing Chun open")
		for i in 600:
			if not street.state: break
			if life.lesson.contact - street.host.now() < 0.2: street.press("counter")
			life.lesson._physics_process(DT)
			street._physics_process(DT)
		check(not street.state and story.learned.has("wingchun_pak_chop"), "Pak Sao")
		check(before - story.trip.cash == 250000, "only first lesson costs money")


func interruptions() -> void:
	story.trip.hour = 15.0
	var before: int = story.trip.cash
	use("barista")
	skip()
	skip()
	choice.answer(-1)
	check(not life.busy and story.trip.cash == before, "cancel café")
	use("garage_helper")
	skip()
	game.walker.place(life.route.to + Vector3.RIGHT * 40)
	life.tick(DT)
	check(not life.busy and story.trip.cash == before, "abandoned job")
	use("courier")
	skip()
	var saved: Dictionary = host.snapshot()
	host.restore(saved)
	check(not life.busy and not life.route and not host.spots.rows.has("life.goal"), "route cancelled on load")
	check(story.trip.cash == before and story.counters["regard.linh"] == 4, "regard saved")
	life.tick(DT)
	host.missions.people.linh = Node3D.new()
	host.missions.ticked.emit()
	check(not life.dates.people.has("linh") and not host.spots.rows.has("life.friend.linh"), "mission owns Linh")
	host.missions.people.linh.free()
	host.missions.people.erase("linh")
	# My stands beside them in the yard and has been out with the player as well.
	story.trip.hour = 8.5
	story.perform("hours 24".split(" "))
	life.dates.tick(DT)
	use("friend.linh")
	choice.answer(1)
	choice.answer(0)
	skip()
	check(host.hud._lines.any(func(row): return row.line.en.begins_with("Relax, I'm not fighting") and row.line.who == "my"), "My has seen it")
	game.walker.place(life.route.to + Vector3.RIGHT * 1000)
	life.tick(DT)
	check(not life.busy and story.counters["date.linh"] != story.trip.day, "walk away without spending a date")
