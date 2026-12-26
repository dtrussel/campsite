# 04: Nela's Star Shot, and the sibling's own move

Status: done
Blocked by: 03

**What to build:** playing Nela, Space sends a big pebble to where the mouse points; it bursts, hurting and slowing the group. Whoever is the companion uses their own move when mobs bunch up.

- [x] Smoke: the burst hurts and slows the mobs in its area and no others, and the slow wears off.
- [x] Smoke: aimed past her reach, it lands at her reach in that direction.
- [x] Smoke: Ricochet, Double Sling and Glow Sling do not multiply it.
- [x] Smoke: the Moon-Eater is hurt but not slowed.
- [x] Smoke: as the companion, Leo and Nela each use their move with two mobs in its area, not with one, and not while on cooldown or down.
- [x] Validate: every hero has a signature move.
- [x] `tools/check.sh` passes.

## Comments

**2026-12-26, done.** Star Shot is `SignatureMove` data on Nela with `thrown`, `slow_factor` and `slow_seconds`. The checks are in `signature_moves.gd`.

Choices the spec left open:

- **Reach:** Nela's attack reach at that moment, so the Slingshot and Eagle Eye extend it. A companion Nela has her companion reach (2 m, 4 m with the Slingshot).
- **Timing:** the pebble leaves her hand on the attack clip's contact frame and flies 0.35 s to a fixed spot; it follows no mob. If she goes down meanwhile it still lands.
- **Knockback:** a normal hit's, away from the burst.
- **Slow:** the strongest slow counts, as torches and the Moon Lantern already worked. A torch slows to 45%, so inside torchlight the Star Shot's 50% adds nothing.
- **Companion:** uses the move on any task, idle and gathering included, and during a rescue, which it does not stop. Nela aims at the mob with the most others around it.
- **Looks:** a gold ring opens to the edge of the burst, and slowed mobs have a pale blue ring at their feet. The Space slot shows the stone icon, as the slingshot is already on her attack slot.

### Balance sim, Chapter 1

20 seeds each, as in ticket 01 (hero chases and does not use the move, sibling on Guard). HP is the hero's mean at the night 3 dawn. "Moves" is how often the sibling used theirs in all 20 runs.

| Setup | Ticket 01: won, HP | This ticket on the old waves: won, HP, moves | Ticket 02's pushes alone: won, HP | Pushes and this ticket: won, HP, moves |
|---|---|---|---|---|
| Leo, unprepared | 20, 14 | 19, 18, 20 | 14, 13 | 13, 13, 12 |
| Leo, prepared | 20, 26 | 20, 25, 8 | 20, 21 | 20, 22, 9 |
| Nela, unprepared | 20, 35 | 20, 35, 7 | 15, 23 | 15, 22, 7 |
| Nela, prepared | 20, 49 | 20, 49, 1 | 19, 35 | 19, 35, 1 |

Nights last as long as without the move, and the fire was at 147 or more at every mean dawn. All of this was measured before the rescue (ticket 05) was merged in.

**For ticket 08: the sibling hardly ever uses their move,** less than once a run, even with pushes. On Guard they stay by the fire while the hero meets the mobs, so two are seldom in their area, and a companion Nela reaches only 2 m. So the win rates say nothing yet about how strong the moves are; the sim's hero would have to use Space for that.
