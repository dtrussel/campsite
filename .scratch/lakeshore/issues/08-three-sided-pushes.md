# 08: Pushes from up to three sides

Spec: [the Lakeshore](../spec.md)

**What to build:** Each open side of the Lakeshore is pressed harder than in the forest, and the warnings say where.

**Blocked by:** 02

**Status:** done

- [x] The fewest and the most sides of a push, per night, belong to the campsite, and so may wave sizes; Hollow Wood's are unchanged
- [x] Lakeshore start values: night 1 one side; from night 2 at least two; night 3 up to three
- [x] Every push is warned of on each of its sides, and only there
- [x] The balance sim can play a campsite by name and reports on it
- [x] Unit tests cover the sides a push may have

## Comments

**Outcome.** `CampsiteDefinition` has `least_push_sides` and `most_push_sides` (by night, later nights reuse the last) and `wave_sizes` (its own imps a night; empty for the shared list, as on both campsites now). `MobSpawner.least_push_sides` is gone.

| Sides of a push | Night 1 | Night 2 | Night 3 on |
|---|---|---|---|
| Hollow Wood | 1-2 | 1-2 | 2 |
| The Lakeshore | 1 | 2 | 2-3, evenly |

**Hollow Wood is the same.** The plans of 200 seeds, nights 1 to 12, in Chapter 1, Chapter 2 and Endless (mobs, order, sides, starts, loot) are the same before and after, and so are four sim runs, night by night. Some of its seeds are written down in `test_push_sides.gd`.

**Warnings.** They needed no change: the smoke scenario `lakeshore_pushes.gd` plays nights 1 and 3, and holds each push's marks to its sides and its mobs to the marks. Three badges fit on the screen at once.

**The sim.** `campsite=lakeshore`, alone or with `endless`; the campsite heads each setup's line. The camp is built across the lanes of the campsite played, in their order, from its definition. With three lanes the fourth fence makes the first lane's line (the south's) longer, so both campsites cost the same.

**For ticket 11.**

- The rank 2 camp with upgraded fences is `walled`: as `prepared`, but rank 2 and 2 Reinforced Walls by night 2, and 4 by night 3. From night 4 on it is the `upgraded` camp a night early.
- `SEEDS=20 tools/balance_sim.sh "hero=leo campsite=lakeshore prepared" "hero=leo campsite=lakeshore walled" "hero=nela campsite=lakeshore prepared" "hero=nela campsite=lakeshore walled"`. A 3-night run takes about half a minute of one core.
- A first look (seeds 1 to 6, before ticket 03 moved the lake): all 24 runs are won, prepared or walled, and the campfire is hardly touched. So three sides alone do not make it hard for the sim's default hero, who runs out to fight, and the walls do not matter yet. The sides are not enough of a lever; `wave_sizes` raises the imps only, and Bramble Beasts and gremlins have no number per campsite.
