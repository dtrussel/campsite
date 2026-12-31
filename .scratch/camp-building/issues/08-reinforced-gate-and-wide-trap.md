# 08: Reinforced Gate and Wide Trap

Status: ready-for-agent
Blocked by: 06, 07

**What to build:** The other two upgrades that rank 2 opens.

- [ ] A Gate upgrades to a Reinforced Gate with 150 HP that lets heroes through as before.
- [ ] A Snap Trap upgrades to a Wide Trap: each snap catches up to 3 imps within reach and uses one of its 5 snaps.
- [ ] The snaps a trap has used carry over, and Trap Refill works on a Wide Trap.
- [ ] A snap that catches three counts as one in the trap statistic.
- [ ] The placement ghost sees a Snap Trap or Wide Trap (it has no collider): nothing is placed on one, and clicking its unstarted blueprint in build mode takes it back. Found by ticket 01.
- [ ] A smoke check moves a Gate from its card: heroes pass at the new spot and mobs do not.
- [ ] Both have models that grow from the present ones, and icons. They are not in the build bar by themselves, and are part of the warm-up.
- [ ] *Start* costs are about those of the building itself, and are noted under Comments.
- [ ] Smoke checks cover three imps caught by one snap, a carried-over snap count, and a hero and a mob at a Reinforced Gate.
- [ ] `tools/check.sh` passes.

## Comments
