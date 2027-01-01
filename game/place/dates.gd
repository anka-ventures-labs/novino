extends Node3D
## Only this afternoon's meeting and the actors are temporary. Inventory,
## regard and the last completed date live in Story.
const Actor := preload("actor.gd")
var friends: Array = JSON.parse_string(FileAccess.get_file_as_string("res://story/regards.json"))
var life
var host
var story
var people := {}
var meeting := {}
var stock := {}


func setup(owner_) -> void:
	life = owner_
	host = life.sandbox
	story = life.story
	stock = {"haiau_cafe": story.life.cafe_prices_vnd.keys(), "vincom_plaza": story.life.gift_prices_vnd.keys().slice(0, 4),
		"saobien_shop": story.life.gift_prices_vnd.keys().slice(4)}
	host.missions.ticked.connect(_yield_to_missions)


func clear() -> void:
	meeting = {}
	for id in people.keys(): _remove(id)


func _remove(id: String) -> void:
	host.spots.drop("life.friend." + id)
	people[id].hide()
	people[id].queue_free()
	people.erase(id)


func _yield_to_missions() -> void:
	for id in host.missions.people:
		if people.has(id): _remove(id)
		if meeting.get("id") == id and life.route: life.answered.emit(-1)
	if host.missions.people.has("chu_tam"):
		host.spots.drop("life.mat")


func tick(dt: float) -> void:
	if meeting.get("place") == "haiau_scooter_cruise":
		var ride = host.main.ride
		if ride.seated and ride.bike and ride.car.sheet.has("pillion"):
			if not meeting.aboard and meeting.at.distance_to(host.position()) < 6.0 and host.main.town.footing.hit(meeting.at, host.position(), 0.1) < 0:
				meeting.aboard = true
			if meeting.aboard: meeting.last = ride.car.global_transform
		elif meeting.aboard:
			meeting.aboard = false
			var beside: Vector3 = host.main.town.footing.standing(meeting.last * Vector3(1, 0, 0.4))
			meeting.at = beside if beside.is_finite() else host.position()
	for i in friends.size():
		var friend: Dictionary = friends[i]
		var id: String = friend.id
		var place := ""
		if not host.missions.people.has(id) and story.line.holds([friend.unlock]):
			for shift in friend.schedule:
				if story.trip.hour >= shift.from and story.trip.hour < shift.to: place = shift.place
			if meeting.get("id") == id:
				place = meeting.place
				if riding(): place = ""
		if people.has(id) and people[id].get_meta("place") != place: _remove(id)
		if not place: continue
		if not people.has(id):
			var actor := Actor.new()
			add_child(actor)
			actor.setup(host._wardrobe.dress(id), host.main.town.footing.floor_height_at)
			actor.set_meta("place", place)
			actor.global_position = meeting.at if meeting.get("id") == id else _waits(place, i)
			actor.rotation.y = host.scenes.frame(place).basis.get_euler().y + PI
			people[id] = actor
		var who = people[id]
		who.look(host.position() + Vector3.UP * 1.55 if who.global_position.distance_to(host.position()) < 6 else null)
		who.step(dt)
		if not life.busy:
			host.spots.offer("life.friend." + id, who, 2.3, "hud.prompt.talk", life.start.bind(_visit.bind(friend)), {"who": friend.name})


# Where a friend stands who is out at this hour: a step beside the place, or where data/novino/stages.json says, for some places have a road there.
func _waits(place: String, i: int) -> Vector3:
	var there: Array = host.scenes.stages[place].get("friend", [-2.0 if i % 2 else 2.0, 3.5])
	return life._at(place, there[0], there[1])


func shops() -> void:
	for place in stock:
		host.spots.offer("life.shop." + place, life._at(place, -3.0, 0), 2.3, "hud.prompt.shop",
			life.start.bind(_buy.bind(place)))


func _price(id: String) -> int:
	return story.life.cafe_prices_vnd.get(id, story.life.gift_prices_vnd.get(id, 0))


func _buy(token: int, place: String) -> void:
	var choices := []
	for id in stock[place]:
		choices.append({"text": "hud.prompt.buy", "vars": {"item": "item." + id, "price": _price(id)}, "on": story.trip.cash >= _price(id)})
	var pick: int = await life._ask("place." + place, choices)
	if token != life.run or pick < 0: return
	var item: String = stock[place][pick]
	if story.trip.cash < _price(item): return
	story.perform(("take cash %d" % _price(item)).split(" "))
	story.increment("gift." + item)
	host.sound("paid")


func _regard(id: String, points: int) -> void:
	var key := "regard." + id
	for i in points:
		if story.counters.get(key, 0) < 4: story.increment(key)


# Flirting in front of somebody else who has been charmed. She only says so: it costs nothing.
func _caught(id: String) -> void:
	for row in host._guard_lines.romance_jealousy.caught_two:
		var other: String = row.speaker
		if other == id or not people.has(other) or story.counters.get("regard." + other, 0) < 1: continue
		var at: Vector3 = people[other].global_position
		if at.distance_to(host.position()) > 12.0 or host.main.town.footing.hit(at, host.position(), 0.02) >= 0: continue
		host.hud.bark(row.merged({"who": other}))
		return


func _visit(token: int, friend: Dictionary) -> void:
	var id: String = friend.id
	var rows: Dictionary = life.words.dates[id]
	var level := clampi(story.counters.get("regard." + id, 0), 1, 4)
	var stage: Dictionary = friend.stages[level - 1]
	var choices := [{"text": "hud.prompt.talk", "vars": {"who": friend.name}}, {"text": "hud.prompt.date", "vars": {"who": friend.name}}]
	var gifts := []
	for place in stock:
		for item in stock[place]:
			if story.counters.get("gift." + item, 0) > 0:
				gifts.append(item)
				choices.append({"text": "hud.prompt.gift", "vars": {"item": "item." + item, "who": friend.name}})
	# Keep every menu within Choice's six numbered answers. A large
	# inventory gets one group per shop, then the items from that shop.
	var groups := []
	if gifts.size() > 4:
		choices.resize(2)
		for place in stock:
			var group: Array = stock[place].filter(func(item): return item in gifts)
			if group:
				groups.append(group)
				choices.append({"text": "place." + place})
	var pick: int = await life._ask(stage.title, choices, {"over": friend.role})
	if token != life.run or pick < 0: return
	if pick >= 2 and groups:
		gifts = groups[pick - 2]
		choices = gifts.map(func(item): return {"text": "hud.prompt.gift", "vars": {"item": "item." + item, "who": friend.name}})
		pick = await life._ask(stage.title, choices, {"over": friend.role})
		if pick < 0: return
		pick += 2
	if token != life.run or pick < 0: return
	if pick == 0:
		await host.converse([stage.line.merged({"who": id})])
	elif pick >= 2:
		var gift: String = gifts[pick - 2]
		story.counters["gift." + gift] -= 1
		var liked: bool = gift in friend.favorite_gifts
		_regard(id, 2 if liked else 1)
		await host.converse([(rows.gift.liked if liked else rows.gift.fine).pick_random()])
		if token == life.run: _caught(id)
	elif story.counters.get("date." + id, -1) == story.trip.day:
		await host.converse([rows.busy.pick_random()])
	else:
		await _invite(token, friend, rows)


func riding() -> bool:
	return meeting.get("aboard", false) and host.main.ride.seated and host.main.ride.bike


func _invite(token: int, friend: Dictionary, rows: Dictionary) -> void:
	var id: String = friend.id
	var choices: Array = friend.date_spots.map(func(place): return {"text": "place." + place})
	var pick: int = await life._ask("hud.prompt.date", choices, {"vars": {"who": friend.name}})
	if token != life.run or pick < 0: return
	await host.converse(rows.ask)
	if token != life.run: return
	_caught(id)
	var place: String = friend.date_spots[pick]
	var at: Vector3 = life._at(place)
	meeting = {"id": id, "place": place, "at": at}
	var cruise := place == "haiau_scooter_cruise"
	if cruise:
		meeting.at = people[id].global_position if people.has(id) else host.position()
		meeting.aboard = false
		life.loan_bike(meeting.at)
	var arrival: int = await life.travel(at, "hud.prompt.sit_with", {"who": friend.name}, 160.0, INF, 0, place, cruise)
	if token != life.run: return
	meeting = {}
	if arrival < 0:
		host.hud.bark(rows.bye.pick_random())
		return
	var lines: Array = rows.spots[place]
	await _sit(lines.slice(0, -1), place)
	if token != life.run: return
	var answer: int = await life._ask(lines[-2], lines.back().choice, {"leave": "hud.prompt.leave_date"})
	if token != life.run: return
	if answer < 0:
		host.hud.bark(rows.bye.pick_random())
		return
	var response: Dictionary = lines.back().choice[answer]
	await _sit([response.reply, rows.bye.pick_random()], place)
	if token != life.run: return
	story.counters["date." + id] = story.trip.day
	# Civic Ed: whoever has learned to talk is liked a little sooner.
	if response.good: _regard(id, 1 + int(story.trained("civic", "charm", 0.0)))


func _sit(rows: Array, place: String) -> void:
	host.converse(rows, place)
	if not host.scenes.playing(): return
	var hour: float = {"s1_coffee": 15, "ngoc_trai_sunset": 17.6, "vinschool_bench": 16.5, "haiau_closing_shift": 21,
		"haiau_scooter_cruise": 20, "lagoon_dusk_pier": 17.8, "technopark_blue_hour": 18.3, "vinuni_arches": 15, "lagoon_palm_huts": 17}.get(place, -1.0)
	if hour >= 0: host.scene_begins(hour, false)
	# talk() normally schedules a standing gesture for each speaker.
	# Keep this conversation seated and lower the matching camera setups.
	for shot in host.scenes._shots: shot.beats.clear()
	var seated := true
	for actor in host.cinema.cast.values():
		if not actor.act("sit_kerb", 1e6): seated = false
	if seated:
		for shot in host.cinema._scene.shots:
			for point in ["from", "look", "to"]: shot.cam[point][1] -= 0.55
	await host.scenes.finished
