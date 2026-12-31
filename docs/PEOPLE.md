# People

This page explains how the twenty people of the cast are made, how the game puts them on, what they cost, and how to change one of them.

## What the game does

`game/place/wardrobe.gd` turns an id of `game/data/novino/cast.json` into a figure. It tries four sources in this order, and `figure.source` says which one it used.

| Source | What it is |
| --- | --- |
| `humans` | The private library that `ATUM_HUMANS` names, if it is on this machine. Nothing of it is in this repository |
| `cast` | The public cast in `game/assets/cast`, described on this page |
| `walker` | The plain Rocketbox walkers that were used before |
| `mannequin` | Simple limbs, so that a tree without any assets can still fight |

A figure of the cast has the same skeleton as the plain walker: the same bone names, the same rest pose, facing +Z, unscaled, feet at the origin. Fights, gestures and motion
therefore need no change. It carries five more bones under the head, for two lids, two eyes and the jaw.

| File | What it does |
| --- | --- |
| `game/place/people/stock.gd` | Reads meshes and pictures once and shares them. Everybody has materials of their own |
| `game/place/people/life.gd` | Blinks, moves the eyes, and moves the jaw while the figure's parent is `talking`, as `actor.gd` says |
| `game/place/people/skin.gdshader` | Skin, lips, pores and eyes |
| `game/place/people/hair.gdshader`, `hair_far.gdshader` | Hair, blended up to 4.5 m away and cut out beyond. Both share `hair.gdshaderinc` |
| `game/place/people/cloth.gdshader` | Clothes, shoes and hands, with one of thirteen weaves for each part, prints, seams and hems |
| `game/place/people/light.gdshaderinc` | How skin, hair, eyes and cloth take light |

Three things are for whoever calls the wardrobe:

- `wardrobe.expect(ids)` reads people beside the game before they appear. Reading one takes about a tenth of a second, which would be a stutter in a fight. `dress()` already asks for
  the other heads of a role by itself, and `sandbox.gd` asks for the player, Nam, Linh and the guards while the town opens.
- `wardrobe.lit` is called with every new material, so that the owner of a town can bind its sky. `sandbox.gd` binds the town's own.
- `nth` in `dress(id, config, nth)` tells people of one role apart. Guards, riders, jocks and the like lend each other their heads (`ALIKE`). A named person always looks the same.

## Where they come from

Heads, clothes, hands and shoes start from 25 adults of the Microsoft Rocketbox Avatar Library (MIT). `game/assets/cast/CREDITS.md` has the licence and the exact revision. The method
was first written for *Veil* and *Atum World*, which belong to the same owner. No asset of theirs is used.

1. `tools/people/faces.py` mixes two heads into one and reshapes it by numbers for width, jaw, nose, lids and so on. It then paints one picture and one relief for it.
2. `tools/people/hair.py` lays strips of strands on the skull, along a direction that each style describes, and adds clipped sides, lashes and brows.
3. `tools/people/dress.py` cuts garments out of several avatars, joins them into one mesh with one picture, removes badges and old colours, and marks which part is shirt, tie, belt or sole.
4. `tools/people/weave.py` draws the thirteen weaves.

`tools/people/pack.py` writes the files and explains their format. Every file ends in `.bin`, because Godot would otherwise convert it or leave it out of an exported game.

## Building them again

This needs Python with numpy, scipy and Pillow, about 300 MB of space outside the repository, and no Godot.

```sh
work=/Volumes/NovinoBuild/people/work        # any folder that is not in the repository
art=game/assets/cast
python3 tools/people/fetch.py $work                     # downloads the avatars and shrinks their pictures
python3 tools/people/weave.py $art
python3 tools/people/hair.py $work $art strands         # the picture of the strands
python3 tools/people/dress.py $work $art rig            # both skeletons
python3 tools/people/dress.py $work $art                # all outfits. Name one to build only that: f_uniform
python3 tools/people/faces.py $work $art linh           # one head
python3 tools/people/hair.py $work $art linh            # always after the head and the outfit, because hair lies on both
```

To change somebody, edit their line in `PEOPLE` (`faces.py`) or their style in `MEN` and `WOMEN` (`hair.py`), run the last two commands for them, and look at the result:

```sh
sh tools/mac.sh draw OUT tests/look_people.gd -- --public --ids linh --shots near,face,side,full --at day,night
```

A new outfit needs a line in `OUTFITS` of `dress.py`, and one each in `OUTFITS` and `CUTS` of `wardrobe.gd`.

## What they cost

Measured on the MacBook with `tests/time_people.gd` (add `-- --plain` for the plain stand-ins), at 1920 x 1080 with 4x MSAA and one sun with a shadow. The numbers are what the whole frame
takes longer than the same frame without people.

| Scene | People of the cast | Each | Plain stand-ins | Each |
| --- | --- | --- | --- | --- |
| Close-up, one person at 1.5 m | 1.5 ms | 1.5 ms | 1.5 ms | 1.5 ms |
| Scene, three people at 2.5 m | 4.6 ms | 1.5 ms | 4.5 ms | 1.5 ms |
| Fight, sixteen people at 6 m | 6.3 ms | 0.39 ms | 3.4 ms | 0.21 ms |
| Crowd, twenty people at 15 m | 2.9 ms | 0.15 ms | 0.2 ms | 0.01 ms |
| Crowd, twenty people at 40 m | too small to measure | - | 2.3 ms | 0.12 ms |

Other programs were running on that machine (load 10 to 23 on 8 cores). An earlier run gave 3.4 ms for the close-up, and the two crowd rows differ by less than the noise. Read the table as
"about 1.5 to 3.5 ms for a face that fills the picture, about 0.4 ms in a fight, and little beyond 15 m", and measure again on a quiet machine before relying on it.

Dressing all twenty for the first time takes about 2 s, or 0.1 s each, because their files are read then. Once the files are in memory it takes 9 ms for all twenty. A scene or a fight should
therefore call `wardrobe.expect(ids)` a few seconds before new people appear, which reads the files beside the game.

## Pictures of all twenty

Each person by day and by night, before and after: faces [1](pictures/people/face_1.jpg) and [2](pictures/people/face_2.jpg), whole figures [1](pictures/people/full_1.jpg) and
[2](pictures/people/full_2.jpg). In the face sheets the background of the "before" pictures differs because the camera's exposure had less time to settle.

## What is not good enough yet

- All men have one body and all women another. Only the clothes and a little weight at the belly (`STOUT`) differ. Real differences in height and build need a second skeleton size,
  which fights and gestures would have to know.
- Cloth does not move by itself. Its folds are part of its shape and picture.
- There are no expressions and no lip shapes. The jaw opens and shuts with words.
- From less than about half a metre, the strips that hair is made of can be told apart at the fringe.
- Pictures are kept uncompressed on the graphics card, because an exported Godot cannot compress them. If all twenty people and fourteen outfits were in use at once, that would be about
  480 MB. A scene with five people uses roughly a quarter of it.
- The fringes of `student`, `vinuni_bro` and `nam` end in coarse points, more like a drawing than like hair.
- At night, away from lamps, people in the town are very dark. That depends on the town's light more than on the skin.
