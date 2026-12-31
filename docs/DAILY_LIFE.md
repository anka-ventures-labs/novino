# Daily life in Ocean Park

The yard, café, dispatch rack, beach and garage use the opening hours in
[life.json](../game/data/novino/life.json). The player can check a closed
spot to see its hours. A lesson or shift requested by a mission stays open
until completion. The clock is checked on entry, so closing time never
cancels a shift.

## School and work

Four spots run across the Vinschool yard. Coach Minh calls for three pairs
of timed slips and counters. The partner announces real Freeflow attacks
without applying damage. A miss repeats the cue. Each other class draws
three different questions and divides the lesson time between them.
Attendance counts even when a student answers incorrectly or times out.
Leaving early earns no attendance.

The café draws four different tickets. Each correct cup earns 5,000 VND
plus 500 VND per remaining second, rounded up. The S1 rack draws three
different destinations. Each delivery allows 30 seconds plus one second
per five metres of straight-line distance. On foot, use the destination
spot. On a scooter, ride within five metres. A late delivery loses its
10,000 VND tip. The beach and garage each have five nearby tasks.
Story pays the configured wage and applies the English/Art multiplier to
tips. The receipt uses the actual wallet change.

Walking more than 20 metres back from a local task or 160 metres away
from the closest approach to a distant meeting or delivery ends it.
Once the player has come within six metres on foot the allowance drops to
fourteen metres. Riding past a door does not count, so a scooter may turn
round and come back. A delivery
also expires two minutes after its tip deadline. These distances and the
tip amounts are playtest estimates.

## What a lesson leaves behind

Each lesson has one lasting effect, from its first completion on. The
numbers stand under `classes` in life.json. `story.trained(id, what, plain)`
reads them. Only the fact `class.<id>.1`, which the story already kept, is
saved, so an older save with the lesson has the effect too.

| Lesson | Effect |
| --- | --- |
| PE | 25 % more breath in a street fight, and a longer bar for it. Combos fill half as fast again. |
| Civic Ed | At one star a guard holds the player for 3.5 s rather than 1.2 s before the arrest. Within 5 m of a guard in pursuit, E talks the warning away. Two stars cannot be talked away. A good answer on a date gives one more point of regard. |
| Physics | A bat or stick in the hand and a thrown brick hit people 30 % harder. So does a blow on a car. Every vehicle steers, grips and brakes 12 % better. |
| English/Art | Tips are multiplied. Scooter decals open at [Chú Tám’s workshop](WHEELS.md#chú-táms-workshop). |

Civic Ed opens four paired apologies and answers. During a one-star
warning, riding over grass or exceeding the nearest lane's speed picks
the corresponding exchange. Neither adds heat. Other warnings use the
two general apologies, as does a repeat of the previous offence. The save
remembers the last exchange and any current reason. A lesson only counts in the town, not in the
practice arena from the menu.

## Friends and training

Linh, My, Chi and Trang follow [their schedules](../story/regards.json)
after their respective story unlocks. A mission actor takes priority.
Talk to a friend to hear her current line, offer a gift or arrange a
meeting. The café sells drinks. Vincom and Sao Biển split the eight other
gifts. Each purchase adds one item to the inventory. A favourite gives
two points and another gift gives one. A good answer adds one point, or two after Civic Ed.
Regard stops at four. The first stage covers zero and one, and the ending
photograph includes friends at three. A completed conversation uses that
friend's date for the day. Walking away costs nothing. A gift or an
invitation in sight of another friend with at least one point, within
twelve metres, makes her say her line of `romance_jealousy` in barks.json.
It costs no regard.

Chú Tám offers the ten moves by discipline. Mission one owns the first
hook. Practice previews a move in the street ring. Landing it ends the
exercise early, and the normal nine-hit drill also finishes it. Story
charges a new move once, on completion. Repeat practice is free. The
Wing Chun introduction plays once before the first eligible lesson.
Escape leaves practice. At home rest advances one hour. Noodles cost
30,000 VND and advance a quarter hour. Without the money
`train.short_of_cash` says so. These are estimates because the
life data does not set them.

## Saving and checking

Story owns cash, moves, attendance, job counts, the Wing Chun introduction
fact and the counters for gifts, regard, date days, meals and rest. Loading
discards active routes, choices and practice. No additional save format
is needed. Run `NOVINO_LIMIT=90 sh tools/mac.sh test tests/test_activities.gd`
on the MacBook test lane. The test uses the sandbox fixture's flat street,
skips filmed dialogue and drives actual choices, spots and combat inputs
in both languages. It does not assess animation quality or street traffic.
