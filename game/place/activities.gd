extends Node3D
## Daily offers belong to the town. Only completed events belong to the save.
signal answered(index: int)

var sandbox
var story
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://story/activities.json"))
var required := {}
var run := 0
var busy := false


func setup(host) -> void:
	sandbox = host
	story = host.story


func due(kind: String, id: String) -> void:
	required[kind] = id


func clear() -> void:
	run += 1
	busy = false
	required.clear()
	sandbox.spots.clear("life.")
	answered.emit(-1)


func tick(_dt: float) -> void:
	if busy: return
	var job: Dictionary = story.life.jobs.barista
	sandbox.spots.offer("life.barista", sandbox.scenes.frame(job.place).origin, 3.0, "hud.prompt.job",
		_start.bind("job", "barista"), {"job": words.jobs.barista.title}, {"first": required.get("job") == "barista"})


func _ask(question, answers: Array, options := {}) -> int:
	sandbox._ui(true)
	sandbox.choice.ask(question, answers, answered.emit, options.merged({"leave": "hud.prompt.leave"}))
	return await answered


func _notice(key: String, vars := {}) -> void:
	sandbox.hud.say({"en": sandbox.loc._ui.en[key], "vi": sandbox.loc._ui.vi[key]}, 3.0, vars)


func _time(hour: float) -> String:
	return "%02d:%02d" % [int(hour), roundi(fmod(hour, 1.0) * 60)]


func _start(kind: String, id: String) -> void:
	if busy: return
	var config: Dictionary = story.life.jobs[id]
	if required.get(kind) != id and not story.available(kind, id):
		_notice("work.closed", {"from": _time(config.from), "to": _time(config.to)})
		return
	busy = true
	var token := run
	sandbox.spots.clear("life.")
	var rows: Dictionary = words.jobs[id]
	await sandbox.converse(rows.intro, config.place)
	if token != run: return
	var tips := await _barista(token, rows, config)
	if token != run: return
	if tips >= 0:
		await sandbox.converse(rows.done, config.place)
		if token != run: return
		var before: int = story.trip.cash
		if story.complete_activity(kind, id, tips):
			if required.get(kind) == id: required.erase(kind)
			sandbox.sound("paid")
			_notice("work.done", {"pay": config.pay_vnd, "tips": story.trip.cash - before - config.pay_vnd})
	busy = false


func _barista(token: int, rows: Dictionary, config: Dictionary) -> int:
	var drinks: Array = story.life.cafe_prices_vnd.keys()
	var answers := drinks.map(func(id): return {"text": "item." + id})
	var orders: Array = rows.orders.duplicate()
	orders.shuffle()
	var tips := 0
	for order in orders.slice(0, int(config.orders)):
		await sandbox.converse([order], config.place)
		if token != run: return -1
		var index := await _ask(order, answers, {"over": rows.title, "seconds": 12.0})
		if token != run: return -1
		var left: float = sandbox.choice._left
		if index < 0 and left > 0: return -1
		var right: bool = index >= 0 and drinks[index] == order.item
		if right: tips += 5000 + 500 * ceili(left)
		sandbox.sound("serve" if right else "wrong")
		await sandbox.converse([(rows.right if right else rows.wrong).pick_random()], config.place)
		if token != run: return -1
	return tips
