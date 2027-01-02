#!/usr/bin/env python3
"""The vehicles of the other makers, altered for Novino (OR-23, docs/ALTERED_OTHER_VEHICLES.md): five cars and two motorbikes. Needs Python 3.9 and numpy.

    python3 tools/altered/other_makes.py ENGINE OUT            makes OUT/cars/<new> and OUT/bikes/<new> and compares them with other_makes.lock.json
    python3 tools/altered/other_makes.py ENGINE OUT --lock     writes the lock anew, for whoever has changed a design
    python3 tools/altered/other_makes.py ENGINE OUT --only rollota_velo,honkda_surf
    python3 tools/altered/other_makes.py --check               without an engine: whether table, lock, pin and emblems agree
    python3 tools/altered/other_makes.py --emblems             writes the pictures in emblem/other/ anew

ENGINE is a checkout of Atum World at the pin, or any folder with its assets/cars and assets/bikes. It is only read. The same input gives the same bytes.
OUT/other_links.txt has a line "cars/rollota_velo rollota_velo-<hash>" for each vehicle, as links.txt of build.py has.

build.py can call `make(source, out, old, new, rows)` here as it calls it in cars.py and bikes.py.

How a vehicle is made: its recipe below runs over every file (body, cabin and the light copies), so they agree. A recipe takes the old badges, lettering and lamp graphics
out, moves the surface by smooth functions of the place, and lays new pieces on it. All corners at one place move alike, so nothing can crack. No finish and no part is added
or lost, so a vehicle costs as many draws as before. Wheels, axles, doors, glass, seats, grips, stands and plates stay where they are.
"""
import hashlib
import json
import math
import os
import shutil
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
import carry
from build import digest, sha
import emblem
from draw_letters import triangles as ears
from mesh import Part, Skin, add, bend, boxes, match, pieces, read, tidy, triangles, unit, write

TABLE = ROOT / "game/data/novino/other_vehicles.json"
LOCK = HERE / "other_makes.lock.json"
DRAWN = HERE / "emblem/other"
KINDS = ("cars", "bikes")
MORE = 1.03            # how many triangles a file may have, in parts of what it had
LEVELS = ("body", "mid", "far", "cabin", "plain")
CALLED = {"rollota_velo": "Rollota Velo", "hypeday_i10": "HypeDay Little i10", "cya_sunrise": "Cya Sunrise", "zoomda_z5": "Zoomda Z5", "sparkla_why": "Sparkla Model Why",
          "honkda_surf": "Honkda Surf Alpha", "honkda_blur": "Honkda Blur"}


# ---- flat drawings: lists of groups, each an outline and its holes. x to the right of whoever looks at it from outside, y up

def area(ring):
    x, y = np.asarray(ring, float).T
    return float((x * np.roll(y, -1) - np.roll(x, -1) * y).sum() / 2)


def around(c, r, a=0.0, b=360.0, many=24):
    """Points on a circle from angle a to b in degrees, 0 to the right and 90 up. `r` may be two numbers."""
    rx, ry = (r, r) if np.isscalar(r) else r
    whole = abs(b - a) >= 359.9
    t = np.radians(np.linspace(a, b, many, endpoint=not whole))
    return np.c_[c[0] + rx * np.cos(t), c[1] + ry * np.sin(t)]


def disc(c, r, many=20): return [[around(c, r, many=many)]]


def ring(c, r, wide, many=24): return [[around(c, np.add(r, wide / 2), many=many), around(c, np.subtract(r, wide / 2), many=many)[::-1]]]


def stroke(line, wide, ends="flat", tip=None, many=4):
    """A line of even width. `ends`: flat, round, or level, which is cut along x. `tip`: how wide it is at its end instead."""
    line = np.asarray(line, float)
    keep = np.r_[True, np.sqrt((np.diff(line, axis=0) ** 2).sum(1)) > 1e-9]
    line = line[keep]
    d = unit(np.diff(line, axis=0))
    left = np.stack([-d[:, 1], d[:, 0]], 1)
    n = len(line)
    run = np.r_[0, np.cumsum(np.sqrt((np.diff(line, axis=0) ** 2).sum(1)))]
    half = np.interp(run / run[-1], [0, 1], [wide / 2, (wide if tip is None else tip) / 2])
    a, b = [], []
    for i in range(n):
        if i == 0: m = left[0]
        elif i == n - 1: m = left[-1]
        else:
            m = left[i - 1] + left[i]
            m = m / max(m @ left[i], 0.35)
        a.append(line[i] + m * half[i])
        b.append(line[i] - m * half[i])
    if ends == "level":
        for k, i in ((0, 0), (-1, -1)):
            for side in (a, b): side[k] = side[k] - d[i] * (side[k] - line[k])[1] / (d[i][1] if abs(d[i][1]) > 0.2 else math.copysign(0.2, d[i][1]))
    head, tail = [], []
    if ends == "round":
        base = math.degrees(math.atan2(d[-1][1], d[-1][0]))
        head = list(around(line[-1], half[-1], base - 90, base + 90, many + 2)[1:-1])
        base = math.degrees(math.atan2(d[0][1], d[0][0]))
        tail = list(around(line[0], half[0], base + 90, base + 270, many + 2)[1:-1])
    return [[np.array(b + head + a[::-1] + tail)]]


def arc(c, r, a, b, wide, many=10, ends="flat", tip=None): return stroke(around(c, r, a, b, many), wide, ends, tip)


def box(x0, y0, x1, y1, slant=0.0):
    """Four corners. `slant`: how far the top edge is shifted to the right."""
    return [[np.array([(x0, y0), (x1, y0), (x1 + slant, y1), (x0 + slant, y1)], float)]]


def shape(*points): return [[np.array(points, float)]]


def moved(drawing, by=(0, 0), size=1.0, turn=0.0, flip=False):
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    size = np.array(size if not np.isscalar(size) else (size, size), float) * ([-1, 1] if flip else [1, 1])
    return [[(np.asarray(r, float) * size) @ np.array([[c, s], [-s, c]]) + by for r in group] for group in drawing]


def span(drawing):
    p = np.concatenate([r for g in drawing for r in g])
    return p.min(0), p.max(0)


def fit(drawing, high=None, wide=None):
    """Centred on 0, so high or so wide."""
    lo, hi = span(drawing)
    k = high / (hi - lo)[1] if high else wide / (hi - lo)[0]
    return moved(moved(drawing, -(lo + hi) / 2), size=k)


def _offset(r, by):
    d = unit(np.roll(r, -1, 0) - r)
    inward = np.stack([-d[:, 1], d[:, 0]], 1)
    both = np.roll(inward, 1, 0) + inward
    return r + both * (by / np.maximum((both * inward).sum(1, keepdims=True), 0.5))


def solid(drawing, thick, bevel=0.0, flat=False):
    """A plate with corners (x, y, height), ways and faces: its top at `thick`, its sides down to 0 with a slanted edge between. `flat` has the top only."""
    v, n, f, base = [], [], [], 0

    def put(a, b, c):
        nonlocal base
        v.append(np.asarray(a, float)); n.append(np.asarray(b, float)); f.append(np.asarray(c, np.int64).reshape(-1, 3) + base)
        base += len(a)

    for group in drawing:
        rings = [np.asarray(r, float) for r in group]
        big = max(range(len(rings)), key=lambda i: abs(area(rings[i])))
        rings = [r if (area(r) > 0) == (i == big) else r[::-1] for i, r in enumerate(rings)]
        top = [_offset(r, bevel) for r in rings] if bevel and not flat else rings
        points, tris = ears([[tuple(p) for p in r] for r in top])
        p = np.array(points)
        put(np.c_[p, np.full(len(p), thick)], np.tile([0.0, 0, 1], (len(p), 1)), tris)
        if flat: continue
        for r, t in zip(rings, top):
            d = unit(np.roll(r, -1, 0) - r)
            side = np.c_[d[:, 1], -d[:, 0], np.zeros(len(r))]
            # Curved outlines are smooth, corners stay sharp.
            turn = (d * np.roll(d, 1, 0)).sum(1) > 0.72
            mean = unit(side + np.roll(side, 1, 0))
            at_a = np.where(turn[:, None], mean, side)
            at_b = np.where(np.roll(turn, -1)[:, None], np.roll(mean, -1, 0), side)
            m = len(r)
            r2, t2 = np.roll(r, -1, 0), np.roll(t, -1, 0)
            faces = (np.array([[0, 1, 2], [0, 2, 3]])[None] + np.arange(m)[:, None, None] * 4).reshape(-1, 3)
            low = thick - bevel
            rows = [(r, r2, 0.0, r, r2, low, 0.0)]
            if bevel: rows.append((r, r2, low, t, t2, thick, 1.0))
            for a, b, za, c, e, zb, up in rows:
                quad = np.stack([np.c_[a, np.full(m, za)], np.c_[b, np.full(m, za)], np.c_[e, np.full(m, zb)], np.c_[c, np.full(m, zb)]], 1).reshape(-1, 3)
                way = np.stack([at_a, at_b, at_b, at_a], 1) + [0, 0, up]
                put(quad, unit(way.reshape(-1, 3)), faces)
    return np.concatenate(v), np.concatenate(n), np.concatenate(f)


def fine(body, most):
    """Cuts faces until no edge is longer than `most`, so that they can follow a round panel."""
    v, n, f = (np.asarray(a).copy() for a in body)
    for _ in range(6):
        e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
        long_ = np.sqrt(((v[e[:, 0]] - v[e[:, 1]]) ** 2).sum(1)) > most
        if not long_.any(): break
        ends = np.unique(np.sort(e[long_], 1), axis=0)
        mid = {(a, b): len(v) + i for i, (a, b) in enumerate(map(tuple, ends.tolist()))}
        v = np.concatenate([v, (v[ends[:, 0]] + v[ends[:, 1]]) / 2])
        n = np.concatenate([n, unit(n[ends[:, 0]] + n[ends[:, 1]])])
        out = []
        for a, b, c in f.tolist():
            m = [mid.get((min(p, q), max(p, q))) for p, q in ((a, b), (b, c), (c, a))]
            k = [x is not None for x in m]
            if sum(k) == 0: out.append((a, b, c))
            elif sum(k) == 3: out += [(a, m[0], m[2]), (m[0], b, m[1]), (m[2], m[1], c), (m[0], m[1], m[2])]
            else:
                while not (k[0] and not k[2]): a, b, c, m, k = b, c, a, m[1:] + m[:1], k[1:] + k[:1]
                if k[1]: out += [(m[0], b, m[1]), (a, m[0], m[1]), (a, m[1], c)]
                else: out += [(a, m[0], c), (m[0], b, c)]
        f = np.array(out)
    return v, n, f


# ---- letters, from the outlines of emblem/letters.json (Michroma, SIL Open Font License 1.1)

def letter(c, table):
    if c != "i": return table[c]["outlines"], table[c]["advance"]
    # The file has no small i. It is the stem of the capital cut at the height of the small e, and the full stop over it.
    wide = max(x for x, _ in table["I"]["outlines"][0]) - min(x for x, _ in table["I"]["outlines"][0])
    left = min(x for x, _ in table["I"]["outlines"][0])
    high = max(y for _, y in table["e"]["points"])
    return [[(left, 0), (left + wide, 0), (left + wide, high), (left, high)], [(left, 0.655), (left + wide, 0.655), (left + wide, 0.75), (left, 0.75)]], table["I"]["advance"]


def word(text, high=1.0, spacing=0.06, lean=0.0):
    """Capitals `high` tall, centred on x, standing on 0. `lean`: how far the top is shifted to the right for each unit of height."""
    table = emblem.letters()
    k = high / max(y for _, y in table["E"]["points"])
    out, x = [], 0.0
    for c in text:
        rings, step = letter(c, table)
        rings = [np.array(r, float) * k + [x, 0] for r in rings]
        big = [r for r in rings if (area(r) > 0) == (area(max(rings, key=lambda q: abs(area(q)))) > 0)]
        for r in big:
            lo, hi = r.min(0), r.max(0)
            out.append([r] + [h for h in rings if not any(h is b for b in big) and (h.min(0) > lo).all() and (h.max(0) < hi).all()])
        x += (step + spacing) * k
    lo, hi = span(out)
    out = moved(out, (-(lo[0] + hi[0]) / 2, 0))
    return [[np.c_[r[:, 0] + r[:, 1] * lean, r[:, 1]] for r in g] for g in out] if lean else out


# ---- the six marks, drawn for Novino from nothing. Each is one high. `k` is how finely round lines are cut: 1 near by, less in the light copies

def rollota(k=1.0):
    """A carpet that is being rolled out: it rolls and rolls."""
    m = max(13, int(36 * k))
    t = np.linspace(0, 1, m)
    a = np.radians(-90 - (820 if k > 0.3 else 560) * (1 - t))      # from the heart of the roll outwards, ending below it
    r = (0.07 if k > 0.3 else 0.17) + (0.37 if k > 0.3 else 0.27) * t
    line = np.c_[r * np.cos(a), r * np.sin(a)]
    return stroke(np.r_[line, [(0.34, -0.44), (0.80, -0.44)]], 0.088, "flat")


def hypeday(k=1.0):
    """A leaf of a calendar on which every day is an exclamation mark."""
    c, m = 0.10, max(2, int(5 * k))
    lo, hi = np.array([-0.45, -0.5]), np.array([0.45, 0.36])
    frame = lambda g, r: np.concatenate([around((hi[0] - g - r, hi[1] - g - r), r, 0, 90, m), around((lo[0] + g + r, hi[1] - g - r), r, 90, 180, m),
                                         around((lo[0] + g + r, lo[1] + g + r), r, 180, 270, m), around((hi[0] - g - r, lo[1] + g + r), r, 270, 360, m)])
    out = [[frame(0, c), frame(0.085, c * 0.45)[::-1]]]
    for x in (-0.22, 0.22): out += box(x - 0.045, 0.30 + 0.085, x + 0.045, 0.5)
    return out + shape((-0.045, -0.13), (0.055, -0.13), (0.13, 0.22), (-0.06, 0.22)) + box(-0.075, -0.33, 0.04, -0.22, 0.02)


def cya(k=1.0):
    """A hand that waves goodbye."""
    m = max(1, int(4 * k))
    out = []
    for x, y, a, long in ((-0.215, 0.02, 112, 0.34), (-0.085, 0.075, 98, 0.42), (0.055, 0.075, 84, 0.40), (0.185, 0.02, 69, 0.31)):
        d = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))])
        out += stroke([np.array([x, y]), np.array([x, y]) + d * long], 0.105, "round", many=m)
    out += stroke([(0.20, -0.30), (0.33, -0.16), (0.43, 0.02)], 0.105, "round", many=m)
    palm = np.concatenate([around((0.0, -0.245), (0.235, 0.25), 180, 360, max(5, int(12 * k))), [(0.235, -0.07), (0.0, -0.005), (-0.27, -0.05)]])
    return moved(out + [[palm]], turn=-9) + arc((0, -0.1), 0.60, 158, 186, 0.06, max(3, int(6 * k))) + arc((0, -0.1), 0.72, 158, 186, 0.06, max(3, int(6 * k)))


def zoomda(k=1.0):
    """A magnifying glass, and the Z of whoever fell asleep behind the wheel in it."""
    m = max(8, int(30 * k))
    z = shape((-0.19, 0.21), (-0.19, 0.115), (0.055, 0.115), (-0.20, -0.135), (-0.20, -0.21), (0.20, -0.21), (0.20, -0.115), (-0.045, -0.115), (0.20, 0.13), (0.20, 0.21))
    return ring((0, 0.12), 0.335, 0.09, m) + moved(z, (0, 0.12), 0.94) + stroke([(0.262, -0.142), (0.56, -0.44)], 0.15, "flat")


def sparkla(k=1.0):
    """A twinkle and its little sister."""
    m = max(1, int(6 * k))

    def star(c, r, hold=0.13):
        out = []
        for i in range(4):
            a, b = math.radians(90 * i + 90), math.radians(90 * i + 180)
            p, q = np.array([math.cos(a), math.sin(a)]), np.array([math.cos(b), math.sin(b)])
            mid = (p + q) * hold
            t = np.linspace(0, 1, 2 * m + 1)[:-1, None]
            out.append(((1 - t) ** 2 * p + 2 * t * (1 - t) * mid + t ** 2 * q) * r + c)
        return [[np.concatenate(out)]]
    return star((-0.10, -0.06), 0.44) + star((0.33, 0.33), 0.17)


def honkda(k=1.0):
    """The horn of a street seller's bicycle: a rubber ball, a brass bell, and what comes out of it."""
    m = max(6, int(18 * k))
    ball = around((-0.53, -0.06), (0.22, 0.24), 14, 346, m)
    x = np.linspace(0, 1, max(4, int(9 * k)))
    flare = 0.055 + 0.30 * x ** 2.6
    bell = [(-0.33, -0.115), *zip(-0.10 + 0.43 * x, -0.06 - flare), *zip((-0.10 + 0.43 * x)[::-1], (flare - 0.06)[::-1]), (-0.33, -0.005)]
    out = [[ball]] + shape(*bell)
    for r in (0.24, 0.42): out += arc((0.30, -0.06), r, -46, 46, 0.075, max(3, int(9 * k)))
    lo, hi = span(out)
    return moved(moved(out, -(lo + hi) / 2), size=1 / (hi - lo)[1])


MARKS = {"rollota": rollota, "hypeday": hypeday, "cya": cya, "zoomda": zoomda, "sparkla": sparkla, "honkda": honkda}
NAMED = {"rollota": "ROLLOTA", "hypeday": "HYPEDAY", "cya": "CYA", "zoomda": "ZOOMDA", "sparkla": "SPARKLA", "honkda": "HONKDA"}


def emblems():
    """The pictures: each mark in silver, and the same with the name beside it. {file name: text}"""
    out = {}
    for name, draw in MARKS.items():
        mark = fit(draw(1.0), high=100)
        wide = (span(mark)[1] - span(mark)[0])[0] + 20
        path = lambda d, x, y: "".join(emblem.path(g, 1.0, x, y) for g in d)
        says = word(NAMED[name], 46)
        long = (span(says)[1] - span(says)[0])[0]
        head = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %.0f 120"><title>' + {"hypeday": "HypeDay"}.get(name, NAMED[name].capitalize()) + "</title>"
        out[f"{name}.svg"] = head % wide + f'<defs>{emblem.SILVER}</defs><path fill="url(#s)" d="{path(mark, wide / 2, 60)}"/></svg>\n'
        out[f"{name}_name.svg"] = head % (wide + long + 20) + f'<path fill="#111214" d="{path(mark, wide / 2, 60)}{path(says, wide + 6 + long / 2, 83)}"/></svg>\n'
    return out


# ---- smooth ways to move a surface

def rise(t, a, b):
    """0 up to a, 1 from b on, smooth between. With a > b it falls instead."""
    s = np.clip((t - a) / (b - a), 0.0, 1.0)
    return s * s * s * (s * (s * 6 - 15) + 10)


def hill(t, a, b, c, d): return rise(t, a, b) * rise(t, d, c)


def shift(x=None, y=None, z=None):
    """Three functions of (|x|, y, z). What is said of x pushes outwards on both sides."""
    def go(p):
        across, side = np.abs(p[:, 0]), np.sign(p[:, 0])
        out = np.zeros_like(p)
        for k, f in enumerate((x, y, z)):
            if f is not None: out[:, k] = f(across, p[:, 1], p[:, 2]) * (side if k == 0 else 1)
        return out
    return go


def split(part, choose):
    """Cuts edges in two: `choose(a, b)` gets their ends and says which. An edge that two parts or two faces share is always cut at the same place, so no crack can open."""
    f, v = part.f, part.v
    e, back = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0, return_inverse=True)
    a, b = v[e[:, 0]], v[e[:, 1]]
    d = a - b
    first = np.where(d[:, 0] != 0, d[:, 0], np.where(d[:, 1] != 0, d[:, 1], d[:, 2])) > 0        # the same order of the ends, whoever asks
    a, b = np.where(first[:, None], b, a), np.where(first[:, None], a, b)
    cut = choose(a, b)
    if not cut.any(): return 0
    new = np.full(len(e), -1)
    new[cut] = len(v) + np.arange(cut.sum())
    for key, x in part.at.items():
        more = (x[e[cut, 0]].astype(float) + x[e[cut, 1]]) / 2
        if key == "POSITION": more = (a[cut] + b[cut]) / 2
        if key == "NORMAL": more = unit(more)
        part.at[key] = np.concatenate([x, np.round(more).astype(x.dtype) if key == "COLOR_0" else more])
    m = new[back.reshape(3, -1).T]
    has = m >= 0
    many = has.sum(1)
    out = [f[many == 0]]
    c, n = f[many == 3], m[many == 3]
    out += [np.c_[c[:, 0], n[:, 0], n[:, 2]], np.c_[n[:, 0], c[:, 1], n[:, 1]], np.c_[n[:, 2], n[:, 1], c[:, 2]], n]
    for r in range(3):
        t = [r, (r + 1) % 3, (r + 2) % 3]
        k = (many == 1) & has[:, r]
        c, n = f[k][:, t], m[k][:, t]
        out += [np.c_[c[:, 0], n[:, 0], c[:, 2]], np.c_[n[:, 0], c[:, 1], c[:, 2]]]
        k = (many == 2) & has[:, t[0]] & has[:, t[1]]
        c, n = f[k][:, t], m[k][:, t]
        out += [np.c_[n[:, 0], c[:, 1], n[:, 1]], np.c_[c[:, 0], n[:, 0], n[:, 1]], np.c_[c[:, 0], n[:, 1], c[:, 2]]]
    part.f = np.concatenate(out)
    return int(cut.sum())


def refine(part, move, off, least, rounds):
    """Cuts edges until the bent ones lie within `off` metres of the bent surface, but none that is shorter than `least`."""
    for _ in range(rounds):
        def choose(a, b):
            out = np.zeros(len(a), bool)
            i = np.flatnonzero(((a - b) ** 2).sum(1) > least ** 2)
            da, db, bad = move(a[i]), move(b[i]), np.zeros(len(i))
            for t in (0.25, 0.5, 0.75): bad = np.maximum(bad, ((move(a[i] + (b[i] - a[i]) * t) - da - (db - da) * t) ** 2).sum(1))
            out[i] = bad > off ** 2
            return out
        if not split(part, choose): break


# ---- one file of a vehicle

SKIN = "paint|black|gloss|trim|smoke|smoked|tint|face|grille|silver|within|satin|chrome|mat|roof|reflector|taillens|cover|decal|stripe|ink|mark|groove|beam|tail|brake|drl|reverse|red|amber"
SIDES = {"nose": (2, -1, np.array([-1.0, 0, 0])), "tail": (2, 1, np.array([1.0, 0, 0])), "left": (0, -1, np.array([0.0, 0, 1])), "right": (0, 1, np.array([0.0, 0, -1]))}


class Work:
    """One file of a vehicle while it is being changed. `near` is the body for close by, `light` a copy for the distance, `level` the name of the file."""
    def __init__(self, car, level, sheet):
        self.car, self.level, self.sheet = car, level, sheet
        self.b = "far" if any(k.startswith("far_") for k in car) else "body"
        self.light = level in ("mid", "far", "plain")
        self.near = level == "body"
        self.was, self.names_were = triangles(car), sorted(k for k in car if len(car[k].f))
        self.laid = []
        self.k = {"body": 1.0, "mid": 0.45}.get(level, 0.2)          # how finely round things are cut

    def names(self, pattern):
        """"chrome" is a finish of the body. "bar_lens" names a part too; light copies of a scooter have grown together but for the wheels."""
        out = []
        for p in pattern.split("|"):
            if "_" not in p: out.append(f"{self.b}_{p}")
            elif self.light and self.b == "far" and not p.startswith(("wheel", "door")): out.append("far_" + p.split("_", 1)[1])
            else: out.append(p)
        return "|".join(dict.fromkeys(out))

    def _faces(self, part, lo, hi, when):
        """Which faces lie in a box: whole pieces near by. In a light copy the pieces have grown together, so there it goes by the middle of each face."""
        lo, hi = np.minimum(lo, hi), np.maximum(lo, hi)
        if self.light:
            p = part.v[part.f].mean(1)
            return ((p >= lo - 0.004) & (p <= hi + 0.004)).all(1)
        label = pieces(part)
        low, high, many = boxes(part, label)
        out = ((low >= lo) & (high <= hi)).all(1)
        if when is not None: out &= np.array([bool(when(low[i], high[i], many[i])) for i in range(len(many))], bool)
        return out[label]

    def take(self, pattern, lo, hi, both=False, to=None, when=None, heal=False, light=None):
        """Takes pieces out of the box from `lo` to `hi`, or gives them another finish with `to`. `heal` takes away the shade that they left on the panel.
        `light`: that finish in the light copies only. What lay hidden behind a piece is missing there, so taking the piece out would leave a hole."""
        if self.light and light: to = light
        gone = 0
        for s in (1, -1) if both else (1,):
            a, b = np.array(lo, float) * [s, 1, 1], np.array(hi, float) * [s, 1, 1]
            for name in match(self.car, self.names(pattern)):
                part = self.car[name]
                if not len(part.f): continue
                out = self._faces(part, a, b, when)
                if not out.any(): continue
                gone += int(out.sum())
                old = part.v[part.f[out]].reshape(-1, 3)
                if to: self._give(name, self.names(to), out)
                else: part.f = part.f[~out]
                if heal: self._heal(old)
        return gone

    def clear(self, name):
        """Takes everything out of a part that gets new pieces. Light copies have none of the lettering."""
        if name in self.car: self.car[name].f = self.car[name].f[:0]

    def clear_but(self, name, finish):
        """Leaves only what this recipe has laid in a part."""
        mine = sum(n for n, f, *_ in self.laid if f == finish)
        self.car[name].f = self.car[name].f[len(self.car[name].f) - mine:]

    def _give(self, name, to, faces):
        a = self.car[name]
        if to not in self.car and self.light: to = f"{self.b}_black"
        if to not in self.car: raise ValueError(f"{to} is no finish of this file")
        b = self.car[to]
        part = tidy(Part(dict(a.at), a.f[faces]))
        base = len(b.v)
        at = {}
        for key, x in b.at.items():
            more = part.at.get(key)
            if more is None: more = np.full((len(part.v), x.shape[1]), 255 if key == "COLOR_0" else 0, x.dtype)
            at[key] = np.concatenate([x, more.astype(x.dtype)])
        b.at, b.f = at, np.concatenate([b.f, part.f + base])
        a.f = a.f[~faces]

    def _heal(self, old):
        lo, hi = old.min(0), old.max(0)
        inside = lambda v, by: ((v >= lo - by) & (v <= hi + by)).all(1)
        for name in match(self.car, self.names("paint|bar_paint|fork_paint|mat|gloss")):
            part = self.car[name]
            if "COLOR_0" not in part.at: continue
            near = np.flatnonzero(inside(part.v, 0.014))
            far = np.flatnonzero(inside(part.v, 0.06) & ~inside(part.v, 0.014))
            if not len(near) or len(far) < 3: continue
            c = part.at["COLOR_0"].copy()
            d = np.sqrt(((part.v[near][:, None] - part.v[far][None]) ** 2).sum(2))
            w = 1 / (d + 0.004) ** 2
            new = np.maximum((w * c[far, 0].astype(float)).sum(1) / w.sum(1), c[near, 0])
            for i in range(3): c[near, i] = np.maximum(c[near, i], np.round(new)).astype(np.uint8)
            part.at["COLOR_0"] = c

    def bend(self, pattern="*", fine=True, **how):
        move = shift(**how)
        for name in match(self.car, pattern if pattern == "*" else self.names(pattern)):
            if self.near and fine and name.split("_", 1)[1] not in ("rubber", "within"): refine(self.car[name], move, 0.0005, 0.010, 5)
            bend(self.car, move, name)

    def lay(self, finish, drawing, side, at, thick=0.003, bevel=0.0, lift=0.0, on=SKIN, stiff=False, most=0.05, open_=240, sink=0.0, part=None, far=True, mid=True, here=False, lifts=None, form=None):
        """Lays a drawing on the outside, seen along the axis of `side`: each corner goes where the skin is, `lift` above it. `at` is (across, up) on nose and tail and (along, up) on
        a flank, in the car's own numbers. `stiff` bends it no more than a badge would: along a parabola through the skin. `sink` lets its foot reach below the skin.
        Light copies get its face alone."""
        if self.level == "cabin" and not here or self.level in ("far", "plain") and not far or self.level == "mid" and not mid: return
        if not drawing: return
        v, n, f = solid(drawing, thick + sink, 0 if self.light else bevel, flat=self.light)
        v[:, 2] -= sink
        if self.light: lift = max(lift, 0) + (lifts if lifts is not None else 0.004 if self.level == "mid" else 0.006)
        if most and not (self.light and stiff): v, n, f = fine((v, n, f), most if self.near else most * 4)
        axis, sign, right = SIDES[side]
        up = np.array([0.0, 1, 0])
        middle = np.zeros(3)
        if axis == 2: middle[:2] = at
        else: middle[2], middle[1] = at
        p = v[:, :1] * right + v[:, 1:2] * up + middle
        flat = [i for i in range(3) if i != axis]
        lo, hi = p.min(0) - 0.012, p.max(0) + 0.012
        lo[axis], hi[axis] = (-9, 9) if here else (-9, 0) if sign < 0 else (0, 9)
        depth, ways = Skin(self.car, side, [lo, hi], self.names(on)).at(p[:, flat])
        bad = np.isnan(depth)
        if form is not None:
            # The even surface through everything in the box `form` (across and up), for bars that cross gaps.
            a, b = np.meshgrid(np.linspace(form[0], form[2], 15), np.linspace(form[1], form[3], 15))
            s_ = np.c_[a.ravel(), b.ravel()] if flat[0] == 0 else np.c_[b.ravel(), a.ravel()]
            lo[flat], hi[flat] = s_.min(0), s_.max(0)
            sd, _ = Skin(self.car, side, [lo, hi], self.names(on)).at(s_)
            good = ~np.isnan(sd)
            terms = lambda t: np.c_[np.ones(len(t)), t, t ** 2, t[:, :1] * t[:, 1:], t[:, :1] ** 4]
            for _ in range(3):
                c_ = np.linalg.lstsq(terms(s_[good]), sd[good], rcond=1e-9)[0]
                good &= (np.nan_to_num(sd, nan=-9 * sign) - terms(s_) @ c_) * sign > -0.004       # only what lies in front, not what shows through the gaps
            depth, bad = terms(p[:, flat]) @ c_, np.zeros(len(p), bool)
        if bad.all(): raise ValueError(f"{self.level}: nothing of {on} lies under a {finish} at {at} on the {side}")
        q = p[:, flat] - middle[flat]
        m = np.c_[np.ones(len(q)), q, q ** 2, q[:, :1] * q[:, 1:]]
        curve = np.linalg.lstsq(m[~bad], depth[~bad], rcond=1e-7)[0]
        smooth = m @ curve
        if stiff:
            depth = smooth + sign * max(0.0, float(np.max((depth[~bad] - smooth[~bad]) * sign)))
            slopes = np.c_[curve[1] + 2 * curve[3] * q[:, 0] + curve[5] * q[:, 1], curve[2] + 2 * curve[4] * q[:, 1] + curve[5] * q[:, 0]]
            ways = np.zeros((len(q), 3))
            ways[:, axis] = sign
            for i, a in enumerate(flat): ways[:, a] = -slopes[:, i] * sign
            ways = unit(ways)
        else: depth = np.where(bad, smooth, depth)
        p[:, axis] = depth
        p = p + ways * (v[:, 2:] + lift)
        t1 = unit(right - ways * (ways @ right)[:, None])
        t2 = np.cross(ways, t1)
        t2 *= np.where(t2 @ up < 0, -1.0, 1.0)[:, None]
        where = self.b if part is None or (self.light and self.b == "far" and not part.startswith("wheel")) else part
        if f"{where}_{finish}" not in self.car and self.light: return           # a finish that the light copy has not kept
        if f"{where}_{finish}" not in self.car: raise ValueError(f"{self.level}: no {where}_{finish} before, so no new one")
        self.laid.append((len(f), finish, side, tuple(at)))
        add(self.car, where, finish, p, n[:, :1] * t1 + n[:, 1:2] * t2 + n[:, 2:] * ways, f, open_)

    def pair(self, finish, drawing, side, at, **how):
        """The same on both halves, mirrored. The drawing is in the car's own directions for the right half: x outwards, y up."""
        for s in (1, -1):
            seen = s * (-1 if side == "nose" else 1)
            self.lay(finish, moved(drawing, flip=seen < 0), side, (at[0] * s, at[1]), **how)

    def ring(self, c, r, wide, many=26):
        """A ring. From where the far copy stands it is a dot."""
        return disc(c, r, 6) if self.level in ("far", "plain") else ring(c, r, wide, max(8, int(many * self.k)))

    def flanks(self, finish, drawing, **how):
        """The same on both flanks. The drawing is in the car's own numbers: z along (backwards is to the right), y up."""
        for side in ("left", "right"): self.lay(finish, moved(drawing, flip=side == "right"), side, (0, 0), **how)

    def written(self, text, at, high, slope=0.0, finish="mark", lean=0.0, **how):
        """Letters on both flanks, each in the way one reads. `slope` in degrees: how much the line climbs towards the back."""
        if not self.near: return
        for side, k in (("left", 1), ("right", -1)):
            self.lay(finish, moved(word(text, high, lean=lean * -k), turn=slope * k), side, at, thick=0.0012, **how)

    def horn(self, finish, heart, c, heart_r, arcs, wide, side, on, **how):
        """The sound of a horn as a lamp: a round light and the arcs of sound to each side of it."""
        many = 1.0 if self.near else 0.35
        if self.level == "far": arcs, wide, many = arcs[-2:-1], wide * 2, 0.2
        how = dict(stiff=True, most=0, on=on if self.near else SKIN, **how)
        self.lay(heart, disc(c, heart_r, max(5, int(16 * many))), side, (0, 0), **how)
        for r, half in arcs: self.pair(finish, arc(c, r, -half, half, wide, max(2, int(10 * many))), side, (0, 0), **how)

    def badge(self, name, side, at, high, finish="chrome", thick=0.006, bevel=0.0016, **how):
        drawing = disc((0, 0), 0.5, 6) if self.level in ("far", "plain") else MARKS[name](self.k)
        self.lay(finish, fit(drawing, high=high if self.level in ("body", "mid") else high * 0.8), side, at, thick=thick, bevel=min(bevel, high * 0.018), stiff=True, most=0, **how)

    def says(self, text, side, at, high, finish="chrome", thick=0.0025, spacing=None, **how):
        """Raised letters. From where the light copies stand nobody can read them."""
        if self.near: self.lay(finish, word(text, high, **({} if spacing is None else {"spacing": spacing})), side, at, thick=thick, stiff=True, most=0, **how)

    def wheels(self, turn, keep=("rubber",)):
        """`turn(r, angle)` turns what lies inside the tyre round the hub, in radians: r is 0 in the middle and 1 at the edge, `angle` grows the way the wheel rolls forward."""
        for name, part in self.sheet["parts"].items():
            if part["role"] != "wheel": continue
            at, radius = np.array(part["pivot"]), part["radius"]

            def go(p):
                y, z = p[:, 1] - at[1], p[:, 2] - at[2]
                r, angle = np.sqrt(y * y + z * z), np.arctan2(-z, y)
                by = turn(r / radius, angle)
                return np.c_[np.zeros(len(p)), r * np.cos(angle + by) - y, -r * np.sin(angle + by) - z]
            bend(self.car, go, "|".join(k for k in self.car if k.startswith(name + "_") and k.split("_", 1)[1] not in keep) or "-")

    def caps(self, name, high, finish, old=None, reach=0.03):
        """A small mark on the middle of each wheel in the place of the old one."""
        for wheel, part in self.sheet["parts"].items():
            if part["role"] != "wheel": continue
            x, y, z = part["pivot"]
            if old:
                for key in match(self.car, "|".join(f"{wheel}_{o}" for o in old.split("|"))):
                    p = self.car[key].v[self.car[key].f].mean(1)
                    keep = (p[:, 1] - y) ** 2 + (p[:, 2] - z) ** 2 > reach ** 2
                    # In a light copy the cap is a handful of faces without any form of a badge. They stay if there is nothing else of this finish.
                    if keep.any(): self.car[key].f = self.car[key].f[keep]
            if self.near: self.lay(finish, fit(MARKS[name](0.5), high=high), "right" if x > 0 else "left", (z, y), thick=0.002, stiff=True, most=0, on=f"{wheel}_*", part=wheel, lift=0.0004)


# ---- the vehicles

def velo(w):
    """Rollota Velo.
    The mark on nose, boot lid and wheels is a carpet that is being rolled out. The boot lid says ROLLOTA and VELO.
    Head lamps: two rolls of light with their loose ends, and a dipped beam in the heart of each. Tail lamps: a roll with the brake light in its heart, and two level bars.
    Nose: a dark mask without the white shield, two chrome bars to the lamps, an egg crate in the place of every other slat, and a mouth whose lower corners are drawn in.
    Body: two folds in the bonnet, a lip on the boot lid. Wheels: spokes that lean into the turn.
    """
    w.take("chrome", (-0.33, 0.63, -2.2), (0.33, 0.76, -2.0), light="gloss")               # badge and wings on the nose
    w.take("paint", (-0.20, 0.63, -2.17), (0.20, 0.77, -2.05), to="gloss")
    w.take("chrome", (-0.07, 0.92, 2.15), (0.07, 1.03, 2.22), heal=True, light="paint")    # the same behind
    w.clear("name_chrome")
    w.take("drl|beam", (0.31, 0.68, -2.06), (0.76, 0.90, -1.45), both=True, light="black")
    w.take("silver", (0.31, 0.68, -2.06), (0.76, 0.90, -1.45), both=True, to="black")
    w.take("tail|brake", (0.30, 0.91, 1.78), (0.74, 1.0, 2.16), both=True, light="reflector")
    w.take("turn-rl|turn-rr", (0.55, 0.85, 1.85), (0.73, 0.93, 2.10), both=True, to="black", when=None)

    w.bend(x=lambda x, y, z: -0.055 * hill(x, 0.28, 0.54, 0.60, 0.84) * hill(y, 0.14, 0.30, 0.34, 0.58) * rise(z, -1.72, -1.95),
           y=lambda x, y, z: 0.009 * hill(x, 0.14, 0.33, 0.35, 0.52) * hill(z, -2.05, -1.75, -1.45, -1.18) * rise(y, 0.72, 0.80)
           + 0.016 * rise(z, 1.98, 2.17) * rise(y, 1.0, 1.045) * rise(x, 0.74, 0.50),
           z=lambda x, y, z: 0.008 * rise(z, 2.0, 2.17) * rise(y, 1.0, 1.045) * rise(x, 0.74, 0.50))
    w.wheels(lambda r, a: 0.42 * rise(r, 0.16, 0.86))

    if w.level != "far":
        for i in range(8):
            x = 0.035 + i * 0.062
            w.pair("grille", stroke([(x, 0.300 if x > 0.16 else 0.515), (x, 0.60 if x < 0.42 else 0.545)], 0.010), "nose", (0, 0), on="grille", form=(-0.40, 0.30, 0.40, 0.59), stiff=True, thick=0.004)
    if w.near: w.take("grille", (-0.62, 0.26, -2.2), (0.62, 0.63, -1.95), when=lambda lo, hi, many: hi[0] > 0.4 and round((lo[1] - 0.272) / 0.0295) % 2 == 1)
    for y0, y1 in ((0.700, 0.735), (0.680, 0.712)):
        w.pair("chrome", stroke([(0.092, y0), (0.30, y1)], 0.0085), "nose", (0, 0), thick=0.005, bevel=0.0015, most=0.05 if w.near else 9)
    w.badge("rollota", "nose", (0, 0.700), 0.082)
    for x, y, r in ((0.515, 0.752, 0.026), (0.620, 0.787, 0.029)):
        w.pair("drl", w.ring((x, y), r, 0.010) + stroke([(x, y - r), (x - r - 0.055, y - r - 0.012)], 0.010), "nose", (0, 0), on="lens" if w.near else SKIN, thick=0.008, lift=-0.006)
        w.pair("beam", disc((x, y), r * 0.55, 12 if w.near else 4), side="nose", at=(0, 0), on="lens" if w.near else SKIN, thick=0.008, lift=-0.008)

    w.badge("rollota", "tail", (0, 0.974), 0.084)
    w.says("ROLLOTA", "tail", (-0.440, 0.801), 0.0185, part="name")
    w.says("VELO", "tail", (0.462, 0.800), 0.025, part="name")
    bed = dict(on="lens" if w.near else SKIN, thick=0.008, lift=0.000)
    w.pair("tail", w.ring((0.645, 0.938), 0.036, 0.014) + stroke([(0.645, 0.902), (0.585, 0.902)], 0.013), "tail", (0, 0), **bed, stiff=True)
    w.pair("brake", disc((0.645, 0.938), 0.019, 12 if w.near else 5), "tail", (0, 0), **bed, stiff=True)
    w.pair("tail", stroke([(0.335, 0.934), (0.55, 0.934)], 0.012, tip=0.014) + (stroke([(0.37, 0.957), (0.55, 0.961)], 0.010, tip=0.014) if w.level != "far" else []),
           "tail", (0, 0), **bed, most=0.05 if w.near else 9)
    for side in ("rl", "rr"):
        s = -1 if side == "rl" else 1
        w.lay("turn-" + side, moved(stroke([(0.59, 0.873), (0.705, 0.873)], 0.016), flip=s < 0), "tail", (0, 0), **bed)
    w.caps("rollota", 0.030, "chrome", "chrome", 0.026)


def little(w):
    """HypeDay Little i10.
    The mark on nose, hatch and wheels is a leaf of a calendar on which the day is an exclamation mark. The hatch says HYPEDAY and LITTLE i10.
    Every lamp is an exclamation mark: in front it lies along a dark housing and its dot is the indicator, behind it stands upright.
    Nose: three dashes to each side of the mark instead of one bar, and a grille whose corners are pulled up into a grin.
    Body: a longer lip on the roof, a fold on each side of the bonnet. Wheels: spokes that lean back.
    """
    w.take("chrome", (-0.38, 0.66, -1.87), (0.38, 0.77, -1.75), light="black")
    w.take("chrome", (-0.09, 0.895, 1.73), (0.09, 0.995, 1.775), heal=True, light="paint")
    w.clear("name_chrome")
    w.clear("name_black")
    w.take("chrome|beam", (0.62, 0.74, -1.58), (0.685, 0.80, -1.51), both=True, to="black")
    w.take("silver", (0.38, 0.65, -1.78), (0.73, 0.895, -1.31), both=True, to="black")
    w.take("tail", (0.52, 0.80, 1.28), (0.76, 1.03, 1.69), both=True, to="reflector")

    w.bend(y=lambda x, y, z: 0.045 * hill(x, 0.20, 0.46, 0.50, 0.72) * hill(y, 0.24, 0.42, 0.56, 0.68) * rise(z, -1.35, -1.70)
           + 0.009 * hill(x, 0.20, 0.36, 0.38, 0.54) * hill(z, -1.80, -1.52, -1.46, -1.225) * rise(y, 0.78, 0.84)
           + 0.010 * rise(z, 1.42, 1.66) * rise(y, 1.37, 1.43),
           z=lambda x, y, z: 0.040 * rise(z, 1.42, 1.66) * rise(y, 1.37, 1.43))
    w.wheels(lambda r, a: -0.40 * rise(r, 0.18, 0.86))

    for a, b in ((0.105, 0.195), (0.212, 0.282), (0.299, 0.349)):
        w.pair("chrome", stroke([(a, 0.702), (b, 0.703)], 0.013), "nose", (0, 0), thick=0.006, bevel=0.002, form=(-0.36, 0.69, 0.36, 0.72), on="grille|black", stiff=True, lift=0.006, far=a < 0.2)
    w.badge("hypeday", "nose", (0, 0.716), 0.084)
    glass = dict(on="lens" if w.near else SKIN, thick=0.008, most=0.05 if w.near else 9)
    bar = stroke([(0.530, 0.733), (0.655, 0.806)], 0.022, tip=0.050)
    w.pair("silver", stroke([(0.522, 0.728), (0.664, 0.811)], 0.034, tip=0.066), "nose", (0, 0), **{**glass, "lift": -0.0085}, far=False)
    w.pair("beam", bar, "nose", (0, 0), **{**glass, "lift": -0.0045}, lifts=0.009)

    w.badge("hypeday", "tail", (0, 0.952), 0.088)
    w.says("HYPEDAY", "tail", (-0.345, 0.962), 0.023, part="name")
    w.says("LITTLE i10", "tail", (0.345, 0.962), 0.023, part="name")
    for s in (-1, 1): w.lay("black", stroke([(s * 0.345 - 0.105, 0.950), (s * 0.345 + 0.105, 0.950)], 0.0035) if w.near else [], "tail", (0, 0), part="name", thick=0.0015, mid=False, far=False)
    w.pair("tail", shape((0.617, 0.903), (0.645, 0.903), (0.668, 0.990), (0.604, 0.990)) + (shape((0.613, 0.866), (0.640, 0.866), (0.644, 0.890), (0.616, 0.890)) if w.level != "far" else []),
           "tail", (0, 0), **{**glass, "lift": -0.002})
    w.caps("hypeday", 0.032, "metal")


def sunrise(w):
    """Cya Sunrise.
    The mark on nose, hatch and wheels is a hand that waves goodbye. The hatch says CYA and SUNRISE.
    Every lamp is a sun that comes up: a round beam under two arcs of light in front, three arcs behind.
    Nose: a sun with its rays in the lower grille instead of the honeycomb, and slanting bars in the upper one, whose pinched middle is gone.
    Body: a lip on the roof, oval ends of the false exhausts. Wheels: spokes like petals.
    """
    w.take("chrome", (-0.062, 0.755, -1.80), (0.062, 0.815, -1.74), light="paint", heal=True)
    w.take("black", (-0.060, 0.755, -1.80), (0.060, 0.815, -1.74), light="paint", heal=True)
    w.take("chrome", (-0.064, 0.92, 1.64), (0.064, 0.99, 1.67), light="paint", heal=True)
    w.take("black", (-0.060, 0.92, 1.64), (0.060, 0.99, 1.67), light="paint", heal=True)
    w.take("black|within", (-0.105, 0.85, 1.630), (0.105, 1.01, 1.675), to="paint")               # the plate round it
    w.clear("name_chrome")
    w.take("chrome", (0.12, 0.695, -1.80), (0.38, 0.745, -1.72), both=True, light="gloss")
    w.take("silver", (-0.36, 0.725, -1.80), (0.36, 0.775, -1.75), light="gloss")
    w.take("drl|beam", (0.42, 0.66, -1.72), (0.67, 0.79, -1.45), both=True, to="smoke")
    w.take("chrome", (0.46, 0.70, -1.68), (0.58, 0.795, -1.56), both=True, to="smoke")
    w.take("silver", (0.43, 0.70, -1.70), (0.63, 0.81, -1.46), both=True, to="smoke")
    w.take("tail", (0.50, 0.72, 1.41), (0.75, 1.09, 1.59), both=True, to="reflector")
    sun = (-0.35, 0.262, 0.35, 0.375)
    if w.level != "far":
        for a in (16, 32, 50, 70, 90):
            c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
            end = min(0.116 / max(s_, 1e-9), 0.335 / max(c, 1e-9))
            line = stroke([(0.092 * c, 0.258 + 0.092 * s_), (end * c, 0.258 + end * s_)], 0.011, tip=0.015)
            if a == 90: w.lay("grille", line, "nose", (0, 0), form=sun, on="grille", thick=0.005, stiff=True)
            else: w.pair("grille", line, "nose", (0, 0), form=sun, on="grille", thick=0.005, stiff=True)
    w.lay("silver", arc((0, 0.258), 0.083, 4, 176, 0.012, 16 if w.near else 7), "nose", (0, 0), form=sun, on="grille", thick=0.007, stiff=True, lift=0.002, far=False)
    if w.near: w.clear_but("body_grille", "grille")

    w.bend(y=lambda x, y, z: 0.016 * rise(x, 0.22, 0.05) * hill(y, 0.64, 0.715, 0.735, 0.80) * rise(z, -1.60, -1.74)
           + 0.016 * rise(z, 1.28, 1.60) * rise(y, 1.36, 1.44)
           - 0.30 * (y - 0.317) * hill(x, 0.27, 0.34, 0.47, 0.54) * hill(y, 0.22, 0.28, 0.35, 0.41) * rise(z, 1.50, 1.60),
           z=lambda x, y, z: 0.022 * rise(z, 1.28, 1.60) * rise(y, 1.36, 1.44))
    w.wheels(lambda r, a: 0.30 * np.sin(np.pi * np.clip((r - 0.18) / 0.66, 0, 1)) ** 2 + 0.16 * rise(r, 0.2, 0.86))

    for i in range(4):
        x = 0.135 + i * 0.058
        w.pair("chrome", stroke([(x, 0.697), (x + 0.028, 0.738)], 0.010), "nose", (0, 0), form=(-0.36, 0.69, 0.36, 0.745), on="gloss|silver|grille", stiff=True, thick=0.005, bevel=0.0015, far=False)
    w.badge("cya", "nose", (0, 0.792), 0.062)
    glass = dict(on="lens" if w.near else SKIN, thick=0.008)
    c = (0.535, 0.705)
    w.pair("beam", disc(c, 0.021, 14 if w.near else 6), "nose", (0, 0), lift=-0.005, lifts=0.008, **glass)
    for r in (0.044, 0.067): w.pair("drl", arc(c, r, 12, 168, 0.011, 14 if w.near else 5), "nose", (0, 0), lift=-0.003, lifts=0.008, far=r > 0.05, **glass)
    w.badge("cya", "tail", (0, 0.957), 0.074)
    w.says("CYA", "tail", (-0.43, 0.978), 0.026, part="name")
    w.says("SUNRISE", "tail", (0.385, 0.978), 0.025, part="name")
    for r in (0.022, 0.045, 0.068): w.pair("tail", arc((0.632, 0.885), r, 14, 166, 0.014, 16 if w.near else 5), "tail", (0, 0), lift=-0.002, far=r > 0.06, **glass)
    w.caps("cya", 0.034, "metal")


def zoom(w):
    """Zoomda Z5.
    The mark on nose, hatch and wheels is a magnifying glass with the Z of a snore in it. The hatch says ZOOMDA and Z5.
    Every lamp is a pair of arrows that point outwards, with a round beam beside them in front.
    Nose: no chrome wing under the grille. Two bolts of chrome run from the mark to the lamps, over bars that lean outwards instead of the mesh.
    Body: two folds in the bonnet, a lip on the roof, flat oval exhausts. Wheels: spokes that lean into the turn.
    """
    w.take("chrome", (-0.08, 0.685, -2.28), (0.08, 0.825, -2.25), light="gloss")
    w.take("chrome", (-0.07, 1.08, 2.19), (0.07, 1.19, 2.26), heal=True, light="paint")
    w.clear("name_chrome")
    grid = (-0.42, 0.60, 0.42, 0.84)
    if w.level != "far":
        for i in range(6):
            x = 0.115 + i * 0.058
            low = 0.575 if x < 0.25 else 0.60 + (x - 0.25) * 0.30
            w.pair("grille", stroke([(x + (low - 0.57) * 0.28, low), (x + 0.27 * 0.28, 0.842)], 0.012), "nose", (0, 0), form=grid, on="grille", stiff=True, thick=0.006)
        for s in (-0.045, 0.0, 0.045): w.lay("grille", stroke([(s, 0.572), (s, 0.69)], 0.012), "nose", (0, 0), form=grid, on="grille", stiff=True, thick=0.006, mid=False)
    if w.near: w.clear_but("body_grille", "grille")
    w.take("chrome", (-0.56, 0.54, -2.34), (0.56, 0.80, -2.19), to="gloss")
    w.take("chrome", (0.50, 0.75, -2.26), (0.75, 0.80, -2.0), both=True, to="black")
    w.take("drl|beam|silver", (0.54, 0.77, -2.21), (0.845, 0.87, -1.76), both=True, to="black")
    w.take("tail|taillens", (0.640, 1.045, 1.99), (0.736, 1.157, 2.085), both=True, to="black", light="reflector")
    for side, s in (("turn-rl", -1), ("turn-rr", 1)): w.take(side, (s * 0.65, 1.06, 2.0), (s * 0.72, 1.135, 2.06), to="black")

    w.bend(y=lambda x, y, z: 0.011 * hill(x, 0.16, 0.34, 0.36, 0.54) * hill(z, -2.20, -1.80, -1.45, -1.05) * rise(y, 0.84, 0.92)
           + 0.014 * rise(z, 1.72, 2.10) * rise(y, 1.545, 1.61)
           - 0.38 * (y - 0.368) * hill(x, 0.47, 0.525, 0.61, 0.67) * hill(y, 0.29, 0.34, 0.40, 0.455) * rise(z, 1.90, 2.02),
           z=lambda x, y, z: 0.020 * rise(z, 1.72, 2.10) * rise(y, 1.545, 1.61))
    w.wheels(lambda r, a: 0.45 * rise(r, 0.18, 0.84))

    bolt = [(0.088, 0.742), (0.250, 0.742), (0.285, 0.792), (0.490, 0.806)]
    w.pair("chrome", stroke(bolt, 0.013, tip=0.019), "nose", (0, 0), form=(-0.48, 0.60, 0.48, 0.83), on="grille|gloss", stiff=True, thick=0.007, bevel=0.002, lift=0.005)
    w.badge("zoomda", "nose", (0, 0.750), 0.118)
    glass = dict(on="lens" if w.near else SKIN, thick=0.008)
    arrow = lambda x, y, a, b: [(x, y + b), (x + a, y), (x, y - b)]
    for x, b in ((0.590, 0.020), (0.630, 0.024)): w.pair("drl", stroke(arrow(x, 0.822, 0.030, b), 0.010), "nose", (0, 0), lift=-0.006, lifts=0.008, far=x > 0.6, **glass)
    w.pair("silver", ring((0.737, 0.825), 0.026, 0.008, 20), "nose", (0, 0), lift=-0.010, mid=False, far=False, **glass)
    w.pair("beam", disc((0.737, 0.825), 0.020, 14 if w.near else 6), "nose", (0, 0), lift=-0.008, lifts=0.008, **glass)
    w.badge("zoomda", "tail", (0, 1.142), 0.112)
    w.says("ZOOMDA", "tail", (-0.535, 0.983), 0.0195, part="name")
    w.says("Z5", "tail", (0.575, 0.981), 0.026, part="name")
    for x, b in ((0.652, 0.030), (0.692, 0.030)): w.pair("tail", stroke(arrow(x, 1.105, 0.034, b), 0.013), "tail", (0, 0), lift=-0.006, lifts=0.008, far=x > 0.68, **glass)
    for side, s in (("turn-rl", -1), ("turn-rr", 1)): w.lay(side, moved(stroke([(0.648, 1.064), (0.722, 1.066)], 0.010), flip=s < 0), "tail", (0, 0), lift=-0.006, lifts=0.008, **glass)
    w.caps("zoomda", 0.036, "chrome", "chrome", 0.030)


def sparkle(w):
    """Sparkla Model Why.
    The mark is a twinkle, a star with four long points and a little sister. It sits on the hatch, on the wheels and on the steering wheel. The hatch says SPARKLA and MODEL WHY.
    The bar of light across the nose is broken into dashes with small stars between them, and a large star shines in the middle, which is the only badge in front.
    Behind, the same dashes and stars lead to a large star in each corner.
    Nose: the low mouth smiles and has a row of stars in the colour of the car, and the slots for the head lamps slant up towards the outside.
    Body: a ridge down the middle of the bonnet, and a spoiler that curls up. Wheels: spokes that lean into the turn.
    """
    w.take("black", (-0.23, 1.010, 2.25), (0.23, 1.045, 2.30), light="paint")               # the old letters
    lamps = w.level not in ("plain", "cabin")
    if lamps:
        w.take("drl", (-0.53, 0.70, -2.33), (0.53, 0.73, -2.20), to="black")
        w.take("tail", (-0.79, 0.945, 2.09), (0.79, 1.115, 2.34), to="black")

    w.bend(y=lambda x, y, z: 0.011 * rise(x, 0.17, 0.0) * hill(z, -2.24, -1.90, -1.52, -1.16) * rise(y, 0.74, 0.82)
           + 0.030 * (rise(x, 0.50, 0.86) - 0.4) * hill(x, 0.44, 0.60, 0.92, 1.1) * hill(y, 0.28, 0.42, 0.58, 0.69) * rise(z, -1.84, -1.98)
           + 0.030 * (rise(x, 0.16, 0.50) - 0.3) * hill(x, -1, -0.9, 0.56, 0.74) * hill(y, 0.20, 0.27, 0.36, 0.47) * rise(z, -2.00, -2.16)
           + 0.018 * rise(z, 2.17, 2.36) * rise(y, 1.13, 1.19),
           z=lambda x, y, z: 0.006 * rise(z, 2.17, 2.36) * rise(y, 1.13, 1.19))
    w.wheels(lambda r, a: 0.34 * rise(r, 0.18, 0.84))

    star = lambda at, high, wide=0.62, w_=0.085: moved(shape((0, 0.5), (w_, w_), (0.5 * wide, 0), (w_, -w_), (0, -0.5), (-w_, -w_), (-0.5 * wide, 0), (-w_, w_)), size=high, by=at)
    if lamps:
        bed = dict(on="lens" if w.near else SKIN, thick=0.005, most=0.05 if w.near else 9)
        w.lay("black", star((0, 0), 0.118, 1.0, 0.165), "nose", (0, 0.716), stiff=True, thick=0.004, lift=0.002, lifts=0.005, far=False)
        w.lay("drl", star((0, 0), 0.078, 0.85), "nose", (0, 0.716), stiff=True, thick=0.008, lift=0.002, lifts=0.010)
        for a, b in ((0.070, 0.225), (0.315, 0.515)): w.pair("drl", stroke([(a, 0.715), (b, 0.715 + 0.004 * (b > 0.4))], 0.012, tip=0.014), "nose", (0, 0), **bed, lift=-0.003)
        w.pair("drl", star((0.270, 0.716), 0.030, 1.0), "nose", (0, 0), **bed, lift=-0.002, far=False)
        for a, b in (((0.045, 1.097), (0.265, 1.090)), ((0.385, 1.086), (0.575, 1.074))): w.pair("tail", stroke([a, b], 0.013, tip=0.016), "tail", (0, 0), **bed, lift=-0.002)
        w.pair("tail", star((0.325, 1.088), 0.030, 1.0), "tail", (0, 0), **bed, lift=-0.002, far=False)
        w.pair("tail", star((0.728, 1.042), 0.108, 0.9), "tail", (0, 0), **bed, lift=0.002)
        w.pair("tail", stroke([(0.505, 0.968), (0.620, 0.966)], 0.011, tip=0.014), "tail", (0, 0), **bed, lift=-0.002, far=False)
        for x in (0, 0.125, 0.250, 0.375):
            one = dict(form=(-0.45, 0.27, 0.45, 0.36), on="black|trim", stiff=True, thick=0.010, lift=0.008, far=False)
            if x: w.pair("paint", star((x, 0.315 + 0.05 * x), 0.060, 0.9), "nose", (0, 0), **one)
            else: w.lay("paint", star((0, 0.315), 0.060, 0.9), "nose", (0, 0), **one)
    if w.level != "plain": w.badge("sparkla", "tail", (0, 0.915), 0.085, finish="black", thick=0.004, bevel=0)
    w.says("SPARKLA", "tail", (0, 1.016), 0.024, finish="black", part=None, spacing=1.6)
    w.says("MODEL WHY", "tail", (0.435, 0.905), 0.022, finish="black", part=None)
    if w.level == "cabin": w.lay("in-satin", fit(MARKS["sparkla"](1), high=0.034), "tail", (-0.380, 1.035), part="steer", on="steer_in-hub", thick=0.0012, stiff=True, most=0, here=True)
    w.caps("sparkla", 0.034, "metal")


def surf(w):
    """Honkda Surf Alpha.
    The mark is the horn of a street seller's bicycle: a rubber ball, a brass bell and two arcs of sound. It sits on the front panel, and HONKDA stands on both sides of the leg shield.
    The head lamp and the tail lamp are that sound made of light: a round lamp in the middle and arcs to each side of it.
    Flanks: a wave that breaks towards the front, with drops before it, and the words SURF ALPHA.
    Body: the tip of the front mudguard curls up, the front panel has a ridge, the leg shield is a little wider in the middle, and the tail and its grab rail sit higher at the end.
    """
    w.clear("body_mark")
    w.take("decal|amber|ink", (-0.16, 0.57, 0.22), (0.16, 0.76, 0.70), light="paint")
    w.take("bar_beam", (-0.11, 0.92, -0.38), (0.11, 1.05, -0.29), to="bar_black")
    w.take("tail|brake", (-0.11, 0.69, 0.74), (0.11, 0.83, 0.91), to="reflector")

    w.bend("body_*", y=lambda x, y, z: 0.013 * rise(z, 0.776, 0.92) * rise(y, 0.665, 0.71),
           x=lambda x, y, z: 0.010 * hill(y, 0.26, 0.42, 0.50, 0.66) * rise(x, 0.10, 0.17) * hill(z, -0.60, -0.45, -0.16, -0.08),
           z=lambda x, y, z: -0.009 * rise(x, 0.055, 0.0) * hill(y, 0.66, 0.74, 0.83, 0.875) * rise(z, -0.26, -0.36))
    w.bend("fork_*", y=lambda x, y, z: 0.018 * rise(z, -0.66, -0.79) * rise(y, 0.47, 0.50))
    w.bend("bar_paint|bar_gloss", y=lambda x, y, z: 0.012 * rise(z, -0.27, -0.37) * rise(y, 1.030, 1.060))

    w.badge("honkda", "nose", (0, 0.835), 0.040, finish="mark", thick=0.002, bevel=0, on="paint")
    w.written("HONKDA", (-0.231, 0.602), 0.0125)
    at = lambda z: 0.612 + (z - 0.27) * 0.262
    swell = [(z, at(z)) for z in np.linspace(0.665, 0.375, 9 if w.near else 4 if w.level == "mid" else 3)]
    turn = np.radians(np.linspace(270, -70, 26 if w.near else 9 if w.level == "mid" else 4))
    size = np.linspace(0.0315, 0.011, len(turn))
    curl = [(0.372 + q * math.cos(a), 0.6705 + q * math.sin(a)) for a, q in zip(turn, size)]
    w.flanks("decal", stroke(swell + curl, 0.0105, tip=0.005), thick=0.0012, on="paint", most=0.03 if w.near else 9)
    w.flanks("ink", stroke([(z, y - 0.014) for z, y in (swell if w.level != "far" else swell[::2])], 0.008), thick=0.0012, on="paint", most=0.03 if w.near else 9)
    w.flanks("amber", disc((0.320, 0.668), 0.0055, 9) + disc((0.306, 0.648), 0.004, 8) + disc((0.318, 0.636), 0.003, 7), thick=0.0012, on="paint", mid=False, far=False)
    w.written("SURF ALPHA", (0.540, at(0.540) + 0.0125), 0.0178, slope=14.7, finish="decal", lean=0.2, on="paint")

    w.horn("beam", "beam", (0, 0.986), 0.018, ((0.036, 50), (0.056, 42), (0.076, 32)), 0.009, "nose", "bar_lens", thick=0.006, lift=-0.016, lifts=0.006, part="bar")
    w.horn("tail", "brake", (0, 0.776), 0.015, ((0.029, 48), (0.045, 36)), 0.009, "tail", "lens", thick=0.005, lift=-0.004, lifts=0.006)


def blur(w):
    """Honkda Blur.
    The horn with its two arcs of sound is the mark here as well, on the dark field of the front panel. HONKDA stands on both sides of the leg shield, BLUR on the flanks.
    The head lamp and the tail lamp are the sound of the horn made of light, as on the Surf.
    Flanks and leg shield: lines of speed, each shorter than the one above it, in the place of the old stripes.
    Body: a beak on the front panel, a peak over the head lamp, a mudguard whose tip curls up, a fold in the flanks and a tail that rises. Wheels: spokes that lean into the turn.
    """
    w.clear("body_mark")
    w.take("red", (-0.21, 0.63, 0.38), (0.21, 0.775, 0.625), light="paint", when=lambda lo, hi, many: hi[1] < 0.80)
    w.take("red", (-0.21, 0.63, -0.45), (0.21, 0.67, -0.32), light="paint")
    w.take("red", (-0.04, 0.915, -0.40), (0.04, 0.935, -0.37), light="gloss")
    w.take("stripe", (-0.21, 0.59, -0.49), (0.21, 0.76, 0.61), light="paint")
    w.take("bar_beam", (-0.09, 0.95, -0.40), (0.09, 1.10, -0.29), to="bar_black")
    w.take("tail|brake", (-0.09, 0.72, 0.83), (0.09, 0.82, 0.93), to="reflector")

    w.bend("body_*", y=lambda x, y, z: 0.015 * rise(z, 0.793, 0.95) * rise(y, 0.665, 0.715),
           x=lambda x, y, z: 0.006 * hill(y, 0.47, 0.55, 0.57, 0.64) * rise(x, 0.10, 0.15) * hill(z, 0.10, 0.28, 0.42, 0.60),
           z=lambda x, y, z: -0.011 * rise(x, 0.085, 0.0) * hill(y, 0.66, 0.73, 0.77, 0.86) * rise(z, -0.44, -0.54))
    w.bend("fork_*", y=lambda x, y, z: 0.018 * rise(z, -0.69, -0.825) * rise(y, 0.40, 0.43))
    w.bend("bar_paint", y=lambda x, y, z: 0.012 * rise(z, -0.29, -0.39) * rise(y, 1.085, 1.115), z=lambda x, y, z: -0.006 * rise(z, -0.29, -0.39) * rise(y, 1.085, 1.115))
    w.wheels(lambda r, a: 0.42 * rise(r, 0.22, 0.80), keep=("rubber", "disc", "bore"))

    w.badge("honkda", "nose", (0, 0.905), 0.040, finish="mark" if w.near else "chrome", thick=0.002, bevel=0, on="gloss")
    w.written("HONKDA", (-0.385, 0.694), 0.0135, slope=8)
    line = lambda y, a, b, tip: stroke([(a, y + 0.10 * (a + 0.40)), (b, y + 0.10 * (b + 0.40))], 0.0075, tip=tip)
    flat = dict(thick=0.0010, on="paint", most=0.045 if w.near else 9)
    w.flanks("stripe", line(0.678, -0.455, -0.330, 0.010), **flat)
    w.flanks("red", line(0.664, -0.395, -0.330, 0.010), **flat, far=False)
    w.flanks("stripe", line(0.650, -0.375, -0.330, 0.010), **flat, far=False)
    for i, finish in enumerate(("stripe", "stripe", "red", "stripe")):
        y, a = 0.683 - 0.021 * i, 0.395 + 0.030 * i
        w.flanks(finish, stroke([(a, y), (0.565 - 0.006 * i, y + 0.27 * (0.170 - 0.036 * i))], 0.012, tip=0.018), **flat, far=i % 2 == 0)
    w.written("BLUR", (0.492, 0.7265), 0.023, slope=14.5, finish="red", lean=0.25, on="paint")

    w.horn("beam", "beam", (0, 1.020), 0.019, ((0.036, 52), (0.054, 46), (0.071, 36)), 0.009, "nose", "bar_lens", thick=0.006, lift=-0.016, lifts=0.006, part="bar")
    w.horn("tail", "brake", (0, 0.764), 0.014, ((0.028, 48), (0.045, 32), (0.062, 22)), 0.009, "tail", "lens", thick=0.005, lift=-0.004, lifts=0.006)


RECIPES = {"honda_wave_alpha": surf, "honda_vision": blur, "model_y": sparkle, "toyota_vios": velo, "hyundai_grand_i10": little, "kia_morning": sunrise, "mazda_cx5": zoom}


def make(source, out, old, new, ids):
    """One vehicle from the folder `source` of the engine into `out`, as in cars.py and bikes.py. `ids` is the table from old to new."""
    source, out = Path(source), Path(out)
    sheet = carry.sheet_of(source, ids)
    carry.copy(source, out, leave=("sheet.json", "README.md", "CREDITS.md") + tuple(f"{level}.glb.bin" for level in LEVELS))
    for level in LEVELS:
        file = source / f"{level}.glb.bin"
        if not file.exists(): continue
        w = Work(read(file), level, sheet)
        RECIPES[old](w)
        for part in w.car.values():
            # Slivers that have no area any more in the file, which keeps hundredths of a millimetre, only cost time.
            t = np.round(part.v, 5)[part.f]
            wide = (np.abs(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])) > 1e-12).any(1)
            if wide.any(): part.f = part.f[wide]
        for name in [k for k, p in w.car.items() if not len(p.f)]:
            if name in w.names_were: raise ValueError(f"{new} {level}: nothing is left of {name}")
        now = triangles(w.car)
        if sorted(k for k in w.car if len(w.car[k].f)) != w.names_were: raise ValueError(f"{new} {level}: other parts than before")
        if now > w.was * MORE: raise ValueError(f"{new} {level}: {now} triangles, and {w.was} before")
        for name, part in w.car.items():
            if not (np.isfinite(part.v).all() and np.isfinite(part.n).all()): raise ValueError(f"{new} {level} {name}: not a number")
        write(w.car, out / file.name)
        print(f"  {new} {level}: {w.was} -> {now} triangles ({100 * (now / w.was - 1):+.1f} %)")
    carry.save_sheet(sheet, out)
    carry.pages(source, out, old, new, CALLED[new], [" ".join(line.split()) for line in RECIPES[old].__doc__.strip().splitlines()[1:] if line.strip()])


def table(): return json.loads(TABLE.read_text())


def locked(): return json.loads(LOCK.read_text()) if LOCK.is_file() else {"sources": {}, "made": {}}


def check():
    """What can be said without the engine's models."""
    rows, lock, bad = table(), locked(), []
    ids = {**rows["cars"], **rows["bikes"]}
    if sorted(ids) != sorted(lock["sources"]) or sorted(ids) != sorted(RECIPES): bad.append("the table, the recipes and the lock have other sources")
    if sorted(ids.values()) != sorted(lock["made"]) or sorted(ids.values()) != sorted(CALLED): bad.append("the table, the names and the lock have other vehicles")
    pin = json.loads((ROOT / "atum.lock.json").read_bytes())["files"]
    for kind in KINDS:
        for old in rows[kind]:
            head = f"game/assets/{kind}/{old}/"
            files = sorted(((k[len(head):], h) for k, h in pin.items() if k.startswith(head)), key=lambda r: Path(r[0]))
            if sha("".join(f"{k} {h}\n" for k, h in files).encode()) != lock["sources"].get(old): bad.append(f"{old} is another one in atum.lock.json. Build with --lock and look at the pictures again")
    for name, text in emblems().items():
        if not (DRAWN / name).is_file() or (DRAWN / name).read_text() != text: bad.append(f"emblem/other/{name} is not what this tool draws. Run --emblems")
    return bad


def build(engine, out, only=(), write_lock=False):
    source = next((p for p in (engine / "assets", engine / "game/assets") if (p / "cars").is_dir()), None)
    if source is None: raise SystemExit(f"No assets/cars in {engine}")
    rows, lock, wrong, links = table(), locked(), [], []
    new_lock = {"about": "Written by tools/altered/other_makes.py --lock: a number for the files of each source in the engine and of each vehicle made from it", "sources": dict(lock["sources"]), "made": dict(lock["made"])}
    for kind in KINDS:
        for old, new in rows[kind].items():
            to = out / kind / new
            if only and new not in only:
                if to.is_dir(): links.append((kind, new, digest(to)))
                continue
            said = digest(source / kind / old)
            if said != lock["sources"].get(old) and not write_lock: wrong.append(f"{old} is not the pinned one")
            work = out / f".{new}.new"
            if work.exists(): shutil.rmtree(work)
            work.mkdir(parents=True)
            make(source / kind / old, work, old, new, rows[kind])
            # The same time for the same file, or copying by time would send it again and again.
            for p in work.rglob("*"): os.utime(p, (1798761600, 1798761600))
            to.parent.mkdir(parents=True, exist_ok=True)
            if to.exists(): shutil.rmtree(to)
            work.rename(to)
            made = digest(to)
            new_lock["sources"][old], new_lock["made"][new] = said, made
            links.append((kind, new, made))
            if made != lock["made"].get(new) and not write_lock: wrong.append(f"{new} is not the one in other_makes.lock.json")
            print(f"made {new}", flush=True)
    if write_lock: LOCK.write_text(json.dumps(new_lock, indent=1, sort_keys=True) + "\n")
    (out / "other_links.txt").write_text("".join(f"{kind}/{new} {new}-{made[:12]}\n" for kind, new, made in links))
    return wrong


def main(args):
    if "--emblems" in args:
        DRAWN.mkdir(parents=True, exist_ok=True)
        for name, text in emblems().items(): (DRAWN / name).write_text(text)
        return
    places = [a for i, a in enumerate(args) if not a.startswith("--") and (i == 0 or args[i - 1] != "--only")]
    if "--check" in args:
        bad = check()
        if bad: raise SystemExit("\n".join(bad))
        print("altered vehicles of other makers: table, names, pin, emblems and lock agree")
        if not places: return
    if len(places) != 2: raise SystemExit(__doc__)
    only = args[args.index("--only") + 1].split(",") if "--only" in args else []
    wrong = build(Path(places[0]).resolve(), Path(places[1]).resolve(), only, "--lock" in args)
    if wrong: raise SystemExit("\n".join(wrong))


if __name__ == "__main__": main(sys.argv[1:])
