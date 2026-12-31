#!/usr/bin/env python3
"""Turn the joint tracks into measures/*.measure.json. Standard library only.

    python3 research/wing_chun/reduce.py

tracks/*.json hold 2D joints per video frame (Apple Vision, run on frames held in memory; no picture or
video was kept). EVENTS below holds the frame times a person picked by reading the frame strip next to the
wrist, elbow or ankle track. Everything else is arithmetic.

Units: shoulder height = 1. `forward` is towards the opponent from the neck's position at the first event,
`up` is 1.0 at the neck point (the middle of the shoulders) at the first event. Known limits, repeated in
every file: one camera sees no depth, so a limb pointing at the camera reads short; the body scale comes
from the legs only where the feet are in frame.
"""
import json
import math
import os
import statistics

HERE = os.path.dirname(os.path.abspath(__file__))
JOINTS = ("wrist", "elbow", "shoulder", "hip", "knee", "ankle")
SHORT = {"wrist": "wr", "elbow": "el", "shoulder": "sh", "hip": "hip", "knee": "kn", "ankle": "an"}

# One row per repetition: track, striking side, how the scale is found, whether its clock is usable,
# {event: seconds in the video}, a note. Forward is +1 (towards the right of the picture) or -1.
E = ("load", "release", "extension", "retract")
EVENTS = {
    "wc_chain": {
        "measures": "One exchange of hands. load: the back hand starts. release: it is moving at speed. extension: arm out. retract: the other hand is home.",
        "rows": [
            ("chain_howcast_fast", "l", "legs", True, -1, (109.609, 109.651, 109.818, 109.901), "teaching pace, side view"),
            ("chain_kfs", "r", "arm", True, -1, (28.850, 28.883, 29.017, 29.083), "light contact on a partner's pads, near side view"),
            ("chain_kfs", "l", "arm", True, -1, (29.317, 29.383, 29.517, 29.617), "same clip, other hand"),
            ("chainfront_qtr", "l", "shoulders", False, 1, (107.460, 107.540, 107.820, 108.260), "FRONT view at about quarter speed: `forward` here is SIDEWAYS from the neck; use it for the centreline only"),
        ]},
    "wc_pak_tan_chop": {
        "measures": "The chopping hand. load: hand folded across the chest. release: it leaves. extension: edge on the partner. retract: it comes off.",
        "rows": [
            ("chop_man_c", "l", "arm", True, -1, (255.963, 256.129, 256.504, 256.796), "tan then chop, second beat of the drill"),
            ("chop_man_c", "l", "arm", True, -1, (257.379, 257.462, 257.629, 257.921), "same drill, faster"),
            ("chop_man_d", "l", "arm", True, -1, (253.546, 253.588, 253.921, 254.379), "from hands down: both hands meet the punch at 253.50, chop follows; the window ends with the arm still out"),
            ("chop_tong", "l", "torso", True, 1, (38.833, 38.967, 39.167, 40.167), "over a held arm, edge to the shoulder; sampled at 15 fps, then held for teaching"),
            ("chop_lion", "l", "torso", True, 1, (136.267, 136.333, 136.467, 136.600), "alone, no partner; sampled at 15 fps"),
        ],
        # The hand that meets the punch. Kept apart: it is a different hand and never enters the chop's medians.
        "bridge": [
            ("pak_lvus", "l", "legs", True, 1, (37.246, 37.329, 37.454, 37.788), "pak sau with a step in, against a jab; retract is when both hands are on the arm"),
            ("chop_man_d", "r", "arm", True, -1, (253.088, 253.254, 253.421, 253.504), "hands rise from the waist to the punch; retract is the moment of touch"),
        ]},
    "wc_short_elbows": {
        "measures": "The striking elbow. load: it starts back. release: it comes over (kap) or round (paai). extension: elbow at the partner. retract: last frame held. The median mixes three kap jarn and one paai jaang; read clips[] for one of them.",
        "rows": [
            ("elb_kwok1", "r", "torso", True, 1, (8.683, 8.950, 9.350, 9.583), "kap jarn over the top"),
            ("elb_kwok2", "r", "legs", True, 1, (14.517, 14.850, 15.083, 15.583), "kap jarn over the top"),
            ("elb_kwok3", "r", "legs", True, 1, (20.583, 20.750, 20.983, 21.483), "kap jarn over the top"),
            ("elb_paai2", "r", "legs", True, 1, (36.229, 36.354, 36.521, 36.562), "paai jaang, flat, carried by the turn of the hips"),
        ]},
    "wc_stop_kick": {
        "measures": "The kicking ankle. load: foot leaves the floor. release: knee is up, shin starts out. extension: leg out. retract: foot starts back.",
        "rows": [
            ("kickwce_a", "r", "legs", True, 1, (36.160, 36.360, 36.520, 36.680), "front thrust at waist height, alone; HIGHER than the game's target"),
            ("kick_nate_a", "r", "legs", True, -1, (2.917, 2.983, 3.150, 3.617), "jeet tek on a dummy's leg; the lift is before the clip starts, so its load is short"),
            ("kick_nate_b", "r", "legs", True, -1, (5.550, 5.783, 5.983, 6.617), "jeet tek on a dummy's leg, whole kick"),
            ("kick_awca", "r", "legs", True, 1, (113.850, 114.317, 114.617, 114.950), "jeet gerk at shin height, slow; LOWER than the game's target"),
            ("kick_awca_b", "r", "legs", True, 1, (111.857, 111.923, 112.090, 112.323), "jeet gerk at shin height, brisk; starts with the knee already up"),
        ]},
    "wc_inch": {
        "measures": "The punching wrist. load: first movement after the still wait. release: the fist goes. extension: the arm stops opening. retract: the fist comes off.",
        "rows": [
            ("inch_mothugs2", "r", "torso", True, -1, (0.950, 1.017, 1.283, 1.450), "fist still from the start of the clip; the body leans in from 0.92 s, before the fist goes; the receiver starts to move at 1.15 s"),
            ("inchleung", "r", "torso", True, 1, (12.883, 13.050, 13.217, 13.350), "the hand draws back about 0.08 of shoulder height first"),
            ("inchkfn", "r", "torso", False, 1, (28.217, 28.483, 29.117, 29.417), "slow motion on a heavy bag, slowing factor not published: no timing taken"),
        ]},
    "wc_guard": {
        "measures": "Held man sao / wu sao. The four events are four samples of a still pose, not phases.",
        "rows": [
            ("guard_hc_side", None, "legs", False, -1, (103.521, 104.521, 105.521, 106.854), "side view, right hand leads"),
            ("guard_hc_turn", None, "legs", False, -1, (148.583, 148.750, 148.917, 149.083), "side view again, before the turn"),
            ("guard_2", None, "shoulders", False, 1, (97.480, 97.980, 98.480, 98.980), "FRONT view: `forward` here is SIDEWAYS from the neck; both wrists sit on the centreline"),
            ("guard_3", None, "legs", False, 1, (42.133, 42.200, 42.333, 42.467), "three-quarter view, a moment of the lead hand going out from wu sao; angle shortens the arms"),
        ]},
}
FRONT = ("chainfront_qtr", "guard_2")     # sideways numbers, never mixed into the medians


def median(x): return statistics.median(x)


def load(tag):
    with open(os.path.join(HERE, "tracks", tag + ".json"), encoding="utf-8") as f:
        d = json.load(f)
    frames = [(t, {n: j for n, j in zip(d["joints"], row) if j}) for t, row in d["frames"]]
    return d["clip"], frames


def scale(frames, how):
    """Pixels per shoulder height."""
    got = []
    for _, p in frames:
        if how == "legs" and all(k in p and p[k][2] > .3 for k in ("lsh", "rsh", "lan", "ran")):
            got.append((max(p["lan"][1], p["ran"][1]) - (p["lsh"][1] + p["rsh"][1]) / 2) / 0.93)   # ankle sits at 0.07
        if how == "torso" and "root" in p and p["root"][2] > .18:
            got.append(math.dist(p["neck"][:2], p["root"][:2]) / 0.38)
        if how == "shoulders" and all(k in p and p[k][2] > .2 for k in ("lsh", "rsh")):     # a square front view only
            got.append(math.dist(p["lsh"][:2], p["rsh"][:2]) / 0.27)
        if how == "arm":
            for s in "lr":
                if all(s + k in p and p[s + k][2] > .35 for k in ("sh", "el", "wr")):
                    got.append((math.dist(p[s + "sh"][:2], p[s + "el"][:2]) + math.dist(p[s + "el"][:2], p[s + "wr"][:2])) / 0.39)
    if how == "arm":      # foreshortening only ever makes an arm look short, so trust the long ones
        return sorted(got)[int(len(got) * .95)]
    return median(got)


def nearest(frames, t, name):
    """The joint at the closest frame that saw it, within 0.07 s."""
    best = min(((abs(ft - t), p[name]) for ft, p in frames if name in p and p[name][2] > .3), default=None, key=lambda x: x[0])
    return best[1] if best and best[0] <= 0.07 else None


def measure_rows(rows):
    clips = []
    for tag, side, how, clock, sign, when, note in rows:
        clip, frames = load(tag)
        px = scale(frames, how)
        zero = min(frames, key=lambda f: abs(f[0] - when[0]))[1]["neck"]
        def place(j): return [round(sign * (j[0] - zero[0]) / px, 3), round(1 + (zero[1] - j[1]) / px, 3)]
        phases = []
        for label, t in zip(E if side else ("still_1", "still_2", "still_3", "still_4"), when):
            seen = {}
            for s in "lr":
                role = {None: {"l": "left", "r": "right"}[s]}.get(side, "striking" if s == side else "other")
                seen[role] = {j: (place(q) if (q := nearest(frames, t, s + SHORT[j])) else None) for j in JOINTS}
            neck = nearest(frames, t, "neck")
            phases.append({"phase": label, "t": t, "frame60": round((t - when[0]) * 60), "neck": place(neck) if neck else None, "joints": seen})
        row = {"source": clip, "track": tag, "scale_from": how, "note": note}
        if side:
            row["striking_side"] = {"l": "left", "r": "right"}[side]
        row["timing"] = {"load": round(when[1] - when[0], 3),
                         "extension": round(when[2] - when[1], 3), "retract": round(when[3] - when[2], 3),
                         "to_contact": round(when[2] - when[0], 3)} if clock and side else None
        row["phases"] = phases
        clips.append(row)
    return clips


def measure(name, spec):
    clips = measure_rows(spec["rows"])
    bridge = measure_rows(spec.get("bridge", []))
    timed = [c for c in clips if c["timing"]]
    mid, wide = {}, {}
    if timed:
        mid["seconds"], wide["seconds"], mid["frames60"] = {}, {}, {}
        for k in ("load", "extension", "retract", "to_contact"):
            v = [c["timing"][k] for c in timed]
            mid["seconds"][k] = round(median(v), 3)
            wide["seconds"][k] = [min(v), max(v)]
            mid["frames60"][k] = round(median(v) * 60)
        # The same medians as moments on one clock that starts at `load`.
        s = mid["seconds"]
        starts = {"load": 0.0, "release": s["load"], "extension": s["load"] + s["extension"], "retract": s["load"] + s["extension"] + s["retract"]}
        mid["phase_at"] = {k: {"s": round(v, 3), "frame60": round(v * 60)} for k, v in starts.items()}
    # Poses: the front view never mixes with side views.
    side_on = [c for c in clips if c["track"] not in FRONT]
    mid["joints"], wide["joints"] = {}, {}
    for i, phase in enumerate(side_on[0]["phases"]):
        a, b = {}, {}
        for role in phase["joints"]:
            for j in JOINTS:
                pts = [c["phases"][i]["joints"][role][j] for c in side_on if c["phases"][i]["joints"][role][j]]
                if pts:
                    a.setdefault(role, {})[j] = [round(median(q[n] for q in pts), 3) for n in (0, 1)]
                    b.setdefault(role, {})[j] = {"forward": [min(q[0] for q in pts), max(q[0] for q in pts)],
                                                 "up": [min(q[1] for q in pts), max(q[1] for q in pts)], "n": len(pts)}
        mid["joints"][phase["phase"]], wide["joints"][phase["phase"]] = a, b
    return {"technique": name, "what_is_measured": spec["measures"],
            "units": "seconds in the source video; joints are [forward, up] in shoulder heights, neck at the first event = [0, 1]",
            "method": "Apple Vision 2D pose per frame, events picked by eye on the frame strip, arithmetic in reduce.py",
            "limits": ["single camera: no depth", "event picking is good to about one source frame (33 to 42 ms)",
                       "scale_from torso or arm uses body proportions, not feet, and is good to about 10 percent",
                       "teaching and demonstration pace; the game's clip is faster on purpose, see docs/WING_CHUN_SPEC.md"],
            "timed_repetitions": len(timed), "median": mid, "spread": wide, "clips": clips, **({"bridge_hand": bridge} if bridge else {})}


def compact(x, depth=0):
    """JSON with one phase or pose per line, so a diff can be read."""
    flat = json.dumps(x, ensure_ascii=False)
    if not isinstance(x, (dict, list)) or len(flat) < 150:
        return flat
    pad, end = "\n" + " " * (depth + 1), "\n" + " " * depth
    if isinstance(x, dict):
        return "{" + ",".join(pad + json.dumps(k, ensure_ascii=False) + ": " + compact(v, depth + 1) for k, v in x.items()) + end + "}"
    return "[" + ",".join(pad + compact(v, depth + 1) for v in x) + end + "]"


if __name__ == "__main__":
    os.makedirs(os.path.join(HERE, "measures"), exist_ok=True)
    for technique, spec in EVENTS.items():
        out = measure(technique, spec)
        with open(os.path.join(HERE, "measures", technique + ".measure.json"), "w", encoding="utf-8") as f:
            f.write(compact(out) + "\n")
        print(technique, out["median"].get("seconds"), out["spread"].get("seconds"))
