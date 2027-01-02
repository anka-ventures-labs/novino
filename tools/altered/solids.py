"""Badges, letters and bars: flat shapes made solid and laid on a car. y is up in every shape, x to the right of whoever looks at it from outside, so nothing can come out mirrored."""
import numpy as np

import emblem
from mesh import Skin, add, unit


def offset(ring, by):
    """The ring moved inwards by `by` (it turns left)."""
    ring = np.asarray(ring, float)
    d = np.roll(ring, -1, 0) - ring
    d /= np.sqrt((d * d).sum(1, keepdims=True))
    inward = np.stack([-d[:, 1], d[:, 0]], 1)
    before = np.roll(inward, 1, 0)
    both = before + inward
    return ring + both * (by / np.maximum((both * inward).sum(1, keepdims=True), 0.25))


def turned(ring):
    ring = np.asarray(ring, float)
    x, y = ring.T
    return ring if (x * np.roll(y, -1) - np.roll(x, -1) * y).sum() > 0 else ring[::-1]


def ears(ring):
    from draw_letters import triangles
    points, tris = triangles([[tuple(p) for p in ring]])
    return tris


def solid(ring, thick, bevel=0.0, tris=None):
    """A plate with the outline `ring` as corners (x, y, height), ways and faces. The top lies at `thick`, the sides go down to 0, with a slanted edge of `bevel` between."""
    ring = turned(ring)
    top = offset(ring, bevel) if bevel else ring
    tris = ears(top) if tris is None else tris
    v, n, f = [np.c_[top, np.full(len(top), thick)]], [np.tile([0.0, 0, 1], (len(top), 1))], [np.asarray(tris)]
    base = len(top)
    low = thick - bevel
    d = np.roll(ring, -1, 0) - ring
    d /= np.sqrt((d * d).sum(1, keepdims=True))
    for i in range(len(ring)):
        k = (i + 1) % len(ring)
        side = np.array([d[i, 1], -d[i, 0], 0.0])
        for upper, lower, way in (([top, thick], [ring, low], unit((side + [0, 0, 1])[None])[0]),) * bool(bevel) + (([ring, low], [ring, 0.0], side),):
            quad = np.array([[*lower[0][i], lower[1]], [*lower[0][k], lower[1]], [*upper[0][k], upper[1]], [*upper[0][i], upper[1]]])
            v.append(quad)
            n.append(np.tile(way, (4, 1)))
            f.append(np.array([[0, 1, 2], [0, 2, 3]]) + base)
            base += 4
    return np.concatenate(v), np.concatenate(n), np.concatenate(f)


def join(list_):
    v, n, f, base = [], [], [], 0
    for a, b, c in list_:
        v.append(a); n.append(b); f.append(np.asarray(c) + base)
        base += len(a)
    return np.concatenate(v), np.concatenate(n), np.concatenate(f)


def mark(high, thick, bevel=None):
    """The mark of VeryFast, `high` metres from top to bottom."""
    return join([solid(np.array(s) * high, thick, high * 0.022 if bevel is None else bevel) for s in emblem.SHAPES])


def fewer(ring, by):
    """The ring without the corners that lie closer than `by` to the line between their neighbours that stay."""
    ring = np.asarray(ring, float)

    def half(a, b):
        if b - a < 2: return []
        p, q, r = ring[a % len(ring)], ring[b % len(ring)], ring[np.arange(a + 1, b) % len(ring)]
        d = q - p
        off = np.abs((r - p) @ [-d[1], d[0]]) / max(np.hypot(*d), 1e-9)
        k = int(off.argmax())
        return [] if off[k] < by else half(a, a + 1 + k) + [a + 1 + k] + half(a + 1 + k, b)

    far = int(((ring - ring[0]) ** 2).sum(1).argmax())
    keep = [0] + half(0, far) + [far] + half(far, len(ring))
    return ring[keep] if len(keep) > 2 else ring


def word(text, high, thick, spacing=0.06, sides=True, coarse=0.0):
    """Letters whose capitals are `high` metres, centred on x and standing on 0. `coarse` takes corners away for light copies: how far, as a part of the height, the outline may be off."""
    from draw_letters import triangles
    table = emblem.letters()
    tall = max(y for _, y in table["E"]["points"])
    k, x, out = high / tall, 0.0, []
    for c in text:
        row = table[c]
        if coarse and row["outlines"]:
            points, faces = triangles([[tuple(q) for q in fewer(ring, coarse * tall)] for ring in row["outlines"]])
            row = {**row, "points": points, "triangles": faces}
        if row["points"]:
            p = np.array(row["points"]) * k + [x, 0]
            out.append((np.c_[p, np.full(len(p), thick)], np.tile([0.0, 0, 1], (len(p), 1)), np.array(row["triangles"])))
            for ring in row["outlines"] if sides and thick > 0 else []:
                ring = np.array(ring) * k + [x, 0]
                if not _solid_left(ring, row, k, x): ring = ring[::-1]
                a, b = ring, np.roll(ring, -1, 0)
                d = unit(b - a)
                m = len(ring)
                quad = np.stack([np.c_[a, np.zeros(m)], np.c_[b, np.zeros(m)], np.c_[b, np.full(m, thick)], np.c_[a, np.full(m, thick)]], 1).reshape(-1, 3)
                way = np.repeat(np.c_[d[:, 1], -d[:, 0], np.zeros(m)], 4, 0)
                out.append((quad, way, (np.array([[0, 1, 2], [0, 2, 3]])[None] + np.arange(m)[:, None, None] * 4).reshape(-1, 3)))
        x += (row["advance"] + spacing) * k
    v, n, f = join(out)
    v[:, 0] -= (v[:, 0].min() + v[:, 0].max()) / 2
    return v, n, f


def _solid_left(ring, row, k, x):
    """Whether the letter itself lies to the left of this outline, as it must for its sides to look outwards."""
    a, b = ring[0], ring[1]
    d = (b - a) / np.sqrt(((b - a) ** 2).sum())
    p = ((a + b) / 2 + np.array([-d[1], d[0]]) * 0.004 * k - [x, 0]) / k
    t = np.array(row["points"])[np.array(row["triangles"])]
    s = [((t[:, (i + 1) % 3, 0] - t[:, i, 0]) * (p[1] - t[:, i, 1]) - (t[:, (i + 1) % 3, 1] - t[:, i, 1]) * (p[0] - t[:, i, 0])) for i in range(3)]
    return bool(((s[0] >= 0) & (s[1] >= 0) & (s[2] >= 0)).any())


SEEN = {"nose": (np.array([-1.0, 0, 0]), np.array([0.0, 1, 0]), np.array([0.0, 0, -1])), "tail": (np.array([1.0, 0, 0]), np.array([0.0, 1, 0]), np.array([0.0, 0, 1])),
        "left": (np.array([0.0, 0, 1]), np.array([0.0, 1, 0]), np.array([-1.0, 0, 0])), "right": (np.array([0.0, 0, -1]), np.array([0.0, 1, 0]), np.array([1.0, 0, 0]))}


def place(shape, side, at, lean=0.0, turn=0.0):
    """Puts a flat solid on a flat place: `at` is where its 0 comes, `lean` tips its top away from whoever looks (radians), `turn` turns it round the vertical."""
    v, n, f = shape
    right, up, out = (a.copy() for a in SEEN[side])
    c, s = np.cos(lean), np.sin(lean)
    up, out = up * c - out * s, out * c + up * s
    if turn:
        c, s = np.cos(turn), np.sin(turn)
        r = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
        right, up, out = r @ right, r @ up, r @ out
    m = np.stack([right, up, out])
    return v @ m + np.asarray(at, float), n @ m, f


def fine(shape, most):
    """Cuts faces until no edge is longer than `most`, so that the shape can follow a round body."""
    v, n, f = (np.asarray(a).copy() for a in shape)
    for _ in range(6):
        e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
        long_ = np.sqrt(((v[e[:, 0]] - v[e[:, 1]]) ** 2).sum(1)) > most
        if not long_.any(): break
        ends = np.unique(np.sort(e[long_], 1), axis=0)
        mid = {(a, b): len(v) + i for i, (a, b) in enumerate(map(tuple, ends))}
        v = np.concatenate([v, (v[ends[:, 0]] + v[ends[:, 1]]) / 2])
        n = np.concatenate([n, unit(n[ends[:, 0]] + n[ends[:, 1]])])
        out = []
        for a, b, c in f:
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


def lay(car, where, finish, shape, side, at, lift=0.0, on="body_paint|body_black|body_gloss|body_trim|body_smoke*|body_lens|body_tint|body_face|body_grille", reach=0.35, most=0.04, open_=235, flat=False, along=0, over=None, own_on="*", into=None):
    """Lays a shape on the outside of the car: each corner goes to where the skin is at its place, `lift` above it. `at` (across, up) on nose and tail, (along, up) on the flanks, in the car's
    own numbers. `flat` only follows a parabola through the skin below it, for a badge that is stiff. `along`
    is for long bars: they follow the outermost skin as a polynomial of that degree across (and a straight one upwards), and run over grooves and steps instead of into them. `over` takes the shape of another car, such as the whole
    body for its light copy, and only asks the car itself how far out its own coarse skin stands there."""
    v, n, f = fine(shape, most) if most else shape
    axis, sign = {"nose": (2, -1), "tail": (2, 1), "left": (0, -1), "right": (0, 1)}[side]
    right, up, out = SEEN[side]
    flat_axes = [i for i in range(3) if i != axis]
    p = v[:, :1] * right + v[:, 1:2] * up
    centre = np.zeros(3)
    if axis == 2: centre[:2] = at
    else: centre[1], centre[2] = at[1], at[0]
    p = p + centre
    lo, hi = p.min(0) - 0.01, p.max(0) + 0.01
    lo[axis], hi[axis] = -9, 9
    if axis == 0: lo[0], hi[0] = (-9, 0) if sign < 0 else (0, 9)
    else: lo[2], hi[2] = (-9, 0) if sign < 0 else (0, 9)
    skin = Skin(over if over is not None else car, side, [lo, hi], on)
    depth, ways = skin.at(p[:, flat_axes])
    bad = np.isnan(depth)
    if bad.all(): raise ValueError(f"nothing of {on} lies under a {finish} at {at} on the {side}")
    q = p[:, flat_axes] - centre[flat_axes]
    if flat or along:
        # The shape's own corners are few. The skin is asked at a net of places between them.
        low, high = q.min(0), q.max(0)
        net = np.stack(np.meshgrid(np.linspace(low[0], high[0], 41 if along else 9), np.linspace(low[1], high[1], 7)), -1).reshape(-1, 2)
        if along:
            # Only near the line itself, which may climb across its box.
            least = np.sqrt(((net[:, None] - q[None]) ** 2).sum(2)).min(1)
            net = net[least < 0.06]
        asked, _ = skin.at(net + centre[flat_axes])
        near = ~np.isnan(asked)
        net, asked = np.concatenate([net[near], q[~bad]]), np.concatenate([asked[near], depth[~bad]])
        scale = max(float(np.abs(q[:, 0]).max()), 1e-6)
        if along: terms = lambda q: np.c_[np.stack([(q[:, 0] / scale) ** k for k in range(along + 1)], 1), q[:, 1]]
        else: terms = lambda q: np.c_[np.ones(len(q)), q, q ** 2, q[:, :1] * q[:, 1:]]
        m, use = terms(net), np.ones(len(net), bool)
        fit = np.linalg.lstsq(m, asked, rcond=1e-6)[0]
        for _ in range(12 if along else 4):
            # What lies deeper than the surface by more than a millimetre is a groove, and isn't asked again.
            above = use & ((asked - m @ fit) * sign > -0.001)
            if above.sum() < 3 * m.shape[1] or (above == use).all(): break
            use = above
            fit = np.linalg.lstsq(m[use], asked[use], rcond=1e-6)[0]
        smooth = terms(q) @ fit
        most_out = float(np.max((asked - m @ fit) * sign))
        out_by = min(0.004 if along else 0.015, max(0.0, most_out))
        depth = smooth + sign * out_by
        # Its sides go down to the skin, however far it had to be lifted over a step.
        v = v.copy()
        if v[:, 2].max() > 0: v[v[:, 2] <= 0, 2] -= out_by + lift + 0.001
        if along: slopes = np.c_[np.sum([k * fit[k] * (q[:, 0] / scale) ** (k - 1) for k in range(1, along + 1)], axis=0) / scale, np.full(len(q), fit[along + 1])]
        else: slopes = np.c_[fit[1] + 2 * fit[3] * q[:, 0] + fit[5] * q[:, 1], fit[2] + 2 * fit[4] * q[:, 1] + fit[5] * q[:, 0]]
        ways = np.zeros((len(q), 3))
        ways[:, axis] = sign
        for k, a in enumerate(flat_axes): ways[:, a] = -slopes[:, k] * sign
        ways = unit(ways)
    elif bad.any():
        m = np.c_[np.ones(len(q)), q, q ** 2, q[:, :1] * q[:, 1:]]
        depth = np.where(bad, m @ np.linalg.lstsq(m[~bad], depth[~bad], rcond=1e-9)[0], depth)
    if over is not None:
        q = np.concatenate([p[:, flat_axes], net + centre[flat_axes]])
        own = Skin(car, side, [lo, hi], own_on).at(q)[0]
        out_by = (own - np.concatenate([depth, terms(net) @ fit])) * sign
        out_by = out_by[~np.isnan(out_by) & (np.abs(out_by) < 0.06)]
        if len(out_by): depth = depth + sign * float(np.max(out_by))
    p[:, axis] = depth
    p = p + ways * (v[:, 2:] + lift)
    # Each corner's own way, turned as the skin there is turned from facing straight out.
    t1 = unit(right - ways * (ways @ right)[:, None])
    t2 = np.cross(ways, t1)
    t2 *= np.sign((t2 @ up))[:, None]
    ways = n[:, :1] * t1 + n[:, 1:2] * t2 + n[:, 2:] * ways
    add(car if into is None else into, where, finish, p, ways, f, open_)
    return len(f)
