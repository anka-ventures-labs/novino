"""The five scooters of VeryFast, made from the engine's own models: new badges, new lamps, and a shape that is no longer that of any real machine (OR-23).

build.py calls `make` for each row of `bikes` in game/data/novino/vehicles.json. What is different on each is told in docs/ALTERED_SCOOTERS.md, and stands as numbers at the end of this file.

How: each model has a list of smooth shifts (bike_shapes.py). The whole body, the richer copy and the light copy are bent by the same ones, so they agree. Where a bend is finer than the
faces of the nearest copy, these are cut first (`refine`). Old badges are separate pieces and go; new ones are laid on the bent skin (bike_solids.py). The parts, pivots and riders of the
sheet stay as they are, and nothing near grips, seat, footboard, axles or stands moves.
"""
import os
import shutil
from pathlib import Path

import numpy as np

import bike_shapes as s
import carry
import mesh
from bike_solids import Drawing, Fit, Flat, Frame, Skin, disc, divide, mark, stroke, word
from bike_thin import thin
from build import name_of

HERE = Path(__file__).resolve().parent
# What build.py must look at, besides what all vehicles need, to know whether a scooter has to be made anew.
NEEDS = ["bike_shapes.py", "bike_solids.py", "bike_thin.py", "draw_letters.py", "bike_name.png.bin"]
# No copy may have more faces than this, in parts of what it had.
MORE = 1.03
DRAFT = bool(os.environ.get("DRAFT"))
LEVELS = ("body", "mid", "far")
# How far a face may lie off the bent surface before it is cut, in metres. What mirrors needs the least, what nobody looks at the most.
OFF = {"paint": 0.0011, "panel": 0.0011, "sill": 0.0010, "chrome": 0.0008, "satin": 0.0008, "silver": 0.0010, "gloss": 0.0012, "lens": 0.0010, "rim": 0.0026}
RIGHT, LEFT, UP = (1, 0, 0), (-1, 0, 0), (0, 1, 0)


def far(pattern):
    """The same parts in the copies for a distance, where all but the wheels are one."""
    return "|".join(one if one.startswith(("wheel", "*")) else "far_" + one.split("_", 1)[1] for one in pattern.split("|"))


# ---- cutting and sorting faces

def _order(v, e):
    """Each edge in one direction, whoever asks: by the places of its ends."""
    a, b = v[e[:, 0]], v[e[:, 1]]
    d = a - b
    first = np.where(d[:, 0] != 0, d[:, 0], np.where(d[:, 1] != 0, d[:, 1], d[:, 2]))
    return np.where((first > 0)[:, None], e[:, ::-1], e)


def split(part, choose):
    """Cuts edges of a part: `choose(a, b)` gets their ends and gives the share of the way at which to cut, or not a number. Two parts with the same edge get the same corner."""
    f = part.f
    e, back = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0, return_inverse=True)
    e = _order(part.v, e)
    t = choose(part.v[e[:, 0]], part.v[e[:, 1]])
    cut = np.isfinite(t)
    if not cut.any(): return 0
    new = np.full(len(e), -1)
    new[cut] = len(part.v) + np.arange(cut.sum())
    for key, a in part.at.items():
        x = a.astype(float)
        more = x[e[cut, 0]] + (x[e[cut, 1]] - x[e[cut, 0]]) * t[cut, None]
        if key == "NORMAL": more = mesh.unit(more)
        part.at[key] = np.concatenate([a, np.round(more).astype(np.uint8) if key == "COLOR_0" else more])
    part.f = divide(f, new[back.reshape(3, -1).T])
    return int(cut.sum())


def slopes(shift, p, h=1e-4):
    return np.stack([(shift(p + e) - shift(p - e)) / (2 * h) for e in np.eye(3) * h], 2)


def refine(part, shift, off=0.0008, least=0.008, rounds=6, turn=9.0):
    """Cuts edges in half until the bent ones lie within `off` of the bent surface, and until the surface turns by less than `turn` (a share, 0.1 is 6 degrees) from one end to the other."""
    for _ in range(rounds):
        def choose(a, b):
            long = np.linalg.norm(b - a, axis=1)
            t = np.full(len(a), np.nan)
            i = np.flatnonzero(long > least)
            da, db = shift(a[i]), shift(b[i])
            bad = np.zeros(len(i))
            for k in (0.25, 0.5, 0.75):
                bad = np.maximum(bad, np.linalg.norm(shift(a[i] + (b[i] - a[i]) * k) - da - (db - da) * k, axis=1))
            bad = bad > off
            if turn < 9 and len(i):
                j = np.flatnonzero(~bad & (long[i] > 0.011) & (np.maximum(np.abs(da).max(1), np.abs(db).max(1)) > 1e-5))
                if len(j): bad[j] = np.sqrt(((slopes(shift, a[i[j]]) - slopes(shift, b[i[j]])) ** 2).sum((1, 2))) > turn
            t[i[bad]] = 0.5
            return t
        if not split(part, choose): break


def slice_at(part, point, normal):
    """Cuts all faces along a plane."""
    point, normal = np.array(point, float), np.array(normal, float)

    def choose(a, b):
        x, y = (a - point) @ normal, (b - point) @ normal
        over = (np.minimum(x, y) < -1e-6) & (np.maximum(x, y) > 1e-6)
        with np.errstate(all="ignore"): return np.where(over, x / (x - y), np.nan)
    split(part, choose)


def within(box, by=0.0):
    lo, hi = np.array(box[0], float) - by, np.array(box[1], float) + by
    return lambda p: ((p >= lo) & (p <= hi)).all(-1)


def move(car, name, to, which):
    """These faces go to another finish."""
    a, b = car[name], car[to]
    part = mesh.tidy(mesh.Part(dict(a.at), a.f[which]))
    at = {}
    for key, x in b.at.items():
        more = part.at.get(key)
        if more is None: more = np.zeros((len(part.v), x.shape[1]), x.dtype)
        at[key] = np.concatenate([x, more.astype(x.dtype)])
    b.at, b.f = at, np.concatenate([b.f, part.f + len(b.v)])
    a.f = a.f[~which]


def covered(car, t, deep=0.02):
    """Whether there is something else within `deep` behind the middle of each of these faces, which are not in the car any more."""
    c, n = t.mean(1), mesh.unit(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]))
    out = np.zeros(len(t), bool)
    for part in car.values():
        a, b, d = (part.v[part.f[:, k]] for k in range(3))
        for i in range(len(t)):
            if out[i]: continue
            h = np.cross(-n[i], d - a)
            det = ((b - a) * h).sum(1)
            with np.errstate(all="ignore"):
                w = c[i] - a
                u = (w * h).sum(1) / det
                q = np.cross(w, b - a)
                v = (q @ -n[i]) / det
                far = ((d - a) * q).sum(1) / det
                out[i] = ((np.abs(det) > 1e-14) & (u >= 0) & (v >= 0) & (u + v <= 1) & (far > -0.002) & (far < deep)).any()
    return out


def drop(car, pattern, box, level, skin):
    """Takes an old badge out. In the nearest copy it is a piece of its own. In the others pieces may have grown together, so there each face is asked; and if the sheet under a badge was
    left out there, the face stays and takes the colour of the sheet."""
    gone = []
    for name in mesh.match(car, pattern if level == "body" else far(pattern)):
        part = car[name]
        if level == "body":
            label = mesh.pieces(part)
            low, high, _ = mesh.boxes(part, label)
            out = (within(box)(low) & within(box)(high))[label]
        else: out = within(box, 0.004)(part.v[part.f]).all(1)
        if not out.any(): continue
        t = part.v[part.f[out]]
        gone.append(t.reshape(-1, 3))
        if level == "body": part.f = part.f[~out]
        else:
            had = part.f
            part.f = had[~out]
            bare = np.zeros(len(had), bool)
            bare[np.flatnonzero(out)[~covered(car, t)]] = True
            part.f = had
            if bare.any():
                under = [n for n in mesh.match(car, skin) if n != name]
                c = t.mean(1).mean(0)
                move(car, name, min(under, key=lambda n: (np.linalg.norm(car[n].v - c, axis=1).min(), n)), bare)
            part.f = had[~out]
    return np.concatenate(gone) if gone else np.zeros((0, 3))


def heal(car, pattern, old):
    """The dark edge that an old badge left in the shade of the panel under it goes: these corners take the shade of the open panel round them."""
    if not len(old): return
    lo, hi = old.min(0), old.max(0)
    for name in mesh.match(car, pattern):
        part = car[name]
        v = part.v
        near = np.flatnonzero(within((lo, hi), 0.016)(v))
        ring = np.flatnonzero(within((lo, hi), 0.055)(v) & ~within((lo, hi), 0.016)(v))
        if not len(near) or len(ring) < 3: continue
        c = part.at["COLOR_0"]
        d = np.linalg.norm(v[near][:, None] - v[ring][None], axis=2)
        w = 1 / (d + 0.004) ** 2
        new = (w * c[ring, 0]).sum(1) / w.sum(1)
        new = np.maximum(new, c[near, 0]).round().astype(np.uint8)
        c = c.copy()
        flat = (c[near, 0] == c[near, 1]) & (c[near, 0] == c[near, 2])
        for k in range(3): c[near[flat], k] = new[flat]
        part.at["COLOR_0"] = c


def recolour(car, name, to, inside):
    """Faces whose corners are all `inside` go to another finish of the same part."""
    if name not in car or to not in car: return 0
    a = car[name]
    go = inside(a.v[a.f].reshape(-1, 3)).reshape(-1, 3).all(1)
    if not go.any(): return 0
    move(car, name, to, go)
    return int(go.sum())


def unfolded(name, a, b):
    """Stops if a face turned over, or was drawn out to more than three times its size: the one tears the light on it, the other its shade.
    The models have thousands of slivers, thinner than 2 mm, that nobody sees turn: these are not asked, and one in a hundred may."""
    m, n = (np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) for t in (a, b))
    was, now = np.linalg.norm(m, axis=1), np.linalg.norm(n, axis=1)
    k = was / np.sqrt(np.max([((a[:, i] - a[:, i - 1]) ** 2).sum(1) for i in range(3)], 0)) > 0.002
    way, size = (m[k] * n[k]).sum(1) / (was[k] * np.maximum(now[k], 1e-12)), now[k] / was[k]
    bad = (way < 0.5) | (size > 3) | (size < 0.25)
    if bad.sum() > max(3, k.sum() / 100): raise ValueError(f"{name}: {bad.sum()} faces fold or are stretched, the first at {a[k][bad][0].mean(0).round(3)}, {way[bad][0]:.2f} {size[bad][0]:.2f}")


# ---- one scooter

class Over:
    """The skin of the nearest copy, or that of a rougher one where it lies further out: so nothing that is laid on it drowns."""
    def __init__(self, skin, car):
        self.f, self.near = skin.f, skin
        self.own = Skin(car, far(skin.pattern), skin.f, **skin.more) if hasattr(skin, "pattern") else None

    def __call__(self, q):
        z, n = self.near(q)
        for i in range(len(q)) if self.own else ():
            try: z[i] = max(z[i], min(self.own(q[i:i + 1])[0][0], z[i] + 0.006))
            except ValueError: pass
        return z, n


# For a line pressed into a panel. It is finer than the faces of the copies for a distance: there a few corners would tip, and the panel would look stained.
NEAR = ("body",)


class Bike:
    """Collects what is to be done, then does it to the three copies."""
    def __init__(self, folder):
        self.cars = {k: mesh.read(folder / f"{k}.glb.bin") for k in LEVELS}
        self.was = {k: mesh.triangles(c) for k, c in self.cars.items()}
        self.names = {k: list(c) for k, c in self.cars.items()}
        self.fields = []

    def bend(self, pattern, *ways, copies=LEVELS):
        """`copies`: where. In the light copy a rail is a few loose slivers, which would fly if they were raised."""
        self.fields.append((pattern, s.total(*ways), copies))

    def drop(self, pattern, box, skin="body_paint|body_gloss|body_panel|body_black|arm_black|arm_alloy|bar_panel|bar_gloss|fork_paint"):
        for k, car in self.cars.items():
            old = drop(car, pattern, box, k, skin if k == "body" else far(skin))
            if k != "far": heal(car, skin if k == "body" else far(skin), old)

    def recolour(self, name, to, box, copies=LEVELS):
        """`box`: two corners, or a question to places."""
        part, finish = name.split("_")
        for k in copies:
            car = self.cars[k]
            p = part if k == "body" else "far"
            recolour(car, f"{p}_{finish}", f"{p}_{to}", box if callable(box) else within(box, 0.0 if k == "body" else 0.003))

    def cut(self, name, point, normal, copies=LEVELS):
        """A clean edge for a change of finish."""
        for k in copies:
            car = self.cars[k]
            for one in mesh.match(car, name if k == "body" else far(name)): slice_at(car[one], point, normal)

    def shape(self):
        """All bends at once. Before that, closely drawn smooth places give back some faces, which pays for the cuts."""
        for name, part in self.cars["body"].items():
            if len(part.f) < 700: continue
            paint = name.split("_")[1] in ("paint", "panel", "sill")
            thin(part, 0.00025 if paint else 0.0004, 4.0 if paint else 6.0)
        for k, car in self.cars.items():
            for name in list(car):
                ways = [w for pattern, w, copies in self.fields if k in copies and name in mesh.match(car, pattern if k == "body" else far(pattern))]
                if not ways: continue
                shift = s.total(*ways)
                if k == "body": refine(car[name], shift, OFF.get(name.split("_")[1], 0.0035), turn=0.24 if name in ("body_paint", "body_panel") else 9.0)
                elif k == "mid" and name.endswith(("paint", "panel", "sill")): refine(car[name], shift, 0.0055, 0.03, 2)
                before = car[name].v[car[name].f]
                mesh.bend(car, shift, name.replace("[", "[[]"))
                if k == "body": unfolded(name, before, car[name].v[car[name].f])

    def skin(self, frame, pattern, **more):
        out = Skin(self.cars["body"], pattern, frame, **more)
        out.pattern, out.more = pattern, more
        return out

    def add(self, where, finish, drawing, skin, high, bevel=0.0, low=-0.0012, open_=235, mid=True, distant=False, lift=0.0012):
        """A solid on the nearest copy, and its face on the others."""
        mesh.add(self.cars["body"], where, finish, *drawing.solid(skin, high, low, bevel), open_)
        for k, want in (("mid", mid), ("far", distant)):
            if want: mesh.add(self.cars[k], "far", finish, *drawing.plain(0.0009).face(Over(skin, self.cars[k]), high + lift), open_)

    def dash(self, text, high, at, finish):
        """A small word under the dash, read from the saddle."""
        f = Frame(at, RIGHT, (0, 0.795, 0.606))
        self.add("bar", finish, word(text, high, 0.10, thick=0.0001), Skin(self.cars["body"], "bar_gloss|bar_black|bar_panel|bar_paint|bar_screen", f, 0.05, 0.02), 0.0004, low=-0.0003, mid=False)

    def slim(self):
        """What is still over the limit goes, where it is seen least: the largest parts first, a little more each round."""
        for k, car in self.cars.items():
            most = int(self.was[k] * MORE)
            for off, turn in ((0.0002, 4.0), (0.0004, 6.0), (0.0006, 8.0), (0.001, 10.0), (0.0016, 14.0)) if k == "body" else ((0.001, 8.0), (0.002, 14.0), (0.003, 20.0), (0.005, 28.0), (0.007, 36.0)):
                for name in sorted(car, key=lambda n: (-len(car[n].f), n)):
                    over = mesh.triangles(car) - most
                    if over <= 0 or len(car[name].f) < (700 if k == "body" else 60): break
                    if not name.endswith(("chrome", "drl", "tail", "brake")): thin(car[name], off, turn, 10 if k == "body" else 30, most=over)

    def write(self, out):
        self.slim()
        for k, car in self.cars.items():
            now = mesh.triangles(car)
            if sorted(n for n in car if len(car[n].f)) != sorted(self.names[k]): raise ValueError(f"{out.name} {k}: other parts than before: {set(self.names[k]) ^ {n for n in car if len(car[n].f)}}")
            if now > self.was[k] * MORE and not DRAFT: raise ValueError(f"{out.name} {k}: {now} triangles, and {self.was[k]} before")
            for name, part in car.items():
                if not (np.isfinite(part.v).all() and np.isfinite(part.n).all()): raise ValueError(f"{out.name} {k} {name}: not a number")
            mesh.write(car, out / f"{k}.glb.bin")
        return {k: (self.was[k], mesh.triangles(c)) for k, c in self.cars.items()}


def side_frame(bike, side, y, z, back=(0, 0, 1), pattern="body_paint", out=0.0):
    """A frame on a flank: on the right (1) one reads toward the nose, on the left (-1) toward the tail. `back`: how the line of letters runs, toward the tail."""
    rough = Frame((side * 0.2, y, z), (0, 0, -side), (side, 0, 0))
    d, n = bike.skin(rough, pattern, deep=0.12)(np.zeros((1, 2)))
    n = np.stack([rough.r, rough.u, rough.n], 1) @ n[0]
    b = np.array(back, float)
    return Frame(rough.put(np.zeros((1, 2)), d)[0], -side * b, n)


def front_frame(bike, y, pattern, z=-0.5, x=0.0, tail=False, deep=0.25):
    """A frame on the middle of the nose, or of the tail."""
    way = 1 if tail else -1
    rough = Frame((x, y, z), (way, 0, 0), (0, 0, way))
    d, n = bike.skin(rough, pattern, deep=deep)(np.zeros((1, 2)))
    n = np.stack([rough.r, rough.u, rough.n], 1) @ n[0]
    if x == 0: n[0] = 0
    return Frame(rough.put(np.zeros((1, 2)), d)[0], (way, 0, 0), n)


# The tick of light, in every lamp of the family: a short arm down and a long one up, as one sees it from before the lamp.
TICK = [(-0.50, 0.04), (-0.17, -0.40), (0.50, 0.44)]


def tick(size, wide, less=0.0):
    """`less`: metres that both ends are shorter."""
    (a, b, c) = (np.array(p) * size for p in TICK)
    a, c = (e + (b - e) * less / np.hypot(*(b - e)) for e in (a, c))
    return stroke([tuple(p) for p in (a, b, c)], wide)


def head_tick(b, size, wide, frame):
    """The tick in a head lamp. A dark edge keeps it apart from the small lenses behind it, which shine as well and would run into it by night."""
    b.add("bar", "gloss", tick(size, wide + 0.008, 0.005), Flat(frame), 0.0012, low=-0.006, open_=250, mid=False)
    b.add("bar", "drl", tick(size, wide), Flat(frame), 0.003, 0.001, low=-0.006, open_=250, distant=True, lift=0.002)


def e200(b):
    """The head lamp is a cushion instead of a circle, and the light in it is a tick instead of a V. The mirrors are cushions too, and wider.

    The front comes to a longer point over a keel. The turn lamps are longer and lower. The front mudguard is shorter.

    A line is pressed into both flanks, low in front and rising to the tail. The rear lamp is wider and lower, with the same tick. The grab rail stands higher and further back.

    The spokes of the front wheel are swept.

    VERYFAST, VIBO200 and the mark of the tick stand where the maker's letters and badges were. The lettering on the motor is gone."""
    lamp = (0, 1.0405, -0.365)
    b.drop("body_chrome", ((-0.06, 0.62, -0.58), (0.06, 0.71, -0.51)))                     # the V on the apron
    b.drop("body_chrome", ((-0.06, 0.683, 0.68), (0.06, 0.702, 0.706)))                    # the name over the rear lamp
    b.drop("body_alloy", ((-0.195, 0.48, 0.59), (-0.14, 0.55, 0.77)))                      # the model's name on both flanks
    b.drop("body_alloy", ((0.14, 0.48, 0.59), (0.195, 0.55, 0.77)))
    for side in (-1, 1): b.drop("arm_groove", ((min(side * 0.153, side * 0.16), 0.17, 0.39), (max(side * 0.153, side * 0.16), 0.3, 0.71)))  # lettering and V on the motor
    for side in (-1, 1): b.drop("arm_metal", ((min(side * 0.16, side * 0.172), 0.21, 0.62), (max(side * 0.16, side * 0.172), 0.255, 0.66)))  # the V in metal on the hub

    # Head lamp: a cushion in place of the circle.
    b.bend("bar_*", s.outline(lamp, 0.079, s.square(3.4, 1.06, 1.0, 0.955), 0.135, (-0.285, -0.345)))
    # Mirrors: cushions too, and wider.
    b.bend("bar_*", s.outline((0.321, 1.2235, -0.23), 0.053, s.square(3.6, 1.12, 0.94, 0.96), 0.075, (-0.30, -0.275), hold=0.2))
    b.bend("body_*", s.push((0, 0.800, -0.455), (0.10, 0.10, 0.11), (0, -0.034, -0.024)),       # the dark tongue comes to a longer point
           s.taper((0, 0.86, -0.38), (0.10, 0.11, 0.12), 2.6),
           s.push((0, 0.565, -0.575), (0.10, 0.17, 0.16), (0, 0, -0.016)),                      # a keel on the apron
           s.push((0.20, 0.50, -0.40), (0.07, 0.16, 0.12), (0.010, 0, -0.008)),
           s.stretch((0.168, 0.752, -0.402), (0.13, 0.17, 0.105), (1, 0.76, 1.28), [(1, 0, 0), (0, 0.826, 0.563), (0, -0.563, 0.826)], 0.5))
    b.bend("fork_paint", s.push((0, 0.425, -0.885), (0.14, 0.10, 0.17), (0, 0.016, 0.026)))
    b.bend("body_*", s.swage([(0.17, 0.455), (0.34, 0.535), (0.52, 0.585), (0.66, 0.600), (0.80, 0.583)], 0.0125, 0.10, 0.036, (0.06, 0.12)), copies=NEAR)
    b.bend("body_*", s.stretch((0, 0.640, 0.783), (0.14, 0.145, 0.16), (1.20, 0.84, 1), [(1, 0, 0), (0, -0.596, 0.803), (0, 0.803, 0.596)], 0.66))
    b.bend("body_chrome", lambda p: np.c_[np.zeros(len(p)), 0.020 * s.ease((p[:, 1] - 0.715) / 0.07) * s.ease((p[:, 2] - 0.50) / 0.16),
                                          0.018 * s.ease((p[:, 1] - 0.715) / 0.07) * s.ease((p[:, 2] - 0.60) / 0.14)] * (p[:, 1] < 0.9)[:, None], copies=("body", "mid"))
    b.bend("wheel-f_rim", s.spokes((0, 0.2334, -0.64), (0.060, 0.143), turn=0.30))
    b.recolour("bar_drl", "gloss", ((-0.06, 0.97, -0.40), (0.06, 1.11, -0.34)))
    b.shape()

    f = Frame((-0.0095, 1.0385, -0.3715), LEFT, (0, 0, -1))
    head_tick(b, 0.096, 0.0115, f)
    tail = front_frame(b, 0.640, "body_lens", 0.80, tail=True)
    b.recolour("body_tail", "brake", ((-0.1, 0.5, 0.6), (0.1, 0.75, 0.95)))
    b.add("body", "tail", tick(0.088, 0.013), Fit(b.skin(tail, "body_lens", reach=0.1), 0.04, 0.04, 0.0055), 0.003, 0.001, low=-0.006, open_=250, distant=True, lift=0.006)
    nose = front_frame(b, 0.668, "body_paint")
    b.add("body", "chrome", mark(0.066), b.skin(nose, "body_paint"), 0.0026, 0.0011, distant=True)
    over = front_frame(b, 0.700, "body_paint", 0.68, tail=True)
    b.add("body", "chrome", word("VERYFAST", 0.0085, 0.16, thick=0.0002), b.skin(over, "body_paint"), 0.0011, mid=False)
    for side in (-1, 1):
        f = side_frame(b, side, 0.512, 0.675, (0, 0.20, 0.98))
        b.add("body", "alloy", word("VIBO200", 0.0195, 0.07, 0.24, thick=0.0005), b.skin(f, "body_paint"), 0.0014, mid=False)
        f = Frame((side * 0.1555, 0.234, 0.640), (0, 0, -side), (side, 0, 0))
        b.add("arm", "groove", mark(0.040, 0), Skin(b.cars["body"], "arm_alloy", f, 0.07, 0.03), 0.0006, mid=False)


def wind(longs, wide, step, slant=0.35):
    """Lines of wind: bars of these lengths under each other, flush where they start."""
    rows = []
    for k, long in enumerate(longs):
        y = -k * step
        a, b = y * slant, (y - wide) * slant
        rows.append([(b, y - wide), (long + b, y - wide), (long + a, y), (a, y)])
    return Drawing.of(rows)


def grand(b):
    """The round head lamp is a shield, flat on top and narrow below. The ring of light in it is a tick. The mirrors are slanted ovals.

    The dark tongue on the front is wider and shorter. The front is fuller beside it, with longer turn lamps, and the front mudguard reaches further.

    The tail bulges over the wheel in a soft haunch. The rear lamp is wider at its foot, where it was narrower, and has the tick in it. The grab rail ends in a kick.

    The spokes of the front wheel are bent in a soft S.

    VIBO in solid letters with lines of wind stands where there were outlined letters and a cloud of dots. GRAND stays in gold. VERYFAST and the mark of the tick stand on the front and under the dash. The lettering on the motor is gone."""
    lamp = (0, 1.0375, -0.395)
    b.drop("body_chrome", ((-0.05, 0.61, -0.595), (0.05, 0.70, -0.53)))
    b.drop("bar_alloy", ((-0.021, 1.0455, -0.213), (0.021, 1.0515, -0.206)))
    for lo, hi in ((-0.24, -0.1), (0.1, 0.24)):
        b.drop("body_decal", ((lo, 0.43, 0.3), (hi, 0.64, 0.9)))
        b.drop("body_gold", ((lo, 0.46, 0.29), (hi, 0.58, 0.60)))
    for lo, hi in ((-0.164, -0.161), (0.161, 0.164)): b.drop("arm_groove", ((lo, 0.23, 0.54), (hi, 0.27, 0.67)))

    b.bend("bar_*", s.outline(lamp, 0.079, s.lobes((3, 0.062, -np.pi / 2), (2, 0.030, 0), (6, 0.012, np.pi / 2)), 0.135, (-0.302, -0.37)),
           s.outline((0.3335, 1.220, -0.28), 0.056, s.lobes((2, 0.15, 0.50)), 0.080, (-0.34, -0.33), hold=0.2))
    b.bend("body_*", s.stretch((0, 0.867, -0.415), (0.15, 0.15, 0.15), (1.26, 0.84, 1), [(1, 0, 0), (0, 0.72, 0.69), (0, -0.69, 0.72)], 0.55),
           s.push((0.115, 0.60, -0.53), (0.10, 0.16, 0.12), (0.006, 0, -0.016)),
           s.stretch((0.168, 0.750, -0.420), (0.13, 0.17, 0.10), (1, 1.20, 0.86), [(1, 0, 0), (0, 0.87, 0.49), (0, -0.49, 0.87)], 0.6),
           s.swage([(0.26, 0.640), (0.42, 0.672), (0.58, 0.668), (0.72, 0.628), (0.84, 0.560)], 0.0135, 0.075, 0.085, (0.07, 0.13)),
           s.taper((0, 0.668, 0.810), (0.14, 0.14, 0.15), -5.5, 0.6, (0, -0.62, 0.78)),
           s.stretch((0, 0.668, 0.810), (0.13, 0.13, 0.15), (1.10, 0.90, 1), [(1, 0, 0), (0, -0.62, 0.78), (0, 0.78, 0.62)], 0.6))
    b.bend("fork_paint", s.push((0, 0.440, -0.870), (0.15, 0.11, 0.20), (0, -0.004, -0.030)))
    b.bend("body_chrome", lambda p: np.c_[np.zeros(len(p)), 0.030 * s.ease((p[:, 1] - 0.755) / 0.05) * s.ease((p[:, 2] - 0.62) / 0.12),
                                          0.012 * s.ease((p[:, 1] - 0.755) / 0.05) * s.ease((p[:, 2] - 0.62) / 0.12)], copies=("body", "mid"))
    b.bend("wheel-f_rim", s.spokes((0, 0.2334, -0.6475), (0.055, 0.142), curl=0.17))
    b.recolour("bar_drl", "gloss", ((-0.07, 0.97, -0.41), (0.07, 1.11, -0.38)))
    b.recolour("body_tail", "brake", ((-0.1, 0.5, 0.6), (0.1, 0.75, 0.95)))
    b.shape()

    head_tick(b, 0.098, 0.0115, Frame((-0.0095, 1.0400, -0.4005), LEFT, (0, 0, -1)))
    tail = front_frame(b, 0.664, "body_lens", 0.81, tail=True)
    b.add("body", "tail", tick(0.074, 0.012), Fit(b.skin(tail, "body_lens", reach=0.1), 0.035, 0.035, 0.0055), 0.003, 0.001, low=-0.006, open_=250, distant=True, lift=0.006)
    b.add("body", "chrome", mark(0.070), b.skin(front_frame(b, 0.652, "body_paint"), "body_paint"), 0.0026, 0.0011, distant=True)
    b.dash("VERYFAST", 0.0036, (0, 1.0482, -0.209), "alloy")
    for side, vibo, name, lines in ((1, (0.536, 0.492), (0.492, 0.352), (0.572, 0.655)), (-1, (0.514, 0.420), (0.549, 0.560), (0.572, 0.655))):
        back = (0, 0.30, 0.95)
        b.add("body", "decal", word("VIBO", 0.034, 0.05, 0.30, thick=0.0008), b.skin(side_frame(b, side, *vibo, back), "body_paint"), 0.0007, low=-0.0004, distant=False)
        b.add("body", "gold", word("GRAND", 0.0125, 0.10, 0.30, thick=0.0003), b.skin(side_frame(b, side, *name, back), "body_paint"), 0.0008, low=-0.0004, mid=False)
        w = wind((0.12, 0.09, 0.06), 0.0045, 0.012) if side < 0 else wind((-0.12, -0.09, -0.06), 0.0045, 0.012)
        b.add("body", "decal", w, b.skin(side_frame(b, side, *lines, (0, 0.10, 1)), "body_paint"), 0.0006, low=-0.0004)


def k(b):
    """The head lamp is an upright coin with soft corners, where it was a hexagon lying on its side. The bar of light across it is a tick. The mirrors are round.

    The dark plaque on the front is broader at its foot, and bears the mark of the tick. The bright hooks on the front are opened outwards, with the turn lamps in them.

    The lids on both flanks are slimmer and stand further out. The seat's rail is narrower and longer at its end. In the dark glass over the rear lamp stands a tick of light.

    The spokes of the front wheel are swept.

    DIVA with a green S stands on the flanks, VERYFAST on the tail and under the dash. The lettering on the motor is a tick."""
    lamp = (0, 1.026, -0.42)
    b.drop("body_chrome", ((-0.03, 0.845, -0.475), (0.03, 0.90, -0.425)), "body_gloss|body_paint")
    b.drop("body_chrome", ((-0.06, 0.51, 0.87), (0.06, 0.58, 0.93)))
    b.drop("bar_alloy", ((-0.021, 1.039, -0.2095), (0.021, 1.046, -0.202)))
    for lo, hi in ((-0.23, -0.1), (0.1, 0.23)):
        b.drop("body_green|body_stripe|body_alloy", ((lo, 0.42, 0.60), (hi, 0.51, 0.79)))
        b.drop("body_green|body_stripe", ((lo, 0.74, -0.53), (hi, 0.81, -0.40)))
    for lo, hi in ((-0.2, -0.19), (0.19, 0.2)): b.drop("arm_groove", ((lo, 0.21, 0.60), (hi, 0.255, 0.695)))

    b.bend("bar_*", s.outline(lamp, 0.090, s.lobes((2, -0.075, 0), (4, -0.030, 0)), 0.145, (-0.29, -0.36)),
           s.outline((0.3315, 1.1775, -0.264), 0.080, s.lobes((2, -0.12, 0)), 0.120, (-0.33, -0.30), hold=0.2))
    b.bend("body_*", s.taper((0, 0.870, -0.435), (0.12, 0.11, 0.13), -3.4),
           s.push((0.085, 0.645, -0.59), (0.09, 0.10, 0.10), (0.022, 0.006, 0.004)),
           s.push((0.160, 0.735, -0.50), (0.10, 0.09, 0.12), (0.004, 0.016, 0)),
           s.stretch((0.235, 0.487, 0.52), (0.15, 0.24, 0.42), (1, 0.86, 1), [(1, 0, 0), (0, 0.985, 0.17), (0, -0.17, 0.985)], 0.5),
           s.push((0.23, 0.485, 0.50), (0.12, 0.17, 0.36), (0.011, 0, 0)))
    b.bend("body_silver", lambda p: np.c_[-0.13 * p[:, 0] * s.ease((p[:, 1] - 0.60) / 0.06) * s.ease((p[:, 2] - 0.55) / 0.22),
                                          0.012 * s.ease((p[:, 1] - 0.70) / 0.05) * s.ease((p[:, 2] - 0.68) / 0.12),
                                          0.026 * s.ease((p[:, 1] - 0.70) / 0.05) * s.ease((p[:, 2] - 0.66) / 0.14)], copies=("body", "mid"))
    b.bend("fork_paint", s.push((0, 0.455, -0.875), (0.15, 0.11, 0.17), (0, 0.016, 0.022)))
    b.bend("wheel-f_rim", s.spokes((0, 0.2585, -0.66), (0.065, 0.150), turn=-0.20))
    b.recolour("bar_drl", "gloss", ((-0.08, 1.0, -0.43), (0.08, 1.04, -0.40)))
    b.shape()

    head_tick(b, 0.098, 0.0125, Frame((-0.009, 1.0285, -0.4275), LEFT, (0, 0, -1)))
    glass = front_frame(b, 0.648, "body_cover", 0.76, tail=True)
    b.add("body", "tail", tick(0.066, 0.010), b.skin(glass, "body_cover"), 0.0012, low=-0.003, open_=250, distant=True, lift=0.003)
    b.add("body", "chrome", mark(0.046), b.skin(front_frame(b, 0.872, "body_gloss", -0.45), "body_gloss"), 0.0022, 0.0009, distant=True)
    b.add("body", "chrome", mark(0.032), b.skin(front_frame(b, 0.557, "body_paint", 0.90, tail=True), "body_paint"), 0.0022, 0.0008)
    b.add("body", "chrome", word("VERYFAST", 0.0125, 0.16, thick=0.0003), b.skin(front_frame(b, 0.524, "body_paint", 0.92, tail=True), "body_paint"), 0.0012, mid=False)
    b.dash("VERYFAST", 0.0038, (0, 1.0428, -0.2055), "alloy")
    for side in (-1, 1):
        back = (0, 0.28, 0.96)
        for name, letters, high, at in (("stripe", "DIVA", 0.021, (0.472, 0.715) if side > 0 else (0.457, 0.660)), ("green", "S", 0.036, (0.453, 0.638) if side > 0 else (0.481, 0.733))):
            f = side_frame(b, side, *at, back)
            b.add("body", name, word(letters, high, 0.07, 0.25, thick=0.0005 if high < 0.03 else 0.0011), b.skin(f, "body_paint"), 0.0008, low=-0.0004)
        f = Frame((side * 0.198, 0.233, 0.647), (0, 0, -side), (side, 0, 0))
        b.add("arm", "groove", mark(0.032, 0), Skin(b.cars["body"], "arm_*", f, 0.07, 0.03), 0.0006, mid=False)


def t(b):
    """The two long strips of light on the nose no longer make a V: the one on its right side is cut short, so they make a tick. They are bowed further apart, and the nose between them ends in a longer beak.

    The mirrors are long and narrow. The small cowl over the lamps is higher, and bears the mark of the tick. The front mudguard reaches further.

    A line is pressed into both flanks where they rise to the seat. The rear lamp is narrower and taller, and has the tick in it. The rack behind the seat rises at its end.

    The spokes of the front wheel are swept.

    THRONE with a green S stands on the flanks, the mark of the tick under the rear lamp."""
    b.drop("bar_chrome", ((-0.04, 0.99, -0.49), (0.04, 1.07, -0.44)), "bar_panel|bar_black")
    b.drop("body_chrome", ((-0.04, 0.765, 0.89), (0.04, 0.815, 0.94)))
    for lo, hi in ((-0.21, -0.15), (0.15, 0.21)): b.drop("body_chrome|body_green", ((lo, 0.685, 0.44), (hi, 0.795, 0.71)))

    b.bend("bar_*", s.outline((0.3215, 1.187, -0.32), 0.080, s.lobes((2, 0.13, 0.15)), 0.115, (-0.37, -0.35), hold=0.2),
           s.push((0, 1.130, -0.420), (0.13, 0.075, 0.072), (0, 0.020, -0.008)))
    b.bend("body_*", s.push((0.095, 0.800, -0.585), (0.10, 0.13, 0.16), (0.013, 0, 0)),
           s.push((0, 0.690, -0.690), (0.13, 0.11, 0.12), (0, -0.012, -0.024)),
           s.push((0.190, 0.740, -0.480), (0.10, 0.17, 0.15), (0.011, 0, -0.010)),
           s.stretch((0, 0.838, 0.872), (0.13, 0.13, 0.13), (0.84, 1.14, 1), [(1, 0, 0), (0, 0.80, -0.60), (0, 0.60, 0.80)], 0.6))
    b.bend("body_*", s.swage([(0.05, 0.565), (0.18, 0.598), (0.32, 0.640), (0.46, 0.694)], 0.0090, 0.060, 0.040, (0.10, 0.16), 0.3),
           s.swage([(-0.22, 0.262), (-0.04, 0.300), (0.14, 0.352), (0.30, 0.372), (0.42, 0.335)], 0.0090, 0.050, 0.050, (0.150, 0.165), 0.3), copies=NEAR)
    b.bend("body_panel", lambda p: np.c_[np.zeros(len(p)), 0.026 * s.ease((p[:, 1] - 0.865) / 0.05) * s.ease((p[:, 2] - 0.72) / 0.20), np.zeros(len(p))])
    b.bend("fork_panel", s.push((0, 0.545, -0.830), (0.15, 0.10, 0.16), (0, -0.006, -0.026)))
    b.bend("wheel-f_rim", s.spokes((0, 0.2785, -0.675), (0.065, 0.185), turn=0.17))
    b.cut("body_drl", (0.08, 0.790, -0.585), (0, 0.80, 0.60))
    b.recolour("body_drl", "gloss", lambda p: (p[:, 0] > 0) & ((p[:, 1] - 0.790) * 0.80 + (p[:, 2] + 0.585) * 0.60 > -1e-4))
    b.cut("body_lens", (0.08, 0.790, -0.585), (0, 0.80, 0.60), copies=("body",))
    b.recolour("body_lens", "gloss", lambda p: (p[:, 0] > 0.035) & (p[:, 2] < -0.40) & ((p[:, 1] - 0.790) * 0.80 + (p[:, 2] + 0.585) * 0.60 > -1e-4), copies=("body",))
    b.recolour("body_tail", "brake", ((-0.1, 0.5, 0.6), (0.1, 0.95, 0.95)))
    b.shape()

    tail = front_frame(b, 0.838, "body_lens", 0.87, tail=True)
    b.add("body", "tail", tick(0.076, 0.012), Fit(b.skin(tail, "body_lens", reach=0.1), 0.03, 0.03, 0.0055), 0.003, 0.001, low=-0.006, open_=250, distant=True, lift=0.006)
    b.add("bar", "chrome", mark(0.056), b.skin(front_frame(b, 1.030, "bar_panel|bar_black", -0.47), "bar_panel|bar_black"), 0.0024, 0.0010, distant=True)
    b.add("body", "chrome", mark(0.029), b.skin(front_frame(b, 0.780, "body_paint|body_panel", 0.91, tail=True), "body_paint|body_panel"), 0.0022, 0.0008)
    for side in (-1, 1):
        back = (0, 0.36, 0.93)
        b.add("body", "chrome", word("THRONE", 0.0185, 0.10, 0.12, thick=0.0004), b.skin(side_frame(b, side, 0.746 if side > 0 else 0.730, 0.585 if side > 0 else 0.555, back), "body_paint"), 0.0012)
        b.add("body", "green", word("S", 0.0185, 0.0, 0.12, thick=0.0005), b.skin(side_frame(b, side, 0.7120 if side > 0 else 0.7630, 0.497 if side > 0 else 0.641, back), "body_paint"), 0.0012)


def v(b):
    """The head lamp is a wide visor, where it was a pentagon, and has the tick of light in it. The mirrors are leaves.

    The dark tongue on the front is longer and narrower, with the mark of the tick. The turn lamps lift their outer ends. The front mudguard is shorter.

    A line is pressed into both flanks, low over the wheel. The two strips of the rear lamp made a V: the left one is cut short, so they make a tick.

    The spokes of the front wheel are swept.

    BREEZO stands on the flanks, VERYFAST and the mark of the tick over the rear lamp, and the tick on the motor."""
    lamp = (0, 1.012, -0.435)
    b.drop("body_chrome|body_silver", ((-0.035, 0.83, -0.49), (0.035, 0.90, -0.425)), "body_gloss|body_paint")
    b.drop("body_chrome", ((-0.05, 0.66, 0.71), (0.05, 0.705, 0.79)))
    for lo, hi in ((-0.16, -0.07), (0.07, 0.16)): b.drop("body_chrome", ((lo, 0.485, 0.70), (hi, 0.54, 0.845)))
    b.drop("arm_chrome", ((-0.18, 0.23, 0.54), (-0.15, 0.28, 0.59)))

    b.bend("bar_*", s.stretch(lamp, (0.18, 0.16, 0.125), (1.13, 0.87, 1), flat=0.62), s.push((0, 0.930, -0.440), (0.11, 0.060, 0.09), (0, 0.014, 0)),
           s.outline((0.3255, 1.170, -0.30), 0.080, s.lobes((3, 0.09, 0.9)), 0.115, (-0.35, -0.33), hold=0.2))
    b.bend("body_*", s.stretch((0, 0.868, -0.450), (0.14, 0.14, 0.14), (0.84, 1.24, 1), [(1, 0, 0), (0, 0.75, 0.66), (0, -0.66, 0.75)], 0.5),
           s.push((0.185, 0.662, -0.520), (0.09, 0.08, 0.12), (0.004, 0.022, 0)),
           s.push((0.110, 0.610, -0.575), (0.08, 0.07, 0.10), (-0.008, -0.006, 0)))
    b.bend("body_*", s.swage([(0.20, 0.500), (0.38, 0.560), (0.56, 0.590), (0.72, 0.582), (0.84, 0.560)], 0.0120, 0.085, 0.045, (0.06, 0.11)), copies=NEAR)
    b.bend("fork_paint", s.push((0, 0.415, -0.870), (0.15, 0.11, 0.17), (0, 0.018, 0.026)))
    b.bend("wheel-f_rim", s.spokes((0, 0.2335, -0.6645), (0.060, 0.142), turn=-0.13))
    b.recolour("bar_drl", "gloss", ((-0.08, 0.94, -0.46), (0.08, 1.08, -0.39)))
    b.cut("body_tail", (-0.04, 0.580, 0.88), (0, 0.80, -0.60))
    b.recolour("body_tail", "gloss", lambda p: (p[:, 0] < 0) & ((p[:, 1] - 0.580) * 0.80 - (p[:, 2] - 0.88) * 0.60 > -1e-4))
    b.shape()

    head_tick(b, 0.088, 0.0115, Frame((-0.008, 1.013, -0.4340), LEFT, (0, 0, -1)))
    b.add("body", "chrome", mark(0.046), b.skin(front_frame(b, 0.868, "body_gloss", -0.45), "body_gloss"), 0.0022, 0.0009, distant=True)
    b.add("body", "chrome", mark(0.030), b.skin(front_frame(b, 0.694, "body_*", 0.73, tail=True), "body_plastic|body_gloss"), 0.0020, 0.0007)
    b.add("body", "silver", word("VERYFAST", 0.0085, 0.16, thick=0.0002), b.skin(front_frame(b, 0.671, "body_*", 0.775, tail=True), "body_plastic|body_gloss"), 0.0011, mid=False)
    for side in (-1, 1):
        b.add("body", "chrome", word("BREEZO", 0.0185, 0.08, 0.25, thick=0.0004), b.skin(side_frame(b, side, 0.512, 0.765, (0, 0.20, 0.98)), "body_paint"), 0.0012)
    f = Frame((-0.1705, 0.256, 0.567), (0, 0, 1), (-1, 0, 0))
    b.add("arm", "chrome", mark(0.036, 0), Skin(b.cars["body"], "arm_*", f, 0.07, 0.03), 0.0014)


MODELS = {
    "veryfast_e200": e200,
    "veryfast_grand": grand,
    "veryfast_k": k,
    "veryfast_t": t,
    "veryfast_v": v,
}


def make(source, out, old, new, ids):
    """`source`: the folder of the engine, only read. `out`: an empty folder. `ids`: old id to new id of all scooters."""
    bike = Bike(source)
    MODELS[new](bike)
    for k, (a, b) in bike.write(out).items(): print(f"  {new} {k}: {a} faces before, {b} now")
    sheet = carry.sheet_of(source, ids)
    for row in sheet["finishes"].values():
        if "picture" in row:                            # the maker's name on the front
            shutil.copyfile(HERE / "bike_name.png.bin", out / "name.png.bin")
            row["picture"] = "name.png.bin"
    # One paint is named after a taxi company. Nothing reads the names of the paints of these five, so it only says its colour.
    sheet["paints"] = {"turquoise" if name == "green sm" else name: paint for name, paint in sheet["paints"].items()}
    carry.save_sheet(sheet, out)
    lines = [" ".join(line.split()) for line in MODELS[new].__doc__.strip().split("\n\n")]
    carry.pages(source, out, old, new, "VeryFast " + name_of(old)["en"], lines)
