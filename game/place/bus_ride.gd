extends Node3D
## Rides the VeryBus from any of its 39 stops to another, and skips the trip. docs/BUS_RIDE.md.
##
##   bus.setup(host)          from sandbox.gd
##   bus.tick(dt)             while the player is free. Looks for the nearest stop four times a second, and does nothing else where none is near
##   bus.marks(goal)          the plate over a stop, for the marks over places in the town
##   bus.busy()               the list is open or a ride is under way
##   bus.present(dt)          the picture meanwhile
##   bus.ride_to(stop)        the ride itself, without the list
##
## Whether a step of the story lets one ride stands in data/novino/bus_ride.json. Which buses drive and where they stop is life.gd's.

signal arrived(stop: int)

const Kit := preload("res://ui/kit.gd")
const Screen := preload("res://ui/bus.gd")
const Scooter := preload("res://place/scooter.gd")
const Traffic := preload("res://addons/anka_world/streets/traffic.gd")
const STOPS := "res://data/buses.json"
const FLAT := Vector3(1, 0, 1)
const SHOWN := "shown.bus_hint"
## Metres between the kerb and whoever waits.
const WAITS := 1.0
## A fade before the bus is there. The one over the loading is as long as everywhere else.
const DIP := 0.2
## Seconds for which a bus stands at the other end before it pulls away, its doors included.
const LEAVES := 2.9
## So many pictures a bus may take behind the curtain until it is whole, and not the light copy that stands for cars far away.
const READS := 40

var host
var main
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/bus_ride.json"))
## {"id", "at": Vector3 in its lane, "lane", "s", "way"} of each stop.
var stops: Array[Dictionary] = []
var screen := Screen.new()
var riding := false
## The stop that is nearest to the player now, and how far that is.
var nearest := -1
var gap := INF
## Seconds that the last ride took, without what was loaded.
var took := 0.0
var _steps := {}
var _look := 0.0
var _far := false
var _quiet := 0.0
var _boards := 0.0
var _lens := Camera3D.new()
var _coach := {}
var _coach_age := 0.0
var _drawn := false
var _comes := false


func setup(sandbox) -> void:
	host = sandbox
	main = host.main
	for row in data.steps: _steps[row.step.get_slice("/", 1)] = row
	_lens.fov = 52.0
	add_child(_lens)
	add_child(screen)
	screen.setup(host.loc)
	screen.closed.connect(func(): host._ui(false))
	_read()


# A small town of a test has lanes of its own, and no stops.
func _read() -> void:
	if not FileAccess.file_exists(STOPS): return
	var ids: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/bus_stops.json")).stops
	var net = main.traffic.net
	for row in JSON.parse_string(FileAccess.get_file_as_string(STOPS)).stops:
		var at := Vector2(row.at[0], row.at[1])
		if int(row.lane) >= net.lanes.size(): break
		var on: Vector3 = net.point(int(row.lane), row.s)
		if Vector2(on.x, on.z).distance_to(at) > 2.0: break
		for one in ids:
			if at.distance_to(Vector2(one.at[0], one.at[1])) < 1.0:
				stops.append({"id": one.id, "at": on, "lane": int(row.lane), "s": float(row.s), "way": (net.way(int(row.lane), row.s) * FLAT).normalized()})
				break
	if stops.size() not in [0, ids.size()] or stops.is_empty() and net.lanes.size() > 1000:
		push_error("The stops of data/novino/bus_stops.json are not those of this town")
		stops.clear()


func clear() -> void:
	screen.close()
	_look = 0.0
	_quiet = 0.0
	host.spots.drop("bus")


func busy() -> bool: return riding or screen.visible


# --- at a stop

func tick(dt: float) -> void:
	if stops.is_empty(): return
	if _coach: _sees_off(dt)
	_look -= dt
	if _look <= 0.0:
		_look = 0.25
		_look_round()
	if gap > data.reach + 1.0: return
	# A mission comes first: a stop lies right beside the loading bay of Vincom. Between a stop and a shop whatever is nearer counts.
	host.spots.drop("bus")
	if main.state() == "foot" and not host.spots.near(host.position()).get("first", false):
		host.spots.offer("bus", stand(nearest), data.reach, "hud.prompt.bus", open)


func _look_round() -> void:
	var at: Vector3 = host.position()
	nearest = nearest_to(at)
	gap = _between(at, stand(nearest)) if _between(at, stops[nearest].at) < 250.0 else INF
	if gap > data.reach + 1.0: host.spots.drop("bus")
	var goal: Vector3 = host.goal_now()
	_far = gap < data.seeks and goal.is_finite() and _between(at, goal) > data.far and _helps(goal) and refusal() == ""
	_hint()


## The stop that is nearest to a place, but not `but`.
func nearest_to(at: Vector3, but := -1) -> int:
	var best := -1
	var least := INF
	for i in stops.size():
		var far := _between(at, stops[i].at)
		if i == but or far >= least: continue
		least = far
		best = i
	return best


static func _between(a: Vector3, b: Vector3) -> float: return ((a - b) * FLAT).length()


# A ride that leaves one as far from the goal as before is no help.
func _helps(goal: Vector3) -> bool:
	var to := nearest_to(goal, nearest)
	return _between(stops[to].at, goal) + gap < 0.6 * _between(host.position(), goal)


# Once in a game: that there is such a thing. Not into something that is being said, and not at the first step.
func _hint() -> void:
	# Who stands at the stop reads it in the prompt.
	if not _far or gap < 15.0 or host.story.line.has_fact(SHOWN) or host.hud.speaks():
		_quiet = 0.0
		return
	_quiet += 0.25
	if _quiet < 2.0: return
	host.story.line.set_fact(SHOWN)
	_says("hud.bus.hint", {"metres": roundi(gap)}, 7.0)


## The plate over the stop that is near: a dot that opens as one comes closer. The goal keeps the only plate that follows one round the edge of the picture.
func marks() -> Array:
	if stops.is_empty() or not (_far or gap < data.shows) or gap < data.reach and main.state() == "foot": return []
	if main.state() == "car" and absf(main.ride.driver.speed()) > 8.0: return []
	var at: Vector3 = stand(nearest) + Vector3.UP * 2.9
	if not main.camera.is_position_in_frustum(at): return []
	return [{"at": at, "label": host.loc.t("hud.bus.plate") + "  ·  %d m" % roundi(gap), "key": "B", "near": 1.0 if gap < (90.0 if _far else data.shows) else 0.6}]


# Under the picture, where nobody is named. What a prompt says does not hide it there.
func _says(key: String, vars: Dictionary, seconds: float) -> void:
	host.hud.bark({"who": "", "en": host.loc._ui.en[key], "vi": host.loc._ui.vi[key]}, seconds, vars)


# --- where things stand

## Metres from the middle of the lane to its kerb. At one stop there is a bay between them.
func kerb(i: int) -> float:
	var stop := stops[i]
	if stop.has("kerb"): return stop.kerb
	stop.kerb = 2.0
	for n in 90:
		var out := 1.2 + n * 0.1
		var at := _beside(stop, 0.0, out)
		if main.town.footing.kind(at.x, at.z) == main.town.footing.RAISED:
			stop.kerb = out
			break
	return stop.kerb


func _beside(stop: Dictionary, along: float, out: float) -> Vector3:
	var at: Vector3 = stop.at + stop.way * along + stop.way.cross(Vector3.UP) * out
	var y: float = main.town.footing.floor_height_at(at)
	return Vector3(at.x, y if is_finite(y) else stop.at.y, at.z)


## Where one waits for the bus. The same as long as nothing is parked there.
func stand(i: int) -> Vector3:
	var stop := stops[i]
	if not stop.has("stand"): stop.stand = _free_stand(i)
	return stop.stand


func _free_stand(i: int) -> Vector3:
	var ground = main.town.footing
	var people: Array = main.parts.life.strollers.people if main.parts.has("life") else []
	for along in [0.0, -1.2, 1.2, -2.4, 2.4, -3.6, 3.6, -5.0, 5.0, -7.0, 7.0, -9.0, 9.0]:
		for out in [WAITS, WAITS + 0.6, WAITS + 1.3, WAITS + 2.2]:
			var at := _beside(stops[i], along, kerb(i) + out)
			if ground.kind(at.x, at.z) != ground.RAISED or not ground.room(at, 0.4): continue
			if people.any(func(one): return _between(one.body, at) < 0.9): continue
			return at
	return ground.standing(_beside(stops[i], 0.0, kerb(i) + WAITS))


# Free pavement beside the stop for a vehicle of this size, as the middle of its body. Infinite if there is none.
func _parking(i: int, half: Vector2, feet: Vector3) -> Transform3D:
	var stop := stops[i]
	var ground = main.town.footing
	var facing := Basis.looking_at(stop.way)
	for along in [3.4, 4.4, -2.8, -3.8, 5.6, -5.0, -6.2, 7.0, -7.5, -9.5, 9.5, -12.0, 12.0, -15.0, 15.0, -19.0, 19.0, -24.0, 24.0]:
		for n in 12:
			var at := _beside(stop, along, kerb(i) + half.x + 0.3 + n * 0.35)
			var near := _beside(stop, along, kerb(i) + 0.15 + n * 0.35)
			if ground.kind(at.x, at.z) != ground.RAISED or ground.kind(near.x, near.z) != ground.RAISED: continue
			var pose := Transform3D(facing, Vector3(at.x, ground.base(at.x, at.z), at.z))
			var off: Vector3 = pose.affine_inverse() * feet
			if absf(off.x) < half.x + 0.7 and absf(off.z) < half.y + 0.7: continue
			if not ground.body_clear(pose, half + Vector2(0.12, 0.12)) or main.traffic.touched(pose, half): continue
			return pose
	return Transform3D(Basis(), Vector3.INF)


# --- whether, and where to

## The key of Neon's line that says why no bus may be taken now, or nothing.
func refusal() -> String:
	if host.heat.level() > 0: return "hud.bus.no_chase"
	var work = host.activities
	if work:
		if work.dates.meeting: return "hud.bus.no_company"
		if work.busy or work.route: return "hud.bus.no_task"
	var row := rule()
	if row.is_empty() or row.bus == "yes": return ""
	if row.bus == "until":
		var on: bool = row.has("fact") and host.story.line.has_fact(row.fact) or row.has("inspected") and host.story.inspected.has(row.inspected)
		if row.has("run") and host.wheels: on = on or host.wheels.state().get("id", "") == row.run
		if not on: return ""
	return row.get("says", "hud.bus.no_task")


## The row of data/novino/bus_ride.json for the step that is going on, or nothing between two missions.
func rule() -> Dictionary: return _steps.get(host.story.current_step().get("id", ""), {})


## What the list shows: the stop nearest to the goal first, then the others as they are away from the goal, or from here where there is none.
func choices(here: int, goal: Vector3) -> Array:
	var from: Vector3 = goal if goal.is_finite() else stops[here].at
	var out := []
	for i in stops.size(): if i != here: out.append({"stop": i, "metres": _between(stand_at(i), from), "goal": false})
	out.sort_custom(func(a, b): return a.metres < b.metres)
	# Who stands at the nearest one already is not sent anywhere.
	if goal.is_finite() and _between(stand_at(here), goal) > out[0].metres: out[0].goal = true
	return out


# For the list the lane will do: no ground is unpacked for 39 places.
func stand_at(i: int) -> Vector3: return stops[i].get("stand", stops[i].at)


func open() -> void:
	if busy() or nearest < 0: return
	var why := refusal()
	if why:
		host.hud.hush()
		_says(why, {}, 5.0)
		host.sound("wrong")
		return
	if not _drawn:
		_drawn = true
		screen.draws(main.traffic.net, stops.map(func(row): return Vector2(row.at.x, row.at.z)), stops.map(func(row): return row.id), main.town.credit())
	var goal: Vector3 = host.goal_now()
	host._ui(true)
	screen.ask(nearest, choices(nearest, goal), goal, func(to): if to >= 0: ride_to(to))


# --- the ride

func ride_to(to: int) -> void:
	if riding or to < 0 or to >= stops.size() or refusal(): return
	riding = true
	took = 0.0
	host._ui(true)
	host.hud.visible = false
	host.hud.clear_prompts()
	host.spots.drop("bus")
	var from := nearest
	var cover = main.load_curtain
	if not cover:
		await _travel(from, to)
	else:
		var usual: float = cover.seconds
		cover.seconds = DIP
		await cover.across(_arrives_here.bind(from))
		cover.seconds = usual
		_boards = data.boards if _coach else 0.0
		while _boards > 0.0 and is_inside_tree(): await get_tree().process_frame
		if not is_inside_tree(): return
		await cover.across(_travel.bind(from, to))
	_ends(to)


func _ends(to: int) -> void:
	riding = false
	host.hud.visible = true
	host._ui(false)
	_look = 0.0
	host.hud.hush()
	_says("hud.bus.arrived", {"stop": "stop." + stops[to].id}, 4.5)
	if _comes and main.ride.bike: _says("hud.bus.scooter", {}, 4.0)
	arrived.emit(to)


func _input(event: InputEvent) -> void:
	if not riding: return
	# Nothing else hears a key on the way. Any of them goes on.
	if event is InputEventMouseMotion: return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo() and _boards < data.boards - 0.25: _boards = 0.0


# The real bus with its doors open at the kerb, and the player in front of them.
func _arrives_here(from: int) -> void:
	main.walker.place(stand(from))
	_faces(-stops[from].way.cross(Vector3.UP))
	main.pitch = 0.0
	if _coach: _gone()
	_bring(from, 30.0)
	host.show_player(true)
	if main.parts.has("shoulder"): main.parts.shoulder.resume()
	var feet: Vector3 = stand(from)
	var right: Vector3 = stops[from].way.cross(Vector3.UP)
	_lens.look_at_from_position(_clear_view(feet, right, stops[from].way), feet - right * 1.4 + stops[from].way * 1.6 + Vector3.UP * 1.35)
	_lens.make_current()
	await _whole(_lens)
	host.sound("bus", stops[from].at)


# From behind the player and away from the street. Closer where a wall or a hedge is.
func _clear_view(feet: Vector3, right: Vector3, way: Vector3) -> Vector3:
	var eye := feet + Vector3.UP * 1.5
	var best := eye - way * 1.5 + right * 0.6
	for side in [-1.0, 1.0]:
		for arm in [1.0, 0.8, 0.6, 0.45]:
			var at: Vector3 = eye + (way * side * 5.4 + right * 2.1) * arm + Vector3.UP * 0.35
			var ground = main.town.footing
			if ground.hit(eye, at, 0.35) < 0 and ground.passes(ground.blocks, feet, Vector3(at.x, feet.y, at.z), 0.35) and ground.room(Vector3(at.x, feet.y, at.z), 0.3): return at
	return best


func present(dt: float) -> void:
	took += dt
	if screen.visible:
		host.layout()
		main.seen_from(dt, main.camera)
		return
	if _boards <= 0.0: return
	_boards -= dt
	# Two paces to the door.
	main.walker.step(dt, Vector2(0, 1), main.yaw, 1.1)
	if main.parts.has("shoulder"): main.parts.shoulder.walk(dt)
	main.seen_from(dt, _lens)


# Behind the curtain: the bus goes, the player, the own vehicle and the hour are at the other end, and the town round them is read as for a saved game.
func _travel(from: int, to: int) -> void:
	var drawn: bool = DisplayServer.get_name() != "headless"
	if main.load_curtain and drawn: await RenderingServer.frame_post_draw
	_gone()
	var hours := hours_for(from, to)
	host.show_player(false)
	stops[to].erase("stand")
	main.walker.place(stand(to))
	_faces_out(to)
	main.camera.make_current()
	if main.load_curtain:
		var viewport := get_viewport()
		var hidden := viewport.disable_3d
		viewport.disable_3d = true
		_eye()
		await main._neighbourhood(main.walker.body)
		viewport.disable_3d = hidden
	else: main.arrive(main.walker.body)
	# Cars and people are there only now. Nobody gets off into one.
	_bring(to, LEAVES)
	stops[to].erase("stand")
	main.walker.place(stand(to))
	_comes = _brings_own(to)
	if hours > 0.0:
		host.story.perform(PackedStringArray(["hours", str(hours)]))
		main.hour = host.story.trip.hour
	# Whoever rode here knows which quarter this is: the stop has just been called out.
	host._zone = "-"
	_eye()
	main.light()
	await _whole(main.camera)
	host.story.position = Vector2(main.walker.body.x, main.walker.body.z)
	main.autosave()


func _eye() -> void:
	if main.parts.has("shoulder"): main.parts.shoulder.resume()
	main.look_out(0.0)


func _faces(way: Vector3) -> void:
	main.yaw = atan2(-way.x, -way.z)
	main.walker.facing = main.yaw


# Along the street and half towards it, so that the bus is seen as it goes.
func _faces_out(to: int) -> void:
	_faces((stops[to].way - stops[to].way.cross(Vector3.UP) * 0.55).normalized())
	main.pitch = -0.04


## Hours by road at the pace of a bus. None while the clock is held or a mission has set it.
func hours_for(from: int, to: int) -> float:
	if main.clock.held or rule().get("hour", "") == "stays": return 0.0
	return road(from, to) / (data.kmh * 1000.0)


## Metres by road from one stop to another.
func road(from: int, to: int) -> float:
	var net = main.traffic.net
	var a := stops[from]
	var b := stops[to]
	if a.lane == b.lane and b.s >= a.s: return b.s - a.s
	var lanes: PackedInt32Array = net.route(a.lane, b.lane)
	if lanes.size() < 2: return _between(a.at, b.at) * 1.4
	var out: float = net.length(a.lane) - a.s + b.s
	for i in range(1, lanes.size() - 1): out += net.length(lanes[i])
	return out


# What R and F mean comes along. What a mission lent stays where it stands, and then the own scooter comes.
func _brings_own(to: int) -> bool:
	var ride = main.ride
	if not ride or ride.seated or not ride.folder or ride.in_flight(): return false
	var lent: bool = host.wheels and host.wheels._rows.values().any(func(row): return row.get("identity", "-") == ride._identity)
	if not lent:
		var spot := _parking(to, ride._half, main.walker.body)
		if not spot.origin.is_finite(): return false
		if ride.driver.driving_itself(): ride.driver.release()
		ride.set_down(ride.Hulls.axles_of(ride.folder, spot))
		return true
	var row: Dictionary = ride._returned.get(Scooter.OWN, {})
	if row.is_empty() or row.get("fallen", false): return false
	var size: Array = ride.Car.sheet_of(row.folder).size
	var spot := _parking(to, Vector2(size[1], size[0]) * 0.5, main.walker.body)
	if not spot.origin.is_finite(): return false
	var was := [row.at, row.axles]
	row.at = spot
	row.axles = ride.Hulls.axles_of(row.folder, spot)
	if not ride.take(row):
		row.at = was[0]
		row.axles = was[1]
		return false
	main.parts.driving._dashboard()
	main.parts.driving._safe_car()
	host.workshop.sync()
	return true


# --- the bus that is seen

# One of the line, whose doors, way and leaving are streets/buses.gd's. It goes when nobody looks any more.
func _bring(i: int, stands: float) -> void:
	var life = main.parts.get("life")
	if not life or life._bus.is_empty(): return
	var stop := stops[i]
	var half := Vector2(life._bus.width, life._bus.length) * 0.5
	for v in main.traffic.touched(Transform3D(Basis.looking_at(stop.way), stop.at), half + Vector2(0.4, 3.0)): main.traffic.send_off(v)
	var v: Dictionary = main.traffic.add(life._bus.merged({"as": "bus"}), stop.lane, stop.s, PackedInt32Array([stop.lane]))
	if v.is_empty(): return
	v.merge({"stop": stop.s, "v": 0.0, "doors": 1.0}, true)
	_coach = {"v": v, "next": i, "stands": stands}
	_coach_age = 0.0
	life.buses.all.append(_coach)
	life.view(v)


# The curtain opens on the bus itself.
func _whole(eye: Camera3D) -> void:
	main.seen_from(0.0, eye)
	if _coach.is_empty() or DisplayServer.get_name() == "headless": return
	for i in READS:
		if main.parts.life.fleet.cars.has(_coach.v.id): break
		await get_tree().process_frame
		main.seen_from(0.0, eye)


func _sees_off(dt: float) -> void:
	_coach_age += dt
	if not _coach.has("shut") and _coach.v.get("doors", 0.0) <= 0.0:
		_coach.shut = true
		host.sound("load", stops[_coach.next].at)
	if _coach.v.has("gone"): _coach = {}
	elif _coach_age > 6.0 and main.unseen(main.traffic.pose(_coach.v).origin): _gone()


func _gone() -> void:
	if _coach.is_empty(): return
	main.parts.life.buses.all.erase(_coach)
	if not _coach.v.has("gone"): main.traffic.remove(_coach.v)
	_coach = {}
