# 07: Bushes and flowers round the camp

Status: done
Blocked by: 06

**What to build:** Round bushes and flower clusters frame the edge of the yard, and nobody mistakes one for something to gather.

- [x] Dressing bushes are lower and plainer than berry bushes, with white or yellow flowers at most. Red berries appear only on bushes that can be gathered.
- [x] Dressing keeps a little distance from every resource.
- [x] The berry bush, full and picked, matches the new look and still stands out.
- [x] In the yard and the mob lanes, dressing is below a hero's knee.
- [x] No new dressing blocks a hero, a mob or a building spot.
- [x] Validator: dressing has no colliders, and the knee-height rule holds.
- [x] Within the frame budget of ticket 06.

## Comments

Pictures, before and after on Medium: `captures/plants-camp-before-after.webp` (camp by day and night), `captures/plants-close-before-after.webp` (nearest zoom, a dressing bush beside a berry bush, day and night) and `captures/plants-sunset-ring-before-after.webp` (sunset and the Fairy Ring). `tools/world_views.sh <folder> medium close` takes the close one again.

**Left for the user:** the third box, whether the berry bush fits the look and stands out.

**Done**

- **Flowers:** clusters of white daisies, yellow buttercups and purple lupines over a few leaves. They stand where the thin flowers stood, all over the map, with more beds round the yard, at the lamps and the mouths of the lanes. A cluster that would crowd another, the dirt or a resource is left out; the lupines in the mob lanes became low daisies.
- **Bushes:** round mounds of leaves, darker than the berry bush, some with a few white and yellow flowers. Nine groups frame the camp's corners; the old flower bushes in the Fairy Ring and the forest wall behind it are replaced in place.
- **Berry bush:** built the same way (`art/nature/bush.py`), with fresher and larger leaves, bigger and redder berries spread all round, and 10% larger in the game. 2,471 triangles (was 4,520), picked 959 (was 2,600). Its icon is rendered again.
- **Knee height:** 0.25 m, measured on the smaller hero's skeleton. `PlantField` itself shrinks any plant in the yard or a lane to it, which also made 166 clumps of grass and 11 ferns there smaller.
- The validator checks colliders, knee height, the distance to resources, and that no bush the player can reach is as tall as the berry bush.
- A building hides a bush and its shadow together (`dressing_makes_way.gd` checks it).
- Low draws half of the daisies and buttercups, as it does with the grass. Before, it drew all the flowers.

**Measured** (draw calls / triangles)

| | High | Medium | Low |
|---|---|---|---|
| Day, ticket 06 | 534 / 1,072,353 | 413 / 630,225 | 288 / 289,326 |
| Day, now | 527 / 1,054,703 | 412 / 632,633 | 292 / 295,290 |
| Night, ticket 06 | 622 / 1,367,735 | 515 / 1,000,696 | 380 / 503,512 |
| Night, now | 625 / 1,385,564 | 519 / 1,021,868 | 384 / 509,476 |

Day brightness on Medium: 52 / 127 / 181 (was 58 / 127 / 178, target 52 / 122 / 187). Not measured: a real graphics card.
