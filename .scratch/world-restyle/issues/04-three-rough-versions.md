# 04: Three rough camps, and the user picks

Status: done
Blocked by: 01

**What to build:** The user compares three rough versions of the camp in the real game and picks one. All have the same layout, a fuller yard and the new day colours; they differ only in how far they push the painted look.

- **A, Close to today:** the current grass, broader and calmer.
- **B, Chunky storybook:** big grass clumps, round bushes, daisy clusters, visible brush strokes. Nearest to the style target.
- **C, Bold and clean:** mostly smooth painted ground with a few large, crisp plants. Nearest to the heroes' finish.

- [x] Each version is shown on Medium in all four views of ticket 01, side by side with today's game and the style target.
- [x] Each one's draw calls and triangles are noted against the Medium budget; one that could not be finished within it is not offered.
- [x] The rough versions are throwaway: they are not left switched on or reachable in the game.
- [x] The user has picked one, and the pick and their remarks are noted below. If none convinces, a concept image is made next.

## Comments

**2026-12-30: three rough versions are ready; the pick is open.**

Pictures, all on Medium, in `captures/`:

- `rough-compare-day.webp`: style target, today, A, B and C by day, with close-ups. Start here.
- `rough-compare-night.webp`: today, A, B and C at sunset, at night and in a night fight.
- `rough-a.webp`, `rough-b.webp`, `rough-c.webp`: one sheet per version, its four views larger.

The same in all three: the new day light (a nearly white sun, plum-brown shadows instead of black ones), browner wood, paler canvas, a crisp painted edge between grass and dirt, and the fuller yard (flagstones round the well, a striped blanket, boards, rope, kindling, mugs, baskets, two flower boxes). The dressing has no colliders. The heroes' colours stay within a few steps of 255 of today's, 11 at most (red in Leo's cap by day).

**A, Close to today.** Today's meadow in broader, softer strokes, with wider blades, small flowers in drifts and purple lupines; the dirt is calmer. It is the safest and the softest of the three. Weak points: the grass is still fine-grained beside the heroes, little frames the yard, and it is the furthest from the style target.

**B, Chunky storybook.** Painted grass dabs with dark tufts, round leafy bushes with lit crowns, thick clusters of daisies, and dirt with visible brush strokes. It is the closest to the style target and the lushest. Weak points: the ground is the busiest of the three, so its dark tufts need thinning where fights happen, and by day it is a little brighter than the target.

**C, Bold and clean.** Ground in large flat planes with clean edges, faceted bushes, broad-leaved rosettes and big single daisies. Heroes and mobs stand out best on it, and it is the cheapest. Weak points: the planes can look like camouflage or a map, the bushes a little like cut gems, and today's leafy trees and berry bushes fit it least, so more old models would need changing.

| Medium | Day: draw calls | Day: triangles | Night: draw calls | Night: triangles | Day brightness (dark / median / bright) |
|---|---|---|---|---|---|
| Budget | 445 | 685,000 | 565 | 1,075,000 | target 52 / 122 / 187 |
| Today | 418 | 651,823 | 534 | 1,022,322 | 45 / 118 / 180 |
| A | 421 | 629,959 | 537 | 1,000,458 | 58 / 130 / 190 |
| B | 419 | 629,326 | 538 | 1,009,854 | 50 / 142 / 194 |
| C | 419 | 568,995 | 538 | 949,523 | 59 / 136 / 192 |

All three also fit the Low and High budgets, so each could be finished.

One cost these counts do not show: the rough versions let up to 16 lamps light one object, where the game allows 8. At 8 the ground lost the campfire's light at night. Today's pictures were taken at 8; with 16, today's own yard would also be a little brighter by day (median 122, not 118), so a small part of the difference comes from this. That may cost some speed on a weak graphics card, and ticket 06 has to settle it (fewer lamps reaching the ground, or the higher limit).

Still rough in all three: only the camp was looked at closely, not the groves and lanes; plants do not yet make way for buildings (ticket 08); trees, berry bushes and boulders are today's.

The code is kept as `prototype/rough-versions.patch`, with notes in `prototype/notes.md`, and is not to be merged. With it applied, `CAMP_LOOK=b tools/world_views.sh <folder>` takes the pictures and `CAMP_LOOK=b godot --path game` plays it.

**The user's pick and remarks (2026-12-31):** B, "with a slightly calmer ground". So B's plants and brush strokes, with somewhat fewer and softer dark tufts, and a day no brighter than the style target. Only slightly calmer: the ground stays visibly painted, not flat like C's.
