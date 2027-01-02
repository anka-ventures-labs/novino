extends RefCounted
## Browser / Compatibility renderer budget for moving traffic, parked scooter rows, and car-paint probes.
## Player-vehicle shadow proxies (`ride.light_shadows`), cabin mirror throttling (`car.open` `mirror_*`),
## and reflection-probe cadence/mask (`Surroundings` `min_frames`/`light_change`/`include_paint`) are native
## in Atum World `cbe50e90`; this module supplies Novino's WebGL 2 budget numbers and traffic caps.
## Forward+ desktop is untouched (`budget()` is empty).

const Web := preload("res://web.gd")


## Browser traffic & reflection budget (empty on Forward+ desktop).
static func budget() -> Dictionary:
	if not Web.simple(): return {}
	return {
		"fleet_most": 1,
		"fleet_near": 13.0,
		"fleet_mid_reach": 20.0,
		"fleet_far_reach": 220.0,
		"fleet_sign_reach": 32.0,
		"fleet_shade": 55.0,
		"fleet_far_shade": 65.0,
		"fleet_plain_shade": 0.0,
		"around_far": 240.0,
		"around_scale": 0.72,
		"stands_reach": 50.0,
		"mirror_max_distance": 55.0,
		"mirror_lod": 12.0,
		"mirror_stride": 75.0,
		"mirror_min_frames": 300,
		"mirror_light_change": 0.35,
		"mirror_size": Vector3(160.0, 20.0, 160.0),
		"cabin_mirror_every": 4,
		"cabin_mirror_width": 192,
		"cabin_mirror_far": 160.0,
	}


## Called once from `life.gd:setup()` under `Web.simple()`.
static func setup_life(life: Node3D) -> void:
	if not Web.simple() or life == null: return
	var b := budget()
	var f = life.fleet
	f.most = int(b.fleet_most)
	f.near = float(b.fleet_near)
	f.mid_reach = float(b.fleet_mid_reach)
	f.far_reach = float(b.fleet_far_reach)
	f.sign_reach = float(b.fleet_sign_reach)
	f.shade = float(b.fleet_shade)
	f.far_shade = float(b.fleet_far_shade)
	f.plain_shade = float(b.fleet_plain_shade)
	life.around.far = float(b.around_far)
	life._numbers()


## Scale moving traffic count when `around.far` is tightened so nearby streets stay lively with fewer unseen far cars.
static func scale_numbers(life: Node3D) -> void:
	if not Web.simple() or life == null: return
	var scale := float(budget().get("around_scale", 1.0))
	if scale < 1.0 and life.around.count > 0:
		life.around.count = maxi(12, roundi(life.around.count * scale))


## Distance cap for shopfront scooter rows (`life.gd:_park`).
static func stands_reach(default_reach: float) -> float:
	if not Web.simple(): return default_reach
	return float(budget().get("stands_reach", default_reach))


## Configure native `Surroundings` cadence, reach, size and PAINT-layer exclusion once on `Web.simple()`.
static func setup_mirror(finish_host: Node3D) -> void:
	if not Web.simple() or finish_host == null: return
	var probe = finish_host.finish.mirror
	if probe == null: return
	var b := budget()
	probe.max_distance = float(b.mirror_max_distance)
	probe.mesh_lod_threshold = float(b.mirror_lod)
	probe.stride = float(b.mirror_stride)
	probe.min_frames = int(b.mirror_min_frames)
	probe.light_change = float(b.mirror_light_change)
	probe.include_paint = false
	var area: Vector3 = b.mirror_size
	if probe.size != area:
		probe.size = area
		if probe._there: probe._there.aabb = AABB(-area * 0.5, area)
