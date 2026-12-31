# Light, sky, water and wet ground of the place

This page explains how a picture of Ocean Park gets its light, where the numbers are, and how to change them. The drawing itself is done by Atum World. Everything described here lies in this repository and adds to the engine without changing it.

## The camera: `game/place/rig.gd` and `game/data/look.json`

`rig.gd` extends Atum World's `lighting/light_rig.gd`. The engine works out how strong and what colour the sun, the sky and the haze are at a given hour. Our part then behaves like a camera that photographs that light:

- **White balance.** The colour of the light on a grey card is measured, and a share of it (`trust`) is taken out of the sun, the sky and the haze. Lamps keep their own colour. This is what removed the brown veil from the morning.
- **Exposure by the height of the sun.** `by_sun` in `look.json` is a table with one row for each height of the sun in degrees. Values between two rows are found on a straight line. The keys are explained in the file.
- **Exposure by the lamps near the eye.** On a lit street the camera stands at the value of the table. Where few lamps stand near, as on the dark beach, it opens by up to `night.dark_stop` in `data/furniture.json`. `furniture.gd` counts the lamps within 50 m.
- **The blue hour.** The engine's model of the air goes dark too soon after sunset. `dusk` puts back the blue that a camera sees until about 50 minutes after it, with a band of rose in the west.
- **The glow of the city** on the night sky (`city`), and what it throws on the ground (`night_fill`).
- **Moonlight**, only when there is no sun. It has shadows on the full level.
- **A last curve** on the finished picture (`curve`, `low`, `high`), drawn into a small table that Godot applies to every pixel.

## The mirror: `game/place/mirror.gd`

The town is drawn a second time from under the water, at half of the lines, and water reads that picture where a ripple throws the eye. It runs only on the full level, and only while water or a wet street is before the camera. The nearest water within 60 m has it. When it rains, the streets have it.

- `water.gdshader` replaces the engine's `lagoon/still.gdshader`. It adds the mirror, the path of the sun and the moon on the ripples, and shows no net of sunlight on the bed at night.
- Water without the mirror, and all water on the lighter levels, shows the colour of the sky over the horizon and overhead instead. It has no lamps in it.
- `shore.gdshader` replaces `lagoon/strand.gdshader`: trodden sand that becomes washed, wet sand with a thin film and a line of shells.
- Wet streets keep the engine's own paving shader. `mirror.wet_street()` puts a few lines into its text when the game starts. If the engine's text changes so that they no longer fit, a warning is printed and the street stays as the engine draws it.

## Lamps: `game/place/halo.gdshader`

Each lamp has a soft glow in the damp air round it. It is stronger in rain. The strength is `night.halo` in `data/furniture.json`.

## Looking at it

`tests/look_place.gd` always draws from the thirteen cameras in `tests/place_views.json`.

```sh
sh tools/mac.sh draw OUT tests/look_place.gd -- --only s1-plaza,lagoon-pier
sh tools/mac.sh draw OUT tests/look_place.gd -- --only s1-plaza --set "look.trust=0.6/look.trust=0.9,look.curve=0.3"
sh tools/mac.sh draw OUT tests/look_place.gd -- --pace --middle
```

The second line tries two gradings without changing a file. The third prints frame times.

## Light of the shops: `game/place/spill.gdshader`

This is the engine's `fronts/spill.gdshader`, reaching a little more than twice as far. In the Old Village, where no street lamp stands, the open shops are the only light in the alley.

## What costs what

- Every level has the white balance, the exposure table, the blue hour, the city glow, the moonlight, the new water and shore, the lamp glow and the longer shop light.
- Only the full level has the mirror, the shadows of the moon and the second contact shade (`finish.depth = "both"`).

## What Atum World should take over

Nothing in Atum World was changed. These parts are useful for every place and would be better in the engine:

1. **White balance and the exposure table** in `lighting/light_rig.gd`. Today each game has to extend the class to photograph its light.
2. **Twilight.** Between 6 and 14 degrees under the horizon the model's sky is much darker than on a photograph. `dusk` in `look.json` covers that up, a better model would remove the need.
3. **The level mirror** (`mirror.gd`, `mirror.gdshaderinc`), and one line in `paving/laid.gdshader` that reads it. Putting text into that shader at start works, but it breaks when the shader changes.
4. **Moonlight as a real light with shadows.** The engine has a moon in the sky but nothing it shines on.
5. **The ripples' path of sun and moon** in `lagoon/still.gdshader`, and no net of sunlight on the bed at night.
6. **The reach of `fronts/spill.gdshader`** as a number of the material instead of a constant.

## Frame times

MacBook Air M2, window 2560 × 1440 as the player gets it, mean of 90 frames in milliseconds. "Before" is commit `c497b0d`. Other work ran on the same machine, so differences under about 3 ms say nothing. The higher figures come from a busier hour.

| Level | Place | Before | After |
|---|---|---|---|
| full | S1 plaza 7:20 | 49.2 to 52.4 | 50.8 to 52.0 |
| full | Vincom 18:10 | 22.5 to 23.9 | 25.1 to 25.6 |
| full | Lagoon pier 19:50 | 21.5 to 23.3 | about 30 |
| `--middle` | S1 plaza | 65.9 | 67.5 |
| `--middle` | Vincom | 38.5 | 40.6 |
| `--middle` | Lagoon pier | 36.6 | 39.0 |
| `--cheap` | S1 plaza | 38.4 to 46.9 | 37.7 to 47.5 |
| `--cheap` | Vincom | 25.0 to 34.7 | 26.8 to 34.4 |
| `--cheap` | Lagoon pier | 25.6 to 28.6 | 28.5 to 34.1 |

At the pier the parts were also timed against each other in one run: the mirror costs about 7 ms, the shadows of the moon about 1 ms. The mirror's cost is the number of things it draws. Halving its lines again saved almost nothing.

The S1 plaza is slow on every level, and was before. `--middle` is slower than full, because it draws more lines (0.75 of the window against 0.5). Neither belongs to this work, and both should be looked at.
