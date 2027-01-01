"""The lobby of the TechnoPark for mission M10: draws it, bakes its light and packs both into one file for game/place/lobby.gd.

    PYTHONDONTWRITEBYTECODE=1 python3 tools/lobby.py WORK [--light draft|web] [--walls] [--engine PATH]

Needs numpy, Pillow and embreex. Solids, furniture and the baker are Atum World's tools/interior and tools/roomlight; what a lobby has and a flat has not is drawn here:
the glass front, gates, lifts, a stair of stone, a gallery. WORK keeps the drawn pictures of the finishes between two runs.

Writes game/assets/lobby/lobby.bin (shapes, pictures, light) and game/data/novino/lobby.json (floors, walls and where people are).

The frame: metres, y up from the ground of the town, x to the right as one stands on the plaza and looks at the building, z out of it. The glass stands at z = 0, the room
behind it. HERE says where that is in the town. What the town itself has in this room are only fronts that nobody sees; named.gd takes them away, see
`technopark_lobby` in data/novino/story_places.json.
"""

import argparse
import gzip
import json
import struct
import sys
from math import cos, pi, sin
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
ENGINE = Path.home() / "Projects/novino-engine"

# Where the middle of the west entrance wall is in the town, and its turn. Wall 11278 of footing.outlines: (-612.10, 633.32) to (-616.96, 611.27).
HERE = dict(at=[-614.53, 0.0, 622.295], turn=-1.3539)
HALF = 11.1            # half the width between the side walls
DEEP = -17.0
FLOOR = 0.14           # a centimetre and a half over the paving
LOW = 4.9              # the ceiling behind the glass: a wall of the town stands on the line above it
STEP = -2.95
HIGH = 6.4
UP = 3.03              # the gallery: 17 risers of 17 cm
EDGE = -10.0           # where it ends
STAIR = dict(left=-11.1, right=-9.35, foot=-5.28, risers=17, tread=0.295)
GATES = -5.75          # the middle of the gates
FELT = (-3.9, 5.1)     # the part of the gallery's back wall round the screen
RAFT = (-7.4, 8.6, -15.5, -11.0)  # the ceiling that hangs over the chairs
CORNER = (-8.0, -3.95)  # where the glass that runs round the foot of the stair turns
DOOR = 2.3             # clear width of the door

# A finish with a map of its own in MAPS has the colour from there.
FINISHES = {
    "wall.paint": {"class": "emulsion", "base_rgb": [228, 226, 220]},
    "accent.ceiling": {"class": "emulsion", "base_rgb": [236, 235, 231]},
    "accent.floor": {"class": "honed_tile", "base_rgb": [255, 255, 255], "roughness": 0.2, "scale_m": 2.4, "map": "floor"},
    "accent.clad": {"class": "honed_tile", "base_rgb": [255, 255, 255], "roughness": 0.34, "scale_m": 2.4, "map": "clad"},
    "accent.pale": {"class": "polished_stone", "base_rgb": [216, 213, 206], "roughness": 0.22, "scale_m": 2.2},
    "accent.slat": {"class": "timber", "base_rgb": [164, 120, 80], "roughness": 0.5},
    "accent.behind": {"class": "emulsion", "base_rgb": [44, 40, 37]},
    "textile.carpet": {"class": "canvas", "base_rgb": [70, 82, 98], "scale_m": 0.8},
    "textile.mat": {"class": "canvas", "base_rgb": [52, 53, 55], "scale_m": 0.5},
    "textile.rug": {"class": "canvas", "base_rgb": [150, 146, 138], "scale_m": 0.7},
    "textile.seat": {"class": "canvas", "base_rgb": [92, 104, 112]},
    "textile.light": {"class": "fabric", "base_rgb": [186, 178, 164]},
    "accent.hall": {"class": "canvas", "base_rgb": [104, 112, 124], "scale_m": 0.55},
    "accent.felt": {"class": "canvas", "base_rgb": [146, 144, 141], "scale_m": 0.9},
    "accent.raft": {"class": "emulsion", "base_rgb": [222, 217, 208]},
    "metal.fin": {"class": "coated_metal", "base_rgb": [74, 80, 86]},
    "accent.leaf": {"class": "lacquer", "base_rgb": [62, 92, 52], "roughness": 0.5},
    "accent.pot": {"class": "emulsion", "base_rgb": [206, 202, 194]},
    "accent.paving": {"class": "ground", "base_rgb": [170, 166, 158]},
    "light": {"class": "light", "base_rgb": [255, 244, 226], "emission": 1},
}
FINISHES = {("accent." + k.split(".")[1] if k == "metal.fin" else k): v for k, v in FINISHES.items()}
MAPS = {
    "floor": dict(recipe="stone", base=[178, 175, 168], figure="cloud", tiles=2, rows=4, strength=0.9),
    "clad": dict(recipe="stone", base=[92, 94, 96], figure="pietra", tiles=2, rows=4, strength=0.7),
}


class Lobby:
    """Everything that is drawn, and beside it what stops feet and where somebody is."""

    def __init__(self, scene):
        self.s = scene
        self.blocks, self.floors, self.people, self.seats = {}, [], {}, []
        self.spots, self.strips = [], []

    # A thing that nobody walks through: its foot on the floor `y`, and its height for the eye of the camera.
    def solid(self, name, x, z, w, d, h, y=FLOOR, turn=0.0):
        assert name not in self.blocks, name
        self.blocks[name] = dict(at=[round(x, 3), round(y + h / 2, 3), round(z, 3)], size=[w, h, d], turn=turn)

    def floor(self, x0, x1, z0, z1, y, ceiling):
        self.floors.append(dict(min=[x0, z0], max=[x1, z1], y=round(y, 4), ceiling=round(ceiling, 3)))

    def line(self, a, b, power, reach=7.0, wide=0.09, up=-1, shown=True):
        """A lit line in a ceiling or under a rail."""
        (x0, y, z0), (x1, _, z1) = a, b
        if shown:
            self.s.box("light", (x0 + x1) / 2, y + 0.006, (z0 + z1) / 2, max(abs(x1 - x0), wide), 0.012, max(abs(z1 - z0), wide))
        self.strips.append({"from": [x0, y - 0.012, z0], "to": [x1, y - 0.012, z1], "facing": [0, up, 0], "reach": reach, "power": power})

    def spot(self, x, y, z):
        s = self.s
        s.disc("joinery.white", x, y - 0.018, z, 0.075, 0.019)
        s.disc("metal.black", x, y - 0.022, z, 0.062, 0.019)
        s.disc("light", x, y - 0.026, z, 0.048, 0.019)
        self.spots.append([x, y - 0.03, z])


def sheet(s, m, corners, cells, uv=None):
    """A flat face through four corners [a, b, c, d], a to b along its width, with its front where a, b, c run clockwise as seen."""
    a, b, c, d = (np.array(p, float) for p in corners)
    n, k = cells
    u, v = np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, k + 1))
    p = a + (b - a) * u[..., None] + (d - a) * v[..., None]
    wide, tall = np.linalg.norm(b - a), np.linalg.norm(d - a)
    normal = np.cross(d - a, b - a)
    s.patch(m, p, np.broadcast_to(normal / np.linalg.norm(normal), p.shape).copy(), np.stack([u * wide, v * tall], -1) if uv is None else uv)


def level(s, m, x0, x1, z0, z1, y, up=True):
    """A floor or a ceiling. The picture of it runs on over the whole room."""
    n, k = max(1, round((x1 - x0) / 2)), max(1, round((z1 - z0) / 2))
    u, v = np.meshgrid(np.linspace(x0, x1, n + 1), np.linspace(z1, z0, k + 1))
    p = np.stack([u, u * 0 + y, v], -1)
    s.floors.add(m)
    s.patch(m, p, np.broadcast_to([0.0, 1.0 if up else -1.0, 0.0], p.shape).copy(), np.stack([u, v], -1))


def shell(L):
    """Floor, walls and ceilings. Every wall is a board with a back, so that the light of the sky comes in through the glass alone."""
    s = L.s
    t = 0.2
    level(s, "accent.floor", -HALF, HALF, EDGE, -0.03, FLOOR)
    s.box("wall.paint", 0, FLOOR - 0.06, EDGE / 2, 2 * HALF + 0.4, 0.1, -EDGE + 0.2)
    # Ceilings: low behind the glass, high beyond, with a lit edge between them.
    s.box("accent.ceiling", 0, LOW + 0.05, STEP / 2 - 0.02, 2 * HALF, 0.1, -STEP)
    s.box("accent.ceiling", 0, (LOW + HIGH) / 2 + 0.05, STEP + 0.06, 2 * HALF, HIGH - LOW + 0.1, 0.12)
    s.box("accent.ceiling", 0, HIGH + 0.05, (STEP + DEEP) / 2, 2 * HALF, 0.1, STEP - DEEP)
    s.box("accent.fin", 0, LOW + 0.05, -0.02, 2 * HALF + 0.3, 0.14, 0.16)
    # Side walls, in fields with a joint between them, and the back of the hall.
    for side in (-1, 1):
        x = side * (HALF + t / 2)
        s.box("wall.paint", x, (HIGH + 0.1) / 2, DEEP / 2, t, HIGH + 0.1, -DEEP)
        for z in (-2.95, -5.28, -7.64):
            if side > 0: s.box("accent.behind", side * (HALF - 0.0015), (HIGH + FLOOR) / 2, z, 0.003, HIGH - FLOOR, 0.008)
    # Upstairs: felt behind the screen, in panels with a joint between them, and wood on both sides of it.
    a, b = FELT
    s.box("accent.felt", (a + b) / 2, (UP + HIGH) / 2, DEEP - 0.1, b - a, HIGH - UP + 0.2, 0.2)
    for k in range(1, 6): s.box("accent.behind", a + (b - a) * k / 6, (UP + HIGH) / 2, DEEP + 0.0015, 0.012, HIGH - UP, 0.003)
    for x0, x1 in ((-HALF, a), (b, HALF)):
        s.box("accent.behind", (x0 + x1) / 2, (UP + HIGH) / 2, DEEP - 0.1, x1 - x0, HIGH - UP + 0.2, 0.2)
        for i in range(int((x1 - x0 - 0.04) / 0.12)): s.box("accent.slat", x0 + 0.06 + 0.12 * i, (UP + HIGH) / 2, DEEP + 0.022, 0.06, HIGH - UP, 0.045, 0.004)
    # The wall under the gallery: stone with the lifts in it, wood behind the desk.
    s.box("accent.clad", (-9.35 + 2.6) / 2, (FLOOR + UP - 0.3) / 2, EDGE - 0.1, 2.6 + 9.35, UP - 0.3 - FLOOR + 0.1, 0.2)
    s.box("accent.behind", (2.6 + HALF) / 2, (FLOOR + UP - 0.3) / 2, EDGE - 0.1, HALF - 2.6, UP - 0.3 - FLOOR + 0.1, 0.2)
    for i in range(int((HALF - 2.75) / 0.11)):
        s.box("accent.slat", 2.72 + 0.11 * i, (FLOOR + UP - 0.3) / 2, EDGE + 0.02, 0.055, UP - 0.3 - FLOOR, 0.045, 0.004)
    # Skirting.
    s.box("accent.fin", HALF - 0.006, FLOOR + 0.05, EDGE / 2, 0.012, 0.1, -EDGE - 0.1)
    s.box("accent.fin", -HALF + 0.006, FLOOR + 0.05, STAIR["foot"] / 2, 0.012, 0.1, -STAIR["foot"] - 0.1)
    L.solid("wall left", -HALF - 0.1, DEEP / 2, 0.2, -DEEP, HIGH)
    L.solid("wall right", HALF + 0.1, DEEP / 2, 0.2, -DEEP, HIGH)
    L.solid("wall back", 0, DEEP - 0.1, 2 * HALF, 0.2, HIGH - UP, UP)
    L.solid("wall under", (STAIR["right"] + HALF) / 2, EDGE - 0.1, HALF - STAIR["right"], 0.2, UP - FLOOR - 0.01)
    L.floor(-HALF, HALF, EDGE, 0.32, FLOOR, HIGH - FLOOR)


def front(L):
    """The glass front: fins, a rail at the height of the door, a door of two leaves that slide apart. The panes are made in the game."""
    s = L.s
    bay = 22.58 / 8
    m = "accent.fin"
    for i in range(9):
        x = -11.29 + bay * i
        if abs(x) < 0.1:
            s.box(m, x, (2.78 + LOW) / 2, -0.06, 0.06, LOW - 2.78, 0.12, 0.004)
            continue
        s.box(m, x, (FLOOR + LOW) / 2, -0.06, 0.06, LOW - FLOOR + 0.1, 0.12, 0.004)
    for side in (-1, 1):
        wide = 11.29 - bay
        s.box(m, side * (bay + wide / 2), 2.78, -0.06, wide, 0.06, 0.1, 0.004)
        s.box(m, side * (bay + wide / 2), FLOOR + 0.04, -0.06, wide, 0.1, 0.1, 0.004)
        # Posts of the door and the foot of the fixed pane beside it.
        s.box(m, side * (DOOR / 2 + 0.03), (FLOOR + 2.6) / 2, -0.06, 0.06, 2.6 - FLOOR, 0.12, 0.004)
        rest = bay - DOOR / 2 - 0.06
        s.box(m, side * (bay - rest / 2), FLOOR + 0.04, -0.06, rest, 0.1, 0.1, 0.004)
    # The case over the door with its motor, and the eye that sees people come.
    s.box(m, 0, 2.69, -0.07, 2 * bay, 0.24, 0.2, 0.006)
    s.box("panel.black", 0, 2.69, 0.045, 0.24, 0.06, 0.04, 0.012)
    s.box("panel.black", 0, 2.69, -0.185, 0.24, 0.06, 0.04, 0.012)
    s.box("metal.steel", 0, FLOOR - 0.004, -0.06, DOOR, 0.016, 0.16)
    # What a shoe brings in stays on this mat.
    level(s, "textile.mat", -1.5, 1.5, -2.35, -0.28, FLOOR + 0.004)
    for x, z, w, d in ((0, -0.26, 3.08, 0.03), (0, -2.37, 3.08, 0.03), (-1.52, -1.315, 0.03, 2.1), (1.52, -1.315, 0.03, 2.1)):
        s.box("metal.steel", x, FLOOR + 0.002, z, w, 0.008, d)
    for side in (-1, 1):
        L.solid("pane " + str(side), side * (bay + 11.29) / 2, -0.06, 11.29 - bay, 0.12, LOW)
        rest = bay - DOOR / 2
        L.solid("side pane " + str(side), side * (bay - rest / 2), -0.06, rest, 0.12, LOW)
    for side in (-1, 1):
        column(L, side * 5.645, -2.75, LOW)


def column(L, x, z, top):
    L.s.disc("accent.pale", x, FLOOR, z, 0.3, top - FLOOR, 40)
    L.s.disc("accent.fin", x, FLOOR, z, 0.306, 0.1, 40)
    L.solid("column %.1f" % x, x, z, 0.56, 0.56, top)


def stair(L):
    """The side stairs: stone treads on a closed cheek, a sheet of glass and a rail of wood on the open side."""
    s = L.s
    a, b = STAIR["left"], STAIR["right"]
    wide, n, run = b - a, STAIR["risers"], STAIR["tread"]
    rise = (UP - FLOOR) / n
    for i in range(n - 1):
        z, y = STAIR["foot"] - run * (i + 0.5), FLOOR + rise * (i + 1)
        s.box("wall.paint", (a + b) / 2, (FLOOR + y - 0.04) / 2, z - 0.01, wide, y - 0.04 - FLOOR, run, 0.0)
        s.box("accent.pale", (a + b) / 2 + 0.01, y - 0.02, z + 0.012, wide + 0.02, 0.04, run + 0.024, 0.006)
        s.box("metal.black", (a + b) / 2, y + 0.0006, STAIR["foot"] - run * i - 0.03, wide - 0.1, 0.002, 0.035)
        L.floor(a, b, round(z - run / 2, 4), round(z + run / 2, 4), y, 2.6)
    # The seventeenth riser is the edge of the gallery.
    s.box("accent.pale", (a + b) / 2 + 0.01, UP - 0.02, EDGE - 0.02, wide + 0.02, 0.04, 0.1, 0.006)
    # The cheek on the open side is part of the steps. A rail on both sides, 0.9 m over the nosings.
    slope = rise / run
    for x, post in ((b - 0.05, True), (a + 0.07, False)):
        p = [[x, FLOOR + 0.9 + rise, STAIR["foot"] + 0.02], [x, UP + 0.9, EDGE + 0.05], [x, UP + 0.9, EDGE - (0.06 if post else 0.6)]]
        s.tube("accent.slat", np.array(p), 0.022, 12)
        for k in range(0, n, 4):
            z = STAIR["foot"] - run * (k + 0.5)
            y = FLOOR + rise * (k + 1)
            if post: s.rod("metal.steel", [x, y, z], [x, y + 0.9 + rise * 0.5, z], 0.012)
            else: s.rod("metal.steel", [a, y + 0.84 + rise * 0.5, z], [x, y + 0.88 + rise * 0.5, z], 0.008)
    L.solid("stair cheek", b + 0.02, (STAIR["foot"] - 0.1 + EDGE) / 2, 0.06, STAIR["foot"] - 0.1 - EDGE, 2.2)
    # Light under the rail at the wall runs up with the steps.
    for k in range(4):
        z = STAIR["foot"] - 0.6 - 1.1 * k
        y = FLOOR + 0.62 + slope * (STAIR["foot"] - z)
        s.box("light", a + 0.012, y, z, 0.014, 0.035, 0.5)
        L.strips.append({"from": [a + 0.04, y, z - 0.25], "to": [a + 0.04, y, z + 0.25], "facing": [0.5, -0.75 ** 0.5, 0], "reach": 2.2, "power": 0.3})


def gates(L):
    """A row of gates between the plaza's side and the lifts. One wide lane, which the guard opens, and two narrow ones."""
    s = L.s
    z, deep = GATES, 1.35
    edges = [-3.07, -1.83, -0.72, 0.2]
    for i, x in enumerate(edges):
        s.box("metal.steel", x, FLOOR + 0.47, z, 0.2, 0.94, deep, 0.05, 3)
        s.box("panel.black", x, FLOOR + 0.965, z, 0.19, 0.05, deep - 0.02, 0.02, 2)
        s.box("panel.black", x, FLOOR + 0.55, z, 0.206, 0.12, 0.34, 0.004)
        # A reader for cards at both ends.
        for end in (-1, 1): s.box("panel.black", x, FLOOR + 1.0, z + end * (deep / 2 - 0.2), 0.11, 0.03, 0.15, 0.008)
        L.solid("gate %d" % i, x, z, 0.2, deep, 0.99)
    # Glass from the gates to the desk, and round the foot of the stair: whoever goes up has passed a gate. Posts here, panes in the game.
    L.fences = []
    for a, b in (((CORNER[0], z), (edges[0] - 0.1, z)), ((CORNER[0], z), CORNER), ((-HALF, CORNER[1]), CORNER), ((edges[-1] + 0.1, z), (3.0, z))):
        a, b = np.array(a), np.array(b)
        long = float(np.linalg.norm(b - a))
        n = max(1, round(long / 1.3))
        for k in range(n + 1):
            x, d = a + (b - a) * (0.02 / long if k == 0 else 1 - 0.02 / long if k == n else k / n)
            s.box("metal.steel", x, FLOOR + 0.55, d, 0.03, 1.1, 0.03, 0.004)
        x, d = (a + b) / 2
        w, t = (long, 0.045) if a[1] == b[1] else (0.045, long)
        s.box("metal.steel", x, FLOOR + 1.1, d, w, 0.03, t, 0.006)
        L.solid("fence %.1f %.1f" % (x, d), x, d, max(w, 0.06), max(t, 0.06), 1.12)
        L.fences.append([*map(float, a), *map(float, b)])
    L.lanes = [dict(x=(a + b) / 2, wide=round(b - a - 0.2, 3)) for a, b in zip(edges, edges[1:])]


def lifts(L):
    """Three lifts in the stone under the gallery."""
    s = L.s
    for i, x in enumerate((-7.3, -4.5, -1.7)):
        z, top = EDGE, FLOOR + 2.15
        s.box("metal.steel", x - 0.6, (FLOOR + top) / 2 + 0.03, z + 0.01, 0.1, top - FLOOR + 0.06, 0.06, 0.004)
        s.box("metal.steel", x + 0.6, (FLOOR + top) / 2 + 0.03, z + 0.01, 0.1, top - FLOOR + 0.06, 0.06, 0.004)
        s.box("metal.steel", x, top + 0.05, z + 0.01, 1.1, 0.1, 0.06, 0.004)
        for side in (-1, 1): s.box("appliance.steel", x + side * 0.276, (FLOOR + top) / 2, z + 0.006, 0.547, top - FLOOR, 0.02, 0.003)
        s.box("panel.black", x, top + 0.24, z + 0.006, 0.42, 0.13, 0.014, 0.004)
        for k in (-1, 1): s.fan("light", *arrow(x + k * 0.1, top + 0.24, z + 0.0145, k))
        if i < 2:
            s.box("metal.steel", x + 1.4, FLOOR + 1.12, z + 0.006, 0.1, 0.24, 0.014, 0.004)
            for y in (1.07, 1.17): s.box("joinery.white", x + 1.4, FLOOR + y, z + 0.015, 0.035, 0.035, 0.008, 0.012, 2)


def arrow(x, y, z, up):
    """A small lit triangle that says up or down: points, normal and picture places for Scene.fan."""
    a = np.array([[x, y, z], [x - 0.035, y - 0.025 * up, z], [x + 0.035, y - 0.025 * up, z], [x, y + 0.035 * up, z], [x - 0.035, y - 0.025 * up, z]])
    return a, (0, 0, 1), a[:, :2] - [x, y]


def desk(L):
    """The reception: stone in front, a ledge of wood for those who sign, a lower top behind it, two screens and two chairs."""
    s = L.s
    x0, x1, z = 3.3, 8.7, -6.1
    w, x = x1 - x0, (x0 + x1) / 2
    s.box("accent.behind", x, FLOOR + 0.05, z + 0.3, w - 0.1, 0.1, 0.06)
    s.box("accent.pale", x, FLOOR + 0.57, z + 0.34, w, 0.94, 0.08, 0.006)
    for k in range(1, 4): s.box("accent.behind", x0 + w * k / 4, FLOOR + 0.57, z + 0.3805, 0.006, 0.93, 0.002)
    for e in (-1, 1): s.box("accent.pale", x + e * (w / 2 - 0.04), FLOOR + 0.57, z - 0.06, 0.08, 0.94, 0.72, 0.006)
    s.box("accent.slat", x, FLOOR + 1.07, z + 0.26, w + 0.06, 0.05, 0.36, 0.012, 2)
    s.box("joinery.light", x, FLOOR + 0.74, z - 0.1, w - 0.16, 0.035, 0.66, 0.004)
    s.box("joinery.light", x, FLOOR + 0.9, z + 0.29, w - 0.16, 0.3, 0.02)
    for k in (-1, 0, 1): s.box("joinery.light", x + k * 1.75, FLOOR + 0.37, z - 0.1, 0.4, 0.71, 0.5, 0.004)
    L.line([x0 + 0.1, FLOOR + 1.035, z + 0.4], [x1 - 0.1, FLOOR + 1.035, z + 0.4], 0.35, 1.6, 0.02)
    for cx in (4.9, 7.1):
        s.box("panel.black", cx, FLOOR + 1.0, z + 0.02, 0.56, 0.33, 0.02, 0.006)
        s.box("metal.graphite", cx, FLOOR + 0.85, z + 0.045, 0.05, 0.2, 0.02)
        s.box("metal.graphite", cx, FLOOR + 0.762, z + 0.03, 0.24, 0.01, 0.17, 0.004)
        s.box("joinery.white", cx, FLOOR + 0.765, z - 0.24, 0.42, 0.016, 0.13, 0.005)
        s.box("metal.graphite", cx + 0.3, FLOOR + 0.765, z - 0.24, 0.06, 0.02, 0.1, 0.009, 2)
    fixture(L, "task_chair", 4.9, -7.05, 0)
    fixture(L, "task_chair", 7.1, -7.05, 0)
    L.solid("desk", x, z + 0.02, w, 0.82, 1.09)
    # From the desk to the wall: a low shelf with plants, so that nobody goes round it.
    s.box("accent.pale", (x1 + HALF) / 2 + 0.02, FLOOR + 0.45, z + 0.1, HALF - x1 - 0.04, 0.9, 0.5, 0.01)
    L.solid("desk shelf", (x1 + HALF) / 2, z + 0.1, HALF - x1, 0.5, 1.0)
    for k, (px, seed) in enumerate(((9.35, 3), (10.45, 9))):
        with s.owned("desk plant %d" % k): prop(L, "plant_pot", px, FLOOR + 0.9, z + 0.1, 0.0, "bushy", dict(diameter=0.26, pot_height=0.2, plant_height=0.34, seed=seed), dict(pot="accent.behind"))
    # Between the gates and the desk the line is closed by the desk itself.
    L.solid("desk end", 3.15, (z + GATES) / 2, 0.3, 0.5, 1.1)
    s.box("accent.pale", 3.15, FLOOR + 0.55, (z + GATES) / 2 - 0.03, 0.3, 1.1, 0.5, 0.008)


def furniture_of(s, id, style, params, slots, at, yaw, scale=None):
    from tools.interior.registry import finish, get

    item = get(id)
    p = item.fill(style, params)
    p.setdefault("label", id)
    with s.owned(id, finish(item, slots)), s.frame(*at, yaw=yaw * pi / 180, scale=scale):
        item.build(s, p)
    return item, p


def fixture(L, id, x, z, yaw, style=None, params=None, slots=None, y=FLOOR, high=0.9, name=None, solid=True):
    """Furniture of the kit. It stops feet with the ground that it covers."""
    item, p = furniture_of(L.s, id, style, params, slots, (x, y, z), yaw)
    w, d, *_ = item.size(p)
    if solid: L.solid(name or "%s %.1f %.1f" % (id, x, z), x, z, round(w - 0.06, 3), round(d - 0.06, 3), high, y, yaw * pi / 180)
    return item, p


def prop(L, id, x, y, z, yaw, style=None, params=None, slots=None):
    furniture_of(L.s, id, style, params, slots, (x, y, z), yaw)


def tree(L, x, z, high, seed, y=FLOOR):
    """A small tree in a round pot as offices have them."""
    furniture_of(L.s, "glazed_pot", "drum", dict(radius=0.27, height=0.5), dict(pot="accent.pot"), (x, y, z), 0)
    furniture_of(L.s, "branch_tree", None, dict(height=high, spread=0.52, branches=22, leaves=34, leaf=0.13, slim=0.34, seed=seed), None, (x, y + 0.42, z), 40 * seed)
    L.solid("tree %.1f %.1f" % (x, z), x, z, 0.5, 0.5, 1.9, y)


def lounge(L):
    s = L.s
    # Right of the entrance: a sofa with its back to the wall, two chairs, a round table on a rug.
    level(s, "textile.rug", 6.75, 10.35, -4.45, -1.35, FLOOR + 0.009)
    s.box("textile.rug", 8.55, FLOOR + 0.0035, -2.9, 3.6, 0.007, 3.1)
    fixture(L, "sofa", 10.3, -2.9, 270, "box_3seat", dict(seats=3, feet="block"), None, high=0.78)
    fixture(L, "chair", 7.35, -2.15, 78, "lounge", None, dict(cover="textile.seat", outside="textile.seat"), high=0.95)
    fixture(L, "chair", 7.35, -3.75, 100, "lounge", None, dict(cover="textile.seat", outside="textile.seat"), high=0.95)
    fixture(L, "coffee_table", 8.8, -2.9, 90, "drum", None, dict(body="accent.slat", top="accent.slat"), high=0.45)
    tree(L, 10.55, -0.85, 1.75, 2)
    tree(L, 10.55, -4.95, 1.9, 7)
    # Left of it: two benches along the glass and a tree at either end.
    for x in (-8.9, -6.9):
        s.box("textile.seat", x, FLOOR + 0.4, -1.25, 1.7, 0.1, 0.55, 0.03, 3)
        s.box("accent.slat", x, FLOOR + 0.33, -1.25, 1.66, 0.045, 0.5, 0.006)
        for e in (-1, 1): s.box("accent.fin", x + e * 0.66, FLOOR + 0.155, -1.25, 0.04, 0.31, 0.46, 0.004)
        L.solid("bench %.1f" % x, x, -1.25, 1.7, 0.55, 0.46)
    tree(L, -10.4, -1.2, 1.8, 4)
    tree(L, 2.95, -9.2, 1.7, 11)


def hall_chair(L, x, y, z):
    """A chair to stack, as event halls have them by the hundred: a padded seat and back on a frame of thin steel. Whoever sits looks along -z."""
    s = L.s
    with s.owned("hall chair"), s.frame(x, y, z, pi):
        s.box("textile.seat", 0, 0.445, 0.02, 0.44, 0.05, 0.44, 0.02, 2)
        with s.frame(0, 0.68, -0.215, pitch=-0.16): s.box("textile.seat", 0, 0, 0, 0.42, 0.3, 0.035, 0.016, 2)
        for e in (-1, 1):
            s.tube("metal.chrome", np.array([[e * 0.215, 0.0, 0.24], [e * 0.215, 0.41, 0.2], [e * 0.215, 0.415, -0.17], [e * 0.215, 0.83, -0.25]]), 0.011, 6)
            s.rod("metal.chrome", [e * 0.215, 0.41, -0.1], [e * 0.215, 0.0, -0.25], 0.011, k=6)
            for d in (0.24, -0.25): s.disc("metal.black", e * 0.215, 0.0, d, 0.016, 0.012, 8)
    L.solid("chair %.2f %.2f" % (x, z), x, z, 0.42, 0.44, 0.84, y)


def gallery(L):
    """The mezzanine event hall: carpet, a screen on the back wall, rows of chairs, a small table for the projector."""
    s = L.s
    level(s, "accent.hall", -HALF, HALF, DEEP, EDGE, UP)
    s.box("accent.ceiling", 0, UP - 0.17, (EDGE + DEEP) / 2 + 0.005, 2 * HALF, 0.32, EDGE - DEEP + 0.01)
    L.floor(-HALF, HALF, DEEP, EDGE, UP, HIGH - UP)
    # Its edge: a band of metal, a rail on glass.
    a, b = STAIR["right"], HALF
    s.box("accent.fin", (a + b) / 2, UP - 0.16, EDGE + 0.02, b - a, 0.36, 0.04, 0.004)
    s.box("accent.slat", (a + b) / 2, UP + 1.06, EDGE - 0.06, b - a, 0.045, 0.07, 0.012, 2)
    n = 12
    for k in range(n + 1): s.box("metal.steel", a + 0.02 + (b - a - 0.04) * k / n, UP + 0.52, EDGE - 0.06, 0.03, 1.04, 0.03, 0.004)
    L.solid("gallery rail", (a + b) / 2, EDGE - 0.06, b - a, 0.07, 1.08, UP)
    # The screen's frame, and a low stage before it.
    s.box("panel.black", 0.6, 4.86, DEEP + 0.03, 5.1, 2.72, 0.06, 0.006)
    s.box("accent.slat", 0.6, UP + 0.09, DEEP + 0.85, 7.4, 0.18, 1.7, 0.01)
    L.solid("stage", 0.6, DEEP + 0.85, 7.4, 1.7, 0.2, UP)
    for e in (-1, 1):
        x = 0.6 + e * 3.15
        s.box("metal.black", x, UP + 1.15, DEEP + 0.35, 0.34, 1.95, 0.3, 0.02, 2)
    for r in range(3):
        for c in range(6):
            x, z = -1.45 + 0.68 * c + (0.35 if c > 2 else -0.35), -14.05 + 0.98 * r
            hall_chair(L, x, UP, z)
            L.seats.append([round(x, 3), UP, round(z, 3), r])
    # Where Nam's stick goes in: a table with the projector and a laptop.
    fixture(L, "leg_table", -3.9, -12.0, 0, None, dict(width=1.3, depth=0.62, height=0.78), dict(top="accent.slat", legs="metal.black"), y=UP, high=0.95, name="projector table")
    s.box("joinery.white", -3.62, UP + 0.84, -12.02, 0.38, 0.11, 0.28, 0.02, 3)
    s.disc("panel.black", -3.72, UP + 0.9, -12.02, 0.02, 0.004)
    with s.frame(-3.68, UP + 0.845, -12.17, pitch=-pi / 2): s.disc("panel.black", 0, 0, 0, 0.035, 0.02)
    s.box("metal.steel", -4.25, UP + 0.79, -11.98, 0.33, 0.014, 0.23, 0.005)
    with s.frame(-4.25, UP + 0.797, -12.095, pitch=-0.3): s.box("metal.steel", 0, 0.105, 0, 0.33, 0.21, 0.008, 0.004)
    # Something to drink for the guests, at the side.
    fixture(L, "low_cabinet", 9.4, -16.55, 0, None, None, None, y=UP, high=0.8, name="side board")
    tree(L, 10.5, -10.7, 1.5, 13, UP)
    tree(L, -7.0, -16.3, 1.8, 15, UP)


def lamps(L):
    """Lines of light in the high ceiling, spots in the low one and over the desk, a washed edge, a dim hall above."""
    s = L.s
    # Slim profiles on wires. They shine down and, much weaker, up: recessed in the ceiling they left the ceiling itself black.
    y = HIGH - 0.5
    for x in (-8.0, -4.0, 0.0, 4.0, 8.0):
        s.box("joinery.white", x, y + 0.03, -6.6, 0.09, 0.06, 6.04, 0.004)
        for z in (-9.2, -6.6, -4.0): s.rod("metal.steel", [x, y + 0.06, z], [x, HIGH, z], 0.002, k=6)
        L.line([x, y - 0.008, -9.6], [x, y - 0.008, -3.6], 17.0, 15.0, 0.07)
        L.line([x, y + 0.075, -9.6], [x, y + 0.075, -3.6], 2.8, 6.0, up=1, shown=False)
    for x in np.linspace(-9.8, 9.8, 8): L.spot(float(x), LOW, -1.45)
    L.line([-HALF + 0.3, LOW + 0.1, STEP - 0.03], [HALF - 0.3, LOW + 0.1, STEP - 0.03], 9.0, 9.0, 0.03, 1)
    # Upstairs the lamps are turned down for the screen. A flat ceiling of felt hangs over the chairs, with lines of light in it and a hidden line along its edge that lights the ceiling
    # above it; the wood beside the screen is washed from a slot, and a few spots graze the side walls.
    x0, x1, z0, z1 = RAFT
    y = HIGH - 0.36
    s.box("accent.raft", (x0 + x1) / 2, y, (z0 + z1) / 2, x1 - x0, 0.06, z1 - z0, 0.006)
    # A lip, so that the hidden line lights the ceiling and throws no edge on the walls.
    for z in (z0 + 0.015, z1 - 0.015): s.box("accent.raft", (x0 + x1) / 2, y + 0.09, z, x1 - x0, 0.14, 0.03)
    for x in (x0 + 0.015, x1 - 0.015): s.box("accent.raft", x, y + 0.09, (z0 + z1) / 2, 0.03, 0.14, z1 - z0)
    for x in (x0 + 0.5, (x0 + x1) / 2, x1 - 0.5):
        for z in (z0 + 0.5, z1 - 0.5): s.rod("metal.steel", [x, y + 0.03, z], [x, HIGH, z], 0.003, k=6)
    for z in (z0 + 0.1, z1 - 0.1): L.line([x0 + 0.1, y + 0.05, z], [x1 - 0.1, y + 0.05, z], 4.6, 5.0, 0.03, 1)
    for x in (x0 + 0.1, x1 - 0.1): L.line([x, y + 0.05, z0 + 0.1], [x, y + 0.05, z1 - 0.1], 1.3, 5.0, 0.03, 1)
    for x in (-5.4, -1.6, 2.8, 6.6): L.line([x, y - 0.036, z0 + 0.35], [x, y - 0.036, z1 - 0.35], 4.6, 9.0, 0.06)
    for a, b in ((-HALF + 0.1, FELT[0] - 0.1), (FELT[1] + 0.1, HALF - 0.1)):
        s.box("accent.ceiling", (a + b) / 2, HIGH - 0.1, DEEP + 0.5, b - a + 0.2, 0.2, 0.03)
        s.box("light", (a + b) / 2, HIGH - 0.03, DEEP + 0.44, b - a, 0.02, 0.03)
        L.strips.append({"from": [a, HIGH - 0.05, DEEP + 0.42], "to": [b, HIGH - 0.05, DEEP + 0.42], "facing": [0, -0.8, -0.6], "reach": 5.0, "power": 2.6})
    for z in (-11.6, -13.3, -15.0): L.spot(HALF - 0.75, HIGH, z), L.spot(-HALF + 0.95, HIGH, z)
    # Two slim bars hang over the desk.
    for x in (4.75, 7.25):
        s.box("metal.black", x, 2.62, -6.0, 1.9, 0.05, 0.05, 0.004)
        for e in (-0.8, 0.8): s.rod("metal.black", [x + e, 2.64, -6.0], [x + e, HIGH, -6.0], 0.003, k=6)
        L.line([x - 0.92, 2.586, -6.0], [x + 0.92, 2.586, -6.0], 1.5, 5.0, 0.035)
    # A washed wall of wood behind it.
    L.line([2.7, UP - 0.34, EDGE + 0.16], [HALF - 0.1, UP - 0.34, EDGE + 0.16], 2.2, 4.0, 0.03)
    for k, x in enumerate((-9.5, 9.5)): s.box("joinery.white", x, HIGH - 0.02, -6.6, 0.6, 0.03, 0.6, 0.004)
    for x in (-6, -2, 2, 6):
        for z in (-4.6, -8.4): s.disc("joinery.white", x, HIGH - 0.03, z, 0.05, 0.03)


def outside(L):
    """What the sky's light meets before it comes in: the paving, the canopy and the wings of the building. None of it is drawn in the game."""
    s = L.s
    with s.frame(name="Outside"):
        s.box("accent.paving", 0, 0.02, 15.0, 60, 0.2, 29.9)
        s.box("accent.fin", 0, 5.55, 1.3, 22.6, 0.4, 2.5)
        s.box("accent.behind", 0, 20, -0.1 + 0.05, 60, 29.9, 0.1)
        s.box("accent.behind", -13, 4, 1.6, 3.4, 8, 3.2)
        s.box("accent.behind", 14, 4, 4.4, 5.4, 8, 8.8)
    # No light creeps in where the boards of the room meet.
    with s.frame(name="Outside"):
        s.box("accent.behind", 0, HIGH + 0.3, DEEP / 2, 2 * HALF + 2, 0.3, -DEEP + 0.4)
        s.box("accent.behind", 0, -0.2, DEEP / 2, 2 * HALF + 2, 0.3, -DEEP + 0.1)
        for e in (-1, 1): s.box("accent.behind", e * (HALF + 0.5), 3, DEEP / 2, 0.4, 7, -DEEP)
        s.box("accent.behind", 0, 3, DEEP - 0.5, 2 * HALF + 2, 7, 0.4)


def draw():
    from tools import interior  # noqa: F401  registers what the kit can build
    from tools.interior import finishes
    from tools.interior.scene import Scene

    s = Scene()
    colours, classes, maps = finishes.resolve(finishes.merge(FINISHES, MAPS))
    s.paint(colours, classes)
    s.spec.update(ceiling_height=HIGH, probes=[], daylight=[], curtains=[], rails=[], interactions=[], surfaces=[])
    L = Lobby(s)
    with s.frame(name="Hall"): shell(L), front(L), stair(L), gates(L), lifts(L), lamps(L)
    with s.frame(name="Goods"): desk(L), lounge(L)
    with s.frame(name="Gallery"): gallery(L)
    outside(L)
    # The kit marks parts that move. Here nothing of it does.
    for group in [g for g in s.parts if g.startswith("Part")]:
        for m, pieces in s.parts.pop(group).items(): s.parts["Goods"][m] += pieces
    worn = {s.materials[m][3] for g, mats in s.parts.items() if g != "Outside" for m in mats} - {""}
    return L, {name: maps[name] for name in sorted(worn)}


def bake(L, folder, draft, work, rays=0):
    from tools.roomlight import atlas, lightmap
    from tools.roomlight import bake as baker

    # A draft asks 16 ways from every texel. --rays asks more, for less grain in the same sizes.
    if rays: baker.SKETCH = rays

    s = L.s
    patches, lit, structure = s.patches()
    lit = [a and q.group != "Outside" for a, q in zip(lit, patches)]
    options = {} if draft else dict(tiers=dict(web=dict(atlas.TIERS["web"]), native=dict(atlas.TIERS["native"])))
    made, _ = lightmap(patches, lit, structure, s.tones(folder), L.spots, L.strips, draft, spot=dict(range=7.5, angle=38.0, taper=1.4), knee=atlas.KNEE, **options)
    print(json.dumps(made.facts) if hasattr(made, "facts") else "")
    made.save(work / "light", "web")
    return made


def pack(L, maps, pictures, made, work):
    """Everything the game draws, in one file: a head of JSON, then arrays as they go to the card."""
    s = L.s
    body, head = bytearray(), dict(groups={}, finishes={}, pictures={}, light=[])

    def put(data):
        while len(body) % 4: body.append(0)
        at = len(body)
        body.extend(data)
        return [at, len(data)]

    for group, mats in s.parts.items():
        if group == "Outside": continue
        rows = []
        for m, pieces in mats.items():
            p, n, u, i = zip(*pieces)
            offsets = np.cumsum([0] + list(map(len, p)))
            shaded = made is not None and s.shaded(m)
            row = dict(finish=m, baked=bool(shaded), points=put(np.concatenate(p).astype("<f4").tobytes()), normals=put(np.concatenate(n).astype("<f4").tobytes()),
                       uv=put(np.concatenate(u).astype("<f4").tobytes()), index=put(np.concatenate([a.ravel()[::-1] + b for a, b in zip(i, offsets)]).astype("<i4").tobytes()))
            if shaded: row["uv2"] = put(np.concatenate([made.uv("web", q) for q in pieces]).astype("<f4").tobytes())
            rows.append(row)
        head["groups"][group] = rows
    for m in {m for g, mats in s.parts.items() if g != "Outside" for m in mats}:
        c, rough, metal, t, scale, opacity, glow = s.materials[m]
        head["finishes"][m] = dict(tone=c, rough=rough, metal=metal, picture=t, opacity=opacity, glow=glow)
    from PIL import Image
    for name in maps:
        row = {}
        for part in ("", "N"):
            file = pictures / f"{name}{part}.jpg"
            if not file.exists(): continue
            with Image.open(file) as im:
                side = 1024 if name in ("floor", "clad") else 512
                small = im.convert("RGB").resize((side, side), Image.LANCZOS)
                small.save(work / "small.jpg", quality=90, subsampling=0)
            row[part or "colour"] = put((work / "small.jpg").read_bytes())
        head["pictures"][name] = row
    if made is not None:
        told = made.public()
        head["pages"] = told["pages"]
        for k, scale in enumerate(told["tiers"]["web"]["scales"]):
            page = {"scale": [float(v) for v in scale]}
            for what, mode in (("light", "RGBA"), ("tint", "RGB")):
                with Image.open(work / "light" / f"{what}{k}.png") as im:
                    im = im.convert(mode)
                    page[what] = [*put(im.tobytes()), *im.size]
            head["light"].append(page)
    text = json.dumps(head, separators=(",", ":")).encode()
    while len(text) % 4: text += b" "
    whole = struct.pack("<4sI", b"LOBY", len(text)) + text + bytes(body)
    out = ROOT / "game/assets/lobby/lobby.bin"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(struct.pack("<I", len(whole)) + gzip.compress(whole, 9, mtime=0))
    return out


def tell(L):
    """What the game has to know beside the picture."""
    rows = ["\t" + json.dumps(k) + ": " + json.dumps(v) for k, v in L.blocks.items()]
    data = dict(
        about="Made by tools/lobby.py, which says where the numbers come from. Do not edit: change the tool and run it again. The frame: x to the right as one looks at the building, z out of it, metres.",
        here=HERE, half=HALF, deep=DEEP, floor=FLOOR, low=LOW, step=STEP, high=HIGH, up=UP, edge=EDGE, door=DOOR, gates=GATES, lanes=L.lanes, fences=L.fences, seats=L.seats, floors=L.floors,
    )
    text = json.dumps(data, ensure_ascii=False)[:-1] + ',\n"blocks": {\n' + ",\n".join(rows) + "\n}}\n"
    (ROOT / "game/data/novino/lobby.json").write_text(text)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("work", type=Path)
    parser.add_argument("--light", choices=["draft", "web"])
    parser.add_argument("--rays", type=int, default=0, help="rays from every texel of a draft, 16 if not said")
    parser.add_argument("--walls", action="store_true", help="write only what feet and camera know, lobby.json")
    parser.add_argument("--engine", type=Path, default=ENGINE)
    args = parser.parse_args()
    sys.path.insert(0, str(args.engine))
    # Both repositories have a folder called tools. The engine's is the one meant here.
    sys.modules.pop("tools", None)
    args.work.mkdir(parents=True, exist_ok=True)
    from tools.interior import surface

    L, maps = draw()
    if args.walls: return tell(L)
    pictures = args.work / "maps"
    surface.render(maps, pictures, None)
    made = bake(L, pictures, args.light == "draft", args.work, args.rays) if args.light else None
    out = pack(L, maps, pictures, made, args.work)
    tell(L)
    count = {g: sum(len(q[3]) // 3 for pieces in mats.values() for q in pieces) for g, mats in L.s.parts.items()}
    print(f"{out}: {out.stat().st_size / 1e6:.1f} MB, triangles {count}, {len(L.blocks)} blocks, {len(L.floors)} floors")


if __name__ == "__main__":
    main()
