# 01: Measure frames

Status: done
Blocked by: none

**What to build:** three ways to see what a frame costs.

- [x] A frame budget scene draws a set day view and a set night view (14 mobs) and fails when draw calls or triangles pass their budget. `tools/check.sh` runs it, and CI cannot skip it.
- [x] F3 shows and hides the frame rate in a corner; off by default.
- [x] The playtest log gets one line per day, sunset, night and dawn with the average frame rate, the worst frames and the window size. Paused and unfocused time is left out. The session line names the graphics card.
- [x] Unit: the tally's average, worst frames and empty case. Smoke: a phase writes its line; F3 toggles.
- [x] `PLAYTEST-README.txt` and the test strategy tell of it.

## Comments

- **2026-12-27, implemented.** `FrameWatch` (autoload) and `FrameTally`; `tests/sim/frame_budget.tscn` in `tools/check.sh`.
  - Baseline: day 963 draw calls and 1,748,217 triangles; night 990 and 2,022,018. Identical on repeat runs, so the budgets sit 5% above.
  - The stalled smoke pass failed once in `signature_moves.gd` ("but does not slow it", the Moon-Eater read as 0 m/s) and then passed 3 of 3 with and without this change. The check read its speed at one instant; it now waits for its walking pace, for less time than a slow lasts.
