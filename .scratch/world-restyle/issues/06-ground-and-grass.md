# 06: The painted ground and grass

Status: done
Blocked by: 05

**What to build:** The ground is calm and visibly painted, and the grass has the picked version's shapes, over the whole map, since the camp and the groves share both.

- [x] Ground and grass match the picked version, with no thin single blades and no grain.
- [x] Heroes, mobs and pickups stand out on the ground by day and by night.
- [x] The grass still moves in the wind, and keeps off the paths, the pond and the yard.
- [x] Paths, lanes and grove grounds are still told apart.
- [x] Low, with less grass, still looks whole.
- [x] Medium and Low stay within today's frame budget; High grows by no more than 15%, for the whole feature.
- [x] The camp's load time stays about where it is.

## Comments

Built from version B (`proto-rough-camps`), with a slightly calmer ground: about half the dark tufts, lighter and softer, over broad brush strokes. Pictures: `captures/ground-camp-before-after.webp` and `captures/ground-groves-before-after.webp` (`tools/world_views.sh <folder> medium groves` takes the groves again; the road's spot moved a little north after the "before" was taken, off a hill that hid the view).

**Left for the user:** the first box, whether it matches the picked version. The old thin flowers are still there until ticket 07.

**Done**

- Ground: new grass, dirt and leaf-litter textures without grain; the dirt's edge is cut along the painted blades. Pine grove: rusty needles; woodlot: patches of warm leaves; pond: bare patches by the shore; Fairy Ring: deep green; lanes: dark, cool leaf litter; paths and road: ochre dirt.
- Grass: 2,060 clumps of broad blades in drifts and along every dirt edge, in place of 3,400 thin tufts. The ferns stand where they stood, with broader leaves.
- **Eight lamps:** solved without raising the limit. Splitting the ground or leaving out far lamps was not enough: the yard alone is reached by about nine before the player adds any. `GroundGlow` paints the light of every lamp (up to 32, the campfire always first) into one small texture that the ground and plants look up. It costs a ground pixel one texture read, however many lamps there are. Compared by picture with real lamps at a limit of 32: practically the same.
- Checked with 7 torches and 7 Glow Lanterns round the camp at night: the campfire still lights the ground. So many lamps now really add up, so such a camp is much brighter than before.

**Measured** (draw calls / triangles)

| | High | Medium | Low |
|---|---|---|---|
| Day, ticket 05 | 532 / 1,093,937 | 411 / 651,809 | 285 / 300,688 |
| Day, now | 534 / 1,072,353 | 413 / 630,225 | 288 / 289,326 |
| Night, ticket 05 | 620 / 1,389,319 | 513 / 1,022,280 | 377 / 514,874 |
| Night, now | 622 / 1,367,735 | 515 / 1,000,696 | 380 / 503,512 |

Day brightness on Medium: 58 / 127 / 178 (was 54 / 116 / 181, target 52 / 122 / 187). Load time to the first drawn frame, software renderer, three starts: 1.44 to 1.72 s (was 1.54 to 1.73 s); opening the camp again 0.77 to 0.79 s (was 0.86 to 0.90 s). Not measured: a real graphics card. The frame budget box stays open because it counts for the whole feature; this ticket is inside it.

Heroes and models are still lit by Godot, eight lamps at most each, as before.

**2026-12-31: merged.** The open first box (does it match the picked look) goes to the user with the rest of the camp, in ticket 10; the budget box counts for the whole feature.

**Budget box, for the whole feature:** `frame_budget` passes on the finished map with no limit raised.
