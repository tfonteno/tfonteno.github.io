# Right of Way: the card game

*Project graveyard, second headstone. December 9–10, 2026.*

*Drafted by Claude in my voice from the original chats, for me to reread before it goes up. Anything in quotation marks is exactly what I typed or said, typos included. Sections marked "Claude's read" are Claude's opinion, not mine.*

## 1. What it is

A card game that teaches who goes first at a four-way stop. Four players sit north, east, south and west. Everyone flips a card: left, straight or right. Then the table has to work out who goes.

This isn't a wall of shame. It's a record of where the project got interesting, with enough left behind that somebody could pick it up.

**What exists:** a game you can play against the computer, a simulator that plays thousands of games while you change the rules, and a three-page rulebook.

**What doesn't:** a printed deck, or any record of four people playing it at a table.

## 2. How it started

It started like this:

> "I have an idea for a simple teaching card game that I can't quite fully flush out in my head. Can you listen to the idea and then use some standard academic rigor to figure out if the game is possible and continually apply it to the concept as I make tweaks?"

Then the brief:

> "Okay its to teach kids the right of way. it's a four way intersection. There are 4 players north south east and west. Each player draws some card and the card reveals if they are turning left, right, or going straight."

And the hole in it:

> "Past that I'm not sure what happens if everyone gets straight. Just like in real life."

Hold on to that last one. It comes back.

## 3. The iterations

| # | What I said | What changed | What we learned |
|---|---|---|---|
| 1 | "That so forth and so on is where I am stuck." | A pairwise rule card replaced my ranking of straight, then right, then left. Arrival numbers and a Wave token were added | With no arrival numbers, 16 of the 81 possible hands lock up: everyone is waiting on someone |
| 2 | "you get a point for successfully "stealing"'the right of way during a conflict, but a steep penalty for getting caught or hit" | Go or Wait chosen in secret. Steals, crashes, two Brake cards each | It's the game of Chicken with a rulebook |
| 3 | "How do we do the thing where simulate the play through of a thousand turns" | First simulator: 10,000 games between four computer personalities | Waiting was free, so the timid driver won 63% of games. Real bug, fixed |
| 4 | "What would the cards look like? Also what if some of the random draws are wait, or empty or police" | Card designs, plus empty lane (crossing guard), pedestrian and patrol car. The Wait card was cut | A 54-card deck |
| 5 | "can I watch the simulation running like it's filling up a bell curve or something" | The live simulator page | Rules became sliders |
| 6 | "Can we make most reasonable assumptions about children's behaviors based on 4 simple archetypes" | Rule follower, thrill seeker, worrier and copycat, all learning as they play | The thrill seeker steals more over time even while losing |
| 7 | "make a rulebook. I can judge if it's gonna be hard to learn based on the rulebook" | Rulebook, chips, a sweep of 108 point combinations | Steal +1 instead of +2 stops rewarding the habit |
| 8 | "Oof that's a tough rulebook for teens." | Three levels: learner's permit, driver's license, full license. No writing on cards | The game had more rules than one sitting could hold |
| 9 | "The little cars crashing won't play well unless the board is some sort of deterministic mechanism" | A 2×2 board. Right turns use 1 square, straight 2, left 3. Two tokens on one square is a crash | "Yeah now we're cookin" |
| 10 | "make a 1p vs cpu simulator, Im the S position" | *Go or wait*, playable in a browser | I could finally see it |
| 11 | "okay i am having trouble seeing what the signifigcance of the tiles is unless its nothing more than an overlay" | Nothing. It was a fair hit | Tiles referee a real table. A computer already knows who crashed |
| 12 | "this is marginally fun rn. Lets turn it on its ear." | *Flip and call*: everyone flips, race to call who waits | A second game |
| 13 | "its for me, im too slow at this, i keep forgetting who is who," | Players renamed to match their seats (Nora north, Easton east, Wes west). Untimed mode | |
| 14 | "make it somehow without the confusing dotted lines through the lanes" | Each driver's card sits in the lane in front of them. Then animated cars | |
| 15 | "i think this game is confusing because it is flawed, in this situation, nora goes always irl." | Arrival numbers count only on the first reveal. After that, everyone still waiting is tied | Closer to real life, but standoffs jumped from about 5% of rounds to 18% |
| 16 | "easton was wrong to wait here, he should lose points" | −1 for holding everyone up | |
| 17 | "easton has the right of way. doesnt need a wave. If I wave Nora, thats the wave of death" | Left turns go last on every tie | Lockups fell from 16 hands to 2. See section 6 for what it cost |

The Wave of Death deserves its own line: "this is what a drivers ed teacher used to call it when someone waves another driver on when they dont need to be going." I thought it "would make for a memorable name for the game hehe." I still have two names and no decision.

## 4. The stats

**How it worked.** Claude wrote four computer drivers with fixed habits and had them play each other thousands of times, changing one rule at a time:

- **Lawful** goes on its turn and waits otherwise
- **Timid** hesitates 30% of the time when it's allowed to go
- **Bully** always goes
- **Sneaky** steals 30% of the time

A second model used four kinds of kid who adjust after every round: a reward nudges a habit up, a bad result nudges it down.

**Reran December 21, 2026.** Claude rebuilt the simulator with each rule change and ran it again, 20,000 games per setting for the drivers and 3,000 sessions of 50 rounds for the kids. Nearly everything reported at the time held up.

| Question | Reported then | Rerun |
|---|---|---|
| Hands that lock up, no arrival numbers | 16 of 81 | 16 of 81 (exact count) |
| Same, with arrival numbers 1–3 | 1.6% | 1.6% (exact count) |
| Timid / lawful wins while waiting was free | 63% / 34% | 63% / 34% |
| Lawful / timid wins after the fix | 53% / 42% | 53% / 42% |
| Bully against three timid drivers | wins 4% | 4% |
| Sneaky against three lawful drivers | wins 3% | 3% |
| Lawful wins after the point sweep | 64% | 65% |
| Thrill seeker's steal rate over 50 rounds, first rules | 40% → 47% | 40% → 46% |
| Same, with no reward for stealing | → 30% | → 30% |
| Same, with crash penalties doubled | → 37% | → 37% |
| Rounds with a standoff, tiles, arrivals 1–3 | 9.8% | 10.0% |
| Standoffs after "everyone waiting is tied" (arrivals 1–3) | 21% | 21.5% |
| Standoffs after "left turns go last" | 14% | 14.4% |
| Hands that lock up under the final rule | 2 of 81 | 2 of 81 (exact count) |
| Lawful wins under the final rules | about 63% | 62% |

**One that didn't match:** when a −2 penalty for waiting was tested, the worrier was reported losing their license in 56% of sessions. The rerun got 45%. The conclusion survives, since −2 is still far too harsh, but don't quote the 56%.

**The best result is the smallest one.** You'd expect harsher crashes to stop the thrill seeker. They barely did: 40% down to 37%. Taking away the reward did more: down to 30%.

**What the stats can't tell you.** The drivers and kids are made up. Their habits are numbers Claude chose, not measurements of children. The kids' rule-reading climbs to about 95% because the model says it does, so it isn't evidence that the game teaches anything. A simulation finds broken rules. It can't find fun.

## 5. The testing protocol

There were three layers. Two got done.

### Layer 1: five questions for every change (used throughout)

Where each one stood when I stopped, in Claude's judgment:

| Test | Status |
|---|---|
| Does winning require knowing the rule? | Mostly. Better players win in the simulator. No person has been tested |
| Does every hand resolve? | Yes. Two hands need the Wave token |
| Is it balanced? | Yes, against made-up drivers |
| Can people actually play it? | Unknown. About 10 minutes for 10 rounds is an estimate, never timed |
| Does it match how driving is taught? | Not entirely. See section 6 |

### Layer 2: simulation (done)

1. Count every possible hand exactly, where that's possible.
2. Play thousands of games with fixed personalities. If a bad driver wins, the rule is broken.
3. Change one rule, run it again, compare.
4. Swap in the learning kids and see which habits the points reward.
5. Have a script play the browser game start to finish, looking for errors.

### Layer 3: people at a table (no record it happened)

Claude suggested it early and often. I said it myself: "I should playtest it first."

The plan from the chat: index cards with hand-drawn arrows, coins for Go and Wait, and a tally of steals, hesitations and crashes each round. Play three or four games. Time a few rounds on a phone. Watch for three things: do players notice a standoff or freeze, does the Wave holder play favorites, and does anyone laugh?

`playtest-sheet.md` turns that into something you can print. **It's new**, written December 21, 2026.

## 6. Post-mortem

**What happened, on the record.** The next day, talking out loud, I said:

> "I just couldn't help but think this is not as fun as I thought it would be, but it's crazy how a little tweak will make the game uh, a way different."

I was getting ready for a gig and said I'd save it for after. There's no later chat about it.

### Where it diverged (Claude's read)

1. **The fun question got answered with math.** At step 3 the next move was either index cards or a simulator. The simulator was quicker and gave answers, and every answer raised another question a simulator could handle. The one it couldn't handle waited.
2. **The table game turned into a computer game.** The tiles were invented so a real table could settle arguments. On a screen they had no job, which is what "nothing more than an overlay" caught.
3. **One game became two.** *Go or wait* is a bluffing game about nerve. *Flip and call* is a quiz with a timer. The second one arrived when the first was "marginally fun," and neither got finished.
4. **The audience kept moving.** Kids, then teens, then drivers. A first grader and a fifteen-year-old don't need the same game.
5. **The pieces stopped agreeing.** The rulebook and simulator never got the last rules, so there are three versions of the truth.

### What the last rule cost (new finding)

The last rule fixed the lockups, and it quietly did two other things.

**It moved the game away from what drivers are taught.** Picture two cars that stop at the same time. You're going straight. The car on your right is turning left. [NHTSA's classroom rule sheet](https://www.nhtsa.gov/document/right-way-rules) sends the car on the right first, and saves "straight goes first" for cars directly across from each other. The final game sends you first. Counting every hand with two or more cars, that one rule changed the answer in 62 of 243. In 26 a standoff got resolved. In the other 36, a different set of cars goes.

Claude said at the time that this was a convention rather than the law. The stronger version: for cars side by side, it contradicts the NHTSA sheet. **For a game that teaches driving, fix this before anyone learns from it.**

**It gave *Flip and call* a cheat code.** Left-turn cards are red. If you see one, call it. Whenever there's a red card on the board, that's right 93% of the time. Before the last rule it was 75%. You can win by spotting red and never learn the right of way.

### The part that came full circle

My first question was what happens if everyone goes straight. After a simulator, a rulebook, a tile board and two games, exactly two of the 81 four-car hands still lock up. One is everyone turning left. The other is everyone going straight.

My first sentence had the ending in it. "Just like in real life," somebody has to wave.

### What's worth keeping (Claude's read)

- The secret Go or Wait choice. It's the only part where you have to read another person.
- The Wave token. It answers the hand the rules can't.
- "Wave of Death," the name and the idea.
- Points tuned so good driving wins and stealing is tempting but loses.

## 7. If you pick this up

1. **Play it with index cards first.** Level 1 only. Twenty minutes.
2. **Choose the audience.** That settles most of the other arguments.
3. **Decide the tie rule.** Going back to "yield to the right" matches the NHTSA sheet but brings the lockups back, and the Wave token with them. That may be a feature.
4. **Choose one game.**
5. Then update the rulebook and simulator to match.

**Ideas never built:** courtesy waves, where the waver never scores and the waved driver takes the blame (the actual Wave of Death). Calling your turn with one to four fingers. Flashing yellow and red lights, two-way stops. A foam hand for the Wave token.

## 8. The final rules, as the browser game plays them

**Who goes first**

1. Lowest arrival number goes first, on the first reveal only. After that, everyone still waiting is tied.
2. On a tie, left turns go last. They wait for any straight or right-turning car they'd cross.
3. Still tied? Yield to the car on your right.
4. Cars that don't share a square go together.
5. If nobody can go, the Wave token holder waves one car through.

**Chips (start with 30, play 10 rounds)**

| | |
|---|---|
| Go on your turn | +2 |
| Steal and get away with it | +1 |
| Wait when it was your turn | −1 |
| Get caught by a Brake card | −4 |
| Cause a crash | −10 |
| Get hit | −2 |
| Run out of chips | License suspended |

**Where the pieces disagree**

| Rule | Browser game | Simulator page | Rulebook |
|---|---|---|---|
| Board | 2×2 tiles | 2×2 tiles | Toy cars and crossing paths |
| Arrival numbers | 1–3, first reveal only | 1–5, always count | 1–3, always count |
| Waiting on your turn | −1 | Lose that turn's +2 | 0 when you finally go |
| Left turns go last on every tie | Yes | No | No, only against oncoming cars |
| Special cards | None | Yes | Level 3 |
| *Flip and call* | Yes | No | Not mentioned |

The browser game has the latest rules. That doesn't make it the right one.

## 9. Honest labels

- **Original:** `play-vs-cpu.html` and `simulator.html` are the published files, unchanged. The rulebook is an export of the original document.
- **New, December 21, 2026:** the stats rerun, the playtest sheet, the screenshots, and the two findings in section 6.
- **Not included:** the first Python simulator (`row_sim.py`) and the in-between versions of the game. The working files are gone. The simulator page carries the same engine in JavaScript, and its numbers match.
- **Not checked by a lawyer or a driving instructor.** Rules vary by state. Check your state's driver handbook before teaching from this.
