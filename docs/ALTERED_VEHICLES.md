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

## What was changed on each model

Every model keeps its class, size, colours, wheelbase, track, seats, doors, glass and physics, and the same finishes, so the number of draw calls is the same.
All of them share one family:

- **The mark**, a lopsided tick with three lines of wind, on nose, tail, wheel caps and, where the car has an inside, on the steering wheel.
- **The light.** The real cars wear a V of light that falls into the badge. Ours have level lines or short brows that end before the mark, and a tick of light in
  every lamp, in front and behind. The tick is the same way round on both sides, like a letter.
- **The lines of wind** as three small silver bars behind the last window.
- **The name** in raised letters on the tail, from `names.json`.

| Model | What is its own besides that |
| --- | --- |
| VERY 3 (`veryfast_3`) | The silver wings that fell to the badge are level bars. Taller slot in the bumper, the roof's rear edge kicks up |
| VERY 5 (`veryfast_5`) | Flat black panel behind the marks instead of a beard, deeper mouth, leaning spokes |
| VERY 6 (`veryfast_6`) | The mouth lifts its corners, the sill climbs to the rear, the spoiler kicks up, leaning spokes |
| VERY 7 (`veryfast_7`) | A tick in place of the hook in each lamp, the sill climbs, leaning spokes |
| VERY 8 (`veryfast_8`) | Wider mouth with lifted corners, two ridges on the bonnet, climbing sill, kicked spoiler, VERYFAST across the tail, leaning spokes |
| VERY 9 (`veryfast_9`) | No silver collar: a level line above an open mouth. The mark on the rear pillars, kicked spoiler, leaning spokes |
| VERY e34 (`veryfast_34`) | Short brows instead of the silver V, a fold in the doors, kicked spoiler, leaning spokes |
| BRAVIO (`veryfast_herio`) | As the VERY 5, with its own wheel covers and roof sign |
| LONGIO (`veryfast_limo`) | Mouth with lifted corners, broad lines of wind on the long rear pillar, kicked spoiler, straighter blades in the wheels |
| TINYO (`veryfast_minio`) | Short level bars instead of silver wings, lifted bumper, lines of wind behind the front wheel, longer roof edge |
| EZ VAN (`veryfast_ecvan`) | Two short thick lines of light in a black frame, lifted bumper, three broad black lines on the load bay |
| The three taxis | As their models. VERYGREEN stands on the rear doors where a blank stripe was |
| VERYBUS (`veryfast_bus`) | The same lime and black drawn anew: the green wedge is combed into three lines, three more fly between the wheels, the blue zigzag is gone, VERYBUS large on the edge of the roof. Lifted corners of the bumper, a red level line behind, no real hotline number. Its route sign reads MBP1 MEGABAY 01 (`data/routes/mbp1.bin`) |

Pictures before and after, from the same places in the game: [VERY 3 to VERY 9](pictures/parody/vehicles_1.jpg), [the other models and the
bus](pictures/parody/vehicles_2.jpg), [by night with the lamps on](pictures/parody/vehicles_night.jpg).

`tests/look_altered.gd` draws them again: each model from the front and the rear at any hour, `--far` with the whole car beside its two light copies, `--traffic` a
bus and taxis as they come along the road. In a checkout from before the change it draws the unaltered ones under the same file names.

## What it costs to draw

Measured on the MacBook (M2, window of 2560 x 1440, `tests/look_place.gd -- --pace --middle`) on 2027-01-02: the same checkout, once with the engine's unaltered models
behind the new ids and once with these, three times each in turn.

| View | Unaltered | Altered | Draw calls |
|---|---|---|---|
| Plaza of S1 by day, median | 24.9, 26.0, 25.3 ms | 25.1, 24.7, 24.9 ms | 1045 in both |
| Vincom at dusk, median | 21.7, 22.2, 22.2 ms | 21.7, 22.3, 22.3 ms | 421 in both |

The differences are smaller than those between two runs of the same models. To repeat it, both the old and the new ids must lead to the engine's folders: a taxi
looks for its base under the old name, and where that is missing it is not drawn at all.

## How to change a design

Each model has one function in `tools/altered/cars.py`. It is run once for each file of the model (whole, near copy, far copy, inside), so the levels of detail agree by
themselves. The steps are words such as `cut` (take out old pieces), `bend` (move the surface smoothly, as a formula), `bar`, `tick`, `mark`, `word` and `gills`
(lay something new on the skin). All numbers are metres in the car's own space: x right, y up, -z forward.

Things worth knowing:

- Hidden dark surfaces below the paint have very large faces. `bend` splits those that would not follow, or they poke through.
- A bend that folds the surface over stops the build with an error.
- A light copy is a single skin. What is a piece of its own in the whole car is part of the body there, so `cut` only repaints it.
- The whole car and its light copies may not grow by more than 3 % in triangles. The build prints the numbers. Only `extra.glb.bin`, the few small parts that a taxi has
  of its own, grows by more, because the name of the firm is written there.
- Use a finish that the part has already. A wheel without chrome that gets a chrome mark is drawn in one more piece, four times per car. So the mark on a wheel is
  chrome, rim, steel or cover, whatever that wheel is made of.
- After a change run `sh tools/altered/make.sh ENGINE build/altered --lock` and commit the lock with it.

What stays as it was: `stand_bus` and `stand_scooter`, the engine's plain stand-ins, and the guards' buggy, which is Novino's own. None of them bears a brand.
Cars of other makers are not altered.
