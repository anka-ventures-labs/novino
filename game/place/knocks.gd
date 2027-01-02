extends Node3D
## What the player's vehicle does to people who walk there and to the guards' buggies. Every knock goes to the heat once, however long the two touch.
## Nobody dies of it: whoever is knocked over lies a moment, gets up by themselves and walks on, as place/bears.gd has it for everybody.
##
##   knocks.setup(sandbox)      knocks.tick(dt)      from sandbox.gd while the player is free
##   Knocks.fallen(host, figure, at, yaw)            somebody dressed who can be knocked over. sandbox.gd takes the player's own body from here too

const Bears := preload("bears.gd")
const BODY := "res://addons/anka_world/reacting/body.gd"
const CLIPS := "res://assets/walkers/rocketbox/clips.res"
## Metres a second. Slower than this a vehicle only nudges, and a guard's buggy has not been rammed.
const NUDGE := 2.5
## Half the width of somebody who walks.
const ROOM := 0.22
## Seconds after which driving into the same buggy is another ram, and in which whoever fell is up again at the latest.
const AGAIN := 3.0
const UP := 7.0

var sandbox
var main
var down := []


func setup(host) -> void:
	sandbox = host
	main = host.main
	main.ride.driver.crashed.connect(_crashed)


## A body in clothes with the bears of this game, on its feet. `body` reacts, `who` is moved.
static func fallen(under: Node, figure: Node3D, at: Vector3, yaw := 0.0) -> Dictionary:
	var who := CharacterBody3D.new()
	var capsule := CollisionShape3D.new()
	capsule.shape = CapsuleShape3D.new()
	capsule.shape.radius = 0.26
	capsule.shape.height = 1.74
	capsule.position.y = 0.87
	who.add_child(capsule)
	who.add_child(figure)
	under.add_child(who)
	who.global_position = at
	who.rotation.y = yaw
	var body = load(BODY).new(who, figure.skeleton, load(CLIPS))
	body.bears = Bears.new()
	who.add_child(body)
	return {"who": who, "body": body}


## Struck by a vehicle that goes `kick`. Down they go, whatever the speed was.
static func strike(body, at: Vector3, kick: Vector3) -> void:
	body.struck({"kind": "car", "at": at, "push": kick.length() * body.mass(), "way": kick.normalized()})
	if body.state == body.STANDS: body.fall()


func clear() -> void:
	for row in down: row.who.queue_free()
	down.clear()


func tick(dt: float) -> void:
	for row in down.duplicate():
		row.time += dt
		row.body.go(Vector3.ZERO, dt)
		if row.time > UP or row.up: _walks_on(row)
	var ride = main.ride
	if not main.parts.has("life") or not ride.seated or ride.in_flight() or absf(ride.driver.speed()) < NUDGE: return
	var pose: Transform3D = ride.driver.pose
	var go: Vector3 = ride.driver.velocity()
	var to := pose.affine_inverse()
	var half: Vector2 = ride._half + Vector2.ONE * ROOM
	# As far as it has come since the last look, so that nobody is jumped over.
	half.y += go.length() * dt * 0.5
	var middle := Vector3(0, 0, go.length() * dt * 0.5 * signf(ride.driver.speed()))
	for one in main.parts.life.strollers.people.duplicate():
		var gap: Vector3 = one.body - pose.origin
		if absf(gap.x) + absf(gap.z) > 9.0 or absf(one.body.y - ride.car.global_position.y) > 2.0: continue
		var there := to * Vector3(one.body.x, pose.origin.y, one.body.z) - middle
		if absf(there.x) < half.x and absf(there.z) < half.y: _knock(one, go)


func _knock(one: Dictionary, go: Vector3) -> void:
	var people: Array = main.parts.life.strollers.people
	# By identity: two rows may say the same.
	people.remove_at(people.find_custom(func(row): return is_same(row, one)))
	var role: String = sandbox.role_of(one)
	var at: Vector3 = one.body
	var figure: Node3D = null
	if ResourceLoader.exists(CLIPS):
		# The same person as before the blow, if they had a face already.
		figure = sandbox.strangers.dressed(one)
		if not figure: figure = sandbox._wardrobe.dress(role, {}, one.get("id", 0))
		figure.id = role
		var row := fallen(self, figure, at, one.get("yaw", 0.0) + PI)
		row.merge({"one": one, "time": 0.0, "up": false})
		down.append(row)
		row.body.stood_up.connect(func(): row.up = true)
		strike(row.body, at, go)
	# Somebody on a scooter feels it more than somebody in a car.
	main.ride.driver.drive.speed *= 0.6 if main.ride.bike else 0.9
	sandbox.sound("stamp", at)
	if role in ["adult_resident", "student"]: sandbox.hud.bark(sandbox.shout("combat_barks", role + "_react", role).merged({"from": figure}))
	# Whoever was hit has seen who it was.
	sandbox.offence("hit_pedestrian", at, true)


func _walks_on(row: Dictionary) -> void:
	down.erase(row)
	var at: Vector3 = main.town.footing.standing(row.who.global_position)
	var one: Dictionary = row.one
	if at.is_finite() and at.distance_to(one.body) < 20.0: one.body = at
	one.yaw = row.who.rotation.y - PI
	one.merge({"at": Transform3D(Basis(Vector3.UP, one.yaw), one.body), "speed": 0.0, "late": 0.0, "glide": Vector3.ZERO, "off": Vector3.ZERO, "slip": 0.0,
		"stepped": one.get("phase", 0.0)}, true)
	main.parts.life.strollers.people.append(one)
	sandbox.strangers.join(one)
	row.who.queue_free()


func _crashed(hit: Dictionary) -> void:
	# What has an id is a car of the traffic.
	if hit.has("id") or hit.closing < NUDGE or not main.ride.seated: return
	for car in sandbox.guards.buggies:
		if not car.holds(hit.at, 0.6) or sandbox.now_s - car.rammed < AGAIN: continue
		car.rammed = sandbox.now_s
		sandbox.sound("smash", hit.at)
		sandbox.offence("ram_bql", hit.at, car.crew)
		return
