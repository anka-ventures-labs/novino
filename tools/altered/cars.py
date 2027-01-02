"""The cars, vans and the bus of VeryFast, made from those of the engine. build.py calls `make` for each row of `cars` in game/data/novino/vehicles.json.

Every model has a recipe below, a function that takes a `Work`. The same recipe runs over all files of a vehicle (body, cabin and the two light copies), so that they
agree: what bends one bends all of them by the same smooth function of the place. A recipe takes pieces off, bends the body, and lays new pieces on it.

What the family has in common: the mark of emblem.py on nose, tail, wheels and steering wheel; a light line that runs level instead of falling to the mark;
and a tick of light in every lamp. The ticks lean the same way on both sides. A tick that is mirrored is no tick.
"""
import json
from pathlib import Path

import numpy as np

import carry
import emblem
import solids
from build import name_of
from mesh import Skin, add, bend, boxes, cut, match, pieces, read, repaint, trim, triangles, unit, write

# What a badge can lie on.
SKIN = "paint|black|gloss|trim|smoke|smoked|lens|tint|face|grille|piano|pillar|satin|lampred|bed|rearscreen|chrome|silver|within|seam|stripe|decal|skirt|white"
LEVELS = ("body", "mid", "far", "cabin", "extra")
# An open tick for lamps: corners of its middle line for a height of 1, without the wind of the mark.
TICK = np.array([(-0.50, 0.02), (-0.17, -0.5), (0.58, 0.5)])


def rise(t, a, b):
    """0 up to a, 1 from b on, smooth between. With a > b it falls instead."""
    s = np.clip((t - a) / (b - a), 0.0, 1.0)
    return s * s * s * (s * (s * 6 - 15) + 10)


def hill(t, a, b, c, d): return rise(t, a, b) * rise(t, d, c)


def sweep(by, a=0.16, b=0.84):
    """Spokes that lean: turned evenly more from the hub to the rim, so that straight edges stay nearly straight."""
    return lambda r, angle: by * np.clip((r - a) / (b - a), 0, 1)


def shift(x=None, y=None, z=None):
    """A bend out of up to three functions of (|x|, y, z, the side as -1 or 1). What is said of x pushes outwards on both sides."""
    def go(p):
        across, side = np.abs(p[:, 0]), np.sign(p[:, 0])
        out = np.zeros_like(p)
        for k, f in enumerate((x, y, z)):
            if f is not None: out[:, k] = f(across, p[:, 1], p[:, 2]) * (side if k == 0 else 1)
        return out
    return go


def ribbon(line, wide, ends=None):
    """The outline of a line of even width, cut level at both ends if `ends` is "level"."""
    line = np.asarray(line, float)
    d = unit(np.diff(line, axis=0))
    left = np.stack([-d[:, 1], d[:, 0]], 1) * wide / 2
    a, b = [line[0] + left[0]], [line[0] - left[0]]
    for i in range(1, len(line) - 1):
        m = left[i - 1] + left[i]
        m *= (wide / 2) ** 2 / max((m @ left[i]), 1e-9)
        a.append(line[i] + m)
        b.append(line[i] - m)
    a.append(line[-1] + left[-1])
    b.append(line[-1] - left[-1])
    if ends == "level":
        for side, sign in ((a, 1), (b, -1)):
            for k, i in ((0, 0), (-1, -1)):
                over = (line[k] + left[i] * sign)[1] - line[k][1]
                side[k] = side[k] - d[i] * over / d[i][1]
    return np.array(b + a[::-1])


class Work:
    """One file of a vehicle while it is being changed."""
    def __init__(self, car, level, whole=None, title="", without=()):
        self.car, self.level, self.whole, self.title, self.without = car, level, whole, title, without
        self.b = "far" if any(k.startswith("far_") for k in car) else "body"
        self.light = level in ("mid", "far")
        # A part of a finish that a car did not have would be one more thing to draw.
        self.dark = "black" if not self.light or "far_black" in car else "gloss"

    def names(self, pattern): return "|".join(p if "_" in p else f"{self.b}_{p}" for p in pattern.split("|"))

    def cut(self, pattern, *box, both=False, when=None, into="black"):
        """Takes out pieces of these finishes that lie in the box x0, y0, z0, x1, y1, z1. A light copy is one skin there, so
        its faces only change to the finish `into`."""
        n = 0
        for lo, hi in [(box[:3], box[3:])] + ([((-box[3], *box[1:3]), (-box[0], *box[4:]))] if both else []):
            if self.light:
                lo_, hi_ = np.array(lo) - 0.004, np.array(hi) + 0.004
                n += repaint(self.car, self.names(pattern), lambda p: ((p >= lo_) & (p <= hi_)).all(1), self.names(self.dark if into == "black" else into))
            else: n += cut(self.car, self.names(pattern), [lo, hi], when)
        return n

    def bend(self, off=0.0025, **how): bend(self.car, shift(**how), off={"body": off, "cabin": 0.005}.get(self.level))

    def dull(self, pattern, *box, into="black", both=False):
        """What shone goes dark and stays where it is: for a lamp that closes a hole in the skin behind it."""
        for lo, hi in [(box[:3], box[3:])] + ([((-box[3], *box[1:3]), (-box[0], *box[4:]))] if both else []):
            for name in match(self.car, self.names(pattern)):
                part = self.car[name]
                if self.light or not len(part.f): continue
                label = pieces(part)
                low, high, _ = boxes(part, label)
                inside = ((low >= lo) & (high <= hi)).all(1)[label]
                centre = part.v[part.f].mean(1)[inside]
                if len(centre): repaint(self.car, name, lambda p: inside, self.names(into))
        if self.light: self.cut(pattern, *box, both=both, into=into)

    def wash(self, *box, pattern="paint|black|gloss|piano"):
        """Old letters leave a shadow baked into the corners around them. Takes it out of a box."""
        for name in match(self.car, self.names(pattern)):
            part = self.car[name]
            if "COLOR_0" not in part.at: continue
            at = ((part.v >= np.array(box[:3])) & (part.v <= np.array(box[3:]))).all(1)
            if at.any():
                shade = part.at["COLOR_0"].copy()
                shade[at, :3] = np.maximum(shade[at, :3], int(np.percentile(shade[at, 0], 75)))
                part.at["COLOR_0"] = shade

    def back(self, side, x, low, high, z, finish="black"):
        """A dark wall behind an opening that lets the daylight through."""
        if self.level in ("cabin", "extra"): return
        ring = np.array([(-x, low), (x, low), (x, high), (-x, high)]) - [0, (low + high) / 2]
        v, n, f = solids.place(tops(solids.solid(ring, 0.0)), side, (0, (low + high) / 2, z))
        add(self.car, self.b, self.dark if finish == "black" else finish, v, n, f, 60)

    def move(self, pattern, box, by):
        """Moves the pieces of these finishes that lie in the box: for what is hidden below a bent skin and has too few corners to bend with it."""
        for name in match(self.car, self.names(pattern)):
            part = self.car[name]
            label = pieces(part)
            lo, hi, _ = boxes(part, label)
            sunk = ((lo >= np.array(box[:3])) & (hi <= np.array(box[3:]))).all(1)[label]
            if sunk.any(): part.v[np.unique(part.f[sunk])] += by

    def lay(self, finish, shape, side, at, **how):
        part = how.pop("part", self.b)
        if self.level == "cabin" or self.level == "extra" and part == self.b: return
        if self.light:
            if how.get("along"): how["most"] = max(0.15 if self.level == "mid" else 0.3, 4 * how.get("most", 0))
            else: how["most"] = 0
            how["flat"] = True
            how["lift"] = max(how.get("lift", 0), 0.003)
            how["over"] = self.whole.car
            how["on"] = "|".join(p.replace("far_", "body_", 1) for p in self.names(how.get("on", SKIN)).split("|"))
        else: how["on"] = self.names(how.get("on", SKIN))
        if self.level == "extra": solids.lay(self.whole.car, part, finish, shape, side, at, into=self.car, **how)
        else: solids.lay(self.car, part, finish, shape, side, at, **how)

    def mark(self, side, at, high, finish="chrome", **how):
        """The mark of VeryFast. A light copy has it flat, and the farthest one only the tick."""
        shape = solids.mark(high, 0.0 if self.light else 0.006, 0) if self.light else solids.mark(high, 0.006)
        if self.level == "far": shape = solids.solid(np.array(emblem.SHAPES[0]) * high, 0.0)
        if self.light: shape = tops(shape)
        # Cut into short pieces, or a long arm would be a straight line through a round nose.
        self.lay(finish, shape, side, at, flat=True, most=0.04 if self.light else max(0.02, high / 4), **how)

    def word(self, text, side, at, high, finish="chrome", **how):
        """A name in raised letters. From where light copies stand nobody can read it."""
        if self.light: return
        # A taxi whose body keeps the name of its base needs it no second time.
        if self.level == "extra" and how.get("part") == "name" and "name_chrome" not in self.without: return
        self.lay(finish, solids.word(text, high, 0.0025), side, at, flat=True, most=0, **how)

    def tick(self, side, at, high, finish, wide=0.14, lean=1.0, **how):
        """A tick of light, the same way round on both lamps: `at` is for the right half of the car, the other one stands at the same place across."""
        line = TICK * [high * lean, high]
        ring = ribbon(line, high * wide * 1.2, "level")
        for sign in (1, -1):
            shape = solids.solid(ring, 0.004, 0 if self.light else 0.0012)
            if self.light: shape = tops(shape)
            self.lay(finish, shape, side, (at[0] * sign, at[1]), **{"lift": 0.0015, **how})

    def bar(self, side, finish, line, wide, both=True, **how):
        """A line of light or trim through the points (across, up), and the same on the other side."""
        for sign in (1, -1) if both else (1,):
            here = np.array(line, float) * [sign, 1]
            middle = here.mean(0)
            seen = (here - middle) * ([-1, 1] if side == "nose" else [1, 1])
            shape = solids.solid(ribbon(seen, wide), 0.003, 0 if self.light else 0.001)
            if self.light: shape = tops(shape)
            self.lay(finish, shape, side, middle, **{"lift": 0.0008, "along": 4, "most": 0.05, **how})

    def plate(self, side, finish, half, thick=0.002, **how):
        """A smooth plate over the old grooves. `half` is the right half of its outline from the top middle round to the bottom middle, as (across, up)."""
        half = np.array(half, float)
        ring = np.concatenate([half, (half * [-1, 1])[::-1]])
        ring = ring[np.r_[True, np.abs(np.diff(ring, axis=0)).max(1) > 1e-6]]
        if np.abs(ring[0] - ring[-1]).max() < 1e-6: ring = ring[:-1]
        middle = np.array([0, ring[:, 1].mean()])
        shape = solids.solid(ring - middle, thick, 0 if self.light else 0.001)
        self.lay(finish, tops(shape) if self.light else shape, side, middle, **{"along": 4, "most": 0.05, "lift": 0.0, **how})

    def gills(self, at, high, finish="chrome", lengths=(1.25, 0.9, 0.55), lean=0.6, **how):
        """The three lines of wind of the mark on both flanks, at (along, up) of their middle. They lean forward on both sides."""
        if self.level == "far": return
        for side, ahead in (("right", 1), ("left", -1)):
            shapes = []
            for k, length in enumerate(lengths):
                lo, hi = (0.5 - 0.37 * k - 0.24) * high, (0.5 - 0.37 * k) * high
                front = lambda y: lean * y + 0.55 * high
                ring = np.array([(front(lo) - length * high, lo), (front(lo), lo), (front(hi), hi), (front(hi) - length * high, hi)]) * [ahead, 1]
                shape = solids.solid(ring, 0.004, 0 if self.light else 0.001)
                shapes.append(tops(shape) if self.light else shape)
            self.lay(finish, solids.join(shapes), side, at, flat=True, most=0, lift=0.0005, **how)

    def film(self, ring, finish, sides=("left", "right"), **how):
        """Coloured film on the flanks, as on a bus. The ring is in the car's own numbers, (along, up)."""
        ring = np.array(ring, float)
        middle = (ring.min(0) + ring.max(0)) / 2
        for side in sides:
            shape = tops(solids.solid((ring - middle) * [1 if side == "left" else -1, 1], 0.0))
            self.lay(finish, shape, side, middle, **{"flat": True, "lift": 0.002, "most": 0.5, **how})

    def winds(self, front, top, lengths, high, step, finish, sides, lean=0.55):
        """The three lines of the mark as film: their front ends lean forward and lie in one line, and each is shorter than the one above."""
        for k, length in enumerate(lengths):
            up, low = top - k * step, top - k * step - high
            tip = lambda y: front + lean * (top - y)
            self.film([(tip(up), up), (tip(up) + length, up), (tip(low) + length, low), (tip(low), low)], finish, sides)

    def wheels(self, sheet, turn):
        """The farthest copy has wheels of a few dozen faces, which this would tear. `turn(r, angle)` moves everything inside the tyre round the hub: r is 0 at the middle and 1 at the edge of the rim, `angle` grows the way the wheel rolls forward."""
        for name, part in sheet["parts"].items():
            if part["role"] != "wheel" or self.level == "far": continue
            pivot, radius = np.array(part["pivot"]), part["radius"]
            side = np.sign(pivot[0])

            def go(p):
                y, z = p[:, 1] - pivot[1], p[:, 2] - pivot[2]
                r = np.sqrt(y * y + z * z)
                # Rolling toward -z the top goes forward.
                angle = np.arctan2(-z, y)
                by = turn(r / radius, angle)
                out = np.zeros_like(p)
                out[:, 1] = r * np.cos(angle + by) - y
                out[:, 2] = -r * np.sin(angle + by) - z
                return out
            bend(self.car, go, "|".join(k for k in self.car if k.startswith(name + "_") and not k.endswith("_rubber")))

    def caps(self, sheet, high, finish="chrome", reach=0.05, wipe="chrome", on=None):
        """A small mark on the middle of each wheel in the place of the old one, in a finish that the wheel has already: another would be one more thing to draw per wheel."""
        for name, part in sheet["parts"].items():
            if part["role"] != "wheel" or not match(self.car, f"{name}_*"): continue
            x, y, z = part["pivot"]
            if wipe:
                keep = lambda p: ((p[:, 1] - y) ** 2 + (p[:, 2] - z) ** 2 < reach ** 2)
                trim(self.car, "|".join(f"{name}_{w}" for w in wipe.split("|")), keep)
            if self.level not in ("body", "extra"): continue
            solids.lay(self.car, name, finish, solids.mark(high, 0.0025, 0), "right" if x > 0 else "left", (z, y), flat=True, most=0, lift=0.0005,
                       on=f"{name}_*")


    def helm(self, name="steer_in-chrome"):
        """The mark on the steering wheel, in the place, the size and the slant of the old one."""
        if self.level != "cabin": return
        part = self.car[name]
        label = pieces(part)
        lo, hi, _ = boxes(part, label)
        k = int(np.argmin(hi[:, 0] - lo[:, 0]))
        old = part.v[np.unique(part.f[label == k])]
        middle = (lo[k] + hi[k]) / 2
        a = np.linalg.lstsq(np.c_[old[:, 1] - middle[1], np.ones(len(old))], old[:, 2], rcond=None)[0]
        cut(self.car, name, [lo[k] - 0.0005, hi[k] + 0.0005])
        v, n, f = solids.mark(1.12 * (hi[k] - lo[k])[1], 0.003)
        v[:, 2] -= 0.0015
        add(self.car, *name.split("_"), *solids.place((v, n, f), "tail", (middle[0], middle[1], a[1]), lean=float(np.arctan(-a[0]))), 235)


def tops(shape):
    """Only the faces that look straight out."""
    v, n, f = shape
    keep = n[f][:, :, 2].min(1) > 0.99
    used = np.unique(f[keep])
    to = np.zeros(len(v), int)
    to[used] = np.arange(len(used))
    return v[used], n[used], to[f[keep]]


def front(z, at): return rise(z, at + 0.25, at)


def rear(z, at): return rise(z, at - 0.25, at)


def very_3(w, sheet):
    """The silver wings that fell to the mark on nose and tail are level bars now. A tick in every lamp, a taller slot in the bumper, gills behind the window, a kick in the roof's rear edge."""
    w.cut("chrome", 0.04, 0.78, -1.58, 0.70, 0.90, -1.45, both=True)
    w.cut("chrome", -0.06, 0.77, -1.58, 0.06, 0.90, -1.52)
    w.cut("chrome", -0.74, 0.86, 1.44, 0.74, 0.98, 1.60)
    w.cut("chrome", 0.38, 0.83, 1.53, 0.50, 0.88, 1.57)
    w.cut("drl", 0.41, 0.885, -1.54, 0.53, 0.93, -1.49, both=True)
    w.bend(y=lambda x, y, z: 0.045 * rise(x, 0.62, 0.44) * hill(y, 0.29, 0.325, 0.345, 0.53) * front(z, -1.45)
           + 0.022 * rise(z, 1.18, 1.42) * rise(y, 1.47, 1.53),
           z=lambda x, y, z: 0.035 * rise(z, 1.18, 1.42) * rise(y, 1.46, 1.53))
    w.back("nose", 0.48, 0.26, 0.40, -1.46)
    w.bar("nose", "chrome", [(0.105, 0.868), (0.40, 0.872), (0.685, 0.872)], 0.024, lift=0.004)
    w.bar("nose", "drl", [(0.42, 0.908), (0.52, 0.908)], 0.016)
    w.bar("tail", "chrome", [(0.115, 0.958), (0.40, 0.958), (0.715, 0.954)], 0.024, lift=0.004)
    w.mark("nose", (0, 0.848), 0.105)
    w.mark("tail", (0, 0.935), 0.11)
    w.word(w.title, "tail", (0.40, 0.842), 0.032)
    w.tick("nose", (0.475, 0.812), 0.075, "drl")
    w.tick("tail", (0.625, 0.882), 0.085, "tail")
    w.gills((1.135, 1.375), 0.075)
    w.helm()
    w.caps(sheet, 0.04, wipe="metal")


def very_5(w, sheet):
    """Two brows of light that end before the mark, not a V that runs into it. A tick in every lamp, a level line behind, a deeper mouth, gills on the rear pillar."""
    w.dull("drl", 0.045, 0.62, -2.05, 0.66, 0.87, -1.70, both=True)
    w.cut("drl", 0.49, 0.56, -1.93, 0.64, 0.73, -1.80, both=True)
    w.cut("chrome", -0.06, 0.65, -2.04, 0.06, 0.755, -2.0)
    w.cut("chrome", -0.06, 0.98, 1.84, 0.06, 1.09, 1.88)
    w.cut("tail", 0.03, 0.975, 1.50, 0.745, 1.085, 1.88, both=True)
    w.cut("name_chrome", 0.30, 0.76, 1.83, 0.55, 0.82, 1.90)
    w.bend(y=lambda x, y, z: 0.042 * rise(x, 0.25, 0.06) * hill(y, 0.555, 0.612, 0.625, 0.755) * front(z, -1.75)
           + 0.036 * rise(x, 0.27, 0.07) * hill(y, 0.90, 0.962, 0.97, 1.075) * rear(z, 1.75)
           - 0.028 * rise(x, 0.52, 0.34) * hill(y, 0.22, 0.325, 0.355, 0.45) * front(z, -1.75))
    w.bar("nose", "drl", [(0.245, 0.763), (0.45, 0.805), (0.645, 0.843)], 0.019)
    w.plate("tail", "black", [(0, 1.082), (0.30, 1.082)] + [(x, 1.0 + 0.046 * rise(x, 0.05, 0.25)) for x in (0.30, 0.25, 0.20, 0.15, 0.10, 0.05, 0)])
    w.bar("tail", "tail", [(0.085, 1.064), (0.35, 1.066), (0.68, 1.062)], 0.017)
    w.mark("nose", (0, 0.705), 0.082)
    w.mark("tail", (0, 1.041), 0.066)
    w.word(w.title, "tail", (0.44, 0.792), 0.030, part="name")
    w.tick("nose", (0.600, 0.642), 0.095, "drl")
    w.tick("tail", (0.625, 0.655), 0.072, "tail")
    w.gills((1.31, 1.245), 0.075)
    w.helm()
    w.caps(sheet, 0.036, "cover" if w.level == "extra" else "chrome")
    w.wheels(sheet, sweep(0.30))


def very_6(w, sheet):
    """Brows of light that end before the mark, a tick in every lamp, a mouth that smiles with its corners, a level line behind, a sill that climbs, a kick in the spoiler."""
    w.cut("drl", 0.04, 0.64, -2.13, 0.77, 0.89, -1.70, both=True)
    w.cut("drl", 0.49, 0.55, -2.02, 0.71, 0.59, -1.90, both=True)
    w.cut("chrome|rim", -0.06, 0.66, -2.14, 0.06, 0.77, -2.07)
    w.cut("chrome|rim", -0.06, 1.0, 2.02, 0.06, 1.09, 2.06)
    w.cut("tail", 0.04, 0.975, 1.95, 0.59, 1.11, 2.06, both=True)
    w.cut("letters", 0.33, 0.70, 2.0, 0.49, 0.76, 2.06)
    spoiler = lambda y, z: rise(z, 1.50, 1.72) * rise(y + 0.55 * (z - 1.62) - 1.45, 0.005, 0.04)
    w.bend(y=lambda x, y, z: 0.045 * rise(x, 0.26, 0.06) * hill(y, 0.56, 0.628, 0.645, 0.785) * front(z, -1.85)
           + 0.046 * rise(x, 0.27, 0.07) * hill(y, 0.86, 0.95, 0.965, 1.095) * rear(z, 1.9)
           + 0.028 * hill(x, 0.22, 0.38, 0.44, 0.60) * hill(y, 0.28, 0.42, 0.46, 0.58) * front(z, -1.85)
           + 0.040 * hill(y, 0.28, 0.40, 0.48, 0.70) * hill(z, -0.6, 0.45, 0.75, 1.02) * rise(x, 0.6, 0.75)
           + 0.026 * spoiler(y, z) * rise(x, 0.66, 0.40), z=lambda x, y, z: 0.040 * spoiler(y, z) * rise(x, 0.66, 0.40))
    w.bar("nose", "drl", [(0.235, 0.768), (0.48, 0.798), (0.755, 0.851)], 0.014)
    w.plate("tail", "black", [(0, 1.115), (0.31, 1.115)] + [(x, 0.974 + 0.096 * rise(x, 0.03, 0.25)) for x in (0.31, 0.25, 0.20, 0.15, 0.10, 0.05, 0)])
    w.bar("tail", "tail", [(0.085, 1.098), (0.33, 1.099), (0.58, 1.097)], 0.013)
    w.mark("nose", (0, 0.725), 0.085)
    w.mark("tail", (0, 1.055), 0.082)
    w.wash(0.28, 0.66, 1.95, 0.56, 0.78, 2.1)
    w.word(w.title, "tail", (0.41, 0.730), 0.032, finish="letters")
    w.tick("nose", (0.655, 0.620), 0.105, "drl")
    w.tick("tail", (0.675, 0.845), 0.085, "tail")
    w.gills((1.27, 1.285), 0.07)
    w.caps(sheet, 0.034, "rim", wipe="")
    w.wheels(sheet, sweep(0.30))


def very_7(w, sheet):
    """Brows of light that end before the mark, a tick in place of the hook in every lamp, a level line behind, gills on the black pillar, a sill that climbs, leaning spokes."""
    w.cut("drl", 0.04, 0.64, -2.21, 0.82, 0.85, -1.80, both=True)
    w.cut("drl", 0.54, 0.56, -2.10, 0.81, 0.77, -1.88, both=True)
    w.cut("chrome", -0.06, 0.65, -2.25, 0.06, 0.77, -2.20)
    w.cut("chrome", -0.07, 0.94, 2.25, 0.07, 1.05, 2.29)
    w.cut("chrome", 0.35, 0.71, 2.13, 0.48, 0.76, 2.18)
    w.cut("tail", 0.03, 0.925, 2.14, 0.60, 1.07, 2.30, both=True)
    w.bend(y=lambda x, y, z: 0.040 * rise(x, 0.24, 0.07) * hill(y, 0.585, 0.630, 0.645, 0.775) * front(z, -1.9)
           + 0.046 * rise(x, 0.26, 0.08) * hill(y, 0.858, 0.908, 0.92, 1.055) * rear(z, 2.05)
           + 0.040 * hill(y, 0.27, 0.40, 0.48, 0.70) * hill(z, -0.6, 0.45, 0.75, 1.02) * rise(x, 0.6, 0.75))
    w.bar("nose", "drl", [(0.235, 0.769), (0.50, 0.797), (0.80, 0.833)], 0.018)
    w.plate("tail", "black", [(0, 1.072), (0.26, 1.070)] + [(x, 0.953 + 0.090 * rise(x, 0.07, 0.25)) for x in (0.26, 0.23, 0.20, 0.17, 0.14, 0.11, 0.07, 0)])
    w.bar("tail", "tail", [(0.085, 1.056), (0.33, 1.056), (0.59, 1.050)], 0.016)
    w.mark("nose", (0, 0.722), 0.082)
    w.mark("tail", (0, 1.012), 0.085)
    w.wash(0.30, 0.68, 2.0, 0.56, 0.78, 2.2)
    w.word(w.title, "tail", (0.415, 0.738), 0.029)
    w.tick("nose", (0.610, 0.628), 0.088, "drl")
    w.tick("tail", (0.772, 0.852), 0.060, "tail")
    w.gills((1.435, 1.335), 0.055)
    w.helm()
    w.caps(sheet, 0.040)
    w.wheels(sheet, sweep(0.30))


def very_8(w, sheet):
    """Was a V of light into which everything fell. Now a level line, a tick in every lamp, a wide mouth, gills on the rear pillar and a kick in the spoiler."""
    w.cut("chrome|drl", -0.49, 0.78, -2.33, 0.49, 0.92, -2.15)                 # the V of light and the mark between
    w.cut("smoked", -0.06, 0.77, -2.33, 0.06, 0.89, -2.28)
    w.cut("drl", 0.50, 0.73, -2.20, 0.75, 0.83, -2.05, both=True)               # the hooks in the lamps
    if not w.light: w.cut("black", -0.105, 0.30, -2.32, 0.105, 0.515, -2.28)    # the wedge in the mouth, which closes the light copies
    w.cut("chrome", -0.07, 0.99, 2.38, 0.07, 1.13, 2.43)                        # behind: the mark and the names
    w.cut("chrome", -0.30, 0.87, 2.37, 0.30, 0.94, 2.43)
    w.cut("chrome", 0.40, 0.71, 2.35, 0.60, 0.78, 2.42)
    w.cut("tail", 0.038, 0.99, 2.30, 0.686, 1.132, 2.405, both=True)            # and the other V of light
    # The black plates behind the marks no longer hang down like beards.
    w.bend(y=lambda x, y, z: 0.070 * rise(x, 0.26, 0.05) * hill(y, 0.56, 0.74, 0.76, 0.92) * rise(z, -1.9, -2.15)
           + 0.052 * rise(x, 0.36, 0.10) * hill(y, 0.84, 0.97, 0.99, 1.125) * rise(z, 2.1, 2.3))
    spoiler = lambda y, z: rise(z, 1.72, 1.96) * rise(y + 0.516 * (z - 1.75) - 1.49, 0.005, 0.05)                                     # all above the rear screen
    w.bend(y=lambda x, y, z: 0.040 * hill(x, 0.28, 0.48, 0.55, 0.74) * hill(y, 0.37, 0.47, 0.50, 0.63) * rise(z, -1.85, -2.05)        # the corners of the mouth go up
           + 0.014 * hill(x, 0.28, 0.45, 0.46, 0.60) * rise(y, 0.90, 0.98) * hill(z, -2.1, -1.8, -1.45, -1.15)        # two ridges on the bonnet
           + 0.045 * hill(y, 0.28, 0.40, 0.43, 0.64) * hill(z, -0.7, 0.45, 0.80, 1.15) * rise(x, 0.6, 0.8)                            # the sill climbs to the rear
           + 0.035 * spoiler(y, z),
           z=lambda x, y, z: 0.050 * spoiler(y, z))
    w.plate("tail", "black", [(0, 1.126), (0.28, 1.126), (0.56, 1.121)] + [(x, 1.021 + 0.036 * rise(x, 0.07, 0.26) - 0.028 * rise(x, 0.36, 0.56))
                                                                            for x in (0.56, 0.48, 0.41, 0.33, 0.25, 0.20, 0.15, 0.10, 0)])
    w.mark("nose", (0, 0.842), 0.075)
    w.mark("tail", (0, 1.072), 0.085)
    w.bar("nose", "drl", [(0.10, 0.862), (0.30, 0.873), (0.47, 0.896)], 0.012)
    w.bar("tail", "tail", [(0.075, 1.103), (0.35, 1.104), (0.58, 1.098)], 0.012)
    w.wash(-0.34, 0.84, 2.3, 0.34, 0.96, 2.45)
    w.wash(0.36, 0.68, 2.3, 0.66, 0.80, 2.45)
    w.word("VERYFAST", "tail", (0, 0.89), 0.034)
    w.word(w.title, "tail", (0.50, 0.725), 0.032)
    w.tick("nose", (0.625, 0.785), 0.10, "drl")
    w.tick("tail", (0.70, 1.055), 0.075, "tail", on="lens|black|smoked|tail")
    w.gills((1.76, 1.235), 0.075)
    w.helm()
    w.caps(sheet, 0.034)
    w.wheels(sheet, sweep(0.36))


def very_9(w, sheet):
    """No silver collar any more: a level line above an open mouth, a tick in every lamp, the mark on the third pillar too, a kick in the spoiler, leaning spokes."""
    w.cut("drl", 0.02, 0.82, -2.41, 0.49, 0.965, -2.34, both=True)
    w.cut("chrome", 0.005, 0.81, -2.41, 0.49, 0.97, -2.34, both=True)
    w.cut("chrome", -0.06, 0.83, -2.41, 0.06, 0.95, -2.38)
    w.cut("chrome", -0.06, 1.02, 2.57, 0.06, 1.14, 2.62)
    w.dull("tail", 0.12, 1.005, 2.14, 0.89, 1.15, 2.61, both=True, into="lampred")
    w.cut("badge", 0.49, 0.72, 2.48, 0.65, 0.78, 2.53)
    w.cut("chrome", 0.74, 1.37, 1.38, 0.79, 1.43, 1.45, both=True)
    spoiler = lambda y, z: rise(z, 2.05, 2.40) * rise(y, 1.50, 1.535)
    w.bend(y=lambda x, y, z: 0.058 * rise(x, 0.50, 0.02) * hill(y, 0.665, 0.762, 0.79, 0.95) * front(z, -2.1)
           + 0.042 * rise(x, 0.36, 0.10) * hill(y, 0.91, 1.0, 1.015, 1.135) * rear(z, 2.3)
           + 0.030 * spoiler(y, z), z=lambda x, y, z: 0.040 * spoiler(y, z))
    w.bar("nose", "drl", [(0.095, 0.952), (0.28, 0.956), (0.475, 0.957)], 0.014)
    w.plate("tail", "lampred", [(0, 1.146), (0.48, 1.146)] + [(x, 1.040 + 0.030 * rise(x, 0.08, 0.34)) for x in (0.48, 0.40, 0.33, 0.26, 0.20, 0.10, 0)])
    w.bar("tail", "tail", [(0.085, 1.128), (0.30, 1.129), (0.60, 1.126)], 0.014)
    w.mark("nose", (0, 0.905), 0.085)
    w.mark("tail", (0, 1.097), 0.080)
    w.wash(0.42, 0.69, 2.4, 0.70, 0.80, 2.55)
    w.word(w.title, "tail", (0.56, 0.752), 0.038, finish="badge")
    w.tick("nose", (0.655, 0.915), 0.070, "drl")
    w.tick("tail", (0.755, 1.105), 0.070, "tail")
    for side in ("left", "right"): w.mark(side, (1.43, 1.402), 0.045)
    w.caps(sheet, 0.036)
    w.wheels(sheet, sweep(0.30))


def very_34(w, sheet):
    """The chrome V over the whole nose is a level brow on each side. A tick in the round lamps, a level line behind, gills on the rear pillar, a kick in the spoiler, leaning spokes."""
    w.cut("chrome", -0.06, 0.70, -2.13, 0.06, 0.82, -2.085)
    w.dull("chrome", -0.78, 0.70, -2.13, 0.78, 0.90, -1.60)
    w.dull("drl", 0.12, 0.77, -2.07, 0.81, 0.90, -1.60, both=True)
    w.cut("chrome", 0.50, 0.66, -1.99, 0.63, 0.71, -1.89, both=True)
    w.cut("chrome", -0.06, 0.99, 2.06, 0.06, 1.10, 2.10)
    w.dull("tail", 0.06, 1.03, 1.94, 0.56, 1.12, 2.09, both=True)
    spoiler = lambda y, z: rise(z, 1.42, 1.66) * rise(y + 0.5 * (z - 1.55) - 1.445, 0.005, 0.04)
    w.bend(y=lambda x, y, z: 0.030 * spoiler(y, z)
           + 0.040 * rise(x, 0.30, 0.08) * hill(y, 0.90, 0.995, 1.01, 1.12) * rear(z, 1.9)
           + 0.050 * hill(y, 0.30, 0.44, 0.58, 0.80) * hill(z, -0.5, 0.45, 0.62, 0.95) * rise(x, 0.6, 0.75),
           z=lambda x, y, z: 0.040 * spoiler(y, z))
    w.bar("nose", "chrome", [(0.235, 0.806), (0.50, 0.832), (0.775, 0.879)], 0.016, lift=0.002)
    w.bar("nose", "drl", [(0.235, 0.790), (0.50, 0.815), (0.765, 0.860)], 0.014)
    w.bar("tail", "tail", [(0.085, 1.098), (0.30, 1.103), (0.54, 1.098)], 0.016)
    w.mark("nose", (0, 0.775), 0.088)
    w.mark("tail", (0, 1.058), 0.088)
    w.word(w.title, "tail", (0.43, 0.745), 0.030)
    w.tick("nose", (0.60, 0.692), 0.085, "drl")
    w.tick("tail", (0.685, 1.065), 0.075, "tail")
    w.gills((1.60, 1.255), 0.085)
    w.caps(sheet, 0.034, "cutrim", wipe="")
    w.wheels(sheet, sweep(0.28))


def longio(w, sheet):
    """A level line of light in front and behind, a tick in the upright lamps, a mouth with lifted corners, broad gills on the long rear pillar, a kick in the spoiler, straighter blades in the wheels."""
    w.cut("drl", 0.02, 0.75, -2.29, 0.44, 0.86, -2.20, both=True)
    w.cut("chrome", -0.06, 0.75, -2.30, 0.06, 0.865, -2.25)
    w.cut("chrome", -0.06, 1.015, 2.33, 0.06, 1.135, 2.39)
    w.cut("tail", -0.01, 1.02, 2.29, 0.61, 1.115, 2.38, both=True)
    w.cut("name_chrome", 0.25, 0.72, 2.32, 0.62, 0.79, 2.41)
    spoiler = lambda y, z: rise(z, 2.06, 2.24) * rise(y, 1.50, 1.54)
    w.bend(y=lambda x, y, z: 0.040 * rise(x, 0.20, 0.06) * hill(y, 0.665, 0.742, 0.758, 0.862) * front(z, -2.0)
           + 0.034 * hill(x, 0.28, 0.48, 0.54, 0.72) * hill(y, 0.36, 0.52, 0.58, 0.72) * front(z, -1.95)
           + 0.024 * spoiler(y, z), z=lambda x, y, z: 0.040 * spoiler(y, z))
    w.bar("nose", "drl", [(0.085, 0.838), (0.26, 0.840), (0.43, 0.849)], 0.012)
    w.bar("tail", "tail", [(0.085, 1.105), (0.33, 1.105), (0.60, 1.100)], 0.014)
    w.mark("nose", (0, 0.815), 0.072)
    w.mark("tail", (0, 1.072), 0.095)
    w.wash(0.22, 0.69, 2.28, 0.66, 0.81, 2.42)
    w.word(w.title, "tail", (0.44, 0.750), 0.032, part="name")
    w.tick("nose", (0.805, 0.725), 0.078, "drl")
    w.tick("tail", (0.535, 1.050), 0.060, "tail")
    w.gills((1.93, 1.40), 0.13)
    w.caps(sheet, 0.040)
    w.wheels(sheet, sweep(-0.25))


def tinyo(w, sheet):
    """The silver wings on nose and tail are short level bars. A tick in the round lamps, a bumper with lifted corners, gills behind the front wheel, a longer roof edge."""
    w.cut("chrome", 0.01, 0.755, -1.47, 0.44, 0.89, -1.39, both=True)
    w.cut("chrome", -0.06, 0.76, -1.47, 0.06, 0.88, -1.42)
    w.cut("chrome", -0.44, 0.86, 1.46, 0.44, 0.97, 1.54)
    w.cut("drl", 0.45, 0.78, -1.40, 0.57, 0.88, -1.33, both=True)
    w.cut("name_chrome", 0.15, 0.87, 1.48, 0.41, 0.92, 1.52)
    spoiler = lambda y, z: rise(z, 1.28, 1.48) * rise(y, 1.46, 1.50)
    w.bend(y=lambda x, y, z: 0.040 * hill(x, 0.16, 0.36, 0.42, 0.60) * hill(y, 0.40, 0.51, 0.56, 0.70) * front(z, -1.2)
           + 0.022 * spoiler(y, z), z=lambda x, y, z: 0.030 * spoiler(y, z))
    w.back("nose", 0.46, 0.83, 0.90, -1.37)
    w.bar("nose", "chrome", [(0.105, 0.822), (0.25, 0.824), (0.40, 0.824)], 0.022, lift=0.003)
    w.bar("tail", "chrome", [(0.115, 0.945), (0.25, 0.945), (0.43, 0.945)], 0.022, lift=0.003)
    w.mark("nose", (0, 0.808), 0.095)
    w.mark("tail", (0, 0.930), 0.095)
    w.word(w.title, "tail", (0.285, 0.882), 0.028, part="name")
    w.tick("nose", (0.52, 0.790), 0.090, "drl")
    w.tick("tail", (0.515, 1.030), 0.068, "tail")
    w.gills((-0.90, 0.800), 0.070)
    w.caps(sheet, 0.023, "rimdark", wipe="")


def ez_van(w, sheet):
    """Short thick lines of light in place of the thin one from lamp to lamp, a tick in every lamp, a bumper with lifted corners, three broad gills pressed on the load bay."""
    w.cut("chrome", -0.07, 0.83, -1.82, 0.07, 0.96, -1.76)
    w.cut("chrome", -0.07, 1.01, 1.90, 0.07, 1.13, 1.95)
    w.cut("drl", 0.04, 0.90, -1.80, 0.75, 0.96, -1.65, both=True)
    w.cut("name_chrome", 0.46, 0.50, 1.86, 0.65, 0.58, 1.93)
    w.bend(y=lambda x, y, z: 0.050 * hill(x, 0.22, 0.48, 0.58, 0.80) * hill(y, 0.48, 0.60, 0.65, 0.82) * front(z, -1.5))
    w.bar("nose", "black", [(0.098, 0.917), (0.28, 0.918), (0.482, 0.922)], 0.040, lift=0.0)
    w.bar("nose", "drl", [(0.11, 0.917), (0.28, 0.918), (0.47, 0.922)], 0.020, lift=0.003)
    w.mark("nose", (0, 0.900), 0.115)
    w.mark("tail", (0, 1.075), 0.115)
    w.wash(0.40, 0.45, 1.8, 0.70, 0.62, 1.95)
    w.word(w.title, "tail", (0.545, 0.538), 0.036, part="name")
    w.tick("nose", (0.655, 0.888), 0.085, "drl")
    w.tick("tail", (0.742, 1.045), 0.066, "tail")
    w.gills((0.95, 1.43), 0.20, finish="black")
    w.caps(sheet, 0.023, "steel", wipe="")


def very_bus(w, sheet):
    """The same lime and black, drawn anew. The green wedge behind the front door is combed into three lines of wind, three more fly between the wheels, and the blue zigzag round the windows is gone: only the line under the roof is blue. VERYBUS stands large on the roof's edge. In front two level lines of light end before the mark, a tick shines beside the round lamps, and the bumper lifts the corners of its mouth. Behind, a level red line, a tick in every lamp."""
    flank = lambda p: (np.abs(p[:, 0]) > 1.05) & (p[:, 1] < 2.06) & (p[:, 2] > -4.75) & (p[:, 2] < 5.2)
    nose = lambda p: (p[:, 2] < -4.5) & (p[:, 1] < 1.25)
    for name in match(w.car, "*_stripe"): repaint(w.car, name, lambda p: flank(p) | nose(p), name.replace("_stripe", "_black"))
    w.cut("chrome|gap", 1.20, 2.44, -3.40, 1.26, 2.85, -3.0, both=True, into="paint")
    w.cut("chrome", -0.16, 0.76, -5.10, 0.16, 1.07, -4.60)
    w.cut("chrome|gap", -0.12, 1.50, 5.40, 0.12, 1.70, 5.60)
    w.cut("white", -0.45, 2.17, 5.40, 0.45, 2.28, 5.60, into="tint")
    w.cut("paint|gap", 0.62, 0.70, 5.43, 0.96, 0.78, 5.47)
    w.wash(-1.40, 2.28, -4.0, 1.40, 2.90, -3.0)
    w.wash(0.55, 0.66, 5.30, 1.03, 0.82, 5.60)
    w.wash(-0.20, 0.74, -5.10, 0.20, 1.10, -4.60)
    w.bend(off=0.006, y=lambda x, y, z: 0.085 * hill(x, 0.45, 0.82, 0.92, 1.18) * hill(y, 0.22, 0.38, 0.44, 0.66) * front(z, -4.5))
    edge = lambda z, by: 1.97 - by + 0.60 * (z + 3.05)
    for by, back in ((0.20, -2.72), (0.44, -2.80)):
        w.film([(-3.40, edge(-3.40, by)), (-3.37, edge(-3.37, by + 0.075)), (back, edge(back, by + 0.075)), (back, edge(back, by))], "black")
    w.winds(-1.86, 0.86, (3.3, 2.3, 1.3), 0.095, 0.165, "paint", ("left",))
    w.winds(-1.86, 0.86, (0.98, 0.72, 0.46), 0.095, 0.165, "paint", ("right",))
    w.winds(0.92, 0.86, (1.10, 0.75, 0.40), 0.095, 0.165, "paint", ("right",))
    if w.level != "far":
        for side in ("left", "right"): w.lay("white", solids.word("VERYBUS", 0.185, 0.0, sides=False, coarse=0.04 if w.light else 0.0), side, (-0.55, 2.70), most=0.10, lift=0.004)
    for side in ("left", "right"): w.mark(side, (-3.21, 2.66), 0.30)
    w.mark("nose", (0, 0.925), 0.21)
    w.mark("tail", (0, 1.615), 0.155)
    w.bar("nose", "drl", [(0.20, 0.985), (0.52, 0.985), (0.84, 0.990)], 0.026, most=0.15)
    w.tick("nose", (0.77, 0.875), 0.105, "drl")
    w.bar("tail", "tail", [(0.16, 1.590), (0.55, 1.590), (1.02, 1.590)], 0.026, most=0.15)
    w.tick("tail", (1.085, 1.235), 0.060, "tail")
    w.word("VERYBUS", "tail", (0, 2.245), 0.085, finish="white", on="tint")
    w.word("VERYGREEN", "tail", (0.68, 0.740), 0.046, finish="paint")


RECIPES = {"vinfast_vf3": very_3, "vinfast_vf5": very_5, "vinfast_vf6": very_6, "vinfast_vf7": very_7, "vinfast_vf8": very_8, "vinfast_vf9": very_9,
           "vinfast_vfe34": very_34, "vinfast_limo": longio, "vinfast_minio": tinyo, "vinfast_ecvan": ez_van, "vinfast_vinbus": very_bus}


# The name of the taxi firm in the place of the longest blank stripe: the stripe's part, where the middle of the word comes (along, up), how high the capitals are, and what the word lies on.
FIRM = {"vinfast_vfe34_taxi": [("body", None, (0.390, 0.823), 0.027, "body_paint")],
        "vinfast_limo_taxi": [("door-r{}", (0.70, 0.95), (0.675, 0.812), 0.062, "door-r{}_paint")],
        "vinfast_minio_taxi": [("body", (0.70, 0.90), (0.800, 0.833), 0.038, "body_paint")]}


def firm(work, old):
    for part, stripe, at, high, on in FIRM.get(old, ()):
        for side, letter, x in (("left", "l", -1), ("right", "r", 1)):
            name = part.format(letter)
            if stripe: cut(work.car, name + "_decal", [(-2 if x < 0 else 0, stripe[0], 0.3), (0 if x < 0 else 2, stripe[1], 1.03)])
            solids.lay(work.whole.car, name, "decal", solids.word("VERYGREEN", high, 0.0, sides=False), side, at, into=work.car, flat=True, most=0.05,
                       lift=0.0015 if stripe else 0.009, on=on.format(letter))


def make(source, out, old, new, ids):
    """One vehicle. Another paint of a model (a taxi) has only its own small parts and its own light copies, and takes the rest from its base."""
    sheet = carry.sheet_of(source, ids)
    base = next((k for k, v in ids.items() if v == sheet.get("base")), None)
    recipe = RECIPES.get(base or old)
    carry.copy(source, out, leave=("sheet.json", "README.md", "CREDITS.md") + (tuple(f"{l}.glb.bin" for l in LEVELS) if recipe else ()))
    if recipe:
        title, whole, whole_sheet = name_of(old)["short"], None, sheet
        if base:
            whole_sheet = carry.sheet_of(source.parent / base, ids)
            whole = Work(read(source.parent / base / "body.glb.bin"), "body", title=name_of(base)["short"])
            recipe(whole, whole_sheet)
        for level in LEVELS:
            file = source / f"{level}.glb.bin"
            if not file.exists(): continue
            work = Work(read(file), level, whole, title, sheet.get("without", ()))
            if level == "body": whole = work
            before = triangles(work.car)
            recipe(work, whole_sheet)
            if level == "extra": firm(work, old)
            write(work.car, out / file.name)
            after = triangles(work.car)
            print(f"  {new} {level}: {before} -> {after} triangles ({100 * (after / before - 1):+.1f} %)")
    carry.save_sheet(sheet, out)
    carry.pages(source, out, old, new, "VeryFast " + name_of(old)["en"], [recipe.__doc__.strip()] if recipe else ["Not altered yet but for its name."])
