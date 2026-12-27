# 06: Paint the ground once

Status: done
Blocked by: 04

**What to build:** the map plan is baked into a mask texture while the camp loads; the ground shader only blends.

- [x] Paths, groves, lanes, clearing, edge and pond bank look the same in the pictures.
- [x] The bake's time is measured and fits the 3 s of ticket 03.
- [x] Before-and-after pictures, approved by the user.

## Comments

- **2026-12-27, built; waiting for the user to approve `captures/06-ground.jpg`.**
  - The ground's colour is always its three paintings, each times a tint, plus mud. `ground_plan.gdshader` paints those tints into three 1024-pixel textures (12 MB of graphics memory), `GroundPaint` runs it once per start of the game (at the title, so a camp load no longer pays for it), and `painted_ground.gdshader` only looks them up.
  - In the camp no pixel differs by more than 11 of 255, 0.1 on average. 2048 pixels gave 7 of 255 for 48 MB: not worth it.
  - The title now shows the paths from the first start; before, only after a run.
  - Software rendering, 1280x720, High, one run each: the bare ground 273 -> 192 ms a frame, the camp 516 -> 489 to 408 ms (noisy). The title's first frame, painting included, 1961 -> 1553 ms, so the painting fits the 3 s easily.
  - The frame budget test also checks that the ground is painted; it fails when the painting is switched off.
- **2026-12-27:** the user approved the pictures. CI is green.
