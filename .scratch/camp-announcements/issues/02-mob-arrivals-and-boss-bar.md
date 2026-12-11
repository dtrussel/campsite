# 02: Mob arrivals and the boss bar

Status: ready-for-agent
Blocked by: 01

**What to build:** Announcements owns everything about mobs arriving. The first of each mob kind in a run is introduced with its description as the banner subtitle; the mob kinds met are **Run state**, so Announcements becomes a **Saving system** that saves, loads and resets them in the Run session's order (an old save without them loads as none met). It raises the banners for a boss rising, a building-breaker, a thief and the thief's theft and escape, holds a plain first sighting (the imp) about 2.5 s so the "Night" banner reads first (dropped if the run has ended by then), shows the boss bar when the boss rises, announces its phase changes and hides the bar when it is calmed. The HUD stops listening to mob spawns and forgets its first-sighting memory.

- [ ] First sightings: introduced once in a run, again in a new run, not again after a Continue.
- [ ] Met mob kinds saved and restored with the run; an old save loads as none met.
- [ ] Banners for boss, building-breaker, thief, theft and escape as today; the imp's introduction comes after the "Night" banner.
- [ ] The boss bar shown when the boss rises, phase banners, hidden when it is calmed.
- [ ] Smoke (recorder): each of the above, including the save and Continue case.
- [ ] Existing boss and chapter smoke checks pass, moved off HUD private fields where they touch these banners or the boss bar.
- [ ] The architecture doc and the Run session's list of saving systems include Announcements.
- [ ] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments
