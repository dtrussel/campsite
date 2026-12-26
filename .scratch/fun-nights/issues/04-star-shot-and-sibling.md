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
- **Companion:** uses the move on any task, idle and gathering included. Nela aims at the mob with the most others around it.
- **Looks:** a gold ring opens to the edge of the burst, and slowed mobs have a pale blue ring at their feet. The Space slot shows the stone icon, as the slingshot is already on her attack slot.

### Balance sim, Chapter 1

20 seeds each, as in ticket 01 (hero chases and does not use the move, sibling on Guard). HP is the mean at the night 3 dawn, with ticket 01's in brackets.

| Setup | Won (ticket 01) | Night 1 / 2 / 3 length | Fire | Hero | Sibling's moves over the 20 runs |
|---|---|---|---|---|---|
| Leo, unprepared | 19 of 20 (20) | 17 / 30 / 42 s | 147 (147) | 18 (14) | 20 |
| Leo, prepared | 20 of 20 (20) | 17 / 30 / 42 s | 150 (150) | 25 (26) | 8 |
| Nela, unprepared | 20 of 20 (20) | 18 / 30 / 43 s | 148 (146) | 35 (35) | 7 |
| Nela, prepared | 20 of 20 (20) | 18 / 31 / 41 s | 150 (150) | 49 (49) | 1 |

The one loss was a knock-out on night 3. The sibling uses the move once a run at most on average, because mobs still arrive one by one, so these numbers say little about its strength. Run them again once pushes (ticket 02) are in.
