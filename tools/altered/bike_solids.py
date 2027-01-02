"""Small solid things laid on a scooter's skin: badges, letters and the ticks of light in its lamps (bikes.py).

A drawing is flat: metres to the right and up as one reads it. `Skin` finds the surface behind each of its points, so a badge bends with the panel it lies on. What stands on the nearest
copy gets walls and bevelled edges. The copies for a distance get its face alone, at the very same place.
"""
import numpy as np

import emblem
from draw_letters import area, cross, triangles
from mesh import match, unit


class Frame:
    """Where a drawing lies: its middle, the way it reads, and the way it looks."""
    def __init__(self, at, right, out):
        self.at = np.array(at, float)
        self.n = np.array(out, float) / np.linalg.norm(out)
        r = np.array(right, float)
        r -= self.n * (r @ self.n)
        self.r = r / np.linalg.norm(r)
        self.u = np.cross(self.n, self.r)

    def put(self, q, h): return self.at + np.outer(q[:, 0], self.r) + np.outer(q[:, 1], self.u) + np.outer(h, self.n)


class Skin:
    """The outermost surface of some parts behind a frame: depth and direction for each point of a drawing."""
    def __init__(self, car, pattern, frame, reach=0.16, deep=0.05):
        self.f = frame
        to = np.stack([frame.r, frame.u, frame.n], 1)
        tri, way = [], []
        for name in match(car, pattern):
            p = car[name]
            q = (p.v - frame.at) @ to
            t = q[p.f]
            hit = ((t[..., :2].max(1) > -reach) & (t[..., :2].min(1) < reach)).all(1) & (t[..., 2].max(1) > -deep) & (t[..., 2].min(1) < deep)
            n = (p.n @ to)[p.f[hit]]
            tri.append(t[hit]), way.append(n)
        t, n = np.concatenate(tri), np.concatenate(way)
        a, b, c = t[:, 0], t[:, 1], t[:, 2]
        whole = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])
        keep = whole > 1e-12                          # those that look this way
        self.t, self.n, self.whole, self.deep = t[keep], n[keep], whole[keep], deep

    def __call__(self, q):
        a, b, c = self.t[:, 0], self.t[:, 1], self.t[:, 2]
        depth, out = np.zeros(len(q)), np.zeros((len(q), 3))
        for i, (x, y) in enumerate(q):
            u = ((b[:, 0] - x) * (c[:, 1] - y) - (c[:, 0] - x) * (b[:, 1] - y)) / self.whole
            v = ((c[:, 0] - x) * (a[:, 1] - y) - (a[:, 0] - x) * (c[:, 1] - y)) / self.whole
            w = 1 - u - v
            k = np.flatnonzero((u > -1e-9) & (v > -1e-9) & (w > -1e-9))
            z = u[k] * a[k, 2] + v[k] * b[k, 2] + w[k] * c[k, 2]
            k, z = k[np.abs(z) < self.deep], z[np.abs(z) < self.deep]
            if not len(k): raise ValueError(f"nothing behind the drawing at {x:.4f} {y:.4f} of the frame at {self.f.at}")
            j = k[z.argmax()]
            depth[i] = z.max()
            n = u[j] * self.n[j, 0] + v[j] * self.n[j, 1] + w[j] * self.n[j, 2]
            out[i] = n / np.linalg.norm(n)
        return depth, out


class Flat:
    """A flat surface at the frame's own depth, for what lies in a lamp."""
    def __init__(self, frame): self.f = frame
    def __call__(self, q): return np.zeros(len(q)), np.tile([0.0, 0, 1], (len(q), 1))


class Fit:
    """A smooth surface of the second order through the skin round the drawing. For lamps, whose own surface is all small prisms, and for badges over a seam."""
    def __init__(self, skin, wide, high, sink=0.0):
        self.f = skin.f
        x, y = (g.ravel() for g in np.meshgrid(np.linspace(-wide, wide, 9), np.linspace(-high, high, 9)))
        q, z = [], []
        for p in np.c_[x, y]:
            try: d, _ = skin(p[None])
            except ValueError: continue
            q.append(p), z.append(d[0])
        q, z = np.array(q), np.array(z)
        m = lambda q: np.c_[np.ones(len(q)), q, q[:, 0] ** 2, q[:, 0] * q[:, 1], q[:, 1] ** 2]
        w = np.ones(len(q))
        for _ in range(4):
            k = np.linalg.solve((m(q) * w[:, None]).T @ m(q), (m(q) * w[:, None]).T @ z)
            w = 1 / (1 + ((z - m(q) @ k) / 0.0015) ** 2)
        self.k, self.sink = k, sink

    def __call__(self, q):
        k, x, y = self.k, q[:, 0], q[:, 1]
        z = k[0] + k[1] * x + k[2] * y + k[3] * x * x + k[4] * x * y + k[5] * y * y
        n = unit(np.c_[-(k[1] + 2 * k[3] * x + k[4] * y), -(k[2] + k[4] * x + 2 * k[5] * y), np.ones(len(q))])
        return z - self.sink, n


def _finer(q, f, skin, off=0.00018, rounds=5):
    """Cuts the faces of a flat drawing (x, y, height) until they follow the skin. An edge asks the same of both its faces, so nothing opens."""
    depth, _ = skin(q[:, :2])
    for _ in range(rounds):
        e, back = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0, return_inverse=True)
        mid = (q[e[:, 0]] + q[e[:, 1]]) / 2
        there, _ = skin(mid[:, :2])
        cut = np.abs(there - (depth[e[:, 0]] + depth[e[:, 1]]) / 2) > off
        cut &= np.linalg.norm(q[e[:, 0], :2] - q[e[:, 1], :2], axis=1) > 0.003
        if not cut.any(): break
        new = np.full(len(e), -1)
        new[cut] = len(q) + np.arange(cut.sum())
        q, depth = np.vstack([q, mid[cut]]), np.r_[depth, there[cut]]
        f = divide(f, new[back.reshape(3, -1).T])
    return q, f


def divide(f, m):
    """Cuts faces at the new corners `m` on their edges 01, 12, 20 (-1 for none)."""
    count = (m >= 0).sum(1)
    out = [f[count == 0]]
    def turned(rows, s, j): return rows[np.arange(len(rows)), (s + j) % 3]
    q, r = f[count == 1], m[count == 1]
    s = (r >= 0).argmax(1)
    out += [np.stack([turned(q, s, 0), turned(r, s, 0), turned(q, s, 2)], 1), np.stack([turned(r, s, 0), turned(q, s, 1), turned(q, s, 2)], 1)]
    q, r = f[count == 2], m[count == 2]
    s = ((r < 0).argmax(1) + 1) % 3
    out += [np.stack([turned(r, s, 0), turned(q, s, 1), turned(r, s, 1)], 1), np.stack([turned(q, s, 0), turned(r, s, 0), turned(r, s, 1)], 1), np.stack([turned(q, s, 0), turned(r, s, 1), turned(q, s, 2)], 1)]
    q, r = f[count == 3], m[count == 3]
    out += [np.stack([q[:, 0], r[:, 0], r[:, 2]], 1), np.stack([r[:, 0], q[:, 1], r[:, 1]], 1), np.stack([r[:, 2], r[:, 1], q[:, 2]], 1), r]
    return np.concatenate(out)


def _inner(ring, by):
    """The outline moved inwards by `by`, corner by corner."""
    out = []
    for i in range(len(ring)):
        a, b, c = (np.array(ring[k % len(ring)], float) for k in (i - 1, i, i + 1))
        p, q = unit((b - a)[None])[0], unit((c - b)[None])[0]
        m = np.array([-p[1], p[0]]) + np.array([-q[1], q[0]])
        m /= max(m @ m, 1e-9) / 2
        out.append(tuple(b + m * by))
    return out


class Drawing:
    """Outlines that turn left (inner ones right), with the faces between them, in metres about the middle."""
    def __init__(self, shapes): self.shapes = shapes     # [(outlines, points, triangles)]

    @staticmethod
    def of(rings):
        out = []
        for ring in rings:
            ring = [tuple(p) for p in (ring if area(ring) > 0 else ring[::-1])]
            out.append(([ring], *triangles([ring])))
        return Drawing(out)

    def size(self):
        p = np.array([q for o, _, _ in self.shapes for ring in o for q in ring])
        return p.min(0), p.max(0)

    def solid(self, skin, high, low=-0.0012, bevel=0.0):
        """Corners, directions and faces, for the nearest copy."""
        V, N, F, base = [], [], [], 0

        def take(q, f, own):
            nonlocal base
            q, f = _finer(np.array(q, float), np.array(f), skin)
            z, n = skin(q[:, :2])
            to = np.stack([skin.f.r, skin.f.u, skin.f.n])
            v = skin.f.put(q[:, :2], z) + (n @ to) * q[:, 2:3]
            n = n @ to
            if own:                                       # a facet has one direction of its own
                g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]).sum(0)
                n = np.tile(g / np.linalg.norm(g), (len(v), 1))
            V.append(v), N.append(n), F.append(f + base)
            base += len(v)

        for rings, points, tris in self.shapes:
            top = rings
            if bevel:
                top = [_inner(r, bevel) for r in rings]
                points, tris = triangles(top)
                for a, b in zip(rings, top):
                    for i in range(len(a)):
                        take([(*a[i - 1], high * 0.45), (*a[i], high * 0.45), (*b[i], high), (*b[i - 1], high)], [(0, 1, 2), (0, 2, 3)], True)
            take([(*p, high) for p in points], tris, False)
            edge = high * 0.45 if bevel else high
            for a in rings:
                for i in range(len(a)):
                    take([(*a[i - 1], low), (*a[i], low), (*a[i], edge), (*a[i - 1], edge)], [(0, 1, 2), (0, 2, 3)], True)
        return np.concatenate(V), np.concatenate(N), np.concatenate(F)

    def plain(self, off):
        """The same with fewer corners: none of those left out lay further than `off` from the outline. For the copies at a distance."""
        def slim(ring):
            p = np.array(ring)
            a = int(((p - p.mean(0)) ** 2).sum(1).argmax())
            p = np.roll(p, -a, 0)
            keep = {0, int(((p - p[0]) ** 2).sum(1).argmax())}
            todo = [tuple(sorted(keep)), (max(keep), len(p))]
            while todo:
                i, j = todo.pop()
                if j - i < 2: continue
                u, v = p[i], p[j % len(p)]
                w = p[i + 1:j]
                d = np.abs((v - u)[0] * (w - u)[:, 1] - (v - u)[1] * (w - u)[:, 0]) / max(np.linalg.norm(v - u), 1e-9)
                if d.max() > off:
                    k = i + 1 + int(d.argmax())
                    keep.add(k)
                    todo += [(i, k), (k, j)]
            return [tuple(p[i]) for i in sorted(keep)]
        out = []
        for rings, points, tris in self.shapes:
            less = [slim(r) for r in rings]
            new, faces = triangles(less) if all(len(r) > 2 for r in less) else (points, tris)
            whole = sum(area(r) for r in less)
            good = len(faces) < len(tris) and abs(whole - sum(cross(*(new[i] for i in f)) for f in faces) / 2) < 1e-9
            out.append((less, new, faces) if good else (rings, points, tris))
        return Drawing(out)

    def face(self, skin, high):
        """Its face alone, for the copies at a distance."""
        V, N, F, base = [], [], [], 0
        to = np.stack([skin.f.r, skin.f.u, skin.f.n])
        for _, points, tris in self.shapes:
            q = np.array(points, float)
            z, n = skin(q)
            V.append(skin.f.put(q, z) + (n @ to) * high), N.append(n @ to), F.append(np.array(tris) + base)
            base += len(q)
        return np.concatenate(V), np.concatenate(N), np.concatenate(F)


def mark(high, wind=3):
    """The mark of VeryFast from emblem.py: the tick and its lines of wind."""
    return Drawing.of([[(x * high, y * high) for x, y in s] for s in emblem.SHAPES[:1 + wind]])


def word(text, high, spacing=0.06, slant=0.0, wide=1.0, thick=0.0):
    """Letters of Michroma as solid corners, `high` metres for a capital, set about their middle. `thick` makes the strokes fatter by that much on each side, in metres."""
    table, shapes, x = emblem.letters(), [], 0.0
    k = high / 0.75
    for c in text:
        row = table[c]
        if row["points"]:
            go = lambda ps, x=x: [((px + x) * k * wide + py * k * slant, py * k) for px, py in ps]
            rings = [go(o) for o in row["outlines"]]
            big = max(rings, key=lambda o: abs(area(o)))
            if area(big) < 0: rings = [r[::-1] for r in rings]
            if thick:
                rings = [_inner(r, -thick) for r in rings]
                points, tris = triangles(rings)
                if abs(sum(area(r) for r in rings) - sum(cross(*(points[i] for i in f)) for f in tris) / 2) > 1e-9: raise ValueError(f"{c} does not bear strokes that much thicker")
                shapes.append((rings, points, tris))
            else: shapes.append((rings, go(row["points"]), row["triangles"]))
        x += row["advance"] + spacing
    out = Drawing(shapes)
    lo, hi = out.size()
    mid = (lo + hi) / 2
    move = lambda ps: [(a - mid[0], b - mid[1]) for a, b in ps]
    return Drawing([([move(r) for r in o], move(p), t) for o, p, t in shapes])


def stroke(line, wide):
    """A bent bar of light of one width along `line`, cut off square."""
    p = np.array(line, float)
    way = unit(np.diff(p, axis=0))
    side = np.c_[-way[:, 1], way[:, 0]]
    left, right = [p[0] + side[0] * wide / 2], [p[0] - side[0] * wide / 2]
    for i in range(1, len(p) - 1):
        m = side[i - 1] + side[i]
        m = m / (m @ m) * 2
        left.append(p[i] + m * wide / 2), right.append(p[i] - m * wide / 2)
    left.append(p[-1] + side[-1] * wide / 2), right.append(p[-1] - side[-1] * wide / 2)
    return Drawing.of([[tuple(q) for q in right + left[::-1]]])


def disc(radius, many=24):
    a = np.linspace(0, 2 * np.pi, many, endpoint=False)
    return Drawing.of([[(radius * np.cos(t), radius * np.sin(t)) for t in a]])
