# 12: Berry Planter

Status: ready-for-agent
Blocked by: 11

**What to build:** The Gatherer badge opens the Berry Planter: berries in the camp, which gremlins like too.

- [ ] A profile with the Gatherer badge has it, beside the Quick Hands perk the badge already gives.
- [ ] It grows 2 berries every 40 s and holds up to 6, and shows how many are on it. It grows by day and by night, and nothing while a blueprint.
- [ ] The player's hero picks it like a berry bush, and so does the companion on Gather. Picked berries go to the stash up to its cap, the rest stay on the planter, and they count as gathered.
- [ ] A gremlin goes for a planter with berries before the stash, takes them and flees. Caught, it drops them. An empty planter does not tempt it.
- [ ] A damaged planter can still be repaired by right-click, and the berries still be picked; which comes first is told by the cursor.
- [ ] The berries on it are saved and restored.
- [ ] Refunds (a blueprint or upgrade taken back, a dismantled building) do not count as gathered, so they cannot farm the Gatherer badge. Found by ticket 07.
- [ ] It has a model, an icon and a place in the warm-up. Its *start* cost and HP are noted under Comments.
- [ ] Smoke checks cover growing, picking by both heroes, a full stash, a gremlin's raid, and Continue.
- [ ] `tools/check.sh` passes.

## Comments
