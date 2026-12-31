# 11: The four groves

Status: done
Blocked by: 10

**What to build:** Each grove has the new look and keeps its own character: the Pine Grove, the Stony Pond, the Woodlot and the Fairy Ring.

- [x] Each grove is recognised at a glance by its plants, ground and landmark.
- [x] No visible seam between the camp and a grove.
- [x] What each grove supplies stands out from its dressing.
- [x] The dressing rules hold, and the frame budget too, also with the camera in a grove.
- [x] Day and night pictures of each grove, before and after.

## Comments

**2026-12-31, built.** Pictures, before left and after right, day above night, on Medium: `captures/grove-pine-grove-before-after.webp`, `grove-pond-`, `grove-woodlot-`, `grove-fairy-ring-`. **Left for the user:** the first two boxes.

- **Pine Grove:** the four pines are rebuilt (`art/nature/pines.py`): tiers of broad boughs, laid like the leaves of the new trees, in place of grey ragged tips. The Resin trees stay orange, the others are a cooler green than the broadleaf trees. The forest wall uses the same models. Rounder ferns in groups, and a thicker fallen trunk with toadstools.
- **Stony Pond:** beds of broad reeds with fat cattails, pads with water lilies, a bare shore with pebbles and stepping stones, two bushes. The rocks to gather keep their colour; every stone that is only dressing, also in the forest wall and on the road's verge, is darker and cooler.
- **Woodlot:** a chopping block, split wood and boards lie round the woodpile (the yard's own models), two bushes.
- **Fairy Ring:** a full ring of toadstools round the old stump, on a band of darker grass and in a ring of daisies; three more bushes. The mushrooms there are scenery, not a resource.
- **The camp is as approved:** its day picture differs from before only at the top edge, where pines show, and in one small spot at the right edge that came with ticket 12. By night the same things stand there; fire and fireflies move.
- **Checks:** the validator holds each grove to its own plants, and every plant to the same place twice. `frame_budget` also measures the four groves, by day and night, against the camp's limits. Before, the Pine Grove and the Woodlot on High and the Fairy Ring on Low were over them.

**Measured** (draw calls / triangles in thousands, before → now)

| Day | High | Medium | Low |
|---|---|---|---|
| Camp (limit 570 / 1,150, 445 / 685, 312 / 316) | 563 / 1,074 → 528 / 887 | 435 / 642 → 422 / 614 | 305 / 297 → 304 / 298 |
| Pine Grove | 574 / 1,219 → 517 / 899 | 403 / 645 → 389 / 563 | 279 / 279 → 272 / 236 |
| Stony Pond | 492 / 880 → 467 / 732 | 367 / 470 → 358 / 431 | 291 / 254 → 289 / 243 |
| Woodlot | 591 / 1,185 → 525 / 912 | 433 / 667 → 409 / 621 | 302 / 304 → 294 / 296 |
| Fairy Ring | 549 / 1,003 → 481 / 795 | 418 / 606 → 387 / 558 | 313 / 314 → 293 / 281 |

"Now" includes ticket 12. By night every view is under its limit; the highest are 540 / 1,012 of 565 / 1,075 on Medium and 396 / 512 of 420 / 540 on Low, both in the camp.

**The forest wall with the new pines** (old left, new right: `captures/forest-wall-new-pines.webp`): one kind of leaf from the grove to the wall, by day and night. With the camera in the north-west corner (Leo at (-15, -15)), by day: Low 333k triangles → 261k (the old pines were over the limit of 316k there), Medium 648k → 548k, High 1,115k → 904k; draw calls the same (279, 368, 524). Two pines there can still hide a hero, as before.

- **Easy to thin out:** Low draws half the ferns. `FERN_GROUPS`, `BUSHES` and `beds` in `grove_plants.gd` and `GROVES` in `yard_field.gd` are the knobs.
- **Still weak:** the giant old pine stands out of view until one walks to the back of its grove, so the fallen trunk is what one sees first. The Woodlot's three big trees hide a hero behind them and shade the chopping block, as before. The meadow west of the pond is plain. By night the Resin trees are brighter than they were. The clay pits stand out by day, but little by night.
- **Not checked:** a real graphics card; the sunset in the groves.

**2026-12-31:** the user approved the final pictures, among them the four groves (`captures/final-groves.webp`).
