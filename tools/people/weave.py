"""The stuffs that clothes are made of, and the pores of skin: twelve tiles that repeat, one under the other.

    python3 tools/people/weave.py game/assets/cast

R and G hold the normal, B how open a spot lies to the light, A the pattern in light and dark. Threads are drawn one by one, nothing is photographed.
The way of weaving is that of Veil's people/make/weave.py, same owner."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

N = 512
Y, X = np.mgrid[0:N, 0:N] / N
TAU = 2 * np.pi
soft = lambda a, s: gaussian_filter(a, s, mode="wrap")


def noise(sx, sy=None, seed=0):
    a = gaussian_filter(np.random.default_rng(seed).normal(size=(N, N)), (sy or sx, sx), mode="wrap")
    return a / a.std()


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tile(height, metres, pattern, open_=None):
    """Heights in metres over a tile this many metres wide."""
    gx, gy = ((np.roll(height, -1, a) - np.roll(height, 1, a)) / (2 * metres / N) for a in (1, 0))
    l = np.sqrt(1 + gx * gx + gy * gy)
    if open_ is None:
        d = sum(height - soft(height, s) for s in (2, 6, 16))
        open_ = np.clip(0.80 + 0.22 * d / (d.std() + 1e-12), 0.15, 1)
    return np.dstack([0.5 - gx / l / 2, 0.5 - gy / l / 2, open_, np.clip(pattern, 0, 1)])


def woven(n, metres, slub=0.12, seed=0, twill=0, fuzz=0.15, across=None):
    """Threads over and under, n each way."""
    m = across or n
    u, v = X * n + 0.10 * noise(26, seed=seed), Y * m + 0.10 * noise(26, seed=seed + 1)
    iu, iv = np.floor(u).astype(int) % n, np.floor(v).astype(int) % m
    r = np.random.default_rng(seed)
    a = np.sqrt(np.clip(1 - (2 * (u % 1) - 1) ** 2, 0, 1)) * (1 + slub * r.normal(size=n))[iu]
    b = np.sqrt(np.clip(1 - (2 * (v % 1) - 1) ** 2, 0, 1)) * (1 + slub * r.normal(size=m))[iv]
    up = ((iu + iv) % twill) < twill // 2 + 1 if twill else (iu + iv) % 2 == 0
    wave = 0.35 * np.where(up, np.sin(np.pi * (v % 1)), np.sin(np.pi * (u % 1)))
    h = np.maximum(np.where(up, a, b) + wave, 0.55 * np.where(up, b, a)) + fuzz * noise(0.8, seed=seed + 2) * 0.5
    return soft(h, 0.7) * metres / n * 0.5, up


def knit(n, rows, metres, seed, plump=1.0):
    """Stocking stitch: columns of small V."""
    u, v = X * n, Y * rows
    s = np.abs(u % 1 - 0.5) * 2
    lean = (v + 0.55 * s) % 1
    leg = np.sqrt(np.clip(1 - (2 * lean - 1) ** 2, 0, 1)) * np.sqrt(np.clip(1 - (2 * np.minimum(s, 1) - 1) ** 2, 0, 1))
    return soft(leg + 0.12 * noise(1.0, seed=seed), 0.8) * metres / n * 0.5 * plump, leg


def sheets():
    streak = lambda a, s: 0.5 + a * noise(1.2, 40, s) + a * noise(40, 1.2, s + 1)
    poplin, _ = woven(74, 0.032, 0.10, 5, fuzz=0.2)
    oxford, _ = woven(44, 0.036, 0.15, 6, fuzz=0.2)
    twill, up = woven(60, 0.036, 0.08, 7, twill=3)
    denim, over = woven(48, 0.036, 0.16, 8, twill=3, fuzz=0.25)
    fleece, a = knit(36, 48, 0.040, 9)
    jersey, b = knit(50, 66, 0.036, 10, 0.7)
    cord, _ = woven(64, 0.032, 0.04, 11, fuzz=0.05)
    grid = np.maximum(step(0.05 - np.abs((X * 6) % 1 - 0.5), 0, 0.03), step(0.05 - np.abs((Y * 6) % 1 - 0.5), 0, 0.03))
    u, v = X * 30, Y * 34
    hole = np.hypot((u + 0.5 * (np.floor(v) % 2)) % 1 - 0.5, (v % 1 - 0.5) * 0.9)
    mesh = 1 - step(0.27 - hole, 0, 0.12)
    grain = np.minimum(noise(2.2, seed=12), 0.7) + 0.5 * noise(5, seed=13)
    rib = np.abs(np.sin(X * 16 * np.pi)) ** 0.7
    wool, w2 = woven(52, 0.045, 0.14, 14, twill=4, fuzz=0.45)
    canvas, _ = woven(30, 0.030, 0.10, 15)
    pore = noise(1.2, seed=52) + 0.6 * noise(3, seed=53)
    pits = -step(noise(2.0, seed=54), 1.3, 2.6)
    return [tile(poplin, 0.032, streak(0.10, 20)), tile(oxford, 0.036, streak(0.12, 22)), tile(twill, 0.036, streak(0.08, 24) + 0.10 * (up - 0.5)), tile(denim, 0.036, 0.30 + 0.45 * ~over + 0.09 * noise(1.2, 60, 26) + 0.05 * noise(1.0, seed=27)),
            tile(fleece, 0.040, 0.42 + 0.25 * a + 0.09 * noise(1.0, seed=28)), tile(jersey, 0.036, 0.44 + 0.18 * b + 0.06 * noise(1.0, seed=29)), tile(cord + 0.00003 * grid, 0.032, 0.5 + 0.08 * noise(1.2, 20, 30) + 0.12 * grid),
            tile(mesh * 0.00025 + jersey * 0.4, 0.075, 0.25 + 0.5 * mesh, 0.35 + 0.65 * mesh), tile(grain * 0.00006, 0.060, 0.5 + 0.12 * grain), tile(rib * 0.0010 + jersey * 0.6, 0.040, 0.3 + 0.4 * rib, 0.3 + 0.7 * rib),
            tile(wool, 0.045, streak(0.10, 32) + 0.08 * (w2 - 0.5)), tile(0.000035 * pore + 0.00006 * soft(pits, 0.8), 0.05, 0.5 + 0.1 * pore + 0.2 * pits), tile(canvas, 0.030, streak(0.10, 34))]


if __name__ == "__main__":
    s = np.concatenate(sheets())
    Image.fromarray((np.clip(s, 0, 1) * 255).round().astype(np.uint8), "RGBA").save(Path(sys.argv[1]) / "weave.webp.bin", "WEBP", quality=88, method=6, exact=True, alpha_quality=88)
