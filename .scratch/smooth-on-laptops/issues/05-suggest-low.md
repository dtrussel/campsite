# 05: Suggest Low once

Status: done
Blocked by: 04

**What to build:** a player on Medium or High whose game stays under 30 fps for 20 s is told once that Low exists. Nothing changes by itself.

- [x] Shown as an announcement, once per device. Not while paused, unfocused or loading.
- [x] Unit: 20 s in a row, a fast stretch starts the count again, only once.

## Comments

- **2026-12-27, done.** A toast, "Running slowly? Pause and set Quality to Low", for 10 s (others stay 3.5 s). `SlowSpell` counts whole seconds under 30 fps, so one quick frame does not hide a slow stretch and one long freeze (a laptop waking up) does not make one. `FrameWatch` feeds it play time only. Seen in a rendered camp at about 1 fps: it came after 27 s, because each counted second there lasts more than one; the level stayed on Medium. Headless runs never trigger it.
