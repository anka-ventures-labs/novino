# How the cutscenes are played

The words, the shots, the camera and the timing are Neon's, in `story/cutscenes.json` and the `story/dialogues_*.json` files. Nothing in the game changes a
line. Three files turn them into a picture:

| File | What it holds |
|---|---|
| `game/data/novino/stages.json` | For each of the 39 anchors, where in the town a scene stands (`stage`: x, z, yaw) and where a fight has room (`fight`: x, z, radius). Where people would be filmed through something on that spot, `talk` names another for talks alone (x, z, yaw). Made by `tests/find_stages.gd`. |
| `game/data/novino/staging.json` | For each shot, `"<cutscene>/<shot>"`: the props that stand there (`sets`) and who does what when (`beats`: `[second, what, who, …]`). `mood` is one of them: see `docs/PEOPLE.md`. |
| `game/place/scenes.gd` | Reads both and Neon's shot, puts everything into town coordinates, and gives it to Atum World's `staging/cinema.gd`. |

`game/place/things.gd` makes the props (cupcake, polaroid, cones, standee, stage screen, foam and so on) and `game/place/actor.gd` the people.

## Rules

- A line stays on screen for Neon's seconds. If nobody could read it in that time, it stays longer (0.9 s and 0.05 s for each letter of the longer language) and
  every later beat of the shot moves with it.
- The scene's own hour is set while it plays. A scene moves the story clock to its hour, except the two scenes of being caught.
- Esc twice skips a scene. A skipped scene counts as seen.

## Where a scene plays

The script and the mission steps disagreed in a few places about what comes first. The words won and the scene plays where they fit. `AFTER`, `NOT_AT_END` and
`AT_START` in `game/place/story.gd` hold this; `story/missions.json` is unchanged.

| Scene | `missions.json` says | It plays | Because |
|---|---|---|---|
| `open_eighteen`, first two shots / last two | before the ride to school | before / on arriving at the gate | the last two shots happen at the gate |
| `m1_chu_tam_meet` | not named | on reaching the shack in M1 | Chú Tám hides the player from the buggy there |
| `m4_duc_showdown` | not named | on walking onto the court | it ends in "show the birthday kid off the court" |
| `act1_end` | after the flyer was read | after Đức is beaten, before the flyer | Phong asks there what the flyer is |
| `act3_end` | after the invoice was read | when the trunk opens | Long hands over the folder there |
| `act4_start` | at the start of M13 | at the start of M14 | Nam already has the wristbands of M13 in his bag |
| `act4_end_*`, first shot | with the ending | on reaching the pier, before the choice | the choice comes from what is said there |
| `busted_*` | not named | before the card with the fine | |

## Moving somebody for one shot

Neon's script decides who stands where. When a person hides another from the camera, `game/data/novino/staging.json` may correct it for that one shot:

- `"put": {"nam": [x, y, z, yaw]}` replaces where a person stands. Only people whom the script already places in the shot can be moved.
- `"go": {"chu_hung": [x, y, z]}` replaces where a person walks to.
- `"sharp": true` switches off the blur of the background, for shots in which the background carries the story, such as the invoice on the big screen.
- `"key": [x, y, z, strength]` puts a reflector into the shot, in the frame of its stage, for faces that stand in the shade. Night scenes have a weak one beside the lens anyway, which this one
  replaces.

The finale is played on the round pier of `game/place/pier.gd`. Its middle is at (930.6, 118); the anchors `lagoon_pier` and `lagoon_dusk_pier` stand on its planks.
