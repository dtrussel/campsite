# 08: Reinforced Gate and Wide Trap

Status: done
Blocked by: 06, 07

**What to build:** The other two upgrades that rank 2 opens.

- [x] A Gate upgrades to a Reinforced Gate with 150 HP that lets heroes through as before.
- [x] A Snap Trap upgrades to a Wide Trap: each snap catches up to 3 imps within reach and uses one of its 5 snaps.
- [x] The snaps a trap has used carry over, and Trap Refill works on a Wide Trap.
- [x] A snap that catches three counts as one in the trap statistic.
- [x] The placement ghost sees a Snap Trap or Wide Trap (it has no collider): nothing is placed on one, and clicking its unstarted blueprint in build mode takes it back. Found by ticket 01.
- [x] A smoke check moves a Gate from its card: heroes pass at the new spot and mobs do not.
- [x] Both have models that grow from the present ones, and icons. They are not in the build bar by themselves, and are part of the warm-up.
- [x] *Start* costs are about those of the building itself, and are noted under Comments.
- [x] Smoke checks cover three imps caught by one snap, a carried-over snap count, and a hero and a mob at a Reinforced Gate.
- [x] `tools/check.sh` passes.

## Comments

- *Start* costs, on top of the building: Reinforced Gate 2 stone, 1 clay and 1 scrap (a Gate is 4 wood); Wide Trap 2 wood and 2 scrap (a Snap Trap is 3 wood and 1 scrap). The options have no cost of their own, so it is the difference between the two buildings' costs. Both take 3 s of hammering.
- *Start* values of the Wide Trap: an imp sets it off within 0.8 m, as with a Snap Trap, and the snap takes the nearest others within 1.5 m too (`catches` 3, `catch_radius` 1.5). Damage, hold and re-arming are the Snap Trap's. Its ground is 1.0 x 1.2 m instead of 0.9 x 0.7 m.
- Any trap now takes the nearest mob within reach, not the first in the list.
- Both are scenes with the scripts there were (`gate.gd`, `snap_trap.gd`). An upgraded trap is armed at once, even if the old one had just snapped.
- The ghost finds traps by comparing footprints (`BuildGhost.blockers()`), because traps stay on collision layer 0, which beasts, the Moon-Eater and clicks go by.
- The Gate's stake and the trap's parts are shared functions in the art scripts now. The old models were not rebuilt.
- Smoke checks: `wide_trap.gd`, `gate_moved_and_reinforced.gd`. `_aim()` moved to `building_scenario.gd`.
