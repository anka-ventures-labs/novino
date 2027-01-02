#!/usr/bin/env python3
"""Put the pictures of tests/look_scenes.gd --strip on sheets that can be watched.

  python3 tests/strips.py FOLDER [--cols 5] [--rows 6] [--wide 320] [--every 1] [--shot NAME] [--from 3.2] [--to 6.0] [--to-folder SHEETS] [--film]

Each picture has its time, who speaks, the words and what the people do under it. --every 4 takes each fourth one, for a first look at a whole shot.
--film writes one .mp4 for each scene beside the sheets too, in real time, if ffmpeg is there. Nothing here leaves the disk it is told to use.
"""
import argparse
import json
from pathlib import Path
import shutil
import subprocess

from PIL import Image, ImageDraw, ImageFont

FONTS = ("/System/Library/Fonts/Supplemental/Arial Unicode.ttf", "/System/Library/Fonts/Supplemental/Arial.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")


def font(size):
    for name in FONTS:
        if Path(name).exists():
            return ImageFont.truetype(name, size)
    return ImageFont.load_default()


def wrap(draw, text, face, wide):
    out, line = [], ""
    for word in text.split():
        if draw.textlength(f"{line} {word}".strip(), font=face) > wide:
            out.append(line)
            line = word
        else:
            line = f"{line} {word}".strip()
    return out + [line]


def sheet(rows, folder, out, cols, wide, notes=True):
    tall = wide * 9 // 16
    small = font(max(9, wide // 29))
    under = (max(9, wide // 29) + 3) * 4 if notes else 14
    lines = (len(rows) + cols - 1) // cols
    page = Image.new("RGB", (cols * (wide + 4), lines * (tall + under + 4)), "#101014")
    draw = ImageDraw.Draw(page)
    for i, row in enumerate(rows):
        x, y = i % cols * (wide + 4), i // cols * (tall + under + 4)
        with Image.open(folder / row["file"]) as one:
            page.paste(one.resize((wide, tall), Image.LANCZOS), (x, y))
        draw.text((x + 2, y + tall + 1), f"{row['t']:.1f}  {row['who']}: ", font=small, fill="#ffd060")
        if not notes:
            continue
        text = wrap(draw, row["words"], small, wide - 6)[:1]
        does = "  ".join(f"{p['who']}:{p['does'] or '-'}{'*' if p['talks'] else ''}{' <' + p['behind'] if p['behind'] else ''}" for p in row["people"] if p["in"])
        for k, line in enumerate(text + wrap(draw, does, small, wide - 6)[:2]):
            draw.text((x + 2, y + tall + 1 + (small.size + 3) * (k + 1)), line, font=small, fill="#e8e8ee" if k < len(text) else "#8fb8d8")
    page.save(out, quality=88)
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("folder", type=Path)
    for name, usual in (("cols", 5), ("rows", 6), ("wide", 320), ("every", 1)):
        p.add_argument("--" + name, type=int, default=usual)
    p.add_argument("--scene", default="")
    p.add_argument("--shot", default="")
    p.add_argument("--from", dest="begin", type=float, default=0.0)
    p.add_argument("--to", type=float, default=1e9)
    p.add_argument("--to-folder", type=Path)
    p.add_argument("--film", action="store_true")
    a = p.parse_args()
    out = a.to_folder or a.folder / "sheets"
    out.mkdir(parents=True, exist_ok=True)
    for book in sorted(a.folder.glob("*.jsonl")):
        if a.scene and book.stem != a.scene:
            continue
        rows = [json.loads(line) for line in book.read_text().splitlines()]
        rows = [r for r in rows if (not a.shot or r["shot"] == a.shot)]
        if a.film and shutil.which("ffmpeg") and rows:
            listed = out / f"{book.stem}.txt"
            listed.write_text("".join(f"file '{(a.folder / r['file']).resolve()}'\nduration 0.1\n" for r in rows))
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(listed), "-r", "10", "-pix_fmt", "yuv420p", str(out / f"{book.stem}.mp4")], check=True)
            listed.unlink()
        rows = [r for r in rows if a.begin <= r["t"] <= a.to]
        shots = list(dict.fromkeys(r["shot"] for r in rows))
        for shot in shots:
            mine = [r for r in rows if r["shot"] == shot][::a.every]
            for i in range(0, len(mine), a.cols * a.rows):
                name = f"{book.stem}-{shot}-{'e%d-' % a.every if a.every > 1 else ''}{mine[i]['t']:05.1f}.jpg"
                print(sheet(mine[i:i + a.cols * a.rows], a.folder, out / name, a.cols, a.wide))


if __name__ == "__main__":
    main()
