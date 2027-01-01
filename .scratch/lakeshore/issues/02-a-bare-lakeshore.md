# 02: A bare Lakeshore you can play

Spec: [the Lakeshore](../spec.md)

**What to build:** A run of 3 nights on the Lakeshore can be started, played, saved, continued, won and lost. It is plain: existing models only. It starts from a test or debug setting; the title button is ticket 05.

**Blocked by:** 01

**Status:** done

- [x] The run config holds the campsite: saved, kept by Again, Hollow Wood for a save without one; a save naming an unknown campsite is treated as unreadable
- [x] A 3-night Lakeshore run belongs to no chapter and deals its omens as Chapter 1 does
- [x] The lake takes the whole north side, drawn with the pond's water; lanes run east, south and west; no mob spawns in the north
- [x] Resources stand in the four corners in the spec's start amounts
- [x] The run config answers whether the campsite has a Moon Lantern, and none stands at the Lakeshore
- [x] The warm-up loads what the campsite in play needs, and only that
- [x] The validator checks every campsite: resources, lanes and chest spots reachable and on dry land, lanes clear, nothing hides a mob
- [x] The exported build's selftest loads both campsites and their ground
- [x] A smoke scenario plays a Lakeshore run to a win, and through save and Continue

## Comments

**Outcome.** The Lakeshore is `resources/campsites/lakeshore.tres` and `scenes/world/Lakeshore.tscn` (`LakeshoreDressing`, `LakeshoreYard`, `LakeshorePlants`, `Lake`). A run there is saved, continued, won and lost.

**To start one.** By hand: `godot --path game -- --lakeshore` (also a playtest build). In a smoke scenario: `_start_fresh_run(_run_of(RunConfig.for_lakeshore()))`. An Endless run there: `RunConfig.for_endless()` with `campsite_id = Campsites.LAKESHORE`. Pictures: `tools/world_views.sh <folder> medium lakeshore day night groves lanes`.

**Hollow Wood is the same.** Every node and plant of the run, the title and hero select stands where it did (dumped and compared), and 45 pictures (camp, groves, lanes, edges; day, sunset, night; Medium) are the same to the pixel.

**Measured.** The Lakeshore is within the forest's frame budget by day and by night on each quality (`frame_budget.tscn -- lakeshore`; not yet a step of `tools/check.sh`). The exported build's selftest opens both campsites, and its Lakeshore was drawn and looked at: the ground is painted.

**Decisions.**

- `chapter` is `RunConfig.NO_CHAPTER` (0) for a 3-night run there. Endless keeps chapter 2. `Profile.record_run_end` records no chapter for it, or a "chapter 0" would be won.
- The waterline is at z = -9.6, give or take 0.85 m, 4 m past the yard. From the campfire at the normal zoom the lake is just out of the picture; it shows from about the north edge of the yard. To have it always in view it would have to lie in the yard: to be judged with the look.
- `Lake` already has a collider (4 m tall, on the buildings' layer, so that its top is no floor for the paths). Without it nobody could play there.
- Each corner's look is a first go with existing models.

**Seams for the tickets built on this.**

- *03, the shore:* `CampsiteDefinition.in_water(p, margin)` and `lake_edge(x)` (the z of the waterline) say where the water is, for the pond too. `Lake._shore_wall()` is what stops bodies, paths and the build ghost; its edge is the waterline itself. Not looked at: knockback, mobs' and the companion's own steering, fence ends, loot. `tools/campsite_checks.gd` checks the paths only.
- *04, no Moon Lantern:* `RunConfig.has_moon_lantern()` is the rule to ask; `CampWorld.set_up` takes the node out, so `MoonLantern.find` is null. A whole run gives no script error, but texts, the shard card and loading tips are untouched. The definition has no `chest_spots`, so no chest is placed, but Again and Endless still roll a `day_chest_day`.
- *05, title and end screen:* start with `GameManager.open_hero_select(RunConfig.for_lakeshore())`; `campsite().display_name` is "The Lakeshore". Continue's caption does not name the campsite yet.
- *06, cards and badges:* `StoryLibrary.find(..., 0)` finds only the beats for any chapter (the two losses), so neither an opening nor a closing card shows now. A win already counts for Both Heroes, and no chapter is recorded as won.
- *08, pushes:* `MobSpawner.campsite` is the definition; the sides' numbers can go there. The lanes stand in the order south, east, west, and that order decides what a seed gives.
- *10, the look:* each part of `LakeshoreDressing` has its own random state, so one can change without moving the next. What needs a collider goes into `SOLID_DRESSING`.
