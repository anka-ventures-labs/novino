extends SceneTree

const Activities := preload("res://place/activities.gd")
const Story := preload("res://place/story.gd")
var loc := preload("res://place/loc.gd").new()
var spots := preload("res://place/spots.gd").new()
var choice := preload("res://ui/choice.gd").new()
var life := Activities.new()
var story
var scenes = self
var hud = self
var heard := []
var notices := []
var failures := 0


func frame(_place): return Transform3D.IDENTITY
func _ui(_open): pass
func sound(_id): pass
func converse(rows, _place): heard.append_array(rows)
func say(row, _seconds, vars): notices.append(loc.pick(row, vars))


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _init() -> void:
	quit(1)
	choice.setup(loc)
	for language in ["en", "vi"]:
		loc.language = language
		story = Story.new(loc)
		story.pending.clear()
		life.setup(self)
		life.due("job", "barista")
		life.tick(0)
		var before: int = story.trip.cash
		check(spots.use(Vector3.ZERO), "café")
		var orders := []
		for i in 4:
			var order: Dictionary = choice._now.ask
			check(not order in orders and loc.pick(order) in choice._ask.text, "order")
			orders.append(order)
			choice._left = 8.0
			var correct: int = story.life.cafe_prices_vnd.keys().find(order.item)
			choice.answer(correct if i else (correct + 1) % 4)
			check(heard[-1 if i < 3 else -3] in life.words.jobs.barista.right or i < 3, "reply")
		check(story.trip.cash == before + 107000 and story.counters["job.barista"] == 1, "shift")
		check(notices.back() == loc.t("work.done", {"pay":80000, "tips":27000}), "receipt")
		life.clear()
	life.free()
	choice.free()
	print("Daily life EN/VI failures: ", failures)
	quit(mini(1, failures))
