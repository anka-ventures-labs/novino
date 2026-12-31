extends "life.gd"
## The faces of studio.gd. All is as in life.gd, except that their lids are shapes of the face and no bones: `lid_half` and `lid` shut them along the ball
## of the eye, and `wide` opens them farther.

var _lid := [-1, -1, -1]


func setup(skeleton: Skeleton3D, eyes: Array, lifted: Vector3, faces: Array, own: int, _paint: ShaderMaterial = null) -> void:
	super(skeleton, eyes, lifted, faces, own)	# without the paint: the creases of skin.gdshader are drawn for the sheet of the public heads
	for i in 3: _lid[i] = _names.find(["lid_half", "lid", "wide"][i])


func _lids(lid: float, gaze: Vector2) -> void:
	for i in 2: _around(EYES[i], _middles[i], Basis.from_euler(Vector3(gaze.y, gaze.x, 0.0)))
	# An eye that looks down takes the upper lid with it.
	var shut := clampf(lid + gaze.y * 0.9, -0.30, 1.0)
	var shares := [1.0 - absf(shut * 2.0 - 1.0) if shut > 0.0 else 0.0, maxf(shut * 2.0 - 1.0, 0.0), maxf(-shut / 0.30, 0.0)]
	for i in 3:
		if _lid[i] < 0: continue
		for face in _faces: face.set_blend_shape_value(_lid[i], shares[i])
