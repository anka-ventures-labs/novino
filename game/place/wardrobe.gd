extends RefCounted
## Who looks like what. Turns an id of data/novino/cast.json into a figure on an unscaled humanoid skeleton facing +Z that can be fought with, and
## changes its clothes and hair where it stands.
##
##   var wardrobe := Wardrobe.new()
##   var phong := wardrobe.dress("player")
##   wardrobe.wear(phong, {"player_name": "Phong", "hair": "quiff", "outfit": "haiau"})     # what ui/menu.gd sends
##
## Five sources, in this order. `source` on the figure says which it was.
##   studio     performers of the private studio in our own clothes, if ATUM_HUMANS names a folder with their packs, see people/studio.gd
##   humans     the local library that ATUM_HUMANS names, if it has the look the cast asks for. Nothing about it is written down here
##   cast       the public cast of assets/cast: a head, hair and clothes of their own for each, see people/stock.gd and docs/PEOPLE.md
##   walker     the public Rocketbox figures of assets/walkers, once their pack is there
##   mannequin  plain limbs on Godot's own humanoid skeleton, so that a tree without packs can still fight

const Picture := preload("res://ui/picture.gd")
const CAST := "res://data/novino/cast.json"
const Stock := preload("people/stock.gd")
const Life := preload("people/life.gd")
const Swing := preload("people/swing.gd")
const Studio := preload("people/studio.gd")
const StudioLife := preload("people/studio_life.gd")
const PEOPLE := "res://addons/anka_world/people/people.gd"
const Passes := preload("res://addons/anka_world/people/passes.gd")
const Web := preload("res://web.gd")

## Cloth and trim of the player's four are those of the portrait in the menu. `print` is what is drawn on the chest, see PRINTS. Long legs and sleeves also
## dye the skin that the public figure shows there.
const OUTFITS := {
	"uniform": {"legs": "cdb287", "shoes": "f1f1ee", "print": "polo", "long_legs": true},
	"formal": {"top": "f4f6fa", "trim": "11204a", "legs": "cdb287", "shoes": "f1f1ee", "print": "tie", "long_legs": true},
	"sapphire": {"legs": "20242c", "shoes": "f4f6fa", "print": "hood", "long_legs": true, "long_sleeves": true},
	"haiau": {"legs": "39414f", "shoes": "17181b", "print": "zip", "long_legs": true, "long_sleeves": true},
	"lagoon": {"legs": "e9dcc0", "shoes": "f4f6fa", "print": "dots"},
	"bql_blue": {"top": "3f6fb0", "trim": "d7f24b", "legs": "1a2233", "shoes": "121316", "print": "bands", "long_legs": true},
	"varsity_orange": {"top": "f0752b", "trim": "fff4e4", "legs": "e2621d", "shoes": "f4f6fa", "print": "number"},
	"haiau_black": {"top": "191b20", "trim": "e5484d", "legs": "2a2d34", "shoes": "0f1012", "print": "zip", "long_legs": true, "long_sleeves": true},
	"villa_white": {"top": "f5f1e8", "trim": "c9a24a", "legs": "c8bda6", "shoes": "6b4b33", "print": "placket", "long_legs": true},
	"master_grey": {"top": "8d8f8a", "trim": "f2ead8", "legs": "23262b", "shoes": "1a1a1a", "print": "placket", "long_legs": true, "hair": "8d8c88"},
	# The uniform under the vest that Trang lends for M10.
	"courier": {"top": "11204a", "trim": "f4f6fa", "legs": "cdb287", "shoes": "f1f1ee", "print": "polo", "long_legs": true},
	# What the crowd of the street wears, in the colours that strangers.gd gives them.
	"street_tee": {"top": "2a2930", "trim": "fff4e4", "legs": "809297", "shoes": "d9c1a6", "print": "plain", "long_legs": true},
	"street_shirt": {"top": "363329", "trim": "fff4e4", "legs": "718e9f", "shoes": "654c34", "print": "plain", "long_legs": true},
	"street_knit": {"top": "c7beb4", "trim": "4a4039", "legs": "ac976e", "shoes": "c5bcb4", "print": "plain"},
	"street_band": {"top": "67a87e", "trim": "dcd8cc", "legs": "8cafbe", "shoes": "b99b8a", "print": "plain", "long_legs": true}}
const PRINTS := ["plain", "tie", "hood", "zip", "dots", "bands", "number", "placket", "polo"]
const PLAYER := ["uniform", "sapphire", "haiau", "lagoon"]
## Everybody the cast names and what they come in. Whoever is missing wears the uniform.
const WEARS := {"player": "uniform", "nam": "uniform", "linh": "uniform", "student": "uniform", "chu_tam": "master_grey", "my": "lagoon", "chi": "haiau",
	"trang": "sapphire", "khanh": "villa_white", "villa_prefect": "villa_white", "duc": "varsity_orange", "varsity_jock": "varsity_orange", "tu": "haiau_black",
	"haiau_rider": "haiau_black", "long": "sapphire", "vinuni_bro": "sapphire", "co_lan": "villa_white", "chu_hung": "bql_blue", "bql_guard": "bql_blue",
	"adult_resident": "lagoon"}

## What each outfit is cut from: the garment for men and for women, the stuffs of top, legs and shoes (the order of tools/people/weave.py), and
## colours that the plain figures have no place for.
const CUTS := {
	"uniform": {"m": "m_polo", "f": "f_polo", "stuffs": [5, 2, 12]},
	"formal": {"m": "m_formal", "f": "f_formal", "stuffs": [0, 2, 12]},
	"sapphire": {"m": "m_hoodie", "f": "f_hoodie", "stuffs": [4, 2, 8]},
	"haiau": {"m": "m_jacket", "f": "f_jacket", "stuffs": [6, 3, 8]},
	"lagoon": {"m": "m_lagoon", "f": "f_summer", "stuffs": [0, 12, 8]},
	"bql_blue": {"m": "m_guard", "f": "f_summer", "stuffs": [1, 2, 8], "tie": "1a2233"},
	"varsity_orange": {"m": "m_vest", "f": "f_tee", "stuffs": [7, 7, 8]},
	"haiau_black": {"m": "m_jacket", "f": "f_jacket", "stuffs": [6, 3, 8]},
	"villa_white": {"m": "m_blazer", "f": "f_blazer", "stuffs": [10, 10, 8]},
	"master_grey": {"m": "m_master", "f": "f_summer", "stuffs": [12, 2, 8]},
	"courier": {"m": "m_polo", "f": "f_polo", "stuffs": [5, 2, 12], "over": "m_courier"},
	"street_tee": {"m": "m_tee", "f": "f_straps", "stuffs": [1, 3, 8]},
	"street_shirt": {"m": "m_shirt", "f": "f_tank", "stuffs": [1, 3, 8]},
	"street_knit": {"m": "m_knit", "f": "f_belt", "stuffs": [1, 12, 8]},
	"street_band": {"m": "m_tee", "f": "f_band", "stuffs": [1, 3, 8]}}

## What is worn over other clothes: the shape on top of them (tools/people/courier.py), its stuff and its colours. Only men's have one.
const OVERS := {"m_courier": {"stuff": 7, "top": "f06a1e", "tie": "ff7d1c", "sole": "c9ced2", "leather": "24262b"}}

## People who come in numbers lend each other their heads, so that two of a kind who stand together are not twins. The named cast is never lent.
const ALIKE := {"bql_guard": ["bql_guard", "varsity_jock"], "varsity_jock": ["varsity_jock", "haiau_rider", "vinuni_bro"], "haiau_rider": ["haiau_rider", "varsity_jock", "vinuni_bro"],
	"vinuni_bro": ["vinuni_bro", "villa_prefect", "haiau_rider"], "villa_prefect": ["villa_prefect", "vinuni_bro"], "student": ["student", "vinuni_bro"], "adult_resident": ["adult_resident"],
	"street_f6": ["adult_resident"], "street_f7": ["student"], "street_m6": ["vinuni_bro"], "street_m7": ["villa_prefect"]}

## Those who have left school long ago.
const GROWN := ["chu_tam", "chu_hung", "co_lan", "bql_guard", "adult_resident"]

## Hair is blended up to this many metres away, and cut out beyond.
const SOFT_HAIR := 4.5

const LOOK := "
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 top : source_color; uniform vec3 trim : source_color; uniform vec3 legs : source_color; uniform vec3 shoes : source_color;
uniform vec3 hair : source_color = vec3(0.02, 0.016, 0.018);
uniform float tone = 1.0;
uniform bool painted = true;	// a photograph to tell skin from cloth by. Otherwise only the slots count
uniform bool cards = false;
uniform bool long_legs; uniform bool long_sleeves;
uniform int print; uniform int style; uniform float number;
varying vec3 at;
varying vec4 slot;	// chest, legs, shoes, arms

float grain(vec3 p) { return fract(sin(dot(floor(p * 90.0), vec3(12.9, 78.2, 37.7))) * 43758.5); }

void vertex() {
	at = CUSTOM0.xyz;	// where it is at rest, on a man of 1.8 m
	slot = COLOR;
	float front = smoothstep(0.0, 0.10, at.z);
	float line = mix(1.62, 1.735, front);	// hair begins above the brow and lower behind
	float crown = smoothstep(line, line + 0.04, at.y) * CUSTOM0.w;
	float grown[4] = {-0.004, 0.006 + 0.018 * front, 0.004 + 0.030 * front * smoothstep(1.70, 1.79, at.y), 0.004 + 0.020 * grain(at)};
	VERTEX += NORMAL * crown * grown[style];
	if (long_legs) VERTEX += NORMAL * slot.g * (0.006 + 0.026 * (1.0 - smoothstep(0.50, 0.58, at.y))) * (1.0 - smoothstep(0.75, 0.9, at.y));	// the shorts grow a shin
	if (long_sleeves) VERTEX += NORMAL * slot.a * (0.004 + 0.012 * (1.0 - smoothstep(1.24, 1.30, at.y)));
}

// Nought to one, one inside. A line as wide as a pixel is still a line.
float inside(float x, float half_wide) { float w = max(fwidth(x), 0.0005); return 1.0 - smoothstep(half_wide - w, half_wide + w, abs(x)); }

vec3 chest(vec3 p) {
	float ahead = step(0.0, p.z);
	if (print == 1) {	// white shirt, red tie, pocket
		vec3 c = mix(top, trim, ahead * inside(p.x, 0.018 + 0.022 * smoothstep(1.42, 1.10, p.y)) * step(1.06, p.y));
		return mix(c, top * 0.72, ahead * inside(p.x - 0.09, 0.035) * inside(p.y - 1.27, 0.003));
	}
	if (print == 2) {	// hood round the neck, strings, pouch
		vec3 c = mix(top, top * 0.62, smoothstep(1.42, 1.45, p.y));
		c = mix(c, trim, ahead * inside(abs(p.x) - 0.045, 0.005) * step(1.26, p.y));
		return mix(c, top * 0.7, ahead * inside(p.x, 0.13) * inside(p.y - 1.10, 0.004));
	}
	if (print == 3) {	// open jacket over a white shirt, a stripe right round
		vec3 c = mix(top, trim, inside(p.y - 1.24, 0.016));
		return mix(c, vec3(0.80, 0.84, 0.88), ahead * inside(p.x, 0.035 + 0.05 * smoothstep(1.1, 1.45, p.y)));
	}
	if (print == 4) {	// summer dots
		vec2 q = vec2(atan(p.x, p.z) * 0.17, p.y) / 0.075;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		return mix(top, trim, 1.0 - smoothstep(0.20, 0.25, length(fract(q) - 0.5)));
	}
	if (print == 5) return mix(top, trim, max(inside(p.y - 1.30, 0.022), inside(p.y - 1.12, 0.022)));
	if (print == 6) {	// a ring and a bar, the number of the man, front and back
		float ring = inside(length((p.xy - vec2(0.045, 1.25)) * vec2(1.25, 1.0)) - 0.05, 0.012);
		float bar = inside(p.x + 0.055, 0.012) * inside(p.y - 1.25, 0.062);
		return mix(top, trim, max(number > 0.5 ? max(ring, bar) : ring, inside(abs(p.x) - 0.185, 0.02)));
	}
	if (print == 7) return mix(top, trim, max(ahead * inside(p.x, 0.007) * step(1.2, p.y), smoothstep(1.455, 1.465, p.y)));
	if (print == 8) {	// the school's polo: a white and a gold line at the collar, and the crest, red over blue with a gold star
		vec3 c = mix(mix(top, trim, inside(p.y - 1.452, 0.003)), vec3(0.80, 0.42, 0.035), inside(p.y - 1.444, 0.003));
		vec2 q = p.xy - vec2(0.085, 1.33);
		c = mix(c, p.y > 1.33 ? vec3(0.56, 0.018, 0.025) : vec3(0.045, 0.10, 0.52), ahead * inside(length(q), 0.016));
		return mix(c, vec3(0.90, 0.50, 0.035), ahead * inside(length(q), 0.010));
	}
	return top;
}

void fragment() {
	vec3 raw = texture(skin, UV).rgb;	// as painted, not yet linear
	float light = dot(raw, vec3(0.30, 0.59, 0.11));
	if (cards && light < 0.045) discard;
	vec3 paint = pow(raw, vec3(2.2));
	float bare = painted ? smoothstep(0.17, 0.25, (raw.r - raw.g) / max(raw.r, 0.02)) * smoothstep(0.36, 0.46, light) : 0.0;
	float locks = cards ? 1.0 : max((1.0 - smoothstep(0.24, 0.36, light)) * smoothstep(1.60, 1.63, at.y), smoothstep(1.765, 1.785, at.y));
	// Folds without the stripes the shirt was photographed in.
	float folds = painted ? clamp(dot(textureLod(skin, UV, 4.5).rgb, vec3(0.30, 0.59, 0.11)) / 0.70, 0.55, 1.12) : 1.0;
	float in_top = max(slot.r, slot.a * (long_sleeves ? 1.0 : painted ? 1.0 - bare : smoothstep(1.24, 1.26, at.y)));
	float in_legs = slot.g * (long_legs ? 1.0 : painted ? 1.0 - bare : smoothstep(0.50, 0.52, at.y));
	vec3 c = paint * mix(1.0, tone, 1.0 - max(max(slot.r, slot.g), slot.b));
	c = mix(c, hair * (0.45 + 5.5 * light), locks);
	c = mix(c, legs * folds, in_legs);
	c = mix(c, (slot.a > 0.5 ? (print == 3 || print == 6 ? mix(top, trim, inside(at.y - 1.24, 0.012)) : top) : chest(at)) * folds, in_top);
	c = mix(c, shoes * mix(0.75, 1.1, light), slot.b * (painted ? 1.0 - bare : 1.0));
	ALBEDO = c;
	ROUGHNESS = mix(0.62, 0.88, max(in_top, in_legs));
	SPECULAR = 0.35;
}
"

## What brings() says: nobody has read it yet, one thing was handed over now, all of it is there.
enum {NONE, SOME, ALL}

static var _shader: Shader
static var _prototypes := {}

var cast := {}
## A folder with m01 and f01, for a test or a place that keeps them elsewhere.
var walkers := "res://assets/walkers/rocketbox"
## False leaves the public cast out, for a test of the plainer figures.
var stocked := true
## func(ShaderMaterial), called once for every material of the public cast: whoever owns a town binds its sky and walls here, as in
## `wardrobe.lit = main.parts.finish.finish.still.bind`. Without it people stand under an open sky everywhere.
var lit := Callable()
## func() -> Node3D: the visitor's badge that hangs at the lanyard of the courier's vest. The game's artifact reader draws it.
var badge := Callable()
var humans: RefCounted
## Null without packs.
var studio: Studio


## Somebody dressed. Free it like any node.
class Figure extends Node3D:
	var id := ""
	var source := ""
	var skeleton: Skeleton3D
	var outfit := ""
	var hair := "crop"
	var paints: Array[ShaderMaterial] = []
	var person: Node3D
	## The public cast: whose head it is, the mesh of the clothes and that of the hair.
	var face := ""
	## The name of that head's files for stock.gd: the same, or that of a performer of the studio, who then has the build of `face`.
	var shape := ""
	## Whose line of people/build.gd their body follows: that of the head, or of the role if it has one of its own and only borrows a head.
	var build := ""
	var clothes: MeshInstance3D
	## What is worn over them, or null, and the card that hangs on it.
	var over: MeshInstance3D
	var card: BoneAttachment3D
	var locks: Array[MeshInstance3D] = []
	## Blinks, and speaks what the figure `says`, or anything while its parent is `talking`.
	var life: Life
	## Lets hair and cloth hang and swing. The plainer figures have none.
	var swing: Swing
	## A line of people/words.gd, or null. place/speech.gd puts it here and moves its time on.
	var says: RefCounted
	## Metres that the head is higher than on the plain body, or lower.
	var lift := 0.0
	## Somebody with a build of their own moves by clips that were made for the plain body: "m" or "f" says which, "" is for the plain body itself. `legs` is
	## the height of their hips as a share of its.
	var form := ""
	var legs := 1.0

	## An expression, one of Life.MOODS. It stays, or goes back after `seconds`. Nothing happens to the plainer figures, which have no such faces.
	func mood(id: String, seconds := 0.0, much := 1.0) -> void:
		if life: life.mood(id, seconds, much)


func _init(library := OS.get_environment("ATUM_HUMANS")) -> void:
	var read = JSON.parse_string(FileAccess.get_file_as_string(CAST))
	if read is Dictionary: cast = read
	else: push_error("No cast at " + CAST)
	var found := Studio.new(library)
	if found.people:
		studio = found
		# The ten looks of the older library are for places that have none of these.
		return
	# As place/life.gd takes it: an absolute folder that really holds a library, or nothing.
	if library.is_absolute_path() and FileAccess.file_exists(library.path_join("library/looks.json")) and ResourceLoader.exists(PEOPLE):
		humans = load(PEOPLE).new(library.path_join("library"))


## The cast, and the people of the street, who have a head of their own and no more.
func knows(id: String) -> bool: return cast.has(id) or stocked and Stock.has(ALIKE.get(id, [id])[0])


## Null only for an id that nobody knows. `nth` tells people of one role apart.
func dress(id: String, config := {}, nth := 0) -> Figure:
	if not knows(id):
		push_error("Nobody in the cast is called " + id)
		return null
	var out := _human(id)
	if not out: out = _stocked(id, nth)
	if out and out.clothes == null and out.shape and ALIKE.has(id): expect([id])
	if not out: out = _public(id)
	out.id = id
	out.name = id.to_pascal_case()
	out.add_to_group("figures")	# speech.gd looks here for whoever says a line
	var hairs: Array = Picture.HAIRS
	wear(out, {"outfit": WEARS.get(id, "uniform"), "hair": hairs[nth % hairs.size()]}.merged(config, true))
	# A partial studio can supply a borrowed head even when it has nobody for the role itself.
	var turn := nth
	if out.source == "studio":
		var players := studio.players(id)
		if not players: players = studio.players(out.face)
		@warning_ignore("integer_division")
		turn = nth / players.size()
	for paint in out.paints:
		# The heads of the public cast differ by themselves, and a named one must look the same wherever they are met.
		var tones: Array = [1.0, 0.86, 0.94, 0.78] if not out.shape else [1.0, 0.94, 1.03, 0.90] if ALIKE.has(id) else [1.0]
		paint.set_shader_parameter("tone", tones[turn % tones.size()])
		paint.set_shader_parameter("number", float(nth % 2))
	return out


## Say it before somebody comes on, best with a black picture or while a mission begins: reading one person takes about a tenth of a second, which would
## be a stutter in a fight. It is done beside the game. People who come in numbers bring every head they may have, and dress() asks for those by itself.
func expect(ids: Array) -> void:
	if not stocked: return
	var shapes := {}
	var pictures := {}
	for id: String in ids:
		if humans and cast.has(id) and cast[id].get("atum_humans_id") is String and humans.offers(cast[id].atum_humans_id): continue
		var heads: Array = ALIKE.get(id, [id])
		var ours: Array = range(heads.size() * 3).map(func(nth): return studio.fitting(id, heads[nth % heads.size()], nth, heads)) if studio else []
		var wanted := {}
		for i in maxi(heads.size(), ours.size()): wanted[ours[i] if i < ours.size() and ours[i] else heads[i % heads.size()]] = true
		for face: String in wanted:
			if not cast.has(id) or not Stock.has(face): continue
			var garment: String = CUTS[WEARS.get(id, "uniform")][Stock.facts(face).sex]
			for name: String in [face, face + "_brow", face + "_hair", garment]:
				if Stock.has(name): shapes[name] = true
			for name: String in [Stock.portrait(face), Stock.portrait(face) + "_relief", garment, garment + "_relief"]: pictures[name] = true
	Stock.expect(shapes.keys(), pictures.keys())


## Whether dress() would find all of this somebody read already. If not, it is read from now on beside the game.
func ready(id: String, outfit: String, nth := 0) -> bool:
	var files := _files(id, outfit, nth)
	if not files: return false
	Stock.expect(files[0], files[1])
	return Stock.there(files[0], files[1])


## The same, and all of it with the renderer too, so that dress() has next to nothing to do. Every call hands over one thing.
func laid_out(id: String, outfit: String, nth := 0) -> bool:
	return ready(id, outfit, nth) and Stock.hand_over.callv(_files(id, outfit, nth))


## The same for whoever dress() is going to be asked for in just these words, their hair with it. People who come from elsewhere than stock.gd have nothing to bring.
func brings(id: String, config := {}, nth := 0) -> int:
	if humans and cast.get(id, {}).get("atum_humans_id") is String and humans.offers(cast[id].atum_humans_id): return ALL
	var hairs: Array = Picture.HAIRS
	var files := _files(id, config.outfit if config.get("outfit") in OUTFITS else WEARS.get(id, "uniform"), nth, config.hair if config.get("hair") in hairs else hairs[nth % hairs.size()])
	if not files: return ALL
	Stock.expect(files[0], files[1])
	if not Stock.there(files[0], files[1]): return NONE
	return ALL if Stock.hand_over(files[0], files[1]) else SOME


func _files(id: String, outfit: String, nth: int, hair := "") -> Array:
	var heads: Array = ALIKE.get(id, [id])
	var face: String = heads[nth % heads.size()]
	if not stocked or not Stock.has(face): return []
	var garment: String = CUTS[outfit][Stock.facts(face).sex]
	var shape: String = studio.fitting(id, face, nth, heads) if studio else ""
	if not shape: shape = face
	var own := "%s_hair_%s" % [shape, hair]
	var over: Array = [CUTS[outfit].over] if CUTS[outfit].has("over") and Stock.facts(face).sex == "m" else []
	return [[shape, shape + "_brow", own if hair and Stock.has(own) else shape + "_hair", garment] + over, [Stock.portrait(shape), Stock.portrait(shape) + "_relief", garment, garment + "_relief"] + over + over.map(func(name): return name + "_relief")]


## Other clothes and hair on somebody who may be in the middle of something. Unknown words are left as they were.
func wear(who: Figure, config: Dictionary) -> void:
	if config.get("outfit") in OUTFITS: who.outfit = config.outfit
	if config.get("hair") in Picture.HAIRS: who.hair = config.hair
	var cloth := colours(who.outfit)
	if who.shape: _change(who)
	for paint in who.paints:
		for part in ["top", "trim", "legs", "shoes", "hair"]: paint.set_shader_parameter(part, cloth[part])
		for part in ["long_legs", "long_sleeves"]: paint.set_shader_parameter(part, cloth[part])
		paint.set_shader_parameter("print", PRINTS.find(cloth.print))
		paint.set_shader_parameter("style", Picture.HAIRS.find(who.hair))
	if who.source == "studio":
		# A performer's hair, eyes and skin are their own, whatever they put on.
		var facts := Stock.facts(who.shape)
		for key: String in facts.paint: who.paints[1].set_shader_parameter(key, _value(facts.paint[key]))
		for paint in who.paints: for key: String in facts.hair: paint.set_shader_parameter(key, _value(facts.hair[key]))
	# A captured person keeps their own garments and takes the colours of what they wear.
	if who.person and humans:
		var dye := {}
		for slot in ["top", "legs"]: if who.person.wants.has(slot): dye[slot] = cloth[slot]
		if dye: humans.change(who.person, {"dye": dye})


static func colours(outfit: String) -> Dictionary:
	var row: Dictionary = OUTFITS.get(outfit, OUTFITS.uniform)
	var out := {"print": row.print, "long_legs": row.get("long_legs", false), "long_sleeves": row.get("long_sleeves", false)}
	var drawn: Array = Picture.OUTFITS.get(outfit, [])
	out.top = drawn[0] if drawn else Color(row.top)
	out.trim = drawn[1] if drawn else Color(row.trim)
	out.legs = Color(row.legs)
	out.shoes = Color(row.shoes)
	out.hair = Color(row.get("hair", "221c1c"))
	return out


# --- where they come from

func _human(id: String) -> Figure:
	var alias = cast.get(id, {}).get("atum_humans_id")
	if not humans or not alias is String or not humans.offers(alias): return null
	var person: Node3D = humans.person({"like": alias})
	if not person: return null
	# The fight moves these bones. The person's own clips, blinking and foothold would pull at them.
	person.player.stop()
	person.set_process(false)
	var holds: Node = person.rig.get_node_or_null("Contacts")
	if holds: holds.active = false
	var out := Figure.new()
	out.source = "humans"
	out.person = person
	out.skeleton = person.rig
	out.add_child(person)
	return out


func _stocked(id: String, nth: int) -> Figure:
	if not stocked: return null
	var heads: Array = ALIKE.get(id, [id])
	var face: String = heads[nth % heads.size()]
	if not Stock.has(face): return null
	var out := Figure.new()
	# The build and the clothes stay those of the role. So a boy among the students is one of the performers for the head that he would borrow.
	if studio: out.shape = studio.fitting(id, face, nth, heads)
	out.source = "studio" if out.shape else "cast"
	if not out.shape: out.shape = face
	out.face = face
	var build := id if not heads.has(id) and not Stock.plain(id) else face
	out.build = build
	var body := Node3D.new()
	body.name = "Person"
	out.add_child(body)
	var facts := Stock.facts(out.shape)
	out.skeleton = Stock.rig(facts.sex, build)
	body.add_child(out.skeleton)
	var cloth := Stock.paint("cloth", {})
	var skin := Stock.paint("skin" if out.source == "cast" else "studio_skin", {"picture": Stock.portrait(out.shape), "relief": Stock.portrait(out.shape) + "_relief"})
	var strands := Stock.paint("hair", {"strands": "strands"})
	# Long hair of the public cast is made of broad strips. Short hair, and all hair of a performer, is made of single ones that turn to the eye.
	var single := out.source == "studio" or Stock.facts(out.shape + "_hair" if Stock.has(out.shape + "_hair") else "%s_hair_%s" % [out.shape, Picture.HAIRS[0]]).has("shown")
	var cut := Stock.paint("studio_hair", {}) if single else Stock.paint("hair_far", {"strands": "strands"})
	out.paints = [cloth, skin, strands, cut]
	skin.set_shader_parameter("iris", Vector2(facts.iris[0], facts.iris[1]))
	# Whoever has grey hair has had time for deeper creases as well, and at eighteen there are hardly any.
	var grown := id in GROWN or id.begins_with("street_")
	skin.set_shader_parameter("lined", (0.85 if grown else 0.22) + 0.45 * smoothstep(0.0, 0.15, facts.grey) if out.source == "studio" else (0.7 if grown else 0.45) + 0.5 * smoothstep(0.0, 0.15, facts.grey))
	skin.set_shader_parameter("lips", 0.60 if facts.sex == "f" else 0.22)
	cloth.set_shader_parameter("skin", Color8(facts.tone[0], facts.tone[1], facts.tone[2]))
	for paint in out.paints:
		paint.set_shader_parameter("grey", facts.grey)
		paint.set_shader_parameter("seed", float(hash(id) % 97) + nth)
		if lit.is_valid(): lit.call(paint)
	cloth.set_shader_parameter("stout", Stock.belly(facts.sex, build))
	var head := Stock.hang(out.skeleton, out.shape, skin, build)
	# Lashes and single hairs of the brow are only there for somebody near.
	var brow := Stock.hang(out.skeleton, out.shape + "_brow", strands, build)
	brow.visibility_range_end = 7.0
	brow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.lift = Stock.lifted(facts.sex, build).y
	out.legs = Stock.legs(facts.sex, build)
	out.form = "" if Stock.plain(build) else facts.sex
	out.life = Life.new() if out.source == "cast" else StudioLife.new()
	out.life.setup(out.skeleton, facts.eyes, Stock.lifted(facts.sex, build), [head, brow], hash(id) + nth, skin)
	out.add_child(out.life)
	out.swing = Swing.new()
	out.swing.setup(out.skeleton, facts.sex, Stock.build(facts.sex, build), out.paints)
	out.add_child(out.swing)
	return out


static func _value(said: Variant) -> Variant: return Vector3(said[0], said[1], said[2]) if said is Array else said


# Clothes and hair are shapes of their own here, not only colours.
func _change(who: Figure) -> void:
	var cut: Dictionary = CUTS[who.outfit]
	var garment: String = cut[Stock.facts(who.face).sex]
	if not who.clothes or who.clothes.get_meta("garment") != garment:
		if who.clothes: who.clothes.free()
		who.clothes = Stock.hang(who.skeleton, garment, who.paints[0], who.build)
		who.clothes.set_meta("garment", garment)
		who.skeleton.move_child(who.clothes, 0)
		Stock.put(who.paints[0], "picture", garment)
		Stock.put(who.paints[0], "relief", garment + "_relief")
		who.swing.wears(Stock.facts(garment).get("hang", {}))
		who.paints[0].set_shader_parameter("low_neck", garment in ["f_tee", "f_band", "f_straps", "f_tank", "f_belt", "m_knit", "m_vest"])
	_over(who, cut.get("over", "") if Stock.facts(who.face).sex == "m" else "")
	who.paints[0].set_shader_parameter("tie", Color(cut.tie) if cut.has("tie") else colours(who.outfit).trim)
	var badge: Array = Stock.facts(garment).get("badge", [0, 0])
	who.paints[0].set_shader_parameter("badge", Vector2(badge[0], badge[1]))
	for i in 3: who.paints[0].set_shader_parameter(["stuff_top", "stuff_legs", "stuff_shoes"][i], cut.stuffs[i])
	var hair := "%s_hair_%s" % [who.shape, who.hair]
	if not Stock.has(hair): hair = who.shape + "_hair"
	if who.locks.is_empty() or who.locks[0].get_meta("hair") != hair:
		for old in who.locks: old.free()
		# Strips that turn to the eye look the same near and far.
		var own: Dictionary = Stock.facts(hair).get("shown", {})
		who.locks.assign(([3] if own else [2, 3]).map(func(i): return Stock.hang(who.skeleton, hair, who.paints[i], who.build)))
		who.locks[0].set_meta("hair", hair)
		var falls := Stock.falls(hair)
		who.swing.combs(falls[0], falls[1], falls[2], falls[4])
		who.paints[0].set_shader_parameter("under", falls[3] + 0.03 if falls[2] else 0.0)
		# Asked again, for reading the shape found out more.
		if own: own = Stock.facts(hair).shown
		for key: String in own: who.paints[3].set_shader_parameter(key, _value(own[key]))
		if own: return
		who.locks[0].visibility_range_end = SOFT_HAIR
		who.locks[1].visibility_range_begin = SOFT_HAIR
		# There are more strips than there were, so the coarser sets are taken a fifth nearer. A fight of sixteen costs no more that way.
		for lock in who.locks: lock.lod_bias = 0.8


func _over(who: Figure, shape: String) -> void:
	if (who.over.get_meta("garment") if who.over else "") == shape: return
	if who.over: who.over.free()
	if who.card: who.card.free()
	who.over = null
	who.card = null
	who.swing.covers(null)
	if not shape: return
	var paint := Stock.paint("cloth", {"picture": shape, "relief": shape + "_relief"})
	for key: String in OVERS[shape]: paint.set_shader_parameter("stuff_top" if key == "stuff" else key, OVERS[shape][key] if key == "stuff" else Color(OVERS[shape][key]))
	if lit.is_valid(): lit.call(paint)
	who.over = Stock.hang(who.skeleton, shape, paint, who.build)
	who.over.set_meta("garment", shape)
	who.swing.covers(paint)
	var thing: Node3D = badge.call() if badge.is_valid() else null
	if not thing: return
	var fact := Stock.facts(shape)
	who.card = BoneAttachment3D.new()
	who.card.bone_name = fact.badge_on
	who.skeleton.add_child(who.card)
	who.card.add_child(thing)
	thing.position = Stock.on_bone(shape, who.build, fact.badge_on, Vector3(fact.badge_at[0], fact.badge_at[1], fact.badge_at[2]))


func _public(id: String) -> Figure:
	var kind: String = cast.get(id, {}).get("walker", "m01")
	var file := walkers.path_join(kind + ".glb.bin")
	var key := file if FileAccess.file_exists(file) else "mannequin"
	if not _prototypes.has(key):
		var made := _load(file) if key == file else _mannequin()
		if not made:
			key = "mannequin"
			made = _prototypes.get(key, _mannequin())
		_prototypes[key] = made
	var body: Node3D = _prototypes[key].duplicate()
	var out := Figure.new()
	out.source = "mannequin" if key == "mannequin" else "walker"
	out.add_child(body)
	out.skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var paint: ShaderMaterial = mesh.mesh.surface_get_material(i).duplicate()
			mesh.set_surface_override_material(i, paint)
			out.paints.append(paint)
	return out


## Lets go of the figures kept for the next one.
static func forget() -> void:
	for one in _prototypes.values(): one.free()
	_prototypes.clear()
	Passes.clear()
	Stock.forget()


static func _load(file: String) -> Node3D:
	var state := GLTFState.new()
	var document := GLTFDocument.new()
	if document.append_from_buffer(FileAccess.get_file_as_bytes(file), "", state) != OK: return null
	var body := document.generate_scene(state) as Node3D
	if not body: return null
	var rigs := body.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty():
		body.free()
		return null
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false): _sort(mesh, rigs[0])
	return body


static func _paint(picture: Texture2D, cards: bool) -> ShaderMaterial:
	if not _shader:
		_shader = Shader.new()
		_shader.code = Web.adapt_shader(LOOK)
	var out := ShaderMaterial.new()
	out.shader = _shader
	out.set_shader_parameter("painted", picture != null)
	out.set_shader_parameter("cards", cards)
	if picture:
		# Read from a file and not imported, it has no smaller sizes yet: it would glitter, and the stripes could not be blurred.
		var image := picture.get_image()
		if image.is_compressed(): image.decompress()
		image.generate_mipmaps()
		out.set_shader_parameter("skin", ImageTexture.create_from_image(image))
	return out


# Tells each vertex which garment it belongs to and where it is at rest. A patch of the photograph is one garment, so the hem of a shirt that hangs over the
# hips stays shirt.
static func _sort(who: MeshInstance3D, rig: Skeleton3D) -> void:
	var skin := who.skin
	var rests: Array[Transform3D] = []
	var kinds := PackedByteArray()
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0: bone = rig.find_bone(skin.get_bind_name(i))
		rests.append(rig.get_bone_global_rest(bone) * skin.get_bind_pose(i))
		kinds.append(_kind(rig.get_bone_name(bone)))
	var tall := 1.8 / maxf(rig.get_bone_global_rest(rig.find_bone("Head")).origin.y + 0.21, 1.0)
	var mesh := ArrayMesh.new()
	for s in who.mesh.get_surface_count():
		var arrays := who.mesh.surface_get_arrays(s)
		var count: int = arrays[Mesh.ARRAY_VERTEX].size()
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		@warning_ignore("integer_division")
		var each := bones.size() / count
		var own := PackedByteArray()
		var rest := PackedFloat32Array()
		for v in count:
			var best := v * each
			for k in range(v * each, v * each + each): if weights[k] > weights[best]: best = k
			own.append(kinds[bones[best]])
			var at: Vector3 = rests[bones[best]] * arrays[Mesh.ARRAY_VERTEX][v] * tall
			rest.append_array([at.x, at.y, at.z, 1.0])
		var patch := _patches(arrays[Mesh.ARRAY_INDEX], count)
		var votes := {}
		for v in count:
			var counted: PackedInt32Array = votes.get_or_add(patch[v], PackedInt32Array([0, 0, 0, 0, 0]))
			counted[own[v]] += 1
			votes[patch[v]] = counted
		var slots := PackedColorArray()
		for v in count:
			var counted: PackedInt32Array = votes[patch[v]]
			var most := 0
			for k in 5: if counted[k] > counted[most]: most = k
			# A sleeve or a whole arm: only what is above the wrist can be cloth.
			if most in [0, 4]: most = 4 if own[v] in [1, 4] else 0
			slots.append([Color(0, 0, 0, 0), Color(1, 0, 0, 0), Color(0, 1, 0, 0), Color(0, 0, 1, 0), Color(0, 0, 0, 1)][most])
		arrays[Mesh.ARRAY_COLOR] = slots
		arrays[Mesh.ARRAY_CUSTOM0] = rest
		var old := who.mesh.surface_get_material(s) as BaseMaterial3D
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.surface_set_material(s, _paint(old.albedo_texture if old else null, old != null and old.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR))
	who.mesh = mesh


# 0 skin, 1 chest, 2 legs, 3 shoes, 4 arms.
static func _kind(bone: String) -> int:
	if bone.ends_with("UpperLeg") or bone.ends_with("LowerLeg") or bone == "Hips": return 2
	if bone.ends_with("Foot") or bone.ends_with("Toes"): return 3
	if bone.ends_with("UpperArm") or bone.ends_with("LowerArm"): return 4
	return 1 if bone in ["Spine", "Chest", "UpperChest", "LeftShoulder", "RightShoulder"] else 0


static func _patches(index: PackedInt32Array, count: int) -> PackedInt32Array:
	var up := PackedInt32Array(range(count))
	for t in range(0, index.size(), 3):
		var a := _top(up, index[t])
		for k in [1, 2]:
			var b := _top(up, index[t + k])
			up[b] = a
	for v in count: up[v] = _top(up, v)
	return up


static func _top(up: PackedInt32Array, v: int) -> int:
	while up[v] != v: v = up[v]
	return v


# --- limbs without a pack

static func _mannequin() -> Node3D:
	var body := Node3D.new()
	body.name = "Mannequin"
	var rig := Skeleton3D.new()
	rig.name = "Skeleton3D"
	body.add_child(rig)
	var profile := SkeletonProfileHumanoid.new()
	# Godot's reference is a child of 1.5 m.
	const GROWN := 1.2
	for i in profile.bone_size:
		rig.add_bone(profile.get_bone_name(i))
		rig.set_bone_parent(i, rig.find_bone(profile.get_bone_parent(i)))
		var rest := profile.get_reference_pose(i)
		rig.set_bone_rest(i, Transform3D(rest.basis, rest.origin * GROWN))
	rig.reset_bone_poses()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for row in [["Hips", "Spine", 0.15], ["Spine", "Chest", 0.145], ["Chest", "UpperChest", 0.155], ["UpperChest", "Neck", 0.15], ["Neck", "Head", 0.055], ["Head", "", 0.11]]:
		_limb(tool, rig, row[0], row[1], row[2])
	for side in ["Left", "Right"]:
		for row in [["Shoulder", "UpperArm", 0.07], ["UpperArm", "LowerArm", 0.055], ["LowerArm", "Hand", 0.045], ["Hand", "MiddleProximal", 0.05],
				["UpperLeg", "LowerLeg", 0.085], ["LowerLeg", "Foot", 0.06], ["Foot", "Toes", 0.05]]:
			_limb(tool, rig, side + row[0], side + row[1], row[2])
	var who := MeshInstance3D.new()
	who.name = "Body"
	who.mesh = tool.commit()
	who.mesh.surface_set_material(0, _paint(null, false))
	rig.add_child(who)
	who.skin = rig.create_skin_from_rest_transforms()
	who.skeleton = NodePath("..")
	return body


static func _limb(tool: SurfaceTool, rig: Skeleton3D, from: String, to: String, radius: float) -> void:
	var bone := rig.find_bone(from)
	var a := rig.get_bone_global_rest(bone).origin
	var b := rig.get_bone_global_rest(rig.find_bone(to)).origin if to else a + Vector3.UP * 0.14
	var shape := CapsuleMesh.new()
	shape.radius = radius
	shape.height = a.distance_to(b) + radius * 2.0
	shape.radial_segments = 12
	shape.rings = 3
	var place := Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	var arrays := shape.get_mesh_arrays()
	var slot: Color = [Color(0, 0, 0, 0), Color(1, 0, 0, 0), Color(0, 1, 0, 0), Color(0, 0, 1, 0), Color(0, 0, 0, 1)][_kind(from)]
	for v in arrays[Mesh.ARRAY_INDEX]:
		var at: Vector3 = place * arrays[Mesh.ARRAY_VERTEX][v]
		tool.set_normal(place.basis * arrays[Mesh.ARRAY_NORMAL][v])
		tool.set_uv(Vector2.ZERO)
		tool.set_color(slot)
		tool.set_custom(0, Color(at.x, at.y, at.z, 1.0))
		tool.set_bones(PackedInt32Array([bone, 0, 0, 0]))
		tool.set_weights(PackedFloat32Array([1, 0, 0, 0]))
		tool.add_vertex(at)
