# 02: Waves arrive as pushes

Status: ready-for-agent
Blocked by: 01

**What to build:** at night, mobs come in two or three groups. About 5 s before each one, a mark in the world and at the screen edge, with a sound, shows the one or two sides it comes from. A breather follows each push.

- [ ] Unit: a night's plan has the same mobs in total as before; two pushes on night 1 and three later; one or two sides each; thieves early and Bramble Beasts late.
- [ ] Unit: every push starts by 85 s, for nights 1&ndash;7 and endless night 12.
- [ ] Smoke: the warning shows before the push and names the sides its mobs then come from.
- [ ] Smoke: a beaten push is followed by a breather, a push that drags on does not hold up the next, and beating the last one brings dawn early.
- [ ] Smoke: mobs on the field never pass the cap, and the waiting ones come when there is room.
- [ ] The world scene no longer overrides the spawner's timing (it sets a 2.5 s interval over the script's 5.5 s; see ticket 01's comments).
- [ ] The Moon-Eater's night plays as before (its scenario passes unchanged).
- [ ] The warning goes through Announcements; the HUD only draws it.
- [ ] `tools/check.sh` passes.

## Comments
