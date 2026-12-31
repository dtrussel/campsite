# 01: Build bar

Status: ready-for-agent
Blocked by: none

**What to build:** B opens build mode with a bar of buildings along the bottom of the screen: a picture, the cost and the number key of each. The player picks one by click or key and places it as before. The bar replaces today's build hint. All seven buildings are on offer; ticket 02 adds the padlocks.

- [ ] B opens and closes build mode and the bar with it; Esc and right-click still cancel.
- [ ] Every building shows its icon and what it costs now (Builder's Knack included), dimmed when it cannot be paid, and this follows the stash while the bar is open.
- [ ] A click on a picture chooses that building, and does not also place one behind the bar.
- [ ] Number keys follow the bar's order: 1&ndash;9, then 0. An eleventh building is by click only.
- [ ] The chosen building is marked, and its name and whether it can be placed here are readable, as in the old hint.
- [ ] The bar fits eleven buildings on the smallest supported window and covers no other HUD part (the banner, the rescue plate, the perk picker).
- [ ] A smoke scenario picks by click and by key and places a building. Existing scenarios still pass.
- [ ] `tools/check.sh` passes.

## Comments
