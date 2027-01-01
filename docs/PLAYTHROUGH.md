# Last Bell at Ocean Park • controller run

The driver in [play_through.gd](../tests/play_through.gd) clicks New Game and Start, or Continue on a later leg. Escape and the Quit button ask the game to save and close. Each leg boots a new Godot process. The slot prefix is `user://test-through-`, including during startup. A mismatched `--expect` fails the leg.

The game advances on its own at 60 fixed frames per second. Time below means **minutes of play** (frames divided by 3,600). It includes films, menus during play, activity prompts, slow motion and retries. It excludes booting, title selection and time outside the game. Scheduled jumps of the story clock, such as the change to midnight, cost no extra minutes.

## What this exercises

- The town uses the built road network, walls and furniture. A grid search finds a route on foot. The driver presses WASD and the handbrake, steering towards a point ahead on the lanes. R is the normal return to the vehicle or road. F gets in and out. E uses an offer. J opens an acquired document.
- The fighter reads the shrinking counter and dodge indicators. It waits for the last half second of the wind-up, misses one cue in four on average and otherwise takes 15–18 frames to respond. The robot has its own seeded generator. It moves towards standing opponents and clicks to strike. It never checks their wind, damage or cooldowns.
- Headless runs use the driving part of the game. They retain the mission cast, vehicles, guards and street fights. They omit ambient drivers, parked traffic, crowds, weather rendering, world drawing and civilian and scooter skeleton poses. Fight animation still runs. These runs cannot establish how busy streets, graphics performance, camera framing, readability or human navigation and difficulty feel.
