# A screen that has just come up takes the tap meant for the fight

Whoever strikes with a thumb taps five times a second. When the last opponent falls, a card, a question or a cutscene comes up, and the next tap dismisses, answers or skips it before anybody saw it. With keys this hardly happens, because the key that strikes is not the one that goes on.

Novino waits by itself: cards and cutscenes ignore taps for 0.6 seconds (`game/place/fingers.gd`, `COMES`), questions for 0.35 (`game/ui/choice.gd`, `SETTLES`), and after a fight the large button does nothing for 0.7 (`CALMS`).

**Wished for:** `touch.show_state(to, {"settles": 0.6})`. In a state that has just begun, `tap`, `hold` and buttons that did not stand there before answer only after so many seconds; the stick and whatever is held go on. And the same for the answers of `choice.gd` and the cards of `story_card.gd` after a finger. The time has to be the real one, as a fight may end in slow motion.
