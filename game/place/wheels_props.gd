extends RefCounted
## Local coordinates are measured from the vehicle's axles, +Z out the back.
static func mesh(parent: Node3D, shape: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.57
	shape.material = mat
	part.mesh = shape
	parent.add_child(part)
	part.position = at
	return part


static func box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, at, color)


static func disc(parent: Node3D, at: Vector3, radius: float, color: Color) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = 0.016
	shape.radial_segments = 32
	mesh(parent, shape, at, color).rotation.x = PI / 2


static func speakers() -> Node3D:
	var rig := Node3D.new()
	# The EC Van is an exterior shell with no cargo door joint. Dress the
	# opening and put the cabinets at the sill, cones facing out.
	box(rig, Vector3(0, 1.08, 1.945), Vector3(1.38, 1.14, 0.055), "10151a")
	box(rig, Vector3(0, 0.50, 1.984), Vector3(1.4, 0.06, 0.22), "383d42")
	for sign_x in [-1, 1]:
		box(rig, Vector3(0.675 * sign_x, 1.08, 1.968), Vector3(0.046, 1.16, 0.12), "494d51")
		box(rig, Vector3(0.679 * sign_x, 1.49, 2.235), Vector3(0.024, 0.92, 0.024), "53565c").rotation.x = 0.84
	var lid := Node3D.new()
	rig.add_child(lid)
	lid.position = Vector3(0, 1.68, 1.91)
	lid.rotation.x = -0.19
	box(lid, Vector3(0, 0, 0.55), Vector3(1.46, 0.066, 1.16), "edece6")
	box(lid, Vector3(0, -0.035, 0.55), Vector3(1.38, 0.035, 1.12), "2a2e32")
	box(lid, Vector3(0, -0.057, 0.3), Vector3(1.28, 0.021, 0.39), "1d343d")
	for x in [-0.33, 0.33]:
		var speaker := Node3D.new()
		rig.add_child(speaker)
		speaker.position = Vector3(x, 1.06, 1.8)
		box(speaker, Vector3.ZERO, Vector3(0.59, 0.98, 0.47), "272930")
		box(speaker, Vector3(0, 0, 0.236), Vector3(0.54, 0.92, 0.016), "12161a")
		for pair in [[0.248, "676876"], [0.225, "0c0d0f"], [0.194, "32353c"], [0.081, "17191d"]]:
			disc(speaker, Vector3(0, -0.104, 0.305 - pair[0] * 0.2), pair[0], pair[1])
		box(speaker, Vector3(0, 0.294, 0.26), Vector3(0.4, 0.139, 0.04), "424653")
		box(speaker, Vector3(0, 0.294, 0.282), Vector3(0.32, 0.086, 0.012), "0e0e10")
		box(speaker, Vector3(0, -0.412, 0.25), Vector3(0.097, 0.043, 0.022), "f59c37")
		box(speaker, Vector3(signf(x) * 0.266, 0, 0.254), Vector3(0.032, 1.01, 0.02), "e28531")
	return rig


# Cross-sections of the VF 9's rear shell, measured on the body mesh.
# Follow its curved glass and tuck the seal under the lip of the spoiler.
static func hatch() -> Node3D:
	var rear := Node3D.new()
	var lining := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	var bands := [[0.716, 2.673, 0.58], [0.78, 2.676, 0.66], [1.09, 2.638, 0.69],
		[1.23, 2.60, 0.655], [1.45, 2.52, 0.576], [1.57, 2.505, 0.52]]
	var shades := ["d0d3d2", "47484b", "101217", "24262a", "090a0c", "19191d", "101217", "404348"]
	var edges := [-1.0, -0.93, -0.84, -0.67, 0.0, 0.67, 0.84, 0.93, 1.0]
	for i in edges.size() - 1:
		lining.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
		for band in bands:
			for j in [i, i+1]:
				var u: float = edges[j]
				var x: float = u * band[2]
				lining.surface_set_color(Color(shades[i]))
				lining.surface_add_vertex(Vector3(x, band[0], band[1] - 0.16 * x * x + (0.03 if absf(u) > 0.83 else 0.0)))
		lining.surface_end()
	var surface := MeshInstance3D.new()
	surface.mesh = lining
	rear.add_child(surface)
	box(rear, Vector3(0, 0.743, 2.675), Vector3(1.18, 0.045, 0.155), "3e4145")
	box(rear, Vector3(0.15, 0.785, 2.694), Vector3(0.31, 0.03, 0.18), "dbc69c")
	for x in [-0.55, 0.55]:
		box(rear, Vector3(x, 1.47, 2.78), Vector3(0.026, 0.92, 0.026), "303136").rotation.x = 0.83
		box(rear, Vector3(x * 0.5, 1.30, 2.57), Vector3(0.23, 0.15, 0.045), "212328").rotation.x = -0.37
	var lid := Node3D.new()
	rear.add_child(lid)
	lid.position = Vector3(0, 1.59, 2.39)
	box(lid, Vector3(0, -0.46, 0.09), Vector3(1.31, 0.96, 0.075), "f6f5f1")
	box(lid, Vector3(0, -0.46, 0.045), Vector3(1.25, 0.90, 0.04), "282a2f")
	box(lid, Vector3(0, -0.275, 0.09), Vector3(1.18, 0.39, 0.142), "203136")
	box(lid, Vector3(0, -0.565, 0.13), Vector3(1.29, 0.055, 0.025), "ae1930")
	box(lid, Vector3(0, -0.845, 0.013), Vector3(0.24, 0.055, 0.03), "0f1013")
	rear.set_meta("lid", lid)
	return rear


static func throwable(kind: String) -> Node3D:
	var prop := Node3D.new()
	if kind == "stone":
		var pebble := SphereMesh.new()
		pebble.radius = 0.078
		pebble.height = 0.104
		mesh(prop, pebble, Vector3.ZERO, "75706b").scale.z = 0.76
	elif kind == "cone":
		box(prop, Vector3(0, -0.27, 0), Vector3(0.4, 0.05, 0.4), "2f302d")
		for i in 5:
			var band := CylinderMesh.new()
			band.bottom_radius = 0.155 - i * 0.024
			band.top_radius = band.bottom_radius - 0.024
			band.height = 0.11
			mesh(prop, band, Vector3(0, -0.19 + i * 0.11, 0), "f4520e" if i % 2 == 0 else "f4efe3")
	else:
		for part in [[0.045, 0.2, -0.035, "2a7550"], [0.022, 0.085, 0.102, "13593d"], [0.024, 0.018, 0.146, "da9638"]]:
			var glass := CylinderMesh.new()
			glass.top_radius = part[0]
			glass.bottom_radius = part[0]
			glass.height = part[1]
			mesh(prop, glass, Vector3(0, part[2], 0), part[3])
	return prop


static func marker() -> Node3D:
	var root := Node3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.48
	ring.outer_radius = 1.6
	var rim := mesh(root, ring, Vector3.UP * 0.1, "55ffdf")
	rim.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.mesh.material.albedo_color = Color(0.12, 2.3, 1.8)
	var column := CylinderMesh.new()
	column.top_radius = 1.54
	column.bottom_radius = 1.54
	column.height = 9
	column.cap_top = false
	column.cap_bottom = false
	var veil := mesh(root, column, Vector3.UP * 4.5, Color.WHITE)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add;
varying float height;
void vertex() { height = VERTEX.y / 9.0 + 0.5; }
void fragment() {
	ALBEDO = vec3(0.055, 2.6, 1.95);
	ALPHA = 0.51 * pow(max(0.0, 1.0 - height), 2.0);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	column.material = mat
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func dress_tu(rider) -> void:
	# Keep Player's rig and folds. Darken the blue jacket only, leaving
	# skin, collar, trousers and hands alone.
	var mat: StandardMaterial3D = rider._body.mesh.surface_get_material(0)
	var coat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : hint_normal;
void fragment() {
	vec3 rgb = texture(cloth, UV).rgb;
	float blue = smoothstep(0.04, 0.23, (rgb.b - rgb.r) / max(0.02, rgb.b));
	ALBEDO = mix(rgb, vec3(0.085, 0.09, 0.105) * rgb.g, blue);
	ROUGHNESS = 0.77;
	NORMAL_MAP = texture(weave, UV).rgb;
}"""
	coat.shader = shader
	coat.set_shader_parameter("cloth", mat.albedo_texture)
	coat.set_shader_parameter("weave", mat.normal_texture)
	rider._body.material_override = coat


static func fragments(paint: Color, index: int) -> Node3D:
	var bits := Node3D.new()
	for i in 9:
		var angle := i * 2.4 + index * 0.67
		var p := Vector3(0.3 * cos(angle) - 0.52, 0.024, sin(angle) * 0.35 - 0.74)
		var piece := box(bits, p, Vector3(0.045 + i * 0.012, 0.023, 0.069), paint if i % 3 else Color("202124"))
		piece.rotation = Vector3(0.32, angle, 0.12)
	return bits
