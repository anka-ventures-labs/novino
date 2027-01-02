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
from mesh import Skin, add, bend, boxes, cut, match, pieces, read, trim, triangles, unit, write

LEVELS = ("body", "mid", "far", "cabin", "extra")
# An open tick for lamps: corners of its middle line for a height of 1, without the wind of the mark.
TICK = np.array([(-0.50, 0.02), (-0.17, -0.5), (0.58, 0.5)])


def rise(t, a, b):
    """0 up to a, 1 from b on, smooth between. With a > b it falls instead."""
    s = np.clip((t - a) / (b - a), 0.0, 1.0)
    return s * s * s * (s * (s * 6 - 15) + 10)


def hill(t, a, b, c, d): return rise(t, a, b) * rise(t, d, c)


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
    def __init__(self, car, level, whole=None):
        self.car, self.level, self.whole = car, level, whole
        self.b = "far" if any(k.startswith("far_") for k in car) else "body"
        self.light = level in ("mid", "far")

    def names(self, pattern): return "|".join(p if "_" in p else f"{self.b}_{p}" for p in pattern.split("|"))

    def cut(self, pattern, *box, both=False, when=None):
        """Takes out pieces of these finishes that lie in the box x0, y0, z0, x1, y1, z1. In a light copy pieces have grown together there, so it goes by faces."""
        n = 0
        for lo, hi in [(box[:3], box[3:])] + ([((-box[3], *box[1:3]), (-box[0], *box[4:]))] if both else []):
            if self.light:
                lo_, hi_ = np.array(lo) - 0.004, np.array(hi) + 0.004
                n += trim(self.car, self.names(pattern), lambda p: ((p >= lo_) & (p <= hi_)).all(1))
            else: n += cut(self.car, self.names(pattern), [lo, hi], when)
        return n

    def bend(self, **how): bend(self.car, shift(**how))

    def lay(self, finish, shape, side, at, **how):
        if self.level in ("cabin", "extra") and not how.pop("here", False): return
        how.pop("here", None)
        if self.light:
            how.update(most=0, flat=True)
            how["lift"] = max(how.get("lift", 0), 0.003)
        how["on"] = self.names(how.get("on", "paint|black|gloss|trim|smoke|smoked|lens|tint|face|grille|piano|pillar|satin|lampred|bed|rearscreen|chrome|silver|within|seam|stripe|decal|skirt|white"))
        solids.lay(self.car, self.b, finish, shape, side, at, **how)

    def mark(self, side, at, high, finish="chrome", **how):
        """The mark of VeryFast. A light copy has it flat: eleven faces."""
        shape = solids.mark(high, 0.0 if self.light else 0.006, 0) if self.light else solids.mark(high, 0.006)
        if self.light: shape = tops(shape)
        self.lay(finish, shape, side, at, flat=True, most=0, **how)

    def word(self, text, side, at, high, finish="chrome", **how):
        """A name in raised letters. From where light copies stand nobody can read it."""
        if self.light: return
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
            self.lay(finish, shape, side, middle, **{"lift": 0.0008, **how})

    def wheels(self, sheet, turn):
        """`turn(r, angle)` moves everything inside the tyre round the hub: r is 0 at the middle and 1 at the edge of the rim, `angle` grows the way the wheel rolls forward."""
        for name, part in sheet["parts"].items():
            if part["role"] != "wheel": continue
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
        """A small mark on the middle of each wheel in the place of the old one."""
        for name, part in sheet["parts"].items():
            if part["role"] != "wheel" or not match(self.car, f"{name}_*"): continue
            x, y, z = part["pivot"]
            if wipe:
                keep = lambda p: ((p[:, 1] - y) ** 2 + (p[:, 2] - z) ** 2 < reach ** 2)
                trim(self.car, "|".join(f"{name}_{w}" for w in wipe.split("|")), keep)
            if self.level != "body": continue
            solids.lay(self.car, name, finish, solids.mark(high, 0.0025, 0), "right" if x > 0 else "left", (z, y), flat=True, most=0, lift=0.0005,
                       on=f"{name}_*")


def tops(shape):
    """Only the faces that look straight out."""
    v, n, f = shape
    keep = n[f][:, :, 2].min(1) > 0.99
    used = np.unique(f[keep])
    to = np.zeros(len(v), int)
    to[used] = np.arange(len(used))
    return v[used], n[used], to[f[keep]]


def very_8(w, sheet):
    w.cut("chrome|drl", -0.49, 0.78, -2.33, 0.49, 0.92, -2.15)                 # the V of light and the mark between
    w.cut("smoked", -0.06, 0.77, -2.33, 0.06, 0.89, -2.28)
    w.cut("chrome", -0.07, 0.99, 2.38, 0.07, 1.13, 2.43)                        # the same behind, and the name
    w.cut("chrome", -0.30, 0.87, 2.37, 0.30, 0.94, 2.43)
    w.cut("chrome", 0.40, 0.71, 2.35, 0.60, 0.78, 2.42)
    # The plate behind the mark no longer hangs down like a beard.
    w.bend(y=lambda x, y, z: 0.075 * rise(x, 0.26, 0.05) * hill(y, 0.56, 0.74, 0.76, 0.90) * rise(z, -1.9, -2.15))
    w.mark("nose", (0, 0.842), 0.075)
    w.mark("tail", (0, 1.06), 0.10)
    w.bar("nose", "drl", [(0.10, 0.868), (0.30, 0.880), (0.47, 0.905)], 0.012)
    w.word("VERYFAST", "tail", (0, 0.89), 0.034)
    w.word("VERY 8", "tail", (0.50, 0.725), 0.032)
    w.tick("nose", (0.625, 0.785), 0.10, "drl")
    w.caps(sheet, 0.034)
    w.wheels(sheet, lambda r, a: 0.34 * rise(r, 0.18, 0.80))


RECIPES = {"vinfast_vf8": very_8}


def make(source, out, old, new, ids):
    sheet = carry.sheet_of(source, ids)
    recipe = RECIPES.get(old)
    said = ["Not altered yet but for its name."]
    if recipe is None: carry.copy(source, out, leave=("sheet.json", "README.md", "CREDITS.md"))
    else:
        carry.copy(source, out, leave=("sheet.json", "README.md", "CREDITS.md") + tuple(f"{l}.glb.bin" for l in LEVELS))
        said = []
        for level in LEVELS:
            file = source / f"{level}.glb.bin"
            if not file.exists(): continue
            work = Work(read(file), level)
            before = triangles(work.car)
            recipe(work, sheet)
            write(work.car, out / file.name)
            after = triangles(work.car)
            print(f"  {new} {level}: {before} -> {after} triangles ({100 * (after / before - 1):+.1f} %)")
    carry.save_sheet(sheet, out)
    carry.pages(source, out, old, new, "VeryFast " + name_of(old)["en"], said)
