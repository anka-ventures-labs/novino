# Story vehicles

Add a single `Wheels.new()` child, call `setup(sandbox)` after Driving is ready and `tick(dt)` once after motion while free. The mission host controls time of day, approach, HUD, story facts and retries. Use `stop()` before leaving an event and on restore. Calls and signals use short ids.

For M8, call `race("m8")` at haiau_start with the player seated on a scooter. The grid holds the rider during `state().countdown` (seconds). Follow `course.line` or `state().next`. The other fields include n, of, time, length, metres (Tú), progress (player), at (rival) and result. Nine gates emit `marked("m8", n, 9)`, then `won("m8")` or `lost("m8", "beaten")`. Call `retry()` to restage. Driving.in_the_way exposes the rival to traffic. No traffic rows are removed.

`route(a,b)` accepts anchor keys or world positions and returns a PackedVector3Array following the lane graph from the closest street to the closest street. `point(key)` gives the anchor itself. The M8 waypoint is the forecourt side of Đường Sao Biển on the return leg.

Run `NOVINO_LIMIT=90 sh tools/mac.sh test tests/test_wheels.gd -- --only race`. On the real town with furniture and no ambient traffic, the scripted player steered the Evo200 over 1,344 m in 86.8 s with 23.6 m left for Tú. He took 93.25 s against a stationary player. Countdown excluded. The test applies Ride controls at 10 Hz. Live traffic can change the times.
