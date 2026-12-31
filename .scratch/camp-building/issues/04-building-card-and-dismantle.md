# 04: Building card and Dismantle

Status: done
Blocked by: none

**What to build:** Outside build mode, left-clicking a finished building opens a small card beside it: its name, its HP and what can be done with it. The first thing is Dismantle, by day, for half of what was paid.

- [x] The card opens on a left-click on any finished building, stays on screen, and closes on Esc (without opening the pause menu), a click elsewhere, or when the building is gone. The game does not pause.
- [x] Left-click on a finished building no longer repairs or crafts. Right-click repairs a damaged building, sends the hero to a blueprint and opens crafting at the Crafting Table, as before. Left-click on a blueprint, a mob, a resource and the campfire is unchanged.
- [x] The cursor tells that a building can be clicked, and still tells that it is damaged.
- [x] Dismantle works in the day and sunset phases; at night and dawn it is off and says why.
- [x] It gives back half of everything paid, rounded down per item, whatever the building's HP. The card shows what comes back before the click. What does not fit in the stash is lost.
- [x] Finished buildings keep and save what was paid for them. One from an older save counts as having cost its definition's cost.
- [x] Paths and dressing follow at once, and a dismantled crate lowers the stash cap as a destroyed one does.
- [x] Unit tests cover the refund. A smoke scenario opens the card, repairs by right-click, dismantles, fails to at night, and dismantles after Continue.
- [x] `tools/check.sh` passes.

## Comments

Done.

- The card is `BuildingCard` (`game/scripts/ui/building_card.gd`); what it offers is `BuildingAction.of(building)`. Dismantle's rules are in `game/scripts/buildings/dismantle.gd`.
- *Start* values: none beyond the ticket's (half back, day and sunset).
- The refund is paid before the building goes, so a dismantled crate's own room still counts for it. What is then over the lower cap is kept, as when a crate is destroyed. When part of a refund does not fit, the card shows only what does, and says the rest is lost.
- A Snap Trap blocks nothing, so no click reached it before. It can now be clicked, also as a blueprint.
- On a finished building with nothing to repair, right-click still walks there. A mob close to the cursor still wins over an intact building.
- The card also says "Right-click it to repair" (or "to craft"), since the left click used to do that.
- Paths now follow any building that goes (`BuildManager.building_removed`). Before, one restored by Continue, or a blueprint taken back, left a hole in them.
- Building and dismantling over and over earns 5 build XP for 2 Wood a fence. Left as it is; look at it in tuning.
