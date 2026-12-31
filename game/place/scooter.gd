extends RefCounted
## The Evo given to Phong at the plaza. Ride keeps that identity even while
## somebody else's Evo is the one the player drives.
const OWN := "ride 0"
const EVO := "res://assets/bikes/vinfast_evo200"
const PRINT := preload("decal.gdshader")
const PAINT := {
	"": "#dcb21a",
	"matte_black": "#25232a", "lagoon_teal": "#008b8c", "graduation_red": "#c52236",
	"pearl_white": "#f6f4ed", "sunset_orange": "#ff681e", "foam_pink": "#ff9cc9",
}

# Small die-cut stickers. No fonts or imported graphics. Letter shapes
# have their own outlines, so the same image works for the menu and the bike.
const ART := {
	"bell": """
	<path fill="#ff6a45" d="M8 100L91 50 193 39 311 57 217 89 196 132 71 126Z"/>
	<circle cx="163" cy="80" r="67" fill="#182849"/>
	<path fill="#ffc23c" d="M104 109L120 87V72Q120 28 164 28T208 72V87L224 109Z"/>
	<circle cx="164" cy="122" r="11" fill="#ffc23c"/>
	<path d="M135 68Q135 49 157 43M91 43L80 30M232 43L245 30M80 75H51M247 75H276"/>
	""",
	"sapphire": """
	<path fill="#182849" d="M13 99L56 28H277L302 61 245 131H42Z"/>
	<path fill="#16bfef" d="M43 67L70 42H120L145 67 94 117Z"/>
	<path d="M43 67H145M70 42L94 117 120 42M80 67L95 42 111 67" stroke-width="4"/>
	<path d="M217 53H175L165 78H205L195 106H151M239 65L259 53 241 106" stroke-width="14"/>
	""",
	"lagoon_wave": """
	<circle fill="#ff9e38" cx="210" cy="68" r="54"/>
	<path fill="#103460" d="M9 107C84 111 84 10 174 25Q215 32 221 83C176 41 140 113 226 103L306 82Q264 158 158 133L85 114Z"/>
	<path stroke="#27dfd0" stroke-width="14" d="M64 102Q103 94 133 59M115 94Q172 141 260 111"/>
	""",
	"iced_tea": """
	<path fill="#138986" d="M12 77L113 36 191 54 302 42 239 124 128 114 46 132Z"/>
	<path fill="#192b4f" d="M95 40H222L201 142H117Z"/>
	<path fill="#ffa125" d="M110 69H208L195 132H124Z"/>
	<path d="M160 96L184 18H221" stroke="#ff624b" stroke-width="12"/>
	<path d="M126 69L145 65 150 84 131 89ZM155 105L174 95 184 115 165 123Z"/>
	<circle cx="211" cy="63" r="26" fill="#b7df43"/><path d="M191 46L232 79M193 80L229 43"/>
	""",
	"class_12a1": """
	<path fill="#182849" d="M12 69L42 25H305L285 100 244 133H20Z"/>
	<path stroke="#ffc23c" d="M40 116H256M61 39H280"/>
	<path stroke-width="14" d="M49 65L69 54V99M98 55H135V75L98 87V99H136M161 99L178 55H190L205 99M170 85H199M228 65L248 54V99"/>
	""",
	"haiau_crew": """
	<path fill="#142646" d="M7 37L118 51 160 13 201 51 313 37 234 113 160 147 86 113Z"/>
	<path fill="#f54641" d="M39 56L116 70 160 112 204 70 281 56 225 100 160 132 95 100Z"/>
	<path fill="#fff5cb" d="M60 38Q122 35 160 73Q199 35 260 38Q191 53 160 101Q122 54 60 38Z"/>
	"""
}
static var _stickers := {}


static func sticker(id: String) -> Texture2D:
	if not _stickers.has(id):
		var image := Image.new()
		var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="160" stroke="#fff9e8" stroke-width="7" stroke-linecap="round" stroke-linejoin="round" fill="none">' + ART[id] + '</svg>'
		image.load_svg_from_string(svg, 2)
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_stickers[id] = ImageTexture.create_from_image(image)
	return _stickers[id]


static func finish(paint: String) -> Dictionary:
	if paint == "matte_black":
		return {"pigment": PAINT[paint], "metal": 0.0, "flake": 0.0, "rough": 0.94, "coat_roughness": 1.0}
	return {"pigment": PAINT[paint], "metal": 0.05, "flake": 0.2, "rough": 0.4, "coat_roughness": 0.03}


static func dress(car, decal: String, paint: String) -> void:
	var coat := finish(paint)
	car.repaint(coat.pigment)
	car.sheet.finishes.paint.merge(coat, true)
	for key in ["metal", "flake", "rough", "coat_roughness"]:
		car.body.finishes.paint.set_shader_parameter(key, coat[key])
	var panel: MeshInstance3D = car.body.node("body", "paint")
	if not decal:
		panel.material_overlay = null
		car.body.finishes.erase("sticker")
		car.sheet.finishes.erase("sticker")
		return
	# Use the painted triangles themselves. Register the overlay with
	# Bodywork so it takes the same dents as the sheet beneath it.
	if not panel.material_overlay:
		var ink := ShaderMaterial.new()
		ink.shader = PRINT
		panel.material_overlay = ink
		car.sheet.finishes.sticker = {"kind": "print"}
		car.body.finishes.sticker = ink
		if car.wreck: car.wreck.dress({"sticker": ink})
	panel.material_overlay.set_shader_parameter("artwork", sticker(decal))
