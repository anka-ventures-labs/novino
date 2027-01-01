# Horses and riding

Shared horse, mule and ox rigs (`horse.gd`, `stride.gd`, `coats.gd`), numeric-input riding (`mount.gd`), `people/seat.gd` rider contacts and live reins (`rider.gd`, `reins.gd`), hitched carts (`cart.gd`) and road companies (`troop.gd`). Metres, seconds, radians, Y up, forward `-Z`.

## Parts

- `horse.gd` (`Horse`, `Node3D`) — loads stock `.glb.bin` + `.json` rigs (`pony`, `courier`, `war`, `mule`, `ox`), animates 39 bones across stand/walk/trot/canter/gallop with pinned-hoof 2-bone IK, breathing, blinking, glances, mane/tail sway, actions (`eat`, `drink`, `paw`, `shake`, `shy`, `rear`, `whinny`, `fall`), `detail(0..2)` LOD, and attachment queries (`saddle()`, `stirrup(side)`, `rein(side)`, `bit(side)`). Sets `on_hoof := func(foot: int, at: Vector3, hard: float)`. Set `auto_step = false` when driven by a host.
- `stride.gd` (`Stride`) — gait transitions, footfall phases, stance fractions and body bounce/pitch/roll/nod.
- `coats.gd` (`Coats`) — deterministic coat colours, dapples, blazes and socks from a seed or named coat.
- `mount.gd` (`Mount`, `CharacterBody3D`) — drives a `Horse` from plain numbers (`drive(dt, go, turn, spur, walk_only)`), handles uphill pitch and grading, low-obstacle jumping and tall-wall/bad-landing refusal (`on_refuse`), substepped wall sliding, cliff/deep-water edge checks against `walking/ground.gd` and/or Godot 3D physics, optional tiring (`tires`, `energy`), and `reset()`.
- `rider.gd` (`Rider`) — static `sit()`, `climb()`, `bench()` seat sheets for `people/controller.gd`, plus stateful two-sided mount/dismount (`mount(side)`, `dismount(side)`, `step(dt)`) with smooth `w` 0..1 blending, mid-mount cancellation without a jump, and a guaranteed dismount fallback even when boxed in.
- `reins.gd` (`Reins`, `Node3D`) — live leather rein ribbons and hand bight stretched from `horse.bit(side)` to `person.palm(side)` with sag.
- `cart.gd` (`Cart`, `Node3D`) — two-wheeled cart/carriage hitched behind a `Mount` with bounded shaft yaw (`BENDS = 0.62`), rolling wheels, obstacle checks, `on_creak`, and driver `bench()`.
- `troop.gd` (`Troop`) — several `Mount`s travelling together along a road polyline, riding abreast where space allows and dropping into single file through narrows with separation and yielding.
- `coat.gdshader`, `hair.gdshader`, `tack.gdshader`, `per_mesh.gdshaderinc` — hide, alpha-tested strand hair, and tack shaders working in both Forward+ and Compatibility.

## Minimal example

```gdscript
const Mount := preload("res://addons/anka_world/horses/mount.gd")
const Rider := preload("res://addons/anka_world/horses/rider.gd")
const Reins := preload("res://addons/anka_world/horses/reins.gd")

var mount := Mount.new()
add_child(mount)
mount.setup("courier", 7, ground) # ground may be walking/ground.gd, or omit for 3D physics
mount.put(Vector3.ZERO, 0.0)
mount.on_hoof = func(_foot: int, at: Vector3, hard: float): play_hoof(at, hard)

var rider := Rider.new(mount, person) # person is an addons/anka_world/people/controller.gd
rider.mount(-1.0)                     # -1 left side, +1 right side; rider.dismount() gets off anywhere
var reins := Reins.new(mount.body, person)
add_child(reins)

func _physics_process(dt: float) -> void:
	mount.drive(dt, go, turn, spur, walk_only) # plain numbers: go [-1,1], turn [-1,1], spur [0,1]
	rider.step(dt)                             # drives mount/dismount, person.global_transform, person.step(dt)
	reins.update()                             # stretches leather reins from hands to bit rings
```

- While somebody gets on or off, `mount.halt` is true and `drive()` reins in whatever it is asked. `rider.mount()` returns false on a horse that runs.
- A player with a body of his own in the layer of the walls: `mount.add_collision_exception_with(player)`, or the horse is wedged by its rider.
- `Reins` puts the model's own reins away while it draws live ones, along the line that the model has (`horse.rein_line(side)`), so they go round the neck. They come back when it is freed.
- `ground.blocks` may hold a district: only what stands within 42 m is looked at, gathered anew four times a second.

A game keeps ownership, stables, prices, dialogue, camera, quests and input bindings (keys/stick/touch/AI converted to `go`, `turn`, `spur`, `walk_only`).

## Cost and size

- Triangle counts (`assets/horses/stock/`): `pony` 28,271 (`hide` 20,181 / `hair` 4,324 / `tack` 3,766), `courier` 28,631, `war` 29,627, `mule` 25,483, `ox` 27,280.
- Headless CPU cost on Apple M2 (Godot 4.7.2, alternating LOD 0 / LOD 2 turns, 200 warmup + 1,200 steps each):
  - Close (LOD 0 horse + rider + live reins): `0.222–0.265 ms/step` on a quiet host (`0.579–1.009 ms/step` under concurrent Mac load).
  - Far (LOD 2 horse + 1-in-4 throttled rider): `0.119–0.157 ms/step` on a quiet host (`0.278–0.448 ms/step` under load).
- Repository footprint: `addons/anka_world/horses/` 122 KB, `tools/horses/` 230 KB, `assets/horses/stock/` 7.13 MB (CC BY 4.0, built by `tools/horses/build.py`).

## Limits

- `dismount()` reins the horse in and the rider sits until it stands, 2 to 3 s from a gallop. Falling or being pulled off is a game's own move, with `dismount_now()` at its end.
- Stock `mule.glb.bin` includes a saddle on its `tack` mesh, so a mule hitched to `Cart` wears a saddle unless given harness-only tack.
- `Cart` provides a driver `bench()` seat sheet, not long carriage reins from the driver's hands to the bit.
- `Rider` is tuned for adult riders (~1.5–1.95 m); very small children or unusually tall characters may run out of arm/leg reach on tall warhorses.
- No camera, riding combat, ownership/stables, swimming, or multi-horse tandem hitching (game or later lanes).

## Testing

```sh
GODOT="/Applications/Godot 4.7.2.app/Contents/MacOS/Godot" tests/run.sh things
```

Or directly:

```sh
"/Applications/Godot 4.7.2.app/Contents/MacOS/Godot" --headless --path . --script res://tests/anka_horses.gd
```
