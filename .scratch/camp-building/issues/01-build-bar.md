# 01: Build bar

Status: done
Blocked by: none

**What to build:** B opens build mode with a bar of buildings along the bottom of the screen: a picture, the cost and the number key of each. The player picks one by click or key and places it as before. The bar replaces today's build hint. All seven buildings are on offer; ticket 02 adds the padlocks.

- [x] B opens and closes build mode and the bar with it; Esc and right-click still cancel.
- [x] Every building shows its icon and what it costs now (Builder's Knack included), dimmed when it cannot be paid, and this follows the stash while the bar is open.
- [x] A click on a picture chooses that building, and does not also place one behind the bar.
- [x] Number keys follow the bar's order: 1&ndash;9, then 0. An eleventh building is by click only.
- [x] The chosen building is marked, and its name and whether it can be placed here are readable, as in the old hint.
- [x] The bar fits eleven buildings on the smallest supported window and covers no other HUD part (the banner, the rescue plate, the perk picker).
- [x] A smoke scenario picks by click and by key and places a building. Existing scenarios still pass.
- [x] `tools/check.sh` passes.

## Comments

Built as `BuildBar` and `BuildSlot` (`game/scripts/ui/`), drawn above the hero bar. Clicks and number keys both go through `BuildManager.choose()`, and `BuildManager.number_key()` names the keys. Smoke scenario `build_bar.gd`, unit test `test_build_slot.gd`.

- *Start* values: slots 68 px wide with 56 px pictures, 4 px apart; the bar's bottom edge 140 px above the screen's. Eleven take 808 of the 1280 px the screen always has (the window scales it).
- For tickets 02 and 11: `BuildSlot.refresh(chosen, lock_reason)` shows a padlock and puts the reason in the tooltip. `BuildBar._refresh()` passes no reason yet, and `BuildManager.choose()` is the place to refuse a locked building.
- The bar moves right for a story card that reaches down to it, the rescue plate goes above it, and it is away during a perk pick, which needs the mouse and keys 1&ndash;3.
- Fixed on the way: the ghost never noticed anything that stands still. Its footprint was set not monitorable, which Godot treats as static, so buildings could be placed on the fire, on bushes and on each other, and a click on a fresh blueprint did not take it back. Now both work as the design says, except for a Snap Trap: it has no collider, so the ghost still does not see one.
