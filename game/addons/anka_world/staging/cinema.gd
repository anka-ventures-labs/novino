extends Node3D
## Timed shot grammar adapted from Veil's game/cinema.gd. The host supplies
## the world frame, disposable actors, language, clock and story transitions.
const Light := preload("light.gd")
const Curtain := preload("../interface/curtain.gd")
const BAR := 0.115
signal finished(skipped: bool)
signal mark(kind: String, row: Array)

var speaker := ""
var words := ""
var caption := ""
var cast := {}
var camera: Camera3D
var curtain: Curtain
var rig: Light
var _stage: Node3D
var _previous: Camera3D
var _controls: Node
var _mode: ProcessMode
var _frame: Transform3D
var _resolve: Callable
var _scene: Dictionary
var _shot: Dictionary
var _index := 0
var _time := 0.0
var _length := 0.0
var _line := -1
var _ends := PackedFloat64Array()
var _walk := {}
var _done := {}
var _sure := 0.0


func playing() -> bool: return _stage != null


func play(scene: Dictionary, factory: Callable, frame: Callable, resolve: Callable, controls: Node = null) -> bool:
	if playing() or not is_inside_tree() or not scene.get("shots", []): return false
	if not frame.is_valid() or not resolve.is_valid(): return false
	var at = frame.call(scene.get("place", ""))
	if not at is Transform3D or not at.is_finite() or is_zero_approx(at.basis.determinant()): return false
	_frame = at
	_scene = scene
	_resolve = resolve
	_previous = get_viewport().get_camera_3d()
	_stage = Node3D.new()
	add_child(_stage)
	for tag: String in scene.get("cast", {}):
		var actor = factory.call(tag, scene.cast[tag]) if factory.is_valid() else null
		if not actor is Node3D or actor.get_parent():
			abort()
			return false
		_stage.add_child(actor)
		cast[tag] = actor
	if controls:
		_controls = controls
		_mode = controls.process_mode
		controls.process_mode = PROCESS_MODE_DISABLED
	camera = Camera3D.new()
	camera.near = 0.05
	_stage.add_child(camera)
	camera.make_current()
	if scene.get("night", false) or scene.has("light_mask"):
		rig = Light.new(scene.get("light_mask", 1))
		_stage.add_child(rig)
	var layer := CanvasLayer.new()
	layer.layer = scene.get("layer", 1)
	_stage.add_child(layer)
	for bottom in [false, true]:
		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.color = Color.BLACK
		layer.add_child(bar)
		bar.anchor_right = 1
		bar.anchor_top = 1 - BAR if bottom else 0.0
		bar.anchor_bottom = 1.0 if bottom else BAR
	curtain = Curtain.new()
	layer.add_child(curtain)
	_index = 0
	_cut()
	return true


func _point(p: Variant) -> Vector3:
	if p is String:
		return cast[p].global_position + Vector3.UP * float(_scene.get("face", 1.5))
	return _frame * Vector3(p[0], p[1] if p.size() == 3 else 0, p[-1])


func _cut() -> void:
	var stage := _stage
	_shot = _scene.shots[_index]
	_time = 0
	_done.clear()
	_ends.clear()
	_line = -1
	var end := float(_shot.get("lead", 0.35))
	for line: Array in _shot.get("says", []):
		_ends.append(end)
		end += float(line[2]) if line.size() > 2 else reading(_resolve.call(line[1]))
	_length = maxf(_shot.get("time", 0), end if _ends else 0.0)
	if _ends: _ends.append(end)
	for p: Array in _shot.get("put", []):
		var actor: Node3D = cast[p[0]]
		actor.global_transform = Transform3D(_frame.basis * Basis(Vector3.UP, PI + deg_to_rad(p[2])), _point(p[1]))
		_walk.erase(p[0])
		if p.size() > 3:
			mark.emit("pose", [0, p[0], p[3]])
			if _stage != stage: return
	for g: Array in _shot.get("go", []): _walk[g[0]] = [_point(g[1]), g[2]]
	for tag in _shot.get("hide", []): cast[tag].hide()
	for tag in _shot.get("show", []): cast[tag].show()
	for pair: Array in _shot.get("eyes", []):
		mark.emit("eyes", pair)
		if _stage != stage: return
	_picture()
	if _line < 0: refresh()


static func reading(text: String) -> float: return 1.3 + text.length() * 0.056


## Resolve again after a language change without disturbing the shot clock.
func refresh() -> void:
	speaker = ""
	words = ""
	caption = ""
	if not playing(): return
	if _shot.has("text"): caption = _resolve.call(_shot.text)
	if _line < 0 or _line >= _shot.get("says", []).size(): return
	var line: Array = _shot.says[_line]
	speaker = _scene.get("cast", {}).get(line[0], {}).get("name", line[0])
	words = _resolve.call(line[1])


func tick(dt: float) -> void:
	if not playing() or dt <= 0: return
	_sure = maxf(0, _sure - dt)
	var stage := _stage
	while _stage == stage:
		var elapsed := minf(dt, _length - _time)
		_time += elapsed
		dt -= elapsed
		for tag in _walk.keys():
			var actor: Node3D = cast[tag]
			var target: Vector3 = _walk[tag][0]
			var step := actor.global_position.move_toward(target, _walk[tag][1] * elapsed)
			var way := (step - actor.global_position).slide(Vector3.UP)
			if not way.is_zero_approx(): actor.global_basis = Basis.looking_at(way)
			actor.global_position = step
			if step.is_equal_approx(target): _walk.erase(tag)
		for kind in ["act", "pose", "fall", "cue"]:
			var rows: Array = _shot.get(kind, [])
			for i in rows.size():
				var key := str(kind, i)
				if _done.has(key) or _time < rows[i][0]: continue
				_done[key] = true
				mark.emit(kind, rows[i])
				if _stage != stage: return
		_picture()
		if _time < _length: return
		_index += 1
		if _index == _scene.shots.size():
			_finish(false)
			return
		_cut()
		if dt <= 0: return


func _picture() -> void:
	var old := _line
	while _line + 1 < _ends.size() and _time >= _ends[_line + 1]: _line += 1
	if old != _line: refresh()
	var fade: String = _shot.get("fade", "")
	var black := 0.0
	if fade in ["in", "both"]: black = maxf(black, 1 - _time / 0.9)
	if fade in ["out", "both"]: black = maxf(black, 1 - (_length - _time) / 0.9)
	curtain.color.a = 1.0 if _shot.get("title", false) else black
	curtain.visible = curtain.color.a > 0
	var cam: Dictionary = _shot.get("cam", {})
	var start := 0.0
	var end := _length
	if _shot.has("insert"):
		if _time < _shot.insert.at: end = _shot.insert.at
		else:
			start = _shot.insert.at
			cam = _shot.insert.cam
	if cam.is_empty(): return
	var k := smoothstep(start, maxf(start + 0.001, end), _time)
	var eye := _point(cam.from)
	var look := _point(cam.look)
	if cam.has("to"): eye = eye.lerp(_point(cam.to), k)
	if cam.has("then"): look = look.lerp(_point(cam.then), k)
	var ray := (look - eye).normalized()
	if ray.is_zero_approx(): return
	camera.look_at_from_position(eye, look, Vector3.BACK if absf(ray.y) > 0.999 else Vector3.UP)
	camera.fov = lerpf(cam.get("fov", 40), cam.get("fov_to", cam.get("fov", 40)), k)
	if rig: rig.aim(camera, look, _shot.get("lamp", 1.0))


func request_skip() -> void:
	if not playing(): return
	if _sure > 0: skip()
	else: _sure = 2.5


func asks() -> bool: return _sure > 0


func skip() -> void: _finish(true)


func _finish(skipped: bool) -> void:
	if not playing(): return
	abort()
	finished.emit(skipped)


func abort() -> void:
	if not playing(): return
	if is_instance_valid(_previous) and _previous.is_inside_tree(): _previous.make_current()
	if is_instance_valid(_controls): _controls.process_mode = _mode
	_stage.queue_free()
	remove_child(_stage)
	_stage = null
	_previous = null
	_controls = null
	camera = null
	curtain = null
	rig = null
	cast.clear()
	_walk.clear()
	_done.clear()
	_ends.clear()
	_scene = {}
	_shot = {}
	_resolve = Callable()
	_sure = 0
	refresh()


func _exit_tree() -> void: abort()
