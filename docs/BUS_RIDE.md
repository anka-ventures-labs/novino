# The VinBus from stop to stop

Backlog OR-22, approved by the owner on 2027-01-02. At any of the 39 VinBus stops of the town the player gets on and is at another stop a few seconds later.
It costs nothing. Only the trip is skipped, never a scene, a talk or a fight.

| File | What it does |
| --- | --- |
| `game/place/bus_ride.gd` | The stops, whether one may ride, the ride, where things stand at the other end |
| `game/ui/bus.gd`, `game/ui/bus_map.gd` | The list, and the small map beside it |
| `game/data/novino/bus_ride.json` | The decision for each step of the story, and the few numbers |
| `game/data/novino/bus_stops.json` | The ids of the stops (Neon). Names are `stop.<id>` in `story/loc` |
| `game/data/novino/bus_map.json` | The water on the map, written by `tests/find_bus_stops.gd -- --water` |

`game/data/buses.json` of the town base has the lane and the place of each stop. If the two files do not name the same places, the game reports an error and
offers no bus.

## At a stop

On foot, within 2.6 m of where one waits, `[E]` opens the list. What a mission offers at the same place comes first. Between a stop
and a shop, whichever is nearer counts. Where one waits is found
when it is needed: the kerb beside the lane, one metre behind it, on raised pavement with room for a body, and some steps along where a tree, a table or a
person is. `tests/find_bus_stops.gd` has looked at all 39: every one has pavement, a way out, room for a scooter and for the bus. No stop needed a number of
its own. Parked cars now keep clear of the stops (`life.gd`).

When the goal is more than 600 m away, the bus helps and a stop is within 200 m, a plate stands over that stop, and once per game a line says so. The
fact `shown.bus_hint` in the save remembers it. Without a far goal the plate shows from 30 m. The plate of the goal stays the only one that follows the
player round the edge of the picture. The nearest stop is looked for four times a second. Nothing else costs anything where no stop is near.

![A stop by day, with its plate](pictures/bus/stop_day.jpg)
![A stop at night](pictures/bus/stop_night.jpg)

## The list

![The list](pictures/bus/list_en.jpg)
![The list on a phone, in Vietnamese](pictures/bus/phone_vi.jpg)

The stop nearest to the goal is on top with a flag. The others follow by their distance from the goal, or from here if there is none. The
metres are from the stop to the goal, in a straight line. Whatever is looked at is on the map. With a mouse or a finger the first press looks and the second
one rides, as does the yellow button. With keys and a gamepad Enter or A rides at once, and Esc or B stays.

## The ride

1. The picture dips. A bus of the line stands at the kerb with open doors, and the player walks to it. This lasts 1.3 s, or until any key is pressed.
2. The curtain closes. Behind it the neighbourhood of the other stop is loaded as for a saved game.
3. The player stands on the pavement, the bus is beside them with open doors, shuts them and pulls away with its blinker on.

The bus is a real one of `life.gd`, with the doors and the leaving of Atum World's `streets/buses.gd`. Cars in its place are sent off behind the curtain.
The game saves itself after the arrival.

![Getting on](pictures/bus/boarding.jpg)
![The other end](pictures/bus/arrival.jpg)

**The own vehicle comes along**, scooter or car, whatever R leads to. It is parked on free pavement beside the stop, in view if there is room. A vehicle of a
mission stays where it is, and then the own scooter comes. The line about the scooter is said only if it is a scooter or a bike. If there is no free
ground within 24 m, the vehicle stays behind and nothing is said.

**Time** goes on by the way along the lanes at 25 km/h. A mission that has set the hour keeps it, and so does a clock that is held.

## When there is no bus

A press then gives one of Neon's three lines: guards are after the player (`no_chase`); a date, or Nam who waits for his ride (`no_company`); or a task
whose ride is the task itself, a delivery, a shift (`no_task`). A step refuses the bus if its way has a pursuer, a clock, a passenger or a vehicle
that must arrive. "Until" means: until the thing named is done, then no longer.

| Step | Bus | Why |
| --- | --- | --- |
| `m0_eighteen/ride_school` | **no** | The ride with Nam on the back is the lesson itself |
| `m0_eighteen/read_probation` | yes | Read on the spot |
| `m1_first_bell/check_cam` | yes | Read on the spot |
| `m1_first_bell/pe_class` | yes | The class begins at its desk in the yard, with a press |
| `m1_first_bell/chase_snitch` | **no** | The prefect is run after, and the guard is shaken off on the way to the village |
| `m1_first_bell/spar_tam` | yes | The drill begins at the mat, with a press |
| `m2_clock_in/meet_my` | yes | The talk begins beside My, with a press |
| `m2_clock_in/barista_shift` | yes | The shift begins at the counter; during it activities.gd is busy and that refuses by itself |
| `m2_clock_in/patio_brawl` | yes | The jocks wait on the patio and the talk begins within 9 m |
| `m2_clock_in/escape_scooter` | **no** | Losing the patrol on a vehicle is the task |
| `m3_brighton/go_brighton` | yes | Counts within 15 m of the gate; the stop is 40 m away |
| `m3_brighton/distract_brick` | yes | The guard stays on the bench until something is thrown |
| `m3_brighton/scrap_ringers` | yes | The ringers wait at the gate |
| `m4_court_rules/meet_court` | yes | Counts on foot on the court itself |
| `m4_court_rules/defeat_duc` | yes | Waits on the court |
| `m4_court_rules/inspect_flyer` | yes | Read on the spot |
| `m5_banner_swap/swap_four` | yes | Four boards on the plaza, each with a press |
| `m5_banner_swap/lose_bql` | **no** | Outrunning the patrol is the task |
| `m6_bat_plastic/meet_chi` | yes | The talk begins beside Chi, with a press |
| `m6_bat_plastic/smash_scooters` | yes | The scooters stand where they are |
| `m6_bat_plastic/getaway_vf7` | **no** | Driving Chi away is the task |
| `m7_bus_hijink/grab_rig` | until | The speakers wait in the bay. Once loaded, the van has to be driven |
| `m7_bus_hijink/deliver_village` | **no** | The van and its load have to arrive |
| `m8_midnight_haiau/race_tu` | until | Tú waits at the line. The race itself is ridden The hour stays. |
| `m8_midnight_haiau/brawl_crew` | yes | The crew waits on the forecourt The hour stays. |
| `m9_golden_hour/brawl_vinuni` | yes | The talk begins within 8 m of the lawn |
| `m9_golden_hour/return_card` | yes | Trang waits by the arches |
| `m10_intern/wear_vest` | yes | Trang hands the tray over with a press |
| `m10_intern/swap_usb` | yes | The tray comes along. Inside everything is done on foot |
| `m10_intern/exit_plaza` | yes | Counts at the fountain before the door |
| `m11_lake_loop/chase_vf9` | **no** | The chase needs the player at the wheel |
| `m11_lake_loop/shake_lockdown` | **no** | Driving past the cones is the task |
| `m12_under_the_star/brawl_fountain` | yes | Long waits at the fountain |
| `m12_under_the_star/wreck_vf9` | yes | The car stands where the chase ended |
| `m12_under_the_star/read_invoice` | yes | Read on the spot |
| `m13_wristband_run/raid_saobien` | yes | The prefects wait at the shop, the talk begins within 10 m |
| `m13_wristband_run/take_bands` | until | Until the bands are taken. The escape through the pool gardens is run |
| `m14_tea_break/clear_bridge` | yes | Fetching the radio and carrying the firecrackers have no pursuer, no clock and no vehicle; every talk and the decoy itself stay |
| `m15_speakers_sand/escort_van` | **no** | The van and its speakers have to arrive whole |
| `m15_speakers_sand/clear_gate` | yes | The bouncers wait at the gate |
| `m16_last_bell_pier/sand_brawl` | yes | The fight begins within 12 m of the huts |
| `m16_last_bell_pier/confront_khanh` | yes | Khánh waits on the pier |

In M14 two people wait at once. The list then begins with the stop of the first plate. The other stops are on the map.

The lagoon and the village have no stop in the town's data. The nearest ones are at their edges.

## How to check it

```sh
export NOVINO_ATUM_LOCAL=/Volumes/NovinoBuild/atum-fourth
sh tools/mac.sh test tests/test_bus_ride.gd                     # all parts, or -- --only stops|list|rides|refused|saved|words|steps
sh tools/mac.sh test tests/play_missions.gd -- --by-bus         # the missions, with the bus wherever it is allowed
sh tools/mac.sh draw OUT tests/look_bus.gd -- --play --middle   # the pictures
sh tools/mac.sh test tests/play_through.gd --fixed-fps 60 -- --bus ...   # the robot takes it too, docs/PLAYTHROUGH.md
```
