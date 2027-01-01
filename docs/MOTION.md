# How people move

Feet that stay where they are put, wrists that a person could have, gestures that reach what they hold. The parts know nothing of the game. They take any skeleton with Godot's humanoid bone names and work on it after the clips.

| File in `game/place/` | What it does |
|---|---|
| `actor.gd` | One person of the cast. The contract is in `HOST_CONTRACTS.md`. |
| `feet.gd` | Legs. Holds the foot that carries, places the next one, keeps every shoe over the ground, bends the knees for it. |
| `wrists.gd` | Arms, hands and fingers. Reaches for a place with the palm, shapes the fingers, and limits every wrist last of all. |
| `gestures.gd` | The gestures as keyed poses, measured on the body and not on a bone, so both figures use the same table. |
| `astride.gd` | Somebody on a scooter: hips on the saddle, both palms on the grips, feet on the board, the left one on the road below 0.7 m/s. For the player, Nam, riders in missions and, borrowed from their company, people of the street. |
| `footwork.gd` | The same feet and wrists for the fighters of `fighter_host.gd`, as the last modifier of the skeleton. |
| `fences.gd` | School fences and garden walls stop walkers, vehicles and the camera. |
| `shoulder.gd` | The player on foot in the town: the dressed body and the camera over the shoulder. `main.parts.shoulder`. |

## The order inside one picture

The clip, then what a gesture does with back and hips, then the feet, the head, the arms, the fingers, and `wrists.limit()`. Nothing may turn a hand after that.

## Feet

- The recorded walk and run put the soles 2 to 3 cm under their own floor. That was the sinking. `Feet.sunk` lifts the hips by as much.
- `Feet.gait(clip, rig)` finds out once for each clip when a foot carries. While it does, heel or ball are held to one place in the world. The rest of the clip is only the swing.
- `feet.gd` reads the real sole of every pair of shoes once: the points that can touch a floor however the shoe is tilted, and a grid of how low it is along its length, arch and all. The heights come from those points and not from a line between heel and ball, so a high heel, a leather sole and a sneaker all stand on what they really have. The tip of a high heel is shorter than the grid is fine, so its rim is added to the grid (`_thin_heel`); before, it dipped 16 mm into the next stair. Flat shoes have no such tip, and nothing changes for them.
- While a foot carries, the very point of the sole that touches is held to its place in the world. When the weight rolls on to another point, that one is held where it was in the last picture.
- A foot that carries lies flat across, even where the clip tips it onto its side. Its toes lie on the ground while the heel comes up.
- Down a stair the foot first goes out over its place and then comes down, at 2.6 m/s at most. The hips begin to give before it lands. The other foot waits until it is down.
- After a cut (`reset()`, a jump in place) people stand at once as they stand, without a blend out of the last walk.
- The place of the next step is known in advance. A shoe that would lie half on a stair lands a little sooner or later. The heel may hang over an edge, and so may the toes on the way down, but the ball stands on the step and nothing goes into the next one.
- Standing, the feet stay until the body has left them by 11 cm or half a radian, and then follow one at a time. That is the small steps of a turn.
- The hips come down by up to `drop_most` when a leg would be too short, and follow a step in the floor in about a tenth of a second.

## Wrists

68 degrees to the palm or back, 30 to the side, 42 about its length are the most that `limit()` lets through, and it takes away gently before that. What a hand still has to turn goes to the forearm. The test allows 75, 35 and 60. The angles are those between forearm and hand, as the hand sees them.

`regrip()` is for a hand that a clip has closed round a bar. A bar does not mind which way round it is held, so the hand goes round it, lies a little aslant, and the elbow swings out, until the wrist is at ease. The bar stays where the clip has it.

**A tray** (`actor.serve()`) lies at `Gestures.TRAY` in the space of the figure, level, and both palms are flat under it. The gesture has `"carries"`, which lets it go on while somebody walks: other gestures without an end stop there. The fingers look inwards, as the forearms do. Straight ahead was more than a wrist has to the side, and hands and tray hung down for it.

## Gates and fences

`fences.gd` adds all 1003 stretches in `data/finish/grounds.json` to the same wall index as buildings. The book already leaves the gates open. The walker, pedestrians, guards and driver use their usual checks for walls. Traffic that follows a fixed lane needs the clearance of each turn too. We measure that once with the road network's parking checks. The shoulder camera and the separate physics world of a street fight also allow for the width of the piers.

`footing.standing()` looks for a place from which one can walk to a street, and paces off closed ground to find out. With the fences up it paced off a whole school yard first, about a second for each question. `data/novino/yards.json` therefore holds 1657 spots in the three large yards that surely have a way out, and `fences.yards()` gives them to the search as if they were streets. `tests/find_yards.gd` makes the file. Make it again when a fence or a gate of a school moves; `test_fences` fails if it is out of date. Places that the story's data names use `main.stands_at()`, which does not search at all when there is room, because `test_fences` walks out of all of them.

Vinschool uses the gate on plot 5. Brighton uses the gate on plot 9. At Brighton the bench is outside and the bag is inside. A player standing at the wrong side of the fence must walk through the opening before the fight starts. Old saves lack the `fenced` field. On the first restore we check that both the walker and the vehicle can reach a street and move a trapped one to open ground. The next save records the change.

    NOVINO_LIMIT=300 sh tools/mac.sh test tests/test_fences.gd -- --play --cheap
    sh tools/mac.sh draw OUT tests/look_fences.gd -- --play --middle --hour 16,21

## Fighters

`footwork.gd` changes nothing about when a blow lands. It keeps the hips at the height of the clip, except that they come down by up to 4.5 cm for a foot that would not reach, and by up to 15 in the shuffle. It leaves alone whoever lies, falls or is pushed about by physics.

**The height of the hips.** `fighting/` writes it in metres. The engine takes it as a share of the height at rest and multiplies by `motion_scale`, so all who fought stood 9 cm too low. `_shares()` in `fighter_host.gd` divides once by the height of the plain body, and each build has its own `motion_scale`: its hips are as high as its legs are long.

**A blow finds the height of the other.** The clips were written for two people of 1.8 m. Shoulders of the cast are up to 13 cm lower. `Footwork.height()` compares both, `_reach_for()` says by how many metres hand, elbow, bat or stick has to land lower or higher, and that is there at the contact and gone after the blow. The knees do two fifths of it, up to 4.5 cm, the trunk leans for the rest. Trunk, arms and what they hold turn as one, so grips and wrists stay as they were. Kicks and sweeps are not aimed, and a hit with `"aims": false` neither.

The baked clips had two faults that `tests/test_actor.gd -- --fight` shows on every picture of every clip:

- In most of them the shoes were in the floor, up to the ankles in the guards. All stand on it now.
- Seven clips with bat or broom bent a wrist beyond what a wrist can do: `bat_check`, `bat_heavy`, `bat_swing_l`, `bat_swing_r`, `stick_knock`, `stick_sweep`, `stick_thrust`. The worst was `bat_swing_r` with 167 degrees. After `regrip()` and `limit()` the worst of all is 66 to the palm, 29 to the side and 41 about its length.

The clips themselves are still as they were. Whoever writes them anew will find the same limits in the test. From 2.8 m/s on a fighter runs with the recorded run and not with the shuffle.

## Meals

`stool_eat` and `chair_eat` last one round of the crowd's own clip. `stool_pause` and `chair_pause` last three, and begin and end in the same pose as those, so `strangers.gd` can put them between two rounds and nothing has to be blended:
two blended arms would go through the table. `lies` in the gesture says from when to when the chopsticks or the glass lie on the table, and where. `actor.lays(place, share)` leaves the thing there and lets the fingers go. A hand on its way from the
table to the knee goes over from one frame of reference to the other with the keys `Lk` and `Rk`. `MEALS` in `strangers.gd` says how many rounds they eat and pause.

## Measuring and looking

    NOVINO_LIMIT=170 sh tools/mac.sh test tests/test_actor.gd -- --part 1/4      # player, my, duc, chu_hung, vinuni_bro
    NOVINO_LIMIT=170 sh tools/mac.sh test tests/test_actor.gd -- --part 2/4      # nam, chi, tu, bql_guard, villa_prefect
    NOVINO_LIMIT=170 sh tools/mac.sh test tests/test_actor.gd -- --part 3/4      # chu_tam, trang, long, varsity_jock, student
    NOVINO_LIMIT=170 sh tools/mac.sh test tests/test_actor.gd -- --part 4/4      # linh, khanh, co_lan, haiau_rider, adult_resident
    NOVINO_LIMIT=100 sh tools/mac.sh test tests/test_actor.gd -- --fight
    NOVINO_LIMIT=100 sh tools/mac.sh test tests/test_actor.gd -- --rig nam --only stairs,pull_up
    NOVINO_LIMIT=90  sh tools/mac.sh draw build/actor tests/look_actor.gd -- --only stand,walk --rig nam
    NOVINO_LIMIT=90  sh tools/mac.sh draw build/actor tests/look_actor.gd -- --only shoes --rig co_lan
    NOVINO_LIMIT=90  sh tools/mac.sh draw build/town tests/look_shoulder.gd -- --play --cheap

The four parts together are the whole cast. A part takes 40 to 50 s, and two may run at the same time: `sh tools/mac.sh sync` once, then `NOVINO_SYNCED=1` before each. Without `--part` all twenty run
one after the other, which takes about three minutes and needs `NOVINO_LIMIT=300`. `--only shoes` draws a run, stairs both ways and a side slope with the lens at the height of the shoes.

`tests/measure.gd` reads the soles from the skinned shoes and the wrists from where the joints are. It does not ask `feet.gd` or `wrists.gd`.
Measured on 31 December 2026, all twenty people, worst of all rows:

| | Most | Allowed |
|---|---|---|
| Lower sole over the floor, standing, walking, stopping, turning, kerb, slope | 3.7 mm | 10 mm |
| The same on stairs | 8.7 mm | 13 mm |
| Any sole under the floor | none: 0.9 mm of air at least | 10 mm |
| A foot that carries slides, on the level | 1.3 mm | 20 mm |
| The same on stairs and slopes | 8.8 mm | 20 mm |
| Wrist to the palm or back, to the side, about its length, every gesture | 61, 26, 34 degrees | 75, 35, 60 |
| The same in every clip of the fight | 66, 29, 41 degrees | 75, 35, 60 |
| A fighter who circles, closes in, backs off or jogs: slides | 1.2 mm | 20 mm |
| A whole turn on one foot, and a sprint that stops dead: slides | 13 and 1 mm | 35 mm |

One actor costs about 0.2 to 0.35 ms a picture on the MacBook. Feet and wrists of a fighter cost 0.14 ms, and up to 0.8 ms with a bat in both hands.

At other speeds and starts than those of the test (0.6 to 1.2 m/s on stairs of 16 by 32 cm) three walks in several hundred still have a bad picture: a shoe through an edge as it lands, or both feet up to 2 cm in the air when somebody hurries down at 1.2 m/s. Before, about every third walk on stairs had one, up to 9 cm deep.

`tests/look_shoulder.gd -- --play --cheap --short` draws only a walk, a wall behind the player and first person.

## What it does not do

- The two public figures have no eyelids, no eye bones and no mouth, so nobody blinks. `actor.gd` uses such bones or shapes where a figure has them.
- `actor.gd` does not know when somebody jumps. Whoever lets them jump sets `air`.
