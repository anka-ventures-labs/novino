# Last Bell at Ocean Park • controller run

The driver in [play_through.gd](../tests/play_through.gd) clicks New Game and Start, or Continue on a later leg. Escape and the Quit button ask the game to save and close. Each leg boots a new Godot process. The slot prefix is `user://test-through-`, including during startup. A mismatched `--expect` fails the leg.

The game advances on its own at 60 fixed frames per second. Time below means **minutes of play** (frames divided by 3,600). It includes films, menus during play, activity prompts, slow motion and retries. It excludes booting, title selection and time outside the game. Scheduled jumps of the story clock, such as the change to midnight, cost no extra minutes.

## What this exercises

- The town uses the built road network, walls and furniture. A grid search finds a route on foot. The driver presses WASD and the handbrake, steering towards a point ahead on the lanes. R is the normal return to the vehicle or road. F gets in and out. E uses an offer. J opens an acquired document.
- The fighter reads the shrinking counter and dodge indicators. It waits for the last half second of the wind-up, misses one cue in four on average and otherwise takes 15–18 frames to respond. The robot has its own seeded generator. It moves towards standing opponents and clicks to strike. It never checks their wind, damage or cooldowns.
- Headless runs use the driving part of the game. They retain the mission cast, vehicles, guards and street fights. They omit ambient drivers, parked traffic, crowds, weather rendering, world drawing and civilian and scooter skeleton poses. Fight animation still runs. These runs cannot establish how busy streets, graphics performance, camera framing, readability or human navigation and difficulty feel.

## Reproduce on the MacBook

Choose an unused slot name in place of `schoolday`. Start at school and keep that name for all twelve commands. Use one command at a time so a slow shared machine has a separate 560-second budget per process. The first two lines configure and sync this checkout. Re-sync after changing the code.

```sh
export NOVINO_ATUM_LOCAL=/Volumes/NovinoBuild/atum-batch
sh tools/mac.sh sync
export NOVINO_SYNCED=1
sh tools/play_through.sh schoolday school
sh tools/play_through.sh schoolday court
sh tools/play_through.sh schoolday van
sh tools/play_through.sh schoolday race
sh tools/play_through.sh schoolday chase
sh tools/play_through.sh schoolday bands
sh tools/play_through.sh schoolday decoy
sh tools/play_through.sh schoolday tea
sh tools/play_through.sh schoolday beach
sh tools/play_through.sh schoolday broadcast
sh tools/play_through.sh schoolday pier_clean
sh tools/play_through.sh schoolday deal
```

The bands leg also presses F5 before the bridge. The extra decoy leg starts there. The tea leg presses F9 after Continue to return to that same point. The beach leg replaces the hand save before the pier. The last two legs use F9 to play the other endings. Only the three extra legs use Escape to skip films. A `SAVE` line means the robot is requesting Quit. The next process checks the expected step. A `FREE` line requires the chosen ending fact, the finale, the bus, the free-roam unlock and movement in response to keys.

## Findings

- At Hải Đăng the road graph cut through a hedge. The scooter threw its riders at the same turn even without traffic. Turns now follow the planted island before the road network is indexed.
- Sandbox startup overrode the requested save path before reading Continue. An explicitly chosen slot now survives startup. The default player slot stays the same.
- The banner and scooter counts survived a reload but their identities did not. The game now stores each one. For an old save only the count is available, so the first items are treated as done as before.
- A parked vehicle could close the return lane as the midnight loop was being built. The last two gates overlapped and the short course gave a false win. The game now lays out the loop and the van route before the player parks. Ordinary collisions remain active. A regression test parks a van by the finish.
- The lake marker sent a player on foot away from the VF 7. It now points to the vehicle until boarding. The bridge originally pointed only to Hùng. The existing marker system now also shows Tú using his existing localized name. The decoy plan survives a reload.
- Continue midway through the escort left the player in an empty van and restaged the load at the village. The van now retains its identity and cargo condition. A development run resumed with 12.94% remaining, went around the patrol car and delivered the speakers.
- No fight, race, pursuit or damage values changed. Two early escort attempts lost the cargo on collisions. The driver now slows down around vehicles and steers past them.
