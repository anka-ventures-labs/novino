"""Gives faces back: takes out corners of smooth, closely drawn places that the eye does not miss, to pay for what bikes.py adds elsewhere.

    thin(part, off, turn)        how many faces went

A corner goes only if it lies within smooth sheet (no edge, no fold, no change of shade) and the sheet without it passes within `off` metres of where it was, with its direction within `turn`
degrees. What is left keeps its place, its direction and its shade. Slow and plain, but the same on every machine."""
import numpy as np


def cross(a, b):
    """np.cross for rows of three, without its long preparations: it is asked a quarter of a million times."""
    a0, a1, a2, b0, b1, b2 = (*a.T, *b.T)
    return np.stack([a1 * b2 - a2 * b1, a2 * b0 - a0 * b2, a0 * b1 - a1 * b0], 1)


def _rings(f, many):
    """The faces round each corner."""
    at = np.argsort(f.ravel(), kind="stable")
    start = np.searchsorted(f.ravel()[at], np.arange(many + 1))
    return at // 3, start


def _locked(part):
    """Corners on an open edge, or that lie at the same place as another (a fold)."""
    f, v = part.f, part.v
    e, n = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0, return_counts=True)
    out = np.zeros(len(v), bool)
    out[e[n != 2].ravel()] = True
    _, back, n = np.unique(np.round(v / 1e-5).astype(np.int64), axis=0, return_inverse=True, return_counts=True)
    return out | (n[back.reshape(-1)] > 1)


def thin(part, off=0.0003, turn=4.0, tone=10, passes=6, most=10 ** 9):
    gone = 0
    cos = np.cos(np.radians(turn))
    shade = part.at["COLOR_0"].astype(float) if "COLOR_0" in part.at else np.zeros((len(part.v), 1))
    for _ in range(passes):
        v, n, f = part.v, part.n, part.f
        locked = _locked(part)
        faces, start = _rings(f, len(v))
        free = np.flatnonzero(~locked & (np.diff(start) >= 3) & (np.diff(start) <= 9))
        found = []
        for a in free:
            fan = f[faces[start[a]:start[a + 1]]]
            k = (fan == a).argmax(1)
            r = np.arange(len(fan))
            p, q = fan[r, (k + 1) % 3], fan[r, (k + 2) % 3]
            ring = np.unique(p)
            if len(ring) != len(p) or (n[ring] @ n[a]).min() < cos - 0.06 or np.abs(shade[ring] - shade[a]).max() > tone * 2: continue
            best = None
            for b in ring:
                keep = (p != b) & (q != b)
                i, j = p[keep], q[keep]
                g = cross(v[i] - v[b], v[j] - v[b])
                size = np.sqrt((g * g).sum(1))
                if size.min() < 1e-9: continue
                d = g / size[:, None]
                long = np.maximum(((v[i] - v[b]) ** 2).sum(1), np.maximum(((v[j] - v[b]) ** 2).sum(1), ((v[i] - v[j]) ** 2).sum(1)))
                if (size < 0.12 * long).any(): continue
                if min((d * n[i]).sum(1).min(), (d * n[j]).sum(1).min(), (d @ n[b]).min()) < cos - 0.03: continue
                # The new face over the old corner.
                w = v[a] - v[b]
                x = (cross(w[None], v[j] - v[b]) * d).sum(1) / size
                y = (cross(v[i] - v[b], w[None]) * d).sum(1) / size
                o = np.minimum(np.minimum(x, y), 1 - x - y).argmax()
                if min(x[o], y[o], 1 - x[o] - y[o]) < -0.02: continue
                high = abs(w @ d[o])
                z = 1 - x[o] - y[o]
                way = n[b] * z + n[i[o]] * x[o] + n[j[o]] * y[o]
                way = way @ n[a] / np.linalg.norm(way)
                if high > off or way < cos: continue
                if np.abs(shade[b] * z + shade[i[o]] * x[o] + shade[j[o]] * y[o] - shade[a]).max() > tone: continue
                cost = high / off + (1 - way) / (1 - cos)
                if best is None or cost < best[0]: best = (cost, int(a), int(b), ring)
            if best: found.append(best)
        found.sort(key=lambda row: (round(row[0], 6), row[1]))
        touched = np.zeros(len(v), bool)
        to = np.arange(len(v))
        went = 0
        for _, a, b, ring in found:
            if gone + went >= most: break
            if touched[a] or touched[ring].any(): continue
            touched[ring] = touched[a] = True
            to[a] = b
            went += 2
        if not went: break
        f = to[f]
        part.f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]
        gone += went
        if gone >= most: break
    return gone
