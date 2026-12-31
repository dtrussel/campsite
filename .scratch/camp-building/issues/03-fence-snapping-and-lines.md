# 03: Fence snapping and lines

Status: ready-for-agent
Blocked by: none

**What to build:** Fences and walls line up by themselves, and a whole row is laid with one drag.

- [ ] Near the end of a standing fence or wall, or a blueprint of one, the ghost snaps end to end with it, in the same direction or at a right angle. R still turns it. Away from any, it follows the mouse as before.
- [ ] Snapped pieces leave no gap a mob gets through, and are valid placements (touching is not overlapping).
- [ ] Dragging with the left button shows a straight line of pieces from where the drag began; letting go places them. A plain click still places one.
- [ ] Pieces that do not fit or cannot be paid for are red and skipped. What can be paid is counted from where the drag began.
- [ ] Each piece is its own blueprint, paid for and refunded by itself.
- [ ] Esc or right-click during a drag places nothing.
- [ ] Buildings outside the family (crate, post, trap) neither snap nor drag.
- [ ] Which buildings snap together is data, so the Gate (06) can join.
- [ ] Unit tests cover where a piece snaps and how a line is split and paid for. A smoke scenario drags a line it can only partly pay for.
- [ ] `tools/check.sh` passes.

## Comments
