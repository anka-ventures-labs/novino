"""Writes game/data/shopfronts.bin from what tests/find_shopfronts.gd has printed: whole numbers of 32 bits, as game/place/shopfronts.gd reads them.
   python3 tools/shopfronts.py FILE"""
import base64
import sys
from pathlib import Path

text = "".join(line[5:].strip() for line in Path(sys.argv[1]).read_text().splitlines() if line.startswith("ROOM "))
data = base64.b64decode(text)
if len(data) < 28 or len(data) % 24 != 4: raise SystemExit("That is not a whole list of places")
to = Path(__file__).resolve().parent.parent / "game/data/shopfronts.bin"
to.write_bytes(data)
print(f"{(len(data) - 4) // 24} shops with room, {len(data)} bytes")
