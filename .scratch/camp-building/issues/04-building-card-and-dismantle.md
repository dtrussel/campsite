# 04: Building card and Dismantle

Status: ready-for-agent
Blocked by: none

**What to build:** Outside build mode, left-clicking a finished building opens a small card beside it: its name, its HP and what can be done with it. The first thing is Dismantle, by day, for half of what was paid.

- [ ] The card opens on a left-click on any finished building, stays on screen, and closes on Esc (without opening the pause menu), a click elsewhere, or when the building is gone. The game does not pause.
- [ ] Left-click on a finished building no longer repairs or crafts. Right-click repairs a damaged building, sends the hero to a blueprint and opens crafting at the Crafting Table, as before. Left-click on a blueprint, a mob, a resource and the campfire is unchanged.
- [ ] The cursor tells that a building can be clicked, and still tells that it is damaged.
- [ ] Dismantle works in the day and sunset phases; at night and dawn it is off and says why.
- [ ] It gives back half of everything paid, rounded down per item, whatever the building's HP. The card shows what comes back before the click. What does not fit in the stash is lost.
- [ ] Finished buildings keep and save what was paid for them. One from an older save counts as having cost its definition's cost.
- [ ] Paths and dressing follow at once, and a dismantled crate lowers the stash cap as a destroyed one does.
- [ ] Unit tests cover the refund. A smoke scenario opens the card, repairs by right-click, dismantles, fails to at night, and dismantles after Continue.
- [ ] `tools/check.sh` passes.

## Comments
