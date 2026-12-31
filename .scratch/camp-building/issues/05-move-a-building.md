# 05: Move a building

Status: ready-for-agent
Blocked by: 04

**What to build:** By day the card's Move picks up a finished building and lets the player put it down somewhere else, free and without hammering.

- [ ] Move works in the day and sunset phases; at night and dawn it is off and says why.
- [ ] The building becomes the placement ghost under the same rules as a new one (overlaps, R, and snapping once ticket 03 is in). The spot it came from counts as free.
- [ ] It keeps its HP, the snaps a trap has left, its upgrades and what was paid for it.
- [ ] Esc, right-click or nightfall during a move leaves it where it was.
- [ ] Moving gives no XP, costs nothing and does not count as built.
- [ ] A Crafting Table or Storage Crate being moved never drops the stash cap or loses stored items.
- [ ] Paths and dressing follow the building to its new spot and free the old one.
- [ ] A smoke scenario moves a damaged building, cancels a move, has night fall during one, and continues a run with a moved building.
- [ ] `tools/check.sh` passes.

## Comments
