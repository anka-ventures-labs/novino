extends Node
## Permanent choices live with the campaign. The preview owns only a draft.
const Actor := preload("actor.gd")
const Scooter := preload("scooter.gd")
const Screen := preload("res://ui/workshop.gd")
const NOTICES := {"class.english_art.1": "custom.decal.unlocked", "garage.custom_paint": "custom.paint.unlocked"}
var host
var screen := Screen.new()
var saved := {"decal": "", "paint": ""}
var _at: Vector3
var _shown: WeakRef
var _tam: Actor


func setup(sandbox) -> void:
	host = sandbox
	add_child(screen)
	screen.setup(host.loc)
	screen.closed.connect(_closed)
	# In the lane on the approach to the mat. Leave room for sparring and the garage shift.
	_at = host.scenes.frame("old_village_shack").origin.move_toward(host._frame("old_village_shack").origin, 4.0)


func locks() -> Dictionary:
	var line = host.story.line
	var out := {}
	if not line.has_fact("class.english_art.1"):
		for id in Scooter.ART: out[id] = "custom.locked.art"
	if not line.has_fact("race.m8.won"): out.haiau_crew = "custom.locked.tu"
	if not line.has_fact("garage.custom_paint"):
		for id in Scooter.PAINT:
			if id: out[id] = "custom.locked.tu"
	return out


func _own() -> bool:
	var ride = host.main.ride
	return ride.folder == Scooter.EVO and ride._identity == Scooter.OWN


# The garage shift is the time Chú Tám is in. Put him under Activities,
# so he steps aside for a film or a fight just as the other hosts do.
func _teacher(dt: float) -> void:
	var present: bool = host.story.line.has_fact("village.unlocked") and host.position().distance_to(_at) < 32.0 \
		and host.story.available("job", "garage_helper") and not host.missions.people.has("chu_tam")
	if not present:
		_leave()
		return
	if not _tam:
		_tam = Actor.new()
		host.activities.add_child(_tam)
		_tam.setup(host._wardrobe.dress("chu_tam"), host.main.town.footing.floor_height_at)
		_tam.global_position = host.activities._at("old_village_shack", -1.4, -1.0)
		_tam.look_at(Vector3(_at.x, _tam.global_position.y, _at.z))
	_tam.visible = not host.activities.busy
	_tam.look(host.position() + Vector3.UP * 1.5)
	_tam.talking = host.hud.spoken.visible and host.hud._lines[0].line.get("who") == "chu_tam"
	_tam.step(dt)


func _leave() -> void:
	if _tam:
		_tam.hide()
		_tam.queue_free()
		_tam = null


func tick(dt: float) -> void:
	if host.blocked(): return
	_teacher(dt)
	var line = host.story.line
	# A film or mission card can hush the HUD. Wait for the first free line.
	if not host.hud.spoken.visible:
		for fact in NOTICES:
			var key: String = NOTICES[fact]
			if line.has_fact(fact) and not line.has_fact("shown." + key):
				host.hud.say(host.activities._pair(key))
				line.set_fact("shown." + key)
				break
	if not line.has_fact("village.unlocked") or host.activities.busy or (host.main.ride.seated and not _own()):
		host.spots.drop("workshop")
	elif not host.spots.rows.has("workshop"):
		var prompt: Dictionary = host.activities._pair("custom.prompt")
		for lang in prompt: prompt[lang] = "[E] " + prompt[lang]
		host.spots.offer("workshop", _at, 7.0, prompt, open, {}, {"car": "also"})


func open() -> void:
	if host.blocked() or (host.main.ride.seated and not _own()): return
	host._ui(true)
	host.hud.hide()
	screen.open(saved, locks())


func _closed(apply: bool) -> void:
	host._ui(false)
	host.hud.show()
	if not apply or (screen.decal == saved.decal and screen.paint == saved.paint): return
	var locked := locks()
	if locked.has(screen.decal) or locked.has(screen.paint): return
	saved = {"decal": screen.decal, "paint": screen.paint}
	_shown = null
	var ride = host.main.ride
	var coat := Scooter.finish(saved.paint)
	if _own():
		ride._livery.paint = coat
	elif ride._returned.has(Scooter.OWN):
		# Fleet compares parked rows by identity when caching their distant copies.
		var row: Dictionary = ride._returned[Scooter.OWN]
		var index: int = ride.fleet.standing.find(row)
		var fresh := row.merged({"paint": coat, "livery": row.livery.merged({"paint": coat}, true)}, true)
		ride._returned[Scooter.OWN] = fresh
		ride.fleet.standing[index] = fresh
	sync()
	if _tam and _tam.is_visible_in_tree():
		host.hud.say(host.shout("chu_tam_workshop", "new_look", "chu_tam"))


func restore(data: Dictionary) -> void:
	screen.close()
	_leave()
	_shown = null
	var locked := locks()
	saved = {"decal": "", "paint": ""}
	for key in saved:
		var id: String = data.get(key, "")
		if screen.buttons[key].has(id) and not locked.has(id): saved[key] = id


# Ride reopens its Car on a borrow or load. Fleet rebuilds parked models as
# they come into view. Only a fresh body or a changed choice needs dressing.
func sync() -> void:
	var ride = host.main.ride
	var car = ride.car if _own() else ride.fleet.cars.get(Scooter.OWN)
	if car and (not _shown or car.body != _shown.get_ref()):
		dress(car)
		_shown = weakref(car.body)


func dress(car) -> void:
	Scooter.dress(car, saved.decal, saved.paint)
