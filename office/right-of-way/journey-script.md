# Right of Way: ten stops

*Script for Maya. Same content as `journey.json`. Each stop runs: what Taylor asked, what happened, something to look at, what he said.*

- Taylor's words are exact, typos included. Some are part of a longer message.
- Screenshots were taken December 21, 2026, from the final version of the game and the published simulator.
- Percentages are from the December 21, 2026 rerun, rounded.
- File paths start from the top of the kit.

## 1. The hole in the idea

Four players, one intersection, three kinds of card. With no other rules, 16 of the 81 possible hands lock up, with every car waiting on another.

**Show:** 16 of 81

> "Past that I'm not sure what happens if everyone gets straight. Just like in real life."

## 2. Stealing

**Taylor asked:** "you get a point for successfully "stealing"'the right of way during a conflict, but a steep penalty for getting caught or hit"

Go or Wait, chosen in secret. Brake cards to catch a thief. It became a game about nerve.

**Show:** `journey/images/go-or-wait-choose.png`. Screenshot of the final version, not this stage

## 3. A thousand turns

**Taylor asked:** "How do we do the thing where simulate the play through of a thousand turns"

Four computer drivers played 10,000 games. The winner was the one who sat at the stop sign: waiting was free. That got fixed.

**Show:** Games won while waiting was free (%)

| | |
|---|---|
| Timid | 63 |
| Lawful | 34 |
| Sneaky | 3 |
| Bully | 0 |

## 4. Watch it fill up

**Taylor asked:** "can I watch the simulation running like it's filling up a bell curve or something for each cumulative playthrough and tweak it like that?"

A live page. Scores pile up while you move the sliders.

**Show:** `originals/simulator.html` (still: `journey/images/simulator.png`)

## 5. Four kinds of kid

**Taylor asked:** "Can we make most reasonable assumptions about children's behaviors based on 4 simple archetypes"

Rule follower, thrill seeker, worrier, copycat. The thrill seeker lost and stole more anyway. Bigger penalties barely helped. Removing the reward did. These kids are made up, so this tests the points, not children.

**Show:** Thrill seeker's steal rate after 50 rounds (%), starting at 40

| | |
|---|---|
| First rules | 46 |
| Double the crash penalty | 37 |
| No reward for stealing | 30 |

> "Okay, so I think we may have the basis for something maybe worth playing."

## 6. The rulebook test

**Taylor asked:** "make a rulebook. I can judge if it's gonna be hard to learn based on the rulebook"

It was. The rules got split into three levels: learner's permit, driver's license, full license.

**Show:** `originals/rulebook.pdf`

> "Oof that's a tough rulebook for teens."

## 7. The board

The intersection became four squares. Two tokens on one square is a crash, so the board settles the argument. Then it moved to a screen, where it had nothing left to settle.

**Show:** `journey/images/go-or-wait-crash.png`

> "Yeah now we're cookin"

> "okay i am having trouble seeing what the signifigcance of the tiles is unless its nothing more than an overlay"

## 8. Turned on its ear

**Taylor asked:** "this is marginally fun rn. Lets turn it on its ear."

A second game. Everyone flips, and you race to call who has to wait.

**Show:** `originals/play-vs-cpu.html` (still: `journey/images/flip-and-call.png`)

> "its for me, im too slow at this, i keep forgetting who is who,"

## 9. One hand, three answers

You're going straight. The car on your right is turning left. You both just stopped. The answer flipped when left turns were made to go last. That fixed the lockups, 16 hands down to 2, and moved the game away from what drivers are taught.

**Show:** Who goes first?

| | |
|---|---|
| Right-hand rule | They go |
| Tile board | They go |
| Final rules | You go |

> "easton has the right of way. doesnt need a wave. If I wave Nora, thats the wave of death"

## 10. Full circle

Two four-car hands still lock up. One is everyone turning left. The other is everyone going straight, which is the question at stop 1. Somebody has to wave.

**Show:** 2 of 81

> "I just couldn't help but think this is not as fun as I thought it would be, but it's crazy how a little tweak will make the game uh, a way different."
