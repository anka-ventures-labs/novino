extends Node3D
## Weak night light that reaches only marked faces and never walls or streets.
## Off until a game switches `enabled = true` and marks its cast with `mark()`.
##
##   var face_light := FaceLight.new()
##   add_child(face_light)
##   face_light.enabled = true
##   face_light.mark(speaker)
##   face_light.update(view.transform, speaker.eyes(), darkness, dt)
##
## Uses a render layer past Godot's 20 camera layers (default `1 << 21`, matching
## `Surroundings.PAINT` at `1 << 20`) so cameras see the cast normally while only
## marked meshes receive this light.

const DEFAULT_LAYER := 1 << 21

## Off by default until a game asks for it.
var enabled := false
## Light cull mask shared with marked face/person meshes.
var layer := DEFAULT_LAYER:
	set(value):
		layer = value
		if lamp: lamp.light_cull_mask = layer
## Maximum light energy in full darkness.
var max_energy := 0.48
## Metres that the light can reach from its placement beside the lens.
var throw_range := 3.2:
	set(value):
		throw_range = maxf(0.5, value)
		if lamp: lamp.omni_range = throw_range
## Darkness threshold where the light begins and reaches full strength.
var dark_start := 0.1
var dark_full := 0.7
## Fade speed in 1/s so the light eases on and off without popping.
var fade_rate := 4.0
## Placement offsets from the face toward camera back, right, and up (metres).
var offset_back := 1.15
var offset_side := 0.48
var offset_up := 0.28

var lamp := OmniLight3D.new()
var _energy := 0.0


func _init(light_layer := DEFAULT_LAYER) -> void:
	layer = light_layer
	lamp.light_cull_mask = layer
	lamp.light_color = Color(1.0, 0.85, 0.72)
	lamp.omni_range = throw_range
	lamp.omni_attenuation = 1.15
	lamp.light_specular = 0.12
	lamp.light_indirect_energy = 0.0
	lamp.light_volumetric_fog_energy = 0.0
	lamp.shadow_enabled = false
	lamp.top_level = true
	lamp.light_energy = 0.0
	lamp.visible = false
	add_child(lamp)


## Adds or removes this light's layer on `node` and any `GeometryInstance3D` descendants.
func mark(node: Node, on := true) -> void:
	if node == null: return
	if node is GeometryInstance3D:
		if on: node.layers |= layer
		else: node.layers &= ~layer
	for child in node.get_children():
		mark(child, on)


## Updates light placement and energy for `face` (world eye/face point) given
## `camera_xform`, `darkness` in [0, 1], frame step `dt`, and `active` (set false
## while a staged scene supplies its own portrait rig).
func update(camera_xform: Transform3D, face: Vector3, darkness: float, dt: float, active := true) -> void:
	var want := 0.0
	if enabled and active and face.is_finite() and darkness > dark_start * 0.5:
		want = max_energy * smoothstep(dark_start, maxf(dark_start + 0.01, dark_full), clampf(darkness, 0.0, 1.0))
	if dt > 0.0:
		_energy = lerpf(_energy, want, 1.0 - exp(-fade_rate * dt))
		if absf(_energy - want) < 0.0005: _energy = want
	elif not enabled or not active:
		_energy = 0.0
	if _energy <= 0.001:
		_energy = 0.0
		lamp.light_energy = 0.0
		if lamp.visible: lamp.visible = false
		return
	var back := camera_xform.basis.z
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 0.0025 else Vector3.BACK
	var right := back.cross(Vector3.UP)
	var pos := face + back * offset_back + right * offset_side + Vector3.UP * offset_up
	if is_inside_tree(): lamp.global_position = pos
	else: lamp.position = pos
	lamp.light_energy = _energy
	if not lamp.visible: lamp.visible = true


## Immediately switches the light off without waiting to fade.
func reset() -> void:
	_energy = 0.0
	lamp.light_energy = 0.0
	lamp.visible = false
