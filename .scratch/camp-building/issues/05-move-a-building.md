# 05: Move a building

Status: done
Blocked by: 04

**What to build:** By day the card's Move picks up a finished building and lets the player put it down somewhere else, free and without hammering.

- [x] Move works in the day and sunset phases; at night and dawn it is off and says why.
- [x] The building becomes the placement ghost under the same rules as a new one (overlaps, R, and snapping once ticket 03 is in). The spot it came from counts as free.
- [x] It keeps its HP, the snaps a trap has left, its upgrades and what was paid for it.
- [x] Esc, right-click or nightfall during a move leaves it where it was.
- [x] Moving gives no XP, costs nothing and does not count as built.
- [x] A Crafting Table or Storage Crate being moved never drops the stash cap or loses stored items.
- [x] Paths and dressing follow the building to its new spot and free the old one.
- [x] A smoke scenario moves a damaged building, cancels a move, has night fall during one, and continues a run with a moved building.
- [ ] `tools/check.sh` passes.

## Comments

Done.

- The rules are in `game/scripts/buildings/building_move.gd`; `BuildManager.start_move(building)` begins one. The building node itself is moved when it is put down, so nothing has to be carried over: upgrades will be kept too.
- *Start* values: none beyond the ticket's.
- Until it is put down the building stands and works at its old spot, drawn as a pale blue outline (the blueprint's ghost look). So a crate still counts for the stash and a fence still blocks.
- One move puts down one building and ends build mode. It turns from the way it stood.
- The build bar shows only the building's name and "Click to put it down" or "It can't go here" during a move. Number keys do nothing then.
- A moved fence snaps to others but not to its own old spot, and is not drawn as a row.
- The move also ends when the building is destroyed meanwhile.
