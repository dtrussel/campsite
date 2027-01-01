# 03: Fence snapping and lines

Status: done
Blocked by: none

**What to build:** Fences and walls line up by themselves, and a whole row is laid with one drag.

- [x] Near the end of a standing fence or wall, or a blueprint of one, the ghost snaps end to end with it, in the same direction or at a right angle. R still turns it. Away from any, it follows the mouse as before.
- [x] Snapped pieces leave no gap a mob gets through, and are valid placements (touching is not overlapping).
- [x] Dragging with the left button shows a straight line of pieces from where the drag began; letting go places them. A plain click still places one.
- [x] Pieces that do not fit or cannot be paid for are red and skipped. What can be paid is counted from where the drag began.
- [x] Each piece is its own blueprint, paid for and refunded by itself.
- [x] Esc or right-click during a drag places nothing.
- [x] Buildings outside the family (crate, post, trap) neither snap nor drag.
- [x] Which buildings snap together is data, so the Gate (06) can join.
- [x] Unit tests cover where a piece snaps and how a line is split and paid for. A smoke scenario drags a line it can only partly pay for.
- [x] `tools/check.sh` passes.

## Comments

Built as three modules in `game/scripts/buildings/`: `FenceSnap` (where a piece lines up; `standing()` takes the building being moved as `except`), `FenceLine` (a dragged row and what is paid) and `BuildGhost` (the see-through building, and `blockers()`, which asks the physics space at once instead of an overlap area a tick late).

- The family is data: `snap_family` (`&"fence"` for the Wooden Fence and Reinforced Wall) and `draws_lines`. The Gate sets the first and leaves the second off. The validator checks both.
- *Start* values: a piece snaps when the cursor is within 0.9 m of where its middle would go (`FenceSnap.REACH`); a row has at most 16 pieces (`FenceLine.MAX_PIECES`); a drag under half a piece (0.8 m) is a click.
- A corner covers the end of the piece it joins, flush on the outside. An end that is joined already is not on offer. The middle of a piece does not draw, so a click there still takes an unstarted blueprint back.
- A row runs along its first piece or at a right angle to it; pieces turn to lie along it. A row begun at a snapped piece stays joined to that end when it turns.
- A drag begun on an unstarted blueprint leaves it alone; only a click takes it back.
- Fences and walls are now placed when the button is let go, not when it is pressed; other buildings as before.
- Esc or right-click during a drag drops the row but stays in build mode; a second press leaves it.
