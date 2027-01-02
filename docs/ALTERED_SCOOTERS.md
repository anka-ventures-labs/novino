# The five scooters of VeryFast

The scooters of Novino are no longer VinFast's. Each is made out of the engine's model by `tools/altered/bikes.py`, gets a parody name, and differs from the real machine in badges,
lamps and shape (owner's request OR-23). It should make you smile at the first look and be a machine of its own at the second. How the tool is run, where its files go and how old saves are
read stands in [ALTERED_VEHICLES.md](ALTERED_VEHICLES.md). The names come from [NAMES.md](NAMES.md).

| Engine | Novino | Name |
| --- | --- | --- |
| `vinfast_evo200` | `veryfast_e200` | Vibo200 |
| `vinfast_evo_grand` | `veryfast_grand` | Vibo Grand |
| `vinfast_klara_s` | `veryfast_k` | Diva S |
| `vinfast_theon_s` | `veryfast_t` | Throne S |
| `vinfast_vento_s` | `veryfast_v` | Breezo S |

![The five scooters from the front, from behind and from near](pictures/parody/scooters_shapes.jpg)

![The five with a rider in the street, by day and by night](pictures/parody/scooters_street.jpg)

These pictures show only our own designs, since the old ones would put the maker's badge into this repository. To lay a design beside the one before, link the engine's folder into the
`assets/bikes` of a test project and give `tests/look_bikes.gd` both ids. It draws on a plain floor, in the street of the game (`--street`), and each copy before and after the distance at which
it changes (`--street --steps`).

## What all five share

- **The tick of light.** The real family has a V in its lamps. Ours has a tick of approval: a short arm down and a long one up. It is in every head lamp and every rear lamp, and it reads the
  right way round for whoever stands in front of that lamp. A dark edge keeps the tick
  in a head lamp apart from the small lenses behind it, which shine as well. By night the rear lamp shows only the tick. The whole lamp lights up when the rider brakes.
- **The mark.** A silver tick with three lines of wind, drawn for Novino in `tools/altered/emblem.py`. Its letters are Michroma, a free typeface under the SIL Open Font License.
- **No old badge is left,** neither on the bodies nor under the dash nor on the motors. Their dark edges in the baked shade are gone as well.
- **The front wheel** has other spokes.

## What is different on each

**Vibo200 (`veryfast_e200`)**
- The head lamp is a cushion instead of a circle. The mirrors are cushions too, and wider.
- The dark tongue on the front runs to a longer point, over a soft keel. The turn lamps are broader and shorter. The front mudguard is shorter.
- A line is pressed into both flanks, low in front and rising to the tail.
- The rear lamp is wider and lower. The grab rail stands 20 mm higher and reaches 18 mm further back.
- VERYFAST stands on the tongue and over the rear lamp, VIBO200 on the flanks, the mark on the front, and the tick on both motor caps.

**Vibo Grand (`veryfast_grand`)**
- The round head lamp is a shield, flat on top and narrow below. The mirrors are slanted ovals.
- The tongue is wider and shorter. The front is fuller beside it, with longer turn lamps. The mudguard reaches further.
- The flanks bulge in a soft haunch over the wheel. The rear lamp is wide at its foot, where it was narrow. The grab rail ends in a kick.
- VIBO in solid letters and three lines of wind replace the outlined letters and the cloud of dots. GRAND stays in gold.

**Diva S (`veryfast_k`)**
- The head lamp is upright with soft corners. It was a hexagon lying on its side. The bar of light across it is dark now, and the tick stands before it. The mirrors are rounder.
- The plaque on the front is broader at its foot and bears the mark. The bright hooks beside the turn lamps open outwards.
- The lids on the flanks are slimmer and stand further out. The seat's rail is narrower at its end and 26 mm longer.
- The tick of the rear lamp lies in the dark glass above it.
- DIVA with a green S stands on the lids. The green S on the front is gone.

**Throne S (`veryfast_t`)**
- This one has no round head lamp. Its two long strips of light made the V. The strip on the machine's right is cut short, so both together are a tick. They are also bowed further apart.
- The nose between them ends in a longer beak. The cowl over it is 20 mm higher and bears the mark. The front mudguard reaches further. The mirrors are longer.
- A line is pressed into the flanks where they rise to the seat, and another into the red covers low beside the floor.
- The rear lamp is narrower and taller. The rack behind the seat rises at its end.
- THRONE with a green S stands on the flanks.

**Breezo S (`veryfast_v`)**
- The head lamp is a wide visor. It was a pentagon. The mirrors are leaves.
- The tongue is longer and narrower. The chevron under the mark is gone. The turn lamps lift their outer ends. The mudguard is shorter.
- A line is pressed into both flanks, low over the wheel.
- The two strips of the rear lamp made a V. The left one is cut short, so they make a tick.
- BREEZO stands on the flanks, VERYFAST and the mark over the rear lamp, and the tick on the motor.

## What is the same as before

Wheelbase, steering axis, wheels, tyres, seat, grips, levers, switches, footboard, stands, screen of the dash and number plate have not moved, so the riders' hands and feet stay right. The
names of all parts and materials, the pivots, the colours, the lamps' places and the damage in `sheet.json` are the engine's. So the workshop's colours and stickers, the live dash, the
lights and the crashes work as they did. There are as many materials and draw calls as before. No copy of a scooter has more than 3 % more triangles than the one it was made from, and the
tool stops if one has. Where the front panel is bent, the part of the mat that runs up behind it follows; the floor under the feet has not moved.

One paint of the Vibo200 was named after a real taxi company in the sheet. It is called `turquoise` now. Nothing in the game reads that name.

`stand_scooter` stays as it is. The engine's sheet calls it a stand-in with an invented shape, and it bears no badge and no lettering.

## How the tool works

1. `drop` takes the old badges out. In the nearest copy each is a piece of its own. In the copies for a distance the panel sometimes has a hole under the badge. There the badge's faces stay and
   take the panel's finish.
2. `bend` collects soft shifts of the surface (`bike_shapes.py`). All three copies of a scooter are bent by the same ones, so nothing jumps when the game changes from one to another. Two
   things are left out of the copies for a distance: the narrow pressed lines of Vibo200, Throne and Breezo, which are finer than the faces there and looked like stains, and in the light copy the
   raised grab rails, which are a few loose slivers there.
3. `shape` first takes corners out where the sheet is smooth and closely drawn (`bike_thin.py`), then cuts the faces that are too large for a bend, and then bends. The normals are turned with the surface.
4. `add` lays badges, letters and ticks on the bent skin (`bike_solids.py`). The nearest copy gets solid ones with bevelled edges. The others get flat ones at the same place.
5. `write` stops if a part or material is missing or new, if there are too many triangles, or if a number is not a number. `shape` stops if a face folds or is stretched to three times its size.

To change a design, edit the numbers of that scooter at the end of `bikes.py`, then run
`sh tools/altered/make.sh ENGINE OUT --only veryfast_e200 --lock`, look at it, and commit the lock with it. All five take about two minutes. After that, only what changed is made again.

`bike_name.png.bin` is the small picture with VERYFAST for the tongue of both Vibos. It was drawn from the outlines in `emblem/letters.json`.
