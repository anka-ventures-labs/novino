# The vehicles of the other makers

Seven vehicles in Novino's town came from real makers other than VinFast. The owner asked for the same friendly parody for them (OR-23). Each has a new name, a mark that
we drew ourselves, its own lamps, a changed nose and a few changes of the body. From across the street it is still the kind of car or motorbike that Hanoi is full of.

[ALTERED_VEHICLES.md](ALTERED_VEHICLES.md) describes VeryFast's vehicles and how altered vehicles get into the game. This page is about the other seven.

| In the engine | In Novino | Name |
| --- | --- | --- |
| `toyota_vios` | `rollota_velo` | Rollota Velo |
| `hyundai_grand_i10` | `hypeday_i10` | HypeDay Little i10 |
| `kia_morning` | `cya_sunrise` | Cya Sunrise |
| `mazda_cx5` | `zoomda_z5` | Zoomda Z5 |
| `model_y` | `sparkla_why` | Sparkla Model Why |
| `honda_wave_alpha` | `honkda_surf` | Honkda Surf Alpha |
| `honda_vision` | `honkda_blur` | Honkda Blur |

The names are the ones in `game/data/novino/names.json` and [NAMES.md](NAMES.md).

## Pictures

In the first three, each pair shows the engine's model on the left and ours on the right, with the same camera and the same light.

- [The five cars by day](pictures/parody/other_cars.jpg)
- [The two motorbikes by day, and in the street](pictures/parody/other_bikes.jpg)
- [All seven by night, with their lamps on](pictures/parody/other_night.jpg)
- [All seven in the game's own traffic](pictures/parody/other_street.jpg), ours only

## The six marks

They are drawn from numbers in `tools/altered/other_makes.py`. No real logo was opened or traced. The letters are Michroma (SIL Open Font License 1.1), which VeryFast uses too.
Each mark is in `tools/altered/emblem/other/` twice: alone, and with the name beside it.

| Maker | Mark | The joke |
| --- | --- | --- |
| Rollota | A carpet that is being rolled out | It rolls and rolls. |
| HypeDay | A leaf of a calendar with an exclamation mark on it | Every day is a big day. |
| Cya | A waving hand | "See ya." |
| Zoomda | A magnifying glass with a Z in it | It zooms, and the Z is a snore. |
| Sparkla | A twinkle with a little sister | It sparkles. |
| Honkda | The horn of a street seller's bicycle, with two arcs of sound | It honks. |

## What is changed on each one

**Rollota Velo**
- The mark is on the nose, the boot lid and the wheels. The boot lid says ROLLOTA and VELO.
- Each head lamp is two rolls of light with loose ends. Each tail lamp is one roll with the brake light in its heart, and two level bars.
- The nose has a dark mask instead of the white shield, two chrome bars, and a grille like an egg crate. The lower corners of the mouth are drawn in.
- The bonnet has two folds, and the boot lid has a lip. The spokes lean.

**HypeDay Little i10**
- The mark is on the nose, the hatch and the wheels. The hatch says HYPEDAY and LITTLE i10.
- Every lamp is an exclamation mark. It lies down in front and stands upright behind.
- Three dashes run to each side of the mark, and the corners of the grille are pulled up into a grin.
- The roof has a longer lip, and the bonnet has a fold on each side. The spokes lean back.

**Cya Sunrise**
- The mark is on the nose, the hatch and the wheels. The hatch says CYA and SUNRISE.
- Every lamp is a rising sun: a round light under arcs.
- The lower grille holds a sun with its rays instead of the honeycomb. The upper grille has slanting bars, and its pinched middle is gone.
- The roof has a lip, and the false exhausts have oval ends. The spokes look like petals.

**Zoomda Z5**
- The mark is on the nose, the hatch and the wheels. The hatch says ZOOMDA and Z5.
- Every lamp is a pair of arrows that point outwards. In front there is a round beam beside them.
- The chrome wing under the grille is gone. Two bolts of chrome run from the mark to the lamps, over bars that lean outwards.
- The bonnet has two folds, the roof has a lip, and the exhausts are flat ovals. The spokes lean.

**Sparkla Model Why**
- The mark is on the hatch, the wheels and the steering wheel. The hatch says SPARKLA and MODEL WHY.
- The bar of light across the nose is broken into dashes and small stars, with one large star in the middle. Behind, the same bar ends in a large star in each corner.
- The low mouth smiles and has seven stars in the colour of the car. The slots for the head lamps slant.
- The bonnet has a ridge down its middle, and the spoiler curls up. The spokes lean.

**Honkda Surf Alpha**
- The mark is on the front panel. HONKDA stands on both sides of the leg shield, and SURF ALPHA on the flanks.
- Head lamp and tail lamp show the sound of a horn: a round light with arcs to each side.
- A wave that breaks, with three drops before it, runs along each flank.
- The tip of the front mudguard curls up, the front panel has a ridge, and the leg shield is a little wider. The tail and its grab rail sit higher at the end.

**Honkda Blur**
- The mark is on the dark field of the front panel. HONKDA stands on both sides of the leg shield, and BLUR on the flanks.
- The lamps are the same as on the Surf.
- Lines of speed replace the old stripes on the leg shield and the flanks.
- The front panel has a beak, the head lamp has a peak above it, and the tip of the mudguard curls up. The flanks have a fold, and the tail rises. The spokes lean.

## What did not change

We compared every file with the engine's.

- Wheels, axles, tyres, steering, doors, glass, seats, grips, stands and number plates are where they were. The sheet of each vehicle (`sheet.json`) has the same numbers;
  only its id and its credit differ. So the physics, the collision, the riders and the places for damage are the same too.
- No vehicle is more than 8 mm longer, wider or taller in any level of detail. The limit was 20 mm.
- No file has a new part or a new finish, and none has lost one. A vehicle costs as many draws as before.
- The colours are the ones each vehicle had. The data of the town chooses among them by number.

The tool stops if a file grows by more than 3 % in triangles. This is what it made:

| Vehicle | Close by | Middle distance | Far |
| --- | --- | --- | --- |
| `rollota_velo` | +2.7 % | +2.2 % | +2.8 % |
| `hypeday_i10` | +1.5 % | +0.6 % | +0.8 % |
| `cya_sunrise` | +1.5 % | +1.7 % | +1.9 % |
| `zoomda_z5` | +1.1 % | -0.3 % | -5.1 % |
| `sparkla_why` | +1.8 % (cabin -1.3 %) | +1.2 % | +1.5 % |
| `honkda_surf` | +1.1 % | +2.2 % | +2.8 % |
| `honkda_blur` | +1.8 % | +1.8 % | +2.0 % |

Small things are left out of the light copies, for example the drops on the Surf.

The README and CREDITS of each finished folder still name the real model. That is the source, which its licence wants us to name. The player doesn't see it.

## How to make them

```sh
python3 tools/altered/other_makes.py ENGINE OUT                      # all seven, compared with the lock
python3 tools/altered/other_makes.py ENGINE OUT --only rollota_velo  # one of them
python3 tools/altered/other_makes.py ENGINE OUT --lock               # after a change of a design: write the lock anew
python3 tools/altered/other_makes.py --check                         # without an engine: do table, lock, pin and marks agree?
python3 tools/altered/other_makes.py --emblems                       # write the pictures of the marks anew
```

`ENGINE` is a checkout of Atum World at the pin. It is only read. Python 3.9 or newer with numpy is needed. On the Mac mini that is `/usr/bin/python3`, and all seven take
under 20 seconds. The models are not in Git.

| File | What it is |
| --- | --- |
| `game/data/novino/other_vehicles.json` | The table from the engine's ids to ours, in the same form as `vehicles.json` |
| `tools/altered/other_makes.py` | The seven recipes, the six marks, the build and the check |
| `tools/altered/other_makes.lock.json` | The expected hash of each vehicle and of its source |
| `tools/altered/emblem/other/` | The marks as SVG |

The tool uses `mesh.py`, `carry.py`, `emblem.py` and the letters that VeryFast's vehicles use. If one of these changes, build again and look at the hashes.

## What was tested

On 2027-01-02, with Atum World `0191d3ab`, the public cast and Godot 4.7.2 on the MacBook:

- Two builds gave the same bytes, and they agree with the lock.
- `tests/vehicle_pass.gd` drove all seven through the real street, once without drawing and once drawn. Wheels, road speed and riders agreed: `VEHICLE PASS OK 7`.
- `tests/test_wheels.gd` ended with zero failures.
- Each vehicle was opened close by, with its cabin, by night, as both light copies, and with a dent. There were no errors, and every picture was looked at.
- `other_makes.py --check`, `build.py --check`, `check_altered.py`, `ocp1.py check`, `engine.py`, `check_story.py` and `check_texts.py` pass.

Godot prints two kinds of warnings when it quits. Neither comes from these vehicles. "7 RIDs of type Texture were leaked" appears when only the engine's own `model_y` is drawn.
`test_wheels` warns about one CanvasItem and two objects, and it does the same without the seven.

For these tests, a test copy of the game got a table with the seven rows in it. The game in this branch doesn't use the seven yet. They were not tried in the app, in the
browser or on a phone.

## What is left to join them to the game

This lane did not touch the shared files. Whoever joins it has these steps:

1. **Table:** put the rows of `other_vehicles.json` into `vehicles.json`. `place/altered.gd` then maps the town's data and old saves, and it finds the names in `names.json`.
2. **Build:** in the loop of `tools/altered/build.py`, use `other_makes` as the maker for the ids in `other_makes.RECIPES`. Its `make(source, out, old, new, rows)` is called like the
   one in `cars.py`. Add `other_makes.py` to the files that the key of a build depends on. Then write the locks with `--lock`. The seven hashes must be the ones in `other_makes.lock.json`.
   If that is so, `cars.lock.json` and `bikes.lock.json` can hold them, and the separate table and lock can go.
3. **Scripts:** `tools/mac.sh`, `mac_app.sh`, `web.sh` and `try.sh` know only the patterns `vinfast_*` and `veryfast_*`. They must leave out the seven old folders as well, and `mac.sh`
   must clear away old states of the seven new ones. `web.sh` and `try.sh` also look for `bikes/honda_vision` to see whether the engine's base is complete. That is right as it is, because it is about the engine.
4. **Tests:** `tests/vehicle_pass.gd` names some of the old ids in `COLOUR` and `OUTLINE`. `tests/check_altered.py` should refuse the seven old ids as it refuses `vinfast_`.
5. **Look again:** run `test_sandbox_host`, `test_wheels` and `vehicle_pass`, then open the app and the web page once.
