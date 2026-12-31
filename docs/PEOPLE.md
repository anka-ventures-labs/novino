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

COST_TABLE

## What is not good enough yet

- All men have one body and all women another. Only the clothes and a little weight at the belly (`STOUT`) differ. Real differences in height and build need a second skeleton size,
  which fights and gestures would have to know.
- Cloth does not move by itself. Its folds are part of its shape and picture.
- There are no expressions and no lip shapes. The jaw opens and shuts with words.
- From less than about half a metre, the strips that hair is made of can be told apart at the fringe.
- Pictures are kept uncompressed on the graphics card, because an exported Godot cannot compress them. If all twenty people and fourteen outfits were in use at once, that would be about
  480 MB. A scene with five people uses roughly a quarter of it.
