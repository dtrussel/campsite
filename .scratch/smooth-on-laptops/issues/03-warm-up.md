# 03: Warm-up

Status: ready-for-human
Blocked by: 02

**What to build:** everything a run can show is loaded, and drawn once, before the loading screen lifts. Continue too.

- [x] Every mob kind of the run's chapter, every building, the torch and each effect.
- [x] After the loading screen, a first spawn of each mob kind costs about as much as a second one.
- [ ] At most 3 s longer on the user's laptop; else the Moon-Eater loads during the day before its night.
- [x] Smoke: no mob or building scene is left to load once the camp is shown.

## Comments

- **2026-12-27, built; the time on the user's laptop is still to be read from their playtest log** (`loaded seconds=... warm_up=...`).
  - `LoadingScreen` loads the camp and the run's mobs in the background, then `WarmUp` shows each mob, building, torch and effect for one frame under the painting. The run is paused under the controls overlay meanwhile, and keys no longer reach it.
  - Each thing is shown by a lamp and out of any light, because Godot prepares the two separately.
  - Godot throws a prepared material away when its last user goes, so every push mark, stomp ring and hover glow cost a freeze again each time, not only the first. One of each is now kept.
  - Freeze on top of a normal frame, software rendering, 640x360, first time shown. Such a driver is slower at this than a graphics card, so compare the columns, not the size:

  | | Before | After |
  |---|---|---|
  | Shadow Imp | 190 ms, and 41 ms to load | 20 ms, 2 ms |
  | Moon-Eater | 612 ms | 16 ms |
  | Blueprint | 1194 ms | 143 ms |
  | Glow Lantern | 193 ms | none |
  | Push mark | 176 ms, every time | none |

  - The warm-up itself took 2.4 s of a 12 s load there. Buildings were already loaded with the game.
  - Smoke: `scenarios/warm_up.gd` opens the camp through the real loading screen, for a new run, Continue and Chapter 2.
