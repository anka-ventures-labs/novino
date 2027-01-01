extends RefCounted
## Bodies of different builds from the two that the clothes were cut for: lean and old, round, an athlete, a tall girl, a small one.
##
##   var build := Build.of("nam", base)       base is a row of rig.json: where every bone of that sex lies at rest. Null keeps the body as it was cut
##   build.at[bone]                           where that bone lies now
##   build.grown[bone]                        what the shape round that bone is stretched by, for the bind of a skin
##
## No bone is ever scaled. A bone lies farther out or nearer, and the skin of clothes, neck and hair is bound to it through a stretch of its own. Two bones
## that meet stretch the place where they meet to the same point, so nothing tears, and a sleeve, a collar and what is in it go together. Hands, shoes and
## the head keep their size, and the shoes stay exactly where they were: grips, soles and eyes know nothing of all this.

## Shares of the body as it was cut. legs, back, reach: lengths. chest, waist, hips: breadth. deep: from front to back. arm, thigh, neck: how thick.
## shoulders: how far apart the arms begin, as broad as the chest if nothing is said.
## belly: metres that weight settles in front, in cloth.gdshader. Whoever is missing has the plain body.
## Everybody at school is slim for eighteen. The player keeps the plain lengths and arms that begin at the
## plain place, because the camera, the scooter and the fights were set for them: with narrower shoulders the left fist is 4 cm off a bat.
const BUILDS := {
	"player": {"legs": 1.0, "back": 1.0, "reach": 1.0, "shoulders": 1.0, "chest": 0.905, "waist": 0.90, "hips": 0.925, "deep": 0.955, "arm": 0.88, "thigh": 0.90, "neck": 0.90},
	"nam": {"legs": 0.945, "back": 0.975, "reach": 0.955, "chest": 0.952, "waist": 0.968, "hips": 0.975, "deep": 0.95, "arm": 0.965, "thigh": 0.975, "neck": 0.955},
	"khanh": {"legs": 1.025, "back": 1.01, "reach": 1.01, "chest": 0.915, "waist": 0.895, "hips": 0.915, "deep": 0.88, "arm": 0.875, "thigh": 0.90, "neck": 0.895},
	"duc": {"legs": 1.015, "back": 1.02, "reach": 1.01, "chest": 0.985, "waist": 0.915, "hips": 0.94, "deep": 0.94, "arm": 0.985, "thigh": 0.965, "neck": 0.975},
	"tu": {"legs": 0.985, "back": 0.97, "reach": 0.99, "chest": 0.885, "waist": 0.865, "hips": 0.885, "deep": 0.85, "arm": 0.83, "thigh": 0.85, "neck": 0.87},
	"long": {"legs": 0.995, "back": 1.012, "reach": 1.0, "chest": 1.042, "waist": 1.036, "hips": 1.012, "deep": 1.048, "arm": 1.06, "thigh": 1.036, "neck": 1.072},
	"chu_tam": {"legs": 0.93, "back": 0.92, "reach": 0.965, "chest": 0.906, "waist": 0.865, "hips": 0.892, "deep": 0.852, "arm": 0.784, "thigh": 0.825, "neck": 0.838, "belly": 0.004},
	"chu_hung": {"legs": 0.955, "back": 0.99, "reach": 0.98, "chest": 1.113, "waist": 1.225, "hips": 1.162, "deep": 1.212, "arm": 1.225, "thigh": 1.175, "neck": 1.275, "belly": 0.046},
	"bql_guard": {"legs": 0.965, "back": 0.98, "reach": 0.98, "chest": 1.024, "waist": 1.048, "hips": 1.018, "deep": 1.048, "arm": 1.072, "thigh": 1.036, "neck": 1.084, "belly": 0.008},
	"varsity_jock": {"legs": 1.005, "back": 1.005, "reach": 1.0, "chest": 0.965, "waist": 0.915, "hips": 0.935, "deep": 0.93, "arm": 0.96, "thigh": 0.955, "neck": 0.955},
	"haiau_rider": {"legs": 0.96, "back": 0.965, "reach": 0.97, "chest": 0.961, "waist": 0.948, "hips": 0.954, "deep": 0.935, "arm": 0.935, "thigh": 0.935, "neck": 0.961},
	"vinuni_bro": {"legs": 1.01, "back": 0.99, "reach": 1.0, "chest": 0.935, "waist": 0.93, "hips": 0.945, "deep": 0.92, "arm": 0.92, "thigh": 0.935, "neck": 0.925},
	"villa_prefect": {"legs": 0.98, "back": 0.985, "reach": 0.985, "chest": 0.905, "waist": 0.895, "hips": 0.915, "deep": 0.89, "arm": 0.88, "thigh": 0.905, "neck": 0.90},
	"linh": {"legs": 0.965, "back": 0.965, "reach": 0.965, "chest": 0.92, "waist": 0.915, "hips": 0.94, "deep": 0.915, "arm": 0.87, "thigh": 0.915, "neck": 0.92},
	"my": {"legs": 0.98, "back": 0.985, "reach": 0.98, "chest": 1.0, "waist": 0.955, "hips": 1.067, "deep": 1.03, "arm": 1.0, "thigh": 1.075, "neck": 0.97},
	"chi": {"legs": 1.025, "back": 0.99, "reach": 1.01, "chest": 1.014, "waist": 0.937, "hips": 0.965, "deep": 0.93, "arm": 0.958, "thigh": 0.944, "neck": 0.958},
	"trang": {"legs": 0.905, "back": 0.945, "reach": 0.93, "chest": 0.955, "waist": 0.985, "hips": 1.0, "deep": 0.975, "arm": 0.96, "thigh": 1.0, "neck": 0.965},
	"student": {"legs": 0.93, "back": 0.94, "reach": 0.94, "chest": 0.935, "waist": 0.95, "hips": 0.965, "deep": 0.96, "arm": 0.91, "thigh": 0.955, "neck": 0.935},
	"co_lan": {"legs": 0.95, "back": 0.97, "reach": 0.96, "chest": 1.028, "waist": 1.084, "hips": 1.084, "deep": 1.098, "arm": 1.056, "thigh": 1.07, "neck": 1.0, "belly": 0.006},
	"adult_resident": {"legs": 0.935, "back": 0.96, "reach": 0.95, "chest": 1.078, "waist": 1.182, "hips": 1.149, "deep": 1.169, "arm": 1.195, "thigh": 1.169, "neck": 1.104, "belly": 0.014},
	# The people of the street, see place/strangers.gd. They take the place of somebody of the crowd in plain sight, in clothes cut from that very body. So chest, waist and hips go
	# by nearly the same share: the crowd is drawn by that share too (drawn() below), and nobody grows broader or slimmer at the change. f6, f7, m6 and m7 have a borrowed head.
	"street_f1": {"legs": 1.0, "back": 0.99, "reach": 0.99, "chest": 0.965, "waist": 0.96, "hips": 0.975, "deep": 0.965, "arm": 0.945, "thigh": 0.965, "neck": 0.95},
	"street_f2": {"legs": 0.965, "back": 0.975, "reach": 0.97, "chest": 0.965, "waist": 0.965, "hips": 0.98, "deep": 0.97, "arm": 0.955, "thigh": 0.97, "neck": 0.955},
	"street_f3": {"legs": 0.945, "back": 0.965, "reach": 0.955, "chest": 0.99, "waist": 1.005, "hips": 1.005, "deep": 1.0, "arm": 0.985, "thigh": 0.99, "neck": 0.98},
	"street_f4": {"legs": 0.98, "back": 0.955, "reach": 0.965, "chest": 0.935, "waist": 0.93, "hips": 0.945, "deep": 0.935, "arm": 0.915, "thigh": 0.935, "neck": 0.93},
	"street_f5": {"legs": 0.925, "back": 0.945, "reach": 0.94, "chest": 0.985, "waist": 1.0, "hips": 1.0, "deep": 0.995, "arm": 0.98, "thigh": 0.985, "neck": 0.985},
	"street_f6": {"legs": 0.955, "back": 0.965, "reach": 0.96, "chest": 0.97, "waist": 0.975, "hips": 0.985, "deep": 0.975, "arm": 0.96, "thigh": 0.97, "neck": 0.96},
	"street_f7": {"legs": 0.94, "back": 0.945, "reach": 0.945, "chest": 0.935, "waist": 0.935, "hips": 0.95, "deep": 0.945, "arm": 0.92, "thigh": 0.94, "neck": 0.935},
	"street_m1": {"legs": 0.99, "back": 0.985, "reach": 0.985, "chest": 0.965, "waist": 0.96, "hips": 0.965, "deep": 0.96, "arm": 0.945, "thigh": 0.96, "neck": 0.95},
	"street_m2": {"legs": 0.965, "back": 0.985, "reach": 0.98, "chest": 1.01, "waist": 1.03, "hips": 1.015, "deep": 1.03, "arm": 1.02, "thigh": 1.015, "neck": 1.03},
	"street_m3": {"legs": 0.945, "back": 0.94, "reach": 0.965, "chest": 0.935, "waist": 0.925, "hips": 0.935, "deep": 0.92, "arm": 0.89, "thigh": 0.92, "neck": 0.9},
	"street_m4": {"legs": 1.005, "back": 0.98, "reach": 0.99, "chest": 0.94, "waist": 0.935, "hips": 0.94, "deep": 0.93, "arm": 0.91, "thigh": 0.93, "neck": 0.92},
	"street_m5": {"legs": 1.015, "back": 1.005, "reach": 1.0, "chest": 0.985, "waist": 0.965, "hips": 0.965, "deep": 0.975, "arm": 0.99, "thigh": 0.975, "neck": 0.99},
	"street_m6": {"legs": 1.01, "back": 0.99, "reach": 1.0, "chest": 0.95, "waist": 0.95, "hips": 0.955, "deep": 0.945, "arm": 0.935, "thigh": 0.95, "neck": 0.94},
	"street_m7": {"legs": 0.98, "back": 0.985, "reach": 0.985, "chest": 0.935, "waist": 0.93, "hips": 0.94, "deep": 0.93, "arm": 0.92, "thigh": 0.935, "neck": 0.925}}

## Metres from the joint of the head to the top of the skull.
const CROWN := 0.21

static var _made := {}

var id := ""
var at: Array[Vector3] = []
var grown: Array[Basis] = []
var belly := 0.0


static func of(who: String, sex: String, bones: Dictionary) -> RefCounted:
	if not BUILDS.has(who): return null
	if not _made.has(who): _made[who] = new(who, sex, bones)
	return _made[who]


static func forget() -> void: _made.clear()


## How broad, tall and deep that body is as shares of the plain one: what somebody of the crowd is scaled by to look the same.
static func drawn(who: String, sex: String, bones: Dictionary) -> Vector3:
	var build := of(who, sex, bones)
	if not build: return Vector3.ONE
	var b: Dictionary = BUILDS[who]
	var head: int = bones.names.find("Head")
	return Vector3((b.chest + b.waist + b.hips) / 3.0, (build.at[head].y + CROWN) / (bones.at[sex][head][1] + CROWN), b.deep)


func _init(who: String, sex: String, bones: Dictionary) -> void:
	id = who
	var b: Dictionary = BUILDS[who]
	belly = b.get("belly", 0.0)
	var was: Array[Vector3] = []
	for p: Array in bones.at[sex]: was.append(Vector3(p[0], p[1], p[2]))
	var names: Array = bones.names
	var to := func(bone: String) -> Vector3: return was[names.find(bone)]
	for i in names.size():
		var bone: String = names[i]
		var side := bone.substr(0, 4 if bone.begins_with("Left") else 5)
		match bone.trim_prefix("Left").trim_prefix("Right"):
			"Hips": grown.append(Basis.from_scale(Vector3(b.hips, b.back, lerpf(1.0, b.deep, 0.7))))
			"Spine": grown.append(Basis.from_scale(Vector3(b.waist, b.back, b.deep)))
			"Chest": grown.append(Basis.from_scale(Vector3((b.waist + b.chest) * 0.5, b.back, b.deep)))
			"UpperChest": grown.append(Basis.from_scale(Vector3(b.chest, b.back, b.deep)))
			"Shoulder":
				# From where the chest leaves off to where the arm begins.
				var arm: float = to.call(side + "UpperArm").x
				grown.append(Basis.from_scale(Vector3((arm * b.get("shoulders", b.chest) - was[i].x * b.chest) / (arm - was[i].x), b.back, b.deep)))
			"Neck": grown.append(Basis.from_scale(Vector3(b.neck, b.back, b.neck)))
			"UpperArm": grown.append(_along(to.call(side + "LowerArm") - was[i], b.reach, b.arm))
			"LowerArm": grown.append(_along(to.call(side + "Hand") - was[i], b.reach, lerpf(1.0, b.arm, 0.55)))
			"UpperLeg": grown.append(_along(to.call(side + "LowerLeg") - was[i], b.legs, b.thigh))
			"LowerLeg": grown.append(_along(to.call(side + "Foot") - was[i], b.legs, lerpf(1.0, b.thigh, 0.6)))
			_: grown.append(Basis())
		var up := int(bones.parents[i])
		at.append(at[up] + grown[up] * (was[i] - was[up]) if up >= 0 else was[i])
	# Both soles stay on the ground and under the same place. The rest of the body goes to them.
	var foot := names.find("LeftFoot")
	var off := (was[foot] - at[foot]) * Vector3(0, 1, 1)
	for i in at.size(): at[i] += off


# Longer by one share along a limb and thicker by another across it.
static func _along(way: Vector3, long: float, thick: float) -> Basis:
	var d := way.normalized()
	var more := long - thick
	return Basis(Vector3(thick, 0, 0) + d * d.x * more, Vector3(0, thick, 0) + d * d.y * more, Vector3(0, 0, thick) + d * d.z * more)
