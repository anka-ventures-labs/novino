"""Hair, lashes and brows of a private performer. The hair is the studio's own for that performer, bent once by strands.py and thinned here to what a game
can draw; the brows and lashes are the studio's hairs under our strips (tools/people/hair.py)."""
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree

import hair
from fibres import EDGES, needed, strips
from hair import SHORT, Groom, Head, scatter, step, unit
from pack import save
from strands import Strands

ART = Path(__file__).resolve().parents[3] / "game/assets/cast"
# Whose hair Phong puts on for the four cuts of the menu: his own, and three of men with nearly the same skull. The dye stays his.
PLAYER = {"crop": "lead", "fringe": "p095", "quiff": "p089", "tousled": "p104"}


class Scalp(Head):
    """hair.Head for a head of fit.py: the skin that brows stand on, and the clothes that long hair must stay clear of."""

    def __init__(self, a, id, eyes, outfits):
        self.name, self.names = id, ["Head", "Neck", "Spine2"]
        skin = (a["kind"] == 0) | (a["kind"] == 1)
        self.rng = np.random.default_rng(sum(map(ord, id)))
        self.eye = np.array(eyes).mean(0) + [0, 0, 0.0135]
        high = a["at"][(a["kind"] == 0) & (a["at"][:, 1] > self.eye[1] - 0.02)]
        self.c = np.array([0, self.eye[1] + 0.028, (high[:, 2].min() + high[:, 2].max()) / 2 - 0.004])
        self.pool = scatter(self.rng, a["at"], a["normal"], a["index"][skin[a["index"]].all(1)], 60000)[:2]
        self.tree = cKDTree(self.pool[0])
        body = []
        for o in outfits:
            _, m = hair.cast(ART / f"{o}.cast.bin")
            q, k, _, _ = scatter(self.rng, m["at"], m["normal"], m["index"], 60000)
            m = (q[:, 1] > 1.0) & (np.abs(q[:, 0]) < 0.30)
            body.append((q[m], k[m]))
        self.body = [np.concatenate(v) for v in zip(*body)] if body else None
        if body: self.under = cKDTree(self.body[0])

    def off_clothes(self, at, room=0.004):
        """What hangs into a collar or a shoulder comes to lie on it."""
        if not self.body: return at
        low = np.flatnonzero(at[..., 1].ravel() < self.eye[1] - 0.09)
        out = at.reshape(-1, 3).copy()
        d, i = self.under.query(out[low], 12)
        w = 1 / (d + 1e-3)
        w = (w / w.sum(1, keepdims=True))[..., None]
        near, up = (self.body[0][i] * w).sum(1), unit((self.body[1][i] * w).sum(1))
        deep = np.clip(room - ((out[low] - near) * up).sum(1), 0, 0.03) * step(d[:, 0], 0.035, 0.025)
        out[low] += up * deep[:, None]
        return out.reshape(at.shape)


    def off_ears(self, at, many, room=0.0015):
        """Hair that falls over an ear does not let it through. What is combed behind the ear stays there: of each hair the greater part decides."""
        out = at.copy()
        n, steps = at.shape[:2]
        q = self.pool[0]
        for side in (-1, 1):
            ear = q[(q[:, 0] * side > 0.066) & (abs(q[:, 1] - self.eye[1] + 0.012) < 0.045) & (q[:, 2] < self.eye[2] - 0.05) & (q[:, 2] > self.eye[2] - 0.13)]
            if len(ear) < 50: continue
            tree = cKDTree(ear[:, 1:])
            lie = np.arange(steps)[None] < many[:, None]
            far = at[..., 0] * side
            row, col = np.nonzero(lie & (far > 0.055) & (abs(at[..., 1] - self.eye[1] + 0.012) < 0.05))
            if not len(row): continue
            d, i = tree.query(at[row, col, 1:], 12, distance_upper_bound=0.006)
            hit = np.isfinite(d).sum(1) > 5
            row, col, i, d = row[hit], col[hit], i[hit], d[hit]
            high = np.where(np.isfinite(d), np.r_[ear[:, 0] * side, 0][i], 0).max(1) + room
            over = np.bincount(row, far[row, col] > high, n) / np.bincount(row, minlength=n).clip(1)
            push = (over[row] > 0.4) & (far[row, col] < high) & (far[row, col] > high - 0.016)
            out[row[push], col[push], 0] = high[push] * side
        return out


def area(s):
    """How much all the hairs would cover laid side by side, for each twentieth of the way from root to tip."""
    long = np.linalg.norm(np.diff(s.at, axis=1), axis=2) * (np.arange(1, s.at.shape[1])[None] < s.many[:, None])
    return np.bincount(np.clip(s.arc[:, 1:] * 20, 0, 19).astype(int).ravel(), (long * s.wide[:, 1:]).ravel(), 20)


def rounder(s, at, by=3):
    """The studio takes a step every ten to thirty millimetres, which near by is a corner in the hair. Steps between them on a curve through all of them (Catmull and Rom).
    Everything else that is said of a step is laid between its neighbours."""
    n, steps = at.shape[:2]
    last = s.many - 1
    k = np.minimum(np.arange((steps - 1) * by + 1)[None], last[:, None] * by)
    i = np.minimum(k // by, np.maximum(last - 1, 0)[:, None])
    t = ((k - i * by) / by)[..., None]
    row, clip = np.arange(n)[:, None], lambda j: np.clip(j, 0, last[:, None])
    a, b = clip(i), clip(i + 1)
    bent = lambda v: (lambda p0, p1, p2, p3: 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ** 2 + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))(v[row, clip(i - 1)], v[row, a], v[row, b], v[row, clip(i + 2)])
    for name in ("way", "normal", "colour"): setattr(s, name, (lambda v: v[row, a] * (1 - t) + v[row, b] * t)(getattr(s, name)))
    for name in ("arc", "open", "seed", "wide"): setattr(s, name, (lambda v: v[row, a] * (1 - t[..., 0]) + v[row, b] * t[..., 0])(getattr(s, name)))
    s.way, s.normal = unit(s.way), unit(s.normal)
    s.many = last * by + 1
    return bent(at)


def own(app, path, h, placed, dye=None, level=2):
    """The hair of a performer as a mesh of strips that the shader turns to the eye (studio_hair.gdshader): points, faces, and coarser faces."""
    s, whole = Strands(app, path, level), Strands(app, path, 0)
    # Fewer hairs than the studio's have to hide as much of the skin and the shirt behind them.
    s.wide *= np.interp(s.arc, np.arange(20) / 20 + 0.025, np.clip(area(whole) / np.maximum(area(s), 1e-9), 1, 2.5))
    at = h.off_clothes(rounder(s, placed(s.at)))
    at = h.off_ears(at, s.many)
    n, steps = at.shape[:2]
    lie = np.arange(steps)[None] < s.many[:, None]
    # Long hair keeps its width to the end: the studio's ends are so fine that a white shirt shines through them. The shader lets each hair on the strip end for itself.
    way = np.cumsum(np.c_[np.zeros(n), np.linalg.norm(np.diff(at, axis=1), axis=2) * lie[:, 1:]], 1)
    long = way[:, -1]
    s.wide = np.maximum(s.wide, s.wide.max(1, keepdims=True) * 0.75 * step(long, 0.15, 0.25)[:, None] * (1 - 0.4 * step(way / np.maximum(long, 1e-6)[:, None], 0.9, 1.0)))
    # A hair thinner than a tenth of a millimetre all along is not worth its faces.
    lie &= (s.wide.max(1) > 0.0001)[:, None]
    err = np.where(lie, needed(at, s.many), 0)
    fine = err > np.clip(0.0022 * np.median(long), 0.0004, 0.0007)
    # Farther off fewer hairs that are wider, and fewer bends in each. First those that show most, but some of all.
    size = s.wide.max(1) * long * (np.where(lie, s.open, 0).sum(1) / lie.sum(1).clip(1)) ** 1.5
    order = np.argsort(-size * np.random.default_rng(3).uniform(0.3, 1, n))
    rank = np.empty(n)
    rank[order] = np.arange(n) / n
    levels = [fine] + [fine & (err > bend) & (rank < share)[:, None] for share, bend in ((0.38, 0.0011), (0.13, 0.0025), (0.05, 0.007))]
    gain = [float(size.sum() / size[rank < share].sum()) for share in (0.38, 0.13, 0.05)]
    used = np.repeat(fine.ravel(), 2)
    new = np.cumsum(used) - 1
    faces = [new[strips(k)] for k in levels]
    two = lambda v: np.repeat(v.reshape(n * steps, -1), 2, 0)[used]
    # A strip stands for several hairs, so grey and dark ones mix in it, or greying hair would be striped.
    each = (s.colour * lie[..., None]).sum(1) / lie.sum(1).clip(1)[:, None]
    s.colour -= ((each - each.mean(0)) * (1 - len(at) / len(whole.at)) * 0.75)[:, None]
    # Somebody else's cut takes the colour of the one who wears it.
    mean = np.median(s.colour[lie], 0)
    colour = s.colour if dye is None else s.colour * dye / mean
    edge = np.tile([-1.0, 1.0], n * steps)[used]
    mesh = {"at": two(at), "normal": two(s.normal), "tangent": np.c_[two(s.way), np.ones(used.sum())], "uv": np.c_[edge, two(s.arc)], "uv2": np.c_[two(s.wide) * 1000, two(s.seed)],
            "color": np.c_[np.sqrt(np.clip(two(colour), 0, 1)), two(s.open)]}
    return mesh, faces, gain, mean


def brows(who, h, folder, acts, fibres):
    sex, id = who.spec["sex"][0], who.id
    # Lashes and single hairs of the brow, where the studio has them. One strip shows five hairs, so not every one is needed.
    g = Groom(h, 3)
    moved, dark = {k: [] for k in acts}, []
    for label, steps, pick, every, wide, thin in (("Cilia", 6, [0, 2, 5], 3, 0.0026, 1.5), ("Brow", 5, [0, 2, 4], 2, 0.0026, 0.75)):
        for side in ("L", "R"):
            rest = fibres(who, f"{label}_{side}", steps, "", sex)[::every][:, pick]
            if label == "Cilia": n = np.tile([0, 0.9, 0.45], (*rest.shape[:2], 1))
            else: n = np.repeat(h.pool[1][h.tree.query(rest[:, 0])[1]][:, None], 3, 1)
            g.lay(rest, n, wide, SHORT, roll=0.12, taper=1.0, thin=thin)
            dark.append(np.full(rest.size // 3 * 2, float(label == "Brow")))
            for k in acts: moved[k].append(np.repeat((fibres(who, f"{label}_{side}", steps, k, sex)[::every][:, pick] - rest).reshape(-1, 3), 2, 0))
    m, whole, _, _ = g.mesh()
    m["color"][:, 3] = np.concatenate(dark)
    m["color"][:, 0] = np.where(m["color"][:, 3] > 0, 0.25, 0.7)
    n = len(m["at"])
    return save(folder / f"{id}_brow.cast.bin", {"kind": "brow", "sex": sex}, m["at"], m["normal"], m["uv"], whole, np.zeros((n, 4), int), np.eye(1, 4).repeat(n, 0), ["Head"], m["color"], uv2=m["uv2"], tangent=m["tangent"],
                      acts={k: (m["at"] + np.concatenate(v), m["normal"]) for k, v in moved.items()})


def hairs(id, sex, h, folder, placed, player, alone, app, dump):
    dye, sizes = None, []
    for cut, whose in (PLAYER if player else {"": id}).items():
        if not (dump / f"{whose}.hair").is_file():
            print("No hair of", whose, "yet. tools/people/studio/bake.sh makes it.")
            continue
        m, faces, gain, mean = own(app, dump / f"{whose}.hair", h, placed, dye, 1 if alone and whose == id else 2)
        dye = mean if player and dye is None else dye
        j, w = hair.hung(h, m["at"])
        loose = round(float(0.5 * step(h.eye[1] - m["at"][:, 1].min(), 0.10, 0.22)), 3)
        sizes.append(save(folder / f"{id}_hair{'_' + cut if cut else ''}.cast.bin", {"kind": "hair", "sex": sex, "shown": {"gain": [round(v, 3) for v in gain], "loose": loose}}, m["at"], m["normal"], m["uv"], faces[0], j, w, h.names, m["color"], uv2=m["uv2"], tangent=m["tangent"],
                          lods=list(zip(EDGES, faces[1:]))))
        print(id, cut, "hair of", whose, len(m["at"]), "points", [len(f) for f in faces], "faces, wider by", [round(v, 2) for v in gain])
    return sizes
