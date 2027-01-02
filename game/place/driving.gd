extends Node3D
# The player's car. All of it is Atum World's streets/ride.gd. Which car, where it can take itself and from where it is seen is data/driving.json.

const Web := preload("res://web.gd")
const Dash := preload("res://addons/anka_world/streets/dash.gd")
const Fleet := preload("res://addons/anka_world/streets/fleet.gd")
const Ride := preload("res://addons/anka_world/streets/ride.gd")
const FOLDER := "res://assets/cars/"
const SEATS := ["seat", "behind", "bonnet"]
const Astride := preload("astride.gd")
const Actor := preload("actor.gd")
const HELMETS := [Color("e0b93c"), Color("2f7f86")]
const LAMPS := ["car.lights_auto", "car.lights_on", "car.lights_off"]

signal borrowed(row: Dictionary)
signal struck_story(id: String)
## The player wants to be off with a bus of the line.
signal bus_wanted(at: Vector3)

# Story vehicle footprints for other drivers, owned and cleared by Wheels.
var story_road := {}
var main
var data: Dictionary
# Dynamic dispatch keeps the P2-only methods out of P0's static checks.
var ride = Ride.new()
var wrecks
var hulls
var rider
var passenger
## Nam on their feet beside the scooter, while the player has got off it on the way to school.
var waiting: Actor
const EVO := "res://assets/bikes/vinfast_evo200"
const Blow := preload("res://addons/anka_world/blow.gd")
## What the makers call them. The same in every language.
const NAMES := {"vf3": "VF 3", "vf5": "VF 5", "vf6": "VF 6", "vf7": "VF 7", "vf8": "VF 8", "vf9": "VF 9", "vfe34": "VF e34", "ecvan": "EC Van", "vinbus": "VinBus", "herio": "Herio Green",
	"limo": "Limo Green", "minio": "Minio Green", "evo200": "Evo200", "evo_grand": "Evo Grand", "klara_s": "Klara S", "theon_s": "Theon S", "vento_s": "Vento S"}
var dash := Dash.new()
var destination := 0
var lamps := 0
# The camera in the car, while somebody climbs out of it.
var _seen := Transform3D()
var _name := ""
var _asked := 0.0
var _settled := 0
var _tuned
var _better := 1.0


func setup(place) -> void:
	main = place
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/driving.json"))
	add_child(ride)
	var folder: String = FOLDER + (data.car if FileAccess.file_exists(FOLDER + data.car + "/cabin.glb.bin") else data.stand_in)
	var own := Fleet.plates("res://data/plates/own")
	var with := {"plate": own.plates[0], "plate_size": own.plate_size, "front": own.fronts[0], "front_size": own.front_size}
	if data.paint: with.paint = data.paint
	if data.has("driver") and FileAccess.file_exists(data.driver.folder + "/person.glb.bin"):
		with.driver = data.driver.folder
		with.driver_wheel = main.vector(data.driver.wheel)
	var setup_options := {"own": folder, "with": with, "drive": data.drive, "traffic": main.traffic, "models": [], "mirror": main.parts.finish.finish.mirror if main.parts.has("finish") else null}
	# Traffic already uses this fleet's model indices, even outside the campaign.
	if main.parts.has("life"): setup_options.fleet = main.parts.life.fleet
	if main.sandbox and ride.has_method("take"):
		if FileAccess.file_exists(EVO + "/body.glb.bin"):
			setup_options.own = EVO
			setup_options.drive = {}
			with.erase("plate")
			with.erase("front")
	ride.setup(main.town, setup_options)
	ride.hands = data.hands
	ride.driver.queued = data.patience
	ride.stuck.connect(func(): main.hud.curtain.across(ride.rescue))
	ride.arrived.connect(func(): main.hud.tell("car.arrived", {"place": called(destination)}))
	_dashboard()
	if main.sandbox and ride.has_method("take"): _join()
	main.ride = ride
	start()


## At the wheel, in the lane that the data name.
func start() -> void:
	if wrecks:
		var at: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/anchors.json")).sapphire_s1.at
		put(Vector3(at[0], 0, at[1]), Vector3.LEFT)
	else: put(Vector3(data.start.at[0], 0, data.start.at[1]), Vector3(data.start.heading[0], 0, data.start.heading[1]))
	ride.enter()
	shut()
	sit(data.start.view)
	if wrecks: _pose_riders(0.0)


## Whoever begins in the seat, or comes back to it with a saved game, has been sitting there: no door swings shut behind them.
func shut() -> void: ride._door = 9.0


## The car in the lane there, facing along `way`.
func put(at: Vector3, way: Vector3) -> void:
	var near: Dictionary = main.traffic.net.nearest(at, way)
	ride.set_down(Transform3D(Basis.looking_at(main.traffic.net.way(near.lane, near.s)), main.traffic.net.point(near.lane, near.s)))
	if not main.town.footing.body_clear(ride.driver.pose, ride._half):
		ride.driver.rescue()
		ride.car.transform = ride.driver.stand(0.0)


func seat() -> String: return "behind" if ride.outside else "bonnet" if ride.bonnet else "seat"


func sit(where: String) -> void:
	ride.outside = where == "behind"
	ride.bonnet = where == "bonnet"
	ride._cut = true


## True if that key is the car's.
func act(id: String) -> bool:
	match id:
		"ride", "enter":
			if wrecks and borrow(main.walker.body): return true
			if _within_reach(main.walker.body):
				ride.enter(main.camera)
				face(0.0)
			elif wrecks and donors(main.walker.body, 1.2, true): bus_wanted.emit(main.walker.body)
			elif wrecks and (ride.folder and ride.away(main.walker.body) < 6.0 or donors(main.walker.body, 4.0)): main.hud.tell("car.too_far")
			else: main.hud.tell("car.back_hint", {"key": main.hud.keys.cap("back_to_car")})
		"leave":
			_seen = main.camera.global_transform
			var at: Vector3 = ride.leave()
			if at == Vector3.INF:
				main.hud.tell("car.stop_first" if absf(ride.driver.speed()) > 0.6 else "car.no_room")
				return true
			main.walker.place(at)
			face(ride.car.rotation.y)
		"back_to_car":
			var beside: Vector3 = main.town.footing.standing(ride.driver.pose * Vector3(ride._side * (ride._half.x + 0.6), 0, 0))
			if beside.is_finite():
				main.walker.place(beside)
				face(ride.car.rotation.y)
				main.arrive(beside)
		"view":
			if wrecks: ride.next_view()
			else: sit(SEATS[(SEATS.find(seat()) + 1) % SEATS.size()])
			main.hud.tell("car.view")
		"where":
			destination = (destination + 1) % data.destinations.size()
			if ride.driver.driving_itself(): go(destination)
			else: main.hud.tell("car.where_to", {"place": called(destination), "key": main.hud.keys.cap("self")})
		"self":
			if ride.driver.driving_itself():
				ride.driver.release()
				main.hud.tell("car.you_drive")
			else: go(destination)
		"rescue": main.hud.curtain.across(ride.rescue)
		"reverse":
			if absf(ride.driver.speed()) > 0.6: main.hud.tell("car.stop_first")
			else:
				ride.driver.release()
				ride.backing = not ride.backing
				main.hud.tell("car.reverse_how" if ride.backing else "car.drive")
		"left": ride.indicate(-1)
		"right": ride.indicate(1)
		"hazard": ride.indicate(2)
		"lamps":
			lamps = (lamps + 1) % LAMPS.size()
			main.hud.tell(LAMPS[lamps])
		_: return false
	return true


func face(yaw: float) -> void:
	main.yaw = yaw
	main.pitch = 0.0


func point(id: int) -> Vector3: return Vector3(data.destinations[id].at[0], 0, data.destinations[id].at[1])


## What a destination is called in the language of the game.
func called(id: int) -> String: return main.hud.loc.t("place." + {"pearl": "ngoc_trai", "techno": "technopark"}.get(data.destinations[id].id, data.destinations[id].id))


func go(id: int) -> void:
	destination = id
	var place := called(id)
	if ride.go(point(id)):
		main.hud.tell("car.on_the_way", {"place": place})
		return
	# Off the streets, as in a yard. Dark, and from the nearest lane that leads there.
	main.hud.curtain.across(func():
		ride.rescue(point(id))
		main.hud.tell("car.from_nearest_street" if ride.driver.driving_itself() else "car.no_street_to", {"place": place}))


func left_to_go() -> float:
	var from: Vector3 = ride.driver.pose.origin
	return Vector2(point(destination).x - from.x, point(destination).z - from.z).length()


## Whether it has the camera now: in the car, and on the way out of it.
func look(dt: float) -> bool:
	if ride.seated:
		main.camera.fov = 60.0 + minf(8.0, absf(ride.driver.speed()) * 0.2) if ride.outside else 66.0
		if seat() == "seat": main.yaw = clampf(main.yaw, -2.6, 2.6)
		main.camera.global_transform = ride.eye(dt, main.yaw, main.pitch)
		_seen = main.camera.global_transform
		return true
	if ride._out >= 0.75: return false
	main.camera.global_transform = ride.walk_out(dt, _seen, Transform3D(Basis.from_euler(Vector3(main.pitch, main.yaw, 0)), main.walker.eye(main.yaw)))
	return true


func step(dt: float, _eye: Vector3) -> void:
	dash.show_now({"hour": main.hour, "dark": main.rig.day < 0.5, "to": point(destination), "name": data.destinations[destination].name})
	ride.show_at(dt, main.camera, {"daylight": main.rig.day, "rain": main.rain, "page": dash.page(), "lamps": lamps})
	# Between street lamps as bright as ours a low beam is lost to the eye. Only the player's own is strengthened.
	if ride.car.lights and ride.car.lights.beam and ride.car.lights.beam.visible:
		ride.car.lights.beam.light_energy *= data.beams.strength
		ride.car.lights.beam.spot_attenuation = data.beams.fall
	ride.car.light(main.rig)
	if wrecks: main.sandbox.workshop.sync()


## The name of the street, looked up twice a second.
func street(dt: float) -> String:
	_asked -= dt
	if _asked <= 0.0:
		_asked = 0.5
		var on: Dictionary = main.traffic.net.nearest(ride.driver.pose.origin if ride.seated else main.walker.body, Vector3.ZERO, 14.0)
		if on and main.traffic.net.lanes[on.lane].name: _name = main.traffic.net.lanes[on.lane].name
		elif on.is_empty(): _name = ""
	return _name


## For a saved game, and back.
func trip() -> Dictionary:
	var saved := {"to": data.destinations[destination].id, "itself": ride.driver.driving_itself(), "lamps": lamps}
	if wrecks: saved.damage = wrecks.state()
	return saved


func resume(from: Dictionary) -> void:
	# main.restore has already selected the saved model and parked returns.
	_dashboard()
	if wrecks:
		wrecks.restore(from.get("damage", {}), ride.folder)
		main.sandbox.workshop.sync()
		_safe_car()
	for i in data.destinations.size():
		if data.destinations[i].id == from.get("to"): destination = i
	lamps = clampi(from.get("lamps", 0), 0, LAMPS.size() - 1)
	shut()
	if from.get("itself", false) and ride.seated: go(destination)


func lit(sun_height: float) -> void:
	if not main.capturing or not ride.car.probe: return
	# A picture is drawn from a standstill: take the street once the new light has arrived in it.
	_settled += 1
	if _settled == 3: ride.car.probe.sync(sun_height, true)


## A picture with the car in it: "car": [x, z] and "way": [x, z] put it into the lane there, "seat" looks from it, "turn" of the front wheels.
func view(row: Dictionary) -> void:
	_settled = 0
	ride.seated = row.has("car")
	ride.car.visible = ride.seated
	if not ride.seated:
		# Whoever sat on the scooter, or waits beside it, is not in the picture either.
		for person in [rider, passenger, waiting]: if person: person.hide()
		return
	put(Vector3(row.car[0], 0, row.car[1]), Vector3(row.way[0], 0, row.way[1]))
	ride._rests = false
	ride.backing = row.get("back", false)
	ride.car.move(0.0, 0.0, row.get("turn", 0.0))
	if row.has("seat"):
		sit(row.seat)
		main.yaw = row.get("look_yaw", 0.0)
		main.pitch = row.get("look_pitch", 0.0)
		ride._since = 1.0
		look(0.0)
	step(1.0, main.camera.position)
	if wrecks: _pose_riders(0.0)


# Car.open replaces its screen, including the old dashboard.
func _dashboard() -> void:
	if not is_instance_valid(dash) or dash.get_parent():
		if is_instance_valid(dash): dash.queue_free()
		dash = Dash.new()
	dash.setup(ride)
	if main.parts.has("furniture") and ride.car.cabin:
		main.parts.furniture.lamps.reach(ride.car.cabin.materials)


func _join() -> void:
	var solid = load("res://addons/anka_world/streets/solid.gd").new()
	add_child(solid)
	solid.take(main.town)
	wrecks = load("res://addons/anka_world/streets/wrecks.gd").new()
	add_child(wrecks)
	wrecks.living = true
	wrecks.blunt_stall_joules = 450
	wrecks.join(ride)
	hulls = load("res://addons/anka_world/streets/hulls.gd").new()
	add_child(hulls)
	hulls.reach = 32.0
	# The first car of a kind that came near held its picture for 55 ms.
	if hulls.has_method("prepare"): hulls.prepare(ride.models.map(func(spec): return spec.folder))
	wrecks.feel(hulls)
	_safe_car()
	ride.fell.connect(main.sandbox.fell)
	rider = Astride.new()
	passenger = Astride.new()
	for person in [rider, passenger]:
		add_child(person)
		person.hide()


func _safe_car() -> void:
	wrecks.of("own", ride.folder).mortal = false


# Physics: whoever knows why a wheel holds takes a bend better and stops sooner. Every vehicle that is opened comes with a new sheet.
func _handling() -> void:
	var better: float = main.sandbox.story.trained("physics", "handling_multiplier")
	if is_same(ride.driver.drive, _tuned) and better == _better: return
	_tuned = ride.driver.drive
	_better = better
	for what in ["authority", "bite", "brake"]: _tuned.car[what] *= better


func after_motion(dt: float) -> void:
	if not wrecks: return
	_handling()
	wrecks.sync(ride)
	var eye: Vector3 = ride.car.position if ride.seated else main.walker.body
	var rows: Array = ride.hull_rows()
	rows.append_array(hulls.driving(ride.traffic, ride.models))
	for row in ride.fleet.standing:
		if row.get("returned", false) or row.at.origin.distance_to(eye) > hulls.reach: continue
		var path: String = ride.models[row.model].folder
		rows.append({"id": row.id, "folder": path, "at": hulls.axles_of(path, row.at)})
	hulls.sync(rows, eye)
	_pose_riders(dt)


func _pose_riders(dt: float) -> void:
	_nam_waits(dt)
	var with_my: bool = main.sandbox != null and main.sandbox.activities != null and main.sandbox.activities.dates.riding()
	for person in [rider, passenger]:
		if not person: continue
		person.visible = ride.seated and ride.bike and (person == rider or with_nam() or with_my)
		if person.visible:
			var story = main.sandbox.story
			if person == rider: person.wear(main.sandbox._wardrobe, "player", {"outfit": story.wears(), "hair": story.hair})
			else: person.wear(main.sandbox._wardrobe, "my" if with_my else "nam")
			person.step(dt, {"how": "astride", "at": ride.car.global_transform, "car": ride.car, "pillion": person == passenger,
				"speed": ride.driver.speed(), "helmet": HELMETS[int(person == passenger)]})


# Nam gets off too, and stands on the kerb side of the scooter until the player comes back to it.
func _nam_waits(dt: float) -> void:
	var there: bool = not ride.seated and _nam_comes() and ride.away(main.walker.body) < 60.0
	if not there:
		if waiting: waiting.hide()
		return
	if not waiting:
		waiting = Actor.new()
		add_child(waiting)
		waiting.setup(main.sandbox._wardrobe.dress("nam"), main.town.footing.floor_height_at)
		waiting.hide()
	if not waiting.visible:
		var pose: Transform3D = ride.car.global_transform
		var side: float = -signf((pose.affine_inverse() * main.walker.body).x)
		if side == 0.0: side = 1.0
		var spot: Vector3 = pose * Vector3(0.95 * side, 0, 0.35)
		if not main.town.footing.room(spot): spot = pose * Vector3(-0.95 * side, 0, 1.0)
		var floor_y: float = main.town.footing.floor_height_at(spot + Vector3.UP)
		if is_finite(floor_y): spot.y = floor_y
		waiting.global_position = spot
		var way: Vector3 = (main.walker.body - spot) * Vector3(1, 0, 1)
		if way.length() > 0.1: waiting.global_basis = Basis.looking_at(way)
		waiting.reset()
		waiting.show()
	var eye: Vector3 = main.walker.body + Vector3.UP * 1.6
	waiting.look(eye if waiting.global_position.distance_to(eye) < 9.0 else null)
	waiting.step(dt)


func with_nam() -> bool: return ride.seated and _nam_comes()


func _nam_comes() -> bool:
	if ride.folder != EVO or not ride.car.sheet.has("pillion") or not passenger: return false
	var story = main.sandbox.story
	return story.presentation().get("id") == "open_eighteen" or story.current_step().get("id") == "ride_school"


func called_by_maker(folder: String) -> String: return NAMES.get(folder.get_file().trim_prefix("vinfast_").trim_suffix("_taxi"), "")


# Measure to the body, so the far side of the bonnet is also reachable. Buses are nobody's to take, and only asked for by themselves.
func donors(at: Vector3, reach := 0.0, buses := false) -> Array:
	var near := []
	if reach <= 0.0: reach = ride.arm
	if not wrecks or ride.seated: return near
	for v in ride.traffic.vehicles + ride.fleet.standing:
		if v.get("away", false) or v.has("gone") or absf(v.get("v", 0.0)) > 0.6: continue
		var model: int = v.get("kind", v).get("model", -1)
		if model < 0 or model >= ride.models.size(): continue
		var spec: Dictionary = ride.models[model]
		# Only the empty mission bus may be borrowed. Scheduled services keep their refusal.
		var service: bool = spec.get("as") == "bus" and not v.get("story_vehicle", false) and not v.get("returned", false)
		if service != buses or not spec.folder.get_file().begins_with("vinfast_"): continue
		var pose: Transform3D = ride.traffic.pose(v) if v.has("kind") else v.at
		if pose.origin.distance_to(at) > (9.0 if buses or spec.folder.ends_with("vinfast_vinbus") else 4.0) + reach: continue
		var size: Array = Ride.Car.sheet_of(spec.folder).size
		var p: Vector3 = (pose.affine_inverse() * at).abs()
		var gap := Vector2(maxf(0, p.x - size[1] * 0.5), maxf(0, p.z - size[0] * 0.5)).length()
		if p.y < 2.5 and gap < reach and main.town.footing.hit(at, pose.origin, 0.01) < 0:
			near.append({"v": v, "gap": gap, "folder": spec.folder})
	near.sort_custom(func(a, b): return a.gap < b.gap)
	return near


func _within_reach(at: Vector3) -> bool:
	return ride.near(at) and main.town.footing.hit(at, ride.car.global_position, 0.01) < 0


# The prompt and F have to agree when two cars are within arm's reach.
func offered_vehicle(at: Vector3) -> String:
	var own := _within_reach(at)
	for row in donors(at):
		if own and ride.away(at) <= row.gap: break
		if not row.v.get("locked", false): return row.folder
	return ride.folder if own else ""


func borrow(at: Vector3) -> bool:
	if not ride.has_method("take") or ride.seated: return false
	if ride.folder and ride.away(at) > 40.0 and not ride._can_release(): _clear_own()
	for row in donors(at):
		if _within_reach(at) and ride.away(at) <= row.gap: break
		var donor: Dictionary = row.v
		var occupied := donor.has("kind")
		if Web.borrow_needs_volume(row.folder, main): return false
		if donor.get("locked", false) or not ride.take(donor, {}): continue
		_dashboard()
		_safe_car()
		ride.enter(main.camera)
		face(0.0)
		main.sandbox.workshop.sync()
		borrowed.emit(donor)
		if not donor.get("returned", false):
			main.sandbox.offence("jack_scooter" if ride.bike else "jack_car", at, occupied, ride.folder)
		return true
	return false


# Ride gives the last vehicle back where it stands, and refuses every other one while that spot is taken. Out of sight it moves to the next free spot,
# so that a van left against a wall on the other side of the town never keeps the player from a scooter here.
func _clear_own() -> void:
	var from: Vector3 = ride.driver.pose.origin
	var yaw: float = ride.driver.pose.basis.get_euler().y
	for radius in range(0, 40, 2):
		for i in (12 if radius else 1):
			var spot := from + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 6) * radius
			ride.driver.place(spot, yaw)
			if ride._can_release():
				ride.car.transform = ride.driver.stand(0.0)
				return
	ride.driver.place(from, yaw)


## An on-foot blow at the nearest reachable car. A stall can only count once.
func strike(at: Vector3, target := "") -> bool:
	if not wrecks or ride.seated: return false
	var id = "own"
	var story_vehicle := false
	var folder: String = ride.folder
	var nearest: float = ride.away(at) if not target and _within_reach(at) else INF
	for row in donors(at):
		if target and not is_same(row.v.id, target): continue
		if row.gap >= nearest: break
		if row.v.get("fallen", false): continue
		story_vehicle = row.v.get("story_vehicle", false)
		if not story_vehicle and not row.folder.contains("/cars/"): continue
		id = row.v.id
		folder = row.folder
		nearest = row.gap
		break
	if not is_finite(nearest) or (not story_vehicle and not folder.contains("/cars/")) or not hulls.bodies.has(id): return false
	var car = wrecks.of(id, folder)
	car.mortal = false
	if car.stalled: return false
	var pose: Transform3D = hulls.bodies[id].global_transform
	var way := (pose.origin - at).slide(Vector3.UP).normalized()
	wrecks.place(id, pose)
	var hard: float = main.sandbox.story.trained("physics", "impact_multiplier")
	wrecks.hit(id, folder, Blow.of(at + Vector3.UP * 0.6 + way * nearest, way, 150.0 * hard, 12.0 * hard))
	if story_vehicle: struck_story.emit(id)
	main.sandbox.offence("wreck_car" if car.stalled else "smash_car", at, id is int, folder)
	return true


func in_the_way() -> Array:
	return story_road.values()
