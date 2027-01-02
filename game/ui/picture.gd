extends Control
## Everything Novino's screens draw instead of loading: icons, the title view, the senior's portrait and the two photographs. A picture is a list of plain
## shapes for a size, so that it needs no import and stays sharp at any scale.
##   ["rect", Rect2, Color]  ["poly", points, Color]  ["line", points, Color, width]  ["disc", centre, radius, Color]
##   ["ring", centre, radius, Color, width, from, to]

const HAIRS := ["crop", "fringe", "quiff", "tousled"]
## Whether a performer of the studio plays Phong (place/people/studio.gd). Then `crop` is that performer's own hair, which is longer.
static var own_hair := false
const SKIN := Color("e8b58c")
const HAIR := Color("1d1a20")
## Garment, trim.
const OUTFITS := {"uniform": [Color("11204a"), Color("f4f6fa")], "sapphire": [Color("2b66d9"), Color("9fd0ff")],
	"haiau": [Color("22262e"), Color("ff8a3d")], "lagoon": [Color("27b7a4"), Color("ffe7a0")]}

var shapes := Callable():
	set(value):
		shapes = value
		queue_redraw()
## For pictures that show how much of something is left.
var amount := 0.0:
	set(value):
		if value == amount: return
		amount = value
		queue_redraw()


func _draw() -> void:
	if not shapes.is_valid(): return
	for s in shapes.call(size):
		match s[0]:
			"rect": draw_rect(s[1], s[2])
			"poly": draw_colored_polygon(s[1], s[2])
			"line": draw_polyline(s[1], s[2], s[3], true)
			"disc": draw_circle(s[1], s[2], s[3], true, -1.0, true)
			"ring": draw_arc(s[1], s[2], s[5], s[6], 48, s[3], s[4], true)


static func _at(points: Array, size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, points.size(), 2): out.append(Vector2(points[i], points[i + 1]) * size)
	return out


static func _oval(centre: Vector2, radii: Vector2, from := 0.0, to := TAU, steps := 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	# A whole turn would give its first point twice.
	for i in steps + (0 if is_equal_approx(to - from, TAU) else 1):
		out.append(centre + Vector2.from_angle(from + (to - from) * i / steps) * radii)
	return out


static func _ring(centre: Vector2, radius: float, color: Color, width: float, from := 0.0, to := TAU) -> Array:
	return ["ring", centre, radius, color, width, from, to]


static func star(centre: Vector2, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10: out.append(centre + Vector2.from_angle(-PI / 2 + i * PI / 5) * radius * (1.0 if i % 2 == 0 else 0.46))
	return out


static func icon(kind: String, z: Vector2, c: Color) -> Array:
	var w := z.x
	var thick := maxf(1.5, w * 0.1)
	match kind:
		"star": return [["poly", star(z * Vector2(0.5, 0.53), w * 0.5), c]]
		"day": return [["line", _at([.12, .2, .88, .2, .88, .88, .12, .88, .12, .2], z), c, thick], ["rect", Rect2(z * Vector2(.12, .2), z * Vector2(.76, .2)), c],
			["line", _at([.32, .06, .32, .25], z), c, thick], ["line", _at([.68, .06, .68, .25], z), c, thick]]
		"coin": return [["disc", z * 0.5, w * 0.46, c], _ring(z * 0.5, w * 0.32, Color("8a5a00"), thick * 0.7), ["rect", Rect2(z * Vector2(.45, .33), z * Vector2(.1, .34)), Color("8a5a00")]]
		"conduct": return [["poly", _at([.5, .04, .9, .18, .86, .6, .5, .96, .14, .6, .1, .18], z), c], ["line", _at([.3, .48, .45, .64, .72, .32], z), Color("0b1220"), thick]]
		"flag": return [["line", _at([.2, .06, .2, .96], z), c, thick], ["poly", _at([.2, .1, .9, .3, .2, .54], z), c]]
		"hands": return [["rect", Rect2(z * Vector2(.18, .36), z * Vector2(.64, .4)), c], ["disc", z * Vector2(.26, .36), w * .1, c], ["disc", z * Vector2(.42, .33), w * .1, c],
			["disc", z * Vector2(.58, .33), w * .1, c], ["disc", z * Vector2(.74, .36), w * .1, c], ["rect", Rect2(z * Vector2(.3, .76), z * Vector2(.4, .18)), c]]
		"bat": return [["line", _at([.12, .88, .45, .55], z), c, w * .1], ["line", _at([.42, .58, .86, .14], z), c, w * .24], ["disc", z * Vector2(.13, .87), w * .09, c]]
		"stick": return [["line", _at([.12, .1, .6, .62], z), c, w * .09], ["poly", _at([.5, .62, .66, .5, .94, .8, .74, .96], z), c]]
		"brick": return [["poly", _at([.3, .08, .42, .08, .6, .56, .12, .56], z), c], ["rect", Rect2(z * Vector2(.06, .6), z * Vector2(.42, .3)), c], ["rect", Rect2(z * Vector2(.53, .6), z * Vector2(.42, .3)), c]]
		"boxing": return [["disc", z * Vector2(.46, .38), w * .32, c], ["disc", z * Vector2(.76, .5), w * .15, c], ["rect", Rect2(z * Vector2(.26, .7), z * Vector2(.42, .22)), c]]
		"muay_thai": return [["line", _at([.14, .86, .5, .16, .9, .56], z), c, w * .2], ["disc", z * Vector2(.5, .18), w * .13, c]]
		"wing_chun": return [["line", _at([.12, .9, .72, .12], z), c, w * .17], ["line", _at([.88, .9, .56, .5], z), c, w * .17], ["line", _at([.42, .32, .28, .14], z), c, w * .17]]
		"camera": return [["rect", Rect2(z * Vector2(.06, .26), z * Vector2(.58, .5)), c], ["poly", _at([.68, .46, .95, .28, .95, .74, .68, .56], z), c]]
		"slow": return [["poly", _at([.18, .08, .82, .08, .5, .5], z), c], ["poly", _at([.5, .5, .82, .92, .18, .92], z), c]]
		"shock": return [["disc", z * 0.5, w * .11, c], _ring(z * 0.5, w * .27, c, thick), _ring(z * 0.5, w * .44, Color(c, 0.55), thick)]
		"shake": return [["rect", Rect2(z * Vector2(.32, .22), z * Vector2(.36, .56)), c], ["line", _at([.2, .3, .1, .44, .2, .56, .1, .7], z), c, thick], ["line", _at([.8, .3, .9, .44, .8, .56, .9, .7], z), c, thick]]
		"quality": return bars(z, 3, c)
		"language": return [_ring(z * 0.5, w * .42, c, thick * .8), ["line", _oval(z * 0.5, z * Vector2(.18, .42)) + PackedVector2Array([z * Vector2(.68, .5)]), c, thick * .8], ["line", _at([.08, .5, .92, .5], z), c, thick * .8]]
		"close": return [["line", _at([.2, .2, .8, .8], z), c, thick], ["line", _at([.8, .2, .2, .8], z), c, thick]]
		"bus": return [["rect", Rect2(z * Vector2(.1, .14), z * Vector2(.8, .62)), c], ["rect", Rect2(z * Vector2(.18, .24), z * Vector2(.28, .24)), Color("0b1220")], ["rect", Rect2(z * Vector2(.54, .24), z * Vector2(.28, .24)), Color("0b1220")],
			["disc", z * Vector2(.28, .62), w * .05, Color("0b1220")], ["disc", z * Vector2(.72, .62), w * .05, Color("0b1220")], ["rect", Rect2(z * Vector2(.18, .76), z * Vector2(.16, .12)), c], ["rect", Rect2(z * Vector2(.66, .76), z * Vector2(.16, .12)), c]]
		"back": return [["line", _at([.66, .14, .3, .5, .66, .86], z), c, thick]]
		"next": return [["line", _at([.34, .14, .7, .5, .34, .86], z), c, thick]]
		"paper": return [["poly", _at([.18, .06, .62, .06, .84, .28, .84, .94, .18, .94], z), c], ["line", _at([.32, .5, .7, .5], z), Color("0b1220"), thick * .7], ["line", _at([.32, .7, .7, .7], z), Color("0b1220"), thick * .7]]
	push_error("No icon called " + kind)
	return []


## Three rising bars, as many lit as `lit`.
static func bars(z: Vector2, lit: int, c: Color) -> Array:
	var out := []
	for i in 3: out.append(["rect", Rect2(z * Vector2(.1 + i * .3, .62 - i * .26), z * Vector2(.2, .3 + i * .26)), c if i < lit else Color(c, 0.25)])
	return out


## `shown` of `count` segments. Full glows.
static func segments(z: Vector2, count: int, shown: int, glow: float) -> Array:
	var gold := Color("ffc83d")
	var full := shown >= count
	var out := []
	if full: out.append(["rect", Rect2(Vector2(-4, -4), z + Vector2(8, 8)), Color(gold, 0.22 + 0.25 * glow)])
	var gap := 4.0
	var each := (z.x - gap * (count - 1)) / count
	for i in count:
		var at := Rect2(i * (each + gap), 0, each, z.y)
		out.append(["rect", at, (gold.lightened(0.35 * glow) if full else gold.lerp(Color("ff8a3d"), 1.0 - float(i) / count)) if i < shown else Color(1, 1, 1, 0.16)])
	return out


static func ring(z: Vector2, left: float) -> Array:
	var gold := Color("ffc83d")
	return [["disc", z * 0.5, z.x * .36, Color(0.035, 0.065, 0.11, 0.88)], _ring(z * 0.5, z.x * .4, Color(gold, 0.28), 6.0),
		_ring(z * 0.5, z.x * .4, gold, 6.0, -PI / 2, -PI / 2 + TAU * clampf(left, 0.001, 1.0))]


static func diamond(z: Vector2, left: float) -> Array:
	var red := Color("ff3b41")
	var out := [["poly", _at([.5, .1, .9, .5, .5, .9, .1, .5], z), Color("a3121c")]]
	var far := lerpf(.4, .5, clampf(left, 0.0, 1.0))
	out.append(["line", _at([.5, .5 - far, .5 + far, .5, .5, .5 + far, .5 - far, .5, .5, .5 - far], z), red.lightened(0.15), 4.0])
	return out


## Late sun over the towers, the lagoon and its white sand.
static func view(z: Vector2) -> Array:
	var out := []
	var bands := 72
	for i in bands:
		var t := float(i) / (bands - 1)
		var sky := Color("17386b").lerp(Color("ff9d6b"), t * 1.6) if t < 0.62 else Color("ff9d6b").lerp(Color("ffd9a0"), (t - 0.62) / 0.38)
		out.append(["rect", Rect2(0, z.y * .7 * i / bands, z.x, z.y * .7 / bands + 1), sky])
	out.append(["disc", z * Vector2(.72, .56), z.y * .1, Color("fff0c2")])
	var tall := [.3, .42, .36, .5, .33, .46, .27, .39, .52, .35, .44, .31, .4]
	for i in tall.size():
		var at := Rect2(z.x * (.005 + i * .078), z.y * (.7 - tall[i] * .62), z.x * .056, z.y * tall[i] * .62)
		out.append(["rect", at, Color("223a63").lerp(Color("3d4a78"), float(i % 3) / 2.0)])
		for row in int(at.size.y / 20.0) - 1:
			for column in 4:
				if (row * 7 + column * 5 + i * 3) % 4 == 0: out.append(["rect", Rect2(at.position + Vector2(at.size.x * (.14 + column * .2), 12 + row * 20), Vector2(at.size.x * .11, 7)), Color("ffd98a")])
	out.append(["rect", Rect2(0, z.y * .7, z.x, z.y * .19), Color("1d8f9c")])
	for i in 9: out.append(["rect", Rect2(z.x * (.62 + .013 * (i % 4)), z.y * (.712 + i * .018), z.x * (.2 - .016 * i), 3), Color(1, 0.93, 0.76, 0.65)])
	out.append(["poly", _at([0, .9, .3, .86, .65, .885, 1, .84, 1, 1, 0, 1], z), Color("f6ead2")])
	return out


## The crest of VeryGoodSchool: red over blue, and a gold star that is too large for it (docs/PARODY_SIGNS.md).
static func _crest(at: Vector2, r: float) -> Array:
	var low := PackedVector2Array()
	for i in 9: low.append(at + Vector2(-cos(PI * i / 8.0), sin(PI * i / 8.0) * 1.25) * r)
	var star := PackedVector2Array()
	for i in 10: star.append(at + Vector2.from_angle(PI * i / 5.0 - PI * .5) * r * (1.15 if i % 2 == 0 else .55))
	return [["poly", PackedVector2Array([at + Vector2(-r, -r * .85), at + Vector2(r, -r * .85), at + Vector2(r, 0), at + Vector2(-r, 0)]), Color("c8202c")],
		["poly", low, Color("2448b8")], ["poly", star, Color("f0b323")]]


## Head and shoulders of the senior.
static func portrait(z: Vector2, hair: String, outfit: String) -> Array:
	var cloth: Color = OUTFITS[outfit][0]
	var trim: Color = OUTFITS[outfit][1]
	var head := z * Vector2(.5, .42)
	var radii := z * Vector2(.17, .22)
	var out := [["poly", _at([.42, .55, .58, .55, .6, .76, .4, .76], z), SKIN.darkened(0.14)],
		["poly", _at([.38, .69, .62, .69, .86, .78, .95, 1, .05, 1, .14, .78], z), cloth]]
	match outfit:
		"uniform":
			out += [["poly", _at([.43, .7, .57, .7, .51, .86], z), SKIN.darkened(0.14)], ["line", _at([.505, .85, .505, .98], z), cloth.darkened(0.4), 1.5], ["disc", z * Vector2(.505, .92), z.x * .01, cloth.lightened(0.35)]]
			for side in [-1, 1]:
				out.append(["poly", _at([.5 + .1 * side, .67, .5 + .17 * side, .75, .5 + .1 * side, .92, .5 + .01 * side, .845], z), cloth.lightened(0.07)])
				out.append(["line", _at([.5 + .155 * side, .75, .5 + .098 * side, .895, .5 + .022 * side, .835], z), trim, z.x * .012])
				out.append(["line", _at([.5 + .136 * side, .752, .5 + .094 * side, .868, .5 + .03 * side, .818], z), Color("f0b323"), z.x * .009])
			out += _crest(z * Vector2(.71, .915), z.x * .04)
		"sapphire": out += [["line", _at([.35, .72, .42, .82, .58, .82, .65, .72], z), cloth.darkened(0.3), z.x * .05], ["line", _at([.45, .83, .44, .96], z), trim, 2.0], ["line", _at([.55, .83, .56, .96], z), trim, 2.0]]
		"haiau": out += [["poly", _at([.42, .7, .58, .7, .55, 1, .45, 1], z), Color("e8edf3")], ["line", _at([.16, .82, .4, .92], z), trim, z.x * .035], ["line", _at([.84, .82, .6, .92], z), trim, z.x * .035]]
		"lagoon": out += [["poly", _at([.42, .69, .58, .69, .5, .86], z), SKIN], ["disc", z * Vector2(.26, .88), z.x * .035, trim], ["disc", z * Vector2(.72, .85), z.x * .035, trim], ["disc", z * Vector2(.62, .95), z.x * .03, trim], ["disc", z * Vector2(.39, .94), z.x * .025, trim]]
	out += [["disc", head + Vector2(-radii.x, z.y * .02), z.x * .035, SKIN.darkened(0.08)], ["disc", head + Vector2(radii.x, z.y * .02), z.x * .035, SKIN.darkened(0.08)], ["poly", _oval(head, radii), SKIN]]
	for side in [-1, 1]:
		out.append(["disc", head + z * Vector2(.068 * side, .025), z.x * .017, HAIR])
		out.append(["line", PackedVector2Array([head + z * Vector2(.035 * side, -.03), head + z * Vector2(.1 * side, -.04)]), HAIR, z.x * .018])
	out.append(["line", _oval(head + z * Vector2(.01, .085), z * Vector2(.055, .03), 0.3, 2.6, 8), Color("8b3f36"), z.x * .014])
	var cap := _oval(head + z * Vector2(0, -.015), radii * Vector2(1.09, 1.1), PI * 1.02, PI * 1.98)
	if hair == "crop" and own_hair:
		hair = "own"
		cap = _oval(head + z * Vector2(0, -.02), radii * Vector2(1.25, 1.24), PI * 0.95, PI * 2.05)
	match hair:
		"own": cap += _at([.665, .43, .65, .35, .6, .3, .53, .275, .47, .3, .4, .33, .355, .37, .335, .43], z)
		"crop": cap += _at([.6, .3, .4, .3], z)
		"fringe": cap += _at([.66, .39, .6, .34, .56, .39, .49, .33, .44, .39, .38, .33, .34, .4], z)
		"quiff":
			cap += _at([.62, .29, .38, .31], z)
			out.append(["poly", _at([.36, .28, .34, .15, .46, .08, .62, .09, .7, .19, .64, .29], z), HAIR])
		"tousled":
			cap += _at([.65, .37, .58, .31, .52, .36, .45, .3, .37, .36], z)
			for i in 5: out.append(["poly", _at([.31 + i * .075, .27, .32 + i * .08, .1 + .025 * absf(i - 2), .42 + i * .07, .24], z), HAIR])
	out.append(["poly", cap, HAIR])
	return out


## 06:55 on the gate camera: two basketball jerseys and a crate.
static func gate_camera(z: Vector2) -> Array:
	var out := [["rect", Rect2(Vector2.ZERO, z), Color("59615f")], ["poly", _at([0, .62, 1, .5, 1, 1, 0, 1], z), Color("8a918d")], ["rect", Rect2(0, 0, z.x, z.y * .2), Color("333a39")],
		["rect", Rect2(z * Vector2(.42, .5), z * Vector2(.19, .22)), Color("c7c2ad")], ["line", _at([.42, .57, .61, .57], z), Color("8e8973"), 2.0]]
	for man in [[.36, .0, Color("2c3231")], [.67, -.09, Color("22282a")]]:
		var x: float = man[0]
		var y: float = man[1]
		out += [["disc", z * Vector2(x, .33 + y), z.y * .07, man[2]], ["poly", _at([x - .035, .41 + y, x + .035, .41 + y, x + .03, .68, x - .03, .68], z), man[2]],
			["line", _at([x, .5, .515, .58], z), man[2], z.y * .045], ["line", _at([x - .015, .66, x - .03, .9], z), man[2], z.y * .055], ["line", _at([x + .015, .66, x + .03, .9], z), man[2], z.y * .055]]
	# The taller one's shoes are what gives him away.
	for x in [.635, .7]: out.append(["rect", Rect2(z * Vector2(x, .88), z * Vector2(.032, .055)), Color("ff7a1a")])
	for y in range(0, int(z.y), 5): out.append(["rect", Rect2(0, y, z.x, 1), Color(0, 0, 0, 0.2)])
	return out


## The class on the sand, for the last page.
static func class_photo(z: Vector2) -> Array:
	var out := [["rect", Rect2(Vector2.ZERO, z), Color("fdfcf8")]]
	var inner := z * Vector2(.92, .8)
	var corner := z * Vector2(.04, .05)
	for s in view(inner):
		match s[0]:
			"rect": out.append(["rect", Rect2(s[1].position + corner, s[1].size), s[2]])
			"disc": out.append(["disc", s[1] + corner, s[2], s[3]])
			"poly": out.append(["poly", Transform2D(0, corner) * s[1], s[2]])
	var shirts := [Color("f4f6fa"), Color("ff8a3d"), Color("2b66d9"), Color("e85d8f"), Color("27b7a4")]
	for i in shirts.size():
		var at := corner + inner * Vector2(.2 + i * .15, .7 + .02 * (i % 2))
		out += [["disc", at, inner.y * .055, SKIN], ["disc", at - Vector2(0, inner.y * .02), inner.y * .05, HAIR], ["poly", PackedVector2Array([at + inner * Vector2(-.045, .06), at + inner * Vector2(.045, .06), at + inner * Vector2(.05, .27), at + inner * Vector2(-.05, .27)]), shirts[i]]]
	return out
