# 13: Camp Bell

Status: ready-for-agent
Blocked by: 11

**What to build:** Winning Chapter 2 opens the Camp Bell. Once a night a hero rings it and the mobs around it are stunned for a moment.

- [ ] A profile that has won Chapter 2 has it.
- [ ] A hero rings it by hand: right-click sends the player's hero over, and E rings it when beside it. The companion does not ring it.
- [ ] Mobs within 8 m are stunned for 3 s. The Moon-Eater is not.
- [ ] It rings once a night, by night only, and is ready again at dawn. The bell shows whether it is ready, and ringing it when it is not says why.
- [ ] A damaged bell can still be rung (E) and repaired (right-click).
- [ ] Whether it was rung is run state. Since the game saves at dawn, a continued run has it ready.
- [ ] Only one can stand or be under construction at a time. Dismantling and rebuilding, or moving, does not make it ready again in the same night.
- [ ] It has a model, an icon, a sound and a place in the warm-up. Its *start* cost and HP are noted under Comments.
- [ ] Smoke checks cover the stun, its reach, the second ring refused, the boss unmoved, and dawn.
- [ ] `tools/check.sh` passes.

## Comments
