extends "res://addons/anka_world/lighting/light_rig.gd"
## Atum World's light rig as a camera sees it: white balance, exposure by the height of the sun, moonlight with shadows, the glow of the city and a last
## development of the picture. Numbers: data/look.json. Nothing in the engine is changed, this only adds to update_light() and update_sky().

const DATA := "res://data/look.json"
const FINE := 256
## The moon as a light. ground.gd gives it shadows on the full level. They cost what those of the sun cost, and both never shine together.
var moon := DirectionalLight3D.new()
var look := {}
var now := {}
var balance := Vector3.ONE
## How far the camera opens where no lamp stands near, 1 for a lit street. furniture.gd counts the lamps.
var opens := 1.0
## Set by place/lens.gd while a scene is filmed: a camera on a face opens further than one on a street. 1 at any other time.
var lens := 1.0
## Where AgX reaches white under a closed sky by day, 0 for as at any hour. Nothing is brighter than the sky then.
var closed_white := 0.0
var _curve := Image.create(FINE, 1, false, Image.FORMAT_RGBAH)
var _film: ImageTexture
var _developed := {}


func setup(overrides: Dictionary = {}, sky_shader: Shader = null) -> void:
	look = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var more: Dictionary = look.rig
	super.setup(overrides.merged({"night_meter": more.twilight_meter, "adaptation": more.adaptation, "gain_range": Vector2(0.85, 9000.0)}, true), sky_shader if sky_shader else preload("sky.gdshader"))
	moon.light_color = Color(more.moon_tone[0], more.moon_tone[1], more.moon_tone[2])
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	# Water draws its own path of the moon, and on polished metal a real one would be a ball of light.
	moon.light_specular = 0.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 90.0
	moon.shadow_blur = 1.5
	moon.visible = false
	add_child(moon)
	moon.look_at_from_position(Vector3.ZERO, -(profile.moon_direction as Vector3))
	environment.adjustment_enabled = true
	# The air of a street is in the shade of its houses and short: what lies in it throws no light at the eye. Haze begins behind it, and houses a few streets on stand in it.
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = look.air.begin
	environment.fog_depth_end = look.air.end
	environment.fog_depth_curve = look.air.curve
	_film = ImageTexture.create_from_image(_curve)
	environment.adjustment_color_correction = _film


## A row between two rows of `by_sun`.
func _between(high: float) -> Dictionary:
	var rows: Array = look.by_sun
	for i in rows.size() - 1:
		if high > rows[i + 1].sun and i < rows.size() - 2: continue
		var share := clampf(inverse_lerp(rows[i].sun, rows[i + 1].sun, high), 0.0, 1.0)
		var out := {}
		for key: String in rows[i]:
			var a = rows[i][key]
			var b = rows[i + 1][key]
			out[key] = Vector3(lerpf(a[0], b[0], share), lerpf(a[1], b[1], share), lerpf(a[2], b[2], share)) if a is Array else lerpf(a, b, share)
		return out
	return {}


func update_light() -> void:
	now = _between(rad_to_deg(asin(clampf(sun_direction.y, -1.0, 1.0))))
	var stop: float = now.exposure * lerpf(opens, 1.0, day) * lens
	profile.exposure = Vector2(stop, stop)
	profile.cloud_amount = now.cloud
	profile.distance = now.haze
	super.update_light()
	# The colour of all light that falls on a level grey card, and how much of it the camera takes out.
	var card := direct * (float(profile.sun_gain) * gain * (1.0 - cover) * (1.0 - cover) * maxf(sun_direction.y, 0.12)) + sky_light()
	var grey := Atmosphere.luminance(card)
	balance = now.tint
	for i in 3: balance[i] *= pow(grey / maxf(card[i], 1e-6), float(now.trust))
	balance /= maxf(Atmosphere.luminance(balance), 1e-3)
	var c := sun.light_color.srgb_to_linear()
	var sunny := Vector3(c.r, c.g, c.b) * balance
	var most := maxf(sunny.x, maxf(sunny.y, sunny.z))
	sun.light_color = Color(sunny.x / most, sunny.y / most, sunny.z / most).linear_to_srgb()
	sun.light_energy = sun_energy * most
	var air := environment.fog_light_color.srgb_to_linear()
	environment.fog_light_color = Color(air.r * balance.x, air.g * balance.y, air.b * balance.z).linear_to_srgb()
	# All of the sky's own light, and besides it what the street throws back.
	var back: Vector3 = (now.fill as Vector3) * Atmosphere.luminance(card) * 2.0 + now.night_fill
	var most_back := maxf(maxf(back.x, maxf(back.y, back.z)), 1e-5)
	environment.fog_density = clampf(float(now.veil) * lerpf(1.0, float(look.air.closed), cover), 0.0, 1.0)
	environment.fog_sun_scatter = float(now.glare) * (1.0 - cover)
	environment.ambient_light_energy = 1.0 + most_back
	environment.ambient_light_sky_contribution = 1.0 / (1.0 + most_back)
	environment.ambient_light_color = Color(back.x / most_back, back.y / most_back, back.z / most_back).linear_to_srgb()
	environment.tonemap_agx_white = now.white
	if closed_white > 0.0: environment.tonemap_agx_white = exp(lerpf(log(now.white), log(closed_white), cover * smoothstep(0.1, 0.35, sun_direction.y)))
	environment.tonemap_agx_contrast = now.contrast
	var up := smoothstep(0.35, 0.0, day) * (1.0 - cover * 0.9)
	moon.visible = up > 0.01 and sun_energy < 0.01
	moon.light_energy = float(look.rig.moon) * up
	_develop()


func update_sky() -> void:
	super.update_sky()
	tell_air(sky_material)


## What place/air.gdshaderinc adds to the engine's sky, for the sky itself and for what mirrors it. A material that asks for this has to be bound too: bind().
func tell_air(material: ShaderMaterial) -> void:
	material.set_shader_parameter("balance", balance)
	material.set_shader_parameter("city", (now.city as Vector3) * lerpf(1.0, 1.7, cover))
	material.set_shader_parameter("dusk", (now.dusk as Vector3) * (1.0 - 0.75 * cover))


# The last curve, for each colour its own, made anew when the hour has moved on.
func _develop() -> void:
	environment.adjustment_saturation = now.colour
	var said := {"curve": snappedf(now.curve, 0.005), "low": (now.low as Vector3).snappedf(0.0005), "high": (now.high as Vector3).snappedf(0.001)}
	if said == _developed: return
	_developed = said
	for i in FINE:
		var x := float(i) / (FINE - 1)
		var s := lerpf(x, x * x * (3.0 - 2.0 * x), said.curve)
		var c: Vector3 = said.low * pow(1.0 - x, 3.0) + s * Vector3.ONE.lerp(said.high, x)
		_curve.set_pixel(i, 0, Color(c.x, c.y, c.z))
	_film.update(_curve)
