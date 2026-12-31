# World restyle: a world as crisp as its heroes

Status: ready-for-agent

Agreed with the user in a grilling session on 2026-12-30. Tickets 01&ndash;13 are in `issues/`; 01 comes first. Terms (dressing, hero gear, graphics quality, announcement) are in `GLOSSARY.md`. The look is the "golden diorama" of `docs/design/art-direction.md`; this closes the gap to its style target (`13_style_target_village.webp`) and does not change the style.

## Problem Statement

The heroes are crisp and hand-painted since the hero restyle, but the world around them looks like a different game.

- **Day is hazy.** One amber wash covers everything, so grass, dirt, wood and canvas drift together.
- **Ground and plants are noisy and thin:** single grass blades over a busy texture, where the style target has chunky leaf clumps, round bushes and daisies.
- **The camp is sparse:** props stand apart on bare dirt, with little framing the edges.
- **Night fights are hard to read:** health bars, ground rings, speech bubbles, damage numbers and banners cover each other and the fighters.

Before pictures are in `baseline/`, software-rendered on Medium by `tools/world_views.sh` (ticket 01). The day view's brightness, with the HUD strips cropped off the game's:

| Brightness (0-255) | Style target | Game, Medium |
|---|---|---|
| Darkest 5% | 52 | 45 |
| Median | 122 | 118 |
| Brightest 5% | 187 | 180 |

So the haze is a matter of colour, not of brightness: the hues sit too close together. (The first version of this table said 72 / 119 / 173 and blamed pale shadows. That frame had blur on Soft and a banner in it.)

## Solution

1. Clear up what floats over a night fight.
2. Build three rough versions of the same camp; the user picks one.
3. Finish the camp in the picked look: colours, ground and plants, then dressing.
4. Carry it to the groves, the lanes and the forest edge.
5. Update the art direction to match.

## User Stories

1. As a player, I want the world to look as hand-painted as the heroes, so that it feels like one game.
2. As a player, I want grass, dirt, wood and canvas to have their own colours by day, so that I can tell things apart at a glance.
3. As a player, I want lit tops golden and shadows deep and warm, so that the day feels like golden hour without looking hazy.
4. As a player, I want sunset to be clearly more amber than the day, so that I notice night is coming.
5. As a player, I want the night to stay a deep blue world with warm pools of light, so that it stays cozy and tense.
6. As a player, I want calm ground with visible brush strokes, so that heroes, mobs and pickups stand out on it.
7. As a player, I want broad grass clumps, round bushes and daisy clusters, so that nature looks lush.
8. As a player, I want the plants to keep moving in the wind, so that the world stays alive.
9. As a player, I want a camp full of small, lived-in things, so that it feels like a home worth defending.
10. As a player, I want new dressing never to block walking, so that moving and fighting feel as they do now.
11. As a player, I want to build wherever I can build today, so that the new look costs me no space.
12. As a player, I want plants to disappear under what I build, so that nothing pokes through a wall.
13. As a player, I want red berries only on bushes I can gather, so that I never walk to one for nothing.
14. As a player, I want every resource to stand out from the dressing, so that gathering stays quick.
15. As a player, I want mobs never hidden by plants in the yard and the lanes, so that a night is never lost to something I could not see.
16. As a player, I want health bars only on the hurt, so that I see who needs help.
17. As a player, I want the campfire's health in one place, so that its bar no longer covers a fight beside the fire.
18. As a player, I want ground rings thin and faint, so that they inform without covering the fighters.
19. As a player, I want banners and speech bubbles never to cover each other, so that I can read both.
20. As a player, I want ordinary damage numbers small and big hits big, so that a strong hit feels strong.
21. As a player, I want each grove to keep its own character, so that I know where I am.
22. As a player, I want no visible seam between the camp and the forest, so that the world is one place.
23. As a player, I want the title and hero select screens to look right in the new world, so that the first impression fits.
24. As a laptop player, I want the new look on Medium at the same speed, so that I don't have to choose.
25. As a player on a slow machine, I want Low to keep its speed and still look good.
26. As a player with a strong machine, I want High to be richer still.
27. As the user, I want to compare rough versions in the real game, so that I choose from what will be built.
28. As the user, I want to approve the camp before the rest is built, so that no work is wasted on a look I don't like.
29. As a later modeller, I want the art direction to describe the new look, so that new props fit it.

## Implementation Decisions

**The look**

- **The heroes are finished** and are the yardstick. The world moves towards them; their models, paint and own light do not change.
- **Shapes:** fewer, bigger and clearer ones, in the heroes' broad flat planes with rounded edges. No single thin blades, no noise that reads as grain.
- **Day colour:** the gold comes from the sunlight, not from a wash over the picture. Lit tops are gold, grass is clearly a fresher green, shadows are a warm plum-brown, no darker than now. The day frame stays near the style target's numbers above. Sunset keeps the heavy amber.
- **Night** keeps its blue world and warm pools, checked with the new ground and plants.
- Trees, pines and rocks are changed only where they look out of place beside the new plants.

**Rough versions**

**Picked: B, with a slightly calmer ground** (ticket 04, 2026-12-31).

Three, in the real game, with the same camp layout and the new day colours, differing in how far they push the painted look:

- **A, Close to today:** the current grass, broader and calmer.
- **B, Chunky storybook:** big grass clumps, round bushes, daisy clusters, visible brush strokes. Nearest to the style target.
- **C, Bold and clean:** mostly smooth painted ground with a few large, crisp plants. Nearest to the heroes' finish.

Each is shown on Medium by day, at sunset, at night and in a night fight, from the same spots. They are throwaway: only the picked one is finished. No concept image is planned; if none convinces, one is made then.

**Dressing**

- New dressing is purely visual: it has no collider, does not enter the nav mesh and does not make a building spot invalid. The tent, woodpile, stall and well keep the colliders they have.
- Dressing under a building or a blueprint is hidden while that stands, and comes back when it is gone. The same holds after Continue.
- Small things go in the yard (pebbles, tufts, planks, rope, flagstones round the well); bigger bushes and flowers frame its edge.
- In the yard and the mob lanes, dressing stays below a hero's knee.
- Red berries appear only on bushes that can be gathered. Dressing bushes are lower and plainer, with white or yellow flowers at most, and keep a little distance from every resource.
- Dressing stays deterministic: the same map on every start.

**Night fights** (no rules change)

- Health bars of heroes, mobs and buildings show only below full health. Progress bars for building and gathering stay.
- A hero's level no longer floats over an unhurt hero; the HUD portraits show it.
- The campfire has no floating bar; the top strip shows its health.
- Ground rings are thinner and fainter. Those that warn of a coming hit, such as the Moon-Eater's stomp, stay as clear as now.
- Banners and speech bubbles never overlap, and both keep off the fighters where there is room. The Announcements module still decides when a message shows; only its placement on the display changes.
- Ordinary damage numbers shrink; signature moves and finishing hits keep big ones.

**Speed**

- The targets of `.scratch/smooth-on-laptops/spec.md` still bind: on the user's laptop 60 fps on Medium, at least 30 on Low.
- **Medium and Low stay within today's draw budget.** New plants pay for themselves by replacing old ones. **High may grow by up to 15%.**
- The improvement must be visible on Medium, so it comes from shapes, textures and colour, not from High-only effects. Anything new that costs drawing is switched by the graphics quality module.
- The loading screen's limit (at most 3 s longer, from the same spec) is not spent again: load time stays about where it is.

## Order and gates

1. Night-fight clean-up. It does not depend on the look.
2. Three rough versions. **The user picks.**
3. The finished camp: colours, ground and plants, dressing. **The user approves the pictures and tries it on their laptop** before it goes further. Until step 4 the map outside the camp may show the change.
4. Groves, lanes and forest edge; then a check of the title, hero select and loading screens. **The user approves the final pictures.**
5. `docs/design/art-direction.md` and `art/README.md` updated.

The hero-animation sign-off stays separate and holds nothing up.

## Testing Decisions

A good test checks what the player gets, not how it is built. Looks are judged by the user from pictures, never by a test. All seams exist already:

- **Smoke scenarios:** one new script for the fight overlays (a bar appears on the first hit and hides again when healed; the campfire has none; a banner and a bubble raised together do not overlap) and one for dressing (hidden under a building, back after it is gone, the same after Continue; the spots that could be built on before still can). Prior art: the scenarios for announcements, barks, hero work sites and blueprint saves.
- **Project validator:** dressing has no colliders, and what stands in the yard and lanes is below knee height.
- **Frame budget:** the existing day and night views on all three levels, with Medium and Low limits unchanged.
- **Screenshot tour:** the same day, sunset, night and night-fight views before and after, for the user's approval. The day view's brightness is reported beside the style target's; it is a guide, not a pass or fail.

## Out of Scope

- The mobs' designs. If they look out of place in the finished camp, they get their own feature.
- The look of the menus and the HUD, the title screen's design, and the story paintings.
- New places (river, ruins, village) and the map's layout.
- Rules, balance and the save format.

## Further Notes

- Frame rates can't be measured in the cloud container (no graphics card), only draw calls and triangles, so the laptop check in step 3 is the real one.
- Two details were filled in while writing, not discussed: which hits keep big numbers (signature moves and finishing hits), and that warning rings stay clear.
