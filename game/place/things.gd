extends Node3D
## Things that a scene or a mission needs and no pack brings: a cupcake, a rubber stamp, a banner, a projector screen. Made here from a few solids, in metres.
## What is held has its grip at nought and +Y toward the thumb. What stands has its foot at nought and its front to +Z.
##
##   var cake := Things.make("cupcake")
##   var notice := Things.make("sheet", {"artifact": "probation_notice", "reader": sandbox.artifact})
##   var vf8 := Things.car("res://assets/cars/vinfast_vf8")

const Prop := preload("res://place/prop.gd")
const Car := preload("res://addons/anka_world/vehicles/car.gd")
const PINK := Color("ff7fb2")
## Half the breadth, the height and half the length of the helmet.
const SHELL := Vector3(0.120, 0.138, 0.143)

static var _paints := {}


static func make(id: String, more := {}) -> Node3D:
	if id in ["bat", "stick"]: return Prop.make(id)
	var out: Node3D = load("res://place/things.gd").new()
	out.name = id.to_pascal_case()
	if not out.has_method("_" + id):
		push_error("Nothing here is called " + id)
		out.free()
		return null
	var said := more.duplicate()
	for key in said:
		if said[key] is Array and said[key].size() >= 3 and key != "at": said[key] = Color(said[key][0], said[key][1], said[key][2])
	out.call("_" + id, said)
	return out


## A whole vehicle that only stands there, or is moved by a scene. The front is -Z.
static func car(folder: String, with := {}) -> Node3D:
	if not FileAccess.file_exists(folder + "/sheet.json"): return null
	var out := Car.new()
	out.open(folder, {"probe": false}.merged(with, true))
	return out


# --- solids

static func paint(color: Color, rough := 0.7, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f %.2f %.2f" % [color.to_html(), rough, metal, glow]
	if _paints.has(key): return _paints[key]
	var out := StandardMaterial3D.new()
	out.albedo_color = color
	out.roughness = rough
	out.metallic = metal
	if color.a < 1.0: out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		out.emission_enabled = true
		out.emission = color
		out.emission_energy_multiplier = glow
	_paints[key] = out
	return out


func solid(mesh: Mesh, look: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = look
	add_child(out)
	out.position = at
	out.rotation_degrees = turn
	return out


static func box(x: float, y: float, z: float) -> BoxMesh:
	var out := BoxMesh.new()
	out.size = Vector3(x, y, z)
	return out


static func round_(low: float, high: float, tall: float) -> CylinderMesh:
	var out := CylinderMesh.new()
	out.bottom_radius = low
	out.top_radius = high
	out.height = tall
	out.radial_segments = 24
	return out


static func ball(r: float, flat := 1.0) -> SphereMesh:
	var out := SphereMesh.new()
	out.radius = r
	out.height = 2.0 * r * flat
	out.radial_segments = 20
	out.rings = 10
	return out


static func ring(inner: float, outer: float) -> TorusMesh:
	var out := TorusMesh.new()
	out.inner_radius = inner
	out.outer_radius = outer
	return out


func words(text: String, size: float, color: Color, at: Vector3, turn := Vector3.ZERO, wide := 0.0) -> Label3D:
	var out := Label3D.new()
	out.text = text
	out.font_size = 96
	out.pixel_size = size / 96.0
	out.modulate = color
	out.outline_size = 0
	out.shaded = true
	out.double_sided = false
	if wide > 0.0:
		out.width = wide / out.pixel_size
		out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(out)
	out.position = at
	out.rotation_degrees = turn
	return out


func lamp(color: Color, energy: float, reach: float, at: Vector3) -> OmniLight3D:
	var out := OmniLight3D.new()
	out.light_color = color
	out.light_energy = energy
	out.omni_range = reach
	add_child(out)
	out.position = at
	return out


# --- in the hand

func _cupcake(_more: Dictionary) -> void:
	solid(round_(0.022, 0.032, 0.04), paint(Color("c98b52"), 0.9), Vector3(0, 0.02, 0))
	for i in 3: solid(ball(0.034 - 0.009 * i, 0.7), paint(Color("ffd1e3"), 0.55), Vector3(0, 0.045 + 0.015 * i, 0))
	solid(round_(0.003, 0.003, 0.05), paint(Color("5aa9ff"), 0.6), Vector3(0.004, 0.105, 0), Vector3(0, 0, -11))
	var flame := solid(ball(0.006, 1.8), paint(Color("ffc85a"), 1.0, 0.0, 6.0), Vector3(0.009, 0.138, 0))
	flame.name = "Flame"
	lamp(Color("ffb45a"), 0.35, 1.2, Vector3(0.01, 0.16, 0)).name = "Glow"


func _phone(more: Dictionary) -> void:
	solid(box(0.074, 0.152, 0.008), paint(Color("15171c"), 0.25, 0.4), Vector3(0, 0.05, 0))
	solid(box(0.068, 0.144, 0.001), paint(more.get("screen", Color("bcd8ff")), 0.2, 0.0, 1.6), Vector3(0, 0.05, -0.005))
	if more.get("bright", false): lamp(Color("a9ccff"), 0.7, 1.1, Vector3(0, 0.05, -0.12))


func _camera(_more: Dictionary) -> void:
	solid(box(0.135, 0.09, 0.055), paint(Color("1b1c20"), 0.7), Vector3(0, 0.03, 0))
	solid(box(0.05, 0.025, 0.045), paint(Color("1b1c20"), 0.7), Vector3(0, 0.085, 0))
	solid(round_(0.034, 0.036, 0.075), paint(Color("101114"), 0.35), Vector3(-0.01, 0.03, -0.062), Vector3(90, 0, 0))
	solid(round_(0.028, 0.028, 0.004), paint(Color("3a4c78"), 0.05, 0.6), Vector3(-0.01, 0.03, -0.1), Vector3(90, 0, 0))


func _polaroid(more: Dictionary) -> void:
	solid(box(0.088, 0.107, 0.001), paint(Color("fbfaf4"), 0.8))
	solid(box(0.078, 0.078, 0.0012), paint(more.get("picture", Color("f2b27a")), 0.6), Vector3(0, 0.008, 0.0004))


func _sunglasses(_more: Dictionary) -> void:
	for side in [-1, 1]:
		solid(box(0.055, 0.036, 0.004), paint(Color("0c0d10"), 0.08, 0.5), Vector3(side * 0.034, 0, 0))
		solid(box(0.004, 0.006, 0.13), paint(Color("c9a24a"), 0.3, 0.8), Vector3(side * 0.066, 0.01, 0.065))
	solid(box(0.016, 0.005, 0.004), paint(Color("c9a24a"), 0.3, 0.8), Vector3(0, 0.008, 0))


func _keys(_more: Dictionary) -> void:
	solid(ring(0.011, 0.014), paint(Color("c9ced6"), 0.3, 0.9), Vector3.ZERO, Vector3(90, 0, 0))
	solid(box(0.026, 0.05, 0.01), paint(Color("17181c"), 0.5), Vector3(0, -0.04, 0))
	solid(box(0.03, 0.03, 0.002), paint(Color("e5484d"), 0.5), Vector3(0.02, -0.035, 0.006), Vector3(0, 0, 14))


## The gull of the crew on a round sticker.
func _decal(_more: Dictionary) -> void:
	solid(round_(0.045, 0.045, 0.0012), paint(Color("e5484d"), 0.45), Vector3.ZERO, Vector3(90, 0, 0))
	solid(round_(0.039, 0.039, 0.0016), paint(Color("191b20"), 0.45), Vector3.ZERO, Vector3(90, 0, 0))
	for side in [-1.0, 1.0]: for z in [-0.0014, 0.0014]: solid(box(0.034, 0.007, 0.0006), paint(Color("f6f5f1"), 0.5), Vector3(side * 0.015, 0.003, z), Vector3(0, 0, -side * 24))


## Cardboard with an elastic, and the papers that look out of it.
func _folder(_more: Dictionary) -> void:
	solid(box(0.24, 0.32, 0.006), paint(Color("c98a3c"), 0.85))
	for i in 3: solid(box(0.215, 0.31, 0.0016), paint(Color("f4f1e8"), 0.9), Vector3(0.006 * i, 0.012 + 0.006 * i, 0.005 + 0.002 * i), Vector3(0, 0, 1.5 - i))
	solid(box(0.24, 0.30, 0.002), paint(Color("d79a4a"), 0.85), Vector3(0, -0.008, 0.012))
	solid(box(0.006, 0.322, 0.022), paint(Color("23252a"), 0.8), Vector3(-0.085, 0, 0.003))


func _jug(_more: Dictionary) -> void:
	# The plastic over the tea only: seen through it, tea looks like milk.
	solid(round_(0.055, 0.060, 0.07), paint(Color(0.9, 0.95, 1.0, 0.22), 0.05), Vector3(-0.085, 0.060, 0))
	solid(round_(0.054, 0.058, 0.12), paint(Color("8f4f16"), 0.12), Vector3(-0.085, -0.034, 0))
	solid(round_(0.054, 0.054, 0.012), paint(Color("e5484d"), 0.5), Vector3(-0.085, 0.10, 0))
	for y in [-0.055, 0.055]: solid(box(0.045, 0.014, 0.014), paint(Color("e5484d"), 0.5), Vector3(-0.022, y, 0))
	solid(box(0.014, 0.124, 0.014), paint(Color("e5484d"), 0.5))


## The tea on its way from the jug into the glass.
func _stream(_more: Dictionary) -> void: solid(round_(0.0035, 0.0045, 0.19), paint(Color("8f4f16"), 0.1), Vector3(0, 0.095, 0))


## A square pillar of a covered way, as at the gate of the school.
func _pillar(more: Dictionary) -> void:
	var tall: float = more.get("tall", 3.1)
	solid(box(0.44, tall, 0.44), paint(more.get("color", Color("dcd7cb")), 0.85), Vector3(0, tall * 0.5, 0))
	solid(box(0.50, 0.16, 0.50), paint(Color("8d8a82"), 0.9), Vector3(0, 0.08, 0))


## Wire mesh between posts, as round a court.
func _fence(more: Dictionary) -> void:
	var wide: float = more.get("wide", 3.0)
	var tall: float = more.get("tall", 2.4)
	var iron := paint(Color("3f6b57"), 0.5, 0.4)
	for i in 3: solid(round_(0.028, 0.028, tall + 0.06), iron, Vector3((i - 1) * wide * 0.5, tall * 0.5, 0))
	for y in [0.06, tall - 0.02]: solid(round_(0.018, 0.018, wide), iron, Vector3(0, y, 0), Vector3(0, 0, 90))
	var net := StandardMaterial3D.new()
	net.albedo_texture = _mesh_picture()
	net.albedo_color = Color("6f9a86")
	net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	net.alpha_scissor_threshold = 0.35
	net.cull_mode = BaseMaterial3D.CULL_DISABLED
	net.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	net.uv1_scale = Vector3(wide / 0.075, tall / 0.075, 1)
	net.metallic = 0.4
	net.roughness = 0.5
	var pane := QuadMesh.new()
	pane.size = Vector2(wide, tall)
	solid(pane, net, Vector3(0, tall * 0.5, 0))


static var _wire: ImageTexture


# One lozenge of wire.
static func _mesh_picture() -> ImageTexture:
	if _wire: return _wire
	var out := Image.create(48, 48, true, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var gap := minf(absf(fposmod(x + y + 24.0, 48.0) - 24.0), absf(fposmod(x - y + 24.0, 48.0) - 24.0)) * 0.707
			out.set_pixel(x, y, Color(1, 1, 1, clampf(3.4 - gap, 0.0, 1.0)))
	out.generate_mipmaps()
	_wire = ImageTexture.create_from_image(out)
	return _wire


func _tape(_more: Dictionary) -> void:
	solid(ring(0.018, 0.034), paint(Color("f4f1e8"), 0.95), Vector3.ZERO, Vector3(90, 0, 0))


func _stamp(_more: Dictionary) -> void:
	solid(round_(0.012, 0.018, 0.075), paint(Color("6b3a22"), 0.4), Vector3(0, 0.02, 0))
	solid(box(0.07, 0.018, 0.045), paint(Color("2c2d31"), 0.6), Vector3(0, -0.028, 0))
	solid(box(0.066, 0.004, 0.041), paint(Color("c8202a"), 0.8), Vector3(0, -0.039, 0))


func _walkie(_more: Dictionary) -> void:
	solid(box(0.055, 0.12, 0.032), paint(Color("1b1d20"), 0.6), Vector3(0, 0.03, 0))
	solid(round_(0.005, 0.004, 0.11), paint(Color("101113"), 0.7), Vector3(0.017, 0.14, 0))
	solid(ball(0.004), paint(Color("ff5148"), 0.4, 0.0, 3.0), Vector3(-0.015, 0.093, -0.012))


func _megaphone(_more: Dictionary) -> void:
	solid(round_(0.045, 0.045, 0.12), paint(Color("f2f2ee"), 0.5), Vector3(0, 0.07, 0.02), Vector3(90, 0, 0))
	solid(round_(0.115, 0.045, 0.17), paint(Color("e5484d"), 0.5), Vector3(0, 0.07, -0.12), Vector3(90, 0, 0))
	solid(box(0.03, 0.1, 0.03), paint(Color("23252a"), 0.7))


func _whistle(_more: Dictionary) -> void:
	solid(round_(0.011, 0.011, 0.02), paint(Color("ffcf3a"), 0.4), Vector3.ZERO, Vector3(0, 0, 90))
	solid(box(0.012, 0.01, 0.03), paint(Color("ffcf3a"), 0.4), Vector3(0, 0.006, 0.018))


static var _shrill: AudioStreamWAV


## Two breaths through a whistle with a pea in it.
static func shrill() -> AudioStreamWAV:
	if _shrill: return _shrill
	const RATE := 22050
	var data := PackedByteArray()
	data.resize(RATE * 2)
	var turned := 0.0
	for i in RATE:
		var t := float(i) / RATE
		var on := smoothstep(0.0, 0.015, t) * (1.0 - smoothstep(0.20, 0.25, t)) + smoothstep(0.30, 0.315, t) * (1.0 - smoothstep(0.80, 0.98, t))
		var pea := sin(t * TAU * 31.0)
		turned += TAU * (2860.0 + 130.0 * pea) / RATE
		data.encode_s16(i * 2, int(clampf((sin(turned) * 0.62 + sin(turned * 2.0) * 0.14 + randf_range(-0.07, 0.07)) * on * (0.78 + 0.22 * pea), -1.0, 1.0) * 20000.0))
	_shrill = AudioStreamWAV.new()
	_shrill.format = AudioStreamWAV.FORMAT_16_BITS
	_shrill.mix_rate = RATE
	_shrill.data = data
	return _shrill


func _glass(more: Dictionary) -> void:
	solid(round_(0.0325, 0.034, 0.03), paint(Color(0.9, 0.95, 1.0, 0.25), 0.05), Vector3(0, 0.08, 0))
	solid(round_(0.027, 0.0325, 0.085), paint(more.get("drink", Color("8f4f16")), 0.12), Vector3(0, 0.0225, 0))
	for i in 3: solid(box(0.016, 0.014, 0.016), paint(Color(1, 1, 1, 0.45), 0.05), Vector3(0.01 * (i - 1), 0.07, 0.006 * (i % 2)), Vector3(15 * i, 40 * i, 10))


func _cup(more: Dictionary) -> void:
	solid(round_(0.029, 0.041, 0.12), paint(more.get("drink", Color("b98458")), 0.35), Vector3(0, 0.04, 0))
	solid(round_(0.043, 0.043, 0.008), paint(Color("f6f5f1"), 0.4), Vector3(0, 0.103, 0))
	solid(round_(0.0035, 0.0035, 0.11), paint(Color("35d6bb"), 0.5), Vector3(0.012, 0.14, 0), Vector3(0, 0, -8))


func _tray(_more: Dictionary) -> void:
	solid(round_(0.17, 0.18, 0.012), paint(Color("7a5230"), 0.6))
	# Iced Americanos, all four.
	for i in 4:
		var cup := make("cup", {"drink": Color("3b2012")})
		add_child(cup)
		cup.position = Vector3(0.08 * cos(TAU * i / 4.0), 0.03, 0.08 * sin(TAU * i / 4.0))


static func delivery(reader) -> Node3D:
	var tray := make("tray")
	var badge := make("sheet", {"wide": 0.12, "artifact": "technopark_badge", "reader": reader})
	tray.add_child(badge)
	badge.position = Vector3(0, -0.024, 0.18)
	return tray


func _usb(_more: Dictionary) -> void:
	solid(box(0.02, 0.045, 0.009), paint(PINK, 0.4))
	solid(box(0.013, 0.014, 0.005), paint(Color("c9ced6"), 0.3, 0.9), Vector3(0, 0.028, 0))


func _bag(more: Dictionary) -> void:
	solid(box(0.32, 0.22, 0.17), paint(more.get("color", Color("f0752b")), 0.85), Vector3(0, -0.16, 0))
	for z in [-0.05, 0.05]: solid(ring(0.05, 0.06), paint(Color("23252a"), 0.8), Vector3(0, -0.045, z), Vector3(90, 0, 0))


func _guitar(_more: Dictionary) -> void:
	solid(round_(0.18, 0.18, 0.09), paint(Color("c77a34"), 0.3), Vector3(0, -0.32, 0), Vector3(90, 0, 0))
	solid(round_(0.135, 0.135, 0.09), paint(Color("c77a34"), 0.3), Vector3(0, -0.12, 0), Vector3(90, 0, 0))
	solid(round_(0.045, 0.045, 0.002), paint(Color("20140c"), 0.9), Vector3(0, -0.18, -0.046), Vector3(90, 0, 0))
	solid(box(0.05, 0.55, 0.025), paint(Color("4a2c18"), 0.5), Vector3(0, 0.26, -0.03))


func _micstand(_more: Dictionary) -> void:
	solid(round_(0.011, 0.011, 1.3), paint(Color("1b1c20"), 0.4, 0.5), Vector3(0, 0.1, 0))
	solid(round_(0.13, 0.13, 0.02), paint(Color("1b1c20"), 0.6), Vector3(0, -0.55, 0))
	solid(ball(0.03, 1.2), paint(Color("9aa0a8"), 0.4, 0.7), Vector3(0, 0.78, 0))


func _helmet(more: Dictionary) -> void:
	# A half shell as everybody rides with: open below, a dark rim, a short peak and the strap.
	var shell := SphereMesh.new()
	shell.radius = 1.0
	shell.height = 1.0
	shell.is_hemisphere = true
	var one := solid(shell, paint(more.get("color", Color("e0b93c")), 0.22))
	one.scale = SHELL
	var dark := paint(Color("17181b"), 0.7)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.94
	rim.outer_radius = 1.03
	solid(rim, dark).scale = Vector3(SHELL.x, 0.14, SHELL.z)
	if more.get("visor", false):
		# A smoked visor in place of the peak. It turns on two knobs over the ears: see lifts_visor() in astride.gd.
		var turns := Node3D.new()
		turns.name = "Visor"
		add_child(turns)
		turns.position = Vector3(0, 0.012, 0)
		var pane := MeshInstance3D.new()
		pane.mesh = _visor()
		pane.material_override = smoke()
		turns.add_child(pane)
		for x: float in [-1.0, 1.0]: solid(round_(0.014, 0.014, 0.012), dark, Vector3(x * (SHELL.x + 0.011), 0.012, 0), Vector3(0, 0, 90))
	# The peak is a rounded tongue, most of it inside the shell.
	else: solid(round_(0.09, 0.09, 0.006), dark, Vector3(0, 0.014, -0.108), Vector3(-10, 0, 0)).scale = Vector3(1.08, 1, 1.0)
	# The strap comes down before the ears and closes under the chin.
	for x: float in [-1.0, 1.0]:
		var from := Vector3(x * 0.108, 0.0, -0.01)
		for to: Vector3 in [Vector3(x * 0.074, -0.10, -0.035), Vector3(x * 0.045, -0.148, -0.06), Vector3(0, -0.160, -0.07)]:
			var piece := solid(box(0.003, 0.016, from.distance_to(to) + 0.003), dark)
			piece.transform = Transform3D(Basis.looking_at(to - from, Vector3.BACK), (from + to) * 0.5)
			from = to


static var _pane: ArrayMesh
static var _smoke: StandardMaterial3D


# From the brow to under the nose and round to the ears, a little fuller in the middle.
static func _visor() -> ArrayMesh:
	if _pane: return _pane
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ACROSS := 20
	const DOWN := 6
	for j in DOWN + 1:
		for i in ACROSS + 1:
			var a := lerpf(-1.5, 1.5, float(i) / ACROSS)
			var k := float(j) / DOWN
			var out := 1.075 + 0.05 * sin(k * PI) * cos(a)
			# Its lower corners are cut back to the knobs.
			var low := lerpf(-0.050, -0.122, pow(maxf(cos(a), 0.0), 0.45))
			made.add_vertex(Vector3(sin(a) * SHELL.x * out, lerpf(0.020, low, k), -cos(a) * SHELL.z * out))
	for j in DOWN:
		for i in ACROSS:
			var at := j * (ACROSS + 1) + i
			for k in [0, 1, ACROSS + 1, 1, ACROSS + 2, ACROSS + 1]: made.add_index(at + k)
	made.generate_normals()
	_pane = made.commit()
	return _pane


static func smoke() -> StandardMaterial3D:
	if _smoke: return _smoke
	_smoke = StandardMaterial3D.new()
	_smoke.albedo_color = Color(0.015, 0.018, 0.024, 0.86)
	_smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke.cull_mode = BaseMaterial3D.CULL_DISABLED
	_smoke.roughness = 0.08
	_smoke.metallic = 0.25
	return _smoke


func _stone(_more: Dictionary) -> void: solid(ball(0.045, 0.7), paint(Color("8c867b"), 0.95))


func _eraser(_more: Dictionary) -> void:
	solid(box(0.12, 0.03, 0.05), paint(Color("2f5fa8"), 0.8))
	solid(box(0.12, 0.018, 0.05), paint(Color("e9e6de"), 1.0), Vector3(0, -0.022, 0))


## A sheet of paper. With `artifact` and `reader` it is the very document that the player can open: story/artifacts.json, drawn by ui/artifact.gd.
func _sheet(more: Dictionary) -> void:
	var wide: float = more.get("wide", 0.21)
	if more.has("artifact") and more.get("reader") and DisplayServer.get_name() != "headless":
		var view := SubViewport.new()
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		var page: Control = more.reader._sheet(more.reader.entries[more.artifact])
		view.add_child(page)
		add_child(view)
		page.scale = Vector2.ONE * 1.6
		var look := StandardMaterial3D.new()
		look.albedo_texture = view.get_texture()
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		look.roughness = 0.9
		look.cull_mode = BaseMaterial3D.CULL_DISABLED
		look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var plane := QuadMesh.new()
		solid(plane, look)
		# How tall a page is shows once its lines are broken, which takes a frame or two.
		var fit := func():
			var size := page.size.max(Vector2(64, 64))
			view.size = Vector2i((size * page.scale).ceil())
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			plane.size = Vector2(wide, wide * size.y / size.x)
			set_meta("size", plane.size)
		page.resized.connect(fit)
		page.minimum_size_changed.connect(func(): page.reset_size())
		fit.call()
		return
	solid(box(wide, wide * 1.38, 0.001), paint(more.get("color", Color("fff3b8")), 0.9))


## The visitor's badge at the lanyard: a card in a clear sleeve whose upper edge hangs at nought, facing +Z. What the reader draws for it is kept as a
## picture with smaller sizes, or its lines would glitter on a chest some metres away.
func _badge(more: Dictionary) -> void:
	const WIDE := 0.098
	var tall := 0.062
	var sleeve := solid(box(WIDE + 0.006, tall + 0.012, 0.0016), paint(Color("dfe5ea"), 0.25), Vector3(0, -tall * 0.5 - 0.004, -0.0011))
	var page := make("sheet", more.merged({"wide": WIDE}, true))
	add_child(page)
	var fit := func() -> void:
		var size: Vector2 = page.get_meta("size", Vector2(WIDE, tall))
		page.position.y = -size.y * 0.5 - 0.006
		(sleeve.mesh as BoxMesh).size.y = size.y + 0.012
		sleeve.position.y = -size.y * 0.5 - 0.004
	fit.call()
	if page.get_child_count() == 0 or not page.get_child(0) is SubViewport: return
	page.position.z = 0.0002
	await ready
	for i in 4: await get_tree().process_frame
	if not is_instance_valid(page): return
	fit.call()
	var image: Image = page.get_child(0).get_texture().get_image()
	if not image: return
	image.generate_mipmaps()
	(page.get_child(1) as MeshInstance3D).material_override.albedo_texture = ImageTexture.create_from_image(image)
	page.get_child(0).queue_free()


# --- on the ground

func _cone(_more: Dictionary) -> void:
	solid(box(0.36, 0.03, 0.36), paint(Color("1d1d1f"), 0.9), Vector3(0, 0.015, 0))
	solid(round_(0.13, 0.028, 0.66), paint(Color("ff5a1f"), 0.6), Vector3(0, 0.36, 0))
	solid(round_(0.095, 0.078, 0.11), paint(Color("f7f7f2"), 0.5), Vector3(0, 0.38, 0))


func _crate(_more: Dictionary) -> void:
	solid(box(0.52, 0.36, 0.38), paint(Color("b98a56"), 0.95), Vector3(0, 0.18, 0))
	solid(box(0.525, 0.05, 0.08), paint(Color("e8d9b4"), 0.6), Vector3(0, 0.345, 0))


func _speaker(_more: Dictionary) -> void:
	solid(box(0.46, 0.78, 0.4), paint(Color("1c1d21"), 0.85), Vector3(0, 0.39, 0))
	solid(round_(0.17, 0.17, 0.02), paint(Color("0c0c0e"), 0.6), Vector3(0, 0.29, 0.2), Vector3(90, 0, 0))
	solid(round_(0.07, 0.07, 0.02), paint(Color("0c0c0e"), 0.5), Vector3(0, 0.6, 0.2), Vector3(90, 0, 0))
	solid(ball(0.06, 0.6), paint(Color("34363c"), 0.4), Vector3(0, 0.29, 0.2), Vector3(90, 0, 0))


## The front of a standee is a page of its own: `top`, `bottom` and the words `text`.
func _standee(more: Dictionary) -> void:
	solid(box(0.86, 0.05, 0.36), paint(Color("23252a"), 0.6), Vector3(0, 0.025, 0))
	solid(box(0.84, 1.95, 0.02), paint(more.get("top", Color("14213d")), 0.5), Vector3(0, 1.03, 0))
	solid(box(0.84, 0.5, 0.004), paint(more.get("bottom", Color("c9a24a")), 0.4), Vector3(0, 0.32, 0.012))
	if more.get("poster", false):
		var page := make("poster", {"wide": 0.62})
		add_child(page)
		page.position = Vector3(0, 1.35, 0.016)
	if more.get("text", ""): words(more.text, 0.1, more.get("ink", Color("ffe9a8")), Vector3(0, 1.25, 0.014), Vector3.ZERO, 0.76)


## The band's own poster, as Nam drew it: a guitar before the evening sun, and the class it is for. Printed on both sides, because nobody knows who will
## hold it up to whom. `half` -1 or 1 is what is left of it in one hand.
func _poster(more: Dictionary) -> void:
	var wide: float = more.get("wide", 0.30)
	var half: int = more.get("half", 0)
	# Lying flat under the lamps of a forecourt its orange burns out.
	var dim: float = more.get("dim", 1.0)
	var ink := func(of: String) -> StandardMaterial3D: return paint(Color(of) * Color(dim, dim, dim), 0.9)
	if half:
		solid(box(wide * 0.46, wide * 1.4, 0.001), ink.call("ff8a3d"), Vector3.ZERO, Vector3(0, 0, half * 7))
		for z in [-0.0012, 0.0012]:
			solid(box(wide * 0.40, wide * 0.42, 0.0006), ink.call("4b2a86"), Vector3(0, -wide * 0.42, z), Vector3(0, 0, half * 7))
			solid(ball(wide * 0.17, 0.02), ink.call("ffe08a"), Vector3(half * wide * 0.04, wide * 0.12, z), Vector3(90, 0, 0))
		return
	solid(box(wide, wide * 1.4, 0.001), ink.call("ff8a3d"))
	for side in [-1.0, 1.0]:
		var face := Node3D.new()
		add_child(face)
		face.rotation.y = 0.0 if side > 0.0 else PI
		var was := get_child_count()
		solid(box(wide * 0.94, wide * 0.44, 0.0004), ink.call("4b2a86"), Vector3(0, -wide * 0.45, 0.0008))
		solid(round_(wide * 0.33, wide * 0.33, 0.0004), ink.call("ffe08a"), Vector3(0, wide * 0.12, 0.0008), Vector3(90, 0, 0))
		for spot in [[-0.10, 0.15], [0.06, 0.11]]: solid(round_(wide * spot[1], wide * spot[1], 0.0004), ink.call("b5202e"), Vector3(wide * (spot[0] * 0.5), wide * spot[0], 0.0014), Vector3(90, 0, 0))
		solid(box(wide * 0.055, wide * 0.52, 0.0004), ink.call("3a1a12"), Vector3(wide * 0.10, wide * 0.32, 0.0018), Vector3(0, 0, -14))
		words("12A1", wide * 0.30, Color("fff6dc") * Color(dim, dim, dim), Vector3(0, -wide * 0.45, 0.0016))
		for made in get_children().slice(was):
			remove_child(made)
			face.add_child(made)


## `down` true: unhooked at one post, and the velvet lies on the planks.
func _rope(more: Dictionary) -> void:
	for x in [-0.8, 0.8]:
		solid(round_(0.15, 0.15, 0.02), paint(Color("c9a24a"), 0.25, 0.9), Vector3(x, 0.01, 0))
		solid(round_(0.022, 0.022, 0.95), paint(Color("c9a24a"), 0.25, 0.9), Vector3(x, 0.48, 0))
		solid(ball(0.036), paint(Color("c9a24a"), 0.25, 0.9), Vector3(x, 0.97, 0))
	if more.get("down", false):
		for i in 7: solid(box(0.03, 0.14, 0.03), paint(Color("8c1c2c"), 0.95), Vector3(-0.77, 0.84 - 0.13 * i, 0.0))
		for i in 8: solid(box(0.15, 0.03, 0.035), paint(Color("8c1c2c"), 0.95), Vector3(-0.68 + 0.13 * i, 0.016, 0.05 * sin(i * 1.1)), Vector3(0, -20.0 * cos(i * 1.1), 0))
		return
	for i in 12:
		var t := (i + 0.5) / 12.0
		var x := lerpf(-0.8, 0.8, t)
		solid(box(0.14, 0.03, 0.03), paint(Color("8c1c2c"), 0.95), Vector3(x, 0.9 - 0.22 * (1.0 - pow(2.0 * t - 1.0, 2)), 0), Vector3(0, 0, rad_to_deg(atan(0.66 * (2.0 * t - 1.0)))))


func _table(_more: Dictionary) -> void:
	solid(box(0.95, 0.04, 0.6), paint(Color("a8763f"), 0.6), Vector3(0, 0.72, 0))
	for x in [-0.43, 0.43]: for z in [-0.25, 0.25]: solid(box(0.04, 0.7, 0.04), paint(Color("3a3c42"), 0.5, 0.6), Vector3(x, 0.35, z))


## What Chu Hung would rather be doing: rice, two things with it, and the spoon already in the hand of fate.
func _lunch(_more: Dictionary) -> void:
	solid(box(0.24, 0.035, 0.17), paint(Color("e9ecef"), 0.45), Vector3(0, 0.018, 0))
	solid(box(0.10, 0.02, 0.145), paint(Color("fbfaf2"), 0.95), Vector3(-0.058, 0.040, 0))
	solid(box(0.10, 0.018, 0.066), paint(Color("5f9a3c"), 0.9), Vector3(0.056, 0.040, -0.038))
	solid(box(0.10, 0.018, 0.066), paint(Color("a5562a"), 0.7), Vector3(0.056, 0.040, 0.038))
	solid(box(0.016, 0.004, 0.16), paint(Color("c9ced6"), 0.3, 0.9), Vector3(0.155, 0.006, 0))


## A board with Chu Tam's old gloves, and room beside them. `photo` true hangs the class there.
func _trophies(more: Dictionary) -> void:
	solid(box(1.30, 0.92, 0.04), paint(Color("8a5a34"), 0.75), Vector3(0, 1.48, 0))
	for x in [-0.55, 0.55]: solid(box(0.06, 1.1, 0.05), paint(Color("5f3d22"), 0.8), Vector3(x, 0.52, -0.01))
	solid(box(1.34, 0.03, 0.16), paint(Color("5f3d22"), 0.7), Vector3(0, 1.04, 0.07))
	for i in 2:
		var x := -0.43 + 0.20 * i
		solid(round_(0.004, 0.004, 0.16), paint(Color("f1ead6"), 0.9), Vector3(x, 1.72, 0.05), Vector3(0, 0, 9 - 18 * i))
		solid(ball(0.088, 1.15), paint(Color("a5202a"), 0.35), Vector3(x, 1.52, 0.09))
		solid(ball(0.042, 1.3), paint(Color("a5202a"), 0.35), Vector3(x + 0.072 * (1 - 2 * i), 1.545, 0.12), Vector3(0, 0, 20 - 40 * i))
		solid(round_(0.052, 0.060, 0.09), paint(Color("ece4d0"), 0.7), Vector3(x, 1.635, 0.08))
	if more.get("photo", false):
		var frame := make("class_photo")
		add_child(frame)
		frame.position = Vector3(0.28, 1.50, 0.035)


## Everybody of 12A1 in two rows before the lagoon, small enough that each of them may be anybody.
func _class_photo(_more: Dictionary) -> void:
	solid(box(0.50, 0.38, 0.022), paint(Color("c9a24a"), 0.35, 0.6))
	solid(box(0.46, 0.34, 0.004), paint(Color("fbfaf4"), 0.8), Vector3(0, 0, 0.011))
	solid(box(0.42, 0.18, 0.002), paint(Color("9fd3ee"), 0.8), Vector3(0, 0.06, 0.0135))
	solid(box(0.42, 0.12, 0.002), paint(Color("e7cf9f"), 0.8), Vector3(0, -0.09, 0.0135))
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	for row in 2:
		for i in 9 - row:
			var at := Vector3(-0.172 + 0.043 * i + 0.021 * row, 0.035 - 0.065 * row, 0.0150 + 0.0012 * row)
			solid(box(0.034, 0.070, 0.0008), paint(Color("f4f4f0") if (i + row) % 3 else Color("21305c"), 0.9), at + Vector3(0, -0.035, 0))
			solid(round_(0.0125, 0.0125, 0.0008), paint(Color("d9a47c").darkened(dice.randf() * 0.25), 0.9), at + Vector3(0, 0.012, 0.0006), Vector3(90, 0, 0))
			solid(round_(0.0135, 0.0135, 0.0006), paint(Color("201714"), 0.9), at + Vector3(0, 0.017, 0.0002), Vector3(90, 0, 0))


func _stool(more: Dictionary) -> void:
	solid(round_(0.15, 0.135, 0.03), paint(more.get("color", Color("d8403a")), 0.45), Vector3(0, 0.43, 0))
	for k in 4: solid(round_(0.014, 0.018, 0.43), paint(more.get("color", Color("d8403a")), 0.45), Vector3(0.115 * cos(TAU * (k + 0.5) / 4), 0.215, 0.115 * sin(TAU * (k + 0.5) / 4)))


func _whiteboard(more: Dictionary) -> void:
	solid(box(2.2, 1.15, 0.03), paint(Color("f8f9fa"), 0.18), Vector3(0, 1.45, 0))
	for y in [0.86, 2.04]: solid(box(2.26, 0.05, 0.05), paint(Color("b8bdc4"), 0.35, 0.8), Vector3(0, y, 0))
	for x in [-1.0, 1.0]: solid(box(0.05, 1.5, 0.05), paint(Color("b8bdc4"), 0.35, 0.8), Vector3(x, 0.75, -0.02))
	for i in int(more.get("scrawls", 5)): solid(box(0.5 - 0.06 * i, 0.012, 0.004), paint(Color("2b5bd7"), 0.8), Vector3(-0.55 + 0.25 * i, 1.7 - 0.13 * i, 0.018), Vector3(0, 0, 3 * (i % 3) - 3)).name = "Scrawl%d" % i


func _desk(_more: Dictionary) -> void:
	solid(box(1.4, 0.05, 0.65), paint(Color("dfe3e6"), 0.5), Vector3(0, 0.74, 0))
	solid(box(1.36, 0.7, 0.04), paint(Color("3f6fb0"), 0.6), Vector3(0, 0.37, 0.28))
	for x in [-0.66, 0.66]: solid(box(0.04, 0.72, 0.6), paint(Color("c9ced6"), 0.4, 0.5), Vector3(x, 0.36, 0))


func _mat(_more: Dictionary) -> void:
	for i in 9: solid(box(0.98, 0.03, 0.98), paint(Color("2f5fa8") if i % 2 else Color("c8383a"), 0.95), Vector3(i % 3 - 1, 0.015, i / 3 - 1))


func _bag_hung(_more: Dictionary) -> void:
	solid(round_(0.17, 0.17, 1.05), paint(Color("7a2320"), 0.7), Vector3(0, 1.25, 0))
	solid(round_(0.01, 0.01, 0.7), paint(Color("9aa0a8"), 0.3, 0.9), Vector3(0, 2.1, 0))
	for y in [0.95, 1.5]: solid(round_(0.173, 0.173, 0.05), paint(Color("e9e2d2"), 0.8), Vector3(0, y, 0))


func _bulb(_more: Dictionary) -> void:
	solid(round_(0.006, 0.006, 0.7), paint(Color("17181b"), 0.8), Vector3(0, 0.4, 0))
	solid(ball(0.045, 1.2), paint(Color("ffd9a0"), 0.4, 0.0, 9.0))
	lamp(Color("ffc27a"), 2.6, 9.0, Vector3(0, -0.12, 0)).shadow_enabled = not preload("res://web.gd").simple()


## A string of warm lamps over `wide` metres.
func _lights(more: Dictionary) -> void:
	var wide: float = more.get("wide", 12.0)
	var n := int(wide / 0.7)
	for i in n + 1:
		var t := i / float(n)
		var at := Vector3((t - 0.5) * wide, 3.4 - 1.1 * (1.0 - pow(2.0 * t - 1.0, 2)), 0)
		solid(ball(0.035), paint([Color("ffd28a"), Color("ff9f6e"), Color("fff0c9")][i % 3], 0.5, 0.0, 5.0), at)
	for x in [-0.32, 0.0, 0.32]: lamp(Color("ffc684"), 1.5, 8.0, Vector3(x * wide, 2.7, 0))
	for x in [-0.5, 0.5]: solid(round_(0.03, 0.03, 3.5), paint(Color("5a4632"), 0.9), Vector3(x * wide, 1.75, 0))


## The ten-metre screen of the party. `reader` and `artifact` put a document on it.
func _screen(more: Dictionary) -> void:
	solid(box(10.2, 5.9, 0.2), paint(Color("101114"), 0.8), Vector3(0, 4.05, -0.12))
	var face := solid(box(9.9, 5.6, 0.02), paint(more.get("color", Color("20356e")), 0.6, 0.0, 1.1), Vector3(0, 4.05, 0))
	face.name = "Face"
	for x in [-4.9, 4.9]: solid(box(0.3, 1.2, 0.3), paint(Color("23252a"), 0.6), Vector3(x, 0.6, -0.12))
	if more.has("artifact"):
		var page := make("sheet", {"artifact": more.artifact, "reader": more.get("reader"), "wide": 8.8})
		page.name = "Page"
		add_child(page)
		page.position = Vector3(0, 4.05, 0.05)
		for part in page.find_children("*", "MeshInstance3D", true, false):
			if part.material_override is StandardMaterial3D:
				var lit: StandardMaterial3D = part.material_override.duplicate()
				lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				part.material_override = lit
	if more.get("barge", false):
		solid(box(13.0, 0.5, 4.5), paint(Color("2a2320"), 0.85), Vector3(0, -0.12, 0.2))
		for x in [-5.7, 5.7]:
			solid(box(1.0, 2.6, 0.9), paint(Color("17181b"), 0.8), Vector3(x, 1.42, 0.6))
			for y in [0.75, 1.55, 2.3]: solid(round_(0.3, 0.3, 0.02), paint(Color("0b0b0d"), 0.6), Vector3(x, y, 1.06), Vector3(90, 0, 0))
	lamp(Color("9db8ff"), 3.0, 14.0, Vector3(0, 3.5, 3.5))


func _stand(_more: Dictionary) -> void:
	# The bus stop: a post, a sign and a bench.
	solid(round_(0.04, 0.04, 2.7), paint(Color("c9ced6"), 0.35, 0.7), Vector3(-1.3, 1.35, 0))
	solid(box(0.62, 0.5, 0.04), paint(Color("128a4a"), 0.4), Vector3(-1.3, 2.4, 0))
	solid(box(1.7, 0.05, 0.42), paint(Color("a8763f"), 0.7), Vector3(0.3, 0.45, 0))
	for x in [-0.4, 1.0]: solid(box(0.06, 0.45, 0.36), paint(Color("3a3c42"), 0.5, 0.6), Vector3(x, 0.22, 0))


## A corner of the kitchen in S1.02: the wall, the fridge, the note from Mom and two notes of half a million under a magnet.
func _kitchen(more: Dictionary) -> void:
	solid(box(6.0, 3.0, 0.08), paint(Color("efe6d6"), 0.95), Vector3(0, 1.5, -0.95))
	solid(box(0.08, 3.0, 5.0), paint(Color("e6dbc8"), 0.95), Vector3(-2.2, 1.5, 0.8))
	solid(box(6.0, 0.02, 5.0), paint(Color("b98f62"), 0.5), Vector3(0, 0.01, 0.8))
	solid(box(0.72, 1.85, 0.62), paint(Color("dfe4e8"), 0.25, 0.35), Vector3(0.72, 0.925, -0.58))
	solid(box(0.7, 0.008, 0.01), paint(Color("7d838a"), 0.6), Vector3(0.72, 1.12, -0.265))
	solid(box(0.02, 0.4, 0.03), paint(Color("9aa0a8"), 0.3, 0.8), Vector3(0.44, 1.4, -0.25))
	for i in 2: solid(box(0.152, 0.066, 0.001), paint(Color("5f9ea8"), 0.8), Vector3(0.66 + 0.05 * i, 1.36 - 0.035 * i, -0.262 + 0.002 * i), Vector3(0, 0, 4 - 9 * i))
	for i in 2: words("500000", 0.016, Color("e8f4f2"), Vector3(0.685 + 0.05 * i, 1.375 - 0.035 * i, -0.2612 + 0.002 * i), Vector3(0, 0, 4 - 9 * i))
	# What Mom wrote is what Phong reads aloud, in whichever language is on.
	solid(box(0.13, 0.12, 0.001), paint(Color("ffe66b"), 0.9), Vector3(0.67, 1.47, -0.261), Vector3(0, 0, -5))
	words(more.get("note", ""), 0.0135, Color("33405e"), Vector3(0.67, 1.463, -0.2595), Vector3(0, 0, -5), 0.115)
	solid(ball(0.012, 0.6), paint(Color("e5484d"), 0.4), Vector3(0.67, 1.52, -0.258))
	solid(box(1.9, 0.05, 0.55), paint(Color("a8763f"), 0.5), Vector3(-0.95, 0.9, -0.62))
	solid(box(1.86, 0.86, 0.5), paint(Color("f6f3ec"), 0.6), Vector3(-0.95, 0.44, -0.64))
	solid(box(0.9, 0.65, 0.02), paint(Color("ffe3b0"), 0.6, 0.0, 1.5), Vector3(-1.05, 1.72, -0.9))
	for x in [-0.45, 0.0, 0.45]: solid(box(0.03, 0.69, 0.04), paint(Color("f6f3ec"), 0.6), Vector3(-1.05 + x, 1.72, -0.88))
	lamp(Color("ffd9a6"), 1.3, 5.0, Vector3(-0.5, 2.3, 1.0))


## Four cones and a crate of foam on a beam under the school's canopy, held by one fishing line.
func _trap(_more: Dictionary) -> void:
	solid(box(3.4, 0.12, 0.16), paint(Color("e9e6de"), 0.6), Vector3(0, 2.95, 0))
	for x in [-1.6, 1.6]: solid(round_(0.06, 0.06, 2.95), paint(Color("e9e6de"), 0.6), Vector3(x, 1.47, 0))
	solid(box(0.7, 0.02, 0.44), paint(Color("b98a56"), 0.9), Vector3(0, 2.62, 0))
	for i in 4:
		var one := make("cone")
		add_child(one)
		one.scale = Vector3.ONE * 0.36
		one.position = Vector3(-0.24 + 0.16 * i, 2.63, 0.02)
	for x in [-0.34, 0.34]: solid(round_(0.0022, 0.0022, 0.3), paint(Color("e8f4ff"), 0.1), Vector3(x, 2.77, 0.1))


## The guards' open electric cart, a little too wide for the lane at the Old Village. The front is -Z, as with every vehicle.
func _buggy(_more: Dictionary) -> void:
	var white := paint(Color("f3f5f4"), 0.35)
	var blue := paint(Color("2f6fb0"), 0.4)
	var dark := paint(Color("1b1d21"), 0.8)
	solid(box(1.36, 0.16, 3.1), dark, Vector3(0, 0.36, 0))
	solid(box(1.38, 0.42, 0.62), white, Vector3(0, 0.62, -1.3), Vector3(-9, 0, 0))
	solid(box(1.4, 0.1, 0.5), blue, Vector3(0, 0.66, -1.36), Vector3(-9, 0, 0))
	solid(box(1.3, 0.44, 0.7), white, Vector3(0, 0.6, 1.15))
	for z in [-0.25, 0.72]:
		solid(box(1.2, 0.14, 0.5), dark, Vector3(0, 0.78, z))
		solid(box(1.2, 0.5, 0.1), dark, Vector3(0, 1.06, z + 0.26), Vector3(10, 0, 0))
	for x in [-0.64, 0.64]: for z in [-0.92, 1.3]: solid(round_(0.022, 0.022, 1.25), white, Vector3(x, 1.42, z), Vector3(-6 if z < 0 else 4, 0, 0))
	solid(box(1.42, 0.06, 2.6), white, Vector3(0, 2.06, 0.18))
	solid(box(1.44, 0.075, 0.12), blue, Vector3(0, 2.055, -1.08))
	solid(box(1.2, 0.55, 0.01), paint(Color(0.75, 0.88, 0.95, 0.22), 0.03), Vector3(0, 1.5, -0.98), Vector3(-6, 0, 0))
	solid(ring(0.15, 0.175), dark, Vector3(-0.32, 1.12, -0.62), Vector3(62, 0, 0))
	for x in [-0.62, 0.62]: for z in [-1.02, 1.02]:
		solid(round_(0.27, 0.27, 0.17), dark, Vector3(x, 0.27, z), Vector3(0, 0, 90))
		solid(round_(0.14, 0.14, 0.18), paint(Color("c9ced6"), 0.3, 0.8), Vector3(x, 0.27, z), Vector3(0, 0, 90))
	for x in [-0.46, 0.46]:
		solid(ball(0.08), paint(Color("fff6dc"), 0.2, 0.0, 3.0), Vector3(x, 0.68, -1.6))
		solid(box(0.12, 0.07, 0.02), paint(Color("e5282d"), 0.4, 0.0, 1.0), Vector3(x, 0.68, 1.51))
	solid(round_(0.09, 0.075, 0.1), paint(Color("ffb31a"), 0.3, 0.0, 4.0), Vector3(0, 2.14, 0)).name = "Beacon"


func _radio(_more: Dictionary) -> void:
	solid(box(0.34, 0.2, 0.24), paint(Color("23252a"), 0.6), Vector3(0, 0.1, 0))
	solid(box(0.12, 0.05, 0.005), paint(Color("7dffa0"), 0.4, 0.0, 2.5), Vector3(-0.07, 0.13, 0.122))
	solid(round_(0.006, 0.004, 0.5), paint(Color("101113"), 0.6), Vector3(0.13, 0.45, 0))


func _firecrackers(_more: Dictionary) -> void:
	for i in 14: solid(round_(0.014, 0.014, 0.075), paint(Color("d02028"), 0.6), Vector3(0.022 * (1 if i % 2 else -1), 0.03 + 0.02 * i, 0), Vector3(0, 0, 55 if i % 2 else -55))


## Foam on whatever is `long` and `wide`: many soft lumps from `tall` down.
func _foam(more: Dictionary) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 18
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var blob := SphereMesh.new()
	blob.radius = 0.08
	blob.height = 0.125
	blob.radial_segments = 10
	blob.rings = 5
	blob.material = paint(PINK.lightened(0.25), 1.0)
	many.multimesh.mesh = blob
	var long: float = more.get("long", 2.6)
	var wide: float = more.get("wide", 1.7)
	var rows := []
	var tall: float = more.get("tall", 1.0)
	var down: float = more.get("down", 0.6)
	# It lies on the bonnet, the screen and the roof as they go up, and hangs over the sides in tongues. The front is -Z.
	for i in 2200:
		var x := (dice.randf() - 0.5) * wide
		var z := (dice.randf() - 0.5) * long
		var y := lerpf(tall * 0.42, tall, smoothstep(-0.28, 0.02, z / long)) + 0.10 * sin(x * 5.0 + 1.0) * sin(z * 4.0)
		rows.append(Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(0.5, 1.5)), Vector3(x, y - dice.randf() * 0.09, z)))
		if i % 3: continue
		var hangs := (0.25 + 0.55 * absf(sin(z * 3.1) * sin(z * 7.3 + 0.7))) * dice.randf()
		rows.append(Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(0.4, 1.0)), Vector3(signf(x) * (wide * 0.5 + 0.02 + hangs * 0.12), y - hangs, z)))
	# And what ran off lies round the car on the ground.
	for i in 420:
		var round_to := dice.randf() * TAU
		var far := dice.randf_range(0.85, 1.25)
		rows.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.45, 1.0) * dice.randf_range(0.4, 1.3)), Vector3(cos(round_to) * wide * 0.72 * far, 0.02 - down, sin(round_to) * long * 0.68 * far)))
	many.multimesh.instance_count = rows.size()
	for i in rows.size(): many.multimesh.set_instance_transform(i, rows[i])
	add_child(many)


# --- for a moment

static func burst(color: Color, count: int, speed: float, seconds: float, size: float, falls := 9.8, mesh: Mesh = null) -> CPUParticles3D:
	var out := CPUParticles3D.new()
	out.amount = count
	out.one_shot = true
	out.explosiveness = 0.92
	out.lifetime = seconds
	out.direction = Vector3.UP
	out.spread = 180.0
	out.initial_velocity_min = speed * 0.55
	out.initial_velocity_max = speed
	out.gravity = Vector3.DOWN * falls
	out.damping_min = speed * 0.25
	out.damping_max = speed * 0.5
	out.scale_amount_min = 0.5
	out.scale_amount_max = 1.2
	var grain := SphereMesh.new()
	grain.radius = size
	grain.height = size * 2.0
	grain.radial_segments = 6
	grain.rings = 3
	grain.material = paint(color, 0.8, 0.0, 4.0 if falls < 5.0 else 0.0)
	out.mesh = mesh if mesh else grain
	_soon(out)
	return out


# Whatever flies off at once must first be where it belongs: it is put into the picture, then moved there, and only then let go.
static func _soon(out: CPUParticles3D) -> void:
	out.emitting = false
	out.tree_entered.connect(func(): out.set_deferred("emitting", true), CONNECT_ONE_SHOT)


## A shell that opens in the sky: streaks along their own way that slow down, sink and go out.
static func shell(color: Color, count: int, speed: float, seconds: float) -> CPUParticles3D:
	var streak := BoxMesh.new()
	streak.size = Vector3(0.09, 1.5, 0.09)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.albedo_color = Color(color.r * 5.0, color.g * 5.0, color.b * 5.0)
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.disable_fog = true
	streak.material = glow
	var out := burst(color, count, speed, seconds, 0.1, 2.6, streak)
	out.explosiveness = 0.985
	out.initial_velocity_min = speed * 0.82
	out.damping_min = speed * 0.42
	out.damping_max = speed * 0.5
	out.particle_flag_align_y = true
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.08, 0.55, 1.0])
	fade.colors = PackedColorArray([Color(1.6, 1.6, 1.6, 1), Color(1, 1, 1, 1), Color(0.8, 0.75, 0.7, 0.85), Color(0.5, 0.3, 0.2, 0.0)])
	out.color_ramp = fade
	var thin := Curve.new()
	thin.add_point(Vector2(0, 1))
	thin.add_point(Vector2(0.6, 0.7))
	thin.add_point(Vector2(1, 0.12))
	out.scale_amount_curve = thin
	return out


## Fireworks over the lagoon, `t` seconds after the first one. Call it every frame with the same node.
static func fireworks(on: Node3D, t: float, before: float) -> void:
	const TINTS := ["ffd166", "ff6b8b", "7ad7ff", "9bff9b", "ffffff", "c79bff"]
	for i in 40:
		var at := 0.35 + i * 0.52 + 0.17 * sin(i * 7.1)
		if at <= before or at > t: continue
		var one := shell(Color(TINTS[i % TINTS.size()]), 190, 21.0 + 6.0 * sin(i * 3.3), 2.6)
		on.add_child(one)
		one.position = Vector3(44.0 * sin(i * 2.4), 29.0 + 9.0 * cos(i * 1.7), -96.0 + 14.0 * sin(i * 0.9))
		var flash := OmniLight3D.new()
		flash.light_color = Color(TINTS[i % TINTS.size()])
		flash.light_energy = 9.0
		flash.omni_range = 150.0
		one.add_child(flash)
		var fade := on.create_tween()
		fade.tween_property(flash, "light_energy", 0.0, 0.7)
		fade.tween_interval(2.0)
		fade.tween_callback(one.queue_free)
