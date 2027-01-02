"""The mark of VeryFast, drawn for Novino from nothing: a tick of approval, and three lines of wind behind it because it is so very fast.

    python3 tools/altered/emblem.py        writes the pictures in emblem/ anew: the mark in silver, black and white, and the name beside it

`TICK` and `WIND` are its corners, y up, one high and centred. The vehicles take them from here as solid badges (solids.py), the signs take the SVG files.
It is not symmetrical: whoever sees a tick that leans to the left looks at it from behind.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent / "emblem"
LEAN = 0.76                      # how far the long arm goes to the side for each step up
TOP = 0.46                       # where its left edge ends at the top
TICK = [(-0.28, -0.5), (-0.06, -0.5), (0.70, 0.5), (0.46, 0.5), (-0.1614, -0.3177), (-0.40, 0.04), (-0.64, 0.04)]


def _line(low, high, length, gap=0.075):
    edge = lambda y: TOP + LEAN * (y - 0.5) - gap
    return [(edge(low) - length, low), (edge(low), low), (edge(high), high), (edge(high) - length, high)]


WIND = [_line(0.385, 0.5, 0.66), _line(0.205, 0.32, 0.47), _line(0.025, 0.14, 0.27)]
SHAPES = [TICK] + WIND
LEFT = min(x for s in SHAPES for x, _ in s)
RIGHT = max(x for s in SHAPES for x, _ in s)
MIDDLE = (LEFT + RIGHT) / 2
SHAPES = [[(round(x - MIDDLE, 5), y) for x, y in s] for s in SHAPES]
WIDE = RIGHT - LEFT              # for a height of 1


def letters(): return json.loads((HERE / "letters.json").read_text())["letters"]


def path(rings, scale=100.0, dx=0.0, dy=0.0):
    return "".join("M" + "L".join(f"{x * scale + dx:.2f} {dy - y * scale:.2f}" for x, y in ring) + "Z" for ring in rings)


def word(text, scale, x, y, spacing=0.0):
    """The name as outlines, so that nobody needs the font. Returns the path and where it ends."""
    table, out = letters(), ""
    for c in text:
        out += path(table[c]["outlines"], scale, x, y)
        x += (table[c]["advance"] + spacing) * scale
    return out, x


SILVER = ('<linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f4f6f8"/><stop offset=".48" stop-color="#b9bec4"/>'
          '<stop offset=".52" stop-color="#8f959c"/><stop offset="1" stop-color="#dfe3e7"/></linearGradient>')


def svg(wide, high, body, defs=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {wide:.0f} {high:.0f}"><title>VeryFast</title>'
            + (f"<defs>{defs}</defs>" if defs else "") + body + "</svg>\n")


def write():
    w, h = WIDE * 100 + 20, 120
    mark = path(SHAPES, 100, w / 2, h / 2)
    for name, fill in (("silver", "url(#s)"), ("black", "#111214"), ("white", "#ffffff")):
        (HERE / f"veryfast_{name}.svg").write_text(svg(w, h, f'<path fill="{fill}" d="{mark}"/>', SILVER if name == "silver" else ""))
    says, end = word("VERYFAST", 62, w + 14, h / 2 + 22, 0.05)
    (HERE / "veryfast_name.svg").write_text(svg(end + 6, h, f'<path fill="#111214" d="{mark}{says}"/>'))


if __name__ == "__main__": write()
