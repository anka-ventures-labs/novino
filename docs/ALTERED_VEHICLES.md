# Novino's own vehicles

Novino is set in a real quarter of Hanoi, but nobody in it drives a real maker's electric car. VinFast is called VeryFast here, and its cars, vans, bus and
scooters have a mark, lights, faces and details of our own (owner's request OR-23). The names are in [NAMES.md](NAMES.md).

## How a vehicle gets into the game

Atum World, the shared engine, keeps its models as they are: other games use them too. Novino never edits them. `tools/altered/` reads the files of the pinned
engine and writes changed copies with new ids:

```sh
sh tools/altered/make.sh ENGINE OUT                          # all of them, into OUT/cars and OUT/bikes
sh tools/altered/make.sh ENGINE OUT --only veryfast_8 --lock # one of them, and note its result as the expected one
python3 tools/altered/build.py --check                       # without an engine: do the table, the names, the pin and the locks agree?
```

It needs Python 3.9 or newer with numpy. `make.sh` looks for such a Python; `PYTHON=/path/to/python3` names one. The whole set takes about three minutes the first time; later runs only make what has changed.

| File | What it is |
| --- | --- |
| `game/data/novino/vehicles.json` | The one table from the engine's ids to ours |
| `tools/altered/build.py` | Makes the folders, compares them with the locks, keeps what hasn't changed |
| `tools/altered/cars.py`, `bikes.py` | What is changed on each car and each scooter. Each has `make(source, out, old, new, ids)` |
| `tools/altered/mesh.py` | Reads and writes the models; bends, cuts and adds |
| `tools/altered/bike_shapes.py`, `bike_solids.py`, `bike_thin.py` | The same kinds of tools for the scooters ([ALTERED_SCOOTERS.md](ALTERED_SCOOTERS.md)) |
| `tools/altered/solids.py` | The mark, letters, bars and ticks as solid shapes, and how they are laid on a body |
| `tools/altered/carry.py` | Sheet, README and CREDITS of the new folder. The true source of every model stays named there |
| `tools/altered/cars.lock.json`, `bikes.lock.json` | The expected hash of every file made. The same input gives the same bytes on every machine |
| `tools/altered/emblem/` | The mark as SVG, and the outlines of its letters with their licence |
| `game/place/altered.gd` | The table in the game |

**The models themselves are not in Git** (about 110 MB). Each step that fills a game folder makes them:

- `python3 engine.py fill ENGINE` puts them into `game/assets` after the engine's files.
- `tools/mac.sh` makes them in `build/altered` and keeps every state once on the test machine, as `~/novino-run/altered/<id>-<hash>`. A lane links to the states
  it was built with, so lanes with different designs can test side by side. A state that no lane names is deleted there. The base on the test machine still holds the
  engine's vehicles, since older checkouts use them, but a lane has no link to them. `NOVINO_ALTERED_ANY=1` lets a design through that isn't in the lock yet.
- `tools/mac_app.sh` takes them from the lane, and stops if it finds an unaltered one.
- `tools/web.sh` and `tools/try.sh` leave the engine's `vinfast_*` folders out and put ours in.

## Old names in old data and old saves

The data that is pinned to Atum World (`life.json`, `driving.json`) and the games people saved before the change name the engine's ids. `place/altered.gd` maps
them in one place: `Altered.all(data)` gives back any data with the new ids, and `main.gd` does that with every saved game it reads. `tests/before_altered.save` is a
save written by the game before the change, with one car and two scooters. `tests/test_sandbox_host.gd` reads it and checks that all three are still there.

`tests/check_altered.py` fails if anything of ours names a `vinfast_` vehicle again.

## When the engine's pin moves

`build.py` refuses an engine whose files aren't the ones in `atum.lock.json`. After moving the pin, run `make.sh ENGINE build/altered --lock`, look at the
vehicles whose hashes changed, and commit the locks.
