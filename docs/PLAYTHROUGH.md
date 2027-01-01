# Last Bell at Ocean Park • controller run

**Completed on the MacBook, 1 January 2027.** Godot 4.7.2, public cast, Atum World 129305e5. The `proof2` slot ran the build at 4eaf097 from New Game to free roam with the radio route and broadcast ending. The 42 steps and epilogue took **96 minutes 45 seconds** (348,302 frames). All 40 films and filmed conversations on that path ran without a skip. The game returned control after the bus. The decoy, pier duel and deal also passed from in-game saves.

No step needed a second attempt in this measured run. **Three road recoveries** used the normal R key during the approach to the loading bay in M7, the escape in M13 and the departure from the village in M15. The M15 van finished with its load intact. The robot also used R on foot to return to its own vehicle. Precise map coordinates, road geometry, live interaction positions, opponent locations and frame timing give it advantages a human player lacks. It sends only input events once the game has started.

The driver in [play_through.gd](../tests/play_through.gd) clicks New Game and Start, or Continue on a later leg. Escape and the Quit button ask the game to save and close. Each leg boots a new Godot process. The slot prefix is `user://test-through-`, including during startup. A mismatched `--expect` fails the leg.

The game advances on its own at 60 fixed frames per second. Time below means **minutes of play** (frames divided by 3,600). It includes films, menus during play, activity prompts, slow motion and retries. It excludes booting, title selection and time outside the game. Scheduled jumps of the story clock, such as the change to midnight, cost no extra minutes.

## What this exercises

- The town uses the built road network, walls and furniture. A grid search finds a route on foot. The driver presses WASD and the handbrake, steering towards a point ahead on the lanes. R is the normal return to the vehicle or road. F gets in and out. E uses an offer. J opens an acquired document.
- The fighter reads the shrinking counter and dodge indicators. It waits for the last half second of the wind-up, misses one cue in four on average and otherwise takes 15–18 frames to respond. The robot has its own seeded generator. It moves towards standing opponents and clicks to strike. It never checks their wind, damage or cooldowns.
- Headless runs use the driving part of the game. They retain the mission cast, vehicles, guards and street fights. They omit ambient drivers, parked traffic, crowds, weather rendering, world drawing and civilian and scooter skeleton poses. Fight animation still runs. These runs cannot establish how busy streets, graphics performance, camera framing, readability or human navigation and difficulty feel.

## Timed run

A step starts when the story changes its active objective. This puts some cards and films from the previous mission in the next row. Steps split by a save include both parts. A try is the initial attempt or a restart after a failure or detention card. Returning to the road without restarting the objective is a recovery.

| Step | Play | Minutes | Tries |
| --- | --- | ---: | ---: |
| M0 ride_school | Steered the scooter with Nam to the school gate | 2.00 | 1 |
| M0 read_probation | Opened the probation notice | 0.78 | 1 |
| M1 check_cam | Read the camera slip | 1.23 | 1 |
| M1 pe_class | Answered PE dodge and counter cues | 0.88 | 1 |
| M1 chase_snitch | Ran down the prefect, returned to the scooter and rode to the village | 4.06 | 1 |
| M1 spar_tam | Landed nine training strikes | 0.78 | 1 |
| M2 meet_my | Rode across town and spoke to My | 6.45 | 1 |
| M2 barista_shift | Selected the matching drink for each order | 1.05 | 1 |
| M2 patio_brawl | Fought three jocks | 0.57 | 1 |
| M2 escape_scooter | Returned to the scooter and drove off the heat | 0.61 | 1 |
| M3 go_brighton | Rode to Brighton and ran to the gate | 4.29 | 1 |
| M3 distract_brick | Threw the distraction | 0.08 | 1 |
| M3 scrap_ringers | Took the bag and won the fight | 0.67 | 1 |
| M4 meet_court | Ran to the Sapphire court | 0.88 | 1 |
| M4 defeat_duc | Defeated Đức and the jocks | 0.99 | 1 |
| M4 inspect_flyer | Read the flyer | 0.74 | 1 |
| M5 swap_four | Changed four banners, quitting and continuing after two | 1.35 | 1 |
| M5 lose_bql | Returned to the scooter and evaded the patrol | 0.67 | 1 |
| M6 meet_chi | Rode to Chi and talked | 4.29 | 1 |
| M6 smash_scooters | Used E on each of five scooters | 0.20 | 1 |
| M6 getaway_vf7 | Borrowed the VF 7 and escaped | 0.85 | 1 |
| M7 grab_rig | Reached the bay and loaded the speakers | 3.90 | 1 |
| M7 deliver_village | Drove the loaded van to the village | 4.52 | 1 |
| M8 race_tu | Used T/G to travel to Hải Âu, switched to the Evo and raced through nine gates by hand | 8.35 | 1 |
| M8 brawl_crew | Reached Vincom and beat Tú and his crew | 2.49 | 1 |
| M9 brawl_vinuni | Ran around the campus walls and fought two waves | 4.97 | 1 |
| M9 return_card | Ran to Trang and returned the card | 2.73 | 1 |
| M10 wear_vest | Opened the badge | 0.24 | 1 |
| M10 swap_usb | Spoke to the guard and plugged in the USB drive | 1.91 | 1 |
| M10 exit_plaza | Ran to the fountain | 0.19 | 1 |
| M11 chase_vf9 | Borrowed the VF 7, drove to the lake and followed Long until he stopped | 5.70 | 1 |
| M11 shake_lockdown | Reached the fountain past the roadblock | 0.30 | 1 |
| M12 brawl_fountain | Beat Long and his crew | 1.01 | 1 |
| M12 wreck_vf9 | Struck the trunk three times | 0.08 | 1 |
| M12 read_invoice | Opened the invoice | 1.04 | 1 |
| M13 raid_saobien | Drove to Sao Biển and beat two waves | 4.16 | 1 |
| M13 take_bands | Took the wristbands, read them and escaped | 1.21 | 1 |
| M14 clear_bridge | Asked Hùng, fetched his radio and returned it | 7.71 | 1 |
| M15 escort_van | Drove to the village, switched to the van and delivered the load through barricades | 8.45 | 1 |
| M15 clear_gate | Beat the gate crew | 0.66 | 1 |
| M16 sand_brawl | Fought with allies on the beach | 0.71 | 1 |
| M16 confront_khanh | Ran to the pier and chose the broadcast | 1.13 | 1 |
| Epilogue | Watched the finale and bus, then moved in free roam | 1.85 | 1 |

Four main-route steps passed six minutes. Going to the café, travelling to the starting grid, the radio round trip and collecting and escorting the van all involve crossing town. The 1,344 m race itself took about 86 seconds. These are pacing findings. The robot used the street network even when a local player might take a shortcut. The clock includes no failed attempts in those four times.

| Extra path | From the hand save | Minutes | Tries |
| --- | --- | ---: | ---: |
| M14 decoy | Met Tú, set the firecrackers and reached M15 | 6.13 | 1 |
| M16 pier_clean | Selected the duel, beat Khánh and moved after the bus | 1.27 | 1 |
| M16 deal | Chose the deal and moved after the bus | 0.96 | 1 |

The extra paths skip films and exclude time already spent reaching the hand save. They are outside the campaign total. The decoy also exceeded six minutes. Replays can vary because the game shuffles orders and simulation timing can change the paths taken.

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
- The getaway car could wedge between a tree and a post. Moving its starting point 4.6 m towards the street cleared the exit. The van route now allows up to 0.9 m more clearance at the projecting wall on the bend out of the village.
- No fight, race, pursuit or damage values changed. Two early escort attempts lost the cargo on collisions. The driver now slows down around vehicles and steers past them.

## Living town audit

The public-cast run uses Godot 4.7.2 on the MacBook, with the Atum World checkout at 6ff90a0e. After the same sync as above, use a new slot and run `sh tools/play_through.sh SLOT town-0` through `town-17` in order. The first seventeen processes quit during a mission. The last continues to the epilogue. The separate legs `town-decoy`, `town-pier_clean` and `town-deal` use copies of hand saves from the main route. Keep the same checkout and slot. The earlier twelve-leg run remains available.

The new driver reads the visible objective, marker records and prompt rows. It can use the marker's world point, even when it is an arrow at the screen edge. This is a test of the information sent to the HUD, not optical recognition. There is no campaign route map. Movement still uses the street graph, local collision geometry, opponents and vehicle positions. The headless game loads every part and runs the normal traffic, parked-car, walking, wetness and vehicle ticks. It skips lighting, town meshes and the drawing pass. The game's headless life component skips visitors, seated guests, crowd rendering, rider rendering and close-up faces. The clock and rain controls work, but the default weather is dry. The windowed replay runs the ordinary scene in a 1280 × 720 viewport.

In the first school run the traffic count was 82 with 221 vehicles standing and 73 walkers. The first Quit was 774 playable frames after the opening. Continue restored the same progress and vehicle identity. The scooter waited in traffic. The first version of the driver repeatedly tried the same blocked passing manoeuvre and used four road recoveries. The traffic sensor also looked beyond the end of a curve. The corrected sensor clamps the sample and checks the passing lane for walkers. These were test driver faults.

The game now keeps an off-camera objective at the screen edge. Required classes and jobs use the position of their actual offer. The document prompt opens the named item before older unread rewards. A vehicle prompt compares the distances to an owned and a borrowed vehicle in the same order as F. Mission blows target the displayed scooter or trunk even if a different car is nearer. Speaker and trunk counts use the same saved counters as other mission progress.

### Act One checkpoint

The first pass reached M5 after 16 steps. M2 took 24,702 frames to meet My, including seven waits and five passes. The 3.7 km road trip began inside the village. After the M2 escape the driver chose a street ahead, without using Brighton as a hidden destination. That left a 3.6 km approach to the college. The first chase across town resumed from an automatic save when the driver failed after four recoveries. It had spent most of its stall timer waiting for traffic before pulling out. It now begins counting from the start of the pass.

The PE desk was at the yard centre on this build. An adjoining class could be in reach first. A drawn driver repeatedly accepted that class 2.95 m from PE. The marker now uses the existing class or job title and the controller matches the offered subject. Continue also preserves the prefect's position, distance run and next turn. In the pictures, the walking marker stayed up during PE, and the player obscured Chú Tám in the drill. The fight now clears walking plates on entry and the drill starts with an oblique view. The first escape points back to the player's vehicle until boarding. The direction alone is sufficient once seated.

For a picture, use `sh tools/mac.sh draw OUT tests/play_through.gd --fixed-fps 60 -- --play --slot SLOT --screen --picture m1_first_bell-pe_class --at pe_class --skip --then-fight`. Drop `--then-fight` for an objective alone or use `--fight` for only the bout. A draw-only save reader can mount additional F5 files before the title with `--also` and a comma-separated list. F9 reads each in order. Put a fight last. The campaign controller never loads these pictures or edits the saved data.

### Act Two checkpoint

The robot reached VinUni. Continue preserved two of the five scooter strikes, then two of the three loaded speakers. Only the remaining three scooters and one speaker needed E. Auto-drive resumed on the way to the grid. The race driver used each successive gate marker to plan one section at a time. It passed all nine on its first try.

A stationary VF 9 at (1207.5, 84.2) occupied the Vincom ring. On three approaches Tú ended up at (1207.38, 84.08), unable to move or be hit. Circling left changed the angle but the ray to him still struck a vehicle. The new centre at (1220.2, 104.6) has at least 14 m of measured clearance in the loaded town. The radius remains 11 m. The same autosave then produced a win over both waves. At Brighton the fence crossed the ring and the bag stood in the bars. The bag now stands on the pavement side and the ring is in the yard. A guard cannot materialise within a metre of the player.

The VF 7 escape revealed an intermittent fourth star. Atum's pursuit computes the ceiling of the peak multiplied by time left and divided by duration. With three stars and 119.9 seconds left of 119.9 this can round above three. The guards tried to dispatch a fourth level with no roster. Novino now enforces the three existing levels, including a subsequent offence and Continue. The standalone implementation divides the timers first. The engine remains unchanged. The driver now waits for the marker to update when boarding and follows connected lanes ahead through escapes. An isolated repeat of the getaway took 3,186 frames, with no recovery or script error.

The MacBook passed the heat, screen, sandbox host and guard tests. The guard test first found two guards 0.694 m apart after a kerb step. Clearance now uses the horizontal distance. The original cost checks passed, including a quiet stretch of 0.95 ms despite another stretch of 58.06 ms.

### Act Three checkpoint

The driver reached the raid after returning the card, visiting the lobby, following Long, reaching the plaza, winning the fountain fight and reading the invoice. It quit after the second trunk strike. One further E opened the trunk. In M11 the slot retained the borrowed car's identity across Continue. The scooter test now also checks that a restored loan does not add a second car at its original position. The lobby conversation records completion separately from plugging in the USB drive.

The first lake pursuit took four tries. The counter advanced on the fourth while Long was stationary beside the player. The game counts proximity, so this was a win by its rules. It does not demonstrate an uninterrupted moving pursuit. The controller now discards the old trail on a retry, follows successive readings of Long's marker and uses the road to approach the first reading. There were repeated road recoveries and restarts on the return trip. A stopped patrol buggy at (108.12, −158.31) held the auto-driver near (102.43, −154.43). Taking back control, recovering onto the road and approaching the fountain on foot worked. The cones still cross the road. A stationary roadblock car now looks for a bay to either side with space for a van to pass and checks for live traffic before parking.

### Act Four checkpoint

The MacBook reached `FREE broadcast` in the live05 slot after the finale and the bus. All 42 steps completed through input. The driver also won the duel and reached `FREE pier_clean` from its pier save. The van encountered a disconnected lane after R. A subsequent process continued the game with 43 percent cargo, reached the gate and won the last fights. The route finder now considers connected lanes within 12 m that can be approached across clear ground. The vehicle still has to steer there.

The new pictures exposed a bystander frozen between fighters on the VinUni lawn. The crowd renderer now keeps walkers out of the paused ring. The bridge marks distinguish Hùng and Tú by their existing names. Car objectives use the vehicle model while the player needs to find it. No dialogue, objective text, damage, chase timers or fight parameters changed.
