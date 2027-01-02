extends CanvasLayer
## A separate lit stage keeps trying colours independent of the ride, even when
## the player walked over from a borrowed van on the other side of town.
signal closed(apply: bool)
const Kit := preload("kit.gd")
const Scooter := preload("res://place/scooter.gd")
const Car := preload("res://addons/anka_world/vehicles/car.gd")
const DECALS := {
	"": "custom.none", "bell": "custom.decal.bell", "sapphire": "custom.decal.sapphire",
	"lagoon_wave": "custom.decal.lagoon_wave", "iced_tea": "custom.decal.iced_tea",
	"class_12a1": "custom.decal.class_12a1", "haiau_crew": "custom.decal.haiau_crew",
}
const PAINTS := {
	"": "Evo200", "matte_black": "custom.paint.matte_black", "lagoon_teal": "custom.paint.lagoon_teal",
	"graduation_red": "custom.paint.graduation_red", "pearl_white": "custom.paint.pearl_white",
	"sunset_orange": "custom.paint.sunset_orange", "foam_pink": "custom.paint.foam_pink",
}
const WALL := Color("2a3448")
var loc
var buttons := {"decal": {}, "paint": {}}
var decal := ""
var paint := ""
var _words := {}
var _view := SubViewport.new()
var _bike: Car
var _eye: Camera3D
var _clock := 0.0
var _plate: PanelContainer
var _content: BoxContainer
var _sides: BoxContainer
var _frame: Panel
var _pair: BoxContainer
var _roll: ScrollContainer
var _foot := []
var _title: Label


func setup(language) -> void:
	loc = language
	loc.changed.connect(_redraw)
	layer = 50
	hide()
	set_process(false)
	var shade := ColorRect.new()
	shade.color = Color(Kit.NIGHT, .78)
	add_child(Kit.full(shade))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	add_child(Kit.full(center))
	var plate := Kit.panel(Kit.plate(Color(Kit.PLATE, .98), 18, Vector2(24, 22)))
	center.add_child(plate)
	_plate = plate
	var content := Kit.box(false, 14)
	_content = content
	plate.add_child(content)
	var title := Kit.label(28)
	_words[title] = "custom.workshop.title"
	content.add_child(title)
	_title = title
	var sides := Kit.box(true, 24)
	content.add_child(sides)
	_sides = sides
	var preview := TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Fills the frame when the lines about locked choices make the panel taller.
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(578, 456)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	frame.add_theme_stylebox_override("panel", Kit.plate(Color.WHITE, 12))
	frame.add_child(Kit.full(preview))
	sides.add_child(frame)
	_frame = frame
	_view.size = Vector2i(1156, 912)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	preview.add_child(_view)
	preview.texture = _view.get_texture()
	var controls := Kit.box(false, 10)
	sides.add_child(controls)
	var pair := Kit.box(true, 12)
	controls.add_child(pair)
	_pair = pair
	pair.add_child(_column("decal", "custom.decal.title", DECALS))
	pair.add_child(_column("paint", "custom.paint.title", PAINTS))
	for key in ["custom.locked.art", "custom.locked.tu"]:
		var reason := Kit.label(16, Kit.GOLD)
		_words[reason] = key
		controls.add_child(reason)
	var foot := Kit.box(true, 12)
	controls.add_child(foot)
	for key in ["custom.back", "custom.apply"]:
		var button := Kit.button(19, Vector2(250, 48))
		_words[button] = key
		foot.add_child(button)
		_foot.append(button)
		if key == "custom.apply":
			button.add_theme_stylebox_override("normal", Kit.plate(Kit.GOLD))
			button.add_theme_stylebox_override("hover", Kit.plate(Kit.GOLD.lightened(.25)))
			button.add_theme_stylebox_override("pressed", Kit.plate(Kit.AMBER))
			for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				button.add_theme_color_override(color, Kit.NIGHT)
		button.pressed.connect(close.bind(key == "custom.apply"))
	_redraw()
	Kit.hand.changed.connect(_fit)
	if Kit.hand.on: _fit()


# A phone shows the scooter smaller, and the two lists are pulled beside it.
func _fit() -> void:
	var hand := Kit.hand
	var low: bool = hand.low
	_plate.add_theme_stylebox_override("panel", Kit.plate(Color(Kit.PLATE, .98), 18, Vector2(14, 10) if low else Vector2(24, 22)))
	_content.add_theme_constant_override("separation", 6 if low else 14)
	_sides.add_theme_constant_override("separation", 12 if low else 24)
	_title.add_theme_font_size_override("font_size", 20 if low else 28)
	var high: float = hand.least() + 2.0 if hand.on else 45.0
	var wide := 250.0
	if low: wide = clampf((hand.safe().size.x - 28.0 - 24.0 - 10.0) * 0.34, 215.0, 250.0)
	for kind in buttons: for button in buttons[kind].values():
		button.custom_minimum_size = Vector2(wide, high)
		if low: button.add_theme_font_size_override("font_size", 15)
		else: button.add_theme_font_size_override("font_size", 17)
	for button in _foot: button.custom_minimum_size = Vector2(wide, maxf(48.0, high) if not low else high)
	_frame.custom_minimum_size = Vector2(maxf(180.0, hand.safe().size.x - 28.0 - 12.0 - wide * 2.0 - 12.0 - 16.0), 0.0) if low else Vector2(578, 456)
	if low and not _roll:
		_roll = Kit.roll()
		var controls := _pair.get_parent()
		controls.remove_child(_pair)
		_roll.add_child(_pair)
		controls.add_child(_roll)
		controls.move_child(_roll, 0)
	elif not low and _roll:
		var controls := _roll.get_parent()
		_roll.remove_child(_pair)
		controls.add_child(_pair)
		controls.move_child(_pair, 0)
		_roll.queue_free()
		_roll = null
	Kit.pulls(_pair, low)
	_height()


func _height() -> void:
	if not _roll: return
	var rest: float = 20.0 + _title.get_combined_minimum_size().y + 6.0 + _foot[0].custom_minimum_size.y + 10.0
	for label in _words: if label.get_parent() == _roll.get_parent() and label.visible: rest += label.get_combined_minimum_size().y + 10.0
	var wants := _pair.get_combined_minimum_size()
	_roll.custom_minimum_size = Vector2(wants.x + 10.0, minf(wants.y, Kit.hand.safe().size.y - rest))


func _column(kind: String, heading: String, names: Dictionary) -> Control:
	var column := Kit.box(false, 7)
	var title := Kit.label(20, Kit.GOLD)
	_words[title] = heading
	column.add_child(title)
	var group := ButtonGroup.new()
	for id: String in names:
		var button := Kit.button(17, Vector2(250, 45))
		button.add_theme_color_override("font_disabled_color", Color(Kit.INK, .65))
		button.toggle_mode = true
		button.button_group = group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_try.bind(kind, id))
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			button.get_theme_stylebox(state).content_margin_left = 68
		if kind == "paint":
			var color := Color(Scooter.PAINT[id])
			Kit.into(button, Kit.picture(Vector2(26, 26), func(s): return [
				["disc", s * .5, 13, Kit.MUTE], ["disc", s * .5, 12, color]]), 20)
		elif id:
			var art := TextureRect.new()
			art.texture = Scooter.sticker(id)
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(art)
			art.size = Vector2(52, 26)
			art.position = Vector2(7, 10)
		else:
			Kit.into(button, Kit.picture(Vector2(26, 26), func(s): return [
				["ring", s * .5, 11, Kit.MUTE, 2, 0, TAU],
				["line", PackedVector2Array([s * .2, s * .8]), Kit.MUTE, 2]]), 20)
		buttons[kind][id] = button
		_words[button] = names[id]
		column.add_child(button)
	return column


func _redraw(_language := "") -> void:
	for label in _words: label.text = loc.t(_words[label])


func open(saved: Dictionary, locks: Dictionary) -> void:
	if not _bike: _stage()
	decal = saved.decal
	paint = saved.paint
	for kind in buttons:
		for id in buttons[kind]:
			var button: Button = buttons[kind][id]
			button.disabled = locks.has(id)
			button.get_child(0).modulate.a = .48 if button.disabled else 1.0
			button.set_pressed_no_signal(id == saved[kind])
	for label in _words:
		if _words[label].begins_with("custom.locked."): label.visible = _words[label] in locks.values()
	_clock = 0.0
	Scooter.dress(_bike, decal, paint)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	show()
	set_process(true)
	_process(0)
	_height()
	if not Kit.hand.on: buttons.decal[decal].grab_focus()


func _try(kind: String, id: String) -> void:
	if buttons[kind][id].disabled: return
	set(kind, id)
	Scooter.dress(_bike, decal, paint)


func close(apply := false) -> void:
	if not visible: return
	hide()
	set_process(false)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	closed.emit(apply)


func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	var pad: bool = event is InputEventJoypadButton and event.pressed
	if event.is_action_pressed("ui_cancel") or (pad and event.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		close()
	elif pad and event.button_index == JOY_BUTTON_A:
		# The project binds the D-pad but has keyboard-only ui_accept.
		var current := get_viewport().gui_get_focus_owner()
		if current is Button and is_ancestor_of(current) and not current.disabled:
			get_viewport().set_input_as_handled()
			if current.toggle_mode: current.button_pressed = true
			current.pressed.emit()


func _stage() -> void:
	var room := WorldEnvironment.new()
	room.environment = Environment.new()
	# An evening garage: a warm lamp over the bike, a cool edge from the door
	# behind it, and a floor that fades into the wall without a horizon.
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("dfe6f2")
	sky.sky_horizon_color = Color("55627c")
	sky.ground_horizon_color = Color("39435a")
	sky.ground_bottom_color = Color("1c2230")
	room.environment.sky = Sky.new()
	room.environment.sky.sky_material = sky
	room.environment.background_mode = Environment.BG_COLOR
	room.environment.background_color = WALL
	room.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	room.environment.ambient_light_energy = .42
	room.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	room.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	_view.add_child(room)
	for row in [[Vector3(-2.2, 3.4, -1.6), "ffe2bd", 5.5, true], [Vector3(2.6, 2.4, 2.2), "9fc4ff", 5.0, false]]:
		var lamp := SpotLight3D.new()
		lamp.look_at_from_position(row[0], Vector3(0, .5, 0))
		lamp.light_color = Color(row[1])
		lamp.light_energy = row[2]
		lamp.spot_range = 9
		lamp.spot_angle = 42
		lamp.light_size = .25
		lamp.shadow_enabled = row[3]
		_view.add_child(lamp)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(7, 7)
	var pool := GradientTexture2D.new()
	pool.fill = GradientTexture2D.FILL_RADIAL
	pool.fill_from = Vector2(.5, .5)
	pool.fill_to = Vector2(1, .5)
	pool.gradient = Gradient.new()
	pool.gradient.offsets = [.25, 1]
	pool.gradient.colors = [Color("596071"), Color(WALL, 0)]
	var material := StandardMaterial3D.new()
	material.albedo_texture = pool
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = .55
	plane.material = material
	floor_.mesh = plane
	_view.add_child(floor_)
	_eye = Camera3D.new()
	_eye.fov = 33
	_view.add_child(_eye)
	_bike = Car.new()
	_view.add_child(_bike)
	_bike.open(Scooter.EVO, {"probe": false})
	_bike.move(0, 0, 0)


func _process(dt: float) -> void:
	_clock += dt
	var aim := Vector3(0, .61, .02)
	var angle := .25 + sin(_clock * .56) * .46
	_eye.look_at_from_position(aim + Vector3(-2.85 * cos(angle), .52, -2.85 * sin(angle)), aim)
