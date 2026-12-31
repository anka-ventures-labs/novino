"""Street lamps for lanes that have none: python3 tools/more_lamps.py PLAY/game

tools/furniture.py sets lamps along the streets of the estate, by the class of the street. Service roads such as the one at the foot of S1, and all lanes of the
old villages, got none and were black at night. This reads the built town (data/town, data/ground/set.json, data/finish/lies.bin) and writes game/data/lamps.json,
which place/furniture.gd adds to that set. Rows are x, y, z, turn, as there.
"""
import json
import math
import pathlib
import struct
import sys

from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent.parent
EVERY = 24.0        # metres from one to the next
LIT = 19.0          # no lamp is wanted where another stands so near
ROAD, KERB, WATER, HOUSE = 1, 4, 9, 10


def main(play):
    read = lambda name: json.loads((play / "data" / name).read_text())
    town = read("finish/finish.json")["maps"]["town"]
    picture = Image.open(play / "data/finish/lies.bin").convert("RGB").getchannel(0)
    wide, deep = picture.size
    what = picture.tobytes()

    def lies(x, z, room=0):
        """What lies within so many squares of a spot, or nothing at the edge of the map."""
        i, j = int((x - town[0]) / town[2] * wide), int((z - town[1]) / town[3] * deep)
        if not (room <= j < deep - room and room <= i < wide - room): return b""
        return b"".join(what[row * wide + i - room:row * wide + i + room + 1] for row in range(j - room, j + room + 1))

    stands = {}
    def keep(x, z, kind): stands.setdefault((int(x // 8), int(z // 8)), []).append((x, z, kind))
    for kind, rows in read("ground/set.json")["set"].items():
        if kind in ("manhole", "drain", "kerb_high"): continue
        for x, _, z, _ in rows: keep(x, z, "lamp" if kind.startswith("lamp") else kind)
    index = read("ground/plants.json")["kinds"]
    plants = list(struct.iter_unpack("<5f", (play / "data/ground/plants.bin").read_bytes()))
    for kind, (first, count) in index.items():
        if not any(low in kind for low in ("cover", "hedge", "bed", "bloom", "lawn")):
            for x, _, z, *_ in plants[first:first + count]: keep(x, z, "tree")

    def nearest(x, z, lamp):
        reach = 3 if lamp else 1
        a, b = int(x // 8), int(z // 8)
        return min((math.hypot(p[0] - x, p[1] - z) for i in range(a - reach, a + reach + 1) for j in range(b - reach, b + reach + 1) for p in stands.get((i, j), []) if not lamp or p[2] == "lamp"), default=99.0)

    lamps = [p for near in stands.values() for p in near if p[2] == "lamp"]
    out = {"lamp_low": [], "lamp_alley": []}
    for lane in read("town/network.json")["lanes"]:
        if lane["kind"] not in ("service", "residential") or "junction" in lane: continue
        line = [(lane["points"][i], lane["points"][i + 2]) for i in range(0, len(lane["points"]), 3)]
        steps = [math.dist(a, b) for a, b in zip(line, line[1:])]
        if sum(steps) < 14: continue
        s, k, before = EVERY * 0.3, 0, 0.0
        while s < sum(steps) - 2:
            while s > before + steps[k]:
                before += steps[k]
                k += 1
            way = ((line[k + 1][0] - line[k][0]) / steps[k], (line[k + 1][1] - line[k][1]) / steps[k])
            p = (line[k][0] + way[0] * (s - before), line[k][1] + way[1] * (s - before))
            s += EVERY / 4
            if nearest(*p, True) < LIT: continue
            right = (-way[1], way[0])
            for step in range(18):
                off = lane["width"] / 2 - 0.3 + step * 0.2
                x, z = p[0] + right[0] * off, p[1] + right[1] * off
                here, room = lies(x, z), lies(x, z, 1)
                if not here or here[0] in (ROAD, KERB, WATER) or ROAD in room or HOUSE in room or nearest(x, z, False) < 1.2: continue
                # A lane far from every street lamp of the estate belongs to an old village: poles of concrete there.
                out["lamp_alley" if all(math.hypot(q[0] - x, q[1] - z) > 90 for q in lamps) else "lamp_low"].append([round(x, 2), 0.1, round(z, 2), round(math.atan2(-right[0], -right[1]), 3)])
                keep(x, z, "lamp")
                break
    print({kind: len(rows) for kind, rows in out.items()}, "metres of one square", round(town[2] / wide, 2))
    rows = ",\n ".join(f'"{kind}": {json.dumps(rows, separators=(",", ":"))}' for kind, rows in out.items())
    (HERE / "game/data/lamps.json").write_text('{"about": "Written by tools/more_lamps.py: lamps for lanes that tools/furniture.py leaves dark. x, y, z, turn.",\n ' + rows + "}\n")


main(pathlib.Path(sys.argv[1]))
