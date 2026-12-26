# 02: Waves arrive as pushes

Status: done
Blocked by: 01

**What to build:** at night, mobs come in two or three groups. About 5 s before each one, a mark in the world and at the screen edge, with a sound, shows the one or two sides it comes from. A breather follows each push.

- [x] Unit: a night's plan has the same mobs in total as before; two pushes on night 1 and three later; one or two sides each; thieves early and Bramble Beasts late.
- [x] Unit: every push starts by 85 s, for nights 1&ndash;7 and endless night 12.
- [x] Smoke: the warning shows before the push and names the sides its mobs then come from.
- [x] Smoke: a beaten push is followed by a breather, a push that drags on does not hold up the next, and beating the last one brings dawn early.
- [x] Smoke: mobs on the field never pass the cap, and the waiting ones come when there is room.
- [x] The world scene no longer overrides the spawner's timing (it sets a 2.5 s interval over the script's 5.5 s; see ticket 01's comments).
- [x] The Moon-Eater's night plays as before (its scenario passes unchanged).
- [x] The warning goes through Announcements; the HUD only draws it.
- [x] `tools/check.sh` passes.

## Comments

**2026-12-26, done.** `MobSpawner.plan_night(night)` plans a night as a list of `WavePush`es (mobs with their sides, and the latest start), and the spawner plays them. All its numbers are exported fields in `mob_spawner.gd`; the world scene sets only the mobs, and a unit test keeps it so.

- **Timing:** the first push starts 7 s into the night (its warning comes at 2 s). A beaten push is followed by the next 12 s later, warning included, or by its latest start (45 s and 83 s) if it drags on. When the field is full (14), a new push's mobs line up behind the ones still waiting.
- **Sides** come from a new run config seed, `wave_seed`. Like the perk and loot seeds it is not saved, so a continued run may get other sides.
- **The warning** is a badge at the screen's edge and a ring and column of light in the world, with a new sound (`push_warning`). It has no banner text. It shows under a perk pick too, since it would be too late afterwards.
- **The Moon-Eater's night** is one group with no sides and no warning, with its old timing. Its scenario is unchanged.
- **Changed scenarios:** `endless.gd` read the removed `initial_delay_seconds` and now waits for the first mob; `announcements.gd` allows 12 s instead of 8 s for night 1's first imp.

### Chapter 1 with pushes

20 seeds each, the same setups as ticket 01 (measured before ticket 03 was merged in). Ticket 01's number is in brackets. HP is the mean at dawn. Nothing was tuned.

| Setup | Won | Lost, all knocked out | Night 1 / 2 / 3 length | Hero, night 1 | Hero, night 2 | Hero, night 3 |
|---|---|---|---|---|---|---|
| Leo, unprepared | 14 (20) of 20 | night 2: 1, night 3: 5 | 35 / 61 / 63 s (17 / 30 / 42) | 35 (37) | 16 (27) | 13 (14) |
| Leo, prepared | 20 (20) of 20 | none | 35 / 60 / 61 s (17 / 30 / 42) | 36 (38) | 22 (30) | 21 (26) |
| Nela, unprepared | 15 (20) of 20 | night 2: 1, night 3: 4 | 37 / 63 / 68 s (18 / 30 / 43) | 31 (37) | 29 (34) | 23 (35) |
| Nela, prepared | 19 (20) of 20 | night 2: 1 | 37 / 62 / 64 s (18 / 31 / 41) | 33 (40) | 37 (37) | 35 (49) |

- The fire's mean at dawn was 148&ndash;150 throughout. Every planned mob arrived.
- Leo, unprepared, auto-fight only (sibling on Guard): 7 of 20 (9).
- Leo, unprepared, Chapter 2: 12 of 20 reached dawn 6 (16), after about 70 s; night 7 still 0, as the sim cannot play it.
- So preparing now makes a difference, but the unprepared still win far more than the 30% the spec aims for.
