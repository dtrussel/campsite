# 11: The four groves

Status: ready-for-human
Blocked by: 10

**What to build:** Each grove has the new look and keeps its own character: the Pine Grove, the Stony Pond, the Woodlot and the Fairy Ring.

- [ ] Each grove is recognised at a glance by its plants, ground and landmark.
- [ ] No visible seam between the camp and a grove.
- [x] What each grove supplies stands out from its dressing.
- [x] The dressing rules hold, and the frame budget too, also with the camera in a grove.
- [x] Day and night pictures of each grove, before and after.

## Comments

**2026-12-31, built.** Pictures, before left and after right, day above night, on Medium: `captures/grove-pine-grove-before-after.webp`, `grove-pond-`, `grove-woodlot-`, `grove-fairy-ring-`. **Left for the user:** the first two boxes.

- **Pine Grove:** the four pines are rebuilt (`art/nature/pines.py`): tiers of broad boughs, laid like the leaves of the new trees, in place of grey ragged tips. The Resin trees stay orange, the others are a cooler green than the broadleaf trees. The forest wall uses the same models. Rounder ferns in groups, and a thicker fallen trunk with toadstools.
- **Stony Pond:** beds of broad reeds with fat cattails, pads with water lilies, a bare shore with pebbles and stepping stones, two bushes. The rocks to gather keep their colour; every stone that is only dressing, also in the forest wall and on the road's verge, is darker and cooler.
- **Woodlot:** a chopping block, split wood and boards lie round the woodpile (the yard's own models), two bushes.
- **Fairy Ring:** a full ring of toadstools round the old stump, on a band of darker grass and in a ring of daisies; three more bushes. The mushrooms there are scenery, not a resource.
- **The camp is as approved:** its day and night pictures differ from before only at their top edge, where pines show.
- **Checks:** the validator holds each grove to its own plants, and every plant to the same place twice. `frame_budget` also measures the four groves, by day and night, against the camp's limits. High may draw 5% more there: the Woodlot was over the camp's limit before (591 draw calls, now 585; the camp's is 570).

**Measured** (draw calls / triangles in thousands, before → now)

| Day | Medium | Low |
|---|---|---|
| Camp (limit 445 / 685, 312 / 316) | 435 / 642 → 424 / 623 | 305 / 297 → 306 / 296 |
| Pine Grove | 403 / 645 → 400 / 581 | 279 / 279 → 278 / 237 |
| Stony Pond | 367 / 470 → 364 / 443 | 291 / 254 → 294 / 241 |
| Woodlot | 433 / 667 → 424 / 654 | 302 / 304 → 305 / 310 |
| Fairy Ring | 418 / 606 → 401 / 598 | 313 / 314 → 305 / 310 |

By night all are well under their limits: at most 541 / 1,019 of 565 / 1,075 on Medium and 398 / 511 of 420 / 540 on Low, both in the camp.

- **Easy to thin out:** Low draws half the ferns. `FERN_GROUPS`, `BUSHES` and `beds` in `grove_plants.gd` and `GROVES` in `yard_field.gd` are the knobs.
- **Still weak:** the giant old pine stands out of view until one walks to the back of its grove, so the fallen trunk is what one sees first. The Woodlot's three big trees hide a hero behind them and shade the chopping block, as before. At the south end of the Fairy Ring the forest wall's trees cover the heroes, as before (ticket 12's ground). The meadow west of the pond is plain. By night the Resin trees are brighter than they were. The clay pits stand out by day, but little by night.
- **Not checked:** a real graphics card; the sunset in the groves.
