extends Node3D
## Daily offers belong to the town. Only completed events belong to the save.
signal answered(index: int)

const Lesson := preload("lesson.gd")
const Marks := preload("res://place/marks.gd")
const Kit := preload("res://ui/kit.gd")
const NOODLES := 30000

var sandbox
var story
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://story/activities.json"))
var required := {}
var run := 0
var busy := false
var lesson
var offered := false
var route := {}
var marks := Marks.new()
var ticket := Kit.label(18, Kit.GOLD)
var dates := preload("dates.gd").new()


func setup(host) -> void:
	sandbox = host
	story = host.story
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(marks)
	marks.add_child(ticket)
	ticket.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ticket.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ticket.offset_top = 75
	ticket.add_theme_constant_override("outline_size", 5)
	ticket.add_theme_color_override("font_outline_color", Kit.NIGHT)
	add_child(dates)
	dates.setup(self)


func due(kind: String, id: String) -> void:
	if route: answered.emit(-1)
	required[kind] = id
	offered = false


func clear() -> void:
	run += 1
	busy = false
	required.clear()
	dates.clear()
	if lesson:
		lesson._end(false)
	_reset()
	answered.emit(-1)


func _reset() -> void:
	offered = false
	sandbox.spots.clear("life.")
	route = {}
	marks.hide()


func tick(dt: float) -> void:
	dates.tick(dt)
	if route:
		_travel(dt)
	elif not busy and not offered:
		_offers()
	elif not busy and not sandbox.missions.people.has("chu_tam") and not sandbox.spots.rows.has("life.mat"):
		_offers()


func _process(_dt: float) -> void:
	visible = not sandbox.scenes.playing() and not sandbox.street.state
	marks.visible = not route.is_empty() and not sandbox.blocked()


func _at(place: String, x := 0.0, z := 0.0) -> Vector3:
	var at: Vector3 = sandbox.scenes.frame(place) * Vector3(x, 0, z)
	var ground: Vector3 = sandbox.main.town.footing.standing(at)
	return ground if ground.is_finite() else sandbox.scenes.frame(place).origin


func _offers() -> void:
	offered = true
	for id in story.life.jobs:
		var job: Dictionary = story.life.jobs[id]
		var at := _at(job.place, 3.5 if id == "garage_helper" else 0.0)
		sandbox.spots.offer("life." + id, at, 3.0, "hud.prompt.job", start.bind(_work.bind(id)),
			{"job": words.jobs[id].title}, {"first": required.get("job") == id})
	for i in story.life.classes.size():
		var id: String = story.life.classes.keys()[i]
		var at := _at("vinschool_yard", [0, 3.5, -3.5, 7][i])
		sandbox.spots.offer("life." + id, at, 2.8, "hud.prompt.class", start.bind(_work.bind(id)),
			{"subject": words.classes[id].title}, {"first": required.get("class") == id})
	if not sandbox.missions.people.has("chu_tam"):
		sandbox.spots.offer("life.mat", _at("old_village_shack"), 2.5, "hud.prompt.spar", start.bind(_train))
	sandbox.spots.offer("life.rest", _at("sapphire_s1"), 2.5, "hud.prompt.rest", _rest.bind(1.0, 0))
	sandbox.spots.offer("life.noodles", _at("old_village_noodles"), 2.5, "hud.prompt.noodles", _rest.bind(0.25, NOODLES), {"price": NOODLES})
	dates.shops()


func _rest(hours: float, price: int) -> void:
	if story.trip.cash < price:
		_notice("train.short_of_cash")
		sandbox.sound("wrong")
		return
	story.perform(("take cash %d" % price).split(" "))
	story.perform(("hours %s" % hours).split(" "))
	story.increment("noodles" if price else "rest")
	sandbox.main.hour = story.trip.hour
	sandbox.main.light()
	if price: sandbox.sound("paid")


func start(action: Callable) -> void:
	if busy or sandbox.blocked(): return
	busy = true
	_reset()
	var token := run
	await action.call(token)
	if token == run:
		_reset()
		busy = false


func _ask(question, answers: Array, options := {}) -> int:
	sandbox._ui(true)
	sandbox.choice.ask(question, answers, answered.emit, options.merged({"leave": "hud.prompt.leave"}))
	return await answered


func _pair(key: String) -> Dictionary: return {"en": sandbox.loc._ui.en[key], "vi": sandbox.loc._ui.vi[key]}


func _notice(key: String, vars := {}, seconds := 3.0) -> void:
	sandbox.hud.say(_pair(key), seconds, vars)


# How the last thing went, and then what comes next.
func _next(verdict: String, task: Dictionary) -> void:
	_notice(verdict, {}, 1.6)
	sandbox.hud.bark(task)


func _time(hour: float) -> String:
	return "%02d:%02d" % [int(hour), roundi(fmod(hour, 1.0) * 60)]


func _work(token: int, id: String) -> void:
	var school: bool = story.life.classes.has(id)
	var kind := "class" if school else "job"
	var config: Dictionary = story.life.classes[id] if school else story.life.jobs[id]
	var rows: Dictionary = words.classes[id] if school else words.jobs[id]
	if required.get(kind) != id and not story.available(kind, id):
		_notice("class.closed" if school else "work.closed", {"from": _time(config.from), "to": _time(config.to)})
		return
	if id == "barista" and story.current_step().get("id") == "barista_shift":
		if story.trip.hour < 13.0 or story.trip.hour >= 18.0:
			story.perform(PackedStringArray(["hours", str(fposmod(13.0 - story.trip.hour, 24.0))]))
	await sandbox.converse(rows.intro, config.place)
	if token != run: return
	var tips := 0
	match id:
		"barista": tips = await _barista(token, rows, config)
		"courier": tips = await _courier(token, rows)
		"beach_attendant", "garage_helper": tips = await _tasks(token, rows, config)
		"pe":
			if not await _practice(rows.cues): return
		_:
			if not await _quiz(token, rows, config): return
	if token != run or tips < 0: return
	await sandbox.converse(rows.done, "" if id == "courier" else config.place)
	if token != run: return
	var before: int = story.trip.cash
	if not story.complete_activity(kind, id, tips): return
	if required.get(kind) == id: required.erase(kind)
	if school:
		_notice("class.done")
		var count: int = story.counters.attendance
		var total: int = story.life.probation_classes
		if count <= total:
			var key := "class.probation_done" if count == total else "class.probation"
			sandbox.hud.bark({"en": sandbox.loc._ui.en[key], "vi": sandbox.loc._ui.vi[key]}, 3.0, {"done": count, "of": total})
	else:
		sandbox.sound("paid")
		_notice("work.done", {"pay": config.pay_vnd, "tips": story.trip.cash - before - config.pay_vnd})


func _quiz(token: int, rows: Dictionary, config: Dictionary) -> bool:
	var questions: Array = rows.get("questions", rows.get("tasks")).duplicate()
	questions.shuffle()
	for question in questions.slice(0, 3):
		var choices: Array = question.answers.duplicate()
		choices.shuffle()
		var answer := await _ask(question.ask, choices, {"seconds": config.seconds / 3.0, "over": rows.title})
		if token != run: return false
		if answer < 0:
			if sandbox.choice._left > 0.0: return false
			continue
		await sandbox.converse([choices[answer].reply], config.place)
		if token != run: return false
	return true


func _practice(cues: Dictionary, move := {}) -> bool:
	lesson = Lesson.new()
	add_child(lesson)
	var won: bool = await lesson.begin(sandbox, cues, move)
	lesson.queue_free()
	lesson = null
	return won


func _train(token: int) -> void:
	var styles := ["boxing", "muay_thai", "wing_chun"]
	var style := await _ask("train.title", styles.map(func(id): return {"text": "hud.style." + id}))
	if token != run or style < 0: return
	var moves: Array = story.moves.values().filter(func(row): return row.discipline == styles[style])
	var choices := []
	for row in moves:
		choices.append({"text": row.name, "note": "train.cost", "vars": {"price": 0 if story.learned.has(row.id) else row.cost_vnd}})
	var pick := await _ask("train.title", choices)
	if token != run or pick < 0: return
	var move: Dictionary = moves[pick]
	var known: bool = story.learned.has(move.id)
	if not known:
		var unlocked: bool = move.unlock == "intro"
		if not unlocked:
			var index := int(move.unlock.trim_prefix("after_m"))
			unlocked = story.line.is_stop_done(story.line.stops[index].id)
		if move.id == "boxing_12hook" or not unlocked:
			_notice("train.locked")
			return
		if story.trip.cash < move.cost_vnd:
			_notice("train.short_of_cash")
			return
		var unlock := "chu_tam_wingchun_unlock"
		if move.discipline == "wing_chun" and not story.line.has_fact(unlock):
			await sandbox.converse(story.dialogue(unlock), "old_village_shack")
			if token != run: return
			story.set_fact(unlock)
	var teacher := {"who": "chu_tam"}
	await sandbox.converse([move.line.merged(teacher), move.coach_tip.merged(teacher)], "old_village_shack")
	if token != run: return
	if not await _practice({}, move) or token != run: return
	if known or story.learn_move(move.id):
		_notice("train.learned", {"move": move.name})


func _barista(token: int, rows: Dictionary, config: Dictionary) -> int:
	var drinks: Array = story.life.cafe_prices_vnd.keys()
	var answers := drinks.map(func(id): return {"text": "item." + id})
	var orders: Array = rows.orders.duplicate()
	orders.shuffle()
	var tips := 0
	var served := 0
	var verdict := "work.start"
	var rush: bool = story.current_step().get("id") == "barista_shift"
	var tickets := orders.slice(0, int(config.orders))
	while tickets:
		var order: Dictionary = tickets.pop_front()
		await sandbox.converse([order], config.place)
		if token != run: return -1
		var count := _pair("hud.goal.orders")
		var over := {"en": count.en + "   ·   " + _pair(verdict).en, "vi": count.vi + "   ·   " + _pair(verdict).vi}
		var index := await _ask(order, answers, {"over": over, "seconds": 12.0, "vars": {"done": served, "of": int(config.orders)}})
		if token != run: return -1
		var left: float = sandbox.choice._left
		if index < 0 and left > 0: return -1
		var right: bool = index >= 0 and drinks[index] == order.item
		if right:
			tips += 5000 + 500 * ceili(left)
			served += 1
		elif rush:
			tickets.append(order)
		verdict = "work.too_late" if index < 0 else "work.poor" if not right else "work.perfect" if left > 6.0 else "work.good"
		sandbox.sound("serve" if right else "wrong")
		await sandbox.converse([(rows.right if right else rows.wrong).pick_random()], config.place)
		if token != run: return -1
	return tips


func _tasks(token: int, rows: Dictionary, config: Dictionary) -> int:
	var steps := [Vector2(4, 1), Vector2(3, 5), Vector2(-2, 5), Vector2(-4, 1), Vector2(0, -2)]
	for i in rows.tasks.size():
		var task: Dictionary = rows.tasks[i].text
		_next("work.good" if i else "work.start", task)
		var at := _at(config.place, steps[i].x, steps[i].y)
		var riding: bool = config.place == "old_village_shack" and i == 2
		if riding:
			at = sandbox._frame("old_village_edge").origin
			loan_bike()
		elif config.place == "old_village_shack" and i == 3:
			at = _at("old_village_shack", 1.0, -1.0)
		elif config.place == "lagoon_beach":
			# The beach sign is at a road crossing. Work on the sand instead.
			at = [_at("lagoon_palm_huts", -7, 8), _at("lagoon_palm_huts", 3, -4),
				_at("lagoon_beach"), _at("lagoon_palm_huts", 6, 0), _at("lagoon_pier", -6, 0)][i]
		# The words are Neon's. Only the cap of the key goes before them, as every other prompt has it.
		if await travel(at, {"en": "[E] " + task.en, "vi": "[E] " + task.vi}, {}, 100.0 if riding or i == 3 or config.place == "lagoon_beach" else 20.0, INF, 0, "", riding) < 0 or token != run: return -1
		sandbox.sound("stamp")
	return 0


## A scooter for who needs one now. The one that was lent here before may have been ridden off, and wheels.stand() would only give back its name.
func loan_bike(near := Vector3.INF) -> void:
	var at: Vector3 = near if near.is_finite() else sandbox.position()
	var reach := 5.0 if near.is_finite() else 20.0
	if sandbox.main.ride.bike and sandbox.main.ride.car.sheet.has("pillion") and sandbox.main.ride.away(at) < reach: return
	at += Vector3.RIGHT * 3
	var id := "life.evo." + str(at.snapped(Vector3.ONE * 20))
	var nth := 1
	while sandbox.wheels._rows.has(id):
		var row: Dictionary = sandbox.wheels._rows[id]
		if row in sandbox.main.ride.fleet.standing and not row.get("fallen", false) and row.at.origin.distance_to(near if near.is_finite() else at) < reach: return
		nth += 1
		id = id.get_slice("#", 0) + "#%d" % nth
	sandbox.wheels.stand(sandbox.missions.EVO, at, 0.0, {"locked": false, "id": id})


func _courier(token: int, rows: Dictionary) -> int:
	loan_bike()
	var parcels: Array = rows.parcels.duplicate()
	parcels.shuffle()
	var tips := 0
	var verdict := "work.start"
	for i in 3:
		var parcel: Dictionary = parcels[i]
		_next(verdict, parcel.text)
		var to := _at(parcel.to)
		var seconds: float = 30 + sandbox.position().distance_to(to) / 5.0
		var result := await travel(to, "hud.prompt.deliver", {}, 160.0, seconds, i, parcel.to, true)
		if token != run or result < 0: return -1
		if result: tips += 10000
		verdict = "work.perfect" if result else "work.too_late"
		sandbox.sound("serve")
		await sandbox.converse([parcel.thanks if result else rows.late.pick_random()], "")
		if token != run: return -1
	return tips


## Waiting in the world never pauses movement. A detour is fine, but walking
## well past the closest approach, or away again after arrival, ends the trip.
## Only feet arrive: a scooter on the road may pass the door and turn round.
func travel(at: Vector3, label, vars: Dictionary, slack: float, seconds := INF, delivered := 0, place := "", bike := false) -> int:
	route = {"to": at, "best": sandbox.position().distance_to(at), "slack": slack,
		"there": false, "left": seconds, "delivered": delivered, "place": place, "bike": bike, "ridden": false}
	var delivery := is_finite(seconds)
	ticket.visible = delivery
	ticket.text = ""
	sandbox.spots.offer("life.goal", at, 5.0 if delivery else 2.2, label, _arrive, vars, {"car": "also" if delivery or bike else "no", "first": true})
	var result: int = await answered
	sandbox.spots.drop("life.goal")
	route = {}
	marks.hide()
	return result


func _arrive() -> void:
	var alone: bool = route.place == "haiau_scooter_cruise" and not dates.riding() and dates.meeting.at.distance_to(route.to) > 5.0
	if route.bike and (not route.ridden or alone):
		_notice("help.ride")
		return
	answered.emit(1 if route.left > 0 else 0)


func _travel(dt: float) -> void:
	if route.bike and sandbox.main.state() == "car" and sandbox.main.ride.bike:
		if absf(sandbox.main.ride.driver.speed()) > 0.5 and (route.place != "haiau_scooter_cruise" or dates.riding()): route.ridden = true
	var gap: float = sandbox.position().distance_to(route.to)
	route.best = minf(route.best, gap)
	if gap < 6.0 and sandbox.main.state() == "foot": route.there = true
	if gap > route.best + (14.0 if route.there else route.slack):
		answered.emit(-1)
		return
	var label: String = sandbox.loc.t("hud.goal.distance", {"metres": roundi(gap)})
	if route.place: label = sandbox.loc.t("place." + route.place) + "  ·  " + label
	if is_finite(route.left):
		# The host binds Use only on foot. Riding through the mark hands it over.
		if sandbox.main.state() == "car" and gap <= 5.0 and (not route.bike or route.ridden):
			_arrive()
			return
		route.left -= dt
		var left := maxi(0, ceili(route.left))
		ticket.text = "%02d:%02d   " % [floori(left / 60.0), left % 60] + sandbox.loc.t(
			"hud.goal.deliveries", {"done": route.delivered, "of": 3})
		if route.left < -120.0:
			answered.emit(-1)
			return
	marks.taken = sandbox.taken() + ([ticket.get_global_rect()] if ticket.visible else [])
	marks.show_marks(sandbox.main.camera, [{"at": route.to + Vector3.UP * 1.8, "key": "•", "label": label, "near": 1.0}])
