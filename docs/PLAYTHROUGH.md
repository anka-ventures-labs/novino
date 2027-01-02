# Last Bell at Ocean Park • controller run

The latest [release-seven controller run](#release-seven-in-the-living-town) took about 117.6 minutes, including a Continue in the schoolyard and one inside TechnoPark.

See the [English and Vietnamese objective audit](#objective-audit-after-the-living-town-review) and the [118-minute campaign with one extra restore](#objective-run-in-the-living-town) for the updated game. The earlier runs and author notes below retain their original observations.

[The living town run](#living-town-audit) covers all 42 objectives, both bridge routes and all three endings. It includes the time spent in interrupted attempts.

**Earlier run without ambient traffic, 1 January 2027.** Godot 4.7.2, public cast, Atum World 129305e5. The `proof2` slot ran the build at 4eaf097 from New Game to free roam with the radio route and broadcast ending. The 42 steps and epilogue took **96 minutes 45 seconds** (348,302 frames). All 40 films and filmed conversations on that path ran without a skip. The game returned control after the bus. The decoy, pier duel and deal also passed from in-game saves.

No step needed a second attempt in this measured run. **Three road recoveries** used the normal R key during the approach to the loading bay in M7, the escape in M13 and the departure from the village in M15. The M15 van finished with its load intact. The robot also used R on foot to return to its own vehicle. Precise map coordinates, road geometry, live interaction positions, opponent locations and frame timing give it advantages a human player lacks. It sends only input events once the game has started.

The driver in [play_through.gd](../tests/play_through.gd) clicks New Game and Start, or Continue on a later leg. Escape and the Quit button ask the game to save and close. Each leg boots a new Godot process. The slot prefix is `user://test-through-`, including during startup. A mismatched `--expect` fails the leg.

The game advances on its own at 60 fixed frames per second. Time below means **minutes of play** (frames divided by 3,600). It includes films, menus during play, activity prompts, slow motion and retries. It excludes booting, title selection and time outside the game. Scheduled jumps of the story clock, such as the change to midnight, cost no extra minutes.

## What the earlier run exercises

- The town uses the built road network, walls and furniture. A grid search finds a route on foot. The driver presses WASD and the handbrake, steering towards a point ahead on the lanes. R is the normal return to the vehicle or road. F gets in and out. E uses an offer. J opens an acquired document.
- The fighter reads the shrinking counter and dodge indicators. It waits for the last half second of the wind-up, misses one cue in four on average and otherwise takes 15–18 frames to respond. The robot has its own seeded generator. It moves towards standing opponents and clicks to strike. It never checks their wind, damage or cooldowns.
- Headless runs use the driving part of the game. They retain the mission cast, vehicles, guards and street fights. They omit ambient drivers, parked traffic, crowds, weather rendering, world drawing and civilian and scooter skeleton poses. Fight animation still runs. These runs cannot establish how busy streets, graphics performance, camera framing, readability or human navigation and difficulty feel.

## Earlier timed run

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

**The robot reached free roam with all three endings on 1 January 2027.** This was a development run across fixes and process restarts on the MacBook. It was not a single uninterrupted pass on the final revision. The public-cast live05 slot ran Godot 4.7.2 with Atum World 6ff90a0e. The radio route and broadcast occupied the main slot. The duel and deal each reached the bus, the ending fact and movement in free roam from a copy of the pier hand save. The decoy reached M15 from the bridge hand save. All three additional legs skipped films.

### Timing and recovery

The main trace accounts for **about 137.9 minutes**, including traffic waits, the three lost chase attempts and controller failures. About 97.0 minutes, or 70%, were spent travelling, including chase and race driving, queued traffic and moving up to an interaction. Travel counts controller frames spent walking, driving or using auto-drive. It excludes fights, films and most time spent boarding. The earlier 96.75-minute column is the driving-only proof above. This comparison includes changes in navigation, interruptions and software. It cannot isolate the cost of traffic alone.

The dagger marks five steps with additional process restarts. For interrupted attempts the trace goes through the last printed frame, with up to 20 seconds unlogged per manually stopped process. Travel for these fragments is estimated from the last road, film, fight and control events. This includes repeated ground after an autosave and two diagnostic reproductions of the Vincom blockage. The figures are deliberately cumulative. Retries count game failure or detention cards only. R counts key presses, including four failed recovery sequences with repeated presses. It excludes automatic recovery by the car. There were 41 presses of R on the road and about 11 on-foot returns.

| Step | Earlier min | Town min | Travel min | R on road | R on foot | Retries |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| M0 ride_school | 2.00 | 2.51 | 1.88 | 4 | 0 | 0 |
| M0 read_probation | 0.78 | 0.79 | 0.00 | 0 | 0 | 0 |
| M1 check_cam | 1.23 | 1.23 | 0.00 | 0 | 0 | 0 |
| M1 pe_class | 0.88 | 0.88 | 0.08 | 0 | 0 | 0 |
| M1 chase_snitch † | 4.06 | 4.69 | 4.44 | 4 | 1 | 0 |
| M1 spar_tam | 0.78 | 0.76 | 0.03 | 0 | 0 | 0 |
| M2 meet_my | 6.45 | 6.86 | 6.08 | 0 | 1 | 0 |
| M2 barista_shift | 1.05 | 1.03 | 0.00 | 0 | 0 | 0 |
| M2 patio_brawl | 0.57 | 0.60 | 0.00 | 0 | 0 | 0 |
| M2 escape_scooter | 0.61 | 0.61 | 0.60 | 0 | 1 | 0 |
| M3 go_brighton | 4.29 | 5.35 | 5.10 | 0 | 0 | 0 |
| M3 distract_brick | 0.08 | 0.08 | 0.08 | 0 | 0 | 0 |
| M3 scrap_ringers | 0.67 | 0.67 | 0.03 | 0 | 0 | 0 |
| M4 meet_court | 0.88 | 0.91 | 0.71 | 0 | 0 | 0 |
| M4 defeat_duc | 0.99 | 0.92 | 0.00 | 0 | 0 | 0 |
| M4 inspect_flyer | 0.74 | 0.75 | 0.00 | 0 | 0 | 0 |
| M5 swap_four | 1.35 | 1.38 | 0.27 | 0 | 0 | 0 |
| M5 lose_bql † | 0.67 | 2.22 | 2.09 | 4 | 2 | 0 |
| M6 meet_chi | 4.29 | 5.37 | 4.53 | 1 | 1 | 0 |
| M6 smash_scooters | 0.20 | 0.15 | 0.13 | 0 | 0 | 0 |
| M6 getaway_vf7 | 0.85 | 1.10 | 1.10 | 1 | 0 | 0 |
| M7 grab_rig | 3.90 | 5.52 | 5.28 | 2 | 0 | 0 |
| M7 deliver_village | 4.52 | 4.66 | 4.43 | 0 | 0 | 0 |
| M8 race_tu | 8.35 | 8.52 | 7.96 | 0 | 0 | 0 |
| M8 brawl_crew † | 2.49 | 17.43 | 2.43 | 0 | 0 | 0 |
| M9 brawl_vinuni | 4.97 | 5.02 | 2.52 | 0 | 0 | 0 |
| M9 return_card | 2.73 | 2.84 | 2.51 | 0 | 0 | 0 |
| M10 wear_vest | 0.24 | 0.23 | 0.00 | 0 | 0 | 0 |
| M10 swap_usb | 1.91 | 1.90 | 1.53 | 0 | 0 | 0 |
| M10 exit_plaza | 0.19 | 0.19 | 0.19 | 0 | 0 | 0 |
| M11 chase_vf9 | 5.70 | 10.43 | 9.98 | 10 | 0 | 3 |
| M11 shake_lockdown † | 0.30 | 9.96 | 9.95 | 10 | 0 | 0 |
| M12 brawl_fountain | 1.01 | 0.97 | 0.08 | 0 | 0 | 0 |
| M12 wreck_vf9 | 0.08 | 0.12 | 0.11 | 0 | 0 | 0 |
| M12 read_invoice | 1.04 | 1.05 | 0.00 | 0 | 0 | 0 |
| M13 raid_saobien | 4.16 | 5.26 | 3.85 | 2 | 1 | 0 |
| M13 take_bands | 1.21 | 0.68 | 0.64 | 0 | 1 | 0 |
| M14 clear_bridge | 7.71 | 8.55 | 6.56 | 0 | 2 | 0 |
| M15 escort_van † | 8.45 | 11.30 | 11.10 | 3 | 1 | 0 |
| M15 clear_gate | 0.66 | 0.67 | 0.00 | 0 | 0 | 0 |
| M16 sand_brawl | 0.71 | 0.70 | 0.07 | 0 | 0 | 0 |
| M16 confront_khanh | 1.13 | 1.17 | 0.65 | 0 | 0 | 0 |
| Epilogue | 1.85 | 1.85 | 0.00 | 0 | 0 | 0 |

The steps over six minutes were as follows.

- M2 meet_my took 6.86 minutes. A 3.7 km road trip from the village included seven waits and five passing attempts.
- M8 race_tu took 8.52 minutes, mostly reaching the starting line. The nine successive gate markers led to a first-attempt win.
- M8 brawl_crew accumulated 17.43 minutes. Tú was trapped inside a parked VF 9 on three approaches. The successful leg after moving the fight took 1.09 minutes from a nearby autosave.
- M11 chase_vf9 took 10.43 minutes. Three attempts lost Long. On the fourth he stopped near the player in traffic. The game counted time within range and awarded the pursuit. That is not evidence of a continuous moving chase.
- M11 shake_lockdown accumulated 9.96 minutes. The car returned to the same queue at the lake and later stopped behind a buggy. The driver finally took over from auto-drive, recovered onto the road and ran the last block. The successful leg took 3.89 minutes from the last automatic save.
- M14 clear_bridge took 8.55 minutes. The radio required trips to the lake, the promenade and back.
- M15 escort_van accumulated 11.30 minutes. The driver first collected the van across town. R later put it on a lane without a route to the goal. Continue restored the van with 43 percent cargo. It reached the gate with that load.

From the branch points the decoy took 5.88 minutes to M15. The duel took 1.33 minutes and the deal 1.00 minute through free movement after the bus. The separate legs are outside the total.

### Focused replays after fixes

These separate checks use the game's F5 copies. They are outside the totals above. The earlier results include failed attempts, so use these repeats when judging how long a successful leg takes.

| Step | Minutes | Result |
| --- | ---: | --- |
| M0 ride_school | 1.54 | The driver clicked the rain slider to 50 percent and reached the school with no R. The opening was already over. |
| M5 lose_bql | 0.87 | The driver escaped without a road recovery. |
| M6 getaway_vf7 | 0.89 | No recovery or fourth star occurred. |
| M8 brawl_crew | 2.34 | The driver left the finishing line and defeated both waves at Vincom. |
| M11 chase_vf9 | 4.85 | The moving pursuit passed on its first try. The leader was doing 6 to 16 m/s in the trace, with the player typically 12 to 16 m behind. Three R presses were on the approach. |
| M11 shake_lockdown | 2.00 | The driver took over from G, used R once, drove round the obstacles and reached the fountain on foot. |
| M15 escort_van | 11.05 | The complete trip took one try with three road recoveries. The van arrived with 29 percent cargo. |

The revised M5 positions let the driver change three standees before the original 627-frame cut. After Continue, only the fourth needed changing. A second school replay inherited an alert, served one detention and finished the prefect chase after the save. The original driving-only school leg also reached M3.

### What the driver can see

The new mode chooses its destination from the displayed objective, goal plates and prompt rows. It reads their underlying HUD values, including the world point of a visible edge arrow. There is no campaign route map or minimap in this build. The driver has precise steering, the road graph, collision geometry, nearby vehicles and opponents. It matches a district on the marker to the selection announced by T before using G. A pursuit follows successive positions of Long's marker. A race plans one section at a time to the current gate. An escape with no destination follows connected streets. It does not know how a person would interpret the picture or find a shortcut.

The following issues came from the controller, the displayed HUD and inspection of the mission handlers. The other steps in the table did not show a missing action in this run. The game now keeps off-camera objectives at a screen edge. One that is straight ahead but above or below the picture stays at the top or bottom. After a fight that was given up the marker leads to the ring, where the second try is offered. Near an objective the prompt and E or F must select the same object.

- M0 read_probation, M1 check_cam, M4 inspect_flyer, M10 wear_vest and M12 read_invoice share a document reader. An older unread reward could open instead of the item named on the plate. The objective now takes priority.
- M1 pe_class could show a neighbouring class first. The replay was 2.95 m from PE and repeatedly used the wrong desk. The PE and M2 barista_shift markers now show the existing class or job title at the actual offer. The driver checks the subject before accepting.
- M1 chase_snitch could label the moving prefect as the nearest landmark. The marker now identifies the prefect. M2 escape_scooter now points back to the player's vehicle until boarding. M5 lose_bql requires no fixed destination.
- M5 swap_four and M6 smash_scooters could lose priority to ordinary offers. The mission offer now comes first. A mission strike targets that specific scooter or M12 trunk instead of another reachable vehicle. F now compares a nearby loan and the player's own vehicle in the same order as the ride prompt.
- M6 getaway_vf7, M7 deliver_village, M11 chase_vf9, M12 wreck_vf9 and M15 escort_van could name a street or an adjacent place instead of the vehicle. They now use the existing vehicle names. M14 clear_bridge identifies Hùng as well as Tú at the choice.
- M13 take_bands offered inspection before the bundle was collected. The journal can no longer bypass the crate and the pursuit. The redundant inspection prompt goes away after reading.

### Notes for the author

No player text changed. These are keys in `story/missions.json`, under the named mission's steps, in both languages. The UI already has words for the class, job, vehicle, document and bridge markers. No additional string was needed.

- `m1_first_bell.spar_tam.text` says 30 seconds. The game counts nine training hits. The text can leave a player waiting after the time passes.
- `m3_brighton.scrap_ringers.text` suggests winning the fight and taking the bag. E on the bag starts the fight.
- `m5_banner_swap.lose_bql.text` names a scooter response. The two-star vehicle that the guards dispatch is a buggy.
- `m7_bus_hijink.grab_rig.text` offers a VinBus or EC Van. The mission loads only the EC Van. `deliver_village.text` mentions roadblocks, although the scripted delivery tests the loaded van, location and heat.
- `m10_intern.wear_vest.text` describes collecting a badge and tray. Opening the badge already in the journal completes it. `swap_usb.text` suggests slipping past the guard, but the player must talk to the guard.
- `m11_lake_loop.shake_lockdown.text` does not name the TechnoPark fountain. The marker supplies the destination.
- `m13_wristband_run.take_bands.text` describes going through the pool gardens. Inspecting the bundle and losing heat suffice, even before reaching the pool.
- `m14_tea_break.clear_bridge.text` names San Hô for the decoy. The firecracker offer is at the lagoon gate.

### Saves, traffic and fights

The controller used one random interruption per mission. For mission N a separate generator seeded with 20270101 + N chose a playable frame in the selected step. At the scooter display, speakers and trunk it chose one or two completed actions. A new process read the game's automatic save before clicking Continue. It compared the restored story line, counters, cash, conduct, documents, skills, conversations, vehicle identity and cargo with the save, and checked the expected step. This checks recorded progress rather than every transient animation, traffic position or uncommitted attack. The same steps completed after Continue.

| Mission | Interrupted step | Selected point |
| --- | --- | ---: |
| M0 | ride_school | 774 frames |
| M1 | chase_snitch | 443 frames |
| M2 | meet_my | 447 frames |
| M3 | go_brighton | 311 frames |
| M4 | meet_court | 348 frames |
| M5 | swap_four | 627 frames |
| M6 | smash_scooters | 2 actions |
| M7 | grab_rig | 2 actions |
| M8 | race_tu | 783 frames |
| M9 | return_card | 767 frames |
| M10 | swap_usb | 477 frames |
| M11 | chase_vf9 | 526 frames |
| M12 | wreck_vf9 | 2 actions |
| M13 | raid_saobien | 704 frames |
| M14 | clear_bridge | 286 frames |
| M15 | escort_van | 579 frames |
| M16 | confront_khanh | 388 frames |

The prefect used to return to the gate after a load. The save now carries the running position, distance and next turn. The lobby conversation records completion separately from plugging in the USB drive. Continue retains a borrowed mission car instead of spawning a second one. Two scooter strikes, two speakers and two trunk hits survived Quit. Three scooters, one speaker and one trunk hit remained. The van retains the remaining load after Continue.

The first escape driver recalculated a short loop repeatedly. It now follows connected lanes ahead and resets its stall timer when pulling out of a queue. A blocked slip road after R led to the driver looking for an accessible connecting lane within 12 m. The vehicle still has to steer to it. The first M0 sensor looked beyond the end of a curve. It now clamps the sample. During M6 the driver briefly used a zero-length route while a boarding marker changed. A repeat of the getaway took 3,186 frames with no R or script error.

The M6 getaway exposed an intermittent fourth star. Atum's pursuit rounds the peak multiplied by time left and divided by duration up to the next integer. With three stars and 119.9 seconds left of 119.9 that expression can round above three. BQL indexed a non-existent fourth roster. Novino bounds both the level and any inherited peak to the three existing levels. The standalone version divides the timers first. The engine is unchanged. The guard test also found two guards 0.694 m apart after a kerb step. Spacing now uses horizontal clearance. The M11 patrol buggy at (108.12, −158.31) held the auto-driver at (102.43, −154.43). Cones stay across the road. A roadblock car now needs a bay clear of traffic and space for a van to pass.

The parked VF 9 at (1207.5, 84.2) occupied the Vincom ring. Tú ended up at (1207.38, 84.08), unable to move or be hit. Circling changed the angle but a vehicle still blocked the ray. The new centre at (1220.2, 104.6) has at least 14 m of measured clearance in the loaded town. The radius remains 11 m. The same autosave produced a win over both waves. At Brighton the bag stood in the fence and the fence crossed the ring. The bag now stands on the pavement side and the ring is in the yard. A guard cannot materialise within a metre of the player.

### Reproduction and limits

Use the same sync and environment as the earlier run, an unused slot and the same checkout throughout. Run `sh tools/play_through.sh SLOT town-0` through `town-17` in order. Then run `town-pier_clean`, `town-deal` and `town-decoy` with that slot. Each numbered leg after zero expects the previous interruption. If a development leg is interrupted at a different step, the same test accepts `--resume --expect STEP --break N` instead of `--after`. Read the last save and trace first. A failed attempt may have advanced the automatic save. The original twelve-leg mode remains available.

The headless runner loads all eleven standard parts with no pose suppression. It calls the normal traffic, buses, parked vehicles, strollers, guards, weather, wetness and vehicle physics. The first school departure counted 82 ambient drivers, 221 standing vehicles and 73 walkers. The title's default weather is dry. Headless skips the lighting and frame-drawing pass, streaming visible town meshes, GPU weather effects, shop signs, visitor rendering, seated guests, rider rendering, close-up strangers and crowd drawing. Fight animation and the mission cast still run. Sound uses the dummy driver. The windowed picture run uses the ordinary scene in a 1280 × 720 viewport.

For a picture, use `sh tools/mac.sh draw OUT tests/play_through.gd --fixed-fps 60 -- --play --slot SLOT --screen --picture m1_first_bell-pe_class --at pe_class --skip --then-fight`. Drop `--then-fight` for an objective alone or use `--fight` for only the bout. The headless controller copies only files the game wrote in response to F5. A draw-only reader can mount additional F5 files before clicking Continue with `--also` and a comma-separated list. F9 reads each in order. The draw pass waits for control to return before loading another file after a fight. Add `--resume` with `--from-save` to continue that separate replay after Quit. A capture counts 180 visible frames, with keys released while holding a short objective. An automatic fight can replace a step before a separate walking view exists. A replay from a save can change ambient positions and can show the load notification. Pictures are outside Git.

### Picture review

The folder `~/novino-pictures/play-with-traffic/` contains 54 distinct 1280 × 720 PNG files, one for every step and a second for every fight, including PE, training and the pier duel. The four contact sheets are `act-1.jpg` through `act-4.jpg`. The first sheet includes M0. The act counts are 21, 10, 12 and 11. The M4 and M15 automatic bouts replace the walking objective almost immediately, so their objective and combat shots both show the fight.

- The PE marker stayed over the fight after the camera changed. Entering combat now clears the walking plates. In the M1 drill and M16 duel, the player's head hid the opponent. Both now start at a side angle.
- M3 put the bag against the bars, a rival across the fence, and the M4 return camera behind it. The new yard position leaves the camera clear of the fence and tree branches. In M5 a standee stood in front of a parked VF 9 on the road. The roadside standees are now on the paving.
- The M8 forecourt fight now has room clear of cars. In M9 the walking crowd froze among the fighters. The picture now leaves those walkers outside the active ring. Traffic and crowd simulation are unchanged.
- Low branches hid the car during M11 shake_lockdown and the player during M13 take_bands. The external camera now draws closer when the lens enters a tree crown. The correction fades out at driving speed and at a run, and eases in and out: street trees made the view lunge before. Both saves were drawn again and are clear. This uses the existing planting grid, so it estimates crown size and cannot guarantee clearance at every angle.
- The M12 fight moved off the lamp post and the row of vehicles. The M16 fight previously started on a pedestrian crossing. The marker and people now lead to the sand by the palm huts, with the film's frame and the fight radius unchanged. The new fountain and beach positions passed both waves and the subsequent interaction in replays. The broadcast and the duel both returned control after the last camera changes.

The reviewed frames showed no remaining HUD plates covering one another or vehicles embedded in walls. M8 brawl_crew, M12 brawl_fountain, wreck_vf9 and read_invoice, and M13 raid_saobien and take_bands are dark enough to lose detail in faces and dark clothes. A pole enters the left side of the M10 badge and lobby views. At the beach an ally or another attacker can briefly obscure part of a fighter. The M5 standee face looks blank from the approach. These observations are for the lighting, character and materials teams. Individual stills cannot establish continuous camera behaviour.

### Verification

The screen check inspected 1,320 layouts in English and Vietnamese. The heat, guard, sandbox host and full wheels tests passed. The staged story check passed. The existing mission exercise passed M0–4, M5–8, M9–12 and M13–16 with no failures or missing lines. This separate exercise uses fixtures and is not part of the controller timing. The MacBook's single drawing lock twice exceeded its ten-minute wait during this work. Later calls through the same lock returned the pictures. The runner and the tests kept their original limits. Some Godot processes reported leftover objects or textures at shutdown. Only the picture replays used a graphics window. The audit did not test continuous rendering over an entire playthrough, or how long a human takes to navigate.

## Objective audit after the living town review

The notes for the author above describe the earlier build. The table below compares the English and Vietnamese instructions in `story/missions.json`, `story/activities.json`, `story/moves.json` and `story/regards.json` with the actions the game accepts. The second column summarises the shared instruction. Where language or scope differs, the last column explains the difference. A match describes the required action. It does not certify a building interior, facial animation or continuous human play.

### Campaign

| Step | What the two texts ask | What the player does | Agreement |
| --- | --- | --- | --- |
| M0 ride_school | Take Nam to Vinschool on the Evo200. | Ride into the 10 m gate circle with Nam on the pillion. | Yes. |
| M0 read_probation | Inspect the stamped notice. | Open the notice after the gate scene. | Yes. |
| M1 check_cam | Read Linh’s camera printout. | Open the gate slip. | Yes. |
| M1 pe_class | Learn to dodge and counter at PE. | Attend this appointment and alternate six successful responses. | Yes. An earlier lesson no longer skips this one. |
| M1 chase_snitch | Corner the prefect and shake the one-star guard on the way into the village. | Catch the runner, hear the confession and reach the shack with no stars. | Yes. |
| M1 spar_tam | Box for 30 seconds on the mat. | Start with E. The fight strip counts down while Tám calls jab, cross and hook. | Yes. Hits cannot end it early and missing every punch is allowed. |
| M2 meet_my | Meet My at her Hải Âu 2 café. | Speak to My at the bar. | Yes. |
| M2 barista_shift | Serve four orders during the afternoon rush. | Choose drinks until four are correct. A wrong or late ticket returns to the queue. | Yes. A free shift cannot substitute for this one. |
| M2 patio_brawl | Clear three jocks with fists or a broomstick. | Fight three opponents with a stick in reach. | Yes. |
| M2 escape_scooter | Board a VinFast and evade one star. | Get aboard, then finish with zero heat. | Yes. The plate points to the current vehicle as one option. |
| M3 go_brighton | Reach the side gate. | Enter the 15 m approach. | Yes. |
| M3 distract_brick | Distract the bench guard with a stone or bottle. | Use E, choose the object and draw the guard off the bench. | Yes. The original E prompt names only the stone. |
| M3 scrap_ringers | Beat four ringers and take Đức’s bag. | Approach the yard or bag, win, then return to the bag and press E. | Yes. The victory survives loading. |
| M4 meet_court | Walk onto Sapphire court. | Enter the 10 m circle on foot. | Yes. |
| M4 defeat_duc | Beat Đức and the varsity team. | Defeat the captain and three players in freeflow. | Yes. |
| M4 inspect_flyer | Read the dropped VIP flyer. | Open the flyer after the surrender. | Yes. |
| M5 swap_four | Replace four VIP standees at Vincom. | Use each distinct standee once. | Yes. |
| M5 lose_bql | Outrun the two-star scooter response. | Evade a mounted Evo200 patrol and foot guards until heat clears. | Yes. Other two-star patrols keep their buggies. |
| M6 meet_chi | Meet Chi behind the Hải Âu 2 shops. | Speak to Chi at her marker. | Yes. |
| M6 smash_scooters | Bat five parked display scooters. | Take the bat and strike each marked scooter with E. | Yes. |
| M6 getaway_vf7 | Borrow a VF 7 with Chi and lose two stars. | Take the parked VF 7. Chi sits beside the driver during the getaway. | Yes. Her lines mention two buggies. The normal two-star roster sends one at a time. |
| M7 grab_rig | Load the speakers on a VinBus or EC Van at the bay. | Use E on three cabinets and choose the carrier with the last one. | Both work. The English E prompt and Tám’s arrival line still say van on the bus route. The Vietnamese prompt uses the generic xe. |
| M7 deliver_village | Get through the roadblocks and park by the village. | Drive the loaded vehicle past three cone lines, lose heat and stop within 15 m. | Yes. Players may take another road. |
| M8 race_tu | Beat Tú in a midnight scooter loop. | Line up on a scooter and beat Tú through all nine gates. | Yes. |
| M8 brawl_crew | Beat Tú and five riders at Vincom. | Defeat two waves of three on the forecourt. | Yes. |
| M9 brawl_vinuni | Clear the gym crew from the colonnade. | Beat five opponents in two waves between the columns beside the gate. | Yes, since 2027-01-02. Before, they stood on the lawn 350 m away. |
| M9 return_card | Return the card to Trang by the arches. | Meet Trang and finish her exchange. | Yes. |
| M10 wear_vest | Pick up the badge and tray. | Press E with Trang at the arches. The reader opens and the player carries four cups and the badge. | Yes. The orange vest uses the existing wardrobe. |
| M10 swap_usb | Slip past security and plug in the USB. | Walk through the doors into the guard’s range with the pass, tray and no stars. After the automatic talk the gate opens. Go up the stair and use E at the projector. | Yes, since 2027-01-02. The lobby is a room with a gallery. Before, both were one stage under the canopy outside. |
| M10 exit_plaza | Get outside as the investors laugh. | Leave the building for the fountain while the reactions play. | Yes. |
| M11 chase_vf9 | Keep pace with Long’s white VF 9 around the lake and force the turn. | Follow the car past the east shore to San Hô and earn 45 moving seconds within 25 m or three impacts. | Yes. Both paths require the circuit. The VF 9 uses the same warm white paint in flight and at rest. |
| M11 shake_lockdown | Weave past three-star cone barriers. | Follow the marker to the fountain past the roadblocks. | Yes. The marker supplies the unnamed destination. |
| M12 brawl_fountain | Beat Long and his entourage. | Fight through two waves at the fountain. | Yes. |
| M12 wreck_vf9 | Bash the VF 9 until the trunk opens. | Land three strikes on the indicated vehicle. | Yes. |
| M12 read_invoice | Inspect the signed 68 million đồng invoice. | Open the invoice after the surrender. | Yes. |
| M13 raid_saobien | Beat the villa prefects at the printer. | Fight two groups of three at the shop. | Yes. |
| M13 take_bands | Take the gold bands and escape through the pool gardens. | Use the crate, read the bundle and cross the two garden markers. Finish with no stars. | Yes. Cooling before the garden no longer skips it. |
| M14 clear_bridge | Retrieve Hùng’s radio or stage Tú’s decoy in San Hô. | Ask Hùng, fetch the radio and return it, or ask Tú and set off paper poppers on Đường San Hô. | Yes. The distraction removes the gate post for the crossing. Only Hùng’s favour earns friendship. |
| M15 escort_van | Drive the speaker van from the village to the lagoon gate under three stars. | Take the loaded EC Van through the cordon with cargo remaining. | Yes. Three stars start on departure and cool normally. |
| M15 clear_gate | Defeat the last bouncers. | Fight the four guards at the entrance. | Yes. |
| M16 sand_brawl | Fight the villa clique beside allies at the palm huts. | Fight two waves alongside Tú, Chi and Tám on the sand. | Yes. |
| M16 confront_khanh | Choose broadcast, duel or deal at the round pier. | Approach Khánh and choose the outcome. Only the duel requires a win. | Yes. |

### School and the mat

| Lesson | What the two texts ask | What the player does | Agreement |
| --- | --- | --- | --- |
| PE | Slip red swings and counter gold cues. | Complete three of each. Misses prompt a retry. | Yes. |
| Civic Ed | Debate six situations about responsibility and conduct. | Answer three randomly selected questions under the class clock. | Yes. Attendance rewards participation. |
| Physics | Reason about braking, clearance, grip, load and momentum. | Answer three timed questions from the five situations. | Yes. |
| English and Art | Choose English phrases and judge layout, colour and composition. | Answer three timed questions from five. | Yes. |
| Boxing 1-2-hook | Jab, cross and hook in order. | Practise on the timed mat. Three consecutive light strikes produce the string. | Yes. Completing the string is optional in M1. |
| Shoulder roll | Counter on gold. | Time Counter against the tutor’s jab. | Yes. |
| Plum clinch knee | Grab, then Heavy. | Clinch and land a knee. | Yes. |
| Low sweep | Use Heavy twice. | Chain two heavy attacks. | Yes. |
| Horizontal elbow | Follow Light with Heavy. | Land the resulting elbow. | Yes. |
| Pak Sao | Counter a late strike and chop. | Deflect the tutor’s jab into the chop. | Yes. |
| Short elbows | Light, Light, Heavy up close. | Land the second elbow. | Yes. |
| Stop-kick | Use Heavy while closing. | Sprint or attack from approach range. | Yes. |
| Chain punches | Three Lights and Heavy. | Connect the fifth rapid punch. | Yes. |
| One-inch punch | Finish at close range with a full meter. | Press Finish near the tutor. Practice supplies the meter. | Yes. |

### Work and dates

| Activity | What the two texts ask | What the player does | Agreement |
| --- | --- | --- | --- |
| Café | Match each request to a drink. | Choose from four drinks before time expires. | Yes. Outside M2, accuracy affects tips and the shift ends after four tickets. |
| Courier | Take the scooter from S1 and deliver parcels to the named stops. | Ride on each leg and hand over three timed deliveries, mounted or on foot. | Yes. The eight possible stops are S1, Vinschool, VinUni, TechnoPark, Sao Biển, Ngọc Trai, the lagoon and Vincom. |
| Beach attendant | Align loungers, catch a hat, move a scooter, take towels to the east huts and sweep at the pier. | Follow five markers on the sand, boardwalk and pier and use E at each. | Partial. The locations change but the hat, guests and cleaning actions are represented by prompts. |
| Garage helper | Work on the Evo and pink Klara, test a scooter, wipe the mat and replace a mirror. | Visit five stops and ride a scooter to the alley mouth for the road test. | Partial. The repair and wiping actions use E. The test accepts any scooter. |
| Linh | Meet for tea at S1, sunset by the lake or a chat on the west bench. | Invite her, meet at the chosen spot and answer her question. | Yes. The conversations use afternoon or sunset light. |
| My | Meet after closing, ride together on Hải Âu 2 or eat by Vincom. | Meet at the shop or mall, or take My on the pillion for the cruise, then choose a reply. | Partial. The ride is playable. The song and food are conveyed in conversation. |
| Chi | Visit the smash yard, the pier at dusk or the village food stall. | Meet her and choose a reply at the selected location. | Partial. The dialogue describes a bat swing but the date still uses a conversation. |
| Trang | Pose by the tower at blue hour, the arches in the afternoon or the huts at five. | Visit the selected mark and answer the photo question in the specified light. | Partial. Framing and posing are dialogue choices. |

The date progression uses four regard stages per friend. Talking shows the current stage line. A gift consumes the item, with a larger increase for favourites. A good answer improves regard, and a second invitation that day gets the busy response. The class quiz topics, combat inputs and date branches above were checked against the authored rows and their handlers. The bilingual daily-life fixture samples each class, job and friend. It does not prove every answer, animation or possible trip.

## Objective run in the living town

On 1 January 2027 the public-cast slot `aim05` went from New Game to movement in free roam, by the radio and the broadcast. It used Godot 4.7.2 on the MacBook, Atum World `e5fad2e4` and Novino `83d7336` before the release-seven merge. All 17 planned quit and Continue pairs matched the saved progress. The driver saw 40 films and filmed exchanges without requesting a skip. It used the EC Van, beat Tú through nine gates, passed the guard without E and cornered Long after 3,436.49 m with 262.33 moving seconds in range, no impacts and an 11.09 m gap. The circuit threshold was 3,416.88 m.

**This was not an uninterrupted run.** The Mac mini connection interrupted the session after the M10 progress report. When it returned, the logs showed that the campaign had continued to M15. The last process had stopped at frame 18,441 of town-16. Its own error was a blocked road. The test driver steered the van into the projecting wall at (−992.04, 916.92) and exhausted the four road returns. The trace does not show the network failure causing that collision.

I corrected the robot to reverse farther and allow extra clearance on that bend. The same automatic slot restored the van at the wall with 63% cargo. It reached the gate with 48%, made the planned pier save and completed town-17. No hand or development save supplied progress. The extra process, the robot change and the later release merge mean this cannot certify an uninterrupted campaign on the merged revision.

The table counts 424,800 frames at 60 Hz, including both parts of the failed driving leg. Its first part contributes 18,390 frames from the first reported frame 51 through the stop. Four logged recovery calls in that part were on the road. The rest uses the controller’s step and partial-step counters. A retry is a failure or detention card. Loading, title selection and downtime are excluded. Times are rounded after summing the frames. They are play time, not elapsed test-machine time.

| Step | Play min | Retries | Road R | Foot R |
| --- | ---: | ---: | ---: | ---: |
| M0 ride_school | 2.13 | 0 | 0 | 0 |
| M0 read_probation | 0.80 | 0 | 0 | 0 |
| M1 check_cam | 1.23 | 0 | 0 | 0 |
| M1 pe_class | 0.84 | 0 | 0 | 0 |
| M1 chase_snitch | 3.93 | 0 | 0 | 1 |
| M1 spar_tam | 1.27 | 0 | 0 | 0 |
| M2 meet_my | 9.74 | 0 | 2 | 1 |
| M2 barista_shift | 1.08 | 0 | 0 | 0 |
| M2 patio_brawl | 0.60 | 0 | 0 | 0 |
| M2 escape_scooter | 0.61 | 0 | 0 | 1 |
| M3 go_brighton | 5.18 | 0 | 0 | 0 |
| M3 distract_brick | 0.08 | 0 | 0 | 0 |
| M3 scrap_ringers | 0.71 | 0 | 0 | 0 |
| M4 meet_court | 0.93 | 0 | 0 | 0 |
| M4 defeat_duc | 0.86 | 0 | 0 | 0 |
| M4 inspect_flyer | 0.73 | 0 | 0 | 0 |
| M5 swap_four | 1.36 | 0 | 0 | 0 |
| M5 lose_bql | 0.94 | 0 | 0 | 1 |
| M6 meet_chi | 5.27 | 0 | 0 | 0 |
| M6 smash_scooters | 0.13 | 0 | 0 | 0 |
| M6 getaway_vf7 | 0.87 | 0 | 0 | 0 |
| M7 grab_rig | 6.48 | 0 | 0 | 0 |
| M7 deliver_village | 4.55 | 0 | 0 | 0 |
| M8 race_tu | 8.50 | 0 | 0 | 0 |
| M8 brawl_crew | 2.58 | 0 | 0 | 0 |
| M9 brawl_vinuni | 4.99 | 0 | 0 | 0 |
| M9 return_card | 2.79 | 0 | 0 | 0 |
| M10 wear_vest | 0.20 | 0 | 0 | 0 |
| M10 swap_usb | 2.04 | 0 | 0 | 0 |
| M10 exit_plaza | 0.19 | 0 | 0 | 0 |
| M11 chase_vf9 | 8.69 | 0 | 1 | 0 |
| M11 shake_lockdown | 4.26 | 0 | 1 | 0 |
| M12 brawl_fountain | 1.01 | 0 | 0 | 0 |
| M12 wreck_vf9 | 0.19 | 0 | 0 | 0 |
| M12 read_invoice | 1.05 | 0 | 0 | 0 |
| M13 raid_saobien | 4.70 | 0 | 1 | 1 |
| M13 take_bands | 2.04 | 0 | 0 | 1 |
| M14 clear_bridge | 8.65 | 0 | 1 | 3 |
| M15 escort_van | 11.45 | 0 | 4 | 1 |
| M15 clear_gate | 0.67 | 0 | 0 | 0 |
| M16 sand_brawl | 0.88 | 0 | 0 | 0 |
| M16 confront_khanh | 0.94 | 0 | 0 | 0 |
| Epilogue | 1.85 | 0 | 0 | 0 |
| Total | 118.00 | 0 | 10 | 10 |

### What changed during verification

Earlier starts stopped on the school approach, on the way to the café and after restoring two smashed scooters. These attempts are outside the table. The test driver now checks pedestrians when choosing a passing side, leaves more room behind a stopped car, can reverse before a road return and looks near both ends of a disconnected route. On foot it can choose an open direction when a grid angle falls between two key combinations. The M6 failure also affected players. A fallen scooter could overlap the saved position. Clearing the wider footprint moved the player half a metre in the failing save, which then completed the three remaining strikes.

The school crossing also had a map error. The baked footway from (−1028.14, 52) to (−1022.49, 48.98) was an isolated 6.4 m path in a traffic lane. Neither end joined another path. Atum’s Strollers sampled it for spawns and turned walkers back at both ends. Novino now loads that line as a crossing, retaining the geometry and keeping spawn points off it. In twelve fills with a target population of 74, the peak within nine metres went from ten to zero. The corrected campaign reached school with zero road returns. Atum World is unchanged.

After the campaign, merge `679a2f7` brought in release seven, including the new shop, bench, villa, alley and date locations. The firecrackers use a separate transform on the lake walk at (−157, 132) beside Đường San Hô, lane 1579. Its label comes from the town road graph. The alternative controller replay got stuck near Tú, then resumed from its own automatic save. The driver can now finish a short approach on foot after a road return. It used E at (−157.42, 134.53) and reached M15. This replay skipped dialogue and is outside the main timing.

### Pictures and limits

I inspected seventeen public-cast pictures in `~/novino-pictures/objective/`. The first eleven cover PE, the mat, the café, the Brighton distraction and bag, the court transition, the two-star response, the scooter display and getaway, and loading and delivering the rig. They were made before the release-seven merge. The remaining six show the campus fight approach, badge handoff, lobby approach, pursuit, gardens and San Hô after the merge. They are single frames from separate replays, with the F9 curtain used between pictures. Some processes reported leftover objects or textures at shutdown.

The original lobby picture was entirely blue behind the HUD. The outdoor projection surface stood across the camera. The screen now appears at lecture size behind the USB station once the guard has spoken. The replacement from the same save shows the orange vest and canopy. The player’s back hides the cups from this angle. Trang’s handoff shows the tray. Grass protrudes at one edge of the mat. The Brighton fence crosses the camera after the fight, the camera misses the mounted guard at Vincom, and the night pictures are dark at the loading bay, gardens and decoy. The guard fixture checks the mount and dismount. The vehicle test checks the pursuit car’s white paint directly.

The unmodified guard budget was exceeded under load on two earlier checks. The merged run passed, with quiet stretches of 0.48, 0.48 and 0.73 ms against the 1 ms limit. The F9 test covers a jump while the curtain is opaque and checks nearby terrain and collision. It does not establish faster loading. The campaign used the EC Van. A separate wheels test drove the VinBus under power on the 3,672.74 m bay-to-village route, with a restore after departure. It stopped 9.70 m from the goal with the same load. That drive used the furnished town without ambient traffic. The mission fixture separately checked the bus choice and roadblocks. There was no uninterrupted campaign after the merge.

After the final scene changes, the MacBook passed the story-places check for 14 places, 14 shops and 102 objects. The four mission groups covered M0–4, M5–8, M9–12 and M13–16 with no failures or missing lines. The fixture checks each fight’s retry marker as well as restores inside the changed steps. The test of My’s second date checked both languages, the moving scooter, the passenger and the conversation. The final coaching test checks that Tám’s praise is already visible at second 24. The four cues get 7.5 seconds each, so the mission stinger cannot hide the last one immediately.

When the bus test first drove the full route, the combined suite also carried the bus into the following pursuit and lost Long. The pursuit fixture now restores the same fresh Evo that starts the standalone chase. This change is confined to the test. All wheels cases, the jump with the test curtain and the six story-runtime walks passed. The live campaign used the VF 7 for Long’s pursuit. The suite does not establish that a VinBus can keep up with him.

## One ride after the story

Use a new test slot for this pair of commands. The mission fixture plays through the bus epilogue and writes the resulting save. The controller chooses Continue, collects the vehicle with the ordinary keys, drives to Brighton, parks and walks through the gate in both directions.

    sh tools/mac.sh test tests/play_missions.gd -- --from 13 --to 16 --save-free ridehome
    sh tools/mac.sh test tests/play_through.gd --fixed-fps 60 -- --play --parts driving --no-poses --slot ridehome --continue --free-ride

## Release seven in the living town

The public-cast slot `nvs7047` went from New Game through all 42 objectives, the broadcast, the last bus and movement in free roam on 2 January 2027. Godot 4.7.2 ran on acer-aspire with Atum World `36a6cab4` and the release-seven town at `9e84165` plus the changes below. All eleven parts were active, with poses. At the first playable moment the trace counted 82 ambient vehicles, 219 parked vehicles and 73 walkers. The main route saw 40 films and filmed conversations without a skip.

**About 117.6 minutes of play.** The trace accounts for 423,269 frames at 60 Hz, of which about 90.9 minutes were walking, riding or driving. The table adds the partial steps on both sides of Quit. A try starts at one and goes up on a lost fight, failed objective or detention card. R on the road returns the vehicle to a lane. R on foot returns the player to their vehicle, sometimes across town. Times are rounded after addition. Boot times, title selection, waits for the machine, extra replays and drawing are excluded.

This was a connected development run across changes and restarts. These details matter when comparing times.

- At school the robot pressed R before its planned pause, putting it back at the scooter. Continue caught the wrong location. F9 then read the same run’s F5 save from the first playable moment after PE. The game quit again and Continue restored the yard at (−1063.72, 77.68). Both pauses count. A process that overlapped a test data sync reported read errors while loading the town. I discarded that process and repeated the leg from the unchanged yard save.
- The new crew position made the walk to Trang shorter than the old 767-frame pause. The robot reached her in 724 travel frames, took the badge and started towards the lobby. I stopped my process on that approach and continued from its own automatic save at (−472.59, 763.34). The table counts the first 1,200 frames of that walk through the last report, leaving up to 20 seconds unlogged. The revised M9 cut at 180 playable frames passed separately from the same run’s F5 save. A missed interruption now stops the test immediately.
- M10 quit inside the lobby after the guard accepted the tray. Continue restored the open route from (−613.09, 621.57), then the robot walked through the gate, up to the USB station at 3.03 m, down and outside. The marker previously pointed through the wall below the gallery. It now follows the door, wide gate and stair in both directions. The USB offer can no longer be reached from downstairs. A later fixture also checked the detour past the benches, where the marker must lead to the gate instead of through the glass fence.
- The main trace includes the long M11 walk and the old M12 car placement described below. The VinUni floor height was corrected after M9. The separate controller replay from its approach save beat both waves and reached the card handoff again. No mission fixture, edited save, forced fight or direct placement supplied progress.

| Step | Play min | Tries | Road R | Foot R |
| --- | ---: | ---: | ---: | ---: |
| M0 ride_school | 2.05 | 1 | 0 | 0 |
| M0 read_probation | 0.79 | 1 | 0 | 0 |
| M1 check_cam | 1.23 | 1 | 0 | 0 |
| M1 pe_class | 1.10 | 1 | 0 | 0 |
| M1 chase_snitch | 4.48 | 1 | 0 | 3 |
| M1 spar_tam | 1.27 | 1 | 0 | 0 |
| M2 meet_my | 8.94 | 1 | 1 | 1 |
| M2 barista_shift | 1.06 | 1 | 0 | 0 |
| M2 patio_brawl | 0.59 | 1 | 0 | 0 |
| M2 escape_scooter | 0.62 | 1 | 0 | 1 |
| M3 go_brighton | 5.41 | 1 | 0 | 0 |
| M3 distract_brick | 0.09 | 1 | 0 | 0 |
| M3 scrap_ringers | 0.89 | 1 | 0 | 0 |
| M4 meet_court | 0.70 | 1 | 0 | 0 |
| M4 defeat_duc | 0.99 | 1 | 0 | 0 |
| M4 inspect_flyer | 0.72 | 1 | 0 | 0 |
| M5 swap_four | 1.36 | 1 | 0 | 0 |
| M5 lose_bql | 0.50 | 1 | 0 | 1 |
| M6 meet_chi | 7.00 | 1 | 0 | 1 |
| M6 smash_scooters | 0.16 | 1 | 0 | 0 |
| M6 getaway_vf7 | 0.88 | 1 | 0 | 0 |
| M7 grab_rig | 4.83 | 1 | 0 | 0 |
| M7 deliver_village | 4.67 | 1 | 0 | 0 |
| M8 race_tu | 8.86 | 1 | 0 | 0 |
| M8 brawl_crew | 2.51 | 1 | 0 | 0 |
| M9 brawl_vinuni | 2.69 | 1 | 0 | 0 |
| M9 return_card | 0.53 | 1 | 0 | 0 |
| M10 wear_vest | 0.20 | 1 | 0 | 0 |
| M10 swap_usb | 2.39 | 1 | 0 | 0 |
| M10 exit_plaza | 0.38 | 1 | 0 | 0 |
| M11 chase_vf9 | 8.62 | 1 | 1 | 0 |
| M11 shake_lockdown | 9.54 | 1 | 3 | 0 |
| M12 brawl_fountain | 0.95 | 1 | 0 | 0 |
| M12 wreck_vf9 | 0.19 | 1 | 0 | 0 |
| M12 read_invoice | 1.04 | 1 | 0 | 0 |
| M13 raid_saobien | 2.45 | 1 | 1 | 1 |
| M13 take_bands | 1.76 | 1 | 0 | 1 |
| M14 clear_bridge | 9.23 | 1 | 1 | 3 |
| M15 escort_van | 11.69 | 1 | 2 | 1 |
| M15 clear_gate | 0.61 | 1 | 0 | 0 |
| M16 sand_brawl | 0.84 | 1 | 0 | 0 |
| M16 confront_khanh | 0.93 | 1 | 0 | 0 |
| Epilogue | 1.85 | 1 | 0 | 0 |
| Total | 117.57 | 43 | 9 | 13 |

### What stood out

- The café trip took 8.94 minutes. R after an attempted pass put the scooter on the opposite carriageway. The robot followed a long loop back. Finding Chi took another 7.00 minutes. Long journeys on the directed roads dominate the middle of the game, especially if the player always returns to the last vehicle.
- The three jocks fought on the patio, between the tables. At VinUni both waves fought along the columns. The existing traffic pause and parking exclusion keep cars out. Neither fight needed a retry. A public-cast picture of M9 showed shoes sinking into the stone. After giving the walker and fight mesh the same height as the slabs, the same shot showed the shoes on the paving. The lobby fixture also checks starting space, the ring edge in 120 directions at each place, and the view against 48 column positions.
- The midnight race step took 8.86 minutes including the trip to the grid. All nine gate markers led to a first-try win. The VF 9 pursuit took 8.62 minutes including the approach. The trace shows 3,436.47 m against a required 3,416.88 m, 279.9 moving seconds in range, zero impacts and an 11.10 m final gap. A person would have to keep sight of Long through the traffic without the robot’s precise readings.
- Both bridge approaches needed R near (288, −196). The controller took the tight U-turn at the end of Ngọc Trai 5 too wide and ran into the street furniture. The lane centreline itself clears it. The radio route includes three trips and took 9.23 minutes.
- M15 was longest at 11.69 minutes. Collecting the van meant another 3.53 km road route. The loaded drive started with a collision near the village and needed R there and again near (461, 960). The van reached the gate with 78% showing. The last fights were short by comparison.

### Other paths from the same F5 saves

The extra legs use Escape to skip films. They start from the hand saves at the beginning of the named steps. The decoy ends on reaching M15. Both other endings include the standoff, final scene, bus, ending fact and movement in free roam. They are outside the main total.

| Path | Frames | Play min | Tries | Road R | Foot R |
| --- | ---: | ---: | ---: | ---: | ---: |
| M14 Tú’s decoy on San Hô | 22,970 | 6.38 | 1 | 1 | 2 |
| M16 pier duel | 3,900 | 1.08 | 1 | 0 | 0 |
| M16 deal | 2,740 | 0.76 | 1 | 0 | 0 |

### What the robot knows

It clicks the menus and sends keys and mouse buttons. It reads the exact world positions behind the HUD plates, even when only an edge arrow shows. It knows the lane graph, collision map, dimensions and positions of traffic, and precise opponent locations. It can plan paths around fences, sample the next curve, follow the trail of Long’s marker, read drink identifiers and time counters by frame. People have to interpret the view and the words. The controller’s deliberate misses are no measure of human difficulty. The headless run keeps traffic, weather logic, guards, poses and combat but cannot judge continuous rendering, sound or readability. The MacBook pictures of the two fights are still frames.

Use the living-town commands above with a fresh slot, `NOVINO_MAC=acer-aspire` and the matching engine. The numbered legs now choose the first playable moment after PE, an earlier point on the short walk to Trang and the moment the guard has checked the badge. Keep the same copy for all legs. A full sync while a process is running can briefly remove the links to the town data.

### Two lessons from the lake and the fountain

The M11 escape controller used to abandon its car after two road returns even on the far shore. It did this 1.4 km from the fountain and took 9.54 minutes to get there. It now finishes on foot after two such returns only within 180 m. A separate replay from the start of the escape reached the fountain in 4.62 minutes, including two R presses. It met different traffic. The replay includes one takeover from G and one further stall, so it did not trigger the new distance test.

The first two M12 trunk hits landed near (−666, 590). Continue kept both hits but the plate now pointed 11 m from the player at (−656, 597). Long’s VF 9 had been parked at the end of his drive. On load it was staged again at another mark. Saves of the fight and the trunk step now carry the parked body transform in the optional field `novino.parked_vf9`. The game checks the spot for obstructions as usual. Older saves retain the previous fallback when no transform exists. The mission fixture now loads after two hits and checks the last strike is offered at the same car position to within 10 cm.

### Final checks and an open practice issue

On acer-aspire the public cast passed `test_fences -- --play --cheap`, `test_lobby -- --play`, the lobby load check, `test_sandbox_host -- --spar --court --finish`, `test_wheels`, `story_places` and the full `test_arena`. All four groups of `play_missions` (0–4, 5–8, 9–12 and 13–16) reported zero failures and no missing spoken lines in both current and `--release-six` mode. The offline workflow commands passed. Some Godot processes still reported objects and four resources in use on exit, and the drawn runs reported seven texture RIDs.

An earlier guard test exceeded its 1 ms budget in all three measurements. The final `test_guards` run on 2 January at 07:36 ICT reported zero errors and quiet stretches of 0.52, 0.52 and 0.57 ms. The Acer’s one-, five- and fifteen-minute loads were 2.84, 4.28 and 9.66 at the start and 2.90, 4.20 and 9.52 at the end. These are test conditions only.

**Open in practice.** An intermediate full arena run stopped when Chú Tám’s fallen hips measured (−1.31, 0.50, −10.62). The three subsequent failures were the missing surrender and end checks for that interrupted fight. The 24 deliberate edge throws passed in the same process. Fourteen focused replays (eight at fixed 60 Hz and six at normal speed) and the next full run passed. The original failure stopped the test before the next physics update, so it is unknown whether he would have stayed outside. The test still fails at the same threshold and now records the following six physics samples for diagnosis. This did not occur in the campaign.

## Release eight in the living town

The public-cast slot `reight0102` went from New Game through all 42 objectives, the broadcast, the last bus and movement in free roam on 2 January 2027, 15:33 to 16:16 ICT. Godot 4.7.2 ran on the MacBook with Atum World `577f2ebb` and the code of `main` (`66de190`). Legs 0 to 10 are that code alone. Leg 11 stopped in the lobby of M10 three times out of three; from there on the copy had the mended marker below. At the start the town had 82 drivers, 236 parked vehicles and 72 walkers. The decoy of M14 and the two other endings (`pier_clean`, `deal`) were played from saves of the same run.

**About 126 minutes of play** (454,436 frames at 60 Hz), of which about 99 were walking, riding or driving. The columns mean what they mean in the table of release seven.

| Step | Play min | Tries | Road R | Foot R |
| --- | ---: | ---: | ---: | ---: |
| M0 ride_school | 2.05 | 1 | 0 | 0 |
| M0 read_probation | 0.79 | 1 | 0 | 0 |
| M1 check_cam | 1.23 | 1 | 0 | 0 |
| M1 pe_class | 1.08 | 1 | 0 | 0 |
| M1 chase_snitch | 4.46 | 1 | 0 | 2 |
| M1 spar_tam | 1.27 | 1 | 0 | 0 |
| M2 meet_my | 9.00 | 1 | 1 | 1 |
| M2 barista_shift | 1.07 | 1 | 0 | 0 |
| M2 patio_brawl | 0.59 | 1 | 0 | 0 |
| M2 escape_scooter | 0.62 | 1 | 0 | 1 |
| M3 go_brighton | 12.87 | 1 | 3 | 2 |
| M3 distract_brick | 0.09 | 1 | 0 | 0 |
| M3 scrap_ringers | 0.90 | 1 | 0 | 0 |
| M4 meet_court | 0.70 | 1 | 0 | 0 |
| M4 defeat_duc | 0.81 | 1 | 0 | 0 |
| M4 inspect_flyer | 0.74 | 1 | 0 | 0 |
| M5 swap_four | 1.35 | 1 | 0 | 0 |
| M5 lose_bql | 0.50 | 1 | 0 | 1 |
| M6 meet_chi | 6.35 | 1 | 0 | 0 |
| M6 smash_scooters | 0.16 | 1 | 0 | 0 |
| M6 getaway_vf7 | 0.84 | 1 | 0 | 0 |
| M7 grab_rig | 4.81 | 1 | 1 | 0 |
| M7 deliver_village | 5.27 | 1 | 1 | 0 |
| M8 race_tu | 15.07 | 4 | 0 | 1 |
| M8 brawl_crew | 2.39 | 1 | 0 | 0 |
| M9 brawl_vinuni | 2.67 | 1 | 0 | 0 |
| M9 return_card | 0.53 | 1 | 0 | 0 |
| M10 wear_vest | 0.20 | 1 | 0 | 0 |
| M10 swap_usb | 2.16 | 1 | 0 | 0 |
| M10 exit_plaza | 0.39 | 1 | 0 | 0 |
| M11 chase_vf9 | 7.93 | 1 | 1 | 0 |
| M11 shake_lockdown | 4.00 | 1 | 1 | 0 |
| M12 brawl_fountain | 0.98 | 1 | 0 | 0 |
| M12 wreck_vf9 | 0.16 | 1 | 0 | 0 |
| M12 read_invoice | 1.05 | 1 | 0 | 0 |
| M13 raid_saobien | 4.67 | 1 | 0 | 1 |
| M13 take_bands | 1.66 | 1 | 0 | 1 |
| M14 clear_bridge | 8.75 | 1 | 1 | 3 |
| M15 escort_van | 11.90 | 1 | 3 | 1 |
| M15 clear_gate | 0.61 | 1 | 0 | 0 |
| M16 sand_brawl | 0.84 | 1 | 0 | 0 |
| M16 confront_khanh | 0.93 | 1 | 0 | 0 |
| Epilogue | 1.80 | 1 | 0 | 0 |
| Total | 126.23 | 46 | 12 | 14 |

### What it found

- **M10, the marker on the lobby's stair** jumped between "up the stair" and "the foot of the stair" on the first step, and again at the top. The robot followed it up and down and never arrived. A person can climb on. Mended, and `test_lobby` follows the marker from nine directions of the view.
- **M8, the race took four tries.** It was lost at the last gate each time, by 30 to 130 m, and Tú rode as hard after each loss. The run of release seven won the first try with the same robot, so a little traffic decides it. Now each loss makes him 4 % slower, three times at most (93, 97, 100 and 104 seconds for his lap), until the player wins. `test_wheels` checks it.
- **M11, two errors "The target vector can't be zero"**: Long's VF 9 looked for a gap in the traffic past the end of its road, where the road had no direction. Mended with a check in `test_wheels`.
- **M3, the ride to Brighton took 12.87 minutes instead of 5.41.** No road is blocked. The robot takes the corner near (1330, 278) too wide and hits the street furniture, R puts it on the opposite carriageway, and it goes around the same block four times. That is a limit of the robot.
- Every process still reports four resources in use at its exit, as before.

## The same steps with the VinBus

`--bus` lets the robot take the VinBus for every trip over 600 m on which the game allows it and the stops help. It goes to a stop on its own ride or on foot, presses
E and Enter, and goes on from the other stop. Seven steps were played on 2 January 2027, 16:45 to 16:58 ICT, each from release eight's save at its start, once with the bus and once
without, on the same code (branch of OR-22, Atum World `0191d3ab`, living town, public cast, cutscenes skipped).

| Step | Without, min | With the bus, min | Saved |
| --- | ---: | ---: | ---: |
| M2 meet_my | 6.71 | 3.41 | 3.30 |
| M3 go_brighton | 4.72 | 0.47 | 4.24 |
| M6 meet_chi | 5.50 | 1.66 | 3.84 |
| M7 grab_rig | 4.68 | 0.75 | 3.93 |
| M8 race_tu | 8.21 | 5.30 | 2.91 |
| M13 raid_saobien | 4.03 | 1.90 | 2.12 |
| M14 clear_bridge (radio) | 7.51 | 4.79 | 2.73 |
| **Together** | **41.36** | **18.28** | **23.07** |

These are single runs, and the robot's driving varies: release eight needed 12.87 minutes for go_brighton. In meet_my and race_tu it starts in the village, which has no stop, so it rides
some minutes to the first one. In raid_saobien it first has to lose the guards. Time behind the curtain counts as a few frames here; on the MacBook a whole ride with its loading took four seconds.

```sh
sh tools/mac.sh test tests/play_through.gd --fixed-fps 60 -- --play --slot NAME --screen --bus --from-save m2_clock_in-meet_my --skip --stop barista_shift
```
