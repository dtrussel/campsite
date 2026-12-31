# 09: A lived-in yard

Status: done
Blocked by: 07, 08

**What to build:** The camp feels like a home worth defending: small things fill the bare dirt between the props.

- [x] Pebbles, tufts, planks, rope and the like in the yard, and flagstones round the well, in the heroes' broad planes.
- [x] Clutter gathers around the props it belongs to, and the middle of the yard stays open to fight in.
- [x] The rules of dressing from tickets 07 and 08 hold for it, and it looks the same on every start.
- [x] Camp props, trees or rocks that look out of place beside the new camp are touched up; the list is noted below.
- [x] Within the frame budget of ticket 06.
- [x] All four views, on all three quality levels, ready for ticket 10.

## Comments

**2026-12-31, built.** Fourteen kinds of small things in one model file with one texture (`art/props/yard.py`), placed by hand in `YardField`. By the tent: a blanket with a picture book, an apple and pebbles, the boots outside. By the crates: a soapbox cart with a wheel off, mallet, boards and rope. By the woodpile: a chopping block, split wood and chips. Round the fire: two bowls of stew with mugs, carrots half cut, a basket of apples. At the well: flagstones and washing day. Baskets and a stone threshold at the stall.

- **Touched up:** the three broadleaf trees (round lobes with leaves laid like the bushes', same triangle limit; the stump is as it was); the camp lantern's cap (iron; the bright brass looked like a block of cheese); the water bucket moved from the cook tripod, where it looked like a hat on it, to the well.
- **The campfire at night:** its stones turned blue-grey in one round of pictures. Nine lamps reach it, Godot lit an object with eight, and which one it dropped was chance; the new models only changed the draw. The limit is now 16. With it only the campfire changed in the four views, not the heroes.
- **Deliberately left:** tent, well, stall, woodpile, crates, barrel, seats, tripod, signpost, lantern posts, shrine, rocks and berry bushes (they sit well beside the new things); the autumn and border pines and the dead trees (outside the four views, not judged).
- **Budget** (`frame_budget`, used of limit): Medium day 435 of 445 draw calls, 642k of 685k triangles; Medium night 542 of 565, 1,031k of 1,075k; Low day 305 of 312, 297k of 316k; Low night 397 of 420, 512k of 540k. Left for 11 and 12: 10 calls on Medium and 7 on Low by day. No limit was raised.
- **Checks:** `_validate_yard` (below the knee, off the open floor and off what can be gathered, beside a prop, the same twice); the smoke scenario `dressing_makes_way` hides the cart under a crate, also after Continue. The `grass` scenario said no grass at all on the dirt; the ticket asks for tufts there, so it now allows at most twelve, at a prop's feet and off the open floor and the paths.
- **Still weak:** from the normal camera the smallest things (boots, mugs, cutting board) read as spots of colour rather than as what they are. The paving is looser than in the style target. The boards are dull beside the rest. On Low, without sun shadows, things sit more lightly on the ground, and the picture is paler in the darks (66 against the target's 52).
- **Pictures:** `captures/camp-final-day.webp`, `-sunset`, `-night`, `-night-fight` (the start of the feature beside the finished camp, Medium) and `camp-final-levels.webp` (the day on Low, Medium and High); `camp-final-levels-dusk-night.webp` has sunset, night and night fight on Low and High.
