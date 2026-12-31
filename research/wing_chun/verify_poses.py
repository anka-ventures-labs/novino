#!/usr/bin/env python3
"""Pose geometry and timing checks for the Wing Chun suite. Standard library only.

    python3 research/wing_chun/verify_poses.py            # check everything
    python3 research/wing_chun/verify_poses.py --report   # and print contact geometry per form
    python3 research/wing_chun/verify_poses.py --selftest # break the data on purpose, expect failures

Poses are solved the way Veil's people/fight.gd solves them (hip + turn + lean + twist, then two-bone
arms and legs towards a pole), on the joint positions of the public Rocketbox m01 rig. The interpolation
is the same shape-preserving one, so in-between frames are checked too, not only the keys.

What this does NOT prove: hands, feet and cloth on the real mesh, body-to-body clearance on the baked
rig, or how any of it looks. Steps 5, 9 and 10 of docs/ARCHITECTURE_PLAN.md section 3.4 do that.
"""
import copy
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FRAME = 1.0 / 60.0

# Joint positions of Microsoft Rocketbox Male_Adult_01 (MIT), read from
# atum:assets/walkers/rocketbox/m01.glb.bin. Metres, +Y up, +Z facing, +X the figure's left.
RIG = {
    "Hips": (0.0, 0.895, 0.0), "Spine": (0.0, 1.015, -0.002), "Chest": (0.0, 1.168, -0.009),
    "UpperChest": (0.0, 1.321, -0.020), "Neck": (0.0, 1.521, -0.012), "Head": (0.0, 1.587, 0.008),
    "UpperArm": (0.210, 1.428, -0.025), "LowerArm": (0.416, 1.230, -0.019), "Hand": (0.588, 1.046, 0.081),
    "UpperLeg": (0.088, 0.895, 0.0), "LowerLeg": (0.109, 0.497, 0.016), "Foot": (0.117, 0.102, -0.015),
}
SHOULDER_HEIGHT = RIG["UpperArm"][1]
KNUCKLES = 0.09      # wrist to the punching knuckles, along the forearm
EDGE = 0.06          # wrist to the middle of the chopping edge
SOLE = 0.075         # ankle to the heel/sole face, along the shin
ELBOW_TIP = 0.03     # past the elbow joint, along the upper arm

VECTORS = ("hip", "L", "R", "le", "re", "lf", "rf")
OPTIONAL_VECTORS = ("lk", "rk")
SCALARS = ("turn", "lean", "twist", "fist", "nod", "tilt", "lt", "rt")
LIMBS = {"L Hand", "R Hand", "L Forearm", "R Forearm", "L Foot", "R Foot"}
ZONES = {"body", "side"}      # Veil also has "head": this suite never aims there

ATTACKS = ("wc_chain_l", "wc_chain_r", "wc_pak_chop", "wc_tan_chop", "wc_elbow_in",
           "wc_elbow_across", "wc_stop_kick", "wc_inch")
VEIL_RECEIVES = ("fold", "buckle")     # already in Veil; the elbows reuse them
RECEIVES = ("chain_driven", "arm_slapped", "stopped", "blasted")
REQUIRED = ("wc_guard",) + ATTACKS + RECEIVES
MEASURES = ("wc_guard", "wc_chain", "wc_pak_tan_chop", "wc_short_elbows", "wc_stop_kick", "wc_inch")

# The pose Veil's fight.gd fills missing fields from. Its numbers are part of the file format.
VEIL_STAND = {"hip": [0, -0.07, 0], "turn": -0.55, "lean": 0.10, "twist": 0.10, "L": [0.10, 1.40, 0.36], "R": [-0.12, 1.36, 0.22],
              "le": [0.5, -1, -0.1], "re": [-0.6, -1, -0.2], "lf": [0.13, 0.10, 0.25], "rf": [-0.19, 0.10, -0.25],
              "fist": 1.0, "nod": 0.0, "tilt": 0.0, "lt": 0.0, "rt": 0.0}

# Where a strike may land on a standing defender, as a share of shoulder height, and how far off his
# middle line. The throat (about 1.03 to 1.12 of shoulder height, near the middle) and the knee (0.28 to
# 0.44) are outside every one of these.
TARGETS = {
    "chest": {"y": (0.80, 0.97), "x": (0.0, 0.12)},
    "shoulder line": {"y": (0.93, 1.06), "x": (0.07, 0.24)},
    "upper arm / chest": {"y": (0.80, 1.00), "x": (0.0, 0.24)},
    "thigh / hip crease": {"y": (0.47, 0.66), "x": (0.0, 0.17)},
}
THROAT = {"y": (1.02, 1.13), "x": 0.065}
KNEE = (0.27, 0.45)


# ---- vectors and turns -------------------------------------------------------------------------
def add(a, b): return tuple(x + y for x, y in zip(a, b))
def sub(a, b): return tuple(x - y for x, y in zip(a, b))
def mul(a, s): return tuple(x * s for x in a)
def dot(a, b): return sum(x * y for x, y in zip(a, b))
def length(a): return math.sqrt(dot(a, a))
def unit(a): return mul(a, 1.0 / max(length(a), 1e-9))
def cross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def lerp(a, b, u): return a + (b - a) * u
def clamp(x, lo, hi): return max(lo, min(hi, x))
def smoothstep(x):
    x = clamp(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)


def about(axis, angle):
    """Rotation matrix (rows) about a unit axis, right-handed, as Godot's Basis(axis, angle)."""
    x, y, z = axis
    c, s = math.cos(angle), math.sin(angle)
    k = 1 - c
    return ((c+x*x*k, x*y*k-z*s, x*z*k+y*s), (y*x*k+z*s, c+y*y*k, y*z*k-x*s), (z*x*k-y*s, z*y*k+x*s, c+z*z*k))


def turn(m, v): return tuple(dot(r, v) for r in m)
def times(a, b):
    t = tuple(zip(*b))
    return tuple(tuple(dot(r, c) for c in t) for r in a)
def back(m): return tuple(zip(*m))


# ---- interpolation: Veil's shape-preserving keys ------------------------------------------------
def slope(a, b): return 2.0 * a * b / (a + b) if a * b > 0.0 else 0.0


def value(pose, key, stand):
    return pose.get(key, stand.get(key))


def between(move, stand, t):
    keys = move[2:]
    i = 0
    while i < len(keys) - 2 and t > keys[i + 1][0]:
        i += 1
    a, b = keys[i], keys[i + 1]
    p, n = keys[max(0, i - 1)], keys[min(len(keys) - 1, i + 2)]
    span = b[0] - a[0]
    u = clamp((t - a[0]) / span, 0.0, 1.0)
    out = {}
    for key in VECTORS + SCALARS:
        vec = key in VECTORS
        x, y, x0, y1 = (value(k[1], key, stand) for k in (a, b, p, n))
        rows = zip(x, y, x0, y1) if vec else [(x, y, x0, y1)]
        got = []
        for xi, yi, x0i, y1i in rows:
            if xi == yi:
                got.append(xi)
                continue
            s = (yi - xi) / span
            left = (xi - x0i) / max(0.001, a[0] - p[0])
            right = (y1i - yi) / max(0.001, n[0] - b[0])
            carry = slope(left, s) * (1 - u) - slope(s, right) * u
            got.append(lerp(xi, yi, smoothstep(u)) + carry * (span * u * (1 - u)))
        out[key] = tuple(got) if vec else got[0]
    for key in OPTIONAL_VECTORS:
        if key in a[1]:
            out[key] = tuple(a[1][key])
    return out


# ---- forward kinematics --------------------------------------------------------------------------
def rest(name, side=1.0):
    x, y, z = RIG[name]
    return (x * side, y, z)


ARM = (length(sub(RIG["LowerArm"], RIG["UpperArm"])), length(sub(RIG["Hand"], RIG["LowerArm"])))
LEG = (length(sub(RIG["LowerLeg"], RIG["UpperLeg"])), length(sub(RIG["Foot"], RIG["LowerLeg"])))


def limb(start, goal, bones, pole):
    """Middle joint and end of a two-bone limb, and how much of its full length was asked for."""
    a, b = bones
    d = sub(goal, start)
    asked = length(d) / (a + b)
    far = clamp(length(d), abs(a - b) + 0.01, a + b - 0.004)
    way = unit(d)
    side = unit(sub(pole, mul(way, dot(pole, way))))
    along = (a * a - b * b + far * far) / (2 * far)
    mid = add(add(start, mul(way, along)), mul(side, math.sqrt(max(a * a - along * along, 0.0))))
    return mid, add(start, mul(way, far)), asked


def solve(p):
    pelvis = times(about((0, 1, 0), p["turn"]), about((1, 0, 0), p["lean"] * 0.35))
    hip = add(rest("Hips"), p["hip"])
    ahead = unit(turn(back(pelvis), (1, 0, 0)))
    bend = times(about((0, 1, 0), p["twist"] / 3), about(ahead, p["lean"] * 0.65 / 3))
    at, b, last = hip, pelvis, "Hips"
    for name in ("Spine", "Chest", "UpperChest"):
        at = add(at, turn(b, sub(rest(name), rest(last))))
        b, last = times(b, bend), name
    out = {"hip": hip, "chest": at, "neck": add(at, turn(b, sub(rest("Neck"), rest("UpperChest")))), "frame": b}
    aside = clamp(-math.remainder(p["turn"], math.tau) / 0.55, 0.0, 1.0)
    k = clamp((abs(p["turn"] + 0.55) - 0.7) / 0.6, 0.0, 1.0)
    along_with = (p["turn"] + 0.55) * smoothstep(k)
    for s, m in (("L", 1.0), ("R", -1.0)):
        low = s.lower()
        shoulder = add(at, turn(b, sub(rest("UpperArm", m), rest("UpperChest"))))
        elbow, wrist, asked = limb(shoulder, p[s], ARM, p[low + "e"])
        out[s] = {"shoulder": shoulder, "elbow": elbow, "wrist": wrist, "asked": asked}
        thigh = add(hip, turn(pelvis, sub(rest("UpperLeg", m), rest("Hips"))))
        foot = p[low + "f"]
        down = unit(sub(foot, thigh))
        pole = turn(about((0, 1, 0), along_with), (0.18 if s == "L" else lerp(-0.18, -0.45, aside), 0, 1))
        axis = cross((0, -1, 0), down)
        if length(axis) > 1e-6:
            pole = turn(about(unit(axis), math.acos(clamp(-down[1], -1, 1))), pole)
        level = smoothstep((math.hypot(down[0], down[2]) - 0.6) / 0.3)
        pole = tuple(lerp(x, y, level) for x, y in zip(unit(pole), (0, 1, 0)))
        pole = p.get(low + "k", pole)
        knee, ankle, stretch = limb(thigh, foot, LEG, pole)
        out[s].update(thigh=thigh, knee=knee, ankle=ankle, stretch=stretch)
    return out


def strike_point(body, limb_name):
    s, part = limb_name.split()
    j = body[s]
    if part == "Hand":
        return add(j["wrist"], mul(unit(sub(j["wrist"], j["elbow"])), KNUCKLES))
    if part == "Forearm":
        return add(j["elbow"], mul(unit(sub(j["elbow"], j["shoulder"])), ELBOW_TIP))
    return add(j["ankle"], mul(unit(sub(j["ankle"], j["knee"])), SOLE))


# ---- checks -------------------------------------------------------------------------------------
class Checks:
    def __init__(self):
        self.bad, self.count = [], 0

    def that(self, ok, text):
        self.count += 1
        if not ok:
            self.bad.append(text)
        return ok


def number(x): return isinstance(x, (int, float)) and not isinstance(x, bool) and math.isfinite(x)
def triple(x): return isinstance(x, list) and len(x) == 3 and all(number(v) for v in x)


def check_schema(data, c):
    ok = c.that(data.get("version") == 1, "version must be 1")
    for table in ("stand", "moves", "contact", "beats", "feel", "spacing_est", "receives", "flags", "sequences", "targets", "slap", "inch", "story"):
        ok &= c.that(isinstance(data.get(table), dict), f"missing table '{table}'")
    ok &= c.that(isinstance(data.get("airborne"), list), "missing list 'airborne'")
    if not ok:
        return False
    stand = data["stand"]
    c.that(all(stand.get(k) == v for k, v in VEIL_STAND.items()), "stand must stay Veil's STAND, an importer fills left-out fields from it")
    for k in VECTORS: ok &= c.that(triple(stand.get(k)), f"stand.{k} must be three numbers")
    for k in SCALARS: ok &= c.that(number(stand.get(k)), f"stand.{k} must be a number")
    for name in REQUIRED: ok &= c.that(name in data["moves"], f"moves.{name} is missing")
    for name, move in data["moves"].items():
        good = isinstance(move, list) and len(move) >= 4 and number(move[0]) and isinstance(move[1], bool)
        if not c.that(good, f"{name}: must be [seconds, loops, [t, pose], [t, pose], ...]"):
            ok = False
            continue
        times_ = []
        for row in move[2:]:
            if not c.that(isinstance(row, list) and len(row) == 2 and number(row[0]) and isinstance(row[1], dict), f"{name}: bad keyframe {row!r:.60}"):
                ok = False
                continue
            times_.append(row[0])
            for k, v in row[1].items():
                if k in VECTORS + OPTIONAL_VECTORS: ok &= c.that(triple(v), f"{name}@{row[0]}: {k} must be three numbers")
                elif k in SCALARS: ok &= c.that(number(v), f"{name}@{row[0]}: {k} must be a number")
                else: ok &= c.that(False, f"{name}@{row[0]}: unknown pose field '{k}'")
        c.that(all(b > a for a, b in zip(times_, times_[1:])), f"{name}: keyframe times must rise: {times_}")
        c.that(bool(times_) and times_[0] == 0.0 and abs(times_[-1] - move[0]) < 1e-9, f"{name}: keys must run from 0 to {move[0]}")
        gaps = [b - a for a, b in zip(times_, times_[1:])]
        c.that(all(g >= FRAME - 1e-9 for g in gaps), f"{name}: two keys closer than one 60 fps frame")
    return ok


def check_tables(data, c):
    moves, contact, beats, feel = data["moves"], data["contact"], data["beats"], data["feel"]
    for name in ATTACKS + RECEIVES:
        c.that(name in contact, f"contact.{name} is missing")
        if name in contact:
            c.that(0.0 < contact[name] < moves[name][0], f"{name}: contact {contact[name]} outside the clip")
            c.that(any(abs(k[0] - contact[name]) < 1e-9 for k in moves[name][2:]), f"{name}: no keyframe at the contact instant")
    for name in ATTACKS:
        if not (c.that(name in beats and len(beats[name]) == 3, f"beats.{name} must be [to contact, recovery, root distance]")
                and c.that(name in feel and len(feel[name]) == 4, f"feel.{name} must be [zone, weight, limb, follow-through]")
                and c.that(name in data["spacing_est"], f"spacing_est.{name} is missing") and c.that(name in data["flags"], f"flags.{name} is missing")):
            continue
        hit, recovery, apart = beats[name]
        c.that(abs(hit - contact[name]) <= FRAME + 1e-9, f"{name}: beats {hit} and contact {contact[name]} differ by more than 1/60 s")
        c.that(0.0 < recovery and hit + recovery <= moves[name][0] + 1e-9, f"{name}: next input at {hit+recovery:.3f} falls after the clip ends")
        c.that(abs(apart - data["spacing_est"][name]) < 1e-9, f"{name}: beats root distance and spacing_est disagree")
        zone, weight, limb_name, trail = feel[name]
        c.that(zone in ZONES, f"{name}: zone '{zone}' is not one of {sorted(ZONES)}")
        c.that(limb_name in LIMBS, f"{name}: unknown limb '{limb_name}'")
        c.that(0.3 <= weight <= 2.4 and 0.02 <= trail <= 0.16, f"{name}: weight or follow-through out of Veil's scale")
        f = data["flags"][name]
        for k, kind in (("stuns", (int, float)), ("sends", (int, float)), ("ripple", bool), ("hitstop_group", str)):
            c.that(isinstance(f.get(k), kind), f"flags.{name}.{k} is missing or the wrong type")
    # The tone and feel rules of section 3.4 that data can state.
    flags = data["flags"]
    c.that(not flags["wc_chain_l"]["ripple"] and not flags["wc_chain_r"]["ripple"], "chain punches carry no ripple of their own")
    c.that(not flags["wc_stop_kick"]["ripple"] and flags["wc_stop_kick"].get("interrupts") is True, "stop-kick: no ripple, interrupts")
    c.that(not flags["wc_elbow_in"]["ripple"] and flags["wc_elbow_across"]["ripple"], "elbows: ripple on the second only")
    c.that(flags["wc_pak_chop"]["ripple"] and flags["wc_tan_chop"]["ripple"], "both chops are strong counters and ripple")
    c.that(flags["wc_inch"]["ripple"] and flags["wc_inch"]["sends"] == 9.5 and flags["wc_inch"].get("finisher") is True, "one-inch: full wave, sends 9.5")
    c.that(feel["wc_inch"][1] == 2.4 and all(feel[n][1] < 2.4 for n in ATTACKS if n != "wc_inch"), "one-inch must be the heaviest at 2.4")
    c.that("chain" in flags["wc_chain_l"]["hitstop_group"] and flags["wc_chain_l"]["hitstop_group"] == flags["wc_chain_r"]["hitstop_group"], "chain punches share one hit-stop group")


def check_bodies(data, c):
    stand = data["stand"]
    for name, move in data["moves"].items():
        n = max(2, math.ceil(move[0] * 120))
        last, worst_arm, worst_leg, worst_step = None, (0, 0), (0, 0), (0, 0, "")
        low, high = 9.0, -9.0
        for f in range(n + 1):
            t = move[0] * f / n
            p = between(move, stand, t)
            body = solve(p)
            for s in "LR":
                worst_arm = max(worst_arm, (body[s]["asked"], t))
                worst_leg = max(worst_leg, (body[s]["stretch"], t))
                low = min(low, p[s.lower() + "f"][1])
            high = max(high, body["neck"][1])
            if last:
                for s in "LR":
                    for joint in ("wrist", "ankle"):
                        speed = length(sub(body[s][joint], last[s][joint])) / (move[0] / n)
                        worst_step = max(worst_step, (speed, t, f"{s} {joint}"))
            last = body
            c.that(abs(p["twist"]) <= 0.95 and -0.7 <= p["lean"] <= 0.95, f"{name}@{t:.3f}: spine bent past what a back does")
        # 1.0 is a straight limb. A little over is held short by the solver; more would pull the hand off its mark.
        c.that(worst_arm[0] <= 1.0, f"{name}@{worst_arm[1]:.3f}: arm asked for {worst_arm[0]:.3f} of its length")
        c.that(worst_leg[0] <= 1.0, f"{name}@{worst_leg[1]:.3f}: leg asked for {worst_leg[0]:.3f} of its length")
        c.that(low >= 0.095, f"{name}: an ankle goes to {low:.3f} m, under the floor")
        c.that(high <= 1.68, f"{name}: neck at {high:.2f} m")
        c.that(worst_step[0] <= 14.0, f"{name}@{worst_step[1]:.3f}: {worst_step[2]} moves at {worst_step[0]:.1f} m/s")
        if move[1]:
            a, b = move[2][1], move[-1][1]
            c.that(a == b, f"{name}: loops, so the first and last key must match")
        # The foot under him holds still while the other one works: never both off the floor, except where flagged.
        if name not in data["airborne"]:
            c.that(all(min(between(move, stand, move[0] * f / n)[k][1] for k in ("lf", "rf")) <= 0.125 for f in range(n + 1)),
                   f"{name}: both feet leave the floor")


def check_guard(data, c):
    p = between(data["moves"]["wc_guard"], data["stand"], 0.0)
    guard = data["moves"]["wc_guard"][2][1]
    b = solve(p)
    c.that(all(abs(p[s][0]) <= 0.06 for s in "LR"), "wc_guard: both hands belong on the centreline")
    c.that(p["L"][2] - p["R"][2] >= 0.10, "wc_guard: man sao must lead wu sao")
    c.that(p["fist"] <= 0.2, "wc_guard: hands are open")
    front, rear = p["lf"][2], p["rf"][2]
    share = (b["hip"][2] - rear) / (front - rear)
    c.that(0.24 <= share <= 0.40, f"wc_guard: {share:.0%} of the weight is on the front foot, wanted about 30%")
    for name in ATTACKS:
        first, final = data["moves"][name][2][1], data["moves"][name][-1][1]
        # Chain punches and the second elbow pick up from the form before them; one-inch starts on the still beat.
        if name in ("wc_pak_chop", "wc_tan_chop", "wc_elbow_in", "wc_stop_kick"):
            c.that(first == guard, f"{name}: should start in the guard")
        if name != "wc_stop_kick":
            c.that(final == guard, f"{name}: should end in the guard")
        c.that(all(set(k[1]) >= set(VECTORS + SCALARS) for k in data["moves"][name][2:]), f"{name}: every key must be written out in full, or Veil's boxing stance leaks in")


def check_chain(data, c):
    stand = data["stand"]
    for name, s, o in (("wc_chain_l", "L", "R"), ("wc_chain_r", "R", "L")):
        move, hit = data["moves"][name], data["contact"][name]
        body = solve(between(move, stand, hit))
        c.that(abs(body[s]["wrist"][0]) <= 0.045, f"{name}: fist is {body[s]['wrist'][0]:+.3f} m off the centreline at contact")
        crossed = None
        for f in range(int(hit * 240) + 1):
            t = f / 240.0
            b = solve(between(move, stand, t))
            sh = abs(b[s]["shoulder"][0] - 0.0)
            c.that(abs(b[s]["elbow"][0]) <= sh + 0.01, f"{name}@{t:.3f}: elbow flares {abs(b[s]['elbow'][0]):.3f} m past the shoulder {sh:.3f} m")
            c.that(b[s]["elbow"][1] < b[s]["shoulder"][1], f"{name}@{t:.3f}: elbow rises above the shoulder")
            if crossed is None and b[s]["wrist"][2] >= b[o]["wrist"][2]:
                crossed = (t, b[s]["wrist"][1] - b[o]["wrist"][1])
        if c.that(crossed is not None, f"{name}: the punching hand never passes the returning one"):
            c.that(crossed[1] >= 0.05, f"{name}: returning hand is only {crossed[1]:.3f} m under the outgoing one as they pass at {crossed[0]:.3f} s")
        square = between(move, stand, hit)
        c.that(abs(square["turn"] + square["twist"]) <= 0.20, f"{name}: shoulders are turned {square['turn']+square['twist']:+.2f} rad, they should stay square")
        gap = between(move, stand, hit)
        c.that(gap["lean"] <= 0.16, f"{name}: leans into the punch")


def check_hits(data, c, report):
    """The striking point at contact, seen from a defender 6% shorter, equal and 6% taller."""
    stand = data["stand"]
    for name in ATTACKS:
        body = solve(between(data["moves"][name], stand, data["contact"][name]))
        point = strike_point(body, data["feel"][name][2])
        apart = data["beats"][name][2]
        target = data["targets"].get(name)
        if not c.that(target in TARGETS, f"targets.{name}: '{target}' is not a permitted target"):
            continue
        box = TARGETS[target]
        gap = apart - point[2]       # from the striking point to the defender's root line
        for size in (0.94, 1.0, 1.06):
            y = point[1] / (SHOULDER_HEIGHT * size)
            x = abs(point[0])
            slack = 0.03 / SHOULDER_HEIGHT
            c.that(box["y"][0] - slack <= y <= box["y"][1] + slack, f"{name}: lands at {y:.2f} of shoulder height on a x{size} defender, outside {target} {box['y']}")
            c.that(box["x"][0] - 0.03 <= x <= box["x"][1] + 0.03, f"{name}: lands {x:.2f} m off his middle, outside {target}")
            c.that(not (THROAT["y"][0] <= y <= THROAT["y"][1] and x < THROAT["x"]), f"{name}: that is the throat on a x{size} defender")
            c.that(not (KNEE[0] <= y <= KNEE[1]), f"{name}: that is the knee on a x{size} defender")
        # Trunk half-depth is about 0.12 m. The thigh of the leg that comes forward is a stride ahead of the root: 0.32 m on the baked body.
        c.that(0.04 <= gap <= (0.34 if target.startswith("thigh") else 0.24), f"{name}: striking point stops {gap:.3f} m from the defender's root line at {apart} m; body surface is about 0.10 to 0.16")
        if report:
            print(f"  {name:16s} contact {data['contact'][name]:.3f}s  point x{point[0]:+.3f} y{point[1]:.3f} z{point[2]:.3f}  "
                  f"{point[1]/SHOULDER_HEIGHT:.2f} of shoulder height  {gap:.3f} m to his root  -> {target}")


def check_special(data, c):
    stand, moves, contact = data["stand"], data["moves"], data["contact"]
    for name, s, o in (("wc_pak_chop", "R", "L"), ("wc_tan_chop", "R", "L")):
        slap = data["slap"][name]
        c.that(0.0 < contact[name] - slap <= 2 * FRAME + 1e-9, f"{name}: chop must land within two frames of the bridge hand ({slap} -> {contact[name]})")
        p = between(moves[name], stand, contact[name])
        c.that(p["fist"] <= 0.2, f"{name}: a chop is an open hand")
    # Elbows: the hand folds back to the opposite collar while the elbow leads.
    for name, s in (("wc_elbow_in", "R"), ("wc_elbow_across", "L")):
        b = solve(between(moves[name], stand, contact[name]))[s]
        fold = length(sub(b["wrist"], b["shoulder"])) / sum(ARM)
        c.that(fold <= 0.66, f"{name}: arm is {fold:.2f} open, an elbow strike is folded")
        c.that(b["elbow"][2] > b["wrist"][2] and b["elbow"][2] > b["shoulder"][2] + 0.15, f"{name}: the elbow must lead")
        c.that(0.74 <= data["beats"][name][2] <= 0.85, f"{name}: pocket distance is about 0.78 m")
    # Stop-kick: planted knee bent, hands up, kicking foot lands forward.
    k = solve(between(moves["wc_stop_kick"], stand, contact["wc_stop_kick"]))
    c.that(k["L"]["stretch"] <= 0.985, "wc_stop_kick: standing knee is locked")
    c.that(all(k[s]["wrist"][1] >= 1.10 for s in "LR"), "wc_stop_kick: hands drop")
    end = between(moves["wc_stop_kick"], stand, moves["wc_stop_kick"][0])
    c.that(end["rf"][2] > stand["rf"][2] + 0.3, "wc_stop_kick: the foot must plant forward")
    # One inch: a held fist, then hips and shoulders do the work.
    m, hit = moves["wc_inch"], contact["wc_inch"]
    hold, release = data["inch"]["hold"], data["inch"]["release"]
    a, b, z = (solve(between(m, stand, t)) for t in (hold[0], release, hit))
    c.that(release - hold[0] >= 0.12 - 1e-9, "wc_inch: the still beat is shorter than 0.12 s")
    c.that(length(sub(a["R"]["wrist"], b["R"]["wrist"])) <= 0.006, "wc_inch: the fist moves during the still beat")
    before, after = strike_point(b, "R Hand"), strike_point(z, "R Hand")
    surface = data["beats"]["wc_inch"][2] - data["inch"]["chest_depth_m"]
    c.that(0.03 <= surface - before[2] <= 0.08, f"wc_inch: fist waits {100*(surface-before[2]):.1f} cm from the sternum, wanted 3 to 8")
    c.that(after[2] >= surface, "wc_inch: the fist never reaches the sternum")
    ground = lambda p: p["R"]["shoulder"][2]
    c.that(ground(z) - ground(b) >= 0.05, "wc_inch: the shoulder must carry the punch forward")


def check_pairs(data, c):
    stand, moves, contact = data["stand"], data["moves"], data["contact"]
    for name in ATTACKS:
        got = data["receives"].get(name)
        if c.that(got in moves or got in VEIL_RECEIVES, f"receives.{name}: '{got}' is neither here nor in Veil"):
            if got in RECEIVES:
                c.that(abs(contact[got] - contact[name]) <= FRAME + 1e-9, f"{name}/{got}: contact {contact[name]} against {contact[got]}")
                # He must not react before he is touched.
                early = solve(between(moves[got], stand, contact[got] * 0.5))
                start = solve(between(moves[got], stand, 0.0))
                c.that(length(sub(early["chest"], start["chest"])) <= 0.05 or got == "stopped", f"{got}: chest moves before contact")
    for name in RECEIVES:
        c.that(name in data["receives"].values(), f"{name}: nothing leads to it")
    chain = data["sequences"]["wc_chain"]
    beats = data["beats"]
    c.that(chain["forms"] == ["wc_chain_l", "wc_chain_r", "wc_chain_l", "wc_chain_r", "wc_chain_l"], "chain: five alternating forms, left first")
    at, expect = 0.0, []
    for form in chain["forms"]:
        expect.append(at + beats[form][0])
        at += beats[form][0] + beats[form][1]
    c.that(len(chain["contacts"]) == 5 and all(abs(a - b) <= FRAME for a, b in zip(chain["contacts"], expect)), f"chain contacts {chain['contacts']} should be {[round(x, 3) for x in expect]}")
    c.that(chain["contacts"][-1] < moves["chain_driven"][0], "chain_driven ends before the fifth punch")
    keys = [k[0] for k in moves["chain_driven"][2:]]
    c.that(all(min(abs(k - t) for k in keys) <= FRAME for t in chain["contacts"]), "chain_driven: every one of the five contacts needs its own key")
    c.that(chain["ripple"] == [False] * 4 + [True], "chain: ripple on the fifth only")
    c.that(chain["last"]["drive_m"] > 0 and chain["last"]["weight"] > data["feel"]["wc_chain_l"][1], "chain: the fifth punch must be heavier and drive")
    # Punch hands over to punch: where one is when the next input opens is where the other begins.
    for one, two in (("wc_chain_l", "wc_chain_r"), ("wc_chain_r", "wc_chain_l")):
        a = solve(between(moves[one], stand, beats[one][0] + beats[one][1]))
        b = solve(between(moves[two], stand, 0.0))
        jump = max(length(sub(a[s][j], b[s][j])) for s in "LR" for j in ("wrist", "elbow", "ankle"))
        c.that(jump <= 0.12, f"{one} -> {two}: a limb jumps {jump:.3f} m between punches")
    c.that(abs(beats["wc_chain_l"][2] - beats["wc_chain_r"][2]) <= 0.04, "chain: root distance must hold within 4 cm")
    elbows = data["sequences"]["wc_short_elbows"]
    c.that(elbows["forms"] == ["wc_elbow_in", "wc_elbow_across"], "short elbows: in, then across")
    # The second elbow starts where the first is when the next input opens. No reset through the guard.
    a = solve(between(moves["wc_elbow_in"], stand, beats["wc_elbow_in"][0] + beats["wc_elbow_in"][1]))
    b = solve(between(moves["wc_elbow_across"], stand, 0.0))
    jump = max(length(sub(a[s][j], b[s][j])) for s in "LR" for j in ("wrist", "elbow"))
    c.that(jump <= 0.12, f"elbows: hands jump {jump:.3f} m between the two")


def check_story(data, c):
    path = os.path.join(HERE, "..", "..", "story", "moves.json")
    if not c.that(os.path.exists(path), "story/moves.json not found"):
        return
    rows = {r["move"]: r for r in json.load(open(path, encoding="utf-8")) if r["discipline"] == "wing_chun"}
    for move, row in rows.items():
        use = data["story"].get(move)
        if c.that(isinstance(use, dict), f"story.{move}: no forms for a move Chú Tám teaches"):
            c.that(use["keys"] == row["keys"], f"story.{move}: keys {use['keys']} against {row['keys']} in story/moves.json")
            c.that(all(f in data["moves"] for f in use["forms"]), f"story.{move}: unknown form")


def check_research(c):
    path = os.path.join(HERE, "sources.json")
    if not c.that(os.path.exists(path), "sources.json is missing"):
        return
    sources = json.load(open(path, encoding="utf-8"))
    clips = {row["id"]: row for row in sources["clips"]}
    c.that(len(clips) == len(sources["clips"]), "sources: clip ids repeat")
    for i, row in clips.items():
        for k in ("url", "practitioner", "channel", "title", "published", "fps", "fps_basis", "views", "observed", "licence"):
            c.that(bool(row.get(k)), f"sources.{i}.{k} is empty")
        c.that(str(row.get("url", "")).startswith("https://www.youtube.com/"), f"sources.{i}: url")
    for name in MEASURES:
        used = sources["techniques"].get(name, {}).get("clips", [])
        c.that(len(set(used)) >= 3 and all(u in clips for u in used), f"sources.techniques.{name}: needs three known clips")
        path = os.path.join(HERE, "measures", name + ".measure.json")
        if not c.that(os.path.exists(path), f"measures/{name}.measure.json is missing"):
            continue
        m = json.load(open(path, encoding="utf-8"))
        c.that(m.get("technique") == name and len(m.get("clips", [])) >= 1, f"{name}: measure has no clips")
        for clip in m["clips"]:
            c.that(clip["source"] in clips, f"{name}: measured clip {clip['source']} is not in sources.json")
            c.that(all(b["t"] >= a["t"] for a, b in zip(clip["phases"], clip["phases"][1:])), f"{name}/{clip['source']}: phases out of order")
        c.that("median" in m and "spread" in m, f"{name}: needs a median and its spread")


def run(data, report=False, research=True):
    c = Checks()
    if check_schema(data, c):
        check_tables(data, c)
        for f in (check_bodies, check_guard, check_chain, check_special, check_pairs, check_story):
            f(data, c)
        check_hits(data, c, report)
    if research:
        check_research(c)
    return c


# ---- proving the checks can fail -----------------------------------------------------------------
def selftest(data):
    def at(d, name, t): return next(k[1] for k in d["moves"][name][2:] if abs(k[0] - t) < 1e-9)
    def hit(d, name): return at(d, name, d["contact"][name])
    broken = {
        "keys out of order": lambda d: d["moves"]["wc_inch"][3].__setitem__(0, 9.0),
        "unknown pose field": lambda d: d["moves"]["wc_guard"][2][1].__setitem__("wings", 1),
        "contact outside clip": lambda d: d["contact"].__setitem__("wc_inch", 5.0),
        "beats drift from contact": lambda d: d["beats"]["wc_stop_kick"].__setitem__(0, d["contact"]["wc_stop_kick"] + 0.03),
        "detached wrist": lambda d: hit(d, "wc_chain_l").__setitem__("L", [0.0, 1.3, 1.4]),
        # On the way out: at contact the arm is nearly straight and has no elbow to flare.
        "elbow flared": lambda d: at(d, "wc_chain_r", 0.055).__setitem__("re", [-1.0, 0.1, 0.0]),
        "chop to the throat": lambda d: hit(d, "wc_pak_chop").__setitem__("R", [0.0, 1.50, hit(d, "wc_pak_chop")["R"][2]]),
        "kick to the knee": lambda d: hit(d, "wc_stop_kick").__setitem__("rf", [0.0, 0.50, hit(d, "wc_stop_kick")["rf"][2]]),
        "receive out of step": lambda d: d["contact"].__setitem__("blasted", d["contact"]["blasted"] - 0.05),
        "ripple on a chain punch": lambda d: d["flags"]["wc_chain_l"].__setitem__("ripple", True),
        "head zone": lambda d: d["feel"]["wc_elbow_in"].__setitem__(0, "head"),
        "foot through the floor": lambda d: hit(d, "wc_stop_kick").__setitem__("lf", [0.1, 0.02, 0.1]),
        "keys differ from the story": lambda d: d["story"]["wc_one_inch"].__setitem__("keys", "LLL"),
        "punches do not join up": lambda d: at(d, "wc_chain_r", 0).__setitem__("L", [0.02, 1.17, 0.20]),
        "stand replaced": lambda d: d["stand"].__setitem__("turn", 0.0),
        "fist moves on the still beat": lambda d: at(d, "wc_inch", 0.12).__setitem__("R", [-0.02, 1.20, 0.42]),
        "guard missing a field": lambda d: at(d, "wc_guard", 1.2).pop("turn") and at(d, "wc_pak_chop", 0.08).pop("turn"),
    }
    # Each fault must be caught by the rule written for it, not by some other rule that happens to trip.
    says = {
        "keys out of order": "keyframe times must rise", "unknown pose field": "unknown pose field", "contact outside clip": "outside the clip",
        "beats drift from contact": "differ by more than 1/60", "detached wrist": "arm asked for", "elbow flared": "elbow",
        "chop to the throat": "throat", "kick to the knee": "that is the knee", "receive out of step": "wc_inch/blasted",
        "ripple on a chain punch": "no ripple of their own", "head zone": "is not one of", "foot through the floor": "under the floor",
        "keys differ from the story": "in story/moves.json", "punches do not join up": "between punches", "stand replaced": "Veil's STAND",
        "fist moves on the still beat": "during the still beat", "guard missing a field": "written out in full",
    }
    missed = []
    for label, damage in broken.items():
        d = copy.deepcopy(data)
        damage(d)
        if not any(says[label] in text for text in run(d, research=False).bad):
            missed.append(label)
    print(f"selftest: {len(broken) - len(missed)} of {len(broken)} deliberate faults caught")
    for m in missed:
        print("  NOT CAUGHT:", m)
    return not missed


def main():
    with open(os.path.join(HERE, "wing_chun.json"), encoding="utf-8") as f:
        data = json.load(f)
    if "--selftest" in sys.argv:
        return 0 if selftest(data) else 1
    c = run(data, "--report" in sys.argv)
    for text in c.bad:
        print("FAIL", text)
    print(f"{'FAIL' if c.bad else 'PASS'}: {c.count - len(c.bad)} of {c.count} checks, {len(data['moves'])} moves")
    return 1 if c.bad else 0


if __name__ == "__main__":
    sys.exit(main())
