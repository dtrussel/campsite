# 12: Berry Planter

Status: done
Blocked by: 11

**What to build:** The Gatherer badge opens the Berry Planter: berries in the camp, which gremlins like too.

- [x] A profile with the Gatherer badge has it, beside the Quick Hands perk the badge already gives.
- [x] It grows 2 berries every 40 s and holds up to 6, and shows how many are on it. It grows by day and by night, and nothing while a blueprint.
- [x] The player's hero picks it like a berry bush, and so does the companion on Gather. Picked berries go to the stash up to its cap, the rest stay on the planter, and they count as gathered.
- [x] A gremlin goes for a planter with berries before the stash, takes them and flees. Caught, it drops them. An empty planter does not tempt it.
- [x] A damaged planter can still be repaired by right-click, and the berries still be picked; which comes first is told by the cursor.
- [x] The berries on it are saved and restored.
- [x] Refunds (a blueprint or upgrade taken back, a dismantled building) do not count as gathered, so they cannot farm the Gatherer badge. Found by ticket 07.
- [x] It has a model, an icon and a place in the warm-up. Its *start* cost and HP are noted under Comments.
- [x] Smoke checks cover growing, picking by both heroes, a full stash, a gremlin's raid, and Continue.
- [x] `tools/check.sh` passes.

## Comments

Done. The planter (`BerryPlanter`) has a `BerryPatch` once it is built, a `ResourceNode` that fills up, so gathering by either hero works as at a bush.

*Start* values: 5 Wood and 2 Clay, 60 HP, 4 s to build, 1 s to pick (a bush's). Growth (2 every 40 s, 6 at most) is in `BerryPatch.tscn`.

Choices:
- One pick takes all the stash has room for.
- On a damaged planter a right-click picks first and repairs once there is nothing to pick, or the stash is full; the cursor and the card's line follow the same rule. The companion on Repair mends it either way.
- The berries on it are the count: one shown for each. The card says the number too.
- A gremlin takes all the berries on it, not only the 4 it takes from a stash. A hero who is picking then stops with nothing.
- The time toward the next growth is not saved: Continue starts those 40 s again. Berries on a planter that is dismantled or destroyed are lost.
- Loot dropped by a gremlin that robbed the stash still counts as gathered again when picked up, as before this ticket. Only refunds were changed.
- `BuildGhost.blockers(except)` now also leaves out bodies inside the moved building.
