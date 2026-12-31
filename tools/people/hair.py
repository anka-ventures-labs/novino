"""Hair in cards: narrow strips along the paths of locks, which wear a picture of fine tapering strands. Also lashes and brows, and the packed heads.

    python3 tools/people/hair.py WORK game/assets/cast strands          draws the picture of strands
    python3 tools/people/hair.py WORK game/assets/cast [id ...]         <id>.cast (head) and <id>_hair[_style].cast, after faces.py
    python3 tools/people/hair.py WORK game/assets/cast bald [id ...]    the head alone, with its lashes and brows
    python3 tools/people/hair.py WORK game/assets/cast comb [id ...]    the hair alone, on the head that is packed already

Every lock is walked out from its root: it starts the way it is combed, stands off the skin, falls by its weight, keeps clear of head, shoulders and
clothes, and gathers with its neighbours. The picture of strands and the lashes follow Veil's people/make/hair.py, same owner."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from scipy.spatial import cKDTree

import moods
from faces import PEOPLE
from out import normals
from pack import coarser, save

SIZE = 1024
# Rows of the picture: where each kind of card begins, how high its rows are and how many it has.
LOCK, HALF, WISP, SHORT = range(4)
ROWS = {LOCK: (0, 128, 3), HALF: (384, 128, 2), WISP: (640, 128, 2), SHORT: (896, 64, 2)}
# Strands lie in small bunches, which still show when a strand is thinner than a pixel.
KINDS = {LOCK: dict(bunches=15, n=11, wide=(0.8, 1.7), long=(0.72, 1.0), gather=0.55, wave=7.0, taper=0.30, root=0.10, spread=0.075), HALF: dict(bunches=8, n=9, wide=(0.8, 1.7), long=(0.60, 1.0), gather=0.65, wave=11.0, taper=0.40, root=0.12, spread=0.085),
         WISP: dict(bunches=4, n=4, wide=(0.8, 1.5), long=(0.5, 1.0), gather=0.5, wave=17.0, taper=0.55, root=0.10, spread=0.07), SHORT: dict(bunches=5, n=1, wide=(1.8, 3.2), long=(0.6, 1.0), gather=0.0, wave=4.0, taper=0.95, root=0.15, spread=0.0)}


def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def step(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def strands(rng, tall, bunches, n, wide, long, gather, wave, taper, root, spread):
    u, y = (np.arange(SIZE) + 0.5) / SIZE, np.arange(tall)[:, None] + 0.5
    cover, tint, deep = np.zeros((tall, SIZE)), np.full((tall, SIZE), 0.5), np.full((tall, SIZE), 0.5)

    def bend(much):
        out = gaussian_filter1d(rng.normal(size=SIZE + 400), rng.uniform(90, 170))[200:-200]
        return (out - out[0]) / (np.abs(out).max() + 1e-9) * much * rng.uniform(0.3, 1.0)

    many, order = bunches * n, []
    for b in range(bunches):
        mid = (b + 0.5 + rng.uniform(-0.45, 0.45)) / bunches
        mid = tall * (0.5 + (mid - 0.5) * 0.86)
        path, end, shade = mid + bend(wave) * u + (tall / 2 - mid) * 0.10 * u ** 1.5, rng.uniform(*long), rng.normal(0.5, 0.16)
        order += [(path, end, shade)] * n
    for i, k in enumerate(rng.permutation(many)):
        path, end, own = order[k]
        a0 = rng.uniform(0, root)
        a1 = a0 + (1 - a0) * end * rng.uniform(0.82, 1.0)
        off = rng.normal(0, spread) * tall
        line = path + off * (1 - gather * u ** 0.8) + bend(wave * 0.35) * u
        t = np.clip((u - a0) / (a1 - a0), 0, 1)
        w = rng.uniform(*wide) * np.clip((1 - t) / taper, 0, 1) ** 0.7 * np.clip(t * 25, 0, 1)
        a = np.clip(0.5 + w / 2 - np.abs(y - line), 0, 1) * np.minimum(w, 1)
        a = np.where((u > a0) & (u < a1) & (np.abs(y - tall / 2) < tall / 2 - 2), a, 0)
        shade = np.clip(own + rng.normal(0, 0.14), 0.02, 0.98)
        tint, deep = tint * (1 - a) + shade * a, deep * (1 - a) + (0.30 + 0.70 * i / max(many - 1, 1)) * a
        cover = 1 - (1 - cover) * (1 - a)
    fill = gaussian_filter(cover, (3, 6)) + 1e-4
    out = [np.where(cover > 0.02, q, gaussian_filter(q * cover, (3, 6)) / fill) for q in (tint, deep)]
    return np.stack([*out, 0 * cover, cover], -1)


def picture(art):
    rows = [strands(np.random.default_rng(100 * k + j), ROWS[k][1], **KINDS[k]) for k in ROWS for j in range(ROWS[k][2])]
    Image.fromarray(np.clip(np.concatenate(rows) * 255, 0, 255).round().astype(np.uint8), "RGBA").save(art / "strands.webp.bin", "WEBP", quality=90, method=6, exact=True, alpha_quality=95)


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
        self.share = np.asarray(Image.open(art / f"face_{name}.webp.bin").convert("RGBA")).astype(float)
        p, n, f, b = scatter(self.rng, a["at"], a["normal"], self.skin, 60000)
        self.uv = np.einsum("nk,nkd->nd", b, a["uv"][self.skin[f]])
        self.pool = (p, n)
        self.hairy = self.look(self.uv, 3) / 255
        self.tree = cKDTree(p)
        # The painted hairline of the men lies far back. Theirs begins a little farther forward, except over the ears and on the neck.
        self.grown = self.hairy > 0.45
        if self.info["sex"] == "m":
            q = p - self.c
            near = cKDTree(p[self.grown]).query(p)[0] < 0.013
            self.grown |= near & (q[:, 2] > 0.022) & (p[:, 1] > self.eye[1] + 0.002)
        self.bare = cKDTree(p[~self.grown])
        self.body = []
        for o in outfits:
            _, m = cast(art / f"{o}.cast.bin")
            q, k, _, _ = scatter(self.rng, m["at"], m["normal"], m["index"], 60000)
            m = (q[:, 1] > 1.0) & (np.abs(q[:, 0]) < 0.30)
            self.body.append((q[m], k[m]))
        if self.body:
            self.body = [np.concatenate(v) for v in zip(*self.body)]
            self.under = cKDTree(self.body[0])

    def on(self, way, off):
        """The place on the skull that lies this way from its middle, and a little out."""
        p, n = self.pool
        i = np.argmax(unit(p - self.c) @ unit(np.array(way, float)))
        return p[i] + n[i] * off

    def reach(self, ray):
        """How far the skull goes in each direction, ears and all, smoothly."""
        if not hasattr(self, "round"):
            q = self.pool[0] - self.c
            q = q[q[:, 1] > -0.05]
            self.round = np.linalg.norm(q, axis=1)
            self.rays = cKDTree(q / self.round[:, None])
        d, i = self.rays.query(ray, 60)
        return self.round[i].mean(1)

    def look(self, uv, channel):
        s = self.share.shape[0]
        return self.share[np.clip((uv[:, 1] * s).astype(int), 0, s - 1), np.clip((uv[:, 0] * s).astype(int), 0, s - 1), channel]

    def sow(self, density, count):
        p, n = self.pool
        d = density(Spot(self, p, n)) * self.grown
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

    def clear(self, p, room, body, cling=0.0):
        """Out of the skin and clothes, by at least room, and drawn back to that by cling."""
        shape = p.shape
        p = p.reshape(-1, 3).copy()
        room = np.broadcast_to(room, shape[:-1]).ravel()
        at, n = self.pool
        d, i = self.tree.query(p, 4)
        w = 1 / (d + 1e-4)
        w = (w / w.sum(1, keepdims=True))[..., None]
        m, base = unit((n[i] * w).sum(1)), (at[i] * w).sum(1)
        deep = ((p - base) * m).sum(1)
        p += m * np.where(d[:, 0] < 0.06, np.maximum(room - deep, 0) - cling * np.maximum(deep - room, 0), 0)[:, None]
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
        self.hem = head.bare.query(p)[0]        # metres from the hairline


def patchy(p, size, seed):
    """Smooth chance by place, so that neighbours do alike."""
    r = np.random.default_rng(seed)
    k = r.normal(size=(6, 3)) / size
    f = r.uniform(0, 6.28, 6)
    return np.sin(p @ k.T + f).mean(1) * 1.7


class Groom:
    def __init__(self, head, seed=1):
        self.h, self.rng, self.cards = head, np.random.default_rng(seed), []
        self.shells = []

    def patch(self, count, where, way, long_, wide=0.011, kind=HALF, rise=0.4, fall=0.1, room=0.003, steps=6, hold=0.0, curl=0.0, turns=3.0, clump=0.35, locks=0, roll=0.25, wander=0.12, inner=False, body=False, thin=1.0, roots=None,
              keep=0.0, sway=0.0, taper=0.75, under=0.0, cling=0.0, close=False):
        """way(Spot) -> comb direction; numbers may be functions of Spot too. hold: how closely a lock goes on following the comb. close: it lies on the
        head all along, so nobody can see its inside."""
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
            new, m = self.h.clear(new, 0.0012 + grown, body, cling)
            if keep:
                # Not across the face.
                r = new - self.h.c
                there = step(r[:, 2], 0.040, 0.070) * (1 - step(r[:, 1], 0.030, 0.058))
                least = keep * there
                new[:, 0] = np.where(np.abs(r[:, 0]) < least, spot.s * least, new[:, 0])
            d = unit(new - q)
            q = new
        path, norm = np.stack(path, 1), np.stack(norm, 1)
        path, norm = self.gather(path, norm, clump, locks, room, body, cling)
        self.lay(path, norm, wide, kind, roll, inner, thin, sway, taper, under, close)

    def gather(self, path, norm, clump, locks, room, body, cling=0.0):
        """Neighbours run together toward their ends."""
        m, steps = path.shape[:2]
        if not clump or m <= 12: return path, norm
        many = locks or max(m // 7, 2)
        lead = self.rng.choice(m, many, replace=False)
        _, i = cKDTree(path[lead][:, [0, steps // 2]].reshape(many, -1)).query(path[:, [0, steps // 2]].reshape(m, -1))
        t = np.linspace(0, 1, steps)[None, :, None]
        path = path + (path[lead[i]] - path) * clump * t ** 1.2
        path[:, 1:], norm[:, 1:] = self.h.clear(path[:, 1:], 0.0012 + room[:, None] * step(t[:, 1:, 0], 0, 0.45), body, cling)
        return path, norm

    def drape(self, count, end, part=0.0, window=1.25, room=0.010, wide=0.014, kind=LOCK, wave=0.0, turns=2.0, clump=0.45, ragged=0.012, lift=0.006, steps=13, inner=False, wander=0.05, taper=0.7, thin=1.0, under=0.0, sway=0.3, roll=0.2, flare=0.0):
        """Long hair let down. Every lock is given its place beside the face or behind it: it goes from the parting over the skull to there, and then hangs.
        `window`: how far round from the nose the face stays free; `end`: metres below the middle of the skull."""
        h, rng = self.h, self.rng
        p, n = h.sow(lambda s: 0.55 + 0.45 * step(s.e, 0.0, 0.6), count)
        m, fine = len(p), 48
        r0 = unit(p - h.c)
        side = np.where(p[:, 0] > part, 1.0, -1.0)
        # Where it hangs: what grows in front hangs in front.
        u = np.arctan2(np.abs(p[:, 0] - part) + 0.012, p[:, 2] - h.c[2] + 0.004) / np.pi
        place = window + (np.pi - 0.06 - window) * np.clip(u * 1.12 - 0.10, 0, 1) + rng.normal(0, wander, m) + 0.05 * patchy(p, 0.02, 31)
        place = np.clip(place, window + rng.uniform(0, 0.12, m), np.pi)
        level = np.minimum(0.0, r0[:, 1] - 0.25)
        r1 = unit(np.stack([side * np.sin(place), level, np.cos(place)], 1))
        # Over the temple and not over the brow.
        high = step(r0[:, 1], 0.25, 0.65)
        z = np.minimum((r0[:, 2] + r1[:, 2]) / 2, 0.30)
        bow = unit(np.stack([side * np.maximum(np.abs(r1[:, 0]), 0.35) * 0.95, 0.62 + 0 * z, z], 1))
        bow = unit(mix(unit(r0 + r1), bow, high))
        t = np.linspace(0, 1, fine)[None, :, None]
        ray = unit(r0[:, None] * (1 - t) ** 2 + bow[:, None] * 2 * t * (1 - t) + r1[:, None] * t ** 2)
        layer = step(r0[:, 1], -0.1, 0.95) * rng.uniform(0.75, 1.1, m)
        off = 0.0015 + (room * layer)[:, None] * step(t[..., 0], 0, 0.5) + (lift * high)[:, None] * np.sin(np.pi * np.clip(t[..., 0] * 1.5, 0, 1))
        arc = h.c + ray * (h.reach(ray.reshape(-1, 3)).reshape(m, fine) + off)[..., None]
        arc[:, 0] = p - n * 0.0015
        # And down.
        last = arc[:, -1]
        low = h.c[1] + end + rng.uniform(-ragged, ragged, m) + 0.6 * ragged * patchy(last, 0.02, 33)
        low = np.minimum(low, last[:, 1] - 0.03)
        k = np.linspace(0, 1, fine + 1)[None, 1:, None]
        drop = (last[:, 1] - low)[:, None] * k[..., 0]
        fall = last[:, None] - np.array([0, 1.0, 0]) * drop[..., None]
        outward = unit(np.stack([r1[:, 0], 0 * z, r1[:, 2]], 1))
        fall += outward[:, None] * (flare * step(drop, 0.0, 0.10) - 0.006 * step(drop, 0.02, 0.10))[..., None]
        # On the shoulder it goes to the front or to the back.
        ahead_ = np.where(place < 1.95, 1.0, -1.0)[:, None] * step(drop, 0.07, 0.19) * 0.055
        fall[..., 2] += ahead_
        path = np.concatenate([arc, fall], 1)
        if wave:
            run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path.mean(0), axis=0), axis=1))])
            run = run / run[-1]
            phase = 2.2 * patchy(last, 0.018, 35) + rng.normal(0, 0.35, m)
            a = phase[:, None] + turns * 6.28 * run[None]
            along = np.cross(outward, [0, 1.0, 0])
            path += wave * step(run, 0.18, 0.55)[None, :, None] * (outward[:, None] * (np.sin(a)[..., None] + 0.6) + along[:, None] * np.cos(a)[..., None])
        length = np.concatenate([np.zeros((m, 1)), np.cumsum(np.linalg.norm(np.diff(path, axis=1), axis=2), 1)], 1)
        # Even steps along it, and twice as many over the skull: there it bends, and few of them drew the head with corners.
        over = length[:, fine - 1:fine] / length[:, -1:]
        share = np.linspace(0, 1, steps)[None]
        knee = 2 * over / (1 + over)
        share = np.where(share < knee, share / knee * over, over + (share - knee) / np.maximum(1 - knee, 1e-6) * (1 - over)) * length[:, -1:]
        even = np.stack([[np.interp(s, l, q[:, c]) for c in range(3)] for s, l, q in zip(share, length, path)]).transpose(0, 2, 1)
        there = np.full(m, 0.003)
        even[:, 1:], norm = (lambda a: (a[0], np.concatenate([n[:, None], a[1]], 1)))(h.clear(even[:, 1:], 0.0025, True))
        hang = step(even[..., 1], h.c[1] + 0.02, h.c[1] - 0.05)[..., None]
        norm = unit(norm * (1 - hang) + outward[:, None] * hang)
        even, _ = self.gather(even, norm.copy(), clump, 0, there, True)
        # The face stays free, whatever ran together.
        q = even - h.c
        free = step(q[..., 2], 0.030, 0.055) * step(q[..., 1], 0.045, 0.015) * (1 - step(-q[..., 1], 0.13, 0.17)) * 0.066
        even[..., 0] = np.where(np.abs(q[..., 0]) < free, side[:, None] * free, even[..., 0])
        self.lay(even, norm, wide, kind, roll, inner, thin, sway, taper, under)

    def lay(self, path, norm, wide, kind, roll=0.25, inner=False, thin=1.0, sway=0.0, taper=0.75, under=0.0, close=False):
        count, n = path.shape[:2]
        t = np.linspace(0, 1, n)
        along = unit(np.gradient(path, axis=1))
        out = unit(norm + 0.6 * unit(path - self.h.c))
        out = unit(out - along * (out * along).sum(-1, keepdims=True))
        flat = np.cross(along, out)
        a = self.rng.normal(0, roll, count)[:, None, None]
        across, face = flat * np.cos(a) + out * np.sin(a), out * np.cos(a) - flat * np.sin(a)
        w = np.broadcast_to(np.asarray(wide, float), (count,))[:, None] * (0.75 + 0.25 * step(t, 0, 0.3)) * (1 + (taper - 1) * t)
        self.cards.append(dict(path=path, across=across, normal=unit(face * 0.55 + out), wide=w, kind=np.full(count, kind), inner=np.full(count, inner), thin=np.broadcast_to(thin, (count,)), sway=np.full(count, sway), under=np.full(count, under), close=close, n=n))

    def shell(self, where, way, long_, layers=7, slant=0.9):
        """Hair too short for cards: the scalp itself again and again, each time a little farther out, with the strands as dots in it."""
        h = self.h
        used, index = np.unique(h.skin, return_inverse=True)
        at, n = h.a["at"][used], h.a["normal"][used]
        index = index.reshape(-1, 3)
        _, i = h.tree.query(at, 40)
        spot = Spot(h, at, n)
        much = np.clip(h.grown[i].mean(1) * 1.5 - 0.2, 0, 1) * where(spot)
        keep = much[index].max(1) > 0.02
        # Finer than the skull, for a soft edge.
        used, index = np.unique(index[keep], return_inverse=True)
        at, n, much, index = at[used], n[used], much[used], index.reshape(-1, 3)
        for _ in range(1):
            e = np.sort(np.concatenate([index[:, [0, 1]], index[:, [1, 2]], index[:, [2, 0]]]), 1)
            e, inv = np.unique(e, axis=0, return_inverse=True)
            a, b, c = (inv.reshape(3, -1) + len(at))
            index = np.concatenate([np.stack([index[:, 0], a, c], 1), np.stack([a, index[:, 1], b], 1), np.stack([c, b, index[:, 2]], 1), np.stack([a, b, c], 1)])
            at, n, much = np.concatenate([at, at[e].mean(1)]), np.concatenate([n, unit(n[e].mean(1))]), np.concatenate([much, much[e].mean(1)])
        _, i = h.tree.query(at, 40)
        spot = Spot(h, at, n)
        bare = np.clip(h.grown[i].mean(1) * 1.7 - 0.45, 0, 1)
        much = np.clip(h.grown[i].mean(1) * 1.6 - 0.3, 0, 1) * where(spot)
        d = way(spot)
        d = unit(d - n * (d * n).sum(1, keepdims=True))
        high = np.broadcast_to(long_(spot), (len(at),))[:, None]
        uv = np.stack([np.arctan2(spot.x, -spot.z) * 0.085, spot.y], 1)
        self.shells.append(dict(at=at, normal=n, way=d, much=much, bare=bare, high=high, uv=uv, index=index, layers=layers, slant=slant))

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
            out["tangent"].append(np.concatenate([np.repeat(along, 2, 0), np.full((len(at), 1), -1.0 if c["close"] else 1.0)], 1))
            out["uv"].append(uv)
            out["uv2"].append(np.stack([two(chance[:, None]), two(c["thin"][:, None])], 1))
            out["color"].append(np.stack([two(sky), two(t), two(t * c["sway"][:, None]), np.ones(len(at))], 1))
            a = (before + np.arange(m)[:, None] * n * 2 + np.arange(n - 1) * 2).ravel()
            f = np.stack([a, a + 1, a + 3, a, a + 3, a + 2], 1).reshape(m, -1, 3)
            faces.append((f, c["inner"]))
            before += len(at)
        whole = np.concatenate([f.reshape(-1, 3) for f, _ in faces])
        skins = []
        for q in self.shells:
            for k in range(q["layers"]):
                t = (k + 0.35) / q["layers"] if k else 0.0      # the lowest is no stubble but the scalp, dark and soft at its edge
                m = len(q["at"])
                out["at"].append(q["at"] + q["normal"] * 0.0004 + q["high"] * t * (q["normal"] * (1 - 0.35 * t) + q["way"] * q["slant"] * t))
                out["normal"].append(q["normal"])
                out["tangent"].append(np.concatenate([unit(q["way"] * q["slant"] + q["normal"] * 0.5), np.ones((m, 1))], 1))
                # A negative cover tells the shader that this is a shell. The sheet is in metres.
                out["uv"].append(q["uv"])
                out["uv2"].append(np.stack([q["much"] if k else np.maximum(q["much"], q["bare"]), np.full(m, -1.0)], 1))
                out["color"].append(np.stack([np.full(m, 0.35 + 0.65 * t), np.full(m, t), np.zeros(m), np.ones(m)], 1))
                skins.append((k, q["index"][(q["much"] if k else np.maximum(q["much"], q["bare"]))[q["index"]].max(1) > 0.02] + before))
                before += m
        # Inner cards and a few outer ones; then the inner ones with every second row left out.
        middle = np.concatenate([f[i | (np.arange(len(f)) % 4 == 0)].reshape(-1, 3) for f, i in faces])
        far = []
        for f, i in faces:
            f = f[i]
            if not len(f): continue
            rows = np.concatenate([f[:, ::2, :2], f[:, -1:, [2, 1]]], 1)      # pairs of points, one row in two and the last
            a, b = rows[:, :-1], rows[:, 1:]
            far.append(np.stack([a[..., 0], a[..., 1], b[..., 1], a[..., 0], b[..., 1], b[..., 0]], -1).reshape(-1, 3))
        far = np.concatenate(far) if far else middle
        # Shells lie under the cards, so they come first.
        pick = lambda ks: [i for k, i in skins if k in ks]
        whole, middle, far = (np.concatenate(pick(ks) + [i]) for ks, i in ((range(99), whole), ((0, 2, 4, 6), middle), ((0, 3), far)))
        return {k: np.concatenate(v) for k, v in out.items()}, whole, middle, far


# --- how people wear it. All lengths in metres.

def whorl(s, back=-0.045):
    """Away from the crown of the head, where hair turns."""
    return unit(s.p - (s.head.c + [0.012, 0.12, back]))


def down(s): return np.tile([0, -1.0, 0], (len(s.p), 1)) + np.stack([0 * s.x, 0 * s.x, -0.45 * np.ones(len(s.p))], 1)


def ahead(s): return np.tile([0, 0, 1.0], (len(s.p), 1))


def mix(a, b, t): return a * (1 - t)[:, None] + b * t[:, None]


def sides(g, long_=0.012, fade=0.45, count=150, room=0.0012, over=0.0):
    """Clipped sides and back, shorter toward the ear and nape: shells, and a few cards for texture where it is longer."""
    low = lambda s: step(s.e, -0.45, 0.50)
    g.shell(lambda s: (0.35 + 0.65 * low(s)) * (1 - 0.6 * s.top), down, lambda s: 0.0025 + (long_ * 0.55 + over * 0.3) * (0.25 + 0.75 * low(s)), layers=6)
    size = lambda s: 0.010 + long_ * 0.5 + over * low(s)
    # A strip as wide as it is long looks like a scale, so where hair is short the strips are narrow and there are more of them.
    short = over < 0.01
    g.patch((count * 3 if short else count * 2) + int(over * 26000), lambda s: (1 - s.top) * step(s.e, -0.15, 0.45), down, size, wide=0.0042 if short else 0.0052, kind=SHORT if short else HALF, rise=0.10, fall=0.05, room=room + (0.001 if short else 0.002),
            steps=4 if short else 5, clump=0.10, wander=0.14 if short else 0.08, thin=0.85, cling=0.45, under=0.6, close=True)
    edge(g, down, 0.009, 300, 0.7)


def edge(g, way, long_=0.013, count=420, under=0.0):
    """Fine short hairs where hair begins, so that no line is drawn round it. `under` keeps those beside clipped hair as dull as that is."""
    g.patch(count, lambda s: step(s.hem, 0.016, 0.004), way, long_, wide=0.0036, kind=SHORT, rise=0.15, fall=0.02, room=0.001, steps=4, clump=0, wander=0.22, cling=0.3, under=under, thin=0.8, close=True)


def ends(g, way, long_, count=130, rise=0.35, room=0.010, fall=0.18, **more):
    """What a fringe ends in: narrow wisps over the locks, a little longer than they are, each on its own way."""
    g.patch(count, lambda s: s.top * step(s.front, 0.25, 0.75), way, long_, wide=0.0075, kind=WISP, rise=rise, fall=fall, room=room, clump=0.22, wander=0.15, steps=8, taper=0.40, **more)


def cap(g, way, long_, count=90, room=0.002, body=False, steps=5, where=None, **more):
    """Broad cards under it all, so that no scalp shows, and all there is from afar."""
    g.patch(count, where or (lambda s: 0.15 * step(s.e, 0.05, 0.45) + s.top), way, long_, wide=0.026, kind=LOCK, **dict(dict(rise=0.12, fall=0.05, room=room, steps=steps, clump=0, inner=True, wander=0.06, under=0.3, body=body), **more))


def crop(g):
    way = lambda s: mix(whorl(s), ahead(s), 0.65 * s.top)
    sides(g, 0.011)
    cap(g, way, 0.036, count=130)
    g.patch(480, lambda s: s.top + 0.12 * step(s.e, 0.15, 0.5) + 0.6 * s.top * s.front, way, lambda s: 0.034 - 0.012 * s.back, wide=0.011, kind=HALF, rise=lambda s: 0.20 + 0.45 * s.front, fall=0.15, room=0.006, clump=0.5, wander=0.24, steps=6)
    g.patch(140, lambda s: s.top, way, 0.034, wide=0.009, kind=WISP, rise=0.7, fall=0.12, room=0.009, clump=0.6, wander=0.36, steps=6)


def fringe(g):
    way = lambda s: unit(whorl(s) + np.stack([0.25 + 0 * s.x, 0 * s.x, 0.7 * s.top], 1))
    sides(g, 0.016, over=0.018)
    cap(g, way, 0.070)
    g.patch(300, lambda s: s.top + 0.12 * step(s.e, 0.05, 0.45), way, lambda s: 0.066 + 0.014 * s.front, wide=lambda s: 0.013 - 0.004 * s.front, kind=HALF, rise=0.30, fall=0.16, room=0.008, clump=0.45, wander=0.16, steps=7, hold=0.05, taper=0.5)
    ends(g, way, 0.084)
    g.patch(90, lambda s: s.top * (0.3 + s.front), way, 0.074, wide=0.011, kind=WISP, rise=0.4, fall=0.15, room=0.010, clump=0.5, wander=0.28, steps=7)


def quiff(g):
    way = lambda s: unit(np.stack([0.35 + 0.8 * s.x / 0.07, 0.75 * s.front, -1.0 + 0 * s.x], 1))
    sides(g, 0.009)
    cap(g, way, 0.050, rise=0.35)
    g.patch(300, lambda s: s.top + 0.03 * step(s.e, 0.05, 0.45), way, lambda s: 0.044 + 0.022 * s.front, wide=0.012, kind=HALF, rise=lambda s: 0.45 + 1.1 * s.front, fall=lambda s: 0.10 + 0.05 * s.front, room=lambda s: 0.007 + 0.013 * s.front, clump=0.6, wander=0.15, steps=7, hold=0.14)
    g.patch(80, lambda s: s.top, way, 0.055, wide=0.010, kind=WISP, rise=lambda s: 0.6 + 1.0 * s.front, fall=0.10, room=lambda s: 0.010 + 0.014 * s.front, clump=0.5, wander=0.28, steps=7, hold=0.12)


def tousled(g):
    way = lambda s: unit(whorl(s) + 0.35 * ahead(s) * s.top[:, None])
    sides(g, 0.018, over=0.016, room=0.003)
    cap(g, way, 0.055, rise=0.3, room=0.006)
    g.patch(320, lambda s: s.top + 0.15 * step(s.e, 0.05, 0.45), way, 0.062, wide=0.012, kind=HALF, rise=0.8, fall=0.14, room=0.011, clump=0.7, wander=0.5, steps=8, curl=0.32, turns=1.1)
    g.patch(110, lambda s: s.top + 0.05 * step(s.e, 0.05, 0.45), way, 0.058, wide=0.010, kind=WISP, rise=1.1, fall=0.10, room=0.015, clump=0.6, wander=0.7, steps=8, curl=0.4, turns=1.3)


STYLES = {"crop": crop, "fringe": fringe, "quiff": quiff, "tousled": tousled}


def swept(g, knot, puff=0.0045):
    """All of it drawn close over the head to one place."""
    way = lambda s: unit(knot - s.p)
    reach = lambda s: np.linalg.norm(knot - s.p, axis=1) * 1.10
    everywhere = lambda s: 1.0 + 0 * s.x
    # What closes the gaps between the outer strips. It is low enough to show its inside without a corner in the outline.
    g.patch(230, everywhere, way, reach, wide=0.018, kind=LOCK, rise=0.02, room=puff * 0.55, steps=7, hold=0.5, fall=0, clump=0, inner=True, wander=0.03, under=0.2, taper=0.55, cling=0.5, roll=0.04)
    # Seen from the front these strips point away, and the outline of the head is made of their cross-sections. So they are narrow and lie flat.
    g.patch(1050, everywhere, way, reach, wide=0.0050, kind=HALF, rise=0.05, room=puff, steps=9, hold=0.5, fall=0, clump=0.12, wander=0.04, taper=0.6, cling=0.45, roll=0.07, close=True)
    # A few hairs that did not stay in place soften it.
    g.patch(260, lambda s: step(s.e, -0.1, 0.3), way, lambda s: np.minimum(reach(s) * 0.6, 0.070), wide=0.0042, kind=WISP, rise=0.16, room=puff + 0.0015, steps=6, hold=0.35, fall=0, clump=0, wander=0.13, taper=0.4, roll=0.5, thin=0.7)
    # The hairline itself is fine and short-haired.
    g.patch(280, lambda s: step(s.hem, 0.030, 0.006), way, 0.036, wide=0.006, kind=WISP, rise=0.10, room=0.002, steps=5, hold=0.3, fall=0, clump=0, wander=0.14)


def ponytail(g, tie=(0.0, 0.060, -0.112), long_=0.30, bangs=1.0):
    h = g.h
    knot = h.on(tie, 0.007)
    swept(g, knot)
    # The band, wound with hair, and the tail out of it.
    r = np.random.default_rng(4)
    back = unit(np.array([0, 0.30 if tie[1] > 0 else -0.35, -1.0]))
    x, y = np.array([1.0, 0, 0]), np.cross(back, [1.0, 0, 0])
    turn = np.linspace(0, 2 * np.pi, 9)
    ring = np.stack([[knot + back * (0.004 + 0.005 * k) + (x * np.cos(turn + a)[:, None] + y * np.sin(turn + a)[:, None]) * 0.0155 for k in range(3)] for a in (0, 2.1)]).reshape(-1, 9, 3)
    g.lay(ring, unit(ring - knot), 0.010, LOCK, roll=0.05, taper=1.0, under=0.35)
    for count, inner, kind, wide, spread, thin in ((60, True, LOCK, 0.015, 0.008, 1), (230, False, HALF, 0.0075, 0.012, 1), (70, False, WISP, 0.007, 0.014, 0.9)):
        a, q = r.uniform(0, 6.28, count), np.sqrt(r.uniform(0, 1, count)) * spread
        off = x * (np.cos(a) * q)[:, None] + y * (np.sin(a) * q)[:, None]
        g.patch(count, None, lambda s, off=off: np.tile([0, 0.05, -1.0], (len(s.p), 1)) + off[:len(s.p)] * 22, long_, roots=(knot + back * 0.004 + off, unit(back + off * 40)), wide=wide, kind=kind, rise=1.2, fall=0.19, room=0.010, steps=17, clump=0.40, inner=inner, body=True,
                wander=0.05, sway=0.6, taper=0.6, roll=0.7, thin=thin, curl=0.05, turns=0.8, under=0.25 if inner else 0)
    if bangs: airy(g, full=bangs)


def bun(g, tie=(0.0, -0.012, -0.118), size=0.031, part=0.0):
    """Wound up low at the back, as a teacher wears it."""
    knot = g.h.on(tie, 0.004)
    swept(g, knot, 0.007)
    r = np.random.default_rng(4)
    mid = knot + np.array([0, 0, -size * 0.45])
    paths = []
    for k in range(64):
        axis = unit(np.array([0, 0.15, -1.0]) + r.normal(0, 0.32, 3))
        x = unit(np.cross(axis, r.normal(size=3)))
        y, t = np.cross(axis, x), np.linspace(0, r.uniform(2.2, 3.8), 9)
        high = r.uniform(-0.75, 0.75)
        ring = np.sqrt(1 - high ** 2)
        paths.append(mid + size * r.uniform(0.86, 1.03) * (axis * high * 0.7 + (x * np.cos(t)[:, None] + y * np.sin(t)[:, None]) * ring))
    paths = np.array(paths)
    g.lay(paths[:24], unit(paths[:24] - mid), 0.024, LOCK, roll=0.05, inner=True, under=0.3, taper=0.9)
    g.lay(paths[24:], unit(paths[24:] - mid), 0.012, LOCK, roll=0.15, taper=0.8)


def loose(g, end=-0.20, part=0.012, wave=0.0, turns=2.0, bangs=0.0, room=0.012, blunt=0.0, window=1.25, lift=0.006, flare=0.0):
    """Let down from a parting."""
    common = dict(end=end, part=part, window=window, wave=wave, turns=turns, steps=15 + int(-end / 0.045), sway=0.5 if end < -0.15 else 0.15, flare=flare, ragged=0.022 - 0.014 * blunt)
    g.drape(150, room=room * 0.45, wide=0.028, inner=True, wander=0.03, under=0.3, clump=0, taper=0.85 + 0.15 * blunt, lift=lift * 0.4, **common)
    g.drape(680, room=room, wide=0.0088, kind=HALF, clump=0.42, taper=0.65 + 0.3 * blunt, lift=lift, **common)
    g.drape(170, room=room + 0.002, wide=0.008, kind=WISP, clump=0.2, wander=0.10, lift=lift + 0.002, **common)
    # No scalp in the parting.
    seam = lambda s: step(np.abs(s.p[:, 0] - part), 0.012, 0.003) * step(s.e, 0.5, 0.8)
    g.patch(60, seam, lambda s: np.stack([np.where(s.p[:, 0] > part, 1.0, -1.0), 0 * s.x, -0.6 + 0 * s.x], 1), 0.030, wide=0.014, kind=LOCK, rise=0.02, fall=0.10, room=0.001, steps=5, clump=0, inner=True, wander=0.05, under=0.35, cling=0.6)
    # Nor behind the crown, where the locks go round the head to the left and to the right of it.
    behind = lambda s: step(np.abs(s.p[:, 0] - part * 0.6), 0.036, 0.012) * step(s.z, 0.006, -0.022) * step(s.e, -0.10, 0.25)
    straight = lambda s: np.stack([(part * 0.4 - s.x) * 2.0, -1.0 + 0.9 * step(s.e, 0.6, 1.2), -1.4 * step(s.e, 0.1, 0.9)], 1)
    fall = min(0.16, 0.055 - end * 0.75)
    g.patch(46, behind, straight, fall, wide=0.024, kind=LOCK, rise=0.05, fall=0.10, room=room * 0.6, steps=8, hold=0.35, clump=0, inner=True, wander=0.04, under=0.25, cling=0.35, body=True, sway=0.1)
    g.patch(120, behind, straight, fall, wide=0.013, kind=LOCK, rise=0.10, fall=0.10, room=room, steps=9, hold=0.35, clump=0.30, wander=0.05, cling=0.30, body=True, sway=0.1)
    if bangs: airy(g, full=bangs)


def airy(g, long_=0.052, full=1.0):
    """Thin fringe to the brows, longer beside the eyes."""
    where = lambda s: step(s.a, 0.78, 0.55) * step(s.e, 0.35, 0.5) * step(s.e, 1.05, 0.85)
    way = lambda s: np.stack([s.x * 4.0, -0.4 + 0 * s.x, 1.0 + 0 * s.x], 1)
    long2 = lambda s: long_ + 0.030 * step(np.abs(s.x), 0.024, 0.050) + 0.022 * step(s.e, 0.55, 0.95)
    g.patch(int(85 * full), where, way, long2, wide=0.008, kind=HALF, rise=0.50, fall=0.24, room=0.006, steps=8, clump=0.40, locks=int(20 * full), wander=0.06, taper=0.45)
    g.patch(int(110 * full), where, way, long2, wide=0.0075, kind=WISP, rise=0.55, fall=0.22, room=0.008, steps=8, clump=0.2, wander=0.12, taper=0.4)


def buzz(g):
    """A few millimetres all over."""
    way = lambda s: mix(whorl(s), down(s), 1 - s.top)
    g.shell(lambda s: 0.75 + 0.25 * s.top, way, lambda s: 0.004 + 0.003 * s.top, layers=8, slant=0.6)
    edge(g, way, 0.007, 360)


def crew(g):
    """Short, stood up a little in front."""
    way = lambda s: unit(whorl(s) + np.stack([0 * s.x, 0 * s.x, 0.5 * s.top], 1))
    sides(g, 0.008)
    cap(g, way, 0.026)
    g.patch(380, lambda s: s.top + 0.03 * step(s.e, 0.05, 0.45), way, lambda s: 0.021 + 0.007 * s.front, wide=0.009, kind=HALF, rise=lambda s: 0.8 + 0.7 * s.front, fall=0.06, room=0.006, clump=0.5, wander=0.28, steps=5)


def parted(g, at=0.030, long_=0.072, lift=0.007, gel=0.18):
    """Combed across from a straight parting on his left."""
    # Over the round of the head it goes down with it, or the ends would stand out beside the ear.
    way = lambda s: unit(np.stack([np.where(s.p[:, 0] > at, 0.35, -1.0), -0.1 - 2.2 * step(np.abs(s.x), 0.030, 0.066), -0.55 + 0.15 * s.front], 1))
    sides(g, 0.013, over=0.012)
    cap(g, way, lambda s: long_ * np.where(s.p[:, 0] > at, 0.45, 1.0), room=0.003, steps=7)
    g.patch(620, lambda s: s.top + 0.06 * step(s.e, 0.05, 0.45), way, lambda s: long_ * np.where(s.p[:, 0] > at, 0.45, 1.0), wide=0.0075, kind=HALF, rise=lambda s: 0.10 + 0.05 * s.front, fall=0.16, room=lift, clump=gel, wander=0.035, steps=10, hold=0.42, cling=0.50, taper=0.5)


def slick(g):
    """All back, with wax in it."""
    way = lambda s: unit(np.stack([s.x * 1.2, 0.10 * s.front, -1.0 + 0 * s.x], 1))
    sides(g, 0.008)
    cap(g, way, 0.075, steps=7, hold=0.2)
    g.patch(330, lambda s: s.top + 0.04 * step(s.e, 0.05, 0.45), way, 0.085, wide=0.013, kind=LOCK, rise=lambda s: 0.25 + 0.75 * s.front, fall=0.08, room=lambda s: 0.006 + 0.008 * s.front, clump=0.55, wander=0.04, steps=8, hold=0.30, cling=0.25)


def curtain(g):
    """Parted in the middle and let fall to both sides of the brow."""
    way = lambda s: unit(np.stack([s.s * 0.9, 0 * s.x, 0.55 * s.front - 0.5 * s.back], 1))
    sides(g, 0.015, over=0.030)
    cap(g, way, 0.085, steps=7)
    g.patch(80, lambda s: s.top * step(np.abs(s.x), 0.022, 0.006), lambda s: whorl(s) + ahead(s) * 0.5, 0.050, wide=0.018, kind=LOCK, rise=0.05, fall=0.05, room=0.002, steps=5, clump=0, inner=True, wander=0.05, under=0.3)
    g.patch(330, lambda s: s.top + 0.12 * step(s.e, 0.05, 0.45), way, lambda s: 0.080 + 0.020 * s.front, wide=lambda s: 0.013 - 0.004 * s.front, kind=LOCK, rise=lambda s: 0.45 + 0.3 * s.front, fall=0.24, room=0.009, clump=0.28, wander=0.09, steps=9, keep=0.046, taper=0.5)
    ends(g, way, 0.098, 200, rise=0.6, fall=0.24, keep=0.040)


def wolf(g):
    """Rough on top and long at the nape."""
    tousled(g)
    g.patch(150, lambda s: (1 - s.top) * step(s.z, 0.0, -0.05), down, lambda s: 0.060 + 0.02 * step(s.e, 0.1, -0.4), wide=0.012, kind=HALF, rise=0.25, fall=0.25, room=0.006, clump=0.5, wander=0.12, steps=7, body=True)


def elder(g):
    """Short, thin and combed back, and gone from the temples."""
    way = lambda s: unit(np.stack([0.4 + 0 * s.x, 0 * s.x, -1.0 + 0 * s.x], 1))
    sides(g, 0.010)
    thin = lambda s: s.top * step(s.z, 0.075, 0.045) * step(np.abs(s.x) + 0.6 * np.maximum(s.z, 0), 0.085, 0.060)
    cap(g, way, 0.040, where=thin)
    g.patch(300, thin, way, 0.042, wide=0.011, kind=HALF, rise=0.25, fall=0.10, room=0.004, clump=0.3, wander=0.10, steps=6, hold=0.1, thin=0.85)


def bowl(g):
    """A thick round fringe that he should have had cut a month ago."""
    way = lambda s: unit(whorl(s) + np.stack([0 * s.x, 0 * s.x, 0.6 * s.top], 1))
    sides(g, 0.018, over=0.034, room=0.004)
    cap(g, way, 0.082, room=0.004, steps=7)
    g.patch(380, lambda s: s.top + 0.25 * step(s.e, -0.05, 0.4), way, lambda s: 0.080 + 0.012 * s.front, wide=lambda s: 0.013 - 0.004 * s.front, kind=LOCK, rise=0.35, fall=0.20, room=0.011, clump=0.16, wander=0.10, steps=8, taper=0.45)
    ends(g, way, 0.094, 260)


MEN = {"nam": bowl, "khanh": parted, "duc": buzz, "tu": wolf, "long": slick, "chu_tam": elder, "chu_hung": elder, "bql_guard": crop, "varsity_jock": crew, "haiau_rider": tousled, "vinuni_bro": curtain, "villa_prefect": fringe,
       "street_m1": lambda g: parted(g, at=-0.028, long_=0.066, lift=0.010, gel=0.26), "street_m2": crew, "street_m3": elder, "street_m4": tousled, "street_m5": quiff}
WOMEN = {"linh": ponytail, "my": lambda g: loose(g, end=-0.29, part=-0.020, wave=0.006, turns=2.2), "chi": lambda g: loose(g, end=-0.125, part=0.026, blunt=0.7, room=0.014), "trang": lambda g: ponytail(g, tie=(0.0, -0.025, -0.108), long_=0.24, bangs=0.0),
         "student": lambda g: loose(g, end=-0.18, part=0.0, bangs=1.6, blunt=0.5), "co_lan": bun, "adult_resident": lambda g: loose(g, end=-0.120, part=-0.030, wave=0.007, turns=2.4, room=0.014, lift=0.004),
         "street_f1": lambda g: loose(g, end=-0.30, part=0.018, wave=0.003, turns=1.6), "street_f2": lambda g: ponytail(g, tie=(0.0, 0.010, -0.110), long_=0.27, bangs=0.6), "street_f3": lambda g: bun(g, tie=(0.0, 0.004, -0.116), size=0.034),
         "street_f4": lambda g: loose(g, end=-0.105, part=0.0, bangs=1.8, blunt=0.9, room=0.014), "street_f5": lambda g: loose(g, end=-0.075, part=-0.022, wave=0.009, turns=3.2, room=0.017, lift=0.008)}
# What long hair has to lie on.
WEARS = {"linh": ["f_polo"], "my": ["f_summer"], "chi": ["f_jacket"], "trang": ["f_hoodie"], "student": ["f_polo"], "co_lan": ["f_blazer"], "adult_resident": ["f_tee"], "tu": ["m_jacket"], **{f"street_f{k}": ["f_tee"] for k in range(1, 6)}}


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
                thin.append(1.7 if top else 0.6)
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
    if facts.get("packed") == "zstd":
        try: from compression.zstd import decompress        # Python 3.14
        except ImportError: from zstandard import decompress
        blob = decompress(raw[12 + n:])
    else: blob = zlib.decompress(raw[12 + n:])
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


def build(work, art, name, bald=False):
    outfits = [o for o in WEARS.get(name, []) if (art / f"{o}.cast.bin").exists()]
    h = Head(work, art, name, outfits)
    a, sex = h.a, h.info["sex"]
    if "comb" in sys.argv:
        packed = cast(art / f"{name}.cast.bin")[1]["at"]
        off = cKDTree(packed).query(a["at"])[0].max()
        if off > 0.001: raise SystemExit(f"{name}: the head in {work} is not the one that is packed, {off * 1000:.1f} mm off")
        brows(h, 60 if sex == "m" else 34)      # it draws from the same row of chance as when all is built
        return comb(art, name, h, sex, [])
    j, w = plain(h.names, a["joint"], a["weight"])
    whole = normals(a["at"], a["index"])
    turned = lambda by: np.where((np.abs(by).max(1) > 0)[:, None] | near, unit(a["normal"] + normals(a["at"] + by, a["index"]) - whole), a["normal"])
    acts = {}
    for k, act in enumerate(moods.ACTS):
        by = a["acts"][:, k]
        near = (cKDTree(a["at"][np.abs(by).max(1) > 0]).query(a["at"])[0] < 0.007)[:, None]
        acts[act] = (a["at"] + by, turned(by))
    size = save(art / f"{name}.cast.bin", {"kind": "head", "sex": sex, "iris": h.info["iris"], "grey": h.info["grey"], "tone": PEOPLE[name][1], "eyes": balls(a)}, a["at"], a["normal"], a["uv"], a["index"], j, w, h.names, a["color"], lods=coarser(a["at"], a["index"], (0.45, 0.16, 0.05), 3.5), acts=acts)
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
    # Each hair goes where the skin at its root goes.
    roots = np.concatenate([p[:, 0], bp[:, 0]])
    on = a["kind"] == 0
    by = np.repeat(moods.carried(roots, a["at"][on], a["acts"][on]), 6, 0)
    acts = {act: (m["at"] + by[:, k], m["normal"]) for k, act in enumerate(moods.ACTS)}
    said.append(save(art / f"{name}_brow.cast.bin", {"kind": "brow", "sex": sex}, m["at"], m["normal"], m["uv"], whole, np.concatenate([np.repeat(lj, 6, 0), bj]), np.concatenate([np.repeat(lw, 6, 0), np.tile(np.eye(1, lj.shape[1]), (len(bj), 1))]), h.names, m["color"], uv2=m["uv2"], tangent=m["tangent"], acts=acts) // 1024)
    if bald: print(name, *said, flush=True)
    else: comb(art, name, h, sex, said)


def comb(art, name, h, sex, said):
    styles = STYLES if name == "player" else {"": WOMEN.get(name) or MEN[name]}
    for s, make in styles.items():
        g = Groom(h, 7)
        make(g)
        m, whole, middle, far = g.mesh()
        hj, hw = hung(h, m["at"])
        file = f"{name}_hair{'_' + s if s else ''}"
        size = save(art / f"{file}.cast.bin", {"kind": "hair", "sex": sex}, m["at"], m["normal"], m["uv"], whole, hj, hw, h.names, m["color"], uv2=m["uv2"], tangent=m["tangent"], lods=[(0.004, middle), (0.012, far)])
        said.append(f"{s} {len(whole)}/{len(middle)}/{len(far)} faces {size // 1024} KB")
    print(name, *said, flush=True)


if __name__ == "__main__":
    work, art = Path(sys.argv[1]), Path(sys.argv[2])
    if sys.argv[3:] == ["strands"]: picture(art)
    else:
        for one in sys.argv[3:]:
            if one not in ("bald", "comb"): build(work, art, one, "bald" in sys.argv)
