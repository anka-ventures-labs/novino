"""Configure the Web preset and strip browser-unused files inside a disposable staging copy."""
import argparse
import json
import re
import sys
from pathlib import Path


def strip_stage(stage: Path, volumes_path: Path) -> tuple[int, int]:
    """Remove duplicate, unused, or desktop-only files listed under 'strip' from a disposable stage dir."""
    root = stage.resolve()
    cfg = json.loads(volumes_path.read_text(encoding="utf-8"))
    patterns = [re.compile(p) for p in cfg.get("strip", [])]
    if not patterns:
        return 0, 0
    removed = 0
    freed = 0
    for path in sorted(root.rglob("*"), reverse=True):
        if ".godot" in path.relative_to(root).parts:
            continue
        rel = path.relative_to(root).as_posix()
        if path.is_file():
            if any(p.search(rel) for p in patterns):
                freed += path.stat().st_size
                path.unlink()
                removed += 1
        elif path.is_dir():
            try:
                path.rmdir()
            except OSError:
                pass
    return removed, freed


def patch_web_preset(text: str, *, shell: Path, mobile: bool) -> str:
    blocks = re.split(r"(?m)(?=^\[preset\.\d+\]\s*$)", text)
    found = False
    out = []
    for block in blocks:
        m = re.search(r'^name="(.*)"$', block, re.M)
        if m and m.group(1) == "Web":
            found = True
            shell_path = str(shell.resolve()).replace("\\", "/")
            block = re.sub(
                r'^html/custom_html_shell=".*"$',
                f'html/custom_html_shell="{shell_path}"',
                block,
                flags=re.M,
            )
            if mobile:
                block = re.sub(
                    r"^vram_texture_compression/for_desktop=.*$",
                    "vram_texture_compression/for_desktop=false",
                    block,
                    flags=re.M,
                )
                block = re.sub(
                    r"^vram_texture_compression/for_mobile=.*$",
                    "vram_texture_compression/for_mobile=true",
                    block,
                    flags=re.M,
                )
        out.append(block)
    if not found:
        sys.exit("export_presets.cfg has no preset named 'Web'")
    return "".join(out)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("preset", type=Path)
    parser.add_argument("--shell", type=Path, required=True)
    parser.add_argument("--mobile", action="store_true")
    parser.add_argument("--volumes", type=Path)
    parser.add_argument("--stage", type=Path)
    args = parser.parse_args()
    text = args.preset.read_text(encoding="utf-8")
    args.preset.write_text(patch_web_preset(text, shell=args.shell, mobile=args.mobile), encoding="utf-8")
    if args.volumes and args.stage:
        count, freed = strip_stage(args.stage, args.volumes)
        print(f"Web stage strip: removed {count} files ({freed / 1e6:.2f} MB) per {args.volumes.name}")


if __name__ == "__main__":
    main()
