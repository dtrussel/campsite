# 04: Graphics quality

Status: done
Blocked by: 02

**What to build:** the Low / Medium / High setting of the spec's table, in one module.

- [x] A pause menu row; saved with the device settings; acts at once; the title follows it.
- [x] Blur follows the level picked and can be changed after. A blur saved earlier is kept.
- [x] Low is as bright as Medium by day.
- [x] A frame budget per level.
- [x] Pictures of all three levels, approved by the user.

## Comments

- **2026-12-27, built; waiting for the user to approve `captures/04-levels.jpg`.**
  - `GraphicsQuality` (autoload) holds the table and applies it to any sun, environment, far forest and grass, in the camp and behind the title. The row is in the pause menu; Help, Again, Home and Quit now stand two by two, so everything fits on the screen.
  - Medium shadows reach 26 m. Low keeps the sun counted as casting, over 1 m where nothing stands: Godot blends a sun that casts more brightly, and with shadows simply off the day was 30% darker. A stronger sun or ambient light did not match it. It costs 5 to 10% of a frame.
  - `scenarios/graphics_quality.gd` caught that a fresh Medium camp still had far forest shadows.

  | | High | Medium | Low |
  |---|---|---|---|
  | Day, draw calls / triangles | 542 / 1.09 M | 421 / 0.65 M | 294 / 0.30 M |
  | Night, 14 mobs | 644 / 1.39 M | 537 / 1.02 M | 400 / 0.51 M |
  | Day, average brightness (0-255) | 105 | 105 | 110 |
  | Night, frame time, software rendering | 1279 ms | 843 ms | 392 ms |
- **2026-12-27, CI:** the first run failed in `chapter_1.gd` ("walking over the loot got it back"), not in anything of this ticket. The check looked 0.3 s after the hero stepped on the loot, and a long frame can use that up before a physics step. With random long frames it failed in 2 of 40 rounds; waiting for the pickup instead, in 0 of 81.
- **2026-12-27:** the user approved the pictures. CI is green.
