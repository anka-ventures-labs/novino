# How people move

Feet that stay where they are put, wrists that a person could have, gestures that reach what they hold. The parts know nothing of the game. They take any skeleton with Godot's humanoid bone names and work on it after the clips.

| File in `game/place/` | What it does |
|---|---|
| `actor.gd` | One person of the cast. The contract is in `HOST_CONTRACTS.md`. |
| `feet.gd` | Legs. Holds the foot that carries, places the next one, keeps every shoe over the ground, bends the knees for it. |
| `wrists.gd` | Arms, hands and fingers. Reaches for a place with the palm, shapes the fingers, and limits every wrist last of all. |
| `gestures.gd` | The 36 gestures as keyed poses, measured on the body and not on a bone, so both figures use the same table. |
| `shoulder.gd` | The player on foot in the town: the dressed body and the camera over the shoulder. `main.parts.shoulder`. |

## The order inside one picture

The clip, then what a gesture does with back and hips, then the feet, the head, the arms, the fingers, and `wrists.limit()`. Nothing may turn a hand after that.

## Feet

- The recorded walk and run put the soles 2 to 3 cm under their own floor. That was the sinking. `Feet.sunk` lifts the hips by as much.
- `Feet.gait(clip, rig)` finds out once for each clip when a foot carries. While it does, heel or ball are held to one place in the world. The rest of the clip is only the swing.
- The place of the next step is known in advance. A shoe that would lie half on a stair lands a little sooner or later. The heel may hang over an edge, and so may the toes on the way down, but nothing goes into the next step.
- Standing, the feet stay until the body has left them by 11 cm or half a radian, and then follow one at a time. That is the small steps of a turn.
- The hips come down by up to `drop_most` when a leg would be too short, and follow a step in the floor in about a tenth of a second.

## Wrists

68 degrees to the palm or back, 30 to the side, 42 about its length are the most that `limit()` lets through, and it takes away gently before that. What a hand still has to turn goes to the forearm. The test allows 75, 35 and 60.

## Measuring and looking

    NOVINO_LIMIT=100 sh tools/mac.sh test tests/test_actor.gd
    NOVINO_LIMIT=100 sh tools/mac.sh test tests/test_actor.gd -- --rig nam --only stairs,pull_up
    NOVINO_LIMIT=90  sh tools/mac.sh draw build/actor tests/look_actor.gd -- --only stand,walk --rig nam
    NOVINO_LIMIT=90  sh tools/mac.sh draw build/town tests/look_shoulder.gd -- --play --cheap

`tests/measure.gd` reads the soles from the skinned shoes and the wrists from where the joints are. It does not ask `feet.gd` or `wrists.gd`.
Measured on 31 December 2026, both figures, worst of all rows:

| | Most | Allowed |
|---|---|---|
| Lower sole over the floor, standing, walking, stopping, turning, kerb, slope | 9.1 mm | 10 mm |
| The same on stairs | 11.8 mm | 13 mm |
| Any sole under the floor | 7.8 mm | 10 mm |
| A foot that carries slides, on the level | 4.9 mm | 20 mm |
| The same on stairs and slopes | 17.5 mm | 20 mm |
| Wrist to the palm or back, to the side, about its length | 61, 33, 34 degrees | 75, 35, 60 |

One actor costs about 0.2 to 0.35 ms a picture on the MacBook.

## What it does not do

- The two public figures have no eyelids, no eye bones and no mouth, so nobody blinks. `actor.gd` uses such bones or shapes where a figure has them.
- `actor.gd` does not know when somebody jumps. Whoever lets them jump sets `air`.
