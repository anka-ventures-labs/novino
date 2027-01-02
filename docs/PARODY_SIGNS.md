# Signs and emblems of the made-up firms (OR-23)

The town is modelled on a real estate. Since 2 January 2027 nothing that is drawn in it shows a real name or a real logo of that estate. Every firm, school, street and tower has a made-up name that everybody here
recognises at once, and an emblem that we drew ourselves. The names stand in [NAMES.md](NAMES.md) and `game/data/novino/names.json`. This document says what was found, what stands there now, and how it is made.
The cars, the scooters and the bus are described by the workers who altered them.

Before and after, from the same camera, by day and by night: [the school's front](pictures/parody/school_front.jpg), [the school's gate](pictures/parody/school_gate.jpg), [charging sign](pictures/parody/charging.jpg),
[the mall](pictures/parody/mall.jpg), [the office tower](pictures/parody/gizmopark.jpg), [the university's gate](pictures/parody/university_gate.jpg), [columns](pictures/parody/university_columns.jpg) and
[spire](pictures/parody/university_spire.jpg), [the estate's gate](pictures/parody/estate_gate.jpg), [the café](pictures/parody/cafe.jpg), [a bus stop](pictures/parody/bus_stop.jpg),
[a street name](pictures/parody/street_name.jpg), and [the uniform](pictures/parody/uniform.jpg) by day.

## What was found, and what is there now

| Where | Before | Now | Drawn by |
| --- | --- | --- | --- |
| Front of the secondary school | VINSCHOOL on the roof over the entrance | VERYGOODSCHOOL in the same red and blue, with the crest before it, lit at night. The flat roof over the doors is red | `brands.json` `vinschool court`, `landmarks.gd` |
| Boards at four schools of that name and two gates of the international one | VINSCHOOL, BRIGHTON COLLEGE VIETNAM | VERYGOODSCHOOL, TRƯỜNG QUỐC TẾ VERYBRIGHT | `brands.json` `grounds`, `grounds.gd` |
| Two boards at school gates that the story needs | CỔNG VINSCHOOL, CỔNG PHỤ BRIGHTON | CỔNG VERYGOODSCHOOL and CỔNG PHỤ VERYBRIGHT, each with its crest | `story_places.json`, `named.gd` |
| Two signs of the charging station by the mall | VINFAST, TRẠM SẠC in white on blue | The tick of VeryFast, VERYFAST, TRẠM SẠC, on a blue of our own with a pale line | `brands.json` `charging sign 0` and `1` |
| Screens of the charging posts | VINFAST in small letters | The tick and VERYFAST | `signs.bin` |
| The mall | No name. Yellow fins on the long wall | VERYCOMMERCIAL with a smiling shopping bag on the folded wall, VERYCOMMERCIAL MEGA MALL on the wing. Every other coloured fin is red | `brands.json` `mall ...` |
| The office tower | TECHNOPARK TOWER over the entrance and in the lobby | GIZMOPARK TOWER, outside with a cog that has a bright idea | `brands.json` `techno letters`, `lobby.gd` |
| The university | No name. White gate, white columns, a golden star on the spire | A crest and VERYUNI of metal on both sides of the gate, a ring of gold and one of blue round the neck of each column, a mortarboard on the spire | `brands.json` `vinuni ...` |
| The estate's south gate | CỔNG NAM BIỂN HỒ | CỔNG NAM VỊNH MUỐI, the proud bird with a roof for a hat, VERYBIGHOMES. Golden balls and a blue band on the pillars | `story_places.json` |
| The tower number | S1 over 02 | B1 over 02 | `brands.json` `numbers` |
| Street name plates | Hải Âu, Sao Biển, Ngọc Trai, San Hô, Biển Hồ and others with their numbers | Bồ Nông, Cua Biển, Vỏ Sò, Rong Biển, Vịnh Muối and others with the same numbers | `signs.bin` |
| Plates of bus stops | VinBus lines OCP 1 and OCP 2, stops such as Đại học VinUni | The smiling bus of VeryBus, MBP 1 and MBP 2, Đại học VeryUni. E01 and E02 stay, for those are only numbers | `signs.bin` |
| Boards of two cafés and the print shop | QUÁN CÀ PHÊ HẢI ÂU 2, QUÁN CÀ PHÊ CHÂN S1, TIỆM IN SAO BIỂN | QUÁN CÀ PHÊ BỒ NÔNG 2, QUÁN CÀ PHÊ CHÂN B1, TIỆM IN CUA BIỂN | `story_places.json` |
| Names of shops | NHÀ ĐẤT OCEAN PARK, TIỆM IN SAO BIỂN | NHÀ ĐẤT MEGABAY PARK, TIỆM IN CUA BIỂN | `finish.json` |
| The school's uniform | Navy polo with white piping and an open book in a ring | The same navy polo and khaki. The crest is the one with the large star, and a gold line runs beside the white one on collar and cuffs | `cloth.gdshader`, `wardrobe.gd` for the plain figures, `picture.gd` for the menu |
| The school's letter in the game | No emblem | The crest before the heading | `artifact.gd` |
| A slide in the lobby | Gala Biển Hồ | Gala Vịnh Muối | `lobby.gd` |

Looked at, and without a real name or emblem: what shops sell and the rooms behind their panes, clothes of walkers, guards, couriers, guests and drivers, the picture of the title and the app icon that is cut out of
it, the map in the corner and the map of the bus lines, posters, and the other papers and the phone, whose words come from `story/`. No photograph or scan with a real logo is packed. Techcombank, WinMart, Vinmec and
Masterise have no sign in the town: VeryMedic stands on the plate of one bus stop, and VeryMart and BossRise occur in texts only. They have no emblem for that reason.

Left as they are: the schools and the pagoda of the villages around the estate, which belong to no firm and are not in `names.json`. Their boards carry their own names. Ids, names of folders (`assets/cars/vinfast_vf7`),
notes on sources, `research/` and `CREDITS.md` keep the real names, for they say where something was measured. Nobody sees them while playing.

## The emblems

`tools/emblems.py` draws them out of circles, lines and polygons, always the same to the byte. It writes an SVG of each into `sources/emblems/`, to look at, and triangles into `game/data/novino/emblems.json` for the game. None was
traced from a real emblem.

| Emblem | The joke |
| --- | --- |
| VeryFast | A V that became a tick of approval, with three lines of wind. The car worker drew it (`tools/altered/emblem.py`) |
| VeryBigHomes | A bird that is too proud of itself and wears a roof |
| VeryGoodSchool | A shield whose gold star is too large for it, with a tick |
| VeryUni | A shield with an open book for a V, under a mortarboard of its own size |
| VeryCommercial | A shopping bag that smiles |
| VeryBus | The face of a bus that smiles |
| VeryBright | A sun that needs dark glasses |
| GizmoPark | A cog with a lit bulb |

Letters: Be Vietnam Pro and Playfair Display come with Atum World. Michroma (VERYFAST) and Marcellus (VERYBIGHOMES) lie here as outlines of the few letters that are needed, each beside its licence, the SIL Open Font
License 1.1. They were chosen by feel. No font of a real brand is in the repository.

## How it is laid over the town

The files that came with the town are pinned by their hashes (`tools/ocp1.py check`) and stay untouched.

- `game/data/novino/brands.json` says what differs. `instead` replaces parts of a row of `data/landmarks.json` by its id, `rows` adds signs, `numbers` renames towers, `grounds` renames boards of schools by where they stand. `game/place/brands.gd` makes panels, emblems and letters of it.
- All parts of one sign are one mesh with one program (`game/place/sign.gdshader`), which shines at night as much as `shine` says. Emblems and letters of `metal` go into the mesh of their building and cost no draw.
- `game/data/novino/signs.bin` has the same size and the same cells as the town's own sheet of plates, so `data/ground/set.json` fits both. `furniture.gd` takes ours. Road signs are copied dot for dot. To make it anew:

```sh
python3 tools/parody_plates.py BASE tests/plates.png      # BASE is the built town. Needs Pillow, numpy and shapely
sh tools/mac.sh draw build/parody tests/pack_plates.gd     # then copy build/parody/signs.bin to game/data/novino/ and delete tests/plates.png
```

- `tools/brands.py clean` takes the old plates and the old words of signs out of the copy that is packed. `tools/web.sh` and `tools/mac_app.sh` call it. The shared base is never written to. `names.json` is packed, because `loc.gd` renames streets and stops with it.

No wall, door, path, collision or height moved. The school's roof, the numbers and the letters of the tower are measured by `tests/test_brands.gd`.

## Checks

```sh
python3 tests/check_brands.py                          # CI runs it: no real name on any sign, every pinned sign covered, the copy for the app cleaned
sh tools/mac.sh test tests/test_brands.gd              # letters stand on their walls and roofs, six schools renamed, our plates on the posts
sh tools/mac.sh draw OUT tests/look_place.gd -- --views res://tests/parody_views.json --middle      # all 21 places by day and by night, about a minute
```

`tests/ocean_landmarks.gd` and `tests/technopark.gd` are pinned with the town and look for the old letters, so they fail now, and only on those: VIN, SCHOOL, S1, 02 and the name over the entrance. `ocean_landmarks.gd` also
reports "Wrong canopy height", because it measures the whole mesh and the letters are part of it now. `test_brands.gd` measures the roof alone and finds it where it was.

## What it costs

Measured on the MacBook at 42 views, before and after:

- Draws: 13 fewer at the café, 1 to 3 fewer at schools, gates, charging posts and the tower number, the same in ordinary streets, at the bus stops and at the university. The mall has 1 or 2 more (549 instead of 547 and 358 instead of 357 by day), because it had no name at all before.
- Textures: the sheet takes 3.23 MB on the card, as before. In all 239.0 MB instead of 238.8. Where the 0.2 MB come from was not found. It is not the sheet: with the old one it is the same.
- Triangles: up to 14,850 more in a view of 0.3 to 1.9 million, for the round shapes of emblems and letters.

## Not done

- The boards at gates and the metal name of the university are not lit at night, just as the boards were not before.
