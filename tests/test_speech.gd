extends "res://tests/test_sandbox_host.gd"
## Who moves whose mouth: scenes, people met on the way, guards who shout, fights. On the one-lane street of test_sandbox_host.gd.
##   sh tools/mac.sh test tests/test_speech.gd
const Words := preload("res://place/people/words.gd")
const Stock := preload("res://place/people/stock.gd")
const Meal := preload("res://place/meal.gd")
const Chatter := preload("res://place/chatter.gd")
const Crowd := preload("res://addons/anka_world/people/crowd.gd")


func run() -> void:
	create_timer(60.0).timeout.connect(func(): push_error("Speech timeout"); quit(1))
	game = Fixture.new()
	root.add_child(game)
	host = game.sandbox
	await process_frame
	host.loc.language = "en"
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.set_process(false)
	scene()
	street()
	crowd()
	await strangers()
	fight()
	game.free()
	await process_frame
	OS.remove_logger(watch)
	failures += watch.errors
	if not failures: print("SPEECH OK")
	quit(int(failures > 0))


# One picture of the game, in the order in which the engine goes through it.
func picture(dt := DT) -> void:
	if host.scenes.playing(): host.present(dt)
	host.hud._process(dt)
	host.speech.tick()
	for figure in get_nodes_in_group("figures"): if figure.life and figure.is_visible_in_tree(): figure.life._process(dt)


func moving(figure) -> float:
	var out := 0.0
	for i in figure.life._names.size(): if figure.life._names[i] in Words.SHAPES: out = maxf(out, figure.life._shown[i])
	return out


func scene() -> void:
	host.story.pending.clear()
	host.converse([{"who": "nam", "en": "Morning! Hop on quickly now, we are really very late.", "vi": "Chào buổi sáng! Lên xe, muộn rồi."}, {"who": "player", "en": "No. You are late.", "vi": "Không. Ông muộn."}, {"who": "nam", "en": "Fine by me.", "vi": "Tùy ông."}])
	check(host.scenes.playing(), "a talk")
	var nam = host.cinema.cast.nam
	var phong = host.cinema.cast.player
	var most := 0.0
	while host.cinema._line < 0: picture()
	for i in 20:
		picture()
		most = maxf(most, moving(nam.figure))
	check(host.speech.who == nam.figure and nam.figure.says == host.speech.line and most > 0.2, "Nam speaks, %.2f" % most)
	check(host.speech.line.words[0][0] == "Morning" and nam.talking, "the words of the screen")
	check(absf(nam.figure.says.t - (host.cinema._time - host.cinema._ends[0])) < 0.05, "in time with the scene, %.3f" % (nam.figure.says.t - host.cinema._time + host.cinema._ends[0]))
	check(not phong.figure.says and not phong.talking and moving(phong.figure) < 0.01, "a listener keeps their mouth shut")
	host.loc.language = "vi"
	picture()
	check(host.speech.line.words[0][0] == "Chào" and nam.figure.says == host.speech.line and nam.figure.says.t > 0.2, "the other language from the same moment")
	# A scene that stands still.
	var t: float = nam.figure.says.t
	for i in 5:
		host.speech.tick()
		nam.figure.life._process(DT)
	check(nam.figure.says.t == t, "no words without time")
	while not nam.figure.says.over(): picture()
	var left := 0
	most = 0.0
	while host.cinema._line == 0:
		picture()
		left += 1
		if host.cinema._line == 0 and left > 12:
			most = maxf(most, moving(nam.figure))
			check(not nam.talking, "hands rest after the last word")
	check(left > 12 and most < 0.02, "the mouth rests while the words still stand there, %d pictures, %.2f" % [left, most])
	for i in 8: picture()
	check(host.speech.who == phong.figure and not nam.figure.says and phong.figure.says.words[0][0] == "Không", "the next line")
	host.cinema.skip()
	picture()
	# The purpose of the mission may stand there already. Nobody says that.
	check(host.speech.who == null and not host.hud.speaks().get("line", {}).get("line", {}).get("who", ""), "a skip ends it")
	check(get_nodes_in_group("figures").all(func(figure): return figure.says == null), "and no mouth goes on")
	host.present(DT)
	while host.scenes.playing(): host.cinema.skip()
	host.story.pending.clear()
	# Two people on the last photograph.
	for id in ["linh", "my", "chi", "trang"]: host.story.counters["regard." + id] = 3
	host.scenes.play({"id": "epilogue"})
	host._filmed()
	while host.scenes.playing() and host.scenes._shots[host.scenes._shot].id != "graduation_polaroid": picture(0.05)
	var said := {}
	while host.scenes.playing() and host.scenes._shots[host.scenes._shot].id == "graduation_polaroid":
		picture(0.05)
		if host.speech.who and host.speech.line.words and not said.has(host.speech.who.id): said[host.speech.who.id] = host.speech.line.words[0][0]
	check(said.get("linh") == "Khoan" and said.get("chi") == "Cười", "each says their own half of it: %s" % said)
	if host.scenes.playing(): host.cinema.skip()
	host._after = Callable()
	host.story.pending.clear()


func street() -> void:
	host.hud.hush()
	host.hud.visible = true
	host.card.hide()
	host.menu.hide()
	game.camera.make_current()
	game.camera.global_position = Vector3(0, 1.6, 0)
	var near: Dictionary = host.guards._add("", Vector3(1, 0, -3))
	var far: Dictionary = host.guards._add("", Vector3(1, 0, -9))
	host._guard_bark("bql_security", "star_1_spot", "bql_guard")
	for i in 25: picture()
	check(host.speech.who == near.actor.figure and near.actor.talking and moving(near.actor.figure) > 0.05, "the nearest guard shouts")
	check(not far.actor.figure.says, "and the other one does not")
	host.menu.show()
	picture()
	check(near.actor.figure.says == null and not near.actor.talking, "a menu stops the mouth")
	host.menu.hide()
	picture()
	check(host.speech.who == near.actor.figure and near.actor.figure.says.t > 0.3, "and it goes on where the words are")
	host.hud.hush()
	for i in 20: picture()
	check(not near.actor.figure.says and moving(near.actor.figure) < 0.02, "nothing to say")
	host.hud.bark({"who": "bql_guard", "from": far.actor.figure, "en": "Over here!", "vi": "Bên này!"})
	picture()
	check(host.speech.who == far.actor.figure, "this very guard")
	host.guards.clear()
	picture()
	host.hud.hush()
	host.hud.bark({"who": "adult_resident", "en": "My cup holder!", "vi": "Cái để cốc của tôi!"})
	host.hud.bark({"en": "Nobody says this.", "vi": "Không ai nói câu này."})
	for i in 400: picture()
	check(host.speech.who == null, "nobody there to say it")
	# Somebody who talks without a line does as before.
	var who = host.missions.person("nam", Vector3(0, 0, -2), Vector3.ZERO)
	who.talking = true
	var most := 0.0
	for i in 60:
		picture()
		most = maxf(most, moving(who.figure))
	check(most > 0.2 and not who.figure.says, "syllables of no language")
	who.talking = false
	host.hud.say({"who": "nam", "en": "Mission line.", "vi": "Lời của nhiệm vụ."})
	for i in 10: picture()
	check(host.speech.who == who.figure and who.talking, "somebody of a mission")
	var began := Time.get_ticks_usec()
	for i in 2000: host.speech.tick()
	print("speech.tick: %.1f us" % ((Time.get_ticks_usec() - began) / 2000.0))
	var cost := []
	for speaks in [false, true]:
		who.figure.says = host.speech.line if speaks else null
		who.talking = false
		began = Time.get_ticks_usec()
		for i in 2000:
			if speaks: who.figure.says.at(fmod(i * DT, who.figure.says.ends))
			who.figure.life._process(DT)
		cost.append((Time.get_ticks_usec() - began) / 2000.0)
	print("a face near by: %.1f us silent, %.1f us speaking" % cost)
	host.missions.clear()
	host.hud.hush()


## What the whole crowd does in its shader: that the engine's still has every line that is changed there, whose turn it is, and where the glasses are.
func crowd() -> void:
	var all := Crowd.new()
	game.add_child(all)
	check(all.open("res://assets/people"), "the town's crowd is here")
	var chatter := Chatter.new()
	game.add_child(chatter)
	chatter.setup(all, host.strangers.CLOTHES)
	check(chatter._looks.size() == all.people.size(), "the changes to the engine's crowd fit: %d of %d" % [chatter._looks.size(), all.people.size()])
	var shapes := ["street_f1", "street_f2", "street_m1", "street_f4"].map(func(name): return Stock.loose(name + "_hair"))
	check(shapes[0].size.x > 0.14 and shapes[1].size.x < 0.12 and shapes[1].end.z < -0.1 and shapes[2].has_volume() and not shapes[3].has_volume(), "where hair hangs, is tied, and does neither: %s" % [shapes])
	var here := Transform3D(Basis(Vector3.UP, 0.4), Vector3(3, 0, 5))
	var pair := [{"id": -1, "who": 0, "at": here, "clip": "sit_eat", "phase": 0.0}, {"id": -2, "who": 6, "at": Transform3D(Basis(Vector3.UP, 0.4 + PI), here * Vector3(0, 0, -1.1)), "clip": "sit_eat", "phase": 0.0}]
	var both := 0
	var low := INF
	var high := -INF
	for i in 1200:
		for one in pair: one.phase = fmod(one.phase + DT / 4.9, 1.0)
		chatter.step(DT, here.origin, pair)
		if chatter.turn(pair[0]) > 0.3 and chatter.turn(pair[1]) > 0.3: both += 1
		for k in 2:
			var at: Vector3 = pair[k].at.affine_inverse() * chatter.glass(pair[k]).origin
			low = minf(low, at.y)
			high = maxf(high, at.y)
	check(both == 0, "two who face each other take turns")
	check(chatter._glasses.multimesh.visible_instance_count == 2 and low > 0.68 and low < 0.85 and high > 0.98 and high < 1.15, "glasses go from the table to the mouth: %.2f to %.2f m" % [low, high])
	chatter.step(DT, here.origin + Vector3(60, 0, 0), pair)
	check(chatter._glasses.multimesh.visible_instance_count == 0, "nobody far away has one")
	var began := Time.get_ticks_usec()
	for i in 200: chatter.step(DT, here.origin, pair)
	print("chatter.step with two who drink: %.3f ms" % ((Time.get_ticks_usec() - began) / 200000.0))
	chatter.free()
	all.free()


## People of the crowd have no mouth. Whoever is near, or says something, becomes somebody who has.
func strangers() -> void:
	host.hud.hush()
	host.missions.people.clear()
	var life := preload("res://place/life.gd").new()
	game.add_child(life)
	life.main = game
	for child in [life.crowd, life.visitors, life.fleet]: life.add_child(child)
	game.parts.life = life
	life.crowd.people = range(8).map(func(i): return {"person": "summer_%d" % (i + 1), "clips": {}})
	var rows: Array[Dictionary] = []
	for row in [[7, 2, Vector3(0, 0, -5), "walk"], [8, 6, Vector3(1, 0, -9), "idle"], [9, 1, Vector3(0, 0, -40), "walk"]]:
		rows.append({"id": row[0], "who": row[1], "body": row[2], "at": Transform3D(Basis(), row[2]), "yaw": 0.0, "clip": row[3], "phase": 0.0, "wait": 0.0, "speed": 1.0, "late": 0.0, "stepped": 0.0})
	life.strollers.people = rows
	var guest := {"id": -3, "who": 3, "at": Transform3D(Basis(), Vector3(-1.5, 0, -4)), "clip": "talk", "phase": 0.0}
	game.camera.global_position = Vector3(0, 1.6, 0)
	var faces = host.strangers
	# They are read beside the game, for as long as the title shows. Whoever is in plain sight a second after a jump stays as the crowd draws them.
	var began_reading := Time.get_ticks_msec()
	while faces.waits().size() < 4 and Time.get_ticks_msec() - began_reading < 30000:
		faces.step(DT, Vector3(0, 1.6, 100), [])
		await process_frame
	check(faces.waits().size() >= 4, "two women and two men wait ready: %s" % [faces.waits()])
	var tries := 0
	while faces.rows.size() < 3 and tries < 600:
		tries += 1
		faces.step(DT, game.camera.global_position, rows + [guest])
		await process_frame
	check(faces.has(rows[0]) and faces.has(rows[1]) and faces.has(guest) and not faces.has(rows[2]), "whoever is near has a face, whoever is far has none: %s" % [faces.rows.keys()])
	if faces.rows.size() < 3: return
	var most := 0.0
	var sells: Node3D = faces.rows[-3].actor
	for i in 240:
		faces.step(DT, game.camera.global_position, rows + [guest])
		picture()
		most = maxf(most, moving(sells.figure))
	check(most > 0.2, "two who talk move their mouths, %.2f" % most)
	host.now_s += 60.0
	host._bus_wanted(game.camera.global_position)
	for i in 30:
		faces.step(DT, game.camera.global_position, rows + [guest])
		picture()
	var who: Node3D = faces.rows[7].actor
	check(host.speech.who == who.figure and moving(who.figure) > 0.05, "the nearest of the street calls out")
	var to: Vector3 = host.position() - who.global_position
	check(rows[0].clip == "idle" and absf(angle_difference(who.rotation.y, atan2(-to.x, -to.z))) < 0.4, "standing, with the face to the player")
	for i in 300: faces.step(DT, game.camera.global_position, rows + [guest])
	check(rows[0].clip == "walk", "and walks on")
	host.hud.hush()
	# An idle walker with no wait stands forever. A crossing wait must survive even a second line.
	rows[1].wait = 2.0
	faces.speaks(rows[1])
	faces.speaks(rows[1])
	faces.rows[8].says = DT
	faces.step(DT, game.camera.global_position, rows + [guest])
	check(rows[1].clip == "idle" and rows[1].wait == 2.0, "the wait at a crossing resumes")
	var began := Time.get_ticks_usec()
	for i in 200: faces.step(DT, game.camera.global_position, rows + [guest])
	print("strangers.step with three of them: %.2f ms" % ((Time.get_ticks_usec() - began) / 200000.0))
	faces.speaks(rows[0])
	faces.step(DT, game.camera.global_position, rows + [guest])
	faces.step(DT, Vector3(0, 0, 200), rows + [guest])
	check(rows[0].clip == "walk", "a walker left behind mid-sentence walks on")
	check(faces.rows.is_empty(), "nobody keeps one far away")
	# Owners and walkers used to count separately and could reach the same number.
	var walks = life.strollers
	walks.setup({"lines": [{"kind": "sidewalk", "points": [0, 0, 0, -10]}]}, game.town.footing)
	walks.cast = life.crowd.people.size()
	walks._made = 999999
	faces.owner(Vector3.ZERO)
	var next: Dictionary = walks._person([0, 0.0], 0.0)
	check(walks.people.size() == 1 and walks.people[0].id != next.id, "an owner has a different id from the next walker")
	faces.clear()
	await meals(faces)
	riders(faces)
	faces.clear()
	game.parts.erase("life")
	life.free()


## Whoever eats lays down what they hold, rests, looks up and takes it again. The crowd's own round goes on meanwhile.
func meals(faces) -> void:
	var guest := {"id": -9, "who": 5, "at": Transform3D(Basis(), Vector3(-1.0, 0, -3)), "clip": "low_eat", "phase": 0.0}
	var tables: Array[Transform3D] = [Transform3D(Basis(), Vector3(-0.83, 0, -3.58))]
	faces._tables = tables
	faces._eye = Vector3.INF
	for i in 30:
		if faces.has(guest): break
		faces.step(DT, game.camera.global_position, [guest])
	check(faces.has(guest), "a guest who eats has a figure")
	if not faces.has(guest): return
	var actor: Node3D = faces.rows[-9].actor
	var thing: Node3D = actor.held.right.get_child(0).get_child(0)
	var rests := 0
	var pauses := 0
	var was := thing.global_position
	var fastest := 0.0
	var hand := 0.0
	for i in 60 * 38:
		# What hangs on a bone follows it at the end of a picture.
		await process_frame
		guest.phase = fmod(guest.phase + DT / 4.6, 1.0)
		var had: float = faces.rows[-9].pause if faces.rows[-9].has("pause") else 0.0
		faces.step(DT, game.camera.global_position, [guest])
		var now: float = faces.rows[-9].pause
		if had == 0.0 and now > 0.0: pauses += 1
		if i > 2: fastest = maxf(fastest, thing.global_position.distance_to(was) / DT)
		was = thing.global_position
		if now > 0.3 and now < 0.7:
			rests += 1
			hand = maxf(hand, 0.3 - actor.palm().distance_to(thing.global_position))
			check(absf(thing.global_position.y - Meal.TABLE.y + 0.01) < 0.08 or rests > 1, "chopsticks lie on the table, %.2f m" % thing.global_position.y)
	check(pauses in [1, 2] and rests > 200, "a meal has pauses: %d, %d pictures at rest" % [pauses, rests])
	check(fastest < 4.0, "what they hold never jumps, %.1f m/s" % fastest)
	check(hand < 0.25, "and the hand is somewhere else")
	# The bowl grows emptier bite by bite, and is full again only when almost nothing was left and nobody looks.
	var meal = faces.rows[-9].meal
	check(not meal.held and (tables[0] * Vector3(0, Meal.TABLE.y, 0)).distance_to(meal.thing.global_position) < 0.30 and is_equal_approx(meal.thing.global_position.y, Meal.TABLE.y), "the bowl stands on the table, %s" % meal.thing.global_position)
	var eye := Camera3D.new()
	root.add_child(eye)
	eye.look_at_from_position(meal.thing.global_position + Vector3(0, 0.6, 1.0), meal.thing.global_position)
	meal.left = 1.0
	meal.shows = 1.0
	var before: float = meal.shows
	for i in 20 * 30:
		meal.step(fmod(i / 30.0, 1.0), DT, eye)
		check(meal.shows <= before, "nothing is added while one looks")
		before = meal.shows
	check(before > 0.3 and before < 0.5, "twenty bites leave less than half, %.2f" % before)
	meal.left = 0.05
	meal.step(0.0, DT, eye)
	check(meal.left < 0.06, "no new bowl out of nothing")
	eye.rotate_y(PI)
	meal.step(0.0, DT, eye)
	check(meal.left == 1.0 and meal.shows == 1.0, "the next one comes when nobody looks")
	eye.free()
	var thing_: Node3D = meal.thing
	faces.clear()
	check(thing_.is_queued_for_deletion(), "a bowl goes with its guest")
	faces._tables.clear()
	faces._eye = Vector3.INF
	for i in 30:
		if faces.has(guest): break
		faces.step(DT, game.camera.global_position, [guest])
	check(faces.has(guest) and faces.rows[-9].meal.held, "without a table the bowl is in the hand")
	for i in 60:
		guest.phase = fmod(guest.phase + DT / 4.6, 1.0)
		faces.step(DT, game.camera.global_position, [guest])
	check(faces.rows[-9].meal.thing.global_position.distance_to(faces.rows[-9].actor.palm("left")) < 0.12, "and stays there")
	faces.clear()


class Scooters:
	const HIP := Vector3(0, 0.90, 0.17)
	const HIP_BEHIND := Vector3(0, 0.95, 0.62)
	var riders := []
	var _crew := {}
	var cars := {}


## Whoever rides past has a figure with a helmet, hands on the bar and a foot on the road at a stop, and gives it back whole.
func riders(faces) -> void:
	var fleet := Scooters.new()
	var sheet := {"rider": {"hip": [0, 0.845, 0.2], "hands": [0.325, 1.046, -0.183], "grips": [0.2745, 1.0247, -0.1887], "bar": [0.9819, -0.0093, 0.1894], "feet": [0.135, 0.415, -0.13], "knees": 0.12, "lean": 5}}
	for i in 6:
		fleet.riders.append({"id": -1000 - i, "bike": i, "seat": Transform3D.IDENTITY, "sheet": sheet, "who": i, "helmet": true, "tint": Color(0.2, 0.3, 0.4, 0.0), "phase": 0.0, "clip": "ride-x", "at": Transform3D(Basis(), Vector3(i * 1.5 - 3.0, 0, -9))})
	faces.clear()
	faces._eye = Vector3.INF
	for i in 60: faces.step(DT, game.camera.global_position, [], fleet)
	check(faces.rows.size() == faces.riding, "only so many ride with a face: %d" % faces.rows.size())
	if faces.rows.is_empty(): return
	var row: Dictionary = faces.rows.values()[0]
	var actor: Node3D = row.actor
	var rig: Skeleton3D = actor.skeleton
	var at: Transform3D = row.one.at
	var foot := func() -> float: return (at.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(rig.find_bone("LeftFoot"))).origin.y
	check(foot.call() < 0.2, "a foot on the road at a stop, %.2f m" % foot.call())
	check(actor.palm("left").distance_to(at * Vector3(-0.2745, 1.0247, -0.1887)) < 0.06 and actor.palm().distance_to(at * Vector3(0.2745, 1.0247, -0.1887)) < 0.06, "both hands on the grips")
	check(row.seat._helmet != null, "a helmet")
	for i in 60:
		for one in fleet.riders: one.at.origin.z += 0.06
		faces.step(DT, game.camera.global_position, [], fleet)
	at = row.one.at
	check(foot.call() > 0.35, "and on the board under way, %.2f m" % foot.call())
	fleet.riders.clear()
	faces.step(DT, game.camera.global_position, [], fleet)
	check(faces.rows.is_empty() and row.seat._helmet == null and actor.figure.position.length() < 0.001, "given back without a helmet")


func fight() -> void:
	game.walker.place(Vector3(0, 0, -30))
	check(host.street.fight({"ground": [0, -30, 6.0], "waves": [2], "who": "haiau_rider"}), "a fight")
	var fighter = host.street.host.rivals[1]
	host.hud.hush()
	host.street.host.say("combat_barks", "rival_knockout", fighter.role, fighter.figure)
	for i in 12: picture()
	check(host.speech.who == fighter.figure and fighter.figure.says != null, "whoever was beaten says so")
	host.street._end(false)
	picture()
