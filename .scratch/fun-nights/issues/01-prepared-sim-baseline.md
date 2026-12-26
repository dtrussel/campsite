# 01: A prepared player in the balance sim, and today's numbers

Status: done
Blocked by: none

**What to build:** the balance sim can play as an unprepared or a modestly prepared hero over many seeds, and prints a summary to tune against. Then record how today's game does, before anything changes.

- [x] A "prepared" option gives the camp, by night 3, 4 fences, 1 Snap Trap, 2 torches and tool tier 1, building up over the days (state in the sim's header what it has on each night).
- [x] One seed fixes everything random in the sim: spawn sides, loot and perks, not only the perk deal.
- [x] A summary gives, per setup: wins, the night and reason of each loss, night lengths in game seconds, and fire and hero HP at each dawn.
- [x] Separate seeds can run as separate processes at once, each with its own `user://`, so a batch takes about a minute.
- [x] Under Comments: Chapter 1 over at least 20 seeds, prepared and unprepared, for Leo and for Nela; and nights 5&ndash;7 of Chapter 2, with how many planned mobs never arrived before dawn.
- [x] `tools/check.sh` passes.

## Comments

**2026-12-26, done.** `tools/balance_sim.sh` plays `game/tests/sim/balance_sim.tscn` over many seeds, one process each, and sums the setups up. The options, the prepared camp night by night and what the sim leaves out are in the header of `balance_sim.gd`. The game plays as before; its one code change is a switch on the navigation baker (`bake_on_thread`, on as ever) that the sim turns off.

### Two things the spec has wrong

- **Mobs arrive every 2.5 s, not every 5.5 s.** `TestWorld.tscn` sets `spawn_interval_seconds = 2.5` on its MobSpawner, which overrides the script's 5.5. Playtest 1's slower interval changed only the script, so it never took effect. So **no planned mob fails to arrive**: 0 of 22 on night 5 and 0 of 26 on night 6, in all 77 and 76 runs that reached those dawns. A night ends after about 17, 30, 42, 52, 61 and 71 s (nights 1&ndash;6), well inside its 120 s.
- **A hero who fights wins Chapter 1 every time, prepared or not.** That fits the Problem Statement's pattern, more strongly. Preparing shows only in the HP left.

### Chapter 1, today's game

20 seeds each, hero chases the nearest mob, sibling on Guard. HP is the mean at dawn, with the lowest and highest.

| Setup | Won | Lost | Night 1 / 2 / 3 length | Fire, night 3 | Hero, night 1 | Hero, night 2 | Hero, night 3 |
|---|---|---|---|---|---|---|---|
| Leo, unprepared | 20 of 20 | none | 17 / 30 / 42 s | 147 (138&ndash;150) | 37 (33&ndash;41) | 27 (16&ndash;38) | 14 (7&ndash;21) |
| Leo, prepared | 20 of 20 | none | 17 / 30 / 42 s | 150 (150&ndash;150) | 38 (33&ndash;45) | 30 (20&ndash;40) | 26 (10&ndash;34) |
| Nela, unprepared | 20 of 20 | none | 18 / 30 / 43 s | 146 (122&ndash;150) | 37 (23&ndash;40) | 34 (14&ndash;46) | 35 (21&ndash;49) |
| Nela, prepared | 20 of 20 | none | 18 / 31 / 41 s | 150 (150&ndash;150) | 40 (31&ndash;43) | 37 (18&ndash;46) | 49 (32&ndash;52) |

The fire's mean at dawn on nights 1 and 2 was 148&ndash;150 in every setup (150 is full).

How the player plays matters far more than the camp does. Leo, unprepared, 20 seeds each:

| Hero | Sibling | Won | Lost |
|---|---|---|---|
| Chases | Follow | 18 of 20 | night 3: 2 knocked out |
| Chases | Idle | 17 of 20 | night 3: 3 knocked out |
| No commands, auto-fight only | Guard | 9 of 20 | the fire went out: 6 on night 2, 5 on night 3 |
| No commands, auto-fight only | Idle | 5 of 20 | the fire went out: 10 on night 2, 5 on night 3 |

### Chapter 2, nights 5&ndash;7

Whole runs from night 1, 20 seeds each, sibling on Guard. "Dawned" is out of the runs that reached that night.

| Setup | Night 5 | Hero HP | Night 6 | Hero HP | Never arrived (5 / 6) | Night 7 |
|---|---|---|---|---|---|---|
| Leo, unprepared | 17 of 19 | 17 (6&ndash;32) | 16 of 17 | 12 (3&ndash;28) | 0 / 0 | 0 of 16 |
| Leo, prepared | 20 of 20 | 27 (12&ndash;37) | 20 of 20 | 55 (43&ndash;71) | 0 / 0 | 0 of 20 |
| Nela, unprepared | 20 of 20 | 51 (39&ndash;55) | 20 of 20 | 57 (46&ndash;61) | 0 / 0 | 0 of 20 |
| Nela, prepared | 20 of 20 | 58 (58&ndash;58) | 20 of 20 | 61 (61&ndash;61) | 0 / 0 | 0 of 20 |

Every loss was "You were knocked out" (Leo unprepared also lost one run on night 4). **Night 7 is not a baseline for the Moon-Eater:** the sim's hero never feeds the Moon Lantern and stands in every slam. For the same reason mobs that never arrived are not counted there; its plan is the boss and 4 imps.

### Limits

- Days are skipped: both heroes start each night at full HP, nothing is eaten, and the campfire is never mended. The prepared camp has no Crafting Table (it would draw Bramble Beasts) and its cost is not checked against what a day gathers.
- The hero never dodges or retreats and always goes for the nearest mob, but also never hesitates or gets lost. A real child is probably between "chases" and "auto-fight only", so a sim win rate is a guide to direction, not a forecast.
- Perks are the first card dealt. The sibling keeps one task all night.
- Numbers from the old sim do not compare: it stepped the game 0.1 s at a time and its clock ran on real time.

### Checks on the sim itself

- One seed played alone and ten times at once on 4 cores gave the same hero, sibling and mob positions on every step, for two setups; another seed gave the same result 40 times out of 40.
- A setup of 20 seeds of Chapter 1 takes about a minute on 4 cores; of Chapter 2, about three.
- Godot crashes in about 1 sim run in 100 (signal 11 on an engine thread, before the first night ends). The cause was not found, and whether the game itself can do it is unknown; 160 runs of a unit test, which has no camp, never did. The script plays the seed again and keeps the crash log.
