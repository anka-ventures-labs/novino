"""What every altered vehicle needs beside its meshes: its sheet under the new id, and two pages that say where it comes from."""
import json
import shutil
from pathlib import Path

CREDIT = "A parody vehicle of Novino's own, reshaped by tools/altered from Atum World's measured model, github.com/anka-ventures-labs/atum-world. Not made, endorsed or supplied by any real maker"


def sheet_of(source, ids):
    """The sheet of a folder of the engine with new ids, as text in the same order."""
    sheet = json.loads((source / "sheet.json").read_text())
    sheet["id"] = ids.get(sheet["id"], sheet["id"])
    if "base" in sheet: sheet["base"] = ids.get(sheet["base"], sheet["base"])
    if "paints" in sheet: sheet["paints"] = {name.replace("VinFast", "VeryFast").replace("VinBus", "VeryBus"): how for name, how in sheet["paints"].items()}
    sheet["credit"] = CREDIT
    return sheet


def save_sheet(sheet, out): (out / "sheet.json").write_text(json.dumps(sheet, indent=1, ensure_ascii=False) + "\n")


def pages(source, out, old, new, called, changed):
    """README.md says what it is now, CREDITS.md keeps the true names of those who measured and made the model that it was."""
    (out / "README.md").write_text(f"# {called}\n\nA vehicle of Novino, an affectionate parody. `tools/altered` of Novino made it out of `{old}` of Atum World. Do not change it here: change the tool and build again.\n\n"
                                   + "".join(f"- {line}\n" for line in changed))
    was = (source / "CREDITS.md").read_text()
    (out / "CREDITS.md").write_text(f"# Credits\n\n{called}: {CREDIT}.\n\nThe credits of the model that it was made from, word for word:\n\n" + was.replace("# Credits", "---", 1).strip() + "\n")


def copy(source, out, leave=()):
    """Everything that stays as it is: scans, pictures, light copies that nobody bends."""
    for p in sorted(source.rglob("*")):
        rel = p.relative_to(source)
        if p.is_dir() or p.name.startswith(".") or rel.as_posix() in leave: continue
        (out / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(p, out / rel)
