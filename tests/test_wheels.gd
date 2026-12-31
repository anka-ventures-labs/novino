extends SceneTree
const Wheels := preload("res://place/wheels.gd")
const Driving := Wheels.Driving
const Fleet := Driving.Fleet
const DT := 0.1
var game
var drive
var ride
var wheels: Wheels
var failures := 0
var events := []


class Fixture extends "res://main.gd":
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
		clock = Clock.new()
		camera = Camera3D.new()
		add_child(camera)
		town = Town.new()
		add_child(town)
		town.open("res://data/town")
		var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
		town.footing.furnish(solids.boxes, solids.rounds)
		traffic.setup(town.network())
		traffic.unseen = func(_at): return false
		walker.setup(town.footing)
		hud = Hud.new()
		add_child(hud)
		sandbox = Sandbox.new()
		sandbox.bind_keys(hud)
		hud.setup(self)
		keep = Keep.new("user://test-wheels")
		var d := Driving.new()
		parts.driving = d
		add_child(d)
		d.main = self
		d.data = JSON.parse_string(FileAccess.get_file_as_string("res://data/driving.json"))
		ride = d.ride
		d.add_child(ride)
		var fleet := Fleet.new()
		add_child(fleet)
		fleet.setup(traffic, [{"folder": Driving.EVO, "as": "motorcycle"}])
		ride.setup(town, {"own": Driving.EVO, "traffic": traffic, "fleet": fleet, "with": {"probe": false}})
		d._dashboard()
		d._join()
		ride.enter()
		add_child(sandbox)
		sandbox.setup(self)
		sandbox.title(false)


func _initialize() -> void: run.call_deferred()


func check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error(message)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var part := args[args.find("--only") + 1] if args.has("--only") else "all"
	game = Fixture.new()
	root.add_child(game)
	drive = game.parts.driving
	ride = game.ride
	wheels = Wheels.new()
	game.add_child(wheels)
	wheels.setup(game.sandbox)
	wheels.marked.connect(func(id, n, of): events.append([id, n, of]))
	wheels.won.connect(func(id): events.append([id, "won"]))
	wheels.lost.connect(func(id, why): events.append([id, why]))
	await process_frame
	if part in ["race", "all"]: race()
	wheels.stop()
	game.free()
	await process_frame
	print("WHEELS ", part, " failures=", failures)
	quit(int(failures > 0))


# Pure pursuit. Feed the same pedals and handlebars as the player.
func follow(path, s: float, target: float, side := 0.0) -> void:
	var speed: float = ride.driver.speed()
	var ahead := maxf(3, speed * 0.52)
	var aim: Vector3 = ride.driver.pose.affine_inverse() * path.pose(minf(path.length, s + ahead), side).origin
	var car: Dictionary = ride.driver.drive.car
	var lock := tan(car.turn)
	var ratio: float = speed * speed * lock / (car.authority * car.axle)
	var steer := atan(2 * aim.x * car.axle / maxf(1, aim.length_squared())) / atan(lock / sqrt(1 + ratio * ratio))
	var pedal := -1.0 if speed > target + 0.4 else clampf((target - speed) * 2, 0.1, 1)
	ride.step(DT, Vector2(steer, pedal), false, 0, Vector3.INF, game.on_the_road())
	wheels.tick(DT)


func race() -> void:
	wheels.race()
	var path := wheels.course
	print("Loop ", path.length, " first ", path.at(0), " Vincom ", path.at(1010))
	for i in 31: wheels.tick(DT)
	for i in 1200:
		var s: float = path.line.get_closest_offset(ride.car.position)
		if s > path.length - 10 and i < 50: s = 0
		follow(path, s, minf(19.3, path.limit[int(s)] * 1.05), -0.82)
		if i % 100 == 0: print(i, " player ", s, " ", ride.car.position, " Tu ", wheels.state().metres)
		if wheels.state().result: break
	print("Ride ", wheels.state(), events)
	check(events.size() == 10 and events.back() == ["m8", "won"], "nine gates and win")
	check(wheels.state().time >= 60 and wheels.state().time <= 100, "time")
	events.clear()
	wheels.retry()
	for i in 600:
		wheels.tick(0.25)
		if wheels.state().result: break
	print("Idle ", wheels.state())
	check(events == [["m8", "beaten"]], "rival wins")
	wheels.stop()
	check(not game.town.footing.blocks.has(Wheels.RIVAL) and not drive.story_road and wheels.get_child_count() == 0, "clean grid")
