# 07: Upgrades, starting with Fence to Wall

Status: ready-for-agent
Blocked by: 02, 04

**What to build:** The whole upgrade path, on its first case: from rank 2, a Wooden Fence's card offers Reinforced Wall for the difference in cost. A hero hammers it up in place while the fence keeps standing. The rules are in the spec's "Upgrades" section.

- [ ] An upgrade is data: what the building becomes, its cost and its rank. A building may have more than one. The card lists them with cost, rank and effect, and says why one is off.
- [ ] The fence's upgrade costs the wall's cost less the fence's, per item and never below 0. Builder's Knack applies, through the same cost function as everything else.
- [ ] Ordering one pays for it and makes the building a work site: the new shape shows as a ghost over the old one, with a progress bar.
- [ ] The player's hero goes to it as to a blueprint (the oldest site, or by right-click), and the companion builds it on the Repair task. A finished upgrade gives the build XP and does not count toward the Builder badge.
- [ ] Until it is finished the building blocks, works and takes damage as the old one. The damage it had carries over as missing HP.
- [ ] An upgrade nobody has started on can be taken back on the card for a full refund. If the building is destroyed first, what was paid is lost.
- [ ] Upgrades can be ordered at night too.
- [ ] While a building is being upgraded, Dismantle is off and says why, and so is Move (whichever of this ticket and 05 comes second sees to it). Afterwards the refund counts the upgrade too.
- [ ] An upgrade under way is saved and restored with its progress and what was paid. The Reinforced Wall can still be built directly.
- [ ] Paths and dressing follow the finished shape.
- [ ] Unit tests cover the costs. A smoke scenario covers a hero and the companion finishing one, damage carried over, taking one back, and Continue half-way. The validator fails on an upgrade to an unknown building, one that leads in a circle, and a cost with an unknown item or above 20.
- [ ] `tools/check.sh` passes.

## Comments
