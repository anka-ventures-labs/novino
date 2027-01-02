"""The scooters of VeryFast, made from those of the engine. build.py calls `make` for each row of `bikes` in game/data/novino/vehicles.json.

So far each only has its new id and name. The designs come with the lane of the scooters.
"""
import carry
from build import name_of


def make(source, out, old, new, ids):
    """`source`: the folder of the engine, only read. `out`: an empty folder. `ids`: old id to new id of all scooters."""
    carry.copy(source, out, leave=("sheet.json", "README.md", "CREDITS.md"))
    carry.save_sheet(carry.sheet_of(source, ids), out)
    carry.pages(source, out, old, new, "VeryFast " + name_of(old)["en"], ["Not altered yet but for its name."])
