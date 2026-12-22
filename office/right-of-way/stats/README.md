# The stats rerun

*New, December 21, 2026.*

- `build_core.py` pulls the engine out of the original simulator page and adds the later rule changes. It writes `core.js`.
- `run_all.js` runs every comparison in the handoff and writes `results.json`. About 50 seconds.
- `hands.js` shows what single hands do under each version of the tie rule.
- `diffs.js` counts the hands the last rule changed.

Run `node run_all.js` from this folder. The random numbers are seeded, so results repeat.

**In `results.json`:** `step1` to `step8` follow the order the rules changed. `wins` is percent of games. For the kids, `steal` and `hesitate` are first round and last round, in percent. `suspended` is the percent of 50-round sessions in which that kid ran out of chips at least once.
