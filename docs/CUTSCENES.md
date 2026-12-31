# How the cutscenes are played

The words, the shots, the camera and the timing are Neon's, in `story/cutscenes.json` and the `story/dialogues_*.json` files. Nothing in the game changes a
line. Three files turn them into a picture:

| File | What it holds |
|---|---|
| `game/data/novino/stages.json` | For each of the 39 anchors, where in the town a scene stands (`stage`: x, z, yaw) and where a fight has room (`fight`: x, z, radius). Made by `tests/find_stages.gd`. |
| `game/data/novino/staging.json` | For each shot, `"<cutscene>/<shot>"`: the props that stand there (`sets`) and who does what when (`beats`: `[second, what, who, …]`). |
| `game/place/scenes.gd` | Reads both and Neon's shot, puts everything into town coordinates, and gives it to Atum World's `staging/cinema.gd`. |

`game/place/things.gd` makes the props (cupcake, polaroid, cones, standee, stage screen, foam and so on) and `game/place/actor.gd` the people.

## Rules

- A line stays on screen for Neon's seconds. If nobody could read it in that time, it stays longer (0.9 s and 0.05 s for each letter of the longer language) and
  every later beat of the shot moves with it.
- The scene's own hour is set while it plays. A scene moves the story clock to its hour, except the two scenes of being caught.
- Esc twice skips a scene. A skipped scene counts as seen.

## Where a scene plays

The script and the mission steps disagreed in a few places about what comes first. The words won and the steps were moved round them. See `ORDER` in
`game/place/story.gd`.
