# 12: The lanes and the forest edge

Status: done
Blocked by: 10

**What to build:** The mob lanes, the old road and the forest wall match the finished camp.

- [x] Mobs coming in are seen as early as before, by night too; dressing in the lanes is below knee height.
- [x] The lanes are still told apart from the footpaths, and the haunted ends still read as where mobs come from.
- [x] The forest wall matches the grove before it, without a seam.
- [x] Within the frame budget.
- [x] Day and night pictures of a lane and of the forest edge, before and after.

## Comments

**2026-12-31, built.** Pictures: `captures/lanes-before-after.webp` and `captures/forest-edge-before-after.webp` (the start of the feature beside now, Medium). `tools/world_views.sh <folder> medium lanes` takes all sixteen again.

**Left for the user:** whether the lanes, their haunted ends and the forest wall look right (boxes two and three).

- **The forest wall:** the lime and orange balls at the edge were the far hills, set far too near. Trees of the grove before them stand there now, bushes grow at the wall's foot (`BushField.build_wall`, the camp's own bush), and the hills are further out and wooded in the trees' colours, without orange.
- **Nothing in the view:** wall trees that stood between the camera and a lane or the southern edge are gone; bushes make the edge there.
- **Haunted ends:** the dead trees are new models (clawed limbs of broad planes, about 430 to 690 triangles instead of 1,400). They and the jack-o'-lanterns stood in the lanes, over the knee; now they stand beside them, and the lanterns face the camera.
- **Trails:** they taper off toward the camp instead of ending in a blunt patch, and no flowers grow on them. The forest floor's edge is ragged where it ran in a straight line.
- **Checks:** `_validate_lanes` (nothing over the knee in a lane past 8 m from the fire; no dressing between the camera and a mob, by a ray to its chest, every metre from 8 to 16 m). It failed on 16 counts before. It looks at the dressing only: the Woodlot's trees one can fell are not checked.
- **Mobs seen as early:** imps held still at 11, 13.5 and 16 m in every lane, Medium, by day and night, each photographed with and without the imp, here and in the code from before the feature. Visible pixels per imp are 98% to 123% of before, their contrast 93% to 119% (the lowest: one imp in the west lane by night). In the south lane the two further ones are below the picture's edge, then as now.

**Measured on Medium** (draw calls / triangles, before this ticket and now; the night with 14 imps around the hero)

| Camera | Day | Night | Low, day |
|---|---|---|---|
| Camp | 434 / 641k, 434 / 637k | 546 / 1,033k, 547 / 1,031k | 304 / 297k, 304 / 302k |
| Lane, north | 397 / 597k, 393 / 586k | 468 / 882k, 464 / 876k | 282 / 254k, 278 / 254k |
| Lane, east | 372 / 524k, 369 / 508k | 483 / 920k, 480 / 904k | 279 / 231k, 276 / 221k |
| Lane, south | 407 / 597k, 399 / 574k | 530 / 1,024k, 520 / 1,003k | 298 / 296k, 288 / 279k |
| Lane, west | 423 / 665k, 417 / 643k | 498 / 1,008k, 492 / 991k | 287 / 275k, 281 / 268k |
| Edge, north | 373 / 573k, 370 / 568k | 434 / 861k, 432 / 862k | 274 / 263k, 272 / 271k |
| Edge, east | 332 / 428k, 329 / 412k | 450 / 843k, 447 / 827k | 273 / 241k, 270 / 232k |
| Edge, south | 402 / 592k, 391 / 560k | 533 / 1,026k, 521 / 993k | 298 / 300k, 286 / 274k |
| Edge, west | 401 / 630k, 397 / 612k | 478 / 967k, 476 / 955k | 278 / 271k, 276 / 266k |

Cheaper nearly everywhere; the two northern corners of the map gain 5k to 17k triangles.

**Still weak:** the forest floor behind the northern lane mouth is bare brown leaves for some metres. A dead tree's claws cross a hero who stands off the road in the far south. The wall's pines are the old ones here; ticket 11 rebuilds them. Not checked: a real graphics card, hero select, sunset, High.

**2026-12-31:** closed with the user's approval of the final pictures. The lanes and the forest edge were not in that last set; the user had been sent them earlier (`captures/lanes-before-after.webp`, `forest-edge-before-after.webp`) and raised nothing.
