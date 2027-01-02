extends "res://tests/test_wheels.gd"
## How a thumb steers a scooter best: with the stick, or with a pad for the left and one for the right. The same rider follows the same line round Hải Âu, weaving as one does between
## cars, at two speeds. The rider sees with a delay, and the thumb is slow and not exact, as said below. What is a real thumb on real glass this cannot say: it says which of the two forgives more.
##
##   sh tools/mac.sh test tests/compare_steering.gd
const STEP := 1.0 / 60.0
## Seconds from seeing to moving, how slow the thumb goes where it wants, and how far beside that it comes to rest, as a share of the ring.
const SEES := 0.18
const SLOW := 0.07
const TREMBLE := 0.07
const DEAD := 0.12
## A pad is pressed once the wish is that large, and let go under the smaller one. No tap is shorter than that many seconds.
const PRESSES := 0.30
const LETS := 0.12
const SHORTEST := 0.08
const FAR := 600.0
const SEEDS := 4
var rng := RandomNumberGenerator.new()


func run() -> void:
	game = Fixture.new()
	root.add_child(game)
	drive = game.parts.driving
	ride = game.ride
	wheels = game.sandbox.wheels
	await process_frame
	game.traffic.stand([], true)
	wheels.race()
	for i in 31: wheels.tick(DT)
	var path = wheels.course
	print("way       thumb      speed   beside the line (m)   worst   off by more than 0.8 m   times the thumb moved   metres a second   falls")
	for speed in [7.5, 12.0]:
		for clumsy in [1.0, 2.0]:
			for way in ["stick", "pads", "slow pads"]:
				var sum := {"square": 0.0, "worst": 0.0, "out": 0, "moves": 0, "n": 0, "far": 0.0, "falls": 0}
				for seed_ in SEEDS:
					rng.seed = 100 + seed_
					ridden(path, way, speed, clumsy, sum)
				# Somebody who stands still proves nothing.
				check(sum.far > SEEDS * FAR * 0.9, "%s at %.0f m/s has not ridden the course: %.0f m" % [way, speed, sum.far])
				print("%-9s %-7s %5.0f km/h %14.2f %15.2f %16.1f %% %22.1f a minute %14.1f %8d" % [way, "steady" if clumsy == 1.0 else "clumsy", speed * 3.6, sqrt(sum.square / sum.n), sum.worst, 100.0 * sum.out / sum.n, sum.moves * 3600.0 / sum.n, sum.far * 60.0 / sum.n, sum.falls])
	wheels.stop()
	print("COMPARED, failures=%d" % failures)
	quit(int(failures > 0))


func ridden(path, way: String, fast: float, clumsy: float, sum: Dictionary) -> void:
	ride.set_down(path.pose(4.0, 0.0))
	ride.driver.drive.speed = 3.0
	var seen := []
	var thumb := 0.0
	var rests := 0.0
	var pressed := 0.0
	var felt := 0.0
	var lands := []
	var since := 1.0
	var s := 4.0
	var clock := 0.0
	while s < FAR and clock < FAR / fast * 3.0:
		clock += STEP
		# Whoever fell gets on again where they lie, and it is counted.
		if not ride.seated or ride.in_flight():
			sum.falls += 1
			ride.set_down(path.pose(s, 0.0))
			ride.seated = true
			ride.driver.drive.speed = 3.0
			seen.clear()
			thumb = 0.0
			pressed = 0.0
		var speed: float = ride.driver.speed()
		# Round what stands in the way: three quarters of a metre to either side every few seconds.
		var side := 0.75 * signf(sin(s / 24.0)) * smoothstep(0.0, 0.25, absf(sin(s / 24.0)))
		var ahead := maxf(3.5, speed * 0.75)
		var aim: Vector3 = ride.driver.pose.affine_inverse() * path.pose(minf(path.length, s + ahead), side).origin
		var car: Dictionary = ride.driver.drive.car
		var lock := tan(car.turn)
		var ratio: float = speed * speed * lock / (car.authority * car.axle)
		seen.append(clampf(atan(2 * aim.x * car.axle / maxf(1, aim.length_squared())) / atan(lock / sqrt(1 + ratio * ratio)), -1.0, 1.0))
		if seen.size() > int(SEES / STEP): seen.pop_front()
		var wants: float = seen[0]
		# Slower into a bend that asks for nearly all there is, whichever way the thumb steers.
		var target := fast if absf(wants) < 0.7 else minf(fast, 7.5)
		var steer := 0.0
		since += STEP
		if way == "stick":
			if fmod(clock, 0.25) < STEP: rests = rng.randfn(0.0, TREMBLE * clumsy)
			# Where the thumb has to be so that the stick says it.
			var to := clampf(signf(wants) * (absf(wants) * (1.0 - DEAD) + DEAD) if absf(wants) > 0.03 else 0.0, -1.0, 1.0) + rests
			if absf(to - thumb) > 0.25 and since > 0.2:
				sum.moves += 1
				since = 0.0
			thumb = lerpf(thumb, to, 1.0 - exp(-STEP / SLOW))
			steer = signf(thumb) * clampf((absf(thumb) - DEAD) / (1.0 - DEAD), 0.0, 1.0)
		else:
			var to := pressed
			if absf(wants) > PRESSES: to = signf(wants)
			elif absf(wants) < LETS or signf(wants) != pressed: to = 0.0
			if to != pressed and since >= SHORTEST * clumsy:
				pressed = to
				since = 0.0
				if to: sum.moves += 1
			# "pads" are pressed in no time, which no thumb can. "slow pads" take as long as the thumb on the stick takes for most of its way, never quite the same.
			if way == "slow pads":
				if not lands or lands[-1][1] != pressed: lands.append([clock + SLOW * (1.0 + rng.randf_range(-0.5, 0.5) * clumsy), pressed])
				while lands.size() and lands[0][0] <= clock:
					felt = lands[0][1]
					if lands.size() == 1: break
					lands.pop_front()
				steer = felt
			else: steer = pressed
		ride.step(STEP, Vector2(steer, -1.0 if speed > target + 0.4 else clampf((target - speed) * 2, 0.1, 1)), false, 0, Vector3.INF, [])
		var on: float = path.line.get_closest_offset(ride.car.position)
		if on > s and on < s + 20.0: s = on
		var off := absf((path.pose(s, side).affine_inverse() * ride.car.position).x)
		sum.square += off * off
		sum.worst = maxf(sum.worst, off)
		sum.out += int(off > 0.8)
		sum.n += 1
		sum.far += speed * STEP
