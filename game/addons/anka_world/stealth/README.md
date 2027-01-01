# Pursuit

One `pursuit.gd` instance per search. The host identifies sightings, clothing,
cover and visible signs. Weights and all seconds below are examples.

```gdscript
const Pursuit := preload("res://addons/anka_world/stealth/pursuit.gd")
var search := Pursuit.new({
    "wanted_from": 2, "wanted_level": 2, "wanted_seconds": 40, "remember_seconds": 70,
    "cooling": {"hidden": 2, "sheltered": 4},
    "weights": {"rush": 0.2, "recognised": 0.4, "wanted": 0.95}
})
search.alert(3, 90, outfit, chapter)
search.tick(delta, seen, outfit, cover)
var decision := search.evaluate(outfit, signs, blend)
```

Call `alert(stars, seconds, outfit="", chapter=0)` on an incident. Re-alerting
keeps at least the current stars and time. A sighting renews the search.
Otherwise `tick` spends seconds at the cover multiplier (default 1).
`level()` drops a star at each equal division of the timer. `wanted(outfit)`
applies only to the latest marked outfit, above the chapter and star gates
(inclusive). Seeing that outfit refreshes its active timer. Descriptions of
earlier outfits can survive a search. `capture()` clears both kinds of memory.

`evaluate(outfit, signs, blend=0)` includes the reserved signs `wanted` and
`recognised` automatically. It returns the strongest reason and a score
of one minus the product of the remaining chances, once per distinct sign.
Blend removes that fraction of the score unless a weight reaches
`unmistakable` (default 0.9). Pass the result to both AI and display.
The host decides what can be seen at each distance and what score warrants action.

Tick time and storage scale with remembered outfits. Evaluation builds a small
set per call. Sample at observer decision time. Save `state()` and call `restore(data)` on a search with the same rules.
This replaces the peak, duration, seconds left, per-outfit description timers,
marked outfit and warrant seconds. Missing fields use empty defaults. The host
persists observers, navigation and dialogue separately. `tests/anka_gameplay.gd` also drives a sensor alarm
with no outfit or chapters.
