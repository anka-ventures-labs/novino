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

## Cuts inside a shot

Neon's script has one camera for a whole shot, and a shot lasts 10 to 37 seconds. Seen in motion that was one take from far away: nobody saw who spoke, and no face
answered. So `staging.json` may cut a shot. The words, their order, the length of the shot and the facts stay Neon's, and the first picture shows the place as
Neon framed it where that carries the story. `game/place/lens.gd` films the cuts and holds the light on the faces.

- **When** (`cuts[].at`, the time of every beat, `go_at`, `insert_at`): a number is a second of the script. A string goes with the words, whatever their length: `"1"` is where the
  second line begins, `"1+0.8"` that many seconds later, `"1%70"` when so much of it is over, `"1%70-0.3"` a little before, `"end-2"` before the end.
- **What**: `"on": "linh"` films a face and needs no coordinates. `"size"` is `eyes`, `close`, `chest`, `waist`, `knees`, `full` or metres between the black bars. `"to"` says who is looked at, and whoever
  would stand between is out of the picture. `"over": "player"` keeps that shoulder in the foreground. Two names are a shot of both. `"cam": {"from", "to", "fov", "dolly", "then"}` is a camera of its own in the frame of the stage.
- **How it moves**: `push`, `slide`, `rise` in metres from the first to the last picture, `follow` goes along with somebody. Five centimetres are enough for a face.
- **The line between two people**: every `on` stays on the camera side (+Z) of the stage, so nobody changes sides. A negative `turn` crosses over on purpose.
- **Light**: a key light from where the face looks and a weaker one from behind, on the layer that only people wear (`1 << 21`), so no wall shows it. `light`, `rim`, `warm`, `exposure` correct it for a cut or a shot.
- **Light by night**: before Vincom about two hundred lamps burn, and some twenty of them reach a face. In a close picture every strand of hair asks each of them, which took 10 to 24 ms. So in scenes
  before 06:00 and after 18:00 the cast stands on a layer of its own (`CAST`), only the three lamps that give most light it, and the two film lights give back what the others gave. Streets, walls and
  cars keep all lamps. The hair throws no shadow of its own then (5 to 8 ms); the head does. Whoever changes the layers of something drawn or the mask of a lamp uses `moves()` and `_mask()` of
  `lens.gd`: changed while it is seen, the engine keeps a link to a lamp that is gone, and crashes.

More beats: `is` (somebody is already seated, or has the arms crossed, when the picture begins), `walk`, `stand`, `face`, `fly` (a thing goes through the air from hand to hand), `wears` (glasses).

What people ride, and what the script names:

- `[t, "ride", who, "evo", {…}]` seats somebody on a thing of the shot, or at a place of its own `[x, y, z, yaw]`. With `"in": 1.1` they get on in that many seconds, without it they sit there from the start.
  `"pillion"` is behind the one who rides, `"as": "buggy"` is the seat of the guards' buggy, `"perch"` the edge of a saddle, `"lean"` a back against a wall, a pillar or a car. Whoever rides keeps talking, gesturing and holding things.
  `"helmet": {"color", "visor": true}` puts a helmet on. When the vehicle is moved with `drive`, whoever sits on it goes along. `gets_off` ends it, and a cut to the next shot does too.
- `[t, "visor", who, 1.0, 0.42]` lifts the visor of that helmet within 0.42 s. The gesture `lift_visor` belongs to it.
- `[t, "blow"]` sounds the whistle (made in `things.gd`, `shrill()`), with the gesture `whistle`. `twirl` spins what somebody holds.
- `"cast"` of a shot brings people whom the script counts and does not name, such as the other three riders of "six scooters". They need a place in `put`.
- `"lamp"` of a vehicle is `true` or how bright it is. A full beam burns out what stands 1.5 m before it.

`"parts"` gives each line of a shot a place of its own, as in the three farewells of the epilogue. `"insert_cam"` and `"insert_for"` move and lengthen Neon's insert.

Whoever listens shifts the weight or nods now and then (`_listens()`), and the town goes on behind them: cars stop before the scene and passers-by go round it (`_goes_on()`, `life.gd`).

A talk of a mission needs no staging (`"talk/<id>"` may add people, things and beats for each line). `_covers()` in `scenes.gd` cuts it by the same rules: first both of them, then whoever speaks, now over a shoulder and now alone, and in a line of more than 5.5 s whoever has to listen. Its camera looks for a place without a wall behind it.

To watch a scene:

    sh tools/mac.sh draw OUT tests/look_scenes.gd --fixed-fps 30 -- --play --middle --strip 10 --scenes act1_start
    python3 tests/strips.py OUT --film

How long the pictures take, and what the two lights of `lens.gd` are of it, by turns in one run:

    sh tools/mac.sh draw OUT tests/pace_scenes.gd --fixed-fps 15 -- --play --middle --shots visor_flip_challenge,vf9_steam_invoice

With `--whole` it only times, to compare two checkouts. With `--hold` each cut stands still in its middle. `--without lights,blur,people,hair,shadows,things,town,life` says what each of these costs.
`--times 4` plays each scene four times and takes the fastest of each picture. `--beside` alternates with one fixed view from above and says how many times as long the film takes: on a MacBook that
others use as well, only that can be compared from one run to the next.
`--hold --pictures` also keeps each cut at full size with and without the thing in question, because the eye decides what may go.

### What a picture takes

MacBook Air M2, `--middle`, 2560 × 1440 drawn at 0.50, 2027-01-02, private cast with the hair painted hair by hair. "Before" is one camera for the whole shot and the hair of that time.
The machine was busy, so these are **reckoned, not timed**: how many times as long as the fixed view each shot took (two plays of each version by turns), times what that view takes on a quiet machine.
For the six shots timed on a quiet machine the same morning that is good to about 2 ms, for the others to about 4. The two shots at the gate were played once in each version.

| Shot | Before | Now | Shot | Before | Now |
|---|---|---|---|---|---|
| `birthday_cupcake` | 24 | 26 | `vf9_steam_invoice` | 31 | 33 |
| `plaza_evo_handoff` | 31 | 29 | `khanh_villa_panic` | 32 | 29 |
| `vf8_foam_trap` | 36 | 32 | `alley_hand_wrap_dolly` | 23 | 22 |
| `probation_stamp_title` | 28 | 34 | `ally_sendoff` | 30 | 25 |
| `gate_two_shot` | 35 | 34 | `pier_standoff_a` | 22 | 27 |
| `cctv_slip_insert` | 27 | 31 | `hdmi_projector_fireworks` | 22 | 24 |
| `duc_confession` | 31 | 31 | `pier_standoff_b` | 22 | 28 |
| `purple_stamp_and_buggy` | 30 | 31 | `pull_up_and_open_gates` | 27 | 27 |
| `scooter_crescent_roll` | 32 | 33 | `backstage_deal_and_chi` | 22 | 23 |
| `visor_flip_challenge` | 25 | **34** | `graduation_polaroid` | 23 | 24 |
| `keys_and_fistbump` | 31 | **39** | `township_vignettes` | 16 | 19 |
| `technopark_skyline_push` | 20 | 21 | `ocp23_bus_east_hook` | 32 | 31 |
| `colonnade_confrontation` | 27 | 29 | `bql_desk_lecture` | 28 | 27 |
| `arches_reverse_shots` | 29 | 33 | `whiteboard_wipe` | 26 | 28 |

`technopark_skyline_push` now is from the quiet scan of that morning, because its fixed view swings too much. With the public cast every shot stays at 33 ms or less (the longest: `colonnade_confrontation` 33, `scooter_crescent_roll` 32, `visor_flip_challenge` 32, `keys_and_fistbump` 31).

What is left in the two shots above 33 ms is the hair of faces that fill the picture, a third of it in the closest cuts. The two film lights are a few ms, and the lamps on people no more than the noise.
Two savings were drawn and refused: **coarser hair** (`strips0.6`) thins the fringe of a face from the front, and behind a blurred shoulder it changes nothing, so nothing is saved there either.
**Switching the spared lamps off** altogether (3 to 13 ms) leaves dark bands on the ground.

To ask without drawing whether whoever speaks can be seen, whether a camera stands in a wall or in a head, and whether a scene can be skipped at every moment:

    sh tools/mac.sh test tests/test_scenes.gd [-- --all] [--scenes act1_end] [--play --cheap]

## What a viewer sees in each shot

Written down while watching all 28 shots from the first to the last picture on 2027-01-02. "Before" is one camera for the whole shot.

| Shot | Before | Now |
|---|---|---|
| `birthday_cupcake` | The cupcake low in the picture, the note and the money unreadable, no visible breath at the candle | His face by candle light, the note and the two bills large enough to read, the breath and the flame that goes out |
| `plaza_evo_handoff` | Two small people in profile in the dark | Phong hops on the Evo. Nam jogs up with a microphone stand and climbs on behind him with his last words |
| `vf8_foam_trap` | The foam small, Khánh and Đức blurred far away, Hùng standing about from the first second | First the trap and the splash on the car. The camera comes up from Đức's orange shoes. Hùng rolls in on his buggy, blows the whistle as he comes, gets off and calls Unit Four on the radio |
| `probation_stamp_title` | Phong from behind, stamp and notice out of sight | The stamp comes down on the paper, his face answers, then the title |
| `gate_two_shot` | One wide picture for 21 s | Phong comes folding the notice, Linh leans on a pillar. Then each face with its words |
| `cctv_slip_insert` | Linh from behind, and gone before her joke | The slip, her face as she says it, his as he hears it |
| `duc_confession` | Đức stands up while he surrenders, Nam never seen | He sits out of breath against the fence with both hands up, and Nam shakes his head at the end, alone in the picture |
| `purple_stamp_and_buggy` | Đức up and down and up, no Hùng, no buggy | The stamp on the flyer. Nam points, and the camera whips to the buggy, in which Hùng comes and whistles |
| `scooter_crescent_roll` | Two people cover what happens, the poster a blank board | Six scooters roll in as a crescent with their lamps on. Tú peels the poster off the stand and tosses it on the bars of Phong's Evo. Then Nam's face |
| `visor_flip_challenge` | Phong's answer outside the picture | Tú lifts his visor with his first words, and from then on his face is seen and lit. He and Phong in turn |
| `keys_and_fistbump` | Keys, throw and bump too small to see | Tú sits on the edge of his saddle. The keys held up, in the air, caught, the sticker of the crew after them, and the bump of the two fists |
| `technopark_skyline_push` | Three black backs | Chi spins the bat and speaks of Vincom, and the towers across the lake are seen when Chi names them and points at them with the bat. Their faces, then the towers again |
| `colonnade_confrontation`, `arches_reverse_shots` | One far picture, backs, no glasses on Long | Long leans on the white VF 9, Phong plucks his glasses off, and each line has its face |
| `vf9_steam_invoice` | 36 s from one place, profiles | The red star of TechnoPark over the stalled car, the steam, the folder, the invoice, and who understands it when |
| `khanh_villa_panic` | One far picture | Khánh's panic from near |
| `alley_hand_wrap_dolly` | Five in a row, Tám wraps his own hand | Tám wraps Phong's fist, and everybody who came has a picture |
| `ally_sendoff` | The row again | One face for each goodbye |
| `pier_standoff_a`, `hdmi_projector_fireworks` | All of them small before the screen for 30 s, the rip of the notice invisible | Faces, the invoice in Phong's hand, the big screen, the notice in two halves, Khánh on the radio, the fireworks |
| `pier_standoff_b`, `pull_up_and_open_gates` | Phong hangs on a bar, which "pull up" does not mean | He has the invoice in his hand, holds out the other and pulls Khánh to his feet |
| `backstage_deal_and_chi` | One take of 36 s with three small people. Chi stands there from the start, so her joke is no surprise | The invoice, the transfer slip and the keys, both faces. Chi walks in on her own line |
| `graduation_polaroid` | Trang at the edge, a pole behind his head | The photographer, then what her camera sees, and the photograph is that picture |
| `township_vignettes` | Three people before the same dark shack, Cô Lan wipes the air | Each at home: she polishes her car at the school, Hùng drinks his tea beside the buggy, Tám looks at the gloves and the class photo |
| `ocp23_bus_east_hook` | Small, with a pole between them and a long empty end | The bus arrives behind them, the ticket, both faces, the bump, and the bus leaves |
| `bql_desk_lecture` | "Sit down", and both stand | Hùng pours the iced tea, both sit over it, and he gives the helmet back |
| `whiteboard_wipe` | Two backs | Words vanish under the eraser, and Cô Lan's face says that she is not that angry |

### What the films do not show

The script was gone through once more, shot by shot, for what it names. What is still missing, and why:

- `vf9_steam_invoice`: the trunk of the VF 9 does not open. The model has one body and four wheels, and no lid that could turn. Long hands the folder over beside the car.
- The wristbands in Nam's bag (`alley_hand_wrap_dolly`) are talked about and stay in the bag.
- The star of TechnoPark is gold on the photographs of the real tower. The script calls it red twice, so it is red in the game (`game/data/novino/porches.json`, `instead`), also outside the films.
- The endings with fireworks close on backs. Whoever watches fireworks looks at them.

### Talks in missions

Watched as well, at three pictures a second: the meeting with Tám (M1), the court (M4), Chi and the bat, Trang's card, Tám's Wing Chun lesson, and the guard in the lobby (M10).
Their cuts come from `_covers()`. What is done in them stands under `"talk/<id>"`: Chi throws the bat, Đức's friends close in, the card changes hands, Tám throws one punch at "One-inch Punch".
Seen alone with `tests/look_scenes.gd`, the M10 talk shows two guards in one place. In the mission there is one, because `lobby.gd` sends its own away in that step. The light in the lobby needs nothing.
Where the sun already shines in a face, the film light of a talk is down to a third (`_light()` in `lens.gd`). The staged scenes keep what their cuts say.
