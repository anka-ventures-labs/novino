extends RefCounted
## What every fight needs and no fight changes: the scripts of Atum World's fighting/, the books of blows, the recorded clips and, most of all, every clip of a fight
## baked for the two skeletons that the whole cast stands on. Baking them takes a second, and the first fight used to hold its first picture for it. Here it is
## done once, beside the game and while the title stands, and kept until the game ends.
##
##   Taught.expect()          begins, beside the game. Calling it again costs nothing
##   Taught.there()           whether all is done
##   Taught.forms()           the books. Whoever asks for anything before it is done waits for the rest of it
##   Taught.library(rig, root)   the clips for this skeleton under this root. Anybody who is none of the cast has them baked here and now
##   Taught.forget()          before the game ends: no task may be left running
##
## Only one thread at a time bakes, and nobody fights meanwhile: two threads must not meet in an untyped line of GDScript (addons/anka_world/threads.gd says why).

const Stock := preload("res://place/people/stock.gd")
const Forms := preload("res://place/forms.gd")
const Threads := preload("res://addons/anka_world/threads.gd")
const Web := preload("res://web.gd")
const FIGHTING := "res://addons/anka_world/fighting/"
const CLIPS := "res://assets/walkers/rocketbox/clips.res"
# Poses of the same kind as fighting/forms, for what a fight itself does not need.
const OWN_MOVES := {
	"pick_up": [0.56, false, [0.0, {}], [0.2, {"hip": [-0.04, -0.42, 0.02], "lean": 0.85, "turn": -0.2, "R": [-0.2, 0.3, 0.42], "L": [0.26, 0.72, 0.26], "fist": 0.3, "nod": 0.2}],
		[0.3, {"hip": [-0.04, -0.4, 0.02], "lean": 0.8, "turn": -0.25, "R": [-0.2, 0.36, 0.4], "L": [0.26, 0.76, 0.26], "fist": 1.0, "nod": 0.1}], [0.56, {}]],
	# Back behind the shoulder, over it, and let go before the face at THROWN seconds.
	"throw": [0.66, false, [0.0, {}], [0.2, {"hip": [0, -0.09, -0.06], "turn": -0.75, "lean": -0.08, "twist": -0.1, "R": [-0.42, 1.5, -0.12], "re": [-1, -0.2, -0.5], "L": [0.16, 1.36, 0.4], "fist": 0.9}],
		[0.32, {"hip": [0, -0.1, 0.1], "turn": 0.1, "lean": 0.14, "twist": 0.2, "R": [-0.2, 1.52, 0.52], "re": [-1, -0.3, 0], "L": [0.22, 1.2, 0.2], "fist": 0.4}],
		[0.42, {"hip": [0, -0.11, 0.12], "turn": 0.35, "lean": 0.24, "twist": 0.25, "R": [-0.02, 1.16, 0.52], "re": [-1, -0.6, 0], "L": [0.24, 1.14, 0.12], "fist": 0.3}], [0.66, {}]],
	"sit_down": [0.75, false, [0.0, {"fist": 0.4}], [0.28, {"hip": [0, -0.32, -0.12], "lean": 0.35, "turn": -0.2, "L": [0.3, 0.9, 0.1], "R": [-0.35, 0.8, -0.1], "fist": 0.1}],
		[0.55, {"hip": [0, -0.74, -0.24], "lean": -0.1, "turn": 0.0, "L": [0.32, 0.35, -0.42], "R": [-0.34, 0.35, -0.42], "lf": [0.16, 0.1, 0.42], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}],
		[0.75, {"hip": [0, -0.76, -0.24], "lean": 0.05, "turn": 0.0, "L": [0.3, 0.12, -0.46], "R": [-0.32, 0.12, -0.46], "lf": [0.16, 0.1, 0.44], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}]],
	"floor_sit": [2.2, true, [0.0, {"hip": [0, -0.76, -0.24], "lean": 0.05, "turn": 0.0, "L": [0.3, 0.12, -0.46], "R": [-0.32, 0.12, -0.46], "lf": [0.16, 0.1, 0.44], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}],
		[1.0, {"hip": [0, -0.76, -0.24], "lean": 0.14, "nod": 0.2, "turn": 0.0, "L": [0.3, 0.12, -0.46], "R": [-0.32, 0.12, -0.46], "lf": [0.16, 0.1, 0.44], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}],
		[2.2, {"hip": [0, -0.76, -0.24], "lean": 0.05, "turn": 0.0, "L": [0.3, 0.12, -0.46], "R": [-0.32, 0.12, -0.46], "lf": [0.16, 0.1, 0.44], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}]],
	# Hands on the knees on a kerb of 0.36 m that begins 0.28 m behind the feet, out of breath.
	"kerb_sit": [1.9, true, [0.0, {"hip": [0, -0.41, -0.42], "lean": 0.55, "nod": 0.1, "turn": 0.0, "twist": 0.0, "L": [0.19, 0.60, 0.02], "R": [-0.19, 0.60, 0.0], "le": [1, -0.3, -0.4], "re": [-1, -0.3, -0.4], "lf": [0.17, 0.1, 0.04], "rf": [-0.17, 0.1, 0.0], "fist": 0.25}],
		[0.8, {"hip": [0, -0.41, -0.42], "lean": 0.42, "nod": 0.28, "turn": 0.0, "twist": 0.0, "L": [0.19, 0.60, 0.02], "R": [-0.19, 0.60, 0.0], "le": [1, -0.3, -0.4], "re": [-1, -0.3, -0.4], "lf": [0.17, 0.1, 0.04], "rf": [-0.17, 0.1, 0.0], "fist": 0.25}],
		[1.9, {"hip": [0, -0.41, -0.42], "lean": 0.55, "nod": 0.1, "turn": 0.0, "twist": 0.0, "L": [0.19, 0.60, 0.02], "R": [-0.19, 0.60, 0.0], "le": [1, -0.3, -0.4], "re": [-1, -0.3, -0.4], "lf": [0.17, 0.1, 0.04], "rf": [-0.17, 0.1, 0.0], "fist": 0.25}]]}
# Steps from side to side, once for each guard: the arms stay as they are.
const SHUFFLE := [[0.0, {}], [0.115, {"lf": [0.13, 0.15, 0.31], "hip": [0, -0.11, 0.01]}], [0.23, {"hip": [0, -0.08, 0.02]}],
	[0.345, {"rf": [-0.19, 0.15, -0.19], "hip": [0, -0.11, 0.01]}], [0.46, {}]]

static var _task := -1
static var _queue: Array = []
## Whether expect() has begun. A fight that came before it has the books and its own clips, and the rest is still to be baked beside the game.
static var _asked := false
static var _forms: Forms
static var _own := {}
static var _moves := {}
static var _clips: AnimationLibrary
static var _libraries := {}
## Kept, or they would be read and compiled again for every fight.
static var _scripts := []


static var _plain := {}
static var _flash: Shader
static var _trail: Material


## The two lights of a fight, a flash where a blow lands and the trail behind it. Kept, or the engine makes their programs again for every fight, which takes it
## 90 ms. place/early.gd asks for them while the title stands.
static func flash() -> Shader:
	if not _flash: _flash = load("res://place/spark.gdshader")
	return _flash


static func trail() -> Material:
	if not _trail and possible():
		var streak: MeshInstance3D = load(FIGHTING + "streak.gd").new()
		streak._ready()
		_trail = streak.material_override
		streak.free()
	return _trail


static func possible() -> bool: return ResourceLoader.exists(FIGHTING + "freeflow.gd")


static func expect() -> void:
	if _asked or not possible(): return
	rest()
	_asked = true
	# The skeletons are made here, for the packs of the cast are read on this thread. Nobody else has them.
	var moulds := []
	if Stock.has("player"): for sex: String in ["m", "f"]: moulds.append(_mould(sex))
	if Web.threaded():
		_task = WorkerThreadPool.add_task(_learn.bind(moulds), false, "fight clips")
	else:
		_queue = ["forms"] + moulds


static func there() -> bool:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task): rest()
	elif not _queue.is_empty(): _step_one()
	return _task < 0 and _queue.is_empty() and _forms != null


static func _step_one() -> void:
	if _queue.is_empty(): return
	var item = _queue.pop_front()
	if item is String:
		_learn([])
	elif item is Skeleton3D:
		if not _forms: _learn([])
		if not _libraries.has(_key(item)): _libraries[_key(item)] = _bake(item, item.get_parent(), _forms)
		item.get_parent().free()


static func rest() -> void:
	if _task >= 0:
		Threads.finish(_task)
		_task = -1
	while not _queue.is_empty(): _step_one()


static func forget() -> void:
	if _task >= 0:
		Threads.finish(_task)
		_task = -1
	for item in _queue:
		if item is Skeleton3D and is_instance_valid(item.get_parent()): item.get_parent().free()
	_queue.clear()
	_asked = false
	_forms = null
	_clips = null
	_flash = null
	_trail = null
	for kept: Dictionary in [_own, _moves, _libraries, _plain]: kept.clear()
	_scripts.clear()


static func forms() -> Forms:
	_ask()
	return _forms


## Novino's own poses, and all poses as they were written.
static func own() -> Dictionary:
	_ask()
	return _own


static func moves() -> Dictionary:
	_ask()
	return _moves


## The recorded clips as they lie on the disk. Kept, for reacting/body.gd knows by them whether it has fitted them to a skeleton already, and read them for everybody anew.
static func clips() -> AnimationLibrary:
	if not _clips and ResourceLoader.exists(CLIPS): _clips = load(CLIPS)
	return _clips


static func library(rig: Skeleton3D, root: Node) -> AnimationLibrary:
	_ask()
	var key := _key(rig)
	if not _libraries.has(key): _libraries[key] = _bake(rig, root)
	return _libraries[key]


## The plain body of one sex. All builds of it share its clips, and its root is the node above it.
static func _mould(sex: String) -> Skeleton3D:
	var root := Node3D.new()
	var rig: Skeleton3D = Stock.rig(sex)
	root.add_child(rig)
	return rig


static func plain(sex: String) -> AnimationLibrary:
	if not _plain.has(sex):
		var rig := _mould(sex)
		_plain[sex] = library(rig, rig.get_parent())
		rig.get_parent().free()
	return _plain[sex]


static func _ask() -> void:
	rest()
	if not _forms: _learn([])


# Two skeletons with the same bones at rest move by the same clips, whoever wears them.
static func _key(rig: Skeleton3D) -> String:
	return "%s %d" % [rig.name, hash(range(rig.get_bone_count()).map(func(i: int) -> Transform3D: return rig.get_bone_rest(i)))]


static func _learn(moulds: Array) -> void:
	if not _scripts: for name: String in ["freeflow", "turns", "eye", "streak", "motions"]: _scripts.append(load(FIGHTING + name + ".gd"))
	var all := _forms
	if not all:
		all = Forms.new()
		_own = own_moves(all)
		_moves = all.book.moves.merged(_own)
	# The last thing that _learn() says: from then on _forms is there, and the libraries with it.
	for rig: Skeleton3D in moulds:
		if not _libraries.has(_key(rig)): _libraries[_key(rig)] = _bake(rig, rig.get_parent(), all)
		rig.get_parent().free()
	_forms = all


static func _bake(rig: Skeleton3D, root: Node, all: Forms = _forms) -> AnimationLibrary:
	var Motions = load(FIGHTING + "motions.gd")
	var out := AnimationLibrary.new()
	var ours := {"moves": _own, "hits": {}, "contact": {}, "blend_s": {}, "mirrored": false}
	# Atum finds the palms itself since the book knows wrist rolls. The first fighting/ took the back of the hand for it.
	var hands := {} if mended(Motions) else palms(rig, Motions.humanoid(), root)
	# Forms closes the hands below, after the collar bones are at rest. Atum would do it before that.
	var later := {"grip": false}
	if not Motions.teach(out, rig, hands, Motions.humanoid(), all.book, root, later) or not Motions.teach(out, rig, hands, Motions.humanoid(), ours, root, later):
		push_error("This skeleton cannot be taught to fight: " + str(rig.name))
	Forms.collars(out, rig)
	Forms.grip(out, rig, _moves, root)
	Forms.thumbs(out, rig, _moves)
	_shares(out, rig)
	return out


# fighting/ writes the place of the hips in metres. The engine takes it as a share of how high they are at rest, as in every retargeted clip, and multiplied it
# by that height: all who fought stood 9 cm too low, with their shoes in the floor and their knees bent far more than the clips say.
static func _shares(library: AnimationLibrary, rig: Skeleton3D) -> void:
	var high := rig.get_bone_global_rest(rig.find_bone("Hips")).origin.y
	for id in library.get_animation_list():
		var clip := library.get_animation(id)
		for i in clip.get_track_count():
			if clip.track_get_type(i) != Animation.TYPE_POSITION_3D: continue
			for k in clip.track_get_key_count(i): clip.track_set_key_value(i, k, clip.track_get_key_value(i, k) / high)


## True from Atum aa4beac8 on: palms are found the right way round there, and wrists can roll.
static func mended(Motions: Script) -> bool:
	return Motions.get_script_constant_map().get("STAND", {}).has("lr")


## Only for a fighting/ from before that. Where each palm looks at rest, which its Motions.teach took the back of the hand for. docs/PLAYABLE_ARENA.md has
## the measurements.
static func palms(rig: Skeleton3D, names: Dictionary, root: Node3D) -> Dictionary:
	var model := rig.transform
	var node := rig.get_parent()
	while rig != root and node != root:
		model = node.transform * model
		node = node.get_parent()
	var out := {}
	for s in ["L", "R"]:
		var at := []
		for bone in ["Hand", "Finger1", "Finger2", "Finger4"]:
			var i := rig.find_bone(names.get(s + " " + bone, ""))
			if i < 0: break
			at.append(model * rig.get_bone_global_rest(i).origin)
		if at.size() < 4: continue
		var palm: Vector3 = (at[3] - at[1]).cross(at[2] - at[0]) * (1.0 if s == "L" else -1.0)
		if palm.length_squared() > 1e-10: out[s] = {"palm": palm.normalized()}
	return out


static func own_moves(all: Forms) -> Dictionary:
	var out := OWN_MOVES.duplicate(true)
	for guard in ["fists", "wc_guard"] + all.props.values().map(func(row): return row.guard):
		if out.has(guard + "_walk") or not all.book.moves.has(guard): continue
		var stands: Dictionary = all.book.moves[guard][2][1]
		out[guard + "_walk"] = [0.46, true] + SHUFFLE.map(func(key): return [key[0], stands.merged({"lf": [0.13, 0.1, 0.25], "rf": [-0.19, 0.1, -0.25], "hip": [0, -0.09, 0]}, true).merged(key[1], true)])
	for move in out.values():
		for i in range(2, move.size()):
			var pose: Dictionary = move[i][1]
			for key in pose: if pose[key] is Array: pose[key] = Vector3(pose[key][0], pose[key][1], pose[key][2])
	return out
