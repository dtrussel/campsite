# 02: Camp rank

Status: ready-for-agent
Blocked by: 01

**What to build:** The camp starts at rank 1 with a few buildings. By day the player raises the rank at the campfire's crafting panel; the campfire gets tougher and changes its look, and new buildings open. Ranks, costs, HP and which building needs which rank are in the spec's "Camp rank" section.

- [ ] Two rank recipes, "Stone Ring" (rank 2) and "Stone Hearth" (rank 3), replace the present Stone Hearth recipe. Only the next one is listed; at rank 3 none is.
- [ ] Raising the rank finishes at once, sets the campfire's maximum HP to 175 or 225 and heals it fully.
- [ ] It works in the day and sunset phases. At night and dawn the recipe is listed, cannot be crafted and says "By day only".
- [ ] Rank 2 has its own look, a ring of stones with a model from the Blender pipeline; rank 3 is the present hearth.
- [ ] The rank a building needs is data. One place answers whether a building is on offer, and the bar, the number keys and placing all ask it.
- [ ] Buildings above the rank are in the bar with a padlock and "Needs camp rank N". Choosing one says so and starts no placement.
- [ ] A banner through Announcements names what the new rank opened, and is not shown again on Continue.
- [ ] The rank is saved and restored, never drops during a run, and is 1 in a new run.
- [ ] A save without a rank continues at rank 3: 225 maximum HP, its saved HP with no free heal, and all its buildings.
- [ ] The sim's prepared camp has rank 2's campfire HP by night 3. Chapter 1 is run over at least 20 seeds as Leo and as Nela, and the win rates are noted under Comments; missing a target is noted for ticket 14, not tuned here.
- [ ] Unit tests cover what is on offer at each rank, and save, load, reset and an old save. A smoke scenario ranks up by day and fails to at night. The validator checks ranks 1&ndash;3 and that rank costs fit a stash of 20.
- [ ] Scenarios that placed rank 2 or 3 buildings or crafted the old hearth are changed to raise the rank first.
- [ ] `tools/check.sh` passes.

## Comments
