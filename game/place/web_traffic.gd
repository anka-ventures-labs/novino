extends RefCounted
## Browser / Compatibility renderer cuts for moving traffic, parked vehicles, distant batches,
## shopfront scooters, player-vehicle shadow proxies, car-paint reflection probes, and cabin mirrors.
## Every cut is gated behind `Web.simple()` so desktop Forward+ rendering is completely untouched.
## When `Web.harness_enabled()` is true (`?harness=1`), every cut can be toggled live for alternating
## `old, new, new, old` measurements in Chrome.

const Surroundings := preload("res://addons/anka_world/surroundings.gd")
const Web := preload("res://web.gd")

const PROXY_NAME := "web_car_shadow"

# Active cut switches (all true by default under Web.simple(); toggleable via ?harness=1).
static var _cuts := {
	"shadows": true,       # fleet.far_shade / plain_shade / shade
	"lod": true,           # fleet.most / near / mid_reach / far_reach / sign_reach
	"ride_shadow": true,   # player ride.car 342K/87K-tri shadow -> 1-draw sealed(far) proxy
	"traffic": true,       # around.far + concentrated around.count + shopfront scooter reach
	"mirror": true,        # ReflectionProbe sparse cadence, shorter reach, no PAINT vehicles, cabin mirror throttle
	"mirror_off": false,   # optional hard-off experiment for ?harness=1 comparison
}

static var _orig_life := {}
static var _orig_mirror := {}
static var _mirror_frame := -10000
static var _mirror_pos := Vector3.INF
static var _mirror_eye := Vector3.INF
static var _mirror_updates := 0
static var _mirror_last_light := -999.0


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
		"mirror_size": Vector3(160.0, 20.0, 160.0),
		"mirror_min_frames": 300,
		"mirror_drive_dist": 85.0,
		"cabin_mirror_every": 4,
		"cabin_mirror_width": 192,
		"cabin_mirror_far": 160.0,
	}


## Called once from `life.gd:setup()` under `Web.simple()`.
static func setup_life(life: Node3D) -> void:
	if not Web.simple() or life == null: return
	var f = life.fleet
	var a = life.around
	if _orig_life.is_empty():
		_orig_life = {
			"most": f.most,
			"near": f.near,
			"mid_reach": f.mid_reach,
			"far_reach": f.far_reach,
			"sign_reach": f.sign_reach,
			"shade": f.shade,
			"far_shade": f.far_shade,
			"plain_shade": f.plain_shade,
			"around_far": a.far,
		}
	_apply_life(life)


## Scale moving traffic count when `around.far` is tightened so nearby streets stay lively with fewer unseen far cars.
static func scale_numbers(life: Node3D) -> void:
	if not Web.simple() or life == null or not _cuts.traffic: return
	var b := budget()
	var scale := float(b.get("around_scale", 1.0))
	if scale < 1.0 and life.around.count > 0:
		life.around.count = maxi(12, roundi(life.around.count * scale))


## Distance cap for shopfront scooter rows (`life.gd:_park`).
static func stands_reach(default_reach: float) -> float:
	if not Web.simple() or not _cuts.traffic: return default_reach
	return float(budget().get("stands_reach", default_reach))


static func _apply_life(life: Node3D) -> void:
	if life == null or _orig_life.is_empty(): return
	var b := budget()
	var f = life.fleet
	var a = life.around
	if _cuts.shadows:
		f.shade = float(b.fleet_shade)
		f.far_shade = float(b.fleet_far_shade)
		f.plain_shade = float(b.fleet_plain_shade)
	else:
		f.shade = float(_orig_life.shade)
		f.far_shade = float(_orig_life.far_shade)
		f.plain_shade = float(_orig_life.plain_shade)
	if _cuts.lod:
		f.most = int(b.fleet_most)
		f.near = float(b.fleet_near)
		f.mid_reach = float(b.fleet_mid_reach)
		f.far_reach = float(b.fleet_far_reach)
		f.sign_reach = float(b.fleet_sign_reach)
	else:
		f.most = int(_orig_life.most)
		f.near = float(_orig_life.near)
		f.mid_reach = float(_orig_life.mid_reach)
		f.far_reach = float(_orig_life.far_reach)
		f.sign_reach = float(_orig_life.sign_reach)
	a.far = float(b.around_far) if _cuts.traffic else float(_orig_life.around_far)
	life._numbers()


## Called once from `finish.gd:setup()` under `Web.simple()`.
static func setup_mirror(finish_host: Node3D) -> void:
	if not Web.simple() or finish_host == null: return
	var probe = finish_host.finish.mirror
	if probe == null: return
	if _orig_mirror.is_empty():
		_orig_mirror = {
			"max_distance": probe.max_distance,
			"mesh_lod_threshold": probe.mesh_lod_threshold,
			"stride": probe.stride,
			"cull_mask": probe.cull_mask,
			"size": probe.size,
		}
	_mirror_frame = -10000
	_mirror_pos = Vector3.INF
	_mirror_eye = Vector3.INF
	_mirror_updates = 0
	_mirror_last_light = -999.0
	_apply_mirror(probe)


static func _apply_mirror(probe) -> void:
	if probe == null or _orig_mirror.is_empty(): return
	var b := budget()
	if _cuts.mirror_off:
		probe.visible = false
		probe.reflection_mask = 0
		probe._rest = 999999
		probe._left = 0
		probe._hidden = true
		return
	probe.visible = true
	if _cuts.mirror:
		probe.max_distance = float(b.mirror_max_distance)
		probe.mesh_lod_threshold = float(b.mirror_lod)
		probe.stride = float(b.mirror_stride)
		# Exclude PAINT-layer per-vehicle copies from the 6 cubemap faces; keep sky, buildings, walls, trees, ground and lamps.
		probe.cull_mask = int(_orig_mirror.cull_mask) & ~Surroundings.PAINT
		var area: Vector3 = b.mirror_size
		if probe.size != area:
			probe.size = area
			if probe._there: probe._there.aabb = AABB(-area * 0.5, area)
	else:
		probe.max_distance = float(_orig_mirror.max_distance)
		probe.mesh_lod_threshold = float(_orig_mirror.mesh_lod_threshold)
		probe.stride = float(_orig_mirror.stride)
		probe.cull_mask = int(_orig_mirror.cull_mask)
		var orig_size: Vector3 = _orig_mirror.size
		if probe.size != orig_size:
			probe.size = orig_size
			if probe._there: probe._there.aabb = AABB(-orig_size * 0.5, orig_size)
	if not probe._hidden:
		probe.reflection_mask = Surroundings.LAYER


## Called each frame from `finish.gd:step()` under `Web.simple()` in place of desktop `_paint_at_speed()`.
## Also syncs player vehicle shadow proxy and cabin mirrors via `main.parts.driving` without editing `driving.gd`.
static func step_mirror(finish_host: Node3D, eye: Vector3) -> void:
	if not Web.simple() or finish_host == null: return
	var main = finish_host.main
	_sync_ride(main)
	var probe = finish_host.finish.mirror
	if probe == null: return
	if _cuts.mirror_off:
		probe._spots.clear()
		probe._rest = 999999
		probe._left = 0
		return
	if not _cuts.mirror:
		finish_host._paint_at_speed(eye)
		return
	var b := budget()
	var frame := Engine.get_frames_drawn()
	var teleport: bool = not _mirror_eye.is_finite() or eye.distance_to(_mirror_eye) >= 24.0
	_mirror_eye = eye
	var bright: float = finish_host.finish._bright + maxf(finish_host.finish._wet, 0.0)
	var big_light: bool = _mirror_last_light < -100.0 or absf(bright - _mirror_last_light) > 0.35 * maxf(bright, 0.15)
	var moved_far: bool = not _mirror_pos.is_finite() or eye.distance_to(_mirror_pos) >= float(b.mirror_drive_dist)
	var cooled: bool = frame - _mirror_frame >= int(b.mirror_min_frames)
	var want_update: bool = teleport or (cooled and (moved_far or big_light))
	if not want_update:
		# Absorb stride & ground._shaded() (_light = -1.0) so finish.follow(eye) never fires a mid-ride 6-face capture.
		probe._rest = maxi(probe._rest, 2)
		if probe._light < 0.0: probe._light = bright
		return
	var area: Vector3 = b.mirror_size
	if probe.size != area:
		probe.size = area
		if probe._there: probe._there.aabb = AABB(-area * 0.5, area)
	_mirror_frame = frame
	_mirror_pos = eye
	_mirror_last_light = bright
	_mirror_updates += 1
	probe._spots.clear()
	var ride = main.ride if main else null
	if ride and ride.seated and ride.car and ride.car.sheet:
		var height: float = 2.1 if ride.bike else float(ride.car.sheet.size[2]) + 0.15
		probe.offer(ride.car.global_position + Vector3.UP * height)
	else:
		probe.offer(eye + Vector3.UP * 0.5)
	probe._rest = 0
	probe._at = Vector3.INF


## Inspect and trim the player's own vehicle shadow caster, cabin mirrors, and optional per-car probe
## through `main.parts.driving` without modifying `driving.gd`.
static func _sync_ride(main) -> void:
	if main == null or not main.parts.has("driving"): return
	var ride = main.parts.driving.ride
	if ride == null or ride.car == null: return
	var car = ride.car
	# 1. Replace heavy 87K-342K-tri multi-mesh shadow casting on player's own vehicle with a 1-draw sealed(far) proxy.
	var model = car._model
	if model != null:
		var proxy: MeshInstance3D = model.get_node_or_null(PROXY_NAME)
		if _cuts.ride_shadow:
			if proxy == null or proxy.get_meta("folder", "") != ride.folder:
				if proxy != null: proxy.queue_free(); proxy = null
				var fleet = main.parts.life.fleet if main.parts.has("life") else null
				var distant = fleet.distant if fleet else null
				if distant and distant.models.has(ride.folder):
					var entry: Dictionary = distant.models[ride.folder]
					var shade_node: MultiMeshInstance3D = entry.get("shade")
					if shade_node and shade_node.multimesh and shade_node.multimesh.mesh:
						proxy = MeshInstance3D.new()
						proxy.name = PROXY_NAME
						proxy.mesh = shade_node.multimesh.mesh
						proxy.material_override = shade_node.material_override
						proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
						proxy.set_meta("folder", ride.folder)
						model.add_child(proxy)
			if proxy != null:
				proxy.visible = true
				proxy.layers = 1
				car.shadows(false)
		else:
			if proxy != null:
				proxy.visible = false
				proxy.layers = 0
			car.shadows(true)
	# 2. Throttle cabin rear-view mirror SubViewports (every=4, 192px wide, 160m far, no SMALL layer).
	var mirrors = car.mirrors
	if mirrors != null:
		var b := budget()
		var tuned := bool(mirrors.get_meta("web_tuned", false))
		var want_mirror_trim := bool(_cuts.mirror or _cuts.mirror_off)
		if want_mirror_trim and not tuned:
			mirrors.set_meta("web_tuned", true)
			mirrors.set_meta("orig_every", mirrors.every)
			mirrors.every = int(b.cabin_mirror_every)
			for v: Dictionary in mirrors.views:
				var vp: SubViewport = v.viewport
				var cam: Camera3D = v.camera
				v["_orig_size"] = vp.size
				v["_orig_far"] = cam.far
				v["_orig_mask"] = cam.cull_mask
				var w := int(b.cabin_mirror_width)
				if vp.size.x > w:
					vp.size = Vector2i(w, maxi(32, roundi(float(vp.size.y) * float(w) / float(vp.size.x))))
				cam.far = minf(cam.far, float(b.cabin_mirror_far))
				cam.cull_mask &= ~Surroundings.SMALL
		elif not want_mirror_trim and tuned:
			mirrors.set_meta("web_tuned", false)
			mirrors.every = int(mirrors.get_meta("orig_every", 1))
			for v: Dictionary in mirrors.views:
				if v.has("_orig_size"): v.viewport.size = v._orig_size
				if v.has("_orig_far"): v.camera.far = float(v._orig_far)
				if v.has("_orig_mask"): v.camera.cull_mask = int(v._orig_mask)
	# 3. If a standalone per-car probe exists (e.g. when finish.mirror was absent), apply the same sparse budget.
	var own_probe = car.probe
	if own_probe != null:
		if _cuts.mirror_off:
			own_probe.visible = false
			own_probe.reflection_mask = 0
			own_probe._rest = 999999
		elif _cuts.mirror:
			var b := budget()
			own_probe.max_distance = float(b.mirror_max_distance)
			own_probe.mesh_lod_threshold = float(b.mirror_lod)
			own_probe.stride = float(b.mirror_stride)
			own_probe.cull_mask &= ~Surroundings.PAINT


## Live `?harness=1` toggle for alternating `old, new, new, old` and ladder measurements.
static func toggle(main: Node, name: String, enabled: bool) -> String:
	if not Web.harness_enabled(): return "no_harness"
	if not Web.simple(): return "not_simple"
	if name == "all":
		for k in ["shadows", "lod", "ride_shadow", "traffic", "mirror"]:
			_cuts[k] = enabled
		_cuts["mirror_off"] = false
	elif _cuts.has(name):
		_cuts[name] = enabled
	else:
		return "unknown"
	var cam := main.get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	if main.parts.has("life"):
		var life = main.parts.life
		_apply_life(life)
		life._park(eye)
		if cam:
			life.step(0.0, eye)
			life.step(0.0, eye)
	if main.parts.has("finish"):
		var fin = main.parts.finish
		_apply_mirror(fin.finish.mirror)
		_mirror_frame = -10000
		_mirror_pos = Vector3.INF
		_mirror_eye = Vector3.INF
		_mirror_updates = 0
		_mirror_last_light = -999.0
		_sync_ride(main)
	return "ok"


## Live `?harness=1` diagnostic breakdown of active vehicle batches, shadow casters, and reflection probe state.
static func info(main: Node) -> Dictionary:
	if main == null: return {}
	var out := {"cuts": _cuts.duplicate(), "mirrorUpdates": _mirror_updates}
	if main.parts.has("life"):
		var life = main.parts.life
		var f = life.fleet
		var d = f.distant
		var node_draws := 0
		var node_inst := 0
		var mid_draws := 0
		var mid_inst := 0
		var shade_draws := 0
		var shade_inst := 0
		var plain_draws := 0
		var plain_inst := 0
		var single_vis := 0
		if d:
			for m: Dictionary in d.models.values():
				var parts: Dictionary = m.get("parts", {})
				for p in parts.get("rows", {}).values():
					var nc: int = p.node.multimesh.visible_instance_count if p.node.visible else 0
					if nc > 0: node_draws += 1; node_inst += nc
				for p in parts.get("mids", {}).values():
					var mc: int = p.node.multimesh.visible_instance_count if p.node.visible else 0
					if mc > 0: mid_draws += 1; mid_inst += mc
				for p in parts.get("thrown", {}).values():
					var sc: int = p.node.multimesh.visible_instance_count if p.node.visible else 0
					if sc > 0: shade_draws += 1; shade_inst += sc
				for p in parts.get("hulls", {}).values():
					var pc: int = p.node.multimesh.visible_instance_count if p.node.visible else 0
					if pc > 0: plain_draws += 1; plain_inst += pc
				for s: MultiMeshInstance3D in m.single:
					if s.visible: single_vis += 1
		out["fleet"] = {
			"most": f.most, "near": f.near, "midReach": f.mid_reach, "farReach": f.far_reach,
			"farShade": f.far_shade, "plainShade": f.plain_shade, "signReach": f.sign_reach,
			"wholeCars": f.cars.size(), "standing": f.standing.size(),
			"moving": main.traffic.vehicles.size() if main.traffic else 0,
			"aroundCount": life.around.count, "aroundFar": life.around.far,
			"nodeDraws": node_draws, "nodeInst": node_inst,
			"midDraws": mid_draws, "midInst": mid_inst,
			"shadeDraws": shade_draws, "shadeInst": shade_inst,
			"plainDraws": plain_draws, "plainInst": plain_inst,
			"singleProbeVis": single_vis,
			"plates": d._plates.multimesh.visible_instance_count if d else 0,
			"feet": d._foot.multimesh.visible_instance_count if d else 0,
		}
	if main.parts.has("finish") and main.parts.finish.finish.mirror:
		var p = main.parts.finish.finish.mirror
		out["mirror"] = {
			"visible": p.visible, "maxDist": p.max_distance, "stride": p.stride,
			"lod": p.mesh_lod_threshold, "whole": p.whole(), "left": p._left, "rest": p._rest,
			"paintInMask": bool(p.cull_mask & Surroundings.PAINT),
		}
	if main.parts.has("driving") and main.parts.driving.ride and main.parts.driving.ride.car:
		var c = main.parts.driving.ride.car
		out["ride"] = {
			"folder": main.parts.driving.ride.folder.get_file(),
			"seated": main.parts.driving.ride.seated,
			"carShades": c._shades,
			"hasProxy": c._model != null and c._model.get_node_or_null(PROXY_NAME) != null,
			"mirrorsEvery": c.mirrors.every if c.mirrors else 0,
			"hasOwnProbe": c.probe != null,
		}
	return out
