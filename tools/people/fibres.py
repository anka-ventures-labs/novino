"""Short hair of the public heads, hair by hair. hair.py calls it for every cut that men wear.

    python3 tools/people/hair.py WORK game/assets/cast comb khanh        makes the hair of khanh again, on the head that is packed already
    python3 tools/people/fibres.py WORK game/assets/cast OUT khanh ...   draws it here, without the game: near, side, back and from above

Broad strips that wear a picture of strands suit long hair. Cut short they end side by side, and a head of them looks like a bird's. So here each strip is
one hair, or three that lie together: it grows out of the scalp at an angle, lies down along the way that the cut is combed, and runs together with its
neighbours into small locks within larger ones. game/place/people/studio_hair.gdshader turns it to the eye.

A cut is a few fields over the head: which way it is combed, how long it is, how steeply it stands and how closely it is sown. All lengths in metres."""
import sys
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree

# From which size of a pixel on the coarser sets are taken. studio_hair.gdshader has the same numbers
EDGES = (0.0007, 0.0021, 0.009)
LAST = 0.016	# and one more for these heads alone: a head that is a few pixels high needs no seven hundred strips
STEPS = 12		# of a hair while it grows. Few of them are kept


def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def step(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t, float)
    return a * (1 - t[..., None]) + b * t[..., None] if np.ndim(a) > np.ndim(t) else a * (1 - t) + b * t


def of(v, spot): return np.broadcast_to(np.asarray(v(spot) if callable(v) else v, float), (len(spot.p),)).copy()


def needed(at, many):
    """For every step of every hair, how far the hair would be off if that step were left out, in metres. The ends are always needed."""
    out = np.zeros(at.shape[:2])
    out[:, 0] = out[np.arange(len(at)), many - 1] = 1
    for h in range(len(at)):
        todo = [(0, many[h] - 1, 1.0)]
        while todo:
            a, b, most = todo.pop()
            if b - a < 2: continue
            p, q = at[h, a:b + 1], at[h, b] - at[h, a]
            t = np.clip((p - p[0]) @ q / max(q @ q, 1e-12), 0, 1)
            d = np.linalg.norm(p - p[0] - t[:, None] * q, axis=1)
            k = int(d[1:-1].argmax()) + 1
            far = min(float(d[k]), most)
            out[h, a + k] = far
            todo += [(a, a + k, far), (a + k, b, far)]
    return out


def strips(keep):
    """Faces between the steps that are kept, two points to a step, as numbers of steps times two."""
    h, s = np.nonzero(keep)
    on = h[1:] == h[:-1]
    row = h * keep.shape[1] + s
    a, b = row[:-1][on] * 2, row[1:][on] * 2
    return np.stack([a, a + 1, b + 1, a, b + 1, b], 1).reshape(-1, 3)


def waves(p, size, seed):
    """Smooth chance by place, three numbers, so that neighbours do alike. About one in size."""
    r = np.random.default_rng(seed)
    k, f = r.normal(size=(3, 7, 3)) / size, r.uniform(0, 6.28, (3, 7))
    return np.stack([np.sin(p @ k[c].T + f[c]).mean(1) for c in range(3)], 1) * 1.9


class Fibres:
    def __init__(self, head, spot, seed=7):
        """`spot` is hair.Spot, which says where on the head a point lies."""
        self.h, self.spot, self.rng, self.sets = head, spot, np.random.default_rng(seed), []
        # The painted sheet has a seam along the crown where no hair is painted.
        at = spot(head, *head.pool)
        self.grown = head.grown | (at.e > 0.85)

    def sow(self, where, count):
        """Roots as even as scattered points can be, closer together where `where` is higher."""
        p, n = self.h.pool
        d = np.clip(where(self.spot(self.h, p, n)), 0, None) * self.grown
        # Each point stands for a piece of the scalp. They are taken in an order of chance that favours dense places and leaves no holes.
        on = np.flatnonzero(d > 1e-3)
        size = d[on] / d[on].mean()
        gap = np.sqrt(0.5 * self.area() * len(on) / len(p) / count / size)
        order = self.rng.permutation(len(on))
        at, near = p[on], cKDTree(p[on])
        gone, pick = np.zeros(len(on), bool), []
        for i in order:
            if gone[i]: continue
            pick.append(i)
            gone[near.query_ball_point(at[i], gap[i])] = True
        if len(pick) > count: pick = self.rng.permutation(pick)[:count]
        else:
            # Where the pool has no more places a little beside one is as good.
            more = self.rng.choice(len(on), count - len(pick), p=size / size.sum())
            pick = np.concatenate([pick, more]).astype(int)
        side = unit(np.cross(n[on][pick], self.rng.normal(size=(len(pick), 3))))
        return at[pick] + side * self.rng.uniform(0, 0.0008, (len(pick), 1)), n[on][pick]

    def area(self):
        if not hasattr(self, "_area"):
            t = self.h.a["at"][self.h.skin]
            self._area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1).sum() / 2
        return self._area

    def grow(self, count, where, way, long_, rise=0.35, lies=0.05, bend=0.7, fall=0.0, wide=0.34, locks=((0.010, 0.35), (0.0035, 0.45)), wave=0.16, wander=0.05, curl=0.0, turns=1.0, body=False, uneven=0.18, least=0.0006, keep=0.0, brow=0.0):
        """way(Spot) is where it is combed. rise, lies: radians off the scalp at the root and at the tip, bend: how early it goes from one to the other.
        fall: how much its weight bends it in a centimetre. locks: how far apart they are, and how closely hair runs together in them."""
        p, n = self.sow(where, count)
        rng, m, spot = self.rng, len(p), self.spot(self.h, p, n)
        long_, rise, lies, fall, wide = (of(v, spot) for v in (long_, rise, lies, fall, wide))
        # Where hair begins it is finer and shorter, or a line would be drawn round it.
        begun = step(spot.hem, 0.0, 0.009)
        long_ *= rng.uniform(1 - uneven, 1.0 + uneven * 0.3, m) * (1 + 0.5 * uneven * waves(p, 0.006, 5)[:, 0]) * (0.55 + 0.45 * begun)
        rise *= rng.uniform(0.75, 1.2, m) * (1 + 0.18 * waves(p, 0.012, 6)[:, 0])
        turn = waves(p, 0.020, 11) * wave + waves(p, 0.007, 12) * wave * 0.6 + rng.normal(0, wander, (m, 3))
        ds = long_ / STEPS
        q, up, path, sunk = p - n * 0.001, n, [p - n * 0.001], np.zeros((m, 1))
        phase = waves(p, 0.011, 21)[:, :1] * 3 + rng.normal(0, 0.25, (m, 1))
        for k in range(STEPS):
            t = (k + 0.5) / STEPS
            f = way(self.spot(self.h, q, up)) + turn
            f = unit(f - up * (f * up).sum(1, keepdims=True))
            e = mix(rise, lies, np.full(m, t ** bend))[:, None]
            d = np.cos(e) * f + np.sin(e) * up
            sunk += (fall * ds / 0.01)[:, None]
            d = d + np.array([0, -1.0, 0]) * sunk
            if curl:
                a = phase + t * turns * 6.28
                d = d + (np.cross(up, f) * np.sin(a) + up * np.cos(a) * 0.6) * curl * min(3 * t, 1)
            q = q + unit(d) * ds[:, None]
            q, up = self.h.clear(q, least + 0.0012 * step(t, 0, 0.4), body)
            if keep:
                # Not across the face.
                r = q - self.h.c
                there = step(r[:, 2], 0.040, 0.070) * (1 - step(r[:, 1], 0.030, 0.058))
                q[:, 0] = np.where(np.abs(r[:, 0]) < keep * there, spot.s * keep * there, q[:, 0])
            path.append(q)
        path = np.stack(path, 1)
        lock, t = np.zeros(m), np.linspace(0, 1, STEPS + 1)[None, :, None]
        for size, much in locks:
            lead = self.thin(p, size)
            _, i = cKDTree(np.c_[p[lead], path[lead, -1] * 0.5]).query(np.c_[p, path[:, -1] * 0.5])
            off = path[lead][i] - path
            # Nobody is pulled over from the other side of a parting.
            far = np.linalg.norm(off, axis=2).max(1)
            pull = much * rng.uniform(0.55, 1.15, m) * step(far, 3.2 * size, 1.6 * size)
            path = path + off * pull[:, None, None] * t ** 1.4
            lock += rng.normal(0, 0.055, len(lead))[i]
            if size == locks[0][0]: middle = path[lead][i]
        path[:, 1:], norm = self.h.clear(path[:, 1:], least, body)
        norm = np.concatenate([n[:, None], norm], 1)
        # To be kept out of the skin makes small kinks, and each of them would cost two faces.
        for _ in range(2): path[:, 1:-1] = (path[:, :-2] + 2 * path[:, 1:-1] + path[:, 2:]) / 4
        if brow:
            # Cut off before the eyes, or single hairs hang down between them, which from a few metres away grow to black rags.
            r = path - self.h.c
            low = (r[..., 2] > 0.040) & (np.abs(r[..., 0]) < 0.060) & (r[..., 1] < brow + rng.uniform(-0.003, 0.010, (m, 1)))
            much = np.where(low.any(1), np.maximum(low.argmax(1), 1) / STEPS, 1.0)[:, None] * np.linspace(0, STEPS, STEPS + 1)
            i = np.minimum(much.astype(int), STEPS - 1)
            part = lambda v: np.take_along_axis(v, i[..., None], 1) * (1 - (much - i)[..., None]) + np.take_along_axis(v, i[..., None] + 1, 1) * (much - i)[..., None]
            path, norm, middle = part(path), part(norm), part(middle)
            long_ = long_ * much[:, -1] / STEPS
        # Each lock is a little round, so that the sun finds its side.
        size = locks[0][0]
        norm = unit(norm + 0.55 * np.clip((path - middle) / size, -1, 1) * t)
        w = wide[:, None] * 0.001 * (0.45 + 0.55 * begun)[:, None] * rng.uniform(0.75, 1.25, (m, 1)) * (0.85 + 0.15 * step(t[..., 0], 0, 0.2)) * (1 - 0.78 * step(t[..., 0], 0.55, 1.0))
        self.sets.append(dict(at=path, normal=norm, wide=w, tone=np.clip(0.5 + lock + rng.normal(0, 0.085, m), 0.05, 0.95), long=long_))

    def thin(self, p, size):
        """Some of these points, none nearer to another than `size`."""
        near, gone, out = cKDTree(p), np.zeros(len(p), bool), []
        for i in self.rng.permutation(len(p)):
            if gone[i]: continue
            out.append(i)
            gone[near.query_ball_point(p[i], size)] = True
        return np.array(out)

    def all(self):
        """What has grown: every step of every hair, with the sky that it sees."""
        out = {k: np.concatenate([s[k] for s in self.sets]) for k in ("at", "normal", "wide", "tone", "long")}
        at = out["at"]
        # The upper side of all this hair, seen from the middle of the head. What lies deeper is darker.
        q = at.reshape(-1, 3) - self.h.c
        r = np.linalg.norm(q, axis=1)
        some = self.rng.permutation(len(r))[:90000]
        _, i = cKDTree(q[some] / r[some, None]).query(q / r[:, None], 48)
        top = np.partition(r[some][i], 42, 1)[:, 42]
        deep = np.clip(top - r, 0, None).reshape(at.shape[:2])
        out["open"] = np.clip(np.exp(-deep / 0.0075) * (0.72 + 0.28 * np.linspace(0, 1, at.shape[1])[None] ** 0.5), 0.10, 1.0)
        out["seed"] = self.rng.random(len(at))
        return out

    def mesh(self):
        """Points, faces and four coarser sets, as tools/people/studio/groom.py packs the hair of the studio, and how much wider hairs are in those."""
        s = self.all()
        at, n = s["at"], len(s["at"])
        many = np.full(n, at.shape[1])
        err = needed(at, many)
        fine = err > np.clip(0.022 * s["long"], 0.0005, 0.0012)[:, None]
        size = s["wide"].max(1) * s["long"] * s["open"].mean(1) ** 1.5
        order = np.argsort(-size * np.random.default_rng(3).uniform(0.25, 1, n))
        rank = np.empty(n)
        rank[order] = np.arange(n) / n
        shares = (0.40, 0.14, 0.05, 0.018)
        levels = [fine] + [fine & (err > bend) & (rank < share)[:, None] for share, bend in zip(shares, (0.0011, 0.0025, 0.007, 0.012))]
        gain = [float(size.sum() / size[rank < share].sum()) for share in shares]
        used = np.repeat(fine.ravel(), 2)
        new = np.cumsum(used) - 1
        faces = [new[strips(k)] for k in levels]
        two = lambda v: np.repeat(np.asarray(v).reshape(n * at.shape[1], -1), 2, 0)[used]
        over = lambda v: np.broadcast_to(v[:, None], at.shape[:2])
        edge, t = np.tile([-1.0, 1.0], n * at.shape[1])[used], np.broadcast_to(np.linspace(0, 1, at.shape[1]), at.shape[:2])
        # Coarse numbers where nobody sees it: they are most of what such a file weighs.
        rough = lambda v, by: np.round(v * by) / by
        tone = two(over(s["tone"]))
        mesh = {"at": rough(two(at), 8192), "normal": rough(two(s["normal"]), 32), "tangent": np.c_[rough(two(unit(np.gradient(at, axis=1))), 64), np.ones(used.sum())], "uv": np.c_[edge, rough(two(t), 64)],
                "uv2": np.c_[rough(two(s["wide"]) * 1000, 64), rough(two(over(s["seed"])), 256)], "color": np.c_[rough(tone, 32), np.zeros((len(tone), 2)), rough(two(s["open"]), 32)]}
        return mesh, faces[0], faces[1:], gain


# --- the cuts

def whorl(s, back=-0.045):
    """Away from the crown of the head, where hair turns."""
    return unit(s.p - (s.head.c + [0.012, 0.12, back]))


def turned(s):
    """The same, but round it as well, as hair grows there."""
    w = whorl(s)
    near = step(np.linalg.norm(s.p - (s.head.c + [0.012, 0.10, -0.045]), axis=1), 0.075, 0.02)
    return unit(w + np.cross([0, 1.0, 0], w) * 0.9 * near[:, None])


def down(s): return unit(np.stack([0 * s.x, -1.0 + 0 * s.x, -0.45 - 0.25 * step(s.z, 0.04, 0.0)], 1))


def straight(x, y, z): return lambda s: unit(np.stack([np.broadcast_to(np.asarray(v(s) if callable(v) else v, float), s.x.shape) for v in (x, y, z)], 1))


def over(s, a=0.42, b=0.78):
    """What belongs to the top. Over the brow it begins at the hairline, which lies lower there than the temples do."""
    return step(s.e + 0.34 * step(s.z, 0.010, 0.060) * step(np.abs(s.x), 0.072, 0.046), a, b)


def soft(s):
    """The same, but it goes over into the sides little by little, as scissors do it."""
    return 0.45 * over(s, 0.0, 0.62) + 0.55 * over(s, 0.36, 0.86)


def low(s, a=-0.40, b=0.50): return step(s.e, a, b)


def cut(g, way, long_, ear=0.006, side=0.014, count=(6500, 6500), rise=0.5, rise_side=0.42, lies=0.05, wide=0.36, top=soft, layers=1.0, body=False, **more):
    """A whole head of hair: `way` and `long_` are those of the top, and it goes over into sides that are `ear` long at the ear and `side` under the top."""
    sides = lambda s: ear + (side - ear) * low(s) ** 1.5
    comb = lambda s: mix(down(s), way(s), top(s))
    # Cut in layers at the back: what grows lower is shorter, or it would all end in one line.
    length = lambda s: mix(sides(s), of(long_, s) * (1 - 0.50 * layers * s.back * step(s.e, 1.15, 0.45)), top(s))
    stands = lambda s: mix(np.full(len(s.p), rise_side), of(rise, s), top(s))
    hangs = more.pop("fall", 0.0)
    # Two sowings, for the sides need hairs closer together than what lies over one another on top.
    g.grow(count[1], lambda s: (1 - top(s)) * (0.45 + 0.55 * step(s.hem, 0.0, 0.007)) * (1.25 - 0.45 * low(s)), comb, length, rise=stands, lies=0.06, bend=0.6, wide=0.33, wave=0.10, wander=0.07, locks=((0.007, 0.10), (0.003, 0.22)), uneven=0.22, body=body, brow=more.get("brow", 0.0))
    g.grow(count[0], lambda s: top(s) * (0.5 + 0.5 * step(s.hem, 0.0, 0.007)) * (1 + 0.4 * s.front), comb, length, rise=stands, lies=lies, fall=lambda s: of(hangs, s) * top(s), wide=wide, body=body, **more)


def crop(g):
    way = lambda s: mix(turned(s), straight(0.18, -0.1, 1.0)(s), 0.70 * s.top)
    cut(g, way, lambda s: 0.034 - 0.010 * s.back, ear=0.006, side=0.016, rise=lambda s: 0.55 + 0.25 * s.front, lies=0.12, fall=0.04, wave=0.34, locks=((0.010, 0.45), (0.004, 0.50)))


def fringe(g):
    way = lambda s: unit(turned(s) + np.stack([0.30 + 0 * s.x, 0 * s.x, 0.8 * s.top], 1))
    cut(g, way, lambda s: 0.062 + 0.016 * s.front, ear=0.010, side=0.030, rise=0.42, lies=0.06, fall=0.035, wave=0.22, locks=((0.012, 0.40), (0.0045, 0.50)))


def quiff(g):
    way = straight(lambda s: 0.25 + 0.25 * s.x / 0.07, lambda s: -0.8 * step(np.abs(s.x), 0.045, 0.075), -1.0)
    cut(g, way, lambda s: 0.040 + 0.022 * s.front, ear=0.004, side=0.013, rise=lambda s: 0.45 + 0.85 * s.front * step(np.abs(s.x), 0.072, 0.030), lies=lambda s: 0.02 + 0.10 * s.front * step(np.abs(s.x), 0.06, 0.03), bend=0.9, fall=0.0, wave=0.16, locks=((0.011, 0.45), (0.004, 0.45)))


def tousled(g):
    way = lambda s: unit(turned(s) + np.stack([0.15 + 0 * s.x, 0 * s.x, 0.45 * s.top], 1))
    cut(g, way, 0.056, ear=0.010, side=0.030, rise=0.80, lies=0.10, fall=0.04, wave=0.55, curl=0.38, turns=1.15, locks=((0.013, 0.50), (0.005, 0.50)), uneven=0.25, brow=0.034)


def buzz(g):
    """A few millimetres all over."""
    way = lambda s: mix(turned(s), down(s), 1 - s.top)
    g.grow(17000, lambda s: 0.35 + 0.65 * step(s.hem, 0.0, 0.006), way, lambda s: 0.0050 + 0.0030 * s.top, rise=0.75, lies=0.45, wide=0.26, wave=0.10, wander=0.16, locks=((0.005, 0.05), (0.002, 0.10)), uneven=0.15)


def crew(g):
    """Short, stood up a little in front."""
    way = lambda s: unit(turned(s) + np.stack([0.1 + 0 * s.x, 0 * s.x, 0.6 * s.top], 1))
    cut(g, way, lambda s: 0.017 + 0.007 * s.front, ear=0.004, side=0.010, count=(7500, 8500), rise=lambda s: 0.80 + 0.35 * s.front, lies=lambda s: 0.25 + 0.35 * s.front, wide=0.32, wave=0.22, locks=((0.007, 0.30), (0.003, 0.35)))


def parted(g, at=0.030, long_=0.074, lift=0.42):
    """Combed across from a straight parting on one side of him."""
    def way(s):
        over = np.where(s.p[:, 0] > at, 1.0, -1.0) * np.sign(at)
        # Toward the crown the line of the parting ends in the whorl.
        line = np.stack([np.sign(at) * over * np.where(over > 0, 0.6, 1.0), -0.10 - 1.5 * step(np.abs(s.x), 0.045, 0.072), -0.50 + 0.30 * s.front], 1)
        return mix(unit(line), turned(s), step(s.z, -0.025, -0.060))
    near = lambda s: step(np.abs(s.p[:, 0] - at), 0.030, 0.0) * step(s.z, -0.03, 0.01)
    short = lambda s: np.where((s.p[:, 0] - at) * np.sign(at) > 0, 0.62, 1.0 - 0.45 * step(-s.p[:, 0] * np.sign(at), 0.010, 0.060))
    cut(g, way, lambda s: long_ * short(s) * (1 - 0.25 * s.back), ear=0.006, side=0.022, rise=lambda s: lift * (0.55 + 0.75 * near(s) + 0.45 * s.front), lies=0.01, bend=0.55, fall=0.012, wave=0.09, wander=0.03, locks=((0.012, 0.28), (0.004, 0.40)), uneven=0.15)


def slick(g):
    """All back, with wax in it."""
    way = straight(lambda s: s.x * 5.0, 0.0, -1.0)
    cut(g, way, 0.080, ear=0.005, side=0.016, rise=lambda s: 0.26 + 0.50 * s.front, lies=0.0, bend=0.6, wave=0.06, wander=0.02, locks=((0.009, 0.45), (0.0035, 0.60)), uneven=0.12)


def curtain(g):
    """Parted in the middle and let fall to both sides of the brow."""
    way = lambda s: unit(np.stack([s.s * (0.75 + 0.5 * step(np.abs(s.x), 0.02, 0.05)), -0.5 * step(np.abs(s.x), 0.03, 0.07), 0.62 * s.front - 0.55 * s.back], 1))
    near = lambda s: step(np.abs(s.x), 0.022, 0.0) * step(s.z, -0.03, 0.01)
    cut(g, way, lambda s: 0.078 + 0.018 * s.front, ear=0.012, side=0.040, rise=lambda s: 0.45 + 0.35 * near(s) + 0.10 * s.front, lies=0.02, fall=0.040, wave=0.12, wander=0.035, locks=((0.012, 0.35), (0.0045, 0.45)), keep=0.040)


def wolf(g):
    """Rough on top and long at the nape."""
    way = lambda s: unit(turned(s) + np.stack([0.15 + 0 * s.x, 0 * s.x, 0.45 * s.top], 1))
    cut(g, way, 0.058, ear=0.012, side=0.034, rise=0.75, lies=0.08, fall=0.045, wave=0.50, curl=0.32, turns=1.1, locks=((0.013, 0.48), (0.005, 0.50)), uneven=0.25, body=True, brow=0.034)
    g.grow(2600, lambda s: (1 - s.top) * step(s.z, 0.0, -0.05) * step(s.e, 0.35, 0.0) * step(np.abs(s.x), 0.062, 0.045), down, lambda s: 0.050 + 0.018 * step(s.e, 0.1, -0.4), rise=0.45, lies=0.06, fall=0.03, wide=0.36, wave=0.25, locks=((0.011, 0.45), (0.004, 0.5)), body=True, uneven=0.25)


def elder(g):
    """Short, thin and combed back, and gone from the temples."""
    way = straight(0.35, 0.0, -1.0)
    has = lambda s: np.where(s.top > 0.02, step(s.z, 0.078, 0.045) * step(np.abs(s.x) + 0.6 * np.maximum(s.z, 0), 0.088, 0.058), 1.0)
    top = lambda s: over(s)
    sides = lambda s: 0.005 + 0.009 * low(s) ** 1.5
    comb = lambda s: mix(down(s), way(s), top(s))
    stands = lambda s: mix(np.full(len(s.p), 0.40), 0.35 + 0.12 * s.front, top(s))
    g.grow(8000, lambda s: (1 - top(s)) * has(s) * (0.45 + 0.55 * step(s.hem, 0.0, 0.008)), comb, lambda s: mix(sides(s), np.full(len(s.p), 0.036), top(s)), rise=stands, lies=0.05, wide=0.28, wave=0.10, wander=0.07, locks=((0.007, 0.10), (0.003, 0.2)), uneven=0.25)
    g.grow(5000, lambda s: top(s) * has(s), comb, lambda s: mix(sides(s), np.full(len(s.p), 0.040), top(s)), rise=stands, lies=0.02, wide=0.32, wave=0.10, wander=0.05, locks=((0.010, 0.30), (0.004, 0.45)), uneven=0.25)


def bowl(g):
    """A thick round fringe that he should have had cut a month ago."""
    way = lambda s: unit(turned(s) + np.stack([0.12 + 0 * s.x, 0 * s.x, 0.75 * s.top * step(s.z, -0.05, 0.01)], 1))
    cut(g, way, lambda s: 0.074 + 0.010 * s.front, ear=0.014, side=0.046, count=(8500, 6000), top=over, layers=0.35, rise=0.44, lies=0.05, fall=0.035, wave=0.13, wander=0.035, locks=((0.012, 0.30), (0.0045, 0.45)), uneven=0.14)


PLAYER = {"crop": crop, "fringe": fringe, "quiff": quiff, "tousled": tousled}
MEN = {"nam": bowl, "khanh": parted, "duc": buzz, "tu": wolf, "long": slick, "chu_tam": elder, "chu_hung": elder, "bql_guard": crop, "varsity_jock": crew, "haiau_rider": tousled, "vinuni_bro": curtain, "villa_prefect": fringe,
       "street_m1": lambda g: parted(g, at=-0.028, long_=0.068, lift=0.50), "street_m2": crew, "street_m3": elder, "street_m4": tousled, "street_m5": quiff}


# --- a look without the game

def draw(head, mesh_of, views, size=(720, 810), twice=2):
    """Head and hair splatted in points, the nearest last. Only a sketch: one sun, one sky, no shadows between them but the sky each hair sees."""
    from scipy.ndimage import uniform_filter
    from PIL import Image
    import hair
    p, n, f, b = hair.scatter(np.random.default_rng(1), head.a["at"], head.a["normal"], head.a["index"], 400000)
    uv = np.einsum("nk,nkd->nd", b, head.a["uv"][head.a["index"][f]])
    skin = np.stack([head.look(uv, c) for c in range(3)], 1) / 255
    locks = head.look(uv, 3)[:, None] / 255
    skin = (skin ** 2.2) * (1 - 0.92 * locks) + np.array([0.010, 0.008, 0.008]) * 0.92 * locks
    s = mesh_of
    sun, out = unit(np.array([0.55, 0.62, 0.55])), []
    eye = head.eye + [0, 0.0, -0.02]
    for name, off, to, fov in views:
        cam, aim = eye + off, eye + to
        z = unit(cam - aim)
        up = [0, 0, -1.0] if abs(z[1]) > 0.95 else [0, 1.0, 0]
        x = unit(np.cross(up, z))
        y = np.cross(z, x)
        w, h = size[0] * twice, size[1] * twice
        zoom = h / 2 / np.tan(np.radians(fov) / 2)
        def put(q):
            d = q - cam
            far = -(d @ z)
            return np.stack([w / 2 + d @ x / far * zoom, h / 2 - d @ y / far * zoom], 1), far
        lit = (np.clip(n @ sun, 0, 1)[:, None] * 2.6 + 0.55 * (0.6 + 0.4 * n[:, 1:2])) * skin
        xy, far = put(p)
        front = (n * (cam - p)).sum(1) > 0
        # Each point of the skin covers a few dots, so that nobody looks through the head.
        around = [(a, b) for a in range(-2, 3) for b in range(-2, 3)]
        px, depth, ink = [np.concatenate([xy[front] + o for o in around])], [np.tile(far[front] + 0.0004, len(around))], [np.tile(lit[front], (len(around), 1))]
        # Hairs: points along them and across their width.
        a, c = s["at"][:, :-1], s["at"][:, 1:]
        long = np.linalg.norm(c - a, axis=2)
        dot = np.linalg.norm(off) / zoom
        many = np.maximum(np.ceil(long / dot), 1).astype(int).ravel()
        who = np.repeat(np.arange(many.size), many)
        t = (np.arange(len(who)) - np.repeat(np.cumsum(many) - many, many) + 0.5) / many[who]
        lerp = lambda v: (v[:, :-1].reshape(many.size, -1)[who] * (1 - t[:, None]) + v[:, 1:].reshape(many.size, -1)[who] * t[:, None])
        q, norm, wide, open_ = lerp(s["at"]), unit(lerp(s["normal"])), lerp(s["wide"]), lerp(s["open"])
        along, tone = unit(c - a).reshape(-1, 3)[who], np.repeat(s["tone"], a.shape[1])[who]
        see = unit(cam - q)
        side = unit(np.cross(along, see))
        ink_hair = np.array([0.020, 0.0155, 0.014])
        sl, sv = along @ sun, (along * see).sum(1)
        body = np.clip((norm @ sun + 0.35) / 1.35, 0, 1)
        first = np.exp(-0.5 * ((sl + sv + 0.07 + 0.5 * (tone - 0.5)) / 0.15) ** 2) * 0.16
        sky = np.clip(0.5 + 0.5 * norm[:, 1], 0, 1) * 0.045
        shade = (ink_hair * (0.55 + 0.9 * tone)[:, None]) * (0.9 + 2.2 * np.clip((norm @ sun + 0.3) / 1.69, 0, 1))[:, None] + (first * body + sky)[:, None]
        shade = shade * open_
        for k in np.linspace(-0.5, 0.5, max(int(np.ceil(0.00040 / dot)), 1)) if dot < 0.00035 else [0.0]:
            xy, far = put(q + side * wide * k)
            px.append(xy); depth.append(far); ink.append(shade)
        px, depth, ink = np.concatenate(px), np.concatenate(depth), np.concatenate(ink)
        i, j = px[:, 0].astype(int), px[:, 1].astype(int)
        ok = (i >= 0) & (i < w) & (j >= 0) & (j < h)
        order = np.argsort(-depth[ok])
        image = np.full((h * w, 3), (0.42, 0.36, 0.28))
        image[(j[ok] * w + i[ok])[order]] = ink[ok][order]
        image = uniform_filter(image.reshape(h, w, 3), (twice, twice, 0))[::twice, ::twice]
        out.append(np.clip(image * 1.05, 0, 1) ** (1 / 2.2))
    return Image.fromarray((np.concatenate(out, 1) * 255).astype(np.uint8))


VIEWS = [("near", np.array([0.26, 0.0, 0.70]), np.array([0, 0.01, 0]), 24), ("side", np.array([1.45, 0.02, 0.25]) * 0.8, np.array([0, 0.0, 0]), 18), ("back", np.array([-0.8, 0.1, -1.3]) * 0.75, np.array([0, 0.0, 0]), 18), ("top", np.array([0.15, 0.9, 0.5]), np.array([0, 0.03, 0]), 20)]


if __name__ == "__main__":
    import hair
    work, art, out = (Path(v) for v in sys.argv[1:4])
    for one in sys.argv[4:]:
        name, _, style = one.partition(":")
        h = hair.Head(work, art, name, [o for o in hair.WEARS.get(name, []) if (art / f"{o}.cast.bin").exists()])
        g = Fibres(h, hair.Spot)
        (PLAYER[style or "crop"] if name == "player" else MEN[name])(g)
        s = g.all()
        draw(h, s, VIEWS).save(out / f"{one.replace(':', '-')}.jpg", quality=92)
        print(one, len(s["at"]), "hairs", flush=True)
