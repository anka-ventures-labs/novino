#!/usr/bin/env python3
"""Writes the Wing Chun book that the game loads, from the checked poses beside this file.

    python3 research/wing_chun/runtime.py           # writes game/data/novino/forms/wing_chun.json
    python3 research/wing_chun/runtime.py --check   # fails if that file is not what this would write

The book has the shape of Atum World's fighting/forms/*.json and could stand there as it is. Added here, because the research poses have no field for it:
wrist rolls (lr, rr: 0 is the thumb towards the inside of the elbow, +pi/2 the palm up on a forward strike), the rules, what each blow gives, and two
receives that only the game needs. `spacing` is what `tests/test_arena.gd -- --measure` reads off the baked bodies.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = os.path.join(HERE, "wing_chun.json")
OUT = os.path.join(HERE, "..", "..", "game", "data", "novino", "forms", "wing_chun.json")

# Radians by clip, hand and key time. Keys between are not listed: they are nought, which is an upright hand.
ROLLS = {
    # The bridge hand slaps with the palm turned a little down, and the chop is flat, little finger first.
    "wc_pak_chop": {"lr": {0.08: -0.25, 0.165: -0.55, 0.19: -0.65, 0.25: -0.5, 0.39: -0.15},
                    "rr": {0.08: 0.0, 0.165: 0.0, 0.19: 0.0, 0.25: 0.0, 0.39: 0.0}},
    # Tan: the forearm turns as it wedges, and the palm looks up when it meets the arm.
    "wc_tan_chop": {"lr": {0.08: 0.75, 0.165: 1.5, 0.19: 1.55, 0.25: 1.45, 0.39: 0.6},
                    "rr": {0.08: 0.0, 0.165: 0.0, 0.19: 0.0, 0.25: 0.0, 0.39: 0.0}},
}
# id: next, energy, reach, spacing, receive and what else a hit may have. Next and weight come from beats and feel.
HITS = {
    "wc_chain_l": {"energy": 12, "reach": 1.45, "receive": "chain_driven"},
    "wc_chain_r": {"energy": 12, "reach": 1.45, "receive": "chain_driven"},
    "wc_chain_5": {"energy": 18, "reach": 1.45, "receive": "chain_driven", "sends": 4.3, "stays": True},
    "wc_pak_chop": {"energy": 30, "reach": 1.55, "receive": "arm_slapped", "stuns": 1.4},
    "wc_tan_chop": {"energy": 30, "reach": 1.55, "receive": "arm_wedged", "stuns": 1.4},
    "wc_elbow_in": {"energy": 34, "reach": 1.4, "receive": "fold"},
    "wc_elbow_across": {"energy": 34, "reach": 1.4, "receive": "buckle", "stuns": 1.2},
    "wc_stop_kick": {"energy": 20, "reach": 1.9, "receive": "stopped", "stuns": 0.9, "interrupts": True},
    "wc_inch": {"energy": 60, "reach": 1.4, "receive": "blasted", "stuns": 2.6, "sends": 9.5, "settle": True},
}
RULES = [
    {"when": {"clip": "counter", "incoming": "cross", "knows": "wc_pak_chop"}, "use": "wc_tan_chop"},
    {"when": {"clip": "counter", "incoming": "smash", "knows": "wc_pak_chop"}, "use": "wc_tan_chop"},
    {"when": {"clip": "counter", "incoming": "bat_swing_r", "knows": "wc_pak_chop"}, "use": "wc_tan_chop"},
    {"when": {"clip": "counter", "knows": "wc_pak_chop"}, "use": "wc_pak_chop"},
    {"when": {"clip": "finish", "full": True, "knows": "wc_one_inch"}, "use": "wc_inch"},
    {"when": {"clip": "finish", "knows": "wc_short_elbows"}, "use": ["wc_elbow_in", "wc_elbow_across"]},
    # Five in a row, starting with the hand that is free.
    {"when": {"clip": "heavy", "keys": "LLLH", "history": ["wc_chain_l"], "knows": "wc_chain_punches"},
     "use": ["wc_chain_r", "wc_chain_l", "wc_chain_r", "wc_chain_l", "wc_chain_5"]},
    {"when": {"clip": "heavy", "keys": "LLLH", "knows": "wc_chain_punches"}, "use": ["wc_chain_l", "wc_chain_r", "wc_chain_l", "wc_chain_5"]},
    {"when": {"clip": "heavy", "keys": "LLH", "knows": "wc_short_elbows"}, "use": ["wc_elbow_in", "wc_elbow_across"]},
    {"when": {"clip": "heavy", "sprint": True, "knows": "wc_stop_kick"}, "use": "wc_stop_kick"},
    {"when": {"clip": "heavy", "distance": [1.15, 9], "knows": "wc_stop_kick"}, "use": "wc_stop_kick"},
    {"when": {"clip": "heavy", "knows": "wc_short_elbows"}, "use": "wc_elbow_in"},
    {"when": {"clip": "strike", "answer": "riposte", "knows": "wc_short_elbows"}, "use": "wc_elbow_across"},
    {"when": {"clip": "strike", "history": ["wc_chain_l"]}, "use": "wc_chain_r"},
    {"when": {"clip": "strike"}, "use": "wc_chain_l"},
]
# He reaches with the right, and the palm-up forearm takes it outward. The other way round from arm_slapped.
WEDGED = [0.7, False,
    [0, {"turn": 0.05, "twist": 0.4, "lean": 0.15, "R": [0.0, 1.38, 0.62], "L": [0.17, 1.38, 0.25], "hip": [0.02, -0.08, 0.06], "rf": [-0.19, 0.14, -0.2], "rt": 0.4}],
    [0.1, {"turn": 0.05, "twist": 0.4, "lean": 0.15, "R": [0.0, 1.38, 0.62], "L": [0.17, 1.38, 0.25], "hip": [0.02, -0.08, 0.06], "rf": [-0.19, 0.14, -0.2], "rt": 0.4}],
    [0.165, {"turn": 0.0, "twist": 0.3, "lean": 0.14, "R": [-0.16, 1.37, 0.58], "L": [0.17, 1.38, 0.25], "hip": [0.02, -0.08, 0.05]}],
    [0.19, {"turn": -0.05, "twist": 0.2, "lean": 0.12, "R": [-0.24, 1.36, 0.54], "L": [0.18, 1.36, 0.24], "hip": [0.02, -0.08, 0.04], "nod": 0.02}],
    [0.25, {"turn": -0.45, "twist": -0.35, "lean": -0.06, "hip": [0.03, -0.1, -0.05], "R": [-0.44, 1.2, 0.26], "L": [0.26, 1.2, 0.2], "nod": 0.1, "tilt": -0.28, "rf": [-0.19, 0.12, -0.29]}],
    [0.42, {"turn": -0.55, "twist": -0.2, "lean": 0.06, "hip": [0.02, -0.11, -0.07], "R": [-0.34, 1.08, 0.2], "L": [0.2, 1.22, 0.26], "nod": 0.16, "tilt": -0.16, "rf": [-0.21, 0.1, -0.33]}],
    [0.7, {}]]
# After the feet have left the ground: heels down, a long skid, then sitting back. The host lets the body fall when the travel ends.
SKID = [
    [0.85, {"hip": [0, -0.2, -0.3], "lean": 0.62, "turn": -0.05, "twist": 0.0, "L": [0.3, 1.2, 0.42], "R": [-0.3, 1.16, 0.44], "le": [1, -0.3, 0], "re": [-1, -0.3, 0], "nod": 0.0, "lf": [0.17, 0.12, 0.16], "rf": [-0.18, 0.12, 0.06], "lt": -0.3, "rt": -0.3, "fist": 0.1}],
    [1.15, {"hip": [0, -0.26, -0.3], "lean": 0.5, "turn": 0.05, "twist": 0.1, "L": [0.5, 1.3, 0.2], "R": [-0.46, 1.4, 0.16], "le": [1, -0.3, 0], "re": [-1, -0.3, 0], "nod": 0.05, "lf": [0.18, 0.11, 0.14], "rf": [-0.19, 0.11, 0.04], "lt": -0.3, "rt": -0.25, "fist": 0.1}],
    [1.6, {"hip": [0, -0.42, -0.42], "lean": 0.2, "turn": 0.0, "twist": 0.0, "L": [0.46, 1.12, 0.1], "R": [-0.46, 1.16, 0.06], "le": [1, -0.3, 0], "re": [-1, -0.3, 0], "nod": 0.2, "lf": [0.18, 0.11, 0.16], "rf": [-0.19, 0.11, 0.08], "lt": -0.3, "rt": -0.3, "fist": 0.1}],
]
FIELDS = ("hip", "turn", "lean", "twist", "L", "R", "le", "re", "lf", "rf", "fist", "nod", "tilt", "lt", "rt")


def book():
    data = json.load(open(SOURCE, encoding="utf-8"))
    moves = {}
    for name, move in data["moves"].items():
        keys = []
        for t, pose in move[2:]:
            pose = {k: v for k, v in pose.items() if k in FIELDS}
            for hand, turns in ROLLS.get(name, {}).items():
                if turns.get(t): pose[hand] = turns[t]
            keys.append([t, pose])
        moves[name] = move[:2] + keys
    moves["blasted"] = [SKID[-1][0], False] + moves["blasted"][2:] + SKID
    moves["arm_wedged"] = WEDGED
    moves["wc_chain_5"] = moves["wc_chain_r"]
    beats, feel = dict(data["beats"]), dict(data["feel"])
    beats["wc_chain_5"] = beats["wc_chain_r"]
    last = data["sequences"]["wc_chain"]["last"]
    feel["wc_chain_5"] = [feel["wc_chain_r"][0], last["weight"], "R Hand", 0.09]
    contact = dict(data["contact"], arm_wedged=data["contact"]["wc_tan_chop"], wc_chain_5=data["contact"]["wc_chain_r"])
    hits = {}
    for name, more in HITS.items():
        hits[name] = {"next": round(beats[name][0] + beats[name][1], 3), "energy": more["energy"], "reach": more["reach"], "spacing": beats[name][2],
                      "feel": feel[name], **{k: v for k, v in more.items() if k not in ("energy", "reach")}}
    step = beats["wc_chain_l"][0] + beats["wc_chain_l"][1]
    return {
        "blend_s": {"wc_inch": 0.05, "wc_chain_l": 0.05, "wc_chain_r": 0.04, "wc_chain_5": 0.04, "wc_pak_chop": 0.05, "wc_tan_chop": 0.05, "wc_elbow_across": 0.05,
                    "chain_driven": 0.05, "arm_slapped": 0.05, "arm_wedged": 0.05, "stopped": 0.06, "blasted": 0.07},
        # Where the recoils of a receive for several blows begin. The next blow goes on from there and does not start it again.
        "steps": {"chain_driven": [round(step * i, 3) for i in range(5)]},
        "rules": RULES, "hits": hits, "contact": contact, "moves": moves}


def text(data):
    """As the other books are written: one key, one hit or one rule to a line."""
    line = lambda v: json.dumps(v, ensure_ascii=False)
    out = ["{", '  "blend_s": %s,' % line(data["blend_s"]), '  "steps": %s,' % line(data["steps"]), '  "rules": [']
    out += ["    " + line(r) + ("," if r is not data["rules"][-1] else "") for r in data["rules"]]
    out += ["  ],", '  "hits": {']
    out += ['    "%s": %s%s' % (k, line(v), "," if i < len(data["hits"]) - 1 else "") for i, (k, v) in enumerate(data["hits"].items())]
    out += ["  },", '  "contact": %s,' % line(data["contact"]), '  "moves": {']
    for i, (name, move) in enumerate(data["moves"].items()):
        out.append('    "%s": [%s, %s,' % (name, line(move[0]), line(move[1])))
        out += ["      " + line(k) + ("," if n < len(move) - 3 else "]" + ("," if i < len(data["moves"]) - 1 else "")) for n, k in enumerate(move[2:])]
    return "\n".join(out + ["  }", "}"]) + "\n"


def main():
    made = text(book())
    assert json.loads(made) == json.loads(json.dumps(book()))
    if "--check" in sys.argv:
        same = os.path.exists(OUT) and open(OUT, encoding="utf-8").read() == made
        print("OK: the book is what the poses say" if same else "STALE: run python3 research/wing_chun/runtime.py")
        sys.exit(not same)
    open(OUT, "w", encoding="utf-8").write(made)
    print("wrote %s: %d clips, %d hits, %d rules" % (os.path.relpath(OUT), len(book()["moves"]), len(HITS), len(RULES)))


if __name__ == "__main__":
    main()
