"""What a face can do: seventeen shapes that the engine blends, taken from the _facial files of Microsoft Rocketbox (MIT).

Each avatar of the library comes a second time with 170 shapes of its face, made by hand. The heads here all have the points of two clean skulls
(faces.base_mesh), so what the points of those two do, the points of every head do. game/place/people/life.gd mixes the shapes to moods and words."""
import numpy as np

from fbx import Avatar

FACIAL = {"m": "Business_Male_04_facial", "f": "Female_Adult_11_facial"}
# Name in the game: what it is made of. L is the person's own left, +X.
ACTS = {
    # words
    "open": {"AA_VI_10_aa": 1.0}, "oh": {"AA_VI_13_O": 0.9, "AA_VI_14_U": 0.6}, "eh": {"AA_VI_11_E": 1.0}, "ff": {"AA_VI_02_FF": 1.0}, "shut": {"AA_VI_01_PP": 1.0},
    # brows and eyes
    "frown": {"AU_04_BrowLowerer": 0.8}, "inner": {"AU_01_InnerBrowRaiser": 1.0}, "outer_l": {"AU_02_L_OuterBrowRaiser": 0.9}, "outer_r": {"AU_02_R_OuterBrowRaiser": 0.9},
    "squint": {"AU_06_CheekRaiser": 0.65, "AU_07_LidTightener": 0.45}, "sneer": {"AU_09_NoseWrinkler": 1.0},
    # mouth
    "smile_l": {"SR_34_Mouth_Smile_Left": 0.8, "AU_12_L_LipCornerPuller": 0.35, "AU_06_L_CheekRaiser": 0.35}, "smile_r": {"SR_35_Mouth_Smile_Right": 0.75, "AU_12_R_LipCornerPuller": 0.3, "AU_06_R_CheekRaiser": 0.3},
    "grin": {"HB_07_MouthSmile": 1.0}, "sad": {"AU_15_LipCornerDepressor": 0.85}, "teeth": {"AU_25_LipsPart": 0.8, "AU_20_LipStretcher": 0.5}, "press": {"AU_24_LipPressor": 1.0}}


def acts(work, sex, base_at, keep):
    """How far each point of a clean skull goes in each of ACTS: (points, acts, 3), metres."""
    a = Avatar(work / "fbx" / f"{FACIAL[sex]}.fbx")
    assert len(a.parts["head"]["at"]) == len(keep) and np.abs(a.parts["head"]["at"][keep] - base_at).max() < 1e-4, "the two files of this avatar are not the same head"
    return np.stack([sum(k * a.moved(shape)[keep] for shape, k in made.items()) for made in ACTS.values()], 1)


def settled(mesh):
    """Eyes stay where they are, and no lid goes into one."""
    at, kind, by = mesh["at"], mesh["kind"], mesh["acts"].copy()
    by[kind == 2] = 0
    for side in (1, -1):
        v = at[(kind == 2) & (at[:, 0] * side > 0)]
        r = np.ptp(v[:, 0]) / 2
        c = np.array([(v[:, 0].max() + v[:, 0].min()) / 2, (v[:, 1].max() + v[:, 1].min()) / 2, v[:, 2].max() - r])
        near = np.flatnonzero((kind == 0) & (np.linalg.norm(at - c, axis=1) < r * 1.7) & (at[:, 2] > c[2]))
        for k in range(by.shape[1]):
            q = at[near] + by[near, k] - c
            d = np.linalg.norm(q, axis=1)
            least = np.minimum(r + 0.0006, np.linalg.norm(at[near] - c, axis=1))
            by[near, k] += q * (np.maximum(least / np.maximum(d, 1e-6), 1) - 1)[:, None]
    by[np.linalg.norm(by, axis=2) < 4e-5] = 0
    return by


def carried(at, skin_at, skin_acts, near=3):
    """The same for things that stand on the skin, such as lashes and brows."""
    from scipy.spatial import cKDTree
    d, i = cKDTree(skin_at).query(at, near)
    w = 1 / (d + 2e-4)
    return np.einsum("nk,nkac->nac", w / w.sum(1, keepdims=True), skin_acts[i])
