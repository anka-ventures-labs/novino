"""Configure the Web preset inside a disposable staging copy of export_presets.cfg."""
import argparse
import re
import sys
from pathlib import Path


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
    args = parser.parse_args()
    text = args.preset.read_text(encoding="utf-8")
    args.preset.write_text(patch_web_preset(text, shell=args.shell, mobile=args.mobile), encoding="utf-8")


if __name__ == "__main__":
    main()
