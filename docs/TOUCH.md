# Playing with fingers

*Novino* on a phone or a tablet that is held sideways. Atum World's `interface/touch.gd` draws the buttons, follows the fingers and turns them into actions. This page says what Novino decides on top: which action has a button when, where it stands, and why.

| What | Where |
| --- | --- |
| Every action, with its keys, mouse buttons and place for a finger | `game/place/actions.gd` |
| What goes on now, the size of the picture, turning the view, tapping things, the upright phone | `game/place/fingers.gd` |
| Whether fingers play and what room they leave, for every screen | `game/ui/hand.gd`, as `Kit.hand` |
| A list that a finger pulls | `game/ui/roll.gd` |
| Words that are still missing | [TOUCH_WORDS_WANTED.md](TOUCH_WORDS_WANTED.md) |
| Checks | `tests/test_touch.gd`, `tests/test_touch_screen.gd`, `tests/touch_faults.py`, `tests/play_touch.gd`, `tests/compare_steering.gd` |
| Pictures of every state | `tests/look_touch.gd` |

## One table

`actions.gd` holds every action once. The fight, the street, questions and the town ask `keys.pressed(event, state)` and get a name back, whether a key, a mouse button or a finger came. No key of the desktop changed: `tests/test_touch.gd` keeps a list of what each key did in each state.

Rows that have no line in the list on F1 (the keys of a fight, the numbers of answers, what only a finger does) say `"listed": false`.

A new action needs a row with its keys, the states it works in, a picture and a place. `touch.faults()` and the test complain about two buttons on one place, a missing picture and a button outside of the glass.

## What stands where

Left and right change places with "left-handed" in the settings. The thumbs reach the lower corners without moving the hand, so what is pressed in a hurry stands there. What can wait stands along the upper edge on the right. The middle belongs to the game.

| State | Left thumb | Right thumb | Upper edge | Why |
| --- | --- | --- | --- | --- |
| On foot | Stick. Past its ring one runs. | Large: use. Beside it: get on, and strike when somebody who can be struck stands before the player. Anywhere else: look around. | Menu, papers, camera, back to the vehicle when it is far away | Calm. A button is there only if it does something now. |
| Fight | Stick, sprint past the ring | Large: strike. Around it: dodge, guard, heavy. Further out, only when they work: grab, finish, style | Settings, which stop the fight | The most frequent one under the thumb, the two answers to a blow next to it, each with a light when it is time. A thumb that holds a button still turns the view. |
| Scooter, car | Stick, left and right only | Large: gas. Beside it: brake and backwards, handbrake, horn | Menu, get off (only at a stand), self-driving (hold: where to), camera, back on the road (only for who is stuck) | See "Steering" |
| Cutscene | A tap anywhere goes on to the next line | the same | Skip: the first tap asks, the second skips | Nobody loses a scene to one tap |
| Card after a mission | A tap anywhere | the same | | |
| Lost fight, questions, papers, menu, settings, wardrobe, workshop | | | | Their own buttons, 44 points and more. No controls of the street lie over them. |
| Lesson, mini game | as in a fight, or the question's own buttons | | Skip leaves the lesson | |

- **Use** has three ways: the large button, the prompt that says what it does, or a tap on the person or thing itself. The prompt shows the picture of its button in place of a letter.
- **After a fight** the large button does nothing for 0.7 seconds, because it strikes and then it uses. Cards and cutscenes ignore taps for their first 0.6 seconds, questions for 0.35.
- **Buttons bear pictures without words.** The story's words are too long for a thumb. Short ones are asked for, and appear as soon as they are in the story's files.
- **Prompts change back** to letters with the first key, mouse button or gamepad button.

- **Without a button on glass:** signals, hazard and headlights, mute, time and rain, how much traffic, photo, hiding everything and the list of keys. Most are for looking at the town, and a phone has its own keys for loudness. Practice is in the menu, and so are saving and loading (F5 and F9 on a desk). There is no map and no telephone of its own in the game: where to go stands over the place, and what the friends write is a paper.

## The size of things

Under fingers one unit of every screen is one point of the glass, so a letter of 16 is 16 points high on every phone and nothing is pressed that is smaller than 44 points. The picture fills the whole glass. On a desk nothing of this happens: the 1280 x 720 picture with its bars stays.

- **Phones** (less than 540 points high) get their own arrangement: money, clock and stars in one row under the buttons, no language plate, no words beside the stars and the conduct. Lists that are too long are pulled. While somebody speaks there are at most two prompts, and the step of the mission gives way if there is no room for both. Its title stays.
- **Tablets** keep the arrangement of the desk with the corners free for the thumbs.
- **Practice** has a stage of its own. It is drawn with every pixel of the glass and counts in points like the rest.
- **Notch and home bar:** nothing that is pressed or read lies under them. The picture itself does.
- **An old small phone** (667 x 375) works, without the plate for the conduct. With everything on the screen at once the sign over a far goal can lie on a prompt there.

## Steering

The left thumb steers with a stick that only knows left and right. Two pads, one for each side, were tried against it. `tests/compare_steering.gd` rides 600 m round Hải Âu four times for each row, weaving 0.75 m to either side as one does between cars, with a rider who sees 0.18 seconds late.

| Way | Thumb | Beside the line | Worst | Off by more than 0.8 m | Thumb moves a minute | Real speed |
| --- | --- | --- | --- | --- | --- | --- |
| **27 km/h** | | | | | | |
| stick | steady | 0.32 m | 1.20 m | 4.9 % | 14 | 28 km/h |
| pads, pressed in no time | steady | 0.31 m | 1.02 m | 2.7 % | 95 | 28 km/h |
| pads, pressed as slowly as a thumb moves | steady | 0.59 m | 1.64 m | 11.7 % | 63 | 28 km/h |
| stick | clumsy | 0.36 m | 1.68 m | 5.9 % | 67 | 28 km/h |
| pads, in no time | clumsy | 0.32 m | 1.05 m | 3.3 % | 93 | 28 km/h |
| pads, slowly | clumsy | 0.72 m | 3.14 m | 23.1 % | 59 | 28 km/h |
| **43 km/h** | | | | | | |
| stick | steady | 0.52 m | 2.35 m | 12.8 % | 24 | 41 km/h |
| pads, in no time | steady | 0.43 m | 1.73 m | 8.0 % | 83 | 41 km/h |
| pads, slowly | steady | 0.61 m | 2.38 m | 10.8 % | 59 | 31 km/h |
| stick | clumsy | 0.55 m | 2.74 m | 13.1 % | 74 | 41 km/h |
| pads, in no time | clumsy | 0.49 m | 2.21 m | 9.7 % | 84 | 41 km/h |
| pads, slowly | clumsy | 0.66 m | 2.89 m | 18.3 % | 59 | 31 km/h |

**The stick was chosen, and the numbers are not a clear win for it.** The first comparison had only the pads that are pressed in no time, and they kept to the line better than the stick in every row. That thumb cannot exist, while the one on the stick had a delay from the start. So the rows with the same delay of 0.07 seconds were added afterwards, and it was settled before they were run that the pads would be taken if they were off the line less often at both speeds. They are not: at 27 km/h they are off more than twice as often, and at 43 a little less often for a steady thumb only because the rider slows down. What speaks for the stick besides: the thumb stays where it lies when one walks, moves far less when it is steady, and can hold a wide bend.

**What this does not show:** how a person steers. The result hangs on how fast a thumb presses, which is a guess here. If a real thumb on a real phone weaves with the stick, pads are the first thing to try: two buttons for `left` and `right` in the rows of the car in `actions.gd` in place of its stick.

## Turning the phone, leaving the game

An upright phone stops the game and shows a phone that turns. Whoever had stopped the game before finds it still stopped. Everything held is let go when the window loses the focus, the app goes to the background, a call comes, the phone is turned, a screen opens, or a key is pressed.

## Help with aiming

The fight picks an opponent in the direction in which the player pushes. A thumb on glass is often thirty degrees off without noticing. So with fingers, for a strike, a heavy blow or a finisher, the direction goes to the nearest opponent in reach within about a hundred degrees, near ones before exact ones. Walking and dodging go exactly where the thumb points, and keys are taken at their word. Damage, reach, timing and opponents are the same.

## The page for moving buttons

Atum World from 5f5f0c42 on has `touch_arrange.gd`, where the player moves and resizes the buttons. `fingers.gd` looks for it. With that pin the settings show a row for it, and the layout is saved with the settings. With the pin of now the row is not there.

## What only a real thumb on a real phone can say

- Whether the buttons are where a thumb rests, and whether the large one and its neighbours are hit in a hurry without looking.
- How far the view should turn for a finger's width, on foot and on a scooter.
- Whether the stick steers well enough in the sun, with a damp thumb, at 45 km/h.
- Whether the lights on guard and dodge are seen beside one's own thumb in time.
- Edge gestures: iPhones take a swipe from the lower edge, Android one from the sides. Whether they get in the way while steering.
- How Safari and Chrome report the notch, the address bar and a turned phone, and whether the sound goes on after a call.
- Heat, battery and the delay between glass and picture.
