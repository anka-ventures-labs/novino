extends RefCounted
## What people of the cast do with their hands and bodies, as keyed poses. place/actor.gd plays them on top of standing or walking, so breath, balance and
## steps go on underneath. Written once for a body of 1.8 m and fitted to the arms, shoulders and hips of whoever does it.
##
## A gesture is {"keys": [[seconds, pose], ...]} and may say
##   hold    [from, to]: it goes round between those two moments until it is let go. Equal ones hold one pose
##   lasts   seconds that it is held if nobody says how long
##   to      what its places go with: "chest" (as they are), "head", "hips", "root" (the ground, for somebody else's hand), "table" (the same as far as
##           the table and the mouth above it) or "knees"
##   walk    it goes on while the actor walks
##   seat    they sit: the hips go down to whatever is behind them, or to so many metres over the feet if it is a number
##   air     the feet hang
##
## A pose has, all of them optional and in metres and radians with +X to the left, +Y up and +Z ahead:
##   L, R        where the middle of the palm is. A key without a hand leaves that arm to the animation
##   Lp, Rp      where the palm looks       La, Ra  where the fingers point       Lt, Rt  where the thumb side looks, in place of the fingers
##   Le, Re      where the elbow points     Lb, Rb  the wrist bent to the palm    Lh, Rh  one of SHAPES in place/wrists.gd
##   hip         the hips moved             lean, twist, side     the back: forward, to the left, onto the left side
##   nod, turn, tilt    the head: down, to the left, onto the left shoulder      sh    both shoulders raised     lf, rf   level places of the ankles

## What people do at a low table was written for one of 0.46 m. This is how much higher the tables are: see TABLE there.
const HIGHER := preload("meal.gd").TABLE.y - 0.46
const Wrists := preload("res://place/wrists.gd")
const EASE_IN := 0.14
## The middle of a tray that is carried, from between the feet.
const TRAY := Vector3(0, 1.10, 0.375)
const EASE_OUT := 0.38
## Nobody is on their feet at once.
const RISE := 0.8
const LE := Vector3(0.45, -1.0, -0.35)
const RE := Vector3(-0.45, -1.0, -0.35)
const ZERO := {"hip": Vector3.ZERO, "lean": 0.0, "twist": 0.0, "side": 0.0, "nod": 0.0, "turn": 0.0, "tilt": 0.0, "sh": 0.0, "Lk": 0.0, "Rk": 0.0}
## The body that they were written for: the middle between the shoulders, the head, the hips and the length of an arm to the wrist.
const WROTE := {"chest": Vector3(0, 1.428, -0.025), "head": Vector3(0, 1.587, 0.008), "hips": 0.895, "arm": 0.557}

static var _known := {}


static func table() -> Dictionary:
	if _known: return _known
	var v := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
	var t := {}
	# --- talking. An open hand that weighs a word, both hands that measure something, and one that throws it away
	t.talk_a = {"walk": true, "keys": [[0.0, {}], [0.34, {"R": v.call(-0.20, 1.17, 0.33), "Rp": v.call(0.62, 0.72, 0.0), "Rh": "open", "nod": -0.03, "twist": 0.05}],
		[0.62, {"R": v.call(-0.22, 1.11, 0.36), "Rp": v.call(0.55, 0.80, 0.0), "Rh": "open", "nod": 0.06, "twist": 0.06}], [0.92, {"R": v.call(-0.23, 1.17, 0.34), "Rp": v.call(0.60, 0.72, 0.1), "Rh": "open", "nod": 0.0}],
		[1.20, {"R": v.call(-0.26, 1.12, 0.35), "Rp": v.call(0.50, 0.82, 0.0), "Rh": "relaxed", "nod": 0.05, "twist": 0.02}], [1.75, {}]]}
	t.talk_b = {"walk": true, "keys": [[0.0, {}], [0.40, {"R": v.call(-0.13, 1.16, 0.33), "L": v.call(0.13, 1.16, 0.33), "Rp": v.call(1, 0.15, 0.0), "Lp": v.call(-1, 0.15, 0.0), "Rh": "relaxed", "Lh": "relaxed", "lean": 0.03}],
		[0.68, {"R": v.call(-0.16, 1.10, 0.35), "L": v.call(0.16, 1.10, 0.35), "Rp": v.call(1, 0.2, 0.0), "Lp": v.call(-1, 0.2, 0.0), "Rh": "open", "Lh": "open", "nod": 0.07, "lean": 0.05}],
		[1.02, {"R": v.call(-0.18, 1.16, 0.33), "L": v.call(0.18, 1.15, 0.33), "Rp": v.call(0.9, 0.35, 0.0), "Lp": v.call(-0.9, 0.35, 0.0), "Rh": "open", "Lh": "open", "nod": -0.02}],
		[1.30, {"R": v.call(-0.20, 1.11, 0.34), "L": v.call(0.20, 1.11, 0.33), "Rp": v.call(0.8, 0.55, 0.0), "Lp": v.call(-0.8, 0.55, 0.0), "Rh": "relaxed", "Lh": "relaxed", "nod": 0.05}], [1.95, {}]]}
	t.talk_c = {"walk": true, "keys": [[0.0, {}], [0.30, {"L": v.call(0.15, 1.18, 0.29), "Lp": v.call(-0.8, 0.1, -0.5), "Lh": "relaxed", "tilt": 0.05}],
		[0.58, {"L": v.call(0.31, 1.13, 0.31), "Lp": v.call(-0.35, 0.85, 0.2), "Lh": "open", "tilt": 0.09, "turn": -0.05, "twist": 0.06}],
		[0.90, {"L": v.call(0.31, 1.10, 0.30), "Lp": v.call(-0.45, 0.80, 0.2), "Lh": "relaxed", "tilt": 0.06}], [1.5, {}]]}
	t.nod = {"walk": true, "keys": [[0.0, {}], [0.20, {"nod": 0.20}], [0.42, {"nod": -0.03}], [0.62, {"nod": 0.14}], [0.95, {}]]}
	t.shake_head = {"walk": true, "keys": [[0.0, {}], [0.20, {"turn": 0.30, "nod": 0.05}], [0.46, {"turn": -0.30, "nod": 0.06}], [0.72, {"turn": 0.22, "nod": 0.06}], [0.96, {"turn": -0.12, "nod": 0.03}], [1.25, {}]]}
	t.shrug = {"keys": [[0.0, {}], [0.36, {"sh": 0.22, "R": v.call(-0.33, 1.13, 0.22), "L": v.call(0.33, 1.13, 0.22), "Rp": v.call(0.25, 0.95, 0.15), "Lp": v.call(-0.25, 0.95, 0.15), "Rh": "open", "Lh": "open", "tilt": 0.14, "nod": -0.04}],
		[0.85, {"sh": 0.20, "R": v.call(-0.34, 1.12, 0.22), "L": v.call(0.34, 1.12, 0.22), "Rp": v.call(0.25, 0.95, 0.15), "Lp": v.call(-0.25, 0.95, 0.15), "Rh": "open", "Lh": "open", "tilt": 0.15}], [1.4, {}]]}
	var points := {"R": v.call(-0.20, 1.40, 0.60), "Rp": v.call(0.45, -0.85, 0.0), "Ra": v.call(0.02, 0.04, 1.0), "Re": v.call(-0.7, -1, 0), "Rh": "point", "twist": 0.10}
	t.point = {"walk": true, "to": "chest", "aims": true, "keys": [[0.0, {}], [0.42, points], [1.15, points], [1.75, {}]]}
	var crossed := {"R": v.call(0.060, 1.175, 0.150), "L": v.call(-0.045, 1.225, 0.195), "Rp": v.call(-0.15, 0.1, -1), "Lp": v.call(0.1, -0.25, -1), "Ra": v.call(1, 0.18, -0.12), "La": v.call(-1, 0.14, -0.22),
		"Re": v.call(-1.0, -1.0, 0.15), "Le": v.call(1.0, -1.0, 0.25), "Rh": "relaxed", "Lh": "relaxed", "lean": -0.03, "sh": 0.02}
	t.arms_crossed = {"hold": [0.6, 0.6], "lasts": 4.0, "keys": [[0.0, {}], [0.6, crossed], [1.1, {}]]}
	var up := {"R": v.call(-0.31, 1.66, 0.17), "L": v.call(0.31, 1.66, 0.17), "Rp": v.call(0.1, 0.1, 1), "Lp": v.call(-0.1, 0.1, 1), "Re": v.call(-1, -0.9, -0.1), "Le": v.call(1, -0.9, -0.1), "Rh": "open", "Lh": "open", "sh": 0.08, "lean": -0.04}
	t.hands_up = {"hold": [0.45, 0.45], "lasts": 2.5, "keys": [[0.0, {}], [0.45, up], [1.0, {}]]}
	var belly := func(lean: float, nod: float) -> Dictionary: return {"R": v.call(-0.03, 1.10, 0.165), "Rp": v.call(0.1, 0.0, -1), "Ra": v.call(1, 0.15, 0.0), "Re": v.call(-1, -0.8, 0.0), "Rh": "relaxed", "lean": lean, "nod": nod, "sh": 0.05}
	t.laugh = {"keys": [[0.0, {}], [0.30, belly.call(-0.10, -0.22)], [0.52, belly.call(0.02, -0.12)], [0.70, belly.call(-0.03, -0.18)], [0.90, belly.call(0.12, 0.02)], [1.08, belly.call(0.07, -0.04)],
		[1.28, belly.call(0.16, 0.08)], [1.46, belly.call(0.10, 0.02)], [1.66, belly.call(0.12, 0.06)], [2.3, {}]]}
	var low := {"lean": 0.24, "nod": 0.36, "sh": -0.05, "hip": v.call(0, -0.025, -0.03)}
	t.slump = {"hold": [0.8, 0.8], "lasts": 4.0, "keys": [[0.0, {}], [0.8, low], [1.6, {}]]}
	# A win, thrown at the sky. One fist, and the whole side goes up with it.
	var cheers := {"R": v.call(-0.24, 1.86, 0.10), "Rp": v.call(0.35, 0.0, 1), "Re": v.call(-1, -0.2, 0.25), "Rh": "fist", "nod": -0.12, "side": 0.05, "sh": 0.05}
	t.raise_fist = {"keys": [[0.0, {}], [0.22, {"R": v.call(-0.24, 1.22, 0.27), "Rp": v.call(0.7, 0.2, -0.6), "Rh": "fist", "lean": 0.06, "hip": v.call(0, -0.03, 0)}], [0.46, cheers], [0.75, cheers.merged({"R": v.call(-0.23, 1.80, 0.11)}, true)], [0.98, cheers], [1.6, cheers], [2.2, {}]]}
	# At ease: the weight on one leg, a thumb at the pocket.
	var eased := {"hip": v.call(0.035, -0.012, 0.0), "side": -0.035, "tilt": 0.03, "L": v.call(0.215, 0.93, 0.085), "Lp": v.call(-0.75, 0.0, -0.45), "Le": v.call(1.0, -0.35, -0.75), "Lh": "relaxed"}
	t.stand_easy = {"hold": [0.7, 4.7], "lasts": 5.0, "keys": [[0.0, {}], [0.7, eased], [2.7, eased.merged({"hip": v.call(0.028, -0.010, 0.0), "nod": 0.03}, true)], [4.7, eased], [5.4, {}]]}
	# Nobody who listens stands on both legs for long. The weight goes over, and after a while it comes back.
	for way in [["shift_l", 1.0], ["shift_r", -1.0]]:
		var over := {"hip": v.call(0.032 * way[1], -0.010, 0.0), "side": -0.030 * way[1], "tilt": 0.025 * way[1]}
		t[way[0]] = {"keys": [[0.0, {}], [0.9, over], [2.2, over.merged({"hip": v.call(0.027 * way[1], -0.008, 0.004)}, true)], [3.6, over], [4.7, {}]]}
	# A friend who helps in a fight.
	t.punch = {"keys": [[0.0, {}], [0.20, {"R": v.call(-0.17, 1.27, 0.20), "Rp": v.call(0.8, -0.3, 0.0), "Rh": "fist", "twist": -0.18, "L": v.call(0.10, 1.36, 0.25), "Lp": v.call(-0.8, 0, -0.3), "Lh": "fist"}],
		[0.34, {"R": v.call(-0.03, 1.42, 0.60), "Rp": v.call(0.15, -1, 0.0), "Ra": v.call(0.05, 0.0, 1), "Re": v.call(-0.7, -0.7, 0), "Rh": "fist", "twist": 0.34, "lean": 0.10, "L": v.call(0.10, 1.36, 0.22), "Lp": v.call(-0.8, 0, -0.3), "Lh": "fist"}],
		[0.54, {"R": v.call(-0.13, 1.33, 0.30), "Rp": v.call(0.7, -0.4, 0.0), "Rh": "fist", "twist": 0.05, "L": v.call(0.10, 1.34, 0.25), "Lp": v.call(-0.8, 0, -0.3), "Lh": "fist"}], [1.0, {}]]}
	# --- two people. Both stand 1.05 m apart, face to face, and the hands meet half way
	var knock := {"R": v.call(-0.06, 1.24, 0.485), "Rp": v.call(0.45, -0.9, 0.0), "Ra": v.call(0.10, 0.0, 1), "Rh": "fist", "Re": v.call(-0.8, -1, 0.0), "twist": 0.12, "lean": 0.04}
	t.fist_bump = {"to": "root", "keys": [[0.0, {}], [0.34, {"R": v.call(-0.16, 1.20, 0.30), "Rp": v.call(0.55, -0.8, 0.0), "Ra": v.call(0.10, 0.1, 1), "Rh": "fist"}], [0.52, knock], [0.66, knock], [1.2, {}]]}
	var shaken := func(y: float) -> Dictionary: return {"R": v.call(-0.015, y, 0.505), "Rp": v.call(1, 0.05, 0.05), "Ra": v.call(0.12, 0.02, 1), "Rh": "wide", "Re": v.call(-0.6, -1, -0.1), "twist": 0.14, "lean": 0.06}
	t.handshake = {"to": "root", "keys": [[0.0, {}], [0.5, shaken.call(1.04)], [0.72, shaken.call(1.075)], [0.94, shaken.call(1.02)], [1.16, shaken.call(1.07)], [1.38, shaken.call(1.03)], [1.6, shaken.call(1.045)], [2.2, {}]]}
	var gives := {"R": v.call(-0.09, 1.14, 0.50), "Rp": v.call(0.62, 0.75, 0.0), "Rh": "pinch", "Re": v.call(-0.5, -1, -0.1), "twist": 0.12, "lean": 0.05}
	t.give = {"to": "root", "keys": [[0.0, {}], [0.55, gives], [1.05, gives], [1.6, {}]]}
	t.take = {"to": "root", "keys": [[0.0, {}], [0.50, {"R": v.call(-0.09, 1.13, 0.51), "Rp": v.call(0.95, 0.30, 0.0), "Rh": "open", "Re": v.call(-0.6, -1, -0.1), "twist": 0.12, "lean": 0.05}],
		[0.72, {"R": v.call(-0.09, 1.14, 0.51), "Rp": v.call(0.95, 0.30, 0.0), "Rh": "pinch", "Re": v.call(-0.6, -1, -0.1), "twist": 0.12, "lean": 0.05}], [1.05, {"R": v.call(-0.13, 1.16, 0.28), "Rp": v.call(0.8, 0.3, -0.4), "Rh": "pinch", "nod": 0.12}], [1.6, {}]]}
	t.toss = {"to": "root", "keys": [[0.0, {}], [0.30, {"R": v.call(-0.27, 0.90, -0.10), "Rp": v.call(0.35, 0.2, 1), "Rh": "grip", "Re": v.call(-0.4, -0.4, -1), "lean": 0.08, "twist": -0.10}],
		[0.50, {"R": v.call(-0.20, 1.12, 0.44), "Rp": v.call(0.45, 0.85, 0.15), "Rh": "open", "Re": v.call(-0.4, -1, -0.2), "lean": 0.04, "twist": 0.12}],
		[0.64, {"R": v.call(-0.17, 1.33, 0.46), "Rp": v.call(0.5, 0.65, -0.35), "Rh": "open", "Re": v.call(-0.5, -1, 0), "twist": 0.14}], [1.15, {}]]}
	t["catch"] = {"to": "root", "keys": [[0.0, {}], [0.28, {"R": v.call(-0.11, 1.38, 0.44), "Rp": v.call(0.35, 0.25, 1), "Rh": "open", "Re": v.call(-0.7, -1, 0.0), "nod": -0.06}],
		[0.38, {"R": v.call(-0.11, 1.36, 0.42), "Rp": v.call(0.35, 0.25, 1), "Rh": "grip", "Re": v.call(-0.7, -1, 0.0)}], [0.66, {"R": v.call(-0.15, 1.12, 0.28), "Rp": v.call(0.75, 0.55, 0.0), "Rh": "grip", "nod": 0.14}], [1.25, {}]]}
	# --- things
	var reads := {"R": v.call(-0.07, 1.235, 0.32), "Rp": v.call(0.30, 0.50, -0.80), "Ra": v.call(0.30, 0.80, 0.52), "Rh": "phone", "nod": 0.30, "lean": 0.03}
	t.hold_phone = {"walk": true, "hold": [0.5, 3.1], "lasts": 5.0, "keys": [[0.0, {}], [0.5, reads], [1.5, reads.merged({"nod": 0.32, "R": v.call(-0.07, 1.23, 0.32)}, true)], [3.1, reads], [3.6, {}]]}
	var calls := {"R": v.call(-0.108, 1.640, 0.035), "Rp": v.call(1, 0.0, 0.10), "Ra": v.call(0.05, 0.85, -0.45), "Re": v.call(-0.65, -1, 0.35), "Rh": "phone", "tilt": -0.07}
	t.phone_call = {"walk": true, "to": "head", "hold": [0.55, 4.0], "lasts": 5.0, "keys": [[0.0, {}], [0.55, calls], [1.7, calls.merged({"nod": 0.06}, true)], [2.8, calls.merged({"turn": 0.08}, true)], [4.0, calls], [4.5, {}]]}
	var slip := {"R": v.call(-0.085, 1.205, 0.315), "L": v.call(0.085, 1.205, 0.315), "Rp": v.call(0.75, 0.25, -0.60), "Lp": v.call(-0.75, 0.25, -0.60), "Rh": "pinch", "Lh": "pinch", "nod": 0.32}
	t.hold_slip = {"hold": [0.55, 3.4], "lasts": 4.0, "keys": [[0.0, {}], [0.55, slip], [2.0, slip.merged({"nod": 0.36, "turn": 0.05}, true)], [3.4, slip], [3.9, {}]]}
	var cake := {"L": v.call(0.05, 1.235, 0.285), "Lp": v.call(-0.12, 1, 0.0), "Lh": "cup"}
	t.blow_candle = {"keys": [[0.0, {}], [0.55, cake], [1.0, cake.merged({"nod": -0.08, "lean": -0.03, "sh": 0.06})], [1.45, cake.merged({"nod": 0.14, "lean": 0.17, "sh": -0.02})], [2.0, cake.merged({"nod": 0.16, "lean": 0.19})], [2.5, cake], [3.1, {}]]}
	var shows := cake.merged({"L": v.call(0.07, 1.27, 0.30), "nod": 0.10}, true)
	t.hold_cake = {"walk": true, "hold": [0.5, 3.3], "lasts": 5.0, "keys": [[0.0, {}], [0.5, shows], [1.9, shows.merged({"L": v.call(0.065, 1.28, 0.305), "nod": 0.05}, true)], [3.3, shows], [3.9, {}]]}
	var wipes := func(x: float, y: float) -> Dictionary: return {"R": v.call(x, y, 0.47 - 0.10 * absf(x + 0.18)), "Rp": v.call(0.05, 0.0, 1), "Ra": v.call(0.12 + x * 0.6, 1, 0.0), "Re": v.call(-1, -0.8, 0.0), "Rh": "flat", "twist": x * 0.35 + 0.05, "nod": -0.03}
	t.wipe_board = {"to": "root", "hold": [0.5, 3.3], "lasts": 5.6, "keys": [[0.0, {}], [0.5, wipes.call(-0.38, 1.58)], [0.95, wipes.call(0.06, 1.56)], [1.4, wipes.call(-0.40, 1.47)], [1.85, wipes.call(0.05, 1.43)], [2.3, wipes.call(-0.40, 1.34)],
		[2.75, wipes.call(0.02, 1.36)], [3.3, wipes.call(-0.38, 1.58)], [3.9, {}]]}
	# A cloth over a bonnet, in rounds.
	var polishes := func(a: float) -> Dictionary: return {"R": v.call(-0.14 + 0.13 * cos(a), 1.02, 0.43 + 0.07 * sin(a)), "Rp": v.call(0.05, -1, 0.05), "Re": v.call(-1, -0.4, -0.3), "Rh": "flat", "lean": 0.24, "nod": 0.22, "twist": 0.06 * cos(a)}
	t.wipe_low = {"to": "root", "hold": [0.5, 2.9], "lasts": 5.0, "keys": [[0.0, {}]] + range(9).map(func(i): return [0.5 + 0.3 * i, polishes.call(TAU * i / 8.0)]) + [[3.5, {}]]}
	var blows := {"R": v.call(-0.004, 1.612, 0.192), "Rp": v.call(0.55, 0.0, -0.8), "Ra": v.call(0.55, 0.75, -0.25), "Re": v.call(-1, -1, 0.35), "Rh": "pinch"}
	t.whistle = {"walk": true, "to": "head", "keys": [[0.0, {}], [0.38, blows.merged({"nod": -0.03})], [0.55, blows.merged({"nod": 0.03, "sh": 0.06})], [1.25, blows.merged({"nod": 0.04, "sh": 0.02})], [1.75, {}]]}
	# The visor of a helmet goes up at its lower rim.
	t.lift_visor = {"walk": true, "to": "head", "keys": [[0.0, {}], [0.36, {"R": v.call(-0.055, 1.585, 0.205), "Rp": v.call(0.25, 0.55, -0.8), "Ra": v.call(0.35, 0.75, -0.55), "Re": v.call(-1, -0.9, 0.2), "Rh": "pinch"}],
		[0.78, {"R": v.call(-0.07, 1.845, 0.165), "Rp": v.call(0.25, -0.15, -0.95), "Ra": v.call(0.30, 0.90, -0.30), "Re": v.call(-1, -0.5, 0.3), "Rh": "pinch", "nod": -0.05}], [0.95, {"R": v.call(-0.10, 1.84, 0.19), "Rp": v.call(0.25, -0.15, -0.95), "Ra": v.call(0.30, 0.90, -0.30), "Re": v.call(-1, -0.5, 0.3), "Rh": "open", "nod": -0.03}], [1.55, {}]]}
	var speaks := {"R": v.call(-0.045, 1.500, 0.300), "Rp": v.call(1, 0.0, 0.05), "Rt": v.call(0.0, 1, -0.15), "Re": v.call(-1, -0.9, 0.15), "Rh": "grip", "nod": -0.04}
	t.megaphone = {"walk": true, "to": "head", "hold": [0.5, 2.7], "lasts": 3.5, "keys": [[0.0, {}], [0.5, speaks], [1.3, speaks.merged({"nod": 0.02, "turn": 0.07}, true)], [2.0, speaks.merged({"nod": -0.05, "turn": -0.06}, true)], [2.7, speaks], [3.2, {}]]}
	# The left hand is held out, and the right goes round it with the tape.
	var wraps := func(a: float) -> Dictionary: return {"L": v.call(0.05, 1.15, 0.335), "Lp": v.call(0.0, -1, -0.1), "La": v.call(-0.55, 0.05, 0.8), "Lh": "wide", "R": v.call(-0.055 + 0.022 * cos(a), 1.165 + 0.080 * sin(a), 0.335 + 0.062 * cos(a)), "Rp": v.call(0.9, -0.25 * sin(a), 0.2 - 0.3 * cos(a)), "Rh": "pinch", "nod": 0.34}
	t.wrap_hands = {"hold": [0.5, 2.1], "lasts": 5.0, "keys": [[0.0, {}], [0.5, wraps.call(0.0)], [0.7, wraps.call(PI * 0.5)], [0.9, wraps.call(PI)], [1.1, wraps.call(PI * 1.5)], [1.3, wraps.call(0.0)], [1.5, wraps.call(PI * 0.5)], [1.7, wraps.call(PI)], [1.9, wraps.call(PI * 1.5)], [2.1, wraps.call(0.0)], [2.6, {}]]}
	# The same for somebody else, who holds a fist out 0.95 m away.
	var around := func(a: float) -> Dictionary: return {"L": v.call(0.115, 1.065, 0.400), "Lp": v.call(-0.25, 1, 0.0), "Lh": "cup", "R": v.call(0.035 + 0.030 * cos(a), 1.150 + 0.055 * sin(a), 0.395 + 0.030 * cos(a)), "Rp": v.call(0.85, -0.35, 0.1), "Rh": "pinch", "nod": 0.30, "lean": 0.07}
	t.wrap_fist = {"to": "root", "hold": [0.5, 2.1], "lasts": 5.0, "keys": [[0.0, {}], [0.5, around.call(0.0)], [0.9, around.call(PI * 0.5)], [1.3, around.call(PI)], [1.7, around.call(PI * 1.5)], [2.1, around.call(0.0)], [2.7, {}]]}
	var held_out := {"R": v.call(-0.10, 1.13, 0.50), "Rp": v.call(0.35, -0.95, 0.0), "Rh": "fist", "Re": v.call(-0.7, -1, -0.1), "twist": 0.10}
	t.hold_out = {"to": "root", "hold": [0.5, 2.9], "lasts": 5.0, "keys": [[0.0, {}], [0.5, held_out], [1.7, held_out.merged({"nod": 0.06}, true)], [2.9, held_out], [3.5, {}]]}
	t.stamp = {"to": "root", "keys": [[0.0, {}], [0.42, {"R": v.call(-0.14, 1.24, 0.34), "Rp": v.call(0.95, -0.2, 0.0), "Rh": "grip", "nod": 0.22, "lean": 0.08}], [0.56, {"R": v.call(-0.12, 0.868, 0.38), "Rp": v.call(0.95, -0.2, 0.0), "Rh": "grip", "nod": 0.30, "lean": 0.42}],
		[0.86, {"R": v.call(-0.12, 0.868, 0.38), "Rp": v.call(0.95, -0.2, 0.0), "Rh": "grip", "nod": 0.30, "lean": 0.43}], [1.1, {"R": v.call(-0.14, 1.12, 0.36), "Rp": v.call(0.95, -0.2, 0.0), "Rh": "grip", "nod": 0.2, "lean": 0.12}], [1.55, {}]]}
	var shoots := {"R": v.call(-0.052, 1.625, 0.325), "L": v.call(0.052, 1.615, 0.330), "Rp": v.call(0.9, 0.05, -0.35), "Lp": v.call(-0.9, 0.05, -0.35), "Ra": v.call(0.35, 0.75, 0.6), "La": v.call(-0.35, 0.75, 0.6), "Re": v.call(-0.7, -1, 0.0), "Le": v.call(0.7, -1, 0.0), "Rh": "phone", "Lh": "phone"}
	t.photo = {"hold": [0.55, 1.75], "lasts": 2.6, "keys": [[0.0, {}], [0.55, shoots], [1.1, shoots.merged({"side": 0.03, "nod": 0.03})], [1.2, shoots.merged({"side": 0.03, "nod": 0.05})], [1.75, shoots], [2.3, {}]]}
	# A page that is folded once across, and a poster that comes off a wall at the right hand.
	var folds := func(gap: float, rise: float) -> Dictionary: return slip.merged({"R": v.call(-gap, 1.195, 0.315), "L": v.call(gap, 1.195 + rise, 0.315)}, true)
	t.fold = {"walk": true, "hold": [1.9, 1.9], "lasts": 2.4, "keys": [[0.0, slip], [0.35, folds.call(0.10, 0.0)], [0.85, folds.call(0.035, 0.03)], [1.15, folds.call(0.03, -0.015)], [1.45, folds.call(0.032, 0.02)], [1.9, folds.call(0.045, 0.0)], [2.5, {}]]}
	t.peel = {"keys": [[0.0, {}], [0.45, {"R": v.call(-0.58, 1.42, 0.20), "Rp": v.call(0.0, 0.2, 1), "Ra": v.call(-0.55, 0.75, 0.2), "Re": v.call(-0.5, -1, -0.1), "Rh": "open", "turn": -0.55, "twist": -0.18}], [0.62, {"R": v.call(-0.58, 1.40, 0.20), "Rp": v.call(0.35, 0.2, 0.9), "Ra": v.call(-0.45, 0.75, 0.3), "Re": v.call(-0.5, -1, -0.1), "Rh": "pinch", "turn": -0.55, "twist": -0.18}],
		[0.90, {"R": v.call(-0.36, 1.22, 0.33), "Rp": v.call(0.8, 0.2, 0.2), "Re": v.call(-0.7, -1, 0), "Rh": "pinch", "turn": -0.25, "twist": 0.02}], [1.25, {"R": v.call(-0.16, 1.24, 0.35), "Rp": v.call(0.85, 0.2, -0.4), "Re": v.call(-0.7, -1, 0), "Rh": "pinch", "nod": 0.14}], [1.7, {"R": v.call(-0.16, 1.24, 0.35), "Rp": v.call(0.85, 0.2, -0.4), "Re": v.call(-0.7, -1, 0), "Rh": "pinch", "nod": 0.10}], [2.3, {}]]}
	# A stand or a pole that is held upright at the left side, and a bat that turns in a loose hand.
	var upright := {"L": v.call(0.30, 1.16, 0.20), "Lp": v.call(-0.9, 0.0, 0.25), "Lt": v.call(0, 1, 0.05), "Le": v.call(0.8, -1, -0.2), "Lh": "grip"}
	t.hold_stand = {"walk": true, "hold": [0.5, 0.5], "lasts": 5.0, "keys": [[0.0, {}], [0.5, upright], [1.0, {}]]}
	var turns := {"R": v.call(-0.40, 1.08, 0.26), "Rp": v.call(0.95, 0.1, 0.1), "Rt": v.call(0, 0.9, 0.35), "Re": v.call(-0.6, -1, -0.3), "Rh": "wide"}
	t.twirl = {"hold": [0.45, 1.25], "lasts": 1.6, "keys": [[0.0, {}], [0.45, turns], [0.65, turns.merged({"R": v.call(-0.42, 1.11, 0.24)}, true)], [0.85, turns], [1.05, turns.merged({"R": v.call(-0.39, 1.06, 0.28)}, true)], [1.25, turns], [1.8, {}]]}
	t.rip = {"keys": [[0.0, {}], [0.45, {"R": v.call(-0.045, 1.22, 0.32), "L": v.call(0.045, 1.22, 0.32), "Rp": v.call(0.75, 0.0, -0.6), "Lp": v.call(-0.75, 0.0, -0.6), "Rh": "pinch", "Lh": "pinch", "nod": 0.24}],
		[0.62, {"R": v.call(-0.045, 1.22, 0.32), "L": v.call(0.045, 1.22, 0.32), "Rp": v.call(0.75, 0.0, -0.6), "Lp": v.call(-0.75, 0.0, -0.6), "Rh": "pinch", "Lh": "pinch", "nod": 0.24}],
		[0.84, {"R": v.call(-0.20, 1.12, 0.31), "L": v.call(0.19, 1.29, 0.30), "Rp": v.call(0.85, 0.4, -0.3), "Lp": v.call(-0.85, -0.3, -0.4), "Rh": "pinch", "Lh": "pinch", "nod": 0.18, "twist": -0.05}],
		[1.10, {"R": v.call(-0.24, 1.10, 0.29), "L": v.call(0.23, 1.26, 0.28), "Rp": v.call(0.85, 0.4, -0.3), "Lp": v.call(-0.85, -0.2, -0.4), "Rh": "pinch", "Lh": "pinch", "nod": 0.12}], [1.65, {}]]}
	t.pluck_glasses = {"to": "root", "keys": [[0.0, {}], [0.45, {"R": v.call(-0.07, 1.60, 0.53), "Rp": v.call(0.85, -0.45, 0.0), "Ra": v.call(0.25, 0.15, 1), "Rh": "open", "Re": v.call(-0.8, -1, 0), "twist": 0.12, "lean": 0.05}],
		[0.60, {"R": v.call(-0.06, 1.61, 0.54), "Rp": v.call(0.85, -0.45, 0.0), "Ra": v.call(0.25, 0.15, 1), "Rh": "pinch", "Re": v.call(-0.8, -1, 0), "twist": 0.12, "lean": 0.05}],
		[0.95, {"R": v.call(-0.14, 1.38, 0.30), "Rp": v.call(0.85, 0.15, -0.4), "Rh": "pinch", "Re": v.call(-0.7, -1, 0)}], [1.35, {"R": v.call(-0.17, 1.28, 0.29), "Rp": v.call(0.8, 0.35, -0.4), "Rh": "pinch", "nod": 0.1}], [1.9, {}]]}
	# --- whole body
	var sits := {"R": v.call(-0.130, 0.578, 0.045), "L": v.call(0.130, 0.578, 0.045), "Rp": v.call(0.25, -1, 0.0), "Lp": v.call(-0.25, -1, 0.0), "Re": v.call(-1, -0.5, -0.4), "Le": v.call(1, -0.5, -0.4), "Rh": "relaxed", "Lh": "relaxed",
		"hip": v.call(0, 0, -0.30), "lean": 0.42, "nod": -0.12, "lf": v.call(0.14, -1, 0.16), "rf": v.call(-0.13, -1, 0.10)}
	t.sit_kerb = {"to": "knees", "seat": true, "hold": [0.9, 4.9], "lasts": 6.0, "keys": [[0.0, {}], [0.9, sits], [2.9, sits.merged({"lean": 0.38, "nod": -0.05}, true)], [4.9, sits], [5.7, {}]]}
	# With the back against a fence, out of breath.
	var props := sits.merged({"hip": v.call(0, 0, -0.33), "lean": -0.02, "nod": -0.10, "sh": 0.02}, true)
	var heaves := props.merged({"lean": -0.07, "nod": -0.20, "sh": 0.11}, true)
	t.sit_propped = {"to": "knees", "seat": true, "hold": [0.9, 4.5], "lasts": 6.0, "keys": [[0.0, {}], [0.9, props], [1.5, heaves], [2.1, props], [2.7, heaves], [3.3, props], [3.9, heaves], [4.5, props], [5.3, {}]]}
	# The same with a hand that explains, and with both of them up before the next blow.
	var weighs := func(y: float, more: Dictionary) -> Dictionary: return sits.merged({"R": v.call(-0.235, y, 0.20), "Rp": v.call(0.45, 0.85, 0.0), "Re": v.call(-0.8, -1, -0.2), "Rh": "open", "lean": 0.34}, true).merged(more, true)
	t.sit_talk = {"to": "knees", "seat": true, "hold": [0.9, 4.1], "lasts": 6.0, "keys": [[0.0, {}], [0.9, sits], [1.35, weighs.call(0.82, {"nod": -0.16})], [1.8, weighs.call(0.76, {"nod": -0.06})], [2.3, weighs.call(0.83, {"nod": -0.14, "turn": 0.06})], [3.1, sits], [4.1, sits], [4.9, {}]]}
	# Up beside the face, so they go with the chest. They start and end at the knees.
	var down := sits.merged({"Lk": 1.0, "Rk": 1.0})
	var spares := sits.merged({"R": v.call(-0.32, 1.60, 0.30), "L": v.call(0.32, 1.60, 0.30), "Rp": v.call(0.15, 0.1, 1), "Lp": v.call(-0.15, 0.1, 1), "Re": v.call(-1, -0.9, -0.1), "Le": v.call(1, -0.9, -0.1), "Rh": "open", "Lh": "open", "lean": 0.16, "nod": -0.08, "sh": 0.08}, true)
	t.sit_hands_up = {"to": "chest", "seat": true, "hold": [0.68, 2.3], "lasts": 2.5, "keys": [[0.0, down], [0.68, spares], [1.4, spares.merged({"lean": 0.12}, true)], [2.3, spares], [3.0, down]]}
	# The people at the stalls sit as the crowd does: on a low stool or a chair, with the hands on the knees, over a bowl or in talk. Their round is the crowd's,
	# see poses in its crowd.json. A second to sit down comes before it.
	var rests := {"R": v.call(-0.125, 0.575, 0.030), "L": v.call(0.125, 0.575, 0.030), "Rp": v.call(0.25, -1, 0.0), "Lp": v.call(-0.25, -1, 0.0), "Re": v.call(-1, -0.5, -0.4), "Le": v.call(1, -0.5, -0.4), "Rh": "relaxed", "Lh": "relaxed"}
	var stool := {"lean": 0.24, "lf": v.call(0.15, -1, 0.34), "rf": v.call(-0.15, -1, 0.34)}
	var chair := {"lean": 0.07, "lf": v.call(0.12, -1, 0.42), "rf": v.call(-0.12, -1, 0.42)}
	var round_ := func(seconds: float, shares: Array) -> Array: return [[0.0, {}]] + shares.map(func(row): return [1.0 + row[0] * seconds, row[1]]) + [[1.8 + seconds * float(shares[-1][0]), {}]]
	t.stool = {"to": "knees", "seat": 0.225, "hold": [1.0, 7.0], "keys": round_.call(6.0, [[0.0, stool.merged(rests)], [0.4, stool.merged(rests).merged({"nod": 0.05, "lean": 0.21}, true)], [1.0, stool.merged(rests)]])}
	t.chair = {"to": "knees", "seat": 0.405, "hold": [1.0, 7.0], "keys": round_.call(6.0, [[0.0, chair.merged(rests)], [0.4, chair.merged(rests).merged({"nod": 0.05, "lean": 0.05}, true)], [1.0, chair.merged(rests)]])}
	# Across a desk: a hand that weighs a word, both that know nothing about it, and one that pushes something over.
	var counts := func(more: Dictionary) -> Dictionary: return chair.merged(rests).merged(more, true)
	t.chair_talk = {"to": "knees", "seat": 0.405, "hold": [1.0, 5.0], "keys": round_.call(4.0, [[0.0, counts.call({})], [0.16, counts.call({"R": v.call(-0.21, 0.94, 0.20), "Rp": v.call(0.6, 0.75, 0.0), "Rh": "open", "nod": -0.04})],
		[0.30, counts.call({"R": v.call(-0.22, 0.88, 0.24), "Rp": v.call(0.55, 0.80, 0.0), "Rh": "open", "nod": 0.07})], [0.46, counts.call({"R": v.call(-0.24, 0.94, 0.20), "Rp": v.call(0.5, 0.8, 0.1), "Rh": "relaxed", "nod": -0.02})], [0.66, counts.call({"nod": 0.03})], [1.0, counts.call({})]])}
	t.chair_shrug = {"to": "knees", "seat": 0.405, "hold": [0.45, 0.95], "lasts": 1.1, "keys": [[0.0, counts.call({})], [0.45, counts.call({"R": v.call(-0.33, 0.95, 0.16), "L": v.call(0.33, 0.95, 0.16), "Rp": v.call(0.25, 0.95, 0.15), "Lp": v.call(-0.25, 0.95, 0.15), "Rh": "open", "Lh": "open", "sh": 0.20, "tilt": 0.13})],
		[0.95, counts.call({"R": v.call(-0.34, 0.94, 0.16), "L": v.call(0.34, 0.94, 0.16), "Rp": v.call(0.25, 0.95, 0.15), "Lp": v.call(-0.25, 0.95, 0.15), "Rh": "open", "Lh": "open", "sh": 0.19, "tilt": 0.15})], [1.5, counts.call({})]]}
	var pushes: Dictionary = counts.call({"R": v.call(-0.10, 0.90, 0.47), "Rp": v.call(0.85, -0.25, 0.0), "Rh": "wide", "lean": 0.22, "nod": 0.08})
	t.chair_give = {"to": "knees", "seat": 0.405, "hold": [0.6, 1.2], "lasts": 1.4, "keys": [[0.0, counts.call({})], [0.6, pushes], [1.2, pushes], [1.8, counts.call({})]]}
	# A jug over a glass in the middle of the table, and back.
	var fills := func(y: float, tip: float) -> Dictionary: return counts.call({"R": v.call(-0.13, y, 0.44), "Rp": v.call(0.95, 0.0, 0.0), "Rt": v.call(tip, 1.0 - tip, 0.0), "Re": v.call(-0.9, -0.7, -0.1), "Rh": "grip", "nod": 0.24, "lean": 0.16})
	t.chair_pour = {"to": "table", "seat": 0.405, "hold": [0.7, 2.2], "lasts": 2.4, "keys": [[0.0, counts.call({"Rk": 1.0, "Lk": 1.0})], [0.7, fills.call(1.06, 0.15)], [1.0, fills.call(1.08, 0.62)], [1.8, fills.call(1.10, 0.66)], [2.2, fills.call(1.04, 0.10)], [2.9, counts.call({"Rk": 1.0, "Lk": 1.0})]]}
	# One hand at the bowl, and the other goes to the mouth and back.
	var eats := func(seconds: float, bowl: Dictionary, mouth: Dictionary) -> Array: return round_.call(seconds, [[0.0, bowl], [0.30, mouth], [0.42, mouth], [0.75, bowl], [1.0, bowl]])
	var bowl: Dictionary = stool.merged({"L": v.call(0.105, 0.605 + HIGHER, 0.38), "Lp": v.call(-0.75, 0.15, 0.35), "Le": v.call(0.8, -1, -0.2), "Lh": "wide", "R": v.call(-0.085, 0.675 + HIGHER, 0.38), "Rp": v.call(0.80, -0.50, 0.1), "Ra": v.call(0.30, -0.25, 1.0), "Re": v.call(-0.7, -1, -0.1), "Rh": "pinch", "nod": 0.24, "lean": 0.31}, true)
	t.stool_eat = {"to": "table", "seat": 0.225, "hold": [1.0, 5.6], "keys": eats.call(4.6, bowl, bowl.merged({"R": v.call(-0.125, 0.965, 0.36), "Rp": v.call(0.75, -0.15, -0.60), "Ra": v.call(0.60, 0.35, 0.55), "nod": 0.12, "lean": 0.33}, true))}
	# A glass on the table of a café, and a sip from it.
	var glass: Dictionary = chair.merged({"L": v.call(0.13, 0.800, 0.36), "Lp": v.call(-0.15, -1, 0.05), "Le": v.call(1, -0.7, -0.2), "Lh": "relaxed", "R": v.call(-0.12, 0.835, 0.38), "Rp": v.call(1, 0.0, 0.15), "Rt": v.call(0.0, 1, 0.0), "Re": v.call(-0.8, -1, -0.1), "Rh": "wide", "nod": 0.12, "lean": 0.13}, true)
	t.chair_eat = {"to": "table", "seat": 0.405, "hold": [1.0, 5.9], "keys": eats.call(4.9, glass, glass.merged({"R": v.call(-0.055, 1.185, 0.275), "Rp": v.call(0.80, 0.15, -0.55), "Rt": v.call(0.35, 0.80, -0.45), "nod": -0.04, "lean": 0.09}, true))}
	# Nobody eats without a pause. What the hand held is laid down (`lies`: from when to when, and where in the space of the figure), the hands rest on the
	# knees, and then it is taken up again. Both last three rounds of the meal and begin and end as those do, so strangers.gd can put them between two rounds.
	var idle: Dictionary = rests.merged({"Lk": 1.0, "Rk": 1.0})
	var pause := func(seconds: float, takes: Dictionary, lays: Dictionary, sits: Dictionary, left: Dictionary) -> Array:
		var leans: Dictionary = sits.merged({"lean": sits.lean - 0.07}, true)
		return round_.call(1.0, [[0.0, takes], [0.9, lays], [1.2, lays], [2.3, sits.merged(left, true)], [3.4, sits], [6.2, leans], [9.0, leans], [seconds - 3.0, sits], [seconds - 1.7, lays], [seconds - 1.4, lays], [seconds - 0.5, takes], [seconds, takes]])
	var lays: Dictionary = bowl.merged({"R": v.call(-0.175, 0.500 + HIGHER, 0.34), "Rp": v.call(0.25, -1, 0.10), "Ra": v.call(0.10, -0.15, 1.0), "nod": 0.22}, true)
	t.stool_pause = {"to": "table", "seat": 0.225, "hold": [1.0, 14.8], "keys": pause.call(13.8, bowl, lays, stool.merged(idle).merged({"lean": 0.20, "L": v.call(0.150, 0.580, -0.060), "R": v.call(-0.140, 0.580, -0.040)}, true), {"L": bowl.L, "Lp": bowl.Lp, "Le": bowl.Le, "Lh": "wide", "Lk": 0.0}),
		"lies": [1.05, 12.25, Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, PI / 2 - 1.15), v.call(-0.185, 0.467 + HIGHER, 0.30)) * Transform3D(Basis.IDENTITY, v.call(0, -0.045, -0.075))]}
	var puts: Dictionary = glass.merged({"R": v.call(-0.12, 0.797, 0.38)}, true)
	t.chair_pause = {"to": "table", "seat": 0.405, "hold": [1.0, 15.7], "keys": pause.call(14.7, glass, puts, chair.merged(idle).merged({"L": glass.L, "Lp": glass.Lp, "Le": glass.Le, "Lk": 0.0}, true), {}),
		"lies": [1.05, 13.15, Transform3D(Basis.IDENTITY, v.call(-0.12, 0.796, 0.38))]}
	var says := func(turn: float, much: Dictionary) -> Dictionary: return stool.merged(rests).merged({"turn": turn}).merged(much, true)
	t.stool_talk = {"to": "knees", "seat": 0.225, "hold": [1.0, 6.2], "keys": round_.call(5.2, [[0.0, says.call(0.28, {})], [0.25, says.call(0.45, {"R": v.call(-0.21, 0.80, 0.13), "Rp": v.call(0.6, 0.75, 0.0), "Rh": "open", "nod": -0.04})],
		[0.45, says.call(0.35, {"R": v.call(-0.16, 0.73, 0.17), "Rp": v.call(0.55, 0.80, 0.0), "Rh": "open", "nod": 0.05})], [0.7, says.call(-0.17, {})], [1.0, says.call(0.28, {})]])}
	t.lean = {"hold": [0.8, 4.8], "lasts": 5.0, "keys": [[0.0, {}], [0.8, crossed.merged({"hip": v.call(0, -0.035, -0.06), "lean": -0.15, "nod": 0.10, "lf": v.call(0.10, -1, 0.20), "rf": v.call(-0.13, -1, 0.10)}, true)],
		[2.8, crossed.merged({"hip": v.call(0, -0.035, -0.06), "lean": -0.14, "nod": 0.05, "lf": v.call(0.10, -1, 0.20), "rf": v.call(-0.13, -1, 0.10)}, true)], [4.8, crossed.merged({"hip": v.call(0, -0.035, -0.06), "lean": -0.15, "nod": 0.10, "lf": v.call(0.10, -1, 0.20), "rf": v.call(-0.13, -1, 0.10)}, true)], [5.4, {}]]}
	var waves := func(x: float, tip: float) -> Dictionary: return {"R": v.call(-0.34 + x, 1.70 - absf(x) * 0.15, 0.17), "Rp": v.call(0.1, 0.05, 1), "Ra": v.call(tip, 1, 0.05), "Re": v.call(-0.75, -1, -0.05), "Rh": "open", "sh": 0.03, "tilt": 0.04}
	t.wave = {"walk": true, "keys": [[0.0, {}], [0.40, waves.call(-0.05, -0.25)], [0.62, waves.call(0.06, 0.28)], [0.84, waves.call(-0.06, -0.28)], [1.06, waves.call(0.06, 0.28)], [1.28, waves.call(-0.06, -0.28)], [1.50, waves.call(0.03, 0.15)], [2.05, {}]]}
	var strums := func(y: float, x: float) -> Dictionary: return {"L": v.call(0.40, 1.24, 0.27), "Lp": v.call(-0.35, 0.62, -0.70), "Le": v.call(0.35, -1, -0.1), "Lh": "wide", "R": v.call(-0.075 + x, y, 0.235), "Rp": v.call(0.25, -0.15, -1), "Ra": v.call(0.9, -0.42, 0.15), "Re": v.call(-1, -0.45, 0.10), "Rh": "relaxed", "nod": 0.20, "turn": 0.14}
	t.strum = {"hold": [0.6, 2.6], "lasts": 6.0, "keys": [[0.0, {}], [0.6, strums.call(1.13, 0.0)], [0.8, strums.call(1.03, 0.015)], [1.1, strums.call(1.13, 0.0)], [1.3, strums.call(1.03, 0.015)], [1.45, strums.call(1.12, 0.0)], [1.6, strums.call(1.04, 0.015)], [1.85, strums.call(1.13, 0.0)], [2.1, strums.call(1.03, 0.015)], [2.35, strums.call(1.12, 0.0)], [2.6, strums.call(1.13, 0.0)], [3.1, {}]]}
	var bats := {"R": v.call(-0.150, 1.330, 0.215), "L": v.call(-0.125, 1.235, 0.245), "Rp": v.call(0.45, 0.10, 0.9), "Lp": v.call(-0.55, -0.20, -0.8), "Rt": v.call(-0.22, 0.92, -0.30), "Lt": v.call(-0.22, 0.92, -0.30), "Re": v.call(-1, -0.75, -0.2), "Le": v.call(0.45, -1, 0.2), "Rh": "grip", "Lh": "grip", "twist": -0.22, "turn": 0.18, "hip": v.call(0, -0.05, 0), "lf": v.call(0.19, -1, 0.10), "rf": v.call(-0.19, -1, -0.10)}
	t.raise_bat = {"hold": [0.5, 2.5], "lasts": 3.0, "keys": [[0.0, {}], [0.5, bats], [1.5, bats.merged({"hip": v.call(0, -0.065, 0), "twist": -0.25}, true)], [2.5, bats], [3.1, {}]]}
	var brings := {"R": v.call(-0.15, 1.16, 0.33), "Rp": v.call(0.92, 0.30, 0.15), "Rh": "wide", "nod": 0.10}
	# The fingers look inwards as the forearms do. Straight ahead is more than a wrist has to the side, and then they hang down from the tray.
	var tray := {"R": TRAY + v.call(-0.125, 0.0, -0.03), "L": TRAY + v.call(0.125, 0.0, -0.03), "Rp": Vector3.UP, "Lp": Vector3.UP, "Ra": v.call(0.70, -0.32, 1.0), "La": v.call(-0.70, -0.32, 1.0), "Rh": "flat", "Lh": "flat"}
	t.tray = {"to": "root", "walk": true, "carries": true, "hold": [0.35, 0.35], "keys": [[0.0, {}], [0.35, tray], [0.75, {}]]}
	t.serve = {"to": "root", "keys": [[0.0, {}], [0.45, brings], [0.95, {"R": v.call(-0.10, 1.02, 0.50), "Rp": v.call(0.95, 0.15, 0.10), "Rh": "wide", "L": v.call(0.07, 1.00, 0.46), "Lp": v.call(-0.5, 0.85, 0.0), "Lh": "flat", "nod": 0.22, "lean": 0.20}],
		[1.35, {"R": v.call(-0.10, 1.00, 0.51), "Rp": v.call(0.95, 0.15, 0.10), "Rh": "wide", "L": v.call(0.08, 1.00, 0.45), "Lp": v.call(-0.5, 0.85, 0.0), "Lh": "flat", "nod": 0.26, "lean": 0.22}], [2.0, {}]]}
	# A bar at 2.2 m. The hands stay where they are, and the body goes up to them.
	var hangs := func(rise: float) -> Dictionary: return {"R": v.call(-0.21, 2.12, 0.05), "L": v.call(0.21, 2.12, 0.05), "Rp": v.call(0, 0.15, 1), "Lp": v.call(0, 0.15, 1), "Rt": v.call(1, -0.22, 0), "Lt": v.call(-1, -0.22, 0), "Re": v.call(-0.8, -1, 0.15), "Le": v.call(0.8, -1, 0.15), "Rh": "grip", "Lh": "grip",
		"hip": v.call(0, rise, -0.02), "nod": -0.12, "lean": -0.03, "sh": 0.20 - rise * 0.35}
	t.pull_up = {"to": "root", "air": true, "hold": [0.5, 2.5], "lasts": 6.5, "keys": [[0.0, {}], [0.5, hangs.call(0.10)], [1.3, hangs.call(0.46)], [1.6, hangs.call(0.46)], [2.5, hangs.call(0.10)], [3.1, {}]]}
	for id in t: _ready_to_play(t[id])
	_known = t
	return t


# A hand that a key leaves out keeps the place of the nearest key that has it, with no weight. So it goes straight there and straight back.
static func _ready_to_play(one: Dictionary) -> void:
	for s in ["L", "R"]:
		var low: String = s.to_lower()
		var used: Array = one.keys.filter(func(k): return k[1].has(s))
		var stood: Array = one.keys.filter(func(k): return k[1].has(low + "f"))
		for key in one.keys:
			if not used.is_empty():
				key[1][s + "w"] = 1.0 if key[1].has(s) else 0.0
				var from: Dictionary = key[1]
				if not from.has(s):
					var best: Array = used[0]
					for k in used: if absf(k[0] - key[0]) < absf(best[0] - key[0]): best = k
					from = best[1]
				for part in ["", "p", "a", "t", "e", "b", "h"]:
					if from.has(s + part): key[1][s + part] = from[s + part]
				if not key[1].has(s + "e"): key[1][s + "e"] = LE if s == "L" else RE
				if not key[1].has(s + "b"): key[1][s + "b"] = 0.0
			if not stood.is_empty() and not key[1].has(low + "f"): key[1][low + "fw"] = 0.0
			elif not stood.is_empty(): key[1][low + "fw"] = 1.0
		if not stood.is_empty():
			for key in one.keys: if not key[1].has(low + "f"): key[1][low + "f"] = stood[0][1][low + "f"]


## The pose at `t`, smooth through the keys and still where it turns back.
static func pose(one: Dictionary, t: float) -> Dictionary:
	var keys: Array = one.keys
	var i := 0
	while i < keys.size() - 2 and t > keys[i + 1][0]: i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var span: float = b[0] - a[0]
	var u := clampf((t - a[0]) / span, 0.0, 1.0)
	var before: Array = keys[maxi(0, i - 1)]
	var after: Array = keys[mini(keys.size() - 1, i + 2)]
	var out := {}
	var names := {}
	names.merge(a[1])
	names.merge(b[1])
	for key: String in names:
		var usual = ZERO.get(key, names[key])
		var x = a[1].get(key, usual)
		if x is String:
			# The fingers change over between two keys.
			var to: String = b[1].get(key, x)
			out[key] = Wrists.between(Wrists.SHAPES[x], Wrists.SHAPES[to], smoothstep(0.15, 0.85, u))
			continue
		var y = b[1].get(key, usual)
		if x == y:
			out[key] = x
			continue
		var slope = (y - x) / span
		var left = (x - before[1].get(key, usual)) / maxf(0.001, a[0] - before[0])
		var right = (after[1].get(key, usual) - y) / maxf(0.001, after[0] - b[0])
		out[key] = lerp(x, y, smoothstep(0.0, 1.0, u)) + (_tangent(left, slope) * (1.0 - u) - _tangent(slope, right) * u) * (span * u * (1.0 - u))
	return out


static func _slope(a: float, b: float) -> float: return 2.0 * a * b / (a + b) if a * b > 0.0 else 0.0


static func _tangent(a: Variant, b: Variant) -> Variant:
	if a is Vector3: return Vector3(_slope(a.x, b.x), _slope(a.y, b.y), _slope(a.z, b.z))
	return _slope(a, b)


# --- one that is being played

class Play:
	var id := ""
	var one := {}
	var t := 0.0
	var weight := 0.0
	var left := 0.0
	var ends := false
	## How fast and how large, so that the same words of the hands never look the same twice.
	var rate := 1.0
	var much := 1.0
	## What newer gestures leave of the body to this one.
	var most := 1.0
	## Sat already when this began, so the hips stay down.
	var sat := false
	## Comes after something done sitting, and so takes as long as it takes to stand up.
	var rises := false
	## Something newer is on its way from nothing to its first pose, and until it is there this one stays as it is.
	var waits := false
	## Somebody stands up from this, so the hands leave the knees with the hips.
	var leaves := false
	## Seconds that it goes round for, INF until told otherwise.
	func step(dt: float) -> void:
		left -= dt
		dt *= rate
		if one.has("hold"):
			if not ends and left <= 0.0: ends = true
			t += dt
			if t > one.hold[1] and not ends: t = one.hold[0] + fposmod(t - one.hold[0], maxf(one.hold[1] - one.hold[0], 0.0001)) if one.hold[1] > one.hold[0] else one.hold[1]
			elif ends: t = minf(t, one.hold[1])
		else:
			t += dt
			if t >= one.keys[-1][0]: ends = true
		var to := 0.0 if ends else 1.0
		if not (ends and waits): weight = move_toward(weight, to, dt / (RISE if (ends and one.has("seat")) or (rises and not ends) else EASE_OUT if ends else EASE_IN))

	func share() -> float: return minf(smoothstep(0.0, 1.0, weight) * much, most)

	## How much the hands follow it. A newer one lays its own hands over these.
	func hands() -> float: return share() if leaves else smoothstep(0.0, 1.0, weight) * much

	## How far it has come from standing at rest to what it is about.
	func there() -> float:
		var first: Dictionary = one.keys[0][1]
		if first.get("Rw", 0.0) > 0.0 or first.get("Lw", 0.0) > 0.0 or first.has("hip"): return 1.0
		return smoothstep(0.0, 1.0, t / one.keys[1][0])


static func play(id: String, seconds := 0.0) -> Play:
	var one: Dictionary = table().get(id, {})
	if not one: return null
	var out := Play.new()
	out.id = id
	out.one = one
	out.left = seconds if seconds > 0.0 else float(one.get("lasts", INF))
	return out


## How long it takes as written, or as long as it is usually held.
static func length(id: String) -> float:
	var one: Dictionary = table()[id]
	return one.get("lasts", one.keys[-1][0])
