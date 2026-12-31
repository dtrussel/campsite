# 13: Camp Bell

Status: claimed
Blocked by: 11

**What to build:** Winning Chapter 2 opens the Camp Bell. Once a night a hero rings it and the mobs around it are stunned for a moment.

- [x] A profile that has won Chapter 2 has it.
- [x] A hero rings it by hand: right-click sends the player's hero over, and E rings it when beside it. The companion does not ring it.
- [x] Mobs within 8 m are stunned for 3 s. The Moon-Eater is not.
- [x] It rings once a night, by night only, and is ready again at dawn. The bell shows whether it is ready, and ringing it when it is not says why.
- [x] A damaged bell can still be rung (E) and repaired (right-click).
- [x] Whether it was rung is run state. Since the game saves at dawn, a continued run has it ready.
- [x] Only one can stand or be under construction at a time. Dismantling and rebuilding, or moving, does not make it ready again in the same night.
- [x] It has a model, an icon, a sound and a place in the warm-up. Its *start* cost and HP are noted under Comments.
- [x] Smoke checks cover the stun, its reach, the second ring refused, the boss unmoved, and dawn.
- [ ] `tools/check.sh` passes.

## Comments

Done. The bell is `CampBell` (`game/scripts/buildings/camp_bell.gd`); its rules are there, and `PlayerController.command_ring` / `try_ring_bell` walk over and ring it.

*Start* values: 5 Wood and 2 Scrap, 80 HP (a Watch Post's), 4 s to build, camp rank 2. Reach 8 m, stun 3 s, rung from within 1.3 m of its footprint (all exported on the scene).

Choices:
- Which night it was last rung on is a run stat (`bell_rung_night`), so it is saved and reset with the run and does not hang on the one bell: a bell lost at night and built again is no readier. Move and Dismantle are off at night anyway.
- When it cannot be rung ("By night only", "Already rung tonight") a right-click says so at once and the hero stays where they are.
- E beside it rings it before it gathers. When it cannot be rung and a resource is in reach, E gathers as usual.
- It shines and glints while it can still be rung this night (by day too), and is dull from the ring until dawn. The card says it in words; on a damaged bell that can be rung it names both, right-click to repair and E to ring.
- A blow already on its way does not land from a stunned mob. This is in `Mob`, so it also holds for a Bramble Beast in a Snap Trap; other mobs strike at once.
- Stunned mobs have stars over their heads (`Dazed`), only for looks.
- The balance sim does not ring one.
