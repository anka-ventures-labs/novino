"""Hair in cards: narrow strips along the paths of locks, which wear a picture of fine tapering strands. Also lashes and brows, and the packed heads.

    python3 tools/people/hair.py WORK game/assets/cast strands          draws the picture of strands
    python3 tools/people/hair.py WORK game/assets/cast [id ...]         <id>.cast (head) and <id>_hair[_style].cast, after faces.py

Every lock is walked out from its root: it starts the way it is combed, stands off the skin, falls by its weight, keeps clear of head, shoulders and
clothes, and gathers with its neighbours. The picture of strands and the lashes follow Veil's people/make/hair.py, same owner."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from scipy.spatial import cKDTree

from faces import PEOPLE
from out import normals
from pack import coarser, save

SIZE = 1024
# Rows of the picture: where each kind of card begins, how high its rows are and how many it has.
LOCK, HALF, WISP, SHORT = range(4)
ROWS = {LOCK: (0, 128, 3), HALF: (384, 128, 2), WISP: (640, 128, 2), SHORT: (896, 64, 2)}
KINDS = {LOCK: dict(n=150, wide=(0.8, 1.7), long=(0.72, 1.0), gather=0.12, wave=5.0, taper=0.30, root=0.12), HALF: dict(n=70, wide=(0.8, 1.6), long=(0.60, 1.0), gather=0.22, wave=8.0, taper=0.40, root=0.12),
         WISP: dict(n=15, wide=(0.8, 1.4), long=(0.5, 1.0), gather=0.25, wave=16.0, taper=0.55, root=0.10), SHORT: dict(n=10, wide=(0.9, 1.5), long=(0.45, 1.0), gather=0.10, wave=4.0, taper=0.85, root=0.30)}


def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def step(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def strands(rng, tall, n, wide, long, gather, wave, taper, root):
    u, y = (np.arange(SIZE) + 0.5) / SIZE, np.arange(tall)[:, None] + 0.5
    cover, tint, deep = np.zeros((tall, SIZE)), np.full((tall, SIZE), 0.5), np.full((tall, SIZE), 0.5)
    for i in range(n):
        a0 = rng.uniform(0, root)
        a1 = a0 + (1 - a0) * rng.uniform(*long)
        at = tall / 2 + np.clip(rng.normal(0, 0.42), -0.92, 0.92) * tall * 0.5
        bend = gaussian_filter1d(rng.normal(size=SIZE + 400), rng.uniform(90, 170))[200:-200]
        bend = (bend - bend[0]) / (np.abs(bend).max() + 1e-9) * wave * rng.uniform(0.3, 1.0)
        line = at + (tall / 2 - at) * gather * u ** 1.5 + bend * u
        t = np.clip((u - a0) / (a1 - a0), 0, 1)
        w = rng.uniform(*wide) * np.clip((1 - t) / taper, 0, 1) ** 0.7 * np.clip(t * 25, 0, 1)
        a = np.clip(0.5 + w / 2 - np.abs(y - line), 0, 1) * np.minimum(w, 1)
        a = np.where((u > a0) & (u < a1) & (np.abs(y - tall / 2) < tall / 2 - 2), a, 0)
        shade = np.clip(rng.normal(0.5, 0.20), 0.02, 0.98)
        tint, deep = tint * (1 - a) + shade * a, deep * (1 - a) + (0.30 + 0.70 * i / max(n - 1, 1)) * a
        cover = 1 - (1 - cover) * (1 - a)
    fill = gaussian_filter(cover, (3, 6)) + 1e-4
    out = [np.where(cover > 0.02, q, gaussian_filter(q * cover, (3, 6)) / fill) for q in (tint, deep)]
    return np.stack([*out, 0 * cover, cover], -1)


def picture(art):
    rows = [strands(np.random.default_rng(100 * k + j), ROWS[k][1], **KINDS[k]) for k in ROWS for j in range(ROWS[k][2])]
    Image.fromarray(np.clip(np.concatenate(rows) * 255, 0, 255).round().astype(np.uint8), "RGBA").save(art / "strands.webp", quality=90, method=6, exact=True, alpha_quality=95)


def read(path):
    info = json.loads(path.with_suffix(".json").read_text())
    blob = path.with_suffix(".bin").read_bytes()
    return info, {k: np.frombuffer(blob, "<" + v["kind"], int(np.prod(v["shape"])), v["at"]).reshape(v["shape"]).copy() for k, v in info["arrays"].items()}


def scatter(rng, at, normal, index, count):
    t = at[index]
    area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1)
    f = rng.choice(len(area), count, p=area / area.sum())
    b = rng.dirichlet([1, 1, 1], count)
    return np.einsum("nk,nkd->nd", b, t[f]), unit(np.einsum("nk,nkd->nd", b, normal[index[f]])), f, b


class Head:
    """One person's head, with what hair must keep clear of."""

    def __init__(self, work, art, name, outfits):
        self.name = name
        self.info, a = read(work / "out" / f"face_{name}")
        self.a, self.names = a, self.info["bones"]
        self.skin = a["index"][(a["kind"][a["index"]] == 0).all(1)]
        self.rng = np.random.default_rng(sum(map(ord, name)))
        self.eye = a["at"][a["kind"] == 2].mean(0)
        top = a["at"][a["kind"] == 0]
        high = top[top[:, 1] > self.eye[1] - 0.02]
        self.c = np.array([0, self.eye[1] + 0.028, (high[:, 2].min() + high[:, 2].max()) / 2 - 0.004])
        self.tall = high[:, 1].max() - self.eye[1]
        self.share = np.asarray(Image.open(art / f"face_{name}.webp").convert("RGBA")).astype(float)
        p, n, f, b = scatter(self.rng, a["at"], a["normal"], self.skin, 60000)
        self.uv = np.einsum("nk,nkd->nd", b, a["uv"][self.skin[f]])
        self.pool = (p, n)
        self.hairy = self.look(self.uv, 3) / 255
        self.tree = cKDTree(p)
        self.body = []
        for o in outfits:
            _, m = cast(art / f"{o}.cast")
            q, k, _, _ = scatter(self.rng, m["at"], m["normal"], m["index"], 60000)
            m = (q[:, 1] > 1.0) & (np.abs(q[:, 0]) < 0.30)
            self.body.append((q[m], k[m]))
        if self.body:
            self.body = [np.concatenate(v) for v in zip(*self.body)]
            self.under = cKDTree(self.body[0])

    def look(self, uv, channel):
        s = self.share.shape[0]
        return self.share[np.clip((uv[:, 1] * s).astype(int), 0, s - 1), np.clip((uv[:, 0] * s).astype(int), 0, s - 1), channel]

    def sow(self, density, count):
        p, n = self.pool
        d = density(Spot(self, p, n)) * (self.hairy > 0.45)
        order = self.rng.permutation(len(p))
        order = order[self.rng.random(len(p)) < d[order] / max(d.max(), 1e-9)]
        if not len(order): return p[:0], n[:0]
        # No two much closer than their even spacing.
        gap = 0.75 * np.sqrt(0.075 * (len(order) / len(p)) / count)
        pick, near = [], cKDTree(p[order])
        gone = np.zeros(len(order), bool)
        for i in range(len(order)):
            if gone[i]: continue
            pick.append(order[i])
            if len(pick) >= count: break
            gone[near.query_ball_point(p[order[i]], gap)] = True
        return p[pick], n[pick]

    def clear(self, p, room, body):
        """Out of the skin and clothes, by at least room."""
        shape = p.shape
        p = p.reshape(-1, 3).copy()
        room = np.broadcast_to(room, shape[:-1]).ravel()
        at, n = self.pool
        d, i = self.tree.query(p, 4)
        w = 1 / (d + 1e-4)
        w = (w / w.sum(1, keepdims=True))[..., None]
        m, base = unit((n[i] * w).sum(1)), (at[i] * w).sum(1)
        deep = ((p - base) * m).sum(1)
        p += m * np.where(d[:, 0] < 0.06, np.maximum(room - deep, 0), 0)[:, None]
        if body:
            low = np.flatnonzero(p[:, 1] < self.eye[1] - 0.10)
            if len(low):
                d, i = self.under.query(p[low], 6)
                w = 1 / (d + 1e-3)
                w = (w / w.sum(1, keepdims=True))[..., None]
                q, k = self.body
                away, base = unit((k[i] * w).sum(1)), (q[i] * w).sum(1)
                deep = ((p[low] - base) * away).sum(1)
                p[low] += away * np.where(d[:, 0] < 0.09, np.maximum(room[low] + 0.003 - deep, 0), 0)[:, None]
        return p.reshape(shape), m.reshape(shape)


class Spot:
    """Places on a head by angle: `a` round from the face (0) to the back (pi), `e` up from the middle of the skull (pi/2 on top), `s` left or right."""

    def __init__(self, head, p, n):
        self.p, self.n, self.head = p, n, head
        q = p - head.c
        self.x, self.y, self.z = q.T
        self.a = np.abs(np.arctan2(self.x, self.z))
        self.e = np.arcsin(np.clip(unit(q)[:, 1], -1, 1))
        self.s = np.where(self.x >= 0, 1.0, -1.0)
        self.top = step(self.e, 0.52, 0.80)
        self.front = step(self.z, 0.0, 0.07)
        self.back = step(self.z, -0.02, -0.08)


def patchy(p, size, seed):
    """Smooth chance by place, so that neighbours do alike."""
    r = np.random.default_rng(seed)
    k = r.normal(size=(6, 3)) / size
    f = r.uniform(0, 6.28, 6)
    return np.sin(p @ k.T + f).mean(1) * 1.7


class Groom:
    def __init__(self, head, seed=1):
        self.h, self.rng, self.cards = head, np.random.default_rng(seed), []

    def patch(self, count, where, way, long_, wide=0.011, kind=HALF, rise=0.4, fall=0.1, room=0.003, steps=6, hold=0.0, curl=0.0, turns=3.0, clump=0.35, locks=0, roll=0.25, wander=0.12, inner=False, body=False, thin=1.0, roots=None,
              keep=0.0, sway=0.0, taper=0.75, under=0.0):
        """way(Spot) -> comb direction; numbers may be functions of Spot too. hold: how closely a lock goes on following the comb."""
        p, n = roots if roots else self.h.sow(where, count)
        if not len(p): return
        rng, spot = self.rng, Spot(self.h, p, n)
        of = lambda v: np.broadcast_to(np.asarray(v(spot) if callable(v) else v, float), (len(p),)).copy()
        rise, fall, room, long_, wide = of(rise), of(fall), of(room), of(long_), of(wide)
        long_ *= rng.uniform(0.82, 1.08, len(p)) * (1 + 0.10 * patchy(p, 0.012, 5))
        comb = way(spot) + rng.normal(0, wander, (len(p), 3)) + np.stack([patchy(p, 0.014, 11 + c) for c in range(3)], 1) * wander * 1.3
        comb = unit(comb - n * (comb * n).sum(1, keepdims=True))
        d = unit(comb + n * rise[:, None])
        fine = 2
        ds = long_ / ((steps - 1) * fine)
        phase, axis = patchy(p, 0.016, 21) * 6 + rng.uniform(0, 1.2, len(p)), unit(np.cross(comb, n))
        q, path, norm = p - n * 0.0015, [], []
        for k in range((steps - 1) * fine + 1):
            if k % fine == 0:
                path.append(q)
                norm.append(n if k == 0 else m)
            t = k / ((steps - 1) * fine)
            if hold:
                want = way(Spot(self.h, q, n))
                d = unit(d * (1 - hold) + unit(want) * hold)
            d = unit(d + np.array([0, -1.0, 0]) * (fall * ds / 0.01)[:, None])
            if curl: d = unit(d + (axis * np.sin(phase + t * turns * 6.28)[:, None] + np.cross(axis, d) * np.cos(phase + t * turns * 6.28)[:, None]) * curl * min(t * 4, 1))
            new = q + d * ds[:, None]
            grown = room * step(t, 0.0, 0.45)
            new, m = self.h.clear(new, 0.0012 + grown, body)
            if keep:
                # Not across the face.
                r = new - self.h.c
                there = step(r[:, 2], 0.045, 0.075) * (1 - step(r[:, 1], 0.0, 0.03))
                least = keep * there
                new[:, 0] = np.where(np.abs(r[:, 0]) < least, spot.s * least, new[:, 0])
            d = unit(new - q)
            q = new
        path, norm = np.stack(path, 1), np.stack(norm, 1)
        if clump and len(p) > 12:
            many = locks or max(len(p) // 7, 2)
            lead = rng.choice(len(p), many, replace=False)
            _, i = cKDTree(path[lead][:, [0, steps // 2]].reshape(many, -1)).query(path[:, [0, steps // 2]].reshape(len(p), -1))
            t = np.linspace(0, 1, steps)[None, :, None]
            goal = path[lead[i]]
            path = path + (goal - path) * clump * t ** 1.2
            path[:, 1:], norm[:, 1:] = self.h.clear(path[:, 1:], 0.0012 + room[:, None] * step(t[:, 1:, 0], 0, 0.45), body)
        self.lay(path, norm, wide, kind, roll, inner, thin, sway, taper, under)

    def lay(self, path, norm, wide, kind, roll=0.25, inner=False, thin=1.0, sway=0.0, taper=0.75, under=0.0):
        count, n = path.shape[:2]
        t = np.linspace(0, 1, n)
        along = unit(np.gradient(path, axis=1))
        out = unit(norm + 0.6 * unit(path - self.h.c))
        out = unit(out - along * (out * along).sum(-1, keepdims=True))
        flat = np.cross(along, out)
        a = self.rng.normal(0, roll, count)[:, None, None]
        across, face = flat * np.cos(a) + out * np.sin(a), out * np.cos(a) - flat * np.sin(a)
        w = np.broadcast_to(np.asarray(wide, float), (count,))[:, None] * (0.75 + 0.25 * step(t, 0, 0.3)) * (1 + (taper - 1) * t)
        self.cards.append(dict(path=path, across=across, normal=unit(face * 0.55 + out), wide=w, kind=np.full(count, kind), inner=np.full(count, inner), thin=np.broadcast_to(thin, (count,)), sway=np.full(count, sway), under=np.full(count, under), n=n))

    def mesh(self):
        """One mesh; the faces of the inner cards, which alone make the hair of somebody far away, are told apart."""
        out = {k: [] for k in ("at", "normal", "uv", "uv2", "color", "tangent")}
        faces, before = [], 0
        mids = np.concatenate([c["path"].reshape(-1, 3) for c in self.cards])
        tree = cKDTree(mids)
        for c in self.cards:
            m, n = c["path"].shape[:2]
            t = np.linspace(0, 1, n)
            half = c["across"] * c["wide"][..., None] / 2
            at = np.stack([c["path"] - half, c["path"] + half], 2).reshape(-1, 3)
            # How much hair lies over each point.
            p, o = c["path"].reshape(-1, 3), unit(c["normal"].reshape(-1, 3))
            d, i = tree.query(p + o * 0.006, 28, distance_upper_bound=0.014)
            i = np.where(np.isfinite(d), i, 0)
            over = (np.where(np.isfinite(d), ((mids[i] - p[:, None]) * o[:, None]).sum(-1), 0) > 0.0015).sum(1)
            sky = np.exp(-over / 9.0).reshape(m, n) * (0.55 + 0.45 * step(t, 0, 0.35)) * (1 - c["under"][:, None])
            start, high, rows = np.array([ROWS[k] for k in c["kind"]]).T
            row = start + high * self.rng.integers(0, 100, m) % (high * rows)
            lo, hi = (row + 2.0) / SIZE, (row + high - 2.0) / SIZE
            flip = self.rng.random(m) < 0.5
            lo, hi = np.where(flip, hi, lo), np.where(flip, lo, hi)
            uv = np.stack([np.broadcast_to(t[None, :, None] * 0.998 + 0.001, (m, n, 2)), np.broadcast_to(np.stack([lo, hi], 1)[:, None], (m, n, 2))], -1).reshape(-1, 2)
            chance = self.rng.random(m)
            two = lambda v: np.repeat(np.broadcast_to(v, (m, n)).ravel(), 2)
            out["at"].append(at)
            out["normal"].append(np.repeat(c["normal"].reshape(-1, 3), 2, 0))
            along = unit(np.gradient(c["path"], axis=1)).reshape(-1, 3)
            out["tangent"].append(np.concatenate([np.repeat(along, 2, 0), np.ones((len(at), 1))], 1))
            out["uv"].append(uv)
            out["uv2"].append(np.stack([two(chance[:, None]), two(c["thin"][:, None])], 1))
            out["color"].append(np.stack([two(sky), two(t), two(t * c["sway"][:, None]), np.ones(len(at))], 1))
            a = (before + np.arange(m)[:, None] * n * 2 + np.arange(n - 1) * 2).ravel()
            f = np.stack([a, a + 1, a + 3, a, a + 3, a + 2], 1).reshape(m, -1, 3)
            faces.append((f, c["inner"]))
            before += len(at)
        whole = np.concatenate([f.reshape(-1, 3) for f, _ in faces])
        # Inner cards and a few outer ones; then the inner ones with every second row left out.
        middle = np.concatenate([f[i | (np.arange(len(f)) % 3 == 0)].reshape(-1, 3) for f, i in faces])
        far = []
        for f, i in faces:
            f = f[i]
            if not len(f): continue
            rows = np.concatenate([f[:, ::2, :2], f[:, -1:, [2, 1]]], 1)      # pairs of points, one row in two and the last
            a, b = rows[:, :-1], rows[:, 1:]
            far.append(np.stack([a[..., 0], a[..., 1], b[..., 1], a[..., 0], b[..., 1], b[..., 0]], -1).reshape(-1, 3))
        return {k: np.concatenate(v) for k, v in out.items()}, whole, middle, np.concatenate(far) if far else middle


# --- how people wear it. All lengths in metres.

def whorl(s, back=-0.045):
    """Away from the crown of the head, where hair turns."""
    return unit(s.p - (s.head.c + [0.012, 0.12, back]))


def down(s): return np.tile([0, -1.0, 0], (len(s.p), 1)) + np.stack([0 * s.x, 0 * s.x, -0.45 * np.ones(len(s.p))], 1)


def ahead(s): return np.tile([0, 0, 1.0], (len(s.p), 1))


def mix(a, b, t): return a * (1 - t)[:, None] + b * t[:, None]


def sides(g, long_=0.012, fade=0.5, count=420, room=0.0015, over=0.0):
    """Clipped sides and back, shorter toward the ear and nape."""
    low = lambda s: step(s.e, -0.55, 0.45)
    g.patch(count, lambda s: (1 - s.top) * (0.5 + 0.5 * low(s)), down, lambda s: long_ * (fade + (1 - fade) * low(s)) + over * low(s), wide=0.0085, kind=HALF, rise=0.22, fall=0.05, room=room, steps=4, clump=0.15, wander=0.16, thin=0.9)
    g.patch(110, lambda s: (1 - s.top), down, lambda s: 0.016 + long_ * 0.6, wide=0.021, kind=LOCK, rise=0.05, fall=0.0, room=0.0, steps=4, clump=0, inner=True, wander=0.06, under=0.25)


def cap(g, way, long_, count=90, room=0.002, body=False, steps=5, where=None, **more):
    """Broad cards under it all, so that no scalp shows, and all there is from afar."""
    g.patch(count, where or (lambda s: 0.15 + s.top), way, long_, wide=0.026, kind=LOCK, **dict(dict(rise=0.12, fall=0.05, room=room, steps=steps, clump=0, inner=True, wander=0.06, under=0.3, body=body), **more))


def crop(g):
    way = lambda s: mix(whorl(s), ahead(s), 0.55 * s.top)
    sides(g, 0.012)
    cap(g, way, 0.034)
    g.patch(330, lambda s: s.top + 0.05, way, lambda s: 0.034 - 0.006 * s.back, wide=0.010, kind=HALF, rise=0.55, fall=0.14, room=0.006, clump=0.55, wander=0.30, steps=5)
    g.patch(120, lambda s: s.top, way, 0.032, wide=0.009, kind=WISP, rise=0.8, fall=0.12, room=0.009, clump=0.6, wander=0.45, steps=5)


def fringe(g):
    way = lambda s: unit(whorl(s) + np.stack([0.25 + 0 * s.x, 0 * s.x, 0.7 * s.top], 1))
    sides(g, 0.016, over=0.018)
    cap(g, way, 0.070)
    g.patch(300, lambda s: s.top + 0.12, way, lambda s: 0.066 + 0.014 * s.front, wide=0.013, kind=HALF, rise=0.30, fall=0.16, room=0.008, clump=0.55, wander=0.16, steps=7, hold=0.05)
    g.patch(90, lambda s: s.top * (0.3 + s.front), way, 0.074, wide=0.011, kind=WISP, rise=0.4, fall=0.15, room=0.010, clump=0.5, wander=0.28, steps=7)


def quiff(g):
    way = lambda s: unit(np.stack([0.35 + 0.8 * s.x / 0.07, 0.75 * s.front, -1.0 + 0 * s.x], 1))
    sides(g, 0.009)
    cap(g, way, 0.050, rise=0.35)
    g.patch(300, lambda s: s.top + 0.03, way, lambda s: 0.044 + 0.022 * s.front, wide=0.012, kind=HALF, rise=lambda s: 0.45 + 1.1 * s.front, fall=lambda s: 0.10 + 0.05 * s.front, room=lambda s: 0.007 + 0.013 * s.front, clump=0.6, wander=0.15, steps=7, hold=0.14)
    g.patch(80, lambda s: s.top, way, 0.055, wide=0.010, kind=WISP, rise=lambda s: 0.6 + 1.0 * s.front, fall=0.10, room=lambda s: 0.010 + 0.014 * s.front, clump=0.5, wander=0.28, steps=7, hold=0.12)


def tousled(g):
    way = lambda s: unit(whorl(s) + 0.35 * ahead(s) * s.top[:, None])
    sides(g, 0.018, over=0.016, room=0.003)
    cap(g, way, 0.055, rise=0.3, room=0.006)
    g.patch(320, lambda s: s.top + 0.15, way, 0.062, wide=0.012, kind=HALF, rise=0.8, fall=0.14, room=0.011, clump=0.7, wander=0.5, steps=8, curl=0.32, turns=1.1)
    g.patch(110, lambda s: s.top + 0.05, way, 0.058, wide=0.010, kind=WISP, rise=1.1, fall=0.10, room=0.015, clump=0.6, wander=0.7, steps=8, curl=0.4, turns=1.3)


STYLES = {"crop": crop, "fringe": fringe, "quiff": quiff, "tousled": tousled}


def ponytail(g, tie=(0.0, 0.060, -0.112), long_=0.30, bangs=True):
    h = g.h
    knot = h.c + np.array(tie)
    way = lambda s: unit(knot - s.p)
    reach = lambda s: np.linalg.norm(knot - s.p, axis=1) * 1.10
    everywhere = lambda s: 1.0 + 0 * s.x
    g.patch(130, everywhere, way, reach, wide=0.026, kind=LOCK, rise=0.02, room=0.002, steps=7, hold=0.5, fall=0, clump=0, inner=True, wander=0.03, under=0.2, taper=0.55)
    g.patch(260, everywhere, way, reach, wide=0.013, kind=LOCK, rise=0.05, room=0.0045, steps=8, hold=0.5, fall=0, clump=0.25, wander=0.05, taper=0.6)
    # The band, wound with hair, and the tail out of it.
    r = np.random.default_rng(4)
    back = unit(np.array([0, 0.30, -1.0]))
    x, y = np.array([1.0, 0, 0]), np.cross(back, [1.0, 0, 0])
    turn = np.linspace(0, 2 * np.pi, 9)
    ring = np.stack([[knot + back * (0.004 + 0.005 * k) + (x * np.cos(turn + a)[:, None] + y * np.sin(turn + a)[:, None]) * 0.0155 for k in range(3)] for a in (0, 2.1)]).reshape(-1, 9, 3)
    g.lay(ring, unit(ring - knot), 0.010, LOCK, roll=0.05, taper=1.0, under=0.35)
    for count, inner, kind, wide, spread, thin in ((36, True, LOCK, 0.026, 0.010, 1), (110, False, LOCK, 0.013, 0.014, 1), (40, False, WISP, 0.012, 0.016, 0.9)):
        a, q = r.uniform(0, 6.28, count), np.sqrt(r.uniform(0, 1, count)) * spread
        off = x * (np.cos(a) * q)[:, None] + y * (np.sin(a) * q)[:, None]
        g.patch(count, None, lambda s, off=off: np.tile([0, 0.05, -1.0], (len(s.p), 1)) + off[:len(s.p)] * 22, long_, roots=(knot + back * 0.004 + off, unit(back + off * 40)), wide=wide, kind=kind, rise=1.4, fall=0.30, room=0.010, steps=12, clump=0.45, inner=inner, body=True,
                wander=0.05, sway=0.6, taper=0.6, roll=0.7, thin=thin, curl=0.05, turns=0.8, under=0.25 if inner else 0)
    if bangs: airy(g)


def airy(g, long_=0.052, full=1.0):
    """Thin fringe to the brows, longer beside the eyes."""
    where = lambda s: step(s.a, 0.62, 0.45) * step(s.e, 0.35, 0.5) * step(s.e, 1.02, 0.85)
    way = lambda s: np.stack([s.x * 5.0, -0.4 + 0 * s.x, 1.0 + 0 * s.x], 1)
    long2 = lambda s: long_ + 0.042 * step(np.abs(s.x), 0.026, 0.048)
    g.patch(int(46 * full), where, way, long2, wide=0.011, kind=HALF, rise=0.55, fall=0.22, room=0.006, steps=7, clump=0.6, locks=11, wander=0.06, taper=0.6)
    g.patch(int(24 * full), where, way, long2, wide=0.012, kind=WISP, rise=0.6, fall=0.20, room=0.008, steps=7, clump=0.3, wander=0.14)


WOMEN = {"linh": ponytail}
WEARS = {"linh": ["f_uniform"]}


# --- lashes and brows

def lashes(g, a, names, long_):
    """Along the rims of the lids, carried by them."""
    skin = np.flatnonzero(a["kind"] == 0)
    near = cKDTree(a["at"][skin])
    paths, norms, joint, weight, thin = [], [], [], [], []
    rng = np.random.default_rng(2)
    for top, rims in ((True, a["top"]), (False, a["low"])):
        for rim in rims:
            p = rim
            run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
            for q in np.linspace(0.10 if top else 0.25, 0.98, 24 if top else 11):
                i = int(np.argmin(np.abs(run / run[-1] - q)))
                side = np.sign(p[i, 0])
                s = np.array([np.interp(q * run[-1], run, p[:, c]) for c in range(3)])
                size = long_ * (0.62 + 0.38 * np.sin(np.pi * min(q * 0.80 + 0.12, 1))) * (1.0 if top else 0.5) * rng.uniform(0.85, 1.1)
                fan = side * (q - 0.40) * 1.1
                t = np.linspace(0, 1, 3)[:, None]
                paths.append(s + size * ((np.array([fan * 0.8, -0.16, 0.95]) * t + np.array([0, 0.34, 0]) * t ** 2) if top else (np.array([fan * 0.8, -0.55, 0.75]) * t + np.array([0, 0.06, 0]) * t ** 2)))
                norms.append(np.tile([0, 0.9, 0.45] if top else [0, 0.6, 0.8], (3, 1)))
                thin.append(1.0 if top else 0.45)
                own = skin[near.query(s)[1]]
                lid = names.index(("L" if side > 0 else "R") + "EyeBlinkTop")
                joint.append(np.full(a["joint"].shape[1], lid) if top else a["joint"][own])
                weight.append(np.eye(1, a["joint"].shape[1])[0] if top else a["weight"][own])
    return np.array(paths), np.array(norms), np.array(joint), np.array(weight), np.array(thin)


def brows(head, count):
    """Short hairs over the painted brows, wherever the picture is dark."""
    p, n = head.pool
    light = head.look(head.uv, 0)
    u, v = head.uv.T
    where = (np.abs(np.abs(u - 0.5) - 0.088) < 0.058) & (np.abs(v - 0.306) < 0.024)
    mid = np.median(light[where])
    ok = np.flatnonzero(where & (light < mid * 0.80))
    pick = head.rng.choice(ok, min(count, len(ok)), replace=False)
    s, m = p[pick], n[pick]
    side = np.sign(s[:, 0])
    out = np.clip((np.abs(s[:, 0]) - 0.014) / 0.035, 0, 1)
    way = np.stack([side * (0.35 + 0.9 * out), 1.0 - 1.45 * out, 0 * out], 1) + head.rng.normal(0, 0.08, (len(s), 3))
    way = unit(way - m * (way * m).sum(1, keepdims=True))
    t = np.linspace(0, 1, 3)[None, :, None]
    path = (s - m * 0.0003)[:, None] + 0.0080 * (way[:, None] * t + m[:, None] * (0.22 * t - 0.12 * t ** 2))
    return path, np.repeat(m[:, None], 3, 1)


# --- packing

def cast(path):
    """Reads back what pack.save wrote."""
    import struct
    import zlib
    raw = path.read_bytes()
    _, n, size = struct.unpack_from("<4sII", raw)
    facts = json.loads(raw[12:12 + n])
    blob = zlib.decompress(raw[12 + n:])
    get = lambda k, t, w: np.frombuffer(blob, t, facts["parts"][k][1] // 4, facts["parts"][k][0]).reshape(-1, w)
    return facts, {"at": get("at", "<f4", 3).astype(float), "normal": get("normal", "<f4", 3).astype(float), "index": get("index", "<i4", 3)[:, ::-1]}


FACE = ("LEyeBlinkTop", "REyeBlinkTop", "LEye", "REye", "MJaw")


def plain(names, joint, weight):
    """Of the bones of the face only lids, eyes and jaw move here. The rest goes with the head."""
    head = names.index("Head")
    first = names.index("Head") + 1
    from pack import BODY
    to = np.array([k if n in BODY or n in FACE else head for k, n in enumerate(names)])
    j, out_j, out_w = to[joint], np.zeros_like(joint), np.zeros_like(weight, dtype=float)
    for k in range(j.shape[1]):
        m = j == j[:, k:k + 1]
        lead = m.argmax(1) == k
        out_j[:, k], out_w[:, k] = np.where(lead, j[:, k], 0), np.where(lead, (weight * m).sum(1), 0)
    return out_j, out_w


def hung(head, at):
    """Hair goes with the head above the collar and with the back below it."""
    names = head.names
    y = at[:, 1]
    collar = head.eye[1] - 0.165
    up = step(y, collar - 0.10, collar + 0.05)
    neck = (1 - up) * step(y, collar - 0.16, collar - 0.04)
    w = np.stack([up, neck, 1 - up - neck, 0 * up], 1)
    return np.tile([names.index("Head"), names.index("Neck"), names.index("Spine2"), 0], (len(at), 1)), w


def balls(a):
    """Middle of each eye, left then right, that it may turn in its place."""
    out = []
    for side in (1, -1):
        p = a["at"][(a["kind"] == 2) & (a["at"][:, 0] * side > 0)]
        m = p.mean(0)
        q = p - m
        k = np.linalg.lstsq(np.c_[2 * q, np.ones(len(q))], (q ** 2).sum(1), rcond=None)[0]
        out.append([round(float(v), 5) for v in m + k[:3]])
    return out


def build(work, art, name):
    outfits = [o for o in WEARS.get(name, []) if (art / f"{o}.cast").exists()]
    h = Head(work, art, name, outfits)
    a, sex = h.a, h.info["sex"]
    j, w = plain(h.names, a["joint"], a["weight"])
    size = save(art / f"{name}.cast", {"kind": "head", "sex": sex, "iris": h.info["iris"], "grey": h.info["grey"], "tone": PEOPLE[name][1], "eyes": balls(a)}, a["at"], a["normal"], a["uv"], a["index"], j, w, h.names, a["color"], lods=coarser(a["at"], a["index"], (0.45, 0.16, 0.05)))
    said = [size // 1024]
    # Lashes and brows are one mesh, seen only from near by.
    g = Groom(h, 3)
    p, n, lj, lw, thin = lashes(g, a, h.names, 0.0085 if sex == "f" else 0.0062)
    g.lay(p, n, 0.0040, SHORT, roll=0.1, taper=1.0, thin=thin)
    bp, bn = brows(h, 60 if sex == "m" else 34)
    g.lay(bp, bn, 0.0040, SHORT, roll=0.15, taper=1.0, thin=0.7)
    m, whole, _, _ = g.mesh()
    m["color"][:, 0] = 0.7
    m["color"][:len(p) * 6, 3] = 0
    lj, lw = plain(h.names, lj, lw)
    bj = np.tile(np.eye(1, lj.shape[1], dtype=int) * h.names.index("Head"), (len(bp) * 6, 1))
    said.append(save(art / f"{name}_brow.cast", {"kind": "brow", "sex": sex}, m["at"], m["normal"], m["uv"], whole, np.concatenate([np.repeat(lj, 6, 0), bj]), np.concatenate([np.repeat(lw, 6, 0), np.tile(np.eye(1, lj.shape[1]), (len(bj), 1))]), h.names, m["color"], uv2=m["uv2"], tangent=m["tangent"]) // 1024)
    styles = STYLES if name == "player" else {"": WOMEN.get(name) or MEN[name]}
    for s, make in styles.items():
        g = Groom(h, 7)
        make(g)
        m, whole, middle, far = g.mesh()
        hj, hw = hung(h, m["at"])
        file = f"{name}_hair{'_' + s if s else ''}"
        size = save(art / f"{file}.cast", {"kind": "hair", "sex": sex}, m["at"], m["normal"], m["uv"], whole, hj, hw, h.names, m["color"], uv2=m["uv2"], tangent=m["tangent"], lods=[(0.004, middle), (0.012, far)])
        said.append(f"{s} {len(whole)}/{len(middle)}/{len(far)} faces {size // 1024} KB")
    print(name, *said, flush=True)


MEN = {}

if __name__ == "__main__":
    work, art = Path(sys.argv[1]), Path(sys.argv[2])
    if sys.argv[3:] == ["strands"]: picture(art)
    else:
        for one in sys.argv[3:]: build(work, art, one)
