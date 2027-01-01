"""Clothes, hands and shoes of the cast, cut out of the avatars of Microsoft Rocketbox (MIT) and put together anew.

    python3 tools/people/dress.py WORK game/assets/cast [outfit ...]

Every piece of an avatar that hangs together on its picture is one part of one garment, so PIECES can say which is shirt, tie, belt, sole or skin. An
outfit takes pieces from up to three avatars, for all men share one skeleton and all women another. The picture keeps no colour, only light and dark:
colours come from wardrobe.gd. On the picture R is how light the stuff is beside its own middle (0.5), G where the trim runs, and on a low shoe where the
bare foot is painted. The relief has the normal in R and G and the gloss in B."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import LinearNDInterpolator
from scipy.ndimage import gaussian_filter, label
from scipy.spatial import cKDTree

import sew
import shape
from faces import islands
from fbx import Avatar
from out import normals, open_sky
from pack import coarser, save

SRC, ATLAS, PAD, BLANK = 2048, 2048, 10, 72
SLOTS = ["top", "legs", "shoes", "skin", "trim", "shirt", "leather", "sole", "sock", "rib"]


def r(a, b): return list(range(a, b + 1))


# avatar: what: {slot: pieces}
PIECES = {
    "Business_Male_07": {"shirt": {"top": [0, 1, 2, 3, 4, 5, 7, 8, 10, 11, 13]}, "tie": {"trim": [12, 24, 25]}, "hands": {"skin": [6, 9]}},
    "Security_Male_01": {"trousers": {"legs": [0, 4], "leather": [18]}, "shirt": {"top": [1, 2, 3, 5, 9, 10, 11, 12]}, "hands": {"skin": [13, 14, 15, 16]}, "shoes": {"shoes": [17, 19], "sole": r(20, 25)}, "tie": {"trim": [6, 7, 8]}},
    "Male_Adult_20": {"hoodie": {"top": [0, 1, 3, 5, 8], "trim": [2, 4]}, "trousers": {"legs": [6, 7]}, "hands": {"skin": [9, 12]}, "shoes": {"shoes": [10, 11], "sole": r(13, 16)}},
    "Male_Adult_10": {"jacket": {"top": [0, 1, 2, 3, 4, 6, 7], "shirt": [5]}, "trousers": {"legs": [8, 9, 12, 13]}, "hands": {"skin": [11, 15]}, "shoes": {"shoes": [10, 14], "sole": [16, 17]}},
    "Male_Adult_11": {"shirt": {"top": [0, 1, 2, 3, 4, 6, 7, 8, 9, 17]}, "hands": {"skin": [5, 16]}, "trousers": {"legs": [10, 11]}, "shoes": {"shoes": [12, 13], "sole": [14, 15]}},
    "Male_Adult_01": {"polo": {"top": [13, 19, 26]}, "hands": {"skin": [22, 27]}, "shorts": {"legs": [0, 9], "skin": [8, 12]}, "shoes": {"sock": [35, 45], "shoes": r(36, 43) + r(46, 53), "sole": [44, 54]}},
    "Sports_Male_04": {"vest": {"top": [1, 4, 8], "skin": [0, 7]}, "shorts": {"legs": [3, 5, 6, 10], "skin": [11, 13]}, "hands": {"skin": [2, 9]}, "shoes": {"sock": [12, 14], "shoes": [15, 17], "sole": [16, 18]}},
    "Business_Male_02": {"blazer": {"top": [0, 1, 2, 4, 5, 6, 8, 14, 15, 17, 23, 25, 27, 28, 29, 30], "shirt": [3, 7, 9, 11, 16, 20, 21, 22, 24, 26, 37, 38, 39], "trim": [10, 40]}, "trousers": {"legs": [12, 19]}, "hands": {"skin": [31, 32]},
                         "shoes": {"shoes": [33, 34], "sole": [35, 36]}},
    "Male_Adult_14": {"shirt": {"top": [0, 1, 4, 9, 10, 15, 16, 17, 18]}, "trousers": {"legs": [6, 7, 12, 13], "leather": [2, 3]}, "khaki": {"legs": [6, 7, 12, 13]}, "hands": {"skin": [5, 11]}, "shoes": {"shoes": [8, 14], "sole": [19, 20]}},
    "Female_Adult_01": {"shirt": {"top": [0, 2, 4, 12] + r(19, 28), "shirt": [1]}, "hands": {"skin": [3, 11] + r(5, 10) + r(13, 18)}, "trousers": {"legs": [29, 30]}, "shoes": {"shoes": [32, 33], "sole": [31, 34]}},
    "Female_Adult_12": {"jacket": {"top": [0, 1, 2, 3], "shirt": [5, 6, 7, 9]}, "shorts": {"legs": [8, 11, 12, 13, 15, 16], "skin": [14, 17]}, "hands": {"skin": [4, 10] + r(26, 36)},
                        "shoes": {"shoes": [18, 20, 22, 24], "sole": [21, 25], "sock": [19, 23]}},
    "Female_Adult_14": {"trousers": {"legs": [10, 11, 30, 47]}, "shoes": {"legs": [48, 51], "shoes": [49, 52], "sole": [50, 53]}},
    "Female_Adult_17": {"tee": {"top": [1, 3, 4, 8], "skin": [6]}, "hands": {"skin": [5, 7] + r(9, 19) + [32]}, "trousers": {"legs": [0, 2]}, "shoes": {"shoes": [20, 22, 23, 24, 26, 27], "sole": [21, 25]}},
    "Business_Female_01": {"blazer": {"top": [0, 1, 2, 4, 5, 6, 8, 11, 12, 14, 15, 17, 18, 19, 20, 21, 23, 25, 26, 27, 30], "shirt": [3, 9, 13, 16, 22, 28, 29, 31, 33, 34]}, "trousers": {"legs": [7, 24, 35, 40]}, "hands": {"skin": [10, 32] + r(85, 95)},
                           "shoes": {"skin": [36, 43], "shoes": [37, 38, 39, 41, 42, 44] + r(45, 84)}},
    "Pilot_Female_02": {"body": {"top": [2]}, "hands": {"skin": r(10, 23)}},
    "Sports_Female_01": {"legs": {"skin": [14, 15]}},
    # What the crowd of the street wears (strangers.gd): the same avatars that addons/anka_world/people/crowd.gd draws from far away.
    "Male_Adult_09": {"tee": {"top": [1, 2, 3, 5, 6, 8, 9, 11, 12, 13, 14, 15, 16, 17, 19, 20, 21]}, "trousers": {"legs": [0, 4]}, "hands": {"skin": [18, 22]}, "shoes": {"shoes": [7, 10], "sole": r(23, 26)}},
    "Female_Adult_03": {"straps": {"top": [1, 8, 9, 17, 20, 21, 23] + r(25, 33), "skin": [0, 10, 18, 19]}, "hands": {"skin": r(2, 7) + r(11, 16)}, "trousers": {"legs": [22, 24, 34, 36]},
                        "shoes": {"skin": [35, 37], "shoes": [38, 39, 42, 43, 45], "sole": [40, 41, 44]}},
    "Female_Adult_08": {"tee": {"top": r(0, 4)}, "hands": {"skin": [5, 6, 19, 20]}, "trousers": {"legs": [7, 8, 9, 12]}, "boots": {"shoes": [10, 11], "sole": r(13, 18)}, "watch": {"leather": r(21, 24)}},
    "Sports_Female_02": {"tank": {"top": [0, 1, 5] + r(6, 16) + r(18, 23) + r(26, 41), "skin": [2, 3]}, "hands": {"skin": [4, 17, 24, 25]}, "trousers": {"legs": [42, 43, 44, 45, 48, 49]},
                         "shoes": {"shoes": [46, 50], "sole": [47, 51]}, "watch": {"leather": r(52, 55)}},
}
PIECES["Male_Adult_01"]["collar"] = {"shirt": [20, 21]}
PIECES["Male_Adult_01"]["barefoot"] = {"skin": [35, 45]} | {k: v for k, v in PIECES["Male_Adult_01"]["shoes"].items() if k != "sock"}
# Rocketbox's own cloth is drawn with its wear and prints. How much of that stays (light and dark of the whole piece, then of folds and seams), and
# what is trim: "stripe" pale lines on a red jacket, "green" the piping of a jacket. "patch" makes flaps and straps of another cloth like the rest.
# An outfit's own rule goes before that of the avatar.
KEEP = {("m_guard", "shirt"): (0.55, 0.9, ""), ("Male_Adult_01", "polo"): (0, 0, "knit"), ("f_polo", "body"): (0, 0, "knit"), ("f_polo", "shoes"): (0.1, 0.35, ""), ("f_formal", "shoes"): (0.1, 0.35, ""), ("Business_Male_02", "trousers"): (0.25, 0.65, ""), ("Male_Adult_10", "jacket"): (0.15, 0.9, "stripe"), ("Female_Adult_12", "jacket"): (0.1, 0.55, "green"), ("Male_Adult_01", "shorts"): (0.5, 0.9, ""), ("Business_Male_07", "tie"): (0.35, 0.5, ""),
        ("Sports_Male_04", "vest"): (0.0, 0.8, "panel"), ("Female_Adult_12", "shorts"): (0.1, 0.5, ""), ("Female_Adult_14", "trousers"): (0.2, 0.5, ""), ("Female_Adult_01", "trousers"): (0.35, 0.8, ""), ("Female_Adult_17", "trousers"): (0.35, 0.8, "")}
# The clothes of the street stand in for the same clothes far away, so their picture keeps how light the avatar's own is, and main() says which colour
# goes with it. Beside that only what is trim: dark "rings" on a shirt, a pale "band" round the neck, the leather of a "belt".
STREET = {"m_tee": "worn", "m_shirt": "", "m_knit": "rings", "f_straps": "", "f_tank": "", "f_belt": "belt", "f_band": "band"}
# Badges in English, a maker's stitching and the pockets of a pilot: (middle, half size) on the picture as shares, smoothed over.
ERASE = {"Security_Male_01": [((0.5582, 0.4609), (0.027, 0.013)), ((0.1536, 0.5218), (0.031, 0.031)), ((0.8582, 0.5218), (0.031, 0.031))], "Female_Adult_01": [((0.108, 0.657), (0.028, 0.018)), ((0.884, 0.652), (0.028, 0.018))],
         # A figure out of a film, letters at the hem, writing on an arm, and a dragon.
         "Male_Adult_09": [((0.512, 0.605), (0.055, 0.066)), ((0.580, 0.826), (0.036, 0.016)), ((0.108, 0.786), (0.020, 0.048))], "Female_Adult_03": [((0.291, 0.400), (0.034, 0.042))],
         "Pilot_Female_02": [((0.437, 0.586), (0.042, 0.044)), ((0.563, 0.586), (0.042, 0.044))]}
# Two backs have the shade of the avatar's own long hair painted on the cloth. Whoever wears them here has hair of their own, which throws its own shade: (middle, half size).
SHADED = {"Female_Adult_08": ((0.500, 0.362), (0.098, 0.122)), "Sports_Female_02": ((0.500, 0.262), (0.070, 0.058))}
# A polo is buttoned only as far as the chest.
SHUT = {("f_polo", "Pilot_Female_02"): [((0.509, 0.655), (0.016, 0.075))]}
SNEAKERS, CANVAS = ("Male_Adult_10", "shoes"), ("Male_Adult_01", "shoes")
OUTFITS = {
    # sex, pieces, how fine the fold may be cut, whether a tie is laid on
    "m_polo": ("m", [("Male_Adult_01", "polo"), ("Male_Adult_01", "hands"), ("Male_Adult_14", "khaki"), CANVAS]),
    "m_formal": ("m", [("Male_Adult_01", "polo"), ("Male_Adult_01", "hands"), ("Male_Adult_14", "khaki"), CANVAS]),
    "m_hoodie": ("m", [("Male_Adult_20", "hoodie"), ("Male_Adult_20", "hands"), ("Male_Adult_20", "trousers"), ("Male_Adult_20", "shoes")]),
    "m_jacket": ("m", [("Male_Adult_10", "jacket"), ("Male_Adult_10", "hands"), ("Male_Adult_10", "trousers"), SNEAKERS]),
    "m_lagoon": ("m", [("Male_Adult_11", "shirt"), ("Male_Adult_11", "hands"), ("Male_Adult_01", "shorts"), ("Male_Adult_01", "shoes")]),
    "m_guard": ("m", [("Security_Male_01", "shirt"), ("Security_Male_01", "tie"), ("Security_Male_01", "hands"), ("Security_Male_01", "trousers"), ("Security_Male_01", "shoes")]),
    "m_vest": ("m", [("Sports_Male_04", "vest"), ("Sports_Male_04", "shorts"), ("Sports_Male_04", "hands"), ("Sports_Male_04", "shoes")]),
    "m_blazer": ("m", [("Business_Male_02", "blazer"), ("Business_Male_02", "trousers"), ("Business_Male_02", "hands"), ("Business_Male_02", "shoes")]),
    "m_master": ("m", [("Male_Adult_14", "shirt"), ("Male_Adult_14", "trousers"), ("Male_Adult_14", "hands"), ("Male_Adult_14", "shoes")]),
    "f_polo": ("f", [("Pilot_Female_02", "body"), ("Pilot_Female_02", "hands"), ("Sports_Female_01", "legs"), ("Female_Adult_12", "shoes")]),
    "f_formal": ("f", [("Pilot_Female_02", "body"), ("Pilot_Female_02", "hands"), ("Sports_Female_01", "legs"), ("Female_Adult_12", "shoes")]),
    "f_summer": ("f", [("Female_Adult_01", "shirt"), ("Female_Adult_01", "hands"), ("Female_Adult_01", "trousers"), ("Female_Adult_12", "shoes")]),
    "f_hoodie": ("f", [("Female_Adult_12", "jacket"), ("Female_Adult_12", "shorts"), ("Female_Adult_12", "hands"), ("Female_Adult_12", "shoes")]),
    "f_jacket": ("f", [("Female_Adult_12", "jacket"), ("Female_Adult_14", "trousers"), ("Female_Adult_12", "hands"), ("Female_Adult_14", "shoes")]),
    "f_tee": ("f", [("Female_Adult_17", "tee"), ("Female_Adult_17", "hands"), ("Female_Adult_17", "trousers"), ("Female_Adult_17", "shoes")]),
    "m_tee": ("m", [("Male_Adult_09", "tee"), ("Male_Adult_09", "hands"), ("Male_Adult_09", "trousers"), ("Male_Adult_09", "shoes")]),
    "m_shirt": ("m", [("Male_Adult_11", "shirt"), ("Male_Adult_11", "hands"), ("Male_Adult_11", "trousers"), ("Male_Adult_11", "shoes")]),
    "m_knit": ("m", [("Male_Adult_01", "polo"), ("Male_Adult_01", "collar"), ("Male_Adult_01", "hands"), ("Male_Adult_01", "shorts"), ("Male_Adult_01", "barefoot")]),
    "f_straps": ("f", [("Female_Adult_03", "straps"), ("Female_Adult_03", "hands"), ("Female_Adult_03", "trousers"), ("Female_Adult_03", "shoes")]),
    "f_tank": ("f", [("Sports_Female_02", "tank"), ("Sports_Female_02", "hands"), ("Sports_Female_02", "trousers"), ("Sports_Female_02", "shoes"), ("Sports_Female_02", "watch")]),
    "f_belt": ("f", [("Female_Adult_08", "tee"), ("Female_Adult_08", "hands"), ("Female_Adult_08", "trousers"), ("Female_Adult_08", "boots"), ("Female_Adult_08", "watch")]),
    "f_band": ("f", [("Female_Adult_17", "tee"), ("Female_Adult_17", "hands"), ("Female_Adult_17", "trousers"), ("Female_Adult_17", "shoes")]),
    "f_blazer": ("f", [("Business_Female_01", "blazer"), ("Business_Female_01", "trousers"), ("Business_Female_01", "hands"), ("Business_Female_01", "shoes")]),
}
step = shape.step


def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


class Cloth:
    """One avatar's body with its pictures, read once."""

    def __init__(self, work, name, erase=()):
        self.avatar = Avatar(work / "fbx" / f"{name}.fbx")
        self.part = self.avatar.parts["body"]
        self.island = islands(self.part)
        pick = lambda p: np.asarray(Image.open(work / "tex" / f"{name}_body_{p}.webp").convert("RGB").resize((SRC, SRC), Image.LANCZOS)).astype(np.float32) / 255
        self.color, self.normal, self.gloss = pick("color"), pick("normal"), pick("specular").max(-1)
        if name in SHADED:
            (x, y), (w, h) = SHADED[name]
            yy, xx = np.mgrid[:SRC, :SRC] / SRC
            round_ = step(np.hypot((xx - x) / w, (yy - y) / h), 1.0, 0.85)
            light = self.color.mean(-1)
            usual = np.median(light[(np.abs(xx - x) < 1.6 * w) & (np.abs(yy - y) < 1.6 * h) & (round_ == 0) & (light > 0.3)])
            # Not darker than the cloth beside it, and threads and folds stay.
            self.color *= (1 + round_ * np.clip(usual / np.maximum(gaussian_filter(light, 5), 0.05) - 1, 0, 3))[..., None]
        for (x, y), (w, h) in [*ERASE.get(name, []), *erase]:
            y0, y1, x0, x1 = (int(v * SRC) for v in (y - 2 * h, y + 2 * h, x - 2 * w, x + 2 * w))
            yy, xx = np.mgrid[y0:y1, x0:x1] / SRC
            hole = (np.maximum(np.abs(xx - x) / w, np.abs(yy - y) / h) < 1).astype(np.float32)
            soft = gaussian_filter(hole, 3)
            for im in (self.color, self.normal, self.gloss[..., None]):
                for c in range(im.shape[2]):
                    q = im[y0:y1, x0:x1, c]
                    fill = gaussian_filter(q * (1 - hole), h * SRC * 0.7) / (gaussian_filter(1 - hole, h * SRC * 0.7) + 1e-4)
                    q[:] = q * (1 - soft) + fill * soft


def drawn(cloth, box, keep, skin):
    """Light and dark, trim, normal and gloss of one rectangle of an avatar's picture."""
    x0, y0, x1, y1 = box
    c = cloth.color[y0:y1, x0:x1]
    n, g = cloth.normal[y0:y1, x0:x1], cloth.gloss[y0:y1, x0:x1]
    whole, folds, rule = keep
    light = c @ [0.30, 0.59, 0.11]
    trim = np.zeros_like(light)
    red, green, blue = c[..., 0], c[..., 1], c[..., 2]
    top, low = c.max(-1), c.min(-1)
    if rule == "stripe":
        smooth = gaussian_filter(low, 2.5), gaussian_filter(top, 2.5)      # the stripe is worn in the photograph, and its edge would be ragged
        trim = step(smooth[0] / np.maximum(smooth[1], 0.05), 0.42, 0.56) * step(smooth[1], 0.20, 0.30)
    elif rule == "green":
        trim = step(green - np.maximum(red, blue), 0.10, 0.22)
        away = np.clip(gaussian_filter(np.maximum(trim, step(np.minimum(red, blue) - green, 0.05, 0.15)), 2.5) * 3, 0, 1)
        solid = gaussian_filter((1 - away), 14) + 1e-3
        light = light * (1 - away) + gaussian_filter(light * (1 - away), 14) / solid * away
    elif rule == "panel":
        trim = 1 - step(gaussian_filter(blue, 1.0), 0.36, 0.44)
        edge = np.clip(gaussian_filter(np.abs(np.gradient(trim)[0]) + np.abs(np.gradient(trim)[1]), 2.0) * 8, 0, 1)
        light = np.where(trim > 0.5, light * 1.55, light)
        light = light * (1 - edge) + gaussian_filter(light, 6) * edge
    elif rule == "patch":
        soft = gaussian_filter(light, 2)
        dark = step(soft, 0.20, 0.15)
        near = lambda m: gaussian_filter(light * m, 9) / (gaussian_filter(m, 9) + 1e-3)
        light = light * (1 + dark * (np.median(light[dark < 0.1]) / np.maximum(near(dark), 0.02) - 1)) if (dark < 0.1).any() else light
    elif rule == "knit":
        # A striped shirt: nothing of its colours stays, and light and dark come from how high its folds stand.
        nx, ny = gaussian_filter(n[..., 0], 1.5) * 2 - 1, gaussian_filter(n[..., 1], 1.5) * 2 - 1
        bend = np.fft.fft2(np.gradient(ny, axis=0) - np.gradient(nx, axis=1))
        wave = (np.fft.fftfreq(light.shape[0])[:, None] ** 2 + np.fft.fftfreq(light.shape[1])[None] ** 2) * 4 * np.pi ** 2
        wave[0, 0] = 1
        high = np.real(np.fft.ifft2(-bend / wave))
        return np.stack([np.clip(0.5 + 0.018 * (gaussian_filter(high, 2) - gaussian_filter(high, 45)), 0.36, 0.60), trim, trim], -1), np.concatenate([n[..., :2], 0 * light[..., None] + 0.25], -1)
    light = np.maximum(light, 0.012) ** (0.75 if np.median(light) < 0.2 else 1.0)
    middle = np.median(light)
    broad = gaussian_filter(light, 40, mode="nearest")
    ratio = (broad / middle) ** whole * (light / broad) ** folds
    if rule == "even":        # slits and patches that something was sewn to
        ratio = np.maximum(ratio, gaussian_filter(ratio, 14) * 0.90)
    if skin: ratio = (broad / middle) ** 0.55 * (light / broad) ** 0.9
    return np.stack([np.clip(ratio * 0.5, 0, 1), trim, np.zeros_like(trim)], -1), np.concatenate([n[..., :2], g[..., None]], -1)


def marked(c, rule, slot):
    """What is trim on a picture of the street."""
    low, top = gaussian_filter(c.min(-1), 1.2), gaussian_filter(c.max(-1), 1.2)
    if rule == "rings" and slot == "top": return step(top, 0.62, 0.50)
    if rule == "band" and slot == "top": return step(low / np.maximum(top, 0.05), 0.72, 0.84)
    if rule == "belt" and slot == "legs": return step(gaussian_filter(c[..., 0] - c[..., 2], 1.2), 0.03, 0.10)
    # The bare instep is painted on the same piece as the low shoe round it.
    if rule == "band" and slot == "shoes":
        low, top = gaussian_filter(c.min(-1), 1.5), gaussian_filter(c.max(-1), 1.5)
        of, many = label(((top - low) / np.maximum(top, 0.05) > 0.315) & (top > 0.46))
        bare = np.isin(of, 1 + np.flatnonzero(np.bincount(of.ravel(), minlength=many + 1)[1:] > 900))        # not the threads of the tweed
        of, many = label(~bare)
        bare |= np.isin(of, 1 + np.flatnonzero(np.bincount(of.ravel(), minlength=many + 1)[1:] < 500))
        return step(gaussian_filter(bare.astype(np.float32), 1.0), 0.3, 0.7)
    return np.zeros(c.shape[:2], np.float32)


def like_far(rects, cloths, rule):
    """How light each picture of the street is, as light and not as it is written down, and which colour that is a share of: {slot: (box: tone)}, {slot: colour}."""
    line = lambda c: np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    out, colours = {}, {}
    for slot in dict.fromkeys(q[2] for q in rects):
        mine = dict.fromkeys((name, *lo, *hi) for name, _, s, lo, hi in rects if s == slot)
        seen, flat = {}, []
        for name, x0, y0, x1, y1 in mine:
            c = cloths[name].color[y0:y1, x0:x1]
            seen[name, x0, y0, x1, y1] = line(c), marked(c, rule, slot)
            # Only what lies on the piece counts. Round it is the skin of an arm or the next piece.
            p = cloths[name].part
            on = Image.new("1", (x1 - x0, y1 - y0))
            uv = p["uv"][p["index"]] * SRC - [x0, y0]
            for face in uv[((uv > 0) & (uv < [x1 - x0, y1 - y0])).all((1, 2))]: ImageDraw.Draw(on).polygon([tuple(q) for q in face], fill=1)
            keep = np.asarray(on) & (seen[name, x0, y0, x1, y1][1] < 0.1)
            flat.append(seen[name, x0, y0, x1, y1][0][keep])
        flat = np.concatenate(flat)
        light = flat @ [0.2126, 0.7152, 0.0722]
        whole = np.percentile(light, 96) / 1.2        # the picture can say 1.25 and no more
        usual = flat[np.abs(light - np.median(light)) < 0.25 * np.median(light)].mean(0)
        colour = np.clip(usual * whole / (usual @ [0.2126, 0.7152, 0.0722]), 0, 1)
        colours[slot] = "%02x%02x%02x" % tuple(np.round(255 * np.where(colour < 0.0031308, colour * 12.92, 1.055 * colour ** (1 / 2.4) - 0.055)).astype(int))
        for box, (c, trim) in seen.items():
            l = c @ [0.2126, 0.7152, 0.0722]
            if trim.any():        # cloth goes on under the trim
                free = (1 - np.clip(gaussian_filter(trim, 2.5) * 3, 0, 1)) + 1e-4
                l = l * (1 - trim) + trim * gaussian_filter(l * free, 12) / gaussian_filter(free, 12)
            broad = gaussian_filter(l, 40, mode="nearest")
            # White threads where a dark tee is worn are seen as scratches from near.
            if rule == "worn" and slot == "top": l = np.minimum(l, 1.25 * gaussian_filter(np.minimum(l, 1.3 * broad), 10, mode="nearest"))
            # The relief draws the small folds once more, so the picture holds back with them.
            light = np.clip(0.5 * broad / whole * (l / np.maximum(broad, 1e-4)) ** 0.8, 0, 1)
            if slot == "shoes" and trim.any():        # skin is as light as skin, beside its own middle
                own = gaussian_filter(c @ [0.2126, 0.7152, 0.0722], 0.8) ** (1 / 2.2)
                light = light * (1 - trim) + trim * np.clip(0.5 * own / np.median(own[trim > 0.9]), 0, 1)
            out[slot, *box] = np.stack([light, trim, 0 * trim], -1)
    return out, colours


def cut(outfit, cloths, sex, pieces, bones, room=(BLANK, BLANK)):
    """The pieces as one mesh whose picture is laid out anew. `room` is what stays free in the first corner."""
    rects, meshes = [], []
    for name, what in pieces:
        cloth = cloths[name]
        rename = np.array([bones.index(b) if b in bones else 0 for b in cloth.avatar.names])
        shift = REST[sex] - cloth.avatar.bind[cloth.avatar.at["Pelvis"], :3, 3]
        for slot, ids in PIECES[name][what].items():
            for i in ids:
                m = cloth.island == i
                p = cloth.part
                own = m[p["index"]].all(1)
                new = np.cumsum(m) - 1
                uv = p["uv"][m]
                lo, hi = np.floor(uv.min(0) * SRC).astype(int) - PAD, np.ceil(uv.max(0) * SRC).astype(int) + PAD
                lo, hi = np.maximum(lo, 0), np.minimum(hi, SRC)
                rects.append((name, what, slot, lo, hi))
                meshes.append(dict(at=p["at"][m] + shift, uv=uv, index=new[p["index"][own]], bones=rename[p["bones"][m]], weights=p["weights"][m], kind=np.full(m.sum(), len(rects) - 1)))
    # Shelves, tallest first, at the largest scale that fits. Pieces that lie in the same rectangle share it.
    order = sorted(range(len(rects)), key=lambda k: -(rects[k][4] - rects[k][3])[1])

    def lay(scale):
        spots, x, y, high = {}, room[0], 0, room[1]
        for k in order:
            w, h = np.ceil((rects[k][4] - rects[k][3]) * scale).astype(int)
            if x + w > ATLAS: x, y, high = 0, y + high, 0
            if y + h > ATLAS: return None
            spots[k] = (x, y, w, h)
            x, high = x + w, max(high, h)
        return spots

    far, colours = like_far([q for q in rects if q[2] not in ("skin", "shirt")], cloths, STREET[outfit]) if outfit in STREET else ({}, {})
    if colours: print("  colours", colours)
    scale = next(s for s in np.arange(1.0, 0.3, -0.01) if lay(s))
    spots = lay(scale)
    tone, relief = np.zeros((ATLAS, ATLAS, 3), np.float32) + [0.5, 0, 0], np.zeros((ATLAS, ATLAS, 3), np.float32) + [0.5, 0.5, 0.2]
    for k, (name, what, slot, lo, hi) in enumerate(rects):
        x, y, w, h = spots[k]
        a, b = drawn(cloths[name], (*lo, *hi), KEEP.get((outfit, what), KEEP.get((name, what), (0.55, 0.9, ""))) if slot != "shirt" else (0.3, 0.6, "even"), slot == "skin")
        a = far.get((slot, name, *lo, *hi), a)
        fit = lambda im: np.stack([np.asarray(Image.fromarray(im[..., c].astype(np.float32)).resize((w, h), Image.LANCZOS)) for c in range(3)], -1)
        tone[y:y + h, x:x + w], relief[y:y + h, x:x + w] = fit(a), fit(b)
        meshes[k]["uv"] = ((meshes[k]["uv"] * SRC - lo) * scale + [x, y]) / ATLAS
    out, before = {k: [] for k in meshes[0]}, 0
    for m in meshes:
        for k, v in m.items(): out[k].append(v + before if k == "index" else v)
        before += len(m["at"])
    print("  scale of the picture %.2f" % scale)
    return {k: np.concatenate(v) for k, v in out.items()}, [q[2] for q in rects], np.clip(tone, 0, 1), np.clip(relief, 0, 1)


def metres(mesh, count):
    """Where each point lies on the flat cloth, in metres, so that a weave has one size everywhere."""
    i, at, uv = mesh["index"], mesh["at"], mesh["uv"]
    a3 = np.linalg.norm(np.cross(at[i[:, 1]] - at[i[:, 0]], at[i[:, 2]] - at[i[:, 0]]), axis=1)
    d1, d2 = uv[i[:, 1]] - uv[i[:, 0]], uv[i[:, 2]] - uv[i[:, 0]]
    a2 = np.abs(d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1])
    of = mesh["kind"][i[:, 0]]
    s = np.sqrt(np.bincount(of, a3, count) / np.maximum(np.bincount(of, a2, count), 1e-9))
    return uv * s[mesh["kind"]][:, None]


def rims(mesh):
    """How far each point is from an open edge of its garment."""
    _, w = shape.welded(mesh["at"])
    i = w[mesh["index"]]
    e = np.concatenate([i[:, [0, 1]], i[:, [1, 2]], i[:, [2, 0]]])
    key, many = np.unique(np.sort(e, 1), axis=0, return_counts=True)
    edge = np.isin(w, np.unique(key[many == 1]))
    if not edge.any(): return np.ones(len(w))
    return cKDTree(mesh["at"][edge]).query(mesh["at"])[0]


def belly(at, sex, slot):
    """Where weight settles, 0 to 1: a uniform of the shader pushes it out."""
    x, y, z = at.T
    mid = np.exp(-((y - (1.08 if sex == "m" else 1.06)) / 0.15) ** 2) * (0.45 + 0.55 * step(z, -0.05, 0.10))
    limbs = 0.30 * step(y, 0.35, 0.75) * (1 - step(y, 0.85, 1.0)) + 0.22 * step(np.abs(x), 0.2, 0.3) * (1 - step(np.abs(x), 0.36, 0.48))
    return np.where(np.isin(slot, [SLOTS.index(k) for k in ("shoes", "sole", "sock", "skin")]), 0, np.clip(np.maximum(mid * (np.abs(x) < 0.26), limbs), 0, 1))


def closed(mesh, most=0.16):
    """Small holes, where a strap or a button went through, are shut."""
    first, w = shape.welded(mesh["at"])
    i = mesh["index"]
    e = np.concatenate([i[:, [0, 1]], i[:, [1, 2]], i[:, [2, 0]]])
    q = w[e]
    key = np.sort(q, 1)
    _, inv, many = np.unique(key, axis=0, return_inverse=True, return_counts=True)
    open_ = many[inv.ravel()] == 1
    after = {int(a): (int(b), int(x), int(y)) for (a, b), (x, y) in zip(q[open_], e[open_])}
    seen, faces, new = set(), [], {k: [] for k in mesh if k != "index"}
    for start in list(after):
        if start in seen: continue
        loop, at = [], start
        while at in after and at not in seen:
            seen.add(at)
            loop.append(after[at])
            at = after[at][0]
        if at != start or len(loop) < 3: continue
        p = np.array([x for _, x, _ in loop])
        kinds = np.unique(mesh["kind"][p])
        size = np.linalg.norm(mesh["at"][[y for _, _, y in loop]] - mesh["at"][p], axis=1).sum()
        if size > most or len(kinds) > 1: continue
        mid = len(mesh["at"]) + len(new["at"])
        for k in new: new[k].append(mesh[k][p].mean(0) if k in ("at", "uv") else mesh[k][p[0]])
        faces += [(y, x, mid) for _, x, y in loop]
    if not faces: return mesh
    print("  shut", len(new["at"]), "holes")
    return {k: np.concatenate([v, np.array(faces if k == "index" else new[k])]) for k, v in mesh.items()}


def ribbon(mesh, slots, sex, high, low, wide, knot):
    """A tie on a shirt that has none: the blade down the front, a knot over it, and the band that goes from the knot under the collar on both sides."""
    top = np.isin(mesh["kind"], [k for k, s in enumerate(slots) if s == "top"])
    front = top & (mesh["at"][:, 2] > 0) & (np.abs(mesh["at"][:, 0]) < 0.12)
    p = mesh["at"][front]

    def strip(mid, across, out, half, cols, rise):
        """A band along mid; cols go over it from -1 to 1 and rise lifts each."""
        k, n = len(cols), len(mid)
        at = (mid[:, None] + across[:, None] * (half[:, None] * cols)[..., None] + out[:, None] * np.asarray(rise)[None, :, None]).reshape(-1, 3)
        uv = np.stack([np.tile((np.asarray(cols) + 1) / 2, n), np.repeat(np.linspace(0, 1, n), k)], 1)
        a = (np.arange(n - 1)[:, None] * k + np.arange(k - 1)).ravel()
        return at, uv, np.concatenate([np.stack([a, a + k, a + 1], 1), np.stack([a + 1, a + k, a + k + 1], 1)])

    ys = np.linspace(high - 0.018, low, 26)
    z = np.array([p[(np.abs(p[:, 1] - y) < 0.022) & (np.abs(p[:, 0]) < 0.016), 2].max(initial=-1) for y in ys])
    good = z > -0.5
    z = np.interp(ys[::-1], ys[good][::-1], z[good][::-1])[::-1]
    z = gaussian_filter(np.maximum(z, gaussian_filter(z, 2)), 1.0)
    t = np.linspace(0, 1, len(ys))
    cols = np.array([-1, -0.93, -0.35, 0.35, 0.93, 1.0])
    one = lambda v, n: np.tile(np.array(v, float), (n, 1))
    blade = strip(np.stack([0 * ys, ys, z + 0.004 + 0.0015 * np.sin(t * 9)], 1), one([1, 0, 0], 26), one([0, 0, 1], 26), np.interp(t, [0, 0.90, 1.0], [knot * 0.60, wide, 0.002]), cols, [-0.0035, 0.0, 0.0016, 0.0016, 0.0, -0.0035])
    # Rounded and broader above, drawn in at its foot.
    tall = np.array([1.0, 0.96, 0.75, 0.45, 0.15, 0.03, 0.0])
    ky = high - 0.030 + 0.034 * tall
    kz = np.interp(ky, ys[::-1], z[::-1]) + 0.006 + 0.0045 * np.sin(np.pi * np.clip(tall * 0.9 + 0.08, 0, 1))
    kz[0] -= 0.005
    mid = np.stack([0 * ky, ky, kz], 1)
    round_ = np.linspace(-1, 1, 9)
    ball = strip(mid, one([1, 0, 0], 7), one([0, 0, 1], 7), knot * (0.60 + 0.34 * tall) * np.array([0.90, 0.97, 1, 1, 1, 1, 0.95]), round_, 0.0045 * np.sqrt(1 - round_ ** 2) - 0.0055 * round_ ** 8)
    parts = [blade, ball]
    for side in (1, -1):
        # Between the leaf of the collar and its stand, all the way round, so that no end shows from any side.
        t = np.linspace(1, 0, 15)
        fold, leaf = sew.round_neck(sex, True, t)
        way = fold * 0.62 + leaf * 0.38
        way = np.concatenate([[[0.006, high - 0.010, kz[2] - 0.002]], way])
        way[:, 0] = np.abs(way[:, 0]) * side
        along = unit(np.gradient(way, axis=0))
        out = unit(np.stack([way[:, 0], 0 * way[:, 0] + 0.012, way[:, 2] - way[-1, 2] - 0.05], 1))
        out = unit(out - along * (out * along).sum(1, keepdims=True))
        across = np.cross(out, along)
        parts.append(strip(way, across, out, np.full(len(way), 0.0085), np.array([-1, -0.8, 0.8, 1.0]), [-0.002, 0.0, 0.0, -0.002]))
    at, uv, index, before = [], [], [], 0
    for a, u, i in parts:
        at.append(a)
        uv.append(u)
        index.append(i + before)
        before += len(a)
    at = np.concatenate(at)
    of = np.flatnonzero(front)[cKDTree(p).query(at)[1]]
    return dict(at=at, uv=np.concatenate(uv), index=np.concatenate(index), bones=mesh["bones"][of], weights=mesh["weights"][of])


# How much of the belly of the man who lent the shirt is taken in again. Whoever has one of his own gets it from belly in game/place/people/build.gd.
SLIM = {"m_guard": 0.55, "m_formal": 0.9, "m_polo": 0.75}


def slimmer(at, much):
    y = at[:, 1]
    a = much * step(y, 0.86, 1.01) * (1 - step(y, 1.20, 1.36)) * (1 - step(np.abs(at[:, 0]), 0.195, 0.225))
    return at * np.stack([1 - 0.095 * a, np.ones(len(at)), 1 - 0.145 * a], 1)


def thinner(at, line, much):
    """Draws a limb in toward a line of joints. `much` is how thick it stays at each of them."""
    a, b = line[:-1], line[1:]
    way = b - a
    t = np.clip(np.einsum("nkc,kc->nk", at[:, None] - a, way) / (way ** 2).sum(1), 0, 1)
    on = a + t[..., None] * way
    k = np.linalg.norm(at[:, None] - on, axis=2).argmin(1)
    r = np.arange(len(at))
    share = np.asarray(much)[k] * (1 - t[r, k]) + np.asarray(much)[k + 1] * t[r, k]
    return on[r, k] + (at[r] - on[r, k]) * share[:, None]


def school(name, mesh, slots, bones, joint):
    """The body of a pupil inside the uniform: thin arms, legs that fill no trousers, and nothing that shows through."""
    slot = np.array([SLOTS.index(k) for k in slots])[mesh["kind"]]
    is_ = lambda *names: np.isin(slot, [SLOTS.index(k) for k in names])
    at = mesh["at"]
    for side, s in (("L", 1), ("R", -1)):
        own = at[:, 0] * s > 0
        arm = np.array([joint(f"{side} {b}") for b in ("UpperArm", "Forearm", "Hand")])
        m = is_("skin") & (at[:, 0] * s > 0.20)
        at[m] = thinner(at[m], arm, (0.84, 0.88, 1.0))
        leg = np.array([joint(f"{side} {b}") for b in ("Thigh", "Calf", "Foot")])
        if name[0] == "m":
            m = is_("legs") & own
            at[m] = thinner(at[m], leg, (0.95, 0.88, 0.90))
    if name == "m_polo":
        under = is_("legs") * step(at[:, 1], 0.86, 0.93)
        at[:, [0, 2]] *= (1 - 0.07 * under)[:, None]
    if name[0] == "f":
        # The bottom of the shirt is in the skirt.
        at = sew.tucked(at, is_("top"), sew.waist())
        # What a pilot carries on the chest leaves no edge behind.
        much = is_("top") * step(at[:, 2], -0.03, 0.02) * step(np.abs(at[:, 0]), 0.022, 0.035) * step(np.abs(at[:, 0]), 0.165, 0.145) * step(at[:, 1], 1.07, 1.12) * step(at[:, 1], 1.345, 1.31)
        mesh = shape.relax(dict(mesh, at=at), much, 40)
        # Of the legs only what the shorts leave free is needed.
        legs = is_("skin") & (np.abs(at[:, 0]) < 0.25) & (at[:, 1] < 1.1)
        # In a stride the insides of the thighs would come through the skirt.
        near = legs * step(np.abs(at[:, 0]), 0.075, 0.030) * step(at[:, 1], 0.50, 0.63)
        mesh["at"][:, 0] += np.sign(at[:, 0]) * 0.014 * near
        mesh = joined(dict(mesh, edge=np.full(len(at), 0.08)), slots, "legs", [sew.shorts(mesh, legs)])
        legs = np.r_[legs, np.zeros(len(mesh["at"]) - len(legs), bool)]
        mesh["index"] = mesh["index"][~(legs[mesh["index"]].all(1) & (mesh["at"][mesh["index"]][..., 1].min(1) > 0.70))]
        mesh.pop("edge")
    return mesh


def joined(mesh, slots, slot, parts):
    """Puts sewn parts on a mesh, each as a piece of its own."""
    for one in parts:
        slots.append(slot)
        one = dict(one, index=one["index"] + len(mesh["at"]), kind=np.full(len(one["at"]), len(slots) - 1))
        mesh = {k: np.concatenate([v, one[k]]) for k, v in mesh.items()}
    return mesh


def sewn(name, mesh, slots, joint):
    """Collar and cuffs, on a shirt that is ready for them."""
    slot = np.array([SLOTS.index(k) for k in slots])[mesh["kind"]]
    top = slot == SLOTS.index("top")
    polo = name.endswith("polo")
    parts = []
    if name == "m_formal":
        # The same shirt as the polo, tucked in: below the belt it is in the trousers.
        waist = max(sew.loops(mesh, slot == SLOTS.index("legs")), key=lambda loop: loop[:, 1].mean())
        mesh["at"] = sew.tucked(mesh["at"], top, waist)
        mesh["index"] = mesh["index"][~(top[mesh["index"]].all(1) & (mesh["at"][mesh["index"]][..., 1].max(1) < waist[:, 1].min() - 0.03))]
    # The rim of the neck goes under the collar. What turns over on the way would be a dark spot in the opening.
    i, was = mesh["index"], mesh["at"].copy()
    neck = max(sew.loops(mesh, top), key=lambda loop: loop[:, 1].mean())
    mesh["at"][top] = sew.sunk(mesh["at"][top], name[0], not polo, neck)
    faces = [np.cross(at[i[:, 1]] - at[i[:, 0]], at[i[:, 2]] - at[i[:, 0]]) for at in (was, mesh["at"])]
    mesh["index"] = i[(faces[0] * faces[1]).sum(1) > 0]
    for loop in sew.loops(mesh, top):
        middle = loop.mean(0)
        if np.abs(middle[0]) > 0.2:
            side = "L" if middle[0] > 0 else "R"
            parts.append(sew.cuff(mesh, top, loop, unit(joint(f"{side} UpperArm") - joint(f"{side} Forearm")), room=0.003 if polo else 0.0008, deep=0.012 if name[0] == "m" else 0.005))
    parts.append(sew.collar(mesh, top, name[0], not polo))
    return joined(mesh, slots, "rib" if polo else "top", parts)


def on_skirt(mesh, on, y):
    """Where the wrap ends in front at that height."""
    p = mesh["at"][on & (mesh["at"][:, 2] > 0)]
    x = sew.WRAP - 0.018
    return np.array([x, y, float(LinearNDInterpolator(p[:, :2], p[:, 2])(x, y))])


# Necklines so wide that one looked past the neck into the shirt.
BARE = ["f_belt", "f_straps", "f_tank", "f_band"]
# The middle of the emblem, on the left of the chest: across and high.
BADGE = {"m_polo": (0.088, 1.340), "f_polo": (0.076, 1.285)}


REST = {}


def rig(work, art):
    """The two skeletons, unrotated at rest and in the order of the public walkers, with lids, eyes and jaw under the head."""
    from pack import BODY
    up = {"Hips": "", "Spine": "Hips", "Chest": "Spine", "UpperChest": "Chest", "Neck": "UpperChest", "Head": "Neck"}
    for side in ("Left", "Right"):
        up |= {side + "Shoulder": "UpperChest", side + "UpperArm": side + "Shoulder", side + "LowerArm": side + "UpperArm", side + "Hand": side + "LowerArm"}
        up |= {side + "UpperLeg": "Hips", side + "LowerLeg": side + "UpperLeg", side + "Foot": side + "LowerLeg", side + "Toes": side + "Foot"}
    for side in ("Left", "Right"):
        for finger in ("Thumb", "Index", "Middle", "Ring", "Little"):
            before = side + "Hand"
            for part in ("Metacarpal", "Proximal", "Distal") if finger == "Thumb" else ("Proximal", "Intermediate", "Distal"):
                up[side + finger + part] = before
                before = side + finger + part
    up |= {b: "Head" for b in ("LEyeBlinkTop", "REyeBlinkTop", "LEye", "REye", "MJaw")}
    old = {v: k for k, v in BODY.items()}
    names = list(up)
    out = {}
    for sex, name in (("m", "Male_Adult_10"), ("f", "Female_Adult_11")):
        a = Avatar(work / "fbx" / f"{name}.fbx")
        at = [a.bind[a.at[old.get(n, n)], :3, 3] for n in names]
        out[sex] = [[round(float(q), 5) for q in p] for p in at]
    (art / "rig.json.bin").write_text(json.dumps({"names": names, "parents": [names.index(up[n]) if up[n] else -1 for n in names], "at": out}, separators=(",", ":")))


def main():
    work, art = Path(sys.argv[1]), Path(sys.argv[2])
    art.mkdir(parents=True, exist_ok=True)
    if sys.argv[3:] == ["rig"]: return rig(work, art)
    base = {"m": Avatar(work / "fbx" / "Male_Adult_10.fbx"), "f": Avatar(work / "fbx" / "Female_Adult_11.fbx")}
    for s, a in base.items(): REST[s] = a.bind[a.at["Pelvis"], :3, 3]
    for name in sys.argv[3:] or OUTFITS:
        sex, pieces = OUTFITS[name]
        cloths = {a: Cloth(work, a, SHUT.get((name, a), ())) for a in {a for a, _ in pieces}}
        bones = base[sex].names
        pupil = name.endswith(("polo", "formal"))
        room = (1100, 520 + BLANK) if pupil and sex == "f" else (BLANK, BLANK)
        mesh, slots, tone, relief = cut(name, cloths, sex, pieces, bones, room)
        mesh = closed(mesh)
        if name in SLIM: mesh["at"] = slimmer(mesh["at"], SLIM[name])
        if pupil:
            joint = lambda b: base[sex].bind[base[sex].at[b], :3, 3]
            mesh = school(name, mesh, slots, bones, joint)
        if name.endswith("formal"):
            tie = ribbon(mesh, slots, sex, *((1.492, 1.075, 0.032, 0.020) if sex == "m" else (1.424, 1.09, 0.029, 0.018)))
            tie["uv"] = (tie["uv"] * 0.6 + 0.2) * BLANK / ATLAS
            tie["index"] = tie["index"] + len(mesh["at"])
            tie["kind"] = np.full(len(tie["at"]), len(slots))
            slots.append("trim")
            mesh = {k: np.concatenate([v, tie[k]]) for k, v in mesh.items()}
        hands = np.isin(mesh["bones"][:, 0], [k for k, b in enumerate(bones) if "Hand" in b or "Finger" in b or "Foot" in b or "Toe" in b])
        tree = cKDTree(mesh["at"][~hands])
        coarse = lambda mid: tree.query(mid)[0] < 0.05
        mesh = shape.finer(mesh, 0.034, coarse)
        # Both sides of a seam go with the same bones, or light shines through it.
        first, w = shape.welded(mesh["at"])
        mesh["bones"], mesh["weights"] = mesh["bones"][first][w], mesh["weights"][first][w]
        mesh["edge"] = np.minimum(rims(mesh), 0.08)
        if pupil:
            tone[BLANK // 2:BLANK, :BLANK // 2] = [0.36, 0, 0]
            mesh = sewn(name, mesh, slots, joint)
            if sex == "f":
                w, h = room[0], room[1] - BLANK
                tone[BLANK:BLANK + h, :w], relief[BLANK:BLANK + h, :w] = sew.skirt_drawn(w, h)
                mesh = joined(mesh, slots, "legs", [sew.skirt(bones, np.array([1, BLANK + 1, w - 2, h - 2]) / ATLAS)])
                on = mesh["kind"] == len(slots) - 1
                mesh = joined(mesh, slots, "legs", [sew.button(mesh, on, on_skirt(mesh, on, y), 0.0085, np.array([0.25, 0.75]) * BLANK / ATLAS) for y in (1.042, 0.955)])
        if name in BARE:
            neck = base[sex].bind[base[sex].at["Neck"], :3, 3]
            body = np.isin(mesh["kind"], [k for k in range(len(slots)) if slots[k] in ("top", "skin")]) & (np.abs(mesh["at"][:, 0]) < 0.35)
            # The opening that goes right round the neck.
            round_ = lambda loop: abs(np.diff(np.unwrap(np.arctan2(*(np.concatenate([loop, loop[:1]]) - neck)[:, [0, 2]].T))).sum()) > 6
            rim = max(filter(round_, sew.loops(mesh, body)), key=lambda loop: loop[:, 1].mean())
            mesh = joined(mesh, slots, "skin", [sew.shoulders(mesh, body, rim, neck, np.array([k == "skin" for k in slots])[mesh["kind"][body]])])
        slot = np.array([SLOTS.index(slots[k]) for k in mesh["kind"]])
        at = mesh["at"]
        n = normals(at, mesh["index"])
        # A tie is flat and lies on the shirt. It takes the shirt's own direction, or a belly would push its two edges apart.
        tie = np.isin(mesh["kind"], [k for k in range(len(slots)) if slots[k] == "trim"]) if name.endswith(("guard", "formal")) else np.zeros(len(at), bool)
        if tie.any():
            on = np.flatnonzero((slot == SLOTS.index("top")) & (at[:, 2] > 0))
            d, i = cKDTree(at[on]).query(at[tie], 24)
            n[tie] = unit(0.35 * n[tie] + 0.65 * unit((n[on][i] / (d[..., None] + 0.01)).sum(1)))
        sky = open_sky(at, n, [(at, mesh["index"])], reach=0.20, cell=0.005, bias=0.007)
        heavy = belly(at, sex, slot)
        if tie.any(): heavy[tie] = heavy[on][i].max(1)
        color = np.stack([sky, mesh["edge"] / 0.08, slot / 10, heavy], 1)
        facts = {"kind": "outfit", "sex": sex} | ({"badge": BADGE[name]} if name in BADGE else {})
        packed = save(art / f"{name}.cast.bin", facts, at, n, mesh["uv"], mesh["index"], mesh["bones"], mesh["weights"], bones, color, uv2=metres(mesh, len(slots)), lods=coarser(at, mesh["index"], (0.45, 0.18, 0.06), 1.8))
        size = ATLAS // 2 if name in STREET else ATLAS        # the crowd's own page has 1024 for everything
        Image.fromarray((tone * 255).round().astype(np.uint8)).resize((size, size), Image.LANCZOS).save(art / f"{name}.webp.bin", "WEBP", quality=91 if pupil else 82, method=6)
        # The weave comes from elsewhere, so folds and seams are content with half the size and a quarter of the memory.
        Image.fromarray((relief * 255).round().astype(np.uint8)).resize((ATLAS // 2, ATLAS // 2), Image.LANCZOS).save(art / f"{name}_relief.webp.bin", "WEBP", quality=88, method=6)
        print(name, len(at), "points", len(mesh["index"]), "faces", packed // 1024, "KB", [(art / f"{name}{e}.webp.bin").stat().st_size // 1024 for e in ("", "_relief")], flush=True)


if __name__ == "__main__":
    main()
