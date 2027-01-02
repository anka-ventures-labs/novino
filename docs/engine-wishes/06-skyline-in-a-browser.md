# In a browser the lakes mirror no town, and walking beside one stutters

`environment/skyline.gd` tells water and wet streets what stands round the eye. Two things in it are made for a computer with threads and a full renderer.

1. **The picture of the roofs has numbers of 32 bits (`FORMAT_RGF`), and `lagoon/still.gdshader` reads it with `filter_linear`.** WebGL 2 has no such picture: it counts as incomplete and reads as black. The lakes then mirror sky alone, as if no house stood beside them. Seen in Chrome 159 on a GeForce GTX 1650. Halves (`FORMAT_RGH`) can be blended everywhere and are fine enough.
2. **Without threads `WorkerThreadPool.add_task` does the work at once.** In Ocean Park (5,797 walls, 7,808 lamps, 2,038 of them by water) the lamps take 1 to 19 ms on a desktop computer and the roofs 3 to 6 ms, all within one frame, and the lamps again after each metre. A browser takes two to three times as long. On a scooter beside a lake that is several frames a second which come late.

**Wished for:** `FORMAT_RGH` in the simple renderer, and the work in parts, one in each call of `step`, where there are no threads. The patch does both with the functions that are there already (`parts`, `lamp_distance`, `_houses_in_parts`, `_lamps_in_parts`). With threads nothing changes. The result of all parts together is the same to the last bit, apart from the halves.

The patch is made on `integrate/fifth-round` at `2039bec4`.

**What Novino does until then:** `game/place/skyline_web.gd` extends the engine's file and does the same, only in the simple renderer. `tests/test_skyline.gd` compares both. Delete the two with the mend.
