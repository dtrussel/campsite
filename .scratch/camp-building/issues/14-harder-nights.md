# 14: Harder nights from night 4

Status: done
Blocked by: 08, 09, 10

**What to build:** From night 4 on, a camp that kept growing holds and one that stopped does not. Chapter 1 stays as fair as it is.

- [x] The sim plays a camp at rank 3 with upgrades, described in its header beside the prepared camp, with a unit test for the new camp.
- [x] Before tuning, both camps' nights 3&ndash;7 of Chapter 2 are measured and noted.
- [x] Of the Chapter 2 runs that dawn on night 3, the upgraded camp dawns on night 6 in at least 70%, and the prepared camp that never grew further in at most 30%. This holds as Leo and as Nela, for a hero who fights, over at least 20 seeds not used while tuning. The weaker player is run and noted.
- [x] Nights 1&ndash;3 keep their numbers. Chapter 1: prepared wins at least 70%, unprepared at most 30%, and neither loses night 1.
- [x] The Moon-Eater's night is run and noted, with no sudden change.
- [x] Endless to night 10 with the upgraded camp has no sudden wall.
- [x] No single upgrade carries the result: the upgraded camp is run without each kind in turn, and outliers are tuned.
- [x] XP and Glow Shards per night stay about as they were, and the frame budget and the cap on mobs on the field hold.
- [x] If the targets cannot all be met, what was given up and why is under Comments.
- [x] `tools/check.sh` passes.

## Comments

**Done.** Every target is met in the sim, for both heroes and for the weaker player too, so nothing was given up. All rates are from seeds not used while tuning, sibling on Guard.

### Who builds

The prepared camp is as before. The upgraded one is the same up to night 3, so with one seed both reach dawn 3 alike. Then:

| Night | Camp |
|---|---|
| 4 | rank 3 (heals the fire), 2 Reinforced Walls and 2 fences, Wide Trap, Watch Post |
| 5 | 4 Reinforced Walls, Long Sling Post, Glow Lantern |
| 6 | 2 of the walls are Bramble Walls, a second post (Boulder Sling Post), Big Lantern |
| 7 on | 4 Bramble Walls |

Torches and tool tier stay those of the prepared camp, so only the camp makes the difference.

### Before tuning (20 seeds, 3001&ndash;3020, Chapter 2)

Every run of every setup was won. All 80 dawned on every night.

| Setup | Fire at dawn 4 / 5 / 6 / 7 | Kill XP, nights 4 / 5 / 6 | Shards, nights 4 / 5 / 6 |
|---|---|---|---|
| Leo, prepared | 164 / 162 / 162 / 155 | 190 / 194 / 221 | 12.4 / 13.7 / 14.8 |
| Leo, upgraded | 225 / 225 / 225 / 222 | 180 / 178 / 196 | 12.5 / 13.7 / 14.8 |
| Nela, prepared | 174 / 174 / 174 / 160 | 193 / 196 / 229 | 12.4 / 13.8 / 14.7 |
| Nela, upgraded | 224 / 224 / 224 / 224 | 188 / 188 / 214 | 12.7 / 13.8 / 14.7 |

### Now: Chapter 2 (hero who fights 30 seeds, 6001&ndash;6030; weaker 20 seeds, 6301&ndash;6320)

Share of the runs that dawned on night 3 that also dawned on the night named. Targets on night 6: upgraded at least 70%, prepared at most 30%.

| Setup | Dawn 3 | Night 4 | Night 5 | **Night 6** | Night 7, of those who reached it |
|---|---|---|---|---|---|
| Leo, upgraded | 30 of 30 | 100% | 97% | **93%** (28) | 28 of 28 |
| Leo, prepared | 30 of 30 | 97% | 67% | **23%** (7) | 6 of 7 |
| Nela, upgraded | 30 of 30 | 100% | 100% | **90%** (27) | 27 of 27 |
| Nela, prepared | 30 of 30 | 93% | 70% | **13%** (4) | 4 of 4 |
| Weaker Leo, upgraded | 20 of 20 | 100% | 100% | **90%** (18) | 17 of 18 |
| Weaker Leo, prepared | 20 of 20 | 100% | 90% | **20%** (4) | 1 of 4 |
| Weaker Nela, upgraded | 19 of 20 | 100% | 95% | **95%** (18) | 18 of 18 |
| Weaker Nela, prepared | 19 of 20 | 100% | 63% | **11%** (2) | 2 of 2 |

- **An earlier confirmation missed one target.** With slightly lower numbers for nights 5 and 6, 24 seeds (5001&ndash;5024) gave Leo 86% and 19%, and Nela 96% and 33% (8 of 24), over the 30%. Nights 5 and 6 were raised a step and everything in the table is from new seeds.
- Nearly every loss after night 3 is the campfire going out, not a hero down.
- **Kill XP and shards** of the upgraded camp on nights 4 / 5 / 6: Leo 171 / 184 / 184 and 12.3 / 13.5 / 14.6, Nela 170 / 180 / 182 and 12.4 / 13.4 / 14.3. About as before; no mob was added, and the cap of 14 on the field did not change.
- **The Moon-Eater's night** keeps its numbers. It lasts about 54 s as before, and is still easy for whoever reaches it.
- **Dark Night on night 6** is the hardest omen for the upgraded camp (29 of 37 dawned, this table's fighting heroes and endless together; the other omens 59 of 61).

### Chapter 1 (24 seeds, 5101&ndash;5124)

| Setup | Won | Night 1 |
|---|---|---|
| Leo, prepared / unprepared | 23 of 24 (96%) / 0 of 24 | none lost |
| Nela, prepared / unprepared | 24 of 24 (100%) / 2 of 24 (8%) | none lost |

Run just before the last step on nights 5 and 6, which Chapter 1 never reaches.

### Endless to night 10, upgraded camp (20 seeds, 6201&ndash;6220)

Dawned, of the runs that reached the night:

| Hero | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|
| Leo | 19 of 20 | 19 of 19 | 19 of 19 | 16 of 19 | 16 of 16 | 15 of 16 | 14 of 15 | 10 of 14 |
| Nela | 20 of 20 | 20 of 20 | 20 of 20 | 17 of 20 | 16 of 17 | 15 of 16 | 15 of 15 | 12 of 15 |

No wall: a slope that gets steeper at night 10. The sim never feeds the fire after camp rank 3, so its damage adds up over six nights; in the game 1 wood mends 20 HP.

### Without one upgrade (12 seeds, 6401&ndash;6412, played from night 4 at level 5)

Dawned on night 6, of 12:

| Without | Leo | Nela |
|---|---|---|
| nothing | 10 | 11 |
| Reinforced Wall (so no Bramble Wall either) | 7 | 9 |
| Bramble Wall | 9 | 10 |
| Wide Trap | 11 | 11 |
| Long Sling Post | 8 | 12 |
| Boulder Sling Post | 10 | 11 |
| Big Lantern | 9 | 11 |

None carries the result: the worst is still far above the prepared camp. With 12 seeds a difference of 1 or 2 means nothing, so the walls are the only ones that clearly count, and the Wide Trap and the Boulder Sling Post show no effect here. The Reinforced Gate is not in the sim's open camp.

### *Start* values chosen

| | Nights 1&ndash;3 | 4 | 5 | 6 on |
|---|---|---|---|---|
| HP of imps and beasts | &times;1 | 1.3 | 2.3 | 3.9 |
| Speed | &times;1 | 1.2 | 1.4 | 1.6 |
| Damage to the campfire | &times;1 | 1.6 | 2.6 | 3.6 |
| Damage to heroes | &times;1 | 0.8 | 0.55 | 0.4 |
| Breather | 12 s | 6 s | 5 s | 5 s |
| Latest gap between pushes | 38 s | 30 s | 25 s | 20 s |

- They are lists by night in `mob_spawner.gd` (`strength_on`, `breather_on`). Wave sizes are unchanged: how the mobs press the camp was enough, so how many come was not touched.
- **HP grew most, against the order of the levers.** Pushes that follow closer and mobs that are quicker or bite the fire harder did not make a prepared camp lose alone (3 seeds a try, so a hint only), because the heroes' levels outgrow the night 3 mobs.
- **Bites on heroes are softer** because tougher mobs bite more often. Without that Leo, who fights close up, lost with the upgraded camp too while tuning (0 of 4 held, with it 2 of 4), and Nela did not.
- The breather is never under the 5 s warning. Gremlins keep their numbers, or nobody could catch them.
- Upgrades: Long and Boulder Sling Post 4 damage a shot (was 2), Bramble Wall 4 a bite (was 2), Big Lantern 3 damage/s (was 2). The Watch Post keeps 2.

### Limits

- The sim gathers nothing, so whether a player can pay for this camp by nights 4 to 6 is not known. Night 4 alone takes 16 stone, 9 clay, 4 scrap and 7 wood. A person has to play that.
- The prepared camp's fire is never fed either, which makes its losses come sooner than in real play.

### After the review fixes (24 fresh seeds a setup, 8001&ndash;8024)

Gremlins that chew what shuts them out changed the mobs, so the targets were run again. All are met and nothing was retuned.

| Hero | Chapter 1, prepared / unprepared won | Chapter 2, dawned on night 6 of those who saw dawn 3: upgraded / prepared |
|---|---|---|
| Leo | 22 of 24 (92%) / 0 of 24 | 18 of 22 (82%) / 4 of 22 (18%) |
| Nela | 24 of 24 (100%) / 6 of 24 (25%) | 21 of 24 (88%) / 3 of 24 (13%) |

Nobody lost night 1.
