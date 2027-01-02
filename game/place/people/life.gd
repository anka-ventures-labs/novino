extends Node
## What keeps a face of the public cast from standing still: lids that shut now and then, eyes that never rest on one point, an expression, and a mouth
## that goes with words. Lids and eyes are bones that no clip, gesture or fight touches. All else is a mix of the seventeen shapes that every head brings
## with it (tools/people/moods.py). It works only for somebody near enough to be seen.
##
##   life.mood("worried")           until the next one
##   life.mood("hurt", 0.8)         for that many seconds, then back to the one before
##
## A mouth says what the figure `says`, a line of place/people/words.gd whose time somebody else moves on (place/speech.gd). Whoever is `talking` without a
## line, as place/actor.gd may be, shapes syllables of no language.

const Words := preload("res://place/people/words.gd")
const Passes := preload("res://addons/anka_world/people/passes.gd")
const Web := preload("res://web.gd")
const NEAR := 8.0	# metres, a little farther than the lashes are drawn
const SEEN := 22.0	# as far as an expression changes the look of a face at all
const SHUT := 0.66	# radians from an open lid to a shut one
const LIDS := ["LEyeBlinkTop", "REyeBlinkTop"]
const EYES := ["LEye", "REye"]
## Shares of each shape. `lid` lets the upper lids down (up below nought), `down` lowers the eyes, in radians.
const MOODS := {
	"neutral": {},
	"smile": {"smile_l": 1.0, "smile_r": 0.9, "squint": 0.40, "inner": 0.22, "outer_l": 0.28, "outer_r": 0.28, "lid": 0.03},
	"grin": {"smile_l": 0.7, "smile_r": 0.75, "grin": 0.8, "squint": 0.65, "outer_l": 0.2, "outer_r": 0.2, "lid": 0.06},
	"angry": {"frown": 0.85, "sneer": 0.40, "press": 0.55, "sad": 0.25, "squint": 0.25, "lid": 0.02},
	"worried": {"inner": 0.95, "frown": 0.30, "sad": 0.50, "teeth": 0.12, "lid": -0.10},
	"surprised": {"inner": 0.80, "outer_l": 0.75, "outer_r": 0.75, "open": 0.30, "lid": -0.28},
	"hurt": {"frown": 0.70, "inner": 0.60, "squint": 0.85, "sneer": 0.45, "teeth": 0.55, "open": 0.10, "lid": 0.20},
	"tired": {"inner": 0.45, "sad": 0.35, "squint": 0.10, "open": 0.07, "lid": 0.24, "down": 0.10},
	"smug": {"smile_l": 1.0, "smile_r": 0.10, "press": 0.15, "outer_l": 0.70, "squint": 0.25, "frown": 0.12, "lid": 0.15}}
## What words leave of a mood's mouth.
const GIVES_WAY := {"grin": 0.35, "teeth": 0.35, "press": 0.15, "open": 0.4, "sad": 0.7, "smile_l": 0.75, "smile_r": 0.75}
## Shapes that go as fast as lips do.
const QUICK := ["open", "oh", "eh", "ff", "shut"]
## Mouths of a syllable that nobody wrote down, open and then half shut, as [shape, how much].
const VOWELS := [[["open", 0.34]], [["open", 0.22], ["eh", 0.4]], [["oh", 0.75]], [["eh", 0.8]], [["open", 0.14], ["oh", 0.5]], [["open", 0.42], ["eh", 0.2]]]
const CONSONANTS := [[["shut", 0.9]], [["ff", 0.7]], [["eh", 0.25]], [["shut", 0.4], ["oh", 0.2]], [["eh", 0.35], ["open", 0.05]], []]

var rig: Skeleton3D
var skin: ShaderMaterial	# of the head, for its creases
var _middles: Array[Vector3] = []	# of the eyes, left and right
var _bones := {}
var _rng := RandomNumberGenerator.new()
var _now := 0.0
var _blink := 1.0	# when the next one begins
var _again := false
var _turn := 0.0
var _gaze := Vector2.ZERO
var _aim := Vector2.ZERO
var _awake := true
## Set it to have the next picture show the mood at once, as after a cut.
var at_once := false
var _rests := ["neutral", 1.0]	# the mood that stays and how strong
var _brief := ["", 1.0]
var _until := 0.0
var _faces: Array[MeshInstance3D] = []
var _orig: Array[ArrayMesh] = []
var _baked := false
var _names := PackedStringArray()
var _wants := PackedFloat32Array()
var _shown := PackedFloat32Array()
var _drawn := PackedFloat32Array()
var _eased := Vector2.ZERO	# lid and down of the mood
var _mouth := {}
var _next := 0.0	# when the mouth goes on to the next shape
var _vowel := false
var _left := 0	# syllables until the next breath
var _stress := 0.0
var _speaks := false


## `eyes` are where the head was cut, `lifted` is how far it stands from there on this build, `faces` are the meshes that have the shapes.
func setup(skeleton: Skeleton3D, eyes: Array, lifted: Vector3, faces: Array, own: int, paint: ShaderMaterial = null) -> void:
	rig = skeleton
	skin = paint
	name = "Life"
	process_priority = 2	# after speech.gd
	for p: Array in eyes: _middles.append(Vector3(p[0], p[1], p[2]) + lifted)
	for bone: String in LIDS + EYES: _bones[bone] = rig.find_bone(bone)
	_faces.assign(faces.filter(func(f): return f and f.mesh.get_blend_shape_count() > 0))
	_orig.clear()
	for f in _faces: _orig.append(f.mesh)
	if _faces: for i in _faces[0].mesh.get_blend_shape_count(): _names.append(_faces[0].mesh.get_blend_shape_name(i))
	for all in [_wants, _shown, _drawn]: all.resize(_names.size())
	_rng.seed = own
	_blink = _rng.randf_range(0.5, 4.0)


## One of MOODS. With `seconds` it passes, without it stays. `much` from 0 to 1 is how strong.
func mood(id: String, seconds := 0.0, much := 1.0) -> void:
	if not MOODS.has(id):
		push_warning("No such mood: " + id)
		return
	if seconds > 0.0:
		_brief = [id, much]
		_until = _now + seconds
	else:
		_rests = [id, much]
		_brief = ["", 1.0]


## What the face shows now, or is about to.
func feels() -> String: return _brief[0] if _brief[0] else _rests[0]


func _process(delta: float) -> void:
	_now += delta
	if _brief[0] and _now > _until: _brief = ["", 1.0]
	if not rig or not rig.is_visible_in_tree(): return
	var camera := get_viewport().get_camera_3d()
	var far := camera.global_position.distance_squared_to(rig.global_position + Vector3.UP * 1.6) if camera else INF
	if far > NEAR * NEAR:
		if _awake: _lids(0.0, Vector2.ZERO)
		_awake = false
		if far < SEEN * SEEN or (_can_bake() and not _baked): _express(delta, false)
		return
	_awake = true
	# Down in 0.07 s and up in 0.15 s, every few seconds and at times twice.
	var t := _now - _blink
	var lid := 0.0
	if t > 0.0:
		lid = smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.09, 0.24, t))
		if t > 0.26:
			_again = not _again and _rng.randf() < 0.15
			_blink = _now + (0.06 if _again else _rng.randf_range(1.8, 5.5))
	# Eyes jump and rest. A listener's go over a face: some centimetres at a metre and a half.
	if _now > _turn:
		_turn = _now + _rng.randf_range(0.4, 2.2)
		_aim = Vector2(_rng.randfn(0.0, 0.035), _rng.randfn(0.0, 0.018)).clampf(-0.12, 0.12)
	_gaze = _gaze.lerp(_aim, 1.0 - exp(-delta * 45.0))
	_express(delta, _talks())
	_lids(maxf(lid, _eased.x + lid * (1.0 - _eased.x)), _gaze + Vector2(0.0, _eased.y))


## Lids from 0 open to 1 shut, eyes in radians to the left and down, jaw from 0 to 1. For a picture: `life.set_process(false)` first.
func pose(lid: float, gaze: Vector2, jaw: float, id := "neutral") -> void:
	_thaw()
	var row: Dictionary = MOODS[id]
	for i in _names.size(): _shown[i] = row.get(_names[i], 0.0) + (jaw * 0.8 if _names[i] == "open" else 0.0)
	_draw()
	_lids(maxf(lid, row.get("lid", 0.0)), gaze + Vector2(0.0, row.get("down", 0.0)))


func _can_bake() -> bool: return Web.simple() and not _faces.is_empty()


func _bake() -> void:
	if _baked or not _can_bake(): return
	var weights := {}
	for i in _names.size():
		if absf(_drawn[i]) >= 0.004: weights[_names[i]] = _drawn[i]
	for k in _faces.size():
		var face := _faces[k]
		if not is_instance_valid(face): continue
		var over := face.get_surface_override_material(0)
		face.mesh = Passes.bake(_orig[k], weights)
		if over: face.set_surface_override_material(0, over)
	_baked = true


func _thaw() -> void:
	if not _baked: return
	for k in _faces.size():
		var face := _faces[k]
		if not is_instance_valid(face): continue
		var over := face.get_surface_override_material(0)
		face.mesh = _orig[k]
		if over: face.set_surface_override_material(0, over)
		for i in _names.size(): face.set_blend_shape_value(i, _drawn[i])
	_baked = false


# Whoever has a line speaks until its last word. Whoever has none, as long as their actor is talking.
func _talks() -> bool:
	var line = get_parent().get("says")
	if line: return not line.over()
	var actor := get_parent().get_parent()
	return actor != null and actor.get("talking") == true


func _express(delta: float, speaks: bool) -> void:
	if _names.is_empty(): return
	var line = get_parent().get("says") if speaks else null
	var now: Array = _brief if _brief[0] else _rests
	var row: Dictionary = MOODS[now[0]]
	# Nobody holds a face quite still. On WebGL 2, omit the micro-wobble so steady moods bake to 0 shape passes.
	var much: float = now[1] if Web.simple() else now[1] * (1.0 + 0.07 * sin(_now * 0.9 + _blink))
	if line: for i in line.mouth.size(): _mouth[Words.SHAPES[i]] = line.mouth[i]
	elif speaks: _speak()
	elif _speaks: _mouth = {}
	_speaks = speaks
	_stress = line.brow if line else move_toward(_stress, 0.0, delta * 1.6)
	# Lips that meet do so on a smiling face too, and a round mouth cannot be a wide one.
	var parts: float = 1.0 - _mouth.get("shut", 0.0) if speaks else 1.0
	var wide: float = 1.0 - 0.4 * _mouth.get("oh", 0.0) if speaks else 1.0
	for i in _names.size():
		var shape := _names[i]
		var want: float = row.get(shape, 0.0) * much
		if speaks:
			want *= GIVES_WAY.get(shape, 1.0)
			if shape in ["open", "teeth", "grin"]: want *= parts
			elif shape in ["smile_l", "smile_r"]: want *= wide
			want += _mouth.get(shape, 0.0)
		if _stress > 0.0 and shape in ["inner", "outer_l", "outer_r"]: want += _stress * 0.45
		_wants[i] = want
	# A mood comes over a face in a quarter of a second, pain at once, and lips are quicker than all of it.
	var soft := 1.0 if at_once else 1.0 - exp(-delta * (16.0 if _brief[0] else 6.5))
	at_once = false
	# A line has its own softness. Syllables of no language get theirs here.
	var quick := 1.0 - exp(-delta * (70.0 if line else 24.0))
	for i in _names.size(): _shown[i] = lerpf(_shown[i], _wants[i], quick if _names[i] in QUICK or line and _names[i] == "teeth" else soft)
	_eased = _eased.lerp(Vector2(row.get("lid", 0.0), row.get("down", 0.0)) * now[1], soft)
	if _can_bake():
		var settled := not speaks and _stress <= 0.001
		if settled:
			for i in _names.size():
				if absf(_shown[i] - _wants[i]) >= 0.004:
					settled = false
					break
		if settled:
			var changed := false
			var moved := false
			for i in _names.size():
				_shown[i] = _wants[i]
				var target := _shown[i] if _shown[i] >= 0.004 else 0.0
				if absf(target - _drawn[i]) >= 0.004 or (target == 0.0 and _drawn[i] != 0.0):
					_drawn[i] = target
					changed = true
					moved = moved or not _names[i] in ["ff", "shut", "oh", "lid", "lid_half", "wide"]
			if moved and skin: _crease()
			if not _baked or changed:
				_baked = false
				_bake()
			return
		_thaw()
	_draw()


# Vowels and what is between them take turns, about five syllables in a second, with a breath after some.
func _speak() -> void:
	if not _speaks:
		_next = _now
		_left = _rng.randi_range(4, 9)
		_vowel = false
	if _now < _next: return
	_mouth = {}
	if _left <= 0:
		_left = _rng.randi_range(4, 11)
		_next = _now + _rng.randf_range(0.14, 0.34)
		_vowel = false
		return
	_vowel = not _vowel
	var loud := _rng.randf_range(0.55, 1.15)
	var from: Array = VOWELS if _vowel else CONSONANTS
	for part: Array in from[_rng.randi() % from.size()]: _mouth[part[0]] = part[1] * loud
	_next = _now + (_rng.randf_range(0.09, 0.19) if _vowel else _rng.randf_range(0.05, 0.09))
	if _vowel:
		_left -= 1
		# Brows go up on the word that matters.
		if _rng.randf() < 0.10: _stress = _rng.randf_range(0.5, 1.0)


func _draw() -> void:
	var moved := false
	for i in _names.size():
		if absf(_shown[i] - _drawn[i]) < 0.004 and not (_shown[i] < 0.004 and _drawn[i] != 0.0): continue
		_drawn[i] = _shown[i] if _shown[i] >= 0.004 else 0.0
		for face in _faces: face.set_blend_shape_value(i, _drawn[i])
		moved = moved or not _names[i] in ["ff", "shut", "oh", "lid", "lid_half", "wide"]
	if moved and skin: _crease()


# Skin folds where the shapes push it together. The shapes themselves are too smooth for that, so the shader of the head draws it.
func _crease() -> void:
	var is_ := {}
	for i in _names.size(): is_[_names[i]] = _drawn[i]
	# A wide vowel pulls the cheeks back a little too.
	var both: float = maxf(maxf(is_.grin * 0.85, is_.sneer * 0.8), maxf(is_.eh, is_.teeth) * 0.35)
	skin.set_shader_parameter("brows", Vector4(is_.inner, is_.outer_l, is_.outer_r, is_.frown).clampf(0.0, 1.0))
	skin.set_shader_parameter("folds", Vector4(is_.squint + 0.25 * maxf(is_.smile_l, is_.smile_r), maxf(is_.smile_l * 0.9, both), maxf(is_.smile_r * 0.9, both), maxf(is_.sad, is_.press * 0.6)).clampf(0.0, 1.0))


func _lids(lid: float, gaze: Vector2) -> void:
	for i in 2:
		_around(LIDS[i], _middles[i], Basis(Vector3.RIGHT, clampf(lid + gaze.y * 0.9, -0.30, 1.0) * SHUT))
		_around(EYES[i], _middles[i], Basis.from_euler(Vector3(gaze.y, gaze.x, 0.0)))


# The bones of the library lie a little beside the eyes of a head that was reshaped, and a lid has to slide on its own eye.
func _around(bone: String, middle: Vector3, turn: Basis) -> void:
	var i: int = _bones[bone]
	var off := middle - rig.get_bone_global_rest(i).origin
	rig.set_bone_pose_position(i, rig.get_bone_rest(i).origin + off - turn * off)
	rig.set_bone_pose_rotation(i, turn.get_rotation_quaternion())
