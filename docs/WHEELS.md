# Story vehicles

Add one child from `res://place/wheels.gd`. Call `setup(sandbox)` once after Driving, then `tick(dt)` after motion each free physics tick. The host sets the hour, heat, roadblocks, HUD and story facts. `stop()` clears the event, marks, props and story parking. Call it **before** restoring Ride or abandoning a mission. A vehicle already taken by the player belongs to Ride, as do the player's previous parked returns.

| When | Call and observe |
| --- | --- |
| M6 showcase | `ids = showcase()` gives five Evo200 ids and a VF 7 id at index 5. Keep them through the getaway. Ordinary `driving.strike(at)` emits `marked("m6", n, 5)` once per bike. After ordinary borrowing, `driving(ids[5])` on Wheels checks the actual getaway car. |
| M7 Vincom | The last speaker brings up a choice between `Wheels.VAN` and `Wheels.BUS`. A dedicated empty vehicle stands at the bay. Call `load(id)` and check `loaded(id)`. Both cabinets follow the borrowed vehicle. Only the chosen vehicle can deliver, with no heat, within 15 m at less than 0.5 m/s. Ride keeps its parked identity after another loan. The M7 cargo link uses that identity on Continue. |
| M8 at midnight | With a seated scooter at haiau_start call `race("m8")`. Display `ceil(state().countdown)` while positive. Guide via `state().next` or `course.line`. Expect `marked("m8", n, 9)` and `won("m8")` or `lost("m8", "beaten")`. State includes time, length, progress (player), at and metres (Tú). Call `stop()` after a win too, or Tú and the scooter stay on the road where they were. |
| M11 lake | Start a driver at ngoc_trai_lake_walk facing northeast and call `chase("m11")`. Follow `state().at`. The gap, away, close and rams fields track the pursuit. More than 12 continuous seconds beyond 160 m gives `lost("m11", "gap")`. An unchallenged finish gives "escaped". Long must reach San Hô after rounding the east shore. He brakes only after that point and either 45 cumulative seconds within 25 m with both vehicles moving or three impacts. A save during flight retains both distances, the pursuit clock and impacts. Set m11.cornered on `cornered("m11")`. **Keep ticking** through his pause and onward drive. `parked(vehicle_id)` gives the VF 9 at the fountain. Check the player's arrival separately. If the player reaches the fountain first, `arrive()` parks Long's car there at once, so that nobody has to stand a second one beside it. |
| M12 boot | Keep the parked car, or on a fresh start use `stand(Wheels.VF9, "technopark_fountain", 0.16)`. After three strikes and a 0.6 s lift, `opened(vehicle_id)` signals m12.trunk_open. |
| M15 village | Call `escort("m15")`. This stages a loaded EC Van at Old Village or turns the delivered one around. Get its id from `state().vehicle`. Impacts above 5 m/s lower `state().load` from 1. `lost("m15", "load")` at zero, `won("m15")` inside 18 m with the van. |

`stand(folder, at, yaw, more = {})` takes a full resource folder, anchor or Vector3, radians and optional id, paint and locked fields. It returns an id or an empty string if there is no space. `vehicle(id)` returns the axle Transform3D. The van and VF 9 exterior models lack rear joints, so fitted hatches and liners cover their fixed rears. Driving supplies traffic footprints and borrowed/struck_story signals, skips locked donors and permits show bike blows. Life retains story_vehicle rows across parking refreshes.

`retry()` restages M8, M11 or M15. Reset the player's approach for M11. For other events call stand/showcase again after stop. `route(a,b)` returns lane points between anchors or Vector3s. The Old Village guide shares the narrow road at the alley mouth. `beacon(at)` moves one mark, null removes it. `throw(from, velocity, kind)` takes world vectors and stone, bottle or cone. Forward the first `landed(at, kind, on)` to Guards.lure as needed. The last argument is a hull id or the hit body.

Run `NOVINO_LIMIT=90 sh tools/mac.sh test tests/test_wheels.gd` with optional `-- --only race|traffic|van|chase|ram|scooters|throw|handover` (choose one; `handover` checks what missions leave behind). Draw with `sh tools/mac.sh draw OUT tests/test_wheels.gd -- --only draw --cheap`. Scripted Ride inputs in the furnished town took 86.8 s for 1,344 m, with 23.6 m left for Tú. He took 93.25 s against a stationary rider. On the longer lake route the chase stopped at 232 seconds and parked at 380.5 seconds. Traffic is tested separately. Long checks a passing lane after 1.4 seconds at a standstill. Tú still waits for clearance.

**Long can be caught again after a mistake.** Both cars take corners at the same speed, so ground lost in one bend would be lost for good. While the player is 22 to 110 m behind, Long drives at 78 % of the usual speed. Closer than 22 m Long flees at full speed, and the 45 seconds of close driving still have to be earned.

## Passengers and retries

Chi boards the VF 7 for the getaway. Once aboard, she leaves it when the player gets out and takes the front passenger seat if the player changes cars. My waits at the invitation or where she got off. The player must collect her nearby on a scooter with a pillion seat. Reaching the end of the ride alone does not finish the date.

Long first tries the usual passing manoeuvre. If the player's stationary vehicle pins him for more than twelve seconds, the pursuit ends with the existing escape result. Blocking him does not earn time keeping pace. A retry offers the VF 7 at TechnoPark again unless the player still has that vehicle.

## Chú Tám's workshop

After M1 grants `village.unlocked`, approach the shack from the lane on foot
or on the original Evo. E at the customization prompt opens the workshop.
The training mat and the garage shift keep their own prompts. The workshop
is always usable. Chú Tám is there during the garage shift (09:00–20:00)
and responds only to an actual change. F8 swaps languages in the open menu.
Use the arrows and Enter, click, or use the D-pad and A. Back, Esc or B
discards the preview. The yellow Evo200 swatch restores the original finish.

English/Art opens the decals. The crew sticker also requires `race.m8.won`.
The six colours require the M8 reward `garage.custom_paint`. Two
`shown.custom.*.unlocked` facts remember the first free HUD line after each
unlock. A save predating the workshop gets the original finish, no sticker
and the unlocks earned by that campaign.

`novino.scooter` holds only two ids. `place/workshop.gd` also updates Ride's
paint record for the original `ride 0` (active or parked), leaving other
Evos alone. A fresh full model gets its sticker when Driving resumes,
borrows or draws. Atum's distant traffic batches only take a pigment.
`place/scooter.gd` draws the six SVGs into mipmapped textures and sets the
vehicle's own paint parameters. The overlay on `body_paint` follows the
panel's triangles and damage and faces its letters out on either flank.
The plaza handoff uses this same finish. The preview uses its own lit Evo.

On the MacBook run `sh tools/mac.sh test tests/test_workshop.gd` and
`sh tools/mac.sh draw OUT tests/look_workshop.gd -- --play --cheap`.
The latter uses the Wheels town fixture with Novino's lighting and draws
both languages and both sides of three finishes. The combined Wheels test
restores its initial scooter before the handover case, since a previous
case leaves the player in a getaway car.
