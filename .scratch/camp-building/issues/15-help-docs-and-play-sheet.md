# 15: Help, docs and the play sheet

Status: done
Blocked by: 05, 12, 13, 14

**What to build:** The game and its docs explain ranks, upgrades and the new buildings, and the user has a sheet to play Chapter 1 with before the Lakeshore is specified.

- [x] The help screen, loading tips, HUD tooltips, building descriptions and the playtest README explain camp ranks, upgrades, the build bar, lines, the Gate, moving, dismantling and the unlocked buildings. Nothing mentions the old Stone Hearth recipe or the old number keys.
- [x] The words are short enough for a 7-year-old, and nothing needs a scroll that did not before.
- [x] The design spec, architecture doc, test strategy, `art/README.md` and roadmap match what was built, with the final numbers. `GLOSSARY.md` still tells the truth.
- [x] The *start* values that changed are listed in the spec or under the tickets' Comments.
- [ ] A full Chapter 1 run through every new part is played in the running game, with screenshots of the bar, the card, each rank's campfire and each new building for review.
- [x] A `ready-for-human` ticket in the hand-play backlog holds the play sheet: the questions under the spec's Further Notes, whether rank 2 is affordable by day 2 and rank 3 by day 3 or 4, and which build to play. It says that the Lakeshore's spec waits for it.
- [x] The spec is `Status: done` once every ticket is.
- [x] `tools/check.sh` passes.

## Comments

**Outcome.** The help has one new picture row ("Upgrade, move") in a cell that was free, so the in-game help is no taller. The title's list of controls ran off the bottom of the screen and is now whole. Eight new loading tips, each on one line. No new *start* values; the ones that changed since the spec are listed there. The play sheet is ticket 12 in the hand-play backlog.

**Played** (a scripted player with real mouse and key events, Leo, Chapter 1 from the title to the win, no resources given; the profile was staged with the three unlocks won): the bar and its locks, a dragged row, the Gate walked through, ranks 2 and 3, the card, Move, Dismantle, every building and upgrade except the Big Lantern, and the Camp Bell rung on night 3. Rank 2 came on day 1 with about 130 s left, rank 3 on day 2 with about 130 s left. The script never hesitates, so a child is slower: still a question for the play sheet.

**Open boxes.**

- The full run: the Big Lantern was not built in play. It needs 2 glow shards on top of the Glow Lantern's 2, and neither of two runs had them by day 3. It is only shown staged.
- The spec's status: set after the code review.

**Seen on the way, not changed.**

- By day the hover highlight turns a pale building such as the Watch Post nearly white.
- The camp rank banner's list stays up over the build bar's first seconds, and "Back to the fire!" can cover the top of an open card.
- On nights 1 and 2 of the second run the script's right-click on the Camp Bell did not ring it within 5 s; on night 3 it did. Not looked into: the Watch Post stood in front of the bell on screen, so the click may have hit that or a mob.
  - Looked into in the code review: with the camp of that run and the spawner on, over 170 clicks on the bell. It rang except when (a) a Watch Post between it and the camera took the click, which is right, as its roof hides the bell, (b) a dawn note's card lay over it, also right, and (c) a mob stood within 1 m of the ground *behind* the bell, which the forgiving pick for mobs chose although the bell was under the cursor. (c) was a fault and is fixed: a bell that can be rung goes before a mob near it, as a damaged building or the Crafting Table did already. Which of them it was on nights 1 and 2 cannot be told from the log.

**A flaky check, fixed.** The first full check went red in the stalled pass: "but not past 7 m" (`rank_3_upgrades.gd`, from ticket 10). The game was right. The check read an imp's speed once a frame, and after a stall the imp had already walked into the lantern's reach. Running that shard six at a time it failed in 3 of 12 runs; it now looks at every physics step, and passed 12 of 12.
