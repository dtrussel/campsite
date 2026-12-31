# 07: Upgrades, starting with Fence to Wall

Status: claimed
Blocked by: 02, 04

**What to build:** The whole upgrade path, on its first case: from rank 2, a Wooden Fence's card offers Reinforced Wall for the difference in cost. A hero hammers it up in place while the fence keeps standing. The rules are in the spec's "Upgrades" section.

- [x] An upgrade is data: what the building becomes, its cost and its rank. A building may have more than one. The card lists them with cost, rank and effect, and says why one is off.
- [x] The fence's upgrade costs the wall's cost less the fence's, per item and never below 0. Builder's Knack applies, through the same cost function as everything else.
- [x] Ordering one pays for it and makes the building a work site: the new shape shows as a ghost over the old one, with a progress bar.
- [x] The player's hero goes to it as to a blueprint (the oldest site, or by right-click), and the companion builds it on the Repair task. A finished upgrade gives the build XP and does not count toward the Builder badge.
- [x] Until it is finished the building blocks, works and takes damage as the old one. The damage it had carries over as missing HP.
- [x] An upgrade nobody has started on can be taken back on the card for a full refund. If the building is destroyed first, what was paid is lost.
- [x] Upgrades can be ordered at night too.
- [x] While a building is being upgraded, Dismantle is off and says why, and so is Move (whichever of this ticket and 05 comes second sees to it). Afterwards the refund counts the upgrade too.
- [x] An upgrade under way is saved and restored with its progress and what was paid. The Reinforced Wall can still be built directly.
- [x] Paths and dressing follow the finished shape.
- [x] Unit tests cover the costs. A smoke scenario covers a hero and the companion finishing one, damage carried over, taking one back, and Continue half-way. The validator fails on an upgrade to an unknown building, one that leads in a circle, and a cost with an unknown item or above 20.
- [ ] `tools/check.sh` passes.

## Comments

- **Adding an upgrade:** an `UpgradeOption` in the building's `.tres` (`becomes`, `cost`, `needs_camp_rank`, `effect`), and the result's own `.tres` and scene with `in_build_bar = false`. The card, costs, save, warm-up and validator follow from the data. Leave `cost` empty for the difference in cost, as the fence does.
- *Start* values: the fence's upgrade is rank 2, 3 stone and 2 clay (the difference), and takes the wall's 3 s of hammering. Its card line is "Three times as tough".
- The finished building is a new node from the result's scene. HP lost (for a trap, snaps used) and what was paid carry over; anything else a building remembers does not by itself.
- The new shape rises over the old one, drawn 2% larger so that surfaces they share do not flicker. The drawing of a site moved out of `building.gd` into `site_look.gd`, shared by blueprints and upgrades.
- The oldest site is counted from when it was ordered. After Continue the order is that of the buildings in the save.
- The upgrade's XP has the source `upgrade`, so it does not count as built.
- Not done here: the rank banner names only new buildings, not the upgrades a rank opens.
