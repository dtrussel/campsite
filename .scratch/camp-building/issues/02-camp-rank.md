# 02: Camp rank

Status: done
Blocked by: 01

**What to build:** The camp starts at rank 1 with a few buildings. By day the player raises the rank at the campfire's crafting panel; the campfire gets tougher and changes its look, and new buildings open. Ranks, costs, HP and which building needs which rank are in the spec's "Camp rank" section.

- [x] Two rank recipes, "Stone Ring" (rank 2) and "Stone Hearth" (rank 3), replace the present Stone Hearth recipe. Only the next one is listed; at rank 3 none is.
- [x] Raising the rank finishes at once, sets the campfire's maximum HP to 175 or 225 and heals it fully.
- [x] It works in the day and sunset phases. At night and dawn the recipe is listed, cannot be crafted and says "By day only".
- [x] Rank 2 has its own look, a ring of stones with a model from the Blender pipeline; rank 3 is the present hearth.
- [x] The rank a building needs is data. One place answers whether a building is on offer, and the bar, the number keys and placing all ask it.
- [x] Buildings above the rank are in the bar with a padlock and "Needs camp rank N". Choosing one says so and starts no placement.
- [x] A banner through Announcements names what the new rank opened, and is not shown again on Continue.
- [x] The rank is saved and restored, never drops during a run, and is 1 in a new run.
- [x] A save without a rank continues at rank 3: 225 maximum HP, its saved HP with no free heal, and all its buildings.
- [x] The sim's prepared camp has rank 2's campfire HP by night 3. Chapter 1 is run over at least 20 seeds as Leo and as Nela, and the win rates are noted under Comments; missing a target is noted for ticket 14, not tuned here.
- [x] Unit tests cover what is on offer at each rank, and save, load, reset and an old save. A smoke scenario ranks up by day and fails to at night. The validator checks ranks 1&ndash;3 and that rank costs fit a stash of 20.
- [x] Scenarios that placed rank 2 or 3 buildings or crafted the old hearth are changed to raise the rank first.
- [x] `tools/check.sh` passes.

## Comments

The campfire (`BaseCore.rank`) holds the rank and saves it; the recipes "Stone Ring" and "Stone Hearth" (effect `camp_rank`) raise it. Smoke scenario `camp_rank.gd`, padlocks in `build_bar.gd`, unit tests `test_base_core.gd` and `test_build_offer.gd`.

- **What is on offer** lives in `game/scripts/buildings/build_offer.gd`: `BuildOffer.reason_off(definition)` is "" or why not. The bar, `BuildManager.choose()`, `enter_build_mode()` and the HUD's build slot ask it. For ticket 07, `rank_reason(rank)` answers for an upgrade, and `opened_by(rank)` feeds the banner. For ticket 11, the profile's answer goes in the same place. `BaseCore.rank_raised` tells whoever shows the rank.
- Moving a building that stands does not ask what is on offer (`start_move()`), so nothing locked later holds it in place.
- *Start* values: costs and HP as in the spec's table; 10 XP for each rank, as the old hearth gave. A refused choice is said on the bar for 2.5 s.
- The rank's banner waits for a level-up's banner and a perk pick, and nightfall does not drop it.
- The stone ring is 1,400 triangles, a 512 px bake (`stone_ring` in `art/props/forage.py`).
- Scenarios that go through the bar or craft the hearth raise the rank first. Those that put a building straight into the world to test the building itself do not: they never ask what is on offer.
- In the sim the prepared camp reaches rank 2 on day 3, with the full heal and its XP. Tools did not change with the rank.

Chapter 1 in the sim, 20 seeds each (1&ndash;20), sibling on Guard. Every target is met, so nothing is left for ticket 14 here:

| | Prepared (target at least 70%) | Unprepared (target at most 30%) | Night 1 |
|---|---|---|---|
| Leo | 19 of 20 (95%) | 0 of 20 (0%) | never lost |
| Nela | 20 of 20 (100%) | 3 of 20 (15%) | never lost |
