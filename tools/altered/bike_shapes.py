"""Smooth ways to move a surface, for the scooters (bikes.py). Each of these returns a function that takes places (n, 3) and says how far each goes, in metres.

A shape is the sum of several of them, and every level of detail of a scooter is bent by the same sum: so the whole body, the richer copy and the light copy always agree, and two
parts that touch keep touching. All of them are mirrored about the middle plane unless `one_side` is given, and all fade out smoothly, so light runs over them without a break.
"""
import numpy as np

A = lambda *v: np.array(v, float)


def ease(t):
    """0 below 0, 1 above 1, and smooth to the second slope."""
    t = np.clip(t, 0, 1)
    return t * t * t * (t * (6 * t - 15) + 10)


def bell(t):
    """1 in the middle, 0 from 1 on."""
    t = np.clip(np.abs(t), 0, 1)
    return (1 - t * t) ** 3


def total(*ways):
    def go(p):
        out = np.zeros_like(p)
        for w in ways: out += w(p)
        return out
    return go


def _half(p, one_side=False):
    """Everything on the right side, and the sign to give back."""
    if one_side: return p, 1.0
    s = np.where(p[:, 0] < 0, -1.0, 1.0)
    return np.c_[p[:, 0] * s, p[:, 1:]], s


def _back(d, s):
    d[:, 0] *= s
    return d


def push(at, reach, by, one_side=False):
    """A soft push: `by` at the place `at`, nothing beyond `reach` (three radii)."""
    at, reach, by = A(*at), A(*reach), A(*by)
    middle = not one_side and at[0] == 0

    def go(p):
        q, s = _half(p, one_side)
        w = bell(np.sqrt((((q - at) / reach) ** 2).sum(1)))[:, None]
        d = w * by
        if middle: d[:, 0] = 0
        return _back(d, s)
    return go


def stretch(at, reach, sizes, axes=None, flat=0.6, one_side=False):
    """Larger or smaller by `sizes` along three `axes` (rows) about `at`: whole within `flat` of `reach`, fading to nothing at it. So a lamp, its glass, its frame and the opening in the
    panel change together, and the panel around them takes up the difference."""
    at, reach = A(*at), A(*reach)
    axes = np.eye(3) if axes is None else np.array(axes, float)
    m = axes.T @ np.diag(A(*sizes) - 1) @ axes

    def go(p):
        q, s = _half(p, one_side)
        r = (q - at) @ axes.T / reach
        w = ease((1 - np.sqrt((r * r).sum(1))) / (1 - flat))[:, None]
        return _back(((q - at) @ m.T) * w, s)
    return go


def taper(at, reach, slope, flat=0.6, along=(0, -1, 0)):
    """Narrower toward `along`, by `slope` for each metre: x is multiplied by 1 - slope * distance. For things on the middle plane."""
    at, reach, along = A(*at), A(*reach), A(*along)

    def go(p):
        w = ease((1 - np.sqrt((((p - at) / reach) ** 2).sum(1))) / (1 - flat))
        d = np.zeros_like(p)
        d[:, 0] = -slope * ((p - at) @ along) * p[:, 0] * w
        return d
    return go


def outline(at, radius, new, fade, deep, one_side=False, hold=0.0):
    """A round thing that faces along z gets another outline. `new(angle)` is its radius in parts of the old one, 0 to the right as the axes run and a quarter turn up.
    Beyond `fade` nothing moves, and along z only from deep[0] (none) to deep[1] (all) on. Inside `hold` the middle keeps its form and only grows with the mean."""
    at = A(*at)
    mean = np.mean(new(np.linspace(0, 2 * np.pi, 720, endpoint=False)))

    def go(p):
        q, s = _half(p, one_side)
        x, y = q[:, 0] - at[0], q[:, 1] - at[1]
        far = np.sqrt(x * x + y * y)
        k = new(np.arctan2(y, x)) - 1
        inner = ease((far / radius - hold) / max(1 - hold, 1e-6) * 1.15)
        k = (mean - 1) + (k - (mean - 1)) * inner
        w = np.where(far <= radius, 1.0, ease((fade - far) / (fade - radius)) * radius / np.maximum(far, 1e-9)) * ease((q[:, 2] - deep[0]) / (deep[1] - deep[0]))
        d = np.zeros_like(q)
        d[:, 0], d[:, 1] = x * k * w, y * k * w
        return _back(d, s)
    return go


def square(power=3.0, wide=1.0, high=1.0, scale=1.0):
    """For `outline`: between a circle (2) and a square, as a cushion."""
    def new(a):
        return scale / ((np.abs(np.cos(a)) / wide) ** power + (np.abs(np.sin(a)) / high) ** power) ** (1 / power)
    return new


def lobes(*rows):
    """For `outline`: 1 plus waves, each (how many round the circle, how high, where its crest is)."""
    def new(a):
        return 1 + sum(h * np.cos(k * (a - c)) for k, h, c in rows)
    return new


def curve(points, many=160):
    """A smooth line through the points (Catmull-Rom), drawn finely."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    n = len(p) - 3
    t = np.linspace(0, n, many)
    i = np.minimum(t.astype(int), n - 1)
    u = (t - i)[:, None]
    a, b, c, d = p[i], p[i + 1], p[i + 2], p[i + 3]
    return 0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - 3 * c + d - a) * u ** 3)


def swage(points, high, above, below, out_from, ends=0.16, lift=None):
    """A line pressed into both flanks along `points` (z, y), front to back: the sheet stands out by `high` on the line, falls off over `below` under it and over `above` over it, and the
    line runs out softly at both ends. Only where |x| is above out_from[1]; nothing below out_from[0]."""
    line = curve(points)
    step = np.diff(line, axis=0)
    long = np.sqrt((step ** 2).sum(1))
    run = np.r_[0, np.cumsum(long)]
    way = step / long[:, None]

    def go(p):
        q, s = _half(p)
        out = np.zeros_like(q)
        near = np.flatnonzero((q[:, 0] > out_from[0]) & (q[:, 2] > line[:, 0].min() - 0.1) & (q[:, 2] < line[:, 0].max() + 0.1))
        for lo in range(0, len(near), 20000):
            i = near[lo:lo + 20000]
            zy = q[i][:, [2, 1]]
            rel = zy[:, None] - line[None, :-1]
            t = np.clip((rel * way).sum(2), 0, long)
            off = rel - t[..., None] * way
            k = (off ** 2).sum(2).argmin(1)
            r = np.arange(len(i))
            # Distance from the line, above it positive.
            side = way[k, 0] * rel[r, k, 1] - way[k, 1] * rel[r, k, 0]
            at = (run[k] + (rel[r, k] * way[k]).sum(1)) / run[-1]
            f = np.where(side > 0, ease(1 - side / above), ease(1 + side / below))
            f *= ease(at / ends) * ease((1 - at) / ends) * ease((q[i, 0] - out_from[0]) / (out_from[1] - out_from[0]))
            out[i, 0] = high * f
        return _back(out, s)
    return go


def spokes(at, rim, turn=0.0, curl=0.0, many=5, wave=0.0, phase=0.0):
    """Turns what lies between the hub (rim[0]) and the rim (rim[1]) about the axle: `turn` in radians at half way, `curl` the same as an S, and `wave` makes `many` spokes thicker or
    thinner. Hub and rim stay where they are."""
    at = A(*at)

    def go(p):
        y, z = p[:, 1] - at[1], p[:, 2] - at[2]
        far = np.sqrt(y * y + z * z)
        t = np.clip((far - rim[0]) / (rim[1] - rim[0]), 0, 1)
        a = turn * bell(2 * t - 1) + curl * np.sin(2 * np.pi * t) * bell(2 * t - 1) ** 0.5
        if wave: a = a + wave * np.sin(many * np.arctan2(y, -z) + phase) * bell(2 * t - 1)
        c, s = np.cos(a), np.sin(a)
        return np.c_[np.zeros(len(p)), y * c - z * s - y, y * s + z * c - z]
    return go
