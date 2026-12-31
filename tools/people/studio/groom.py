"""Hair, lashes and brows of a private performer: our own strips (tools/people/hair.py) on their skull, within their own hairline.

The studio's hair hangs on a thousand lines of shader of its own. Ours costs less, is lit like everybody's, and Phong's four cuts of the menu are ours anyway."""
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree

import hair
from hair import HALF, LOCK, SHORT, WISP, Groom, Head, ahead, cap, down, edge, ends, scatter, sides, step, unit, whorl
from pack import save

ART = Path(__file__).resolve().parents[3] / "game/assets/cast"


class Scalp(Head):
    """hair.Head for a head of fit.py."""

    def reach(self, ray):
        """Over the ears and not through them."""
        super().reach(ray[:1])
        _, i = self.rays.query(ray, 60)
        return np.quantile(self.round[i], 0.80, 1)

    def __init__(self, a, sex, id, hem, outfits):
        self.name, self.names, self.info = id, ["Head", "Neck", "Spine2"], {"sex": sex}
        self.a = {"at": a["at"], "normal": a["normal"]}
        skin = (a["kind"] == 0) | (a["kind"] == 1)
        self.skin = a["index"][skin[a["index"]].all(1)]
        self.coarse = a["scalp_mesh"]
        self.rng = np.random.default_rng(sum(map(ord, id)))
        self.eye = np.array([e["middle"] + [0, 0, e["radius"]] for e in a["eyes"].values()]).mean(0)
        high = a["at"][(a["kind"] == 0) & (a["at"][:, 1] > self.eye[1] - 0.02)]
        self.c = np.array([0, self.eye[1] + 0.028, (high[:, 2].min() + high[:, 2].max()) / 2 - 0.004])
        self.tall = high[:, 1].max() - self.eye[1]
        p, n, f, _ = scatter(self.rng, a["at"], a["normal"], self.skin, 60000)
        self.pool, self.tree, self.hem = (p, n), cKDTree(p), hem
        # Nothing grows on an ear.
        face = (a["kind"][self.skin[f]] == 0).all(1)
        self.grown = face & (hem(p) > 1.0)
        self.bare = cKDTree(p[face & ~self.grown])
        self.body = []
        for o in outfits:
            _, m = hair.cast(ART / f"{o}.cast.bin")
            q, k, _, _ = scatter(self.rng, m["at"], m["normal"], m["index"], 60000)
            m = (q[:, 1] > 1.0) & (np.abs(q[:, 0]) < 0.30)
            self.body.append((q[m], k[m]))
        if self.body:
            self.body = [np.concatenate(v) for v in zip(*self.body)]
            self.under = cKDTree(self.body[0])


class Cut(Groom):
    """Groom whose broad under-strips end at the hairline: with these high foreheads they would lie on the bare skin before it."""
    trimmed = True
    close = 0.0

    def patch(self, *a, cling=0.0, **k): super().patch(*a, cling=max(cling, self.close), **k)

    def shell(self, *a, **k):
        fine, self.h.skin = self.h.skin, self.h.coarse
        super().shell(*a, **k)
        self.h.skin = fine

    def lay(self, path, norm, wide, kind, roll=0.25, inner=False, *more, **rest):
        if inner and self.trimmed:
            count, n = path.shape[:2]
            out = self.h.hem(path.reshape(-1, 3)).reshape(count, n) < 3.0
            out[:, 0] = False
            last = np.where(out.any(1), out.argmax(1) - 0.5, n - 1)
            at = np.linspace(0, 1, n)[None] * last[:, None]
            i = np.minimum(at.astype(int), n - 2)
            f = (at - i)[..., None]
            row = np.arange(count)[:, None]
            wide = np.broadcast_to(np.asarray(wide, float), (count,)) * step(last, 0.8, 2.5)      # a stump is no strip
            path, norm = (q[row, i] * (1 - f) + q[row, i + 1] * f for q in (path, norm))
        super().lay(path, norm, wide, kind, roll, inner, *more, **rest)


def let_down(g, part=0.0, **more):
    """hair.loose, with short hair beside the parting and along the brow: the skulls of the public cast are painted there and these are not."""
    g.trimmed = False
    hair.loose(g, part=part, **more)
    side = lambda s: np.where(s.p[:, 0] > part, 1.0, -1.0)
    # Off the brow up and back, and at the temples down behind it.
    brow = lambda s: step(s.a, 1.05, 0.65)
    out = lambda s: np.stack([side(s) * (0.30 + s.top), 0.75 * brow(s) * (1 - s.top) - 0.75 * (1 - brow(s)), -0.60 + 0 * s.x], 1)
    g.patch(70, lambda s: step(np.abs(s.p[:, 0] - part), 0.014, 0.004) * step(s.e, 0.40, 0.60), lambda s: np.tile([0, 0.15, -1.0], (len(s.p), 1)), 0.032, wide=0.017, kind=LOCK, rise=0.01, fall=0, room=0.0006, steps=5, clump=0, wander=0.03, under=0.55, cling=0.8)
    g.patch(260, lambda s: step(np.abs(s.p[:, 0] - part), 0.045, 0.006) * step(s.e, 0.40, 0.65), out, 0.045, wide=0.015, kind=LOCK, rise=0.04, fall=0.05, room=0.0022, steps=6, clump=0, wander=0.05, under=0.15, cling=0.5)
    g.patch(260, lambda s: step(s.hem, 0.030, 0.004) * step(s.z, -0.02, 0.02), out, 0.050, wide=0.012, kind=HALF, rise=0.03, fall=0.0, room=0.0022, steps=6, clump=0, wander=0.06, hold=0.35, under=0.1, cling=0.5)


def combed(make, close=0.45):
    """The same cut, held to the head: what is combed back would fly off behind the crown of these skulls."""
    def out(g):
        g.close = close
        make(g)
    return out


def pixie(g):
    """Short, soft and swept to one side over the brow."""
    way = lambda s: unit(whorl(s) + np.stack([0.75 * s.top, 0 * s.x, 0.55 * s.top], 1))
    sides(g, 0.018, over=0.026, room=0.002)
    cap(g, way, 0.060)
    g.patch(380, lambda s: s.top + 0.30 * step(s.e, -0.05, 0.45), way, lambda s: 0.052 + 0.018 * s.front, wide=0.011, kind=HALF, rise=0.22, fall=0.16, room=0.007, clump=0.35, wander=0.12, steps=7, taper=0.45)
    ends(g, way, 0.070, 170)
    g.patch(110, lambda s: (1 - s.top) * step(s.z, 0.045, 0.01) * step(s.e, -0.5, 0.1), down, 0.036, wide=0.009, kind=WISP, rise=0.15, fall=0.15, room=0.003, clump=0.3, wander=0.14, steps=5)


def across(g):
    """Clipped at the sides, long on top, and brushed over to the left."""
    way = lambda s: unit(np.stack([1.0 + 0 * s.x, 0.35 * s.front, 0.25 * s.front - 0.45 * (1 - s.front)], 1))
    sides(g, 0.007)
    cap(g, way, 0.055, rise=0.3)
    g.patch(330, lambda s: s.top + 0.03 * step(s.e, 0.05, 0.45), way, lambda s: 0.052 + 0.020 * s.front, wide=0.012, kind=HALF, rise=lambda s: 0.40 + 0.6 * s.front, fall=0.15, room=lambda s: 0.007 + 0.009 * s.front, clump=0.5, wander=0.12, steps=7, hold=0.10, taper=0.5)
    g.patch(90, lambda s: s.top, way, 0.060, wide=0.010, kind=WISP, rise=lambda s: 0.5 + 0.8 * s.front, fall=0.12, room=0.012, clump=0.4, wander=0.24, steps=7)


def forward(g):
    """Cropped, with a short thick fringe."""
    way = lambda s: unit(whorl(s) + np.stack([0.15 + 0 * s.x, 0 * s.x, 0.6 * s.top], 1))
    sides(g, 0.012, over=0.008)
    cap(g, way, 0.050)
    g.patch(400, lambda s: s.top + 0.12 * step(s.e, 0.05, 0.45), way, lambda s: 0.046 + 0.008 * s.front, wide=0.011, kind=HALF, rise=0.40, fall=0.16, room=0.008, clump=0.5, wander=0.22, steps=6, taper=0.5)
    ends(g, way, 0.056, 170, rise=0.5)


# The studio's word for a cut, and ours for one like it.
MEN = {"curtains": combed(hair.curtain, 0.22), "sidepart": combed(hair.parted), "undercut": combed(across, 0.30), "crop": combed(forward, 0.15), "slickback": combed(hair.slick, 0.50), "crew": hair.crew, "buzz": hair.buzz, "fade": hair.crew, "quiff": hair.quiff, "bun": lambda g: hair.bun(g, tie=(0.0, 0.03, -0.11), size=0.024)}
WOMEN = {"long": lambda g: let_down(g, end=-0.27, part=0.002, wave=0.006, turns=2.2), "lob": lambda g: let_down(g, end=-0.165, part=0.020, wave=0.006, turns=1.6, room=0.013), "bob": lambda g: let_down(g, end=-0.120, part=-0.018, blunt=0.7, room=0.013),
         "pixie": combed(pixie, 0.25), "bun": hair.bun, "braid": lambda g: hair.ponytail(g, tie=(0.0, -0.025, -0.108), long_=0.26, bangs=0.0), "ponytail": hair.ponytail}


# Cuts that hang over the ears.
COVERS = ("long", "lob", "bob")


def build(who, a, folder, said, acts, fibres, hem, outfits, player):
    sex, id = who.spec["sex"][0], who.id
    h = Scalp(a, sex, id, hem, outfits)
    sizes = []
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
    sizes.append(save(folder / f"{id}_brow.cast.bin", {"kind": "brow", "sex": sex}, m["at"], m["normal"], m["uv"], whole, np.zeros((n, 4), int), np.eye(1, 4).repeat(n, 0), ["Head"], m["color"], uv2=m["uv2"], tangent=m["tangent"],
                      acts={k: (m["at"] + np.concatenate(v), m["normal"]) for k, v in moved.items()}))
    cut = said.get("style") or who.spec["style"]
    styles = hair.STYLES if player else {"": (MEN if sex == "m" else WOMEN).get(cut)}
    for s, make in styles.items():
        g = Cut(h, 7)
        if make: make(g)
        else: g.shell(lambda s: 0.25 + 0 * s.x, down, lambda s: 0.0012 + 0 * s.x, layers=2)
        if not g.cards: edge(g, down, 0.004, 20)
        m, whole, middle, far = g.mesh()
        j, w = hair.hung(h, m["at"])
        sizes.append(save(folder / f"{id}_hair{'_' + s if s else ''}.cast.bin", {"kind": "hair", "sex": sex}, m["at"], m["normal"], m["uv"], whole, j, w, h.names, m["color"], uv2=m["uv2"], tangent=m["tangent"], lods=[(0.004, middle), (0.012, far)]))
    return sizes
