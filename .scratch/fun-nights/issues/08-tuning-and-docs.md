# 08: Tuning, help and docs

Status: done
Blocked by: 02, 03, 04, 05, 06, 07

**What to build:** Chapter 1 where preparing makes the difference, and a game and docs that explain the new nights.

- [x] The sim uses signature moves and rescues as an ordinary player would.
- [x] Over at least 20 seeds of Chapter 1, a prepared hero who fights wins at least 70%, an unprepared one at most 30%, and neither loses on night 1, for Leo and for Nela. Numbers under Comments, beside ticket 01's.
- [x] No omen decides the run alone: the prepared win rate with each night 3 omen is noted, and outliers tuned.
- [x] Chapter 2 to night 7, and endless to about night 10, are run and noted against ticket 01's numbers: no sudden wall.
- [x] The help screen, loading tips and playtest README explain Space, pushes, omens and rescues, and no longer say you lose when your hero is knocked out.
- [x] The design spec, architecture doc, test strategy and roadmap match what was built.
- [x] The playtest sheet in the hand-play backlog (ticket 11) is up to date, and the build to play is named there.
- [x] `tools/check.sh` passes.

## Comments

**2026-12-27, done.** Every target is met, for both heroes and for the weaker player too, so no trade-off had to be made between them. All final numbers are from seeds not used while tuning.

### Who plays in the sim

- **Fights:** chases the nearest mob, as in ticket 01. Now also uses the signature move as a person would (three or more mobs together, after 0.4&ndash;0.9 s, aimed where they were) and helps the sibling up when no mob is near. The targets are about this player.
- **Weaker:** stays by the fire, only auto-fights, never presses Space. New here, for the 7-year-olds.

The sibling is on Guard in all of them.

### Chapter 1, runs won

| Setup | Ticket 01 | Before tuning (20 seeds) | **Now** (40 seeds, 1201&ndash;1240) |
|---|---|---|---|
| Leo, prepared | 20 of 20 | 20 of 20 | **38 of 40 (95%)** |
| Leo, unprepared | 20 of 20 | 20 of 20 | **0 of 40 (0%)** |
| Nela, prepared | 20 of 20 | 20 of 20 | **40 of 40 (100%)** |
| Nela, unprepared | 20 of 20 | 20 of 20 | **8 of 40 (20%)** |
| Weaker Leo, prepared | &ndash; | 20 of 20 | **40 of 40 (100%)** |
| Weaker Leo, unprepared | 9 of 20 | 18 of 20 | **0 of 40 (0%)** |
| Weaker Nela, prepared | &ndash; | 20 of 20 | **40 of 40 (100%)** |
| Weaker Nela, unprepared | &ndash; | 20 of 20 | **3 of 40 (8%)** |

"Before tuning" is the game after tickets 02&ndash;07 with the new sim. Ticket 01's weaker Leo also strayed from the fire; the one here walks back.

Dawns reached, and the means at dawn (fire of 150 / hero HP):

| Setup | Night 1 | Night 2 | Night 3 | Rescues a run | Moves a run, hero / sibling |
|---|---|---|---|---|---|
| Leo, prepared | 40 of 40, 150 / 31 | 40 of 40, 150 / 20 | 38 of 40, 143 / 22 | 0.7 | 2.4 / 5.4 |
| Leo, unprepared | 40 of 40, 150 / 28 | 39 of 40, 142 / 18 | 0 of 39 | 0.7 | 3.0 / 5.0 |
| Nela, prepared | 40 of 40, 150 / 22 | 40 of 40, 150 / 28 | 40 of 40, 148 / 45 | 0.1 | 4.7 / 5.7 |
| Nela, unprepared | 40 of 40, 150 / 18 | 39 of 40, 136 / 18 | 8 of 39, 104 / 17 | 0.8 | 4.3 / 5.8 |
| Weaker Leo, prepared | 40 of 40, 148 / 49 | 40 of 40, 148 / 45 | 40 of 40, 145 / 37 | 0.0 | 0 / 8.9 |
| Weaker Leo, unprepared | 40 of 40, 133 / 46 | 36 of 40, 90 / 27 | 0 of 36 | 0.4 | 0 / 6.5 |
| Weaker Nela, prepared | 40 of 40, 149 / 40 | 40 of 40, 149 / 43 | 40 of 40, 147 / 47 | 0.0 | 0 / 8.3 |
| Weaker Nela, unprepared | 40 of 40, 137 / 40 | 36 of 40, 95 / 34 | 3 of 36, 62 / 5 | 0.2 | 0 / 7.6 |

- Nobody lost on night 1. Night 2 is lost now and then by an unprepared player (2 of 80 who fight, 8 of 80 weaker).
- Nights last about 36, 62 and 78 s for a hero who fights (ticket 01: 17, 30 and 42 s).
- The sibling used their move 0.3&ndash;1.9 times a run before (0.3 as Leo beside Nela), and 5&ndash;9 times now. They do not win alone: the same sibling beside an unprepared weaker player loses 92&ndash;100%.

### Night 3 omens, prepared hero who fights

24 seeds each (1301&ndash;1324), the omen forced on nights 2 and 3.

| Omen | Leo | Nela |
|---|---|---|
| Swarm Night | 23 of 24 (96%) | 24 of 24 |
| Thieves' Night | 22 of 24 (92%) | 24 of 24 |
| Stomping Night | 24 of 24 (100%) | 24 of 24 |
| Dark Night | 17 of 24 (71%) | 24 of 24 |

Dark Night was the outlier (58% for Leo) because it dims the very torches that preparing buys. It now leaves them 75% of their reach instead of 60%. It is still the hardest omen for Leo.

### Chapter 2 and endless

20 seeds each (1401&ndash;1420), hero who fights. Dawned, of the runs that reached that night, and the hero's mean HP.

| Setup | Night 3 | Night 4 | Night 5 | Night 6 | Night 7 | Ticket 01, nights 5 / 6 |
|---|---|---|---|---|---|---|
| Leo, prepared | 19 of 20 | 18 of 19 | 18 of 18, 24 HP | 18 of 18, 25 HP | 18 of 18 | 20 of 20, 27 HP / 20 of 20, 55 HP |
| Leo, unprepared | 0 of 20 | &ndash; | &ndash; | &ndash; | &ndash; | 17 of 19 / 16 of 17 |
| Nela, prepared | 20 of 20 | 20 of 20 | 20 of 20, 59 HP | 20 of 20, 63 HP | 20 of 20 | 20 of 20, 58 HP / 20 of 20, 61 HP |
| Nela, unprepared | 2 of 16 | 2 of 2 | 2 of 2 | 2 of 2 | 1 of 2 | 20 of 20 / 20 of 20 |

Endless to night 10, prepared (ticket 01 did not run it; the game before tuning won 10 of 10 as each hero):

| Setup | Night 3 | Nights 4&ndash;10 | Hero HP, nights 4 / 7 / 10 |
|---|---|---|---|
| Leo | 18 of 20 | none lost | 22 / 29 / 30 |
| Nela | 20 of 20 | none lost | 54 / 64 / 64 |

**No sudden wall after night 3.** Rather the reverse: a prepared player who gets past night 3 finds nights 4&ndash;10 no harder, since levels and perks keep pace with +2 imps and +1 beast a night. Night 3 is the step, and Chapter 2 shares it: there too an unprepared player now nearly always loses on night 3. The sim keeps the camp mended, so real play is harder. The Moon-Eater can be beaten in the sim since heroes get rescued (ticket 01: never).

### What changed

| | Before | Now |
|---|---|---|
| Imps on nights 1 / 2 / 3 | 4 / 7 / 11 | 4 / 9 / 28 |
| Bramble Beasts on nights 1 / 2 / 3 | 0 / 1 / 2 | 0 / 1 / 5, none before the middle of the wave |
| Sides of a push | one or two | always two from night 3 |
| Mobs of a push | 1 s apart | 0.5 s apart |
| Imp | 12 HP, 1.9 m/s, goes for a hero within 4 m | 15 HP, 2.2 m/s, within 1.5 m |
| Imp's bite | the same on everything | &times;2.5 on the campfire, &times;0.5 on buildings |
| Beast's hit | &times;3 on buildings | &times;2 on buildings, &times;3 on the campfire |
| Imp's XP, shard chance | 5, 40% (every 3rd at least) | 3, 12% (every 7th at least): about the same in total |
| Beast's XP | 15 | 10 |
| Torch | 1 damage/s, 3.5 m | 2 damage/s, 4.2 m (the Glow Lantern also 2 damage/s) |
| Snap Trap | 10 damage, 3 snaps | 15 damage, 5 snaps |
| Slingshot | reach &times;1.6 | reach &times;2.0 and +1 attack |
| Nela's own reach | 4.5 m | 3.6 m (with the Slingshot 7.2 m, as before) |
| Dark Night | lights reach 60% | 75% |
| Auto-fight | goes for mobs within 3.5 m | 5 m, across the campfire |

Not changed: rescues, both moves and their cooldowns, day length, the start of each push.

Two faults in the game came out of the weaker player's losses on night 1, and are fixed (`camp_defence.gd`):

- **The sibling on Guard could get stuck** pacing behind a fence, between "stay near the fire" and "walk to that mob", while an imp ate the campfire. They now go for the mob nearest the fire.
- **A hero beside the campfire ignored a mob on its far side**, just outside auto-fight's reach.

On Guard the sibling also runs out up to 10 m from the fire to two or more mobs standing together, when their move is ready.

### Limits

- The limits in ticket 01's comment still hold: days are skipped, nothing is gathered, and the prepared camp's cost is not checked against what a day gives. A kid who prepares less than "modestly" is between the two columns.
- 0% for an unprepared Leo is harsher than the target asks. Making him win more often without Nela passing 30% needs a lever for Leo alone.
- Leo has a harder time than Nela, prepared or not.

### Checks

- `chapter_1` with `--frame-delay 200` fails 2 or 3 checks (the thief's loot, its escape, the slam's timing). They are not new: the same three and one more fail on `34c237f`. It passes plain and with `--frame-stall 150`, and the other scenarios changed here that were run with the delay pass.
- Godot crashed in 5 of the 632 final runs. One was a corrupted heap (exit 134) without the usual crash line, which `balance_sim.sh` did not replay; now it does. The cause was not looked for.

### After the code review (2026-12-27)

The review changed two things that the numbers above rest on, so Chapter 1 was run again:

- **On Guard the sibling no longer runs out to a bunch while a mob is at the campfire** (within 3.5 m of it). They looked for a bunch every frame; now ten times a second.
- **Mobs still waiting for room when the next push is marked come with that push, from its sides.** On Swarm Night a push is 17 mobs and 14 fit on the field, so late ones could come from the old sides after the new ones were marked.

No target is missed, and nothing was retuned. 40 fresh seeds each (1501&ndash;1540). Dawned nights are of the runs that reached them; the means at dawn are fire of 150 / hero HP.

| Setup | Won before (1201&ndash;1240) | **Won now** | Night 1 | Night 2 | Night 3 | Rescues a run | Moves a run, hero / sibling |
|---|---|---|---|---|---|---|---|
| Leo, prepared | 38 of 40 (95%) | **37 of 40 (93%)** | 40 of 40, 150 / 32 | 40 of 40, 150 / 19 | 37 of 40, 140 / 20 | 0.9 | 2.6 / 5.5 |
| Leo, unprepared | 0 of 40 (0%) | **0 of 40 (0%)** | 40 of 40, 149 / 29 | 38 of 40, 141 / 16 | 0 of 38 | 0.7 | 3.2 / 4.7 |
| Nela, prepared | 40 of 40 (100%) | **40 of 40 (100%)** | 40 of 40, 150 / 23 | 40 of 40, 150 / 27 | 40 of 40, 147 / 43 | 0.1 | 4.8 / 6.2 |
| Nela, unprepared | 8 of 40 (20%) | **3 of 40 (8%)** | 40 of 40, 149 / 19 | 38 of 40, 124 / 17 | 3 of 38, 128 / 24 | 0.9 | 4.5 / 6.0 |
| Weaker Leo, prepared | 40 of 40 (100%) | **40 of 40 (100%)** | 40 of 40, 146 / 49 | 40 of 40, 146 / 45 | 40 of 40, 138 / 32 | 0.1 | 0 / 8.9 |
| Weaker Leo, unprepared | 0 of 40 (0%) | **3 of 40 (8%)** | 40 of 40, 134 / 45 | 35 of 40, 105 / 26 | 3 of 35, 49 / 10 | 0.5 | 0 / 6.3 |
| Weaker Nela, prepared | 40 of 40 (100%) | **40 of 40 (100%)** | 40 of 40, 149 / 40 | 40 of 40, 149 / 44 | 40 of 40, 147 / 47 | 0.0 | 0 / 8.2 |
| Weaker Nela, unprepared | 3 of 40 (8%) | **3 of 40 (8%)** | 40 of 40, 136 / 39 | 32 of 40, 90 / 31 | 3 of 32, 80 / 12 | 0.2 | 0 / 6.8 |

An unprepared weaker player lost night 2 in 13 of 80 runs (8 of 80 before). The seeds differ too, so not every difference comes from the changes.

Night 3 omens, prepared Leo who fights, 24 seeds each (1601&ndash;1624), the omen forced on nights 2 and 3:

| Omen | Before (1301&ndash;1324) | Now |
|---|---|---|
| Swarm Night | 23 of 24 (96%) | 22 of 24 (92%) |
| Thieves' Night | 22 of 24 (92%) | 21 of 24 (88%) |
| Stomping Night | 24 of 24 (100%) | 24 of 24 (100%) |
| Dark Night | 17 of 24 (71%) | 19 of 24 (79%) |

Chapter 2 and endless were not run again.

`hero_animation` with `--frame-delay 200` fails 8 hit-stop checks, the same 8 as on `71b7e61`: the stop is shorter than one such frame. It passes plain and with `--frame-stall 150`.

**2026-12-27, after the review fixes: Chapter 2 and endless again** (commit `7621733`, prepared, 20 fresh seeds each, 1701&ndash;1720):

| Setup | Won | Lost |
|---|---|---|
| Leo, Chapter 2 | 17 of 20 (85%) | 3 on night 3 |
| Nela, Chapter 2 | 20 of 20 (100%) | none |
| Leo, endless to night 10 | 19 of 20 (95%) | 1 on night 3 |
| Nela, endless to night 10 | 20 of 20 (100%) | none |

**The Moon-Eater may now be too easy.** Every hero who reached night 7 calmed it (37 of 37), in about 55 s, with no shards in the Moon Lantern and no dodging. In ticket 01 every hero who reached it lost. The likely reason is the rescue: in three single runs won with a level 9 Leo, he went down once and was helped up each time. The boss's own numbers have not changed. Left for the hand play to judge.
