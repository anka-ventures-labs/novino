#!/usr/bin/env python3
"""Reads the outlines of a few letters out of a TrueType font, once, so that nobody needs the font: python3 -I tools/emblem_letters.py Marcellus-Regular.ttf VERYBIGHOMES

Writes sources/emblems/marcellus.json: one em is 1, y is up, each letter with its advance and its outlines. The font is Marcellus (SIL Open Font License 1.1, sources/emblems/Marcellus-OFL.txt).
The reading itself is tools/altered/draw_letters.py.
"""
import hashlib
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "altered"))
import draw_letters  # noqa: E402

# That tool leaves out corners for small badges. A serif needs them: tools/emblems.py thins them by itself.
draw_letters.thin = lambda line, by=0.0: line

font = draw_letters.Font(sys.argv[1])
print(hashlib.sha256(Path(sys.argv[1]).read_bytes()).hexdigest())
out = {"about": "Outlines of Marcellus by Brian J. Bonislawsky, SIL Open Font License 1.1, see Marcellus-OFL.txt. Written by tools/emblem_letters.py", "letters": {}}
for c in sorted(set(sys.argv[2])):
    g = font.map[ord(c)]
    out["letters"][c] = {"advance": round(font.advance(g), 5), "outlines": [[[round(x, 5), round(y, 5)] for x, y in o] for o in font.outlines(g, 6)]}
(HERE.parent / "sources/emblems/marcellus.json").write_text(json.dumps(out, separators=(",", ":")) + "\n")
