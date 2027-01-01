"""Grass and clover from straight above, for the ground of a lawn at one's feet: python3 tools/sward.py [OUT.png to look at]

The scan of a lawn that the town is laid with is soft at one's feet. This draws 1.28 m of it blade by blade, by our own dice and out of nobody's photograph, and
writes game/data/sward.bin: one grey WebP, blades on the left and clover on the right, each 1024 dots square and without a seam. Grey is how much light comes back: dark is the ground
between blades, light are tips. Where the right half is black no clover leaf lies. place/turf.gd puts both on the ground.
"""
import math
import pathlib
import random
import sys

from PIL import Image, ImageDraw

HERE = pathlib.Path(__file__).resolve().parent.parent
SIDE, FINE = 1024, 2
METRES = 1.28
DOT = SIDE * FINE / METRES / 1000        # dots a millimetre


def wrapped(draw, shape, tone):
    """A shape that leaves the tile on one side comes in on the other."""
    n = SIDE * FINE
    xs, ys = [p[0] for p in shape], [p[1] for p in shape]
    for dx in (0, n, -n):
        for dy in (0, n, -n):
            if max(xs) + dx < 0 or min(xs) + dx > n or max(ys) + dy < 0 or min(ys) + dy > n:
                continue
            draw.polygon([(x + dx, y + dy) for x, y in shape], fill=max(0, min(255, int(tone))))


def grass(dice, many=34000):
    image = Image.new("L", (SIDE * FINE,) * 2, 14)
    draw = ImageDraw.Draw(image)
    for k in range(many):
        high = k / many                  # those drawn last stand highest
        x, y = dice.random() * SIDE * FINE, dice.random() * SIDE * FINE
        # Most lie the way the mower went.
        turn = dice.gauss(0.6, 1.1) if dice.random() < 0.6 else dice.random() * math.tau
        long, wide, bow = dice.uniform(24, 62) * DOT, dice.uniform(1.9, 3.7) * DOT, dice.gauss(0, 0.55)
        tone = (34 + 150 * high ** 1.15) * dice.uniform(0.68, 1.28)
        steps, line = 4, []
        for i in range(steps + 1):
            line.append((x, y, turn))
            x += math.cos(turn) * long / steps
            y += math.sin(turn) * long / steps
            turn += bow / steps
        for i in range(steps):
            (ax, ay, at), (bx, by, bt) = line[i], line[i + 1]
            a, b = wide * 0.5 * min(1, 1.25 - i / steps), wide * 0.5 * min(1, 1.25 - (i + 1) / steps) * (0 if i == steps - 1 else 1)
            light = tone * (0.62 + 0.5 * (i + 0.5) / steps)
            # A blade is folded along its middle: one half of it looks at the sky, the other away.
            for side, much in ((1, 1.12), (-1, 0.82)):
                wrapped(draw, [(ax, ay), (ax - math.sin(at) * a * side, ay + math.cos(at) * a * side), (bx - math.sin(bt) * b * side, by + math.cos(bt) * b * side), (bx, by)], light * much)
    return image.resize((SIDE, SIDE), Image.LANCZOS)


def clover(dice, many=5200):
    image = Image.new("L", (SIDE * FINE,) * 2, 0)
    draw = ImageDraw.Draw(image)
    for k in range(many):
        high = k / many
        x, y, turn = dice.random() * SIDE * FINE, dice.random() * SIDE * FINE, dice.random() * math.tau
        size, tone = dice.uniform(5.5, 10.5) * DOT, (88 + 110 * high) * dice.uniform(0.82, 1.15)
        for leaf in range(3):
            a = turn + leaf * math.tau / 3 + dice.gauss(0, 0.08)

            def at(along, aside):
                return x + (math.cos(a) * along - math.sin(a) * aside) * size, y + (math.sin(a) * along + math.cos(a) * aside) * size
            # A heart with its point at the stalk, and the pale arrow that it wears.
            heart = [(0.04, 0), (0.45, 0.46), (0.85, 0.58), (1.12, 0.42), (1.18, 0.16), (1.06, 0), (1.18, -0.16), (1.12, -0.42), (0.85, -0.58), (0.45, -0.46)]
            own = tone * dice.uniform(0.9, 1.1)
            wrapped(draw, [at(u * 1.07, v * 1.1) for u, v in heart], own * 0.42)
            wrapped(draw, [at(u, v) for u, v in heart[:6]], own * 1.07)
            wrapped(draw, [at(u, v) for u, v in [heart[0]] + heart[5:]], own * 0.9)
            wrapped(draw, [at(0.42, 0.3), at(0.72, 0), at(0.42, -0.3), at(0.5, -0.32), at(0.84, 0), at(0.5, 0.32)], own * 1.3)
    return image.resize((SIDE, SIDE), Image.LANCZOS)


def main(look=None):
    dice = random.Random(7)
    both = Image.new("L", (SIDE * 2, SIDE))
    both.paste(grass(dice), (0, 0))
    both.paste(clover(dice), (SIDE, 0))
    out = HERE / "game/data/sward.bin"
    both.convert("RGB").save(out, "WEBP", quality=82, method=6)
    print(out, out.stat().st_size, "bytes")
    if look:
        both.save(look)


main(*sys.argv[1:])
