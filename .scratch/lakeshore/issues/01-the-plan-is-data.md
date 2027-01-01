# 01: The map's plan becomes a campsite's data

Spec: [the Lakeshore](../spec.md)

**What to build:** Everything the fixed map plan says today (groves, pond, paths, lanes, spawn sides, chest spots, resource places, landmarks, what the forest wall is made of) comes from a **campsite definition**, and whatever asks the plan asks the campsite in play. Only Hollow Wood exists yet, and a player sees no difference at all.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] One campsite definition holds Hollow Wood's plan; ground painting, grass, flowers, bushes, grove plants, yard, dressing, chest, spawner and the checks read it from the campsite in play
- [x] What only Hollow Wood has (pond, woodlot, fairy ring, the tent's yard) is its own scene or dressing, not a condition in shared code
- [x] Heroes, campfire, camera, lighting, navigation and spawner are shared, so that a second campsite needs none of them again
- [x] The ground is painted for the campsite when a run loads; the title and hero select show Hollow Wood
- [x] The world pictures (camp, groves, lanes, edges; day, sunset, night) are the same before and after, apart from what drifts by itself; the comparison is noted under Comments
- [x] Frame budget numbers are unchanged, and the exported build's selftest still finds the ground's three paintings

## Comments

**Outcome.** `WorldLayout` is gone. A campsite is a `CampsiteDefinition` (`game/resources/campsites/hollow_wood.tres`) and its dressing scene (`scenes/world/HollowWood.tscn`). `RunConfig.campsite()` says which is in play; `Main` hands it to `CampWorld.set_up()` before the world enters the tree. The plan is passed to whatever needs it, so there is no global to go stale between the title and a run.

**The same before and after:**

- *World:* every node and plant of the run, the title and hero select stands exactly where it did (dumped to 9 decimals). Two things differ in the tree only: the fourth tree is listed beside the other three, and the spawn markers are gone (the lanes say where mobs rise).
- *Pictures:* 47 views (camp, groves, lanes, edges, close; day, sunset, night; Medium). The untouched build gives the same pixels every time; the new one differs from it in 0 to 10 pixels of 921,600 a view, each where flowers or leaves overlap at the same depth. The cause is that the plant shader is now loaded earlier: loading it earlier in the untouched build gives the same pixels in the day view.
- *Frame budget:* the same draw calls in every view. A few night views differ by 2 to 32 triangles, less than two runs of the untouched build do from each other.
- *Balance sim:* the same results, seed for seed (4 runs).
- *Exported build:* the selftest finds the three paintings and now opens every campsite; its title was also drawn and looked at.

**Decisions.**

- What can be gathered is in the definition, not the scene, so amounts are tuned in one place.
- Sides are now called `north`, `south`, `east`, `west` (they were the markers' names); only the playtest log shows them. Their order in the definition picks the sides a seed gives: keep it.
- `gate_set_back` on a lane keeps an old accident: the west lane's dead trees stood 1.5 m further back, like the south's, through a rounding error.

**For the next ticket.** `RunConfig.campsite()` always answers Hollow Wood. The Moon Lantern is still in the shared `TestWorld.tscn`. Water is one round pond: a lake needs `in_water`, `on_shore` and the ground shader to know it. The forest wall and its bushes go all round and need a grove in every corner. A new campsite needs its entries in `tools/dressing_checks.gd` (`SOLID_DRESSING`, `GROVE_PLANTS`).
