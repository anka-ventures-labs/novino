"""Where lawn lies between paving, one map for the ground and for the blades: python3 tools/lawns.py PLAY/game

The town knows its lawns twice. data/ground/lawn.bin says to half a metre where grass grows, and blades stand by it. The ground itself was divided by a rule (so many
metres from a kerb and from a wall are paved) and by data/finish/land.bin, whose squares are two metres wide and whose edges wander. The two disagreed: white
paving with tufts on it inside a hedge, flecks of green on a pavement. This writes game/data/lawns.bin out of the first, and place/turf.gd lays the ground by it.
One dot is a metre. Red: 128 at the edge of a lawn, more inside, falling by about 0.4 a metre. Alpha: full where blades must go, because what stood there was narrower than two metres.
"""
import json
import pathlib
import sys

from PIL import Image, ImageChops, ImageFilter

Image.MAX_IMAGE_PIXELS = None
HERE = pathlib.Path(__file__).resolve().parent.parent
FINE = 2                     # dots a metre while it is worked out
EDGE = 20                    # centimetres into a lawn, where lawn.bin begins to say grass
PLAIN = (5, 6)               # what lies.bin calls ground and grass, which the map divides. All else has a finish of its own on top


def main(play):
    finish = json.loads((play / "data/finish/finish.json").read_text())
    into, _, weeds = Image.open(play / "data/ground/lawn.bin").convert("RGB").split()
    size = into.size
    fine = (size[0] * FINE, size[1] * FINE)
    a, b, c, d = finish["maps"]["town"]
    x, z, wide, deep = finish["maps"]["town_near"]

    def coarse(name):
        image = Image.open(play / "data/finish" / name).convert("RGB").getchannel(0)
        per = image.size[0] / c
        return image.transform(fine, Image.EXTENT, ((x - a) * per, (z - b) * per, (x - a + wide) * per, (z - b + deep) * per), Image.NEAREST)

    which = lambda image, those: image.point([255 * (v in those) for v in range(256)])
    rows = list(finish["how"]["ground"]["rows"])
    said = which(coarse("land.bin"), (rows.index("grass"), rows.index("yard"), 255))
    plain = ImageChops.darker(which(coarse("lies.bin"), PLAIN), said)
    grass = into.resize(fine, Image.BILINEAR).point([255 * (v >= EDGE) for v in range(256)])
    grass = ImageChops.darker(grass, ImageChops.invert(which(weeds.resize(fine, Image.NEAREST), range(128, 256))))
    # A lawn goes on under the kerb and the wall beside it, or its edge would show a hand before them. So does paving.
    lawn, paved = ImageChops.darker(grass, plain), ImageChops.darker(ImageChops.invert(grass), plain)
    for _ in range(4 * FINE):
        free = ImageChops.invert(ImageChops.lighter(lawn, paved))
        lawn = ImageChops.lighter(lawn, ImageChops.darker(lawn.filter(ImageFilter.MaxFilter(3)), free))
        free = ImageChops.invert(ImageChops.lighter(lawn, paved))
        paved = ImageChops.lighter(paved, ImageChops.darker(paved.filter(ImageFilter.MaxFilter(3)), free))
    # Whatever is narrower than two metres is no lawn, a gap narrower than one is none, and no lawn has sharp corners.
    lawn = lawn.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(FINE))
    lawn = lawn.resize(size, Image.BOX).point([min(round(v / 8) * 8, 255) for v in range(256)])
    gone = ImageChops.darker(which(lawn, range(0, 128)), grass.resize(size, Image.BOX).point([255 * (v > 0) for v in range(256)]))
    none = Image.new("L", size)
    out = HERE / "game/data/lawns.bin"
    Image.merge("RGBA", (lawn, none, none, gone)).save(out, "WEBP", lossless=True, exact=True, quality=100, method=4)
    print(out, size, out.stat().st_size)


main(pathlib.Path(sys.argv[1]))
