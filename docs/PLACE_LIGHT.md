# Light, sky, water and wet ground of the place

This page explains how a picture of Ocean Park gets its light, where the numbers are, and how to change them. The drawing itself is done by Atum World. Everything described here lies in this repository and adds to the engine without changing it.

## The camera: `game/place/rig.gd` and `game/data/look.json`

`rig.gd` extends Atum World's `lighting/light_rig.gd`. The engine works out how strong and what colour the sun, the sky and the haze are at a given hour. Our part then behaves like a camera that photographs that light:

- **White balance.** The colour of the light on a grey card is measured, and a share of it (`trust`) is taken out of the sun, the sky and the haze. Lamps keep their own colour. This is what removed the brown veil from the morning.
- **Exposure by the height of the sun.** `by_sun` in `look.json` is a table with one row for each height of the sun in degrees. Values between two rows are found on a straight line. The keys are explained in the file.
- **Exposure by the lamps near the eye.** On a lit street the camera stands at the value of the table. Where few lamps stand near, as on the dark beach, it opens by up to `night.dark_stop` in `data/furniture.json`. `furniture.gd` counts the lamps within 50 m.
- **The blue hour.** The engine's model of the air goes dark too soon after sunset. `dusk` puts back the blue that a camera sees until about 50 minutes after it, with a band of rose in the west.
- **The glow of the city** on the night sky (`city`), and what it throws on the ground (`night_fill`).
- **Moonlight with shadows**, only when there is no sun.
- **A last curve** on the finished picture (`curve`, `low`, `high`), drawn into a small table that Godot applies to every pixel.

## The mirror: `game/place/mirror.gd`

The town is drawn a second time from under the water, at half of the lines, and water reads that picture where a ripple throws the eye. It runs only on the full level, and only while water or a wet street is before the camera. The nearest water within 60 m has it. When it rains, the streets have it.

- `water.gdshader` replaces the engine's `lagoon/still.gdshader`. It adds the mirror, the path of the sun and the moon on the ripples, and shows no net of sunlight on the bed at night.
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
