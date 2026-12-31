"""Where lawn lies between paving, without slivers: python3 tools/lawns.py PLAY/game

The engine's paving draws plots by a rule: so many metres from a kerb and from a wall are paved, the rest is lawn. Where kerbs run close to each other, or a paved
place cuts in, that left strips of lawn a hand wide and corners like stairs. This reads the same maps (data/finish/near.bin, land.bin) and writes
game/data/lawns.bin, which place/turf.gd lays in place of the rule. One dot is a metre. Red: 128 at the edge of a lawn, more inside. Green: full near a road where
land.bin itself says grass and only a sliver of it is left beside the road: that is paved too. Alpha: full where blades of grass must go because of either.
"""
import json
import pathlib
import sys

from PIL import Image, ImageChops, ImageFilter

Image.MAX_IMAGE_PIXELS = None
HERE = pathlib.Path(__file__).resolve().parent.parent
FINE = 2            # dots a metre while it is worked out
PLOT = 255          # what land.bin says of ground that the rule divides
ROAD, KERB = 1, 4   # what lies.bin calls them


def main(play):
    finish = json.loads((play / "data/finish/finish.json").read_text())
    kerb, wall = finish["how"]["ground"]["split"]["metres"]
    _, off_road, off_wall = Image.open(play / "data/finish/near.bin").convert("RGB").split()
    size = off_road.size
    fine = (size[0] * FINE, size[1] * FINE)
    grown = lambda image, table: image.resize(fine, Image.BILINEAR).point(table)
    lawn = ImageChops.darker(grown(off_road, [255 * (v / 255 * 6.4 > kerb) for v in range(256)]), grown(off_wall, [255 * (v / 255 * 8.0 > wall) for v in range(256)]))
    # Other ground lies there in squares of two metres. The paving goes a metre round it.
    a, b, c, d = finish["maps"]["town"]
    x, z, wide, deep = finish["maps"]["town_near"]
    land = Image.open(play / "data/finish/land.bin").convert("RGB").getchannel(0)
    per = land.size[0] / c
    land = land.transform(fine, Image.EXTENT, ((x - a) * per, (z - b) * per, (x - a + wide) * per, (z - b + deep) * per), Image.NEAREST)
    plot = land.point([255 * (v == PLOT) for v in range(256)])
    lawn = ImageChops.darker(lawn, plot.filter(ImageFilter.MinFilter(5)))
    grass = land.point([255 * (v == list(finish["how"]["ground"]["rows"]).index("grass")) for v in range(256)])
    lies = Image.open(play / "data/finish/lies.bin").convert("RGB").getchannel(0)
    per = lies.size[0] / c
    open_ = lies.transform(fine, Image.EXTENT, ((x - a) * per, (z - b) * per, (x - a + wide) * per, (z - b + deep) * per), Image.NEAREST).point([255 * (v not in (ROAD, KERB)) for v in range(256)])
    # A lawn that the map itself knows, a metre deep or more, stays with its blades, however near the road it lies.
    known = Image.open(play / "data/ground/lawn.bin").convert("RGB").getchannel(0).point([255 * (v >= 100) for v in range(256)]).resize(fine, Image.NEAREST).filter(ImageFilter.MaxFilter(7))
    green = ImageChops.darker(ImageChops.lighter(lawn, grass), open_).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(7))
    green = ImageChops.lighter(green, known)
    beside = off_road.resize(fine, Image.NEAREST).point([255 * (v < 250) for v in range(256)])
    sliver = ImageChops.darker(beside, ImageChops.invert(green))
    # Whatever is narrower than two metres is no lawn, and no lawn has sharp corners.
    lawn = lawn.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(FINE))
    lawn = lawn.resize(size, Image.BOX).point([min(round(v / 8) * 8, 255) for v in range(256)])
    paved = ImageChops.darker(lawn.point([255 * (v < 128) for v in range(256)]), plot.resize(size, Image.BOX).point([255 * (v > 127) for v in range(256)]))
    paved = ImageChops.lighter(paved, ImageChops.darker(sliver, grass).resize(size, Image.BOX).point([255 * (v > 127) for v in range(256)]))
    paved = ImageChops.darker(paved, ImageChops.invert(known.resize(size, Image.BOX)).point([255 * (v > 127) for v in range(256)]))
    out = HERE / "game/data/lawns.bin"
    none = Image.new("L", size)
    Image.merge("RGBA", (lawn, sliver.resize(size, Image.BOX).point([255 * (v > 127) for v in range(256)]), none, paved)).save(out, "WEBP", lossless=True, exact=True, quality=100, method=4)
    print(out, size, out.stat().st_size)


main(pathlib.Path(sys.argv[1]))
