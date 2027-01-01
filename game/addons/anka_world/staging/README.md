# Staging

Attach `cinema.gd` to a Node3D in the gameplay viewport. Call
`play(scene, factory, frame, resolve, controls = null) -> bool` with a single
scene from the host's book. Tick it once per frame with `tick(seconds)`.
A second play while busy returns false. Keep skip input and the clock outside
the optional controls subtree, whose process mode is disabled during playback.

- `frame(place_id) -> Transform3D` supplies a rigid world frame. A missing or
  singular frame rejects the scene. All points are local metres, Y up.
- `factory(tag, descriptor) -> Node3D` returns a new unparented actor per tag.
  The stage owns and frees these nodes. A null result rolls back the cast.
  The host owns live characters and can hide them before playback.
- `resolve(token) -> String` supplies dialogue and captions. The host draws
  `speaker`, `words` and `caption` above the letterbox and Curtain layer
  (default 1). Call `refresh()` after a language change. Reading times are
  estimated once at each cut unless the line supplies seconds.
- `mark(kind, row)` forwards poses, actions, falls, eyes and cues for the host
  to animate or sound using `cast[tag]`. A normal end and `skip()` release
  controls, camera, lights, overlays and cast before `finished(skipped)`.
  For confirmation call `request_skip()` twice within 2.5 s and draw `asks()`.
  `abort()` cleans up without a story transition.

```gdscript
var scene := {"place": "jetty", "cast": {"a": {"name": "Pilot"}, "b": {}}, "shots": [
    {"put": [["a", [-1, 0], 90], ["b", [1, 0], -90]], "time": 3,
     "cam": {"from": [0, 2, 5], "to": [0, 2, 3], "look": "a", "then": "b"},
     "says": [["a", "line_1", 2]], "act": [[1, "a", "give"]], "fade": "in"}]}
```

Supply valid tags and shot data. `put` takes tag, XZ or XYZ, yaw degrees
(zero faces +Z) and optional pose. `go` takes tag, point and m/s.
`hide` and `show` take tags. `eyes` takes pairs of tags. Timed `act`, `pose`,
`fall` and `cue` rows start with the second. `says` takes tag, token and
optional seconds, after `lead` (default 0.35 s). `time` is a minimum.
`text` is a caption token. `fade` takes in, out or both. `title` closes
the curtain. Cameras take XYZ or a face tag, `fov` and optional `fov_to`
in degrees. `insert: {at, cam}` cuts within a shot without interrupting speech.

Set scene `night` or supply `light_mask` to enable three shadowless omni
lights. The host assigns the corresponding render layer to the cast. Tune
shot `lamp` strength or use `light.gd` alone via `new(mask)`, add it to the
tree and call `aim(camera, focus, strength)` in world space.

The shot grammar, ease, reading estimate and bars come from Veil's
`game/cinema.gd`. The portrait rig uses new estimates and native lamps.
No set, wardrobe, terrain query, obstruction handling or mission logic is
included. Per tick work scales with moving actors and marks in this shot.
`tests/anka_staging.gd` checks a pier handover and a night lineup headlessly.
Review lighting, cuts, framing and GPU cost in the host.
